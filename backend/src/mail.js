// Hộp thư: quà bảng xếp hạng tuần.

import { HttpError, ok, readJson, reqStr, nowSec } from './http.js';

const MAIL_ID_RE = /^[0-9a-f]{8,64}$/;

function parseJson(text, fallback) {
  try { return JSON.parse(text); } catch (_) { return fallback; }
}

/** GET /api/mail: thư chưa nhận, mới nhất trước (tối đa 100). */
export async function handleList(request, env, auth) {
  const { results } = await env.DB.prepare(
    `SELECT id, title, body, rewards, meta, created_at FROM mail
     WHERE account_id = ? AND claimed_at IS NULL ORDER BY created_at DESC, id ASC LIMIT 100`,
  ).bind(auth.account_id).all();
  const mail = (results || []).map((r) => ({
    id: r.id,
    title: r.title,
    body: r.body,
    rewards: parseJson(r.rewards, []),
    created_at: r.created_at,
    meta: parseJson(r.meta, {}), // thêm ngoài contract, để client tự dịch/định dạng
  }));
  return ok(env, { mail });
}

/** POST /api/mail/claim {id} → {ok, rewards}. 404 not_found, 409 already_claimed. */
export async function handleClaim(request, env, auth) {
  const body = await readJson(request);
  const id = reqStr(body, 'id', MAIL_ID_RE, 64);
  const row = await env.DB.prepare('SELECT rewards, claimed_at FROM mail WHERE id = ? AND account_id = ?')
    .bind(id, auth.account_id).first();
  if (!row) throw new HttpError(404, 'not_found');
  if (row.claimed_at !== null && row.claimed_at !== undefined) throw new HttpError(409, 'already_claimed');
  const res = await env.DB.prepare('UPDATE mail SET claimed_at = ? WHERE id = ? AND account_id = ? AND claimed_at IS NULL')
    .bind(nowSec(), id, auth.account_id).run();
  if (!res.meta || res.meta.changes === 0) throw new HttpError(409, 'already_claimed');
  return ok(env, { rewards: parseJson(row.rewards, []) });
}
