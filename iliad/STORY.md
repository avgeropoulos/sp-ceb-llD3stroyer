# Iliad: the war at Troy (story design)

Two apps, one game. **Iliad** (`iliad/`, app id `com.avgeropoulos.iliad`) plays in first person with
the Odyssey's controls (touch, buttons, or swinging the phone). **Iliad Heroes** (`iliad-heroes/`,
`com.avgeropoulos.iliad.heroes`) is the same game in third person, made for a game controller. Its
module holds only a build file: assets, code and resources come from `iliad/`, and the app opens the
page with `?view=third` (resValue `view_mode`). Both update themselves from this branch's release.

The engine is the Odyssey's (three.js in a WebView; `game/story.js` runs each chapter as a script).

## Chapters (Homer's order)

★ playable, ☐ told on the war map. Achilles has five chapters, Odysseus four, Menelaus, Hector and Priam one each.

| # | Chapter | Book | Hero | Scene | Task |
|---|---------|------|------|-------|------|
| ☐ | The plague | 1 | | map | Chryses refused; Apollo's arrows on the camp. |
| 1 | ★ The Quarrel | 1 | Achilles | `camp` | The assembly: Agamemnon will take Briseis. Draw on him; Athena catches you by the hair (slow motion); obey her; the oath on the sceptre; go down to the shore, where Thetis rises from the sea. |
| ☐ | Thetis on Olympus | 1–2 | | map | Zeus nods; the false dream. |
| 2 | ★ Thersites | 2 | Odysseus | `camp` | Turn the army back from the ships; silence Thersites. |
| ☐ | The oaths | 3 | | map | Paris calls out the best of the Achaeans; Hector shames him; he offers to fight Menelaus alone for Helen. |
| 3 | ★ The Duel | 3–4 | Menelaus | `plain` | Between the two armies: Paris' spear on your shield, then your own throw; the sword breaks on his helmet; drag him by the crest until Aphrodite takes him in a mist. Pandarus' arrow breaks the truce, and the battle begins. Checkpoint: the truce. |
| ☐ | Inside the walls | 5–6 | | map | Diomedes wounds the gods; Hector goes up into the city to have Athena prayed to; Andromache has run to the wall. |
| 4 | ★ Farewell | 6–7 | Hector | `walls`, then `plain` at dusk | Andromache and the nurse meet you at the Scaean gate; the boy cries at your crest: take off your helmet, hold him, pray for him. Then the duel with Ajax: six blows past the tower shield before nightfall (or not: the heralds part you either way), and the gifts. Checkpoint: the duel. |
| ☐ | Ten thousand fires | 8–10 | | map | |
| 5 | ★ The Night Raid | 10 | Odysseus | `plain`, moonlit | Dolon, the Thracians, the horses of Rhesus. |
| ☐ | Dawn on the plain | 11 | | map | |
| 6 | ★ Odysseus Alone | 11 | Odysseus | `plain` | Surrounded; Socus; Ajax comes. |
| ☐ | The ships burn | 12–18 | | map | |
| 7 | ★ The Trench | 18 | Achilles | `camp`, dusk | Unarmed, the aegis and the golden flame on him: three war cries; Patroclus brought out. |
| ☐ | The shield | 18–19 | | map | The arms of Hephaestus, the arming, Xanthus. |
| 8 | ★ Achilles Returns | 20 | Achilles | `plain` | With four Myrmidons and a full wrath meter: Iphition; Aeneas, whom Poseidon lifts away in a mist; Polydorus; Hector, whom Apollo hides in mist ("Dog, you have escaped death again"); the rout. Checkpoint: Hector. |
| ☐ | To the ford | 20 | | map | |
| 9 | ★ The River | 21 | Achilles | `river` | Lycaon, Asteropaeus, the flood, Hephaestus' fire. |
| ☐ | To the walls | 21–22 | | map | |
| 10 | ★ Hector | 22 | Achilles | `walls` | The chase, Deiphobus, the duel. |
| ☐ | The pyre | 23 | | map | |
| 11 | ★ The Games | 23 | Odysseus | `camp` | The footrace. |
| ☐ | The anger of Achilles | 24 | | map | He drags Hector round the tomb; Zeus sends Thetis to him and Iris to Priam; the ransom is loaded. |
| 12 | ★ The Ransom | 24 | Priam | `plain`, then `camp`, moonlit | Priam is unarmed (`loadout.noAttack`). Follow Hermes past the watch: away from him the sentries see you in their torchlight, and an alarm fills; stand still while the watch goes by. He puts the guards to sleep and opens the gate; kneel to Achilles; go to your son on the wagon; the truce. Checkpoint: the hut. |
| ☐ | The burial of Hector | 24 | | map | Cassandra, Helen, the pyre: the end of the poem. |

## Adding chapters

`tests/unit/iliad-story.test.mjs` checks most of these steps. In `game/chapters.js`:

1. **CHAPTERS**: an entry in Homer's order with a unique `id`, `title`, `book`, `kicker`, `hero`
   (a key of HEROES), `scene` (`base` and `sets` from `gfx/world/sets/index.js` SETS),
   `tier` and `loadout` (with a `weapon`); `checkpoints` for parts "Fight again" may resume at.
2. **END_CARDS**: the quote and cite shown when the chapter ends.
3. **LEGS**: a leg with `to: '<id>'` before the chapter, in the same order as CHAPTERS (the last leg
   stays `to: 'home'`); its `path` names PLACES and its `lines` name LINES.
