// Rate limit cửa sổ cố định (fixed window), theo IP (CF-Connecting-IP) và theo tài khoản.
// Bộ đếm nằm trong D1 (bảng rate_limits). Nếu có binding Rate Limiting gốc của Cloudflare
// (env.RATE_LIMITER) thì các luật theo IP có cửa sổ ≤ 60 s đi qua binding đó; binding lỗi → quay về D1.
// Luật theo tài khoản (cửa sổ giờ/ngày) luôn dùng D1 vì binding gốc chỉ hỗ trợ period 10 s / 60 s.

import { HttpError, nowSec } from './http.js';
import { sha256Hex } from './crypto.js';

const MIN = 60;
const HOUR = 3600;
const DAY = 86400;

/**
 * Giới hạn theo nhóm route. scope 'ip' bỏ qua khi request không có CF-Connecting-IP
 * (chỉ xảy ra khi chạy local / test; trên Cloudflare header này luôn có).
 * scope 'account' bỏ qua khi request chưa đăng nhập.
 */
export const RATE_LIMITS = Object.freeze({
  // Đăng nhập thiết bị / khôi phục / liên kết: chống dò mã khôi phục và spam tạo tài khoản.
  auth: [{ scope: 'ip', limit: 10, window_s: MIN }],
  // Liên kết provider: thêm trần theo tài khoản (mỗi lần gọi có thể tải khoá Google/Apple).
  auth_link: [{ scope: 'ip', limit: 10, window_s: MIN }, { scope: 'account', limit: 10, window_s: HOUR }],
  // Cloud save: client đẩy tối đa 1 lần / 60 s, 6/phút là dư cho nhiều khay + gửi bù hàng chờ.
  save_write: [{ scope: 'ip', limit: 60, window_s: MIN }, { scope: 'account', limit: 6, window_s: MIN }],
  lb_submit: [{ scope: 'ip', limit: 120, window_s: MIN }, { scope: 'account', limit: 20, window_s: HOUR }],
  // Client tải bóng ma tối đa 1 lần / ngày; 5 là đủ cho 5 khay / đổi lớp.
  ghost_upload: [{ scope: 'ip', limit: 60, window_s: MIN }, { scope: 'account', limit: 5, window_s: DAY }],
  // Client gửi analytics tối đa 1 lô / 60 s (+ lúc thoát).
  analytics: [{ scope: 'ip', limit: 120, window_s: MIN }, { scope: 'account', limit: 90, window_s: HOUR }],
  // Ghi nhỏ khác (nhận thư, xoá tài khoản).
  write_misc: [{ scope: 'ip', limit: 60, window_s: MIN }, { scope: 'account', limit: 30, window_s: MIN }],
  // Đọc: rộng rãi.
  read: [{ scope: 'ip', limit: 300, window_s: MIN }],
  admin: [{ scope: 'ip', limit: 30, window_s: MIN }],
});

let _overrideCache = { raw: undefined, value: RATE_LIMITS };

/**
 * Cho phép ghi đè bằng biến môi trường RATE_LIMITS_JSON, vd. {"save_write":[{"scope":"account","limit":10,"window_s":60}]}.
 * Nhóm có trong JSON thay hẳn luật mặc định của nhóm đó. JSON sai → dùng mặc định.
 */
export function limitsFor(env) {
  const raw = env && env.RATE_LIMITS_JSON;
  if (!raw) return RATE_LIMITS;
  if (_overrideCache.raw === raw) return _overrideCache.value;
  let value = RATE_LIMITS;
  try {
    const parsed = typeof raw === 'string' ? JSON.parse(raw) : raw;
    const merged = { ...RATE_LIMITS };
    for (const [group, rules] of Object.entries(parsed || {})) {
      if (!Array.isArray(rules)) continue;
      const clean = rules.filter((r) => r && (r.scope === 'ip' || r.scope === 'account')
        && Number.isInteger(r.limit) && r.limit > 0 && Number.isInteger(r.window_s) && r.window_s > 0);
      merged[group] = clean;
    }
    value = merged;
  } catch (_) {
    value = RATE_LIMITS;
  }
  _overrideCache = { raw, value };
  return value;
}

export function clientIp(request) {
  const ip = (request.headers.get('CF-Connecting-IP') || '').trim();
  return ip.length > 0 && ip.length <= 64 ? ip : '';
}

async function bucketKey(group, scope, id) {
  return `${group}:${scope}:${(await sha256Hex('rl:' + scope + ':' + id)).slice(0, 16)}`;
}

function limited(retry_after) {
  return new HttpError(429, 'rate_limited', { retry_after }, { 'Retry-After': String(retry_after) });
}

/** Tăng bộ đếm D1 của cửa sổ hiện tại; trả số lần đã dùng trong cửa sổ (kể cả lần này). */
async function hitD1(env, bucket, window_s, t) {
  const window_start = t - (t % window_s);
  const count = await env.DB.prepare(
    `INSERT INTO rate_limits (bucket, window_start, count, expires_at) VALUES (?, ?, 1, ?)
     ON CONFLICT(bucket, window_start) DO UPDATE SET count = count + 1
     RETURNING count`,
  ).bind(bucket, window_start, window_start + window_s).first('count');
  return { count: Number(count), reset_at: window_start + window_s };
}

async function hitNative(env, bucket) {
  const binding = env && env.RATE_LIMITER;
  if (!binding || typeof binding.limit !== 'function') return null;
  try {
    const r = await binding.limit({ key: bucket });
    return { success: !!(r && r.success) };
  } catch (_) {
    return null; // binding lỗi → dùng D1
  }
}

/**
 * Kiểm các luật của một scope ('ip' hoặc 'account'). Vượt → ném 429 rate_limited (có Retry-After).
 * id: IP hoặc account_id; rỗng thì bỏ qua.
 */
export async function enforce(env, group, scope, id) {
  if (!group || !id) return;
  const rules = (limitsFor(env)[group] || []).filter((r) => r.scope === scope);
  if (rules.length === 0) return;
  const t = nowSec();
  for (const rule of rules) {
    const bucket = await bucketKey(group, scope, id);
    if (scope === 'ip' && rule.window_s <= 60) {
      const native = await hitNative(env, `${bucket}:${rule.window_s}`);
      if (native) {
        if (!native.success) throw limited(rule.window_s);
        continue;
      }
    }
    const { count, reset_at } = await hitD1(env, `${bucket}:${rule.window_s}`, rule.window_s, t);
    if (count > rule.limit) throw limited(Math.max(1, reset_at - t));
  }
}

/** Cron: xoá bộ đếm đã hết cửa sổ. Trả số hàng đã xoá. */
export async function cleanupRateLimits(env, t = nowSec()) {
  const r = await env.DB.prepare('DELETE FROM rate_limits WHERE expires_at <= ?').bind(t).run();
  return (r && r.meta && r.meta.changes) || 0;
}
