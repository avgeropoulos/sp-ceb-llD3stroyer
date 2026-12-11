class_name PartyPoppers
extends Node3D
## PARTY POPPERS (PARTY TOWN): a giant striped party popper with a string to pull. It never moves.
##   * you:      touch it: POP! Its paper top flies up and a ring of confetti spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to load up again (red light).
##   * bad guys: every one the confetti reaches takes DMG, gets a BALLOON tied on and FLOATS UP into
##               the air for STUN s (it can't hurt you meanwhile), then drifts back down, and pays PAY coin.
##   * PARTY KRAG (his party hall has 4): confetti that reaches him (foes.gd `popper_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the PARTY CAKE (a popper by a birthday cake): HOME_PAY coins a pop,
##     HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the confetti goes
const BOSS_RING := 9.0         # ... the ones in PARTY KRAG's party hall
const SPEED := 16.0            # how fast the confetti spreads (blocks a second)
const STUN := 3.0
const FLOAT_UP := 2.2           # how high a bad guy floats on its balloon
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var bangs := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var reloads := 0
var home_fun := false
var home_paid := 0
var floaters: Array = []        # {foe, t, y, up, node}: bad guys floating on a balloon right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.popper_spots:
		add(p, RING)


## The PARTY CAKE at home: a flat free spot near the house. [where it stands] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-23, 12), Vector2i(24, -8), Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-16, 22), Vector2i(16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5:
			continue
		var ok := true
		for a: Vector3 in avoid:
			if p.distance_to(a) < 8.0:
				ok = false
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var q := p + Vector3(dx, 0, dz)
				if ok and (not Bunny._free(lv, q) or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 2, floori(q.z)) != Level.AIR or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 3, floori(q.z)) != Level.AIR):
					ok = false
		if ok:
			return [p]
	return []


func add(p: Vector3, ring: float) -> Dictionary:
	var P := Toys
	var b := {"pos": p, "ring": ring, "state": "ready", "t": 0.0, "rad": 0.0, "hit": [], "boss": false, "echo": 0}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	var body := Node3D.new()   # the popper: a striped cone pointing up, on a little stand, with a pull string
	node.add_child(body)
	P.part(body, P.cyl(0.5, 0.56, 0.12, 14), Vector3(0, 0.06, 0), Color("5ab8ff"))
	P.part(body, P.cyl(0.46, 0.14, 1.0, 14), Vector3(0, 0.62, 0), Color("ff5aa8"))
	for k in 3:   # gold stripes round the cone
		var rr := 0.2 + k * 0.1
		P.part(body, P.cyl(rr + 0.02, rr + 0.02, 0.08, 14), Vector3(0, 0.3 + k * 0.28, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.015, 0.015, 0.45, 4), Vector3(0.12, 0.25, 0.16), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.07, 0.07, 0.03, 10), Vector3(0.12, 0.02, 0.16), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.bake(body)
	var disc := Node3D.new()   # the paper top: it flies up when it pops
	node.add_child(disc)
	disc.position = Vector3(0, 1.15, 0)
	P.part(disc, P.cyl(0.48, 0.48, 0.08, 14), Vector3.ZERO, Color("fdfdf4"))
	for k in 4:
		var a := k * TAU / 4.0
		P.part(disc, P.sph(0.07), Vector3(cos(a) * 0.25, 0.05, sin(a) * 0.25), Color(["ff5aa8", "ffd23a", "5ab8ff", "5ef08a"][k]), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the PARTY CAKE: a two-layer birthday cake with candles, next to the popper
		var cake := Node3D.new()
		node.add_child(cake)
		P.part(cake, P.cyl(0.55, 0.55, 0.4, 16), Vector3(1.4, 0.2, 0.2), Color("f0c890"))
		P.part(cake, P.cyl(0.57, 0.57, 0.08, 16), Vector3(1.4, 0.42, 0.2), Color("ff9fc0"))
		P.part(cake, P.cyl(0.36, 0.36, 0.3, 16), Vector3(1.4, 0.6, 0.2), Color("f0c890"))
		P.part(cake, P.cyl(0.38, 0.38, 0.07, 16), Vector3(1.4, 0.77, 0.2), Color("fdfdf4"))
		for k in 3:
			var a := k * TAU / 3.0
			var at := Vector3(1.4 + cos(a) * 0.18, 0.9, 0.2 + sin(a) * 0.18)
			P.part(cake, P.cyl(0.025, 0.025, 0.2, 6), at, Color(["5ab8ff", "ffd23a", "5ef08a"][k]), Vector3.ONE, Vector3.ZERO, false)
			P.part(cake, P.sph(0.04), at + Vector3(0, 0.14, 0), Color("ffb020"), Vector3(1, 1.5, 1), Vector3.ZERO, false, 1.0)
		P.bake(cake)
	var wave := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 6
	wave.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("ff5aa8")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.1), Vector3(-0.36, 0.14, 0.36), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(-0.36, 0.14, 0.36), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this popper's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.popper_far(game)


