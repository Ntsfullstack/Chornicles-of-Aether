# Chronicles of Aether — Backend Async LiveOps (Đợt C2)

> **Đã deploy 24/12/2026:** `https://aether-liveops.sondevgemini.workers.dev`, database D1 `aether-liveops` (APAC).
> Game thật nối thẳng vào địa chỉ này. Test, công cụ `--script`, headless, `--perf`, `--ui-shots` không bao giờ nối (`NetClient.live_allowed()`).
> `ADMIN_TOKEN` và `ANALYTICS_SALT` đã đặt trên Cloudflare; bản sao nằm ở `backend/.dev.vars` trên máy deploy (git bỏ qua).
> Chưa đặt `GOOGLE_CLIENT_ID` / `APPLE_BUNDLE_ID` nên `/api/auth/link` trả 501.

Cloudflare Workers + D1 (SQLite). JavaScript thuần (ES modules), **không có runtime dependency**.
`wrangler` chỉ là devDependency để chạy local và deploy.

## Cấu trúc

| Đường dẫn | Nội dung |
|---|---|
| `src/index.js` | Worker (`export default { fetch, scheduled }`), CORS, bắt lỗi, cron tuần |
| `src/router.js` | Bảng route + chế độ xác thực của từng route |
| `src/http.js` | JSON response, `HttpError`, đọc body giới hạn 256 KB, kiểm tra đầu vào |
| `src/crypto.js` | Token ngẫu nhiên, SHA-256, mã khôi phục |
| `src/auth.js` | Đăng nhập thiết bị, khôi phục, liên kết, phiên, xoá tài khoản |
| `src/save.js` | Cloud save + xử lý xung đột |
| `src/mutators.js` | **Pool đột biến tuần** + công thức chọn luật |
| `src/leaderboard.js` | Bảng xếp hạng, sanity check, chia quà tuần |
| `src/ghost.js` | Đấu Bóng Ma |
| `src/mail.js` | Hộp thư |
| `src/season.js` | Mùa 30 ngày |
| `src/week.js` | Tuần ISO-8601 |
| `src/ratelimit.js` | **Rate limit** cửa sổ cố định theo IP / tài khoản (D1, hoặc binding gốc `RATE_LIMITER`) — Đợt D |
| `src/providers.js` | **Xác minh** Google ID token (JWKS, RS256) và chữ ký Game Center — Đợt D |
| `src/board_rules.js` | Cấu hình sanity check bảng xếp hạng (ghi đè bằng `BOARD_RULES_JSON`) — Đợt D |
| `src/analytics.js` | Analytics nhẹ: nhận lô sự kiện, cron gộp theo ngày — Đợt D |
| `src/admin.js` | Route quản trị chỉ đọc (`X-Admin-Token`) — Đợt D |
| `src/stats.js` | Percentile / phân bố dùng chung |
| `migrations/0001_init.sql` | Schema D1 |
| `migrations/0002_ratelimit_analytics.sql` | Bảng `rate_limits`, `analytics_events`, `analytics_daily` — Đợt D |
| `mutators.pool.json` | Bản JSON của pool, client chép nguyên văn sang `data/liveops/mutators.json` |
| `scripts/gen-pool.mjs` | Sinh lại `mutators.pool.json` từ `src/mutators.js` |
| `test/` | Test `node:test` trên mock D1 dựng bằng `node:sqlite` (chạy SQL thật) |

## Chạy test (không cần `npm i`, không cần mạng)

Cần Node ≥ 22.5 (đã thử với 22.14.0).

```bash
cd backend
npm test
# tương đương: node --experimental-sqlite --test "test/*.test.js"
```

Lưu ý: Node 22 không nhận thư mục cho `--test` (`node --test test/` báo lỗi), nên phải truyền glob như trên.

## Thiết lập & deploy (tài khoản mới; để cập nhật bản đang chạy chỉ cần hai lệnh cuối)

