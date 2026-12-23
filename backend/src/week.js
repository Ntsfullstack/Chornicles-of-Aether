// Tuần ISO-8601 (dùng chung với client): "2026-W52", tuần bắt đầu Thứ Hai 00:00 UTC.

const DAY_MS = 86400000;
const WEEK_ID_RE = /^(\d{4})-W(\d{2})$/;

/** ms (hoặc Date) → { iso_year, iso_week } */
export function isoWeekOf(ms) {
  const t = ms instanceof Date ? ms.getTime() : ms;
  const d = new Date(t);
  const day = new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate()));
  const dow = day.getUTCDay() || 7; // 1 = Thứ Hai … 7 = Chủ Nhật
  day.setUTCDate(day.getUTCDate() + 4 - dow); // Thứ Năm của tuần này quyết định năm ISO
  const iso_year = day.getUTCFullYear();
  const iso_week = Math.ceil(((day.getTime() - Date.UTC(iso_year, 0, 1)) / DAY_MS + 1) / 7);
  return { iso_year, iso_week };
}

export function formatWeekId(iso_year, iso_week) {
  return `${iso_year}-W${String(iso_week).padStart(2, '0')}`;
}

export function weekIdOf(ms) {
  const { iso_year, iso_week } = isoWeekOf(ms);
  return formatWeekId(iso_year, iso_week);
}

/** Số tuần ISO trong năm (52 hoặc 53). */
export function weeksInIsoYear(iso_year) {
  return isoWeekOf(Date.UTC(iso_year, 11, 28)).iso_week;
}

/** "2026-W52" → { iso_year, iso_week } hoặc null nếu sai định dạng / không tồn tại. */
export function parseWeekId(id) {
  if (typeof id !== 'string') return null;
  const m = WEEK_ID_RE.exec(id);
  if (!m) return null;
  const iso_year = Number(m[1]);
  const iso_week = Number(m[2]);
  if (iso_week < 1 || iso_week > weeksInIsoYear(iso_year)) return null;
  return { iso_year, iso_week };
}

/** Thứ Hai 00:00 UTC của tuần, tính bằng ms. */
export function weekStartMs(iso_year, iso_week) {
  const jan4 = Date.UTC(iso_year, 0, 4);
  const dow = new Date(jan4).getUTCDay() || 7;
  return jan4 - (dow - 1) * DAY_MS + (iso_week - 1) * 7 * DAY_MS;
}

/** Unix seconds lúc tuần kết thúc (= Thứ Hai 00:00 UTC tuần sau). */
export function weekEndsAt(iso_year, iso_week) {
  return Math.floor((weekStartMs(iso_year, iso_week) + 7 * DAY_MS) / 1000);
}

export function previousWeekId(id) {
  const p = parseWeekId(id);
  if (!p) return null;
  return weekIdOf(weekStartMs(p.iso_year, p.iso_week) - DAY_MS);
}
