// Xác minh danh tính Google Play Games / Game Center cho POST /api/auth/link.
// Chỉ dùng WebCrypto + fetch (có sẵn trên Workers và Node 22), không dependency.
//
// - Google Play Games: client gửi `id_token` (JWT) hoặc `server_auth_code`.
//     * id_token: kiểm RS256 bằng JWKS của Google (URL cấu hình được, có cache), `iss`, `aud` = GOOGLE_CLIENT_ID, `exp`.
//     * server_auth_code: đổi lấy id_token ở token endpoint (cần thêm GOOGLE_CLIENT_SECRET), rồi kiểm như trên.
//   provider_id = claim `sub`.
// - Game Center: chữ ký identity theo tài liệu Apple (fetchItems / generateIdentityVerificationSignature):
//     public_key_url phải là https://*.apple.com, chữ ký RSA PKCS#1 v1.5 SHA-256 trên
//     player_id ‖ bundle_id ‖ timestamp (UInt64 big-endian) ‖ salt; timestamp không quá cũ.
//   provider_id = player_id.
// Chưa cấu hình biến môi trường → 501 provider_not_configured (không bao giờ tin provider_id client gửi).

import { HttpError } from './http.js';

export const GOOGLE_JWKS_URL_DEFAULT = 'https://www.googleapis.com/oauth2/v3/certs';
export const GOOGLE_TOKEN_URL_DEFAULT = 'https://oauth2.googleapis.com/token';
export const GOOGLE_ISSUERS = ['https://accounts.google.com', 'accounts.google.com'];
export const JWKS_TTL_S = 3600; // dùng max-age của Google nếu có, tối đa 24 h
export const APPLE_KEY_TTL_S = 24 * 3600;
export const GC_MAX_AGE_S = 600; // chữ ký Game Center cũ hơn 10 phút → từ chối
export const CLOCK_SKEW_S = 60;
const MAX_KEY_BYTES = 64 * 1024;
const FETCH_TIMEOUT_MS = 5000;

