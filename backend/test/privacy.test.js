import test from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/index.js';
import { renderPrivacy } from '../src/privacy.js';

const get = (path, headers = {}, env = {}) => worker.fetch(new Request('https://x.test' + path, { headers }), env, { waitUntil() {} });

test('/privacy chạy không cần DB, chọn đúng ngôn ngữ', async () => {
  const vi = await get('/privacy', { 'Accept-Language': 'vi-VN,vi;q=0.9' });
  assert.equal(vi.status, 200);
  assert.match(vi.headers.get('Content-Type'), /text\/html/);
  assert.match(await vi.text(), /<html lang="vi">/);
  assert.match(await (await get('/privacy', { 'Accept-Language': 'fr' })).text(), /<html lang="en">/);
  assert.match(await (await get('/privacy?lang=en', { 'Accept-Language': 'vi' })).text(), /<html lang="en">/);
});

test('hai ngôn ngữ cùng cấu trúc; liên hệ lấy từ cấu hình và được escape', () => {
  const count = (h, t) => h.split(t).length;
  const [vi, en] = [renderPrivacy('vi'), renderPrivacy('en')];
  for (const t of ['<tr>', '<h2', '<li>', '<strong>']) assert.equal(count(vi, t), count(en, t), t);
  assert.ok(!(vi + en).includes('undefined') && !(vi + en).includes('mailto:'));
  const h = renderPrivacy('en', { PRIVACY_CONTACT: 'a@b.test', PUBLISHER_NAME: '<Studio>' });
  assert.ok(h.includes('mailto:a@b.test') && h.includes('&lt;Studio&gt;'));
});
