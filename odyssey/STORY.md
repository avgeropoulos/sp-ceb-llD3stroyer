# Odyssey: the voyage (story design)

The game follows Odysseus from Troy to Ithaca in Homer's order. It is a chain of **chapters**.
Each one is a short scene with a task of its own. Between chapters a **voyage map**, painted
like a black-figure vase, shows the ship sailing on and tells the parts Homer only narrates.
The Thermopylae wave engine (game/waves.js) is no longer the campaign. Its pieces are reused
(foes, AI, volleys, combat), but the director is `game/story.js`.

## Coordinates and scenes

The world keeps the Thermopylae frame: +Y up, the player starts near (0, 0, 0) facing −Z, the
cliff foot is x = −9, the shore lip x ≈ 9.5 with the sea (y = −3) beyond, and the old Phocian
Wall is at z = 12 (hidden in every chapter). `world.setScene(cfg)` picks what is shown:

| base       | outdoor pass (terrain, cliff, sea, rocks, plants, mountains) | use |
|------------|-------------------------------------------------------------|-----|
| `coast`    | shown (the wall and the far army hidden)                     | Ismarus, Lotus-Eaters, Laestrygonians, Aiaia, Hades, Scheria, Ithaca outdoors |
| `interior` | all hidden; the sets bring floor, walls, roof and lights      | the Cyclops' cave, the megaron |
| `sea`      | all hidden but an open ocean disc and the far mountains       | the ship: Sirens, Scylla and Charybdis |

A **set** is a module in `gfx/world/sets/<name>.js` exporting
`build(api) → { group, bounds?, actorBounds?, colliders?, ground?, lights?, markers?, update?, preset? }`:

- `api`: `{ THREE, ctx, tex, patch, quality, layout, time, lit, mats, fireLights }`. `mats` holds
  the world's materials (terrain, cliff, rock, wall, grass, scrub, sea). `patch(mat, opts)`
  applies the world shader patch (fog, ao...). `fireLights` are 2 permanent PointLights; a set
  that wants firelight sets their position, colour, intensity and distance in `onShow`.
- `group`: THREE.Group added to the world root, shown only while the set is active.
- `bounds`: `{minX,maxX,minZ,maxZ}` the player is clamped to (the last active set that gives
  bounds wins; the default is the old pass bounds).
- `actorBounds`: the same for actors (enemies, allies, NPCs).
- `colliders`: `[{type:'box',min:[x,y,z],max:[x,y,z]}]`, the same form as world.colliders.
  Projectiles stop on them, and the player and actors are pushed out of boxes.
- `ground(x,z)`: the floor height or `null` to fall through to the base ground (`coast`: the
  terrain; `interior`: 0; `sea`: the ocean level −1.2).
- `markers`: named points `{ name: [x,y,z] }` the story uses (doors, hearths, spawn points).
- `update(dt, t)`: per-frame animation (flames, whirlpool, swaying ships).
- `onShow()` / `onHide()`: optional hooks.
- `preset`: an optional time-of-day preset name the set prefers (interiors: `cave`, `hall`).

Sets are built lazily the first time a chapter shows them.

## Chapters (Homer's order)

★ playable, ☐ told on the voyage map.

