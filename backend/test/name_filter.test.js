import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { LISTS, nameAllowed } from '../src/name_filter.js';
import { cleanName } from '../src/http.js';

test('danh sách giống hệt bản của client', () => {
  assert.deepEqual(LISTS, JSON.parse(readFileSync(new URL('../../data/liveops/name_filter.json', import.meta.url), 'utf8')));
});

test('chặn tên xấu, kể cả viết lách', () => {
  for (const bad of ['Fuck', 'f.u.c.k', 'FUUUUCK', 'sh1t', 'xXb1tchXx', 'Lồn', 'thằng cặc', 'dcm', 'Hijo de Puta', 'Cabrón', 'Admin', 'Địt'.normalize('NFD')]) {
    assert.equal(nameAllowed(bad), false, bad);
    assert.equal(cleanName(bad), '', bad);
  }
});

test('không bắt nhầm tên bình thường', () => {
  for (const good of ['Lớn', 'Các Bạn', 'Dịu Dàng', 'Phúc', 'Bích', 'Scunthorpe', 'Niger', 'Lữ Khách 1234', 'Elara Trăng Non', 'Đức', 'Computa', '太郎', '']) {
    assert.equal(nameAllowed(good), true, good);
  }
});
