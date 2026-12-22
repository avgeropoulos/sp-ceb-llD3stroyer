# Team Up! 3D (Godot) — 3D TOYS and PAPER looks

A 3D version of **Rocco & Blocky: Team Up!**, built with Godot 4.5 (Mobile renderer), in two looks
you switch with the **LOOK** buttons on the title screen (remembered in `user://look.cfg`, `scripts/look.gd`):

* **3D TOYS** (the default): chunky 3D models built from shapes in `scripts/toys.gd` (cartoon shading,
  dark outlines, hand-written walk / jump / mine / slam animations, 3D trees, coins, flags and shots).
* **PAPER**: flat sticker cutouts standing in the world of real 3D blocks, like a pop-up book.

Both looks run exactly the same game code; only the pictures change (`Actor.model` vs `Actor.sprite`,
`Level.prop()` builds a toy or a paper prop).

## The level: 1-1 Meadow Mine

* **One hero at a time**, like the real game: Rocco **or** Blocky is out, with **Sparky**.
  **SWAP** goes Rocco → Blocky → Sparky → Rocco (the button shows who's next).
* **Rocco** jumps high and has a **double jump**. ACTION is a **LONG JUMP** on the ground and a
  **BUTT SLAM** in the air (it breaks the block under him and knocks over bad guys nearby).
  Jumping up into a **? block** bonks it open.
* **Blocky** swings his pickaxe (**MINE**): the block in front, or the one under him if nothing's in front.
  Stone takes 2 hits, iron and gold 3, diamond 4. Bedrock never breaks. A wall early on is there for Blocky.
* **Sparky** is fast and jumps highest. As the helper he zaps a nearby bad guy every few seconds;
  played himself, ACTION is **ZAP**. **SUPER** fills up over 25 seconds: **Thunderbolt** hits everything nearby.
* Bad guys: **Grumblers** (stomp them), **Skelly Archers** (they flash a red **!** and shoot), and
  **Krag Jr.** in his hover-pot at the end. He drops spike balls and swoops down: stomp him when he's low.
* 5 hearts. Run out and you go back to the checkpoint with full hearts. Falling in a pit costs one heart.
* Dennis the dog shows you the way. Rocco talks with the phone's Italian voice.
* **Real-sounding voices** (`scripts/voices.gd`, `VoiceCast`): everybody who talks gets their own real person
  from the phone's voices (the most lifelike first: internet and "natural/premium" voices, never the robot
  eSpeak/Pico ones if there's anything better), a man's or a woman's voice where it fits (Google's voice codes,
  Apple and Microsoft names), Italian for Rocco and Lucky, and only small pitch/speed nudges (0.88-1.15: the old
  big pitch changes made chipmunks and robots). King Bombo and Krag Jr. have their own voices now (they used to
  speak with Rocco's), Dennis barks for real in the movies, and a voice that won't talk (not downloaded, or an
  internet voice while offline) is dropped and everyone is cast again. Lines are tidied (`VoiceCast.tidy`: words in
  CAPITALS aren't spelled out) and a new line waits for one that only just began instead of cutting it off.
  Tests: `tests/voice_check.gd`.
* The music is the real Team Up! songs (rendered from `core/` Songs.kt).

## Character animation (3D toys)

Everyone blinks (eyes are their own little pieces, `Toys.eyes` / `p.eyes`), breathes and looks around when
standing. Running: arms swing against the legs, hips twist, the body bounces, leans forward with speed and banks
into turns (`p.lean` / `p.roll` in `Toys.pose`). Jumps stretch on the way up and tuck at the top, falls spread
the arms, landings from high up squash and puff dust (`Actor.land_v`). Blocky's pickaxe winds up, strikes and
follows through. Partners gallop with a hop and a wagging tail, Sparky boings, ghosts sway, birds flap. The
clear screen has a little victory dance. The paper look bounces, breathes and stretches the cutouts too.

## Worlds and the rocket

At home, walk onto the **ROCKET** launch pad to take off. The **sky map** has floating islands: your **home**
and one island per world. Landing is easy:

* **Tap an island** (or its floating name), or one of the **island buttons** along the bottom (HOME, then every
  world; locked ones say LOCKED): the rocket flies there by itself and lands (autopilot, `SkyMap.fly_to`).
* Or steer with the stick (all the way = BOOST; the stick always takes over from the autopilot). Over an island,
  let go and the rocket drifts to its middle; **LAND** (or JUMP) works anywhere within 7 blocks of the middle.
* Worlds unlock in order; finishing one puts you back in the rocket over it. Test: `tests/map_check.gd`.

| World | Look | New bad guy | Krag Jr. |
|---|---|---|---|
| 1-1 Meadow Mine | grass, trees, ore hill | Grumblers, Skelly Archers | 18 HP |
| 2-1 Frosty Peaks | snow, pine trees, snowmen, slippery **ice** fields, ice platforms | **Penguin**: "!" then a belly slide | 24 HP |
| 3-1 Sunset Dunes | sand, cacti, palms, sunset sky, sandstone pillars to hop | **Scorpion**: raises its tail "!" then lunges | 30 HP |
| 4-1 Spooky Swamp | dark purple sky, thick mist, mossy ground and mud bogs, dead trees, pumpkins, gravestones | lots of Skelly Archers | 36 HP |
| 5-1 Moon Base | starry black sky, grey moon dust, round craters, moon rock with diamonds; **low gravity** (0.6: jump way higher) | Grumblers in space | 42 HP |
| 6-1 Lava Land | dark red sky, basalt rock with glowing cracks, **lava pools** (touch one: OUCH! you bounce up high and lose a heart, like Mario 64), basalt spikes | bombers, spikies, cactus-men | 48 HP |
| 7-1 Candy Kingdom | pink sky, pink frosting on cake hills (whipped cream on top), **lollipop trees**, gumdrops, cotton-candy trees in pink / lilac / lemon | hoppers, buzzers, boohoos | 54 HP |
| 8-1 Beach Bay | blue sky, sand sloping down to the **sea** (shallow water: you wade at 2/3 speed), palms, sandcastles, beach balls | scorpions (crabs), hoppers | 60 HP |
| 9-1 Jungle Jamboree | deep green jungle, tall trees, **giant mushrooms**, flower patches everywhere | hoppers, buzzers, skellies | 66 HP |
| 10-1 Cloud Castle | high in the sky: **floating cloud islands** with cloud bridges to every challenge (fall off and you're back where you were safe), rainbow arches, gold pillars, gravity 0.85 | buzzers, boohoos | 72 HP |

* Each world has its own song (the real Team Up! snow and desert tunes). Ice: slow to start, slow to stop.
* Adding a world: `Worlds.ORDER` + `INFO` (name, song, sky, fog, map spot, boss HP, optional `cloud` tint and
  `gravity`), then the theme dictionaries at the top of `level.gd` `generate_open` (seed, top / sub / theme
  blocks, foe2, mirror, terrain shape), `_world_extras` (its decorations), `FOES_BY_WORLD`, the sky map island
  props in `skymap.gd`, and the CI `open_check` world loop.

### Colour

Every block has its own gentle colour (`level.gd` `block_color`, per-instance MultiMesh colours): a tiny random
brightness change plus big soft patches from noise (yellow-green to deep-green grass, warm / cool sand, peach /
pink / lavender frosting...). Leaves use a light grey texture (`t_leaves_tint`) coloured per tree: green, or
**autumn** yellow / orange / red in Meadow, Frosty Peaks and at home, cotton-candy colours in Candy Kingdom.
Instance colours are capped at 1 (they can only darken / tint), so bright textures + tints. Clouds are tinted
per world (`INFO.cloud`), lava glows (its own emissive material) and water is shiny. More flower patches and
giant block mushrooms in Meadow and the Jungle.

### Mario 64-style courses

Every world is laid out like a Mario 64 course (`level.gd` `_course_heights` / `_course_build`, data in
`Level.COURSE`; the moving parts are in `scripts/course.gd`):

* **The big mountain** in the middle (like Bob-omb Battlefield): a path winds round and round it up to a flat 9x9
  **summit** (`level.summit_spot`, where KING BOMBO waits). The path climbs one block at a time: heroes now
  **step up** single blocks by walking (`Actor._step_up`), so slopes feel like Mario 64, not Minecraft. Wooden rail
  posts, two **wooden bridges** over gaps, coins all the way up, and a few bad guys walking down it.
* **The CANNON** by the start: walk into it, push the stick to aim (a dotted line shows where you'll land), JUMP or
  ACTION to fire. It aims at the **floating island** high in the sky (coins, a ? block and a red coin up there).
* **The Chompy's corner**: a fenced pen with the Chompy on its post, guarding a ? block on a gold step.
* **The fortress** round the TALL TOWER, the **secret cave** hill, the **sky steps**, the castle at the back.
* Each world's own shape and landmark:

| World | Course |
|---|---|
| Meadow Mine | Bob-omb Battlefield: green mountain with a dirt path, pond, flower garden with a fence |
| Frosty Peaks | Cool Cool Mountain: a white snow mountain whose path winds round 1.5 times; its inside lane is an **ice SLIDE** (let go of the stick and WHOOSH down); a log cabin |
| Sunset Dunes | Shifting Sand Land: a stepped **pyramid** to climb, with a tunnel into a treasure room inside; **quicksand** (mud) slows you |
| Spooky Swamp | a gloomy stone mountain and a two-floor **haunted mansion** with ghosts |
| Moon Base | a moon-rock mountain among the craters (low gravity) |
| Lava Land | a basalt volcano in a **lava moat** with one stone bridge |
| Candy Kingdom | a giant striped **layer cake** to climb |
| Beach Bay | a sandstone mountain with a boardwalk path, an old **pirate ship** in the bay |
| Jungle Jamboree | a tall, steep green mountain, a pond, giant mushrooms |
| Cloud Castle | a cloud mountain with a plank path; **plank bridges** join the floating cloud islands |

Test: `tests/course_check.gd -- [toy] <world>` really walks Rocco up the path to the summit (no jumping), fires the
cannon onto the island, rides the Frosty Peaks slide (must be fast) and checks the quicksand.

### Open worlds and stars

Every world is a big **open 96 x 96 world** (like the home) with the turning camera: drag the right side of
the screen to look around, the stick walks where the camera looks. Hills, block trees, ore rocks to mine and bad
guys wandering about (they walk in any direction now). Find the **5 stars** (top of the screen); floating gold
names show where each challenge is from far away, and the closest one's hint shows under the stars:

| Star | How |
|---|---|
| BAD GUY CAMP | beat all 5 bad guys at the camp, then grab the star |
| TALL TOWER | climb the stairs round the tower (a ? block above the top) |
| SECRET CAVE | the tunnel into the big hill is blocked by rock: dig through with Blocky |
| SKY STEPS | jump up 7 floating steps to a little island (Rocco's jump) |
| COIN HUNT | collect 40 coins (coin trails lead from the start to every challenge); the star is at the start |

All 5 open the **gold gate** of **Krag Jr.'s castle** (its walls can't be mined). Inside, Krag Jr. circles,
throws spike balls and dives; beat him and the flag comes down: touch it to finish the world. Stars found are
saved with the file (`stars`). Frosty Peaks is a mirror image of the layout, taller and peaky, with ice ponds.

**8 layouts.** The worlds don't all look the same: each one uses one of 8 layouts (`Level.layout_of`), flipped
left/right, with the BAD GUY CAMP and SECRET CAVE swapped round, and the TALL TOWER and SKY STEPS swapped round.
Worlds next to each other never share a layout; Meadow keeps the first one, and the old flipped worlds
(Frosty Peaks, Moon, Candy, Cloud, Crystal) stay flipped. The coin trails follow the challenges wherever they go.
Nobody can slip through the invisible walls round an open world any more (`Actor.move` keeps every
actor inside: a push out of the wall used to be able to flip a hero standing right at the edge to the far side
of it, stuck outside the map).
Because things land in different places now, a world's own toys (sandboxes, pools, magnets, ovens...) are
placed first, and if random tries miss, `Level._fill_spots` walks the whole map to find room for enough of them.
Red coin pillars need open flat ground all round (`_open_around`), and lost Dennis always waits south of the castle.

* Code: `level.gd` `generate_open()` (+ `_castle`, `_camp`, `_tower`, `_cave`, `_sky_steps`, `keep_out`),
  `scripts/openplay.gd` (stars, floating names, gate, flag), `foes.gd` `_tick_open` / `_kragjr_open`.
* Test: `tests/open_check.gd -- [toy] meadow|frost|dunes`: Rocco really jumps every sky step and tower stair
  (real physics), Blocky digs the cave, the camp, 40 coins, the gate, Krag Jr. and the flag.

### Quests, Mario 64 style

Each world now has **8 stars** (5 still open the gate) and you go for **one quest at a time**:

* **STAR SELECT** when you land: a card per star (name, GOT IT! if found), tap a card then tap again (or GO!).
  Stars are kept for good per world (`stars_w` in the save), so a second visit shows them gold and the gate is
  already open. Pause -> **STARS** switches quest any time. Continuing a mid-world save keeps your quest.
* The **current quest** shows everywhere: a big banner ("STAR 2: TALL TOWER"), a gold **light beam** on the spot
  (it follows the nearest red coin / the BIG GRUMBLER / Dennis), an **arrow at the screen edge** with the
  distance when it's off screen (a bouncing arrow over it when it's on screen), its floating name, sparkles when
  you're close, and a panel at the top with the goal and progress ("Left: 3", "Red coins 5 / 8").
* **YOU GOT A STAR!**: everything stops, the camera swings round, Rocco holds the star up, fanfare, star count;
  then the next quest not done yet is picked by itself. Any star still counts, in any order.
* New stars: **RED COINS** (8 red coins: on the tower, the sky steps and little pillars; the star appears on a red
  circle), **BIG GRUMBLER** (beat the mini-boss), **LOST DOG** (Dennis is lost far away: find him, he follows
  you, walk him back to his doghouse by the start).
* Code: `openplay.gd` (`open_select`, `pick`, `target_pos`, `progress`, beam, red coins, `_dog_step`,
  `celebrate`), `level.gd` `_more_quests`, `hud.gd` `_draw_stars` / `_draw_quest_arrow` / `_draw_select` /
  `_draw_stargot`, states `starselect` and `stargot` in `main.gd`. Tests that enter worlds without testing
  this set `OpenPlay.select_enabled = false` (the robot and `Cutscene.enabled = false` skip it too).
* Test: `tests/quest_check.gd` (star select, picking, beam, arrow, the star moment, next quest, pause STARS,
  save and continue); `open_check.gd` now also collects every red coin (and really jumps onto a pillar), beats
  the BIG GRUMBLER and walks Dennis home.

### Giant paintings (Mario 64 style)

Every open world has **3 GIANT PAINTINGS** (6 x 4.4 blocks, thick gold frames with corner knobs, the course's
name on a plaque underneath): one on Krag Jr.'s castle's **west wall**, and two out in the world on their own
stone walls with a gold top (on flat ground found by `_paint_ground_ok`, facing the start; if there's no good
place they go on the castle's north / east walls). Each picture shows its course in the world's colours
(`Painting.picture(world, kind)`) and **ripples like water** when you come close; once you have its star it
**sparkles**. They hang a little too high to walk into: **JUMP into one** (WHOOSH!) to visit its course:

| Course | What you do | Star |
|---|---|---|
| SKY CLIMB | 16 platforms floating up into the painting's sky (coins, 2 Grumblers, a ? block) | on the gold platform at the top |
| SECRET SLIDE | a long switchback ice slide that carries you down (steer a little with the stick); the clock starts when you leave the start pad | get to the gold pad at the bottom in **45 s** (too slow: back to the top) |
| RED COIN MAZE | a hedge maze (8 x 8 rooms) on a floating island: find the **8 red coins** | appears back at the start |
| BIG BRAWL | a round arena in the sky with the **BIG GRUMBLER** and two Grumblers (and a ? block) | appears in the middle when he's beaten |

Each world gets 3 of the 4 kinds (`Level.paint_kinds`: they rotate through the worlds). Falling off puts you back
on the last place you stood (the slide: back to the top); fall **3 times** and the painting spits you back out.
The goal and progress (time, red coins, the Big Grumbler's health) show at the top of the screen. Getting the star
(or falling out) takes you back into the world **next to that painting**, with the world as you left it.

* Stars `painting1` .. `painting3` on the STAR SELECT (named after the course) and they count like any star.
  Old saves' single `painting` star becomes `painting1` (`OpenPlay.migrate`, also the saved current quest).
* Code: `level.gd` `_painting_spot(start)` / `_add_painting` (`world_paintings`: pos, normal, tangent, stand,
  kind, id), `generate_bonus(world, kind)` + `_bonus_sky` / `_bonus_slide` (`slide_path`) / `_bonus_maze`
  (`red_bonus`, `maze_open`) / `_bonus_boss`; `scripts/painting.gd` (any facing, picture per kind, ripple shader,
  frame, `touching` / `jump_in`), `scripts/bonus.gd` (per kind: slide push + timer, red coins, the brawl,
  `progress()`, falls); `main.gd` `enter_painting(idx)` (`Boot.painting`), `leave_bonus()` (adds `painting<idx>`).
* Test: `tests/painting_check.gd [-- toy] [world ...]`: in every world, all 3 paintings: clear flat ground in front,
  Rocco really jumps in, falls out 3 times once, then finishes the course (every sky jump really jumped, the slide
  really slid in time, every red coin reachable through the maze and picked up, the Big Grumbler beaten), gets the
  star and is back by that painting with the star saved; the old-save migration; plus the FIRE FLOWER checks.

### More bad guys (open worlds)

| Bad guy | What it does | How to beat it | Where |
|---|---|---|---|
| BUZZER (bee) | buzzes in wavy circles, then "!" and dives at you | stomp / attacks | Meadow |
| HOPPER (frog) | big frog hops toward you | stomp / attacks | Meadow |
| BOOHOO (ghost) | hides its face when the camera looks at it; floats after you (through walls) when you look away | stomp / attacks | Frost |
| BOMBER (walking bomb) | lights up when you're close, chases you, then BOOM: breaks blocks around it (not the castle) | hitting or stomping it lights the fuse: run! | everywhere |
| CHOMPY (ball on a chain) | bounces round its post, lunges when you come close (the chain stops it) | attacks only (too hard to stomp) | one per world |
| SPIKY (spiky shell) | wanders about | attacks only: stomping it hurts YOU | everywhere |
| BAT | hangs under the sky steps, swoops at you when you're below | stomp / attacks | sky steps |
| MUMMY | shuffles after you | stomp / attacks | Dunes |
| SNOWBALL ROLLER | "!" then rolls at you, getting bigger, crumbles when it hits something | stomp / attacks | Frost |
| CACTUS-MAN | stands still and throws needles | attacks only (spiky) | Dunes |
| BIG GRUMBLER (mini-boss) | a huge crowned Grumbler with a health bar; "!" then charges | lots of stomps / attacks (+10 coins) | guards a ? block in every world |

Which bad guys wander each world: `level.gd` `FOES_BY_WORLD` (add a line for a new world; `"default"` otherwise).
Code: `foes.gd` `FOES2` / `_tick_foe2`, models `toys.gd` `_foe2` / `_pose_foe2`, pictures `gen_art.py` `foes2()`.
Test: `tests/foes_check.gd -- [toy]` (each one moves/attacks, is beaten the right way, the bomb breaks blocks,
the ghost hides when looked at).

## Castle bosses: Krag Jr., the Kraglings, King Krag and Dry Krag

Every world's castle has its own boss (`scripts/bosses.gd`, `Bosses.BY_WORLD`). Our own look-alike designs with
made-up names. The boss's name is on its health bar (under the star row) and in the castle / victory cutscenes.

| World | Boss | What it does |
|---|---|---|
| 1-1 Meadow Mine | KRAG JR. (TINY KRAG on later visits) | flies, throws spike balls, dives |
| 2-1 Frosty Peaks | ZIPPO KRAG (blue mohawk) | shell spin dashes + magic wand |
| 3-1 Sunset Dunes | ROCKO KRAG (spiky shell) | double ground-pound jumps (shockwave: jump to dodge!) + spike balls |
| 4-1 Spooky Swamp | DRY KRAG JR. (skeleton, bony copter) | like Krag Jr. plus blue fire puffs |
| 5-1 Moon Base | MAESTRO KRAG (wild blue hair) | wand fans + a ring of 8 magic shots |
| 6-1 Lava Land | DRY KRAG (skeleton King Krag) | blue fire, thrown bones, stomps; **falls apart and gets back up once** |
| 7-1 Candy Kingdom | GLAMMA KRAG (pink bow) | magic rings, spike balls, shell spins |
| 8-1 Beach Bay | BRUTO KRAG (big and bald) | fire breath + stomps |
| 9-1 Jungle Jamboree | SPECS KRAG (glasses, rainbow mohawk) | teleports next to you, then wand shots |
| 10-1 Cloud Castle | KING KRAG | fire breath, stomps, shell spin, spike balls |

Walking bosses (`foes.gd` `_boss_open`) chase you, shout "!", do an attack, then are **tired** for a moment:
that's the time to stomp them. They get faster below half health. Bosses' shots: `flame`, `blueflame`, `magic`,
`bone` (`main.gd` `BOSS_SHOT_PICS`). Models: `toys.gd` `_turtle_boss` / `_drykragjr` (`BOSS_LOOK`); paper pictures:
`tools/gen_art.py` `bosses()`. Test: `tests/boss_check.gd [-- toy]` fights every world's boss (attacks happen, it
takes damage, Dry Krag falls apart and comes back once, the flag comes down).

**Dry Krag's corner bombs:** like King Krag's tail grab, Dry Krag can be grabbed by the tail, spun and thrown.
His arena has **4 spike bombs, one in each corner** (`grab.gd` `_place_corner_bombs`); throw him into one and he
loses a quarter of his health. Test: `tests/grab_check.gd` (`_dry_krag`).

## Day and night, weather and fireworks (`sky.gd`, `weather.gd`, `fireworks.gd`)

* **Day and night**: at home a whole day takes 6 minutes. The sun crosses the sky, sunrise and sunset paint it
  orange and pink, and at night a big moon rises, stars twinkle, shooting stars zip past, LANTERN blocks glow
  brighter, WINDOW blocks light up and fireflies come out. Moonlight keeps it bright enough to play. At night a
  **SLEEP** button (top right) skips to morning. In the worlds time moves slowly and only tints the world's own
  sky (never really dark). There is a soft glow round the sun and faint sun shafts in the afternoon.
* **Weather** (changes every minute or so): rain with splashes, grey skies and thunder flashes (meadow, jungle,
  swamp, beach, home) and a **rainbow** when it stops; snowfall (frosty peaks, sometimes home); blowing sand
  (dunes); floating embers (lava); candy sparkles; star dust (cloud castle, moon).
* **Fireworks**: a little show for every star, a bigger one when the gold gate opens and a huge one when a castle
  boss is beaten. At home, stand by the **FIREWORKS** launcher next to the MOVIES TV and tap **BOOM!**.
  Every rocket and burst frees itself afterwards (checked by the test).
* Cheap on the tablet: GPU particles that follow the camera, colours updated a few times a second, no extra lights.
* Code: `DayNight` (`tod` 0..1, `night`, `dusk`, `sleep()`), `Weather` (`set_weather`, `KINDS`), `Fireworks`
  (`play_show(kind, at)`, `play_show_ahead(kind)`), set up in `main._setup_sky`. Test: `tests/sky_check.gd`.

## Power-ups

A **FIRE FLOWER** always waits near the start of every world, and it's the most common thing in ? blocks.
? blocks often give a power-up (it rises out of the block; mushrooms slide off along the ground like the
2D game), and about 8 lie around each open world (one near the start, one on the tower stairs, one in the
secret cave). Whoever you steer gets it, and it moves to the next hero when you SWAP. The HUD (top right)
shows the power and a ring for the time left.

| Power | What it does | How long |
|---|---|---|
| BOOM FLOWER | ACTION lobs a bomb in an arc (two out at most). It blows up where it lands: every bad guy close by is hit, bosses too (a little). Your own bombs never hurt you (`Powers.boom`, shot `"pbomb"`) | until you're hit |
| FIRE FLOWER | ACTION throws bouncing fireballs, two at a time (never more than 2 out, like Mario); a fireball beats any normal bad guy in one hit and burns leaves | until you're hit |
| THUNDER FLOWER | ACTION throws a fast lightning bolt (two at a time); from the bad guy it hits, lightning jumps on to up to `CHAIN` (3) more, each within `CHAIN_R` of the last, for `CHAIN_DMG` each (`Powers.bolt_hit`, shot `"bolt"`) | until you're hit |
| BOOMERANG FLOWER | ACTION throws a boomerang (one at a time): it flies out for `BOOMER_OUT` s through bad guys and walls, then comes back to you; each bad guy is hit (`BOOMER_DMG`) once on the way out and once on the way back (`Powers.boomer_step`, shot `"boomer"`) | until you're hit |
| GOLD FLOWER | ACTION throws bouncing gold balls (two at a time): a bad guy it beats turns into 5 coins (a boss pays 2 a hit), and a BRICK it hits turns into 3 coins (`Powers.gold_hit` / `gold_wall`, shot `"goldball"`) | until you're hit |
| ICE FLOWER | ACTION throws ice balls: bad guys become ice blocks you can stand on (4.5 s) | until you're hit |
| SUPER MUSHROOM | big, one free hit, head-bumps smash blocks | until you're hit |
| MINI MUSHROOM | tiny (fits small gaps), jumps 30% higher | 15 s |
| SUPER STAR | rainbow, nothing hurts, touching bad guys beats them, faster, faster music | 12 s |
| WING CAP | hold JUMP to fly up | 12 s |
| PROPELLER | JUMP in the air = a big spin up, hold JUMP to float down | 15 s |
| METAL CAP | shiny and heavy: nothing hurts, flattens bad guys, stomps shake, no double jump | 12 s |
| BLUE CAP | see-through: nothing hurts, bad guys pass right through you, and pushing into a wall for a moment walks you through it (up to 8 blocks thick, only to a spot with ground) to find hidden places (`powers.gd` `_ghost_step`) | 15 s |
| LIFE MUSHROOM | all hearts back | right away |

* Code: `scripts/powers.gd` (`Powers`: items, effects, frozen bad guys, HUD ring; toy models in `item_model`,
  paper pictures `art/pw_*.png` from `tools/gen_art.py` `power_items()`). `main.gd` only calls into it
  (`_setup_powers`, `_power_speed` / `_power_jump`, and one line each in `_open_mystery`, `_action`, `hurt_hero`,
  `_update_foes`, `_step`). Test: `tests/power_check.gd`.

## Cutscenes and MOVIES

Little movies with black bars, speech bubbles and the voices (tap to skip after 1 second), in `scripts/cutscene.gd`:

| Scene | When |
|---|---|
| KRAG JR. STEALS THE STARS | the first time a file arrives home: Krag Jr. flies in with every world's stars, Dennis leaps into his copter and gets carried off |
| BONK! | walking up to Krag Jr.'s castle without 5 stars: he bonks his head on his own gold gate |
| KRAG JR.'S CASTLE | all 5 stars, inside the castle, before the fight |
| HOORAY, DENNIS! | after beating Krag Jr.: his copter crashes, Dennis pops out, everyone cheers |
| BANANA PEEL, STUCK PICKAXE, ACHOO!, DENNIS ZOOMIES | funny ones: sometimes when you get home or grab a star (30%, never two within 90 s, never the same twice in a row) |

Seen scenes are saved (`scenes_seen`). At home, stand by the **MOVIES** TV (next to the welcome sign, or any TV you
place) and tap **MOVIES** to watch them again. A scene is a timeline of tracks (`walk`, `hop`, `say`, `cam`, `pose`...);
everyone is put back where they were when it ends. Tests switch scenes off with `Cutscene.enabled = false`;
`tests/scene_check.gd` plays every scene, SKIP, the intro on a new file, MOVIES and a funny scene.

## Home base: build and decorate

Picking a save file takes you **home**: a big **192 x 192** world (56 blocks tall). The flat build plot is in
the middle (the old 96 x 96 home, so old builds stay put), with block trees to chop. Around it: rolling hills
and forests, a lake, a ring of **mountains** (snowy tops; a stairway on the east mountain climbs to **THE
SUMMIT** with a diamond and gold block), and **caves** underground. A new file picks a partner first and gets
30 coins. Walk onto the **rocket** pad to fly to the worlds, or jump into a painting in the castle.

* **Caves**: the **MINE** entrance west of the plot (log frame, sign) slopes down to a big cave room; tunnels wind
  off from there and others come out in the hillsides. Lanterns light the walls, ores (iron, gold deeper,
  diamonds near the bottom) are in the stone, and there's a lava pool deep down. Dig with BUILD: digging a
  **natural** ore or stone block gives you that ore (blocks you placed just come back as before).
* **PAINTING CASTLE** (north, door facing the plot): a hall with a framed painting for every world in
  `Worlds.ORDER`. **Jump into** one to go straight to that world (the same as landing there with the rocket);
  locked worlds are grey with a LOCKED sign and bonk you back. The castle can't be dug.
* **Lantern** blocks (glowing) are in the BUILD palette too.
* Room is kept flat and empty for an arcade at `Level.ARCADE_SPOT` (x 148-161, z 88-101, ground `HOME_GY`).
* Old homes move in: v1 (the 44 x 10 plot) and v2 (the 96 x 96 home) edits are shifted into the middle and up to
  the new ground height (`HomeBase.load_data`); the home now saves as v3.
* **Speed**: the home is drawn in 32 x 32 chunks (one MultiMesh per chunk, block type and "only the top shows"),
  the deep (cave) half of a chunk is only drawn near you or when you're underground, and flat ground is a
  2-triangle quad instead of a 12-triangle cube. Making the home takes about a second, so CI bakes it before
  export (`tools/bake_home.gd` -> `data/home_cache.bin`, not committed) and the game loads it in ~0.25 s.
  Without the file (tests, editor runs) it's made as normal. Test: `tests/cave_check.gd`.

* **Camera**: drag anywhere on the right side of the screen to turn it around (controller: right stick). The
  stick walks the way the camera looks.
* **BUILD** (like Minecraft): pick a block at the top. **Tap** a spot on the screen to put the block on the side
  of the block you tapped; **hold** a finger on a block to break it (keep holding and slide to break more).
  The cross in the middle + **PLACE / REMOVE** does the same for the block in the middle of the screen
  (the black outline shows which). You can dig the ground too (not the bottom bedrock layer). Reach: 9 blocks.
  23 blocks: planks, log, stone brick, brick, stone, window, road, grass, dirt, leaves, sand, sandstone, snow,
  ice and 6 wool colours are **free**; iron, gold and diamond blocks cost 1 of that ore (refunded on REMOVE).
  **World blocks** (swamp grass, mud, moon dust, moon rock, basalt, frosting, cake, candy cane, cloud) show a **?**
  until you beat that world once (`HomeBase.block_locked`, the `need` key in `BLOCKS`).
* **FLY** (top right): fly like Minecraft creative. **UP** (the jump button) rises, **DOWN** sinks; hold DOWN on
  the ground to land. Keyboard F / Q, controller L1 / R1.
* **DECOR**: 33 decorations bought with coins (flower pot, bush, fence, tree, pumpkin, lamp, chair, table, bench,
  bed, campfire, mailbox, fountain, 4 partner plushies, a Krag Jr. trophy that unlocks after beating 1-1, and the
  furniture: bunk bed, canopy bed, race car bed, sleeping bag, hammock, sofa, armchair, beanbag, bookshelf, TV, rug,
  desk, wardrobe, plant pot, toy box).
  **TURN** spins the one in front of you; REMOVE picks it up (coins back). Nothing stacks on a decoration.
* **Colours**: the paint pots under the decorations (the rainbow one = the item's own colours) colour the next
  furniture you place; **PAINT** (free) repaints the furniture you point at. Only the "paint" parts change (blankets,
  cushions, seats, frames), not wood legs or metal. Saved as a 6th number in each decor entry (old saves: own colours).
  Code: `Decor.PAINTS`, `Decor.paint()` marks paintable parts, `Decor.recolour()` (toy look). The paper look uses
  `art/decor_<id>_mask.png` (rendered by `tools/render_decor.gd`, trimmed by `tools/sticker.py`) and a small shader in
  `HomeBase._painted_picture` that colours only the mask's pixels. New paintable item: add it with `"paint": true`
  (and `"h"` = paper height), then `xvfb-run godot --path . --script res://tools/render_decor.gd -- <id>` and
  `python3 tools/sticker.py <id>`.
* **PARTNER** (top right) switches partners at home. **DONE** saves the home. A controller's B places and
  Y removes while building.
* The home saves only what changed from the starting world (`home.edits`, `"v": 2`). Old saves from the small
  44 x 10 home are moved into the middle of the big one (`Level.HOME_OX/OZ`).
* Code: `scripts/home.gd` (HomeBase: `aim_ray` voxel walk, place/remove/rotate, costs, save data), `scripts/decor.gd` (items + 3D
  models), `scripts/boot.gd` (title / home / level switching via `main.go()`), `level.gd` `generate_home()`.
  Paper-look decor pictures are rendered from the 3D models: `tools/render_decor.gd` then `tools/sticker.py`.
* Test: `tests/home_check.gd` (new file -> home, aiming, stacking, side placing, digging, costs/refunds, decor,
  camera-relative walking, flying, Rocco's double jump, rocket, back home, old-save moving).

Rocco's **double jump** is a full-strength second jump with a flip around his middle; the stick can steer it,
and every jump (even a quick tap) goes up a minimum amount (`jump_hold_t`).

## Sprint

Push the thumb stick all the way to the edge and keep it there: after a moment the team sprints (55% faster,
dust puffs, the stick ring glows orange with SPRINT!). Keyboard: hold Shift. Controller: R1 or R2.

## Rocco's moves (like Mario 64)

Rocco has the Mario 64 moves. The orange ACTION button shows what it will do right now
(LONG JUMP / BACKFLIP / DIVE / POUND).

| Move | How (tablet) |
|---|---|
| LONG JUMP | run (or sprint) and tap ACTION: a low, fast leap, about 10 blocks from a sprint; steer a little in the air |
| TRIPLE JUMP | while running, tap JUMP again right as you land, twice: each jump is higher, the third one is a big front flip ("Yahoo!") |
| BACKFLIP | stand still and tap ACTION: straight up, very high (higher than any other jump) |
| SIDE FLIP | while running, pull the stick back the other way and tap JUMP: a high side somersault that turns you around |
| WALL KICK | jump into a wall, then tap JUMP as you touch it: kick off the other way and up; works again and again between two walls |
| DIVE | in the air while pushing the stick and going fast (e.g. after a long jump), tap ACTION: dive forward, land in a BELLY SLIDE (knocks bad guys over); JUMP during the slide rolls out |
| GROUND POUND | in the air with the stick let go (or barely pushed), tap ACTION: spin, then drop hard (breaks blocks, flattens bad guys) |
| DOUBLE JUMP | JUMP again in the air (still works after any jump except a dive) |
| BLJ (backwards long jump) | do 3 LONG JUMPS in a row: "BLJ READY!" and ACTION says BLJ. Tap it: Rocco zooms BACKWARDS (still facing forwards). Keep tapping ACTION (BLJ!) to go faster and faster (with little hops over gaps). Walls and bosses bounce him, bad guys go flying, nothing hurts him, and the stick only kind of steers. Stop tapping and he slows down and stops |

Code: `main.gd` `_rocco_action_kind` (what ACTION does), `_rocco_action`, `_rocco_ground_jump` (triple / side flip /
roll out), `_wall_kick`, `_rocco_steer`, `_rocco_after_move` (wall touches, bonks, landing), `Hero.trick`. Poses: `toys.gd`
`_pose_person` (long, dive, slide, wallkick, sideflip, flip/backflip tuck) and back/side flips via `Actor.spin(len, kind)`;
BLJ: `_blj_start` / `_blj_push` / `_blj_step` / `_blj_bounce` (`blj_ready`, `blj_on`, `blj_speed`; test `tests/blj_check.gd`); paper pictures `rocco_long/dive/slide/kick/tuck0-7` (`gen_art.py` `rocco_moves()`; the tuck turns through 8 pictures
during a flip). Test: `tests/moves_check.gd` (real physics: distances and heights for every move).

## GRAB, THROW and the TAIL SWING (like Mario 64)

* **GRAB / THROW**: walk right up to a small bad guy and press ACTION (the button says GRAB):
  Rocco lifts it over his head. ACTION again (THROW) throws it in an arc. A thrown bad guy knocks
  out whoever it lands on; a thrown walking BOMB blows up where it lands. Rocco can grab Grumblers,
  bombs, hoppers, mummies, penguins, scorpions and spiky shells; the other heroes keep their own ACTION
  attack and only grab bombs (and King Bombo). With nothing to grab, ACTION is the normal move
  (Rocco's long jump, backflip, dive, pound).
* **KING BOMBO** (new star in every world, "KING BOMBO"): a giant bomb king with a crown on a stone
  SUMMIT (a mesa with stairs; `level.summit_spot`). He waddles at you, lobs bombs, and if you're in
  FRONT of him he picks you up and throws you. Get BEHIND him (or grab him while he's dizzy), GRAB
  him and THROW him down onto the summit: 3 throws and he blows up into a star. Thrown off the
  summit, he just jumps back up. His health bar shows 3 blocks.
* **KING KRAG's TAIL** (Cloud Castle): 12 SPIKE BOMBS stand round the edge of his arena. Get BEHIND
  him (GRAB HIS TAIL!) and press ACTION: you swing him round. Turn the stick round and round (or tap
  ACTION) to spin faster, then JUMP to let go: he flies off and skids. Into a spike bomb = BOOM, a
  third of his health. 3 bombs beat him (each bomb comes back after 4 s; touching one hurts you).
  The same tail grab works on every walking Kragling for a bonus bonk when he lands.
* Code: `scripts/grab.gd` (`Grab`: `on_action`, `label`, `step`, spike bombs), `foes.gd`
  `_kingbombo` / `bombo_hit` (`grabbed`, `throw_hit`), `level.gd` `_summit_quest`, `openplay.gd`
  `bombo_foe`, poses `toys.gd` `_pose_grab` / `_king_bombo`, art `gen_art.py` `kings()`.
  Test: `tests/grab_check.gd` (grab + throw, bomb, moves still work, King Bombo, King Krag's tail).

## TEAMWORK: what makes Team Up! its own game

The signature of Team Up!: **you need the whole team**. And a reason to come back every day.

* **TEAM POWER spots** (4-5 per open world, `scripts/teampower.gd`): a glowing pillar shows the face of
  who you need (SWAP to them), or says "Bring a FIRE partner! (TEAM at home)" if nobody in your team can.
  ACTION next to it uses the power:
  * MELT THE ICE: a FIRE or DRAGON partner melts an ice door.
  * POWER THE DOOR: an ELECTRIC, MIND or GHOST partner zaps an iron door open.
  * GROW A BEANSTALK: a WATER, GRASS, FAIRY or BUG partner grows a leafy staircase up a tall rock.
  * SMASH THE ROCK: BLOCKY, ALIX, BRAWLO or a ROCK partner breaks a cracked stone door.
  * WALL KICK UP: only ROCCO can wall-kick up the shaft.
  Behind each one: a treasure chest (coins, **TEAM CRYSTALS** and often a power-up). Opened spots stay open.
* **TEAM SHRINE** (one per world, a star mission): 3 gold pedestals; light them in turn with hero 1,
  hero 2, then your partner (the next face bounces). Its star is a **TEAM HEART shard**.
* **TEAM UP!** (`scripts/teamup_attack.gd`): the pink TEAM meter (under the partner box) fills from SWAPs
  (1.5 s cool-down), **SWAP COMBOS** (beat a bad guy within 3 s of a swap), team spots and pedestals.
  Full: a rainbow TEAM UP! button. All three heroes jump out, the camera swings round, a comic-book
  poster freezes the screen with their faces and the combo's name (ROCCO + BLOCKY + fire =
  BLOCK-BUSTER BLAZE, otherwise e.g. JUMP-BLOCK THUNDER), then a shockwave beats every bad guy within
  16 blocks and takes a quarter of a castle boss's health.
* **TEAM PLAZA** at home (south of the start plot, `scripts/identity.gd`): walk up to a thing and tap its button.
  * **QUEST BOARD**: 3 quests (beat bad guys, find stars, coins, team spots, swaps, TEAM UP!, daily chest),
    new ones every real day and whenever you CLAIM one (coins + crystals).
  * **DAILY CHEST**: once per real day; coming back on following days builds a streak (up to 7) for a bigger chest.
  * **HOME LEVEL** (stars, quests, chests, buddies and spots): each level adds to the plaza: a golden
    team statue, fountain, TEAM HQ, rainbow arch, crystal tree, golden flags. "HOME Lv 3: 69/80 to Lv 4".
  * **BUDDY BOOK**: every kind of bad guy you beat (and every partner kind you team up with) becomes a
    buddy with a funny fact; every 5 buddies +5 crystals, the full book +30. Your newest buddies wander the plaza.
  * **THE TEAM HEART**: the story. King Krag cracked the TEAM HEART into shards (said in the intro);
    each world's TEAM SHRINE holds one. All 10 home: the "heart" cutscene and a golden team aura.
* Saved as `identity` in the save file (old saves start at zero). Dates come from the device
  (`Identity.today_override` in tests).
* Test: `tests/identity_check.gd`.

## Your team: 2 heroes + 1 partner

Clear worlds to unlock new friends (our own look-alikes with made-up names). The **TEAM** button at home
(and the TEAM screen after you clear a world) lets you pick **2 heroes and 1 partner**; SWAP cycles
hero 1 -> hero 2 -> partner. New friends are announced with a "NEW FRIEND UNLOCKED!" banner.

| Hero | Unlock | Special |
|---|---|---|
| ROCCO | start | the Mario 64 moves (see below) |
| BLOCKY | start | MINE any block |
| LUCKY (tall green brother) | 1 world | jumps highest, floats down slowly; ACTION: SPIN JUMP (a flutter in the air) |
| ALIX (Minecraft girl, orange hair) | 2 worlds | ACTION: shoots an arrow at a bad guy in front, otherwise MINES |
| PETAL (princess) | 3 worlds | hold JUMP in the air to FLOAT; ACTION: TWIRL bonks bad guys around her |
| SPOTTY (mushroom-cap kid) | 4 worlds | fastest runner; ACTION: DASH knocks bad guys over |
| BRAWLO (yellow-cap bruiser) | 5 worlds | ACTION: shoulder BASH smashes blocks and bad guys |
| TWINKLE (Christmas tree) | start | ACTION: ORNAMENTS fly out all round her |
| ROBO POOPY (robot poop) | start | ACTION: TOOT BOOST zooms him forward; the stink makes bad guys dizzy |
| BOOMER (blue bomb) | start | ACTION: KA-BOOM blows up the bad guys round him |
| REXY (little dino) | start | double jump; ACTION: CHOMP bites the bad guy in front |
| SNOWY (snowman) | start | ACTION: SNOWBALL freezes the bad guy it hits |
| GINGER (gingerbread kid) | start | fastest runner; ACTION: CATCH ME! zooms ahead, knocking bad guys over |
| RUDY (reindeer) | start | double jump; ACTION: NOSE GLOW makes bad guys near him dizzy |

* Code: `scripts/team.gd` (the heroes: stats, unlocks, pictures), `Hero.become()`, `main.gd` `set_team` /
  `open_team` / `team_tap` / `team_go` / `_friend_action` / `_friend_air`, `hud.gd` `_draw_team`.
  The two human slots stay `heroes.rocco` (slot 1) and `heroes.blocky` (slot 2); `Hero.who` says who's in them.
* Saved: `team`, `heroes_seen`. Old saves get Rocco + Blocky.
* Art: `tools/gen_art.py` `friends()` (paper), `toys.gd` `_friend()` (3D toys, posed by `_pose_person`).
* Test: `tests/team_check.gd`.

## Partners: pick one, level up, evolve

After picking a save file (and after every finished run) you **PICK YOUR PARTNER**: tap a card to look,
tap again (or **GO WITH ...!**) to play. 12 partners on 2 rows of cards (the picked one's moves are shown
under them). Each has its own level, saved in the file, and evolves (it takes a while now):

| Type | Lv 1 | Lv 7 | Lv 14 | ACTION | SUPER |
|---|---|---|---|---|---|
| Water | SPLASHY | TIDAL | HYDRO | WATER GUN | HYDRO WAVE (waves roll both ways) |
| Grass | SEEDY | SPROUT | BLOOM | VINE WHIP (hits and digs) | SOLAR BEAM (huge beam in front) |
| Fire | EMBER | SCORCH | BLAZE (glides) | FIREBALL (bounces) | FIRE SPIN (ring of fire) |
| Electric | SPARKY | ZAPPER (Lv 10) | | ZAP | THUNDERBOLT |
| Rock | PEBBLIT | BOULDRO | TERRADON | ROCK THROW (bounces, smashes blocks) | EARTHQUAKE (bad guys on the ground) |
| Ghost | BOOLET | SPOOKLE | PHANTOMA | SHADOW BALL (through walls); floats down slowly | BIG SCARE |
| Flying | PIPWING | SWOOPER | SKYHAWK | GUST (knocks back); all glide | TORNADO |
| Psychic | MYSTIKIT | FOXSEER | ASTRAFOX | PSY ORB (chases bad guys) | MIND BLAST (everyone near) |
| Ice | SNOWPUP | FROSTEAL | BLIZZARC | ICE BEAM (goes through a line of bad guys) | BLIZZARD |
| Bug | BUZZLET | BEETLEBUD | TITANBUG | STRING SHOT (long, pulls in) | BUG SWARM |
| Dragon | DRAKLET | WYVERNO | DRAGOROAR | DRAGON BREATH (fire in front) | DRAGON METEOR |
| Fairy | PIXIBUN | FLUFFAIRY | STARABBIT | SPARKLE (3 in a fan) | HEAL BLOOM (hearts full) |

* XP: 12 per bad guy, 60 for Krag Jr., 40 for finishing a world (`Mons.need(level)` = 30 + 18 x level, max Lv 20).
  Old saves keep their XP; a partner can go back a stage because evolving moved to Lv 7 / 14.
* Each stage is bigger, faster and hits harder; Hydro's stomps hurt more. Evolving plays a short scene
  ("WHAT? SPLASHY is evolving!") and saves. When it's the helper, the partner uses its own attack.
* Code: `scripts/mons.gd` (lines, XP, evolve levels), `Hero.set_form()`, `main.gd` `_mon_attack` (+ `_gust`,
  `_string_shot`, `_dragon_breath`) / `_thunderbolt` + `_new_super` / new shots in `spawn_shot` + `_update_shots`
  (rock, shadow, orb, ice, sparkle) / `gain_xp` / `start_evolve`, `hud.gd` `_draw_partner` (`PARTNER_COLS`).
  Our own designs with made-up names.
* **Looks** (`scripts/partner_looks.gd`): every line has its own body plan and every evolution is clearly cooler:
  HYDRO's spiked fortress shell with two glowing water cannons, BLOOM's giant glowing flower and vine cape,
  SCORCH stands up and BLAZE becomes a winged fire dragon, TERRADON a stone golem growing glowing crystals,
  PHANTOMA a crowned phantom with a torn cape, SKYHAWK a war-painted hawk, ASTRAFOX a floating five-tailed fox with a
  crystal halo, BLIZZARC an ice-crowned walrus, TITANBUG a rhino beetle, DRAGOROAR a towering two-legged dragon,
  STARABBIT a star-tiara fairy bunny, ZAPPER a crest of lightning with a crackling bolt tail. Glowing parts pulse
  and final forms have a little aura (`p.glow`, `p.orbit`, animated in `Toys.pose`). Two-legged forms set `p.biped`
  (`legL/legR` are their arms).
* **Paper pictures are rendered from the 3D models** (3/4 view, feet 40 px above the bottom):
  `xvfb-run godot --path . --script res://tools/render_mons.gd` then `python3 tools/sticker_mons.py`
  (writes `art/mon_<line><stage>_{idle,run1,run2,jump,act}.png`, `mon_<line>M_*` for MEGA, and trimmed
  `mon_<form>_face.png` for the menus). `-- preview <dir>` renders a 3/4 check of every form instead.
  The old hand-drawn `gen_art.py` `critter()` / `beast()` are no longer called.

### Worlds 11 and 12

* **11-1 TOY BOX TOWN** (`toys`, after Cloud Castle): green felt ground on blue blocks, stepped play-mat hills,
  towers of giant coloured building blocks, big striped toy balls to jump on, rollers and hoppers. Boss: TINY KRAG.
* **12-1 CRYSTAL CAVERNS** (`crystal`): a purple cave sky, stone floor, crystal spires (diamond, ice and gold
  blocks), ore rocks full of diamonds and gold to dig out, lanterns. Boss: DRY KRAG.

Both are full open worlds (stars, red coins, Dennis, paintings, the course): `Worlds.ORDER`, `Level.OPEN_WORLDS`,
`FOES_BY_WORLD`, `COURSE`, `_world_extras`, `Bosses.BY_WORLD`, `extras.gd` `QUEST`/`HINTS`, sky map islands.

### New bosses: TOY KRAG and CRYSTAL KRAG

* **TOY KRAG** guards Toy Box Town: a red-shelled wind-up toy Kragling with a turning gold key (spins, throws
  balls, stomps).
* **CRYSTAL KRAG** guards Crystal Caverns: a big icy-blue King-Krag-sized boss covered in glowing crystals
  (crystal rings, stomps, teleports).

Both are data in `Bosses.INFO` + `BOSS_LOOK` (`toys.gd` and `gen_art.py`, new extras `key` and `crystals`).

### STAR CATCH (arcade)

A 5th ARCADE game: stars and spiky balls fall into a cloud ring; catch more stars than the Hopper in 30 s. A
spiky ball makes you dizzy for a second and costs a star (`minigames.gd` `_stars_build`/`_stars_step`).

### NINJA KIKO and ROBO BOLT

* **KIKO** (clear 6 worlds): a super fast ninja with a double jump. ACTION: **NINJA STARS**, three spinning stars
  in a fan, aimed at a bad guy in front.
* **BOLT** (clear 8 worlds): a little robot with a rocket pack. ACTION: **ROCKET** blasts him high up (and once
  more in the air, `Hero.rocket_left`), knocking over bad guys under him.

Art: `gen_art.py` `FRIENDS` (`hat="ninja"` / `"robot"`), toy models in `toys.gd` `_friend`. Test: `tests/team_check.gd`.

### TWINKLE, ROBO POOPY, BOOMER and REXY

Four friends who aren't people, ready from the start (`Team.CRITTERS`, `need` 0):

* **TWINKLE**, a happy Christmas tree with ornaments, twinkly lights and a gold star. ACTION: **ORNAMENTS**, six
  shiny ornaments fly out all round her ("HO HO HO!"); little lights sparkle when she runs.
* **ROBO POOPY**, a silly swirly robot poop with a blue visor, robot arms and an antenna. ACTION: **TOOT BOOST**,
  a stinky TOOT zooms him forward; the green stink cloud makes bad guys near him dizzy (`stuck_t`).
* **BOOMER**, a friendly blue bomb with a lit fuse. ACTION: **KA-BOOM** blows up every bad guy around him and
  hops him up. It never hurts him.
* **REXY**, a little green dino with a double jump. ACTION: **CHOMP**, a big bite at the bad guy in front.

Three holiday friends joined them, also ready from the start:

* **SNOWY**, a jolly snowman with a top hat, a carrot nose and a red scarf. ACTION: **SNOWBALL** (a `snowball`
  shot) aims at the bad guy in front: SPLAT! it's frozen for 3 s.
* **GINGER**, a gingerbread kid, the fastest runner. ACTION: **CATCH ME!** zooms him ahead (a DASH like Spotty's,
  faster), knocking over every bad guy he runs through, with cookie crumbs flying.
* **RUDY**, a little reindeer with antlers, a jingle bell and a glowing red nose (it pulses in 3D). Double jump;
  ACTION: **NOSE GLOW**, a red flash that makes bad guys near him dizzy ("JINGLE!").

The TEAM screen puts the 16 cards in two rows (long names and moves shrink to fit the card) (`hud.gd` `_team_cols`; UP / DOWN on a controller jumps rows).
Art: `gen_art.py` `hero_critter` (paper), `toys.gd` `_critter_hero` (3D: they still have legs, arms and a head on
pivots, so `_pose_person` animates them). Sounds `toot` and `roar` (`gen_sfx.py`). Test: `tests/team_check.gd`.

### KRAG JR. AMBUSH

Out exploring any world for a while (`AMBUSH_AT`, 45 s), **Krag Jr. swoops in** in his copter to grab your stars,
once per visit, never at home, by his castle or during a boss fight. He circles above you, drops spike balls,
shouts "!" and dives where you stood: stomp him 3 times for **+20 coins and a full SUPER bar** (and fireworks).
Run far away and he gives up. Code: `main.gd` `_ambush_step`, `foes.gd` `_kragjr_ambush` (`Foe.ambush`, not
`is_boss`, so the castle fight still waits). Test: `tests/ambush_check.gd`.

### Front cameras and rounded corners

On phones and tablets the HUD reads the screen's safe area (`hud.gd` `_update_pad`: `get_display_safe_area` plus a
little for rounded corners) and moves the touch buttons and the hearts panel in from a camera hole or notch.

### RAINBOW ROAD: easier

The road is wider (`KartRace.W` 13), the other karts are a little slower, and **rainbow bumpers** (`BUMPERS`) bounce
YOUR kart back off the edge ("BOING!") so you can't fall off; other karts still fall and FLUFFY fishes them back.

### MEGA EVOLUTION

When the partner is at its **final form** and the **SUPER bar is full**, a rainbow **MEGA!** button appears
(keyboard M, controller L1). Tapping it plays a short scene: everything freezes, the camera circles the partner, a
shell of light grows round it and bursts, and the MEGA form comes out (bigger, gold shoulder guards, a forehead gem,
a crown of light and a big aura). For 20 s (30 s at Lv 16+, gold bar under the XP) its attacks hit +2 harder and its
SUPER +4, then it turns back. Every line has a MEGA form (both looks; MEGA ZAPPER is `sparky:2`).
**MEGA crowns**: MEGA BLAZE's crown is red and spits fire, MEGA HYDRO's is blue and spits water, MEGA BLOOM's
is green and spits leaves, one extra shot from the crown with every attack (`Mega.CROWNS`, `main.gd` `_crown_spit`).
Code: `scripts/mega.gd` (`ready`, `start`, `scene_step` in state "mega", `step`, `end`, `bonus`), `Hero.set_form(line,
stage, mega)`, MEGA models `PartnerLooks._mega_extras`. Test: `tests/mega_check.gd` (both looks).
* Test: `tests/partner_check.gd` (pick the dragon, evolve at Lv 7, every ACTION and SUPER of all 12 lines at every
  stage, saved levels).

## ARCADE: mini games vs the bad guys

At home there's a striped **ARCADE** building with a glowing sign (on the flat spot the home keeps clear for it, `Level.ARCADE_SPOT`). Walk in through the
door to open the MINI GAMES menu (tap a card twice, or stick + JUMP). Win = +20 coins, a good try = +5.
Pause (II) during a game quits back home. The arcade's blocks are locked: you can't break them or block the door.

| Game | vs | How |
|---|---|---|
| KRAG BOWL | a Grumbler | Tap AIM! when the sweeping arrow points at the middle, tap ROLL! when the power bar is full. Straight at the head pin with nearly full power = STRIKE. 3 frames, 2 balls each; kid scoring: pins + 10 for a strike, + 5 for a spare. The Grumbler bowls its own frames. |
| COIN SCRAMBLE | 3 Grumblers | 30 seconds in a round arena: grab the most coins. Jump on a Grumbler to stun it and steal a coin. |
| PENGUIN RACE | 3 penguins | Push UP to race down the ice; JUMP the orange hurdles (hitting one trips you). The penguins belly-slide and jump most hurdles. |

* Code: `scripts/minigames.gd` (`MiniGames`: each game is built far away at `ORIGIN` with its own floor and
  simple movement, so it never touches the home's blocks or saves; `draw()` is the HUD for it), `home.gd`
  `place_arcade` / `at_arcade` / `arcade_door`, `main.gd` states `"arcade"` and `"minigame"`
  (`open_arcade`, `start_minigame`, `minigame_done`), `hud.gd` `_draw_arcade`.

## RAINBOW ROAD (kart race, `scripts/kart.gd`)

A kart race on a glowing rainbow road floating in space (planets, stars, a ringed planet). Fly the rocket to
the **RAINBOW** island on the sky map (always open), or pick **RAINBOW ROAD** in the home ARCADE.
You (the team leader) race GRUMBLER, PENGUIN, KRAG JR., SPOTTY and ZOOMY for **3 laps**.

* The kart drives by itself: the **stick steers**. **JUMP = hop**; hold JUMP while steering to **drift** (blue
  sparks), let go for a TURBO (longer drift = SUPER TURBO).
* Rainbow **? boxes** give an item; **ACTION** uses it: MUSHROOM (boost), BANANA (drop behind you), GREEN SHELL
  (fires ahead along the road). Orange arrows are **boost pads**, pink **ramps** launch you (JUMP in the air =
  TRICK = boost on landing).
* Turns push you outwards: fall off the edge and **FLUFFY** the cloud (who also holds the start lights) fishes you
  back onto the road.
* Lap counter, your place, item box and a minimap on screen. At the end: a **podium** with the top 3 and
  fireworks. Prizes 50 / 20 / 10 / 5 coins; **1st place = the RAINBOW STAR** and the **RAINBOW CUP** decoration.
  Saved as `kart_star` / `kart_best`.
* How it works: everything is in track space (`s` along the road, `lat` across, `y` up) on a `Curve3D` sampled
  every 1 unit; turns push by the curvature `K`. The road is one mesh with a scrolling rainbow shader; the camera
  gets its own space `Environment` while racing. Test: `tests/kart_check.gd`.

## MECHA KRAG ATTACKS (`scripts/mecha.gd`)

Once 3 worlds are cleared, a **giant robot King Krag** (about 20 blocks tall) can come to the home: the first
time for sure, then now and then (`mecha_cool`). A warning screen asks **FIGHT!** or **NOT NOW**.

* He flies down on jet packs, stomps closer (the ground shakes) and fires **missiles**: a flashing red **X** shows
  where each lands. Some are **duds**: they land blinking "GRAB ME!": **GRAB** them (ACTION) and **THROW** them
  back; they fly to his **back weak spots** by themselves. **Jump into the glowing weak spots on his feet**
  (or ground pound them). Partner shots and fireballs hit weak spots too. He stomps every few seconds: jump!
* 4 weak spots and he shakes, explodes, tips over backwards... and it **rains 60 coins** (+50 bonus). The
  **MECHA KRAG TROPHY** unlocks in DECOR (`mecha_beaten`).
* Kid-friendly: he never touches your home's blocks (every boom is just an effect); out of hearts = back to where
  you started the fight. Test: `tests/mecha_check.gd` (checks the home's blocks are unchanged).

## POSEIDON FLOOD

In an open world (not at home, not in Krag Jr.'s fight) the pause menu has a 5th button, **POSEIDON FLOOD**
(blue with a trident). It can't happen by accident: the first tap only turns it red ("TAP AGAIN: FLOOD!"),
a second tap within 3 seconds floods. The sea rises over the whole world, every bad guy on the ground is
washed away (you get their coins), the team floats on top, then it drains (~11 s). Once per world visit
("FLOOD USED"). Code: `scripts/flood.gd`, `main.gd` `poseidon_tap` / `pause_label`.

* Test: `tests/minigame_check.gd` (arcade door, locked walls, a strike straight down the middle, all 3 games to
  the end with prizes, the flood's double tap, floating, washing away, draining, once per visit).

## Save files and pause menu

* **Three save files** (like Team Up!): TAP TO START opens PICK A SAVE FILE. An empty file starts a new game;
  a used one shows who was out, hearts, coins, ores and how many times 1-1 was cleared, and continues the run.
  **ERASE** needs two taps and keeps a backup, so **UNDO ERASE** brings the file back.
* **Pause (II)**: RESUME, **SAVE** and **SAVE & QUIT** (back to the title). A save keeps where you are,
  hearts, coins, ores, the blocks you mined, coins picked up, bad guys beaten, the checkpoint and who's out.
* It also saves by itself at the checkpoint and after beating Krag Jr. Touching the flag saves a fresh
  1-1 for next time but keeps your coins and ores (`scripts/saves.gd`, `main.gd` `save_data`/`_apply_save`).
* Test: `godot --headless --path . --script res://tests/save_check.gd` (save, quit, load, erase, undo, clear).

## Smoothness

The game opens with a short LOADING screen that prepares every text size, picture and effect, so nothing
has to be prepared mid-game. If it still stutters, the pause menu lists the slow moments (bottom left:
how long the frame took and what was happening) - take a screenshot of it.

## Buttons and juice (`hud.gd`)

* Round, shiny 3D buttons with a drawn icon and a small label. They sink and squash when pressed, with a
  ripple ring. A button that just appeared (or now does something new, like GRAB or THROW) glows for a moment.
  Colours mean the same thing everywhere: green = jump / place / land, orange = action / build,
  blue = swap / team, gold = SUPER (its rim fills up as it charges), red = remove / blast off.
  SWAP shows the face of the hero you'll swap to. Hit areas are a bit bigger than the buttons.
* The thumb stick glows on the side you push (orange when sprinting).
* Menus (pause, save files, partners, team, star select, arcade, movies, sky map islands) are rounded cards;
  the picked one has a gold frame and bounces.
* Juice: a tiny hit-stop when a stomp or boss hit lands (`main.hit_stop`), damage numbers pop out of bad guys,
  coins fly to the coin counter which rolls up and bounces, hearts shake when you're hurt and bounce when
  they refill, banners slide in and out, a star wipe closes and opens the screen when you change places,
  and the camera looks a little ahead of where you run and zooms out gently for bosses.
* Title: the logo bounces in and waves, the heroes hop across the bottom, and BUZZ: ON/OFF switches the
  little phone buzzes on taps and hits (saved in `user://ui.cfg`).
* Heroes skid when they stop from a run, bend their knees after a big fall and stretch now and then when idle.
* `tests/ui_check.gd` checks no buttons overlap or leave the screen in every state, on 1280x720, 1920x1080,
  2560x1600 and 2340x1080 screens.

## Controls

Touch: thumb stick on the left (anywhere on the left half), JUMP / ACTION / SWAP / SUPER on the right, II pauses.
Keyboard: arrows/WASD, Space jump, X action, C swap, V super, Esc pause. Controller: stick, A jump, B action,
X swap, Y super, Start pause.

## Install

Every push that changes `teamup-paper/` builds a signed APK (`.github/workflows/teamup-paper.yml`):
https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases/download/teamup-paper-latest/TeamUpPaper.apk
It's a separate app (`com.roccoquest.teamup.paper`), so it sits next to Team Up!.

**Updates inside the game:** on the title screen the game checks `version.txt` in that release (CI writes the
run number there, after uploading the APK). If it's newer than this build (`application/config/version`,
stamped by CI), a big **UPDATE!** button appears. Tapping it downloads the APK inside the game
(`scripts/updater.gd`) and opens Android's installer; the save data stays because it's the same app and key.
The first time, Android asks to allow installs from this app: turn it on, come back, tap UPDATE! again.
Builds made on a computer (version 0) never check. Test: `godot --headless --path . --script res://tests/update_check.gd -- 1`.

## Making changes

* `scripts/level.gd`: the block world (grid, mining, the level layout in `generate()`, scenery).
* `scripts/main.gd`: the team, SWAP, moves, SUPER, coins, the boss fight, camera, sound.
* `scripts/foes.gd`: Grumbler, Skelly Archer, Krag Jr.
* `scripts/hud.gd`: hearts/ores/boss bar, title and clear screens, multi-touch controls.
* `tools/gen_art.py` draws every sticker and block texture (`python3 tools/gen_art.py`);
  `tools/gen_sfx.py` makes the sound effects. Characters are our own designs.
* Test: `godot --headless --fixed-fps 60 --path teamup-paper --script res://tests/smoke.gd -- toy` (or `-- paper`):
  a robot plays the level. `tests/shot.gd -- <dir> toy` saves screenshots. For screenshots that match the tablet,
  use the real Mobile renderer with a software Vulkan driver (`apt-get install mesa-vulkan-drivers`, then
  `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run godot --rendering-driver vulkan --rendering-method mobile ...`);
  the OpenGL preview hides lighting mistakes (the sun once lit everything from behind and only Vulkan showed it).

## More Mario 64 fun in every world (`scripts/extras.gd`)

* **100 COIN STAR**: collect 100 coins in one visit (coins from bad guys and stars count too) and a star pops
  out above you and floats down. It's on the star select as "100 COINS"; the quest panel counts x / 100. The
  visit's count is saved with a mid-world save (`visit_coins`).
* **Friends**: MUSHROOM FOLK stand around (start, the foot of the mountain path, the castle gate) and give hints
  in speech bubbles when you walk up. Each world has one friend with a star quest (`Extras.QUEST`):
  * **RACE ZOOMY** (meadow, moon, lava, jungle): ZOOMY THE QUICK, a racing turtle in sneakers, waits at the foot
    of the mountain path. Stand next to him for a second: 3, 2, 1, GO! Beat him to the summit for a star
    (sprinting makes it easy; walking is close). Lose and he waits at the bottom for a rematch.
  * **LOST CHICKS** (frost, dunes, swamp, candy, beach, cloud): MAMA CLUCK lost 5 chicks around the world. Touch
    a chick and it follows you in a line; walk them back to her; all 5 home = a star.
* **1-UP mushrooms** (green): hidden in 3 places (one on a corner of the summit): all your hearts back.
* **! CAP BLOCKS** by the start: bump the red one from below for a WING CAP, the grey one for a METAL CAP, the blue one for a BLUE CAP.
* **DASH THE DINO** (meadow, dunes, candy, beach, jungle, cloud) waits near the start: JUMP onto him to ride.
  He's faster and jumps a bit higher, holding JUMP while falling flutters, ACTION (TONGUE) gobbles the bad guy in
  front (not bosses). SWAP gets off. Getting hit while riding costs no heart: Dash runs off and you jump back on.
* Butterflies, birds that fly off when you run near, and fish jumping out of ponds and the bay.
* Test: `tests/extras_check.gd -- [toy] meadow|frost` (Rocco really races ZOOMY up the path with real physics;
  the chicks; the 100-coin star; 1-UP; ! block; Dash's ride, tongue, SWAP and getting hit; the birds).


## App icon and splash

The app icon, Android's round/squircle adaptive icon layers and the loading splash are made from the real 3D toys:
`xvfb-run godot --path . --script res://tools/render_cover.gd -- <dir>` renders the team scene and Rocco jumping for a
star, then `python3 tools/make_cover.py <dir>` writes `cover/icon.png`, `cover/icon_fg.png`, `cover/icon_bg.png` and
`cover/splash.png` (title in Poppins Bold, `tools/fonts/`, SIL Open Font License). They're set in `project.godot`
(`config/icon`, `boot_splash/*`) and `export_presets.cfg` (`launcher_icons/*`).

## Leave a world any time (by rocket)

Every open world has a BIG rocket on a launch pad near the start (`scripts/world_rocket.gd`): stand on the pad and tap
**BLAST OFF!** (a button, so you never leave by accident). Or pick **ROCKET: LEAVE** in the pause menu and the rocket
swoops down to wherever you are. Either way you're back on the sky map over that world; stars found are kept.
The sky map and home rockets are bigger too. KING BOMBO turns slowly (`BOMBO_TURN`), so you can run round behind him
and GRAB him, like in Mario 64. Tests: `tests/rocket_check.gd`, `tests/grab_check.gd` (runs round him).

## Known fixes (bug hunt)

Found by letting a robot press random buttons everywhere and by trying odd combinations
(`tests/fuzz_check.gd` keeps them fixed, in both looks, in CI):

* **Saving inside a painting** (SAVE or SAVE & QUIT in a bonus course) used to save the painting as if it
  were the world, so CONTINUE could drop you somewhere odd and forget the world's stars. Now the save keeps
  the world (where you went into the painting, stars, blocks) and only updates coins, hearts and the like
  (`main.gd` `save_game`).
* **Pause in Rainbow Road and the ARCADE mini games** used to quit the game at once with no prize. Now it
  really pauses: RESUME, or QUIT RACE / QUIT GAME (`pause_count`, `pause_label`, `pause_choice`).
* **Bad guys that vanish mid-throw or mid-tail-swing** (lava, a cutscene, leaving the world) could cause
  errors. Thrown and swung bad guys are now checked every frame (`grab.gd`), and the Krag Jr. scene no longer
  trips over a boss that's already gone (`cutscene.gd`).
* **A damaged save file** (the tablet switched off while saving) looked like an empty file, so you could
  start a new game over it. Every save now keeps the save before as `saveN.json.prev`, and a damaged file
  loads that instead (`saves.gd` `read`/`write`). Odd values in a save no longer stop it loading.

Speed (measured headless): making a world takes 125-152 ms and the big home 440 ms. A busy moment in the cloud
world (Poseidon flood + fireworks, or the boss fight) uses about 13-14 ms of script time per frame.

### World 13: WONDER WORLD and WONDER KING KRAG

* **13-1 WONDER WORLD** (`wonder`, after Crystal Caverns): rolling flower hills, giant flowers, rainbow arches,
  mushrooms. Full open world with stars, red coins, Dennis and the course.
* **WONDER KING KRAG** (`wonderkrag`) guards it: a purple-shelled King Krag with rainbow hair and a rainbow
  glow. Besides fire, stomps, spins and balls, his **WONDER!** attack (`foes.gd` state `wonder`) calls
  `main.wonder_effect`, which picks the next of `WONDERS`:
  * **GIANT KRAG!**: he grows twice as big for 7 s (`giant_t`, `_wonder_look`).
  * **FLOATY!**: gravity is cut to 45% for 7 s (floaty jumps over him).
  * **SPIKE RAIN!**: spike balls drop near you for 6 s (`_wonder_step`).
  * **BOMB PARTY!**: three walking bombs join the fight.
  Test: `tests/wonder_check.gd`.

### World 14: BLUE BOMB BATTLEFIELD and BOOM KRAG

`Worlds.INFO.bombs` (14-1, after Wonder World): a grassy battlefield with a big hill to climb (the course
mountain with the blue cannon and KING BOMBO on top), giant blue-bomb statues and block cannons
(`level.gd` `_world_extras`), and lots of **BLUE BOMBS**: bombers in blue (`foes.gd` kind `bluebomb` becomes
`bomber` with `blue = true`) that **stay where they are** (they only turn to look at you), light up when you come close and blow up in a bigger blue BOOM. Pictures
`art/bluebomb_*.png` (the bomber recolored), model `toys.gd` `_foe2(..., "bluebomb")`.

The castle boss is **BOOM KRAG** (`Bosses.INFO.boomkrag`: blue shell, blue mane and a lit fuse on his shell). His
`bombs` attack throws 3 lit blue bombs around you (never more than 4 out); **a blue bomb that blows up next to
him hurts him**: the bombs stay put, so lead him to them! Test: `tests/bomb_check.gd [-- toy]`.

### Party games in the ARCADE

Three new Mario-Party-style games, each vs 3 Grumblers (last one standing wins, `tests/party_check.gd`). The
ARCADE now shows its 8 cards in two rows (`Hud.arcade_cols`, D-pad up/down moves between rows).

* **BUMPER BASH** (`bash`): a round floating platform. JUMP is a DASH: crash into the Grumblers to bump them off
  the edge. Don't fall off yourself!
* **CRUSH DODGE** (`crush`): a 5x5 floor. Squares flash red, then angry stone crushers slam down on them. Waves
  get bigger (sometimes a whole row). Run to a green square!
* **HOT BOMB** (`bomb`): pass the lit bomb by touching someone. Whoever holds it at BOOM is out; a new round
  starts until one is left.

### 4 new partners (16 in all)

PICK YOUR PARTNER now has 2 rows of 8 (`Hud.PARTNER_COLS`). New lines in `Mons.ORDER` / `Mons.LINES`, 3D looks in
`partner_looks.gd` (`_poison`, `_steel`, `_fight`, `_sound`), pictures rendered with `tools/render_mons.gd` +
`tools/sticker_mons.py`, shots `shot_goo`/`shot_spike`/`shot_punch`/`shot_note` (`gen_art.py` `new_shots_2`, `toys.gd`):

* **GLOOPLET / TOADZOO / VENOTOAD** (POISON): a goo frog. GOO BALL bounces along; SUPER: TOXIC CLOUD. Melts ice doors.
* **CLANKIT / GEARHOG / IRONSPINE** (STEEL): a steel hedgehog. STEEL SPIKE goes through a whole line; SUPER: SPIKE STORM.
  Smashes rock doors.
* **PUNCHKIN / BOXAROO / CHAMPAROO** (FIGHTING): a boxing kangaroo. MEGA PUNCH: short and super strong; SUPER: CHAMP
  COMBO. Smashes rock doors.
* **HUMMI / MELODEE / SYMPHONIA** (MUSIC): a singing puff. SONG NOTE waves through walls; SUPER: LULLABY (Zzz).
  Powers iron doors.

### New funny scenes: DANCE PARTY and THE BIRTHDAY CAKE

Two more scenes in `Cutscene.FUNNY` (they also show up in MOVIES):

* **DANCE PARTY** (`_scene_dance`): the partner sings, everyone dances, and Krag Jr. sneaks in and can't help
  dancing too. "N-no! I was... stretching!"
* **THE BIRTHDAY CAKE** (`_scene_cake`): Blocky builds a surprise cake for Dennis... who dives right into it.

### New furniture

DECOR has 6 more (new items at the end of `Decor.ITEMS`, models in `decor.gd` `_furniture`, pictures from
`tools/render_decor.gd` + `tools/sticker.py`): ARCADE MACHINE, PIANO, FISH TANK, TRAMPOLINE, TELESCOPE, and the
WONDER KRAG TROPHY (beat Wonder King Krag first: `need: "wonder"`).

### Crash guard (`scripts/crashguard.gd`)

If the game ever closes by itself, it notices and helps the next time (on Android):

* While you play, `user://running.json` says what's happening (state, world, the move going on). Going to the
  background or quitting removes it, so if it's still there at the next start, the last run crashed.
* Every error is kept in `user://errors.log` (a Godot `Logger` added with `OS.add_logger`).
* The title shows a red **OOPS** card (where it happened + the last error; tap to hide). A photo of it says
  what to fix.
* **Two crashes in a row switch on SAFE GRAPHICS**: `user://graphics.cfg` (read at start through
  `application/config/project_settings_override` in `project.godot`) picks the simpler OpenGL renderer
  instead of Vulkan, which some phones' drivers crash with. The title's **GFX: FAST / SAFE** button (under
  BUZZ) switches by hand; it takes effect after closing and opening the game.

Test: `tests/crash_check.gd`.

### Gems and the WORKSHOP (`scripts/workshop.gd`)

* Two new ores: **EMERALD** (green) and **RUBY** (red). They hide in the home's rocks (rubies deep down) and in
  every world's ore rocks (emeralds in the green/sweet worlds, rubies in the others). Blocky mines them.
* The **WORKSHOP** is a little building at home (`Level.WORKSHOP_SPOT`). Walk in to open its menu: tap a card to
  pick it, tap again to MAKE. Each thing has 2-3 levels and costs ores:
  PICKAXE (digs faster), HEART CONTAINER (+1 heart each), SPRING BOOTS (jump higher), COIN MAGNET (coins fly to
  you), ARMOR (safe longer after a hit), LUCKY CHARM (bad guys drop more coins), FISHING ROD (rare fish bite
  more and wait longer) and WATERING CAN (seeds are watered as you plant them). Saved as `gear`.
* `game.max_hearts()` replaces the old `MAX_HEARTS` everywhere. Test: `tests/workshop_check.gd`.

### The big memory fix (why the game closed by itself)

* Every text size + outline thickness used to keep its own sheet of letters: almost 200 sheets, about
  **380 MB** of picture memory (more on sharp phone screens). Phones ran out of memory and closed the game.
* `Hud.slim_font()` (called first thing in `main.gd`) turns the font into a distance-field font: ONE small
  sheet for every size and outline. Picture memory on the title went from about 470 MB to under 90 MB.
* `tools/texmem.gd` prints the picture memory (run it under xvfb), `tools/profile.gd` times the scripts and
  `tools/drawstats.gd` counts what's drawn.

### FISHING at the lake (`scripts/fishing.gd`)

* A wooden **dock** reaches out over the home lake (FISHING sign, lantern post). Walk to its end to fish.
* Wait for the **!**, tap to hook the fish, then **tap tap tap** to reel it in before it pulls free. Tap too soon
  and it swims off.
* 16 things to catch (MINNOW, STRIPY, PUFFY, CRABBY, ZAPPY EEL, an OLD BOOT, a TREASURE CHEST with ores, the GOLD
  FISH, KING WHISKERS...). GLOW FISH only bite at night. The more you catch, the luckier you get with rare ones.
* Each fish pays coins (double the first time). The **FISH BOOK** shows every kind you've caught; catching them
  all pays the MASTER FISHER prize. Saved as `fish`. Test: `tests/fishing_check.gd`.

### The big lag fix: glued toys (`Toys.bake`, `Toys.bake_character`)

* In the 3D TOYS look every toy was built from loose parts, each drawn twice (paint, then the ink outline): a
  tree was 18 things to draw, a bad guy about 40. A level drew about **2,460** things every frame.
* Toys that don't move their parts (trees, flowers, signs, coins, clouds) are now glued into **one mesh**: the
  colours (and the glow, in `UV.x`) live in the corners, the ink outline is a second surface. The same toy at
  the same size shares its mesh (`_baked`).
* Characters keep the parts their poses move (everything in their `"p"` list, their blinking eyes); the parts
  that sit together on one joint are glued (564 pieces down to 165 across the cast).
* Little things (flowers, bushes, coins, hearts) aren't drawn from far away (`visibility_range_end`), and a
  sleeping far-away bad guy's toy is hidden past `Foe.FAR_HIDE`.
* Result on MEADOW MINE: about 2,460 → 1,200 things drawn per frame, looking exactly the same.
  `tools/drawstats.gd` prints the numbers and who draws what. Test: `tests/glue_check.gd`.

### World 15: STONE SLAB FORTRESS, SLABBY and STONE KRAG

* World id `fort` (after BLUE BOMB BATTLEFIELD): big square stone terraces, towers with battlements and red
  flags, walls with a doorway, broken pillars with lanterns.
* **SLABBY** (`"slabby"`, `Foe._slabby`): a grumpy stone slab. It stands still and watches you; come close in
  front of it and it wobbles, then falls flat on its face (you're squashed if you're under it). While it lies
  there it's `harmless` and `stompable`: a stomp cracks it, a ground pound breaks it. Then it gets up again.
  It's in the FOE BOOK too.
* **STONE KRAG** (`stonekrag`): a mossy stone King Krag. New attack `rockfall`: he roars and boulders drop from
  the sky one after another where the dust rings show (`"boulder"` shots break on the floor). Keep moving, then
  stomp him while he's tired.
* Test: `tests/fort_check.gd`. Adding a world: the tables listed in `tests/bomb_check.gd`'s commit plus the CI
  world loops (`open_check`, `course_check`).

### The GARDEN at home (`scripts/garden.gd`)

* A fenced patch south of the plot (`Level.GARDEN_SPOT`) with **8 plots** of soil, lantern posts and a gate.
  Walk in through the gate to open it.
* Buy a seed with coins and plant it: CARROT (1:30), TOMATO (4:00), CORN (10:00), PUMPKIN (20:00), STAR FRUIT
  (45:00). **WATER ALL** makes everything growing take half as long. Plants keep growing while you're away in
  the worlds (real time, `Garden.now()`).
* Tap a ripe plant to pick it for coins (4x what the seed cost or more). STAR FRUIT also fills your hearts.
* You can see the plants on their plots in the world: sprouts get taller, then the ripe thing shows
  (`Garden.show`, glued toys). Saved as `garden` + `garden_picked`. Test: `tests/garden_check.gd`.

### The BOSS ARENA at home (`scripts/bossgate.gd`)

* A dark castle with gold doors and a KING KRAG statue, north of the ARCADE (`Level.BOSS_SPOT`). Walk in: a card for
  every world's castle boss. Bosses you haven't beaten in their world are grey with a **?**.
* Tap a beaten boss twice to **FIGHT** it again: you land **inside its castle** (no stars needed, the gold gate is
  open), the boss has **1.5x health**, and beating it pays coins (20 + 5 per world), **1 EMERALD and 1 RUBY**.
  Each win is counted on the card (`game.boss_wins`, saved).
* Code: `BossGate.fight` sets `Boot.rematch` and flies to the world; `main.gd` calls `BossGate.begin` after loading
  and `BossGate.won` when the boss goes down. Test: `tests/rematch_check.gd`.

### Glued toys on the phone's renderer

* The glued toys' colours looked washed out on phones (the Vulkan "mobile" renderer wants light values, the SAFE
  one doesn't). `Toys.bake_mat()` now sets the shader's `to_linear` for the renderer that's running. Checked with
  screenshots on both renderers (Vulkan through lavapipe: `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`,
  `--rendering-method mobile`).

### World 16: BUMPO VOLCANO, BUMPO and BULL KRAG

* **16-1 BUMPO VOLCANO** (`"volcano"`, after the fortress): black rock at night, lots of lava pools, little
  volcanoes with lava in the top and black spires with glowing tips.
* **BUMPO** (a purple ball with gold bull horns): wanders, then "!" and charges. He takes **no heart**: he
  **shoves** you a long way (`main.gd` `shove_hero`), so mind the lava. Every hit on him (stomp, attack, shot)
  sends **him** sliding (`Foe.push`), and a BUMPO standing on lava is beaten at once. 6 health otherwise.
  STAR / METAL / BLUE CAP can't be shoved.
* **BULL KRAG** (boss): new attack `charge`: horns down, straight at where you stood (`CHARGE_SPEED`). If he
  reaches the castle wall: CRASH, and he's dizzy `CHARGE_DIZZY` seconds longer than a normal rest.
* Coming out of a giant painting always puts you at its `stand` spot (the pull through the wall could leave the
  safe spot behind the picture). Test: `tests/volcano_check.gd`.

### Less to draw (the lag pass)

`tools/drawstats.gd` prints how many triangles each group of things draws. What it found, and what changed:

* Toy balls were all 16 x 8 segments, even a 3 cm eye. `Toys.sph` / `hemi` / `cap` now pick the segments from
  the size (and scenery like trees, bushes and clouds always gets the coarser ones: `Toys._scenery`).
* Open worlds and painting courses now use the home's **top-only quads** (`chunked`, as one 128-block chunk:
  `Level.CH`): a block of flat ground with nothing beside it is 2 triangles instead of 12.
* Small bad guys don't cast shadows (heroes, bosses, trees and the ground still do).
* Meadow, toy look: 733k -> 545k triangles a frame, same picture.

### The SURF SHELL (`extras.gd`)

The worlds without DASH THE DINO (Frosty Peaks, Spooky Swamp, Moon Base, Lava Land, Crystal, Wonder, the
volcano...) have a big green **SURF SHELL** by the start. Jump on it to surf like in Mario 64: 1.7x speed, it
**floats over water and lava** (no burn, no wading), bad guys you run into go flying (not bosses), SWAP gets off
and leaves it there. Getting hit pops the shell instead of costing a heart; a new one comes back at its spot
after 4 s. Code: `Extras._make_shell` / `surf_on` / `surf_off` / `on_touch` / `_shell_step`, one line each in
`main.gd` `_update_foes` and `_ground_effects`. Art: `gen_art.py` `surf_shell()`. Test: `extras_check.gd -- toy frost`.

### The TROPHY PLAZA at home (`scripts/trophies.gd`)

* Now 10 pedestals across and 12 rows deep (`Level.TROPHY_SPOT` 30 x 38, `Trophies.COLS` 10, `ROWS` 12: room for 120 bosses).

North of the BOSS ARENA (`Level.TROPHY_SPOT`, under a gold arch) stands a pedestal for every boss in the game
(17). Beat a boss in its world and its **statue** stands there for good, with its name; win its rematch in the
BOSS ARENA and the pedestal turns to **gold**. Bosses you haven't beaten show a "?". The sign counts
"n / 17 bosses beaten". The floor and arch are built with the home (`Trophies.place`); the statues are made
when a file is loaded (`Trophies.refresh`, from `_apply_save`: the home is built before the save is read).
Test: `tests/trophy_check.gd`.

### More gear in the WORKSHOP

12 things to make now, on two pages (the **MORE** button, top right; `Workshop.PAGE`):

| Gear | What it does |
|---|---|
| MINING ROBOT (3 levels) | digs while you're out in the worlds: one ore every 25 s of play, up to 12 a level, handed over when you come home ("MINING ROBOT! It dug for you: +3 IRON +2 GOLD"). Level 2 finds gold, level 3 diamonds, emeralds and rubies (`robot_t` in the save) |
| RUNNING SHOES (2) | 6% faster a level |
| SUPER BATTERY (2) | SUPER fills up 40% faster a level |
| BOMB BAG (2) | BOOM FLOWER: one more bomb out at once a level |

### NIBBLES THE GOLDEN BUNNY (`scripts/bunny.gd`)

Like the rabbit in the Mario 64 castle: a golden bunny sits on the grass near the start at home. Come close and he
zigzags away (faster than a walk, slower than a sprint; never through blocks, into water or off the plot), but
after 3.6 s he's out of breath ("PHEW!") and stops for a moment, and a corner stops him too. Touch him (not while
flying): **GOTCHA!** coins, 2 emeralds, 2 rubies and a diamond. One chase on a new file, then a new one for every
world you clear, 0.2 faster each time (`Bunny.waiting`, `bunny_caught` in the save). Test: `tests/bunny_check.gd`.

### SNOOZY and THUMPER: bad guys that stay put

| Bad guy | What it does | How to beat it | Where |
|---|---|---|---|
| SNOOZY (a big spotted flower) | fast asleep (Zzz). **Run** near it and it wakes up ("!") and bites again and again; leave it alone 5 s and it nods off | walk up **slowly** (a gentle push of the stick) and any stomp or hit beats it in one go; awake it's spiky and takes 4 hits | 3 in each green world (`Level.SNOOZY_WORLDS`) |
| THUMPER (a grumpy stone block) | hangs 4 blocks up; walk under it and it shakes, then SLAMS down, sits a moment and floats back up | you can't: run under it while it's going up | 3 in each rocky world |

Placed by `level.gd` `_rooted_foes` (after everything else, so the rest of each world is as it was). Code:
`foes.gd` `_snoozy` / `_thumper`, models in `toys.gd` `_foe2` / `_pose_foe2`, pictures `gen_art.py` `snoozy()` /
`thumper()`. Both are in the bad guy book. Test: `tests/rooted_check.gd -- [toy] meadow|fort`.

### World 17: GIANT LAND, giants, tiny swarms and TITAN KRAG

Like Tiny-Huge Island: after BUMPO VOLCANO comes **17-1 GIANT LAND**, big rolling green hills with giant block
mushrooms, flowers and bushes as tall as a house, and extra tall trees.

* **Giants and tiny ones** (`level.gd` `_giant_sizes`, `Foe.resize`): every wandering bad guy is either a **GIANT**
  (twice the size, 2.5x the health) or one of a **swarm of three TINY ones** (half size, one hit each). The camp,
  the Chompy and the Big Grumbler stay as they are. The SNOOZY flowers here are giants too.
* **TITAN KRAG** (`bosses.gd`, `foes.gd` `_titan_look`): a green giant who is **TOO BIG** to hurt (stomps and
  shots bounce off: "TOO BIG!"). After every two attacks he runs out of puff and **shrinks**: for 6 s a little
  Titan Krag runs away from you round his castle (he can't hurt you then). Catch him and stomp: every hit counts
  3x. Then he grows back.
* DASH THE DINO is here to ride, MAMA CLUCK has lost her chicks, 3 giant paintings, a painting in the home castle.

Test: `tests/giant_check.gd` (sizes, health, Titan Krag's shrink / run away / grow), and the world is in the
`open_check` and `course_check` lists.

## ZIPPY THE SPEEDY TURTLE (a race at home)

ZIPPY (`scripts/race.gd`, class `Race`, `game.race`) waits by a START flag near the door at home.
Touch him: 3... 2... 1... GO! Little flags show the way to the big FINISH flag. Get there first and
he pays coins and gold (later diamonds and rubies too); every win makes him a bit faster
(`zippy_wins` in the save; `SPEED0` 5.0 up to `SPEED_MAX` 7.7, so a sprint always beats him).
His way is found at every start with a flood fill over the plot's walkable ground (`flood`, `way`,
`pick_finish`: a roomy spot about `WANT` steps away), so he runs around whatever you build; walled
in, he says there's no room. Flying loses the race. Art: `art/zippy.png` (`gen_art.zippy`).
Test: `tests/race_check.gd`.

## More workshop gear (16 pieces, 2 full pages)

* **BUBBLE SHIELD** (`shield`, 2 levels): a bubble takes the first hit (level 2: the first two) every time you
  set off (`shield_left`, filled in `_apply_save`, used in `hurt_hero`).
* **CLOUD FEATHER** (`feather`): one more jump in the air for everybody (`Workshop.air_jumps`): Blocky and the
  partners get a double jump, double jumpers a third.
* **ORE FINDER** (`finder`, 2 levels): every 4th / every 2nd ore you dig comes with a bonus one
  (`ores_dug`, `Workshop.bonus_ore`).
* **PARTNER TREATS** (`treats`, 2 levels): +50% / +100% partner XP (`Workshop.xp_mult` in `gain_xp`).
* Scenery's little balls (berries, coconuts) have fewer corners (`Toys.sph`, `tiny`).

## BURIED TREASURE (home)

Red X marks on the home's grass (`scripts/treasure.gd`, class `Treasure`, `game.treasure`). Stand on one and the
team digs (`DIG_TIME`); a GROUND POUND on it digs at once (`pound`, from `_slam_land`). A chest pays coins and ores
(`Treasure.prize(n)`: gems in every other one, a big chest every fifth). A new file has 2 (`FREE`); every star won
buries one more (`waiting` = FREE + stars - `treasure_dug`, saved); at most `SHOWN` (3) are out. Spots come from
`Race.flood` (roomy walkable ground 14-75 steps from the door). Test: `tests/treasure_check.gd`.

The painting castle has a GALLERY WALL across the middle of the hall (gold-topped, a gap for the carpet): 8 more
painting spots on its two sides, used once the outer walls are full (World 17's painting hangs there).

## World 18: THE BIG CITY and SHADOW KRAG

`city` ("18-1  THE BIG CITY", after GIANT LAND): the city at night. Streets (`ROAD` ground in flat city blocks),
16 skyscrapers (`Level._skyscraper`: hollow towers 5 or 7 wide, rows of `WINDOW`s with some lit ones (`LANTERN`),
a flat roof with a rim you can stand on, some with an antenna), street lamps and a few park trees. Bad guys:
rollers, bombers, buzzers, skellies, spikies.

**SHADOW KRAG** (`shadowkrag`, foes.gd `_shadow_look`) hides in the dark: he's drawn see-through
(`Powers._set_see_through`) and every hit goes right through him (`shadowy()`, "WHOOSH!"; no tail grab either).
His castle has 4 SPOTLIGHTS (`lamp_spots`, `_make_lamps`): touch one (`LAMP_TOUCH`) and it shines for `LAMP_ON` s
with a pool of light (`LAMP_R`). If he walks into the light he turns solid and dizzy (`state` "lit", `solid_t` =
`SHADOW_STUN` s): hits count double. Then he slips back into the dark and smashes that light (`LAMP_COOL` s until
it mends). Art: `art/shadowkrag_*.png`. Tests: `tests/city_check.gd`, `boss_check` (switches a light on for him).

## World 19: PIRATE COVE and CAPTAIN KRAG

`pirate` ("19-1  PIRATE COVE", after THE BIG CITY): sandy islands in a shallow sea you can wade through
(`WATER` where the ground is low), palms, barrels, little treasure piles and wooden **pirate ships**
(`Level._pirate_ship`, spots in `Level.ships`): a deck to walk on (the bow is a little staircase), rail posts, a
mast with a white sail and a black flag, and gold on the raised back deck. Bad guys: scorpions, bombers,
hoppers, skellies, buzzers, spikies.

**CAPTAIN KRAG** (`captainkrag`, foes.gd `_captain_look`; pirate hat + eye patch) wears armour: stomps and shots
go "CLANG!" (`armoured()`). His castle has 4 blue CANNONS (`_make_cannons`, the same 4 spots as the spotlights,
they keep pointing at him). Touch a loaded one (`_fire_cannon`): a cannonball flies at him (`CANNON_FLY` s), hurts
him (`CANNON_HIT`, doubled) and leaves him dizzy (`state` "lit", `solid_t` = `CANNON_STUN` s) while every hit
counts double. That cannon loads for `CANNON_LOAD` s. Art: `art/captainkrag_*.png`. Tests: `tests/pirate_check.gd`,
`boss_check`/`open_check` (set `solid_t` so their hits count).

## 4 more world blocks (64 block kinds)

CASTLE WALL and BANNER (beat KNIGHTS' FAIR), FELT and STAR (beat PINBALL PALACE): free building blocks
(`gen_art.fair_blocks()`). The atlas is 5 rows of 16 now (`Level.ATLAS_TILES` 80).

## 6 more world blocks (60 block kinds)

STRIPES (beat BIG TOP CIRCUS), TURF (sports), CLOCK (clock), POOL TILE (splash), RAIL and STEEL (train): free
to build with once you've beaten that world (`HomeBase.BLOCKS` `need`; pictures: `gen_art.newest_blocks()`).

## SAPPHIRE (an 8th resource) and 6 more world blocks

* Blue **SAPPHIRE** (`Level.SAPPHIRE`, ore `"sapphire"`): deeper than amethyst in the home's caves (`_home_ores`)
  and in the ore rocks of the newest worlds (DISCO PARK to FIREWORK FESTIVAL). Spend it on the shiny **SAPPHIRE
  BLOCK** (1 sapphire, refunded on REMOVE) and on level 2 of the newest workshop pieces (LONG FREEZE, BIG BANG,
  TICK TOCK PURSE, PET BACKPACK, DINO SADDLE).
* World blocks in the BUILD palette (a **?** until that world is beaten): **BONE** (dino), **NEON** (disco), **HAY**
  (west), **COPPER** (factory), **HONEY** (hive) and **FIREWORK** (festival). Textures: `gen_art.py` `newer_blocks()`.
* Block kinds are now 54 (`BLOCK_TYPES`), the atlas has 58 tiles, `HOME_CACHE_V` went up by one.

## AMETHYST: a new gem

A 7th resource, purple **AMETHYST** (`Level.AMETHYST`, ore `"amethyst"` in `game.ores` / `Hud.ORES`): fairly deep
in the home's caves (`_home_ores`), in the ore rocks of MOON BASE, CLOUD CASTLE, CRYSTAL CAVERNS, the FORTRESS,
GIANT LAND, THE BIG CITY and PIRATE COVE, from the MINING ROBOT (level 3) and NIBBLES. Spend it on the shiny
**AMETHYST BLOCK** (BUILD palette, 1 amethyst, refunded on REMOVE) and the workshop's 17th piece, the
**TREASURE MAP** (`map`, 3 levels: `Treasure.MAP_MORE` more buried treasures at home per level). Block kinds are
now 46 (`BLOCK_TYPES`), the atlas has 50 tiles, `HOME_CACHE_V` 11. Test: `workshop_check`.

## The HOME CANNON

A blue cannon stands in the open near the plot (`CoursePlay.home_spot`, away from ZIPPY and NIBBLES). Walk in
(not in BUILD / DECOR), push the stick to move the landing spot anywhere at home (it starts on the mountain
summit; `HOME_REACH` blocks round the middle), JUMP fires you there in an arc. Far shots stay in the air longer
(`_set_flight`: 1.3 to 3.6 s). It's the worlds' cannon (`course.gd`) in `home_mode` (`setup_home`), made in
`enter_home` as `game.home_cannon`. Test: `tests/cannon_check.gd`.

## 12 more decorations, and back faces aren't drawn

DECOR has 53 items: TREASURE CHEST, PIRATE FLAG, TOY CANNON, BARREL, PALM TREE, STREET LAMP, ANCHOR, SHIP WHEEL,
SNOWMAN, TOY ROCKET, SLIDE and GEM STATUE are new (models at the end of `Decor._furniture`, pictures from
`tools/render_decor.gd` + `tools/sticker.py`). The block material now culls back faces (`cull_mode` in
`Level._build_mesh_nodes`): the picture is the same and there's a little less to draw.

## World 20: DINO VALLEY and REX KRAG

`dino` ("20-1  DINO VALLEY", after PIRATE COVE): a wide green valley with tar pits (`MUD`) in the low spots, giant
dinosaur skeletons (`Level._dino_bones`: white rib arches to walk under, a spine and a skull; spots in
`Level.bones`), giant spotted eggs (`_dino_egg`), little volcanoes with lava in the top (`_mini_volcano`), palms
and ferns. DASH the dino lives here, and SNOOZY flowers. Bad guys: hoppers, scorpions, grumblers, buzzers, spikies.

**REX KRAG** (`rexkrag`, green with a red mohawk) is TOO FIERCE: hits do nothing (`armoured()`). His castle has 4
DINO EGGS on nests (`_make_eggs`, the cannons' spots and code: `_captain_look`). Touch one: it cracks, a BABY DINO
runs to him (`EGG_RUN` s) and bites his tail: he's hurt and dizzy (`CANNON_STUN` s, hits count double). A new egg
is laid after `CANNON_LOAD` s. Art: `art/rexkrag_*.png`. Test: `tests/dino_check.gd`.

## World 21: SPOOKY HOLLOW and SPOOK KRAG

* A graveyard at night (`spooky`, after DINO VALLEY): low purple hills, **haunted houses** with lit windows, an
  open door and a gem inside (`Level._haunted_house`, kept in `haunted`), **gravestones** (`_grave`, `graves`),
  bare black trees (`_bare_tree`), glowing lamps on posts, and lots of BOO-HOO ghosts.
* **SPOOK KRAG** is a ghost: while you **look at him**, everything goes right through him (WHOOSH!). But he's
  nosy: turn your back (run away from him) for `SPOOK_PEEK` s while he's within `SPOOK_NEAR` blocks and he sneaks
  up and turns **SOLID** ("GOTCHA!") for `SPOOK_SOLID` s, frozen in surprise. Turn round and hit him: hits count
  double (`Foe._spook_look`, `looked_away`, `shadowy()` now covers both SHADOW KRAG and SPOOK KRAG).
* Test: `tests/spooky_check.gd`.

## The PRIZE WHEEL (home, `scripts/wheel.gd`)

* A big colourful wheel stands on the grass at home (`PrizeWheel.spot`: clear of NIBBLES, ZIPPY and the cannon).
  Walk up to it and it spins. The **first spin of every visit is FREE**; after that a spin costs `COST` (5) coins.
* 8 slices, picked by weight (`pick_slice`): 10 / 25 / 50 COINS, 1 or 2 GEMS (emerald, ruby or amethyst), HEARTS
  (all your hearts back; +15 coins if they're full) and the rare **JACKPOT** (100 coins and a diamond).
* It turns 4 times and slows down until the winning slice is under the pointer. Step `REARM` blocks away to spin again.
* Test: `tests/wheel_check.gd`.

## 3 more workshop pieces, made with AMETHYST (20 in all)

* **MEGA BOMBS** (2 levels): BOOM FLOWER bombs blow up in a bigger circle (`Workshop.boom_mult`, +35% a level).
* **STAR CLOCK** (2 levels): power-ups with a timer (SUPER STAR, WING CAP, METAL CAP, BLUE CAP, MINI, PROPELLER)
  last 25% longer a level (`Workshop.time_mult`; the HUD ring uses the longer time too).
* **LUCKY TICKET** (2 levels): one more FREE spin of the PRIZE WHEEL per visit, per level (`Workshop.free_spins`).
* Tests: `workshop_check.gd`, `power_check.gd` (the bigger boom), `wheel_check.gd` (the free spins).

## 2 new partners: BOOMLET and TWINKLE (18 in all)

PICK YOUR PARTNER now has 2 rows of 9 (`Hud.PARTNER_COLS`).

* **BOOMLET / BLASTO / KABOOMER** (BOMB, `"bomb"`): a friendly blue bomb. BOMB TOSS throws a bomb in an arc that
  goes BOOM on every bad guy near where it lands (the BOOM FLOWER's `pbomb` shot; `Powers.boom(at, extra)` hits
  harder as it evolves). SUPER: BIG BANG. It can MELT THE ICE in team powers.
* **TWINKLE / COMETTA / GALAXIA** (STAR, `"star"`): a little star. STAR SHOT fires two quick stars side by side.
  SUPER: STARFALL hits everyone near, and every bad guy it hits drops `STARFALL_COINS` coins. It can POWER THE DOOR.
* 3D looks in `partner_looks.gd` (`_bomb`, `_star`), paper pictures by `tools/render_mons.gd` +
  `tools/sticker_mons.py`. Test: `partner_check.gd` (every line, every stage, ACTION and SUPER).

## 4 more workshop pieces (24 in all: 3 full pages)

* **BOWLING GLOVE** (2 levels): BOMB BOWLING's boom is 0.35 blocks wider a level (`Workshop.bowl_blast`).
* **GOLD PINS** (2 levels): every bowling pin pays 2 more coins a level (`pin_coins`).
* **SUPER SPRINGS** (2 levels): trampolines (the circus ones and the decoration) throw you 12% harder a level
  (`spring_mult`).
* **PET SNACKS** (2 levels): pets find coins and gems 25% faster a level (`pet_wait`).
* Test: `workshop_check.gd`.

## 2 more partners (32 lines): BUBBLY the bubble and DOTSO the domino

* `bubble`: **BUBBLY / SUDSY / BIG SUDS**. BUBBLE = a shot, and its target is stuck in a bubble for `BUBBLE_STICK` s;
  SUPER **BUBBLE BATH** (reach 12, everybody is stuck 1 s longer). Looks: `PartnerLooks._bubble`.
* `domino`: **DOTSO / DOUBLE SIX / TIMBER**. TOPPLE = a shot that also hits one bad guy within `TOPPLE_R` of its
  target; SUPER **CHAIN REACTION** (reach 14). Looks: `PartnerLooks._domino`.
* The PICK YOUR PARTNER screen is 2 rows of 16 cards now (`Hud.PARTNER_COLS`).
* The bee's first form is called **BIZZY** now (the beetle was already BUZZLET: two cards had the same name).

## 2 more partners (30 lines): BUMPLE the pinball and PUCKY the puck

* `pinball`: **BUMPLE / BUMPSTER / JACKPOT**. PING = a shot, and its target is bounced up at `PING_UP`; SUPER
  **MULTIBALL** (reach 12, pings everybody up). Looks: `PartnerLooks._pinball`.
* `puck`: **PUCKY / SLAPPY / SLAPSHOT**. SLAP SHOT = a very fast shot, and its target slides away at `SLAP_PUSH`;
  SUPER **POWER PLAY** (reach 12, everybody slides away). Looks: `PartnerLooks._puck`.
* PICK YOUR PARTNER is 2 rows of 15 now (`Hud.PARTNER_COLS`).

## 2 more partners (28 lines): TOOTLE the engine and SQUIRE the knight

* `train`: **TOOTLE / TOOTRAIN / EXPRESSO**. WHISTLE = a shot, and its target is blown back at `TOOT_PUSH`; SUPER
  **FULL STEAM** (reach 13, blows everybody away from the middle). Looks: `PartnerLooks._train`.
* `knight`: **SQUIRE / SIR SHINE / LORD LANCE**. LANCE = a `"spike"` shot that goes through every bad guy in its
  way; SUPER **ROYAL CHARGE** (reach 11). Looks: `PartnerLooks._knight`.
* PICK YOUR PARTNER is 2 rows of 14 now (`Hud.PARTNER_COLS`).

## 2 more partners (26 lines): POPLET the firework and SPOUTY the whale

* `rocket`: **POPLET / SPARKLO / FIREWORX**. POP SHOT = a shot that also does `POP_DMG` to the bad guys within `POP_R`
  of its target; SUPER **GRAND FINALE** (reach 15, fireworks). Looks: `PartnerLooks._rocket`.
* `whale`: **SPOUTY / WHALEO / GEYZAR**. SPOUT = a water shot, and its target is shot up at `SPOUT_UP`; SUPER
  **BIG SPLASH** (reach 12, washes everybody away from the middle). Looks: `PartnerLooks._whale`.
* PICK YOUR PARTNER is 2 rows of 13 now (`Hud.PARTNER_COLS`).

## 2 more partners (24 lines): TICKLET the alarm clock and DINOBIT the dinosaur

* `clock`: **TICKLET / TOCKLE / CHRONOX**. TICK SHOT = a shot, and the bad guy it's aimed at is frozen in time for
  `CLOCK_FREEZE` s (`stuck_t` + `time_stop`); SUPER **TIME STOP** (reach 14, everybody frozen 3 times as long).
  Looks: `PartnerLooks._clock`.
* `dino`: **DINOBIT / RAPTORO / TYRANTO**. CHOMP = a hard shot that does `DINO_EXTRA` more to a bad guy within
  `DINO_BITE`; SUPER **DINO STOMP** (reach 10, throws everybody up in the air). Looks: `PartnerLooks._dino`.
* PICK YOUR PARTNER is 2 rows of 12 now (`Hud.PARTNER_COLS`).

## 2 more partners (22 lines): BIZZY the bee and BEEPO the magnet robot

* `bee`: **BIZZY / BUMBLOW / QUEENBUZZ**. HONEY BLOB = a shot, and the bad guy it's aimed at is STUCK for
  `BEE_STICK` s (`Foe.stuck_t`, never a boss); SUPER **HONEY FLOOD** (reach 12, everybody stuck twice as long).
  Looks: `PartnerLooks._bee`.
* `robot`: **BEEPO / WHIRRO / GIGABEEP**. MAGNET BOLT = a shot that tugs the bad guy `ROBOT_TUG` blocks towards
  you; SUPER **MEGA MAGNET** (reach 13, drags them all into one heap). Looks: `PartnerLooks._robot`.
* PICK YOUR PARTNER is 2 rows of 11 now (`Hud.PARTNER_COLS`).

## 2 more partners (20 lines): PRICKLE the cactus and KICKY the football critter

* `cactus`: **PRICKLE / THORNY / CACTORN**. NEEDLES = five `spike` shots in a wide fan; SUPER **NEEDLE STORM**
  (reach 13). Looks: `PartnerLooks._cactus` (a round cactus in a pot; arms at stage 1, a flower crown at 2).
* `kicker`: **KICKY / DRIBBLO / GOALIATH**. POWER SHOT = one fast hard ball (`rock`, +1 damage); SUPER
  **HAT TRICK** (reach 11, +1 damage, throws bad guys up). Looks: `PartnerLooks._kicker`.
* PICK YOUR PARTNER is 2 rows of 10 now (`Hud.PARTNER_COLS`). Pictures: `tools/render_mons.gd -- cactus kicker`,
  then `tools/sticker_mons.py`.

## 8 more workshop pieces (48 in all: 6 full pages)

* **LONG FREEZE** (2 levels): STOP CLOCKS freeze 2 s longer a level (`Workshop.clock_more`). **QUICK WIND** (2):
  they wind up 25% faster a level (`clock_rest`). **TICK TOCK PURSE** (2): 2 coins for every bad guy a clock
  freezes (`freeze_coins`).
* **BIG BANG** (2): a FIRECRACKER BOX's blast is 1 block bigger a level (`cracker_more`). **SHORT FUSE** (2): its
  fuse is 0.5 s shorter a level (`fuse_less`). **PARTY BOX** (2): 3 coins for every bad guy in the BANG
  (`cracker_coins`). QUICK DELIVERY also brings new boxes sooner.
* **PET BACKPACK** (2): every pet finds 1 more each time (`pet_more`). **DINO SADDLE** (2): DASH THE DINO runs 10%
  faster a level (`dash_mult`).

## 8 more workshop pieces (40 in all: 5 full pages)

* **SUPER MAGNET** (2 levels): GIANT MAGNETS pull from 2 blocks farther a level (`Workshop.magnet_pull`).
* **EXTRA STICKY HONEY** (2): bad guys stay stuck 1.5 s longer a level (`honey_more`).
* **BLUE CLOCK** (2): blue coins stay 3 s longer a level (`blue_time`). **BLUE PURSE** (2): each is worth 2 more
  (`blue_worth`).
* **HARD HAT** (1): a THUMPER landing on you doesn't hurt (`hard_hat`). **SQUASH CUP** (2): 3 more coins for
  every bad guy a THUMPER squashes (`squash_coins`).
* **BOP GLOVE** (2): 1 more coin a bop (`bop_coins`). **LONG ROUND** (2): a round of BOP THE KRAGS is 5 s longer
  a level (`bop_time`).

## 8 more workshop pieces (32 in all: 4 full pages)

* **KICKING BOOTS** (2 levels): a kicked BOMB BALL's boom is 0.5 blocks wider a level (`Workshop.kick_blast`).
* **BIG TNT** (2 levels): a TNT barrel's KABOOM is 0.6 blocks wider a level (`tnt_blast`).
* **QUICK DELIVERY** (2 levels): bomb balls and TNT barrels come back 30% sooner a level (`back_mult`).
* **BOOM BANK** (2 levels): a bomb ball or TNT boom pays 3 coins a level for every bad guy it hits (`pay_boom`).
* **LASSO** (2 levels): bosses you make dizzy (cannon, spotlight, dance pad, trampoline, bomb ball, TNT...) stay
  dizzy 1 s longer a level (`dizzy_more`).
* **REF'S WHISTLE** (2 levels): the GOAL KICK keeper is 15% slower a level (`keeper_mult`).
* **GOLDEN BALL** (2 levels): every goal pays 3 more coins a level (`goal_coins`).
* **LUCKY GEM** (2 levels): a bowling STRIKE or 5 goals in a row gives 1 more gem a level (`bonus_gems`).
* Test: `workshop_check.gd`.

## PEEPER: the big eye you run rings round

* 2 **PEEPERS** stand in every world (`Level._rooted_foes`, on flat ground with room all round). A PEEPER never
  moves: it just turns to keep its eye on you. Nothing hurts it (BLINK!) and touching it hurts you.
* Run `PEEP_TURNS` (1.25) rings round it, within `PEEP_NEAR` blocks, and it gets SO DIZZY that it **POPS** into
  `PEEP_COINS` (8) coins. Walk away half way and it gets its balance back (`Foe._peeper`, `turned`).
* It's in the bad guy book. Art: `peeper_1`, `peeper_dizzy` (`gen_art.py` `peeper`), toy model in `Toys._foe2`.
* Test: `tests/rooted_check.gd`.

## AUTO SMOOTH: slow phones draw a smaller 3D picture (`scripts/smooth.gd`)

* While you play (worlds and home), `Smooth.watch` measures the real pictures per second over `WINDOW` (4) s.
  Under `SLOW_FPS` (42) it goes one step down, waits `SETTLE` s and measures again: step 1 = the 3D picture at
  85% (stretched to the screen; buttons and words stay sharp), step 2 = 75% and no edge smoothing, step 3 = 62%
  and shadows only close by. Menus, loading hitches and fast phones change nothing.
* The step is remembered (`smooth.json`). Changing **GFX** on the title screen sets it back to sharp.
* Only on a real phone (`Smooth.enabled`). Test: `tests/smooth_check.gd`.

## World 22: DISCO PARK and DISCO KRAG

* A party at night (`disco`, after SPOOKY HOLLOW): big flat floors, coloured **dance floors** set into the
  ground (`Level._dance_floor`, `dance_floors`), giant **speakers** with glowing cones (`_speaker`), light towers
  with a gold ball on top (`_disco_tower`) and rows of giant **piano keys** (`_piano`).
* **DISCO KRAG** is TOO GROOVY to hurt. His castle has 4 **DANCE PADS** (red, yellow, green, blue). Every
  `DISCO_WAIT` s he calls a colour: the pad lights up and counts down from `DISCO_COUNT`. Be standing on it at 0 =
  **DANCE POWER**: he's hurt and dizzy for `DISCO_STUN` s (hits count double). Not there in time = "MISSED THE
  BEAT!", and you wait for the next call (`Foe._disco_look`, `_make_pads`, `call_i` / `call_t`).
* Test: `tests/disco_check.gd` (it also checks every world's map island has real pictures).

## World 23: BIG TOP CIRCUS and STILT KRAG

* A sunny circus (`circus`, after DISCO PARK): round striped **tents** with a doorway and a gem inside
  (`Level._circus_tent`, `tents`), giant striped balls (`_giant_ball`), flag poles (`_flag_pole`) and
  **TRAMPOLINES**: 3x3 blue pads with a white middle (`_trampoline`, `trampolines`, `tramp_at`). Stand on one and
  BOING, you fly `TRAMP_V` up (about 7 blocks; `main.gd` `tramp_check`, `tramp_air` until you land).
* **STILT KRAG** walks on tall wooden stilts (`Actor.lift` draws him `STILT_H` higher): TOO TALL to hurt. His
  castle has 4 trampolines. Bounce off one and come down on his head = **TIMBER!** (`Foe.timber`): he falls off,
  is hurt and dizzy for `STILT_STUN` s (hits count double), then climbs back up (`Foe._stilt_look`, `_make_tramps`).
* The sky map's world buttons now take 3 rows on small screens; LAND moves up out of their way
  (`Hud.island_rows`).
* The **TRAMPOLINE** decoration at home really bounces now (`HOME_TRAMP_V`, about 5 blocks: handy for roofs).
* Test: `tests/circus_check.gd`.

## World 24: SPORTS PARK and CHAMP KRAG

* A sports day world (`sports`, after BIG TOP CIRCUS): football **pitches** with white lines and two goals
  (`Level._pitch`, `pitches`), basketball **hoops** (`_hoop`), rows of **stands** (`_stands`) and a 1-2-3 winners'
  **podium** (`_podium`).
* **BOMB BALLS** (`scripts/kickbomb.gd`, class `KickBombs`, `main.gd` `kick_bombs`): black-and-white bombs that sit
  still on a tee (`Level._bomb_spot`, `bomb_spots`). Run into one (`KICK`) and it rolls where you were going
  (`ROLL`), then goes BOOM after `FUSE` s or when it hits a wall or a bad guy (`BLAST` wide, `DMG`). A new ball
  comes back after `BACK` s. You are never hurt by your own kick.
* **CHAMP KRAG** wears a gold belt and is TOO TOUGH to hurt. His castle has 3 bomb balls (`Foe._make_bomb_balls`):
  kick one into him = **GOAL!** (`Foe.bomb_ball_hit`): he's hurt and dizzy for `KICK_STUN` s, so stomp him then.
* Test: `tests/sports_check.gd`. `tests/open_check.gd` now keeps the hero out of GIANT PAINTINGS while it walks
  Dennis home (in this world the way home passes one).

## 6 more decorations (circus and bowling things, 68 in all)

LITTLE TENT, CIRCUS BALL, PARTY FLAGS, KRAG PIN, BLUE BOMB STATUE and POPCORN CART (`Decor.ITEMS`, models at the
end of `decor.gd`, icons by `tools/render_decor.gd` + `tools/sticker.py`).

## 9 more decorations (spooky, disco and dino things)

PUMPKIN LAMP (glows), GRAVESTONE, SPOOKY TREE, DISCO BALL, BIG SPEAKER (paintable), DANCE TILE, DINO BONE, DINO EGG
and LITTLE VOLCANO: models at the end of `Decor._furniture`, icons `art/decor_*.png`. With 62 things the DECOR
palette uses 5 rows (`Hud._pal_rect`).

## Far-away palm trees are simple shapes

Palms now have the same far look as the other trees (`Toys._tree_far`: a trunk and three flat leaves past
`TREE_FAR` blocks). DINO VALLEY went from 633k to 527k triangles a frame; the beach, jungle and pirate worlds
are lighter too.

## Tiny things had 4000-triangle balls

Godot's ready-made ball, ring, tube and pill shapes come with 64 segments unless you ask for fewer. The little
eyes on every star (and the rings, beams and balls in `openplay.gd`, `fx.gd`, `course.gd`, `teampower.gd`,
`minigames.gd`...) used that default. Every `SphereMesh` / `TorusMesh` / `CylinderMesh` / `CapsuleMesh` made
outside `toys.gd` now sets its segments (24 x 12, 32 x 10, 20, 14 x 4). Meadow: 472k -> 369k triangles a frame;
DINO VALLEY: 527k -> 410k. Same picture.

## The ground doesn't cast shadows

Every block used to be drawn twice: once for the picture and once into the sun's shadow map. Plain ground
(`Level.GROUND_TYPES`: grass, dirt, stone, ores, sand, snow...) and flat top-only quads now have `cast_shadow` off
in `Level._new_node`: they still *receive* shadows, and trees, built blocks, heroes and bad guys still cast them.
Home: 924k -> 590k triangles a frame; meadow: 370k -> 305k. The picture looks the same.

## BOMB BOWLING (home, `scripts/alley.gd`)

A wooden lane near the start at home: a big blue bomb waits at one end (it never moves by itself) and 6 wooden
KRAG PINS stand at the other (`BombAlley.pin_spot`: rows of 1, 2, 3). Run into the bomb and you KICK it the way
you ran (`kick`); it rolls at `ROLL` and goes BOOM where it passes closest to the middle of the pins (or when its
`FUSE` runs out). Pins within `BLAST` fly off: `PIN_COINS` each, all 6 is a **STRIKE** (`STRIKE_COINS` more and a
gem). Step `REARM` away and the pins and the bomb come back. Your best is saved (`bowl_best`). `spot` looks for a
flat free strip clear of NIBBLES, ZIPPY, the cannon and the wheel (`lane_free`). Test: `tests/alley_check.gd`.

## THUMPERS (`scripts/thumper.gd`)

Grumpy stone blocks (`Thumpers`, `main.gd` `thumpers`) in the `WORLDS` fort, lava, spooky and factory, up to
`COUNT` per world. One floats `UP` blocks above its spot and never leaves it. Walk under it (`SEE`): it shakes
for `SHAKE` s, then THUMPS down (`FALL`). Under it when it lands (`HIT`) = ouch (`hurt_hero`), but bad guys
within `SQUASH` are squashed too (`DMG`, `SQUASH_COINS` each), so lure them under it. It stays down `DOWN` s
(solid: you're pushed out of it), then goes back up at `RISE`. `spots` picks flat free 3 x 3 places with open
air above, `GAP` apart, `START_GAP` from the start, outside the arena and the other challenges.
Test: `tests/thump_check.gd -- toy <world>`.

## The BLUE SWITCH and blue coins (every world, `scripts/blueswitch.gd`)

A fat blue button on the ground in every open world (`BlueSwitch`, `main.gd` `blue_switch`). Step on it (`PRESS`)
and a ring of up to `N` **BLUE COINS** pops up `RING` blocks around it for `TIME` s (they blink for the last
`BLINK`). Each is worth `WORTH` coins and grabbing them all gives `BONUS` more. Then the switch rests for `REST` s
and pops up again once you've stepped `REARM` away. `spot` picks the nearest good place to the start from a grid
over the whole map: free ground, outside the boss arena, clear of the other challenges (`Level.keep_out`; crowded
worlds let it sit closer), with ground for at least `MIN_COINS` coins. Test: `tests/blue_check.gd -- toy <world>`.

## World 27: HONEY HIVE HILLS and BUZZ KRAG

* Sunny hills (`hive`, after ROBOT FACTORY): giant striped **beehives** with a dark door (`Level._beehive`),
  **honeycomb** walls with a few empty cells (`_honeycomb`), giant flowers (`_big_flower`) and honey pots
  (`_honey_pot`).
* **HONEY PUDDLES** (`scripts/honey.gd`, class `Honey`, `main.gd` `honey`): a golden puddle on a flat gold patch
  (`Level._honey_spot`, `honey_spots`) that never moves. A bad guy that walks into it (`R`) is STUCK for `STICK` s
  (`Foe.stuck_t`: it wriggles on the spot and is `harmless`; `unstick_t` stops it sticking again straight away).
  You never stick. Flying bad guys go over it.
* **BUZZ KRAG** has bee stripes and feelers (`"bee"` in `toys.gd` / `gen_art.py`) and is TOO FAST to hurt. His hive
  has 4 puddles (`Foe._make_honey`). Lead him into one (`BOSS_R`) = **STUCK!** (`Foe.honey_hit`): he's hurt and
  stuck for `HONEY_STUN` s, so stomp him then. That puddle is used up and oozes back after `BACK` s.
* Test: `tests/hive_check.gd`.

## World 26: ROBOT FACTORY and ROBO KRAG

* A grey factory yard (`factory`, after WILD WEST CANYON): striped brick **chimneys** (`Level._chimney`), giant
  **gears** standing on their edge (`_gear`), crates (`_crates`), fat coloured pipes (`_pipe`) and blocky robot
  statues with lantern eyes (`_robot_statue`).
* **GIANT MAGNETS with BUTTONS** (`scripts/magnet.gd`, class `Magnets`, `main.gd` `magnets`): a red and blue
  horseshoe magnet on a post, and 6 blocks away its yellow floor button (`Level._magnet_spot`, `magnet_spots`).
  Step on the button (`PRESS`): BZZZT, for `ON` s the magnet drags every bad guy within `PULL` blocks to it
  (`DRAG` blocks a second) and zaps the ones that arrive (`STICK`, `DMG`). It never pulls you. Then it rests for
  `REST` s; the button pops up once you've stepped `REARM` away.
* **ROBO KRAG** has an antenna, a steel jaw and bolts (`"robot"` in `toys.gd` / `gen_art.py`) and is made of
  STEEL. His workshop has 4 magnets, each with a button `BOSS_GAP` towards the middle (`Foe._make_magnets`). Switch
  one on while he's within reach and it drags him in = **CLANG!** (`Foe.magnet_hit`): he's hurt and stuck for
  `MAGNET_STUN` s, so stomp him then.
* Test: `tests/factory_check.gd`.

## World 25: WILD WEST CANYON and BANDIT KRAG

* A hot canyon (`west`, after SPORTS PARK): flat-topped red **mesas** (`Level._mesa`), a little wooden town of
  houses with a tall false front, a porch and an open doorway (`_saloon`, `saloons`), **water towers**
  (`_water_tower`), block cactuses (`_block_cactus`) and hay bales (`_hay`).
* **TNT barrels with PLUNGERS** (`scripts/tnt.gd`, class `TntBarrels`, `main.gd` `tnt`): a red barrel that never
  moves, and 5 blocks away its plunger (a wooden box with a T handle), joined by a wire on a plank strip
  (`Level._tnt_spot`, `tnt_spots`). Touch the plunger (`PRESS`): CLICK, the fuse fizzes for `FUSE` s, then
  **KABOOM** (`BLAST` wide, `DMG` to every bad guy near the barrel, never to you). A new barrel comes back after
  `BACK` s; the handle pops up again once you've stepped `REARM` away.
* **BANDIT KRAG** wears a cowboy hat and a red mask (`"cowboy"` in `toys.gd` / `gen_art.py`) and is TOO QUICK to
  hurt. His hideout has 4 barrels, each with a plunger `BOSS_GAP` towards the middle (`Foe._make_tnt`). Blow one
  up while he's near it = **KABOOM!** (`Foe.tnt_hit`): he's hurt and dizzy for `TNT_STUN` s, so stomp him then.
* Test: `tests/west_check.gd`.

## Less work every frame (far-away bad guys, coins, cactuses and pines)

* Bad guys more than 40 blocks away were already asleep, but still animated and moved their shadow every frame.
  Now `Foe.asleep` skips all of that, and `main.gd` `_update_foes` checks touching the hero once per bad guy
  (about half the script time for bad guys in a big world, `tools/profile.gd`).
* Coins farther than `COIN_SPIN_FAR` (they aren't drawn past 75) don't spin or get checked.
* `cactus_a`, `pine_a` and `pine_b` have a simple far-away shape like the trees (`Toys._tree_far`): WILD WEST
  CANYON draws 13% fewer triangles.
* The painting castle builds a second (and third) GALLERY WALL when there are more worlds than wall spots
  (`HOME_CACHE_V` 12).
* With 81 worlds the castle also hangs a high row on both side walls, in between the windows (`_castle_home`).

## BUMPER PARK at home

Three BUMPERS in a triangle (`PARK_SIDE` apart) on a flat patch near the house (`Bumpers.home_spots`, `main.gd`
`home_bumpers`): bounce from one to the next. They are there from the start. Test: `tests/bumperpark_check.gd`.

## Faster home (about 28% fewer draw calls)

* The painting castle hangs a painting for every world (45 now). Each frame's 4 gold sides are one shared mesh
  (`HomeBase._frame_mesh`), and the paintings aren't drawn past `HomeBase.PAINT_FAR` (55 blocks: the castle walls
  hide them anyway; the whole hall is about 38 across). Their signs are one-sided (no mirror-writing from behind).
* Home games (`main.gd` `_far_hide_home_games`) aren't drawn past `HOME_GAME_FAR` (60), and name signs past
  `HOME_LABEL_FAR` (40).
* Standing at the start of the home: 1,137 → 821 draw calls a frame.

## World 101: BOUNCY CASTLE (`bouncycastle`) and BOUNCE KRAG

* Bouncy castle land (`bouncycastle`) on a soft green bouncy floor with a yellow path, sparkles in the air: **AIR PUMPS** on round red
  bounce mats with yellow and white squares (`Level._boingo_spot`, `boingo_spots`), **bounce houses** with red and white stripy walls,
  a door and a puffy tower on each corner (`_bounce_house`), **giant beach balls** (`_giant_beach_ball`) and **inflatable slides** with
  a tall blue tower, a yellow slide and stripy rails (`_bouncy_slide`).
* **AIR PUMPS** (`scripts/airpump.gd`, class `AirPumps`, `main.gd` `airpumps` / `airpumps_now()`): touch one (`step`, within `R`):
  PSSHHH-BOING! Its red T-handle pumps up and down and a big ring of air puffs spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and gets PUFFED UP for `STUN` s (`stuck_t`, `puffedup`: a stripy swim ring round its middle
  and a little pink balloon on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s.
* **BOUNCE KRAG** (sky blue shell, a big puffy blow-up crown: a fat red and yellow band and five puffy points with balls on top)
  is TOO SQUISHY to hurt. His bouncy castle has 4 air pumps (`_make_airpumps`, `BOSS_RING`); a puff that reaches him
  (`boingo_hit`): PSSHHH-BOING! He's all puffed up for `BOINGO_STUN` s, and hits count double meanwhile.
* **The AIR PUMP at home** (`main.gd` `home_boingo`, `AirPumps.home_spot`, `home_fun`: with a stripy swim ring and a pink
  balloon): every puff pays `HOME_PAY` coins (BOING BOING!), `HOME_MAX` times a visit. Test: `tests/airpump_check.gd`.
* Workshop page 77 (616 pieces): WIDE PUMP (`boingo_far`), HARD PUMP (`boingo_dmg`), PUMP PURSE (`boingo_coins`), QUICK PUMP (`boingo_cool`), LONG PUFFY (`boingo_stun`), DOUBLE BOING (`boingo_echo`), BEACH BALL PURSE (`inflate_coins`), BEACH BALL BANK (`inflate_more`).
* Test: `tests/bouncycastle_check.gd`.

## World 100: POPCORN PALACE (`popcornpalace`) and POPCORN KRAG

* Popcorn town (`popcornpalace`) on a soft red carpet with gold carpet paths and red velvet cliffs, sparkles in the air under a
  purple evening sky: **POPCORN MACHINES** on round white mats with a red middle and a gold edge (`Level._poppity_spot`,
  `poppity_spots`), **giant popcorn tubs** with popcorn spilled round them (`_popcorn_tub`), **ticket kiosks** with a lit
  window, a gold roof and a gold star sign (`_ticket_kiosk`) and **red velvet curtain arches** with gold stars that you
  can walk under (`_velvet_curtain`).
* **POPCORN MACHINES** (`scripts/popcornmachine.gd`, class `PopcornMachines`, `main.gd` `popcornmachines` /
  `popcornmachines_now()`): touch one (`step`, within `R`): POP-POP-POP! The popcorn in its glass box hops and tumbles and
  a big ring of flying popcorn spreads out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and
  gets BUTTERED for `STUN` s (`stuck_t`, `buttery`: shiny popcorn stuck on its head), and pays `PAY` coin. It never hurts
  you. Then it gets ready again for `COOL` s.
* **POPCORN KRAG** (purple shell, a giant red and white striped popcorn tub overflowing with popcorn on his head) is TOO
  POPPY to hurt. His palace has 4 popcorn machines (`_make_popcornmachines`, `BOSS_RING`); a pop that reaches him
  (`poppity_hit`): POP-POP-POP! He's all buttered for `POPPITY_STUN` s, and hits count double meanwhile.
* **The POPCORN MACHINE at home** (`main.gd` `home_poppity`, `PopcornMachines.home_spot`, `home_fun`: with a striped tub
  of popcorn and a blue soda cup): every pop pays `HOME_PAY` coins (POPCORN PARTY!), `HOME_MAX` times a visit. Test:
  `tests/popcornmachine_check.gd`.
* Workshop page 76 (608 pieces): BIG POPPER (`poppity_far`), HOT POPPER (`poppity_dmg`), POPPER PURSE (`poppity_coins`), QUICK POPPER (`poppity_cool`), EXTRA BUTTER (`poppity_stun`), EXTRA POP (`poppity_echo`), KETTLE PURSE (`kettle_coins`), KETTLE BANK (`kettle_more`).
* Test: `tests/popcornpalace_check.gd`.

## World 99: TACO FIESTA (`taco`) and TACO KRAG

* Fiesta town (`taco`) on a sunny sandstone plaza with a red path and blue and white painted tile patches, sparkles in
  the air: **HOT SAUCE BOTTLES** on round red and yellow tile mats with a green edge (`Level._spicy_spot`, `spicy_spots`),
  **giant tacos** lying on their round side with meat, lettuce, tomato and cheese poking out (`_giant_taco`), **potted cacti,
  giant chili peppers and avocado halves** (`_cactus_pot`) and **fiesta flag arches** with bright paper flags that you can walk
  under (`_fiesta_arch`).
* **HOT SAUCE BOTTLES** (`scripts/hotsauce.gd`, class `HotSauces`, `main.gd` `hotsauces` / `hotsauces_now()`): touch one
  (`step`, within `R`): SIZZLE-WHOOSH! The bottle (it has a happy face) hops and twirls and a big ring of spicy steam spreads
  out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets SPICY for `STUN` s (`stuck_t`,
  `spiced`: little steam puffs out of its ears and a chili pepper over its head), and pays `PAY` coin. It never hurts you.
  Then it gets ready again for `COOL` s.
* **TACO KRAG** (chili orange shell, a giant crunchy taco on his head with lettuce, tomato and cheese poking out) is TOO
  CRUNCHY to hurt. His fiesta plaza has 4 hot sauce bottles (`_make_hotsauces`, `BOSS_RING`); a whoosh that reaches him
  (`spicy_hit`): SIZZLE-WHOOSH! He's all spicy for `SPICY_STUN` s, and hits count double meanwhile.
* **The HOT SAUCE BOTTLE at home** (`main.gd` `home_spicy`, `HotSauces.home_spot`, `home_fun`: with a bowl of chips and salsa
  and a little avocado): every whoosh pays `HOME_PAY` coins (HOT HOT HOT!), `HOME_MAX` times a visit. Test: `tests/hotsauce_check.gd`.
* Workshop page 75 (600 pieces): BIG SAUCE (`spicy_far`), EXTRA HOT (`spicy_dmg`), SAUCE PURSE (`spicy_coins`), QUICK SAUCE (`spicy_cool`), LONG SPICY (`spicy_stun`), DOUBLE WHOOSH (`spicy_echo`), SALSA PURSE (`salsa_coins`), SALSA BANK (`salsa_more`).
* Test: `tests/taco_check.gd`.

## World 98: LIGHTHOUSE COVE (`lighthouse`) and FOGHORN KRAG

* Lighthouse cove (`lighthouse`) on warm golden sand with wooden boardwalk paths and a warm orange sunset sky, sparkles
  on the air: little **LIGHTHOUSES** on round red and white target mats with a yellow middle (`Level._lumo_spot`, `lumo_spots`),
  **big striped lighthouses** with a glowing lantern top on grey rocks (`_striped_lighthouse`), **fishing boats** pulled up on the
  sand with a mast and a white sail (`_fishing_boat`) and **dock crates** on bits of wooden dock with a lantern post (`_dock_crates`).
* **LIGHTHOUSES** (`scripts/lamphouse.gd`, class `Lighthouses`, `main.gd` `lighthouses` / `lighthouses_now()`): touch one (`step`,
  within `R`): WHOOOM! Its two lamp beams sweep round and round and a big ring of bright light spreads out to `RING`
  (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets DAZZLED for `STUN` s (`stuck_t`, `glinty`:
  little spinning stars and a shine over its head), and pays `PAY` coin. It never hurts you. Then it gets ready again
  for `COOL` s.
* **FOGHORN KRAG** (sea blue shell, a red and white striped lighthouse with a glowing lamp and a red roof for a tall hat)
  is TOO FOGGY to hurt. His rocky cove has 4 lighthouses (`_make_lighthouses`, `BOSS_RING`); a beam that reaches him
  (`lumo_hit`): WHOOOM! He's all dazzled for `LUMO_STUN` s, and hits count double meanwhile.
* **The LIGHTHOUSE at home** (`main.gd` `home_lumo`, `Lighthouses.home_spot`, `home_fun`: with a coil of rope and a striped
  float): every flash pays `HOME_PAY` coins (BRIGHT LIGHT!), `HOME_MAX` times a visit. Tests: `tests/lighthouse_check.gd`, `tests/lamphouse_check.gd`.
* Workshop page 74 (592 pieces): BIG LAMP (`lumo_far`), BRIGHT BEAM (`lumo_dmg`), LAMP PURSE (`lumo_coins`), QUICK LAMP (`lumo_cool`), LONG GLINT (`lumo_stun`), DOUBLE WHOOOM (`lumo_echo`), TIDE PURSE (`foghorn_coins`), TIDE BANK (`foghorn_more`).
* Test: `tests/lighthouse_check.gd`.

## World 97: POTTY PARK (`potty`) and PLUNGER KRAG

* Potty town (`potty`) on a shiny blue and white tiled floor with a blue path and sparkly tile patches, sparkles in
  the air: **GIANT PLUNGERS** on round blue and white tile mats with a red edge (`Level._ploop_spot`, `ploop_spots`),
  **giant shiny toilets** with blue water and a silver button (`_giant_toilet`), **toilet paper towers and yellow soap bars**
  (`_paper_tower`) and tall **toothbrush trees** with striped toothpaste on top (`_toothbrush_tree`).
* **GIANT PLUNGERS** (`scripts/bigplunger.gd`, class `BigPlungers`, `main.gd` `bigplungers` / `bigplungers_now()`): touch one
  (`step`, within `R`): PLOOP! The plunger (it has a happy face) hops and twists and a big ring of air puffs spreads out to
  `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets PLUNGED for `STUN` s (`stuck_t`,
  `plunged`: a little red plunger stuck on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again
  for `COOL` s.
* **PLUNGER KRAG** (light blue shell, a giant red plunger stuck on his head like a hat) is TOO SQUEAKY CLEAN to
  hurt. His potty park has 4 giant plungers (`_make_bigplungers`, `BOSS_RING`); a ploop that reaches him (`ploop_hit`):
  PLOOP! He's all plunged for `PLOOP_STUN` s, and hits count double meanwhile.
* **The GIANT PLUNGER at home** (`main.gd` `home_ploop`, `BigPlungers.home_spot`, `home_fun`: with toilet paper rolls and a
  pink soap bar): every ploop pays `HOME_PAY` coins (SPARKLY CLEAN!), `HOME_MAX` times a visit. Test: `tests/bigplunger_check.gd`.
* Workshop page 73 (584 pieces): BIG PLUNGER (`ploop_far`), HARD PLOOP (`ploop_dmg`), PLUNGER PURSE (`ploop_coins`), QUICK PLUNGER (`ploop_cool`), STICKY PLUNGER (`ploop_stun`), DOUBLE PLOOP (`ploop_echo`), FLUSH PURSE (`flush_coins`), FLUSH BANK (`flush_more`).
* Test: `tests/potty_check.gd`.

## World 96: NOODLE TOWN (`noodle`) and NOODLE KRAG

* Noodle town (`noodle`) on green picnic grass with a golden noodle road and red and white checked picnic cloths, sparkles
  in the air: **SPAGHETTI POTS** on round red and white checked picnic cloths with a cheesy yellow edge (`Level._noodly_spot`,
  `noodly_spots`), **giant forks** stuck in the ground (`_giant_fork`), **cheese and tomato picnics** (a holey cheese wheel and a big
  tomato on a picnic cloth, `_cheese_picnic`) and **spaghetti bowls** as big as a house, with sauce and meatballs (`_spaghetti_bowl`).
* **SPAGHETTI POTS** (`scripts/spaghettipot.gd`, class `SpaghettiPots`, `main.gd` `spaghettipots` / `spaghettipots_now()`): touch one
  (`step`, within `R`): SLURP-SPLOOSH! The spaghetti heap on top hops and twirls and a big ring of flying noodles spreads out to
  `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets NOODLED for `STUN` s (`stuck_t`, `noodled`: a
  little pile of spaghetti on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s.
* **NOODLE KRAG** (tomato red shell, a plate heaped with spaghetti, sauce and a meatball on his head, noodles hanging down like
  hair) is TOO TANGLY to hurt. His pasta palace has 4 spaghetti pots (`_make_spaghettipots`, `BOSS_RING`); a slurp that reaches
  him (`noodly_hit`): SLURP-SPLOOSH! He's all noodled for `NOODLY_STUN` s, and hits count double meanwhile.
* **The SPAGHETTI POT at home** (`main.gd` `home_noodly`, `SpaghettiPots.home_spot`, `home_fun`: with a wedge of cheese and a
  tomato): every slurp pays `HOME_PAY` coins (YUMMY NOODLES!), `HOME_MAX` times a visit. Test: `tests/spaghettipot_check.gd`.
* Workshop page 72 (576 pieces): BIG POT (`noodly_far`), HOT BOIL (`noodly_dmg`), PASTA PURSE (`noodly_coins`), QUICK BOIL (`noodly_cool`), LONG NOODLE (`noodly_stun`), DOUBLE SLURP (`noodly_echo`), MEATBALL PURSE (`linguine_coins`), MEATBALL BANK (`linguine_more`).
* Test: `tests/noodle_check.gd`.

## World 95: BURGER DINER (`diner`) and BURGER KRAG

* Diner town (`diner`) on a shiny white diner floor with a red path and black and white checker patches, sparkles in
  the air: **BURGER GRILLS** on round black and white checker mats with a red edge (`Level._sizzle_spot`, `sizzle_spots`),
  **giant burgers** on checker patches (`_giant_burger`), **striped fries boxes** (`_fries_box`) and **diner signs** held up by a
  ketchup bottle and a mustard bottle that you can walk under (`_diner_sign`).
* **BURGER GRILLS** (`scripts/grill.gd`, class `Grills`, `main.gd` `grills` / `grills_now()`): touch one (`step`,
  within `R`): SIZZLE-SIZZLE! The three little burgers on its grate hop and twirl and a big ring of yummy smoke spreads
  out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets SAUCY for `STUN` s (`stuck_t`,
  `saucy`: a ketchup and mustard splat on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again
  for `COOL` s.
* **BURGER KRAG** (teal shell, a giant burger on his head: sesame bun, patty, cheese and lettuce) is TOO GREASY to
  hurt. His diner has 4 burger grills (`_make_grills`, `BOSS_RING`); a sizzle that reaches him (`sizzle_hit`):
  SIZZLE-SIZZLE! He's all saucy for `SIZZLE_STUN` s, and hits count double meanwhile.
* **The BURGER GRILL at home** (`main.gd` `home_sizzle`, `Grills.home_spot`, `home_fun`: with a box of fries and a pink
  milkshake): every sizzle pays `HOME_PAY` coins (YUMMY BURGERS!), `HOME_MAX` times a visit. Test: `tests/grill_check.gd`.
* Workshop page 71 (568 pieces): BIG GRILL (`sizzle_far`), HOT GRILL (`sizzle_dmg`), GRILL PURSE (`sizzle_coins`), QUICK GRILL (`sizzle_cool`), LONG SAUCE (`sizzle_stun`), DOUBLE SIZZLE (`sizzle_echo`), KETCHUP PURSE (`ketchup_coins`), KETCHUP BANK (`ketchup_more`).
* Test: `tests/diner_check.gd`.

## World 94: TIKI ISLAND (`tiki`) and TIKI KRAG

* Tiki island (`tiki`) on sunny island sand with a plank path, palm trees and little sand hills, and sparkles in the air:
  **COCONUT PALMS** on round sandy pads with a red and yellow flower garland edge (`Level._coconut_spot`,
  `coconut_spots`), **straw huts** with a door and a straw roof (`_straw_hut`), **tiki poles** (`_tiki_pole`) and
  **flower arches** you can walk under (`_flower_arch`).
* **COCONUT PALMS** (`scripts/coconutpalm.gd`, class `CoconutPalms`, `main.gd` `coconutpalms` / `coconutpalms_now()`): touch
  one (`step`, within `R`): BONK-BONK! The leafy palm top shakes and a big ring of rolling coconuts spreads out to `RING`
  (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets BONKED for `STUN` s (`stuck_t`, `nutbonked`: a
  little coconut bump on its head with stars going round), and pays `PAY` coin. It never hurts you. Then it grows new
  coconuts for `COOL` s.
* **TIKI KRAG** (teal shell, a big smiling carved wooden tiki mask headdress with green leaves on top and a pink flower;
  his own eyes stay free) is TOO HARD-HEADED to hurt. His tiki beach has 4 coconut palms (`_make_coconutpalms`,
  `BOSS_RING`); a shake that reaches him (`coconut_hit`): BONK-BONK! He's bonked for `COCONUT_STUN` s, and hits count double meanwhile.
* **The COCONUT PALM at home** (`main.gd` `home_coconut`, `CoconutPalms.home_spot`, `home_fun`: with a basket of coconuts
  and a little smiling tiki stump): every shake pays `HOME_PAY` coins (ALOHA COINS!), `HOME_MAX` times a visit. Test:
  `tests/coconutpalm_check.gd`.
* Workshop page 70 (560 pieces): BIG PALM (`coconut_far`), STRONG PALM (`coconut_dmg`), PALM PURSE (`coconut_coins`), QUICK PALM (`coconut_cool`), LONG BONK (`coconut_stun`), DOUBLE BONK (`coconut_echo`), LUAU PURSE (`luau_coins`), LUAU BANK (`luau_more`).
* Test: `tests/tiki_check.gd`.

## World 93: SNEEZY GARDEN (`pollenpark`) and BLOSSOM KRAG

* Flower garden (`pollenpark`) on a soft green lawn with a stone path, round bushes and yellow pollen sparkles in the air:
  **SNEEZE FLOWERS** on round daisy pads (white petals round a yellow middle) (`Level._achoo_spot`, `achoo_spots`),
  **giant daisies** (`_big_daisy`), **hedges** (`_garden_hedge`) and **giant ladybugs** you can hop on (`_giant_ladybug`).
* **SNEEZE FLOWERS** (`scripts/sneezeflower.gd`, class `SneezeFlowers`, `main.gd` `sneezeflowers` / `sneezeflowers_now()`):
  touch one (`step`, within `R`): AH-AH-ACHOO! The flower head tips back and sneezes, and a big ring of yellow pollen
  spreads out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets SNEEZY for `STUN` s
  (`stuck_t`, `sneezy`: a little yellow pollen cloud over its head), and pays `PAY` coin. It never hurts you. Then it
  gets ready again for `COOL` s.
* **BLOSSOM KRAG** (pink shell, green skin, a giant sunflower of yellow and orange petals round his face, and two leaves
  at his neck) is TOO PETAL-PROOF to hurt. His flower garden has 4 sneeze flowers (`_make_sneezeflowers`, `BOSS_RING`);
  a sneeze that reaches him (`achoo_hit`): AH-AH-ACHOO! He's all sneezy for `ACHOO_STUN` s, and hits count double meanwhile.
* **The SNEEZE FLOWER at home** (`main.gd` `home_achoo`, `SneezeFlowers.home_spot`, `home_fun`: with a blue watering can
  and a box of tissues): every sneeze pays `HOME_PAY` coins (BLESS YOU!), `HOME_MAX` times a visit. Test:
  `tests/sneezeflower_check.gd`.
* Workshop page 69 (552 pieces): BIG BLOOM (`achoo_far`), STRONG SNEEZE (`achoo_dmg`), POLLEN PURSE (`achoo_coins`), QUICK BLOOM (`achoo_cool`), LONG SNIFFLE (`achoo_stun`), DOUBLE ACHOO (`achoo_echo`), PETAL PURSE (`petal_coins`), PETAL BANK (`petal_more`).
* Test: `tests/pollenpark_check.gd`.

## World 92: SNOWBALL FORT (`snowfort`) and SNOWBALL KRAG

* Snowy playground (`snowfort`) on fresh snow with icy slide paths, pine trees and snowflakes falling from a bright
  winter sky: **SNOWBALL CANNONS** on round wooden decks with a red and blue striped edge (`Level._splat_spot`,
  `splat_spots`), **snow fort walls** with bumps on top and a red flag (`_snow_wall`), **snowball sleds** (`_snowball_sled`)
  and **ice slides** with snowy steps up and an ice slope down (`_ice_slide`).
* **SNOWBALL CANNONS** (`scripts/snowcannon.gd`, class `SnowCannons`, `main.gd` `snowcannons` / `snowcannons_now()`):
  touch one (`step`, within `R`): SPLAT-SPLAT! The wooden cannon on its little cart swings round and a big ring of
  snowballs flies out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets SNOWY for `STUN`
  s (`stuck_t`, `snowcapped`: a little pile of snow on its head, shivering), and pays `PAY` coin. It never hurts you.
  Then it gets ready again for `COOL` s.
* **SNOWBALL KRAG** (icy blue shell, a big knitted red bobble hat with white stripes, a ribbed white cuff, earflaps
  with tassels and a giant fluffy pompom) is TOO TOASTY to hurt. His snow fort has 4 snowball cannons
  (`_make_snowcannons`, `BOSS_RING`); snowballs that reach him (`splat_hit`): SPLAT-SPLAT! He's all snowy for
  `SPLAT_STUN` s, and hits count double meanwhile.
* **The SNOWBALL CANNON at home** (`main.gd` `home_splat`, `SnowCannons.home_spot`, `home_fun`: with a little red sled
  and a pile of snowballs): every shot pays `HOME_PAY` coins (SNOW DAY!), `HOME_MAX` times a visit. Test:
  `tests/snowcannon_check.gd`.
* Workshop page 68 (544 pieces): BIG CANNON (`splat_far`), HARD PACK (`splat_dmg`), CANNON PURSE (`splat_coins`), QUICK CANNON (`splat_cool`), LONG SHIVER (`splat_stun`), DOUBLE SPLAT (`splat_echo`), FLURRY PURSE (`flurry_coins`), FLURRY BANK (`flurry_more`).
* Test: `tests/snowfort_check.gd`.

## World 91: MINI GOLF (`minigolf`) and GOLFER KRAG

* Mini golf course (`minigolf`) on a sunny green lawn with red brick paths, under a bright blue sky with sparkles:
  **GIANT GOLF BALLS** on round green tee boxes with a red and white chequered edge (`Level._fore_spot`, `fore_spots`),
  **little flag holes** on striped putting turf (`_flag_hole`), **sand traps** with a big white block for a golf ball in them
  (`_sand_trap`) and **castle holes** with an archway, battlements and a red banner (`_castle_hole`).
* **GIANT GOLF BALLS** (`scripts/golftee.gd`, class `GolfTees`, `main.gd` `golftees` / `golftees_now()`): touch one
  (`step`, within `R`): FORE! The giant golf ball spins and bounces on its red tee and a big ring of golf balls zips out
  to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets PUTTED for `STUN` s (`stuck_t`,
  `putted`: a little golf ball on a pink bump on its head), and pays `PAY` coin. It never hurts you. Then it gets ready
  again for `COOL` s.
* **GOLFER KRAG** (white shell, a puffy blue and white chequered golf cap with a short brim, a red pompom and a tiny
  yellow golf flag) is TOO FANCY to hurt. His mini golf course has 4 giant golf balls (`_make_golftees`, `BOSS_RING`);
  golf balls that reach him (`fore_hit`): FORE! He's putted for `FORE_STUN` s, and hits count double meanwhile.
* **The GIANT GOLF BALL at home** (`main.gd` `home_fore`, `GolfTees.home_spot`, `home_fun`: with a red golf bag full of
  clubs and a little practice hole with a flag): every tap pays `HOME_PAY` coins (HOLE IN ONE!), `HOME_MAX` times a
  visit. Test: `tests/golftee_check.gd`.
* Workshop page 67 (536 pieces): BIG TEE (`fore_far`), HARD SWING (`fore_dmg`), TEE PURSE (`fore_coins`), QUICK TEE (`fore_cool`), LONG PUTT (`fore_stun`), DOUBLE FORE (`fore_echo`), HOLE PURSE (`putt_coins`), HOLE BANK (`putt_more`).
* Test: `tests/minigolf_check.gd`.

## World 90: RAINY DAY TOWN (`rainyday`) and STORM KRAG

* Rainy town (`rainyday`) on a wet green lawn with grey streets, rain falling from a grey-blue sky: **RAIN CLOUDS**
  over round blue puddles with a yellow and red edge (`Level._drizzle_spot`, `drizzle_spots`), **giant rain boots**
  (`_rain_boots`), **rubber duck puddles** (`_duck_puddle`) and **little block rainbows** with cloud puffs at their
  feet (`_block_rainbow`).
* **RAIN CLOUDS** (`scripts/raincloud.gd`, class `RainClouds`, `main.gd` `rainclouds` / `rainclouds_now()`): touch one
  (`step`, within `R`): PITTER-PATTER SPLASH! The fluffy cloud (it has a happy face) wiggles and a big ring of rain
  spreads out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets DRENCHED for `STUN` s
  (`stuck_t`, `drenched`: a tiny rain cloud rains over its head), and pays `PAY` coin. It never hurts you. Then it gets
  ready again for `COOL` s.
* **STORM KRAG** (blue shell, a big red and white striped umbrella on his head with a wavy edge, a yellow knob and
  raindrops dripping off) is TOO DRY to hurt. His rainy street has 4 rain clouds (`_make_rainclouds`, `BOSS_RING`);
  rain that reaches him (`drizzle_hit`): PITTER-PATTER SPLASH! He's all drenched for `DRIZZLE_STUN` s, and hits count
  double meanwhile.
* **The RAIN CLOUD at home** (`main.gd` `home_drizzle`, `RainClouds.home_spot`, `home_fun`: with a pair of yellow rain
  boots and a rubber duck): every poke pays `HOME_PAY` coins (SPLISHY SPLASHY!), `HOME_MAX` times a visit. Test:
  `tests/raincloud_check.gd`.
* Workshop page 66 (528 pieces): BIG CLOUD (`drizzle_far`), HEAVY RAIN (`drizzle_dmg`), RAIN PURSE (`drizzle_coins`), QUICK CLOUD (`drizzle_cool`), LONG DRENCH (`drizzle_stun`), DOUBLE DRIZZLE (`drizzle_echo`), PUDDLE PURSE (`puddle_coins`), PUDDLE BANK (`puddle_more`).
* Test: `tests/rainyday_check.gd`.

## World 89: LAUNDRY LAND (`laundry`) and SOCK KRAG

* Laundry room (`laundry`) on a big blue and white tile floor with a yellow path, soap foam piles round the edge and
  soap bubbles drifting about: **WASHING MACHINES** on round blue bath mats with a yellow and white edge
  (`Level._wash_spot`, `wash_spots`), **laundry baskets** (`_laundry_basket`), **towel stacks** (`_towel_stack`) and
  **clotheslines** with giant clothes you can walk under (`_clothesline`).
* **WASHING MACHINES** (`scripts/washer.gd`, class `Washers`, `main.gd` `washers` / `washers_now()`): touch one (`step`,
  within `R`): SPLOOSH-SPIN! The drum in its round window spins and a big ring of soap suds spreads out to `RING`
  (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets SUDSY for `STUN` s (`stuck_t`, `sudsy`: a
  little pile of soap bubbles on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s.
* **SOCK KRAG** (turquoise shell, a giant floppy white sock with purple stripes on his head, a yellow heel and toe, and
  green stink lines) is TOO STINKY to hurt. His laundry room has 4 washing machines (`_make_washers`, `BOSS_RING`); a
  spin that reaches him (`wash_hit`): SPLOOSH-SPIN! He's all sudsy for `WASH_STUN` s, and hits count double meanwhile.
* **The WASHING MACHINE at home** (`main.gd` `home_wash`, `Washers.home_spot`, `home_fun`: with a wicker laundry basket
  and a box of soap powder): every spin pays `HOME_PAY` coins (SPARKLY CLEAN!), `HOME_MAX` times a visit. Test:
  `tests/washer_check.gd`.
* Workshop page 65 (520 pieces): BIG WASHER (`wash_far`), STRONG WASHER (`wash_dmg`), WASHER PURSE (`wash_coins`), QUICK WASHER (`wash_cool`), LONG SUDS (`wash_stun`), DOUBLE SPIN (`wash_echo`), SUDS PURSE (`suds_coins`), SUDS BANK (`suds_more`).
* Test: `tests/laundry_check.gd`.

## World 88: PIPE LAND (`pipeland`) and CHOMPER KRAG

* Pipe land (`pipeland`, after BLUE BOMB FACTORY) on green rolling hills with a brick path, packed with pipes:
  **WARP PIPES** on round brick pads with a yellow and white edge (`Level._warp_spot`, `warp_spots`), **giant pipes**
  (`_big_pipe`: mostly green, a few red and blue), **floating blocks** (`_block_row`: bricks and ? blocks to bonk) and
  **spotted mushrooms** (`_spotted_shroom`).
* **WARP PIPES** (`scripts/warppipe.gd`, class `WarpPipes`, `main.gd` `warppipes` / `warppipes_now()`):
  touch one (`step`, within `R`): BLOOP-WHOOSH! A swirl of warp sparkles whirls up out of it and a ring of green warp
  sparkles spreads out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets WARPED for
  `STUN` s (`stuck_t`, `swirled`: a little green swirl over its head), and pays `PAY` coin. It never hurts you. Then it
  gets ready again for `COOL` s.
* **CHOMPER KRAG** (green shell, a big red spotted biting plant head for a hat, with leaves and a toothy grin) is
  TOO CHOMPY to hurt. His pipe garden has 4 warp pipes (`_make_warppipes`, `BOSS_RING`); a bloop that reaches him
  (`warp_hit`): BLOOP-WHOOSH! He's all warped for `WARP_STUN` s, and hits count double meanwhile.
* **The WARP PIPE at home** (`main.gd` `home_warp`, `WarpPipes.home_spot`, `home_fun`: with a little red spotted
  mushroom and a stack of gold coins): every bloop pays `HOME_PAY` coins (BLOOP BLOOP!), `HOME_MAX` times a visit.
  Test: `tests/warppipe_check.gd`.
* Workshop page 64 (512 pieces): BIG PIPE (`warp_far`), STRONG PIPE (`warp_dmg`), SWIRL PURSE (`warp_coins`), QUICK PIPE (`warp_cool`), LONG WARP (`warp_stun`), DOUBLE BLOOP (`warp_echo`), PLUMBER PURSE (`plumb_coins`), PLUMBER BANK (`plumb_more`).
* Test: `tests/pipeland_check.gd`.

## World 87: BLUE BOMB FACTORY (`bombfactory`) and MEGA BOMB KRAG

* Blue bomb factory (`bombfactory`, after SCHOOL YARD) on a big blue factory floor with a yellow hazard path, full of
  BLUE BOMBS: **BLUE BOMB BARRELS** on round steel blast pads with a yellow and black edge (`Level._kaboom_spot`,
  `kaboom_spots`), **bomb crates** (`_bomb_crate`), **blue bomb piles** (`_bomb_pile`) and **conveyor belts**
  (`_conveyor_belt`).
* **BLUE BOMB BARRELS** (`scripts/bombbarrel.gd`, class `BombBarrels`, `main.gd` `bombbarrels` / `bombbarrels_now()`):
  touch one (`step`, within `R`): KA-BOOM! A blue bomb pops out and a big blue blast spreads out to `RING` (`SPEED`
  blocks a second): every bad guy it reaches takes `DMG` and gets SOOTY for `STUN` s (`stuck_t`, `sooty`: a little
  black soot cloud over its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s.
* **MEGA BOMB KRAG** (navy shell, a giant blue bomb helmet with a lit fuse) is TOO BOMB-PROOF to hurt. His blue bomb
  factory has 4 barrels (`_make_bombbarrels`, `BOSS_RING`); a blow-up that reaches him (`kaboom_hit`): KA-BOOM! He's
  all sooty for `KABOOM_STUN` s, and hits count double meanwhile.
* **The BLUE BOMB BARREL at home** (`main.gd` `home_kaboom`, `BombBarrels.home_spot`, `home_fun`: with a little pile
  of blue bombs and a red crate): every blow-up pays `HOME_PAY` coins (BOOM BOOM!), `HOME_MAX` times a visit. Test:
  `tests/bombbarrel_check.gd`.
* Workshop page 63 (504 pieces): BIG BARREL (`kaboom_far`), STRONG BARREL (`kaboom_dmg`), BARREL PURSE (`kaboom_coins`), QUICK BARREL (`kaboom_cool`), LONG SOOT (`kaboom_stun`), DOUBLE KA-BOOM (`kaboom_echo`), FUSE PURSE (`fuse_coins`), FUSE BANK (`fuse_more`).
* Test: `tests/bombfactory_check.gd`.

## World 86: SCHOOL YARD (`school`) and TEACHER KRAG

* School yard (`school`, after SUPER MARKET) on a sunny green school yard with a grey path: **SCHOOL BELLS** on
  round red hopscotch mats with a yellow and white edge (`Level._school_spot`, `school_spots`), **school desks**
  (`_school_desk`), **book piles** (`_book_pile`) and **chalkboards** (`_chalkboard`).
* **SCHOOL BELLS** (`scripts/schoolbell.gd`, class `SchoolBells`, `main.gd` `schoolbells` / `schoolbells_now()`): touch
  one (`step`, within `R`): RING RING! The bell swings and a puff of chalk dust spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and gets CHALKED for `STUN` s (`stuck_t`, `chalked`: a puff of chalk
  dust over its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **TEACHER KRAG** (red shell, a giant yellow pencil lying on his head) is TOO CLEVER to hurt. His school yard has 4
  school bells (`_make_schoolbells`, `BOSS_RING`); a ring that reaches him (`school_hit`): RING RING! He's all chalked
  for `SCHOOLBELL_STUN` s, and hits count double meanwhile.
* **The SCHOOL BELL at home** (`main.gd` `home_school`, `SchoolBells.home_spot`, `home_fun`: with a little stack of
  books and a red apple): every ring pays `HOME_PAY` coins (RECESS TIME!), `HOME_MAX` times a visit. Test:
  `tests/schoolbell_check.gd`.
* Workshop page 62 (496 pieces): BIG BELL (`school_far`), HARD BELL (`school_dmg`), LUNCH PURSE (`school_coins`), FAST BELL (`school_cool`), LONG CHALK (`school_stun`), DOUBLE RING (`school_echo`), RECESS PURSE (`recess_coins`), RECESS BANK (`recess_more`).
* Test: `tests/school_check.gd`.

## World 85: SUPER MARKET (`market`) and SHOPPER KRAG

* Super market (`market`, after BREAKFAST TOWN) on a big tiled shop floor with a white aisle: **CASH REGISTERS** on
  round blue counter mats with a red and yellow edge (`Level._cash_spot`, `cash_spots`), **fruit crates**
  (`_fruit_crate`), **can stacks** (`_can_stack`) and **shopping carts** (`_shopping_cart`).
* **CASH REGISTERS** (`scripts/cashreg.gd`, class `CashRegs`, `main.gd` `cashregs` / `cashregs_now()`): touch one
  (`step`, within `R`): CHA-CHING! A gold coin jumps out and a ring of price tags flies out to `RING` (`SPEED` blocks
  a second): every bad guy it reaches takes `DMG` and gets PRICE TAGGED for `STUN` s (`stuck_t`, `tagged`: a little
  price tag on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **SHOPPER KRAG** (blue shell, a red shopping basket on his head) is TOO BUSY SHOPPING to hurt. His super market has
  4 cash registers (`_make_cashregs`, `BOSS_RING`); a ching that reaches him (`cash_hit`): CHA-CHING! He's all price
  tagged for `CASHREG_STUN` s, and hits count double meanwhile.
* **The CASH REGISTER at home** (`main.gd` `home_till`, `CashRegs.home_spot`, `home_fun`: with a little shopping basket
  full of fruit): every ching pays `HOME_PAY` coins (KER-CHING!), `HOME_MAX` times a visit. Test:
  `tests/cashreg_check.gd`.
* Workshop page 61 (488 pieces): BIG REGISTER (`cash_far`), STRONG REGISTER (`cash_dmg`), TILL PURSE (`cash_coins`), QUICK REGISTER (`cash_cool`), STICKY TAGS (`cash_stun`), DOUBLE CHING (`cash_echo`), SHOP PURSE (`shop_coins`), SHOP BANK (`shop_more`).
* Test: `tests/market_check.gd`.

## World 84: BREAKFAST TOWN (`breakfast`) and WAFFLE KRAG

* Breakfast town (`breakfast`, after FROGGY POND) on a big wooden kitchen table with a white napkin path: **TOASTERS**
  on round yellow plates with a red and white checked edge (`Level._toast_spot`, `toast_spots`), **pancake stacks**
  (`_pancake_stack`), **juice glasses** (`_juice_glass`) and red **cereal boxes** (`_cereal_box`).
* **TOASTERS** (`scripts/toaster.gd`, class `Toasters`, `main.gd` `toasters` / `toasters_now()`): touch one (`step`,
  within `R`): POP-UP! Two slices of toast jump out and a splash of warm butter spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and gets BUTTERED for `STUN` s (`stuck_t`, `buttered`: a pat of butter
  on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **WAFFLE KRAG** (golden shell, a stack of 3 waffles on his head with a pat of butter) is TOO CRISPY to hurt. His
  breakfast town has 4 toasters (`_make_toasters`, `BOSS_RING`); a pop that reaches him (`toast_hit`): POP-UP! He's
  all buttered for `TOASTER_STUN` s, and hits count double meanwhile.
* **The TOASTER at home** (`main.gd` `home_toast`, `Toasters.home_spot`, `home_fun`: with a plate of toast and a little
  jar of jam): every pop pays `HOME_PAY` coins (CRUNCH CRUNCH!), `HOME_MAX` times a visit. Test:
  `tests/toaster_check.gd`.
* Workshop page 60 (480 pieces): BIG TOASTER (`toast_far`), STRONG TOASTER (`toast_dmg`), TOAST PURSE (`toast_coins`), QUICK TOASTER (`toast_cool`), LONG BUTTER (`toast_stun`), DOUBLE TOAST (`toast_echo`), BRUNCH PURSE (`brunch_coins`), BRUNCH BANK (`brunch_more`).
* Test: `tests/breakfast_check.gd`.

## World 83: FROGGY POND (`frogpond`) and FROG KRAG

* Froggy pond (`frogpond`, after GUMBALL LAND) on a soggy green pond meadow with a plank boardwalk: **BIG FROGS** on
  round green lily pads with a yellow flower edge (`Level._frog_spot`, `frog_spots`), **cattails** (`_cattail`),
  **frog rocks** (`_frog_rock`) and **mossy logs** (`_mossy_log`).
* **BIG FROGS** (`scripts/bigfrog.gd`, class `BigFrogs`, `main.gd` `bigfrogs` / `bigfrogs_now()`): touch one (`step`,
  within `R`): RIBBIT! Its throat bubble puffs up and a splash of pond water spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and gets SOGGY for `STUN` s (`stuck_t`, `soggy`: a little lily pad on
  its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **FROG KRAG** (green shell, a green frog hat with big round eyes on top) is TOO SLIPPERY to hurt. His froggy pond
  has 4 big frogs (`_make_bigfrogs`, `BOSS_RING`); a ribbit that reaches him (`frog_hit`): RIBBIT! He's all soggy for
  `BIGFROG_STUN` s, and hits count double meanwhile.
* **The BIG FROG at home** (`main.gd` `home_frog`, `BigFrogs.home_spot`, `home_fun`: with a little pond, a lily pad
  and a cattail): every ribbit pays `HOME_PAY` coins (CROAK CROAK!), `HOME_MAX` times a visit. Test:
  `tests/bigfrog_check.gd`.
* Workshop page 59 (472 pieces): BIG FROG (`frog_far`), STRONG FROG (`frog_dmg`), FROG PURSE (`frog_coins`), QUICK FROG (`frog_cool`), LONG SOAK (`frog_stun`), DOUBLE CROAK (`frog_echo`), CROAK PURSE (`croak_coins`), CROAK BANK (`croak_more`).
* Test: `tests/frogpond_check.gd`.

## World 82: GUMBALL LAND (`gumland`) and GUMBALL KRAG

* Gumball land (`gumland`, after SKY AIRPORT) on a pink frosting field with a yellow path and sparkles in the air:
  **GUMBALL MACHINES** on round blue mats with a red and white candy edge (`Level._gum_spot`, `gum_spots`), **giant
  gumballs** (`_giant_gumball`), **gumdrop piles** (`_gumdrop_pile`) and **candy jars** (`_candy_jar`).
* **GUMBALL MACHINES** (`scripts/gumball.gd`, class `Gumballs`, `main.gd` `gumballs` / `gumballs_now()`): touch one
  (`step`, within `R`): POP! A big pink gum bubble puffs up and a wave of sticky gum spreads out to `RING` (`SPEED`
  blocks a second): every bad guy it reaches takes `DMG` and gets GUMMED for `STUN` s (`stuck_t`, `gummed`: a pink
  gum bubble on its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **GUMBALL KRAG** (pink shell, a pink cap with a big gum bubble on top and gumball spots) is TOO STRETCHY to hurt.
  His gumball land has 4 gumball machines (`_make_gumballs`, `BOSS_RING`); a pop that reaches him (`gum_hit`): POP!
  He's all gummed up for `GUM_STUN` s, and hits count double meanwhile.
* **The GUMBALL MACHINE at home** (`main.gd` `home_gum`, `Gumballs.home_spot`, `home_fun`: with a little jar of
  gumdrops and a pile of gumballs): every pop pays `HOME_PAY` coins (CHEW CHEW!), `HOME_MAX` times a visit. Test:
  `tests/gumball_check.gd`.
* Workshop page 58 (464 pieces): BIG GUM (`gum_far`), STRONG GUM (`gum_dmg`), GUM PURSE (`gum_coins`), QUICK GUM (`gum_cool`), LONG GUM (`gum_stun`), DOUBLE BUBBLE (`gum_echo`), CHEW PURSE (`chew_coins`), CHEW BANK (`chew_more`).
* Test: `tests/gumland_check.gd`.

## World 81: SKY AIRPORT (`airport`) and PILOT KRAG

* Sky airport (`airport`, after KITTY TOWN) on a windy green airfield with a grey runway: **PROPELLERS** on round
  steel landing pads with a yellow and black edge (`Level._propel_spot`, `propel_spots`), **wind socks**
  (`_wind_sock`), **suitcase piles** (`_suitcase_pile`) and little **control towers** (`_control_tower`).
* **PROPELLERS** (`scripts/propeller.gd`, class `Propellers`, `main.gd` `propellers` / `propellers_now()`): touch one
  (`step`, within `R`): WHIRR! The propeller zooms up spinning and a gust of wind spreads out to `RING` (`SPEED`
  blocks a second): every bad guy it reaches takes `DMG` and gets WINDSWEPT for `STUN` s (`stuck_t`, `windswept`: a
  little propeller spins over its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL`
  s (red light).
* **PILOT KRAG** (blue shell, a brown leather pilot cap with big yellow goggles and a white scarf) is TOO
  HIGH-FLYING to hurt. His sky airport has 4 propellers (`_make_propellers`, `BOSS_RING`); a whirl that reaches him
  (`propel_hit`): WHIRR! He's all windswept for `PROPEL_STUN` s, and hits count double meanwhile.
* **The PROPELLER at home** (`main.gd` `home_prop`, `Propellers.home_spot`, `home_fun`: a propeller with a little
  toy plane and a wind sock): every whirl pays `HOME_PAY` coins (ZOOM ZOOM!), `HOME_MAX` times a visit. Test:
  `tests/propeller_check.gd`.
* Workshop page 57 (456 pieces): BIG PROPELLER (`propel_far`), STRONG PROPELLER (`propel_dmg`), PROP PURSE (`propel_coins`), QUICK PROPELLER (`propel_cool`), LONG GUST (`propel_stun`), DOUBLE WHIRL (`propel_echo`), JET PURSE (`jet_coins`), JET BANK (`jet_more`).
* Test: `tests/airport_check.gd`.

## World 80: KITTY TOWN (`kittytown`) and KITTY KRAG

* Kitty town (`kittytown`, after NIGHT FOREST) on a sunny lawn with a red path and sparkles in the air: **YARN
  BALLS** on round blue cushions with a red and white edge (`Level._yarn_spot`, `yarn_spots`), **scratching posts**
  (`_scratch_post`), **fish bowls** (`_fish_bowl`) and red **cat beds** (`_cat_bed`).
* **YARN BALLS** (`scripts/yarnball.gd`, class `YarnBalls`, `main.gd` `yarns` / `yarns_now()`): touch one (`step`,
  within `R`): MEOW! A ring of yarn hops up and a wave of yarn spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and gets KNOTTED for `STUN` s (`stuck_t`, `knotted`: little yarn loops round its
  head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **KITTY KRAG** (pink shell, a pink headband with pointy cat ears and a little bell) is TOO PURRFECT to hurt. His
  kitty town has 4 yarn balls (`_make_yarns`, `BOSS_RING`); a tangle that reaches him (`yarn_hit`): MEOW! He's all
  knotted for `YARN_STUN` s, and hits count double meanwhile.
* **The YARN BALL at home** (`main.gd` `home_yarn`, `YarnBalls.home_spot`, `home_fun`: a yarn ball with a little fish
  bowl and a toy mouse): every tangle pays `HOME_PAY` coins (PURR PURR!), `HOME_MAX` times a visit. Test:
  `tests/yarnball_check.gd`.
* Workshop page 56 (448 pieces): BIG YARN (`yarn_far`), STRONG YARN (`yarn_dmg`), YARN PURSE (`yarn_coins`), QUICK YARN (`yarn_cool`), LONG KNOT (`yarn_stun`), DOUBLE YARN (`yarn_echo`), PURR PURSE (`purr_coins`), PURR BANK (`purr_more`).
* Test: `tests/kittytown_check.gd`.

## World 79: NIGHT FOREST (`nightforest`) and OWL KRAG

* A night forest (`nightforest`, after RAINBOW HILLS) on a dark forest floor with a plank path and stardust in
  the air: **FIREFLY JARS** on round blue pads with a black edge and little glowing lanterns (`Level._ffly_spot`,
  `ffly_spots`), **glow mushrooms** (`_glow_shroom`), **owl stumps** (`_owl_stump`) and **moon stones** with a
  lantern on top (`_moon_stone`).
* **FIREFLY JARS** (`scripts/fireflyjar.gd`, class `FireflyJars`, `main.gd` `fflies` / `fflies_now()`): touch one
  (`step`, within `R`): GLOW! The fireflies swirl up and a wave of firefly light spreads out to `RING` (`SPEED` blocks
  a second): every bad guy it reaches takes `DMG` and gets SNOOZED for `STUN` s (`stuck_t`, `snoozed`: little glowing
  fireflies round its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red
  light).
* **OWL KRAG** (dark blue shell, a feathery owl hood with ear tufts and big yellow owl eyes) is TOO SHADOWY to hurt.
  His night forest has 4 firefly jars (`_make_fflies`, `BOSS_RING`); a flicker that reaches him (`ffly_hit`): GLOW!
  He's all lit up and sleepy for `FFLY_STUN` s, and hits count double meanwhile.
* **The FIREFLY JAR at home** (`main.gd` `home_ffly`, `FireflyJars.home_spot`, `home_fun`: a firefly jar with a little
  owl and a moon lamp): every flicker pays `HOME_PAY` coins (NIGHT NIGHT!), `HOME_MAX` times a visit. Test:
  `tests/fireflyjar_check.gd`.
* Workshop page 55 (440 pieces): BIG JAR (`ffly_far`), STRONG JAR (`ffly_dmg`), FIREFLY PURSE (`ffly_coins`), QUICK JAR (`ffly_cool`), LONG SNOOZE (`ffly_stun`), DOUBLE GLOW (`ffly_echo`), DUSK PURSE (`dusk_coins`), DUSK BANK (`dusk_more`).
* Test: `tests/nightforest_check.gd`.

## World 78: RAINBOW HILLS (`rainbowhills`) and RAINBOW KRAG

* Rainbow hills (`rainbowhills`, after CHOCOLATE FACTORY) on green grass with a white path and sparkles in the
  air: **RAINBOW PRISMS** on round white pads with a rainbow edge (`Level._prism_spot`, `prism_spots`), **rainbow
  flowers** (`_rainbow_flower`), **pots of gold** (`_pot_gold`) and **color arches** to walk under (`_color_arch`).
* **RAINBOW PRISMS** (`scripts/prism.gd`, class `Prisms`, `main.gd` `prisms` / `prisms_now()`): touch one (`step`,
  within `R`): GLEAM! A ring of rainbow lights floats up and a wave of rainbow light spreads out to `RING` (`SPEED`
  blocks a second): every bad guy it reaches takes `DMG` and gets RAINBOWED for `STUN` s (`stuck_t`, `rainbowed`:
  little rainbow dots round its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL`
  s (red light).
* **RAINBOW KRAG** (purple shell, a rainbow striped propeller cap) is TOO COLORFUL to hurt. His rainbow hills have 4
  rainbow prisms (`_make_prisms`, `BOSS_RING`); a gleam that reaches him (`prism_hit`): GLEAM! He's all rainbowed
  for `PRISM_STUN` s, and hits count double meanwhile.
* **The RAINBOW PRISM at home** (`main.gd` `home_prism`, `Prisms.home_spot`, `home_fun`: a rainbow prism with a pot of
  gold and a little cloud): every gleam pays `HOME_PAY` coins (SO PRETTY!), `HOME_MAX` times a visit. Test:
  `tests/prism_check.gd`.
* Workshop page 54 (432 pieces): BIG PRISM (`prism_far`), STRONG PRISM (`prism_dmg`), PRISM PURSE (`prism_coins`), QUICK PRISM (`prism_cool`), LONG RAINBOW (`prism_stun`), DOUBLE PRISM (`prism_echo`), HUE PURSE (`hue_coins`), HUE BANK (`hue_more`).
* Test: `tests/rainbowhills_check.gd`.

## World 77: CHOCOLATE FACTORY (`chocofactory`) and CHOCO KRAG

* A chocolate factory (`chocofactory`, after PIXEL PARK) on a chocolate floor with a candy cane path and sparkles
  in the air: **CHOCOLATE FOUNTAINS** on round pink pads with a red and white candy edge (`Level._choc_spot`,
  `choc_spots`), **chocolate bars** in red wrappers (`_choco_bar`), **candy cane poles** (`_candy_pole`) and iron
  **cocoa vats** (`_cocoa_vat`).
* **CHOCOLATE FOUNTAINS** (`scripts/chocofountain.gd`, class `ChocoFountains`, `main.gd` `chocs` / `chocs_now()`): touch
  one (`step`, within `R`): SPLOSH! A ring of chocolate splashes up and a wave of chocolate spreads out to `RING`
  (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets FUDGED for `STUN` s (`stuck_t`, `fudged`:
  little chocolate drops round its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL`
  s (red light).
* **CHOCO KRAG** (brown shell, a tall chocolate top hat with a pink band) is TOO SUGARY to hurt. His chocolate factory
  has 4 chocolate fountains (`_make_chocs`, `BOSS_RING`); a splosh that reaches him (`choc_hit`): SPLOSH! He's all
  fudgy for `CHOC_STUN` s, and hits count double meanwhile.
* **The CHOCOLATE FOUNTAIN at home** (`main.gd` `home_choc`, `ChocoFountains.home_spot`, `home_fun`: a chocolate
  fountain with strawberries and a marshmallow): every splosh pays `HOME_PAY` coins (YUMMY!), `HOME_MAX` times a
  visit. Test: `tests/chocofountain_check.gd`.
* Workshop page 53 (424 pieces): BIG CHOC (`choc_far`), STRONG CHOC (`choc_dmg`), CHOC PURSE (`choc_coins`), QUICK CHOC (`choc_cool`), LONG FUDGE (`choc_stun`), DOUBLE CHOC (`choc_echo`), CHOCO PURSE (`choco_coins`), CHOCO BANK (`choco_more`).
* Test: `tests/chocofactory_check.gd`.

## World 76: PIXEL PARK (`pixelpark`) and PIXEL KRAG

* A pixel park (`pixelpark`, after SPACE STATION) on a green lawn with a yellow path and sparkles in the air:
  **GAME BUTTONS** on round black pads with a red and blue checkered edge (`Level._btn_spot`, `btn_spots`), blocky
  **pixel trees** (`_pixel_tree`), shiny **power cubes** (`_power_cube`) and **joystick statues** (`_joystick`).
* **GAME BUTTONS** (`scripts/gamebutton.gd`, class `GameButtons`, `main.gd` `btns` / `btns_now()`): touch one (`step`,
  within `R`): BLIP! A ring of pixels pops up and a wave of pixels spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and gets PIXELED for `STUN` s (`stuck_t`, `pixeled`: little colored squares
  round its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **PIXEL KRAG** (red shell, a black gamer headset with red ear cups and a mic) is TOO GLITCHY to hurt. His pixel park
  has 4 game buttons (`_make_btns`, `BOSS_RING`); a blip that reaches him (`btn_hit`): BLIP! He's all scrambled for
  `BTN_STUN` s, and hits count double meanwhile.
* **The GAME BUTTON at home** (`main.gd` `home_btn`, `GameButtons.home_spot`, `home_fun`: a game button with a little
  joystick and a high score screen): every blip pays `HOME_PAY` coins (HIGH SCORE!), `HOME_MAX` times a visit. Test:
  `tests/gamebutton_check.gd`.
* Workshop page 52 (416 pieces): BIG BUTTON (`btn_far`), STRONG BUTTON (`btn_dmg`), BUTTON PURSE (`btn_coins`), QUICK BUTTON (`btn_cool`), LONG PIXEL (`btn_stun`), DOUBLE BLIP (`btn_echo`), PIXEL PURSE (`pixel_coins`), PIXEL BANK (`pixel_more`).
* Test: `tests/pixelpark_check.gd`.

## World 75: SPACE STATION (`spacestation`) and ASTRO KRAG

* A space station (`spacestation`, after SUBMARINE BAY) on moon dust with a steel path and stardust in the air:
  **TELEPORTER PADS** on round iron pads with a neon and black edge (`Level._tele_spot`, `tele_spots`), **control
  panels** with glowing screens (`_control_panel`), white **model rockets** (`_rocket_model`) and **star windows**
  (`_star_window`).
* **TELEPORTER PADS** (`scripts/telepad.gd`, class `TelePads`, `main.gd` `teles` / `teles_now()`): touch one (`step`,
  within `R`): WARP! A glowing ring spins up and a ring of light spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and gets WARPED for `STUN` s (`stuck_t`, `warped`: little purple sparkles round its
  head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **ASTRO KRAG** (purple shell, a glass space helmet with an antenna) is TOO COSMIC to hurt. His space station has 4
  teleporter pads (`_make_teles`, `BOSS_RING`); a warp that reaches him (`tele_hit`): WARP! He's all mixed up for
  `TELE_STUN` s, and hits count double meanwhile.
* **The TELEPORTER PAD at home** (`main.gd` `home_tele`, `TelePads.home_spot`, `home_fun`: a teleporter pad with a model
  rocket and a star chart): every warp pays `HOME_PAY` coins (BEAM ME UP!), `HOME_MAX` times a visit. Test:
  `tests/telepad_check.gd`.
* Workshop page 51 (408 pieces): BIG TELE (`tele_far`), STRONG TELE (`tele_dmg`), TELE PURSE (`tele_coins`), QUICK TELE (`tele_cool`), LONG BEAM (`tele_stun`), DOUBLE TELE (`tele_echo`), DECK PURSE (`deck_coins`), DECK BANK (`deck_more`).
* Test: `tests/spacestation_check.gd`.

## World 74: SUBMARINE BAY (`subbay`) and SUB KRAG

* A sandy bay (`subbay`, after THEME PARK) with palm trees and a plank boardwalk: **SONAR BUOYS** on round pool tile
  pads with a blue and white edge (`Level._sonar_spot`, `sonar_spots`), **dock crates** (`_dock_crate`), big **red
  buoys** with a light on top (`_red_buoy`) and mossy **sea rocks** (`_sea_rock`).
* **SONAR BUOYS** (`scripts/sonar.gd`, class `SonarBuoys`, `main.gd` `sonars` / `sonars_now()`): touch one (`step`,
  within `R`): PING! The dish turns and a ring of sound spreads out to `RING` (`SPEED` blocks a second): every bad guy
  it reaches takes `DMG` and gets PINGED for `STUN` s (`stuck_t`, `pinged`: little blue rings over its head), and pays
  `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **SUB KRAG** (blue shell, a brass diving helmet with a glass bubble) is TOO SALTY to hurt. His submarine bay has 4
  sonar buoys (`_make_sonars`, `BOSS_RING`); a ping that reaches him (`sonar_hit`): PING! His helmet rings for
  `SONAR_STUN` s, and hits count double meanwhile.
* **The SONAR BUOY at home** (`main.gd` `home_sonar`, `SonarBuoys.home_spot`, `home_fun`: a sonar buoy with a toy
  periscope and a life ring): every ping pays `HOME_PAY` coins (FOUND TREASURE!), `HOME_MAX` times a visit. Test:
  `tests/sonar_check.gd`.
* Workshop page 50 (400 pieces): BIG SONAR (`sonar_far`), LOUD SONAR (`sonar_dmg`), SONAR PURSE (`sonar_coins`), QUICK
  SONAR (`sonar_cool`), LONG PING (`sonar_stun`), DOUBLE SONAR (`sonar_echo`: one more ping), BAY PURSE (`bay_coins`)
  and BAY BANK (`bay_more`).
* Test: `tests/subbay_check.gd`.

## World 73: THEME PARK (`themepark`) and COASTER KRAG

* A theme park (`themepark`, after MAGIC SHOW) on grass with a stone path: **SPINNING TEACUPS** on round blue pads with
  a red and white edge (`Level._cup_spot`, `cup_spots`), striped **ticket booths** (`_ticket_booth`), **balloon posts**
  (`_balloon_pole`) and **prize stands** with a star in the middle (`_prize_stand`).
* **SPINNING TEACUPS** (`scripts/teacup.gd`, class `TeaCups`, `main.gd` `cups` / `cups_now()`): touch one (`step`,
  within `R`): WHEEE! The teacup spins and a ring of wind spreads out to `RING` (`SPEED` blocks a second): every bad guy
  it reaches takes `DMG` and gets WHIRLED for `STUN` s (`stuck_t`, `whirled`: little stars spinning round its head), and
  pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **COASTER KRAG** (pink shell, a red and yellow ride helmet with goggles) is TOO TWIRLY to hurt. His theme park has 4
  spinning teacups (`_make_cups`, `BOSS_RING`); a spin that reaches him (`cup_hit`): WHEEE! He's too dizzy to stand for
  `CUP_STUN` s, and hits count double meanwhile.
* **The SPINNING TEACUP at home** (`main.gd` `home_cup`, `TeaCups.home_spot`, `home_fun`: a teacup ride with a cotton
  candy and a ticket): every spin pays `HOME_PAY` coins (FUN RIDE!), `HOME_MAX` times a visit. Test: `tests/teacup_check.gd`.
* Workshop page 49 (392 pieces): BIG CUP (`cup_far`), FAST CUP (`cup_dmg`), CUP PURSE (`cup_coins`), QUICK CUP
  (`cup_cool`), LONG WHIRL (`cup_stun`), DOUBLE CUP (`cup_echo`: one more spin), FAIR PURSE (`fair_coins`) and FAIR BANK
  (`fair_more`).
* Test: `tests/themepark_check.gd`.

## World 72: MAGIC SHOW (`magicshow`) and MAGICIAN KRAG

* A magic show garden (`magicshow`, after STORYBOOK LIBRARY) on grass with a plank path and sparkles in the air:
  **MAGIC HATS** on round felt pads with a purple and black edge (`Level._hat_spot`, `hat_spots`), striped **magic boxes**
  with a star on top (`_magic_box`), giant **playing cards** (`_card_stand`) and little red **stage curtains** (`_curtain_wall`).
* **MAGIC HATS** (`scripts/magichat.gd`, class `MagicHats`, `main.gd` `hats` / `hats_now()`): touch one (`step`, within
  `R`): TA-DA! A bunny jumps out of the hat and a ring of sparkles spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and gets BUNNY EARS for `STUN` s (`stuck_t`, `bunnied`), and pays `PAY` coin. It never
  hurts you. Then it gets ready again for `COOL` s (red light).
* **MAGICIAN KRAG** (purple shell, a tall black top hat with a red band and a wand) is TOO TRICKSY to hurt. His magic show
  has 4 magic hats (`_make_hats`, `BOSS_RING`); a trick that reaches him (`hat_hit`): TA-DA! He wobbles in bunny ears for
  `HAT_STUN` s, and hits count double meanwhile.
* **The MAGIC HAT at home** (`main.gd` `home_hat`, `MagicHats.home_spot`, `home_fun`: a magic hat with a wand and a deck
  of cards): every trick pays `HOME_PAY` coins (AMAZING!), `HOME_MAX` times a visit. Test: `tests/magichat_check.gd`.
* Workshop page 48 (384 pieces): BIG HAT (`hat_far`), TALL HAT (`hat_dmg`), HAT PURSE (`hat_coins`), SWIFT HAT
  (`hat_cool`), LONG POOF (`hat_stun`), TWIN HAT (`hat_echo`: one more trick), SHOW PURSE (`show_coins`) and SHOW BANK
  (`show_more`).
* Test: `tests/magicshow_check.gd`.

## World 71: STORYBOOK LIBRARY (`library`) and BOOKWORM KRAG

* A library garden (`library`, after NORTH POLE) on grass with a stone path: **POP-UP BOOKS** on round plank pads with
  a blue and yellow edge (`Level._book_spot`, `book_spots`), **book stacks** (`_book_stack`), **bookshelves**
  (`_book_shelf`) and **globes** on stands (`_globe_stand`).
* **POP-UP BOOKS** (`scripts/storybook.gd`, class `StoryBooks`, `main.gd` `books` / `books_now()`): touch one (`step`,
  within `R`): POP! A paper monster pops up and a ring of flying pages spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is SURPRISED for `STUN` s (`stuck_t`, `surprised`: little pages fluttering
  over its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **BOOKWORM KRAG** (blue shell, round glasses and a square graduation cap with a gold tassel) is TOO CLEVER to hurt.
  His library has 4 pop-up books (`_make_books`, `BOSS_RING`); a pop that reaches him (`book_hit`): POP! He shakes with
  fright for `BOOK_STUN` s, and hits count double meanwhile.
* **The POP-UP BOOK at home** (`main.gd` `home_book`, `StoryBooks.home_spot`, `home_fun`: a pop-up book by a little
  pile of storybooks): every pop pays `HOME_PAY` coins (THE END!), `HOME_MAX` times a visit. Test:
  `tests/storybook_check.gd`.
* Workshop page 47 (376 pieces): BIG BOOK (`book_far`), SCARY BOOK (`book_dmg`), BOOK PURSE (`book_coins`), QUICK BOOK
  (`book_cool`), LONG STORY (`book_stun`), DOUBLE BOOK (`book_echo`: pops once more), SHELF PURSE (`shelf_coins`) and
  SHELF BANK (`shelf_more`).
* Test: `tests/library_check.gd`.

## World 70: NORTH POLE (`northpole`) and ELF KRAG

* A snowy toy village (`northpole`, after CAMPSITE, falling snow) with snowy pine trees and a plank path: **JINGLE BELLS**
  on round green pads with a red and white edge (`Level._bell_spot`, `bell_spots`), **presents** (`_present_box`),
  **candy cane posts** (`_candy_post`) and little **Christmas trees** with a gold star (`_xmas_tree`).
* **JINGLE BELLS** (`scripts/jinglebell.gd`, class `JingleBells`, `main.gd` `bells` / `bells_now()`): touch one (`step`,
  within `R`): JINGLE! The bell swings and a ring of jingling spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and is JINGLED for `STUN` s (`stuck_t`, `jingled`: little gold bells circling over its
  head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **ELF KRAG** (green shell and a tall pointy elf hat with a white pompom) is TOO JOLLY to hurt. His toy workshop has 4
  jingle bells (`_make_bells`, `BOSS_RING`); a ring that reaches him (`bell_hit`): JINGLE! He dances to the bells for
  `BELL_STUN` s, and hits count double meanwhile.
* **The JINGLE BELL at home** (`main.gd` `home_bell`, `JingleBells.home_spot`, `home_fun`: a jingle bell by a little
  pile of presents): every jingle pays `HOME_PAY` coins (MERRY CHRISTMAS!), `HOME_MAX` times a visit. Test:
  `tests/jinglebell_check.gd`.
* Workshop page 46 (368 pieces): BIG BELL (`bell_far`), LOUD BELL (`bell_dmg`), BELL PURSE (`bell_coins`), QUICK BELL
  (`bell_cool`), LONG JINGLE (`bell_stun`), DOUBLE BELL (`bell_echo`: jingles once more), ELF PURSE (`elf_coins`) and
  ELF BANK (`elf_more`).
* Test: `tests/northpole_check.gd`.

## World 69: CAMPSITE (`campsite`) and BEAR KRAG

* A woodland campsite (`campsite`, after GO-KART RACEWAY) on grass with a dirt path: **CAMP LANTERNS** on round plank
  pads with a yellow and log edge (`Level._camp_spot`, `camp_spots`), little **tents** (`_camp_tent`), **campfires**
  (`_campfire`) and **log seats** (`_log_seat`).
* **CAMP LANTERNS** (`scripts/camplight.gd`, class `CampLanterns`, `main.gd` `camps` / `camps_now()`): touch one (`step`,
  within `R`): FLASH! The lantern swings and a ring of bright light spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is STARSTRUCK for `STUN` s (`stuck_t`, `starstruck`: little stars circling
  over its head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **BEAR KRAG** (brown shell and a furry bear hood with round ears) is TOO GRUMPY to hurt. His campsite has 4 camp
  lanterns (`_make_camps`, `BOSS_RING`); a light that reaches him (`camp_hit`): FLASH! He rubs his eyes for
  `CAMP_STUN` s, and hits count double meanwhile.
* **The CAMP LANTERN at home** (`main.gd` `home_camp`, `CampLanterns.home_spot`, `home_fun`: a camp lantern by a little
  toy tent): every shine pays `HOME_PAY` coins (COSY CAMPFIRE!), `HOME_MAX` times a visit. Test:
  `tests/camplight_check.gd`.
* Workshop page 45 (360 pieces): BIG LANTERN (`camp_far`), BRIGHT LANTERN (`camp_dmg`), LANTERN PURSE (`camp_coins`),
  QUICK LANTERN (`camp_cool`), LONG SHINE (`camp_stun`), DOUBLE LANTERN (`camp_echo`: shines once more), TENT PURSE
  (`tent_coins`) and TENT BANK (`tent_more`).
* Test: `tests/campsite_check.gd`.

## World 68: GO-KART RACEWAY (`raceway`) and SPEEDY KRAG

* A race park (`raceway`, after POLICE STATION) on grass with a road: **CHECKERED FLAGS** on round road pads with a
  black and white edge (`Level._zoom_spot`, `zoom_spots`), parked **go-karts** (`_race_kart`), **tyre walls**
  (`_tyre_wall`) and **finish posts** (`_finish_post`).
* **CHECKERED FLAGS** (`scripts/raceflag.gd`, class `RaceFlags`, `main.gd` `zooms` / `zooms_now()`): touch one (`step`,
  within `R`): VROOM! The flag waves and a ring of racing wind spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and SPINS OUT for `STUN` s (`stuck_t`, `spunout`: little tyres spinning over its
  head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **SPEEDY KRAG** (red shell and a red racing helmet with a dark visor) is TOO SPEEDY to hurt. His race track has 4
  checkered flags (`_make_zooms`, `BOSS_RING`); a wave that reaches him (`zoom_hit`): VROOM! He spins out for
  `ZOOM_STUN` s, and hits count double meanwhile.
* **The CHECKERED FLAG at home** (`main.gd` `home_zoom`, `RaceFlags.home_spot`, `home_fun`: a checkered flag by a little
  toy go-kart): every wave pays `HOME_PAY` coins (YOU WIN THE RACE!), `HOME_MAX` times a visit. Test:
  `tests/raceflag_check.gd`.
* Workshop page 44 (352 pieces): BIG FLAG (`zoom_far`), FAST FLAG (`zoom_dmg`), FLAG PURSE (`zoom_coins`), QUICK FLAG
  (`zoom_cool`), LONG SKID (`zoom_stun`), DOUBLE FLAG (`zoom_echo`: waves once more), TRACK PURSE (`track_coins`) and
  TRACK BANK (`track_more`).
* Test: `tests/raceway_check.gd`.

## World 67: POLICE STATION (`police`) and ROBBER KRAG

* A little town (`police`, after PUPPY PARK) on grass with a road: **POLICE SIRENS** on round stone pads with a blue
  and black edge (`Level._cop_spot`, `cop_spots`), parked **police cars** (`_police_car`), **traffic cones**
  (`_traffic_cone`) and **street lights** (`_street_light`).
* **POLICE SIRENS** (`scripts/siren.gd`, class `PoliceSirens`, `main.gd` `cops` / `cops_now()`): touch one (`step`,
  within `R`): WEE-OO! The light spins and a ring of flashing light spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is HALTED for `STUN` s (`stuck_t`, `halted`: a little STOP sign over its
  head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **ROBBER KRAG** (grey shell, a striped beanie and a robber's eye mask) is TOO TRICKY to hurt. His police yard has 4
  police sirens (`_make_cops`, `BOSS_RING`); a wail that reaches him (`cop_hit`): WEE-OO! He shakes with his hands up
  for `COP_STUN` s, and hits count double meanwhile.
* **The POLICE SIREN at home** (`main.gd` `home_cop`, `PoliceSirens.home_spot`, `home_fun`: a police siren by a little
  toy police car): every wail pays `HOME_PAY` coins (GOOD JOB, OFFICER!), `HOME_MAX` times a visit. Test:
  `tests/siren_check.gd`.
* Workshop page 43 (344 pieces): BIG SIREN (`cop_far`), LOUD SIREN (`cop_dmg`), SIREN PURSE (`cop_coins`), QUICK SIREN
  (`cop_cool`), LONG HALT (`cop_stun`), DOUBLE SIREN (`cop_echo`: wails once more), POLICE PURSE (`police_coins`) and
  POLICE BANK (`police_more`).
* Test: `tests/police_check.gd`.

## World 66: PUPPY PARK (`puppy`) and PUPPY KRAG

* A dog park (`puppy`, after UNICORN MEADOW) on grass with a sandy path: **SQUEAKY BONES** on round sandy pads with a
  blue and white edge (`Level._pup_spot`, `pup_spots`), dog **kennels** (`_kennel`), **tennis ball piles**
  (`_ball_pile`) and giant **bone posts** (`_bone_post`).
* **SQUEAKY BONES** (`scripts/squeaky.gd`, class `SqueakyBones`, `main.gd` `pups` / `pups_now()`): touch one (`step`,
  within `R`): SQUEAK! The bone squishes and a ring of squeak spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and is LICKED for `STUN` s (`stuck_t`, `licked`: little pink hearts float round its
  head), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **PUPPY KRAG** (a fluffy brown puppy suit with floppy ears) is TOO FLUFFY to hurt. His dog park has 4 squeaky bones
  (`_make_pups`, `BOSS_RING`); a squeak that reaches him (`pup_hit`): SQUEAK! He chases his tail for `PUP_STUN` s, and
  hits count double meanwhile.
* **The SQUEAKY BONE at home** (`main.gd` `home_pup`, `SqueakyBones.home_spot`, `home_fun`: a squeaky bone by a little
  toy dog house): every squeak pays `HOME_PAY` coins (GOOD BOY!), `HOME_MAX` times a visit. Test: `tests/squeaky_check.gd`.
* Workshop page 42 (336 pieces): BIG BONE (`pup_far`), LOUD SQUEAK (`pup_dmg`), SQUEAK PURSE (`pup_coins`), QUICK
  SQUEAK (`pup_cool`), LONG LICK (`pup_stun`), DOUBLE SQUEAK (`pup_echo`: squeaks once more), DOGGY PURSE
  (`dog_coins`) and DOGGY BANK (`dog_more`).
* Test: `tests/puppy_check.gd`.

## World 65: UNICORN MEADOW (`unicorn`) and UNICORN KRAG

* A magic meadow (`unicorn`, after BAKERY) on grass with a yellow road: **MAGIC HORNS** on round cloud pads with a
  rainbow edge (`Level._glim_spot`, `glim_spots`), **rainbow arches** you can walk under (`_rainbow_arch`), fluffy
  **cloud puffs** (`_cloud_puff`) and gold **star posts** (`_star_post`).
* **MAGIC HORNS** (`scripts/magichorn.gd`, class `MagicHorns`, `main.gd` `glims` / `glims_now()`): touch one (`step`,
  within `R`): SHIMMER! The horn spins and a ring of rainbow sparkles spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is GLITTERED for `STUN` s (`stuck_t`, `glittered`: rainbow sparkles spin
  over its head), and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **UNICORN KRAG** (lavender shell, a golden horn and a rainbow mane) is TOO SPARKLY to hurt. His rainbow field has 4
  magic horns (`_make_glims`, `BOSS_RING`); sparkles that reach him (`glim_hit`): SHIMMER! He's dizzy for `GLIM_STUN`
  s, and hits count double meanwhile.
* **The MAGIC HORN at home** (`main.gd` `home_glim`, `MagicHorns.home_spot`, `home_fun`: a magic horn by a little toy
  unicorn): every shimmer pays `HOME_PAY` coins (MAGIC!), `HOME_MAX` times a visit. Test: `tests/magichorn_check.gd`.
* Workshop page 41 (328 pieces): BIG HORN (`glim_far`), BRIGHT HORN (`glim_dmg`), HORN PURSE (`glim_coins`), QUICK HORN
  (`glim_cool`), LONG GLITTER (`glim_stun`), DOUBLE HORN (`glim_echo`: shimmers once more), UNICORN PURSE
  (`uni_coins`) and UNICORN BANK (`uni_more`).
* Test: `tests/unicorn_check.gd`.

## World 64: BAKERY (`bakery`) and BAKER KRAG

* A bakery garden (`bakery`, after TREEHOUSE FOREST) on grass with a stone path: **FLOUR PUFFERS** on round frosting
  pads with a red and white checked edge (`Level._flour_spot`, `flour_spots`), giant **cakes** with a candy cane candle
  (`_cake_stack`), **bread loaves** (`_bread_loaf`) and **cookie jars** (`_cookie_jar`).
* **FLOUR PUFFERS** (`scripts/flourpuff.gd`, class `FlourPuffers`, `main.gd` `flours` / `flours_now()`): touch one
  (`step`, within `R`): POOF! The sack squashes and a ring of flour puffs out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is FLOURED for `STUN` s (`stuck_t`, `floured`: a white cloud round it),
  and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **BAKER KRAG** (crusty shell, a tall white chef's hat) is TOO CRUSTY to hurt. His kitchen has 4 flour puffers
  (`_make_flours`, `BOSS_RING`); flour that reaches him (`flour_hit`): AH-CHOO! He sneezes for `FLOUR_STUN` s, and
  hits count double meanwhile.
* **The FLOUR PUFFER at home** (`main.gd` `home_flour`, `FlourPuffers.home_spot`, `home_fun`: a flour puffer by a giant
  toy cupcake): every puff pays `HOME_PAY` coins (YUMMY!), `HOME_MAX` times a visit. Test: `tests/flourpuff_check.gd`.
* Workshop page 40 (320 pieces): BIG SACK (`flour_far`), STRONG PUFF (`flour_dmg`), PUFF PURSE (`flour_coins`), QUICK
  PUFF (`flour_cool`), LONG FLOUR (`flour_stun`), DOUBLE PUFF (`flour_echo`: puffs once more), BAKE PURSE (`bake_coins`)
  and BAKE BANK (`bake_more`).
* Test: `tests/bakery_check.gd`.

## World 63: TREEHOUSE FOREST (`treehouse`) and SQUIRREL KRAG

* A leafy forest (`treehouse`, after CONSTRUCTION SITE) on grass with a plank path: **ACORN POPPERS** on round plank
  pads with a green and yellow edge (`Level._nut_spot`, `nut_spots`), little **trees** (`_tree_fort`), **leaf piles**
  (`_leaf_pile`) and **log piles** (`_log_pile`).
* **ACORN POPPERS** (`scripts/acornpop.gd`, class `AcornPoppers`, `main.gd` `nuts` / `nuts_now()`): touch one (`step`,
  within `R`): POP-POP! The big acorn wiggles and a ring of falling acorns spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and is CONKED for `STUN` s (`stuck_t`, `conked`: little acorns spin
  over its head), and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **SQUIRREL KRAG** (brown shell, squirrel ears and an acorn cap) is TOO BUSHY to hurt. His treetop has 4 acorn
  poppers (`_make_nuts`, `BOSS_RING`); acorns that reach him (`nut_hit`): POP-POP! He wobbles for `NUT_STUN` s, and
  hits count double meanwhile.
* **The ACORN POPPER at home** (`main.gd` `home_nut`, `AcornPoppers.home_spot`, `home_fun`: an acorn popper by a little
  toy treehouse): every pop pays `HOME_PAY` coins (NUTTY!), `HOME_MAX` times a visit. Test: `tests/acornpop_check.gd`.
* Workshop page 39 (312 pieces): BIG ACORN (`nut_far`), HARD ACORN (`nut_dmg`), ACORN PURSE (`nut_coins`), QUICK ACORN
  (`nut_cool`), LONG CONK (`nut_stun`), DOUBLE POP (`nut_echo`: pops once more), TREE PURSE (`tree_coins`) and
  TREE BANK (`tree_more`).
* Test: `tests/treehouse_check.gd`.

## World 62: CONSTRUCTION SITE (`construction`) and DIGGER KRAG

* A dusty building site (`construction`, after FIRE STATION) on dirt with a road: **JACKHAMMERS** on round stone pads
  with a yellow and black edge (`Level._jack_spot`, `jack_spots`), steel **girder stacks** (`_girder_stack`), **dirt
  piles** (`_dirt_pile`) and **cement mixers** (`_cement_mixer`).
* **JACKHAMMERS** (`scripts/jackhammer.gd`, class `Jackhammers`, `main.gd` `jacks` / `jacks_now()`): touch one (`step`,
  within `R`): RAT-A-TAT! The jackhammer rattles and a ring of rumble spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is SHAKEN for `STUN` s (`stuck_t`, `shaken`: brown dust puffs whirl round
  its feet), and pays `PAY` coin. It never hurts you. Then it cools down again for `COOL` s (red light).
* **DIGGER KRAG** (orange shell, a big yellow hard hat with a lamp) is TOO HARD-HATTED to hurt. His dig site has 4
  jackhammers (`_make_jacks`, `BOSS_RING`); a rumble that reaches him (`jack_hit`): RAT-A-TAT! He rattles all over for
  `JACK_STUN` s, and hits count double meanwhile.
* **The JACKHAMMER at home** (`main.gd` `home_jack`, `Jackhammers.home_spot`, `home_fun`: a jackhammer by a little toy
  digger): every rattle pays `HOME_PAY` coins (DIG IT!), `HOME_MAX` times a visit. Test: `tests/jackhammer_check.gd`.
* Workshop page 38 (304 pieces): BIG JACK (`jack_far`), HARD JACK (`jack_dmg`), JACK PURSE (`jack_coins`), QUICK JACK
  (`jack_cool`), LONG SHAKE (`jack_stun`), DOUBLE JACK (`jack_echo`: rattles once more), SITE PURSE (`site_coins`) and
  SITE BANK (`site_more`).
* Test: `tests/construction_check.gd`.

## World 61: FIRE STATION (`firestation`) and SMOKY KRAG

* A fire station yard (`firestation`, after MOVIE STUDIO) with a road: **FIRE HOSES** on round white pads with a red
  and yellow edge (`Level._hose_spot`, `hose_spots`), red **hydrants** with iron caps (`_hydrant_post`), gold **fire
  poles** (`_fire_pole`) and brick **training towers** with a window (`_training_tower`).
* **FIRE HOSES** (`scripts/firehose.gd`, class `FireHoses`, `main.gd` `hoses` / `hoses_now()`): touch one (`step`,
  within `R`): SPLOOSH! The nozzle shakes and a ring of water spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG` and is SOAKED for `STUN` s (`stuck_t`, `soaked`: a little grey rain cloud sits over
  its head), and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **SMOKY KRAG** (grey, in a puffy cloud of smoke) is TOO SMOKY to hurt. His fire yard has 4 hoses (`_make_hoses`,
  `BOSS_RING`); water that reaches him (`hose_hit`): SPLOOSH! He shakes the water off for `HOSE_STUN` s, and hits
  count double meanwhile.
* **The FIRE HOSE at home** (`main.gd` `home_hose`, `FireHoses.home_spot`, `home_fun`: a hydrant by a little toy fire
  truck): every sploosh pays `HOME_PAY` coins (HERO!), `HOME_MAX` times a visit. Test: `tests/firehose_check.gd`.
* Workshop page 37 (296 pieces): BIG HOSE (`hose_far`), POWER HOSE (`hose_dmg`), HOSE PURSE (`hose_coins`), QUICK HOSE
  (`hose_cool`), LONG SOAK (`hose_stun`), DOUBLE HOSE (`hose_echo`: splooshes once more), FIRE PURSE (`station_coins`)
  and FIRE BANK (`station_more`).
* Test: `tests/firestation_check.gd`.

## World 60: MOVIE STUDIO (`studio`) and MOVIE KRAG

* A movie studio lot (`studio`, after GOOEY GULCH) with a road: **FLASH CAMERAS** on round red pads with an edge of
  yellow and white lights (`Level._flash_spot`, `flash_spots`), giant **film reels** (`_film_reel`), **director's
  chairs** (`_director_chair`) and **red carpets** with gold posts (`_red_carpet`).
* **FLASH CAMERAS** (`scripts/flashcam.gd`, class `FlashCams`, `main.gd` `flashcams` / `flashcams_now()`): touch one
  (`step`, within `R`): SAY CHEESE! The camera nods and a ring of bright flash spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and is DAZZLED for `STUN` s (`stuck_t`, `dazzled`: white and pink
  sparkles twinkle round its head), and pays `PAY` coin. It never hurts you. Then it charges up again for `COOL` s (red light).
* **MOVIE KRAG** (red shell, gold hair, sunglasses and a beret) is TOO FAMOUS to hurt. His film set has 4 cameras
  (`_make_flash_cams`, `BOSS_RING`); a flash that reaches him (`flash_hit`): CHEESE! He totters about for `FLASH_STUN` s,
  and hits count double meanwhile.
* **The FLASH CAMERA at home** (`main.gd` `home_flash`, `FlashCams.home_spot`, `home_fun`: a camera by a little
  clapperboard): every snap pays `HOME_PAY` coins (MOVIE STAR!), `HOME_MAX` times a visit. Test: `tests/flashcam_check.gd`.
* Workshop page 36 (288 pieces): MEGA FLASH (`flash_far`), BRIGHT FLASH (`flash_dmg`), FLASH PURSE (`flash_coins`),
  SPEEDY FLASH (`flash_cool`), LONG DAZZLE (`flash_stun`), ENCORE FLASH (`flash_echo`: snaps once more), MOVIE PURSE
  (`studio_coins`) and MOVIE BANK (`studio_more`).
* Test: `tests/studio_check.gd`.

## World 59: GOOEY GULCH (`gooey`) and GOOP KRAG

* A soft green gulch (`gooey`, after MONSTER TRUCK RALLY) with a swampy path: **GOO CANNONS** on round green pads with a
  yellow and black edge (`Level._goo_spot`, `goo_spots`), green **slime barrels** (`_slime_barrel`), yellow **warning
  signs** (`_warning_sign`) and bright green **goo puddles** (`_goo_puddle`).
* **GOO CANNONS** (`scripts/goocannon.gd`, class `GooCannons`, `main.gd` `goos` / `goos_now()`): touch one (`step`,
  within `R`): BLORP! The cannon wobbles and a ring of sticky slime spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is SLIMED for `STUN` s (`stuck_t`, `slimed`: a see-through goo blob sits
  round it), and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **GOOP KRAG** (green, with a blob of goop on his head) is TOO GOOEY to hurt. His slime pit has 4 goo cannons
  (`_make_goo_cannons`, `BOSS_RING`); slime that reaches him (`goo_hit`): BLORP! He wriggles, stuck, for `GOO_STUN` s,
  and hits count double meanwhile.
* **The GOO CANNON at home** (`main.gd` `home_goo`, `GooCannons.home_spot`, `home_fun`: a cannon by a little bubbling
  slime tub): every blorp pays `HOME_PAY` coins (GOOEY!), `HOME_MAX` times a visit. Test: `tests/goocannon_check.gd`.
* Workshop page 35 (280 pieces): BIG BLORP (`goo_far`), GLOOPY BLORP (`goo_dmg`), BLORP PURSE (`goo_coins`), QUICK
  BLORP (`goo_cool`), LONG GOO (`goo_stun`), DOUBLE BLORP (`goo_echo`: blorps once more), GOOEY PURSE (`gulch_coins`)
  and GOOEY BANK (`gulch_more`).
* Test: `tests/gooey_check.gd`.

## World 58: MONSTER TRUCK RALLY (`trucks`) and TRUCK KRAG

* A bumpy muddy rally field (`trucks`, after SKATE PARK) with a mud path: **AIR HORNS** on round red pads with a
  checkered edge (`Level._horn_spot`, `horn_spots`), black **tyre stacks** (`_tire_stack`), black and white **finish
  flags** (`_finish_flag`) and squishy **mud pits** (`_mud_pit`).
* **AIR HORNS** (`scripts/airhorn.gd`, class `AirHorns`, `main.gd` `horns` / `horns_now()`): touch one (`step`, within
  `R`): HONK! The horn shakes and a ring of loud honk spreads out to `RING` (`SPEED` blocks a second): every bad guy it
  reaches takes `DMG` and is DAZED for `STUN` s (`stuck_t`, `dazed`: little stars spin round its head), and pays `PAY`
  coin. It never hurts you. Then it pumps up again for `COOL` s (red light).
* **TRUCK KRAG** (a blue shell, racing goggles and two giant tyres) is TOO REVVED UP to hurt. His rally ring has 4 horns
  (`_make_horns`, `BOSS_RING`); a honk that reaches him (`horn_hit`): HONK! He wobbles about seeing stars for
  `HONK_STUN` s, and hits count double meanwhile.
* **The AIR HORN at home** (`main.gd` `home_horn`, `AirHorns.home_spot`, `home_fun`: a horn by a little toy monster
  truck): every honk pays `HOME_PAY` coins (BIG AIR!), `HOME_MAX` times a visit. Test: `tests/airhorn_check.gd`.
* Workshop page 34 (272 pieces): BIG HONK (`horn_far`), LOUD HONK (`horn_dmg`), HONK PURSE (`horn_coins`), QUICK HONK
  (`horn_cool`), LONG STARS (`horn_stun`), DOUBLE HONK (`horn_echo`: honks once more), TRUCK PURSE (`rally_coins`) and
  TRUCK BANK (`rally_more`).
* Test: `tests/trucks_check.gd`.

## World 57: SKATE PARK (`skatepark`) and SKATER KRAG

* A sunny skate park (`skatepark`, after ROBOT LAB) with a road path: **BOOMBOXES** on round green and yellow pads
  (`Level._boombox_spot`, `boombox_spots`), little **half pipes** (`_half_pipe`), iron **grind rails** (`_grind_rail`)
  and striped **graffiti walls** (`_graffiti_wall`).
* **BOOMBOXES** (`scripts/boombox.gd`, class `Boomboxes`, `main.gd` `boomboxes` / `boomboxes_now()`): touch one
  (`step`, within `R`): JAM! The music note spins and a ring of loud music spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and has to DANCE for `STUN` s (`stuck_t`, `grooving`: music notes bob
  round it), and pays `PAY` coin. It never hurts you. Then it gets ready again for `COOL` s (red light).
* **SKATER KRAG** (a pink shell, a backwards cap and a big skateboard) is TOO RAD to hurt. His skate bowl has 4
  boomboxes (`_make_boomboxes`, `BOSS_RING`); music that reaches him (`boombox_hit`): JAM! He dances about for
  `GROOVE_STUN` s, and hits count double meanwhile.
* **The BOOMBOX at home** (`main.gd` `home_boombox`, `Boomboxes.home_spot`, `home_fun`: a boombox by a skateboard): every
  jam pays `HOME_PAY` coins (SICK TRICK!), `HOME_MAX` times a visit. Test: `tests/boombox_check.gd`.
* Workshop page 33 (264 pieces): BIG BEAT (`boombox_far`), LOUD BEAT (`boombox_dmg`), BEAT PURSE (`boombox_coins`),
  FAST BEAT (`boombox_cool`), LONG GROOVE (`boombox_stun`), DOUBLE BEAT (`boombox_echo`: jams once more), SKATE PURSE
  (`park_coins`) and SKATE BANK (`park_more`).
* Test: `tests/skatepark_check.gd`.

## World 56: ROBOT LAB (`robolab`) and BOLT KRAG

* The yard of a big robot lab (`robolab`, after HERO CITY) with a steel path: **ZAP COILS** on round steel and copper
  pads (`Level._coil_spot`, `coil_spots`), blocky **robot statues** with lantern heads (`_lab_robot`), bent
  **copper pipes** (`_copper_pipe`) and **computers** with glowing screens (`_computer`).
* **ZAP COILS** (`scripts/zapcoil.gd`, class `ZapCoils`, `main.gd` `coils` / `coils_now()`): touch one (`step`, within
  `R`): ZAP! The ball spins and a ring of blue sparks spreads out to `RING` (`SPEED` blocks a second): every bad guy it
  reaches takes `DMG` and is JOLTED for `STUN` s (`stuck_t`, `jolted`: little lightning bolts buzz round it), and pays
  `PAY` coin. It never hurts you. Then it charges up again for `COOL` s (red light).
* **BOLT KRAG** (a steel shell and a robot helmet with an antenna) is TOO METAL to hurt. His lab has 4 coils
  (`_make_coils`, `BOSS_RING`); a zap that reaches him (`coil_hit`): ZAP! He buzzes about all fizzy for `ZAP_STUN` s,
  and hits count double meanwhile.
* **The ZAP COIL at home** (`main.gd` `home_coil`, `ZapCoils.home_spot`, `home_fun`: a coil by a little helper robot):
  every zap pays `HOME_PAY` coins (ROBO POWER!), `HOME_MAX` times a visit. Test: `tests/zapcoil_check.gd`.
* Workshop page 32 (256 pieces): BIG ZAP (`coil_far`), POWER ZAP (`coil_dmg`), BOLT PURSE (`coil_coins`), FAST COIL
  (`coil_cool`), LONG JOLT (`coil_stun`), TWIN ZAP (`coil_echo`: zaps once more), ROBO PURSE (`lab_coins`) and ROBO
  BANK (`lab_more`).
* Test: `tests/robolab_check.gd`.

## World 55: HERO CITY (`herocity`) and CAPE KRAG

* A sunny park in the middle of a big city (`herocity`, after DRAGON PEAKS) with a blue path: **HERO BEACONS** on
  round blue and yellow pads (`Level._beacon_spot`, `beacon_spots`), blue **phone booths** (`_phone_booth`), **lamp
  posts** (`_lamp_post`) and brick **flower planters** (`_planter`).
* **HERO BEACONS** (`scripts/herobeacon.gd`, class `HeroBeacons`, `main.gd` `beacons` / `beacons_now()`): touch one
  (`step`, within `R`): FLASH! The spotlight spins and a ring of hero light spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG` and is CAUGHT in a hero net for `STUN` s (`stuck_t`, `netted`), and
  pays `PAY` coin. It never hurts you. Then it charges up again for `COOL` s (red light).
* **CAPE KRAG** (a blue shell, a big red cape and a black mask) is TOO SUPER to hurt. His hideout has 4 beacons
  (`_make_beacons`, `BOSS_RING`); a flash that reaches him (`beacon_hit`): FLASH! He wobbles about tangled up for
  `NET_STUN` s, and hits count double meanwhile.
* **The HERO BEACON at home** (`main.gd` `home_beacon`, `HeroBeacons.home_spot`, `home_fun`: a beacon by a red cape on a
  stand): every flash pays `HOME_PAY` coins (HERO TIME!), `HOME_MAX` times a visit. Test: `tests/herobeacon_check.gd`.
* Workshop page 31 (248 pieces): BIG FLASH (`beacon_far`), SUPER FLASH (`beacon_dmg`), HERO PURSE (`beacon_coins`),
  QUICK FLASH (`beacon_cool`), STRONG NET (`beacon_stun`), DOUBLE FLASH (`beacon_echo`: flashes once more), CAPE PURSE
  (`signal_coins`) and CAPE BANK (`signal_more`).
* Test: `tests/herocity_check.gd`.

## World 54: DRAGON PEAKS (`dragon`) and DRAGON KRAG

* Green dragon valleys under a purple sunset (`dragon`, after PYRAMID SANDS) with a red path: **DRAGON EGGS** on round
  stone pads (`Level._egg_spot`, `egg_spots`), giant **bone arches** you can walk under (`_bone_arch`), **twig nests**
  with coloured eggs (`_twig_nest`) and tall **rock spires** (`_rock_spire`).
* **DRAGON EGGS** (`scripts/dragonegg.gd`, class `DragonEggs`, `main.gd` `eggs` / `eggs_now()`): touch one (`step`, within
  `R`): PUFF! The top of the shell pops off, the baby dragon inside puffs, and a ring of warm puff spreads out to
  `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG` and gets TOASTY for `STUN` s (`stuck_t`,
  `toasted`: little flames dance round it), and pays `PAY` coin. It never hurts you. Then it warms up again for
  `COOL` s (red light).
* **DRAGON KRAG** (a purple shell, bat wings and little gold horns) is TOO SCALY to hurt. His lair has 4 eggs
  (`_make_eggs`, `BOSS_RING`); a puff that reaches him (`egg_hit`): PUFF! He wobbles about all toasty for
  `TOAST_STUN` s, and hits count double meanwhile.
* **The DRAGON EGG at home** (`main.gd` `home_egg`, `DragonEggs.home_spot`, `home_fun`: an egg by a little pile of dragon
  gold): every puff pays `HOME_PAY` coins (DRAGON GOLD!), `HOME_MAX` times a visit. Test: `tests/dragonegg_check.gd`.
* Workshop page 30 (240 pieces): BIG PUFF (`egg_far`), HOT PUFF (`egg_dmg`), EGG PURSE (`egg_coins`), QUICK HATCH
  (`egg_cool`), LONG TOAST (`egg_stun`), DOUBLE PUFF (`egg_echo`: puffs once more), NEST PURSE (`nest_coins`) and NEST
  BANK (`nest_more`).
* Test: `tests/dragon_check.gd`.

## World 53: PYRAMID SANDS (`pyramid`) and PHARAOH KRAG

* A hot sandy desert (`pyramid`, after PIZZA PLAZA) with a yellow path: **MUMMY JARS** on round gold and sandstone
  pads (`Level._jar_spot`, `jar_spots`), little stepped **pyramids** you can climb (`_pyramid`), gold-tipped
  **obelisks** (`_obelisk`) and low **picture walls** (`_glyph_wall`).
* **MUMMY JARS** (`scripts/mummyjar.gd`, class `MummyJars`, `main.gd` `jars` / `jars_now()`): touch one (`step`, within
  `R`): WHOOSH! The cat's head lid pops up and a ring of bandages spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG` and is WRAPPED UP like a mummy for `STUN` s (`stuck_t`, `wrapped`: white
  bandages sized to it), and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **PHARAOH KRAG** (a blue shell and a striped gold and blue headdress) is TOO ROYAL to hurt. His tomb has 4 jars
  (`_make_jars`, `BOSS_RING`); a ring that reaches him (`jar_hit`): WHOOSH! He spins round all wrapped up for
  `WRAP_STUN` s, and hits count double meanwhile.
* **The MUMMY JAR at home** (`main.gd` `home_jar`, `MummyJars.home_spot`, `home_fun`: a jar by a little gold pyramid):
  every ring pays `HOME_PAY` coins (TREASURE!), `HOME_MAX` times a visit. Test: `tests/mummyjar_check.gd`.
* Workshop page 29 (232 pieces): BIG WRAP (`jar_far`), TIGHT WRAP (`jar_dmg`), WRAP PURSE (`jar_coins`), QUICK WRAP
  (`jar_cool`), LONG WRAP (`jar_stun`), DOUBLE WRAP (`jar_echo`: wraps once more), JAR PURSE (`mummy_coins`) and
  JAR BANK (`mummy_more`).
* Test: `tests/pyramid_check.gd`.

## World 52: PIZZA PLAZA (`pizza`) and PIZZA KRAG

* A sunny pizza town (`pizza`, after ALIEN PLANET) with a red path: **PIZZA OVENS** on round red and white tiled
  pads (`Level._oven_spot`, `oven_spots`), giant flat **pizza slices** you can run across (`_pizza_slice`),
  **cheese blocks** (`_cheese_block`) and big **tomatoes** (`_tomato`).
* **PIZZA OVENS** (`scripts/pizzaoven.gd`, class `PizzaOvens`, `main.gd` `ovens` / `ovens_now()`): touch one (`step`,
  within `R`): DING! The pizza on top spins up and a ring spreads out to `RING` (`SPEED` blocks a second): every bad
  guy it reaches takes `DMG`, gets a giant pizza on its head and is SQUASHED flat (`FLAT`) for `STUN` s (`stuck_t`,
  `squashed`; its own scale comes back after), and pays `PAY` coin. It never hurts you. Then it heats up again for
  `COOL` s (red light).
* **PIZZA KRAG** (a red shell and a tall white chef's hat) is TOO CHEESY to hurt. His kitchen has 4 ovens
  (`_make_ovens`, `BOSS_RING`); a ring that reaches him (`oven_hit`): SPLAT! He's squashed and stuck in cheese for
  `CHEESE_STUN` s, and hits count double meanwhile.
* **The PIZZA OVEN at home** (`main.gd` `home_oven`, `PizzaOvens.home_spot`, `home_fun`: an oven by a little table
  with a checked cloth): every pizza pays `HOME_PAY` coins (MAMMA MIA!), `HOME_MAX` times a visit. Test:
  `tests/pizzaoven_check.gd`.
* Workshop page 28 (224 pieces): BIG BAKE (`oven_far`), HOT OVEN (`oven_dmg`), PIZZA PURSE (`oven_coins`), QUICK
  BAKE (`oven_cool`), LONG SQUASH (`oven_stun`), DOUBLE BAKE (`oven_echo`: bakes once more), OVEN PURSE
  (`pizza_coins`) and OVEN BANK (`pizza_more`).
* Test: `tests/pizza_check.gd`.

## World 51: ALIEN PLANET (`alien`) and ZORP KRAG

* A dusty purple planet (`alien`, after ART PARK) with a green path: **UFO BEAMS** on round landing pads
  (`Level._ufo_spot`, `ufo_spots`), glowing **crystal spires** (`_alien_spire`), funny **alien plants**
  (`_alien_plant`) and low **crater rims** (`_crater_ring`).
* **UFO BEAMS** (`scripts/ufopad.gd`, class `UfoPads`, `main.gd` `ufos` / `ufos_now()`): touch the pad (`step`,
  within `R`): ZWOOP! The UFO spins and a ring of beam light spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG`, is BEAMED UP `LIFT` blocks in a see-through green beam for `STUN` s (`stuck_t`,
  `beamed`), then drops back down, and pays `PAY` coin. It never hurts you. Then it charges up again for `COOL` s
  (red light).
* **ZORP KRAG** (a purple shell and two glowing alien antennae) is TOO SPACEY to hurt. His space base has 4 pads
  (`_make_ufos`, `BOSS_RING`); a beam that reaches him (`ufo_hit`): ZWOOP! He's dizzy for `BEAM_STUN` s, and hits
  count double meanwhile.
* **The UFO PAD at home** (`main.gd` `home_ufo`, `UfoPads.home_spot`, `home_fun`: a UFO beam by a little rocket):
  every beam pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/ufopad_check.gd`.
* Workshop page 27 (216 pieces): BIG BEAM (`ufo_far`), HARD BEAM (`ufo_dmg`), BEAM PURSE (`ufo_coins`), QUICK BEAM
  (`ufo_cool`), LONG LIFT (`ufo_stun`), DOUBLE BEAM (`ufo_echo`: beams once more), PAD PURSE (`pad_coins`) and PAD
  BANK (`pad_more`).
* Test: `tests/alien_check.gd`.

## World 50: ART PARK (`artpark`) and PAINT KRAG

* A big bright park (`artpark`, after ICE CREAM ISLAND) with a white path: **PAINT BUCKETS** on round painted pads
  (`Level._bucket_spot`, `bucket_spots`), giant **crayons** (`_crayon`), flat **paint splats** on the grass
  (`_paint_splat`) and giant **paint pots** with a brush (`_paint_pot`).
* **PAINT BUCKETS** (`scripts/paintbucket.gd`, class `PaintBuckets`, `main.gd` `buckets` / `buckets_now()`): touch one
  (`step`, within `R`): SPLASH! It tips over and a ring of paint spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG`, SPINS round and round (`Actor.spin`, side flips) in a puddle of paint for
  `STUN` s (`stuck_t`, `spinners`), then stops, and pays `PAY` coin. It never hurts you. Then it fills up again for
  `COOL` s (red light).
* **PAINT KRAG** (a blue shell and a red artist's beret) is TOO ARTSY to hurt. His art studio has 4 buckets
  (`_make_buckets`, `BOSS_RING`); paint that reaches him (`bucket_hit`): SPLASH! He's dizzy for `PAINT_STUN` s,
  and hits count double meanwhile.
* **The PAINT EASEL at home** (`main.gd` `home_bucket`, `PaintBuckets.home_spot`, `home_fun`: a paint bucket by an
  easel with a picture on it): every splash pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test:
  `tests/easel_check.gd`.
* Workshop page 26 (208 pieces): BIG SPLASH (`bucket_far`), HARD SPLASH (`bucket_dmg`), PAINT PURSE
  (`bucket_coins`), QUICK SPLASH (`bucket_cool`), LONG SPIN (`bucket_stun`), DOUBLE SPLASH (`bucket_echo`: splashes
  once more), EASEL PURSE (`easel_coins`) and EASEL BANK (`easel_more`).
* Test: `tests/artpark_check.gd`.

## World 49: ICE CREAM ISLAND (`icecream`) and SCOOP KRAG

* A sunny sandy island (`icecream`, after MUSHROOM FOREST) with a white path: **FROST CONES** on round icy pads
  (`Level._cone_spot`, `cone_spots`), giant **ice cream cones** (`_cone_tower`), giant **popsicles** (`_popsicle`)
  and **sundae cups** (`_sundae`).
* **FROST CONES** (`scripts/frostcone.gd`, class `FrostCones`, `main.gd` `cones` / `cones_now()`): touch one
  (`step`, within `R`): BRRR! Its scoops wobble and a ring of frost spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG`, is FROZEN in a block of ice for `STUN` s (`stuck_t`, `chillers`), then thaws,
  and pays `PAY` coin. It never hurts you. Then it fills up again for `COOL` s (red light).
* **SCOOP KRAG** (a pink shell and a scoop of ice cream with hot fudge on his head) is TOO STICKY to hurt. His
  ice cream parlour has 4 cones (`_make_cones`, `BOSS_RING`); frost that reaches him (`cone_hit`): BRRR! He's dizzy
  for `CHILL_STUN` s, and hits count double meanwhile.
* **The SUNDAE STAND at home** (`main.gd` `home_cone`, `FrostCones.home_spot`, `home_fun`: a frost cone by a striped
  ice cream cart): every blast pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/sundae_check.gd`.
* Workshop page 25 (200 pieces): BIG FROST (`cone_far`), HARD FROST (`cone_dmg`), FROST PURSE (`cone_coins`),
  QUICK FROST (`cone_cool`), LONG CHILL (`cone_stun`), DOUBLE BLAST (`cone_echo`: blasts once more), CART PURSE
  (`cart_coins`) and CART BANK (`cart_more`).
* Test: `tests/icecream_check.gd`.

## World 48: MUSHROOM FOREST (`shroom`) and SHROOM KRAG

* A mossy forest floor (`shroom`, after PARTY TOWN) with a plank path: **SHRINK SHROOMS** on round mossy pads
  (`Level._shroom_spot`, `shroom_spots`), giant block mushrooms (`_block_mushroom`), mossy **fallen logs**
  (`_fallen_log`) and **fairy rings** of little toadstools (`_toadstool_ring`).
* **SHRINK SHROOMS** (`scripts/shroom.gd`, class `ShrinkShrooms`, `main.gd` `shrooms` / `shrooms_now()`): touch one
  (`step`, within `R`): PFFF! Its cap squishes and a ring of spores spreads out to `RING` (`SPEED` blocks a second):
  every bad guy it reaches takes `DMG`, SHRINKS to `TINY` of its size for `STUN` s (`stuck_t`, `shrinkers`), then
  grows back, and pays `PAY` coin. It never hurts you. Then it grows more spores for `COOL` s (red light).
* **SHROOM KRAG** (a red shell and a spotted mushroom cap) is TOO BIG to hurt. His mushroom grove has 4 shrooms
  (`_make_shrooms`, `BOSS_RING`); spores that reach him (`shroom_hit`): PFFF! He's dizzy for `SHRINK_STUN` s, and
  hits count double meanwhile.
* **The SHROOM PATCH at home** (`main.gd` `home_shroom`, `ShrinkShrooms.home_spot`, `home_fun`: a shrink shroom with
  little toadstools all round): every puff pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test:
  `tests/shroompatch_check.gd`.
* Workshop page 24 (192 pieces): BIG SPORES (`shroom_far`), HARD SPORES (`shroom_dmg`), SPORE PURSE (`shroom_coins`),
  QUICK SPORES (`shroom_cool`), LONG SHRINK (`shroom_stun`), DOUBLE PUFF (`shroom_echo`: puffs once more), PATCH
  PURSE (`patch_coins`) and PATCH BANK (`patch_more`).
* Test: `tests/shroom_check.gd`.

## World 47: PARTY TOWN (`party`) and PARTY KRAG

* A big party lawn (`party`, after DREAMLAND) with a red carpet path: **PARTY POPPERS** on round yellow pads
  (`Level._popper_spot`, `popper_spots`), big wrapped **presents** (`_present`), **balloon posts** (`_balloon_post`)
  and **party cakes** with a lit candle (`_party_cake`).
* **PARTY POPPERS** (`scripts/popper.gd`, class `PartyPoppers`, `main.gd` `poppers` / `poppers_now()`): touch one
  (`step`, within `R`): POP! Its paper top flies up and a ring of confetti spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG`, gets a BALLOON tied on and FLOATS UP `FLOAT_UP` blocks for `STUN` s
  (`stuck_t`, `floaters`), then drifts back down, and pays `PAY` coin. It never hurts you. Then it loads up again
  for `COOL` s (red light).
* **PARTY KRAG** (a pink shell and a pointy party hat) is TOO BOUNCY to hurt. His party hall has 4 poppers
  (`_make_poppers`, `BOSS_RING`); confetti that reaches him (`popper_hit`): POP! He's tangled in streamers: dizzy
  for `FLOAT_STUN` s, and hits count double meanwhile.
* **The PARTY CAKE at home** (`main.gd` `home_popper`, `PartyPoppers.home_spot`, `home_fun`: a popper by a two-layer
  birthday cake with candles): every pop pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test:
  `tests/partycake_check.gd`.
* Workshop page 23 (184 pieces): BIG POP (`popper_far`), HARD POP (`popper_dmg`), PARTY PURSE (`popper_coins`),
  QUICK POP (`popper_cool`), LONG FLOAT (`popper_stun`), DOUBLE POP (`popper_echo`: pops once more), CAKE PURSE
  (`cake_coins`) and CAKE BANK (`cake_more`).
* Test: `tests/partytown_check.gd`.

## World 46: DREAMLAND (`dream`) and PAJAMA KRAG

* A sleepy starry night (`dream`, after CORAL REEF): soft blue blanket hills, **MUSIC BOXES** on round starry pads
  (`Level._lull_spot`, `lull_spots`), **pillow piles** (`_pillow_pile`), **night lamps** (`_night_lamp`) and stacks
  of **toy blocks** (`_toy_stack`).
* **MUSIC BOXES** (`scripts/musicbox.gd`, class `MusicBoxes`, `main.gd` `lulls` / `lulls_now()`): touch one (`step`,
  within `R`): LA LA LAAA! The star on top spins and a ring of lullaby spreads out to `RING` (`SPEED` blocks a
  second): every bad guy it reaches takes `DMG`, FALLS ASLEEP for `STUN` s (`stuck_t`, `sleepers`: it tips over onto
  its side and snores "z") and pays `PAY` coin. It never hurts you. Then it winds up again for `COOL` s (red light).
* **PAJAMA KRAG** (blue pyjamas and a floppy nightcap) is TOO WIDE AWAKE to hurt. His bedroom has 4 music boxes
  (`_make_lulls`, `BOSS_RING`); a lullaby that reaches him (`lull_hit`): Zzz... He nods off: dizzy for `SLEEP_STUN`
  s, and hits count double meanwhile.
* **The DREAM BOX at home** (`main.gd` `home_lull`, `MusicBoxes.home_spot`, `home_fun`: a crescent moon on a stick
  and two little clouds): every song pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/dreambox_check.gd`.
* Workshop page 22 (176 pieces): BIG LULLABY (`lull_far`), DREAMY BONK (`lull_dmg`), LULLABY PURSE (`lull_coins`),
  QUICK TUNE (`lull_cool`), LONG NAP (`lull_stun`), DOUBLE SONG (`lull_echo`: plays once more), DREAM PURSE
  (`dream_coins`) and DREAM BANK (`dream_more`).
* Test: `tests/dream_check.gd`.

## World 45: CORAL REEF (`reef`) and OCTO KRAG

* A bright sandy sea floor (`reef`, after SAFARI SAVANNA): **GIANT CLAMS** on round blue pads (`Level._clam_spot`,
  `clam_spots`), lumps of **coral** (`_coral`), tall **seaweed** (`_kelp`) and smooth **shell rocks** (`_reef_rock`).
* **GIANT CLAMS** (`scripts/giantclam.gd`, class `GiantClams`, `main.gd` `clams` / `clams_now()`): touch one (`step`,
  within `R`): SNAP! The shell slams shut and a ring of bubbles spreads out to `RING` (`SPEED` blocks a second): every
  bad guy it reaches takes `DMG`, is wrapped up in a PEARL for `STUN` s (`stuck_t`, `pearls`: hidden, a wobbling pearl
  in its place) and pays `PAY` coin. It never hurts you. Then the clam stays shut for `COOL` s (red light).
* **OCTO KRAG** (pink, with a pirate bandana) is TOO SLIPPERY to hurt. His grotto has 4 clams (`_make_clams`,
  `BOSS_RING`); a snap that reaches him (`clam_hit`): SNAP! He's dizzy for `PEARL_STUN` s, and hits count double meanwhile.
* **The PEARL CLAM at home** (`main.gd` `home_clam`, `GiantClams.home_spot`, `home_fun`: shells and starfish round it):
  every snap pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/pearlclam_check.gd`.
* Workshop page 21 (168 pieces): BIG CLAM (`clam_far`), HARD SNAP (`clam_dmg`), CLAM PURSE (`clam_coins`), QUICK SNAP
  (`clam_cool`), LONG PEARL (`clam_stun`), DOUBLE SNAP (`clam_echo`: snaps once more), PEARL PURSE (`pearl_coins`) and
  PEARL BANK (`pearl_more`).
* Test: `tests/reef_check.gd`.

## World 44: SAFARI SAVANNA (`safari`) and LION KRAG

* A wide sunny savanna (`safari`, after WIZARD WOODS): **JUNGLE DRUMS** on round sandstone pads (`Level._drum_spot`,
  `drum_spots`), flat-topped **acacia trees** (`_acacia`), **termite mounds** (`_termite_mound`) and piles of big
  **rocks** (`_safari_rock`).
* **JUNGLE DRUMS** (`scripts/jungledrum.gd`, class `JungleDrums`, `main.gd` `drums` / `drums_now()`): touch one (`step`,
  within `R`): BOOM BOOM! A ring of beat spreads out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes
  `DMG`, DANCES on the spot for `STUN` s (`stuck_t`, `dancers`: it spins and bobs and can't hurt you) and pays `PAY`
  coin. It never hurts you. Then the drum rests for `COOL` s (red light).
* **LION KRAG** (a big orange mane) is TOO WILD to hurt. His den has 4 drums (`_make_drums`, `BOSS_RING`); a beat that
  reaches him (`drum_hit`): BOOM BOOM! He dances: dizzy for `DANCE_STUN` s, and hits count double meanwhile.
* **The BONGO DRUMS at home** (`main.gd` `home_drum`, `JungleDrums.home_spot`, `home_fun`: a big drum and a little one):
  every beat pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/bongo_check.gd`.
* Workshop page 20 (160 pieces): BIG DRUM (`drum_far`), LOUD BOOM (`drum_dmg`), DRUM PURSE (`drum_coins`), QUICK BEAT
  (`drum_cool`), LONG DANCE (`drum_stun`), DOUBLE BOOM (`drum_echo`: booms once more), BONGO PURSE (`bongo_coins`) and
  BONGO BANK (`bongo_more`).
* Test: `tests/safari_check.gd`.

## World 43: WIZARD WOODS (`wizard`) and WIZARD KRAG

* An enchanted wood at night (`wizard`, after SUNNY FARM): **MAGIC ORBS** on round purple pads (`Level._orb_spot`,
  `orb_spots`), **wizard towers** (`_wiz_tower`: round stone towers with pointy purple roofs), **cauldrons** of green
  potion (`_cauldron`) and **crystal clusters** (`_crystal_cluster`).
* **MAGIC ORBS** (`scripts/magicorb.gd`, class `MagicOrbs`, `main.gd` `orbs` / `orbs_now()`): touch one (`step`, within
  `R`): ZAP! A ring of magic spreads out to `RING` (`SPEED` blocks a second): every bad guy it reaches takes `DMG`, turns
  into a FROG for `STUN` s (RIBBIT!, `stuck_t`: it holds still and can't hurt you) and pays `PAY` coin. It never hurts
  you. Then it charges up again for `COOL` s (red light).
* **WIZARD KRAG** (a tall pointy hat with stars: `"wizhat"` in `toys.gd` / `gen_art.py`) is TOO MAGICAL to hurt. His
  tower has 4 orbs (`_make_orbs`, `BOSS_RING`); a zap that reaches him (`orb_hit`): RIBBIT! He's a frog: dizzy for
  `FROG_STUN` s, and hits count double meanwhile.
* **The WISHING ORB at home** (`main.gd` `home_orb`, `MagicOrbs.home_spot`, `home_fun`, with a ring of little stars):
  every zap grants a wish of `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/wishingorb_check.gd`.
* Workshop page 19 (152 pieces): BIG ORB (`orb_far`), STRONG ZAP (`orb_dmg`), ORB PURSE (`orb_coins`), QUICK CHARGE
  (`orb_cool`), LONG FROG (`orb_stun`), DOUBLE ZAP (`orb_echo`: zaps once more), WISH PURSE (`wish_coins`) and WISH BANK
  (`wish_more`).
* Test: `tests/wizard_check.gd`.

## World 42: SUNNY FARM (`farm`) and FARMER KRAG

* A sunny farm (`farm`, after JUNKYARD): **SPRINKLERS** on round stone pads (`Level._sprinkler_spot`,
  `sprinkler_spots`), **red barns** (`_barn`), **crop patches** (`_crop_patch`: leafy carrot tops or yellow corn),
  **scarecrows** (`_scarecrow`) and hay bales (`_hay_bale`, from WINDY HILL).
* **SPRINKLERS** (`scripts/sprinkler.gd`, class `Sprinklers`, `main.gd` `sprinklers` / `sprinklers_now()`): touch one
  (`step`, within `R`): SPLOOSH! A ring of water sprays out to `RING` (`SPEED` blocks a second): every bad guy it reaches
  takes `DMG`, slips and holds still for `STUN` s (`stuck_t`) and pays `PAY` coin. It never hurts you. Then it fills up
  again for `COOL` s (red light).
* **FARMER KRAG** (a big straw hat: `"strawhat"` in `toys.gd` / `gen_art.py`) is TOO MUDDY to hurt. His farmyard has
  4 sprinklers (`_make_sprinklers`, `BOSS_RING`); a spray that reaches him (`sprinkler_hit`): SPLOOSH! Dizzy for
  `SPLASH_STUN` s, and hits count double meanwhile.
* **The FLOWER SPRINKLER at home** (`main.gd` `home_sprinkler`, `Sprinklers.home_spot`, `home_fun`, with its own flower
  bed): every spray pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/flowersprinkler_check.gd`.
* Workshop page 18 (144 pieces): BIG SPRAY (`spray_far`), HARD SPRAY (`spray_dmg`), SPRAY PURSE (`spray_coins`), QUICK
  FILL (`spray_cool`), SLIPPY SPLASH (`spray_stun`), TWIRL (`spray_echo`: sprays once more), FLOWER PURSE
  (`flower_coins`) and FLOWER BANK (`flower_more`).
* Test: `tests/farm_check.gd`.

## World 41: JUNKYARD (`junk`) and JUNK KRAG

* A big junkyard at sunset (`junk`, after WINDY HILL): **BIG MAGNETS** on round steel pads (`Level._magnet_spot`,
  `scrapmag_spots`), **scrap heaps** (`_scrap_heap`), **old cars** (`_old_car`), **tyre stacks** (`_tyre_stack`) and
  **oil barrels** (`_oil_barrel`).
* **BIG MAGNETS** (`scripts/scrapmag.gd`, class `ScrapMagnets`, `main.gd` `scrapmags` / `scrapmags_now()`): touch one (`step`,
  within `R`) and it pulls for `PULL` s (`pull`, `_tug`): every bad guy within `RANGE` takes `DMG` once, pays `PAY`
  coin and slides in (`SPEED`, never into a wall or off an edge), and can't hurt you meanwhile; ones that reach it
  stick for `STICK` s. It never pulls you. Then it cools down for `COOL` s (red light).
* **JUNK KRAG** (an old tin pot for a helmet: `"pothat"` in `toys.gd` / `gen_art.py`) is TOO RUSTY to hurt. His
  scrapyard has 4 scrapmags (`_make_scrapmags`, `BOSS_RANGE`); a magnet switched on while he's near (`scrapmag_hit`):
  CLANG! Dizzy for `SCRAPMAG_STUN` s, and hits count double meanwhile.
* **The COIN MAGNET at home** (`main.gd` `home_magnet`, `ScrapMagnets.home_spot`, `home_fun`): switching it on pulls in
  `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/coinmagnet_check.gd`.
* Workshop page 17 (136 pieces): BIGGER MAGNET (`scrapmag_far`), LONG PULL (`scrapmag_time`), HARD CLANK
  (`scrapmag_dmg`), SCRAP PURSE (`scrapmag_coins`), SUPER STICK (`scrapmag_stick`), COOL COIL (`scrapmag_cool`), MAGNET
  PURSE (`coinmag_coins`) and MAGNET BANK (`coinmag_more`).
* Test: `tests/junk_check.gd`.

## World 40: WINDY HILL (`windy`) and BALLOON KRAG

* A breezy hill (`windy`, after NINJA GARDEN): **BIG FANS** at the start of striped lanes (`Level._fan_spot`,
  `fan_spots` = [where it stands, direction]), **windmills** (`_windmill`), **kites on poles** (`_kite_pole`),
  **pinwheels** (`_pinwheel`) and **hay bales** (`_hay_bale`).
* **BIG FANS** (`scripts/fan.gd`, class `Fans`, `main.gd` `fans` / `fans_now()`): touch one (`step`, within `R`) and
  it blows `REACH` blocks down its lane for `BLOW` s (`blow`, `in_lane`, `_wind`): every bad guy in the wind takes
  `DMG` once, pays `PAY` coin and is blown along (`PUSH` blocks a second, never into a wall or off an edge), and can't
  hurt you meanwhile. The wind never pushes you. Then the fan rests for `COOL` s (red light).
* **BALLOON KRAG** (a party balloon tied to his shell: `"balloon"` in `toys.gd` / `gen_art.py`) is TOO FLOATY to
  hurt. His yard has 4 fans pointing at the middle (`_make_fans`); wind that reaches him (`wind_hit`): WHOOSH! Dizzy
  for `WIND_STUN` s, and hits count double meanwhile.
* **The KITE FAN at home** (`main.gd` `home_fan`, `Fans.home_spot`, `add_kite`): the fan blows a kite up; when it
  gets to the top (`KITE_TOP`) it pays `HOME_PAY` coins, `HOME_MAX` times a visit. Test: `tests/kitefan_check.gd`.
* Workshop page 16 (128 pieces): BIGGER FAN (`fan_far`), WIDE WIND (`fan_wide`), STRONG WIND (`fan_dmg`), WIND PURSE
  (`fan_coins`), LONG GUST (`fan_time`), QUICK REST (`fan_cool`), KITE PURSE (`kite_coins`) and KITE BANK
  (`kite_more`).
* Test: `tests/windy_check.gd`.

## World 39: NINJA GARDEN (`ninja`) and NINJA KRAG

* A quiet garden at sunrise (`ninja`, after FUN HOUSE): **GONGS** on round stone pads (`Level._gong_spot`,
  `gong_spots`), **red gates** (`_red_gate`), **cherry trees** (`_cherry_tree`), **stone lanterns** (`_stone_lamp`)
  and **bamboo** (`_bamboo`).
* **GONGS** (`scripts/gong.gd`, class `Gongs`, `main.gd` `gongs` / `gongs_now()`): touch one (`step`, within `R`):
  BONG! A ring of sound grows `RING` blocks all round (`bong`, `_reach_foes`): every bad guy it reaches takes `DMG`,
  holds still for `STUN` s (`stuck_t`) and pays `PAY` coin. It never hurts you. Then the gong shakes for `COOL` s
  (red light).
* **NINJA KRAG** (a red headband: `"headband"` in `toys.gd` / `gen_art.py`) is TOO SNEAKY to hurt. His dojo has 4
  gongs (`_make_gongs`, `BOSS_RING`); a ring that reaches him (`gong_hit`): BONG! Dizzy for `GONG_STUN` s, and hits
  count double meanwhile.
* **The LUCKY GONG at home** (`main.gd` `home_gong`, `Gongs.home_spot`, `home_fun`): a bong pays `HOME_PAY` coins,
  `HOME_MAX` times a visit. Test: `tests/luckygong_check.gd`.
* Workshop page 15 (120 pieces): BIG GONG (`gong_far`), LOUD GONG (`gong_dmg`), GONG PURSE (`gong_coins`), SOFT
  MALLET (`gong_cool`), LONG BONG (`gong_stun`), ECHO (`gong_echo`), LUCKY PURSE (`lucky_coins`) and LUCKY BANK
  (`lucky_more`).
* Test: `tests/ninja_check.gd`.

## World 38: FUN HOUSE (`funhouse`) and GIGGLE KRAG

* A fairground yard at dusk (`funhouse`, after BUBBLE BATH): **PUNCH BOXES** at the start of striped lanes
  (`Level._punch_spot`, `punch_spots` = [where it stands, direction]), **funny mirrors** (`_fun_mirror`), **ball
  pits** (`_ball_pit`), little **tents** (`_fun_tent`) and giant **jack-in-the-boxes** (`_jack_box`).
* **PUNCH BOXES** (`scripts/punchbox.gd`, class `PunchBoxes`, `main.gd` `punchers` / `punchers_now()`): touch one
  (`step`, within `R`) and after `WIND` s its glove springs `REACH` blocks down the lane (`punch`, `in_lane`,
  `_pow`): every bad guy in it takes `DMG`, is knocked flying (`KNOCK`) and pays `PAY` coin. It never hurts you.
  Then the box winds up for `COOL` s (red light).
* **GIGGLE KRAG** (a jester hat: `"jesterhat"` in `toys.gd` / `gen_art.py`) is TOO SILLY to hurt. His fun house has 4
  punch boxes pointing at the middle (`_make_punchers`); a glove that reaches him (`punch_hit`): POW! Dizzy for
  `PUNCH_STUN` s, and hits count double meanwhile.
* Workshop page 14 (112 pieces): LONG SPRING (`punch_far`), IRON GLOVE (`punch_dmg`), GLOVE PURSE (`punch_coins`),
  QUICK WIND-UP (`punch_cool`), BAG PURSE (`bag_coins`), BAG BANK (`bag_more`), BUBBLE WAND (`bubbly_stick`) and BIG
  TILE (`topple_far`).
* Test: `tests/funhouse_check.gd`.

## World 37: BUBBLE BATH (`bath`) and MUCKY KRAG

* A giant tiled bathroom (`bath`, after PLAYGROUND): **BUBBLE BLOWERS** on blue mats with a fan of shiny tiles
  in front (`Level._bubbler_spot`, `bubbler_spots` = [where it stands, direction]), giant **rubber ducks**
  (`_rubber_duck`), **soap bars** (`_soap_bar`), **shampoo bottles** (`_shampoo`) and **sponges** (`_bath_sponge`).
* **BUBBLE BLOWERS** (`scripts/bubbler.gd`, class `Bubblers`, `main.gd` `bubblers` / `bubblers_now()`): touch one
  (`step`, within `R`) and it blows a fan of bubbles (`blow`, `in_fan`: `REACH` long, `HALF` radians each side) for
  `BLOW` s. Every bad guy they reach (`_catch`) is stuck for `TRAP` s (`Foe.stuck_t`), takes `DMG` and pays `PAY`
  coin. They never hurt you. Then the blower fills up for `COOL` s (red light).
* **MUCKY KRAG** (mud and a rubber duck on his head: `"mudsplat"` in `toys.gd` / `gen_art.py`) is TOO MUDDY to hurt.
  His bathroom has 4 blowers pointing at the middle (`_make_bubblers`); bubbles that reach him (`bubble_hit`):
  SQUEAKY CLEAN! Dizzy for `BUBBLE_STUN` s, and hits count double meanwhile.
* Test: `tests/bath_check.gd`.

## World 36: PLAYGROUND (`playground`) and TEETER KRAG

* A giant sunny playground (`playground`, after GAME NIGHT): **SEESAWS** in strips of sand with a red X where the
  ball lands (`Level._seesaw_spot`, `seesaw_spots` = [middle of the plank, direction]), **swing sets**
  (`_swing_set`), **slides** you can climb (`_play_slide`), **sandboxes** (`_sandbox`) and **monkey bars**
  (`_monkey_bars`).
* **SEESAWS** (`scripts/seesaw.gd`, class `Seesaws`, `main.gd` `seesaws` / `seesaws_now()`): a plank with a red ball
  on its low end; it stands still until you land on the high end (`step`: falling, within `R`), which gives you a
  little hop (`BOUNCE`) and flings the ball (`launch`): `FLY` s in the air, `THROW` blocks past the plank, leaning
  up to `AIM` blocks towards a bad guy out in front. Every bad guy within `BLAST` of where it lands (`_land`) takes
  `DMG` and pays `PAY` coin. It never hurts you, and after `REST` s a new ball is on the plank.
* **TEETER KRAG** (a propeller beanie: `"beanie"` in `toys.gd` / `gen_art.py`) is TOO STRONG to hurt. His yard has 4
  seesaws aimed at the middle (`_make_seesaws`); a ball that lands within `BOSS_BLAST` of him (`seesaw_hit`):
  KA-BONK! Dizzy for `SEESAW_STUN` s, and hits count double meanwhile.
* Test: `tests/playground_check.gd`.
* The TROPHY PLAZA at home is wider now (`Level.TROPHY_SPOT` 24 x 20, `Trophies.COLS` 8: room for 48 bosses).

## World 35: GAME NIGHT (`games`) and DOMINO KRAG

* A giant wooden games table at sunset (`games`, after FROSTY RINK): rows of **DOMINOES** on black-and-white
  strips (`Level._domino_spot`, `domino_rows` = [first domino, direction]), giant **dice** (`_giant_die`), **chess
  pawns** (`_chess_pawn`), **checker boards** (`_checker_board`) and stacks of **game chips** (`_chip_stack`).
* **DOMINOES** (`scripts/domino.gd`, class `Dominoes`, `main.gd` `dominoes` / `dominoes_now()`): a row of `N`
  stands still until you touch one (`push(row, k, sign)`); it topples away from you (`FALL` s) and knocks the next
  one over (`NEXT` s later), and so on. Every bad guy one lands on (`_land`) takes `DMG` and pays `PAY` coin. They
  never hurt you, and after `REST` s on the floor they stand up again (`UP` s).
* **DOMINO KRAG** (a domino on his head: `"dominohat"` in `toys.gd` / `gen_art.py`) is TOO STURDY to hurt. His table
  has 4 rows of `BOSS_ROW` that all point at the middle (`_make_dominoes`); a domino that lands on him (`domino_hit`):
  TIMBER! Dizzy for `DOMINO_STUN` s, and hits count double meanwhile.
* Test: `tests/games_check.gd`.

## World 34: FROSTY RINK (`rink`) and HOCKEY KRAG

* A snowy park of ice rinks (`rink`, after PINBALL PALACE): **PUCKS** on the red dot of little 7 x 7 rinks
  (`Level._puck_spot`, `puck_spots`), **hockey goals** (`_rink_goal`), **snow forts** (`_rink_fort`), **ice arches**
  (`_rink_arch`) and **rink lamps** (`_rink_lamp`).
* **PUCKS** (`scripts/puck.gd`, class `Pucks`, `main.gd` `pucks` / `pucks_now()`): a puck sits still until you run
  into it (`push(c, dir)`); then it slides straight away from you at `SLIDE`, up to `FAR` blocks, until a wall or
  an edge (`room`). Every bad guy in its way takes `DMG` (once a slide) and pays `PAY` coin. It never hurts you; you
  can push it again where it stopped, and after `HOME_T` s alone it pops back to its dot.
* **HOCKEY KRAG** (a white goalie helmet: `"hockeymask"` in `toys.gd` / `gen_art.py`) is TOO PADDED to hurt. His
  rink has 4 pucks (`_make_pucks`); slide one into him (`puck_hit`): BONK! Dizzy for `PUCK_STUN` s, and hits count
  double meanwhile.
* Test: `tests/rink_check.gd`.

### The PUNCH BAG at home

A PUNCH BOX and a striped bag on a post near the house (`PunchBoxes.home_spot`, `add_bag`, `main.gd`
`home_puncher`, `home_fun`): touch the box and the glove punches the bag, which swings: POW! pays `HOME_PAY` coins,
the first `HOME_MAX` times a visit. Test: `tests/punchbag_check.gd`.

### The BUBBLE POP at home

A BUBBLE BLOWER near the house (`Bubblers.home_spot`, `main.gd` `home_bubbler`, `home_fun`): touch it and every blow
leaves `HOME_N` PRIZE BUBBLES floating in its lane (`_prizes`) for `HOME_LAST` s. Walk into one to pop it
(`_pop_step`): `HOME_PAY` coin each, the first `HOME_MAX` a visit. Test: `tests/bubblepop_check.gd`.

### The SEESAW TOSS at home

A seesaw and a wicker basket near the house (`Seesaws.home_spot`, `main.gd` `home_seesaws`, `home_toss`): jump on
the high end and the ball lands in the basket (`add_basket`): SWISH! pays `HOME_PAY` coins, the first `HOME_MAX`
times a visit. It keeps clear of the other home games (`keep_off`). Test: `tests/seesawtoss_check.gd`.

### The DOMINO RUN at home

A row of `HOME_N` dominoes near the house (`Dominoes.home_spot`, `main.gd` `home_dominoes`, `home_run`): walk into
either end and the whole run goes: ALL DOWN! The first `HOME_MAX` whole runs a visit pay `HOME_PAY` coins (half a
run pays nothing). There from the start. Test: `tests/dominorun_check.gd`.

### The PUCK POND at home

Two pucks and a hockey goal near the house (`Pucks.home_spots`, `add_goal`, `main.gd` `home_pucks`): run into a
puck so it slides into the goal: GOAL! The first `GOAL_MAX` goals a visit pay `GOAL_PAY` coins, and the puck pops
back to its spot. There from the start. Test: `tests/puckpond_check.gd`.

## World 33: PINBALL PALACE (`pinball`) and PINBALL KRAG

* A giant blue pinball table at night (`pinball`, after KNIGHTS' FAIR): **BUMPERS** on gold rings
  (`Level._bumper_spot`, `bumper_spots`), giant **steel balls** (`_steel_ball`), neon **ramps** (`_pin_ramp`),
  **flippers** (`_flipper`) and **star lights** (`_star_light`).
* **BUMPERS** (`scripts/bumper.gd`, class `Bumpers`, `main.gd` `bumpers` / `bumpers_now()`): a bumper never moves.
  Run or jump into one (`bounce_hero(c)`): BOING! You're bounced away at `BOUNCE` with a hop, never hurt; the first
  `PAY_MAX` bounces off each one pay `PAY` coin. A bad guy that touches one takes `DMG` and is bounced away.
* **PINBALL KRAG** (a red bumper for a hat: `"bumpercap"` in `toys.gd` / `gen_art.py`) is TOO BOUNCY to hurt. His
  table has 4 bumpers (`_make_bumpers`); when he CHARGES (or spins) into one he's bounced back and dizzy for
  `BUMP_STUN` s (`bumper_hit`), and hits count double meanwhile.
* Test: `tests/pinball_check.gd`.

## World 32: KNIGHTS' FAIR (`knight`) and KNIGHT KRAG

* A grassy fairground (`knight`, after TRAIN TOWN): striped **tents** (`Level._fair_tent`), **banners** on tall
  poles (`_banner`), hay **practice targets** (`_hay_target`), **jousting fences** (`_joust_fence`) and **CATAPULTS**
  with a red X `CATAPULT_RANGE` blocks in front of each (`_catapult_spot`, `catapult_spots` = [catapult, X]).
* **CATAPULTS** (`scripts/catapult.gd`, class `Catapults`, `main.gd` `catapults` / `catapults_now()`): touch one
  (`fire(c)`): TWANG! Its rock flies in a high arc (`rock_at`, `FLY` s, `TOP` high) and lands on the X: every bad
  guy within `BLAST` takes `DMG`; it never hurts you. Then it winds back for `REST` s. Nothing moves by itself.
* **KNIGHT KRAG** (a steel helmet with a red plume: `"helmet"` in `toys.gd` / `gen_art.py`) is TOO SHINY to hurt.
  His yard has 4 catapults all aimed at the red X in the middle (`_make_catapults`); a rock that lands while he is
  within `BOSS_R` of it clonks him for `ROCK_STUN` s (`rock_hit`), and hits count double meanwhile.
* Test: `tests/knight_check.gd`.

## World 31: TRAIN TOWN (`train`) and STEAM KRAG

* A green railway town (`train`, after SPLASH PARK): **stations** (`Level._station`), **water towers**
  (`_rail_tower`), parked **wagons** (`_wagon`), **signals** (`_signal`) and **TRAIN LEVERS**, each with a flat
  straight track `TRACK_LEN` long (`_train_spot`, `train_spots` = [lever, direction, length]).
* **TRAIN LEVERS** (`scripts/train.gd`, class `Trains`, `main.gd` `trains` / `trains_now()`): touch the lever
  (`pull(c)`) and a toy train runs down the track in `RUN` s, then the lever rests `REST` s. A bad guy within
  `HALF_W` of the track takes `DMG` and is pushed along; the train never hurts you. Nothing moves by itself.
* **STEAM KRAG** (a driver's cap and a chimney: `"chimney"` in `toys.gd` / `gen_art.py`) is TOO HEAVY to hurt. His
  yard has 4 levers whose tracks all cross the middle (`_make_trains`); a train on the track he's standing on
  bonks him for `TRAIN_STUN` s (`train_hit`), and hits count double meanwhile.
* Test: `tests/train_check.gd`.

## World 30: SPLASH PARK (`splash`) and BLAZE KRAG

* A sandy water park (`splash`, after FIREWORK FESTIVAL): **paddling pools** (`Level._pool`), **water slides**
  (`_water_slide`), **sun umbrellas** (`_umbrella`), giant **rubber rings** (`_swim_ring`) and **GEYSERS** in rings
  of stone (`_geyser_spot`, `geyser_spots`).
* **GEYSERS** (`scripts/geyser.gd`, class `Geysers`, `main.gd` `geysers` / `geysers_now()`): each goes by its own
  clock: `REST` s quiet, `WARN` s of bubbles, then `UP` s of water. You're thrown up at `BOUNCE` (WHEE!, never
  hurt); a bad guy on it takes `DMG` and is tossed, once an eruption. `erupt(c)` makes one go now (tests).
* **BLAZE KRAG** has a crown of flames (`"flames"` in `toys.gd` / `gen_art.py`) and is TOO HOT to hit. His pool has
  4 geysers that go up one after another (`_make_geysers`); one under him puts his fire out for `SOAK_STUN` s
  (`geyser_hit`), and hits count double meanwhile.
* Test: `tests/splash_check.gd`.

## World 29: FIREWORK FESTIVAL (`festival`) and ROCKET KRAG

* A grassy festival ground at night (`festival`, after TICK TOCK TOWN): **lantern poles** (`Level._lantern_pole`),
  big red **gates** (`_festival_gate`), **giant rockets** on sticks (`_big_rocket`), **stalls** with striped roofs
  (`_stall`) and **FIRECRACKER BOXES** on red patches (`_cracker_spot`, `cracker_spots`).
* **FIRECRACKER BOXES** (`scripts/cracker.gd`, class `Crackers`, `main.gd` `crackers` / `crackers_now()`): a box
  never moves. Touch it (`TOUCH`) and the fuse is lit: after `FUSE` s it goes BANG (real fireworks shoot up),
  every bad guy within `BLAST` takes `DMG`, and you are never hurt. A new box pops up after `BACK` s.
* **ROCKET KRAG** wears a firework rocket for a hat (`"rockethat"` in `toys.gd` / `gen_art.py`) and is TOO JUMPY to
  hit. His stage has 4 boxes (`_make_crackers`); a BANG within `BOSS_R` of him makes him dizzy for `CRACKER_STUN` s
  (`cracker_hit`), and hits count double meanwhile.
* Test: `tests/festival_check.gd`.

## World 28: TICK TOCK TOWN (`clock`) and CLOCK KRAG

* A stone-brick town at sunset (`clock`, after HONEY HIVE HILLS): **clock towers** with a white clock face on every
  side and a red or blue roof (`Level._clock_tower`), giant gears (`_gear`), golden **bells** in wooden frames
  (`_bell`), giant **hourglasses** (`_hourglass`) and **STOP CLOCKS** on gold patches (`_clock_spot`, `clock_spots`).
* **STOP CLOCKS** (`scripts/stopclock.gd`, class `StopClocks`, `main.gd` `clocks` / `clocks_now()`): touch one
  (`TOUCH`) and it's TIME STOP: every bad guy within `REACH` of you is frozen for `FREEZE` s (`Foe.stuck_t` with
  `time_stop`: stock-still, harmless). The clock then winds itself up for `REST` s (grey face, the hand goes round).
* **CLOCK KRAG** has two alarm bells and a hammer on his head (`"alarm"` in `toys.gd` / `gen_art.py`) and DODGES every
  hit. His tower has 4 STOP CLOCKS (`_make_clocks`); touching one freezes him for `CLOCK_STUN` s (`clock_hit`), and
  hits count double meanwhile.
* Test: `tests/clock_check.gd`.

## The map's island buttons come in pages

There are 78 island buttons now (home, every world, RAINBOW ROAD): on the map they come in pages of
`HUD.ISLAND_ROWS` (3) rows with orange < and > arrows at the ends (round and round, `island_page`,
`island_arrow_tap`), and "2 / 6" above them. The page jumps to the island the rocket is near or flying to
(`show_island_page`), unless you just turned it by hand. Long names get smaller letters so they fit. Test:
`tests/map_check.gd`.

## 6 bouncy castle decorations (536 in all)

MINI BOUNCE HOUSE (BOING! BOING! BOING! Wheee!), TOY AIR HORN (PSSHH... HONK HONK!) (the two noisy ones are `HomeToys`), HOPPY BALL, BLOW-UP CHAIR (it and the bounce house take the house paint), BLOW-UP DINO and STRIPY BOUNCE RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BOINGY (79 in all)

* **BOINGY** the shiny pink bouncy ball with a happy face (beat BOUNCE KRAG) finds 57 coins every 60 s (`HomePet.bouncyball_pal()`).

## 6 popcorn palace decorations (530 in all)

GIANT POPCORN TUB (POP! POP! POPPITY-POP!), TICKET MACHINE (DING! One ticket for the snack bar, please!) (the two noisy ones are `HomeToys`), RED VELVET SEAT (takes the house paint), GIANT SODA CUP, MARQUEE LAMP and RED CARPET RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: KERNEL (78 in all)

* **KERNEL** the fluffy popcorn piece with tiny feet (beat POPCORN KRAG) finds 56 coins every 60 s (`HomePet.kernel_pal()`).

## 6 taco fiesta decorations (524 in all)

SHAKA MARACAS (SHAKA-SHAKA! SHAKA-SHAKA! Fiesta time!), SIZZLE SAUCE (SIZZLE! Ooh, that's SPICY!) (the two noisy ones are `HomeToys`), CHILI PEPPER LAMP, POTTED CACTUS (its pot takes the house paint), TACO BEANBAG and FIESTA RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: NACHO (77 in all)

* **NACHO** the little tortilla chip with cheese drips and a big grin (beat TACO KRAG) finds 55 coins every 60 s (`HomePet.nacho_pal()`).

## 6 lighthouse cove decorations (518 in all)

FOGHORN (BWAAAMP! BWAAAMP! Ships ahoy!), SHIP BELL (CLANG CLANG! All aboard!) (the two noisy ones are `HomeToys`), ROPE COIL, LOBSTER POT, HARBOR LANTERN (takes the house paint) and STRIPED DOCK RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: CLAWDY (76 in all)

* **CLAWDY** the little hermit crab with a swirly shell (beat FOGHORN KRAG) finds 54 coins every 60 s (`HomePet.hermitcrab_pal()`).

## 6 potty park decorations (512 in all)

TOY TOILET (FLUSH! WHOOOOSH! Sparkly clean!), RUBBER PLUNGER (PLOOP! PLOOP! It's stuck!) (the two noisy ones are `HomeToys`), PAPER ROLL TOWER, TOOTHBRUSH LAMP, SOAP STOOL (takes the house paint) and TILE RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: FLUSHY (75 in all)

* **FLUSHY** the tiny smiling toilet buddy with a flappy lid (beat PLUNGER KRAG) finds 53 coins every 60 s (`HomePet.toilet_pal()`).

## 6 noodle town decorations (506 in all)

BLUB BLUB PASTA POT (BLUB BLUB BLUB! The noodles are ready!), SCRITCH GRATER (SCRITCH SCRITCH! More cheese, please!) (the two noisy ones are `HomeToys`), GIANT FORK LAMP, MEATBALL BEANBAG, TOMATO STOOL and PICNIC RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: MEATY (74 in all)

* **MEATY** the round happy little meatball with a basil leaf on top (beat NOODLE KRAG) finds 52 coins every 60 s (`HomePet.meatball_pal()`).

## 6 burger diner decorations (500 in all)

DOO-WOP JUKEBOX (DOO-WOP DOO-WOP! SHOO-BE-DOO-WAH!), KETCHUP BOTTLE (SPLURT! Extra ketchup, please!) (the two noisy ones are `HomeToys`), MILKSHAKE LAMP, FRIES STAND and DINER BOOTH (both take the house paint) and CHECKER RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: PICKLES (73 in all)

* **PICKLES** the little green pickle with a big grin (beat BURGER KRAG) finds 51 coins every 60 s (`HomePet.pickle_pal()`).

## 6 tiki island decorations (494 in all)

UKULELE (STRUM STRUM! Strummy-strum-STRUM!), SMILING TIKI (ALOHA! Have a happy sunny day!) (the two noisy ones are `HomeToys`), COCONUT DRINK, LITTLE STRAW HUT (takes the house paint), PINEAPPLE LAMP and SURF RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: PINO (72 in all)

* **PINO** the tiny pineapple with a leafy top and happy eyes (beat TIKI KRAG) finds 50 coins every 60 s (`HomePet.pineapple_pal()`).

## 6 sneezy garden decorations (488 in all)

SNIFFLY DAISY (AH... AH... ACHOO! Oops, BLESS ME!), SPLISHY CAN (SPLISH SPLASH! The flowers say THANK YOU!) (the two noisy ones are `HomeToys`; the watering can and the flower bench take the house paint), BIRD BATH, LADYBUG STOOL, FLOWER BENCH and PETAL RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SPECKLE (71 in all)

* **SPECKLE** the round red ladybug with big eyes (beat BLOSSOM KRAG) finds 49 coins every 60 s (`HomePet.ladybug_pal()`).

## 6 snowball fort decorations (482 in all)

WHEEE SLED (WHEEE! Down the snowy hill we go!), IGLOO LAMP (BRRR! Snug and frosty in my igloo!) (the two noisy ones are `HomeToys`; the sled takes the house paint), SNOWBALL PILE, SNOWBALL WALL, SCARF RACK and SNOW ANGEL RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: FLAKEY (70 in all)

* **FLAKEY** the smiling snowflake buddy (beat SNOWBALL KRAG) finds 48 coins every 60 s (`HomePet.snowflake_pal()`).

## 6 mini golf decorations (476 in all)

GOLF WINDMILL (WHIRR WHIRR! Putt it through the windmill!), TOY GOLF CART (BEEP BEEP! All aboard the golf cart!) (the two noisy ones are `HomeToys`), GOLF BAG, FLAG PIN, GOLF TROPHY and PUTTING GREEN RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: DIMPLES (69 in all)

* **DIMPLES** the golf ball buddy with happy eyes (beat GOLFER KRAG) finds 47 coins every 60 s (`HomePet.golfball_pal()`).

## 6 rainy day town decorations (470 in all)

SQUELCHY BOOTS (SQUELCH SQUELCH! SPLASH!), TOY RAIN CLOUD (PITTER-PAT, PITTER-PAT! Hello, sunshine!) (the two noisy ones are `HomeToys`), UMBRELLA STAND, RAINBOW LAMP, RAINCOAT HOOK (takes the house paint) and PUDDLE RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: DRIPPY (68 in all)

* **DRIPPY** the little blue raindrop with a big smile (beat STORM KRAG) finds 46 coins every 60 s (`HomePet.raindrop_pal()`).

## 6 laundry land decorations (464 in all)

TOY WASHER (SPLOOSH SPLOOSH! BEEP BEEP: ALL CLEAN!), SOCK PUPPET SHOW (HELLO! Have you seen my other sock?) (the two noisy ones are `HomeToys`; the puppet show takes the house paint), LAUNDRY BASKET, SOCK CLOTHESLINE, BUBBLE LAMP and BUBBLY BATH MAT (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SOCKY (67 in all)

* **SOCKY** the striped sock puppet with button eyes (beat SOCK KRAG) finds 45 coins every 60 s (`HomePet.sock_pal()`).

## 6 pipe land decorations (458 in all)

TOY WARP PIPE (BLOOP BLOOP!), COIN BLOCK LAMP (DING!) (the two noisy ones are `HomeToys`), PIPE PLANTER, PIPE BENCH, MUSHROOM BUDDY and SPOTTY MUSHROOM RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SPROUT (66 in all)

* **SPROUT** the tiny friendly biting plant in a little green pipe pot (beat CHOMPER KRAG) finds 44 coins every 60 s (`HomePet.pipe_sprout()`).

## 6 blue bomb factory decorations (452 in all)

BLUE BOMB PLUSHIE (TICK TOCK... HUG!), FACTORY WHISTLE (TOOT TOOOOT!) (the two noisy ones are `HomeToys`), BOMB
CRATE, MINI CONVEYOR, FUSE LAMP and BOOM RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BLIPPY (65 in all)

* **BLIPPY** the friendly blue bomb (beat MEGA BOMB KRAG) waddles after you with a sparkly fuse that never goes off,
  and finds 43 coins every 60 s (`HomePet.bomb_pal()`).

## 6 school yard decorations (446 in all)

TOY SCHOOL BUS (BEEP BEEP! ALL ABOARD!), ABC BLOCKS (A B C! 1 2 3!) (the two noisy ones are `HomeToys`), BACKPACK,
PENCIL CUP, RULER BENCH and ABC RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: INCHY (64 in all)

* **INCHY** the inchworm (beat TEACHER KRAG) inches after you in little round glasses, and finds 42 coins every 60 s
  (`HomePet.worm_pal()`).

## 6 super market decorations (440 in all)

TOY TILL (BEEP BEEP! CHA-CHING!), TOY SHOPPING CART (SQUEAK SQUEAK! SHOPPING!) (the two noisy ones are `HomeToys`), FRUIT
STAND, SNACK SHELF, OPEN SIGN and CHECKOUT RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: NUTMEG (63 in all)

* **NUTMEG** the hamster (beat SHOPPER KRAG) scurries after you, round and golden with puffy cheeks, and finds 41
  coins every 60 s (`HomePet.hamster()`).

## 6 breakfast town decorations (434 in all)

PANCAKE TOWER (FLIP FLIP! YUM!), EGG TIMER (DING! BREAKFAST TIME!) (the two noisy ones are `HomeToys`), CEREAL BOWL,
JUICE JUG, BREAKFAST TABLE and FRIED EGG RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: CHIRPY (62 in all)

* **CHIRPY** the chick (beat WAFFLE KRAG) toddles after you, all fluffy and yellow with a bit of eggshell on its head,
  and finds 40 coins every 60 s (`HomePet.fluffy_chick()`).

## 6 froggy pond decorations (428 in all)

FROG FOUNTAIN (RIBBIT! SPLASH!), RING-DING FROG TOY (RING DING DING DING!) (the two noisy ones are `HomeToys`), LILY
LAMP, CATTAIL VASE, FROG STOOL and POND RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: HOPSY (61 in all)

* **HOPSY** the baby frog (beat FROG KRAG) hops after you with big eyes on top and pink cheeks, and finds 39 coins
  every 60 s (`HomePet.baby_frog()`).

## 6 gumball land decorations (422 in all)

BUBBLE GUM BLOWER (BLOW... POP!), GUM DISPENSER (CLICK CLACK! A GUMBALL!) (the two noisy ones are `HomeToys`),
GIANT GUMDROP, BUBBLE CHAIR, LOLLIPOP LAMP and GUMBALL RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: CHEWY (60 in all)

* **CHEWY** the gumdrop (beat GUMBALL KRAG) bounces after you, all green and sugary with big eyes and tiny feet, and
  finds 38 coins every 60 s (`HomePet.gumdrop_pal()`).

## 6 sky airport decorations (416 in all)

TOY JET (NEEEOW! ZOOM!), TOWER RADIO (READY FOR TAKE OFF!) (the two noisy ones are `HomeToys`), HOT AIR BALLOON,
LUGGAGE CART, WIND SOCK and RUNWAY RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: PIPER (59 in all)

* **PIPER** the little pilot bird (beat PILOT KRAG) flutters after you in a brown pilot cap with yellow goggles and
  finds 37 coins every 60 s (`HomePet.pilot_bird()`).

## 6 kitty town decorations (410 in all)

CAT TREE TOWER (MEOW MEOW! PURR!), SQUEAKY MOUSE (SQUEAK SQUEAK!) (the two noisy ones are `HomeToys`), KITTY FOOD
BOWL, KITTY BED, YARN BASKET and FISH POSTER (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: MITTENS (58 in all)

* **MITTENS** the kitten (beat KITTY KRAG) pads after you with white paws and a curly tail and finds 36 coins every
  60 s (`HomePet.kitten()`).

## 6 night forest decorations (404 in all)

STAR PROJECTOR (TWINKLE TWINKLE, LITTLE STAR!), HOOT OWL (HOO HOO! NIGHT NIGHT!) (the two noisy ones are
`HomeToys`), FIREFLY LANTERN, MUSHROOM STOOL, BAT HOUSE and MOON RUG (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 1 more PET: GLIMMER (57 in all)

* **GLIMMER** the firefly (beat OWL KRAG) buzzes after you with a glowing tail and finds 35 coins every 60 s
  (`HomePet.firefly_bug()`).

## 6 rainbow hills decorations (398 in all)

SUN CATCHER (SPARKLE SPARKLE! RAINBOWS!), POT OF GOLD (CLINK CLINK! LUCKY ME!) (the two noisy ones are `HomeToys`),
RAINBOW BRIDGE, CLOUD COUCH, RAINBOW WINDSOCK and RAINBOW STRIPE RUG (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 1 more PET: FLUTTERBY (56 in all)

* **FLUTTERBY** the rainbow butterfly (beat RAINBOW KRAG) flutters after you on rainbow striped wings and finds 34
  coins every 60 s (`HomePet.rainbow_fly()`).

## 6 chocolate factory decorations (392 in all)

CHOCOLATE BUNNY (MUNCH MUNCH! YUM!), TOY CONVEYOR BELT (CLUNK CLUNK! MORE CHOCOLATE!) (the two noisy ones are
`HomeToys`), GIANT LOLLIPOP, COCOA MUG, CHOCOLATE BAR BENCH and CANDY WRAPPER RUG (`Decor.ITEMS`, models at the end
of `scripts/decor.gd`).

## 1 more PET: MALLOW (55 in all)

* **MALLOW** the marshmallow bear (beat CHOCO KRAG) squishes after you with chocolate on its head and finds 33 coins
  every 60 s (`HomePet.marsh_bear()`).

## 6 pixel park decorations (386 in all)

ARCADE CABINET (PRESS START! GAME ON!), PIXEL HEART (EXTRA LIFE!) (the two noisy ones are `HomeToys`),
GIANT CONTROLLER, HIGH SCORE BOARD, PIXEL RUG and PIXEL COIN STACK (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BYTE (54 in all)

* **BYTE** the pixel puppy (beat PIXEL KRAG) trots after you, all made of little cubes, and finds 32 coins every 60 s
  (`HomePet.pixel_pup()`).

## 6 space station decorations (380 in all)

SPACE RADIO (BEEP BOOP! HELLO, EARTH!), TOY ASTRONAUT (ONE SMALL HOP FOR ROCCO!) (the two noisy ones are `HomeToys`),
PLANET MOBILE, MOON GLOBE, STAR MAP and SPACE SNACK BOX (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: COSMO (53 in all)

* **COSMO** the space cat (beat ASTRO KRAG) floats after you in a glass helmet and finds 31 coins every 60 s
  (`HomePet.space_cat()`).

## 6 submarine bay decorations (374 in all)

SONAR SCREEN (PING... PING... I FOUND YOU!), DIVING HELMET (BLUB BLUB BLUB!) (the two noisy ones are `HomeToys`),
PORTHOLE WINDOW, LIFE RING, TOY PERISCOPE and MESSAGE IN A BOTTLE (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 1 more PET: OTTIE (52 in all)

* **OTTIE** the sea otter (beat SUB KRAG) waddles after you hugging a clam shell and finds 30 coins every 60 s
  (`HomePet.sea_otter()`).

## 6 theme park decorations (368 in all)

TOY CAROUSEL (ROUND AND ROUND WE GO!), TOY COASTER (WHOOSH! HANDS UP!) (the two noisy ones are `HomeToys`), COTTON
CANDY STAND, TOY FERRIS WHEEL, RING TOSS and TICKET STAND (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SWIRLY (51 in all)

* **SWIRLY** the cotton candy lamb (beat COASTER KRAG) trots after you in a tiny party hat and finds 29 coins every
  60 s (`HomePet.candy_lamb()`).

## 6 magic show decorations (362 in all)

TOP HAT BUNNY (TA-DA! I'M A MAGIC BUNNY!), TRICK BOX (ABRACADABRA!) (the two noisy ones are `HomeToys`), MAGIC TRUNK,
STAGE CURTAIN, DOVE CAGE and MAGIC CAPE (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BINKY (50 in all)

* **BINKY** the magic bunny (beat MAGICIAN KRAG) hops after you in a tiny top hat and finds 29 coins every 60 s
  (`HomePet.magic_bunny()`).

## 6 storybook library decorations (356 in all)

TOY BOOKWORM (HELLO! LET'S READ A STORY!), ABC BLOCKS (A, B, C! EASY AS 1, 2, 3!) (the two noisy ones are
`HomeToys`), BOOK TOWER, WORLD GLOBE, READING BEANBAG and GIANT CRAYON (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 1 more PET: HOOTIE (49 in all)

* **HOOTIE** the little owl (beat BOOKWORM KRAG) hops after you in round glasses and finds 28 coins every 60 s
  (`HomePet.book_owl()`).

## 6 north pole decorations (350 in all)

TOY SLEIGH (JINGLE ALL THE WAY! WHEEE!), CHRISTMAS TREE (TWINKLE TWINKLE! MERRY CHRISTMAS!) (the two noisy ones are
`HomeToys`), GIFT STACK, SNOW GLOBE, GINGERBREAD HOUSE and MILK AND COOKIES (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 1 more PET: BLINKY (48 in all)

* **BLINKY** the little reindeer (beat ELF KRAG) trots after you with a glowing red nose and finds 28 coins every 60 s
  (`HomePet.baby_reindeer()`).

## 6 campsite decorations (344 in all)

TOY CANOE (ROW, ROW, ROW YOUR BOAT!), OWL POST (HOO HOO! GOODNIGHT, CAMPERS!) (the two noisy ones are `HomeToys`),
CAMP BACKPACK, S'MORES PLATE, CAMP COOLER and CAMP SIGNPOST (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: CUBBY (47 in all)

* **CUBBY** the bear cub (beat BEAR KRAG) waddles after you in a red scarf and finds 27 coins every 60 s
  (`HomePet.bear_cub()`).

## 6 go-kart raceway decorations (338 in all)

TOY GO-KART (VROOM VROOM! FIRST PLACE!), START LIGHTS (3... 2... 1... GO!) (the two noisy ones are `HomeToys`),
TYRE STACK, FINISH ARCH, RACE HELMET and PIT TOOLBOX (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SHELBY (46 in all)

* **SHELBY** the racing turtle (beat SPEEDY KRAG) zooms after you in a red helmet and finds 27 coins every 60 s
  (`HomePet.race_turtle()`).

## 6 police station decorations (332 in all)

TOY POLICE CAR (WEE-OO WEE-OO! POLICE CAR!), TOY JAIL (CLANK! YOU'RE IN TOY JAIL!) (the two noisy ones are `HomeToys`),
BIG BADGE, STOP SIGN, POLICE DESK and DONUT BOX (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SNIFFY (45 in all)

* **SNIFFY** the police pup (beat ROBBER KRAG) trots after you and sniffs out 26 coins every 60 s (`HomePet.police_pup()`).

## 6 puppy park decorations (326 in all)

TOY DOG HOUSE (WOOF WOOF! COME ON IN!), BALL LAUNCHER (FETCH! GO GET THE BALL!) (the two noisy ones are `HomeToys`),
DOG BOWL, DOG BED, PAW PRINT RUG and BISCUIT JAR (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: WAGGY (44 in all)

* **WAGGY** the puppy (beat PUPPY KRAG) bounds after you and digs up 26 coins every 60 s (`HomePet.waggy_pup()`).

## 6 unicorn meadow decorations (320 in all)

ROCKING UNICORN (NEIGH! GIDDY UP, UNICORN!), RAINBOW SLIDE (WHEEE! RAINBOW RIDE!) (the two noisy ones are `HomeToys`),
MAGIC WAND, CLOUD CUSHION, RAINBOW RUG and CRYSTAL HEART (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: STARLA (43 in all)

* **STARLA** the baby unicorn (beat UNICORN KRAG) trots after you and finds 25 coins every 60 s (`HomePet.pony_pal()`).

## 6 bakery decorations (314 in all)

STAND MIXER (WHIRRRR! MIX MIX MIX!), CUPCAKE TOWER (SPRINKLES ON TOP! YUM!) (the two noisy ones are `HomeToys`),
BREAD BASKET, ROLLING PIN, COOKIE PLATE and FLOUR SACK (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: MUFFIN (42 in all)

* **MUFFIN** the cupcake (beat BAKER KRAG) hops after you and finds 25 coins every 60 s (`HomePet.cupcake_pal()`).

## 6 treehouse forest decorations (308 in all)

TOY TREEHOUSE (TREEHOUSE CLUB! NO KRAGS ALLOWED!), TIRE SWING (WHEEE! SWING HIGHER!) (the two noisy ones are
`HomeToys`), BIRDHOUSE, ACORN PILE, LOG BENCH and LITTLE PINE TREE (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: HAZEL (41 in all)

* **HAZEL** the squirrel (beat SQUIRREL KRAG) scampers after you and finds 24 coins every 60 s (`HomePet.squirrel_pal()`).

## 6 construction site decorations (302 in all)

TOY DIGGER (BEEP BEEP! DIG DIG DIG!), TOY CRANE (LIFT IT UP HIGH!) (the two noisy ones are `HomeToys`), WHEELBARROW,
BRICK PILE, ROAD BARRIER and CEMENT BAGS (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: DOZER (40 in all)

* **DOZER** the tiny bulldozer (beat DIGGER KRAG) trundles after you and digs up 24 coins every 60 s (`HomePet.mini_dozer()`).

## 6 fire station decorations (296 in all)

FIRE TRUCK (WEE-OO WEE-OO!), FIRE BELL (DING DING DING!) (the two noisy ones are `HomeToys`), FIRE HELMET,
EXTINGUISHER, HOSE REEL and FIRE LADDER (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: FRECKLES (39 in all)

* **FRECKLES** the spotty fire puppy (beat SMOKY KRAG) runs after you and finds 23 coins every 60 s (`HomePet.dal_pup()`).

## 6 movie studio decorations (290 in all)

STAGE LIGHT (LIGHTS! CAMERA! ACTION!), CLAPPERBOARD (TAKE ONE! ACTION!) (the two noisy ones are `HomeToys`), STAR TILE,
DIRECTOR'S CHAIR, MOVIE POSTER and FILM PROJECTOR (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: ROLLO (38 in all)

* **ROLLO** the little film reel (beat MOVIE KRAG) rolls after you and finds 23 coins every 60 s (`HomePet.reel_pal()`).

## 6 gooey gulch decorations (284 in all)

SLIME BUDDY (BLORP! HI FRIEND!), GOO FOUNTAIN (SPLOOSH!) (the two noisy ones are `HomeToys`), GOO LAMP, SLIME DRUM,
SLIPPERY SIGN and SLIME JAR (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SQUISH (37 in all)

* **SQUISH** the little slime (beat GOOP KRAG) bounces after you and finds 22 coins every 60 s (`HomePet.slime_pal()`).

## 6 monster truck rally decorations (278 in all)

MONSTER TRUCK (VROOM VROOM!), TRAFFIC LIGHT (GREEN MEANS GO!) (the two noisy ones are `HomeToys`), CHECKERED FLAG,
GIANT TYRE, GAS PUMP and TOOL CHEST (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: TURBO (36 in all)

* **TURBO** the little wind-up toy car (beat TRUCK KRAG) zooms after you and finds 22 coins every 60 s
  (`HomePet.toy_car()`).

## 6 skate park decorations (272 in all)

SKATE RAMP (WHEEE! KICKFLIP!), BIG SPEAKER (BOOM BOOM! DANCE TIME!) (the two noisy ones are `HomeToys`), GRAFFITI
BOARD, TRAFFIC CONE, SKATE HELMET and GIANT SNEAKER (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: OLLIE (35 in all)

* **OLLIE** the little turtle on a skateboard (beat SKATER KRAG) rolls after you and finds 21 coins every 60 s
  (`HomePet.skate_turtle()`).

## 6 robot lab decorations (266 in all)

ROBOT BUDDY (BEEP BOOP! HELLO FRIEND!), PLASMA BALL (BZZZT! SPARKLY!) (the two noisy ones are `HomeToys`), CONTROL
PANEL, OIL CAN, LAB FLASKS and ROBOT ARM (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BLEEP (34 in all)

* **BLEEP** the little hover robot (beat BOLT KRAG) floats along beside you and finds 21 coins every 60 s
  (`HomePet.hover_bot()`).

## 6 hero city decorations (260 in all)

HERO STATUE (TO THE RESCUE!), PHONE BOOTH (RING RING! HERO HOTLINE!) (the two noisy ones are `HomeToys`), COMIC
STACK, HERO MASK SIGN, FIRE HYDRANT and STAR TROPHY (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: CAPEY (33 in all)

* **CAPEY** the little puppy in a red cape and hero mask (beat CAPE KRAG) trots after you and finds 20 coins every
  60 s (`HomePet.cape_pup()`).

## 6 dragon peaks decorations (254 in all)

DRAGON STATUE (ROAAAR!), FIRE BOWL (NICE AND WARM!) (the two noisy ones are `HomeToys`), DRAGON EGG NEST, GOLD
HOARD, KNIGHT SHIELD and BONE BENCH (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: EMBER (32 in all)

* **EMBER** the little baby dragon (beat DRAGON KRAG) flies along beside you and finds 20 coins every 60 s
  (`HomePet.baby_dragon()`).

## 6 pyramid sands decorations (248 in all)

MUMMY CASE (MUMMY SAYS HI!), CAMEL TOY (HUMPH HUMPH!) (the two noisy ones are `HomeToys`), SPHINX STATUE,
GOLD PYRAMID, TALL OBELISK and TREASURE URN (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SCARAB (31 in all)

* **SCARAB** the shiny blue beetle (beat PHARAOH KRAG) finds 19 coins every 60 s (`HomePet.scarab_beetle()`).

## 6 pizza plaza decorations (242 in all)

PIZZA OVEN (PIZZA'S READY!), SPINNING PIZZA (MAMMA MIA!) (the two noisy ones are `HomeToys`), CAFE TABLE,
CHEESE WEDGE, PIZZA RUG and PASTA BOWL (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: PEPPER (30 in all)

* **PEPPER** the little mouse in a chef's scarf (beat PIZZA KRAG) finds 19 coins every 60 s (`HomePet.pizza_mouse()`).

## 6 alien planet decorations (236 in all)

FLYING SAUCER (BEEP BOOP!), ALIEN STATUE (HELLO, EARTHLING!) (the two noisy ones are `HomeToys`), CRYSTAL CLUSTER,
SATELLITE DISH, SPACE PLANT and MOON ROCK SEAT (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: ZIP (29 in all)

* **ZIP** the little three-eyed alien (beat ZORP KRAG) finds 18 coins every 60 s (`HomePet.baby_alien()`).

## 6 art park decorations (230 in all)

ARTIST EASEL (WHAT A PICTURE!), TWISTY SCULPTURE (OOOH, ART!) (the two noisy ones are `HomeToys`), CRAYON BOX,
PALETTE RUG, PAINT CANS and GIANT PENCIL (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: DOODLE (28 in all)

* **DOODLE** the rainbow chameleon (beat PAINT KRAG) finds 18 coins every 60 s (`HomePet.rainbow_chameleon()`).

## 6 ice cream island decorations (224 in all)

ICE CREAM TRUCK (DING DING! ICE CREAM!), GIANT MILKSHAKE (SLUUURP!) (the two noisy ones are `HomeToys`), GIANT
POPSICLE, SPRINKLE DONUT, CONE LAMP and SCOOP CHAIR (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SUNDAE (27 in all)

* **SUNDAE** the little seal (beat SCOOP KRAG) finds 17 coins every 60 s (`HomePet.baby_seal()`).

## 6 mushroom forest decorations (218 in all)

MUSHROOM HOUSE (TINY FAIRIES SAY HI!), GARDEN GNOME (HELLO THERE!) (the two noisy ones are `HomeToys`), MUSHROOM LAMP,
TREE STUMP, SNAIL STATUE and TOADSTOOL SEATS (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BUTTON (26 in all)

* **BUTTON** the little walking mushroom (beat SHROOM KRAG) finds 17 coins every 60 s (`HomePet.little_mushroom()`).

## 6 party town decorations (212 in all)

BIRTHDAY CAKE (HAPPY BIRTHDAY!), PINATA (WHACK! CANDY!) (the two noisy ones are `HomeToys`), BALLOON BUNCH,
PRESENT PILE, GUMBALL MACHINE and CUPCAKE LAMP (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SPRINKLES (25 in all)

* **SPRINKLES** the party pup (beat PARTY KRAG) finds 16 coins every 60 s (`HomePet.party_pup()`).

## 6 dreamland decorations (206 in all)

TEDDY BEAR (BIG HUG!), TOY SHEEP (BAAAA!) (the two noisy ones are `HomeToys`), MOON LAMP, STAR MOBILE, ROCKING HORSE
and DREAM CATCHER (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SNOOZY (24 in all)

* **SNOOZY** the sleepy owl (beat PAJAMA KRAG) flutters about and finds 15 coins every 60 s (`HomePet.sleepy_owl()`).

## 6 coral reef decorations (200 in all)

TOY OCTOPUS (BLUB BLUB!), FISH TANK (BLOOP!) (the two noisy ones are `HomeToys`), TOY SUBMARINE, CORAL LAMP,
GIANT SEA SHELL and STARFISH RUG (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: SNIPPY (23 in all)

* **SNIPPY** the little crab (beat OCTO KRAG) finds 14 coins in the sand every 60 s (`HomePet.little_crab()`).

## 6 safari savanna decorations (194 in all)

TOY ELEPHANT (TOOT TOOOOT!), BONGO DRUMS (BONGO BONGO!) (the two noisy ones are `HomeToys`), TOY GIRAFFE, SAFARI JEEP
(those four paintable), ACACIA TREE and LION ROCK (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: ZIGGY (22 in all)

* **ZIGGY** the baby zebra (beat LION KRAG) finds 13 coins in the grass every 60 s (`HomePet.baby_zebra()`).

## 6 wizard woods decorations (188 in all)

CAULDRON (BLUB BLUB BLUB!), FROG STATUE (RIBBIT!) (the two noisy ones are `HomeToys`), CRYSTAL BALL, WIZARD HAT (those
four paintable), SPELL BOOK and STAR LAMP (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: RIBBY (21 in all)

* **RIBBY** the little frog in a wizard hat (beat WIZARD KRAG) finds a gem every 80 s (`HomePet.wiz_frog()`).

## 6 sunny farm decorations (182 in all)

TOY TRACTOR (PUTT PUTT PUTT!), CHICKEN COOP (BAWK BAWK!) (the two noisy ones are `HomeToys`), WATERING CAN, MILK
CHURN (those four paintable), SUNFLOWERS and FARM GATE (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: PIGGLES (20 in all)

* **PIGGLES** the little pink pig (beat FARMER KRAG) sniffs out 12 coins every 60 s (`HomePet.farm_pig()`).

## 6 junkyard decorations (176 in all)

SCRAP MAGNET (ZZZZT!), JUNK ROBOT (BEEP BOOP CLANK!) (the two noisy ones are `HomeToys`), TYRE SWING, OIL DRUM (those
four paintable), SCRAP PILE and OLD SIGN (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: BOLTS (19 in all)

* **BOLTS** the tiny junk robot dog (beat JUNK KRAG) digs a gem out of the scrap every 80 s (`HomePet.junk_dog()`).

## 6 windy hill decorations (170 in all)

BIG FAN (WHOOSH!), WINDMILL (CREAK CREAK!) (the two noisy ones are `HomeToys`), KITE (those three paintable),
PINWHEELS, HAY BALES and WEATHER VANE (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: PUFF (18 in all)

* **PUFF** the little cloud (beat BALLOON KRAG) floats after you and blows 12 coins your way every 60 s
  (`HomePet.cloud_pet()`).

## 6 ninja garden decorations (164 in all)

LITTLE GONG (BONG!), NINJA DUMMY (HI-YA!) (the two noisy ones are `HomeToys`), RED GATE, BAMBOO POT (those four
paintable), CHERRY TREE and STONE LANTERN (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 1 more PET: MOCHI (17 in all)

* **MOCHI** the tiny ninja cat (beat NINJA KRAG) finds 11 coins every 60 s (`HomePet.ninja_cat()`).

## 6 fun house decorations (158 in all)

PUNCH BOX (POW!), JACK-IN-THE-BOX (SPROING!), BALL PIT (PLOP PLOP!) (the three noisy ones are `HomeToys`), FUNNY
MIRROR, STRIPED TENT (all five paintable) and JUGGLING PINS (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 bubble bath decorations (152 in all)

RUBBER DUCK (QUACK!), BUBBLE TUB (SPLASH!), SHOWER (SPLISH!) (the three noisy ones are `HomeToys`), BAR OF SOAP,
TOWEL RACK and SHAMPOO BOTTLE; all but the shower are paintable (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 6 playground decorations (146 in all)

TOY SEESAW (BOING!), SPRING HORSE (BOING BOING!), MERRY-GO-ROUND (WHEEE!) (the three noisy ones are `HomeToys`),
SWING SET, LITTLE SLIDE (all five paintable) and SANDBOX (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 game night decorations (140 in all)

BIG DOMINO (CLACK!), BIG DIE (ROLL!), GAME CHIPS (CHING!) (the three noisy ones are `HomeToys`), CHESS PAWN,
CHECKERS TABLE and HOUSE OF CARDS; the die, pawn and chips are paintable (`Decor.ITEMS`, models at the end of
`scripts/decor.gd`).

## 6 frosty rink decorations (134 in all)

BIG PUCK (CLACK!), HOCKEY GOAL (GOAL!), COCOA STAND (SLURP!) (the three noisy ones are `HomeToys`), HOCKEY STICKS,
SNOW FORT (all five paintable) and ICE PENGUIN (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 pinball decorations (128 in all)

BUMPER (BOING!), FLIPPER and SCORE SIGN (DING DING!) (all three paintable), BIG PINBALL, NEON STAR (glows) and BALL
LAUNCHER (SPROING!; the three noisy ones are `HomeToys`) (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 knights' fair decorations (122 in all)

FAIR TENT, BANNER and SHIELD RACK (paintable), HAY KNIGHT, TOY CATAPULT (TWANG!) and SUIT OF ARMOUR (CLANK!; both
are `HomeToys`) (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 train town decorations (116 in all)

TOY TRAIN (TOOT TOOT!), WATER TOWER, STATION BENCH and SUITCASES (all four paintable), RAILWAY SIGNAL (DING DING!)
and TRAIN LEVER (CLUNK!; the three noisy ones are `HomeToys`) (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 splash park decorations (110 in all)

SUN UMBRELLA, RUBBER RING, PADDLING POOL and ICE CREAM CART (all four paintable), BEACH BALL (BOING!) and LITTLE
GEYSER (SPLASH!; both are `HomeToys`) (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 festival decorations (104 in all)

PAPER LANTERN (glows), FESTIVAL GATE, BIG ROCKET and FESTIVAL STALL (all four paintable), FIRECRACKER BOX and BIG
DRUM (`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 tick tock decorations (98 in all)

GRANDFATHER CLOCK and ALARM CLOCK (both paintable), HOURGLASS, GOLDEN BELL, CUCKOO CLOCK and STOP CLOCK
(`Decor.ITEMS`, models at the end of `scripts/decor.gd`).

## 6 honey hive decorations (92 in all)

BEEHIVE, HONEY POT, HONEYCOMB, GIANT FLOWER (paintable), BUZZY BEE and HONEY SPOON (`Decor.ITEMS`, models at the
end of `scripts/decor.gd`).

## 6 robot factory decorations (86 in all)

BIG GEAR, GIANT MAGNET, TOY ROBOT, LITTLE CHIMNEY, STACK OF CRATES and BENT PIPE (`Decor.ITEMS`, models at the end
of `scripts/decor.gd`; the gear, robot and pipe can be painted).

## 6 wild west decorations (80 in all)

HAY BALE, WAGON WHEEL, TNT BARREL (it never goes off at home), WATER TOWER, STONE FIRE PIT and HAT ON A POST.

## 6 sports decorations (74 in all)

LITTLE GOAL, BOMB BALL, BASKET HOOP, WINNERS' PODIUM, GOLD CUP and SCOREBOARD (`Decor.ITEMS`, models at the end
of `scripts/decor.gd`, icons `art/decor_<id>.png`).

## Coin cloud (`main.gd` `_make_coin_cloud`)

In the toy look every coin in a level is one instance of a single `MultiMesh` (`coin_cloud`), so 100 coins are one
draw call instead of 100. The coin nodes stay as plain `Node3D`s (position, spin, magnet pull, pick-up all work on
them as before); `_set_coin` copies a coin's transform into the cloud and into `coin_xf` (a mirror the tests read,
because the headless renderer can't read a MultiMesh back), and `_coin_gone` shrinks a picked-up coin to nothing.
`Main.coin_cloud_on = false` goes back to one mesh per coin. Test: `tests/coincloud_check.gd`.

## Decorations that do something (`scripts/hometoys.gd`)

Walk up to one at home (not while building) and it wobbles and makes its sound: the **FIRECRACKER BOX** counts
3, 2, 1 and shoots real fireworks (it never hurts and the box stays), the **BIG ROCKET** sends one up, the
**GOLDEN BELL** goes DONG!, the **BIG DRUM** BOOM!, the **ALARM CLOCK** RIIING!, the **CUCKOO CLOCK** CUCKOO!, the
**STOP CLOCK** TICK TOCK!, the **TOY ROBOT** BEEP BOOP! and the **BUZZY BEE** BZZZ! (`HomeToys.TOYS`). It's ready
again once you've stepped `AWAY` from it. Test: `tests/hometoys_check.gd`.

## BOP THE KRAGS (home, `scripts/bop.gd`)

Six barrels in two rows and a star button in front (`BopGame`, `main.gd` `bop`). Step on the star: a `TIME` s
round starts and wooden KRAG JR heads pop up (`pop`), at most two at once, a new one every `NEXT` s, each up for
`up_time()` (`UP`, shorter as you score, never under `UP_MIN`). Run into one (`TOUCH`) = BOP: a point and
`BOP_COINS`. One pop in about five is a **BLUE BOMB** (`BOMB_CHANCE`): touching it costs `BOMB_COST` points (it
never hurts). `GEM_AT` bops in a round wins a gem; the best round is saved (`bop_best`). `spot` looks for a flat
free patch clear of everything else at home (`patch_free`). Test: `tests/bop_check.gd`.

## GOAL KICK (home, `scripts/goalkick.gd`)

A little football pitch at home: a bomb ball waits on the white spot (it never moves by itself) and a wooden
KRAG **keeper** slides from post to post on the goal line (`keeper_off`, `KEEP_SPAN`). Run into the ball and you
KICK it the way you ran. When it crosses the line (`DIST` away): between the posts and past the keeper is a
**GOAL!** (`GOAL_COINS`, plus `ROW_COINS` for every goal already in your row; every `GEM_EVERY`th in a row a gem),
into the keeper is SAVED, wide (or the `FUSE` running out) is MISSED, and the row starts again. The keeper gets
faster with your row (`keeper_speed`, never past `KEEP_MAX`). Step `REARM` away for a new ball. Your longest row
is saved (`goal_best`). `spot` keeps clear of BOMB BOWLING, the rocket, the signs and the other things at home
(`pitch_free`). Test: `tests/goal_check.gd`.

The TROPHY PLAZA now has 5 rows (`Trophies.ROWS`, room for 30 bosses).

## The block atlas is a grid

`art/atlas.png` holds every block picture in rows of `Level.ATLAS_COLS` (16), 72 px a tile (`gen_art.atlas()`,
`Level._cube_mesh`). It used to be one long row, which at 58 tiles was 4176 px wide: wider than the 4096 px some
phones can load as one texture. Keep it a grid when adding blocks.

## The SKY TRAIN at home (`scripts/skytrain.gd`)

* A toy train waits at a little station near your house (`SkyTrain.home_spot`, away from the HOME CANNON). Walk
  into it and it carries you up and round a loop of track in the sky (`R` 34 blocks, `HIGH` 15 up, `LAP` 34 s),
  then back down. **JUMP** hops off anywhere (the empty train rolls home by itself); a whole lap pays `LAP_COINS`.
* The track's height (`ys`, `N` points) is the ramp profile, lifted wherever a hill is in the way; the sleepers and
  rails are baked into one mesh. The train is `Trains.build_train`. `main.gd` `sky_train`.
* Test: `tests/skytrain_check.gd`.

## Workshop page 13 (104 pieces)

LONG BUBBLES (`bubble_far`), STICKY BUBBLES (`bubble_trap`), SOAPY BUBBLES (`bubble_dmg`), BUBBLE PURSE
(`bubble_coins`), QUICK REFILL (`bubble_cool`), MORE BUBBLES (`pop_count`), POP PURSE (`pop_coins`) and POP BANK
(`pop_more`).

## Workshop page 12 (96 pieces)

HEAVY BALL (`seesaw_dmg`), BIG BALL (`seesaw_blast`), SMART BALL (`seesaw_aim`), BALL PURSE (`seesaw_coins`), QUICK
BALL (`seesaw_rest`), SPRINGY PLANK (`seesaw_hop`), TOSS PURSE (`toss_coins`) and TOSS BANK (`toss_more`).

## Workshop page 11 (88 pieces)

HEAVY DOMINOES (`domino_dmg`), WIDE DOMINOES (`domino_wide`), DOMINO PURSE (`domino_coins`), QUICK SET-UP
(`domino_rest`), RUN PURSE (`run_coins`), RUN BANK (`run_more`), PING SPRING (`ping_up`) and STICK WAX (`slap_push`).

## Workshop page 10 (80 pieces)

WAXED PUCKS (`puck_fast`), LONG SLIDE (`puck_far`), HEAVY PUCKS (`puck_dmg`), WIDE PUCKS (`puck_wide`), PUCK PURSE
(`puck_coins`), PUCK WHISTLE (`puck_home`), GOAL PURSE (`pond_coins`) and GOAL BANK (`pond_more`).

## Workshop page 9 (72 pieces)

SUPER SPRINGS (`bumper_hop`), BUMPER BANK (`bumper_pays`), GOLDEN BUMPERS (`bumper_coins`), HARD RUBBER
(`bumper_dmg`), BIG BOOMERANG (`boomer_dmg`), LONG THROW (`boomer_far`), TWIN BOOMERANGS (`boomer_more`) and
BOOMERANG PURSE (`boomer_coins`).

## Workshop page 8 (64 pieces)

FAST CRANK (`catapult_rest`), BIG ROCK (`rock_wide`), HEAVY ROCK (`rock_dmg`), KNIGHT'S PURSE (`rock_coins`), LONG
LIGHTNING (`bolt_more`), FAR LIGHTNING (`bolt_far`), SKY TRAIN PASS (`sky_coins`) and FAST SKY TRAIN (`sky_lap`).

## Workshop page 7 (56 pieces)

BIG SPOUT (`geyser_up`), BUSY GEYSERS (`geyser_rest`), SPLASH PURSE (`geyser_coins`), EXPRESS TRAIN (`train_rest`),
COWCATCHER (`train_wide`), HEAVY TRAIN (`train_dmg`), GOLDEN TICKET (`train_coins`) and TOY BOX (`toy_coins`: coins
when a decoration at home plays). The LASSO now also works on ROBO, BUZZ, CLOCK, ROCKET, BLAZE and STEAM KRAG.

## 1 more PET: POPSY (16 in all)

* **POPSY** the tiny jack-in-the-box (beat GIGGLE KRAG) pops up with a gem every 80 s (`HomePet.jack()`).

## 1 more PET: QUACKERS (15 in all)

* **QUACKERS** the rubber duck in a shower cap (beat MUCKY KRAG) finds you 10 coins every 60 s (`HomePet.bath_duck()`).

## 1 more PET: BOUNCY (14 in all)

* **BOUNCY** the little red ball (beat TEETER KRAG) bounces you 9 coins every 60 s (`HomePet.ball()`).

## 1 more PET: DOTTY (13 in all)

* **DOTTY** the little die (beat DOMINO KRAG) rolls you a gem every 80 s (`HomePet.die()`).

## 1 more PET: WADDLES (12 in all)

* **WADDLES** the penguin in a hockey helmet (beat HOCKEY KRAG) slides you 8 coins every 60 s (`HomePet.penguin()`).

## 1 more PET: DING (11 in all)

* **DING** the pinball (beat PINBALL KRAG) rings up 7 coins every 60 s (`HomePet.pinball()`).

## 2 more PETS: CHUFF and TROT (10 in all)

* **CHUFF** the tiny steam engine (beat STEAM KRAG) puffs out 6 coins every 60 s; **TROT** the pony (beat KNIGHT
  KRAG) digs up 2 ore every 75 s (`HomePet.KINDS`, models `engine()` / `pony()`, `tests/pet_check.gd`).

## 2 more PETS: FIZZ and SPLISH (8 in all)

* **FIZZ** the tiny firework (beat ROCKET KRAG) pops out 5 coins every 55 s; **SPLISH** the rubber duck (beat BLAZE
  KRAG) finds 1 SAPPHIRE every 90 s. Models: `HomePet.sparkler()`, `duck()`.

## 3 more PETS: BOLT, BUZZY and TOCK (6 in all, `scripts/pet.gd`)

* **BOLT** the tiny one-wheeled robot (beat ROBO KRAG) digs up 2 ORE (iron, gold or diamond) every 70 s,
  **BUZZY** the bee (beat BUZZ KRAG) brings 2 coins of honey money every 50 s, and **TOCK** the cuckoo (beat
  CLOCK KRAG) finds 4 coins every 65 s. Models: `HomePet.robot()`, `bee()`, `cuckoo()`.
* Test: `tests/pet_check.gd`.

## More PETS at home: POLLY and WISP (`scripts/pet.gd`)

* `HomePet.KINDS`: **PIP** the baby dino (beat REX KRAG), **POLLY** the parrot (beat CAPTAIN KRAG: she flies
  beside you and finds a GEM every 80 s) and **WISP** the little ghost (beat SPOOK KRAG: he floats after you and
  finds 3 coins every 60 s). `HomePet.owned(g)` lists the ones this file has; `main.gd` keeps them in `pets`.
* Each has its own `slot` in the line (it follows 1.3 blocks farther back per slot), its name over its head,
  and gives a heart when you come close.
* Test: `tests/pet_check.gd`.

## PIP THE BABY DINO (a pet at home, `scripts/pet.gd`)

Beat REX KRAG once (`HomePet.has`: `cleared_w.dino`) and a baby dino lives at your home (`game.pet`, made in
`enter_home`). He follows whoever you steer in little hops (`FOLLOW`, `SPEED`), pops up beside you when you're far
away (`FAR`: after the cannon or a flight), says "PIP loves you!" when you come close (`PET`, every `PET_EVERY` s)
and digs up a coin every `DIG_EVERY` s while he sits near you. The model is `Toys.baby_dino` (the same one REX
KRAG's eggs hatch). Test: `tests/pet_check.gd`.

### Less memory, fewer triangles

* In the 3D TOYS look a character's pictures aren't shown, so `Actor.reskin` loads only the first one
  (every animation frame points at it): about 16 MB less texture memory in a world.
* Far-away trees (`Toys.TREE_FAR` = 40 blocks) swap to a simple mesh with no ink outline and no shadow
  (`Toys._tree_far`, `visibility_range_begin/end`; `tests/glue_check.gd`).
* `tools/drawstats.gd` counts a MultiMesh's visible blocks (not its spare room).
