class_name Foe
extends Actor
## Bad guys. Each kind is picked with `kind` and runs its own little brain in tick().

var kind := "grumbler"
var dir := -1.0
var t := 0.0
var state := "idle"
var state_t := 0.0
var cool := 0.0
var dying := -1.0
var home := Vector3.ZERO
var target := Vector3.ZERO
var stompable := true
var harmless := false   # touching it doesn't hurt right now (a SLABBY lying flat)
var stuck_t := 0.0      # stuck in HONEY (honey.gd): can't move, can't hurt you
var unstick_t := 0.0    # ... and can't get stuck again for this long
var time_stop := false  # ... frozen by a STOP CLOCK (stopclock.gd): stock-still, no wriggling
var is_boss := false
var safe_t := 0.0
var alert: Label3D
var heading := Vector3.RIGHT  # open worlds: which way it's walking (any direction)
var chain_root: Node3D        # CHOMPY: its post and chain
var grow := 1.0               # SNOWBALL ROLLER: gets bigger as it rolls
var turn_t := 0.0
var atk_i := 0                # walking bosses: which attack comes next
var stomps := 0               # how many jumps left in this stomp attack
var rebuilt := false          # DRY KRAG falls apart once, then gets back up
var blue := false             # a BLUE BOMB (kind "bomber"): stays where it is, a bigger blue BOOM
var grabbed := false          # held / swung / thrown by a hero (grab.gd moves it)
var ambush := false           # KRAG JR. AMBUSH: he swoops in out in the open world (not his castle)
var throw_hit := false
var giant_t := 0.0            # WONDER KING KRAG: GIANT for a while (bigger body, bigger box)
var base_box := Vector2.ZERO  # (hw, height) before he went giant        # KING BOMBO: only a throw onto the summit hurts him


func init(lv: Level, k: String, pos: Vector3) -> void:
	kind = k
	home = pos
	match k:
		"grumbler":
			setup(lv, {"walk": ["grumbler_1", "grumbler_2"], "flat": ["grumbler_flat"]}, 1.2, 16, k)
			hw = 0.42; height = 0.95; hp = 3
		"skelly":
			setup(lv, {"walk": ["skelly_1", "skelly_2"], "aim": ["skelly_aim"]}, 1.9, 21, k)
			hw = 0.3; height = 1.5; hp = 4
		"penguin":
			setup(lv, {"walk": ["penguin_1", "penguin_2"], "slide": ["penguin_slide"], "flat": ["penguin_flat"]}, 1.5, 18, k)
			hw = 0.36; height = 1.0; hp = 3
		"scorpion":
			setup(lv, {"walk": ["scorpion_1", "scorpion_2"], "aim": ["scorpion_strike"], "flat": ["scorpion_flat"]}, 1.2, 16, k)
			hw = 0.45; height = 0.7; hp = 4
		"buzzer":
			setup(lv, {"walk": ["buzzer_1", "buzzer_2"], "dive": ["buzzer_dive"]}, 1.5, 80, k)
			hw = 0.35; height = 0.8; hp = 1
		"hopper":
			setup(lv, {"walk": ["hopper_1"], "jump": ["hopper_jump"]}, 1.6, 16, k)
			hw = 0.42; height = 0.9; hp = 2
		"boohoo":
			setup(lv, {"walk": ["boohoo_1"], "shy": ["boohoo_shy"]}, 1.7, 72, k)
			hw = 0.4; height = 1.0; hp = 2
		"bomber":
			setup(lv, {"walk": ["bomber_1", "bomber_2"], "lit": ["bomber_lit"]}, 1.5, 12, k)
			hw = 0.38; height = 0.95; hp = 1
		"bluebomb":   # BLUE BOMB: a bomber in blue (Blue Bomb Battlefield, BOOM KRAG's bombs)
			setup(lv, {"walk": ["bluebomb_1", "bluebomb_2"], "stand": ["bluebomb_1"], "lit": ["bluebomb_lit"]}, 1.5, 12, k)
			hw = 0.38; height = 0.95; hp = 1
			kind = "bomber"
			blue = true
		"chompy":
			setup(lv, {"walk": ["chompy_1"], "bite": ["chompy_bite"]}, 1.9, 24, k)
			hw = 0.55; height = 1.1; hp = 6; stompable = false
		"spiky":
			setup(lv, {"walk": ["spiky_1", "spiky_2"]}, 1.5, 12, k)
			hw = 0.42; height = 0.75; hp = 3; stompable = false
		"bat":
			setup(lv, {"hang": ["bat_hang"], "walk": ["bat_1", "bat_2"]}, 1.4, 120, k)
			hw = 0.3; height = 0.6; hp = 1; state = "hang"
		"mummy":
			setup(lv, {"walk": ["mummy_1", "mummy_2"]}, 1.9, 16, k)
			hw = 0.3; height = 1.5; hp = 4
		"roller":
			setup(lv, {"walk": ["roller_1", "roller_2"]}, 1.6, 20, k)
			hw = 0.45; height = 1.0; hp = 1
		"cactusman":
			setup(lv, {"walk": ["cactusman_1"], "throw": ["cactusman_throw"]}, 1.8, 16, k)
			hw = 0.35; height = 1.5; hp = 3; stompable = false
		"slabby":   # SLABBY: a grumpy stone slab. It falls flat to squash you; pound its back while it's down
			setup(lv, {"walk": ["slabby_1"], "tip": ["slabby_tip"], "fall": ["slabby_down"], "down": ["slabby_down"], "rise": ["slabby_tip"]}, 2.0, 8, k)
			hw = 0.5; height = 1.7; hp = 3; stompable = false
		"bumpo":   # BUMPO: a horned ball that SHOVES you (no heart lost). Hit him and HE slides: into the lava!
			setup(lv, {"walk": ["bumpo_1", "bumpo_2"], "ready": ["bumpo_angry"], "charge": ["bumpo_angry", "bumpo_2"], "shoved": ["bumpo_angry"]}, 1.7, 12, k)
			hw = 0.48; height = 1.05; hp = 6; harmless = true
		"snoozy":   # SNOOZY: a big flower fast asleep. Tiptoe up and bop it; run and it wakes up and BITES
			setup(lv, {"walk": ["snoozy_1"], "sleep": ["snoozy_sleep"], "wake": ["snoozy_1"], "bite": ["snoozy_bite", "snoozy_1"]}, 1.9, 6, k)
			hw = 0.42; height = 1.5; hp = 4; harmless = true; state = "sleep"
		"thumper":  # THUMPER: a grumpy stone block hanging in the air. Walk under it and it SLAMS down
			setup(lv, {"walk": ["thumper_1"], "shake": ["thumper_angry"], "slam": ["thumper_angry"], "down": ["thumper_angry"], "rise": ["thumper_1"]}, 1.6, 4, k)
			hw = 0.7; height = 1.5; hp = 99; harmless = true; stompable = false
			position = pos + Vector3(0, THUMP_HIGH, 0)
		"peeper":   # PEEPER: a big eye that watches you. Nothing hurts it: run a circle round it and it gets dizzy and POPS
			setup(lv, {"walk": ["peeper_1"], "dizzy": ["peeper_dizzy"]}, 1.6, 6, k)
			hw = 0.5; height = 1.3; hp = 99; stompable = false
		"biggrumbler":
			setup(lv, {"walk": ["grumbler_1", "grumbler_2"], "charge": ["grumbler_1", "grumbler_2"], "flat": ["grumbler_flat"]}, 2.6, 16, k)
			hw = 0.85; height = 2.0; hp = 12
		"kragjr":
			setup(lv, {"fly": ["kragjr_1", "kragjr_2"], "angry": ["kragjr_angry"], "hurt": ["kragjr_hurt"]}, 2.6, 46, k)
			hw = 0.95; height = 1.7; hp = 18; is_boss = true; state = "sleep"
		"drykragjr":
			setup(lv, {"fly": ["drykragjr_1", "drykragjr_2"], "angry": ["drykragjr_angry"], "hurt": ["drykragjr_hurt"]}, 2.6, 46, k)
			hw = 0.95; height = 1.7; hp = 18; is_boss = true; state = "sleep"
		"kingbombo":   # KING BOMBO: the big bomb king on the summit (grab him from behind!)
			setup(lv, {"walk": ["kingbombo_1", "kingbombo_2"], "lit": ["kingbombo_angry"], "dizzy": ["kingbombo_dizzy"]}, 3.0, 10, k)
			hw = 0.9; height = 2.2; hp = 3; state = "sleep"; stompable = false
		_:
			if Bosses.is_boss(k):   # a walking boss: a Kragling, King Krag or Dry Krag
				var big: bool = Bosses.INFO[k].get("big", false)
				var frames := {"walk": [k + "_1", k + "_2"], "attack": [k + "_attack"], "hurt": [k + "_hurt"],
					"spin": [k + "_spin"], "tired": [k + "_hurt"], "bones": [k + "_hurt"], "angry": [k + "_attack"]}
				setup(lv, frames, 3.8 if big else 2.5, 10, k)
				hw = 1.0 if big else 0.6; height = 2.6 if big else 1.7; hp = 18; is_boss = true; state = "sleep"
	max_hp = hp
	position = pos
	if model and not is_boss:   # the round blob under them is shadow enough (real ones cost a lot on a phone)
		for mi in Toys._all_meshes(model):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	play(sprite_anim_default())
	if k == "bat":
		play("hang")
	if k == "biggrumbler":
		show_health()   # a mini-boss: you can see how much health it has left
	if k == "chompy":
		_make_chain(lv, pos)
	alert = Label3D.new()
	alert.text = "!"
	alert.font_size = 96
	alert.outline_size = 18
	alert.modulate = Color("ff3b3b")
	alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert.no_depth_test = true
	alert.pixel_size = 0.01
	alert.position.y = height + 0.9
	alert.visible = false
	add_child(alert)


func sprite_anim_default() -> String:
	return "fly" if Bosses.flies(kind) else "walk"


## The name shown on the boss health bar.
func boss_name() -> String:
	return Bosses.name_of(kind)


func hurt(n: int, game) -> void:
	if dying >= 0 or safe_t > 0:
		return
	if kind == "bomber" and state != "lit":   # hitting a bomb lights its fuse
		_light(game)
		return
	if kind == "kingbombo" and not throw_hit:   # stomps and shots just bounce off him
		flash_t = 0.15
		game.sfx("bonk", -6)
		return
	throw_hit = false
	if shadowy():   # a shadow (or a ghost): everything goes right through him
		safe_t = 0.3
		game.sfx("swap", -8)
		game.fx.text(position + Vector3(0, height + 0.6, 0), "WHOOSH!", Color("b9a8ff"), 56, 0.8)
		return
	if kind in ["shadowkrag", "spookkrag"]:   # caught in the light: every hit counts double
		n *= 2
	if kind in ["captainkrag", "rexkrag", "discokrag", "stiltkrag", "champkrag", "banditkrag", "robokrag", "buzzkrag", "clockkrag", "rocketkrag", "blazekrag", "steamkrag", "knightkrag", "pinballkrag", "hockeykrag", "dominokrag", "teeterkrag", "muckykrag", "gigglekrag", "ninjakrag", "balloonkrag", "junkkrag", "farmkrag", "wizkrag", "lionkrag", "octokrag", "pajamakrag", "partykrag", "shroomkrag", "scoopkrag", "paintkrag", "zorpkrag", "pizzakrag", "pharaohkrag", "dragonkrag", "capekrag", "boltkrag", "skaterkrag", "truckkrag", "goopkrag", "moviekrag", "smokykrag", "diggerkrag", "squirrelkrag", "bakerkrag", "unicornkrag", "puppykrag", "robberkrag", "speedkrag", "bearkrag", "elfkrag", "bookkrag", "magickrag", "coasterkrag", "subkrag", "astrokrag", "pixelkrag", "chocokrag", "rainbowkrag", "owlkrag", "kittykrag", "pilotkrag", "gumballkrag", "frogkrag", "wafflekrag", "shopkrag", "teacherkrag", "megabombkrag", "chomperkrag", "sockkrag", "stormkrag", "golferkrag", "snowballkrag", "blossomkrag", "tikikrag", "burgerkrag", "noodlekrag", "plungerkrag", "foghornkrag", "tacokrag", "popcornkrag", "bouncekrag"]:
		if kind == "stiltkrag" and armoured() and game.tramp_air:   # a stomp from a trampoline bounce
			timber(game)
			return
		if armoured():   # anchor armour: only a cannonball gets through (REX KRAG: a baby dino's bite; DISCO KRAG: DANCE POWER)
			flash_t = 0.12
			safe_t = 0.3
			game.sfx("bonk", -4)
			game.fx.text(position + Vector3(0, height + 0.6, 0), {"captainkrag": "CLANG!", "rexkrag": "TOO FIERCE!", "discokrag": "TOO GROOVY!", "stiltkrag": "TOO TALL!", "champkrag": "TOO TOUGH!", "banditkrag": "TOO QUICK!", "robokrag": "STEEL!", "buzzkrag": "TOO FAST!", "clockkrag": "DODGED!", "rocketkrag": "TOO JUMPY!", "blazekrag": "TOO HOT!", "steamkrag": "TOO HEAVY!", "knightkrag": "TOO SHINY!", "pinballkrag": "TOO BOUNCY!", "hockeykrag": "TOO PADDED!", "dominokrag": "TOO STURDY!", "teeterkrag": "TOO STRONG!", "muckykrag": "TOO MUDDY!", "gigglekrag": "TOO SILLY!", "ninjakrag": "TOO SNEAKY!", "balloonkrag": "TOO FLOATY!", "junkkrag": "TOO RUSTY!", "farmkrag": "TOO MUDDY!", "wizkrag": "TOO MAGICAL!", "lionkrag": "TOO WILD!", "octokrag": "TOO SLIPPERY!", "pajamakrag": "TOO WIDE AWAKE!", "partykrag": "TOO BOUNCY!", "shroomkrag": "TOO BIG!", "scoopkrag": "TOO STICKY!", "paintkrag": "TOO ARTSY!", "zorpkrag": "TOO SPACEY!", "pizzakrag": "TOO CHEESY!", "pharaohkrag": "TOO ROYAL!", "dragonkrag": "TOO SCALY!", "capekrag": "TOO SUPER!", "boltkrag": "TOO METAL!", "skaterkrag": "TOO RAD!", "truckkrag": "TOO REVVED UP!", "goopkrag": "TOO GOOEY!", "moviekrag": "TOO FAMOUS!", "smokykrag": "TOO SMOKY!", "diggerkrag": "TOO HARD-HATTED!", "squirrelkrag": "TOO BUSHY!", "bakerkrag": "TOO CRUSTY!", "unicornkrag": "TOO SPARKLY!", "puppykrag": "TOO FLUFFY!", "robberkrag": "TOO TRICKY!", "speedkrag": "TOO SPEEDY!", "bearkrag": "TOO GRUMPY!", "elfkrag": "TOO JOLLY!", "bookkrag": "TOO CLEVER!", "magickrag": "TOO TRICKSY!", "coasterkrag": "TOO TWIRLY!", "subkrag": "TOO SALTY!", "astrokrag": "TOO COSMIC!", "pixelkrag": "TOO GLITCHY!", "chocokrag": "TOO SUGARY!", "rainbowkrag": "TOO COLORFUL!", "owlkrag": "TOO SHADOWY!", "kittykrag": "TOO PURRFECT!", "pilotkrag": "TOO HIGH-FLYING!", "gumballkrag": "TOO STRETCHY!", "frogkrag": "TOO SLIPPERY!", "wafflekrag": "TOO CRISPY!", "shopkrag": "TOO BUSY SHOPPING!", "teacherkrag": "TOO CLEVER!", "megabombkrag": "TOO BOMB-PROOF!", "chomperkrag": "TOO CHOMPY!", "sockkrag": "TOO STINKY!", "stormkrag": "TOO DRY!", "golferkrag": "TOO FANCY!", "snowballkrag": "TOO TOASTY!", "blossomkrag": "TOO PETAL-PROOF!", "tikikrag": "TOO HARD-HEADED!", "burgerkrag": "TOO GREASY!", "noodlekrag": "TOO TANGLY!", "plungerkrag": "TOO SQUEAKY CLEAN!", "foghornkrag": "TOO FOGGY!", "tacokrag": "TOO CRUNCHY!", "popcornkrag": "TOO POPPY!", "bouncekrag": "TOO SQUISHY!"}[kind], Color("9fd0ff"), 56, 0.8)
			return
		n *= 2   # dizzy from a cannonball: every hit counts double
	if kind == "titankrag":
		if not titan_small():   # a giant: stomps and shots just bounce off
			flash_t = 0.12
			safe_t = 0.3
			game.sfx("bonk", -4)
			game.fx.text(position + Vector3(0, height + 0.6, 0), "TOO BIG!", Color("ffd23a"), 56, 0.8)
			return
		n *= 3   # the little guy: every hit counts three times
	if kind == "thumper":   # solid stone: nothing hurts it
		flash_t = 0.12
		game.sfx("bonk", -6)
		return
	if kind == "peeper" and not spun:   # it just blinks: only running rings round it works
		flash_t = 0.12
		safe_t = 0.3
		game.sfx("bonk", -6)
		game.fx.text(position + Vector3(0, height + 0.5, 0), "BLINK!", Color("9fd0ff"), 48, 0.7)
		return
	if kind == "snoozy" and state == "sleep":   # caught napping: one bop does it
		n = 99
	if kind == "bumpo":   # every hit sends him sliding away from you (into the lava, with luck)
		var from: Vector3 = game.leader().position
		var away := Vector3(position.x - from.x, 0, position.z - from.z)
		push = (away.normalized() if away.length() > 0.05 else -facing) * BUMPO_SLIDE
		state = "shoved"
		state_t = 0
		alert.visible = false

	if state == "heap":   # DRY KRAG in a heap of bones: can't be hurt
		return
	hp -= n
	flash_t = 0.35
	if game.has_method("hit_stop"):   # a boss hit lands with a little freeze
		game.hit_stop(0.07 if is_boss else 0.03)
		if game.hud and game.cam:
			game.hud.pop_number(n, global_position + Vector3(0, height, 0))
	if kind == "drykrag" and hp <= 0 and not rebuilt:   # falls apart... and gets back up once!
		rebuilt = true
		hp = 0
		state = "heap"
		state_t = 0
		vel = Vector3.ZERO
		alert.visible = false
		game.sfx("boss_down")
		game.fx.shake = 0.8
		game.fx.burst(position + Vector3(0, 1.0, 0), Color("e9e4d4"), 20, 5, 6)
		game.hud.say("DRY KRAG FELL APART!", "...wait. The bones are moving!", 2.6)
		show_health()
		return
	if is_boss:
		safe_t = 0.55
		game.sfx("boss_hit")
	show_health()
	game.fx.burst(position + Vector3(0, height * 0.5, 0.3), Color(1, 1, 1), 8, 3.0)
	if hp <= 0:
		die(game)


func die(game) -> void:
	dying = 0.0
	alert.visible = false
	if bar:
		bar.visible = false
	game.sfx("boss_down" if is_boss else "stomp")
	if kind in ["grumbler", "penguin", "scorpion", "biggrumbler"]:
		play("flat")
	if ambush:   # KRAG JR. AMBUSH beaten: a big reward, and he flies off crying
		game.coins += 18
		game.super_charge = 1.0
		game.fx.text(position + Vector3(0, 2.6, 0), "+20!", Color("ffd23a"), 72)
		game.hud.say("KRAG JR. RAN AWAY!", "+20 COINS and a full SUPER bar!", 2.6)
		if game.fireworks:
			game.fireworks.play_show_ahead("boss")
	if kind == "biggrumbler":   # a mini-boss: a big reward
		game.coins += 8
		game.fx.text(position + Vector3(0, 2.6, 0), "+10!", Color("ffd23a"), 64)
		game.hud.say("BIG GRUMBLER BEATEN!", "Bonk the ? block it was guarding!", 2.2)
	if chain_root:
		chain_root.queue_free()
		chain_root = null
	game.on_foe_beaten(self)


func remove() -> void:
	if chain_root:
		chain_root.queue_free()
		chain_root = null
	super()


func tick(dt: float, game) -> void:
	t += dt
	safe_t = maxf(0, safe_t - dt)
	if dying >= 0:
		dying += dt
		if kind in ["grumbler", "penguin", "scorpion", "biggrumbler"]:
			squash = Vector2(1.0, 1.0)
		elif kind in FOES2 or kind == "kingbombo":   # squish flat and pop
			squash = Vector2(1.0 + dying * 1.2, maxf(0.15, 1.0 - dying * 2.5))
		elif kind == "skelly":
			spin_t = 0.3
			position.y -= dt * 3
		else:
			spin_t = 0.3
			position += Vector3(dt * 4, dt * 9, 0)
		if dying > (2.2 if is_boss else 0.7):
			remove()
		update_shadow()
		animate(dt)
		return
	unstick_t = maxf(0, unstick_t - dt)
	if stuck_t > 0:   # stuck in honey: it wriggles on the spot
		stuck_t -= dt
		vel = Vector3.ZERO
		harmless = stuck_t > 0
		if not time_stop:
			squash = Vector2(1.0 + 0.08 * sin(t * 18.0), 1.0 - 0.08 * sin(t * 18.0))
		if stuck_t <= 0:
			squash = Vector2.ONE
			unstick_t = 0.0 if time_stop else 3.0
			time_stop = false
		elif time_stop:   # stock-still: not even its feet move
			update_shadow()
			return
		animate(dt)
		update_shadow()
		return
	var lead: Actor = game.leader()
	if level.open:
		asleep = false
		_tick_open(dt, game, lead)
		if position.y < -6:
			remove()
			return
		if asleep:   # far away and standing still: nothing to animate
			return
		animate(dt, 5 if kind != "kragjr" else 6)
		update_shadow()
		return
	match kind:
		"grumbler":
			_grumbler(dt, game, lead)
		"skelly":
			_skelly(dt, game, lead)
		"kragjr":
			_kragjr(dt, game, lead)
		"penguin":
			_penguin(dt, game, lead)
		"scorpion":
			_scorpion(dt, game, lead)
	if position.y < -6:
		remove()
		return
	animate(dt, 5 if kind != "kragjr" else 6)
	update_shadow()


# ------------------------------------------------------------------ open worlds: walk any way
const FAR_HIDE := 66.0
var far_hidden := false
var asleep := false            # this frame it was too far away to do anything


func _tick_open(dt: float, game, lead: Actor) -> void:
	var to := lead.position - position
	var flat := Vector3(to.x, 0, to.z)
	var dist := flat.length()
	if grabbed:
		return   # in someone's hands (grab.gd moves it)
	if not is_boss and not ambush and dist > 40 and kind != "kingbombo":
		if model and far_hidden != (dist > FAR_HIDE):
			far_hidden = dist > FAR_HIDE   # a 3D toy is 20 parts: don't draw it when it's a dot in the mist
			model.visible = not far_hidden
		asleep = true
		return   # far away: sleep (saves time on the tablet)
	if far_hidden:
		far_hidden = false
		model.visible = true
	state_t += dt
	match kind:
		"kingbombo":
			_kingbombo(dt, game, lead, flat, dist)
		"grumbler":
			_wander(dt, 1.7)
			squash = Vector2(1.0 + sin(t * 10) * 0.04, 1.0 - sin(t * 10) * 0.04)
		"penguin", "scorpion":
			var near := 7.0 if kind == "penguin" else 3.8
			var fast := 7.5 if kind == "penguin" else 8.0
			match state:
				"idle":
					play("walk")
					_wander(dt, 1.2 if kind == "penguin" else 1.4)
					if dist < near and absf(to.y) < 1.6 and state_t > 1.4:
						state = "ready"
						state_t = 0
						heading = flat.normalized()
						alert.visible = true
						game.sfx("alert")
				"ready":
					play("aim" if kind == "scorpion" else "walk")
					facing = heading
					_walk(dt, 0.0)
					if state_t > (0.45 if kind == "penguin" else 0.5):
						alert.visible = false
						state = "go"
						state_t = 0
				"go":
					if kind == "penguin":
						play("slide")
					_walk(dt, fast)
					if state_t > (1.1 if kind == "penguin" else 0.35) or walls_hit:
						state = "idle"
						state_t = 0
		"skelly":
			_walk(dt, 0.0)
			if dist > 0.1:
				facing = flat.normalized()
			if dist > 11 or absf(to.y) > 6:
				state = "idle"
			match state:
				"idle":
					play("walk")
					if dist < 10 and state_t > 1.6:
						state = "aim"
						state_t = 0
						alert.visible = true
						game.sfx("alert")
				"aim":
					play("aim")
					if state_t > 0.85:
						alert.visible = false
						var from := position + Vector3(0, 1.0, 0) + facing * 0.4
						var aim := lead.position + Vector3(0, lead.height * 0.5, 0)
						game.spawn_shot("arrow", from, (aim - from).normalized() * 9.0, self)
						game.sfx("arrow")
						state = "idle"
						state_t = -0.6
		"kragjr", "drykragjr":
			if ambush:
				_kragjr_ambush(dt, game, lead)
			else:
				_kragjr_open(dt, game, lead)
		_:
			if Bosses.is_boss(kind):
				_boss_open(dt, game, lead)
			elif kind in FOES2:
				_tick_foe2(dt, game, lead, to, flat, dist)


