// The Iliad's identity: no text a player can see still names the Odyssey or Thermopylae, the games
// it was forked from. Scans the string literals of the menus, HUD and other ui/*.js, the chapters,
// and the Android host (its dialogs), plus the text of index.html. Comments are not scanned: they
// may name the engine's history. 'Odysseus' alone is allowed: he is a hero of the Iliad.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ILIAD = path.resolve(HERE, '../..');
const GAME = path.join(ILIAD, 'src/main/assets/game');
const HOST = path.join(ILIAD, 'src/main/java/com/iliad');

const BANNED = /Ithaca|Odyssey|Odysseus is home|Thermopylae|Leonidas|Sail again/;

// Literals that may match BANNED and are not shown to the player: [file (relative to iliad/), exact
// literal, reason]. Empty today; add an entry only with its reason.
const ALLOW = [];

/**
 * The string literals of JavaScript or Kotlin source: '...', "...", `...` (and Kotlin's """..."""),
 * skipping // and block comments. A template literal is returned whole, its ${} parts included.
 * Regex literals are not recognised (a quote inside one may start a bogus literal; none do today).
 */
export function stringLiterals(src) {
  const out = [];
  let i = 0;
  const n = src.length;
  while (i < n) {
    const c = src[i];
    if (c === '/' && src[i + 1] === '/') {
      const e = src.indexOf('\n', i);
      i = e < 0 ? n : e;
    } else if (c === '/' && src[i + 1] === '*') {
      const e = src.indexOf('*/', i + 2);
      i = e < 0 ? n : e + 2;
    } else if (c === '"' && src.startsWith('"""', i)) {
      const e = src.indexOf('"""', i + 3);
      const end = e < 0 ? n : e + 3;
      out.push(src.slice(i, end));
      i = end;
    } else if (c === '\'' || c === '"' || c === '`') {
      let j = i + 1;
      let depth = 0;
      while (j < n) {
        const d = src[j];
        if (d === '\\') j += 2;
        else if (c === '`' && d === '$' && src[j + 1] === '{') { depth++; j += 2; }
        else if (c === '`' && depth > 0 && d === '}') { depth--; j++; }
        else if (d === c && depth === 0) break;
        else if (d === '\n' && c !== '`') break;
        else j++;
      }
      out.push(src.slice(i, j + 1));
      i = j + 1;
    } else i++;
  }
  return out;
}

const read = (f) => fs.readFileSync(f, 'utf8');
const rel = (f) => path.relative(ILIAD, f).split(path.sep).join('/');

function sourceFiles() {
  const ui = fs.readdirSync(path.join(GAME, 'js/ui')).filter((f) => f.endsWith('.js')).map((f) => path.join(GAME, 'js/ui', f));
  const kt = fs.readdirSync(HOST).filter((f) => f.endsWith('.kt')).map((f) => path.join(HOST, f));
  return [...ui, path.join(GAME, 'js/game/chapters.js'), ...kt];
}

function offenders() {
  const hits = [];
  for (const f of sourceFiles()) {
    for (const lit of stringLiterals(read(f))) {
      if (!BANNED.test(lit)) continue;
      if (ALLOW.some(([af, al]) => af === rel(f) && al === lit)) continue;
      hits.push(`${rel(f)}: ${lit.length > 120 ? `${lit.slice(0, 120)}…` : lit}`);
    }
  }
  return hits;
}

test('identity: the scanner finds literals of each kind and skips comments', () => {
  const src = [
    '// Sail again (a comment)',
    '/* Ithaca, in a block comment */',
    "const a = 'Sail again';",
    'const b = "far from Ithaca";',
    'const c = `Home: ${won ? `Odyssey` : \'x\'} done`;',
    "const d = 'it\\'s Thermopylae';",
    'val e = """Leonidas"""',
    "const f = 'Odysseus of many devices';",
  ].join('\n');
  const lits = stringLiterals(src);
  const banned = lits.filter((l) => BANNED.test(l));
  assert.equal(banned.length, 5, banned.join(' | '));
  assert.ok(!banned.some((l) => l.includes('comment')), 'comments are skipped');
  assert.ok(lits.includes("'Odysseus of many devices'") && !BANNED.test("'Odysseus of many devices'"), 'Odysseus alone is allowed');
});

test('identity: no player-facing string in ui/*.js, chapters.js or the host names the Odyssey or Thermopylae', () => {
  const files = sourceFiles();
  assert.ok(files.some((f) => f.endsWith('menus.js')) && files.some((f) => f.endsWith('MainActivity.kt')), 'the scan covers the menus and the host');
  assert.deepEqual(offenders(), []);
});

test('identity: index.html shows no Odyssey or Thermopylae text', () => {
  const html = read(path.join(GAME, 'index.html')).replace(/<!--[\s\S]*?-->/g, '');
  const m = html.match(BANNED);
  assert.equal(m, null, m && `index.html: ${m[0]}`);
});

test('identity: every ALLOW entry still matches a literal (stale entries are removed)', () => {
  for (const [f, lit, why] of ALLOW) {
    assert.ok(why, `${f}: an ALLOW entry needs a reason`);
    assert.ok(stringLiterals(read(path.join(ILIAD, f))).includes(lit), `${f}: ${lit} is gone; drop it from ALLOW`);
  }
});

test('identity: the game over reads as the Iliad, and the Credits screen is reachable', () => {
  const menus = read(path.join(GAME, 'js/ui/menus.js'));
  for (const s of ["'The wrath is sung'", "'Sing it again'", '`Fallen before Troy']) assert.ok(menus.includes(s), s);
  // The e2e scripts click these.
  for (const a of ['again', 'title', 'back', 'credits']) assert.ok(menus.includes(`data-act="${a}"`), a);
  assert.match(menus, /screen\('credits',/);
  assert.match(menus, /case 'credits':\s*\n\s*sfx\('uiTap'\);\s*\n\s*push\('credits'\);/);
  for (const s of ['three.js', 'MIT', 'Kokoro-82M', 'Apache-2.0', 'espeak-ng', 'GPL-3.0', 'Homer, Iliad']) assert.ok(menus.includes(s), s);
});
