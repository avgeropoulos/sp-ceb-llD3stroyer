# Odyssey

A first-person 3D game for Android that takes you through Homer's *Odyssey* as Odysseus, from the
fall of Troy home to Ithaca, in the order the poem tells it happened. It is built on the engine of
**Thermopylae** (`spartan/`) and keeps its sword, spear and shield fighting and its motion, touch and
button controls, and adds the bow, bare fists and the discus.

The voyage is thirteen chapters, each a place from the poem with its own task, not a wave of foes:

| | Chapter | Book | What you do |
|---|---|---|---|
| I | Ismarus | IX | Sack the Cicones' town, hold the shore when they return, get your men to the ships. |
| II | The Lotus-Eaters | IX | Find the three men who ate the lotus and drag them back to the ships. |
| III | The Cyclops | IX | Give Polyphemus the wine of Maron, blind him with the olive stake, escape under the rams. |
| IV | The Laestrygonians | X | Run the gauntlet of boulders to your ship and cut its cable with your sword. |
| V | Circe | X | Take the moly from Hermes, then rush at Circe with your sword while shielding her spells. |
| VI | The House of Hades | XI | Keep the shades from the blood with your sword until Tiresias comes. |
| VII | The Sirens | XII | Bound to the mast: keep your eyes on the sea while the Sirens sing. |
| VIII | Scylla and Charybdis | XII | Strike Scylla's six heads before they snatch your rowers. |
| IX | The Cattle of the Sun | XII | A month on Thrinacia: keep your starving men from the Sun's herds (shoot gulls to feed them), then live through Zeus' storm at sea. |
| X | Scheria | VIII | Hurl the discus past every Phaeacian mark. |
| XI | Irus | XVIII | A beggar at your own door: box the bully Irus. |
| XII | The Bow | XXI–XXII | String the bow, shoot through the twelve axes, then turn on the suitors. |
| XIII | Laertes | XXIV | Stand with your father and your son against the suitors' kinsmen, until Athena makes peace. |

Between chapters a sea chart painted like a black-figure vase shows your black ship sailing the
next leg on the real map of the Mediterranean, while the parts Homer only tells are told. Every line
is spoken, by a recorded voice per speaker (made offline with the open Kokoro neural voice model;
the phone's text-to-speech stands in if a clip can't play), with its Homeric Greek and the Book and
line it comes from. Gear gained on the way carries on: the wine of Maron, a year at Circe's table
(+25 health), the sword of Euryalus (+30% sword damage), helmet and shield from the storeroom.
The look follows the Late Bronze Age: boar's-tusk helmets, linen chitons, painted round shields,
the composite bow, black ships with painted eyes, megaron halls with red columns and frescoes.

See [STORY.md](STORY.md) for the design.

![Title screen](../docs/odyssey-title.jpg)

## Installing on your phone

Every push builds the APK with GitHub Actions, next to Rocco's Quest and Thermopylae:

1. On your phone, open
   **https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/download/latest-ccr-42666b14-qxwyll/Odyssey.apk**
   in Chrome.
2. Open the downloaded `Odyssey.apk`. If Android asks, allow your browser to install unknown apps.

### Updates

You only install it this way once. When a newer build is out, the title screen shows **Update
available**: tap **Update**, then **Install** in Android's installer. The new version installs
over the old one and keeps your progress and settings. The first time, Android asks you to allow
Odyssey to install apps ("Allow from this source"); turn it on and go back.

The game looks at launch, and again when you come back to it after an hour or more. To look
right away, open **Settings › Display › Updates**: it shows the version you have, and **Check**
says whether a newer one is out (then **Update** downloads it there too).

The game needs Android 7 or newer with an up-to-date Android System WebView, and a gyroscope for
the motion controls. Touch controls work on any phone.

## Controls

Pick **Motion**, **Touch** or **Buttons** under *Controls* on the title screen. Motion has two ways to hold the
phone, the **hilt grip** (upright) and the **window grip** (sideways): pick one under *Grip* on the
title screen or in Settings → Controls. The app turns to portrait for the hilt grip and stays in
landscape for the window grip, touch and buttons. **The Palaestra** (training) walks you through every move
with a practice dummy, and calibrates the motion controls to how hard you swing.

### Motion, hilt grip: the phone is the hilt of your sword

Hold the phone **upright in your fist**, like the handle of a sword, screen toward you. The blade
comes out of the top of the phone. Rest your thumb on the edge of the phone and keep your fingers on
the back, off the glass. Your guard: the phone upright in front of your chest, the top leaning a
little forward, so you can see the screen.

