class_name Powers
extends Node3D
## Power-ups (like the 2D game's flowers, mushrooms and caps). They pop out of ? blocks
## and lie around the open worlds. Whoever you're steering gets the power; it moves to
## the next hero when you SWAP.
##   BOOM FLOWER    ACTION lobs bombs (two at a time): BOOM, everything close is hit
##   FIRE FLOWER    ACTION throws bouncing fireballs, two at a time like Mario; they beat any
##                  normal bad guy in one hit and burn leaves      (until you get hurt)
##   GOLD FLOWER    ACTION throws gold balls: bad guys turn into COINS, and so do bricks
##   ICE FLOWER     ACTION throws ice balls: bad guys turn into ice blocks you can stand on
##   SUPER MUSHROOM big! one free hit, head-bumps smash blocks  (until you get hurt)
##   MINI MUSHROOM  tiny, jumps much higher, fits small gaps    (15 s)
##   SUPER STAR     rainbow, can't be hurt, touching bad guys beats them, faster (12 s)
##   WING CAP       hold JUMP to fly up                        (12 s)
##   PROPELLER      JUMP in the air: a big spin up, then float down (15 s)
##   METAL CAP      heavy and shiny: nothing hurts you, stomps shake the ground (12 s)
##   LIFE MUSHROOM  all hearts back (right away)
##   BLUE CAP       see-through: bad guys can't touch you, and pushing into a wall walks you
##                  right through it (to the other side, never inside it) (15 s)

const KINDS := ["fire", "ice", "mushroom", "mini", "star", "wing", "propeller", "metal", "life", "vanish", "bomb", "gold", "thunder", "boomerang"]
const NAMES := {"fire": "FIRE FLOWER", "ice": "ICE FLOWER", "mushroom": "SUPER MUSHROOM", "mini": "MINI MUSHROOM",
	"star": "SUPER STAR", "wing": "WING CAP", "propeller": "PROPELLER", "metal": "METAL CAP", "life": "LIFE MUSHROOM", "vanish": "BLUE CAP", "bomb": "BOOM FLOWER", "gold": "GOLD FLOWER", "thunder": "THUNDER FLOWER", "boomerang": "BOOMERANG FLOWER"}
const HINTS := {"fire": "ACTION throws fireballs!", "ice": "ACTION freezes bad guys!", "mushroom": "Big! One free hit. Bump blocks to smash them!",
	"mini": "Tiny! Super high jumps!", "star": "Rainbow power! Run into bad guys!", "wing": "Hold JUMP to fly!",
	"propeller": "JUMP in the air for a big spin!", "metal": "Nothing can hurt you!", "life": "All hearts back!",
	"vanish": "See-through! Push into a wall to walk through it!", "bomb": "ACTION throws bombs! BOOM!", "gold": "ACTION throws gold! Bad guys turn into COINS!", "thunder": "ACTION throws lightning! It jumps from bad guy to bad guy!", "boomerang": "ACTION throws a boomerang! It comes back to you!"}
const TIME := {"mini": 15.0, "star": 12.0, "wing": 12.0, "propeller": 15.0, "metal": 12.0, "vanish": 15.0}
const COLORS := {"fire": Color("ff5a3a"), "ice": Color("7fd8ff"), "mushroom": Color("e8413b"), "mini": Color("3f7fd9"),
	"star": Color("ffd23a"), "wing": Color("ffffff"), "propeller": Color("ffb020"), "metal": Color("b8c4cf"), "life": Color("3fc06a"), "vanish": Color("3f8fff"), "bomb": Color("5a7fff"), "gold": Color("ffd23a"), "thunder": Color("b48bff"), "boomerang": Color("4cd06a")}
## Items that slide along the ground (like the mushrooms in the 2D game).
const SLIDERS := ["mushroom", "mini", "life"]
const FREEZE_TIME := 4.5
const MAX_FIREBALLS := 2      # on screen at once (like Mario)
const GHOST_PUSH := 0.25      # BLUE CAP: seconds of pushing into a wall before you go through
const GHOST_WALL := 8         # the thickest wall you can walk through (blocks)

var game
var level: Level
var power := ""              # the power the team has now ("" = none)
var power_t := 0.0           # time left for timed powers
var worn_by: Hero            # who shows it right now
var items: Array = []        # [{kind, node, vel, sliding}]
var balls: Array = []        # ice balls: {node, vel, life}
var frozen := {}             # Foe -> {t, cells: [Vector3i]}
var prop_ready := true       # PROPELLER: one big spin per jump
var air_t := 0.0             # how long the hero has been in the air
var t := 0.0
var overlay: StandardMaterial3D   # tints the toy models (fire, ice, star, metal)
var extra: Node3D            # wings / propeller hat on the hero
var base := {}               # the hero's own hw / height before MINI / MUSHROOM
var push_t := 0.0            # BLUE CAP: how long you've been pushing into a wall


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	overlay = StandardMaterial3D.new()
	overlay.roughness = 0.35
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	overlay.albedo_color = Color(1, 1, 1, 0)


