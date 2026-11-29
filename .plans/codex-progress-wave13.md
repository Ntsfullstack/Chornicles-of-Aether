# Codex đợt 13 — tiến độ

- [x] Đọc task và handoff, sao lưu file trước khi sửa.
- [x] A. Bảng tên quái và test `tools/enemy_nameplate_test.gd`.
- [x] B. Bộ chiêu Orc, đối chiếu vũ khí, tool review và test `tools/enemy_weapon_skill_test.gd`.
- [x] C1. Gộp hai cụm đồ ăn làng vào một surface MultiMesh, tắt bóng đổ và rút tầm hiển thị batch nhỏ. Kiểm đếm hình học ở góc quảng trường giảm từ 51 xuống 50 surface. Từ mốc 154 draw call của Wave 12, riêng việc gộp hai cụm cho ước tính khoảng 153, chưa xác nhận đạt mục tiêu ≤140.
- [x] C2. Đổi tên 70 recipe RPG theo bậc gỗ/đồng/sắt/bạc/vàng/tinh thể/Aether, giữ nguyên id.
- [x] C3. Chỉnh vật liệu biển R2 sang xanh ngọc, giảm refraction tím, thêm shelf màu nông góc tây-bắc và shot `08_bai_nong_tay_bac`.
- [x] Chạy toàn bộ test cuối, ghi kết quả vào `.plans/codex-result-wave13.md`.

## Bảng đối chiếu archetype -> vũ khí -> chiêu

Nguồn kiểm tra là `data/enemies/archetypes.json` và `data/enemies/skills.json`, test `enemy_weapon_skill_test` xác nhận 34 archetype và 44 cặp skill.

- bone_grunt -> blade -> bone_double_chop
- bone_guard -> mace + shield -> guard_counter
- bone_rogue -> scythe -> shadow_backstab
- bone_mage -> staff -> bone_throw
- aether_mote -> magic -> mote_healing_ray, mote_light_ray
- stone_sentinel -> unarmed -> sentinel_pillars
- bone_fire -> mace -> ember_cleave
- bone_frost -> staff -> ice_orb
- bone_storm -> blade + shield -> thunder_dash
- bone_crossbow -> crossbow -> crossbow_bolt
- bone_bomber -> bomb -> exploder_blast
- bone_giant -> unarmed -> giant_stomp
- bone_necromancer -> staff -> summon_minions, necromancer_drain
- bone_swarm -> axe -> swarm_bite
- bandit_axe -> axe -> combo_slash
- bandit_archer -> crossbow -> bandit_arrow
- bandit_knife -> dagger -> knife_throw
- cultist -> spellbook -> support_pulse, hex_bolt
- fallen_knight -> greatsword + shield -> shield_crush, fallen_skyblade
- bandit_captain -> axe + shield -> captain_rally, captain_sweep
- forest_wolf -> fangs -> wolf_howl, wolf_pounce
- mist_fox -> fangs -> fox_snap
- wild_bull -> horns -> bull_stampede
- imp_ember -> magic -> imp_fireball
- puglin -> fangs -> puglin_bites
- orc_chief -> axe + shield -> orc_shield_bash, orc_axe_cleave, orc_triple_slam, orc_shield_guard
- mist_wraith -> magic -> wraith_drain
- slime_fire -> gel -> slime_magma_drop
- slime_water -> gel -> slime_tidal_splash
- slime_earth -> gel -> slime_gravel_burst
- slime_wood -> gel -> slime_spore_pool
- slime_metal -> gel -> slime_spike_fan
- coast_drowned -> staff -> drowned_vortex
- coast_captain -> axe + shield -> captain_anchor, captain_tidecut
