// Bảng định tuyến. auth: 'required' = cần Bearer hợp lệ, 'optional' = có thì kiểm,
// 'none' = bỏ qua header (dữ liệu công khai, hoặc các bước đăng nhập).
// Cột thứ 5 = nhóm rate limit (xem ratelimit.js): luật IP kiểm trước khi xác thực, luật tài khoản kiểm sau.

import { HttpError, ok } from './http.js';
import * as auth from './auth.js';
import * as save from './save.js';
import * as lb from './leaderboard.js';
import * as ghost from './ghost.js';
import * as mail from './mail.js';
import * as season from './season.js';
import * as analytics from './analytics.js';
import * as admin from './admin.js';
import { currentMutators } from './mutators.js';
import { handlePrivacy } from './privacy.js';
import { enforce, clientIp } from './ratelimit.js';

async function mutatorCurrent(request, env) {
  return ok(env, currentMutators(Date.now()));
}

export const ROUTES = [
  ['GET', '/privacy', 'none', handlePrivacy, ''],
  ['POST', '/api/auth/device', 'none', auth.handleDevice, 'auth'],
  ['POST', '/api/auth/recover', 'none', auth.handleRecover, 'auth'],
  ['POST', '/api/auth/link', 'required', auth.handleLink, 'auth_link'],
  ['GET', '/api/save', 'required', save.handleGetSave, 'read'],
  ['POST', '/api/save', 'required', save.handlePostSave, 'save_write'],
  ['DELETE', '/api/account', 'required', auth.handleDeleteAccount, 'write_misc'],
  ['GET', '/api/mutator/current', 'none', mutatorCurrent, 'read'],
  ['POST', '/api/leaderboard/submit', 'required', lb.handleSubmit, 'lb_submit'],
  ['GET', '/api/leaderboard/:board/:class_id', 'optional', lb.handleGetBoard, 'read'],
  ['POST', '/api/ghost/upload', 'required', ghost.handleUpload, 'ghost_upload'],
  ['GET', '/api/ghost/match', 'required', ghost.handleMatch, 'read'],
  ['GET', '/api/mail', 'required', mail.handleList, 'read'],
  ['POST', '/api/mail/claim', 'required', mail.handleClaim, 'write_misc'],
  ['GET', '/api/season/current', 'none', season.handleCurrent, 'read'],
  ['POST', '/api/analytics/batch', 'required', analytics.handleBatch, 'analytics'],
  ['GET', '/api/admin/leaderboard/stats', 'none', admin.handleLeaderboardStats, 'admin'],
  ['GET', '/api/admin/analytics/daily', 'none', admin.handleAnalyticsDaily, 'admin'],
].map(([method, pattern, authMode, handler, rl]) => ({ method, pattern, parts: pattern.split('/'), authMode, handler, rl }));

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
    await enforce(env, r.rl, 'ip', clientIp(request));
    let who = null;
    if (r.authMode !== 'none') {
      who = await auth.authenticate(request, env);
      if (!who && r.authMode === 'required') throw new HttpError(401, 'unauthorized');
    }
    if (who) await enforce(env, r.rl, 'account', who.account_id);
    return r.handler(request, env, who, url, params, ctx);
  }
  if (pathMatched) throw new HttpError(405, 'method_not_allowed');
  throw new HttpError(404, 'not_found');
}
