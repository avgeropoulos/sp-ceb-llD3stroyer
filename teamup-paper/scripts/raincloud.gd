class_name RainClouds
extends Node3D
## RAIN CLOUDS (RAINY DAY TOWN): a fluffy grey rain cloud with a happy face, floating over a little yellow pole on a blue puddle. It never moves away.
##   * you:      touch it: PITTER-PATTER SPLASH! The cloud wiggles and a big ring of rain spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the rain reaches takes DMG and gets DRENCHED (a tiny rain cloud rains over its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * STORM KRAG (his rainy street has 4): rain that reaches him (foes.gd `drizzle_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the RAIN CLOUD (with a pair of yellow rain boots and a rubber duck):
##     HOME_PAY coins a poke, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in STORM KRAG's rainy street
const SPEED := 16.0            # how fast the ring spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var pitterpats := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var drenched: Array = []        # {foe, t, node}: drenched bad guys with a tiny rain cloud raining over their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.drizzle_spots:
		add(p, RING)


## The RAIN CLOUD at home: a flat free spot near the house. [where it stands] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-23, 12), Vector2i(24, -8), Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-16, 22), Vector2i(16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42), Vector2i(18, 44), Vector2i(-18, 44), Vector2i(30, 42), Vector2i(-30, 42), Vector2i(50, 22), Vector2i(-50, 22), Vector2i(52, -8), Vector2i(-52, -8), Vector2i(42, 34), Vector2i(-42, 34), Vector2i(0, 48), Vector2i(12, 50), Vector2i(-12, 50), Vector2i(-26, -14), Vector2i(30, -16)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var p := _home_ok(lv, x, z, s.y, avoid, false)
		if p.y > -50:
			return [p]
	# the yard is full: look round in rings further out, under open sky, away from the castle, the mine
	# and the buildings
	for r in range(20, 92, 2):
		for k in 64:
			var a := k * TAU / 64.0
			var p := _home_ok(lv, int(s.x + cos(a) * r), int(s.z + sin(a) * r), s.y, avoid, true)
			if p.y > -50:
				return [p]
	return []


## A free flat spot at (x, z) for it at home, or y = -99. `open` also wants open sky over it and keeps
## clear of the castle, the mine and the buildings round the yard.
static func _home_ok(lv: Level, x: int, z: int, gy: float, avoid: Array, open: bool) -> Vector3:
	var no := Vector3(0, -99, 0)
	if open:
		for rc: Rect2i in [Level.CASTLE, Level.ARCADE_SPOT, Level.WORKSHOP_SPOT, Level.GARDEN_SPOT, Level.BOSS_SPOT, Level.TROPHY_SPOT]:
			if rc.grow(4).has_point(Vector2i(x, z)):
				return no
		if Vector2(x - Level.MINE.x, z - Level.MINE.z).length() < 12.0:
			return no
	var g := lv.ground_below(x + 0.5, z + 0.5, gy + 3.0)
	var p := Vector3(x + 0.5, g, z + 0.5)
	if g < -50 or absf(g - gy) > 2.5:
		return no
	for a: Vector3 in avoid:
		if p.distance_to(a) < 8.0:
			return no
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var q := p + Vector3(dx, 0, dz)
			if not Bunny._free(lv, q):
				return no
			for up in (range(2, 9) if open else [2, 3]):
				if lv.get_cell(floori(q.x), floori(q.y + 0.1) + up, floori(q.z)) != Level.AIR:
					return no
	return p