const RSA_ALG = { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' };

// ---------- Cache khoá (theo isolate) ----------
const _jwksCache = new Map(); // url → { expires, keys: Map<kid, CryptoKey> }
const _appleCache = new Map(); // url → { expires, key: CryptoKey, notAfter }

export function _resetProviderCaches() {
  _jwksCache.clear();
  _appleCache.clear();
}

function invalid(reason) {
  return new HttpError(401, 'provider_invalid', { reason });
}

function unavailable() {
  return new HttpError(503, 'provider_unavailable');
}

// ---------- Tiện ích ----------

export function b64urlToBytes(s) {
  const b64 = s.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((s.length + 3) % 4);
  return b64ToBytes(b64);
}

export function b64ToBytes(s) {
  const bin = atob(s.replace(/\s+/g, ''));
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function nowSec() {
  return Math.floor(Date.now() / 1000);
}

async function fetchBytes(url, init = {}) {
  let res;
  try {
    const signal = typeof AbortSignal !== 'undefined' && AbortSignal.timeout ? AbortSignal.timeout(FETCH_TIMEOUT_MS) : undefined;
    res = await fetch(url, { ...init, signal });
  } catch (_) {
    throw unavailable();
  }
  if (!res.ok) throw unavailable();
  const buf = new Uint8Array(await res.arrayBuffer());
  if (buf.byteLength > MAX_KEY_BYTES) throw unavailable();
  return { res, buf };
}

function maxAgeOf(res, fallback, cap) {
  const cc = (res.headers && res.headers.get && res.headers.get('Cache-Control')) || '';
  const m = /max-age=(\d+)/i.exec(cc);
  const v = m ? Number(m[1]) : fallback;
  return Math.max(60, Math.min(cap, v));
}

function csv(v) {
  return String(v || '').split(',').map((x) => x.trim()).filter(Boolean);
}

// ---------- Google: JWT RS256 + JWKS ----------

async function loadJwks(url, force) {
  const hit = _jwksCache.get(url);
  if (hit && !force && hit.expires > nowSec()) return hit.keys;
  const { res, buf } = await fetchBytes(url);
  let doc;
  try {
    doc = JSON.parse(new TextDecoder().decode(buf));
  } catch (_) {
    throw unavailable();
  }
  const keys = new Map();
  for (const jwk of (doc && Array.isArray(doc.keys) ? doc.keys : [])) {
    if (!jwk || jwk.kty !== 'RSA' || !jwk.kid || !jwk.n || !jwk.e) continue;
    if (jwk.alg && jwk.alg !== 'RS256') continue;
    try {
      const key = await crypto.subtle.importKey('jwk', { kty: 'RSA', n: jwk.n, e: jwk.e, alg: 'RS256', ext: true }, RSA_ALG, false, ['verify']);
      keys.set(jwk.kid, key);
    } catch (_) { /* bỏ khoá hỏng */ }
  }
  _jwksCache.set(url, { keys, expires: nowSec() + maxAgeOf(res, JWKS_TTL_S, 86400) });
  return keys;
}

/**
 * Kiểm Google ID token. Trả payload đã kiểm. Ném 401 provider_invalid {reason} khi sai.
 * opts: { jwksUrl, audiences: string[], issuers?: string[], now? }
 */
export async function verifyGoogleIdToken(token, opts) {
  if (typeof token !== 'string' || token.length > 8192) throw invalid('malformed');
  const parts = token.split('.');
  if (parts.length !== 3) throw invalid('malformed');
  let header;
  let payload;
  let sig;
  try {
    header = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[0])));
    payload = JSON.parse(new TextDecoder().decode(b64urlToBytes(parts[1])));
    sig = b64urlToBytes(parts[2]);
  } catch (_) {
    throw invalid('malformed');
  }
  if (!header || header.alg !== 'RS256' || typeof header.kid !== 'string') throw invalid('alg');
  let keys = await loadJwks(opts.jwksUrl, false);
  let key = keys.get(header.kid);
  if (!key) {
    // Google xoay khoá: tải lại JWKS một lần khi gặp kid lạ.
    keys = await loadJwks(opts.jwksUrl, true);
    key = keys.get(header.kid);
  }
  if (!key) throw invalid('unknown_kid');
  const signed = new TextEncoder().encode(parts[0] + '.' + parts[1]);
  const okSig = await crypto.subtle.verify(RSA_ALG, key, sig, signed);
  if (!okSig) throw invalid('bad_signature');

  const t = opts.now !== undefined ? opts.now : nowSec();
  const issuers = opts.issuers || GOOGLE_ISSUERS;
  if (!payload || !issuers.includes(payload.iss)) throw invalid('iss');
  const aud = Array.isArray(payload.aud) ? payload.aud : [payload.aud];
  if (!aud.some((a) => opts.audiences.includes(a))) throw invalid('aud');
  if (typeof payload.exp !== 'number' || payload.exp + CLOCK_SKEW_S <= t) throw invalid('expired');
  if (typeof payload.iat === 'number' && payload.iat - CLOCK_SKEW_S > t) throw invalid('iat');
  if (typeof payload.sub !== 'string' || payload.sub.length === 0 || payload.sub.length > 128) throw invalid('sub');
  return payload;
}

/** Đổi server auth code lấy id_token (cần GOOGLE_CLIENT_SECRET). */
async function exchangeGoogleCode(env, code) {
  if (!env.GOOGLE_CLIENT_SECRET) throw new HttpError(501, 'provider_not_configured', { provider: 'play_games', missing: 'GOOGLE_CLIENT_SECRET' });
  const form = new URLSearchParams({
    code,
    client_id: csv(env.GOOGLE_CLIENT_ID)[0],
    client_secret: env.GOOGLE_CLIENT_SECRET,
    grant_type: 'authorization_code',
    redirect_uri: env.GOOGLE_REDIRECT_URI || '',
  });
  let res;
  try {
    res = await fetch(env.GOOGLE_TOKEN_URL || GOOGLE_TOKEN_URL_DEFAULT, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: form.toString(),
    });
  } catch (_) {
    throw unavailable();
  }
  if (res.status === 400 || res.status === 401) throw invalid('bad_code');
  if (!res.ok) throw unavailable();
  let doc;
  try {
    doc = await res.json();
  } catch (_) {
    throw unavailable();
  }
  if (!doc || typeof doc.id_token !== 'string') throw invalid('no_id_token');
  return doc.id_token;
}