```bash
cd backend
npm i                                        # cài wrangler (devDependency)
npx wrangler login
npx wrangler d1 create aether-liveops        # in ra database_id → dán vào wrangler.toml
npx wrangler d1 migrations apply aether-liveops --local    # thử local
npx wrangler dev                             # http://localhost:8787
npx wrangler d1 migrations apply aether-liveops --remote   # áp schema lên D1 thật
npx wrangler deploy                          # → https://aether-liveops.<subdomain>.workers.dev
```

Hai cron đã khai báo trong `wrangler.toml`: `0 0 * * 1` (Thứ Hai 00:00 UTC, chia quà tuần) và `30 0 * * *` (hằng ngày: dọn bộ đếm rate limit, gộp analytics, xoá analytics thô > 30 ngày). Chạy thử local:
`npx wrangler dev --test-scheduled` rồi gọi `curl "http://localhost:8787/__scheduled?cron=0+0+*+*+1"`.

### Biến môi trường

| Tên | Loại | Mặc định | Ý nghĩa |
|---|---|---|---|
| `DB` | D1 binding | (bắt buộc) | Database `aether-liveops` |
| `CORS_ORIGIN` | `[vars]` | `*` | Giá trị `Access-Control-Allow-Origin` |
| `GOOGLE_CLIENT_ID` | `[vars]` | (trống) | OAuth client id (Web/server) của dự án Play Games; nhiều id cách nhau dấu phẩy. Trống → link Play Games trả 501 |
| `GOOGLE_JWKS_URL` | `[vars]` | `https://www.googleapis.com/oauth2/v3/certs` | Nơi tải khoá công khai Google (cache theo `max-age`, tải lại khi gặp `kid` lạ) |
| `GOOGLE_TOKEN_URL` | `[vars]` | `https://oauth2.googleapis.com/token` | Chỉ dùng khi client gửi `server_auth_code` |
| `GOOGLE_CLIENT_SECRET` | secret | (trống) | Chỉ cần cho luồng `server_auth_code` |
| `APPLE_BUNDLE_ID` | `[vars]` | (trống) | Bundle id iOS. Trống → link Game Center trả 501 |
| `APPLE_KEY_HOSTS` | `[vars]` | (trống = mọi `*.apple.com`) | Siết danh sách host được phép cho `public_key_url` |
| `GC_MAX_AGE_S` | `[vars]` | `600` | Tuổi tối đa của chữ ký Game Center |
| `BOARD_RULES_JSON` | `[vars]` | (trống) | Ghi đè sanity check, vd. `{"rift_week":{"min_duration_s":90}}` |
| `RATE_LIMITS_JSON` | `[vars]` | (trống) | Ghi đè luật rate limit theo nhóm |
| `RATE_LIMITER` | binding `ratelimit` | (không có) | Rate limiter gốc của Cloudflare cho luật theo IP |
| `ADMIN_TOKEN` | secret | (trống) | Bật `/api/admin/*` (≥ 16 ký tự). Trống → 404 |
| `ANALYTICS_SALT` | secret | (trống) | Muối cho hash tài khoản trong analytics |

Secret thì dùng `npx wrangler secret put <TÊN>`, còn khi chạy local thì ghi vào `.dev.vars` (đã có trong `.gitignore`).

## Client tìm base URL thế nào

- Client Godot gọi qua **một** client duy nhất là `prototype/net/net_client.gd`, hằng `BASE_URL`.
- Trỏ sang server khác (staging) mà không sửa code: đặt `[liveops] base_url` trong `project.godot`.
- Mất mạng thì mọi lời gọi thất bại êm, game vẫn chơi được bình thường.
- `data` của cloud save là `{"gz": "<base64 của JSON nén gzip>"}`; client vẫn đọc được bản không nén.

## API

Mọi request/response là JSON. Mọi đường dẫn nằm dưới `/api`.

- Thành công: `{"ok": true, ...}`.
- Lỗi: `{"ok": false, "error": "<code>"}` với HTTP 4xx/5xx. Không bao giờ trả stack trace.
- Header: `Authorization: Bearer <session_token>`.

