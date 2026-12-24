// Mock D1 trong bộ nhớ trên node:sqlite (chạy SQL thật), cộng tiện ích gọi Worker.
// Cần: node --experimental-sqlite (Node 22.5+).

import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import worker from '../src/index.js';

const MIGRATIONS = ['0001_init.sql', '0002_ratelimit_analytics.sql']
  .map((f) => fileURLToPath(new URL('../migrations/' + f, import.meta.url)));

function normParam(v) {
  if (v === undefined) throw new Error('D1_TYPE_ERROR: undefined không được hỗ trợ');
  if (typeof v === 'boolean') return v ? 1 : 0;
  return v;
}

function plain(row) {
  return row ? { ...row } : row;
}

class MockStatement {
  constructor(db, sql, params = []) {
    this.db = db;
    this.sql = sql;
    this.params = params;
  }
  bind(...params) {
    return new MockStatement(this.db, this.sql, params.map(normParam));
  }
  _prep() {
    return this.db.prepare(this.sql);
  }
  _runSync() {
    const st = this._prep();
    if (/^\s*(SELECT|WITH)\b/i.test(this.sql)) {
      return { success: true, results: st.all(...this.params).map(plain), meta: { changes: 0 } };
    }
    const r = st.run(...this.params);
    return { success: true, results: [], meta: { changes: Number(r.changes), last_row_id: Number(r.lastInsertRowid) } };
  }
  async first(col) {
    const row = plain(this._prep().get(...this.params));
    if (!row) return null;
    return col ? row[col] : row;
  }
  async all() {
    return { success: true, results: this._prep().all(...this.params).map(plain), meta: {} };
  }
  async run() {
    return this._runSync();
  }
}

export class MockD1 {
  constructor() {
    this.db = new DatabaseSync(':memory:');
  }
  prepare(sql) {
    return new MockStatement(this.db, sql);
  }
  async batch(stmts) {
    this.db.exec('BEGIN');
    try {
      const out = stmts.map((s) => s._runSync());
      this.db.exec('COMMIT');
      return out;
    } catch (e) {
      this.db.exec('ROLLBACK');
      throw e;
    }
  }
  async exec(sql) {
    this.db.exec(sql);
    return { count: 0, duration: 0 };
  }
  count(table, where = '1=1', ...params) {
    return Number(this.db.prepare(`SELECT COUNT(*) AS n FROM ${table} WHERE ${where}`).get(...params).n);
  }
}

export function makeEnv(extra = {}) {
  const DB = new MockD1();
  for (const m of MIGRATIONS) DB.db.exec(readFileSync(m, 'utf8'));
  return { DB, CORS_ORIGIN: '*', ...extra };
}

/** Thời gian xử lý mỗi route (ms), cho báo cáo latency. */
export const LATENCY = new Map();

export async function call(env, method, path, { body, token, raw, headers = {} } = {}) {
  const h = { ...headers };
  if (token) h.Authorization = `Bearer ${token}`;
  let payload;
  if (raw !== undefined) payload = raw;
  else if (body !== undefined) payload = JSON.stringify(body);
  if (payload !== undefined) h['Content-Type'] = 'application/json';
  const req = new Request('https://api.example.test' + path, { method, headers: h, body: payload });
  const t0 = performance.now();
  const res = await worker.fetch(req, env, { waitUntil() {} });
  const ms = performance.now() - t0;
  const key = `${method} ${path.split('?')[0].replace(/\/api\/leaderboard\/(?!submit)[^/]+\/[^/]+/, '/api/leaderboard/:board/:class_id')}`;
  if (!LATENCY.has(key)) LATENCY.set(key, []);
  LATENCY.get(key).push(ms);
  const text = await res.text();
  let json = null;
  try { json = JSON.parse(text); } catch (_) { json = null; }
  return { status: res.status, json, headers: res.headers, ms };
}

let deviceSeq = 0;
export async function newAccount(env, platform = 'android') {
  const device_id = `test-device-${process.pid}-${++deviceSeq}-${Math.random().toString(16).slice(2)}`;
  const r = await call(env, 'POST', '/api/auth/device', { body: { device_id, platform } });
  if (r.status !== 200) throw new Error('auth/device thất bại: ' + JSON.stringify(r.json));
  return { ...r.json, device_id, token: r.json.session_token };
}
