// Chronicles of Aether — Async LiveOps Worker (Cloudflare Workers + D1). Đợt C2.
// Không có runtime dependency. Xem README.md.

import { route } from './router.js';
import { corsHeaders, errorResponse, nowSec } from './http.js';
import { distributeWeeklyPrizes } from './leaderboard.js';
import { weekIdOf } from './week.js';
import { randomHex } from './crypto.js';
import { cleanupRateLimits } from './ratelimit.js';
import { runAnalyticsCron } from './analytics.js';

export const WEEKLY_CRON = '0 0 * * 1';
export const DAILY_CRON = '30 0 * * *';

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

/**
 * Cron hằng ngày 00:30 UTC (Đợt D): dọn bộ đếm rate limit hết hạn, gộp analytics theo ngày,
 * xoá sự kiện analytics thô > 30 ngày.
 */
export async function runDailyCron(env, scheduledTimeMs = Date.now()) {
  const t = Math.floor(scheduledTimeMs / 1000);
  const rate_limits_deleted = await cleanupRateLimits(env, t);
  const analytics = await runAnalyticsCron(env, t);
  const result = { rate_limits_deleted, analytics };
  try { console.log('daily_cron', JSON.stringify(result)); } catch (_) { /* ignore */ }
  return result;
}

export default {
  fetch: handleFetch,
  async scheduled(event, env, ctx) {
    const fail = (name) => (e) => console.error(name, e && e.message ? e.message : String(e));
    // Cron tuần (hoặc không rõ cron) → chia quà tuần; mọi lần chạy đều làm việc dọn dẹp hằng ngày.
    if (!event.cron || event.cron === WEEKLY_CRON) {
      ctx.waitUntil(runWeeklyCron(env, event.scheduledTime).catch(fail('weekly_cron_failed')));
    }
    ctx.waitUntil(runDailyCron(env, event.scheduledTime).catch(fail('daily_cron_failed')));
  },
};