| Method + path | Xác thực | Body / query | Response |
|---|---|---|---|
| `POST /api/auth/device` | không | `{device_id, platform: "android"\|"ios"\|"pc"}` | `{ok, account_id, session_token, recovery_code}` |
| `POST /api/auth/recover` | không (*) | `{recovery_code, device_id}` | `{ok, account_id, session_token}` · 404 `not_found` |
| `POST /api/auth/link` | bắt buộc | Play Games: `{provider:"play_games", id_token}` hoặc `{provider, server_auth_code}` · Game Center: `{provider:"game_center", player_id, public_key_url, signature, salt, timestamp}` (base64, timestamp ms) | `{ok}` · 409 `already_linked` · 401 `provider_invalid` · 501 `provider_not_configured` · 503 `provider_unavailable` |
| `GET /api/save?slot=N` | bắt buộc | `slot` 0..15 | `{ok, slot, updated_at, data}` hoặc `{ok, slot, updated_at: 0, data: null}` |
| `POST /api/save` | bắt buộc | `{slot, updated_at, base_updated_at, data}` | `{ok, updated_at}` · 409 `{ok:false, error:"conflict", server_updated_at, server_data}` · 413 `too_large` |
| `DELETE /api/account` | bắt buộc | — | `{ok}` |
| `GET /api/mutator/current` | không (*) | — | `{ok, week_id, seed, rules: [A, B], ends_at}` |
| `POST /api/leaderboard/submit` | bắt buộc | `{board: "rift_week"\|"spire", class_id, score, duration_s, level, power}` (+ `name` tuỳ chọn) | `{ok, rank, percentile}` · 422 `rejected` |
| `GET /api/leaderboard/:board/:class_id?week=` | tuỳ chọn | `week` = `"2026-W52"` (mặc định tuần hiện tại) | `{ok, week_id, entries: [{rank, name, score, level}], me: {rank, percentile} \| null}` |
| `POST /api/ghost/upload` | bắt buộc | `{class_id, level, power, snapshot}` (snapshot ≤ 16 KB) | `{ok}` · 413 `too_large` |
| `GET /api/ghost/match?power=&class_id=` | bắt buộc | — | `{ok, ghost: {account_hash, name, class_id, level, power, snapshot} \| null}` |
| `GET /api/mail` | bắt buộc | — | `{ok, mail: [{id, title, body, rewards: [{id, qty}], created_at, meta}]}` |
| `POST /api/mail/claim` | bắt buộc | `{id}` | `{ok, rewards}` · 404 `not_found` · 409 `already_claimed` |
| `GET /api/season/current` | không (*) | — | `{ok, season_id, starts_at, ends_at}` |
| `POST /api/analytics/batch` | bắt buộc | `{events: [{name, t, props}]}` (≤ 50 sự kiện, ≤ 32 KB) | `{ok, accepted, dropped}` · 413 `too_many_events` / `too_large` |
| `GET /api/admin/leaderboard/stats?board=&week=&class_id=` | `X-Admin-Token` | `board` bắt buộc, `week`/`class_id` tuỳ chọn | `{ok, board, week_id, count, rules, score, duration_s, level, power, cap_ratio, by_class}`; mỗi phân bố có `n, min, p1, p5, p10, p25, p50, p75, p90, p95, p99, max, mean` |
| `GET /api/admin/analytics/daily?from=&to=` | `X-Admin-Token` | ngày `YYYY-MM-DD` (mặc định 14 ngày gần nhất) | `{ok, from, to, rows: [{day, name, count, uniques, aggregates}]}` |

(*) Contract ghi "mọi request trừ `auth/device` đều gửi Bearer". Client cứ gửi bình thường. Server chỉ **không bắt buộc** header ở các route này: khôi phục là lúc người chơi mất phiên, còn mutator/season là dữ liệu công khai. Nhờ vậy token hết hạn không chặn được dữ liệu offline-fallback.

### Mã lỗi

