# Prompt video AI (Muse) — Chronicles of Aether, khung dọc 9:16

Cách dùng: mỗi clip là **một lần tạo video** trên Muse, tỉ lệ **9:16**, dài 5–8 giây, chế độ image-to-video với
ảnh **khung đầu** ghi ở từng clip (trong `muse_kit/art_vertical/` và `muse_kit/screenshots_vertical/`).
Dán prompt tiếng Anh nguyên văn, **cộng thêm khối STYLE** ở cuối và **NEGATIVE** vào ô prompt phủ định.
Ghép 8 clip theo thứ tự dưới đây được video ~45 giây; bản 15 giây dùng clip 1 → 5 → 7 → 8.

---

## Prompt một lần (nếu Muse cho tạo cả video từ một prompt)

> Vertical 9:16 fantasy game trailer, about 45 seconds, for "Chronicles of Aether", an offline open-world
> action RPG for mobile. Opening: a glowing Aether crystal tower floating above a sea of clouds, blue energy
> rings spinning around it; dark purple corruption cracks the tower and the light fades. A falling star streaks
> over a quiet lakeside village at night and crashes into a misty forest, leaving glowing blue crystals. A
> hooded traveler in a teal-green cloak wakes up beside the crystals, a blue shard glowing in an open palm.
> Gameplay montage in chibi low-poly style: the small hooded hero walks out of a cozy village, crosses a wooden
> bridge over a bright river, fights skeletons and cultists in a foggy swamp with glowing sword slashes and
> magic bursts, walks a path through a purple forest of giant glowing mushrooms, through snowy hills with a
> frozen village, onto a sunny pirate island with palm trees and a docked ship. Climax: a giant ancient red
> dragon opens its eyes inside a volcano, spreads its wings and breathes fire toward the camera. Ending: the
> traveler with a lantern overlooks a lighthouse harbor at golden sunset, floating islands and Aether ribbons
> in the sky, empty space at the top for the title.
> [STYLE]

---

## STYLE (thêm vào cuối mọi prompt)

> Vertical 9:16 composition, subject centered with headroom for text. Stylized low-poly 3D fantasy game art:
> chibi characters with big heads, smooth rounded shapes, toon shading with thin dark outlines, bright warm
> saturated colors, soft volumetric light, glowing blue Aether crystals and floating particles, cozy and
> magical mood. Smooth cinematic camera motion, 24 fps, high detail, consistent with the reference image.

## NEGATIVE

> photorealistic, realistic humans, anime 2D, flat cartoon, horizontal letterbox, black bars, text, subtitles,
> watermark, logo, UI, extra limbs, deformed faces, gore, blurry, flicker, style change

---

## 8 clip (thứ tự ghép)

### Clip 1 — Hook: rồng thức giấc (0–4s)
Khung đầu: không (text-to-video), hoặc `bosses/highland_ancient_dragon.png`
> Inside a glowing volcanic crater, a giant ancient red dragon with curved horns opens its burning orange eyes,
> lifts its head, unfurls huge wings and roars; embers and ash swirl upward. Fast low-angle push-in, the dragon
> breathes a stream of fire straight at the camera, the frame fills with bright flame. [STYLE]

### Clip 2 — Aether lụi tàn (4–10s)
Khung đầu: `art_vertical/intro_01_9x16.png` → (nếu Muse cho khung cuối) `art_vertical/intro_02_9x16.png`
> A stone lighthouse tower with a giant blue Aether crystal on top floats above a sea of clouds, glowing blue
> rings slowly orbit it, small airships drift by. Then dark purple smoke tendrils crawl up the tower, cracks
> spread through the stone and the crystal light flickers and dims. Slow upward crane. [STYLE]
Chữ: **"Aether is fading…"**

### Clip 3 — Ngôi sao rơi (10–15s)
Khung đầu: `art_vertical/intro_03_9x16.png`
> Night sky full of stars above a calm lake and a small village with warm windows. A bright falling star streaks
> diagonally across the sky, leaving a sparkling trail, its reflection running across the water. It
> disappears behind the forest with a soft blue flash. Camera slowly tilts down to the village. [STYLE]

### Clip 4 — Lữ khách thức tỉnh (15–21s)
Khung đầu: `art_vertical/intro_06_9x16.png`
> A hooded traveler in a teal-green cloak lies on dark forest ground among small glowing blue crystals. The
> traveler's fingers twitch, an open palm lights up with a blue Aether shard, and the traveler slowly rises. Fireflies
> drift, a lantern glows warm at the edge. Slow push-in from low angle. [STYLE]
Chữ: **"One traveler. One calling."**

### Clip 5 — Chiến đấu (21–28s)
Khung đầu: `screenshots_vertical/12_combat_swamp.png`
> Top-down three-quarter view of a foggy swamp. The small chibi hero in a teal hooded cloak dashes forward and
> slashes a glowing sword arc at skeleton cultists, dodges with a quick roll, then casts a burst of fire that
> knocks enemies back; hit sparks and floating damage numbers pop up. Energetic action, camera follows the
> hero smoothly. [STYLE]
Chữ: **"Real-time action combat"**

### Clip 6 — Thế giới mở (28–36s)
Ghép 4 clip ngắn ~2 giây, mỗi clip một khung đầu:
`screenshots_vertical/02_forest.png`, `05_glowcap_woods.png`, `07_northwind_snowfields.png`, `08_pirate_isles.png`
> The small chibi hero in a teal hooded cloak walks forward along the path, the world gently alive around him:
> grass and leaves sway, water ripples, particles drift (spores / snowflakes / sea sparkle to match the scene).
> Slow forward tracking shot from behind and above. [STYLE]
Chữ: **"9 lands. One open world."**

### Clip 7 — Boss (36–40s)
Khung đầu lần lượt: `bosses/swamp_root_mother.png`, `mushroom_queen.png`, `snow_yeti_king.png`, `isles_kraken.png`
(mỗi con ~1 giây)
> The boss creature comes alive: it roars, raises its arms or tentacles and charges up a glowing attack, dust
> and particles burst around it. Quick punch-in zoom. [STYLE]
Chữ: **"Defeat living legends"**

### Clip 8 — Kết + logo (40–45s)
Khung đầu: `art_vertical/menu_art_9x16.png`
> The hooded traveler with a lantern stands on a grassy cliff, looking over a golden harbor town with a
> lighthouse beam sweeping, a sailing ship, floating islands with waterfalls and blue Aether ribbons swirling in
> the sunset sky. Slow camera rise, leaving the top third of the frame calm and empty for the title. [STYLE]
Chữ: **"Chronicles of Aether"** + **"Play offline. No gacha."** + icon `logo/app_icon_1024.png`

---

## Lưu ý
- Clip nào lệch phong cách (ra tả thực / anime): tạo lại với cùng khung đầu, giảm độ "creativity/motion".
- Không để AI tự viết chữ lên video — chèn chữ khi ghép (font serif cổ điển, chữ kem viền tối).
- Video AI chỉ dùng cho mạng xã hội/website. Video trên App Store / Google Play phải quay thật trong game.
