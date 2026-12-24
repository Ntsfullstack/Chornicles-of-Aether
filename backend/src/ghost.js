// Đấu Bóng Ma (Ghost Arena): lưu snapshot người chơi thật, ghép theo lực chiến ±15%.

import { HttpError, ok, readJson, reqInt, reqNum, reqStr, cleanName, byteLength, nowSec, CLASS_ID_RE } from './http.js';
import { sha256Hex } from './crypto.js';
import { LEVEL_MAX, POWER_MAX } from './leaderboard.js';

export const MAX_SNAPSHOT_BYTES = 16 * 1024;
export const MATCH_RANGE = 0.15;

export async function accountHash(account_id) {
  return (await sha256Hex('ghost:' + account_id)).slice(0, 16);
}

/** POST /api/ghost/upload {class_id, level, power, snapshot} */
export async function handleUpload(request, env, auth) {
  const body = await readJson(request);
  const class_id = reqStr(body, 'class_id', CLASS_ID_RE, 32);
  const level = reqInt(body, 'level', 1, LEVEL_MAX);
  const power = Math.floor(reqNum(body, 'power', 0, POWER_MAX));
  const snapshot = body.snapshot;
  if (!snapshot || typeof snapshot !== 'object' || Array.isArray(snapshot)) {
    throw new HttpError(400, 'bad_request', { field: 'snapshot' });
  }
  const name = cleanName(snapshot.name);
  if ('name' in snapshot) snapshot.name = name; // snapshot cũng được gửi cho người khác
  const text = JSON.stringify(snapshot);
  if (byteLength(text) > MAX_SNAPSHOT_BYTES) throw new HttpError(413, 'too_large');
  const t = nowSec();
  const hash = await accountHash(auth.account_id);
  await env.DB.batch([
    env.DB.prepare(
      `INSERT INTO ghosts (account_id, class_id, account_hash, name, level, power, snapshot, updated_at)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)
       ON CONFLICT(account_id, class_id) DO UPDATE SET name = excluded.name, level = excluded.level,
         power = excluded.power, snapshot = excluded.snapshot, updated_at = excluded.updated_at`,
    ).bind(auth.account_id, class_id, hash, name, level, power, text, t),
    env.DB.prepare('UPDATE accounts SET display_name = COALESCE(NULLIF(?, \'\'), display_name), updated_at = ? WHERE account_id = ?')
      .bind(name, t, auth.account_id),
  ]);
  return ok(env);
}

/**
 * GET /api/ghost/match?power=&class_id=
 * Bóng ma có lực chiến gần nhất trong [power*0.85, power*1.15], không bao giờ là của chính mình.
 * Ưu tiên cùng class_id (nếu có truyền); không có thì lấy lớp bất kỳ trong khoảng đó.
 */
export async function handleMatch(request, env, auth, url) {
  const p = Number(url.searchParams.get('power'));
  if (!url.searchParams.get('power') || !Number.isFinite(p) || p < 0 || p > POWER_MAX) {
    throw new HttpError(400, 'bad_request', { field: 'power' });
  }
  const class_id = url.searchParams.get('class_id') || '';
  if (class_id && !CLASS_ID_RE.test(class_id)) throw new HttpError(400, 'bad_request', { field: 'class_id' });
  const lo = p * (1 - MATCH_RANGE);
  const hi = p * (1 + MATCH_RANGE);
  const cols = 'account_hash, name, class_id, level, power, snapshot';
  const order = 'ORDER BY ABS(power - ?) ASC, updated_at DESC LIMIT 1';

  let row = null;
  if (class_id) {
    row = await env.DB.prepare(
      `SELECT ${cols} FROM ghosts WHERE account_id != ? AND class_id = ? AND power BETWEEN ? AND ? ${order}`,
    ).bind(auth.account_id, class_id, lo, hi, p).first();
  }
  if (!row) {
    row = await env.DB.prepare(
      `SELECT ${cols} FROM ghosts WHERE account_id != ? AND power BETWEEN ? AND ? ${order}`,
    ).bind(auth.account_id, lo, hi, p).first();
  }
  if (!row) return ok(env, { ghost: null });
  let snapshot = null;
  try { snapshot = JSON.parse(row.snapshot); } catch (_) { snapshot = null; }
  return ok(env, {
    ghost: {
      account_hash: row.account_hash,
      name: row.name || 'Lữ Khách ' + row.account_hash.slice(0, 4).toUpperCase(),
      class_id: row.class_id,
      level: row.level,
      power: row.power,
      snapshot,
    },
  });
}