| HTTP | `error` | Khi nào |
|---|---|---|
| 400 | `bad_json` | Body không phải JSON object |
| 400 | `bad_request` | Thiếu hoặc sai field; kèm `field` |
| 401 | `unauthorized` | Thiếu, sai hoặc hết hạn token. Client nên gọi lại `auth/device` |
| 404 | `not_found` | Route không tồn tại, sai mã khôi phục, hoặc thư không phải của mình |
| 405 | `method_not_allowed` | Đúng path nhưng sai method |
| 401 | `provider_invalid` | Token/chữ ký provider không hợp lệ; kèm `reason`: `malformed`, `alg`, `unknown_kid`, `bad_signature`, `iss`, `aud`, `expired`, `iat`, `sub`, `bad_code`, `no_id_token`, `key_url`, `future`, `cert_expired` |
| 403 | `forbidden` | Sai `X-Admin-Token` |
| 409 | `conflict` | Save trên server mới hơn `base_updated_at` |
| 409 | `already_linked` / `already_claimed` | Provider đã gắn tài khoản khác / thư đã nhận |
| 413 | `too_large` | Body > 256 KB hoặc snapshot > 16 KB |
| 422 | `rejected` | Điểm không qua sanity check; kèm `reason`: `too_fast`, `too_slow` hoặc `score_cap` |
| 429 | `rate_limited` | Vượt giới hạn; kèm `retry_after` (giây) và header `Retry-After` |
| 500 | `internal` | Lỗi bất ngờ (chỉ ghi `message` vào log Worker) |
| 501 | `provider_not_configured` | Server chưa đặt `GOOGLE_CLIENT_ID` / `APPLE_BUNDLE_ID` (hoặc `GOOGLE_CLIENT_SECRET` cho `server_auth_code`) |
| 503 | `provider_unavailable` | Không tải được JWKS Google / khoá Apple |

### Chi tiết hành vi

- **Phiên**:
  - token là 32 byte ngẫu nhiên dạng hex (64 ký tự);
  - DB chỉ lưu SHA-256 của token, và cũng chỉ lưu hash của `device_id`;
  - hạn 180 ngày, tự gia hạn khi còn dưới 90 ngày.
- **Mã khôi phục**:
  - 8 ký tự `[A-HJ-NP-Z2-9]`, duy nhất, tạo một lần khi lập tài khoản;
  - `auth/device` trên cùng thiết bị luôn trả lại đúng mã đó;
  - `recover` chấp nhận chữ thường, dấu cách và gạch nối.
- **Save**:
  - nếu `server.updated_at > base_updated_at` thì trả 409;
  - `updated_at` được lưu là `max(updated_at client, updated_at cũ + 1)` để luôn tăng. Client dùng giá trị trả về làm `base_updated_at` cho lần sau;
  - ghi có điều kiện ở mức SQL, nên hai request chen nhau cũng không ghi đè lẫn nhau;
  - chỉ đọc/ghi được save của chính tài khoản trong token.
- **Đột biến tuần**:
  - `A = (iso_year*53 + iso_week) % N`;
  - `B = (iso_year*53 + iso_week + 7) % N`, nếu `B == A` thì lấy `(B+1) % N`;
  - `seed = iso_year*100 + iso_week`;
  - `ends_at` = Thứ Hai 00:00 UTC tuần sau.
  - Ví dụ với pool 10 phần tử hiện tại:

    | Tuần | Luật |
    |---|---|
    | `2026-W52` | `fire_x25` + `blessing_plus` |
    | `2026-W53` | `enemy_explode` + `glass_cannon` |
    | `2027-W01` | `vampiric_only` + `elemental_storm` |
- **Bảng xếp hạng**:
  - thứ tự: `score` giảm dần, rồi `duration_s` tăng dần, rồi thời điểm đạt;
  - mỗi tài khoản giữ thành tích tốt nhất mỗi tuần, cho mỗi bảng và mỗi lớp;
  - `percentile` = **"Top X%"** = `rank / total * 100`, làm tròn 2 chữ số. **Càng nhỏ càng giỏi**: `1.82` nghĩa là Top 1.82%;
  - `name` lấy từ field tuỳ chọn `name`, nếu không có thì lấy tên trong snapshot ghost gần nhất, nếu vẫn không có thì là `"Lữ Khách XXXX"`.
