// Mùa 30 ngày. Mặc định tính theo EPOCH (giống client offline); bảng `season` có thể ghi đè.

import { ok, nowSec } from './http.js';

export const SEASON_EPOCH = 1767225600; // 2026-01-01 00:00 UTC
export const SEASON_LENGTH_S = 30 * 86400;

export function computedSeason(t = nowSec()) {
  const idx = Math.floor((t - SEASON_EPOCH) / SEASON_LENGTH_S);
  const starts_at = SEASON_EPOCH + idx * SEASON_LENGTH_S;
  return { season_id: 'S' + idx, starts_at, ends_at: starts_at + SEASON_LENGTH_S };
}

/** GET /api/season/current */
export async function handleCurrent(request, env) {
  const t = nowSec();
  const row = await env.DB.prepare(
    'SELECT season_id, starts_at, ends_at FROM season WHERE starts_at <= ? AND ends_at > ? ORDER BY starts_at DESC LIMIT 1',
  ).bind(t, t).first();
  const s = row || computedSeason(t);
  return ok(env, { season_id: s.season_id, starts_at: s.starts_at, ends_at: s.ends_at });
}