4. **PLACES**: any new place on the war map (x 0–1000, y 0–620).
5. **LINES**: every line the leg or the script speaks, each with a `speaker` and `text` (and
   `greek` / `cite` where we quote Homer).
6. **REWARDS** (optional): gear given after the chapter, keyed by its id.

Then the script in `game/story.js`: a `*<id>()` generator, with `resume === '<part>'` for each
checkpoint. Add a row to the table above.

Voices (`tools/voice/README.md`):

7. A new speaker goes into `audio/audio.js` SPEAKERS and VOICE_PLACES, `tools/voice/voices_en.json`
   and `tools/voice/voices_google_en.json`.
8. A Greek name espeak-ng reads wrongly goes into NAMES in `tools/voice/render_en.py`.
9. Render the new lines with `render_en.py --only <keys>`, check them with `qa_en.py --only=<keys>`,
   and commit the `.ogg` files with the updated `js/game/voiceclips.js`. Without a clip the unit
   tests fail (the game itself would fall back to text-to-speech).

## Late Bronze Age dress and arms (gfx/characters/kinds.js, atlas.js)

The Trojan War belongs to the end of the Mycenaean age (c. 1250–1180 BC), so the look follows the
finds and frescoes of that time, not the vase painters of 500 years later:

- **Helmets:** the boar's-tusk helmet (Odysseus, many Achaeans; Il. 10.261-265, the Dendra and
  Mycenae finds); tall conical bronze helmets with cheek pieces, a knob, a horsehair crest or plume
  (Achilles' crest is gold, 19.380-383); the horned helmets of the Warrior Vase; leather caps
  (Diomedes' bull's-hide cap on the night raid, 10.257-259). No Corinthian helmets.
- **Shields:** ox-hide body shields, dappled white and black or red: the figure-eight (with its
  wooden spine) and the tower shield with a bronze boss (Ajax's "like a tower", 7.219; Hector's whose
  rim knocked his ankles and neck, 6.117-118); the smaller round shield of the Warrior Vase; and
  Achilles' round shield made by Hephaestus, painted with Ocean round the rim, rings of figures, and
  the sun, moon and stars at the centre (18.478-608). No hoplite blazons. In first person the
  player's shield face is Achilles' shield, or a Mycenaean octopus for Odysseus.
- **Armour:** the Dendra plate panoply with its neck guard and shoulder plates (Achilles, Ajax,
  Agamemnon, the Myrmidons), linen corslets (2.529), Trojan scale armour (gilded for Hector and the
  lords), greaves; kilts with woven borders; long hair.
- **Armies:** kinds `achaean`, `myrmidon`, `trojan`, `trojanLord`, `trojanArcher`; heroes
  `achilles`, `odysseus`, `ajax`, `menelaus`, `diomedes`, `antilochus`, `agamemnon`, `hector`, `paris`
  (beardless, a leopard skin for a cloak, his bow in its case; 3.16-19).
- **The Farewell:** kinds `andromache`, `nurse`, `herald` (Idaeus, or Talthybius as variant `achaean`);
  props `astyanax` and `helmet` (`characters.createProp`); Hector's variant `bareHead` while
  `story.bareHead`, which also takes the helmet view off in first person.

- **The Ransom:** kind `priam`: white hair, a king's band and robe under a dark cloak, nothing in his
  hands. He kneels while `player.kneeling` (clip `kneel`; in first person the eye sinks).

A hero with `loadout.noAttack` strikes no one: every blow, throw, draw and rage is ignored, he raises no
guard, and the buttons for them go (`ctl-noattack`).

A chapter that fights toward the ships (+Z) sets `player.front = Math.PI`: the lock-on and a recenter
turn that way, and foes take their places on that side.

## Voices (tools/voice)

Every line is a recorded clip (`audio/voice/<key>.ogg`), rendered offline by `render_en.py` with
the open Kokoro-82M model (Apache-2.0) through Thermopylae's mastering chain (EQ, saturation,
compression, EBU R128 loudness, Opus). Text → British-English IPA by espeak-ng, with a table of
the traditional English readings of the Greek names. One voice per character (`voices_en.json`):
a grave British bard for the narrator, a deep steady Odysseus, a fierce young Achilles with an
edge, Hector the deepest of the heroes, a vast slowed-down river god, a whining Thersites. Lines
are delivered as speech, command or shout. `qa_en.py` checks them with Whisper (word error rate)
and DNSMOS (quality). Re-render after changing LINES:

    bash spartan/tools/voice/setup.sh --asr ; apt-get install espeak-ng
    ~/.cache/thermopylae-voice/venv/bin/python -I iliad/tools/voice/render_en.py [--only key1,key2]
    ~/.cache/thermopylae-voice/venv/bin/python -I iliad/tools/voice/qa_en.py

Details, timings and adding a speaker: `tools/voice/README.md`.

## Scenes (`gfx/world/sets/`)

- `camp`: the black ships along the strand, the kings' huts, the assembly, hearths, the race course,
  and the trench with its palisade and gate toward −Z (`setGateOpen`). In the Ransom the strip goes on
  outside the gate, and Priam's wagon can stand by the hut (`setWagon`, `sets/wagon.js`).
- `plain`: the litter of battle, the mound of Ilus, Troy far off, the Trojans' watch-fires (night),
  and the Thracian camp (only in the night raid: its colliders follow the chapter) or Priam's wagon
  (only in the Ransom).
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