- **Sanity check** (mặc định trong `src/board_rules.js`, ghi đè từng field bằng `BOARD_RULES_JSON`; xem phân bố thật qua `GET /api/admin/leaderboard/stats` rồi chỉnh — `cap_ratio` gần 1 nghĩa là trần sát người chơi thật, `duration_s.p1` gợi ý `min_duration_s`):

  | Bảng | `duration_s` tối thiểu | `duration_s` tối đa | Trần điểm |
  |---|---|---|---|
  | `rift_week` | 60 | 14 400 | `min(10 000 000, 5000 + level×1000 + power×2)` |
  | `spire` | 20 | 21 600 | `min(100, 10 + level×2 + power×0.01)` (tầng) |

  `level` phải trong 1..200, `power` trong 0..10 000 000.
- **Ghost**:
  - một snapshot cho mỗi (tài khoản, lớp), upload lại thì ghi đè;
  - ghép bóng ma có power gần nhất trong `[power×0.85, power×1.15]`, không bao giờ là của chính mình;
  - ưu tiên cùng `class_id`; nếu lớp đó không có ai trong khoảng thì lấy lớp bất kỳ;
  - `account_hash` là 16 hex, không lộ `account_id`;
  - cron xoá ghost không cập nhật trong 60 ngày.
- **Quà tuần (cron)**:
  - chốt tuần vừa kết thúc cho từng (bảng, lớp);
  - bậc quà tính theo `cutoff = max(1, ceil(total × pct))`, nên hạng 1 luôn được Top 1%;
  - `dedupe_key` UNIQUE nên chạy lại cron không gửi trùng;
  - phần thưởng theo bậc:

    | Bậc | Phần thưởng |
    |---|---|
    | Top 1% | `avatar_frame_top1`, `aura_top1`, `stone_affix_lock` ×5 |
    | Top 5% | `avatar_frame_top5`, `aura_top5`, `stone_affix_lock` ×3 |
    | Top 10% | `avatar_frame_top10`, `stone_affix_lock` ×2 |
    | Top 50% | `stone_affix_lock` ×1 |
  - Mỗi thư có thêm `meta = {kind:"leaderboard", week_id, board, class_id, tier, rank, total}`, để client tự dịch tiêu đề và nội dung (title/body từ server là tiếng Việt).
- **Mùa**: mặc định `"S" + floor((now − 1767225600) / 2592000)`, khớp với cách tính offline của client. Thêm một dòng vào bảng `season` để ghi đè.

## Rate limit (Đợt D)

Cửa sổ cố định (fixed window), bộ đếm trong D1 (`rate_limits`, khoá là hash 16 hex của IP/tài khoản, không lưu IP gốc).
Luật theo IP (header `CF-Connecting-IP`) được kiểm **trước** khi xác thực; luật theo tài khoản kiểm **sau**.
Không có `CF-Connecting-IP` (chỉ khi chạy local/test) thì bỏ qua luật IP. Vượt → 429 `{ok:false, error:"rate_limited", retry_after}` + header `Retry-After`.

| Nhóm | Route | Theo IP | Theo tài khoản |
|---|---|---|---|
| `auth` | `auth/device`, `auth/recover` | 10/phút | — |
| `auth_link` | `auth/link` | 10/phút | 10/giờ |
| `save_write` | `POST /api/save` | 60/phút | 6/phút |
| `lb_submit` | `leaderboard/submit` | 120/phút | 20/giờ |
| `ghost_upload` | `ghost/upload` | 60/phút | 5/ngày |
| `analytics` | `analytics/batch` | 120/phút | 90/giờ |
| `write_misc` | `mail/claim`, `DELETE /api/account` | 60/phút | 30/phút |
| `read` | mọi GET công khai/đọc | 300/phút | — |
| `admin` | `/api/admin/*` | 30/phút | — |

- Hằng số ở `RATE_LIMITS` trong `src/ratelimit.js`; ghi đè bằng `RATE_LIMITS_JSON` (nhóm có trong JSON thay hẳn luật mặc định của nhóm đó).
- Có binding `RATE_LIMITER` (Cloudflare Rate Limiting) thì luật IP có cửa sổ ≤ 60 s đi qua binding (ngưỡng của binding áp cho mọi nhóm, khoá tách theo nhóm); binding lỗi → tự về D1. Luật tài khoản (giờ/ngày) luôn dùng D1.
- Mỗi request có luật sẽ thêm 1–2 lệnh ghi D1. Nếu chi phí ghi D1 thành vấn đề, bật binding gốc để bỏ phần ghi cho luật IP.
- Cron hằng ngày xoá bộ đếm đã hết cửa sổ.
- Nên thêm WAF/Rate Limiting rule ở Cloudflare dashboard cho lớp ngoài cùng (chặn trước khi tới Worker).