# ------------------------------------------------------------------ the items
## A spinning item: a 3D toy in the toy look, a paper picture in the paper look.
static func item_model(kind: String) -> Node3D:
	var n := Node3D.new()
	if not Look.toy:
		var s := Sprite3D.new()
		s.texture = load("res://art/pw_%s.png" % kind)
		s.pixel_size = 1.1 / s.texture.get_height()
		s.position.y = 0.6
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.shaded = false
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.add_child(s)
		return n
	var P := Toys
	var W := Color.WHITE
	n.scale = Vector3.ONE * 1.5   # easy to see from far away
	match kind:
		"fire", "ice", "bomb", "gold", "thunder", "boomerang":
			var petal: Color = {"fire": Color("ff5a3a"), "ice": Color("6ec8ff"), "bomb": Color("2e3550"), "gold": Color("ffc21a"), "thunder": Color("8a5cff"), "boomerang": Color("3fbf5f")}[kind]
			var mid: Color = {"fire": Color("ffd23a"), "ice": Color("e9f8ff"), "bomb": Color("5aa8ff"), "gold": Color("fff6c0"), "thunder": Color("fff27a"), "boomerang": Color("ffe9a8")}[kind]
			P.part(n, P.cyl(0.04, 0.05, 0.4, 8), Vector3(0, 0.2, 0), Color("3fae4a"))
			for s in [-1, 1]:
				P.part(n, P.sph(0.1), Vector3(s * 0.12, 0.16, 0), Color("4cc85a"), Vector3(1.2, 0.35, 0.7), Vector3(0, 0, s * 0.4))
			var head := P.piv(n, Vector3(0, 0.55, 0))
			for i in 6:
				var a := TAU * i / 6.0
				P.part(head, P.sph(0.11), Vector3(cos(a) * 0.15, sin(a) * 0.15, 0), petal, Vector3(1, 1, 0.5))
			P.part(head, P.sph(0.12), Vector3(0, 0, 0.03), mid, Vector3(1, 1, 0.7))
			if kind == "bomb":   # a fuse with a spark on top
				P.part(head, P.cyl(0.02, 0.02, 0.14, 6), Vector3(0, 0.3, 0), Color("c49a6a"), Vector3.ONE, Vector3.ZERO, false)
				P.part(head, P.sph(0.05), Vector3(0, 0.39, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 1.5)
			for s in [-1, 1]:
				P.part(head, P.sph(0.025), Vector3(s * 0.04, 0.02, 0.11), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		"mushroom", "mini", "life":
			var capc: Color = {"mushroom": Color("e8413b"), "mini": Color("3f7fd9"), "life": Color("3fc06a")}[kind]
			var k := 0.7 if kind == "mini" else 1.0
			P.part(n, P.cyl(0.14 * k, 0.17 * k, 0.24 * k), Vector3(0, 0.12 * k, 0), Color("fff3dc"))
			P.part(n, P.hemi(0.3 * k), Vector3(0, 0.22 * k, 0), capc, Vector3(1, 1.1, 1))
			for p in [Vector3(0, 0.5, 0.08), Vector3(0.2, 0.33, 0.15), Vector3(-0.2, 0.33, 0.15), Vector3(0, 0.36, -0.22)]:
				P.part(n, P.sph(0.07 * k), p * k, W, Vector3(1, 0.6, 1), Vector3.ZERO, false)
			for s in [-1, 1]:
				P.part(n, P.box(Vector3(0.035, 0.08, 0.02) * k), Vector3(s * 0.05, 0.14, 0.16) * k, Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		"star":
			var mi := MeshInstance3D.new()
			mi.mesh = OpenPlay._star_mesh()
			mi.material_override = P.mat(Color("ffd23a"), true, 1.2)
			mi.position.y = 0.5
			mi.scale = Vector3.ONE * 0.8
			n.add_child(mi)
			for s in [-1, 1]:
				P.part(n, P.sph(0.045), Vector3(s * 0.09, 0.56, 0.11), Color("1e2a44"), Vector3(1, 1.6, 1), Vector3.ZERO, false)
		"wing":
			P.part(n, P.hemi(0.24), Vector3(0, 0.25, 0), Color("e8413b"), Vector3(1, 0.9, 1))
			P.part(n, P.cyl(0.26, 0.26, 0.04), Vector3(0, 0.26, 0.05), Color("c22f2a"), Vector3(1, 1, 1.2))
			for s in [-1, 1]:
				_wing(n, Vector3(s * 0.24, 0.38, -0.02), s, 0.6)
		"propeller":
			P.part(n, P.hemi(0.22), Vector3(0, 0.2, 0), Color("ffb020"), Vector3(1, 0.9, 1))
			P.part(n, P.cyl(0.03, 0.03, 0.18, 8), Vector3(0, 0.46, 0), Color("8a8e96"))
			var blades := P.piv(n, Vector3(0, 0.56, 0))
			blades.name = "blades"
			for s in [-1, 1]:
				P.part(blades, P.box(Vector3(0.5, 0.03, 0.1)), Vector3(s * 0.25, 0, 0), Color("3f7fd9"), Vector3.ONE, Vector3(0.2 * s, 0, 0))
		"metal":
			P.part(n, P.hemi(0.25), Vector3(0, 0.22, 0), Color("c8d0d8"), Vector3(1, 0.9, 1), Vector3.ZERO, true, 0.25)
			P.part(n, P.cyl(0.27, 0.27, 0.04), Vector3(0, 0.23, 0.06), Color("98a2ac"), Vector3(1, 1, 1.25))
			P.part(n, P.sph(0.06), Vector3(0, 0.38, 0.2), Color("ffffff"), Vector3(1, 1, 0.4), Vector3.ZERO, false, 1.0)
		"vanish":   # the BLUE CAP: see-through blue
			P.part(n, P.hemi(0.25), Vector3(0, 0.22, 0), Color("3f8fff"), Vector3(1, 0.9, 1))
			P.part(n, P.cyl(0.27, 0.27, 0.04), Vector3(0, 0.23, 0.06), Color("2a62c8"), Vector3(1, 1, 1.25))
			P.part(n, P.sph(0.07), Vector3(0, 0.34, 0.2), Color("ffffff"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			_set_see_through(n, 0.3)
	return n


## A little white wing (on the WING CAP and on the hero while flying).
static func _wing(parent: Node3D, pos: Vector3, side: int, k: float) -> Node3D:
	var w := Toys.piv(parent, pos)
	for i in 3:
		Toys.part(w, Toys.sph(0.12 * k), Vector3(side * (0.08 + i * 0.1) * k, (0.06 - i * 0.03) * k, 0), Color.WHITE,
			Vector3(1.0, 0.45 - i * 0.08, 0.35), Vector3(0, 0, side * (0.3 + i * 0.15)))
	return w


func spawn_item(kind: String, pos: Vector3, pop := false) -> Dictionary:
	var n := item_model(kind)
	n.position = pos
	level.add_child(n)
	var it := {"kind": kind, "node": n, "vel": Vector3.ZERO, "sliding": kind in SLIDERS, "ready": 0.0 if not pop else 0.45}
	if it.sliding:
		var a := randf() * TAU
		it.vel = Vector3(cos(a), 0, sin(a)) * 2.4
	if pop:   # rises out of the block
		n.position.y -= 0.9
		var tw := n.create_tween()
		tw.tween_property(n, "position:y", pos.y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	items.append(it)
	return it


## A few items lying around each open world: one near the start, one on the tower stairs,
## one in the secret cave and some in random places.
func place_items() -> void:
	if not level.open or level.is_home or level.bonus:
		return
	var order := ["bomb", "mushroom", "star", "gold", "wing", "ice", "propeller", "metal", "vanish", "mini", "life", "fire", "thunder", "boomerang"]
	var k := {"meadow": 0, "frost": 3, "dunes": 6}.get(level.world, 0) as int
	var spots: Array[Vector3] = []
	spots.append(level.start_pos + Vector3(4, 0.05, -4))
	if level.tower_tops.size() > 9:
		spots.append(level.tower_tops[9] + Vector3(0, 0.05, 0))
	for o in level.objectives:
		if o.id == "cave":
			spots.append(Vector3(o.pos.x - 1.5, 6.05, o.pos.z - 1.0))
	for i in 5:
		var p: Vector2i = level._free_spot(4)
		if p.x >= 0:
			spots.append(Vector3(p.x + 0.5, level.ground_at(p.x, p.y) + 0.05, p.y + 0.5))
	for i in spots.size():
		var kind: String = "fire" if i == 0 else order[(k + i) % order.size()]   # a FIRE FLOWER always waits by the start
		var it := spawn_item(kind, spots[i])
		it.sliding = false   # the ones lying around wait for you
		it.vel = Vector3.ZERO


## Called by a ? block: maybe a power-up comes out (true) instead of coins / a heart.
func from_block(top: Vector3) -> bool:
	if randf() > 0.55:
		return false
	var pick := ["fire", "fire", "fire", "bomb", "bomb", "mushroom", "fire", "mushroom", "ice", "star", "wing", "propeller", "mini", "metal", "life", "vanish", "gold", "gold", "thunder", "thunder", "boomerang", "boomerang"]
	if game.hearts <= 2:
		pick.append_array(["life", "life"])
	spawn_item(pick.pick_random(), top - Vector3(0, 0.1, 0), true)
	game.sfx("item")
	return true


func _step_items(dt: float) -> void:
	var l: Hero = game.leader()
	for it in items.duplicate():
		var n: Node3D = it.node
		if not is_instance_valid(n):
			items.erase(it)
			continue
		it.ready = maxf(0, it.ready - dt)
		n.rotation.y += dt * 2.2
		if it.sliding and it.ready <= 0:
			var v: Vector3 = it.vel
			v.y -= 22 * dt
			var p := n.position + v * dt
			var g := level.ground_below(p.x, p.z, n.position.y + 0.3)
			if p.y < g and g > -50:
				p.y = g
				v.y = 0
			var ahead := p + Vector3(v.x, 0, v.z).normalized() * 0.3
			if level.solid(floori(ahead.x), floori(p.y + 0.3), floori(ahead.z)):
				v.x = -v.x
				v.z = -v.z
				p = n.position
			n.position = p
			it.vel = v
			if p.y < -4:
				n.queue_free()
				items.erase(it)
				continue
		elif it.ready <= 0 and not it.sliding:
			n.position.y += sin(t * 3.0 + n.position.x) * 0.004
		if it.ready <= 0 and n.position.distance_to(l.position + Vector3(0, 0.3, 0)) < 1.0:
			items.erase(it)
			n.queue_free()
			give(it.kind)


# ------------------------------------------------------------------ getting and losing a power
func give(kind: String) -> void:
	game.fx.burst(game.leader().position + Vector3(0, 1, 0), COLORS[kind], 16, 4, 6)
	game.fx.text(game.leader().position + Vector3(0, 2.2, 0.3), NAMES[kind] + "!", COLORS[kind].lightened(0.3), 52, 1.2)
	game.sfx("heart" if kind == "life" else "item")
	if kind == "life":
		game.hearts = game.max_hearts()
		game.hud.say("LIFE MUSHROOM!", HINTS[kind], 1.8)
		return
	_clear_look()
	power = kind
	power_t = TIME.get(kind, 0.0) * Workshop.time_mult(game)
	prop_ready = true
	game.hud.say(NAMES[kind] + "!", HINTS[kind], 2.0)
	if kind == "star" and game.music:
		game.music.pitch_scale = 1.18
	_wear(game.leader())


func lose() -> void:
	if power == "":
		return
	game.fx.burst(game.leader().position + Vector3(0, 1, 0), Color.WHITE, 12, 3, 4)
	_clear_look()
	if power == "star" and game.music:
		game.music.pitch_scale = 1.0
	power = ""
	power_t = 0


func speed_mult() -> float:
	return {"star": 1.35, "mini": 1.1, "metal": 0.85, "wing": 1.1}.get(power, 1.0)


func jump_mult() -> float:
	return {"mini": 1.3, "metal": 0.85, "mushroom": 1.05}.get(power, 1.0)


func block_power() -> int:
	return 3 if power in ["mushroom", "metal"] else 1


## Hurt by something: true = the power took the hit instead of a heart.
func on_hurt() -> bool:
	if power in ["star", "metal", "vanish"]:
		return true
	if power in ["mushroom", "fire", "ice", "bomb", "gold", "thunder", "boomerang"]:
		game.hud.say("OOF!", "The power-up saved you!", 1.2)
		game.sfx("hurt")
		lose()
		game.hurt_t = 1.4
		game.leader().flash_t = 1.4
		return true
	return false


## A BUMPO wants to shove you: true = the power stops it (STAR, METAL CAP, BLUE CAP).
func on_touch_shove() -> bool:
	return power in ["star", "metal", "vanish"]


## The steered hero touched a bad guy: true = the power dealt with it.
func on_touch(f: Foe) -> bool:
	if frozen.has(f):
		return true
	if power == "star" or (power == "metal" and not f.is_boss):
		f.hurt(99 if not f.is_boss else 3, game)
		game.sfx("stomp")
		game.fx.burst(f.position + Vector3(0, 0.6, 0), Color.from_hsv(randf(), 0.7, 1), 12, 4, 6)
		return true
	if power in ["metal", "vanish"]:   # (the BLUE CAP: they go right through you)
		return true
	return false


func is_frozen(f: Foe) -> bool:
	return frozen.has(f)


## ACTION with a flower: throw a fireball / ice ball (true = done, skip the normal move).
func on_action(h: Hero) -> bool:
	if power not in ["fire", "ice", "bomb", "gold", "thunder", "boomerang"] or h.action_t > 0:
		return false
	if power == "boomerang":   # BOOMERANG FLOWER: one boomerang: out through the bad guys, and back to you
		if boomerangs_out() >= 1 + Workshop.boomer_more(game):
			return true
		h.action_t = 0.25
		var of := Vector3(h.facing.x, 0, h.facing.z)
		of = Vector3.RIGHT if of.length() < 0.1 else of.normalized()
		var ofrom := h.position + Vector3(0, h.height * 0.6, 0) + of * 0.4
		var out_t: float = BOOMER_OUT + Workshop.boomer_far(game)
		game.spawn_shot("boomer", ofrom, of * BOOMER_SPEED, h, BOOMER_DMG + Workshop.boomer_dmg(game))
		game.shots.back()["life"] = out_t * 2.0 + 4.0
		game.shots.back()["out"] = out_t
		game.sfx("swap", -3)
		game.fx.burst(ofrom, Color("9cff9a"), 5, 2.5, 2)
		return true
	if power == "bomb":   # BOOM FLOWER: lob a bomb in an arc (two out at most); it blows up where it lands
		if bombs_out() >= MAX_BOMBS + Workshop.more_bombs(game):
			return true
		h.action_t = 0.3
		var bf := Vector3(h.facing.x, 0, h.facing.z)
		bf = Vector3.RIGHT if bf.length() < 0.1 else bf.normalized()
		var bfrom := h.position + Vector3(0, h.height * 0.75, 0) + bf * 0.4
		game.spawn_shot("pbomb", bfrom, bf * 7.5 + Vector3(0, 6.5, 0), h, 3)
		game.sfx("swap", -4)
		game.fx.burst(bfrom, Color("5aa8ff"), 5, 2.5, 2)
		return true
	if power == "fire" or power == "gold" or power == "thunder":
		if fireballs_out() >= MAX_FIREBALLS:
			return true   # wait for one to burn out (still no long jump while holding fire)
		h.action_t = 0.12
	else:
		h.action_t = 0.28
	var f := Vector3(h.facing.x, 0, h.facing.z)
	if f.length() < 0.1:
		f = Vector3.RIGHT
	f = f.normalized()
	var from := h.position + Vector3(0, h.height * 0.6, 0) + f * 0.4
	if power == "thunder":   # THUNDER FLOWER: a fast bolt that jumps on to the bad guys near the one it hits
		game.spawn_shot("bolt", from, f * 17.0, h, 2)
		game.shots.back()["flower"] = true
		game.shots.back()["life"] = 1.0
		game.sfx("zap", -2)
		game.fx.burst(from, Color("fff27a"), 5, 2.5, 2)
	elif power == "gold":   # GOLD FLOWER: a bouncing gold ball that turns what it hits into coins
		game.spawn_shot("goldball", from, f * 10.0 + Vector3(0, 2, 0), h, 2)
		game.shots.back()["flower"] = true
		game.shots.back()["life"] = 1.8
		game.sfx("coin", -3)
		game.fx.burst(from, Color("ffe14a"), 5, 2.5, 2)
	elif power == "fire":
		game.spawn_shot("fireball", from, f * 10.0 + Vector3(0, 2, 0), h, 2)
		game.shots.back()["flower"] = true
		game.shots.back()["life"] = 1.8
		game.sfx("zap", -4)
		game.fx.burst(from, Color("ffb02e"), 5, 2.5, 2)
	else:
		var n: Node3D = game._shot_node("shot_ice", from, 0.5)
		balls.append({"node": n, "vel": f * 9.0 + Vector3(0, 2, 0), "life": 2.0})
		game.sfx("zap", -2)
	return true


const MAX_BOMBS := 2
const BOMB_REACH := 2.6


## BOOM FLOWER bombs still in the air.
func bombs_out() -> int:
	var n := 0
	for sh in game.shots:
		if sh.kind == "pbomb":
			n += 1
	return n


## A BOOM FLOWER bomb goes off: every bad guy close by is hit (bosses too, a little), never you.
## (extra: BOOMLET's bombs hit harder as it evolves.)
func boom(at: Vector3, extra := 0) -> int:
	var n := 0
	for f in game.foes.duplicate():
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if (f.position + Vector3(0, f.height * 0.5, 0)).distance_to(at) < BOMB_REACH * Workshop.boom_mult(game) + f.hw:
			f.hurt((2 if f.is_boss else 4) + extra, game)
			n += 1
	var big := Workshop.boom_mult(game)   # (MEGA BOMBS: a bigger boom)
	game.fx.burst(at, Color("5aa8ff"), int(22 * big), 6 * big, 8)
	game.fx.burst(at, Color.WHITE, 10, 3 * big, 5)
	game.fx.shake = maxf(game.fx.shake, 0.4)
	game.sfx("stomp", -2)
	game.hud.buzz(30)
	return n


const GOLD_FOE := 5            # coins a bad guy turns into (GOLD FLOWER)
const GOLD_BOSS := 2           # ... a boss gives a couple a hit
const GOLD_BRICK := 3


const CHAIN := 3               # THUNDER FLOWER: the bolt jumps on to this many more bad guys ...
const CHAIN_R := 7.0           # ... each within this far of the last one ...
const CHAIN_DMG := 2           # ... and does this much to each
var zaps := 0                  # (for the test)

## BOOMERANG FLOWER: the boomerang flies out for BOOMER_OUT s (slowing down), then comes back
## to whoever threw it. It goes through bad guys and walls: each bad guy is hit once on the way
## out and once more on the way back. Only one is out at a time.
const BOOMER_SPEED := 15.0
const BOOMER_OUT := 0.7
const BOOMER_BACK := 16.0
const BOOMER_DMG := 3
var boomer_hits := 0           # (for the test)
var boomer_caught := 0

func boomerangs_out() -> int:
	var n := 0
	for sh in game.shots:
		if sh.kind == "boomer":
			n += 1
	return n


## One step of a boomerang (main.gd `_update_shots`): true = it's back (or lost): take it away.
func boomer_step(sh: Dictionary, dt: float) -> bool:
	var s: Node3D = sh.node
	var own = sh.owner
	s.rotation.y += dt * 22.0
	if float(sh.out) > 0:
		sh.out = float(sh.out) - dt
		var v: Vector3 = sh.vel
		s.position += v * dt * clampf(float(sh.out) / BOOMER_OUT + 0.25, 0.25, 1.0)   # (a LONG THROW flies at full speed for longer)
		if float(sh.out) <= 0:
			sh.hit = []   # the way back: everybody can be hit once more
		return false
	if not is_instance_valid(own):
		return true
	var to: Vector3 = own.position + Vector3(0, own.height * 0.6, 0) - s.position
	if to.length() < 0.8:
		boomer_caught += 1
		game.sfx("item", -8)
		return true
	s.position += to.normalized() * minf(BOOMER_BACK * dt, to.length())
	return false

## THUNDER FLOWER: the bolt hit this bad guy: lightning jumps on from it to the nearest ones.
func bolt_hit(f: Foe) -> void:
	var done := [f]
	var at := f.position + Vector3(0, f.height * 0.6, 0)
	game.fx.burst(at, Color("fff27a"), 12, 5, 4)
	for hop in CHAIN + Workshop.bolt_more(game):
		var best: Foe = null
		var bd: float = CHAIN_R + Workshop.bolt_far(game)
		for x in game.foes:
			if not is_instance_valid(x) or x.dying >= 0 or not x.alive or done.has(x):
				continue
			var d: float = x.position.distance_to(at)
			if d < bd:
				bd = d
				best = x
		if best == null:
			break
		done.append(best)
		var to := best.position + Vector3(0, best.height * 0.6, 0)
		for k in 5:   # a dotted line of sparks from one to the next
			game.fx.burst(at.lerp(to, (k + 1) / 6.0), Color("fff27a"), 1, 0.6, 0, 0.25)
		game.fx.burst(to, Color("b48bff"), 10, 4, 4)
		game.fx.text(to + Vector3(0, 0.7, 0), "ZAP!", Color("fff27a"), 48, 0.6)
		best.safe_t = 0
		best.hurt(CHAIN_DMG, game)
		zaps += 1
		at = to
	if done.size() > 1:
		game.sfx("zap")


## GOLD FLOWER: a gold ball hit this bad guy: it pays out coins.
func gold_hit(f: Foe) -> void:
	var n := GOLD_BOSS if f.is_boss else GOLD_FOE
	game.coins += n
	var at := f.position + Vector3(0, f.height * 0.6, 0)
	game.fx.burst(at, Color("ffd23a"), 16, 5, 9)
	game.fx.text(at + Vector3(0, 0.6, 0), "+%d" % n, Color("ffe14a"), 60, 0.8)
	game.sfx("coin")


## GOLD FLOWER: a gold ball hit a wall: a BRICK turns into coins.
func gold_wall(c: Vector3i) -> void:
	if level.is_home or level.locked.has(c) or level.get_cell(c.x, c.y, c.z) != Level.BRICK:
		return
	level.set_cell(c.x, c.y, c.z, Level.AIR)
	game.coins += GOLD_BRICK
	var at := Vector3(c) + Vector3(0.5, 0.5, 0.5)
	game.fx.burst(at, Color("ffd23a"), 12, 4, 8)
	game.fx.text(at + Vector3(0, 0.6, 0), "+%d" % GOLD_BRICK, Color("ffe14a"), 52, 0.8)
	game.sfx("coin")
	game.sfx("break", -6)


## FIRE FLOWER fireballs still bouncing about.
func fireballs_out() -> int:
	var n := 0
	for sh in game.shots:
		if sh.get("flower", false):
			n += 1
	return n


func _step_balls(dt: float) -> void:
	for b in balls.duplicate():
		var n: Node3D = b.node
		b.life -= dt
		var v: Vector3 = b.vel
		v.y -= 24 * dt
		var p := n.position + v * dt
		var g := level.ground_below(p.x, p.z, n.position.y + 0.4)
		if p.y - 0.25 < g and g > -50:
			p.y = g + 0.25
			v.y = 6.0
		var gone: bool = b.life <= 0 or p.y < -4 or level.solid(floori(p.x + signf(v.x) * 0.3), floori(p.y), floori(p.z + signf(v.z) * 0.3))
		n.position = p
		n.rotation.y += dt * 8
		b.vel = v
		if not gone:
			for f in game.foes:
				if is_instance_valid(f) and f.dying < 0 and not frozen.has(f) and not f.is_boss \
						and Vector2(f.position.x - p.x, f.position.z - p.z).length() < f.hw + 0.5 and p.y > f.position.y - 0.3 and p.y < f.position.y + f.height + 0.4:
					freeze(f)
					gone = true
					break
				elif is_instance_valid(f) and f.is_boss and f.dying < 0 and f.position.distance_to(p) < 1.6:
					f.hurt(1, game)
					gone = true
					break
		if gone:
			game.fx.burst(p, Color("bfeeff"), 6, 3)
			n.queue_free()
			balls.erase(b)


## Turns a bad guy into ice blocks you can stand on for a few seconds.
func freeze(f: Foe) -> void:
	var cells: Array[Vector3i] = []
	var c := Vector3i(floori(f.position.x), floori(f.position.y + 0.1), floori(f.position.z))
	for dy in maxi(1, ceili(f.height)):
		var q := c + Vector3i(0, dy, 0)
		if level.get_cell(q.x, q.y, q.z) == Level.AIR:
			level.set_cell(q.x, q.y, q.z, Level.ICE)
			cells.append(q)
	frozen[f] = {"t": FREEZE_TIME, "cells": cells}
	f.vel = Vector3.ZERO
	f.position = Vector3(c.x + 0.5, c.y, c.z + 0.5)
	f.alert.visible = false
	game.sfx("break", -6)
	game.fx.burst(f.position + Vector3(0, 0.6, 0), Color("bfeeff"), 14, 4, 6)
	game.fx.text(f.position + Vector3(0, f.height + 0.8, 0.3), "FROZEN!", Color("bfeeff"), 44)


func _step_frozen(dt: float) -> void:
	for f in frozen.keys():
		var d: Dictionary = frozen[f]
		d.t -= dt
		var alive: bool = is_instance_valid(f) and f.alive and f.dying < 0
		if alive and f.model:
			f.model.visible = int(d.t * 8) % 2 == 0 if d.t < 1.0 else true
		if d.t <= 0 or not alive:
			for c in d.cells:
				if level.get_cell(c.x, c.y, c.z) == Level.ICE:
					level.set_cell(c.x, c.y, c.z, Level.AIR)
			if alive and f.model:
				f.model.visible = true
			frozen.erase(f)


# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	t += dt
	_step_items(dt)
	_step_balls(dt)
	_step_frozen(dt)
	var l: Hero = game.leader()
	if power == "":
		return
	if worn_by != l:   # SWAP: the power goes to whoever you steer now
		_clear_look()
		_wear(l)
	if TIME.has(power):
		power_t -= dt
		if power_t <= 0:
			game.hud.say(NAMES[power], "ran out", 1.0)
			lose()
			return
	match power:
		"wing":
			if game.jump_held and not l.on_floor:
				l.vel.y = minf(maxf(l.vel.y, 5.0), 7.0)
				l.jumps_left = 0
				if int(t * 12) % 2 == 0:
					game.fx.burst(l.position, Color.WHITE, 1, 1.0, -1, 0.5)
		"propeller":
			if l.on_floor:
				prop_ready = true
				air_t = 0.0
			else:
				air_t += dt
			if not l.on_floor and game.jump_pressed and prop_ready and air_t > 0.1:   # not the jump off the ground
				prop_ready = false
				l.vel.y = 17.0
				l.jumps_left = 0
				l.spin()
				game.sfx("jump2")
				game.fx.burst(l.position, Color("ffb020"), 10, 4, 3)
			elif l.vel.y < -2.2 and game.jump_held:
				l.vel.y = -2.2   # float down slowly
		"vanish":
			_ghost_step(l, dt)
		"metal":
			l.jumps_left = 0
			if not l.on_floor:
				l.vel.y -= 14 * dt   # heavy
			if l.landed and l.vel.y == 0 and game.fx.shake < 0.1:
				game.fx.shake = 0.25
				game.sfx("slam", -8)
	_show(l)


## How the power looks on the hero (called every frame, after the hero's animation).
func _show(h: Hero) -> void:
	var k := 1.0
	if power == "mushroom":
		k = 1.45
	elif power == "mini":
		k = 0.55
	h.scale = h.scale.lerp(Vector3.ONE * k, 0.2)
	var tint := Color(1, 1, 1, 0)
	match power:
		"fire":
			tint = Color(1.0, 0.55, 0.35, 0.36)
			if int(t * 10) % 3 == 0 and h.visible:   # little embers floating up
				game.fx.burst(h.position + Vector3(randf_range(-0.3, 0.3), h.height * 0.9, randf_range(-0.3, 0.3)), Color("ff9a3a"), 1, 0.8, 2.5, 0.4)
		"ice":
			tint = Color(0.55, 0.85, 1.0, 0.3)
		"bomb":
			tint = Color(0.3, 0.42, 1.0, 0.32)
		"boomerang":
			tint = Color(0.4, 0.95, 0.5, 0.3)
		"thunder":
			tint = Color(0.72, 0.5, 1.0, 0.34)
			if int(t * 10) % 5 == 0 and h.visible:   # a crackle of sparks
				game.fx.burst(h.position + Vector3(randf_range(-0.4, 0.4), h.height * randf_range(0.3, 1.0), randf_range(-0.4, 0.4)), Color("fff27a"), 1, 0.9, 0, 0.2)
		"gold":
			tint = Color(1.0, 0.82, 0.2, 0.42)
			if int(t * 10) % 4 == 0 and h.visible:   # a golden twinkle
				game.fx.burst(h.position + Vector3(randf_range(-0.3, 0.3), h.height * randf_range(0.3, 1.0), randf_range(-0.3, 0.3)), Color("fff6c0"), 1, 0.5, 1.0, 0.3)
		"star":
			tint = Color.from_hsv(fmod(t * 2.5, 1.0), 0.7, 1.0, 0.38)
		"metal":   # bright shiny silver, with a glint now and then
			tint = Color(0.86, 0.9, 0.96, 0.72 + sin(t * 6) * 0.06)
			if int(t * 8) % 5 == 0 and h.visible:
				game.fx.burst(h.position + Vector3(randf_range(-0.3, 0.3), h.height * randf_range(0.3, 1.0), 0.3), Color("ffffff"), 1, 0.4, 1.0, 0.25)
		"vanish":
			tint = Color(0.45, 0.7, 1.0, 0.35)
			if h.sprite and h.flash_t <= 0:   # the paper picture: pale and see-through
				h.sprite.modulate = Color(0.75, 0.88, 1.0, 0.45 + sin(t * 5) * 0.08)
	overlay.metallic = 1.0 if power == "metal" else 0.0
	overlay.roughness = 0.15 if power == "metal" else 0.35
	overlay.albedo_color = tint
	if h.sprite:
		if tint.a > 0:
			var c := Color.WHITE.lerp(Color(tint.r, tint.g, tint.b), tint.a * 1.5)
			if h.flash_t <= 0 and power != "vanish":
				h.sprite.modulate = c
	if extra:
		if power == "propeller":
			var bl := extra.get_node_or_null("blades")
			if bl:
				bl.rotation.y += 0.6 if not h.on_floor else 0.2
		elif power == "wing":
			for w in extra.get_children():
				w.rotation.z = sin(t * (18 if not h.on_floor else 4)) * 0.35 * (1 if w.position.x > 0 else -1)


func _wear(h: Hero) -> void:
	worn_by = h
	if not base.has(h):
		base[h] = [h.hw, h.height]
	var b: Array = base[h]
	if power == "mini":
		h.hw = b[0] * 0.75
		h.height = b[1] * 0.55
	elif power == "mushroom":
		h.height = b[1] * 1.25
	if h.model:
		_set_overlay(h.model, overlay)
		if power == "vanish":
			_set_see_through(h.model, 0.55)
	# wings / propeller hat ride on the hero (both looks)
	var top := h.sprite_h * (0.92 if h.who != "mon" else 0.75)
	if power == "wing":
		extra = Node3D.new()
		h.add_child(extra)
		for s in [-1, 1]:
			var w := _wing(extra, Vector3(s * 0.26, h.height * 0.65, -0.18), s, 1.1)
			w.rotation.y = s * 0.3
	elif power == "propeller":
		extra = item_model("propeller") if Look.toy else _paper_extra("propeller")
		extra.position.y = top - 0.15
		extra.scale = Vector3.ONE * 0.8
		h.add_child(extra)


func _paper_extra(kind: String) -> Node3D:
	var n := Node3D.new()
	var s := Sprite3D.new()
	s.texture = load("res://art/pw_%s.png" % kind)
	s.pixel_size = 0.6 / s.texture.get_height()
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.position.y = 0.3
	n.add_child(s)
	return n


func _clear_look() -> void:
	if worn_by and is_instance_valid(worn_by):
		var h := worn_by
		if base.has(h):
			h.hw = base[h][0]
			h.height = base[h][1]
		h.scale = Vector3.ONE
		if h.model:
			_set_overlay(h.model, null)
			_set_see_through(h.model, 0.0)
		if h.sprite:
			h.sprite.modulate = Color.WHITE
	if extra and is_instance_valid(extra):
		extra.queue_free()
	extra = null
	worn_by = null


## BLUE CAP: how see-through the toy model is (0 = solid).
static func _set_see_through(n: Node, a: float) -> void:
	if n is GeometryInstance3D:
		n.transparency = a
	for c in n.get_children():
		_set_see_through(c, a)


## BLUE CAP: keep pushing into a wall and you walk right through it, to the first spot on the
## other side where you fit (with ground under you). Never into the middle of the blocks.
func _ghost_step(l: Hero, dt: float) -> void:
	var d: Vector3 = game._stick_dir()
	d.y = 0
	if not l.walls_hit or d.length() < 0.5:
		push_t = 0.0
		return
	push_t += dt
	if push_t < GHOST_PUSH:
		return
	push_t = 0.0
	# Go along the axis he's pushing hardest.
	var step := Vector3(signf(d.x), 0, 0) if absf(d.x) >= absf(d.z) else Vector3(0, 0, signf(d.z))
	for k in range(1, GHOST_WALL + 2):
		var p := l.position + step * float(k)
		if level.box_hit(p, l.hw, l.height) != null:
			continue
		var g := level.ground_below(p.x, p.z, p.y + 0.2)
		if g < -50 or p.y - g > 6.0:
			continue   # no floor over there: stay put
		game.fx.burst(l.position + Vector3(0, 0.8, 0), Color("8fc2ff"), 10, 3, 3, 0.6)
		l.position = p
		l.vel.x = 0
		l.vel.z = 0
		game.fx.burst(p + Vector3(0, 0.8, 0), Color("8fc2ff"), 10, 3, 3, 0.6)
		game.fx.text(p + Vector3(0, 2.2, 0.3), "WHOOSH!", Color("8fc2ff"), 44, 0.8)
		game.sfx("swap", -4)
		return


static func _set_overlay(n: Node, m: Material) -> void:
	if n is GeometryInstance3D:
		n.material_overlay = m
	for c in n.get_children():
		_set_overlay(c, m)


## The power's name and time left (a shrinking ring), under the hearts.
func draw_hud(hud) -> void:
	if power == "":
		return
	var c := Vector2(hud.size.x - 150, 120)
	var col: Color = COLORS[power]
	hud.draw_circle(c, 34, Color(0.08, 0.1, 0.2, 0.7))
	if TIME.has(power):
		var f := clampf(power_t / (TIME[power] * Workshop.time_mult(game)), 0, 1)
		hud.draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * f, 40, col, 7, true)
	else:
		hud.draw_arc(c, 30, 0, TAU, 40, col, 4, true)
	hud.fit(hud.img("pw_" + power), Rect2(c - Vector2(22, 22), Vector2(44, 44)))
	hud.txt(NAMES[power], Vector2(c.x - 110, c.y + 58), 20, col.lightened(0.3), HORIZONTAL_ALIGNMENT_CENTER, 220, 6)
