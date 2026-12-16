// Prints game/chapters.js LINES as JSON (key -> {speaker, text}) for render_en.py.
import { LINES } from '../../src/main/assets/game/js/game/chapters.js';
process.stdout.write(JSON.stringify(LINES, null, 1));
