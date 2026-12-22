class_name PopcornMachines
extends Node3D
## POPCORN MACHINES (POPCORN PALACE): an old-style red popcorn machine with a glass box full of popcorn, on a round white mat with a red middle and a gold edge. It never moves away.
##   * you:      touch it: POP-POP-POP! The popcorn hops and tumbles and a big ring of flying popcorn spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the popcorn reaches takes DMG and gets BUTTERED (shiny popcorn stuck on its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * POPCORN KRAG (his palace has 4): a pop that reaches him (foes.gd `poppity_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the POPCORN MACHINE (with a striped tub of popcorn and a blue soda cup):
##     HOME_PAY coins a pop, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in POPCORN KRAG's palace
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
var kernelbursts := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var buttery: Array = []        # {foe, t, node}: buttered bad guys with shiny popcorn stuck on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.poppity_spots:
		add(p, RING)


## The POPCORN MACHINE at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # an old-style red popcorn machine on a little cart: gold trim, white stripes, four wheels, a glass box with gold corners, a silver kettle inside and a red roof with a bulb sign
	node.add_child(body)
	P.part(body, P.box(Vector3(0.62, 0.36, 0.5)), Vector3(0, 0.32, 0), Color("e8413b"))
	for k in 3:
		P.part(body, P.box(Vector3(0.08, 0.3, 0.01)), Vector3(-0.2 + k * 0.2, 0.32, 0.252), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.box(Vector3(0.66, 0.04, 0.54)), Vector3(0, 0.15, 0), Color("ffc83a"))
	P.part(body, P.box(Vector3(0.66, 0.04, 0.54)), Vector3(0, 0.5, 0), Color("ffc83a"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(body, P.cyl(0.08, 0.08, 0.05, 14), Vector3(sx * 0.34, 0.08, sz * 0.17), Color("2a2a34"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.part(body, P.cyl(0.03, 0.03, 0.06, 8), Vector3(sx * 0.345, 0.08, sz * 0.17), Color("ffc83a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	P.part(body, P.box(Vector3(0.6, 0.03, 0.46)), Vector3(0, 0.535, 0), Color("b02a34"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(body, P.box(Vector3(0.04, 0.56, 0.04)), Vector3(sx * 0.29, 0.83, sz * 0.22), Color("ffc83a"))
	for gl in [[-0.13, 0.86, 0.6, 0.3], [-0.04, 0.8, 0.6, 0.18]]:   # shiny streaks on the glass
		P.part(body, P.box(Vector3(0.025, gl[3], 0.005)), Vector3(gl[0], gl[1], 0.224), Color("eaf6ff"), Vector3.ONE, Vector3(0, 0, gl[2]), false, 0.5)
		P.part(body, P.box(Vector3(0.005, gl[3], 0.025)), Vector3(0.292, gl[1], gl[0]), Color("eaf6ff"), Vector3.ONE, Vector3(gl[2], 0, 0), false, 0.5)
	P.part(body, P.box(Vector3(0.02, 0.07, 0.02)), Vector3(0, 1.07, 0), Color("aab4c4"))
	P.part(body, P.cyl(0.1, 0.075, 0.1, 14), Vector3(0, 0.99, 0), Color("c8ccd4"), Vector3.ONE, Vector3(0, 0, 0.3))
	for k in 4:
		P.part(body, P.sph(0.03), Vector3(0.05 + k * 0.025, 1.04 - k * 0.025, -0.03 + (k % 2) * 0.05), Color("fff0c0"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.box(Vector3(0.7, 0.03, 0.56)), Vector3(0, 1.115, 0), Color("ffc83a"))
	P.part(body, P.box(Vector3(0.68, 0.08, 0.54)), Vector3(0, 1.17, 0), Color("e8413b"))
	P.part(body, P.box(Vector3(0.5, 0.15, 0.06)), Vector3(0, 1.285, 0), Color("ffd23a"))
	for k in 5:
		P.part(body, P.sph(0.022), Vector3(-0.2 + k * 0.1, 1.335, 0.035), Color("fff4c8"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		P.part(body, P.sph(0.022), Vector3(-0.2 + k * 0.1, 1.235, 0.035), Color("fff4c8"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	P.part(body, P.sph(0.045), Vector3(0, 1.285, 0.035), Color("e8413b"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
	P.part(body, P.sph(0.04), Vector3(0, 1.4, 0), Color("ffc83a"))
	P.part(body, P.cyl(0.022, 0.022, 0.1, 8), Vector3(0.36, 0.38, 0), Color("ffc83a"), Vector3.ONE, Vector3(0, 0, PI / 2))
	P.part(body, P.box(Vector3(0.02, 0.12, 0.02)), Vector3(0.41, 0.33, 0), Color("ffc83a"))
	P.part(body, P.sph(0.032), Vector3(0.41, 0.27, 0), Color("e8413b"))
	P.bake(body)
	var disc := Node3D.new()   # a heap of fluffy popcorn in the glass box: it hops and tumbles when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 0.56, 0)
	for k in 24:
		var pa := k * 2.4
		var pr := 0.03 + (k % 4) * 0.055
		var py := 0.05 + (0.21 - pr) * 0.75 + (k % 3) * 0.025
		P.part(disc, P.sph(0.05), Vector3(cos(pa) * pr, py, sin(pa) * pr * 0.8), Color("ffe27a" if k % 4 == 1 else "fff0c0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
		P.part(disc, P.sph(0.03), Vector3(cos(pa) * pr + 0.025, py + 0.025, sin(pa) * pr * 0.8 + 0.01), Color("fff8dc"), Vector3.ONE, Vector3.ZERO, false)
	for q in [[-0.12, 0.3, 0.05], [0.1, 0.27, -0.06], [0.02, 0.36, 0.08]]:   # pieces popping up in the air
		P.part(disc, P.sph(0.04), Vector3(q[0], q[1], q[2]), Color("fff0c0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
	P.bake(disc)
	if home_fun:   # the POPCORN MACHINE at home: a red and white striped tub of popcorn and a big blue soda cup with a straw
		var hf := Node3D.new()
		node.add_child(hf)
		P.part(hf, P.cyl(0.16, 0.12, 0.34, 16), Vector3(1.45, 0.17, 0.25), Color("fdfdf4"))
		for k in 6:
			var ta := k * TAU / 6.0
			P.part(hf, P.box(Vector3(0.07, 0.345, 0.02)), Vector3(1.45 + cos(ta) * 0.148, 0.17, 0.25 + sin(ta) * 0.148), Color("e8413b"), Vector3.ONE, Vector3(0.12, PI / 2 - ta, 0), false)
		for k in 10:
			var pa := k * 2.4
			var pr := 0.02 + (k % 3) * 0.055
			P.part(hf, P.sph(0.05), Vector3(1.45 + cos(pa) * pr, 0.36 + (0.13 - pr) * 0.5 + (k % 2) * 0.02, 0.25 + sin(pa) * pr), Color("ffe27a" if k % 4 == 2 else "fff0c0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
		P.part(hf, P.cyl(0.12, 0.09, 0.4, 14), Vector3(1.45, 0.2, -0.3), Color("3a8ae8"))
		P.part(hf, P.cyl(0.113, 0.103, 0.08, 14), Vector3(1.45, 0.24, -0.3), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(hf, P.cyl(0.13, 0.13, 0.03, 14), Vector3(1.45, 0.415, -0.3), Color("fdfdf4"))
		P.part(hf, P.cyl(0.016, 0.016, 0.28, 8), Vector3(1.48, 0.54, -0.3), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -0.25))
		P.bake(hf)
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
	mat.albedo_color = Color("ffe27a")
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


## How far this popcorn machine's popcorn flies.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.poppity_far(game)


## Pop it: POP-POP-POP! The tests call it too.
func kernelburst(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	kernelbursts += 1
	b.echo = Workshop.poppity_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.kettle_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.kettle_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "POPCORN PARTY! +%d" % win, Color("e8413b"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffe27a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "POP-POP-POP!", Color("e8413b"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("jump2", -4)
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
			if f.kind == "popcornkrag" and not b.boss and f.poppity_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.poppity_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.poppity_stun(game))
			_butteryup(f, STUN + Workshop.poppity_stun(game))
		var pay: int = PAY + Workshop.poppity_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "BUTTERED!", Color("e8413b"), 48, 0.8)


## BUTTER a bad guy for `t` s: shiny buttery popcorn sticks on its head, then it falls off.
func _butteryup(f, t: float) -> void:
	for d: Dictionary in buttery:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # shiny buttery popcorn stuck on its head (fluffy cream puffs with yellow butter drops), sized to it
	add_child(n)
	var P := Toys
	var pc := [[0.0, 0.1, 0.0, 0.08], [0.09, 0.05, 0.04, 0.065], [-0.08, 0.05, 0.05, 0.065], [0.03, 0.04, -0.09, 0.06], [-0.05, 0.16, -0.02, 0.055]]
	for q in pc:
		P.part(n, P.sph(q[3]), Vector3(q[0], f.height + q[1], q[2]), Color("fff0c0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
		P.part(n, P.sph(q[3] * 0.7), Vector3(q[0] + q[3] * 0.5, f.height + q[1] + q[3] * 0.4, q[2] + q[3] * 0.3), Color("fff8dc"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		var da := k * TAU / 3.0 + 0.5
		P.part(n, P.sph(0.032), Vector3(cos(da) * 0.075, f.height + 0.13, sin(da) * 0.075), Color("ffd23a"), Vector3(1, 0.7, 1), Vector3.ZERO, false, 0.4)
	P.bake(n)
	buttery.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _buttery_step(dt: float) -> void:
	for i in range(buttery.size() - 1, -1, -1):
		var d: Dictionary = buttery[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			buttery.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not buttery.is_empty():
		_buttery_step(dt)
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
					kernelburst(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 9.0   # the popcorn tumbles round in the glass box
				(b.disc as Node3D).position.y = 0.56 + 0.09 * absf(sin(float(b.t) * 20.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # EXTRA POP: it pops again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 0.56
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.poppity_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