| Move | What you do |
|---|---|
| **Slash** | Swing the fist. The tip of the blade cuts the way it moves: sweep the top of the phone right or left (like a windscreen wiper), chop it forward and down for an overhead, or the diagonals. |
| **Uppercut** | Lower the blade toward the ground ahead first, then swing it up. (From the upright guard, tipping the top back is the spear's cock-back, never a cut.) |
| **Stab** | Punch the phone straight forward, then draw it back. |
| **Shield** | Press the glass with your thumb to raise the aspis; lift it to lower it. |
| **Shield bash** | Thumb on the glass, then punch forward. |
| **Change foe** | The view locks onto a foe and turns to face him by itself. Swipe your thumb across the glass, left or right, to turn to the next foe that way. Swipes made while the phone is still swinging don't count. |
| **Throw the spear** | Tap the weapon button (top right) to take the spear. Cock the phone back behind your shoulder like a javelin (a buzz tells you it's armed), then snap it forward, fist closed. The spear flies at the foe you're locked onto, and the camera follows it in slow motion until the phone is back at your guard. |
| **Combos** | As in the window grip: right-left (The Dioscuri), right-left-right, up then down (Sacker of Cities), bash then stab, and more. |

You can't see the screen while you swing, so the phone tells you with vibrations: one knock for a
hit, a rattle when his shield took it, a knock and a long buzz for a kill, one long buzz when you're
hurt, and two long buzzes when someone attacks you from behind (with **Auto-turn** on, in Settings
→ Controls, the view also turns to him). Back at guard, a tag on the locked foe shows how your last
strike went. Earbuds help: your fist covers the speaker.

The corner buttons, for your other hand, are **pause** (top left) and **sword/spear** with your
spear count (top right; it switches when you lift your finger). With *Left-handed* on in Settings,
everything is mirrored.

**Safety:** the phone is only held by your grip. **A wrist strap, or a ring grip on the back of the
phone, is strongly recommended.** Hold it firmly in your fist, and clear the space around you,
behind you too: the spear's cock-back reaches behind your head. **A firm flick is enough;**
swinging harder does nothing more, and the game tells you to ease off if you swing too hard.

### Motion, window grip: the phone is your sword

Hold the phone in landscape with the screen toward you, as if you were looking through it. The
blade points where you look.

| Move | What you do |
|---|---|
| **Slash** | Swing the phone. The blade cuts the way you swing: right, left, overhead, uppercut or the diagonals. |
| **Stab** | Push the phone straight forward, then draw it back. |
| **Shield** | Press your thumb on the glass to raise the aspis. Rest your thumb on the frame to lower it. |
| **Shield bash** | With the shield up, push the phone forward. |
| **Throw the spear** | With the spear in hand, raise the phone beside your head, then throw overhand. The camera follows the spear in slow motion: look back at the phone to watch it fly. |
| **Look around** | Turn your body. Swings don't move the view. |
| **Combos** | Chain strikes without returning to guard: right-left (The Dioscuri), right-left-right (Rage of Ajax), up then down (Sacker of Cities), bash then stab (the Death of Hector), and more. |

The corner buttons are **pause** (top left), **sword/spear** with your spear count (top right)
and **recenter** (top middle).

**Safety:** hold the phone firmly and use a wrist strap if you have one. Clear the space around
you. **Never let go when you throw:** a firm flick is enough.

### Both grips

Gentle swings count too: the Palaestra measures how hard you swing and suggests a sensitivity (each
grip keeps its own). If your slashes come out mirrored, turn on **Swap swing left/right** (or
**up/down**) under Settings → Controls; the Palaestra also notices and fixes a mirrored phone by itself.

### Touch

* **Left thumb:** the stick moves you. **SHIELD** (hold) blocks. Swipe up from it, or tap
  **BASH**, to bash.
* **Right half of the screen:**
  * A fast swipe slashes in that direction.
  * A tap stabs.
  * A slow drag looks around.
* With a spear in hand, hold **THROW** to wind up and release it to throw.

### Buttons

Every move is a button: nothing to swipe, drag or swing. As in the hilt grip, the view locks onto
a foe and turns with him, and your strikes and spears go at him.

* **Left thumb:** the stick in the corner moves you (push further to go faster). **SHIELD** (hold) blocks, and
  **BASH** bashes.
* **Right thumb:** the sword pad. Each arrow cuts the way it points: ← and → slash, ↓ chops
  overhead (over a wicker shield), ↑ cuts upward, and the corners cut diagonally. **STAB** is in
  the middle.
* **Change foe:** tap a foe on screen to face him, swipe sideways on the open ground, or tap
  **‹ FOE** / **FOE ›** above the sword pad.
* With a spear in hand, hold **THROW** to wind up and release it: the spear flies at the foe you face.
* Combos: → then ← (The Dioscuri), ↑ then ↓ (Sacker of Cities), the two lower corners (the Cross of
  Ares), STAB three times (Charge of the Myrmidons), BASH then STAB (the Death of Hector).

### Keyboard and mouse (in a desktop browser)

* WASD moves, and the mouse looks.
* Left-drag slashes, and a left click stabs.
* Right mouse button, Shift or K holds the shield. F bashes.
* Q swaps weapon, and R or the middle button throws.
* Arrow keys slash, and Space stabs.
* C recenters. Esc or P pauses.
* Z and X turn the lock to the next foe on the left or right (the hilt grip's thumb swipe).

## Fighting and weapons

Everything from Thermopylae's sword and shield carries over: watch for the wind-up and its red
chevron, block with the shield (just before the blow lands for a perfect block, which staggers him
and makes your next hit a critical), and raise the shield against arrows and boulders. The
**might of Athena** (the RAGE ring; V on a keyboard) still doubles your blows for a few seconds.

Each chapter arms you as Homer does: sword, aspis and spears on the beaches, the bow in the hall,
bare fists against Irus, a stone discus at the Phaeacian games, nothing at all at the mast.

* **The bow** (a composite bow of horn and sinew). Hold **THROW** (labelled DRAW) to draw, release
  to loose: the longer the draw, the faster and harder the arrow (up to a head-shot critical). A tap,
  swipe or stroke is a quick shot. In motion control, a wind-up draws and the next swing looses. The
  quiver count shows by the weapon button; with no arrows left you go back to the sword.
* **Fists.** Hooks and jabs; SHIELD raises both forearms as a guard, and a perfect guard counters with
  a knockdown.
* **The discus.** Hold HURL to wind up, release to throw; throw high (about 35°) and hard to go
  past the marks.
* **Swap** (Q on a keyboard) cycles through what the chapter gives you.

## The voyage

The chapters are listed at the top. Each one opens with a card (its Book and place), sets its tasks
in a line at the top of the screen, with a gold beam over where to go (and a bronze arrow at the
edge of the screen when it is behind you or out of view), and ends with Homer's own
words. Fail a task (fall, or let the shades drink the blood) and you can try that chapter again.
**Continue** on the title screen starts from the furthest chapter you have reached, and
**Chapters** replays any chapter up to there. **Settings › Game › Difficulty** sets how hard
blows land on you: **Story** (half), **Hero** (as designed) or **Legend** (two fifths more). The sea chart
comes between chapters, with **Skip** to go straight on.

## How it's built

The Odyssey is a fork of Thermopylae's game (`spartan/src/main/assets/game/`): plain JavaScript
on three.js, with no build step, in a small Kotlin WebView host. `STORY.md` is the design of the
story mode; `spartan/DESIGN.md` is the engine's.

* `js/game/chapters.js`: the chapters, every spoken line (with Greek and citation), end cards, the
  places and legs of the voyage map, and the rewards.
* `js/game/story.js`: the story director. Each chapter is a script (a generator) that sets the scene,
  spawns people, speaks lines, sets objectives and waits on them; it stands where Thermopylae's wave
  director stood (`ctx.waves`).
* `js/ui/voyage.js`: the black-figure sea chart between chapters. `js/ui/story-hud.js`: objectives,
  cards, the marker distance.
* `js/gfx/world/sets/`: one set per place (the Cicones' town, the Lotus-Eaters' shore, the Cyclops'
  cave, the Laestrygonian harbour, Aiaia, the grove of Persephone, the ship, the Sirens' isle, the
  strait, Scheria's games, the courtyard, the megaron, Laertes' orchard), shown with
  `world.setScene({ base, sets, time })`.
* `js/gfx/characters/`: the Homeric people (companions in boar's-tusk helmets, Telemachus, Circe,
  Hermes, Athena, Tiresias, the Lotus-Eaters, Irus, the Phaeacians, the kinsmen) and Scylla.
* `js/game/player.js`, `js/gfx/viewmodel.js`: the bow, fists and discus, and the per-chapter loadout.

### Building and testing

```sh
./gradlew :odyssey:assembleDebug              # APK at odyssey/build/outputs/apk/debug/odyssey-debug.apk
node --test odyssey/tests/unit/*.test.mjs     # unit tests
node odyssey/tests/serve.mjs                  # play in a desktop browser at the printed URL
node odyssey/tests/e2e/smoke.mjs              # end-to-end run in headless Chromium (needs Playwright)
```

You can add `?debug=1`, `?control=touch|motion`, `?grip=hilt|window`, `?mode=battle&day=2` or
`?quality=low|medium|high` to the page URL.

Credits: as for Thermopylae. The music is rendered with the **GeneralUser GS** SoundFont by
S. Christian Collins and spessasynth_core (see `spartan/README.md`). The Odyssey quotations are
from Homer, in the public domain.