## Walks along `heading` at `speed` (turns at walls and cliff edges, wanders back home).
func _walk(dt: float, speed: float) -> void:
	vel.x = heading.x * speed
	vel.z = heading.z * speed
	vel.y -= GRAVITY * dt
	move(dt)
	if speed > 0 and on_floor:
		var ahead := position + heading * (hw + 0.3)
		if not level.solid(floori(ahead.x), floori(position.y - 0.5), floori(ahead.z)) and not level.solid(floori(ahead.x), floori(position.y - 1.5), floori(ahead.z)):
			heading = -heading   # don't walk off a cliff
	if walls_hit and speed > 0:
		heading = heading.rotated(Vector3.UP, PI * randf_range(0.6, 1.4))
	if heading.length() > 0.1:
		facing = heading


func _wander(dt: float, speed: float) -> void:
	turn_t -= dt
	if turn_t <= 0:
		turn_t = randf_range(1.5, 3.5)
		var back := Vector3(home.x - position.x, 0, home.z - position.z)
		if back.length() > 7:
			heading = back.normalized()
		else:
			heading = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	_walk(dt, speed)


## Krag Jr. in his castle: circles above the middle, throws spike balls at you,
## then shouts "!" and dives where you were standing.
func _kragjr_open(dt: float, game, lead: Actor) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x + 0.5, level.arena_y, ar.get_center().y + 0.5)
	var ground := float(level.arena_y)
	match state:
		"sleep":
			position.y = ground + 4.5 + sin(t * 2) * 0.3
			if ar.grow(-1).has_point(Vector2(lead.position.x, lead.position.z)) and game.gate_open:
				state = "hover"
				state_t = 0
				game.start_boss(self)
		"hover":
			play("fly")
			var want := mid + Vector3(sin(t * 0.7) * 9.0, 4.6 + sin(t * 2.2) * 0.4, cos(t * 0.5) * 5.0)
			position = position.lerp(want, 1 - exp(-dt * 2.0))
			var f := Vector3(lead.position.x - position.x, 0, lead.position.z - position.z)
			if f.length() > 0.1:
				facing = f.normalized()
			cool -= dt
			if cool <= 0:
				cool = 2.4 if hp > max_hp / 2 else 1.6
				game.spawn_shot("spikeball", position + Vector3(0, 0.2, 0), facing * 3.0 + Vector3(0, 2, 0), self)
				if kind == "drykragjr":   # and a puff of blue fire straight at you
					var from := position + Vector3(0, 0.8, 0)
					var aim := (lead.position + Vector3(0, 0.7, 0) - from).normalized()
					game.spawn_shot("blueflame", from, aim * 7.0, self)
			if state_t > (4.0 if hp > max_hp / 2 else 2.8):
				state = "warn"
				state_t = 0
				alert.visible = true
				game.sfx("alert")
		"warn":
			play("angry")
			sprite.position.x = sin(t * 60) * 0.06
			if state_t > 0.8:
				sprite.position.x = 0
				alert.visible = false
				target = lead.position
				state = "dive"
				state_t = 0
		"dive":
			var to := target + Vector3(0, 0.2, 0)
			position = position.move_toward(to, dt * 12.0)
			if position.distance_to(to) < 0.2 or state_t > 1.4:
				state = "low"
				state_t = 0
		"low":
			if state_t > 0.9:
				state = "rise"
				state_t = 0
		"rise":
			play("fly")
			position.y += dt * 4.5
			if position.y > ground + 4.4:
				state = "hover"
				state_t = 0
	if flash_t > 0:
		play("hurt")
	elif state != "warn":
		play("fly")


## KRAG JR. AMBUSH (out in a world, main.gd `_ambush_step`): like in his castle, but he follows
## you about: circles above you, drops spike balls, shouts "!" and dives. Stomp him 3 times.
## Run far away and he gives up and flies off.
func _kragjr_ambush(dt: float, game, lead: Actor) -> void:
	home = home.lerp(lead.position, 1 - exp(-dt * 0.6))
	var ground := lead.position.y if lead.on_floor else home.y
	if Vector2(lead.position.x - position.x, lead.position.z - position.z).length() > 45:
		game.hud.say("KRAG JR. FLEW OFF!", "He'll be back...", 2.0)
		remove()
		return
	match state:
		"sleep", "hover":
			state = "hover"
			play("fly")
			var want := home + Vector3(sin(t * 0.8) * 5.0, 4.4 + sin(t * 2.2) * 0.4, cos(t * 0.6) * 3.5)
			want.y = maxf(want.y, ground + 3.6)
			position = position.lerp(want, 1 - exp(-dt * 2.0))
			var f := Vector3(lead.position.x - position.x, 0, lead.position.z - position.z)
			if f.length() > 0.1:
				facing = f.normalized()
			cool -= dt
			if cool <= 0:
				cool = 3.0 if hp > max_hp / 2 else 2.2
				game.spawn_shot("spikeball", position + Vector3(0, 0.2, 0), facing * 3.0 + Vector3(0, 2, 0), self)
			if state_t > (4.5 if hp > max_hp / 2 else 3.2):
				state = "warn"
				state_t = 0
				alert.visible = true
				game.sfx("alert")
		"warn":
			play("angry")
			sprite.position.x = sin(t * 60) * 0.06
			if state_t > 0.9:
				sprite.position.x = 0
				alert.visible = false
				target = lead.position
				state = "dive"
				state_t = 0
		"dive":
			var to := target + Vector3(0, 0.2, 0)
			position = position.move_toward(to, dt * 11.0)
			if position.distance_to(to) < 0.2 or state_t > 1.4:
				state = "low"
				state_t = 0
		"low":
			if state_t > 1.1:   # a nice long moment to stomp him
				state = "rise"
				state_t = 0
		"rise":
			play("fly")
			position.y += dt * 4.5
			if position.y > ground + 4.0 or state_t > 2.0:
				state = "hover"
				state_t = 0
	if flash_t > 0:
		play("hurt")
	elif state != "warn":
		play("fly")


## Penguin: waddles about; when you're close it shouts "!" and belly-slides at you.
func _penguin(dt: float, game, lead: Actor) -> void:
	vel.y -= GRAVITY * dt
	state_t += dt
	var dx := lead.position.x - position.x
	match state:
		"idle":
			play("walk")
			vel.x = dir * 1.2
			vel.z = 0
			if absf(dx) < 7 and absf(lead.position.y - position.y) < 1.6 and state_t > 1.5:
				state = "ready"
				state_t = 0
				dir = signf(dx)
				alert.visible = true
				game.sfx("alert")
		"ready":
			vel.x = 0
			if state_t > 0.45:
				alert.visible = false
				state = "slide"
				state_t = 0
		"slide":
			play("slide")
			vel.x = dir * 7.5
			if state_t > 1.1 or walls_hit:
				state = "idle"
				state_t = 0
	facing = Vector3(dir, 0, 0)
	move(dt)
	if walls_hit and state == "idle":
		dir = -dir
	if on_floor and state == "idle":
		var ax := position.x + dir * (hw + 0.2)
		if not level.solid(floori(ax), floori(position.y - 0.5), floori(position.z)):
			dir = -dir


## Scorpion: creeps along; when you're close it raises its tail ("!") and lunges.
func _scorpion(dt: float, game, lead: Actor) -> void:
	vel.y -= GRAVITY * dt
	state_t += dt
	var dx := lead.position.x - position.x
	match state:
		"idle":
			play("walk")
			vel.x = dir * 1.4
			if absf(dx) < 3.6 and absf(lead.position.y - position.y) < 1.2 and state_t > 1.2:
				state = "ready"
				state_t = 0
				dir = signf(dx)
				alert.visible = true
				game.sfx("alert")
		"ready":
			play("aim")
			vel.x = 0
			if state_t > 0.5:
				alert.visible = false
				state = "lunge"
				state_t = 0
		"lunge":
			vel.x = dir * 8.0
			if state_t > 0.35:
				state = "idle"
				state_t = 0
	facing = Vector3(dir, 0, 0)
	move(dt)
	if walls_hit and state == "idle":
		dir = -dir
	if on_floor and state == "idle":
		var ax := position.x + dir * (hw + 0.2)
		if not level.solid(floori(ax), floori(position.y - 0.5), floori(position.z)):
			dir = -dir


func _grumbler(dt: float, game, lead: Actor) -> void:
	if absf(lead.position.x - position.x) > 24:
		return
	vel.x = dir * 1.7
	vel.z = 0
	vel.y -= GRAVITY * dt
	move(dt)
	if walls_hit:
		dir = -dir
	if on_floor:
		var ax := position.x + dir * (hw + 0.2)
		if not level.solid(floori(ax), floori(position.y - 0.5), floori(position.z)):
			dir = -dir
	facing = Vector3(dir, 0, 0)
	squash = Vector2(1.0 + sin(t * 10) * 0.04, 1.0 - sin(t * 10) * 0.04)


func _skelly(dt: float, game, lead: Actor) -> void:
	vel.y -= GRAVITY * dt
	vel.x = 0
	vel.z = 0
	var dx := lead.position.x - position.x
	facing = Vector3(signf(dx) if dx != 0 else 1.0, 0, 0)
	state_t += dt
	if absf(dx) > 11 or absf(lead.position.y - position.y) > 6:
		state = "idle"
	match state:
		"idle":
			play("walk")
			vel.x = sin(t * 0.8) * 0.8
			if absf(dx) < 10 and state_t > 1.6:
				state = "aim"
				state_t = 0
				alert.visible = true
				game.sfx("alert")
		"aim":
			play("aim")
			if state_t > 0.85:
				alert.visible = false
				var from := position + Vector3(0.4 * facing.x, 1.0, 0.1)
				var to := lead.position + Vector3(0, lead.height * 0.5, 0)
				game.spawn_shot("arrow", from, (to - from).normalized() * 9.0, self)
				game.sfx("arrow")
				state = "idle"
				state_t = -0.6
	move(dt)


func _kragjr(dt: float, game, lead: Actor) -> void:
	var ground := float(level.heights[clampi(int(position.x), 0, Level.LX - 1)])
	state_t += dt
	match state:
		"sleep":
			position.y = ground + 4.5 + sin(t * 2) * 0.3
			if lead.position.x > Level.BOSS_X0 + 3:
				state = "hover"
				state_t = 0
				game.start_boss(self)
		"hover":
			play("fly")
			var mid := (Level.BOSS_X0 + Level.BOSS_X1) * 0.5 + 0.5
			var want := Vector3(mid + sin(t * 0.7) * 10.0, ground + 4.6 + sin(t * 2.2) * 0.4, lerpf(position.z, lead.position.z, 0.5))
			position = position.lerp(want, 1 - exp(-dt * 2.0))
			facing = Vector3(signf(lead.position.x - position.x), 0, 0)
			cool -= dt
			if cool <= 0:
				cool = 2.4 if hp > max_hp / 2 else 1.6
				game.spawn_shot("spikeball", position + Vector3(0, 0.2, 0), Vector3(facing.x * 2.5, 2, 0), self)
			if state_t > (4.0 if hp > max_hp / 2 else 2.8):
				state = "warn"
				state_t = 0
				alert.visible = true
				game.sfx("alert")
		"warn":
			play("angry")
			sprite.position.x = sin(t * 60) * 0.06
			if state_t > 0.8:
				sprite.position.x = 0
				alert.visible = false
				target = lead.position
				state = "dive"
				state_t = 0
		"dive":
			var to := target + Vector3(0, 0.2, 0)
			position = position.move_toward(to, dt * 12.0)
			if position.distance_to(to) < 0.2 or state_t > 1.4:
				state = "low"
				state_t = 0
		"low":
			if state_t > 0.9:
				state = "rise"
				state_t = 0
		"rise":
			play("fly")
			position.y += dt * 4.5
			if position.y > ground + 4.4:
				state = "hover"
				state_t = 0
	if flash_t > 0:
		play("hurt")
	elif state != "warn":
		play("fly")


# ------------------------------------------------------------------ more bad guys (open worlds)
const FOES2 := ["buzzer", "hopper", "boohoo", "bomber", "chompy", "spiky", "bat", "mummy", "roller", "cactusman", "biggrumbler", "slabby", "snoozy", "thumper", "peeper"]


func _tick_foe2(dt: float, game, lead: Actor, to: Vector3, flat: Vector3, dist: float) -> void:
	match kind:
		"buzzer":
			_buzzer(dt, game, lead, flat, dist)
		"hopper":
			_hopper(dt, game, flat, dist)
		"boohoo":
			_boohoo(dt, game, lead, dist)
		"bomber":
			_bomber(dt, game, flat, dist)
		"chompy":
			_chompy(dt, game, lead, flat, dist)
		"spiky":
			play("walk")
			_wander(dt, 1.3)
		"bat":
			_bat(dt, game, lead, dist)
		"mummy":
			play("walk")
			if dist < 12 and absf(to.y) < 3:
				heading = flat.normalized()
				_walk(dt, 1.4)
			else:
				_wander(dt, 0.9)
		"roller":
			_roller(dt, game, flat, dist)
		"cactusman":
			_cactusman(dt, game, lead, flat, dist)
		"biggrumbler":
			_big_grumbler(dt, game, flat, dist)
		"slabby":
			_slabby(dt, game, lead, flat, dist)
		"bumpo":
			_bumpo(dt, game, lead, flat, dist)
		"snoozy":
			_snoozy(dt, game, lead, flat, dist)
		"thumper":
			_thumper(dt, game, lead, flat)
		"peeper":
			_peeper(dt, game, lead, flat, dist)


## GIANT LAND: makes this bad guy a giant (k > 1: bigger box, 2.5x the health) or a tiny one
## (k < 1: a third of the health, at least 1).
func resize(k: float) -> void:
	size_k = k
	scale = Vector3.ONE * k
	hw *= k
	height *= k
	hp = maxi(1, roundi(hp * (2.5 if k > 1.0 else 0.34)))
	max_hp = hp


## SHADOW KRAG hides in the dark: he's see-through and every hit goes right through him.
## His castle has 4 SPOTLIGHTS. Touch one and it shines for LAMP_ON s; if he walks into the
## light he turns solid and dizzy for SHADOW_STUN s. Hit him then!
const LAMP_ON := 9.0
const LAMP_R := 4.4
const LAMP_TOUCH := 1.5
const SHADOW_STUN := 4.5
const LAMP_COOL := 5.0         # he smashes the light that caught him: it's dark this long

func shadowy() -> bool:
	return kind in ["shadowkrag", "spookkrag"] and solid_t <= 0


## SPOOK KRAG is a GHOST: while you LOOK at him, everything goes right through him. But he's
## nosy: turn your back (run away from him) for SPOOK_PEEK s and he sneaks up close and turns
## SOLID. "GOTCHA!": he's so surprised he freezes for SPOOK_SOLID s. Turn round and hit him!
const SPOOK_PEEK := 0.8
const SPOOK_SOLID := 3.5
const SPOOK_NEAR := 9.0
var peek_t := 0.0

## Is the hero looking away from him?
func looked_away(lead: Actor) -> bool:
	var to := Vector3(position.x - lead.position.x, 0, position.z - lead.position.z)
	return to.length() > 0.4 and lead.facing.dot(to.normalized()) < -0.15


func _spook_look(dt: float, game, lead: Actor) -> void:
	var fighting := state != "sleep" and dying < 0
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # a ghost again
			harmless = false
			peek_t = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.fx.burst(position + Vector3(0, 1.2, 0), Color("d8d0ff"), 18, 4, 3)
			game.sfx("swap", -4)
	elif fighting and state != "heap":
		var dist := Vector2(position.x - lead.position.x, position.z - lead.position.z).length()
		if looked_away(lead) and dist < SPOOK_NEAR:
			peek_t += dt
			if peek_t >= SPOOK_PEEK:
				peek_t = 0.0
				solid_t = SPOOK_SOLID + Workshop.dizzy_more(game)
				state = "lit"
				state_t = 0
				harmless = true
				alert.visible = false
				vel = Vector3.ZERO
				game.sfx("boss_hit", -2)
				game.hud.say("GOTCHA!", "SPOOK KRAG sneaked up and turned SOLID! Turn round and hit him!", 2.2)
				game.fx.burst(position + Vector3(0, 1.4, 0), Color("fff2a0"), 26, 6, 5)
		else:
			peek_t = maxf(0.0, peek_t - dt * 2.0)
	var want := 1 if shadowy() else 0
	if want != shadow_drawn:
		shadow_drawn = want
		if model:
			Powers._set_see_through(model, 0.6 if want == 1 else 0.0)
		if sprite:
			sprite.modulate = Color(0.9, 0.9, 1.0, 0.45) if want == 1 else Color.WHITE


func lamp_spots() -> Array:
	var ar: Rect2 = level.arena
	var c := ar.get_center()
	var out := []
	for d: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		out.append(Vector3(c.x + d.x * ar.size.x * 0.27, level.arena_y, c.y + d.y * ar.size.y * 0.24))
	return out


func _make_lamps() -> void:
	for p: Vector3 in lamp_spots():
		var n := Node3D.new()
		level.add_child(n)
		n.position = p
		Toys.part(n, Toys.box(Vector3(0.22, 2.4, 0.22)), Vector3(0, 1.2, 0), Color("2a2c3a"))
		Toys.part(n, Toys.box(Vector3(0.9, 0.14, 0.9)), Vector3(0, 0.07, 0), Color("2a2c3a"), Vector3.ONE, Vector3.ZERO, false)
		Toys.part(n, Toys.sph(0.42), Vector3(0, 2.7, 0), Color("6a708a"))
		var on := Node3D.new()
		n.add_child(on)
		Toys.part(on, Toys.sph(0.5), Vector3(0, 2.7, 0), Color("fff2a0"), Vector3.ONE, Vector3.ZERO, false, 2.5)
		var pool := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = LAMP_R
		cm.bottom_radius = LAMP_R
		cm.height = 0.05
		cm.radial_segments = 28
		cm.rings = 1
		pool.mesh = cm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.93, 0.45, 0.34)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pool.material_override = m
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pool.position.y = 0.06
		on.add_child(pool)
		on.visible = false
		var tip := Label3D.new()
		tip.text = "SPOTLIGHT\ntouch me!"
		tip.font_size = 44
		tip.outline_size = 14
		tip.pixel_size = 0.008
		tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tip.modulate = Color("fff2a0")
		tip.outline_modulate = Color(0.1, 0.08, 0.2)
		tip.position.y = 3.7
		n.add_child(tip)
		lamps.append({"pos": p, "node": n, "on_node": on, "tip": tip, "on": 0.0})


func _shadow_look(dt: float, game, lead: Actor) -> void:
	if lamps.is_empty():
		_make_lamps()
	var fighting := state != "sleep" and dying < 0
	for l in lamps:
		if l.on > 0:
			l.on -= dt
			if l.on <= 0:
				l.on = 0.0
				l.on_node.visible = false
				l.tip.visible = true
		elif l.on < 0:   # smashed: it mends itself after a bit
			l.on = minf(0.0, l.on + dt)
			l.tip.visible = l.on == 0.0
		elif fighting and Vector2(lead.position.x - l.pos.x, lead.position.z - l.pos.z).length() < LAMP_TOUCH and absf(lead.position.y - l.pos.y) < 3.0:
			l.on = LAMP_ON
			l.on_node.visible = true
			l.tip.visible = false
			game.sfx("item", -2)
			game.fx.text(l.pos + Vector3(0, 3.6, 0), "CLICK!", Color("fff2a0"), 60, 0.8)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back into the dark
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.fx.burst(position + Vector3(0, 1.2, 0), Color("5a4a9a"), 18, 4, 3)
			game.sfx("swap", -4)
			var li := int(get_meta("lamp", -1))
			if li >= 0 and li < lamps.size():   # ... and smashes the light that caught him
				lamps[li].on = -LAMP_COOL
				lamps[li].on_node.visible = false
				lamps[li].tip.visible = false
				game.fx.burst(lamps[li].pos + Vector3(0, 2.7, 0), Color("fff2a0"), 14, 5, 9)
				game.sfx("break", -4)
	elif fighting and state != "heap":
		for li in lamps.size():
			var l: Dictionary = lamps[li]
			if l.on > 0 and Vector2(position.x - l.pos.x, position.z - l.pos.z).length() < LAMP_R:
				set_meta("lamp", li)
				solid_t = SHADOW_STUN + Workshop.dizzy_more(game)
				state = "lit"
				state_t = 0
				harmless = true
				alert.visible = false
				vel = Vector3.ZERO
				game.sfx("boss_hit", -2)
				game.hud.say("IN THE LIGHT!", "SHADOW KRAG is solid and dizzy! Hit him now!", 2.2)
				game.fx.burst(position + Vector3(0, 1.4, 0), Color("fff2a0"), 26, 6, 5)
				break
	var want := 1 if shadowy() else 0
	if want != shadow_drawn:
		shadow_drawn = want
		if model:
			Powers._set_see_through(model, 0.68 if want == 1 else 0.0)
		if sprite:
			sprite.modulate = Color(0.55, 0.5, 0.95, 0.45) if want == 1 else Color.WHITE


## CAPTAIN KRAG wears ANCHOR ARMOUR: stomps and shots go CLANG. His castle has 4 CANNONS.
## Touch a loaded one and it fires a cannonball at him: BOOM! He's dizzy for CANNON_STUN s
## and hits count double. That cannon takes CANNON_LOAD s to load again.
const CANNON_LOAD := 7.0
const CANNON_STUN := 4.0
const CANNON_HIT := 3          # (doubled, like every hit while he's dizzy)
const CANNON_FLY := 0.5
var ball: Node3D = null        # the cannonball in the air
var ball_t := -1.0
var ball_from := Vector3.ZERO

## REX KRAG works the same way with DINO EGGS: he's too fierce to hurt ("CHOMP!"). Touch an
## egg and a BABY DINO hatches, runs over and bites his tail: he's dizzy, hits count double.
const EGG_RUN := 0.9