## Xác minh provider (Đợt D)

`POST /api/auth/link` **không còn tin `provider_id`** do client gửi:
- **Play Games**: client gửi `id_token` (JWT Google) — hoặc `server_auth_code`, server đổi lấy `id_token` ở token endpoint (cần `GOOGLE_CLIENT_SECRET`, và client phải xin scope `openid`). Server kiểm RS256 với JWKS của Google (cache, tự tải lại khi gặp `kid` mới), `iss ∈ {https://accounts.google.com, accounts.google.com}`, `aud ∈ GOOGLE_CLIENT_ID`, `exp` (lệch đồng hồ 60 s). `provider_id = sub`.
- **Game Center**: client gửi kết quả `fetchItems(forIdentityVerificationSignature:)` (`player_id` = teamPlayerID, `public_key_url`, `signature`, `salt` base64, `timestamp` ms). Server chỉ tải khoá từ `https://*.apple.com` (không port, không user/pass; siết thêm bằng `APPLE_KEY_HOSTS`), kiểm hạn chứng chỉ, kiểm RSA PKCS#1 v1.5 SHA-256 trên `player_id ‖ APPLE_BUNDLE_ID ‖ timestamp (UInt64 BE) ‖ salt`, và từ chối chữ ký cũ hơn `GC_MAX_AGE_S` (600 s). `bundle_id` lấy từ env, không lấy từ client.
- Thiếu cấu hình → 501 `provider_not_configured`.

**Còn cần thông tin thật trước khi bật:**
- [ ] `GOOGLE_CLIENT_ID` thật (OAuth client loại Web của dự án Google Cloud gắn với Play Games Services) và, nếu dùng `server_auth_code`, `GOOGLE_CLIENT_SECRET` + `GOOGLE_REDIRECT_URI` (thường rỗng với PGS).
- [ ] `APPLE_BUNDLE_ID` thật; bật Game Center trong App Store Connect.
- [ ] Plugin Godot phía client để lấy `id_token`/`server_auth_code` (Android) và chữ ký identity (iOS). Client hiện **chưa** gọi `auth/link`.
- [ ] Test hiện dùng khoá RSA sinh tại chỗ và `fetch` giả; chưa từng thử với token Google / chữ ký Apple thật. Nên thử một lần trên `wrangler dev` với thiết bị thật.
- [ ] Giới hạn đã biết: chưa kiểm chuỗi chứng chỉ Apple tới Apple Root CA (chỉ dựa vào TLS + domain `*.apple.com` + hạn chứng chỉ). Apple đã khuyến nghị chuyển sang `fetchItems` (iOS 13.5+) — đúng dạng dữ liệu server đang kiểm.

## Analytics nhẹ (Đợt D)

- `POST /api/analytics/batch`: tối đa 50 sự kiện / 32 KB mỗi lô. Tên không nằm trong danh sách cho phép bị bỏ (đếm vào `dropped`), prop lạ bị bỏ, chuỗi cắt 48 ký tự, `t` lệch quá 30 ngày trước / 1 giờ sau thì dùng giờ server.

  | Sự kiện | Prop |
  |---|---|
  | `session_start` | — |
  | `tutorial_stage` | `stage` (số/chuỗi) |
  | `rift_run_end` | `rooms`, `duration_s`, `weekly` (bool), `completed` (bool) |
  | `spire_floor` | `floor` |
  | `season_level` | `level` |
  | `dungeon_clear` | `difficulty` (số/chuỗi) |
  | `village_upgrade` | `building` (chuỗi), `level` |
  | `purchase_stub_tapped` | `product` (chuỗi) |
