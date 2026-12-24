import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import {
  providerSetup, gameCenterBody, signJwt, googleClaims, rsaKeyPair, jwksOf, fakeCertificate, installFetch,
  GOOGLE_CLIENT_ID, JWKS_URL, APPLE_KEY_URL, APPLE_BUNDLE_ID,
} from './provider_fixtures.js';
import { isAllowedAppleKeyUrl, parseCertificate } from '../src/providers.js';

const link = (env, token, body) => call(env, 'POST', '/api/auth/link', { token, body });
// Các test dưới gọi link nhiều lần trên một tài khoản: nới trần auth_link (10/giờ) để kiểm logic xác minh.
const LOOSE = { RATE_LIMITS_JSON: JSON.stringify({ auth_link: [{ scope: 'account', limit: 1000, window_s: 3600 }] }) };

test('auth/link: chưa cấu hình GOOGLE_CLIENT_ID / APPLE_BUNDLE_ID → 501 provider_not_configured, không tin client', async () => {
  const net = installFetch({});
  try {
    const env = makeEnv();
    const a = await newAccount(env);
    const pg = await link(env, a.token, { provider: 'play_games', provider_id: 'pg-1', id_token: 'a.b.c' });
    assert.equal(pg.status, 501);
    assert.equal(pg.json.error, 'provider_not_configured');
    const gc = await link(env, a.token, { provider: 'game_center', provider_id: 'G:1' });
    assert.equal(gc.status, 501);
    assert.equal(env.DB.count('accounts', 'play_games_id IS NOT NULL OR game_center_id IS NOT NULL'), 0);
    assert.equal(net.calls.length, 0);
  } finally {
    net.restore();
  }
});

test('Google ID token: hợp lệ / hết hạn / sai aud / sai iss / sai chữ ký / kid lạ / alg none', async () => {
  const fx = await providerSetup();
  try {
    const env = makeEnv({ ...fx.env, ...LOOSE });
    const a = await newAccount(env, 'android');
    const ok = await link(env, a.token, { provider: 'play_games', id_token: await fx.idToken({ sub: 'g-sub-1' }) });
    assert.deepEqual(ok.json, { ok: true });
    assert.equal(env.DB.count('accounts', 'play_games_id = ?', 'g-sub-1'), 1);
    // JWKS được cache: link lần 2 không tải lại.
    const before = fx.net.calls.length;
    assert.equal((await link(env, a.token, { provider: 'play_games', id_token: await fx.idToken({ sub: 'g-sub-1' }) })).status, 200);
    assert.equal(fx.net.calls.length, before);

    const t = Math.floor(Date.now() / 1000);
    const cases = [
      ['expired', await fx.idToken({ exp: t - 3600, iat: t - 7200 })],
      ['aud', await fx.idToken({ aud: 'someone-else.apps.googleusercontent.com' })],
      ['iss', await fx.idToken({ iss: 'https://evil.example' })],
    ];
    const other = await rsaKeyPair();
    cases.push(['bad_signature', await signJwt(other.privateKey, 'k1', googleClaims())]);
    const good = await fx.idToken();
    const [h, p] = good.split('.');
    const tampered = JSON.parse(Buffer.from(p, 'base64url').toString());
    tampered.sub = 'attacker';
    cases.push(['bad_signature', `${h}.${Buffer.from(JSON.stringify(tampered)).toString('base64url')}.${good.split('.')[2]}`]);
    cases.push(['unknown_kid', await signJwt(fx.google.privateKey, 'k-missing', googleClaims())]);
    cases.push(['alg', `${Buffer.from(JSON.stringify({ alg: 'none', kid: 'k1' })).toString('base64url')}.${p}.`]);
    cases.push(['malformed', 'not-a-jwt']);
    for (const [reason, token] of cases) {
      const r = await link(env, a.token, { provider: 'play_games', id_token: token });
      assert.equal(r.status, 401, reason);
      assert.equal(r.json.error, 'provider_invalid', reason);
      assert.equal(r.json.reason, reason);
    }
    assert.equal(env.DB.count('accounts', 'play_games_id = ?', 'attacker'), 0);
  } finally {
    fx.net.restore();
  }
});

