# Chronicles of Aether — Backend Async LiveOps (Đợt C2)

> ⚠️ **CHƯA DEPLOY.** Backend này chưa từng được triển khai lên Cloudflare: chưa có tài khoản, token hay database thật.
> `wrangler.toml` vẫn để `database_id = "REPLACE_ME"`. Client mặc định **không gọi mạng** cho tới khi bạn đặt base URL.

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
| `migrations/0001_init.sql` | Schema D1 |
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

## Thiết lập & deploy (khi đã có tài khoản Cloudflare)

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

Cron `0 0 * * 1` (Thứ Hai 00:00 UTC) đã khai báo trong `wrangler.toml`. Chạy thử local:
`npx wrangler dev --test-scheduled` rồi gọi `curl "http://localhost:8787/__scheduled?cron=0+0+*+*+1"`.

### Biến môi trường

| Tên | Loại | Mặc định | Ý nghĩa |
|---|---|---|---|
| `DB` | D1 binding | (bắt buộc) | Database `aether-liveops` |
| `CORS_ORIGIN` | `[vars]` | `*` | Giá trị `Access-Control-Allow-Origin` |

Không có secret nào. Nếu sau này thêm (ví dụ khoá xác minh Game Center/Play Games) thì dùng `npx wrangler secret put <TÊN>`, còn khi chạy local thì ghi vào `.dev.vars` (đã có trong `.gitignore`).

## Client tìm base URL thế nào

- Client Godot gọi qua **một** client duy nhất là `prototype/net/net_client.gd` (do agent netclient phụ trách).
- Base URL lấy từ `ProjectSettings` hoặc một hằng số, **mặc định RỖNG**. Bản build mặc định vì vậy không gửi request nào, mọi lời gọi trả ngay `{ok:false, offline:true}` và game chạy offline 100%.
- Sau khi deploy, người dùng đặt base URL thành `https://aether-liveops.<subdomain>.workers.dev` (không có `/` ở cuối). Client tự nối thêm `/api/...`.

## API

Mọi request/response là JSON. Mọi đường dẫn nằm dưới `/api`.

- Thành công: `{"ok": true, ...}`.
- Lỗi: `{"ok": false, "error": "<code>"}` với HTTP 4xx/5xx. Không bao giờ trả stack trace.
- Header: `Authorization: Bearer <session_token>`.

| Method + path | Xác thực | Body / query | Response |
|---|---|---|---|
| `POST /api/auth/device` | không | `{device_id, platform: "android"\|"ios"\|"pc"}` | `{ok, account_id, session_token, recovery_code}` |
| `POST /api/auth/recover` | không (*) | `{recovery_code, device_id}` | `{ok, account_id, session_token}` · 404 `not_found` |
| `POST /api/auth/link` | bắt buộc | `{provider: "game_center"\|"play_games", provider_id}` | `{ok}` · 409 `already_linked` |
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

(*) Contract ghi "mọi request trừ `auth/device` đều gửi Bearer". Client cứ gửi bình thường. Server chỉ **không bắt buộc** header ở các route này: khôi phục là lúc người chơi mất phiên, còn mutator/season là dữ liệu công khai. Nhờ vậy token hết hạn không chặn được dữ liệu offline-fallback.

### Mã lỗi

| HTTP | `error` | Khi nào |
|---|---|---|
| 400 | `bad_json` | Body không phải JSON object |
| 400 | `bad_request` | Thiếu hoặc sai field; kèm `field` |
| 401 | `unauthorized` | Thiếu, sai hoặc hết hạn token. Client nên gọi lại `auth/device` |
| 404 | `not_found` | Route không tồn tại, sai mã khôi phục, hoặc thư không phải của mình |
| 405 | `method_not_allowed` | Đúng path nhưng sai method |
| 409 | `conflict` | Save trên server mới hơn `base_updated_at` |
| 409 | `already_linked` / `already_claimed` | Provider đã gắn tài khoản khác / thư đã nhận |
| 413 | `too_large` | Body > 256 KB hoặc snapshot > 16 KB |
| 422 | `rejected` | Điểm không qua sanity check; kèm `reason`: `too_fast`, `too_slow` hoặc `score_cap` |
| 500 | `internal` | Lỗi bất ngờ (chỉ ghi `message` vào log Worker) |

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
- **Sanity check** (hằng số `BOARD_RULES` trong `src/leaderboard.js`, chỉnh sau Soft Launch):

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
- Không lưu email, IP, vị trí hay định danh quảng cáo.
- `DELETE /api/account` xoá **toàn bộ** các hàng của tài khoản trong mọi bảng: `saves`, `leaderboard`, `ghosts`, `mail`, `devices`, `sessions`, `accounts`. Việc xoá chạy trong một batch, có hiệu lực ngay, và token cũ bị vô hiệu.
  - App Store (Guideline 5.1.1(v)) và Google Play (Data deletion) yêu cầu có tính năng này. Client phải có nút "Xoá tài khoản" gọi endpoint này.
  - Privacy Policy URL cần mô tả các dữ liệu trên.
- Backup D1 (Time Travel) có thể còn giữ dữ liệu đã xoá tới 30 ngày. Nên ghi điều này vào Privacy Policy.

## Việc còn lại trước khi lên store

- [ ] Tạo tài khoản Cloudflare, `wrangler d1 create`, điền `database_id`, apply migrations, deploy.
- [ ] Đặt base URL trong client.
- [ ] (Tuỳ chọn) Xác minh chữ ký Game Center / Play Games ở server. Hiện `auth/link` tin `provider_id` client gửi lên.
- [ ] (Tuỳ chọn) Rate limit (Cloudflare WAF / Rate Limiting rules) cho `/api/auth/*`.
- [ ] Chỉnh `BOARD_RULES` theo dữ liệu điểm thật.