- Lưu thô vào `analytics_events` (hash tài khoản, ngày UTC, tên, props JSON). Cron hằng ngày gộp vào `analytics_daily` (`count`, `uniques`, và với mỗi prop số `{avg, p50, p90, max}`, prop bool → `<prop>_true`), rồi xoá dữ liệu thô > 30 ngày. Xem qua `GET /api/admin/analytics/daily`.
- Client (`prototype/net/liveops.gd` → `track(name, props)`): hàng chờ tối đa 200 sự kiện lưu ở tài khoản, gửi lô tối đa 1 lần / 60 s và lúc thoát; BASE_URL rỗng thì chỉ giữ hàng chờ, không gửi request nào; người chơi tắt được bằng công tắc "Gửi dữ liệu sử dụng ẩn danh" trong bảng Tài khoản (`analytics_enabled`, mặc định tắt, hỏi một lần ở menu chính). Tắt → xoá hàng chờ và không ghi thêm.

### Ghi chú quyền riêng tư cho analytics
- Không lưu `account_id`, `device_id`, IP, vị trí, định danh quảng cáo hay văn bản tự do. Chỉ lưu `account_hash` = 16 hex đầu của SHA-256(`ANALYTICS_SALT` + account_id), ngày, tên sự kiện và vài số liệu gameplay.
- Dữ liệu thô tự xoá sau 30 ngày; bảng tổng hợp chỉ có số đếm theo ngày, không gắn với người chơi.
- `DELETE /api/account` xoá luôn sự kiện thô của tài khoản (server tính lại hash).
- Privacy Policy và form Data safety (Google Play) / App Privacy (App Store) cần khai báo "Usage data / Product interaction — không liên kết danh tính, dùng cho analytics", kèm công tắc tắt trong game.

## Quyền riêng tư & xoá tài khoản (yêu cầu Apple / Google)

- Dữ liệu lưu:
  - `account_id` ngẫu nhiên;
  - hash của device_id và token;
  - mã khôi phục;
  - ID Game Center / Play Games nếu người chơi liên kết;
  - save game;
  - điểm xếp hạng;
  - snapshot ghost (gồm tên hiển thị);
  - thư.
- Không lưu email, IP, vị trí hay định danh quảng cáo. (Bộ đếm rate limit chỉ giữ hash IP trong thời gian cửa sổ, tối đa 1 ngày.)
- `DELETE /api/account` xoá **toàn bộ** các hàng của tài khoản trong mọi bảng: `saves`, `leaderboard`, `ghosts`, `mail`, `devices`, `sessions`, `accounts`. Việc xoá chạy trong một batch, có hiệu lực ngay, và token cũ bị vô hiệu.
  - App Store (Guideline 5.1.1(v)) và Google Play (Data deletion) yêu cầu có tính năng này. Client phải có nút "Xoá tài khoản" gọi endpoint này.
  - Privacy Policy: `GET /privacy` (`?lang=vi|en`, nội dung ở `src/privacy.js`). Thêm loại dữ liệu mới, SDK, quảng cáo hay mua hàng thì phải sửa trang này trước. Tên nhà phát hành và email: `PUBLISHER_NAME`, `PRIVACY_CONTACT` trong `wrangler.toml`.
- Backup D1 (Time Travel) có thể còn giữ dữ liệu đã xoá tới 30 ngày. Nên ghi điều này vào Privacy Policy.

## Việc còn lại trước khi lên store

- [ ] Tạo tài khoản Cloudflare, `wrangler d1 create`, điền `database_id`, apply migrations, deploy.
- [ ] Đặt base URL trong client.
- [x] Xác minh chữ ký Game Center / Play Games ở server (Đợt D) — cần điền `GOOGLE_CLIENT_ID` / `APPLE_BUNDLE_ID` thật, xem mục "Xác minh provider".
- [x] Rate limit trong Worker (Đợt D). (Tuỳ chọn) thêm WAF / binding `RATE_LIMITER`.
- [ ] Đặt `ADMIN_TOKEN`, xem `/api/admin/leaderboard/stats` sau Soft Launch rồi chỉnh `BOARD_RULES_JSON`.