export async function verifyPlayGames(env, body) {
  const audiences = csv(env.GOOGLE_CLIENT_ID);
  if (audiences.length === 0) throw new HttpError(501, 'provider_not_configured', { provider: 'play_games' });
  let idToken = body.id_token;
  if (typeof idToken !== 'string' || !idToken) {
    const code = body.server_auth_code;
    if (typeof code !== 'string' || code.length === 0 || code.length > 2048) throw new HttpError(400, 'bad_request', { field: 'id_token' });
    idToken = await exchangeGoogleCode(env, code);
  }
  const payload = await verifyGoogleIdToken(idToken, {
    jwksUrl: env.GOOGLE_JWKS_URL || GOOGLE_JWKS_URL_DEFAULT,
    audiences,
    issuers: env.GOOGLE_ISSUERS ? csv(env.GOOGLE_ISSUERS) : GOOGLE_ISSUERS,
  });
  return payload.sub;
}

// ---------- Apple Game Center ----------

/** Đọc một TLV DER. Trả { tag, start (đầu value), end, offset (đầu TLV) }. */
function readTlv(buf, offset) {
  if (offset + 2 > buf.length) throw new Error('der');
  const tag = buf[offset];
  let len = buf[offset + 1];
  let p = offset + 2;
  if (len & 0x80) {
    const n = len & 0x7f;
    if (n === 0 || n > 4 || p + n > buf.length) throw new Error('der');
    len = 0;
    for (let i = 0; i < n; i++) len = len * 256 + buf[p + i];
    p += n;
  }
  if (p + len > buf.length) throw new Error('der');
  return { tag, start: p, end: p + len, offset };
}

function children(buf, tlv) {
  const out = [];
  let p = tlv.start;
  while (p < tlv.end) {
    const c = readTlv(buf, p);
    out.push(c);
    p = c.end;
  }
  return out;
}

