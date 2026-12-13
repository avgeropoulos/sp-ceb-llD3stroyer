/**
 * The registry of sets (STORY.md "Coordinates and scenes"): name → module with build(api).
 * Each set lives in its own file next to this one.
 */
import * as ismarus from './ismarus.js';
import * as lotus from './lotus.js';
import * as cave from './cave.js';
import * as harbour from './harbour.js';
import * as aiaia from './aiaia.js';
import * as hades from './hades.js';
import * as ship from './ship.js';
import * as sirens from './sirens.js';
import * as strait from './strait.js';
import * as thrinacia from './thrinacia.js';
import * as scheria from './scheria.js';
import * as courtyard from './courtyard.js';
import * as megaron from './megaron.js';
import * as orchard from './orchard.js';
// The Iliad's own scenes.
import * as camp from './camp.js';
import * as plain from './plain.js';
import * as river from './river.js';
import * as walls from './walls.js';

export const SETS = { ismarus, lotus, cave, harbour, aiaia, hades, ship, sirens, strait, thrinacia, scheria, courtyard, megaron, orchard, camp, plain, river, walls };
