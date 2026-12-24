-- Đợt D (backend2): rate limit cửa sổ cố định + analytics nhẹ. Mọi mốc thời gian là unix seconds (UTC).

-- Bộ đếm rate limit. bucket = "<nhóm>:<ip|acc>:<hash 16 hex>" (không lưu IP hay account_id gốc).
-- window_start = đầu cửa sổ; expires_at = hết cửa sổ, cron xoá hàng đã hết hạn.
CREATE TABLE IF NOT EXISTS rate_limits (
  bucket        TEXT NOT NULL,
  window_start  INTEGER NOT NULL,
  count         INTEGER NOT NULL,
  expires_at    INTEGER NOT NULL,
  PRIMARY KEY (bucket, window_start)
);
CREATE INDEX IF NOT EXISTS idx_rate_limits_expires ON rate_limits(expires_at);

-- Sự kiện analytics thô (giữ tối đa 30 ngày). account_hash = SHA-256 rút gọn, không phải account_id.
CREATE TABLE IF NOT EXISTS analytics_events (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  account_hash  TEXT NOT NULL,
  day           TEXT NOT NULL,      -- "YYYY-MM-DD" (UTC)
  name          TEXT NOT NULL,
  props         TEXT NOT NULL DEFAULT '{}',
  t             INTEGER NOT NULL,   -- thời điểm phía client (đã kẹp vào khoảng hợp lệ)
  received_at   INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_analytics_day_name ON analytics_events(day, name);
CREATE INDEX IF NOT EXISTS idx_analytics_received ON analytics_events(received_at);
CREATE INDEX IF NOT EXISTS idx_analytics_account ON analytics_events(account_hash);

-- Tổng hợp theo ngày (cron). aggregates = JSON {prop: {avg, p50, p90, max}} cho các prop số.
CREATE TABLE IF NOT EXISTS analytics_daily (
  day           TEXT NOT NULL,
  name          TEXT NOT NULL,
  count         INTEGER NOT NULL,
  uniques       INTEGER NOT NULL,
  aggregates    TEXT NOT NULL DEFAULT '{}',
  updated_at    INTEGER NOT NULL,
  PRIMARY KEY (day, name)
);