test('Google: khoá xoay (kid mới) → tải lại JWKS; JWKS lỗi → 503; server_auth_code đổi lấy id_token', async () => {
  const k1 = await rsaKeyPair();
  const k2 = await rsaKeyPair();
  let jwks = await jwksOf([{ kid: 'k1', publicKey: k1.publicKey }]);
  let down = false;
  const tokenUrl = 'https://token.test/token';
  let exchanged = null;
  const net = installFetch({
    [JWKS_URL]: () => (down ? new Response('x', { status: 500 }) : new Response(JSON.stringify(jwks))),
    [tokenUrl]: async (init) => {
      exchanged = new URLSearchParams(init.body);
      if (exchanged.get('code') !== 'good-code') return new Response('{"error":"invalid_grant"}', { status: 400 });
      return new Response(JSON.stringify({ id_token: await signJwt(k2.privateKey, 'k2', googleClaims({ sub: 'from-code' })) }));
    },
  });
  try {
    const env = makeEnv({ GOOGLE_CLIENT_ID: `other-id, ${GOOGLE_CLIENT_ID}`, GOOGLE_JWKS_URL: JWKS_URL });
    const a = await newAccount(env);
    assert.equal((await link(env, a.token, { provider: 'play_games', id_token: await signJwt(k1.privateKey, 'k1', googleClaims({ sub: 's1' })) })).status, 200);
    jwks = await jwksOf([{ kid: 'k1', publicKey: k1.publicKey }, { kid: 'k2', publicKey: k2.publicKey }]);
    assert.equal((await link(env, a.token, { provider: 'play_games', id_token: await signJwt(k2.privateKey, 'k2', googleClaims({ sub: 's1' })) })).status, 200);

    // server_auth_code cần GOOGLE_CLIENT_SECRET.
    const noSecret = await link(env, a.token, { provider: 'play_games', server_auth_code: 'good-code' });
    assert.equal(noSecret.status, 501);
    const env2 = makeEnv({ GOOGLE_CLIENT_ID, GOOGLE_JWKS_URL: JWKS_URL, GOOGLE_CLIENT_SECRET: 'shh', GOOGLE_TOKEN_URL: tokenUrl });
    const b = await newAccount(env2);
    assert.deepEqual((await link(env2, b.token, { provider: 'play_games', server_auth_code: 'good-code' })).json, { ok: true });
    assert.equal(exchanged.get('client_secret'), 'shh');
    assert.equal(exchanged.get('grant_type'), 'authorization_code');
    assert.equal(env2.DB.count('accounts', 'play_games_id = ?', 'from-code'), 1);
    const bad = await link(env2, b.token, { provider: 'play_games', server_auth_code: 'bad-code' });
    assert.equal(bad.status, 401);
    assert.equal(bad.json.reason, 'bad_code');
    assert.equal((await link(env2, b.token, { provider: 'play_games' })).status, 400);

    const env3 = makeEnv({ GOOGLE_CLIENT_ID, GOOGLE_JWKS_URL: JWKS_URL });
    const c = await newAccount(env3);
    net.restore(); // xoá cache
    const net2 = installFetch({ [JWKS_URL]: () => new Response('x', { status: 500 }) });
    try {
      const r = await link(env3, c.token, { provider: 'play_games', id_token: await signJwt(k1.privateKey, 'k1', googleClaims()) });
      assert.equal(r.status, 503);
      assert.equal(r.json.error, 'provider_unavailable');
    } finally {
      net2.restore();
    }
  } finally {
    net.restore();
  }
});

