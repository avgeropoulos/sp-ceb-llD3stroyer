class_name SpaghettiPots
extends Node3D
## SPAGHETTI POTS (NOODLE TOWN): a big bubbling red spaghetti pot on a red and white checked picnic cloth. It never moves away.
##   * you:      touch it: SLURP-SPLOOSH! The noodles hop and twirl and a big ring of flying noodles spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the noodles reach takes DMG and gets NOODLED (a little pile of spaghetti on its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * NOODLE KRAG (his pasta palace has 4): a slurp that reaches him (foes.gd `noodly_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the SPAGHETTI POT (with a wedge of cheese and a tomato):
##     HOME_PAY coins a slurp, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in NOODLE KRAG's pasta palace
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
var noodleslurps := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var noodled: Array = []        # {foe, t, node}: noodled bad guys with a little pile of spaghetti on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.noodly_spots:
		add(p, RING)


## The SPAGHETTI POT at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a big red spaghetti pot with a shiny silver rim and handles on a stove ring with little blue flames, noodles hanging over the edge and a wooden spoon
	node.add_child(body)
	P.part(body, P.cyl(0.4, 0.44, 0.12, 20), Vector3(0, 0.06, 0), Color("3a3f4a"))
	for k in 8:
		var fa := k * TAU / 8.0
		P.part(body, P.cyl(0.0, 0.045, 0.12, 8), Vector3(cos(fa) * 0.3, 0.17, sin(fa) * 0.3), Color("5ab8ff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	P.part(body, P.cyl(0.36, 0.33, 0.62, 24), Vector3(0, 0.43, 0), Color("e8413b"))
	P.part(body, P.cyl(0.335, 0.335, 0.04, 24), Vector3(0, 0.14, 0), Color("dce4ee"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.39, 0.39, 0.06, 24), Vector3(0, 0.74, 0), Color("dce4ee"))
	for k in 6:
		var da := k * TAU / 6.0 + 0.5
		P.part(body, P.sph(0.045), Vector3(cos(da) * 0.345, 0.38 + (k % 2) * 0.14, sin(da) * 0.345), Color("fdfdf4"), Vector3(1, 1, 0.4), Vector3(0, -da + PI / 2, 0), false)
	for sx in [-1.0, 1.0]:
		P.part(body, P.box(Vector3(0.14, 0.05, 0.2)), Vector3(sx * 0.42, 0.64, 0), Color("dce4ee"))
		P.part(body, P.box(Vector3(0.05, 0.1, 0.2)), Vector3(sx * 0.48, 0.6, 0), Color("dce4ee"))
	for k in 7:
		var ha := k * TAU / 7.0 + 0.2
		P.part(body, P.cap(0.022, 0.14 + (k % 3) * 0.05), Vector3(cos(ha) * 0.385, 0.68 - (k % 3) * 0.025, sin(ha) * 0.385), Color("f2d27a"), Vector3.ONE, Vector3(0, 0, 0.15 if k % 2 == 0 else -0.15), false)
	P.part(body, P.cyl(0.025, 0.025, 0.6, 8), Vector3(0.2, 0.98, -0.12), Color("c98a4a"), Vector3.ONE, Vector3(0.25, 0, -0.45))
	P.part(body, P.sph(0.07), Vector3(0.33, 1.27, -0.04), Color("c98a4a"), Vector3(1, 1.4, 0.5), Vector3(0.25, 0, -0.45))
	P.bake(body)
	var disc := Node3D.new()   # a big heap of spaghetti with tomato sauce, three meatballs and steamy bubbles: it hops and twirls when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 0.78, 0)
	P.part(disc, P.sph(0.33), Vector3(0, 0.02, 0), Color("f2d27a"), Vector3(1, 0.42, 1))
	for k in 10:
		var sa := k * 2.4
		var sr := 0.1 + (k % 3) * 0.07
		P.part(disc, P.cap(0.018, 0.2), Vector3(cos(sa) * sr, 0.12 - sr * 0.3, sin(sa) * sr), Color("e0b44a"), Vector3.ONE, Vector3(0, -sa - PI / 2, PI / 2 - 0.25), false)
	P.part(disc, P.sph(0.15), Vector3(0, 0.13, 0), Color("e8413b"), Vector3(1, 0.4, 1))
	var mb := [[0.0, 0.2, 0.0, 0.08], [0.17, 0.12, 0.08, 0.065], [-0.15, 0.12, 0.1, 0.065]]
	for q in mb:
		P.part(disc, P.sph(q[3]), Vector3(q[0], q[1], q[2]), Color("8a4a2a"))
	P.part(disc, P.sph(0.035), Vector3(0.02, 0.29, 0.0), Color("4aa83a"), Vector3(1.4, 0.4, 0.8), Vector3(0, 0.5, 0), false)
	var bb := [[-0.12, 0.34, -0.1, 0.06], [0.1, 0.44, -0.05, 0.05], [-0.03, 0.55, -0.08, 0.04], [0.16, 0.3, -0.16, 0.045]]
	for s in bb:
		P.part(disc, P.sph(s[3]), Vector3(s[0], s[1], s[2]), Color("f4f8ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
	P.bake(disc)
	if home_fun:   # the SPAGHETTI POT at home: a big yellow wedge of holey cheese and a red tomato with a green top
		var hf := Node3D.new()
		node.add_child(hf)
		P.part(hf, P.cyl(0.24, 0.24, 0.24, 3), Vector3(1.45, 0.12, 0.25), Color("ffd23a"), Vector3.ONE, Vector3(0, 0.3, 0))
		for k in 3:
			P.part(hf, P.sph(0.035), Vector3(1.38 + k * 0.08, 0.08 + (k % 2) * 0.08, 0.37), Color("e0a82a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
		P.part(hf, P.sph(0.16), Vector3(1.45, 0.15, -0.3), Color("e8413b"), Vector3(1, 0.85, 1))
		for k in 5:
			var la := k * TAU / 5.0
			P.part(hf, P.sph(0.05), Vector3(1.45 + cos(la) * 0.05, 0.28, -0.3 + sin(la) * 0.05), Color("4aa83a"), Vector3(1.4, 0.3, 0.6), Vector3(0, -la, 0), false)
		P.part(hf, P.cyl(0.012, 0.015, 0.06, 6), Vector3(1.45, 0.31, -0.3), Color("3f8a2a"))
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
	mat.albedo_color = Color("ffd86a")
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


## How far this spaghetti pot's noodles fly.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.noodly_far(game)


## Slurp it: SLURP-SPLOOSH! The tests call it too.
func noodleslurp(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	noodleslurps += 1
	b.echo = Workshop.noodly_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.linguine_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.linguine_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "YUMMY NOODLES! +%d" % win, Color("e8502a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd86a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SLURP-SPLOOSH!", Color("e8502a"), 56, 1.0)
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
			if f.kind == "noodlekrag" and not b.boss and f.noodly_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.noodly_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.noodly_stun(game))
			_noodledup(f, STUN + Workshop.noodly_stun(game))
		var pay: int = PAY + Workshop.noodly_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "NOODLED!", Color("e8502a"), 48, 0.8)


## NOODLE a bad guy for `t` s: a little pile of spaghetti with a meatball sits on its head, then it slides off.
func _noodledup(f, t: float) -> void:
	for d: Dictionary in noodled:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a little pile of spaghetti on its head (a yellow heap, noodles hanging down, red sauce and a tiny meatball), sized to it
	add_child(n)
	var P := Toys
	P.part(n, P.sph(0.15), Vector3(0, f.height + 0.04, 0), Color("f2d27a"), Vector3(1, 0.45, 1))
	for k in 6:
		var na := k * TAU / 6.0 + 0.3
		P.part(n, P.cap(0.018, 0.16), Vector3(cos(na) * 0.14, f.height - 0.04, sin(na) * 0.14), Color("f2d27a"), Vector3.ONE, Vector3(0, 0, 0.25 if k % 2 == 0 else -0.25), false)
	P.part(n, P.sph(0.07), Vector3(0, f.height + 0.1, 0), Color("e8413b"), Vector3(1, 0.4, 1), Vector3.ZERO, false)
	P.part(n, P.sph(0.05), Vector3(0, f.height + 0.14, 0), Color("8a4a2a"))
	P.bake(n)
	noodled.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _noodled_step(dt: float) -> void:
	for i in range(noodled.size() - 1, -1, -1):
		var d: Dictionary = noodled[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			noodled.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not noodled.is_empty():
		_noodled_step(dt)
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
					noodleslurp(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 9.0   # the noodles twirl round like on a fork
				(b.disc as Node3D).position.y = 0.78 + 0.09 * absf(sin(float(b.t) * 16.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SLURP: it slurps again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 0.78
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.noodly_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
