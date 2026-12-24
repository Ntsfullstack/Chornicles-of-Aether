// Đăng nhập ẩn danh theo thiết bị, mã khôi phục, liên kết Game Center / Play Games, phiên.

import { HttpError, ok, readJson, reqStr, nowSec } from './http.js';
import { randomHex, sha256Hex, randomRecoveryCode, RECOVERY_CODE_RE } from './crypto.js';
import { verifyProvider } from './providers.js';
import { analyticsAccountHash } from './analytics.js';

export const SESSION_TTL_S = 180 * 86400; // 180 ngày
export const SESSION_REFRESH_BELOW_S = 90 * 86400; // còn < 90 ngày thì gia hạn
const PLATFORMS = new Set(['android', 'ios', 'pc']);
const DEVICE_ID_RE = /^[\x21-\x7e]{8,128}$/; // ASCII in được, 8–128 ký tự
const PROVIDER_COLUMN = { game_center: 'game_center_id', play_games: 'play_games_id' };

async function createSession(env, account_id) {
  const token = randomHex(32);
  const t = nowSec();
  await env.DB.prepare('INSERT INTO sessions (token_hash, account_id, created_at, expires_at) VALUES (?, ?, ?, ?)')
    .bind(await sha256Hex(token), account_id, t, t + SESSION_TTL_S)
    .run();
  return token;
}

async function createAccount(env, platform) {
  const t = nowSec();
  for (let attempt = 0; attempt < 8; attempt++) {
    const account_id = 'acc_' + randomHex(12);
    const recovery_code = randomRecoveryCode();
    try {
      await env.DB.prepare(
        'INSERT INTO accounts (account_id, recovery_code, platform, created_at, updated_at) VALUES (?, ?, ?, ?, ?)',
      ).bind(account_id, recovery_code, platform, t, t).run();
      return { account_id, recovery_code };
    } catch (e) {
      // Trùng UNIQUE (cực hiếm) → thử mã khác.
      if (!/UNIQUE|constraint/i.test(String(e && e.message))) throw e;
    }
  }
  throw new HttpError(500, 'internal');
}

/** POST /api/auth/device */
export async function handleDevice(request, env) {
  const body = await readJson(request);
  const device_id = reqStr(body, 'device_id', DEVICE_ID_RE, 128);
  const platform = reqStr(body, 'platform', null, 16);
  if (!PLATFORMS.has(platform)) throw new HttpError(400, 'bad_request', { field: 'platform' });

  const device_hash = await sha256Hex('device:' + device_id);
  const t = nowSec();
  let account = await env.DB.prepare(
    'SELECT a.account_id, a.recovery_code FROM devices d JOIN accounts a ON a.account_id = d.account_id WHERE d.device_hash = ?',
  ).bind(device_hash).first();

  if (account) {
    await env.DB.prepare('UPDATE devices SET last_seen_at = ?, platform = ? WHERE device_hash = ?')
      .bind(t, platform, device_hash).run();
  } else {
    account = await createAccount(env, platform);
    await env.DB.prepare(
      `INSERT INTO devices (device_hash, account_id, platform, created_at, last_seen_at) VALUES (?, ?, ?, ?, ?)
       ON CONFLICT(device_hash) DO UPDATE SET account_id = excluded.account_id, platform = excluded.platform, last_seen_at = excluded.last_seen_at`,
    ).bind(device_hash, account.account_id, platform, t, t).run();
  }
  const session_token = await createSession(env, account.account_id);
  return ok(env, { account_id: account.account_id, session_token, recovery_code: account.recovery_code });
}