func add(p: Vector3, ring: float) -> Dictionary:
	var P := Toys
	var b := {"pos": p, "ring": ring, "state": "ready", "t": 0.0, "rad": 0.0, "hit": [], "boss": false, "echo": 0}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	var body := Node3D.new()   # a little yellow pole on a round grey base with a blue puddle on it (the fluffy rain cloud floats on top)
	node.add_child(body)
	P.part(body, P.cyl(0.6, 0.64, 0.1, 24), Vector3(0, 0.05, 0), Color("8a9ab8"))
	P.part(body, P.cyl(0.44, 0.44, 0.02, 24), Vector3(0, 0.11, 0), Color("6ab8f4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.36, 0.36, 0.01, 24), Vector3(0, 0.122, 0), Color("4aa0e8"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.sph(0.035), Vector3(0.2, 0.125, 0.18), Color("ffffff"), Vector3(1, 0.3, 1), Vector3.ZERO, false)
	P.part(body, P.cyl(0.04, 0.05, 0.95, 10), Vector3(0, 0.6, 0), Color("ffd23a"))
	P.part(body, P.cyl(0.09, 0.11, 0.06, 12), Vector3(0, 0.15, 0), Color("ffd23a"))
	P.bake(body)
	var disc := Node3D.new()   # the fluffy grey rain cloud with a happy face and blue raindrops under it: it wiggles and bobs when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 1.25, 0)
	var puffs := [[0.0, 0.05, 0.0, 0.3], [-0.3, -0.04, 0.0, 0.22], [0.3, -0.04, 0.0, 0.23], [-0.15, 0.2, -0.04, 0.2], [0.15, 0.19, -0.06, 0.21], [0.0, 0.0, -0.2, 0.25], [-0.42, -0.08, -0.06, 0.15], [0.43, -0.09, -0.05, 0.14]]
	for pf in puffs:
		P.part(disc, P.sph(pf[3]), Vector3(pf[0], pf[1], pf[2]), Color("c4ccd8"))
	P.part(disc, P.sph(0.4), Vector3(0, -0.12, -0.04), Color("98a4b8"), Vector3(1.25, 0.35, 0.75))
	for sx in [-1.0, 1.0]:
		P.part(disc, P.sph(0.045), Vector3(sx * 0.09, 0.07, 0.28), Color("23233a"), Vector3(1, 1.25, 0.5), Vector3.ZERO, false)
		P.part(disc, P.sph(0.015), Vector3(sx * 0.09 - 0.012, 0.09, 0.3), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(disc, P.sph(0.04), Vector3(sx * 0.18, -0.01, 0.25), Color("ff9ab8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
	for k in 5:
		var sa := -0.6 + k * 0.3
		P.part(disc, P.sph(0.017), Vector3(sin(sa) * 0.07, -0.02 - cos(sa) * 0.03, 0.296), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	var drops := [[-0.3, -0.32, 0.05], [-0.16, -0.46, -0.08], [0.17, -0.36, 0.06], [0.32, -0.5, -0.04], [-0.06, -0.58, 0.12], [0.08, -0.3, -0.16]]
	for dr in drops:
		P.part(disc, P.sph(0.04), Vector3(dr[0], dr[1], dr[2]), Color("4aa8ff"), Vector3(0.7, 1.4, 0.7))
	P.bake(disc)
	if home_fun:   # the RAIN CLOUD at home: a pair of yellow rain boots and a rubber duck
		var bk := Node3D.new()
		node.add_child(bk)
		for sx in [-1.0, 1.0]:
			P.part(bk, P.box(Vector3(0.15, 0.1, 0.28)), Vector3(1.45 + sx * 0.11, 0.05, 0.32), Color("ffd23a"))
			P.part(bk, P.cyl(0.085, 0.085, 0.32, 12), Vector3(1.45 + sx * 0.11, 0.26, 0.24), Color("ffd23a"))
			P.part(bk, P.cyl(0.09, 0.09, 0.04, 12), Vector3(1.45 + sx * 0.11, 0.41, 0.24), Color("e8413b"))
		P.part(bk, P.sph(0.16), Vector3(1.45, 0.13, -0.35), Color("ffd23a"), Vector3(1.2, 0.8, 1))
		P.part(bk, P.sph(0.1), Vector3(1.52, 0.3, -0.35), Color("ffd23a"))
		P.part(bk, P.sph(0.045), Vector3(1.63, 0.28, -0.35), Color("ff8a2a"), Vector3(1.4, 0.6, 1))
		for sz in [-1.0, 1.0]:
			P.part(bk, P.sph(0.018), Vector3(1.57, 0.33, -0.35 + sz * 0.06), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(bk, P.sph(0.06), Vector3(1.29, 0.22, -0.35), Color("ffd23a"), Vector3(1, 0.7, 0.8))
		P.bake(bk)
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
	mat.albedo_color = Color("8ad0ff")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.1), Vector3(-0.42, 0.14, 0.42), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(-0.42, 0.14, 0.42), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this rain cloud's rain goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.drizzle_far(game)


## Poke it: PITTER-PATTER SPLASH! The tests call it too.
func pitterpat(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	pitterpats += 1
	b.echo = Workshop.drizzle_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.puddle_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.puddle_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SPLISHY SPLASHY! +%d" % win, Color("3a8ae8"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("8ad0ff"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "PITTER-PATTER SPLASH!", Color("3a8ae8"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("thunder", -12)
		game.sfx("coin", -10)
	for c: String in ["fdfdf4", "3a8ae8", "fdfdf4", "e8413b", "fdfdf4"]:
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
			if f.kind == "stormkrag" and not b.boss and f.drizzle_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.drizzle_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.drizzle_stun(game))
			_drenchedup(f, STUN + Workshop.drizzle_stun(game))
		var pay: int = PAY + Workshop.drizzle_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "DRENCHED!", Color("3a8ae8"), 48, 0.8)


## DRENCH a bad guy for `t` s: a tiny rain cloud rains over its head, then it drifts away.
func _drenchedup(f, t: float) -> void:
	for d: Dictionary in drenched:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a tiny grey rain cloud over its head with blue raindrops falling under it, sized to it
	add_child(n)
	var P := Toys
	for k in 3:
		P.part(n, P.sph(0.1 + (k % 2) * 0.03), Vector3(-0.12 + k * 0.12, f.height + 0.42 + (k % 2) * 0.04, 0), Color("aab4c4"))
	P.part(n, P.sph(0.09), Vector3(0.0, f.height + 0.5, -0.06), Color("c8d0dc"))
	for k in 3:
		P.part(n, P.sph(0.03), Vector3(-0.1 + k * 0.1, f.height + 0.2 + (k % 2) * 0.07, 0), Color("4aa8ff"), Vector3(0.7, 1.4, 0.7), Vector3.ZERO, false)
	P.bake(n)
	drenched.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _drenched_step(dt: float) -> void:
	for i in range(drenched.size() - 1, -1, -1):
		var d: Dictionary = drenched[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			drenched.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not drenched.is_empty():
		_drenched_step(dt)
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
					pitterpat(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = sin(float(b.t) * 20.0) * 0.3   # the cloud wiggles while it rains
				(b.disc as Node3D).position.y = 1.25 + 0.06 * sin(float(b.t) * 30.0)
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE DRIZZLE: it rains again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.25
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.drizzle_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
