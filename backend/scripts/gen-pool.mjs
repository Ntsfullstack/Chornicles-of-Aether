// Ghi MUTATOR_POOL (src/mutators.js) ra backend/mutators.pool.json.
// Client chép nguyên file này (byte-for-byte) sang data/liveops/mutators.json.
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { MUTATOR_POOL } from '../src/mutators.js';

export function poolJsonText() {
  return JSON.stringify(MUTATOR_POOL, null, 2) + '\n';
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const out = fileURLToPath(new URL('../mutators.pool.json', import.meta.url));
  writeFileSync(out, poolJsonText(), 'utf8');
  console.log(`Đã ghi ${MUTATOR_POOL.length} mutator → ${out}`);
}
