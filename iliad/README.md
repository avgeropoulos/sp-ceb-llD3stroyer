# Iliad

A first-person 3D game for Android that takes you through Homer's *Iliad*, as Achilles,
Odysseus, Menelaus, Diomedes, Hector and old Priam, in the order the poem tells it. It is built on the engine of **Thermopylae** (`spartan/`)
and keeps its sword, spear and shield fighting and its motion, touch and button controls, with the
bow and bare fists for the chapters that call for them.

**Iliad Heroes** is the same game in third person, made for a game controller. It is built from
`iliad-heroes/build.gradle.kts`, which packages this module's code and assets and starts the page
with `?view=third`.

The war is thirteen chapters, each an episode from the poem with its own task:

| | Chapter | Book | Hero | |
|---|---|---|---|---|
| I | The Quarrel | I | Achilles | The wrath of Achilles |
| II | Thersites | II | Odysseus | The army runs for the ships |
| III | The Duel | III | Menelaus | Menelaus and Paris |
| IV | Diomedes | V | Diomedes | The man who wounded the gods |
| V | Farewell | VI | Hector | Hector and Andromache |
| VI | The Night Raid | X | Odysseus | Odysseus and Diomedes |
| VII | Odysseus Alone | XI | Odysseus | Cut off on the plain |
| VIII | The Trench | XVIII | Achilles | Achilles shows himself |
| IX | Achilles Returns | XX | Achilles | The Myrmidons go to war |
| X | The River | XXI | Achilles | Achilles and Scamander |
| XI | Hector | XXII | Achilles | Before the Scaean gate |
| XII | The Games | XXIII | Odysseus | The footrace |
| XIII | The Ransom | XXIV | Priam | Priam and Achilles |

Between chapters a map painted like a black-figure vase shows the next leg, while the parts Homer
only tells are told. Every line is spoken, by a recorded voice per speaker (made offline with the
open Kokoro neural voice model; the phone's text-to-speech stands in if a clip can't play), with its
Homeric Greek and the Book and line it comes from.

See [STORY.md](STORY.md) for the design.

## Installing on your phone

Every push builds both APKs with GitHub Actions and attaches them to the branch's release:
`Iliad.apk` (first person) and `IliadHeroes.apk` (third person, for a controller). Open the one
you want on your phone in Chrome, then open the downloaded file. If Android asks, allow your browser
to install unknown apps.

### Updates

You only install it this way once. When a newer build is out, the title screen shows **Update
available**: tap **Update**, then **Install** in Android's installer. The new version installs
over the old one and keeps your progress and settings. The first time, Android asks you to allow
the game to install apps ("Allow from this source"); turn it on and go back.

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
and makes your next hit a critical), and raise the shield against arrows and stones. The
**might of Athena** (the RAGE ring; V on a keyboard) doubles your blows for a few seconds, and the
gifts of the gods change it.

Each chapter arms you as Homer does: sword, shield and spears on the plain, the bow on the night
raid and when Odysseus is cut off, bare fists in the camp.

* **The bow.** Hold **THROW** (labelled DRAW) to draw, release to loose: the longer the draw, the
  faster and harder the arrow. With no arrows left you go back to the sword.
* **Fists.** Hooks and jabs; SHIELD raises both forearms as a guard.
* **Swap** (Q on a keyboard) cycles through what the chapter gives you.

## The chapters

Each chapter opens with a card (its Book and place), sets its tasks in a line at the top of the
screen, with a gold beam over where to go, and ends with Homer's own words. Fall and you can try
that chapter again. **Continue** on the title screen starts from the furthest chapter you have
reached, and **Chapters** replays any chapter up to there. **Settings › Game › Difficulty** sets
how hard blows land on you: **Story** (half), **Hero** (as designed) or **Legend** (two fifths
more).

## How it's built

Plain JavaScript on three.js, with no build step, in a small Kotlin WebView host, forked from
Thermopylae's game (`spartan/src/main/assets/game/`). `STORY.md` is the design of the story mode;
`DESIGN.md` is the engine's.

* `js/game/chapters.js`: the chapters, every spoken line (with Greek and citation), end cards and
  the loadouts.
* `js/game/story.js`: the story director. Each chapter is a script (a generator) that sets the scene,
  spawns people, speaks lines, sets objectives and waits on them (`ctx.waves`).
* `js/ui/voyage.js`: the black-figure map between chapters. `js/ui/story-hud.js`: objectives,
  cards, the marker distance.
* `js/gfx/world/sets/`: the places (the camp, the plain, the river, the walls of Troy), shown with
  `world.setScene({ base, sets, time })`.
* `?view=third` (Iliad Heroes) switches to the third-person camera and opens How to play on the
  controller's page.

### Building and testing

```sh
./gradlew :iliad:assembleDebug                # APK at iliad/build/outputs/apk/debug/iliad-debug.apk
./gradlew :iliad-heroes:assembleDebug         # Iliad Heroes
node --test iliad/tests/unit/*.test.mjs       # unit tests
node iliad/tests/serve.mjs                    # play in a desktop browser at the printed URL
```

You can add `?debug=1`, `?view=third`, `?control=touch|motion`, `?grip=hilt|window`,
`?mode=battle&day=2` or `?quality=low|medium|high` to the page URL.

## Credits

The in-game list is under **Credits** on the title screen and in **Settings › Display**.

* three.js (MIT licence, © three.js authors; the licence ships in `lib/three/LICENSE`).
* The voices are made offline with the Kokoro-82M voice model by hexgrad (Apache-2.0), with
  espeak-ng (GPL-3.0) turning the text into phonemes; neither ships, only the clips.
* The music is made for the game and rendered offline with the **GeneralUser GS** SoundFont by
  S. Christian Collins and spessasynth_core (see `spartan/README.md`); only the audio ships.
* Homer's *Iliad*: lines quoted and adapted, from the public domain.
