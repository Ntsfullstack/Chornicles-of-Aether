// Bảng định tuyến. auth: 'required' = cần Bearer hợp lệ, 'optional' = có thì kiểm,
// 'none' = bỏ qua header (dữ liệu công khai, hoặc các bước đăng nhập).

import { HttpError, ok } from './http.js';
import * as auth from './auth.js';
import * as save from './save.js';
import * as lb from './leaderboard.js';
import * as ghost from './ghost.js';
import * as mail from './mail.js';
import * as season from './season.js';
import { currentMutators } from './mutators.js';

async function mutatorCurrent(request, env) {
  return ok(env, currentMutators(Date.now()));
}

export const ROUTES = [
  ['POST', '/api/auth/device', 'none', auth.handleDevice],
  ['POST', '/api/auth/recover', 'none', auth.handleRecover],
  ['POST', '/api/auth/link', 'required', auth.handleLink],
  ['GET', '/api/save', 'required', save.handleGetSave],
  ['POST', '/api/save', 'required', save.handlePostSave],
  ['DELETE', '/api/account', 'required', auth.handleDeleteAccount],
  ['GET', '/api/mutator/current', 'none', mutatorCurrent],
  ['POST', '/api/leaderboard/submit', 'required', lb.handleSubmit],
  ['GET', '/api/leaderboard/:board/:class_id', 'optional', lb.handleGetBoard],
  ['POST', '/api/ghost/upload', 'required', ghost.handleUpload],
  ['GET', '/api/ghost/match', 'required', ghost.handleMatch],
  ['GET', '/api/mail', 'required', mail.handleList],
  ['POST', '/api/mail/claim', 'required', mail.handleClaim],
  ['GET', '/api/season/current', 'none', season.handleCurrent],
].map(([method, pattern, authMode, handler]) => ({ method, pattern, parts: pattern.split('/'), authMode, handler }));

function matchPath(route, path) {
  const segs = path.split('/');
  if (segs.length !== route.parts.length) return null;
  const params = {};
  for (let i = 0; i < segs.length; i++) {
    const p = route.parts[i];
    if (p.startsWith(':')) {
      if (!segs[i]) return null;
      try { params[p.slice(1)] = decodeURIComponent(segs[i]); } catch (_) { return null; }
    } else if (p !== segs[i]) {
      return null;
    }
  }
  return params;
}

export async function route(request, env, ctx) {
  const url = new URL(request.url);
  const path = url.pathname.length > 1 ? url.pathname.replace(/\/+$/, '') : url.pathname;
  let pathMatched = false;
  for (const r of ROUTES) {
    const params = matchPath(r, path);
    if (!params) continue;
    pathMatched = true;
    if (r.method !== request.method) continue;
    let who = null;
    if (r.authMode !== 'none') {
      who = await auth.authenticate(request, env);
      if (!who && r.authMode === 'required') throw new HttpError(401, 'unauthorized');
    }
    return r.handler(request, env, who, url, params, ctx);
  }
  if (pathMatched) throw new HttpError(405, 'method_not_allowed');
  throw new HttpError(404, 'not_found');
}
