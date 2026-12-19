// Regression tests for the GPU budget fixes in gfx/world/sets/kit-coast.js: fewer, slightly larger
// leaf cards at lower qualities, thinned evenly so no crown goes bare.
// Run: node --test odyssey/tests/unit/perf-gpu.test.mjs
import { register } from 'node:module';
import test from 'node:test';
import assert from 'node:assert/strict';

const LIB = new URL('../../src/main/assets/game/lib/three/', import.meta.url).href;
const hook = `
const LIB = ${JSON.stringify(LIB)};
export async function resolve(spec, context, next) {
  if (spec === 'three') return { url: LIB + 'three.module.js', shortCircuit: true };
  if (spec.startsWith('three/addons/')) return { url: LIB + 'addons/' + spec.slice(13), shortCircuit: true };
  return next(spec, context);
}`;
register(`data:text/javascript,${encodeURIComponent(hook)}`, import.meta.url);

const { LEAF_BUDGET, leafBudget, keepCard } = await import('../../src/main/assets/game/js/gfx/world/sets/kit-coast.js');

test('leaf budget: high is untouched, lower qualities cut the fill cost (keep · size²)', () => {
  assert.deepEqual({ ...LEAF_BUDGET.high }, { keep: 1, size: 1 });
  const fill = (q) => leafBudget(q).keep * leafBudget(q).size ** 2;
  assert.ok(fill('low') < fill('medium') && fill('medium') < fill('high'));
  assert.ok(fill('low') <= 0.85, `low fill ${fill('low')}`);
  assert.equal(leafBudget('nonsense'), LEAF_BUDGET.medium);
});

test('keepCard keeps an even share of the cards, card 0 always, all of them at keep 1', () => {
  const kept = (n, keep) => Array.from({ length: n }, (_, k) => keepCard(k, keep));
  const count = (n, keep) => kept(n, keep).filter(Boolean).length;
  assert.ok(kept(9, 1).every(Boolean));
  for (const keep of [0.1, 0.5, 0.6, 0.8]) {
    for (const n of [1, 2, 5, 14, 22, 42]) {
      assert.ok(keepCard(0, keep), `card 0 at n=${n} keep=${keep}`);
      assert.ok(Math.abs(count(n, keep) - n * keep) <= 1, `n=${n} keep=${keep}: ${count(n, keep)}`);
    }
  }
  // Evenly spread: no run of dropped cards longer than ceil(1 / keep) - 1.
  const k = kept(42, LEAF_BUDGET.low.keep);
  let run = 0;
  for (const v of k) {
    run = v ? 0 : run + 1;
    assert.ok(run <= Math.ceil(1 / LEAF_BUDGET.low.keep) - 1);
  }
  assert.deepEqual(kept(4, 0.5), [true, false, true, false]);
});
