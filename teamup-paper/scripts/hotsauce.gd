class_name HotSauces
extends Node3D
## HOT SAUCE BOTTLES (TACO FIESTA): a giant red hot sauce bottle with a happy face on a round red and yellow tile mat. It never moves away.
##   * you:      touch it: SIZZLE-WHOOSH! The bottle hops and twirls and a big ring of spicy steam spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the spicy steam reaches takes DMG and gets SPICY (little steam puffs out of its ears)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * TACO KRAG (his fiesta plaza has 4): a whoosh that reaches him (foes.gd `spicy_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the HOT SAUCE BOTTLE (with a bowl of chips and salsa and a little avocado):
##     HOME_PAY coins a whoosh, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in TACO KRAG's fiesta plaza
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
var spicewhooshes := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var spiced: Array = []        # {foe, t, node}: spicy bad guys with little steam puffs out of their ears and a chili pepper over their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.spicy_spots:
		add(p, RING)


## The HOT SAUCE BOTTLE at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a round orange tile stand with a yellow band and three little chili peppers resting round its edge
	node.add_child(body)
	P.part(body, P.cyl(0.46, 0.5, 0.12, 24), Vector3(0, 0.06, 0), Color("e8823a"))
	P.part(body, P.cyl(0.465, 0.485, 0.04, 24), Vector3(0, 0.06, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.42, 0.44, 0.02, 24), Vector3(0, 0.125, 0), Color("ffb06a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		var pa := k * TAU / 3.0 + 0.5
		var pc: String = ["e8312b", "5ec04a", "ffb02e"][k]
		P.part(body, P.cap(0.045, 0.2), Vector3(cos(pa) * 0.4, 0.17, sin(pa) * 0.4), Color(pc), Vector3.ONE, Vector3(0, -pa, PI / 2))
		P.part(body, P.sph(0.03), Vector3(cos(pa) * 0.4 + cos(pa + PI / 2) * 0.11, 0.17, sin(pa) * 0.4 + sin(pa + PI / 2) * 0.11), Color("3a8a2a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the giant hot sauce bottle itself (red with a cream label, a chili pepper on it, a happy face and a green cap) and puffs of spicy steam: it hops and twirls when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 0.12, 0)
	P.part(disc, P.cyl(0.27, 0.29, 0.86, 22), Vector3(0, 0.43, 0), Color("e8312b"))
	P.part(disc, P.sph(0.27), Vector3(0, 0.86, 0), Color("e8312b"), Vector3(1, 0.55, 1))
	P.part(disc, P.cyl(0.1, 0.14, 0.24, 16), Vector3(0, 1.08, 0), Color("e8312b"))
	P.part(disc, P.cyl(0.13, 0.13, 0.16, 16), Vector3(0, 1.26, 0), Color("4aa83a"))
	P.part(disc, P.cyl(0.03, 0.08, 0.12, 12), Vector3(0, 1.4, 0), Color("4aa83a"))
	P.part(disc, P.cyl(0.295, 0.295, 0.42, 22), Vector3(0, 0.46, 0), Color("fff1d0"), Vector3.ONE, Vector3.ZERO, false)
	P.part(disc, P.cyl(0.297, 0.297, 0.035, 22), Vector3(0, 0.26, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false)
	P.part(disc, P.cyl(0.297, 0.297, 0.035, 22), Vector3(0, 0.66, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(disc, P.sph(0.055), Vector3(sx * 0.09, 0.56, 0.27), Color("ffffff"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
		P.part(disc, P.sph(0.033), Vector3(sx * 0.09, 0.555, 0.296), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(disc, P.sph(0.011), Vector3(sx * 0.09 - 0.011, 0.567, 0.322), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(disc, P.sph(0.035), Vector3(sx * 0.17, 0.47, 0.25), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
	P.part(disc, P.sph(0.06), Vector3(0, 0.45, 0.275), Color("7a1f2b"), Vector3(1.4, 0.55, 0.4), Vector3.ZERO, false)
	P.part(disc, P.cap(0.035, 0.17), Vector3(0, 0.34, 0.29), Color("e8312b"), Vector3(1, 1, 0.5), Vector3(0, 0, PI / 2), false)
	P.part(disc, P.sph(0.03), Vector3(-0.1, 0.35, 0.29), Color("4aa83a"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
	var sm := [[-0.12, 1.62, 0.0, 0.1], [0.08, 1.75, -0.03, 0.12], [-0.04, 1.92, 0.02, 0.09], [0.13, 1.56, 0.05, 0.075]]
	for s in sm:
		P.part(disc, P.sph(s[3]), Vector3(s[0], s[1], s[2]), Color("ffd8c8"), Vector3.ONE, Vector3.ZERO, false, 0.35)
	P.bake(disc)
	if home_fun:   # the HOT SAUCE BOTTLE at home: a bowl of crunchy chips with a red salsa dip and a little avocado
		var hf := Node3D.new()
		node.add_child(hf)
		P.part(hf, P.cyl(0.2, 0.13, 0.12, 18), Vector3(1.45, 0.06, 0.25), Color("3a8ae8"))
		var chm := PrismMesh.new()   # (a triangle chip)
		chm.size = Vector3(0.12, 0.11, 0.015)
		for k in 6:
			var ca := k * TAU / 6.0
			P.part(hf, chm, Vector3(1.45 + cos(ca) * 0.11, 0.17, 0.25 + sin(ca) * 0.11), Color("f2b84a"), Vector3.ONE, Vector3(-0.35, PI / 2 - ca, 0))
		P.part(hf, P.sph(0.07), Vector3(1.45, 0.15, 0.25), Color("e8413b"), Vector3(1, 0.5, 1))
		P.part(hf, P.sph(0.12), Vector3(1.45, 0.1, -0.3), Color("3f7a2a"), Vector3(0.8, 0.85, 0.6))
		P.part(hf, P.sph(0.1), Vector3(1.45, 0.1, -0.24), Color("c8e07a"), Vector3(0.75, 0.8, 0.4), Vector3.ZERO, false)
		P.part(hf, P.sph(0.045), Vector3(1.45, 0.08, -0.2), Color("8a5a2e"), Vector3(1, 1, 0.6), Vector3.ZERO, false)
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
	mat.albedo_color = Color("ff8a3a")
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


## How far this hot sauce bottle's spicy steam goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.spicy_far(game)


## Whoosh it: SIZZLE-WHOOSH! The tests call it too.
func spicewhoosh(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	spicewhooshes += 1
	b.echo = Workshop.spicy_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.salsa_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.salsa_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "HOT HOT HOT! +%d" % win, Color("e8413b"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ff8a3a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SIZZLE-WHOOSH!", Color("e8413b"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("zap", -5)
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
			if f.kind == "tacokrag" and not b.boss and f.spicy_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.spicy_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.spicy_stun(game))
			_spicedup(f, STUN + Workshop.spicy_stun(game))
		var pay: int = PAY + Workshop.spicy_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "SPICY!", Color("e8413b"), 48, 0.8)


## SPICE a bad guy for `t` s: little steam puffs come out of its ears and a red chili pepper floats over its head, then they fade away.
func _spicedup(f, t: float) -> void:
	for d: Dictionary in spiced:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # little steam puffs out of its ears (white puffs going up and out on both sides) and a red chili pepper over its head, sized to it
	add_child(n)
	var P := Toys
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.06), Vector3(sx * 0.24, f.height * 0.8, 0), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
		P.part(n, P.sph(0.075), Vector3(sx * 0.33, f.height * 0.8 + 0.09, 0), Color("f4f4f4"), Vector3.ONE, Vector3.ZERO, false, 0.3)
		P.part(n, P.sph(0.09), Vector3(sx * 0.42, f.height * 0.8 + 0.2, 0), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
	P.part(n, P.cap(0.06, 0.24), Vector3(0, f.height + 0.14, 0), Color("e8312b"), Vector3.ONE, Vector3(0, 0, 1.25))
	P.part(n, P.sph(0.045), Vector3(-0.1, f.height + 0.11, 0), Color("4aa83a"), Vector3(1, 0.8, 1), Vector3.ZERO, false)
	P.part(n, P.cap(0.015, 0.07), Vector3(-0.14, f.height + 0.14, 0), Color("3a8a2a"), Vector3.ONE, Vector3(0, 0, 0.7), false)
	P.bake(n)
	spiced.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _spiced_step(dt: float) -> void:
	for i in range(spiced.size() - 1, -1, -1):
		var d: Dictionary = spiced[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			spiced.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not spiced.is_empty():
		_spiced_step(dt)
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
					spicewhoosh(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 9.0   # the bottle twirls round as it sizzles
				(b.disc as Node3D).position.y = 0.12 + 0.12 * absf(sin(float(b.t) * 16.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE WHOOSH: it whooshes again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 0.12
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.spicy_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
