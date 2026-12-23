-- Chronicles of Aether — Async LiveOps (Đợt C2), schema khởi tạo cho Cloudflare D1 (SQLite).
-- Mọi mốc thời gian là unix seconds (UTC).

-- Tài khoản ẩn danh. recovery_code: 8 ký tự [A-HJ-NP-Z2-9], tạo một lần, duy nhất.
CREATE TABLE IF NOT EXISTS accounts (
  account_id      TEXT PRIMARY KEY,
  recovery_code   TEXT NOT NULL UNIQUE,
  display_name    TEXT,
  platform        TEXT NOT NULL DEFAULT 'pc',
  game_center_id  TEXT UNIQUE,
  play_games_id   TEXT UNIQUE,
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);

-- Thiết bị đã gắn vào tài khoản. Lưu SHA-256 của device_id, không lưu device_id gốc.
CREATE TABLE IF NOT EXISTS devices (
  device_hash  TEXT PRIMARY KEY,
  account_id   TEXT NOT NULL,
  platform     TEXT NOT NULL,
  created_at   INTEGER NOT NULL,
  last_seen_at INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_devices_account ON devices(account_id);

-- Phiên đăng nhập. Chỉ lưu SHA-256 của session token.
CREATE TABLE IF NOT EXISTS sessions (
  token_hash   TEXT PRIMARY KEY,
  account_id   TEXT NOT NULL,
  created_at   INTEGER NOT NULL,
  expires_at   INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_sessions_account ON sessions(account_id);
CREATE INDEX IF NOT EXISTS idx_sessions_expires ON sessions(expires_at);

-- Cloud save: một bản cho mỗi (tài khoản, slot). data là JSON text.
CREATE TABLE IF NOT EXISTS saves (
  account_id  TEXT NOT NULL,
  slot        INTEGER NOT NULL,
  updated_at  INTEGER NOT NULL,
  data        TEXT NOT NULL,
  PRIMARY KEY (account_id, slot)
);

-- Bảng xếp hạng tuần: chỉ giữ điểm tốt nhất của mỗi tài khoản cho mỗi (tuần, bảng, lớp).
CREATE TABLE IF NOT EXISTS leaderboard (
  week_id     TEXT NOT NULL,
  board       TEXT NOT NULL,
  class_id    TEXT NOT NULL,
  account_id  TEXT NOT NULL,
  name        TEXT NOT NULL DEFAULT '',
  score       INTEGER NOT NULL,
  duration_s  INTEGER NOT NULL,
  level       INTEGER NOT NULL,
  power       INTEGER NOT NULL,
  updated_at  INTEGER NOT NULL,
  PRIMARY KEY (week_id, board, class_id, account_id)
);
CREATE INDEX IF NOT EXISTS idx_lb_rank ON leaderboard(week_id, board, class_id, score DESC, duration_s ASC, updated_at ASC);
CREATE INDEX IF NOT EXISTS idx_lb_account ON leaderboard(account_id);

-- Bóng Ma Aether: một snapshot cho mỗi (tài khoản, lớp).
CREATE TABLE IF NOT EXISTS ghosts (
  account_id    TEXT NOT NULL,
  class_id      TEXT NOT NULL,
  account_hash  TEXT NOT NULL,
  name          TEXT NOT NULL DEFAULT '',
  level         INTEGER NOT NULL,
  power         INTEGER NOT NULL,
  snapshot      TEXT NOT NULL,
  updated_at    INTEGER NOT NULL,
  PRIMARY KEY (account_id, class_id)
);
CREATE INDEX IF NOT EXISTS idx_ghosts_class_power ON ghosts(class_id, power);
CREATE INDEX IF NOT EXISTS idx_ghosts_power ON ghosts(power);

-- Hộp thư (quà bảng xếp hạng tuần). dedupe_key chống gửi trùng khi cron chạy lại.
CREATE TABLE IF NOT EXISTS mail (
  id          TEXT PRIMARY KEY,
  account_id  TEXT NOT NULL,
  title       TEXT NOT NULL,
  body        TEXT NOT NULL,
  rewards     TEXT NOT NULL,
  meta        TEXT NOT NULL DEFAULT '{}',
  dedupe_key  TEXT UNIQUE,
  created_at  INTEGER NOT NULL,
  claimed_at  INTEGER
);
CREATE INDEX IF NOT EXISTS idx_mail_account ON mail(account_id, claimed_at, created_at);

-- Mùa (Season Pass). Không có dòng nào khớp thì server tính theo EPOCH 30 ngày.
CREATE TABLE IF NOT EXISTS season (
  season_id   TEXT PRIMARY KEY,
  starts_at   INTEGER NOT NULL,
  ends_at     INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_season_time ON season(starts_at, ends_at);
