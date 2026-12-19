import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { CLIP_SECONDS, clipFor } from '../../src/main/assets/game/js/game/voiceclips.js';
import { LINES } from '../../src/main/assets/game/js/game/chapters.js';

const root = fileURLToPath(new URL('../../src/main/assets/game/', import.meta.url));

test('every story line has a recorded clip on disk', () => {
  for (const key of Object.keys(LINES)) {
    const c = clipFor(key);
    assert.ok(c, 'no clip for ' + key);
    assert.ok(existsSync(root + c.file) && statSync(root + c.file).size > 1000, 'missing file ' + c.file);
  }
});

test('clips belong to lines, and clipFor names the file', () => {
  for (const key of Object.keys(CLIP_SECONDS)) assert.ok(LINES[key], 'clip without a line: ' + key);
  assert.deepEqual(clipFor('muse'), { file: 'audio/voice/muse.ogg', dur: CLIP_SECONDS.muse });
  assert.equal(clipFor('noSuchLine'), null);
  assert.equal(clipFor('toString'), null);
});