| # | Chapter | Book | Scene | Task |
|---|---------|------|-------|------|
| 0 | Troy (map) | 9.39 | map | The fleet leaves the ruins of Troy. |
| 1 | ★ Ismarus | 9.39–61 | coast + `ismarus` (town, black ships beached) | Sack the town of the Cicones (fight). At dusk the Cicones return with their chieftain and archers: hold, then run back to the ships (reach). |
| 2 | ★ The Lotus-Eaters | 9.82–104 | coast + `lotus` (lotus trees, gentle natives) | Find the three men who ate the lotus and drag them back to the ships weeping (escort; no fighting). |
| 3 | ★ The Cyclops | 9.105–566 | interior + `cave` | Polyphemus comes in and shuts the door. Give him the wine of Maron (walk up to him; "Nobody is my name"). He sleeps: take the olive stake from the fire and drive it into his eye (thrust at his head). Blinded, he gropes and smashes; keep away from him until he rolls the stone back, then slip out of the door. |
| 4 | ☐ Aeolus | 10.1–79 | map | The bag of winds; Ithaca in sight; the crew opens the bag; blown back. |
| 5 | ★ The Laestrygonians | 10.80–132 | coast + `harbour` (moored ships, cliffs) | Giants hurl boulders from the cliffs. Run to your own ship outside the harbour and cut the hawser with your sword (strike the rope). |
| 6 | ★ Circe | 10.133–574 | coast + `aiaia` (oak wood, Circe's stone house, sties) | Meet Hermes and take the moly. Go to Circe's house. She casts spells (shield them, the moly protects): rush in and strike her; she yields. |
| 7 | ★ The House of Hades | 11 | coast (underworld light) + `hades` (trench of blood, black poplars) | The shades swarm to drink the blood. Hold them back from the trench with your sword until Tiresias comes. |
| 8 | ★ The Sirens | 12.153–200 | sea + `ship` + `sirens` | Bound to the mast (you cannot move). The song pulls your gaze toward the island: keep your eyes on the sea and your resolve holds. |
| 9 | ★ Scylla and Charybdis | 12.201–259 | sea + `ship` + `strait` | Scylla's six heads strike down from her cliff to snatch your oarsmen. Strike them back with spear and sword. Charybdis churns on the other side. |
| 10 | ★ The Cattle of the Sun | 12.260–419 | coast + `thrinacia` (summer pasture, the Sun's herds, camp fire, beached ship, altar), then sea + `ship` | A month storm-bound on the island (≈100 s, 30 days). The provisions run out and the men get up from the fire one at a time to make for the herd: head each off (walk up to him) before he reaches the cattle, and bring down gulls with the bow to feed them, which slows the hunger. Then go up to the altar to pray; sleep falls (12.338), Eurylochus talks the men round and they slaughter the best of the herd. Wake, go down to the fire (Lampetie, Helios, Zeus), see the omen ("the hides crawled, the meat lowed on the spits"), board. At sea Zeus' storm: lightning strikes the deck where it glows (a stroke gathering out of view crackles and lights a gold arc at the screen's edge on its side; shields don't stop it), the mast falls on the helmsman, the last thunderbolt takes the crew (12.403–419). Falling in the storm, "Fight again" starts at the ship (`checkpoints.storm`), not a month back. Charybdis, the fig tree and nine days adrift are told on the map. |
| 11 | ☐ Calypso | 5 | map | Seven years on Ogygia; Hermes; the raft; Poseidon's storm; Ino's veil. |
| 12 | ★ Scheria | 8.186–415 | coast + `scheria` (games field, marks) | The Phaeacian games: hurl the discus past every mark. Euryalus gives you his bronze sword. |
| 13 | ★ Irus | 18.1–116 | coast + `courtyard` (Odysseus' palace forecourt, suitors watching) | Disguised as a beggar, box the beggar Irus with bare fists. |
| 14 | ★ The Bow | 21–22 | interior + `megaron` (hall, hearth, 12 axe heads) | String the great bow of Iphitus and shoot through the twelve axes. Then from the threshold: Antinous, Eurymachus and the suitors; when the arrows run out, the spear and shield Telemachus brings. Melanthius arms them from the storeroom. Athena raises the aegis. |
| 15 | ★ Laertes' farm | 24.413–548 | coast + `orchard` | The kinsmen of the suitors come. Laertes kills Eupeithes; Athena calls a halt. Home. |

## Gear (earned on the way)

| Item | Where | Effect |
|------|-------|--------|
| Sword, aspis, two spears | start | as Thermopylae |
| Odysseus' horn bow and quiver (Od. 8.215–228: at Troy he was second only to Philoctetes) | start | `bow` weapon: hold to draw, release to loose; 12 arrows, refilled each chapter |
| Wine of Maron (9.196–211) | Ismarus | quest item for the Cyclops |
| Moly (10.302–306) | Aiaia | Circe's spells do no harm |
| A year at Circe's table (10.467–468) | after Aiaia | +25 max health |
| The bronze sword of Euryalus, with a silver hilt (8.403–405) | Scheria | +30% sword damage |
| The bow of Iphitus (21.11–41) | Ithaca | heavier arrows: +50% damage, a hard shot passes through |
| Helmet, shield and spears from the storeroom (22.101–125) | the slaying | armour: −20% damage |

## Period look

Late Bronze Age as Homer imagines it: black ships with painted eyes and high curved sterns,
boar's-tusk helmets (Il. 10.261–265, worn by Odysseus), bronze, linen chitons and wool cloaks,
round and figure-of-eight shields, megaron halls with a central hearth, red columns tapering
downward, painted plaster floors and walls.