test('Game Center: hợp lệ / quá cũ / sai bundle / sai chữ ký / URL khoá ngoài apple.com / chứng chỉ hết hạn', async () => {
  const fx = await providerSetup();
  try {
    const env = makeEnv({ ...fx.env, ...LOOSE });
    const a = await newAccount(env, 'ios');
    assert.deepEqual((await link(env, a.token, await gameCenterBody(fx.apple.privateKey, { player_id: 'T:_ok' }))).json, { ok: true });
    assert.equal(env.DB.count('accounts', 'game_center_id = ?', 'T:_ok'), 1);

    const expect401 = async (body, reason) => {
      const r = await link(env, a.token, body);
      assert.equal(r.status, 401, reason);
      assert.equal(r.json.error, 'provider_invalid');
      assert.equal(r.json.reason, reason);
    };
    await expect401(await gameCenterBody(fx.apple.privateKey, { timestamp: Date.now() - 3600 * 1000 }), 'expired');
    await expect401(await gameCenterBody(fx.apple.privateKey, { timestamp: Date.now() + 3600 * 1000 }), 'future');
    await expect401(await gameCenterBody(fx.apple.privateKey, { bundle_id: 'com.evil.app' }), 'bad_signature');
    const other = await rsaKeyPair();
    await expect401(await gameCenterBody(other.privateKey), 'bad_signature');
    const swapped = await gameCenterBody(fx.apple.privateKey, { player_id: 'T:_victim' });
    swapped.player_id = 'T:_attacker';
    await expect401(swapped, 'bad_signature');
    for (const u of ['https://evil.example/key.cer', 'http://static.gc.apple.com/k.cer', 'https://apple.com.evil.example/k.cer', 'https://static.gc.apple.com:8443/k.cer']) {
      await expect401(await gameCenterBody(fx.apple.privateKey, { public_key_url: u }), 'key_url');
    }
    // Không bao giờ tải khoá từ domain lạ.
    assert.ok(fx.net.calls.every((c) => c.url === APPLE_KEY_URL || c.url === JWKS_URL));
    assert.equal((await link(env, a.token, { provider: 'game_center', player_id: 'T:_x' })).status, 400);

    // Chứng chỉ hết hạn.
    const old = await rsaKeyPair();
    const t = Math.floor(Date.now() / 1000);
    const oldUrl = 'https://static.gc.apple.com/public-key/old.cer';
    const oldCert = await fakeCertificate(old.publicKey, t - 400 * 86400, t - 30 * 86400);
    fx.net.restore();
    const net2 = installFetch({ [oldUrl]: () => new Response(oldCert) });
    try {
      await expect401(await gameCenterBody(old.privateKey, { public_key_url: oldUrl }), 'cert_expired');
    } finally {
      net2.restore();
    }
  } finally {
    fx.net.restore();
  }
});

test('isAllowedAppleKeyUrl + parseCertificate (DER và PEM)', async () => {
  assert.equal(isAllowedAppleKeyUrl('https://static.gc.apple.com/public-key/gc-prod-10.cer'), true);
  assert.equal(isAllowedAppleKeyUrl('https://sandbox.gc.apple.com/x.cer'), true);
  assert.equal(isAllowedAppleKeyUrl('https://evilapple.com/x.cer'), false);
  assert.equal(isAllowedAppleKeyUrl('https://user:pw@static.gc.apple.com/x.cer'), false);
  assert.equal(isAllowedAppleKeyUrl('https://sandbox.gc.apple.com/x.cer', { APPLE_KEY_HOSTS: 'static.gc.apple.com' }), false);
  const kp = await rsaKeyPair();
  const der = await fakeCertificate(kp.publicKey, 1700000000, 1900000000);
  const info = parseCertificate(der);
  assert.equal(info.notBefore, 1700000000);
  assert.equal(info.notAfter, 1900000000);
  const pem = `-----BEGIN CERTIFICATE-----\n${Buffer.from(der).toString('base64').replace(/(.{64})/g, '$1\n')}\n-----END CERTIFICATE-----\n`;
  assert.deepEqual(parseCertificate(new TextEncoder().encode(pem)).spki, info.spki);
  assert.throws(() => parseCertificate(new Uint8Array([1, 2, 3])));
  assert.equal(APPLE_BUNDLE_ID.length > 0, true);
});