func armoured() -> bool:
	return kind in ["captainkrag", "rexkrag", "discokrag", "stiltkrag", "champkrag", "banditkrag", "robokrag", "buzzkrag", "clockkrag", "rocketkrag", "blazekrag", "steamkrag", "knightkrag", "pinballkrag", "hockeykrag", "dominokrag", "teeterkrag", "muckykrag", "gigglekrag", "ninjakrag", "balloonkrag", "junkkrag", "farmkrag", "wizkrag", "lionkrag", "octokrag", "pajamakrag", "partykrag", "shroomkrag", "scoopkrag", "paintkrag", "zorpkrag", "pizzakrag", "pharaohkrag", "dragonkrag", "capekrag", "boltkrag", "skaterkrag", "truckkrag", "goopkrag", "moviekrag", "smokykrag", "diggerkrag", "squirrelkrag", "bakerkrag", "unicornkrag", "puppykrag", "robberkrag", "speedkrag", "bearkrag", "elfkrag", "bookkrag", "magickrag", "coasterkrag", "subkrag", "astrokrag", "pixelkrag", "chocokrag", "rainbowkrag", "owlkrag", "kittykrag", "pilotkrag", "gumballkrag", "frogkrag", "wafflekrag", "shopkrag", "teacherkrag", "megabombkrag", "chomperkrag", "sockkrag", "stormkrag", "golferkrag", "snowballkrag", "blossomkrag", "tikikrag", "burgerkrag", "noodlekrag", "plungerkrag", "foghornkrag", "tacokrag", "popcornkrag", "bouncekrag"] and solid_t <= 0


## BOUNCE KRAG bounces about in a big puffy blow-up crown: he's TOO SQUISHY to hurt. His big
## bouncy castle has 4 AIR PUMPS (airpump.gd). Puff one while he's near it: PSSHHH-BOING! The air puffs
## get him, he's all puffed up and he's dizzy for BOINGO_STUN s (hits count double), then he's squishy again.
const BOINGO_STUN := 4.5
var puffups := 0                 # (for the test)

func _make_airpumps(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "boingo": game.airpumps_now().add(p, AirPumps.BOSS_RING)})


## An air pump's air puffs reached him. True when it knocked him dizzy.
func boingo_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	puffups += 1
	solid_t = BOINGO_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff4f9a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "PSSHHH-BOING!", Color("ff4f9a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("PSSHHH-BOING!", "BOUNCE KRAG is all puffed up! Stomp him now!", 2.0)
	return true


func _bouncy_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_airpumps(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all puffed up
		if solid_t <= 0 and dying < 0:   # squishy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## POPCORN KRAG stomps about with a giant popcorn tub on his head: he's TOO POPPY to hurt. His big
## palace has 4 POPCORN MACHINES (popcornmachine.gd). Pop one while he's near it: POP-POP-POP! The flying popcorn gets
## him, he's all buttered and he's dizzy for POPPITY_STUN s (hits count double), then he's poppy again.
const POPPITY_STUN := 4.5
var popcornings := 0                 # (for the test)

func _make_popcornmachines(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "poppity": game.popcornmachines_now().add(p, PopcornMachines.BOSS_RING)})


## A popcorn machine's popcorn reached him. True when it knocked him dizzy.
func poppity_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	popcornings += 1
	solid_t = POPPITY_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POP-POP-POP!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POP-POP-POP!", "POPCORN KRAG is all buttered! Stomp him now!", 2.0)
	return true


func _popcorn_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_popcornmachines(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all buttered
		if solid_t <= 0 and dying < 0:   # poppy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## TACO KRAG stomps about with a giant crunchy taco on his head: he's TOO CRUNCHY to hurt. His
## fiesta plaza has 4 HOT SAUCE BOTTLES (hotsauce.gd). Whoosh one while he's near it: SIZZLE-WHOOSH! The spicy steam
## gets him, he's all spicy and he's dizzy for SPICY_STUN s (hits count double), then he's crunchy again.
const SPICY_STUN := 4.5
var spicings := 0                 # (for the test)

func _make_hotsauces(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "spicy": game.hotsauces_now().add(p, HotSauces.BOSS_RING)})


## A hot sauce bottle's spicy steam reached him. True when it knocked him dizzy.
func spicy_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	spicings += 1
	solid_t = SPICY_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SIZZLE-WHOOSH!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SIZZLE-WHOOSH!", "TACO KRAG is all SPICY! Stomp him now!", 2.0)
	return true


func _taco_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_hotsauces(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all spicy
		if solid_t <= 0 and dying < 0:   # crunchy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## FOGHORN KRAG stomps about with a striped lighthouse on his head: he's TOO FOGGY to hurt. His rocky
## cove has 4 LIGHTHOUSES (lamphouse.gd). Light one up while he's near it: WHOOOM! The bright beam gets
## him, he's all dazzled and he's dizzy for LUMO_STUN s (hits count double), then he's foggy again.
const LUMO_STUN := 4.5
var glintings := 0                 # (for the test)

func _make_lighthouses(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "lumo": game.lighthouses_now().add(p, Lighthouses.BOSS_RING)})


## A lighthouse's beam reached him. True when it knocked him dizzy.
func lumo_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	glintings += 1
	solid_t = LUMO_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff9a2a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WHOOOM!", Color("ff9a2a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WHOOOM!", "FOGHORN KRAG is all dazzled! Stomp him now!", 2.0)
	return true


func _lighthouse_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_lighthouses(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all dazzled
		if solid_t <= 0 and dying < 0:   # foggy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PLUNGER KRAG stomps about with a giant red plunger stuck on his head: he's TOO SQUEAKY CLEAN to hurt. His
## potty park has 4 GIANT PLUNGERS (bigplunger.gd). Ploop one while he's near it: PLOOP! The air puff gets
## him, a plunger sticks on him and he's dizzy for PLOOP_STUN s (hits count double), then he's squeaky again.
const PLOOP_STUN := 4.5
var plungings := 0                 # (for the test)

func _make_bigplungers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "ploop": game.bigplungers_now().add(p, BigPlungers.BOSS_RING)})


## A giant plunger's air puff reached him. True when it knocked him dizzy.
func ploop_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	plungings += 1
	solid_t = PLOOP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "PLOOP!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("PLOOP!", "PLUNGER KRAG got PLUNGED! Stomp him now!", 2.0)
	return true


func _potty_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bigplungers(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all plunged
		if solid_t <= 0 and dying < 0:   # squeaky again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## NOODLE KRAG stomps about with a plate of spaghetti and a meatball on his head: he's TOO TANGLY to hurt. His
## pasta palace has 4 SPAGHETTI POTS (spaghettipot.gd). Slurp one while he's near it: SLURP-SPLOOSH! The flying noodles
## get him, he's all noodled and he's dizzy for NOODLY_STUN s (hits count double), then he's tangly again.
const NOODLY_STUN := 4.5
var noodlings := 0                 # (for the test)

func _make_spaghettipots(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "noodly": game.spaghettipots_now().add(p, SpaghettiPots.BOSS_RING)})


## A spaghetti pot's flying noodles reached him. True when it knocked him dizzy.
func noodly_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	noodlings += 1
	solid_t = NOODLY_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8502a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SLURP-SPLOOSH!", Color("e8502a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SLURP-SPLOOSH!", "NOODLE KRAG is all noodled! Stomp him now!", 2.0)
	return true


func _noodle_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_spaghettipots(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all noodled
		if solid_t <= 0 and dying < 0:   # tangly again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BURGER KRAG stomps about with a giant burger on his head: he's TOO GREASY to hurt. His big
## diner has 4 BURGER GRILLS (grill.gd). Sizzle one while he's near it: SIZZLE-SIZZLE! The yummy smoke gets
## him, he's all saucy and he's dizzy for SIZZLE_STUN s (hits count double), then he's greasy again.
const SIZZLE_STUN := 4.5
var saucings := 0                 # (for the test)

func _make_grills(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "sizzle": game.grills_now().add(p, Grills.BOSS_RING)})


## A burger grill's smoke reached him. True when it knocked him dizzy.
func sizzle_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	saucings += 1
	solid_t = SIZZLE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SIZZLE-SIZZLE!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SIZZLE-SIZZLE!", "BURGER KRAG is all saucy! Stomp him now!", 2.0)
	return true


func _diner_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_grills(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all saucy
		if solid_t <= 0 and dying < 0:   # greasy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## TIKI KRAG struts about in a big smiling wooden tiki mask headdress with leaves on top: he's TOO HARD-HEADED to hurt. His
## tiki beach has 4 COCONUT PALMS (coconutpalm.gd). Shake one while he's near it: BONK-BONK! The coconuts bonk
## him, he's dizzy for COCONUT_STUN s (hits count double), then he's hard-headed again.
const COCONUT_STUN := 4.5
var nutbonkings := 0                 # (for the test)

func _make_coconutpalms(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "coconut": game.coconutpalms_now().add(p, CoconutPalms.BOSS_RING)})


## A coconut palm's coconuts reached him. True when it knocked him dizzy.
func coconut_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	nutbonkings += 1
	solid_t = COCONUT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff8a1e"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BONK-BONK!", Color("ff8a1e"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BONK-BONK!", "TIKI KRAG is bonked! Stomp him now!", 2.0)
	return true


func _tiki_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_coconutpalms(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all bonked
		if solid_t <= 0 and dying < 0:   # hard-headed again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BLOSSOM KRAG stomps about with a giant sunflower round his face: he's TOO PETAL-PROOF to hurt. His flower
## garden has 4 SNEEZE FLOWERS (sneezeflower.gd). Tickle one while he's near it: AH-AH-ACHOO! The pollen tickles his
## nose, he's all sneezy and he's dizzy for ACHOO_STUN s (hits count double), then he's petal-proof again.
const ACHOO_STUN := 4.5
var sneezings := 0                 # (for the test)

func _make_sneezeflowers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "achoo": game.sneezeflowers_now().add(p, SneezeFlowers.BOSS_RING)})


