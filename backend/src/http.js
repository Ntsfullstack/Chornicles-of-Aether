// Tiện ích HTTP dùng chung: JSON response, lỗi có mã, CORS, đọc body có giới hạn.

import { nameAllowed } from './name_filter.js';

export const MAX_BODY_BYTES = 256 * 1024;

export class HttpError extends Error {
  constructor(status, code, extra = {}, headers = {}) {
    super(code);
    this.status = status;
    this.code = code;
    this.extra = extra;
    this.headers = headers;
  }
}

export function corsHeaders(env) {
  return {
    'Access-Control-Allow-Origin': (env && env.CORS_ORIGIN) || '*',
    'Access-Control-Allow-Methods': 'GET, POST, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Authorization, Content-Type, X-Admin-Token',
    'Access-Control-Expose-Headers': 'Retry-After',
    'Access-Control-Max-Age': '86400',
  };
}

export function json(env, status, obj, extraHeaders = {}) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
      ...corsHeaders(env),
      ...extraHeaders,
    },
  });
}

export function ok(env, obj = {}) {
  return json(env, 200, { ok: true, ...obj });
}

export function errorResponse(env, err) {
  if (err instanceof HttpError) {
    return json(env, err.status, { ok: false, error: err.code, ...err.extra }, err.headers || {});
  }
  // Lỗi bất ngờ: chỉ ghi message vào log của Worker, không trả stack ra ngoài.
  try {
    console.error('internal_error', err && err.message ? err.message : String(err));
  } catch (_) { /* ignore */ }
  return json(env, 500, { ok: false, error: 'internal' });
}

/** Đọc body JSON (object) với giới hạn byte. 413 `too_large`, 400 `bad_json`. */
export async function readJson(request, maxBytes = MAX_BODY_BYTES) {
  const declared = Number(request.headers.get('Content-Length') || '0');
  if (declared > maxBytes) throw new HttpError(413, 'too_large');
  const buf = await request.arrayBuffer();
  if (buf.byteLength > maxBytes) throw new HttpError(413, 'too_large');
  if (buf.byteLength === 0) throw new HttpError(400, 'bad_json');
  let value;
  try {
    value = JSON.parse(new TextDecoder().decode(buf));
  } catch (_) {
    throw new HttpError(400, 'bad_json');
  }
  if (value === null || typeof value !== 'object' || Array.isArray(value)) {
    throw new HttpError(400, 'bad_json');
  }
  return value;
}

export function nowSec() {
  return Math.floor(Date.now() / 1000);
}

export function byteLength(str) {
  return new TextEncoder().encode(str).byteLength;
}

// ---------- Kiểm tra đầu vào ----------
// Godot gửi số dạng float (5.0); chấp nhận mọi số hữu hạn có giá trị nguyên.

export function reqInt(obj, key, min, max) {
  const v = obj[key];
  if (typeof v !== 'number' || !Number.isFinite(v) || !Number.isInteger(v) || v < min || v > max) {
    throw new HttpError(400, 'bad_request', { field: key });
  }
  return v;
}

export function reqNum(obj, key, min, max) {
  const v = obj[key];
  if (typeof v !== 'number' || !Number.isFinite(v) || v < min || v > max) {
    throw new HttpError(400, 'bad_request', { field: key });
  }
  return v;
}

export function reqStr(obj, key, re, maxLen = 128) {
  const v = obj[key];
  if (typeof v !== 'string' || v.length === 0 || v.length > maxLen || (re && !re.test(v))) {
    throw new HttpError(400, 'bad_request', { field: key });
  }
  return v;
}

/** Tên hiển thị: bỏ ký tự điều khiển, cắt 24 ký tự. */
export function cleanName(v) {
  if (typeof v !== 'string') return '';
  // eslint-disable-next-line no-control-regex
  const name = v.replace(/[\u0000-\u001f\u007f<>]/g, '').trim().slice(0, 24);
  return nameAllowed(name) ? name : ''; // tên xấu → rỗng: nơi gọi tự dùng tên mặc định
}

export const CLASS_ID_RE = /^[a-z0-9_]{1,32}$/;
