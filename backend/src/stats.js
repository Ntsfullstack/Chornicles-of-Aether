// Thống kê nhỏ dùng chung (percentile kiểu nearest-rank).

export function percentile(sorted, p) {
  if (sorted.length === 0) return null;
  const idx = Math.min(sorted.length - 1, Math.max(0, Math.ceil((p / 100) * sorted.length) - 1));
  return sorted[idx];
}

function round(v) {
  return v === null ? null : Math.round(v * 1000) / 1000;
}

/** Phân bố của một dãy số: min, p1..p99, max, mean. Dãy rỗng → các giá trị null. */
export function distribution(values, ps = [1, 5, 10, 25, 50, 75, 90, 95, 99]) {
  const sorted = values.filter((v) => typeof v === 'number' && Number.isFinite(v)).sort((a, b) => a - b);
  const out = { n: sorted.length, min: sorted.length ? sorted[0] : null };
  for (const p of ps) out['p' + p] = round(percentile(sorted, p));
  out.max = sorted.length ? sorted[sorted.length - 1] : null;
  out.mean = sorted.length ? round(sorted.reduce((s, x) => s + x, 0) / sorted.length) : null;
  return out;
}
