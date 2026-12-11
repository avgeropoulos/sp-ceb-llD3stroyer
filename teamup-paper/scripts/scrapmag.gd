class_name ScrapMagnets
extends Node3D
## BIG MAGNETS (JUNKYARD): a giant red horseshoe magnet on a steel post. It never moves.
##   * you:      touch it and it pulls for PULL s: bad guys within RANGE slide towards it. It
##               never pulls or hurts you. Then it needs COOL s to cool down (red light).
##   * bad guys: every one it reaches is pulled in (SPEED blocks a second, never into a wall
##               or off an edge), takes DMG once, pays PAY coin and can't hurt you meanwhile.
##               Ones that get to the magnet stick there for STICK s.
##   * JUNK KRAG (his scrapyard has 4): a magnet switched on while he's within BOSS_RANGE
##     (foes.gd `scrapmag_hit`) is the only way to hurt him.
##   * at home (`home_fun`): the COIN MAGNET pulls in HOME_PAY coins, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to switch it on
const RANGE := 8.0             # how far it pulls
const BOSS_RANGE := 9.0        # ... the ones in JUNK KRAG's scrapyard
const PULL := 2.0              # how long it pulls
const SPEED := 6.0             # how fast bad guys slide in
const STICK := 2.5             # a bad guy that gets right up to it sticks this long
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, range, node, horn, ring, green, red, state ("ready" / "pull" / "cool"), t, hit, boss}
var pulls := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var cools := 0
var stuck := 0
var pulled := 0.0
var home_fun := false
var home_paid := 0
var spark_t := 0.0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.scrapmag_spots:
		add(p, RANGE)


## The COIN MAGNET at home: a flat free spot near the house. [where it stands] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-23, 12), Vector2i(24, -8), Vector2i(16, 22), Vector2i(-16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42), Vector2i(18, 44), Vector2i(-18, 44), Vector2i(52, 0), Vector2i(-52, 0)]:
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


func add(p: Vector3, range_: float) -> Dictionary:
	var P := Toys
	var b := {"pos": p, "range": range_, "state": "ready", "t": 0.0, "hit": [], "boss": false}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	var base := Node3D.new()
	node.add_child(base)
	P.part(base, P.cyl(0.55, 0.65, 0.2, 14), Vector3(0, 0.1, 0), Color("3a3f4f"))
	P.part(base, P.cyl(0.14, 0.16, 1.1, 10), Vector3(0, 0.75, 0), Color("8a90a0"))
	P.bake(base)
	var horn := Node3D.new()
	node.add_child(horn)
	horn.position = Vector3(0, 1.4, 0)
	P.part(horn, P.box(Vector3(1.5, 0.4, 0.45)), Vector3(0, 0.0, 0), Color("e8413b"))   # the bend
	for sx in [-1.0, 1.0]:
		P.part(horn, P.box(Vector3(0.42, 1.0, 0.45)), Vector3(sx * 0.54, 0.6, 0), Color("e8413b"))   # the arms
		P.part(horn, P.box(Vector3(0.44, 0.3, 0.47)), Vector3(sx * 0.54, 1.2, 0), Color("dfe6f4"), Vector3.ONE, Vector3.ZERO, false)   # silver tips
	P.bake(horn)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 6
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.85, 1.0, 0.7)
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0, 0.3, 0)
	ring.visible = false
	node.add_child(ring)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.13), Vector3(0, 1.4, 0.3), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.13), Vector3(0, 1.4, 0.3), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["horn"] = horn
	b["ring"] = ring
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this magnet pulls.
func reach(b: Dictionary) -> float:
	return float(b.range) + Workshop.scrapmag_far(game)


## How long it pulls.
func pull_time() -> float:
	return PULL + Workshop.scrapmag_time(game)


## Switch it on. The tests call it too.
func pull(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	b.state = "pull"
	b.t = 0.0
	b.hit = []
	b.boss = false
	pulls += 1
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	(b.ring as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 34.0:
		game.sfx("zap", -2)
		game.fx.text((b.pos as Vector3) + Vector3(0, 3.4, 0), "ZZZZT!", Color("9fe0ff"), 60, 0.9)
	if home_fun:
		if home_paid < HOME_MAX + Workshop.coinmag_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.coinmag_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 3.0, 0), "CLINK CLINK! +%d" % win, Color("ffd23a"), 64, 1.2)
			for k in 6:   # coins flying in from all round
				var a := k * TAU / 6.0
				game.fx.burst((b.pos as Vector3) + Vector3(cos(a) * 3.0, 1.0, sin(a) * 3.0), Color("ffd23a"), 3, 3, 4)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 3.0, 0), "ZZZZT!", Color("fdfdf4"), 56, 1.0)
	return true


func _tug(b: Dictionary, dt: float) -> void:
	var p0: Vector3 = b.pos
	var rr := reach(b)
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - p0.y) > 3.0 + (f.height if f.is_boss else 0.0):
			continue
		var flat := Vector2(f.position.x - p0.x, f.position.z - p0.z)
		if flat.length() > rr + f.hw:
			continue
		if f.is_boss:
			if f.kind == "junkkrag" and not b.boss and f.scrapmag_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if not (b.hit as Array).has(f.get_instance_id()):
			(b.hit as Array).append(f.get_instance_id())
			f.safe_t = 0
			f.hurt(DMG + Workshop.scrapmag_dmg(game), game)
			foe_hits += 1
			var pay: int = PAY + Workshop.scrapmag_coins(game)
			paid += pay
			game.coins += pay
			game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "CLANK!", Color("c4cede"), 48, 0.8)
			if f.dying >= 0:
				continue
		f.stuck_t = maxf(f.stuck_t, 0.25)   # it can't walk or hurt you while it's pulled
		if flat.length() <= 1.3 + f.hw:   # stuck to the magnet
			if f.stuck_t < 1.0:
				stuck += 1
			f.stuck_t = maxf(f.stuck_t, STICK + Workshop.scrapmag_stick(game))
			continue
		var dir := Vector3(-flat.x, 0, -flat.y).normalized()
		var q: Vector3 = f.position + dir * SPEED * dt
		if Bunny._free(level, q):
			f.position = q
			pulled += SPEED * dt


func step(dt: float) -> void:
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
					pull(b)
			"pull":
				b.t = float(b.t) + dt
				_tug(b, dt)
				var rr := reach(b)
				var w: MeshInstance3D = b.ring   # rings shrinking in towards the magnet
				var k := rr * (1.0 - fposmod(float(b.t) * 1.6, 1.0))
				w.scale = Vector3(maxf(k, 0.2), 1.0, maxf(k, 0.2))
				(b.horn as Node3D).position.x = 0.04 * sin(float(b.t) * 50.0)
				if float(b.t) >= pull_time():
					b.state = "cool"
					b.t = 0.0
					w.visible = false
					(b.horn as Node3D).position.x = 0.0
			"cool":
				b.t = float(b.t) + dt
				if float(b.t) >= COOL - Workshop.scrapmag_cool(game):
					b.state = "ready"
					cools += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