function parseTime(buf, tlv) {
  const s = new TextDecoder().decode(buf.slice(tlv.start, tlv.end));
  let m;
  if (tlv.tag === 0x17 && (m = /^(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$/.exec(s))) {
    const yy = Number(m[1]);
    return Date.UTC(yy >= 50 ? 1900 + yy : 2000 + yy, Number(m[2]) - 1, Number(m[3]), Number(m[4]), Number(m[5]), Number(m[6])) / 1000;
  }
  if (tlv.tag === 0x18 && (m = /^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$/.exec(s))) {
    return Date.UTC(Number(m[1]), Number(m[2]) - 1, Number(m[3]), Number(m[4]), Number(m[5]), Number(m[6])) / 1000;
  }
  throw new Error('der');
}

/** Tách SubjectPublicKeyInfo + hạn hiệu lực từ chứng chỉ X.509 (DER hoặc PEM). */
export function parseCertificate(bytes) {
  let der = bytes;
  const text = new TextDecoder().decode(bytes.slice(0, 64));
  if (text.includes('-----BEGIN')) {
    const pem = new TextDecoder().decode(bytes);
    const m = /-----BEGIN CERTIFICATE-----([\s\S]+?)-----END CERTIFICATE-----/.exec(pem);
    if (!m) throw new Error('der');
    der = b64ToBytes(m[1]);
  }
  const cert = readTlv(der, 0);
  if (cert.tag !== 0x30) throw new Error('der');
  const [tbs] = children(der, cert);
  if (!tbs || tbs.tag !== 0x30) throw new Error('der');
  const f = children(der, tbs);
  let i = 0;
  if (f[i] && f[i].tag === 0xa0) i++; // version [0]
  // serialNumber, signature, issuer, validity, subject, subjectPublicKeyInfo
  const validity = f[i + 3];
  const spki = f[i + 5];
  if (!validity || validity.tag !== 0x30 || !spki || spki.tag !== 0x30) throw new Error('der');
  const [nb, na] = children(der, validity);
  return { spki: der.slice(spki.offset, spki.end), notBefore: parseTime(der, nb), notAfter: parseTime(der, na) };
}

export function isAllowedAppleKeyUrl(raw, env = {}) {
  let u;
  try {
    u = new URL(raw);
  } catch (_) {
    return false;
  }
  if (u.protocol !== 'https:' || u.username || u.password || u.port) return false;
  const host = u.hostname.toLowerCase();
  const allow = csv(env.APPLE_KEY_HOSTS);
  if (allow.length > 0) return allow.includes(host);
  return host.endsWith('.apple.com');
}

async function loadAppleKey(url) {
  const hit = _appleCache.get(url);
  const t = nowSec();
  if (hit && hit.expires > t) return hit;
  const { buf } = await fetchBytes(url);
  let info;
  try {
    info = parseCertificate(buf);
  } catch (_) {
    throw unavailable();
  }
  let key;
  try {
    key = await crypto.subtle.importKey('spki', info.spki, RSA_ALG, false, ['verify']);
  } catch (_) {
    throw unavailable();
  }
  const entry = { key, notBefore: info.notBefore, notAfter: info.notAfter, expires: t + APPLE_KEY_TTL_S };
  _appleCache.set(url, entry);
  return entry;
}

/** Dữ liệu Apple ký: player_id ‖ bundle_id ‖ timestamp UInt64 BE ‖ salt. */
export function gameCenterPayload(playerId, bundleId, timestampMs, salt) {
  const enc = new TextEncoder();
  const a = enc.encode(playerId);
  const b = enc.encode(bundleId);
  const out = new Uint8Array(a.length + b.length + 8 + salt.length);
  out.set(a, 0);
  out.set(b, a.length);
  const view = new DataView(out.buffer);
  view.setBigUint64(a.length + b.length, BigInt(timestampMs), false);
  out.set(salt, a.length + b.length + 8);
  return out;
}

export async function verifyGameCenter(env, body) {
  const bundleId = env.APPLE_BUNDLE_ID;
  if (!bundleId) throw new HttpError(501, 'provider_not_configured', { provider: 'game_center' });
  const playerId = body.player_id;
  if (typeof playerId !== 'string' || !/^[\x20-\x7e]{1,128}$/.test(playerId)) throw new HttpError(400, 'bad_request', { field: 'player_id' });
  const url = body.public_key_url;
  if (typeof url !== 'string' || url.length > 512) throw new HttpError(400, 'bad_request', { field: 'public_key_url' });
  if (!isAllowedAppleKeyUrl(url, env)) throw invalid('key_url');
  const ts = body.timestamp;
  if (typeof ts !== 'number' || !Number.isInteger(ts) || ts <= 0 || ts > Number.MAX_SAFE_INTEGER) throw new HttpError(400, 'bad_request', { field: 'timestamp' });
  let sig;
  let salt;
  try {
    sig = b64ToBytes(String(body.signature || ''));
    salt = b64ToBytes(String(body.salt || ''));
  } catch (_) {
    throw new HttpError(400, 'bad_request', { field: 'signature' });
  }
  if (sig.length === 0 || sig.length > 1024) throw new HttpError(400, 'bad_request', { field: 'signature' });
  if (salt.length === 0 || salt.length > 256) throw new HttpError(400, 'bad_request', { field: 'salt' });

  const nowMs = Date.now();
  const maxAge = Number(env.GC_MAX_AGE_S) > 0 ? Number(env.GC_MAX_AGE_S) : GC_MAX_AGE_S;
  if (nowMs - ts > maxAge * 1000) throw invalid('expired');
  if (ts - nowMs > CLOCK_SKEW_S * 1000) throw invalid('future');

  const entry = await loadAppleKey(url);
  const t = nowSec();
  if (t < entry.notBefore - CLOCK_SKEW_S || t > entry.notAfter + CLOCK_SKEW_S) throw invalid('cert_expired');
  const ok = await crypto.subtle.verify(RSA_ALG, entry.key, sig, gameCenterPayload(playerId, bundleId, ts, salt));
  if (!ok) throw invalid('bad_signature');
  return playerId;
}

/** Trả provider_id đã xác minh. */
export async function verifyProvider(env, provider, body) {
  if (provider === 'play_games') return verifyPlayGames(env, body);
  if (provider === 'game_center') return verifyGameCenter(env, body);
  throw new HttpError(400, 'bad_request', { field: 'provider' });
}
