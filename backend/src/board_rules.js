// Cấu hình sanity check bảng xếp hạng (Đợt D). Dữ liệu thuần dạng JSON, ghi đè được bằng biến môi trường
// BOARD_RULES_JSON (chuỗi JSON, chỉ cần các field muốn đổi), vd. trong wrangler.toml [vars]:
//   BOARD_RULES_JSON = '{"rift_week":{"min_duration_s":90},"spire":{"score_per_level":1.5}}'
// Dùng GET /api/admin/leaderboard/stats để xem phân bố điểm thật trước khi chỉnh.
//
//   - duration_s < min_duration_s  → "rejected" (chạy quá nhanh, không thể có thật)
//   - duration_s > max_duration_s  → "rejected"
//   - score > min(score_max, score_base + level * score_per_level + power * score_per_power) → "rejected"
// rift_week: điểm Rạn Nứt Aether Tuần (5 phòng). spire: tầng cao nhất Tháp Aether (tối đa 100).

export const DEFAULT_BOARD_RULES = Object.freeze({
  rift_week: Object.freeze({ min_duration_s: 60, max_duration_s: 14400, score_base: 5000, score_per_level: 1000, score_per_power: 2, score_max: 10000000 }),
  spire: Object.freeze({ min_duration_s: 20, max_duration_s: 21600, score_base: 10, score_per_level: 2, score_per_power: 0.01, score_max: 100 }),
});

export const RULE_FIELDS = Object.freeze(['min_duration_s', 'max_duration_s', 'score_base', 'score_per_level', 'score_per_power', 'score_max']);

let _cache = { raw: undefined, value: DEFAULT_BOARD_RULES };

/**
 * Gộp ghi đè vào mặc định. Chỉ nhận bảng đã biết và field số hữu hạn ≥ 0; phần sai bị bỏ qua
 * (không bao giờ làm server từ chối mọi điểm vì cấu hình hỏng). Trả { rules, errors }.
 */
export function mergeBoardRules(override) {
  const errors = [];
  const out = {};
  for (const [board, base] of Object.entries(DEFAULT_BOARD_RULES)) out[board] = { ...base };
  if (override && typeof override === 'object' && !Array.isArray(override)) {
    for (const [board, fields] of Object.entries(override)) {
      if (!out[board]) { errors.push(`unknown_board:${board}`); continue; }
      if (!fields || typeof fields !== 'object') { errors.push(`bad_board:${board}`); continue; }
      for (const [k, v] of Object.entries(fields)) {
        if (!RULE_FIELDS.includes(k)) { errors.push(`unknown_field:${board}.${k}`); continue; }
        if (typeof v !== 'number' || !Number.isFinite(v) || v < 0) { errors.push(`bad_value:${board}.${k}`); continue; }
        out[board][k] = v;
      }
      if (out[board].min_duration_s > out[board].max_duration_s) {
        errors.push(`min_gt_max:${board}`);
        out[board].min_duration_s = DEFAULT_BOARD_RULES[board].min_duration_s;
        out[board].max_duration_s = DEFAULT_BOARD_RULES[board].max_duration_s;
      }
    }
  } else if (override !== undefined && override !== null) {
    errors.push('not_object');
  }
  return { rules: out, errors };
}

/** Luật đang áp dụng cho env (có cache theo chuỗi JSON). */
export function rulesFor(env) {
  const raw = env && env.BOARD_RULES_JSON;
  if (!raw) return DEFAULT_BOARD_RULES;
  if (_cache.raw === raw) return _cache.value;
  let parsed = null;
  let value;
  try {
    parsed = typeof raw === 'string' ? JSON.parse(raw) : raw;
    const { rules, errors } = mergeBoardRules(parsed);
    if (errors.length) { try { console.warn('board_rules_override', errors.join(',')); } catch (_) { /* ignore */ } }
    value = rules;
  } catch (_) {
    try { console.warn('board_rules_override', 'bad_json'); } catch (_) { /* ignore */ }
    value = DEFAULT_BOARD_RULES;
  }
  _cache = { raw, value };
  return value;
}
