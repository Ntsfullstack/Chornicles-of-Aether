// Ngẫu nhiên và băm, dùng Web Crypto (có sẵn trên Workers và Node 22).

export function randomHex(bytes) {
  const a = new Uint8Array(bytes);
  crypto.getRandomValues(a);
  let s = '';
  for (const b of a) s += b.toString(16).padStart(2, '0');
  return s;
}

export async function sha256Hex(text) {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  let s = '';
  for (const b of new Uint8Array(digest)) s += b.toString(16).padStart(2, '0');
  return s;
}

// 32 ký tự: A-H, J-N, P-Z, 2-9 (bỏ I, O, 0, 1 cho dễ đọc). 32 = 2^5 nên lấy byte & 31 không bị lệch.
export const RECOVERY_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export const RECOVERY_CODE_RE = /^[A-HJ-NP-Z2-9]{8}$/;

export function randomRecoveryCode() {
  const a = new Uint8Array(8);
  crypto.getRandomValues(a);
  let s = '';
  for (const b of a) s += RECOVERY_ALPHABET[b & 31];
  return s;
}
