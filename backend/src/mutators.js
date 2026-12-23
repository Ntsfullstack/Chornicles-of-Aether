// Thử Thách Đột Biến Tuần. POOL phải GIỐNG HỆT (cùng thứ tự) `backend/mutators.pool.json`
// và `data/liveops/mutators.json` của client. Sửa ở đây rồi chạy `npm run gen:pool`;
// test `mutators.test.js` sẽ báo lỗi nếu hai bản lệch nhau.
//
// Effect key hợp lệ (contract): fire_damage_mult, ice_damage_mult, lightning_damage_mult,
// enemy_explode_on_death (bool), no_regular_heal (bool), lifesteal_mult, enemy_speed_mult,
// enemy_hp_mult, player_damage_mult, blessing_offers (int).

import { isoWeekOf, formatWeekId, weekEndsAt } from './week.js';

export const ALLOWED_EFFECT_KEYS = Object.freeze({
  fire_damage_mult: 'number',
  ice_damage_mult: 'number',
  lightning_damage_mult: 'number',
  enemy_explode_on_death: 'boolean',
  no_regular_heal: 'boolean',
  lifesteal_mult: 'number',
  enemy_speed_mult: 'number',
  enemy_hp_mult: 'number',
  player_damage_mult: 'number',
  blessing_offers: 'int',
});

export const MUTATOR_POOL = [
  {
    id: 'fire_x25',
    name: 'Hỏa Bạo x2.5',
    desc: 'Mọi sát thương Hỏa của bạn tăng gấp 2.5 lần.',
    effects: { fire_damage_mult: 2.5 },
  },
  {
    id: 'enemy_explode',
    name: 'Quái Tự Nổ',
    desc: 'Quái phát nổ khi gục ngã, gây sát thương lên mọi thứ xung quanh. Đừng đứng quá gần!',
    effects: { enemy_explode_on_death: true },
  },
  {
    id: 'vampiric_only',
    name: 'Cấm Hồi Máu Thường — Hút Máu x3',
    desc: 'Bình máu và hồi máu thường mất tác dụng, nhưng hút máu mạnh gấp 3 lần.',
    effects: { no_regular_heal: true, lifesteal_mult: 3 },
  },
  {
    id: 'ice_x2',
    name: 'Băng Giá x2',
    desc: 'Mọi sát thương Băng của bạn tăng gấp đôi.',
    effects: { ice_damage_mult: 2 },
  },
  {
    id: 'lightning_x2',
    name: 'Lôi Điện x2',
    desc: 'Mọi sát thương Lôi của bạn tăng gấp đôi.',
    effects: { lightning_damage_mult: 2 },
  },
  {
    id: 'enemy_frenzy',
    name: 'Quái Cuồng Nộ',
    desc: 'Quái di chuyển và tấn công nhanh hơn 35%.',
    effects: { enemy_speed_mult: 1.35 },
  },
  {
    id: 'enemy_tanky',
    name: 'Quái Trâu',
    desc: 'Quái có thêm 60% máu tối đa.',
    effects: { enemy_hp_mult: 1.6 },
  },
  {
    id: 'blessing_plus',
    name: 'Thêm Lựa Chọn Chúc Phúc',
    desc: 'Mỗi lần chọn Chúc Phúc có 4 lựa chọn thay vì 3.',
    effects: { blessing_offers: 4 },
  },
  {
    id: 'glass_cannon',
    name: 'Pháo Thủy Tinh',
    desc: 'Bạn gây thêm 50% sát thương, nhưng quái cũng nhanh hơn 15%.',
    effects: { player_damage_mult: 1.5, enemy_speed_mult: 1.15 },
  },
  {
    id: 'elemental_storm',
    name: 'Bão Nguyên Tố',
    desc: 'Sát thương Hỏa, Băng và Lôi đều tăng 50%, nhưng quái có thêm 25% máu.',
    effects: { fire_damage_mult: 1.5, ice_damage_mult: 1.5, lightning_damage_mult: 1.5, enemy_hp_mult: 1.25 },
  },
];

/**
 * Công thức contract:
 *   A = (iso_year * 53 + iso_week) % N
 *   B = (iso_year * 53 + iso_week + 7) % N; nếu B == A thì lấy (B + 1) % N
 *   seed = iso_year * 100 + iso_week
 */
export function pickIndices(iso_year, iso_week, n = MUTATOR_POOL.length) {
  const base = iso_year * 53 + iso_week;
  const a = base % n;
  let b = (base + 7) % n;
  if (b === a) b = (b + 1) % n;
  return [a, b];
}

export function mutatorsForWeek(iso_year, iso_week, pool = MUTATOR_POOL) {
  const [a, b] = pickIndices(iso_year, iso_week, pool.length);
  return {
    week_id: formatWeekId(iso_year, iso_week),
    seed: iso_year * 100 + iso_week,
    rules: [pool[a], pool[b]],
    ends_at: weekEndsAt(iso_year, iso_week),
  };
}

export function currentMutators(ms = Date.now()) {
  const { iso_year, iso_week } = isoWeekOf(ms);
  return mutatorsForWeek(iso_year, iso_week);
}

/** Danh sách lỗi của pool (rỗng = hợp lệ). Dùng trong test. */
export function validatePool(pool = MUTATOR_POOL) {
  const errs = [];
  const ids = new Set();
  for (const m of pool) {
    if (!m.id || ids.has(m.id)) errs.push(`id trùng/thiếu: ${m.id}`);
    ids.add(m.id);
    if (!m.name || !m.desc) errs.push(`${m.id}: thiếu name/desc`);
    for (const [k, v] of Object.entries(m.effects || {})) {
      const t = ALLOWED_EFFECT_KEYS[k];
      if (!t) errs.push(`${m.id}: effect key lạ ${k}`);
      else if (t === 'int' ? !Number.isInteger(v) : typeof v !== t) errs.push(`${m.id}: ${k} sai kiểu`);
    }
  }
  return errs;
}