## Pull its string: POP! The tests call it too.
func bang(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	bangs += 1
	b.echo = Workshop.popper_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.cake_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.cake_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "HAPPY PARTY! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ff5aa8"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "POP!", Color("ff5aa8"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("break", -2)
		game.sfx("item", -8)
	for c: String in ["ff5aa8", "ffd23a", "5ab8ff", "5ef08a"]:
		game.fx.burst((b.pos as Vector3) + Vector3(0, 1.6, 0), Color(c), 6, 5, 5)


func _reach_foes(b: Dictionary) -> void:
	var p0: Vector3 = b.pos
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - p0.y) > 3.0 + (f.height if f.is_boss else 0.0):
			continue
		if Vector2(f.position.x - p0.x, f.position.z - p0.z).length() > float(b.rad) + f.hw:
			continue
		if f.is_boss:
			if f.kind == "partykrag" and not b.boss and f.popper_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.popper_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.popper_stun(game))
			_float_up(f, STUN + Workshop.popper_stun(game))
		var pay: int = PAY + Workshop.popper_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "WHEEE!", Color("ff5aa8"), 48, 0.8)


## Tie a balloon on a bad guy for `t` s: it floats up into the air, then drifts back down.
func _float_up(f, t: float) -> void:
	for d: Dictionary in floaters:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the balloon on its string
	add_child(n)
	var c := Color(["ff5aa8", "ffd23a", "5ab8ff", "5ef08a"][f.get_instance_id() % 4])
	Toys.part(n, Toys.cyl(0.01, 0.01, 0.9, 4), Vector3(0, 0.45, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	Toys.part(n, Toys.sph(0.34), Vector3(0, 1.2, 0), c, Vector3(1, 1.15, 1))
	Toys.part(n, Toys.sph(0.07), Vector3(-0.1, 1.36, 0.24), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	Toys.bake(n)
	n.global_position = f.global_position + Vector3(0, f.height, 0)
	floaters.append({"foe": f, "t": t, "y": f.position.y, "up": 0.0, "node": n})


func _floaters_step(dt: float) -> void:
	for i in range(floaters.size() - 1, -1, -1):
		var d: Dictionary = floaters[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			if is_instance_valid(f) and f.dying < 0:
				f.position.y = float(d.y)
			(d.node as Node3D).queue_free()
			floaters.remove_at(i)
			continue
		d.up = minf(float(d.up) + dt * 3.0, FLOAT_UP)
		var h := float(d.up) * minf(1.0, float(d.t) / 0.6)   # floats up, and drifts down at the end
		f.position.y = float(d.y) + h + sin(float(d.t) * 4.0) * 0.08
		(d.node as Node3D).global_position = f.global_position + Vector3(0, f.height, 0)
		(d.node as Node3D).rotation.z = sin(float(d.t) * 3.0) * 0.15


func step(dt: float) -> void:
	if not floaters.is_empty():
		_floaters_step(dt)
	if list.is_empty():
		return
	var l = game.leader()
	for b: Dictionary in list:
		match b.state:
			"ready":
				var p0: Vector3 = b.pos
				if absf(l.position.y - p0.y) > 1.6:
					continue
				if Vector2(l.position.x - p0.x, l.position.z - p0.z).length() < R + l.hw:
					bang(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).position.y = 1.15 + minf(float(b.t) * 8.0, 0.7)
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE POP: it pops again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.15 + 0.7 * exp(-float(b.t) * 3.0)
				if float(b.t) >= COOL - Workshop.popper_cool(game):
					b.state = "ready"
					reloads += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