## A sneeze flower's pollen reached him. True when it knocked him dizzy.
func achoo_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	sneezings += 1
	solid_t = ACHOO_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("f08a1a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "AH-AH-ACHOO!", Color("f08a1a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("AH-AH-ACHOO!", "BLOSSOM KRAG is all sneezy! Stomp him now!", 2.0)
	return true


func _pollen_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_sneezeflowers(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all sneezy
		if solid_t <= 0 and dying < 0:   # petal-proof again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SNOWBALL KRAG stomps about in a big striped bobble hat with a fluffy pompom: he's TOO TOASTY to hurt. His snow
## fort has 4 SNOWBALL CANNONS (snowcannon.gd). Fire one while he's near it: SPLAT-SPLAT! The snowballs get him,
## he's all snowy and he's dizzy for SPLAT_STUN s (hits count double), then he's toasty again.
const SPLAT_STUN := 4.5
var snowcappings := 0                 # (for the test)

func _make_snowcannons(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "splat": game.snowcannons_now().add(p, SnowCannons.BOSS_RING)})


## A snowball cannon's snowballs reached him. True when it knocked him dizzy.
func splat_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	snowcappings += 1
	solid_t = SPLAT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLAT-SPLAT!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLAT-SPLAT!", "SNOWBALL KRAG is all snowy! Stomp him now!", 2.0)
	return true


func _snowfort_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_snowcannons(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling and shivering, all snowy
		if solid_t <= 0 and dying < 0:   # toasty again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## GOLFER KRAG struts about in a blue and white chequered golf cap with a pompom: he's TOO FANCY to hurt. His mini golf
## course has 4 GIANT GOLF BALLS (golftee.gd). Tap one while he's near it: FORE! The golf balls zip out, he gets
## putted (a golf ball bump on his head) and he's dizzy for FORE_STUN s (hits count double), then he's fancy again.
const FORE_STUN := 4.5
var puttings := 0                 # (for the test)

func _make_golftees(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "fore": game.golftees_now().add(p, GolfTees.BOSS_RING)})


## A giant golf ball's golf balls reached him. True when it knocked him dizzy.
func fore_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	puttings += 1
	solid_t = FORE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "FORE!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("FORE!", "GOLFER KRAG got putted! Stomp him now!", 2.0)
	return true


func _golf_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_golftees(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all putted
		if solid_t <= 0 and dying < 0:   # fancy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## STORM KRAG stomps about with a big red and white striped umbrella on his head: he's TOO DRY to hurt. His rainy
## street has 4 RAIN CLOUDS (raincloud.gd). Poke one while he's near it: PITTER-PATTER SPLASH! The rain soaks him,
## he's all drenched and he's dizzy for DRIZZLE_STUN s (hits count double), then he's dry again.
const DRIZZLE_STUN := 4.5
var drenchings := 0                 # (for the test)

func _make_rainclouds(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "drizzle": game.rainclouds_now().add(p, RainClouds.BOSS_RING)})


## A rain cloud's rain reached him. True when it knocked him dizzy.
func drizzle_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	drenchings += 1
	solid_t = DRIZZLE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("3a8ae8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "PITTER-PATTER SPLASH!", Color("3a8ae8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("PITTER-PATTER SPLASH!", "STORM KRAG is all drenched! Stomp him now!", 2.0)
	return true


func _rainy_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_rainclouds(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all drenched
		if solid_t <= 0 and dying < 0:   # dry again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SOCK KRAG stomps about with a giant floppy striped sock on his head: he's TOO STINKY to hurt. His laundry
## room has 4 WASHING MACHINES (washer.gd). Spin one while he's near it: SPLOOSH-SPIN! The soap suds wash him,
## he's all sudsy and he's dizzy for WASH_STUN s (hits count double), then he's stinky again.
const WASH_STUN := 4.5
var sudsings := 0                 # (for the test)

func _make_washers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "wash": game.washers_now().add(p, Washers.BOSS_RING)})


## A washing machine's suds reached him. True when it knocked him dizzy.
func wash_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	sudsings += 1
	solid_t = WASH_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("2f9be8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLOOSH-SPIN!", Color("2f9be8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLOOSH-SPIN!", "SOCK KRAG is all sudsy! Stomp him now!", 2.0)
	return true


func _laundry_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_washers(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all sudsy
		if solid_t <= 0 and dying < 0:   # stinky again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## CHOMPER KRAG stomps about with a big red spotted biting plant on his head: he's TOO CHOMPY to hurt. His pipe
## garden has 4 WARP PIPES (warppipe.gd). Bloop one while he's near it: BLOOP-WHOOSH! A swirl of green warp sparkles gets
## him, he's all warped and he's dizzy for WARP_STUN s (hits count double), then he's chompy again.
const WARP_STUN := 4.5
var swirlings := 0                 # (for the test)

func _make_warppipes(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "warp": game.warppipes_now().add(p, WarpPipes.BOSS_RING)})


## A warp pipe's swirl reached him. True when it knocked him dizzy.
func warp_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	swirlings += 1
	solid_t = WARP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("2fc84a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BLOOP-WHOOSH!", Color("2fc84a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BLOOP-WHOOSH!", "CHOMPER KRAG is all warped! Stomp him now!", 2.0)
	return true


func _pipeland_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_warppipes(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all warped
		if solid_t <= 0 and dying < 0:   # chompy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## MEGA BOMB KRAG stomps about with a giant blue bomb helmet on his head: he's TOO BOMB-PROOF to hurt. His blue bomb
## factory has 4 BLUE BOMB BARRELS (bombbarrel.gd). Blow one up while he's near it: KA-BOOM! The blue blast covers him in soot,
## he's all sooty and he's dizzy for KABOOM_STUN s (hits count double), then he's bomb-proof again.
const KABOOM_STUN := 4.5
var sootings := 0                 # (for the test)

func _make_bombbarrels(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "kaboom": game.bombbarrels_now().add(p, BombBarrels.BOSS_RING)})


## A blue bomb barrel's blast reached him. True when it knocked him dizzy.
func kaboom_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	sootings += 1
	solid_t = KABOOM_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("3a6ae8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "KA-BOOM!", Color("3a6ae8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("KA-BOOM!", "MEGA BOMB KRAG is all sooty! Stomp him now!", 2.0)
	return true


func _bombfactory_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bombbarrels(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all sooty
		if solid_t <= 0 and dying < 0:   # bomb-proof again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## TEACHER KRAG paces about with a giant pencil on his head: he's TOO CLEVER to hurt. His school yard has 4
## SCHOOL BELLS (schoolbell.gd). Ring one while he's near it: RING RING! A puff of chalk dust gets him, he's all chalked
## and he's dizzy for SCHOOLBELL_STUN s (hits count double), then he's clever again.
const SCHOOLBELL_STUN := 4.5
var chalkings := 0                 # (for the test)

func _make_schoolbells(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "school": game.schoolbells_now().add(p, SchoolBells.BOSS_RING)})


## A school bell's ring reached him. True when it knocked him dizzy.
func school_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	chalkings += 1
	solid_t = SCHOOLBELL_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "RING RING!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("RING RING!", "TEACHER KRAG is all chalked! Stomp him now!", 2.0)
	return true


func _school_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_schoolbells(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all chalked
		if solid_t <= 0 and dying < 0:   # clever again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SHOPPER KRAG rushes about with a shopping basket on his head: he's TOO BUSY SHOPPING to hurt. His super market has 4
## CASH REGISTERS (cashreg.gd). Ching one while he's near it: CHA-CHING! A price tag sticks on him, he's all price tagged
## and he's dizzy for CASHREG_STUN s (hits count double), then he's busy shopping again.
const CASHREG_STUN := 4.5
var taggings := 0                 # (for the test)

func _make_cashregs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "cash": game.cashregs_now().add(p, CashRegs.BOSS_RING)})


## A cash register's ring reached him. True when it knocked him dizzy.
func cash_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	taggings += 1
	solid_t = CASHREG_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("3a8ae8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "CHA-CHING!", Color("3a8ae8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("CHA-CHING!", "SHOPPER KRAG got a price tag! Stomp him now!", 2.0)
	return true


func _market_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_cashregs(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all price tagged
		if solid_t <= 0 and dying < 0:   # busy shopping again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## WAFFLE KRAG stomps about with a stack of waffles on his head: he's TOO CRISPY to hurt. His breakfast town has 4
## TOASTERS (toaster.gd). Pop one while he's near it: POP-UP! The hot butter gets him, he's all buttered
## and he's dizzy for TOASTER_STUN s (hits count double), then he's crispy again.
const TOASTER_STUN := 4.5
var butterings := 0                 # (for the test)

func _make_toasters(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "toast": game.toasters_now().add(p, Toasters.BOSS_RING)})


## A toaster's butter reached him. True when it knocked him dizzy.
func toast_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	butterings += 1
	solid_t = TOASTER_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffb43a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POP-UP!", Color("ffb43a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POP-UP!", "WAFFLE KRAG is all buttered! Stomp him now!", 2.0)
	return true


func _toast_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_toasters(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all buttered
		if solid_t <= 0 and dying < 0:   # crispy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## FROG KRAG hops about in a green frog hat with big eyes: he's TOO SLIPPERY to hurt. His froggy pond has 4
## BIG FROGS (bigfrog.gd). Ribbit one while he's near it: RIBBIT! The splash soaks him, he's all soggy
## and he's dizzy for BIGFROG_STUN s (hits count double), then he's slippery again.
const BIGFROG_STUN := 4.5
var soggings := 0                 # (for the test)

func _make_bigfrogs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "frog": game.bigfrogs_now().add(p, BigFrogs.BOSS_RING)})


## A big frog's splash reached him. True when it knocked him dizzy.
func frog_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	soggings += 1
	solid_t = BIGFROG_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("5ec04a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "RIBBIT!", Color("5ec04a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("RIBBIT!", "FROG KRAG is all soggy! Stomp him now!", 2.0)
	return true


func _frog_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bigfrogs(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all soggy
		if solid_t <= 0 and dying < 0:   # slippery again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## GUMBALL KRAG bounces about in a pink bubble-gum cap: he's TOO STRETCHY to hurt. His gumball land has 4
## GUMBALL MACHINES (gumball.gd). Pop one while he's near it: POP! The gum sticks him down, he's all gummed up
## and he's dizzy for GUM_STUN s (hits count double), then he's stretchy again.
const GUM_STUN := 4.5
var gummings := 0                 # (for the test)

func _make_gumballs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "gum": game.gumballs_now().add(p, Gumballs.BOSS_RING)})


## A gumball machine's gum reached him. True when it knocked him dizzy.
func gum_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	gummings += 1
	solid_t = GUM_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff6ab4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POP!", Color("ff6ab4"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POP!", "GUMBALL KRAG is all gummed up! Stomp him now!", 2.0)
	return true


func _gum_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_gumballs(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all gummed up
		if solid_t <= 0 and dying < 0:   # stretchy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PILOT KRAG zooms about in a brown pilot cap and goggles: he's TOO HIGH-FLYING to hurt. His sky airport has 4
## PROPELLERS (propeller.gd). Whirl one while he's near it: WHIRR! The wind spins him round, he's all windswept
## and he's dizzy for PROPEL_STUN s (hits count double), then he's high-flying again.
const PROP_STUN := 4.5
var sweepings := 0                 # (for the test)

func _make_propellers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "propel": game.propellers_now().add(p, Propellers.BOSS_RING)})


## A propeller's wind reached him. True when it knocked him dizzy.
func propel_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	sweepings += 1
	solid_t = PROP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WHIRR!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WHIRR!", "PILOT KRAG is all windswept! Stomp him now!", 2.0)
	return true


func _pilot_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_propellers(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all windswept
		if solid_t <= 0 and dying < 0:   # high-flying again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## KITTY KRAG prowls about in a pink cat-ear headband: he's TOO PURRFECT to hurt. His kitty town has 4
## YARN BALLS (yarnball.gd). Tangle one while he's near it: MEOW! The yarn wraps him up, he's all knotted
## and he's dizzy for YARN_STUN s (hits count double), then he's purrfect again.
const YARN_STUN := 4.5
var knottings := 0                 # (for the test)

func _make_yarns(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "yarn": game.yarns_now().add(p, YarnBalls.BOSS_RING)})


## A yarn ball's yarn reached him. True when it knocked him dizzy.
func yarn_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	knottings += 1
	solid_t = YARN_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("f48ab8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "MEOW!", Color("f48ab8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("MEOW!", "KITTY KRAG is all knotted up! Stomp him now!", 2.0)
	return true


func _kitty_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_yarns(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all knotted
		if solid_t <= 0 and dying < 0:   # purrfect again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## OWL KRAG hides in the dark in a feathery owl hood: he's TOO SHADOWY to hurt. His night forest has 4
## FIREFLY JARS (fireflyjar.gd). Flicker one while he's near it: GLOW! The fireflies light him up, he can't
## hide and he's sleepy for FFLY_STUN s (hits count double), then he's shadowy again.
const FFLY_STUN := 4.5
var snoozings := 0                 # (for the test)

func _make_fflies(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "ffly": game.fflies_now().add(p, FireflyJars.BOSS_RING)})


## A firefly jar's fireflies reached him. True when it knocked him dizzy.
func ffly_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	snoozings += 1
	solid_t = FFLY_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("3a4a8a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "GLOW!", Color("3a4a8a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("GLOW!", "OWL KRAG is all lit up! Stomp him now!", 2.0)
	return true


func _owl_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_fflies(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all sleepy
		if solid_t <= 0 and dying < 0:   # shadowy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## RAINBOW KRAG bounces about in a striped propeller cap: he's TOO COLORFUL to hurt. His rainbow hills have 4
## RAINBOW PRISMS (prism.gd). Gleam one while he's near it: GLEAM! The rainbow light dazzles him, he turns all
## rainbow and he's dizzy for PRISM_STUN s (hits count double), then he's colorful again.
const PRISM_STUN := 4.5
var rainbowings := 0                 # (for the test)

func _make_prisms(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "prism": game.prisms_now().add(p, Prisms.BOSS_RING)})


## A rainbow prism's light reached him. True when it knocked him dizzy.
func prism_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	rainbowings += 1
	solid_t = PRISM_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("c88aff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "GLEAM!", Color("c88aff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("GLEAM!", "RAINBOW KRAG is all rainbowed! Stomp him now!", 2.0)
	return true


func _rainbow_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_prisms(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all rainbowed
		if solid_t <= 0 and dying < 0:   # colorful again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## CHOCO KRAG stomps about in a tall chocolate top hat: he's TOO SUGARY to hurt. His chocolate factory has 4
## CHOCOLATE FOUNTAINS (chocofountain.gd). Splosh one while he's near it: SPLOSH! The chocolate wave covers him in
## fudge and he's stuck for CHOC_STUN s (hits count double), then he's sugary again.
const CHOC_STUN := 4.5
var fudgings := 0                 # (for the test)

func _make_chocs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "choc": game.chocs_now().add(p, ChocoFountains.BOSS_RING)})


## A chocolate fountain's wave reached him. True when it knocked him dizzy.
func choc_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	fudgings += 1
	solid_t = CHOC_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("8a5a3a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLOSH!", Color("8a5a3a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLOSH!", "CHOCO KRAG is all fudgy! Stomp him now!", 2.0)
	return true


func _choco_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_chocs(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all fudgy
		if solid_t <= 0 and dying < 0:   # sugary again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PIXEL KRAG hops about in a big gamer headset: he's TOO GLITCHY to hurt. His pixel park has 4 GAME BUTTONS
## (gamebutton.gd). Blip one while he's near it: BLIP! The pixel wave scrambles him, he turns all blocky and
## he's dizzy for BTN_STUN s (hits count double), then he's glitchy again.
const BTN_STUN := 4.5
var pixelings := 0                 # (for the test)

func _make_btns(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "btn": game.btns_now().add(p, GameButtons.BOSS_RING)})


## A game button's pixel wave reached him. True when it knocked him dizzy.
func btn_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	pixelings += 1
	solid_t = BTN_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BLIP!", Color("e8413b"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BLIP!", "PIXEL KRAG is all scrambled! Stomp him now!", 2.0)
	return true


func _pixel_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_btns(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all scrambled
		if solid_t <= 0 and dying < 0:   # glitchy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## ASTRO KRAG floats about in a big space helmet: he's TOO COSMIC to hurt. His space station has 4 TELEPORTER PADS
## (telepad.gd). Warp one while he's near it: WARP! The teleport beam zaps him about, he doesn't know where he is and
## he's dizzy for TELE_STUN s (hits count double), then he's cosmic again.
const TELE_STUN := 4.5
var warpings := 0                 # (for the test)

func _make_teles(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "tele": game.teles_now().add(p, TelePads.BOSS_RING)})


## A teleporter pad's beam reached him. True when it knocked him dizzy.
func tele_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	warpings += 1
	solid_t = TELE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("8a5aff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WARP!", Color("8a5aff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WARP!", "ASTRO KRAG doesn't know where he is! Stomp him now!", 2.0)
	return true


func _astro_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_teles(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all mixed up
		if solid_t <= 0 and dying < 0:   # cosmic again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SUB KRAG stomps about in a brass diving helmet: he's TOO SALTY to hurt. His submarine bay has 4 SONAR BUOYS
## (sonar.gd). Ping one while he's near it: PING! The loud sound wave rattles his helmet, his ears ring and
## he's dizzy for SONAR_STUN s (hits count double), then he's salty again.
const SONAR_STUN := 4.5
var pingings := 0                 # (for the test)

func _make_sonars(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "sonar": game.sonars_now().add(p, SonarBuoys.BOSS_RING)})


## A sonar buoy's ping reached him. True when it knocked him dizzy.
func sonar_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	pingings += 1
	solid_t = SONAR_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("3ab8e8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "PING!", Color("3ab8e8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("PING!", "SUB KRAG's helmet is ringing! Stomp him now!", 2.0)
	return true


func _sub_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_sonars(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, his helmet ringing
		if solid_t <= 0 and dying < 0:   # salty again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## COASTER KRAG zooms about in a ride helmet: he's TOO TWIRLY to hurt. His theme park has 4 SPINNING TEACUPS
## (teacup.gd). Spin one while he's near it: WHEEE! The spinning wind catches him, he twirls round and round and
## he's dizzy for CUP_STUN s (hits count double), then he's twirly again.
const CUP_STUN := 4.5
var whirlings := 0                 # (for the test)

func _make_cups(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "cup": game.cups_now().add(p, TeaCups.BOSS_RING)})


## A spinning teacup's wind reached him. True when it knocked him dizzy.
func cup_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	whirlings += 1
	solid_t = CUP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff8ac0"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WHEEE!", Color("ff8ac0"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WHEEE!", "COASTER KRAG is too dizzy to stand! Stomp him now!", 2.0)
	return true


func _coaster_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_cups(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, too dizzy to stand
		if solid_t <= 0 and dying < 0:   # twirly again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## MAGICIAN KRAG waves his wand in a tall top hat: he's TOO TRICKSY to hurt. His magic show has 4 MAGIC HATS
## (magichat.gd). Tap one while he's near it: TA-DA! A bunny hops out, the trick goes on him, he gets big bunny ears and
## he's dizzy for HAT_STUN s (hits count double), then he's tricksy again.
const HAT_STUN := 4.5
var tricks_done := 0                 # (for the test)

func _make_hats(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "hat": game.hats_now().add(p, MagicHats.BOSS_RING)})


## A magic hat's trick reached him. True when it knocked him dizzy.
func hat_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	tricks_done += 1
	solid_t = HAT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("a85ae8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "TA-DA!", Color("a85ae8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("TA-DA!", "MAGICIAN KRAG got bunny ears! Stomp him now!", 2.0)
	return true


func _magic_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_hats(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling in his bunny ears
		if solid_t <= 0 and dying < 0:   # tricksy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BOOKWORM KRAG reads every trick in his big glasses: he's TOO CLEVER to hurt. His library has 4 POP-UP BOOKS
## (storybook.gd). Open one while he's near it: POP! A paper monster jumps out, he gets the fright of his life and
## he's dizzy for BOOK_STUN s (hits count double), then he's clever again.
const BOOK_STUN := 4.5
var surprisings := 0                 # (for the test)

func _make_books(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "book": game.books_now().add(p, StoryBooks.BOSS_RING)})


## A pop-up book's surprise reached him. True when it knocked him dizzy.
func book_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	surprisings += 1
	solid_t = BOOK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdfdf4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POP!", Color("3a8ae8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POP!", "BOOKWORM KRAG got a big fright! Stomp him now!", 2.0)
	return true


func _book_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_books(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # shaking with fright
		if solid_t <= 0 and dying < 0:   # clever again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## ELF KRAG bounces about in a pointy elf hat: he's TOO JOLLY to hurt. His toy workshop has 4 JINGLE BELLS
## (jinglebell.gd). Ring one while he's near it: JINGLE! He can't stop dancing to the bells and he's dizzy for
## BELL_STUN s (hits count double), then he's jolly again.
const BELL_STUN := 4.5
var jinglings := 0                 # (for the test)

func _make_bells(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "bell": game.bells_now().add(p, JingleBells.BOSS_RING)})


## A jingle bell's ring reached him. True when it knocked him dizzy.
func bell_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	jinglings += 1
	solid_t = BELL_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("e8413b"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "JINGLE!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("JINGLE!", "ELF KRAG is dancing to the bells! Stomp him now!", 2.0)
	return true


func _elf_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bells(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # dancing to the bells
		if solid_t <= 0 and dying < 0:   # jolly again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BEAR KRAG stomps about in a big furry bear suit: he's TOO GRUMPY to hurt. His campsite has 4 CAMP LANTERNS
## (camplight.gd). Shine one while he's near it: FLASH! The bright light makes him see stars and he's dizzy for
## CAMP_STUN s (hits count double), then he's grumpy again.
const CAMP_STUN := 4.5
var shinings := 0                 # (for the test)

func _make_camps(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "camp": game.camps_now().add(p, CampLanterns.BOSS_RING)})


## A camp lantern's light reached him. True when it knocked him dizzy.
func camp_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	shinings += 1
	solid_t = CAMP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffd23a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "FLASH!", Color("ffe68a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("FLASH!", "BEAR KRAG is seeing stars! Stomp him now!", 2.0)
	return true


func _bear_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_camps(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # rubbing his eyes
		if solid_t <= 0 and dying < 0:   # grumpy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SPEEDY KRAG zooms about in his racing helmet: he's TOO SPEEDY to hurt. His race track has 4 CHECKERED FLAGS
## (raceflag.gd). Wave one while he's near it: VROOM! He thinks the race is over, spins out and he's dizzy for
## ZOOM_STUN s (hits count double), then he's speedy again.
const ZOOM_STUN := 4.5
var spinouts := 0                 # (for the test)

func _make_zooms(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "zoom": game.zooms_now().add(p, RaceFlags.BOSS_RING)})


## A checkered flag's vroom reached him. True when it knocked him dizzy.
func zoom_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	spinouts += 1
	solid_t = ZOOM_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdfdf4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "VROOM!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("VROOM!", "SPEEDY KRAG spun out! Stomp him now!", 2.0)
	return true


func _speedy_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_zooms(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.y += dt * 10.0 * minf(solid_t, 1.0)   # spinning out round and round
		if solid_t <= 0 and dying < 0:   # speedy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## ROBBER KRAG dodges everything with his sneaky robber tricks: he's TOO TRICKY to hurt. His police yard has 4 POLICE
## SIRENS (siren.gd). Set one off while he's near it: WEE-OO! He freezes with his hands up and he's dizzy for
## COP_STUN s (hits count double), then he's tricky again.
const COP_STUN := 4.5
var nabs := 0                 # (for the test)

func _make_cops(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "cop": game.cops_now().add(p, PoliceSirens.BOSS_RING)})


## A police siren's wail reached him. True when it knocked him dizzy.
func cop_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	nabs += 1
	solid_t = COP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("3a8ae8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WEE-OO!", Color("ff4a4a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WEE-OO!", "ROBBER KRAG has his hands up! Stomp him now!", 2.0)
	return true


func _robber_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_cops(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.12 * sin(solid_t * 16.0) * minf(solid_t, 1.0)   # shaking with his hands up
		if solid_t <= 0 and dying < 0:   # tricky again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PUPPY KRAG wears a big fluffy puppy suit: he's TOO FLUFFY to hurt. His dog park has 4 SQUEAKY BONES (squeaky.gd).
## Squeak one while he's near it: SQUEAK! He can't help chasing the noise, gets in a tangle and he's dizzy for
## PUP_STUN s (hits count double), then he's fluffy again.
const PUP_STUN := 4.5
var squeakings := 0                 # (for the test)

func _make_pups(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "pup": game.pups_now().add(p, SqueakyBones.BOSS_RING)})


## A squeaky bone's squeak reached him. True when it knocked him dizzy.
func pup_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	squeakings += 1
	solid_t = PUP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdfdf4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SQUEAK!", Color("6ad8ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SQUEAK!", "PUPPY KRAG is chasing his tail! Stomp him now!", 2.0)
	return true


func _puppy_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_pups(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.y += dt * 9.0   # chasing his own tail round and round
		if solid_t <= 0 and dying < 0:   # fluffy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## UNICORN KRAG glitters so brightly you can't even see him: he's TOO SPARKLY to hurt. His rainbow field has 4 MAGIC
## HORNS (magichorn.gd). Shimmer one while he's near it: SHIMMER! The magic turns his sparkle off and he's dizzy for
## GLIM_STUN s (hits count double), then he's sparkly again.
const GLIM_STUN := 4.5
var glimmers := 0                 # (for the test)

func _make_glims(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "glim": game.glims_now().add(p, MagicHorns.BOSS_RING)})


## A magic horn's sparkles reached him. True when it knocked him dizzy.
func glim_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	glimmers += 1
	solid_t = GLIM_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("c88aff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SHIMMER!", Color("ff8ad8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SHIMMER!", "UNICORN KRAG lost his sparkle! Stomp him now!", 2.0)
	return true


func _unicorn_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_glims(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.15 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # dizzy from all the magic
		if solid_t <= 0 and dying < 0:   # sparkly again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BAKER KRAG has a crust as hard as an old loaf: he's TOO CRUSTY to hurt. His kitchen has 4 FLOUR PUFFERS (flourpuff.gd).
## Puff one while he's near it: POOF! The flour gets up his nose, he sneezes his crust off and he's dizzy for
## FLOUR_STUN s (hits count double), then he's crusty again.
const FLOUR_STUN := 4.5
var puffings := 0                 # (for the test)

func _make_flours(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "flour": game.flours_now().add(p, FlourPuffers.BOSS_RING)})


## A flour puffer's flour reached him. True when it knocked him dizzy.
func flour_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	puffings += 1
	solid_t = FLOUR_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdfdf4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "AH-CHOO!", Color("fdfdf4"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("AH-CHOO!", "BAKER KRAG sneezed his crust off! Stomp him now!", 2.0)
	return true


func _baker_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_flours(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.x = 0.25 * absf(sin(solid_t * 5.0)) * minf(solid_t, 1.0)   # sneezing again and again
		if solid_t <= 0 and dying < 0:   # crusty again
			harmless = false
			rotation.x = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SQUIRREL KRAG hides behind a huge bushy tail: he's TOO BUSHY to hurt. His treetop has 4 ACORN POPPERS (acornpop.gd).
## Pop one while he's near it: POP-POP! The acorns conk him on the head and he's dizzy for NUT_STUN s
## (hits count double), then he's bushy again.
const NUT_STUN := 4.5
var nutted := 0                 # (for the test)

func _make_nuts(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "nut": game.nuts_now().add(p, AcornPoppers.BOSS_RING)})


## An acorn popper's acorns reached him. True when it knocked him dizzy.
func nut_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	nutted += 1
	solid_t = NUT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("a8692e"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POP-POP!", Color("ffb02e"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POP-POP!", "SQUIRREL KRAG got conked by acorns! Stomp him now!", 2.0)
	return true


func _squirrel_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_nuts(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 8.0) * minf(solid_t, 1.0)   # wobbling, seeing stars
		if solid_t <= 0 and dying < 0:   # bushy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## DIGGER KRAG wears a big steel hard hat: he's TOO HARD-HATTED to hurt. His dig site has 4 JACKHAMMERS (jackhammer.gd).
## Start one while he's near it: RAT-A-TAT! The rumble shakes his hat loose and he's shaken and dizzy for JACK_STUN s
## (hits count double), then he's hard-hatted again.
const JACK_STUN := 4.5
var shakeups := 0                 # (for the test)

func _make_jacks(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "jack": game.jacks_now().add(p, Jackhammers.BOSS_RING)})


## A jackhammer's rumble reached him. True when it knocked him dizzy.
func jack_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	shakeups += 1
	solid_t = JACK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffd23a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "RAT-A-TAT!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("RAT-A-TAT!", "DIGGER KRAG is all shook up! Stomp him now!", 2.0)
	return true


func _digger_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_jacks(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.1 * sin(solid_t * 30.0) * minf(solid_t, 1.0)   # rattling all over
		if solid_t <= 0 and dying < 0:   # hard-hatted again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SMOKY KRAG hides in a cloud of grey smoke: he's TOO SMOKY to hurt. His fire yard has 4 FIRE HOSES (firehose.gd).
## Turn one on while he's near it: SPLOOSH! The water washes his smoke away and he's soaked and dizzy for HOSE_STUN s
## (hits count double), then he's smoky again.
const HOSE_STUN := 4.5
var douses := 0                 # (for the test)

func _make_hoses(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "hose": game.hoses_now().add(p, FireHoses.BOSS_RING)})


## A fire hose's water reached him. True when it knocked him dizzy.
func hose_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	douses += 1
	solid_t = HOSE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("6ad8ff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLOOSH!", Color("6ad8ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLOOSH!", "SMOKY KRAG's smoke is all washed away! Stomp him now!", 2.0)
	return true


func _smoky_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_hoses(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.15 * sin(solid_t * 12.0) * minf(solid_t, 1.0)   # shaking the water off
		if solid_t <= 0 and dying < 0:   # smoky again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## MOVIE KRAG thinks he's a big movie star: he's TOO FAMOUS to hurt. His film set has 4 FLASH CAMERAS (flashcam.gd).
## Snap one while he's near it: SAY CHEESE! The big flash dazzles him and he's dazzled and dizzy for FLASH_STUN s
## (hits count double), then he's famous again.
const FLASH_STUN := 4.5
var dazzles := 0                 # (for the test)

func _make_flash_cams(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "fcam": game.flashcams_now().add(p, FlashCams.BOSS_RING)})


## A flash camera's flash reached him. True when it knocked him dizzy.
func flash_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	dazzles += 1
	solid_t = FLASH_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fff4a8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "CHEESE!", Color("fff4a8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SAY CHEESE!", "MOVIE KRAG is dazzled by the flash! Stomp him now!", 2.0)
	return true


func _movie_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_flash_cams(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.18 * sin(solid_t * 7.0) * minf(solid_t, 1.0)   # tottering about, seeing spots
		if solid_t <= 0 and dying < 0:   # famous again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## GOOP KRAG is covered in slippery goop: he's TOO GOOEY to hurt. His slime pit has 4 GOO CANNONS (goocannon.gd).
## Fire one while he's near it: BLORP! The sticky slime glues him down and he's slimed and dizzy for GOO_STUN s
## (hits count double), then he's gooey again.
const GOO_STUN := 4.5
var slimes := 0                 # (for the test)

func _make_goo_cannons(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "gcan": game.goos_now().add(p, GooCannons.BOSS_RING)})


## A goo cannon's slime reached him. True when it knocked him dizzy.
func goo_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	slimes += 1
	solid_t = GOO_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("7ef04a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BLORP!", Color("7ef04a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BLORP!", "GOOP KRAG is stuck in the slime! Stomp him now!", 2.0)
	return true


func _goop_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_goo_cannons(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.12 * sin(solid_t * 9.0) * minf(solid_t, 1.0)   # wriggling, stuck in the slime
		if solid_t <= 0 and dying < 0:   # gooey again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## TRUCK KRAG drives a monster truck: he's TOO REVVED UP to hurt. His rally ring has 4 AIR HORNS (airhorn.gd).
## Honk one while he's near it: HONK! The big noise makes him see stars and he's dazed and dizzy for HONK_STUN s
## (hits count double), then he's revved up again.
const HONK_STUN := 4.5
var dazes := 0                 # (for the test)

func _make_horns(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "horn": game.horns_now().add(p, AirHorns.BOSS_RING)})


## An air horn's honk reached him. True when it knocked him dizzy.
func horn_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	dazes += 1
	solid_t = HONK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffd23a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "HONK!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("HONK!", "TRUCK KRAG is seeing stars! Stomp him now!", 2.0)
	return true


func _truck_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_horns(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 6.0) * minf(solid_t, 1.0)   # wobbling, seeing stars
		if solid_t <= 0 and dying < 0:   # revved up again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SKATER KRAG rolls about on his skateboard: he's TOO RAD to hurt. His skate bowl has 4 BOOMBOXES (boombox.gd).
## Jam one while he's near it: JAM! The music makes him dance and he's grooving and dizzy for GROOVE_STUN s
## (hits count double), then he's rad again.
const GROOVE_STUN := 4.5
var grooves := 0                 # (for the test)

func _make_boomboxes(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "boombox": game.boomboxes_now().add(p, Boomboxes.BOSS_RING)})


## A boombox's music reached him. True when it knocked him dizzy.
func boombox_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	grooves += 1
	solid_t = GROOVE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff5ab4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "JAM!", Color("ff5ab4"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("JAM!", "SKATER KRAG can't stop dancing! Stomp him now!", 2.0)
	return true


func _skate_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_boomboxes(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.25 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # dancing, he can't stop
		if solid_t <= 0 and dying < 0:   # rad again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BOLT KRAG built himself a robot suit: he's TOO METAL to hurt. His lab has 4 ZAP COILS (zapcoil.gd).
## Zap one while he's near it: ZAP! The jolt fizzes his robot suit and he's buzzing and dizzy for ZAP_STUN s
## (hits count double), then he's metal again.
const ZAP_STUN := 4.5
var jolts := 0                 # (for the test)

func _make_coils(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "coil": game.coils_now().add(p, ZapCoils.BOSS_RING)})


## A zap coil's zap reached him. True when it knocked him dizzy.
func coil_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	jolts += 1
	solid_t = ZAP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("6ad8ff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "ZAP!", Color("6ad8ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("ZAP!", "BOLT KRAG's robot suit is all fizzy! Stomp him now!", 2.0)
	return true


func _bolt_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_coils(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 14.0) * minf(solid_t, 1.0)   # buzzing, all fizzy
		if solid_t <= 0 and dying < 0:   # metal again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## CAPE KRAG thinks he's a superhero: he's TOO SUPER to hurt. His hideout has 4 HERO BEACONS (herobeacon.gd).
## Flash one while he's near it: FLASH! A hero net drops on him and he's tangled and dizzy for NET_STUN s
## (hits count double), then he's super again.
const NET_STUN := 4.5
var nets := 0                 # (for the test)

func _make_beacons(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "beacon": game.beacons_now().add(p, HeroBeacons.BOSS_RING)})


## A hero beacon's flash reached him. True when it knocked him dizzy.
func beacon_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	nets += 1
	solid_t = NET_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffd23a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "FLASH!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("FLASH!", "CAPE KRAG is tangled up in a hero net! Stomp him now!", 2.0)
	return true


func _cape_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_beacons(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 8.0) * minf(solid_t, 1.0)   # wobbling, all tangled up
		if solid_t <= 0 and dying < 0:   # super again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## DRAGON KRAG lives up in the peaks: he's TOO SCALY to hurt. His lair has 4 DRAGON EGGS (dragonegg.gd).
## Hatch one while he's near it: PUFF! The baby dragon's warm puff makes him TOASTY and dizzy for TOAST_STUN s
## (hits count double), then he's scaly again.
const TOAST_STUN := 4.5
var toasts := 0                 # (for the test)

func _make_dragon_eggs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "egg": game.eggs_now().add(p, DragonEggs.BOSS_RING)})


## A baby dragon's warm puff reached him. True when it knocked him dizzy.
func egg_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	toasts += 1
	solid_t = TOAST_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff8a2a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "PUFF!", Color("ff8a2a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("PUFF!", "DRAGON KRAG is all toasty and dizzy! Stomp him now!", 2.0)
	return true


func _dragon_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_dragon_eggs(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 8.0) * minf(solid_t, 1.0)   # wobbling, all toasty and dizzy
		if solid_t <= 0 and dying < 0:   # scaly again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PHARAOH KRAG rules the pyramids: he's TOO ROYAL to hurt. His tomb has 4 MUMMY JARS (mummyjar.gd).
## Open one while he's near it: WHOOSH! Bandages wrap him up like a mummy for WRAP_STUN s
## (hits count double), then he's royal again.
const WRAP_STUN := 4.5
var mummies := 0                 # (for the test)

func _make_jars(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "jar": game.jars_now().add(p, MummyJars.BOSS_RING)})


## A mummy jar's bandages reached him. True when it knocked him dizzy.
func jar_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	mummies += 1
	solid_t = WRAP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdf4e0"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WHOOSH!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WHOOSH!", "PHARAOH KRAG is all wrapped up like a mummy! Stomp him now!", 2.0)
	return true


func _pharaoh_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_jars(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.y += dt * 3.0 * minf(solid_t, 1.0)   # spinning round as the bandages wrap him
		if solid_t <= 0 and dying < 0:   # royal again
			harmless = false
			rotation.y = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PIZZA KRAG runs the pizza place: he's TOO CHEESY to hurt. His kitchen has 4 PIZZA OVENS (pizzaoven.gd).
## Bake one while he's near it: DING! A giant pizza lands SPLAT on him: he's stuck in cheese for CHEESE_STUN s
## (hits count double), then he's cheesy again.
const CHEESE_STUN := 4.5
var pizzas := 0                 # (for the test)

func _make_ovens(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "oven": game.ovens_now().add(p, PizzaOvens.BOSS_RING)})


## A pizza from a pizza oven landed on him. True when it knocked him dizzy.
func oven_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	pizzas += 1
	solid_t = CHEESE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffd23a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLAT!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLAT!", "PIZZA KRAG is stuck in cheese! Stomp him now!", 2.0)
	return true


func _pizza_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_ovens(game)
	if solid_t > 0:
		solid_t -= dt
		scale.y = 1.0 - 0.3 * minf(solid_t, 1.0)   # squashed under the pizza
		if solid_t <= 0 and dying < 0:   # cheesy again
			harmless = false
			scale.y = 1.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## ZORP KRAG came from outer space: he's TOO SPACEY to hurt. His space base has 4 UFO BEAMS (ufopad.gd).
## Call one while he's near it: ZWOOP! The beam spins him round till he's dizzy for BEAM_STUN s
## (hits count double), then he's spacey again.
const BEAM_STUN := 4.5
var beamups := 0                 # (for the test)

func _make_ufos(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "ufo": game.ufos_now().add(p, UfoPads.BOSS_RING)})


## A UFO beam reached him. True when it knocked him dizzy.
func ufo_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	beamups += 1
	solid_t = BEAM_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("7dff8a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "ZWOOP!", Color("7dff8a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("ZWOOP!", "ZORP KRAG is all dizzy from the beam! Stomp him now!", 2.0)
	return true


func _zorp_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_ufos(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 8.0) * minf(solid_t, 1.0)   # wobbling, all dizzy
		if solid_t <= 0 and dying < 0:   # spacey again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PAINT KRAG thinks he's a great artist: he's TOO ARTSY to hurt. His art studio has 4 PAINT BUCKETS
## (paintbucket.gd). Tip one while he's near it: SPLASH! Paint in his eyes makes him dizzy for PAINT_STUN s
## (hits count double), then he's artsy again.
const PAINT_STUN := 4.5
var splats := 0                 # (for the test)

func _make_buckets(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "bucket": game.buckets_now().add(p, PaintBuckets.BOSS_RING)})


## A paint bucket's paint reached him. True when it knocked him dizzy.
func bucket_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	splats += 1
	solid_t = PAINT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff5aa8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLASH!", Color("5ab8ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLASH!", "PAINT KRAG has paint in his eyes! Stomp him now!", 2.0)
	return true


func _paint_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_buckets(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.25 * sin(solid_t * 6.0) * minf(solid_t, 1.0)   # wobbling, he can't see
		if solid_t <= 0 and dying < 0:   # artsy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SCOOP KRAG is dripping with hot fudge: he's TOO STICKY to hurt. His ice cream parlour has 4 FROST
## CONES (frostcone.gd). Blast one while he's near it: BRRR! The frost freezes the fudge and he's dizzy
## for CHILL_STUN s (hits count double), then he's sticky again.
const CHILL_STUN := 4.5
var chills := 0                 # (for the test)

func _make_cones(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "cone": game.cones_now().add(p, FrostCones.BOSS_RING)})


## A frost cone's frost reached him. True when it knocked him dizzy.
func cone_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	chills += 1
	solid_t = CHILL_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("a8e8ff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BRRR!", Color("a8e8ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BRRR!", "SCOOP KRAG's fudge is frozen! Stomp him now!", 2.0)
	return true


func _scoop_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_cones(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.12 * sin(solid_t * 30.0) * minf(solid_t, 1.0)   # shivering with cold
		if solid_t <= 0 and dying < 0:   # sticky again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## SHROOM KRAG ate a GROW mushroom: he's TOO BIG to hurt. His mushroom grove has 4 SHRINK SHROOMS
## (shroom.gd). Puff one while he's near it: PFFF! The spores make him dizzy for SHRINK_STUN s
## (hits count double), then he's big again.
const SHRINK_STUN := 4.5
var shrinks := 0                 # (for the test)

func _make_shrooms(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "shroom": game.shrooms_now().add(p, ShrinkShrooms.BOSS_RING)})


## A shrink shroom's spores reached him. True when it knocked him dizzy.
func shroom_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	shrinks += 1
	solid_t = SHRINK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("c8ff8a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "PFFF!", Color("c8ff8a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("PFFF!", "SHROOM KRAG is dizzy from the spores! Stomp him now!", 2.0)
	return true


func _shroom_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_shrooms(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.25 * sin(solid_t * 5.0) * minf(solid_t, 1.0)   # swaying, all dizzy
		if solid_t <= 0 and dying < 0:   # big again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PARTY KRAG bounces about on springy party shoes: TOO BOUNCY to hurt. His party hall has 4 PARTY
## POPPERS (popper.gd). Pull one while he's near it: POP! He's tangled up in streamers: dizzy for
## FLOAT_STUN s (hits count double), then he's bouncy again.
const FLOAT_STUN := 4.5
var pops := 0                 # (for the test)

func _make_poppers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "popper": game.poppers_now().add(p, PartyPoppers.BOSS_RING)})


## A party popper's confetti reached him. True when it knocked him dizzy.
func popper_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	pops += 1
	solid_t = FLOAT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff5aa8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POP!", Color("ff5aa8"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POP!", "PARTY KRAG is tangled in streamers! Stomp him now!", 2.0)
	return true


func _party_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_poppers(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.2 * sin(solid_t * 10.0) * minf(solid_t, 1.0)   # wobbling, all tangled up
		if solid_t <= 0 and dying < 0:   # bouncy again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PAJAMA KRAG won't go to bed: TOO WIDE AWAKE to hurt. His bedroom has 4 MUSIC BOXES (musicbox.gd).
## Wind one while he's near it: LA LA LAAA! He nods off: dizzy for SLEEP_STUN s (hits count double),
## then he wakes up again.
const SLEEP_STUN := 4.5
var naps := 0                 # (for the test)

func _make_lulls(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "lull": game.lulls_now().add(p, MusicBoxes.BOSS_RING)})


## A music box's lullaby reached him. True when it knocked him dizzy.
func lull_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	naps += 1
	solid_t = SLEEP_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("b48cff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "Zzz...", Color("b48cff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("Zzz...", "PAJAMA KRAG nodded off! Stomp him now!", 2.0)
	return true


func _dream_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_lulls(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.z = 0.35 * sin(minf(solid_t, 1.0) * PI * 0.5)   # nodding off on his feet
		if solid_t <= 0 and dying < 0:   # awake again
			harmless = false
			rotation.z = 0.0
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## LION KRAG roars and pounces: TOO WILD to hurt. His den has 4 JUNGLE DRUMS (jungledrum.gd).
## Bang one while he's near it: BOOM BOOM! He can't help dancing: dizzy for DANCE_STUN s (hits
## count double), then he's wild again.
const DANCE_STUN := 4.5
var dances := 0                 # (for the test)

func _make_drums(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "drum": game.drums_now().add(p, JungleDrums.BOSS_RING)})


## A drum's beat reached him. True when it knocked him dizzy.
func drum_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	dances += 1
	solid_t = DANCE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffb020"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BOOM BOOM!", Color("ffb020"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BOOM BOOM!", "LION KRAG can't stop dancing! Stomp him now!", 2.0)
	return true


func _safari_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_drums(game)
	if solid_t > 0:
		solid_t -= dt
		rotation.y += dt * 7.0   # dancing!
		if solid_t <= 0 and dying < 0:   # wild again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## OCTO KRAG is covered in slippery ink: TOO SLIPPERY to hurt. His grotto has 4 GIANT CLAMS
## (giantclam.gd). Touch one while he's near it: SNAP! It nips him: dizzy for PEARL_STUN s (hits
## count double), then he's slippery again.
const PEARL_STUN := 4.5
var snaps := 0                 # (for the test)

func _make_clams(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "clam": game.clams_now().add(p, GiantClams.BOSS_RING)})


## A clam's snap reached him. True when it knocked him dizzy.
func clam_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	snaps += 1
	solid_t = PEARL_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdfdf4"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SNAP!", Color("9fe0ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SNAP!", "A clam nipped OCTO KRAG! Stomp him now!", 2.0)
	return true


func _reef_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_clams(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # slippery again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## WIZARD KRAG hides behind a magic shield: TOO MAGICAL to hurt. His tower has 4 MAGIC ORBS
## (magicorb.gd). Zap one while he's near it: ZAP! RIBBIT! He's a frog for a moment: dizzy for
## FROG_STUN s (hits count double), then he turns back and his shield comes back.
const FROG_STUN := 4.5
var zaps := 0                 # (for the test)

func _make_orbs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "orb": game.orbs_now().add(p, MagicOrbs.BOSS_RING)})


## An orb's zap reached him. True when it knocked him dizzy.
func orb_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	zaps += 1
	solid_t = FROG_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("5ef08a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "RIBBIT!", Color("5ef08a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("RIBBIT!", "WIZARD KRAG is a frog! Stomp him now!", 2.0)
	return true


func _wizard_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_orbs(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # shield back on
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## FARMER KRAG is covered in mud: TOO MUDDY to hurt. His farmyard has 4 SPRINKLERS (sprinkler.gd).
## Turn one on while he's near it: SPLOOSH! The spray washes his mud off: dizzy for SPLASH_STUN s
## (hits count double), then he rolls in the mud again.
const SPLASH_STUN := 4.5
var sprays := 0                 # (for the test)

func _make_sprinklers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "spr": game.sprinklers_now().add(p, Sprinklers.BOSS_RING)})


## A sprinkler's spray reached him. True when it knocked him dizzy.
func sprinkler_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	sprays += 1
	solid_t = SPLASH_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("8fd8ff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SPLOOSH!", Color("8fd8ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SPLOOSH!", "The water washed his mud off! Stomp FARMER KRAG now!", 2.0)
	return true


func _farm_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_sprinklers(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # muddy again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## JUNK KRAG wears a suit of old scrap: TOO RUSTY to hurt. His scrapyard has 4 BIG MAGNETS
## (scrapmag.gd). Switch one on while he's near it: CLANG! It yanks the scrap right off him:
## dizzy for SCRAPMAG_STUN s (hits count double), then he's rusty again.
const SCRAPMAG_STUN := 4.5
var clangs := 0                # (for the test)

func _make_scrapmags(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "smag": game.scrapmags_now().add(p, ScrapMagnets.BOSS_RANGE)})


## A magnet's pull reached him. True when it knocked him dizzy.
func scrapmag_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	clangs += 1
	solid_t = SCRAPMAG_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("c4cede"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "CLANG!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("CLANG!", "The magnet pulled his scrap off! Stomp JUNK KRAG now!", 2.0)
	return true


func _junk_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_scrapmags(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # rusty again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BALLOON KRAG bobs about under a party balloon: TOO FLOATY to hurt. His yard has 4 BIG FANS
## (fan.gd), all pointing at the middle. Touch one while he's in front of it: WHOOSH! The wind
## spins him round: dizzy for WIND_STUN s (hits count double), then he's floating again.
const WIND_STUN := 4.5
var whooshes := 0              # (for the test)

func _make_fans(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var d := mid - p
		d.y = 0
		lamps.append({"pos": p, "on": 0.0, "fan": game.fans_now().add(p, d.normalized(), d.length() + 2.0)})


## A fan's wind reached him. True when it knocked him dizzy.
func wind_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	whooshes += 1
	solid_t = WIND_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.7
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("dff4ff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "WHOOSH!", Color("9fe0ff"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("WHOOSH!", "The wind got him! Stomp BALLOON KRAG now!", 2.0)
	return true


func _balloon_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_fans(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # floating again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## NINJA KRAG dodges every hit: TOO SNEAKY to hurt. His dojo has 4 GONGS (gong.gd). Ring one
## while he's near it: BONG! The ring reaches him and he holds his ears: dizzy for GONG_STUN s
## (hits count double), then he's sneaking again.
const GONG_STUN := 4.5
var bongs := 0                 # (for the test)

func _make_gongs(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "gong": game.gongs_now().add(p, Gongs.BOSS_RING)})


## A gong's ring reached him. True when it knocked him dizzy.
func gong_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	bongs += 1
	solid_t = GONG_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ffd23a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BONG!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BONG!", "Too loud for him! Stomp NINJA KRAG now!", 2.0)
	return true


func _ninja_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_gongs(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # sneaking again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## GIGGLE KRAG laughs at every hit: TOO SILLY to hurt. His fun house has 4 PUNCH BOXES
## (punchbox.gd), all pointing at the middle. Touch one while he's in front of it: the glove
## springs out. POW! Dizzy for PUNCH_STUN s (hits count double), then he's giggling again.
const PUNCH_STUN := 4.5
var pows := 0                  # (for the test)

func _make_punchers(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var d := mid - p
		d.y = 0
		lamps.append({"pos": p, "on": 0.0, "box": game.punchers_now().add(p, d.normalized(), d.length() + 2.0)})


## A punch box's glove reached him. True when it knocked him dizzy.
func punch_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	pows += 1
	solid_t = PUNCH_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff5a4a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "POW!", Color("ffd23a"), 90, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("POW!", "The glove got him! Stomp GIGGLE KRAG now!", 2.0)
	return true


func _giggle_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_punchers(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # giggling again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## MUCKY KRAG is covered in slippery mud: TOO MUDDY to hurt. His bathroom has 4 BUBBLE BLOWERS
## (bubbler.gd), all pointing at the middle. Touch one while he's in front of it: the bubbles
## wash him. SQUEAKY CLEAN! Dizzy for BUBBLE_STUN s (hits count double), then he's mucky again.
const BUBBLE_STUN := 4.5
var washes := 0                # (for the test)

func _make_bubblers(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var d := mid - p
		d.y = 0
		lamps.append({"pos": p, "on": 0.0, "blower": game.bubblers_now().add(p, d.normalized(), d.length() + 3.0)})


## A blower's bubbles reached him. True when they washed him dizzy.
func bubble_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	washes += 1
	solid_t = BUBBLE_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.6
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("dff4ff"), 30, 6, 6)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SQUEAKY CLEAN!", Color("9fe0ff"), 76, 1.2)
	game.sfx("item")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SQUEAKY CLEAN!", "The bubbles washed him! Stomp MUCKY KRAG now!", 2.0)
	return true


func _mucky_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bubblers(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # mucky again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## TEETER KRAG is the biggest kid on the playground: TOO STRONG to hurt. His yard has 4 SEESAWS
## (seesaw.gd), each with a big ball on its low end, all aimed at the middle. Jump on the high
## end of one: the ball flies at him. KA-BONK! Dizzy for SEESAW_STUN s (hits count double),
## then he's up again.
const SEESAW_STUN := 4.5
var seesaw_bonks := 0          # (for the test)

func _make_seesaws(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var d := mid - p
		d.y = 0
		lamps.append({"pos": p, "on": 0.0, "saw": game.seesaws_now().add(p, d.normalized(), d.length() - Seesaws.LEN * 0.5)})


## A seesaw's ball came down on him. True when it knocked him dizzy.
func seesaw_hit(game) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	seesaw_bonks += 1
	solid_t = SEESAW_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff5a4a"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "KA-BONK!", Color("ffd23a"), 80, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("KA-BONK!", "The ball landed on him! Stomp TEETER KRAG now!", 2.0)
	return true


func _teeter_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_seesaws(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back on his feet
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## DOMINO KRAG is built like a brick: TOO STURDY to hurt. His table has 4 rows of 5 DOMINOES
## (domino.gd), all pointing at the middle. Touch the first domino of a row: they topple one after
## another, and if one lands on him: TIMBER! Dizzy for DOMINO_STUN s (hits count double), then
## he's up again.
const DOMINO_STUN := 4.5
const BOSS_ROW := 5            # dominoes in each of his rows (the last one lands just short of the middle)
var domino_bonks := 0          # (for the test)

func _make_dominoes(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var d := mid - p
		d.y = 0
		d = d.normalized()   # the row starts just far enough out for its last domino to land in the middle
		var p1 := mid - d * (Dominoes.GAP * (BOSS_ROW - 1) + Dominoes.H + 0.8)
		lamps.append({"pos": p1, "on": 0.0, "row": game.dominoes_now().add_row(p1, d, BOSS_ROW)})


## A domino of this row fell on him. True when it knocked him dizzy.
func domino_hit(game, _row: Dictionary) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	domino_bonks += 1
	solid_t = DOMINO_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.9
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("fdfdff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "TIMBER!", Color("ffd23a"), 80, 1.2)
	game.sfx("slam")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("TIMBER!", "The dominoes fell on him! Stomp DOMINO KRAG now!", 2.0)
	return true


func _domino_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_dominoes(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back on his feet
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## HOCKEY KRAG wears thick goalie pads: TOO PADDED to hurt. His rink has 4 giant PUCKS (puck.gd).
## Run into a puck and it slides away from you: slide one into him. BONK! Dizzy for PUCK_STUN s
## (hits count double), then he's up again.
const PUCK_STUN := 4.5
var puck_bonks := 0            # (for the test)

func _make_pucks(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "puck": game.pucks_now().add(p)})


## This puck slid into him. True when it knocked him dizzy.
func puck_hit(game, c: Dictionary) -> bool:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return false
	safe_t = 0
	puck_bonks += 1
	solid_t = PUCK_STUN + Workshop.dizzy_more(game)
	var away: Vector3 = c.dir
	position += away * 0.8
	var ar: Rect2 = level.arena
	position.x = clampf(position.x, ar.position.x + 1.6, ar.end.x - 0.6)
	position.z = clampf(position.z, ar.position.y + 1.6, ar.end.y - 0.6)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.8
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("bfe6ff"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BONK!", Color("ffd23a"), 80, 1.2)
	game.sfx("bonk")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BONK!", "The puck knocked him over! Stomp HOCKEY KRAG now!", 2.0)
	return true


func _hockey_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_pucks(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back on his feet
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## PINBALL KRAG is all rubber and springs: TOO BOUNCY to hurt. His table has 4 BUMPERS
## (bumper.gd). He CHARGES at you: get a bumper between you and him. If he runs into one while
## he's charging (or spinning) he's bounced right back: BOING! Dizzy for BUMP_STUN s (hits count
## double), then he's up again.
const BUMP_STUN := 4.5
var boings := 0                # (for the test)

func _make_bumpers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "bumper": game.bumpers_now().add(p)})


## He ran into this bumper.
func bumper_hit(game, c: Dictionary) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	boings += 1
	solid_t = BUMP_STUN + Workshop.dizzy_more(game)
	var away: Vector3 = position - (c.pos as Vector3)
	away.y = 0
	away = away.normalized() if away.length() > 0.05 else -heading
	position += away * 1.2
	var ar: Rect2 = level.arena
	position.x = clampf(position.x, ar.position.x + 1.6, ar.end.x - 0.6)
	position.z = clampf(position.z, ar.position.y + 1.6, ar.end.y - 0.6)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.bumpers_now().flash(c)
	game.fx.shake = 0.8
	game.fx.burst(position + Vector3(0, height * 0.6, 0), Color("ff5aa8"), 26, 7, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BOING!", Color("ffd23a"), 80, 1.2)
	game.sfx("jump2")
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BOING!", "He bounced off the bumper! Stomp PINBALL KRAG now!", 2.0)


func _pinball_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bumpers(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back on his feet
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)
	elif dying < 0 and state in ["charge", "spin"]:
		for l in lamps:
			var c: Dictionary = l.bumper
			if Vector2(position.x - c.pos.x, position.z - c.pos.z).length() < Bumpers.R + hw + 0.2:
				bumper_hit(game, c)
				break


## KNIGHT KRAG wears a suit of armour: TOO SHINY to hurt. His yard has 4 CATAPULTS (catapult.gd),
## all aimed at the big red X in the middle. Fire one while he's on the X and the rock CLONKS
## him: his helmet spins for ROCK_STUN s (hits count double), then he's up again.
const ROCK_STUN := 4.5
var clonks := 0                # (for the test)

func _make_catapults(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	var mark := Node3D.new()   # the red X in the middle
	level.add_child(mark)
	mark.position = mid
	for a in [PI / 4, -PI / 4]:
		Toys.part(mark, Toys.box(Vector3(3.4, 0.06, 0.6)), Vector3(0, 0.03, 0), Color("e8413b"), Vector3.ONE, Vector3(0, a, 0), false)
	Toys.part(mark, Toys.cyl(2.2, 2.2, 0.03, 20), Vector3(0, 0.012, 0), Color("f4f0e0"), Vector3.ONE, Vector3.ZERO, false)
	Toys.bake(mark)
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "catapult": game.catapults_now().add(p, mid)})


## A catapult's rock landed on him.
func rock_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	clonks += 1
	solid_t = ROCK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.8
	game.fx.burst(position + Vector3(0, height, 0), Color("c4cede"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "CLONK!", Color("ffd23a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("CLONK!", "Right on his helmet! Stomp KNIGHT KRAG now!", 2.0)


func _knight_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_catapults(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back on his feet
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)
	elif dying < 0 and state != "sleep" and fmod(t, 0.7) < dt:   # his armour glints
		game.fx.burst(position + Vector3(randf_range(-0.6, 0.6), height * randf_range(0.4, 1.0), randf_range(-0.6, 0.6)), Color("fdfdff"), 1, 0.4, 0, 0.3)


## STEAM KRAG is made of iron: TOO HEAVY to hurt. His yard has 4 TRAIN LEVERS (train.gd), each
## with a track running across the middle. Pull one while he's on its track and the toy train
## runs him over: he's BONKED for TRAIN_STUN s (hits count double), then he's up again.
const TRAIN_STUN := 4.5
var bonks := 0                 # (for the test)

func _make_trains(game) -> void:
	var ar: Rect2 = level.arena
	var mid := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var d := mid - p
		d.y = 0
		var c: Dictionary = game.trains_now().add(p, d.normalized(), d.length() * 2.0 - 1.0)
		lamps.append({"pos": p, "on": 0.0, "train": c})


## The toy train ran into him.
func train_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	bonks += 1
	solid_t = TRAIN_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.shake = 0.8
	game.fx.burst(position + Vector3(0, 0.6, 0), Color("fdfdff"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "CHOO CHOO! BONK!", Color("ffd23a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BONK!", "The train got STEAM KRAG! Stomp him now!", 2.0)


func _steam_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_trains(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # back on his feet
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)
	elif dying < 0 and state != "sleep" and fmod(t, 0.5) < dt:   # puffs of steam from his chimney
		game.fx.burst(position + Vector3(0, height + 0.6, 0), Color("e8eef4"), 3, 1.5, -4, 0.9)


## BLAZE KRAG is on fire: TOO HOT to hit. His pool has 4 GEYSERS (geyser.gd) that erupt by
## themselves every few seconds. If he's standing on one when it goes up, he's SOAKED: his
## fire is out for SOAK_STUN s (hits count double), then he catches fire again.
const SOAK_STUN := 4.5
var soaks := 0                 # (for the test)

func _make_geysers(game) -> void:
	var i := 0
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "geyser": game.geysers_now().add(p, i * 1.6)})
		i += 1


## A geyser went up right under him.
func geyser_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	soaks += 1
	solid_t = SOAK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 0.6, 0), Color("7fd4ff"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "SOAKED!", Color("7fd4ff"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("SOAKED!", "BLAZE KRAG's fire is out! Stomp him now!", 2.0)


func _blaze_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_geysers(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # whoosh: on fire again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)
			game.fx.burst(position + Vector3(0, 1.0, 0), Color("ff8a2a"), 16, 5, 3)
	elif dying < 0 and state != "sleep" and fmod(t, 0.25) < dt:   # little flames flicker off him
		game.fx.burst(position + Vector3(0, height * 0.8, 0), Color("ff8a2a"), 2, 2, -3, 0.6)


## ROCKET KRAG is TOO JUMPY to hit. His stage has 4 FIRECRACKER BOXES (cracker.gd). Touch
## one to light its fuse; it never moves. If he's next to it when it goes BANG, he's dizzy
## for CRACKER_STUN s (hits count double). A new box pops up a few seconds later.
const CRACKER_STUN := 4.5
var bangs := 0                 # (for the test)

func _make_crackers(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "box": game.crackers_now().add(p)})


## A firecracker box went BANG right next to him.
func cracker_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	bangs += 1
	solid_t = CRACKER_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 0.6, 0), Color("ffd23a"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "BANG!", Color("ffd23a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("BANG!", "ROCKET KRAG is dizzy! Stomp him now!", 2.0)


func _rocket_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_crackers(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he shakes his head and is off again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## CLOCK KRAG is always one tick ahead: he DODGES every hit. His tower has 4 STOP CLOCKS
## (stopclock.gd). Touch one: TIME STOPS, he's FROZEN for CLOCK_STUN s (hits count double).
## That clock has to wind itself up again before it works once more.
const CLOCK_STUN := 5.0
var freezes := 0               # (for the test)

func _make_clocks(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "clock": game.clocks_now().add(p)})


## Somebody touched a STOP CLOCK.
func clock_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	freezes += 1
	solid_t = CLOCK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 0.6, 0), Color("9fe8ff"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "FROZEN!", Color("9fe8ff"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("TIME STOP!", "CLOCK KRAG is frozen in time! Stomp him now!", 2.0)


func _clock_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_clocks(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # time starts again
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BUZZ KRAG zips about TOO FAST to hurt. His hive has 4 HONEY PUDDLES (honey.gd). Lead
## him into one and he's STUCK for HONEY_STUN s (hits count double). The puddle is used up
## and oozes back a few seconds later.
const HONEY_STUN := 4.5
var stucks := 0                # (for the test)

func _make_honey(game) -> void:
	for p: Vector3 in lamp_spots():
		lamps.append({"pos": p, "on": 0.0, "honey": game.honey_now().add(p)})


## He walked into a honey puddle.
func honey_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	stucks += 1
	solid_t = HONEY_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 0.6, 0), Color("ffc21e"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "STUCK!", Color("ffe14a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("STUCK!", "BUZZ KRAG is stuck in the honey! Stomp him now!", 2.0)


func _buzz_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_honey(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he pulls his feet out
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## ROBO KRAG is made of STEEL: nothing dents him. His workshop has 4 GIANT MAGNETS, each
## with a BUTTON (magnet.gd). Get him near a magnet and touch its button: it drags him in
## and he's STUCK for MAGNET_STUN s (hits count double).
const MAGNET_STUN := 4.5
var sticks := 0                # (for the test)

func _make_magnets(game) -> void:
	var ar: Rect2 = level.arena
	var c := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var to := Vector3(c.x - p.x, 0, 0)   # the button is beside it, towards the middle
		lamps.append({"pos": p, "on": 0.0, "mag": game.magnets_now().add(p, p + to.normalized() * Magnets.BOSS_GAP)})


## A magnet pulled him all the way in.
func magnet_hit(game) -> void:
	if dying >= 0 or state == "sleep" or solid_t > 0:
		return
	safe_t = 0
	sticks += 1
	solid_t = MAGNET_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 1.3, 0), Color("7fd4ff"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "CLANG!", Color("ffe14a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("CLANG!", "ROBO KRAG is stuck! Stomp him now!", 2.0)


func _robo_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_magnets(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he pulls himself off
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## BANDIT KRAG is TOO QUICK to hurt: he ducks every hit. His hideout has 4 TNT barrels, each
## with a PLUNGER (tnt.gd). Get him near a barrel and touch its plunger: KABOOM! He's hurt
## and dizzy for TNT_STUN s (hits count double). The barrel comes back a few seconds later.
const TNT_STUN := 4.5
var blasts := 0                # (for the test)

func _make_tnt(game) -> void:
	var ar: Rect2 = level.arena
	var c := Vector3(ar.get_center().x, level.arena_y, ar.get_center().y)
	for p: Vector3 in lamp_spots():
		var to := Vector3(c.x - p.x, 0, 0)   # the plunger is beside it, towards the middle
		lamps.append({"pos": p, "on": 0.0, "tnt": game.tnt_now().add(p, p + to.normalized() * TntBarrels.BOSS_GAP)})


## A TNT barrel blew up next to him.
func tnt_hit(game) -> void:
	if dying >= 0 or state == "sleep":
		return
	safe_t = 0
	if solid_t > 0:   # already dizzy: it just hurts
		hurt(CANNON_HIT, game)
		return
	blasts += 1
	solid_t = TNT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 1.3, 0), Color("ffb02e"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "KABOOM!", Color("ffe14a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("KABOOM!", "BANDIT KRAG is dizzy! Stomp him now!", 2.0)


func _bandit_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_tnt(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he shakes it off
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## CHAMP KRAG is the champion: TOO TOUGH to hurt. His castle has 3 BOMB BALLS (kickbomb.gd).
## Run into one to KICK it at him: GOAL! He's hurt and dizzy for KICK_STUN s (hits count
## double). A new ball pops up on each spot a few seconds later.
const KICK_STUN := 4.5
var goals := 0                 # (for the test)

func _make_bomb_balls(game) -> void:
	var spots := lamp_spots()
	var ar: Rect2 = level.arena
	spots[3] = Vector3(ar.get_center().x, level.arena_y, ar.get_center().y + ar.size.y * 0.3)   # one near the gate
	for i in [0, 1, 3]:
		var p: Vector3 = spots[i]
		var n := Node3D.new()
		level.add_child(n)
		n.position = p
		Toys.part(n, Toys.cyl(0.8, 0.8, 0.05, 16), Vector3(0, 0.03, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		lamps.append({"pos": p, "node": n, "on": 0.0, "ball": game.kick_bombs_now().add(p)})


## A kicked BOMB BALL blew up next to him.
func bomb_ball_hit(game) -> void:
	if dying >= 0 or state == "sleep":
		return
	safe_t = 0
	if solid_t > 0:   # already dizzy: it just hurts
		hurt(CANNON_HIT, game)
		return
	goals += 1
	solid_t = KICK_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	game.fx.burst(position + Vector3(0, 1.3, 0), Color("fff2a0"), 26, 6, 5)
	game.fx.text(position + Vector3(0, height + 1.0, 0), "GOAL!", Color("ffe14a"), 80, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("GOAL!", "CHAMP KRAG is dizzy! Stomp him now!", 2.0)


func _champ_look(dt: float, game, _lead: Actor) -> void:
	if lamps.is_empty():
		_make_bomb_balls(game)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he shakes it off
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## STILT KRAG walks on tall wooden stilts: he's TOO TALL to hurt. His castle has 4
## TRAMPOLINES. Bounce on one and come down on his head: TIMBER! He falls off and is dizzy
## for STILT_STUN s (hits count double), then he climbs back up.
const STILT_H := 2.6
const STILT_STUN := 5.0
const STILT_R := 2.3
var stilts: Node3D
var timbers := 0               # (for the test)

func _make_tramps() -> void:
	for p: Vector3 in lamp_spots():
		var n := Node3D.new()
		level.add_child(n)
		n.position = p
		Toys.part(n, Toys.cyl(Level.TRAMP_R, Level.TRAMP_R, 0.14, 20), Vector3(0, 0.07, 0), Color("2f6fe0"), Vector3.ONE, Vector3.ZERO, false)
		Toys.part(n, Toys.cyl(Level.TRAMP_R * 0.72, Level.TRAMP_R * 0.72, 0.16, 20), Vector3(0, 0.08, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		Toys.part(n, Toys.cyl(Level.TRAMP_R * 0.3, Level.TRAMP_R * 0.3, 0.18, 14), Vector3(0, 0.09, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		Toys.bake(n)
		var tip := Label3D.new()
		tip.text = "TRAMPOLINE"
		tip.font_size = 44
		tip.outline_size = 14
		tip.pixel_size = 0.008
		tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tip.modulate = Color("9fd0ff")
		tip.outline_modulate = Color(0.1, 0.08, 0.2)
		tip.position.y = 1.5
		n.add_child(tip)
		lamps.append({"pos": p, "node": n, "on": 0.0})
		level.trampolines.append(p)
	stilts = Node3D.new()
	add_child(stilts)
	for sd in [-1.0, 1.0]:
		Toys.part(stilts, Toys.cyl(0.11, 0.13, STILT_H + 0.3, 8), Vector3(sd * 0.45, STILT_H * 0.5, 0), Color("a86a3a"))
		Toys.part(stilts, Toys.box(Vector3(0.4, 0.12, 0.5)), Vector3(sd * 0.45, STILT_H, 0), Color("7a4a2a"))
	Toys.bake(stilts)


## TIMBER! Knocked off his stilts.
func timber(game) -> void:
	if solid_t > 0 or dying >= 0:
		return
	timbers += 1
	solid_t = STILT_STUN + Workshop.dizzy_more(game)
	state = "lit"
	state_t = 0
	harmless = true
	alert.visible = false
	vel = Vector3.ZERO
	safe_t = 0
	game.fx.burst(position + Vector3(0, 1.3, 0), Color("fff2a0"), 26, 6, 5)
	game.fx.burst(position + Vector3(0, 0.4, 0), Color("a86a3a"), 16, 7, 9)
	game.fx.shake = 0.5
	game.fx.text(position + Vector3(0, height + 1.4, 0), "TIMBER!", Color("ffe14a"), 72, 1.2)
	hurt(CANNON_HIT, game)
	if dying < 0:
		game.hud.say("TIMBER!", "STILT KRAG fell off! Stomp him now!", 2.0)


func _stilt_look(dt: float, game, lead: Actor) -> void:
	if lamps.is_empty():
		_make_tramps()
	var up := solid_t <= 0 and dying < 0 and state != "heap"
	lift = move_toward(lift, STILT_H if up else 0.0, dt * (5.0 if up else 16.0))
	stilts.visible = lift > 0.3
	stilts.scale.y = maxf(lift / STILT_H, 0.05)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he climbs back up
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)
		return
	if state == "sleep" or dying >= 0:
		return
	# bounced off a trampoline and coming down on his head?
	var flat := Vector2(lead.position.x - position.x, lead.position.z - position.z).length()
	if game.tramp_air and lead.vel.y < 0 and flat < STILT_R and lead.position.y > position.y + STILT_H \
			and lead.position.y < position.y + height + STILT_H + 0.6:
		lead.vel.y = 11.0   # ... and you bounce off him
		timber(game)


## DISCO KRAG is TOO GROOVY to hurt. His castle has 4 DANCE PADS (red, yellow, green, blue).
## Every DISCO_WAIT s he calls a colour: run to that pad before the count of DISCO_COUNT
## reaches 0. On the pad in time = DANCE POWER: he's dizzy for DISCO_STUN s (hits count
## double). Miss the beat and nothing happens: wait for the next call.
const DISCO_WAIT := 3.5
const DISCO_COUNT := 5.0
const DISCO_STUN := 4.5
const DISCO_R := 2.2
const DISCO_ORDER := [1, 3, 0, 2]
const DISCO_PADS := [["RED", "ff5a4a"], ["YELLOW", "ffd23a"], ["GREEN", "5fd06a"], ["BLUE", "4f9fff"]]
var call_i := -1               # the pad he called (-1: none right now)
var call_t := 0.0              # ... and how long you have left
var call_wait := DISCO_WAIT
var call_n := 0
var beats_hit := 0             # (for the test)
var beats_missed := 0

func _make_pads() -> void:
	var spots := lamp_spots()
	for i in spots.size():
		var p: Vector3 = spots[i]
		var n := Node3D.new()
		level.add_child(n)
		n.position = p
		var col := Color(DISCO_PADS[i][1])
		var pad := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = DISCO_R
		cm.bottom_radius = DISCO_R
		cm.height = 0.08
		cm.radial_segments = 24
		cm.rings = 1
		pad.mesh = cm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col.darkened(0.35)
		pad.material_override = m
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pad.position.y = 0.05
		n.add_child(pad)
		var tip := Label3D.new()
		tip.text = DISCO_PADS[i][0]
		tip.font_size = 48
		tip.outline_size = 14
		tip.pixel_size = 0.008
		tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tip.modulate = col
		tip.outline_modulate = Color(0.1, 0.08, 0.2)
		tip.position.y = 1.6
		n.add_child(tip)
		lamps.append({"pos": p, "node": n, "mat": m, "col": col, "tip": tip, "name": DISCO_PADS[i][0], "on": 0.0})


func _pad_look(i: int, lit: bool) -> void:
	var l: Dictionary = lamps[i]
	l.mat.albedo_color = l.col.lightened(0.25) if lit else l.col.darkened(0.35)
	if not lit:
		l.tip.text = l.name
		l.node.scale = Vector3.ONE


func _disco_look(dt: float, game, lead: Actor) -> void:
	if lamps.is_empty():
		_make_pads()
	var fighting := state != "sleep" and dying < 0
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he shakes it off
			harmless = false
			call_wait = DISCO_WAIT
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)
	elif not fighting or state == "heap":
		if call_i >= 0:
			_pad_look(call_i, false)
		call_i = -1
		call_wait = DISCO_WAIT
	elif call_i < 0:
		call_wait -= dt
		if call_wait <= 0:
			call_i = DISCO_ORDER[call_n % DISCO_ORDER.size()]
			call_n += 1
			call_t = DISCO_COUNT
			_pad_look(call_i, true)
			game.sfx("item", -2)
			game.hud.say("%s!" % lamps[call_i].name, "Run to the %s dance pad!" % lamps[call_i].name, 1.8)
	else:
		call_t -= dt
		var l: Dictionary = lamps[call_i]
		l.tip.text = "STAND HERE!\n%d" % ceili(maxf(call_t, 0.0))
		l.node.scale = Vector3.ONE * (1.0 + absf(sin(call_t * 6.0)) * 0.06)
		if call_t <= 0:
			var on_pad := Vector2(lead.position.x - l.pos.x, lead.position.z - l.pos.z).length() < DISCO_R and absf(lead.position.y - l.pos.y) < 3.0
			_pad_look(call_i, false)
			call_i = -1
			call_wait = DISCO_WAIT
			if on_pad:
				beats_hit += 1
				game.fx.burst(l.pos + Vector3(0, 0.6, 0), l.col, 30, 7, 5)
				game.fx.burst(position + Vector3(0, 1.3, 0), Color("fff2a0"), 26, 6, 5)
				game.fx.shake = 0.4
				solid_t = DISCO_STUN + Workshop.dizzy_more(game)
				state = "lit"
				state_t = 0
				harmless = true
				alert.visible = false
				vel = Vector3.ZERO
				safe_t = 0
				hurt(CANNON_HIT, game)
				if dying < 0:
					game.hud.say("DANCE POWER!", "DISCO KRAG is dizzy! Stomp him now!", 2.0)
			else:
				beats_missed += 1
				game.sfx("bonk", -6)
				game.hud.say("MISSED THE BEAT!", "Be on the glowing pad when the count hits 0!", 1.6)


func _make_eggs() -> void:
	for p: Vector3 in lamp_spots():
		var n := Node3D.new()
		level.add_child(n)
		n.position = p
		Toys.part(n, Toys.cyl(0.75, 0.9, 0.22, 12), Vector3(0, 0.11, 0), Color("8a5a35"))
		var egg := Toys.piv(n, Vector3(0, 0.75, 0))
		Toys.part(egg, Toys.sph(0.5), Vector3.ZERO, Color("fff6e0"), Vector3(1, 1.3, 1))
		for k in 5:
			var a := k * TAU / 5.0
			Toys.part(egg, Toys.sph(0.12), Vector3(cos(a) * 0.4, sin(a * 2.0) * 0.3, sin(a) * 0.4), Color("5fbf4a"), Vector3(1, 1, 0.6), Vector3(0, -a + PI / 2, 0), false)
		var tip := Label3D.new()
		tip.text = "DINO EGG\ntouch me!"
		tip.font_size = 44
		tip.outline_size = 14
		tip.pixel_size = 0.008
		tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tip.modulate = Color("c8ff9a")
		tip.outline_modulate = Color(0.1, 0.08, 0.2)
		tip.position.y = 2.3
		n.add_child(tip)
		lamps.append({"pos": p, "node": n, "barrel": null, "egg": egg, "tip": tip, "on": 0.0})
	ball = Toys.baby_dino()
	level.add_child(ball)
	ball.visible = false


func _make_cannons() -> void:
	for p: Vector3 in lamp_spots():
		var n := Node3D.new()
		level.add_child(n)
		n.position = p
		for s in [-1, 1]:   # wheels
			Toys.part(n, Toys.cyl(0.34, 0.34, 0.14, 12), Vector3(s * 0.42, 0.34, 0), Color("6a4a2a"), Vector3.ONE, Vector3(0, 0, PI / 2))
		var barrel := Toys.piv(n, Vector3(0, 0.62, 0))
		Toys.part(barrel, Toys.cyl(0.26, 0.36, 1.3, 14), Vector3(0, 0.12, -0.35), Color("2f5fae"), Vector3.ONE, Vector3(-PI / 2 + 0.35, 0, 0))
		Toys.part(barrel, Toys.sph(0.38), Vector3(0, 0, 0.3), Color("2f5fae"))
		var tip := Label3D.new()
		tip.text = "CANNON\ntouch me!"
		tip.font_size = 44
		tip.outline_size = 14
		tip.pixel_size = 0.008
		tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tip.modulate = Color("9fd0ff")
		tip.outline_modulate = Color(0.1, 0.08, 0.2)
		tip.position.y = 2.3
		n.add_child(tip)
		lamps.append({"pos": p, "node": n, "barrel": barrel, "tip": tip, "on": 0.0})
	ball = Node3D.new()
	level.add_child(ball)
	Toys.part(ball, Toys.sph(0.34), Vector3.ZERO, Color("23252e"))
	ball.visible = false


func _fire_cannon(l: Dictionary, game) -> void:
	l.on = CANNON_LOAD
	l.tip.text = "LOADING..." if kind == "captainkrag" else "A NEW EGG\nis coming..."
	l.tip.modulate = Color(1, 1, 1, 0.6)
	ball_t = 0.0
	ball_from = l.pos + Vector3(0, 1.0, 0)
	ball.position = ball_from
	ball.visible = true
	if kind == "rexkrag":   # the egg cracks open and the baby runs out
		l.egg.visible = false
		ball_from = l.pos + Vector3(0, 0.1, 0)
		ball.position = ball_from
		game.sfx("break", -2)
		game.fx.burst(l.pos + Vector3(0, 0.8, 0), Color("fff6e0"), 18, 4, 4)
		game.fx.text(l.pos + Vector3(0, 2.6, 0), "CRACK!", Color("c8ff9a"), 64, 0.8)
		return
	game.sfx("thunder", -4)
	game.fx.shake = 0.3
	game.fx.burst(ball_from, Color("e8e8f0"), 14, 4, 3)
	game.fx.text(l.pos + Vector3(0, 2.6, 0), "BOOM!", Color("ffd23a"), 64, 0.8)


func _captain_look(dt: float, game, lead: Actor) -> void:
	var rex := kind == "rexkrag"
	if lamps.is_empty():
		if rex:
			_make_eggs()
		else:
			_make_cannons()
	var fighting := state != "sleep" and dying < 0
	for l in lamps:
		var to := Vector3(position.x - l.pos.x, 0, position.z - l.pos.z)
		if to.length() > 0.5 and l.barrel:   # every cannon keeps pointing at him
			l.barrel.rotation.y = atan2(-to.x, -to.z)
		if l.on > 0:
			l.on -= dt
			if l.on <= 0:
				l.on = 0.0
				l.tip.text = "DINO EGG\ntouch me!" if rex else "CANNON\ntouch me!"
				l.tip.modulate = Color("c8ff9a") if rex else Color("9fd0ff")
				if rex:
					l.egg.visible = true
		elif fighting and ball_t < 0 and Vector2(lead.position.x - l.pos.x, lead.position.z - l.pos.z).length() < LAMP_TOUCH and absf(lead.position.y - l.pos.y) < 3.0:
			_fire_cannon(l, game)
	if ball_t >= 0:
		ball_t += dt
		var k := minf(ball_t / (EGG_RUN if rex else CANNON_FLY), 1.0)
		ball.position = ball_from.lerp(position + Vector3(0, 1.2, 0), k) + Vector3(0, sin(k * PI) * 1.6, 0)
		if rex:   # the baby dino runs along the ground in little hops, to his tail
			var tail := position - facing * 1.0
			ball.position = ball_from.lerp(Vector3(tail.x, position.y, tail.z), k) + Vector3(0, absf(sin(k * PI * 4.0)) * 0.35, 0)
			var dir := tail - ball_from
			ball.rotation.y = atan2(dir.x, dir.z)
		if k >= 1.0:
			ball_t = -1.0
			ball.visible = false
			if dying < 0 and state != "heap":
				game.fx.burst(position + Vector3(0, 1.3, 0), Color("ffb02e"), 26, 6, 5)
				game.fx.shake = 0.5
				solid_t = CANNON_STUN + Workshop.dizzy_more(game)
				state = "lit"
				state_t = 0
				harmless = true
				alert.visible = false
				vel = Vector3.ZERO
				safe_t = 0
				hurt(CANNON_HIT, game)
				if dying < 0 and rex:
					game.hud.say("CHOMP!", "The baby dino bit his tail! REX KRAG is dizzy! Stomp him now!", 2.0)
				elif dying < 0:
					game.hud.say("DIRECT HIT!", "CAPTAIN KRAG is dizzy! Stomp him now!", 2.0)
	if solid_t > 0:
		solid_t -= dt
		if solid_t <= 0 and dying < 0:   # he shakes it off
			harmless = false
			if state == "lit":
				state = "walk"
				state_t = 0
			game.sfx("alert", -4)


## TITAN KRAG is TOO BIG to hurt. After two attacks he runs out of puff and SHRINKS: for
## TITAN_TINY s a little Titan Krag runs away from you. Stomp him then (every hit counts 3x)!
const TITAN_BIG := 1.4
const TITAN_SMALL := 0.4
const TITAN_TINY := 6.0
const TITAN_RUN := 4.6

func _titan_look(dt: float) -> void:
	if base_box == Vector2.ZERO:
		base_box = Vector2(hw, height)
		titan_k = TITAN_BIG
	titan_k = move_toward(titan_k, TITAN_SMALL if state in ["shrink", "tiny"] else TITAN_BIG, dt * 1.8)
	scale = Vector3.ONE * titan_k
	hw = base_box.x * titan_k
	height = base_box.y * titan_k


func titan_small() -> bool:
	return kind == "titankrag" and state in ["shrink", "tiny"]


## SNOOZY: a big spotted flower, fast asleep (Zzz). Walk up slowly and any stomp or hit beats
## it in one go. RUN near it and it wakes up ("!") and snaps at you again and again: now it's
## spiky (no stomping) and takes 4 hits. Leave it alone for a while and it nods off again.
const SNOOZY_HEAR := 3.4      # running this close wakes it
const SNOOZY_QUIET := 3.3     # ... running = faster than this (a slow walk is fine)
const SNOOZY_BITE := 1.9
const SNOOZY_AWAKE := 5.0

func _snoozy(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	vel.y -= GRAVITY * dt
	vel.x = 0; vel.z = 0
	move(dt)
	match state:
		"wake":
			play("wake")
			if dist > 0.1:
				facing = flat.normalized()
			if state_t > 0.5:
				state = "bite"; state_t = 0; cool = 0.0
		"bite":
			play("bite")
			if dist > 0.1:
				facing = flat.normalized()
			cool -= dt
			if cool <= 0 and dist < SNOOZY_BITE and absf(lead.position.y - position.y) < 1.6:
				cool = 0.9
				game.sfx("bonk", -3)
				game.hurt_hero(position)
			if dist < 6.0:
				awake_t = 0.0
			awake_t += dt
			if awake_t > SNOOZY_AWAKE:   # nobody about: back to sleep
				state = "sleep"; state_t = 0
				stompable = true; harmless = true
				alert.visible = false
		_:
			state = "sleep"
			play("sleep")
			if fmod(state_t, 1.6) < dt and dist < 14:
				game.fx.text(position + Vector3(0.3, 1.9, 0), "Z", Color(1, 1, 1, 0.9), 40, 1.0)
			var run := Vector2(lead.vel.x, lead.vel.z).length()
			if dist < SNOOZY_HEAR and run > SNOOZY_QUIET and absf(lead.position.y - position.y) < 2.5:
				state = "wake"; state_t = 0; awake_t = 0.0
				stompable = false; harmless = false
				_say_alert(game)


## PEEPER: a big eye on a stalk. It never moves, it just turns to keep looking at you, and
## nothing hurts it (BLINK!). Run PEEP_TURNS times round it, close by, and it gets so dizzy
## that it POPS into PEEP_COINS coins. Don't touch it.
const PEEP_NEAR := 5.5
const PEEP_TURNS := 1.25
const PEEP_DIZZY := 1.0
const PEEP_COINS := 8
var turned := 0.0              # how far you've run round it (radians, signed)
var last_a := 0.0
var watching := false
var spun := false              # dizzy enough to pop

func _peeper(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	vel.y -= GRAVITY * dt
	vel.x = 0; vel.z = 0
	move(dt)
	if state == "dizzy":
		play("dizzy")
		if state_t > PEEP_DIZZY and not spun:
			spun = true
			game.coins += PEEP_COINS
			game.fx.text(position + Vector3(0, height + 0.8, 0), "POP! +%d" % PEEP_COINS, Color("ffe14a"), 64, 1.2)
			game.fx.burst(position + Vector3(0, 0.8, 0), Color("ffd23a"), 20, 6, 9)
			game.sfx("coin")
			safe_t = 0
			hurt(99, game)
		return
	play("walk")
	if dist > 0.1:
		facing = flat.normalized()   # it never takes its eye off you
	var a := atan2(flat.x, flat.z)
	if dist < PEEP_NEAR and dist > 0.5 and absf(lead.position.y - position.y) < 3.0:
		if watching:
			var before := absf(turned)
			turned += angle_difference(last_a, a)
			if before < PI and absf(turned) >= PI:   # half way round
				game.fx.text(position + Vector3(0, height + 0.5, 0), "Whoa...", Color("d8c8ff"), 44, 0.8)
		watching = true
		last_a = a
		if absf(turned) >= TAU * PEEP_TURNS:
			state = "dizzy"; state_t = 0
			harmless = true
			alert.visible = false
			game.sfx("swap", -4)
			game.fx.text(position + Vector3(0, height + 0.5, 0), "SO DIZZY!", Color("fff2a0"), 56, 0.9)
	else:
		watching = false
		turned = move_toward(turned, 0.0, dt * 1.5)   # it gets its balance back


## THUMPER: a stone block with a grumpy face, hanging THUMP_HIGH up. Walk under it and it
## shakes, then SLAMS down (you're squashed if you're still there), sits a moment and floats
## back up. Nothing hurts it: just run under when it's going up.
const THUMP_HIGH := 4.2
const THUMP_NEAR := 1.5

func _thumper(dt: float, game, lead: Actor, flat: Vector3) -> void:
	var dist := Vector2(flat.x, flat.z).length()
	var top := home.y + THUMP_HIGH
	match state:
		"shake":
			play("shake")
			position.x = home.x + sin(state_t * 60.0) * 0.06
			if state_t > 0.5:
				position.x = home.x
				state = "slam"; state_t = 0; vel.y = -4.0
		"slam":
			play("slam")
			vel.y -= GRAVITY * 1.6 * dt
			position.y += vel.y * dt
			var g := level.ground_below(position.x, position.z, position.y + 0.5)
			if position.y <= maxf(g, home.y):
				position.y = maxf(g, home.y)
				vel.y = 0
				state = "down"; state_t = 0
				game.fx.shake = maxf(game.fx.shake, 0.45)
				game.sfx("stomp", -2)
				for i in 8:
					var a := TAU * i / 8.0
					game.fx.burst(position + Vector3(cos(a) * 1.0, 0.15, sin(a) * 1.0), Color(0.85, 0.82, 0.76), 2, 2.0, 2, 0.5)
				if dist < hw + 0.45 and lead.position.y < position.y + 1.0 and lead.position.y > position.y - 1.0:
					game.hurt_hero(position)
		"down":
			play("down")
			if state_t > 1.3:
				state = "rise"; state_t = 0
		"rise":
			play("rise")
			position.y = minf(top, position.y + 2.4 * dt)
			if position.y >= top - 0.01:
				state = "idle"; state_t = 0
		_:
			state = "idle"
			play("walk")
			position.y = top + sin(state_t * 2.0) * 0.08
			if dist > 0.3 and dist < 14:
				facing = Vector3(flat.x, 0, flat.z).normalized()
			if dist < THUMP_NEAR and lead.position.y < position.y and lead.position.y > home.y - 1.5 and state_t > 0.4:
				state = "shake"; state_t = 0
				_say_alert(game)


func _say_alert(game) -> void:
	alert.visible = true
	game.sfx("alert")


## BUZZER: buzzes round in wavy circles, then "!" and dives at you.
func _buzzer(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	match state:
		"idle":
			play("walk")
			var a := t * 1.2
			var want := home + Vector3(cos(a) * 3.0, 1.8 + sin(t * 3.0) * 0.4, sin(a) * 3.0)
			position = position.lerp(want, 1 - exp(-dt * 3.0))
			facing = Vector3(-sin(a), 0, cos(a))
			if dist < 7 and state_t > 2.0:
				state = "ready"; state_t = 0
				_say_alert(game)
		"ready":
			facing = flat.normalized()
			if state_t > 0.5:
				alert.visible = false
				target = lead.position + Vector3(0, 0.4, 0)
				state = "dive"; state_t = 0
		"dive":
			play("dive")
			position = position.move_toward(target, dt * 8.0)
			if position.distance_to(target) < 0.2 or state_t > 1.2:
				state = "back"; state_t = 0
		"back":
			play("walk")
			position = position.move_toward(home + Vector3(0, 1.8, 0), dt * 3.5)
			if state_t > 1.5:
				state = "idle"; state_t = 0


## HOPPER: sits, then takes a big frog hop toward you.
func _hopper(dt: float, game, flat: Vector3, dist: float) -> void:
	vel.y -= GRAVITY * dt
	if on_floor:
		vel.x = move_toward(vel.x, 0, 20 * dt)
		vel.z = move_toward(vel.z, 0, 20 * dt)
		play("walk")
		if state_t > 1.3:
			state_t = 0
			if dist < 12 and dist > 0.5:
				heading = flat.normalized()
			else:
				var back := Vector3(home.x - position.x, 0, home.z - position.z)
				heading = back.normalized() if back.length() > 5 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
			vel = heading * 4.5 + Vector3(0, 10.5, 0)
			on_floor = false
			game.sfx("jump", -14)
	else:
		play("jump")
	facing = heading
	move(dt)


## BOOHOO: a shy ghost. When the camera looks at it, it hides its face and stops.
## When you look away, it floats after you (straight through walls).
func _boohoo(dt: float, game, lead: Actor, dist: float) -> void:
	var cam: Camera3D = game.cam
	var to_me := position + Vector3(0, 0.6, 0) - cam.global_position
	var seen := (-cam.global_transform.basis.z).dot(to_me.normalized()) > 0.7 and to_me.length() < 22
	if seen:
		state = "shy"
		play("shy")
		position.y = lerpf(position.y, home.y + 0.3 + sin(t * 2) * 0.2, 1 - exp(-dt * 2))
		return
	state = "idle"
	play("walk")
	if dist < 16:
		var want := lead.position + Vector3(0, 0.3, 0)
		position = position.move_toward(want, dt * 1.8)
		var f := Vector3(want.x - position.x, 0, want.z - position.z)
		if f.length() > 0.1:
			facing = f.normalized()


func is_shy() -> bool:
	return kind == "boohoo" and state == "shy"


## BOMBER: walks about; gets close, lights up and chases you, then BOOM (breaks blocks).
func _bomber(dt: float, game, flat: Vector3, dist: float) -> void:
	match state:
		"idle":
			if blue:   # BLUE BOMBS stay put (they just turn to look at you)
				play("stand")
				if dist > 0.6:
					heading = flat.normalized()
				_walk(dt, 0.0)
			else:
				play("walk")
				_wander(dt, 1.2)
			if dist < 5.5:
				_light(game)
		"lit":
			play("lit")
			if dist > 0.6:
				heading = flat.normalized()
			_walk(dt, 0.0 if blue else 3.2)
			if state_t > 2.2:
				_explode(game)


func _light(game) -> void:
	state = "lit"
	state_t = 0
	_say_alert(game)
	game.sfx("hurt", -8)
	alert.text = "!!"


func _explode(game) -> void:
	var c := position + Vector3(0, 0.5, 0)
	game.fx.burst(c, Color("5aa8ff") if blue else Color("ffb02e"), 40 if blue else 30, 8 if blue else 7, 6)
	game.fx.burst(c, Color(0.3, 0.3, 0.32), 20, 4, 4)
	game.fx.shake = 0.6
	game.sfx("break")
	if not level.is_home:   # break the blocks around it (not the castle, not the bottom)
		for x in range(floori(c.x) - 1, floori(c.x) + 2):
			for y in range(floori(c.y) - 1, floori(c.y) + 2):
				for z in range(floori(c.z) - 1, floori(c.z) + 2):
					var cell := Vector3i(x, y, z)
					var bt := level.get_cell(x, y, z)
					if y > 0 and bt != Level.AIR and bt != Level.BEDROCK and not level.locked.has(cell) and bt != Level.MYSTERY:
						level.set_cell(x, y, z, Level.AIR)
	for h in [game.leader(), game.follower()]:
		if h.visible and (h.position + Vector3(0, 0.7, 0)).distance_to(c) < (2.7 if blue else 2.3) and h == game.leader():
			game.hurt_hero(c)
	# A BLUE BOMB that blows up next to BOOM KRAG hurts him: lead his own bombs back to him!
	if blue and game.boss and is_instance_valid(game.boss) and game.boss != self and game.boss.dying < 0 \
			and (game.boss.position + Vector3(0, 1.0, 0)).distance_to(c) < 3.0:
		game.boss.hurt(maxi(2, game.boss.max_hp / 8), game)
	hp = 0
	die(game)


## CHOMPY: a big iron ball on a chain. It bounces round its post and lunges when
## you come close, but the chain stops it. Can't be stomped: use attacks.
func _chompy(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	const REACH := 4.5
	vel.y -= GRAVITY * dt
	match state:
		"idle":
			play("walk")
			if on_floor and state_t > 0.6:
				state_t = 0
				heading = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
				vel = heading * 2.0 + Vector3(0, 4, 0)
			var pd := Vector3(lead.position.x - home.x, 0, lead.position.z - home.z).length()
			if pd < REACH + 1.5 and absf(lead.position.y - position.y) < 2 and cool <= 0:
				state = "ready"; state_t = 0
				_say_alert(game)
		"ready":
			vel.x = 0; vel.z = 0
			facing = flat.normalized()
			if state_t > 0.5:
				alert.visible = false
				heading = flat.normalized()
				state = "lunge"; state_t = 0
				game.sfx("stomp", -6)
		"lunge":
			play("bite")
			vel.x = heading.x * 11
			vel.z = heading.z * 11
			if state_t > 0.45:
				state = "idle"; state_t = 0
				cool = 1.2
	cool -= dt
	move(dt)
	var off := Vector3(position.x - home.x, 0, position.z - home.z)
	if off.length() > REACH:   # the chain is tight
		off = off.normalized() * REACH
		position.x = home.x + off.x
		position.z = home.z + off.z
	if facing.length() < 0.1 or state == "idle":
		facing = Vector3(lead.position.x - position.x, 0, lead.position.z - position.z).normalized()
	_update_chain()


func _make_chain(lv: Level, pos: Vector3) -> void:
	chain_root = Node3D.new()
	lv.add_child(chain_root)
	var post := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 20
	cm.rings = 1
	cm.top_radius = 0.12
	cm.bottom_radius = 0.14
	cm.height = 0.8
	post.mesh = cm
	post.material_override = Toys.mat(Color("8a5a35"))
	post.position = pos + Vector3(0, 0.4, 0)
	chain_root.add_child(post)
	var link := SphereMesh.new()
	link.radial_segments = 24
	link.rings = 12
	link.radius = 0.09
	link.height = 0.18
	for i in 6:
		var l := MeshInstance3D.new()
		l.mesh = link
		l.material_override = Toys.mat(Color("4a4f5c"), false)
		chain_root.add_child(l)


func _update_chain() -> void:
	if chain_root == null:
		return
	var a := home + Vector3(0, 0.75, 0)
	var b := position + Vector3(0, 0.5, 0)
	for i in 6:
		var k := (i + 1) / 7.0
		var l: Node3D = chain_root.get_child(i + 1)
		l.position = a.lerp(b, k) - Vector3(0, sin(k * PI) * 0.25, 0)


## BAT: hangs upside down until you walk under it, then swoops down at you and flies back.
func _bat(dt: float, game, lead: Actor, dist: float) -> void:
	match state:
		"hang":
			play("hang")
			position = position.lerp(home, 1 - exp(-dt * 4))
			if dist < 6 and lead.position.y < position.y and state_t > 1.5:
				state = "swoop"; state_t = 0
				target = lead.position + Vector3(0, 0.5, 0)
				game.sfx("alert", -6)
		"swoop":
			play("walk")
			position = position.move_toward(target, dt * 6.5)
			var f := Vector3(target.x - position.x, 0, target.z - position.z)
			if f.length() > 0.1:
				facing = f.normalized()
			if position.distance_to(target) < 0.3 or state_t > 1.6:
				state = "back"; state_t = 0
		"back":
			play("walk")
			position = position.move_toward(home, dt * 4.0)
			if position.distance_to(home) < 0.2:
				state = "hang"; state_t = 0


## SNOWBALL ROLLER: "!" then rolls at you, getting bigger. It crumbles when it hits something.
func _roller(dt: float, game, flat: Vector3, dist: float) -> void:
	match state:
		"idle":
			play("walk")
			vel.y -= GRAVITY * dt
			vel.x = 0; vel.z = 0
			move(dt)
			if dist < 11 and state_t > 2.0:
				state = "ready"; state_t = 0
				heading = flat.normalized()
				_say_alert(game)
		"ready":
			facing = heading
			if state_t > 0.5:
				alert.visible = false
				state = "roll"; state_t = 0
		"roll":
			play("walk")
			grow = minf(1.9, grow + dt * 0.35)
			scale = Vector3.ONE * grow
			hw = 0.45 * grow
			height = 1.0 * grow
			_walk(dt, 5.5)
			if walls_hit or state_t > 4.0:
				game.fx.burst(position + Vector3(0, 0.6, 0), Color("f4f8ff"), 18, 5, 4)
				game.sfx("break", -6)
				position = home
				grow = 1.0
				scale = Vector3.ONE
				hw = 0.45
				height = 1.0
				state = "idle"; state_t = -1.0


## CACTUS-MAN: stands still and throws needles at you. Spiky: don't stomp it.
func _cactusman(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	vel.y -= GRAVITY * dt
	vel.x = 0; vel.z = 0
	move(dt)
	if dist > 0.1:
		facing = flat.normalized()
	play("throw" if state == "throw" else "walk")
	if state == "throw" and state_t > 0.4:
		state = "idle"; state_t = 0
	if state == "idle" and dist < 10 and state_t > 2.4:
		state = "throw"; state_t = 0
		var from := position + Vector3(0, 1.2, 0) + facing * 0.4
		var aim := lead.position + Vector3(0, lead.height * 0.5, 0)
		game.spawn_shot("arrow", from, (aim - from).normalized() * 8.0, self)
		game.sfx("arrow")


## SLABBY: a stone slab with a grumpy face. It stands still and turns to look at you. Come
## close in front of it and it wobbles ("tip"), then falls flat on its face ("fall": you're
## squashed if you're under it). While it lies there ("down") it can't hurt you and its
## back can be stomped (a ground pound breaks it in one go). Then it gets up again.
const SLAB_REACH := 1.5     # how far in front of it the slab lands
const SLAB_DOWN := 2.8      # how long it lies flat

func _slabby(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	vel.y -= GRAVITY * dt
	vel.x = 0; vel.z = 0
	move(dt)
	match state:
		"tip":
			play("tip")
			if state_t > 0.55:
				state = "fall"; state_t = 0
		"fall":
			play("fall")
			if state_t > 0.22:
				# flat on its face: whoever is under it gets squashed
				var rel := lead.position - position
				var fwd := rel.dot(facing)
				var side := absf(rel.dot(Vector3(-facing.z, 0, facing.x)))
				if fwd > -0.3 and fwd < SLAB_REACH + 0.5 and side < 0.75 and absf(rel.y) < 1.5:
					game.hurt_hero(position)
				position += facing * (SLAB_REACH * 0.5)   # the bit you can stand on / stomp is where it lies
				hw = 0.75; height = 0.45
				stompable = true; harmless = true
				state = "down"; state_t = 0
				game.fx.shake = maxf(game.fx.shake, 0.4)
				game.sfx("stomp", -3)
				for i in 8:
					var a := TAU * i / 8.0
					game.fx.burst(position + Vector3(cos(a) * 1.0, 0.15, sin(a) * 1.0), Color(0.85, 0.82, 0.76), 2, 2.0, 2, 0.5)
		"down":
			play("down")
			if state_t > SLAB_DOWN:
				position -= facing * (SLAB_REACH * 0.5)
				hw = 0.5; height = 1.7
				stompable = false; harmless = false
				state = "rise"; state_t = 0
		"rise":
			play("rise")
			if state_t > 0.6:
				state = "idle"; state_t = 0
		_:
			state = "idle"
			play("walk")
			if dist > 0.1 and dist < 12:
				facing = flat.normalized()
			if dist < 2.6 and state_t > 1.0 and absf(lead.position.y - position.y) < 2.0:
				state = "tip"; state_t = 0
				_say_alert(game)


## BUMPO: wanders, then "!" and charges. He doesn't hurt: he SHOVES you a long way (mind the
## lava!). Every hit on him sends HIM sliding, and a BUMPO standing on lava is done for.
const BUMPO_SPEED := 5.4
const BUMPO_SHOVE := 10.5
const BUMPO_SLIDE := 9.0
var push := Vector3.ZERO
var lamps: Array = []          # SHADOW KRAG's SPOTLIGHTS: [{pos, node, on_node, pool, tip, on}]
var solid_t := 0.0             # SHADOW KRAG: caught in the light (solid and dizzy) for this long
var shadow_drawn := -1         # (how he's drawn now: 1 see-through, 0 solid)
var size_k := 1.0              # GIANT LAND: 2 = a giant, 0.5 = a tiny one (see resize)
var titan_k := 1.0             # TITAN KRAG: how big he is right now
var awake_t := 0.0             # SNOOZY: how long nobody has been near while it's awake


func _bumpo(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	if on_floor and level.get_cell(floori(position.x), floori(position.y - 0.5), floori(position.z)) == Level.LAVA:
		game.fx.burst(position + Vector3(0, 0.5, 0), Color("ff7a2a"), 18, 5, 7)
		game.fx.text(position + Vector3(0, 1.8, 0), "SSSS!", Color("ffb02e"), 56)
		hp = 0
		die(game)
		return
	match state:
		"shoved":
			play("shoved")
			vel.x = push.x
			vel.z = push.z
			vel.y -= GRAVITY * dt
			move(dt)
			push *= exp(-2.6 * dt)
			if walls_hit:
				push = Vector3.ZERO
			if state_t > 0.7:
				state = "idle"; state_t = 0
		"ready":
			play("ready")
			vel.x = 0; vel.z = 0
			vel.y -= GRAVITY * dt
			move(dt)
			if dist > 0.1:
				facing = flat.normalized()
			if state_t > 0.5:
				alert.visible = false
				heading = flat.normalized() if dist > 0.1 else facing
				state = "charge"; state_t = 0
		"charge":
			play("charge")
			if dist > 0.5:
				heading = heading.lerp(flat.normalized(), minf(1.0, dt * 2.5)).normalized()
			_walk(dt, BUMPO_SPEED)
			if dist < hw + 0.8 and absf(lead.position.y - position.y) < 1.1 and game.shove_hero(position, BUMPO_SHOVE):
				state = "idle"; state_t = 0
			elif state_t > 1.8:
				state = "idle"; state_t = 0
		_:
			state = "idle"
			play("walk")
			_wander(dt, 1.1)
			if dist < 9 and absf(lead.position.y - position.y) < 2.5 and state_t > 1.3:
				state = "ready"; state_t = 0
				_say_alert(game)


## BIG GRUMBLER: a mini-boss guarding a ? block. "!" then it charges. Lots of health.
func _big_grumbler(dt: float, game, flat: Vector3, dist: float) -> void:
	match state:
		"idle":
			play("walk")
			_wander(dt, 1.0)
			if dist < 8 and state_t > 2.2:
				state = "ready"; state_t = 0
				heading = flat.normalized()
				_say_alert(game)
		"ready":
			facing = heading
			_walk(dt, 0.0)
			squash = Vector2(1.1, 0.92)
			if state_t > 0.6:
				alert.visible = false
				state = "charge"; state_t = 0
				game.fx.shake = 0.3
		"charge":
			play("charge")
			_walk(dt, 7.0)
			if state_t > 1.0 or walls_hit:
				state = "idle"; state_t = 0
	if state != "ready":
		squash = Vector2(1.0 + sin(t * 8) * 0.03, 1.0 - sin(t * 8) * 0.03)


# ------------------------------------------------------------------ walking bosses (Kraglings, King Krag, Dry Krag)
## Chases you, shouts "!", does one of its attacks (see bosses.gd), then is tired for a
## moment (stomp it!). Stays inside the castle walls.
func _boss_open(dt: float, game, lead: Actor) -> void:
	_wonder_look(dt, game)
	if kind == "titankrag":
		_titan_look(dt)
	if kind == "shadowkrag":
		_shadow_look(dt, game, lead)
	if kind in ["captainkrag", "rexkrag"]:
		_captain_look(dt, game, lead)
	if kind == "spookkrag":
		_spook_look(dt, game, lead)
	if kind == "discokrag":
		_disco_look(dt, game, lead)
	if kind == "stiltkrag":
		_stilt_look(dt, game, lead)
	if kind == "champkrag":
		_champ_look(dt, game, lead)
	if kind == "banditkrag":
		_bandit_look(dt, game, lead)
	if kind == "robokrag":
		_robo_look(dt, game, lead)
	if kind == "buzzkrag":
		_buzz_look(dt, game, lead)
	if kind == "clockkrag":
		_clock_look(dt, game, lead)
	if kind == "rocketkrag":
		_rocket_look(dt, game, lead)
	if kind == "blazekrag":
		_blaze_look(dt, game, lead)
	if kind == "steamkrag":
		_steam_look(dt, game, lead)
	if kind == "knightkrag":
		_knight_look(dt, game, lead)
	if kind == "pinballkrag":
		_pinball_look(dt, game, lead)
	if kind == "hockeykrag":
		_hockey_look(dt, game, lead)
	if kind == "dominokrag":
		_domino_look(dt, game, lead)
	if kind == "teeterkrag":
		_teeter_look(dt, game, lead)
	if kind == "muckykrag":
		_mucky_look(dt, game, lead)
	if kind == "gigglekrag":
		_giggle_look(dt, game, lead)
	if kind == "ninjakrag":
		_ninja_look(dt, game, lead)
	if kind == "balloonkrag":
		_balloon_look(dt, game, lead)
	if kind == "junkkrag":
		_junk_look(dt, game, lead)
	if kind == "farmkrag":
		_farm_look(dt, game, lead)
	if kind == "wizkrag":
		_wizard_look(dt, game, lead)
	if kind == "lionkrag":
		_safari_look(dt, game, lead)
	if kind == "octokrag":
		_reef_look(dt, game, lead)
	if kind == "pajamakrag":
		_dream_look(dt, game, lead)
	if kind == "partykrag":
		_party_look(dt, game, lead)
	if kind == "shroomkrag":
		_shroom_look(dt, game, lead)
	if kind == "scoopkrag":
		_scoop_look(dt, game, lead)
	if kind == "paintkrag":
		_paint_look(dt, game, lead)
	if kind == "zorpkrag":
		_zorp_look(dt, game, lead)
	if kind == "pizzakrag":
		_pizza_look(dt, game, lead)
	if kind == "pharaohkrag":
		_pharaoh_look(dt, game, lead)
	if kind == "dragonkrag":
		_dragon_look(dt, game, lead)
	if kind == "capekrag":
		_cape_look(dt, game, lead)
	if kind == "boltkrag":
		_bolt_look(dt, game, lead)
	if kind == "skaterkrag":
		_skate_look(dt, game, lead)
	if kind == "truckkrag":
		_truck_look(dt, game, lead)
	if kind == "goopkrag":
		_goop_look(dt, game, lead)
	if kind == "moviekrag":
		_movie_look(dt, game, lead)
	if kind == "smokykrag":
		_smoky_look(dt, game, lead)
	if kind == "diggerkrag":
		_digger_look(dt, game, lead)
	if kind == "squirrelkrag":
		_squirrel_look(dt, game, lead)
	if kind == "bakerkrag":
		_baker_look(dt, game, lead)
	if kind == "unicornkrag":
		_unicorn_look(dt, game, lead)
	if kind == "puppykrag":
		_puppy_look(dt, game, lead)
	if kind == "robberkrag":
		_robber_look(dt, game, lead)
	if kind == "speedkrag":
		_speedy_look(dt, game, lead)
	if kind == "bearkrag":
		_bear_look(dt, game, lead)
	if kind == "elfkrag":
		_elf_look(dt, game, lead)
	if kind == "bookkrag":
		_book_look(dt, game, lead)
	if kind == "magickrag":
		_magic_look(dt, game, lead)
	if kind == "coasterkrag":
		_coaster_look(dt, game, lead)
	if kind == "subkrag":
		_sub_look(dt, game, lead)
	if kind == "astrokrag":
		_astro_look(dt, game, lead)
	if kind == "pixelkrag":
		_pixel_look(dt, game, lead)
	if kind == "chocokrag":
		_choco_look(dt, game, lead)
	if kind == "rainbowkrag":
		_rainbow_look(dt, game, lead)
	if kind == "owlkrag":
		_owl_look(dt, game, lead)
	if kind == "kittykrag":
		_kitty_look(dt, game, lead)
	if kind == "pilotkrag":
		_pilot_look(dt, game, lead)
	if kind == "gumballkrag":
		_gum_look(dt, game, lead)
	if kind == "frogkrag":
		_frog_look(dt, game, lead)
	if kind == "wafflekrag":
		_toast_look(dt, game, lead)
	if kind == "shopkrag":
		_market_look(dt, game, lead)
	if kind == "teacherkrag":
		_school_look(dt, game, lead)
	if kind == "megabombkrag":
		_bombfactory_look(dt, game, lead)
	if kind == "chomperkrag":
		_pipeland_look(dt, game, lead)
	if kind == "sockkrag":
		_laundry_look(dt, game, lead)
	if kind == "stormkrag":
		_rainy_look(dt, game, lead)
	if kind == "golferkrag":
		_golf_look(dt, game, lead)
	if kind == "snowballkrag":
		_snowfort_look(dt, game, lead)
	if kind == "blossomkrag":
		_pollen_look(dt, game, lead)
	if kind == "tikikrag":
		_tiki_look(dt, game, lead)
	if kind == "burgerkrag":
		_diner_look(dt, game, lead)
	if kind == "noodlekrag":
		_noodle_look(dt, game, lead)
	if kind == "plungerkrag":
		_potty_look(dt, game, lead)
	if kind == "foghornkrag":
		_lighthouse_look(dt, game, lead)
	if kind == "tacokrag":
		_taco_look(dt, game, lead)
	if kind == "popcornkrag":
		_popcorn_look(dt, game, lead)
	if kind == "bouncekrag":
		_bouncy_look(dt, game, lead)
	var info: Dictionary = Bosses.INFO[kind]
	var ar: Rect2 = level.arena
	var to := Vector3(lead.position.x - position.x, 0, lead.position.z - position.z)
	var dist := to.length()
	var spd: float = float(info.get("speed", 2.4)) * (1.25 if hp <= max_hp / 2 else 1.0)
	var grav := GRAVITY
	match state:
		"sleep":
			play("walk")
			anim_t = 0
			if dist > 0.1:
				facing = to.normalized()
			if ar.grow(-1).has_point(Vector2(lead.position.x, lead.position.z)) and game.gate_open:
				state = "walk"
				state_t = 0
				game.start_boss(self)
			_boss_move(dt, Vector3.ZERO, grav)
			return
		"walk":
			play("walk")
			if dist > 0.1:
				facing = to.normalized()
			_boss_move(dt, facing * spd if dist > 1.2 else Vector3.ZERO, grav)
			if state_t > (1.8 if hp > max_hp / 2 else 1.2):
				var list: Array = info.attacks
				var atk: String = list[atk_i % list.size()]
				atk_i += 1
				state = "warn"
				state_t = 0
				set_meta("next", atk)
				alert.visible = true
				game.sfx("alert")
		"warn":
			play("angry")
			_boss_move(dt, Vector3.ZERO, grav)
			if state_t > 0.6:
				alert.visible = false
				var atk: String = get_meta("next", "wand")
				state = atk
				state_t = 0
				cool = 0
				stomps = 2 if kind == "rocko" else 1
				target = Vector3(lead.position.x, 0, lead.position.z)
				if atk == "spin":
					heading = (target - Vector3(position.x, 0, position.z)).normalized()
					if heading.length() < 0.5:
						heading = Vector3.RIGHT
					game.sfx("swap")
				elif atk == "charge":
					heading = (target - Vector3(position.x, 0, position.z)).normalized()
					if heading.length() < 0.5:
						heading = facing
					game.sfx("swap")
				elif atk == "stomp":
					_boss_jump(lead)
				elif atk == "teleport":
					game.fx.burst(position + Vector3(0, 1.0, 0), Color("c58aff"), 16, 4, 4)
					game.sfx("swap")
				elif atk == "wonder":
					game.sfx("swap")
					game.hud.say("WONDER!", "Something wonderful is coming...", 1.2)
				elif atk == "shrink":
					game.sfx("swap")
					game.hud.say("HE'S SHRINKING!", "Quick! Stomp little TITAN KRAG!", 2.0)
		"spin":   # shell dash, bouncing off the castle walls
			play("spin")
			_boss_move(dt, heading * 11.0, grav)
			if walls_hit:
				heading = Vector3(-heading.x, 0, -heading.z).rotated(Vector3.UP, randf_range(-0.6, 0.6))
				game.fx.shake = 0.3
				game.sfx("bonk")
			if (position.x <= ar.position.x + 1.45 and heading.x < 0) or (position.x >= ar.end.x - 0.45 and heading.x > 0):
				heading.x = -heading.x
			if (position.z <= ar.position.y + 1.45 and heading.z < 0) or (position.z >= ar.end.y - 0.45 and heading.z > 0):
				heading.z = -heading.z
			if state_t > 1.6:
				_boss_tired()
		"charge":   # BULL KRAG: horns down, straight at where you stood. A wall stops him: stars!
			play("spin" if int(state_t * 12) % 2 == 0 else "attack")
			facing = heading
			_boss_move(dt, heading * CHARGE_SPEED, grav)
			var at_wall: bool = walls_hit or position.x <= ar.position.x + 1.45 or position.x >= ar.end.x - 0.45 \
				or position.z <= ar.position.y + 1.45 or position.z >= ar.end.y - 0.45
			if at_wall and state_t > 0.15:
				game.fx.shake = 0.8
				game.sfx("bonk")
				game.fx.burst(position + heading * 1.0 + Vector3(0, 1.4, 0), Color("ffd23a"), 16, 5, 6)
				game.fx.text(position + Vector3(0, height + 0.8, 0), "CRASH!", Color("ffd23a"), 64)
				position -= heading * 0.6
				_boss_tired()
				state_t = -CHARGE_DIZZY   # he sees stars: tired for much longer
			elif state_t > 2.4:
				_boss_tired()
		"stomp":   # big jump; landing makes a shockwave
			play("attack" if vel.y > 0 else "angry")
			_boss_move(dt, Vector3(vel.x, 0, vel.z), grav * 1.1)
			if on_floor and state_t > 0.2:
				_shockwave(game, lead)
				stomps -= 1
				if stomps > 0:
					state_t = 0
					_boss_jump(lead)
				else:
					_boss_tired()
			elif state_t > 3.0:
				_boss_tired()
		"wand", "ring", "balls", "fire", "bluefire", "bones", "bombs", "rockfall":
			play("attack")
			if dist > 0.1:
				facing = to.normalized()
			_boss_move(dt, Vector3.ZERO, grav)
			cool -= dt
			if cool <= 0:
				_boss_shoot(state, game, lead)
			var long_ := 1.2 if state in ["fire", "bluefire"] else (1.5 if state == "rockfall" else 0.9)
			if state_t > long_:
				_boss_tired()
		"teleport":   # gone for a moment, then pops up near you and zaps
			scale = Vector3.ONE * maxf(0.05, 1.0 - state_t * 3.0)
			if state_t > 0.5:
				var side := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * 4.0
				var p := lead.position + side
				p.x = clampf(p.x, ar.position.x + 2.0, ar.end.x - 1.0)
				p.z = clampf(p.z, ar.position.y + 2.0, ar.end.y - 1.0)
				position = Vector3(p.x, level.arena_y + 0.05, p.z)
				scale = Vector3.ONE
				game.fx.burst(position + Vector3(0, 1.0, 0), Color("c58aff"), 16, 4, 4)
				state = "wand"
				state_t = 0
				cool = 0.25
		"wonder":   # WONDER KING KRAG raises his arms, rainbows swirl, then a WONDER EFFECT happens
			play("attack")
			_boss_move(dt, Vector3.ZERO, grav)
			if int(state_t * 20) % 2 == 0:
				game.fx.burst(position + Vector3(randf_range(-1, 1), height * randf_range(0.5, 1.3), randf_range(-1, 1)),
					Color.from_hsv(randf(), 0.7, 1.0), 2, 3, 4)
			if state_t > 1.1:
				game.wonder_effect(self)
				_boss_tired()
		"shrink":   # TITAN KRAG runs out of puff: pffffff...
			play("tired")
			_boss_move(dt, Vector3.ZERO, grav)
			harmless = true
			if state_t > 0.8:
				state = "tiny"
				state_t = 0
		"tiny":   # a little Titan Krag runs away from you round his castle
			play("walk")
			var away := -to.normalized() if dist > 0.05 else facing
			var inner := ar.grow(-2.2)
			var next := position + away * 1.2
			if not inner.has_point(Vector2(next.x, next.z)):   # a wall ahead: run along it
				var mid := Vector3(ar.get_center().x - position.x, 0, ar.get_center().y - position.z).normalized()
				away = (away + mid * 1.6).normalized().rotated(Vector3.UP, 0.9 if int(t * 0.5) % 2 == 0 else -0.9)
			facing = away
			_boss_move(dt, away * TITAN_RUN, grav)
			if state_t > TITAN_TINY:
				state = "grow"
				state_t = 0
				alert.visible = true
				game.sfx("alert")
		"grow":   # ... and he's a giant again
			play("angry")
			_boss_move(dt, Vector3.ZERO, grav)
			if state_t > 0.9:
				alert.visible = false
				harmless = false
				state = "walk"
				state_t = 0
		"lit":   # SHADOW KRAG caught in a spotlight: solid, dizzy, seeing stars
			play("tired")
			_boss_move(dt, Vector3.ZERO, grav)
			if int(state_t * 6) != int((state_t - dt) * 6):
				game.fx.burst(position + Vector3(0, height + 0.3, 0), Color("fff2a0"), 2, 1.5, 0.5, 0.6)
		"tired":   # puffing: the best time to stomp!
			play("tired")
			_boss_move(dt, Vector3.ZERO, grav)
			if state_t > 1.4:
				state = "walk"
				state_t = 0
		"heap":   # DRY KRAG in a heap; after a bit he pulls himself together
			play("bones")
			squash = Vector2(1.5, 0.35)
			_boss_move(dt, Vector3.ZERO, grav)
			if state_t > 3.0:
				hp = max_hp / 2
				squash = Vector2.ONE
				state = "walk"
				state_t = 0
				safe_t = 0.6
				show_health()
				game.sfx("alert")
				game.fx.burst(position + Vector3(0, 1.0, 0), Color("7fd8ff"), 18, 5, 6)
				game.hud.say("HE'S BACK TOGETHER!", "Stomp him one more time!", 2.4)
	if flash_t > 0 and state != "heap":
		play("hurt")
	if giant_t <= 0 and state != "teleport" and scale != Vector3.ONE and kind != "titankrag":
		scale = Vector3.ONE


func _boss_move(dt: float, v: Vector3, grav: float) -> void:
	vel.x = v.x
	vel.z = v.z
	vel.y -= grav * dt
	move(dt)
	var ar: Rect2 = level.arena
	position.x = clampf(position.x, ar.position.x + 1.4, ar.end.x - 0.4)
	position.z = clampf(position.z, ar.position.y + 1.4, ar.end.y - 0.4)
	if position.y < level.arena_y - 1.0:   # never fall out of the castle
		position.y = level.arena_y + 0.05
		vel.y = 0


func _boss_jump(lead: Actor) -> void:
	var d := Vector3(lead.position.x - position.x, 0, lead.position.z - position.z)
	var air := 1.0
	vel = Vector3(d.x / air, 15.0, d.z / air)
	on_floor = false
	position.y += 0.1


const CHARGE_SPEED := 12.5
const CHARGE_DIZZY := 1.6   # extra seconds of being tired after crashing into a wall


func _boss_tired() -> void:
	state = "tired"
	state_t = 0
	vel.x = 0
	vel.z = 0


## Landing from a big jump: a ring of dust and a shake. If you're standing on the ground
## nearby, it knocks you (jump to dodge it!).
func _shockwave(game, lead: Actor) -> void:
	game.fx.shake = 0.7
	game.sfx("stomp")
	for i in 12:
		var a := TAU * i / 12.0
		game.fx.burst(position + Vector3(cos(a) * 2.2, 0.2, sin(a) * 2.2), Color(0.9, 0.85, 0.75), 3, 2.5, 2, 0.6)
	var d := Vector2(lead.position.x - position.x, lead.position.z - position.z).length()
	if lead.on_floor and d < 4.2:
		game.hurt_hero(position)


## Fires one burst of this attack's shots at the hero you steer.
func _boss_shoot(atk: String, game, lead: Actor) -> void:
	var from := position + Vector3(0, height * 0.7, 0) + facing * (hw + 0.3)
	var aim := lead.position + Vector3(0, lead.height * 0.5, 0) - from
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	if flat.length() < 0.5:
		flat = facing
	var up := aim.normalized().y
	match atk:
		"wand":   # three magic shots in a fan
			for k in [-0.3, 0.0, 0.3]:
				var v: Vector3 = flat.rotated(Vector3.UP, k) * 7.0
				v.y = up * 7.0
				game.spawn_shot("magic", from, v, self)
			game.sfx("zap", -6)
			cool = 99.0
		"ring":   # eight shots all round
			for i in 8:
				game.spawn_shot("magic", position + Vector3(0, 1.0, 0), Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) * 6.0, self)
			game.sfx("zap", -6)
			cool = 99.0
		"rockfall":   # STONE KRAG roars: boulders drop from the sky, one after another, where the dust rings are
			cool = 0.22
			var ar2: Rect2 = level.arena
			var spot := lead.position + Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * randf_range(0.0, 3.2)
			spot.x = clampf(spot.x, ar2.position.x + 1.5, ar2.end.x - 1.0)
			spot.z = clampf(spot.z, ar2.position.y + 1.5, ar2.end.y - 1.0)
			var gy2: float = level.arena_y if level.arena_y > -50 else lead.position.y
			game.spawn_shot("boulder", Vector3(spot.x, gy2 + 11.0, spot.z), Vector3(0, -3.0, 0), self)
			for i in 10:   # the warning ring on the floor
				var a := TAU * i / 10.0
				game.fx.burst(Vector3(spot.x + cos(a) * 0.8, gy2 + 0.15, spot.z + sin(a) * 0.8), Color(1.0, 0.55, 0.3), 1, 0.4, 3, 0.9)
			if state_t < 0.3:
				game.fx.shake = maxf(game.fx.shake, 0.35)
				game.sfx("thunder", -8)
		"bombs":   # BOOM KRAG throws BLUE BOMBS that land around you, already lit (at most 4 out at once)
			cool = 99.0
			game.sfx("swap")
			var out := 0
			for f in game.foes:
				if is_instance_valid(f) and f.dying < 0 and f.blue and f.has_meta("boss_bomb"):
					out += 1
			var ar: Rect2 = level.arena
			for i in mini(3, 4 - out):
				var b := Foe.new()
				level.add_child(b)
				var p := lead.position + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0 + randf()) * randf_range(2.5, 4.0)
				p.x = clampf(p.x, ar.position.x + 1.5, ar.end.x - 1.0)
				p.z = clampf(p.z, ar.position.y + 1.5, ar.end.y - 1.0)
				b.init(level, "bluebomb", Vector3(p.x, level.arena_y + 0.05, p.z))
				b.set_meta("spawn", -1)
				b.set_meta("boss_bomb", true)
				b.vel.y = 5.0
				b._light(game)
				b.state_t = -0.6   # a moment longer to get away
				game.foes.append(b)
				game.fx.burst(b.position + Vector3(0, 0.5, 0), Color("5aa8ff"), 10, 3, 4)
		"balls":
			for k in [-0.5, 0.5]:
				game.spawn_shot("spikeball", from + Vector3(0, 0.4, 0), flat.rotated(Vector3.UP, k) * 3.5 + Vector3(0, 3, 0), self)
			cool = 99.0
		"fire", "bluefire":   # a stream of fire, a puff every little while
			var v: Vector3 = flat.rotated(Vector3.UP, sin(state_t * 9) * 0.25) * 8.5
			v.y = up * 8.5
			game.spawn_shot("flame" if atk == "fire" else "blueflame", from, v, self)
			cool = 0.16
		"bones":
			for k in [-0.45, -0.15, 0.15, 0.45]:
				var v: Vector3 = flat.rotated(Vector3.UP, k) * 6.5
				v.y = 1.0
				game.spawn_shot("bone", from, v, self)
			cool = 99.0


# ------------------------------------------------------------------ KING BOMBO
## The big bomb king on the summit. He waddles at you, picks you up if you're in front
## of him and throws you, and lobs little bombs. Grab him from BEHIND (or while he's
## dizzy) and throw him down onto the summit 3 times. Thrown off the summit, he
## jumps back up. He only takes damage from throws (`bombo_hit`).
const BOMBO_SPEED := 1.5
const BOMBO_TURN := 1.3       # radians a second: slow, so you can run round behind him (like Mario 64)


func _kingbombo(dt: float, game, lead: Actor, flat: Vector3, dist: float) -> void:
	var top: Vector3 = level.summit_spot
	vel.y -= GRAVITY * dt
	if position.y < top.y - 4 or Vector2(position.x - top.x, position.z - top.z).length() > 9:
		_bombo_home(game)   # fell (or was thrown) off: back up he jumps
		return
	match state:
		"sleep":
			play("walk")
			anim_t = 0
			_walk(dt, 0.0)
			if dist < 10 and absf(lead.position.y - position.y) < 4:
				state = "walk"
				state_t = 0
				game.hud.say("KING BOMBO!", "Get BEHIND him, GRAB him and THROW him down!", 3.0)
				game.speak("Who dares climb my mountain?", "boss")
				game.sfx("alert")
		"walk":
			play("walk")
			if dist > 0.1:   # turn toward you slowly: run round him to get behind!
				var want := atan2(flat.x, flat.z)
				var now_a := atan2(facing.x, facing.z)
				var a := now_a + clampf(wrapf(want - now_a, -PI, PI), -BOMBO_TURN * dt, BOMBO_TURN * dt)
				facing = Vector3(sin(a), 0, cos(a))
				heading = facing
			# only walks when you're roughly in front of him (he waddles after you)
			var ahead: bool = dist > 0.1 and flat.normalized().dot(facing) > 0.6
			_walk(dt, BOMBO_SPEED if dist > 1.6 and ahead else 0.0)
			_bombo_stay(top)
			if state_t > 7.0 and not has_meta("hinted"):   # once: how to beat him
				set_meta("hinted", true)
				game.hud.say("RUN ROUND HIM!", "He turns slowly. GRAB him from BEHIND!", 2.4)
			cool -= dt
			if cool <= 0 and dist > 3.0 and dist < 12:
				cool = 3.5 if hp > 1 else 2.2
				game.spawn_shot("spikeball", position + Vector3(0, 2.0, 0) + facing * 0.6, facing * 3.2 + Vector3(0, 3, 0), self)
				game.sfx("arrow", -4)
			# you're right in front of him: he picks you up!
			if dist < hw + 0.9 and absf(lead.position.y - position.y) < 1.2 and flat.normalized().dot(facing) > 0.5 \
					and game.grab and game.grab.holding == null and game.grab.tail == null and game.hurt_t <= 0:
				state = "hold"
				state_t = 0
				game.grab.held_by = self
				game.hud.say("UH OH!", "King Bombo grabbed you!", 1.4)
				game.speak("Ha ha! Off you go!", "boss")
		"hold":   # holding the hero over his head, then a big throw
			play("lit")
			_walk(dt, 0.0)
			lead.position = position + Vector3(0, height + 0.3, 0)
			lead.vel = Vector3.ZERO
			if state_t > 1.0:
				var f := Vector3(facing.x, 0, facing.z).normalized()
				lead.vel = f * 7.5 + Vector3(0, 9.0, 0)
				lead.position += f * 0.8
				game.grab.held_by = null
				game.hurt_t = 1.0   # a moment to land before he can grab you again
				game.sfx("jump2")
				state = "walk"
				state_t = 0
				cool = 1.5
		"dizzy":   # after a throw: stars round his head (grab him from any side!)
			play("dizzy")
			_walk(dt, 0.0)
			if state_t > 2.6:
				state = "walk"
				state_t = 0


func _bombo_stay(top: Vector3) -> void:
	var d := Vector2(position.x - top.x, position.z - top.z)
	if d.length() > 3.6:   # never walks off his summit by himself
		d = d.normalized() * 3.6
		position.x = top.x + d.x
		position.z = top.z + d.y


func _bombo_home(game) -> void:
	var top: Vector3 = level.summit_spot
	position = top + Vector3(0, 0.05, 0)
	vel = Vector3.ZERO
	grabbed = false
	state = "walk"
	state_t = 0
	game.fx.burst(position + Vector3(0, 1.2, 0), Color(1, 1, 1), 14, 4, 5)
	game.sfx("jump2")


## A throw that landed on the summit: one hit (3 beat him).
func bombo_hit(game) -> void:
	throw_hit = true
	safe_t = 0
	hurt(1, game)
	game.fx.shake = 0.5
	if dying < 0:
		state = "dizzy"
		state_t = 0
		game.hud.say("BOOM! %d MORE!" % hp, "Grab him again while he's dizzy!", 1.8)
		game.speak(["Ow! My crown!", "No fair!", "Grrr!"][hp % 3], "boss")
	else:
		game.speak("You beat the bomb king!", "rocco")
		game.fx.burst(position + Vector3(0, 1.2, 0), Color("ffb02e"), 40, 8, 7)
		game.fx.burst(position + Vector3(0, 1.2, 0), Color(0.3, 0.3, 0.32), 20, 5, 5)


## WONDER KING KRAG: GIANT for a while, and a rainbow sparkle aura (every frame, asleep or not).
func _wonder_look(dt: float, game) -> void:
	if giant_t > 0:   # GIANT: twice as big, then back to normal
		giant_t -= dt
		var k := 1.0 + clampf(minf(giant_t, 7.0 - giant_t) * 2.0, 0.0, 1.0)
		scale = Vector3.ONE * k
		hw = base_box.x * k
		height = base_box.y * k
		if giant_t <= 0:
			scale = Vector3.ONE
			hw = base_box.x
			height = base_box.y
	if kind == "wonderkrag" and int(t * 8) % 3 == 0 and dying < 0:   # a rainbow sparkle aura
		game.fx.burst(position + Vector3(randf_range(-1.2, 1.2), height * randf_range(0.2, 1.1), randf_range(-1.2, 1.2)),
			Color.from_hsv(fmod(t * 0.5 + randf() * 0.3, 1.0), 0.6, 1.0), 1, 1.0, 1.5, 0.5)
