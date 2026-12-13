# Iliad: the war at Troy (story design)

Two apps, one game. **Iliad** (`iliad/`, app id `com.avgeropoulos.iliad`) plays in first person with
the Odyssey's controls (touch, buttons, or swinging the phone). **Iliad Heroes** (`iliad-heroes/`,
`com.avgeropoulos.iliad.heroes`) is the same game in third person, made for a game controller. Its
module holds only a build file: assets, code and resources come from `iliad/`, and the app opens the
page with `?view=third` (resValue `view_mode`). Both update themselves from this branch's release.

The engine is the Odyssey's (three.js in a WebView; `game/story.js` runs each chapter as a script).

## Chapters (Homer's order)

★ playable, ☐ told on the war map. The hero alternates.

| # | Chapter | Book | Hero | Scene | Task |
|---|---------|------|------|-------|------|
| ☐ | The wrath | 1–2 | | map | The quarrel, Thetis, Agamemnon's false dream: the army runs for the ships. |
| 1 | ★ Thersites | 2 | Odysseus | coast + `camp` | Head off the men running for the ships (six; three escaping fails), then silence Thersites with the sceptre (fists). |
| ☐ | Ten thousand fires | 3–10 | | map | Paris and Menelaus, Diomedes, Hector and Andromache, the embassy, Nestor's call for a spy. |
| 2 | ★ The Night Raid | 10 | Odysseus | coast + `plain`, nightfall | Lie in wait, run Dolon down before he reaches the Trojan lines, kill the sleeping Thracians and Rhesus (they wake), take the white horses. Diomedes goes with him. |
| ☐ | Dawn on the plain | 11 | | map | Agamemnon wounded; Paris shoots Diomedes. |
| 3 | ★ Odysseus Alone | 11 | Odysseus | coast + `plain` | Surrounded from every side; Socus wounds him; hold until Ajax and Menelaus come. |
| ☐ | The ships burn | 12–18 | | map | Hector breaks the wall; Patroclus in Achilles' armour; his death; the news. |
| 4 | ★ The Trench | 18 | Achilles | coast + `camp`, dusk | Unarmed, the aegis on him: three shouts across the trench rout the Trojans; bring Patroclus' body out. |
| ☐ | The shield | 18–20 | | map | The arms of Hephaestus, the reconciliation, Xanthus, Aeneas. |
| 5 | ★ The River | 21 | Achilles | coast + `river` | Fight in the ford; Lycaon; Asteropaeus; the river rises (surges where the water foams); win the high ground; Hephaestus' fire. Checkpoint: the flood. |
| ☐ | To the walls | 21–22 | | map | Apollo as Agenor; Priam and Hecuba beg Hector. |
| 6 | ★ Hector | 22 | Achilles | coast + `walls` | The chase, three laps down the wagon road to the springs and back (falling too far behind fails); Athena as Deiphobus; the duel. Checkpoint: the duel. |
| ☐ | The pyre | 23 | | map | Patroclus' ghost, the funeral. |
| 7 | ★ The Games | 23 | Odysseus | coast + `camp` | The footrace to the turning post and back against Ajax and Antilochus; Odysseus prays, Athena trips Ajax in the dung. |
| ☐ | Priam | 24 | | map | Priam in Achilles' hut; "So they held the funeral of Hector, tamer of horses." |

## Scenes (`gfx/world/sets/`)

- `camp`: the black ships along the strand, the kings' huts, the assembly, hearths, the race course,
  and the trench with its palisade and gate toward −Z.
- `plain`: the litter of battle, the mound of Ilus, Troy far off, the Trojans' watch-fires (night),
  and the Thracian camp (only in the night raid: its colliders follow the chapter).
- `river`: the Scamander crossing the strip aslant, banks with elms and willows, a water surface the
  story floods (`setFlood`) and burns (`setBurning`).
- `walls`: the wall of Troy along −X with towers, the Scaean gate (shut), the fig tree and the springs.

## Third person and controllers

- `gfx/thirdperson.js`: the hero's body (kinds `achilles`, `odysseus`, with the weapon in hand) at the
  player's feet, animated from the player's swings, guard, hurts and fall; an over-the-shoulder
  camera pulled in by colliders.
- `ui/gamepad.js`: Android forwards controller keys and sticks (`MainActivity` →
  `window.__padButton` / `window.__padAxes`); browsers use the Gamepad API. In battle: sticks move
  and look, X/RT cut, Y thrust, B bash, LB shield, LT throw/draw, RB weapon, A rage, Start pause.
  Elsewhere a highlight moves through the menu buttons (d-pad, A, B, Start).

## Tests

- `tests/unit/iliad-story.test.mjs`: chapter data, lines, map, the two build files.
- `tests/e2e/iliad-campaign.mjs [first|third]`: a bot plays every chapter to its end.
- `tests/e2e/iliad-gamepad.mjs`: the controller through menus and a fight in third person.
