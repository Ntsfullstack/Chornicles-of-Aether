// Cloud save với optimistic concurrency theo updated_at.

import { HttpError, ok, readJson, reqInt, reqNum } from './http.js';

export const MAX_SLOT = 15; // slot hợp lệ: 0..15
const MAX_TS = 1e13; // đủ cho cả unix seconds lẫn ms

function parseSlot(value) {
  if (value === null || value === '' || !/^\d{1,2}$/.test(value)) throw new HttpError(400, 'bad_request', { field: 'slot' });
  const slot = Number(value);
  if (slot > MAX_SLOT) throw new HttpError(400, 'bad_request', { field: 'slot' });
  return slot;
}

function parseData(text) {
  try {
    return JSON.parse(text);
  } catch (_) {
    return null;
  }
}

/** GET /api/save?slot=N */
export async function handleGetSave(request, env, auth, url) {
  const slot = parseSlot(url.searchParams.get('slot'));
  const row = await env.DB.prepare('SELECT updated_at, data FROM saves WHERE account_id = ? AND slot = ?')
    .bind(auth.account_id, slot).first();
  if (!row) return ok(env, { slot, updated_at: 0, data: null });
  return ok(env, { slot, updated_at: row.updated_at, data: parseData(row.data) });
}

/**
 * POST /api/save {slot, updated_at, base_updated_at, data}
 * Server đang giữ bản mới hơn base_updated_at → 409 conflict (kèm bản trên server).
 * updated_at lưu = max(updated_at client, updated_at cũ + 1) để luôn tăng; trả lại cho client làm base lần sau.
 */
export async function handlePostSave(request, env, auth) {
  const body = await readJson(request);
  const slot = reqInt(body, 'slot', 0, MAX_SLOT);
  const updated_at = Math.floor(reqNum(body, 'updated_at', 0, MAX_TS));
  const base_updated_at = Math.floor(reqNum(body, 'base_updated_at', 0, MAX_TS));
  if (!('data' in body) || body.data === null || body.data === undefined) {
    throw new HttpError(400, 'bad_request', { field: 'data' });
  }
  const dataText = JSON.stringify(body.data);

  const existing = await env.DB.prepare('SELECT updated_at, data FROM saves WHERE account_id = ? AND slot = ?')
    .bind(auth.account_id, slot).first();
  if (existing && existing.updated_at > base_updated_at) {
    return conflict(existing);
  }
  const stored = existing ? Math.max(updated_at, existing.updated_at + 1) : updated_at;

  // Ghi có điều kiện: nếu có request khác chen vào giữa thì WHERE không khớp → changes = 0 → 409.
  const res = await env.DB.prepare(
    `INSERT INTO saves (account_id, slot, updated_at, data) VALUES (?, ?, ?, ?)
     ON CONFLICT(account_id, slot) DO UPDATE SET updated_at = excluded.updated_at, data = excluded.data
     WHERE saves.updated_at <= ?`,
  ).bind(auth.account_id, slot, stored, dataText, base_updated_at).run();

  if (!res.meta || res.meta.changes === 0) {
    const now = await env.DB.prepare('SELECT updated_at, data FROM saves WHERE account_id = ? AND slot = ?')
      .bind(auth.account_id, slot).first();
    if (now) return conflict(now);
    throw new HttpError(500, 'internal');
  }
  return ok(env, { updated_at: stored });

  function conflict(row) {
    throw new HttpError(409, 'conflict', { server_updated_at: row.updated_at, server_data: parseData(row.data) });
  }
}
