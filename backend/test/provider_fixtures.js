// Khoá RSA sinh tại chỗ + fetch giả cho JWKS Google / chứng chỉ Apple. KHÔNG bao giờ gọi mạng thật.

import { gameCenterPayload, _resetProviderCaches } from '../src/providers.js';

export const GOOGLE_CLIENT_ID = 'test-client.apps.googleusercontent.com';
export const APPLE_BUNDLE_ID = 'com.example.aether';
export const JWKS_URL = 'https://jwks.test/certs';
export const APPLE_KEY_URL = 'https://static.gc.apple.com/public-key/gc-prod-test.cer';
const RSA = { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' };

function b64url(bytes) {
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function b64(bytes) {
  let bin = '';
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin);
}

export async function rsaKeyPair() {
  return crypto.subtle.generateKey({ ...RSA, modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) }, true, ['sign', 'verify']);
}

export async function signJwt(privateKey, kid, payload, header = {}) {
  const enc = new TextEncoder();
  const h = b64url(enc.encode(JSON.stringify({ alg: 'RS256', typ: 'JWT', kid, ...header })));
  const p = b64url(enc.encode(JSON.stringify(payload)));
  const sig = new Uint8Array(await crypto.subtle.sign(RSA, privateKey, enc.encode(h + '.' + p)));
  return `${h}.${p}.${b64url(sig)}`;
}

export async function jwksOf(entries) {
  const keys = [];
  for (const { kid, publicKey } of entries) {
    const jwk = await crypto.subtle.exportKey('jwk', publicKey);
    keys.push({ kty: 'RSA', kid, alg: 'RS256', use: 'sig', n: jwk.n, e: jwk.e });
  }
  return { keys };
}

export function googleClaims(o = {}) {
  const t = Math.floor(Date.now() / 1000);
  return { iss: 'https://accounts.google.com', aud: GOOGLE_CLIENT_ID, sub: '110000000000000000001', iat: t - 10, exp: t + 3600, ...o };
}

// ---------- DER tối giản để dựng chứng chỉ X.509 giả (chữ ký CA không được kiểm) ----------
function derLen(n) {
  if (n < 0x80) return [n];
  const out = [];
  while (n > 0) { out.unshift(n & 0xff); n >>= 8; }
  return [0x80 | out.length, ...out];
}
function tlv(tag, content) {
  const c = content instanceof Uint8Array ? content : new Uint8Array(content);
  return new Uint8Array([tag, ...derLen(c.length), ...c]);
}
function cat(...parts) {
  const n = parts.reduce((s, p) => s + p.length, 0);
  const out = new Uint8Array(n);
  let o = 0;
  for (const p of parts) { out.set(p, o); o += p.length; }
  return out;
}
const seq = (...parts) => tlv(0x30, cat(...parts));
function utcTime(unix) {
  const d = new Date(unix * 1000);
  const p = (x) => String(x).padStart(2, '0');
  const s = `${p(d.getUTCFullYear() % 100)}${p(d.getUTCMonth() + 1)}${p(d.getUTCDate())}${p(d.getUTCHours())}${p(d.getUTCMinutes())}${p(d.getUTCSeconds())}Z`;
  return tlv(0x17, new TextEncoder().encode(s));
}

/** Chứng chỉ DER chứa khoá công khai `publicKey`, hiệu lực [notBefore, notAfter] (unix s). */
export async function fakeCertificate(publicKey, notBefore, notAfter) {
  const spki = new Uint8Array(await crypto.subtle.exportKey('spki', publicKey));
  const sha256WithRsa = seq(tlv(0x06, [0x2a, 0x86, 0x48, 0x86, 0xf7, 0x0d, 0x01, 0x01, 0x0b]), tlv(0x05, []));
  const name = seq(tlv(0x31, seq(tlv(0x06, [0x55, 0x04, 0x03]), tlv(0x0c, new TextEncoder().encode('Test GC')))));
  const tbs = seq(
    tlv(0xa0, tlv(0x02, [2])),
    tlv(0x02, [1]),
    sha256WithRsa,
    name,
    seq(utcTime(notBefore), utcTime(notAfter)),
    name,
    spki,
  );
  return seq(tbs, sha256WithRsa, tlv(0x03, [0, 1, 2, 3]));
}

export async function gameCenterBody(privateKey, o = {}) {
  const player_id = o.player_id || 'T:_abc123';
  const timestamp = o.timestamp !== undefined ? o.timestamp : Date.now();
  const salt = crypto.getRandomValues(new Uint8Array(8));
  const data = gameCenterPayload(player_id, o.bundle_id || APPLE_BUNDLE_ID, timestamp, salt);
  const sig = new Uint8Array(await crypto.subtle.sign(RSA, privateKey, data));
  return { provider: 'game_center', player_id, public_key_url: o.public_key_url || APPLE_KEY_URL, signature: b64(sig), salt: b64(salt), timestamp };
}

/**
 * Cài fetch giả: routes = { url: () => Response | Promise<Response> }. URL lạ → ném lỗi (không ra mạng).
 * Trả { calls, restore }.
 */
export function installFetch(routes) {
  const orig = globalThis.fetch;
  const calls = [];
  globalThis.fetch = async (input, init) => {
    const url = typeof input === 'string' ? input : input.url;
    calls.push({ url, init });
    const h = routes[url];
    if (!h) throw new Error('mạng bị chặn trong test: ' + url);
    return h(init);
  };
  _resetProviderCaches();
  return { calls, restore() { globalThis.fetch = orig; _resetProviderCaches(); } };
}

/** Bộ môi trường đầy đủ cho cả hai provider (dùng chung cho auth/latency test). */
export async function providerSetup() {
  const google = await rsaKeyPair();
  const apple = await rsaKeyPair();
  const t = Math.floor(Date.now() / 1000);
  const jwks = await jwksOf([{ kid: 'k1', publicKey: google.publicKey }]);
  const cert = await fakeCertificate(apple.publicKey, t - 86400, t + 365 * 86400);
  const net = installFetch({
    [JWKS_URL]: () => new Response(JSON.stringify(jwks), { headers: { 'Cache-Control': 'public, max-age=3600' } }),
    [APPLE_KEY_URL]: () => new Response(cert),
  });
  const env = { GOOGLE_CLIENT_ID, GOOGLE_JWKS_URL: JWKS_URL, APPLE_BUNDLE_ID };
  return { google, apple, net, env, idToken: (o) => signJwt(google.privateKey, 'k1', googleClaims(o)) };
}
