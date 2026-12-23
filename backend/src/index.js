// Chronicles of Aether — Async LiveOps Worker (Cloudflare Workers + D1). Đợt C2.
// Không có runtime dependency. Xem README.md.

import { route } from './router.js';
import { corsHeaders, errorResponse, nowSec } from './http.js';
import { distributeWeeklyPrizes } from './leaderboard.js';
import { weekIdOf } from './week.js';
import { randomHex } from './crypto.js';

export async function handleFetch(request, env, ctx) {
  if (request.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: corsHeaders(env) });
  }
  try {
    return await route(request, env, ctx);
  } catch (err) {
    return errorResponse(env, err);
  }
}

/**
 * Cron Thứ Hai 00:00 UTC: trao quà tuần vừa kết thúc + dọn phiên hết hạn.
 * scheduledTime (ms) − 1 ngày luôn rơi vào tuần trước.
 */
export async function runWeeklyCron(env, scheduledTimeMs = Date.now()) {
  const week_id = weekIdOf(scheduledTimeMs - 86400000);
  const result = await distributeWeeklyPrizes(env, week_id, () => randomHex(16));
  await env.DB.prepare('DELETE FROM sessions WHERE expires_at <= ?').bind(nowSec()).run();
  // Bóng ma không cập nhật trong 60 ngày thì bỏ, để ghép trận luôn là người chơi còn hoạt động.
  await env.DB.prepare('DELETE FROM ghosts WHERE updated_at < ?').bind(nowSec() - 60 * 86400).run();
  try { console.log('weekly_cron', JSON.stringify(result)); } catch (_) { /* ignore */ }
  return result;
}

export default {
  fetch: handleFetch,
  async scheduled(event, env, ctx) {
    ctx.waitUntil(runWeeklyCron(env, event.scheduledTime).catch((e) => {
      console.error('weekly_cron_failed', e && e.message ? e.message : String(e));
    }));
  },
};
