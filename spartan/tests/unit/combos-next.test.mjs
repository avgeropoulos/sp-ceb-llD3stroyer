// ComboTracker.nextTokens (game/combos.js): what would carry the chain on toward a combo — the
// buttons layout's glowing pad buttons.
import test from 'node:test';
import assert from 'node:assert/strict';
import { ComboTracker, COMBOS, COMBO_WINDOWS } from '../../src/main/assets/game/js/game/combos.js';

test('nextTokens names the strikes that continue a combo, and nothing once the chain lapses', () => {
  const c = new ComboTracker(COMBOS);
  c.setWindows(COMBO_WINDOWS.touch);
  const next = (t) => [...c.nextTokens(t)].sort();
  assert.deepEqual(next(0), [], 'no chain, no hint');
  c.push('R', 0);
  assert.deepEqual(next(0.2), ['L'], 'right → left (Twin Fangs)');
  assert.deepEqual(next(0.7), [], 'past the flow window, Twin Fangs is gone');
  c.reset();
  c.push('U', 0);
  assert.deepEqual(next(1.0), ['D'], "up → down (Leonidas' Cleave) within the chain window");
  assert.deepEqual(next(1.3), [], 'lapsed');
  c.reset();
  c.push('B', 0);
  assert.deepEqual(next(0.5), ['B', 'T'], 'bash → stab (the Answer) or bash (Shield Wall)');
  c.reset();
  c.push('DR', 0);
  assert.deepEqual(next(0.3), ['DL', 'L'], 'down-right → down-left (Cross of Ares) or left (Twin Fangs)');
  c.push('DL', 0.4);
  const out = new Set(['stale']);
  assert.equal(c.nextTokens(0.5, out), out, 'fills the given set');
  assert.ok(!out.has('stale'), 'cleared first');
});