/** POST /api/auth/recover: gắn thiết bị này vào tài khoản có mã khôi phục. */
export async function handleRecover(request, env) {
  const body = await readJson(request);
  const raw = typeof body.recovery_code === 'string' ? body.recovery_code : '';
  const recovery_code = raw.toUpperCase().replace(/[\s-]/g, '');
  if (!RECOVERY_CODE_RE.test(recovery_code)) throw new HttpError(400, 'bad_request', { field: 'recovery_code' });
  const device_id = reqStr(body, 'device_id', DEVICE_ID_RE, 128);

  const account = await env.DB.prepare('SELECT account_id, platform FROM accounts WHERE recovery_code = ?')
    .bind(recovery_code).first();
  if (!account) throw new HttpError(404, 'not_found');

  const device_hash = await sha256Hex('device:' + device_id);
  const t = nowSec();
  await env.DB.prepare(
    `INSERT INTO devices (device_hash, account_id, platform, created_at, last_seen_at) VALUES (?, ?, ?, ?, ?)
     ON CONFLICT(device_hash) DO UPDATE SET account_id = excluded.account_id, last_seen_at = excluded.last_seen_at`,
  ).bind(device_hash, account.account_id, account.platform, t, t).run();
  const session_token = await createSession(env, account.account_id);
  return ok(env, { account_id: account.account_id, session_token });
}

/**
 * POST /api/auth/link (cần đăng nhập)
 * play_games: {provider, id_token} hoặc {provider, server_auth_code}
 * game_center: {provider, player_id, public_key_url, signature, salt, timestamp}
 * provider_id KHÔNG còn được tin: server tự lấy từ token/chữ ký đã xác minh (xem providers.js).
 * Chưa cấu hình GOOGLE_CLIENT_ID / APPLE_BUNDLE_ID → 501 provider_not_configured.
 */
export async function handleLink(request, env, auth) {
  const body = await readJson(request, 16 * 1024);
  const provider = reqStr(body, 'provider', null, 32);
  const column = PROVIDER_COLUMN[provider];
  if (!column) throw new HttpError(400, 'bad_request', { field: 'provider' });
  const provider_id = await verifyProvider(env, provider, body);

  const other = await env.DB.prepare(`SELECT account_id FROM accounts WHERE ${column} = ?`).bind(provider_id).first();
  if (other && other.account_id !== auth.account_id) throw new HttpError(409, 'already_linked');
  await env.DB.prepare(`UPDATE accounts SET ${column} = ?, updated_at = ? WHERE account_id = ?`)
    .bind(provider_id, nowSec(), auth.account_id).run();
  return ok(env);
}

/**
 * Đọc Bearer token. Trả { account_id } hoặc null nếu không có header.
 * Có header nhưng sai / hết hạn → 401 `unauthorized`.
 */
export async function authenticate(request, env) {
  const header = request.headers.get('Authorization') || '';
  if (!header) return null;
  const m = /^Bearer\s+([0-9a-f]{64})$/i.exec(header.trim());
  if (!m) throw new HttpError(401, 'unauthorized');
  const token_hash = await sha256Hex(m[1].toLowerCase());
  const row = await env.DB.prepare(
    'SELECT s.account_id, s.expires_at FROM sessions s JOIN accounts a ON a.account_id = s.account_id WHERE s.token_hash = ?',
  ).bind(token_hash).first();
  const t = nowSec();
  if (!row || row.expires_at <= t) throw new HttpError(401, 'unauthorized');
  if (row.expires_at - t < SESSION_REFRESH_BELOW_S) {
    await env.DB.prepare('UPDATE sessions SET expires_at = ? WHERE token_hash = ?').bind(t + SESSION_TTL_S, token_hash).run();
  }
  return { account_id: row.account_id };
}

/** DELETE /api/account: xoá TOÀN BỘ dữ liệu của tài khoản (yêu cầu Apple/Google). */
export async function handleDeleteAccount(request, env, auth) {
  const id = auth.account_id;
  const tables = ['saves', 'leaderboard', 'ghosts', 'mail', 'devices', 'sessions', 'accounts'];
  const stmts = tables.map((t) => env.DB.prepare(`DELETE FROM ${t} WHERE account_id = ?`).bind(id));
  // Analytics chỉ lưu hash tài khoản; tính lại hash để xoá luôn sự kiện thô của người này.
  stmts.push(env.DB.prepare('DELETE FROM analytics_events WHERE account_hash = ?').bind(await analyticsAccountHash(env, id)));
  await env.DB.batch(stmts);
  return ok(env);
}
