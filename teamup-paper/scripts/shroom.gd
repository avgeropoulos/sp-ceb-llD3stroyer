class_name ShrinkShrooms
extends Node3D
## SHRINK SHROOMS (MUSHROOM FOREST): a giant spotted puffball mushroom. It never moves.
##   * you:      touch it: PFFF! Its cap squishes down and a ring of sparkly spores spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to grow its spores again (red light).
##   * bad guys: every one the spores reach takes DMG and SHRINKS to a tiny little thing for STUN s
##               (it can't hurt you meanwhile), then grows back, and pays PAY coin.
##   * SHROOM KRAG (his mushroom grove has 4): spores that reach him (foes.gd `shroom_hit`) are the only
##     way to hurt him.
##   * at home (`home_fun`): the SHROOM PATCH (a shrink shroom with little mushrooms round it):
##     HOME_PAY coins a puff, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the spores go
const BOSS_RING := 9.0         # ... the ones in SHROOM KRAG's mushroom grove
const SPEED := 16.0            # how fast the spores spread (blocks a second)
const STUN := 3.0
const TINY := 0.4               # how small a bad guy shrinks
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var puffs := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var regrows := 0
var home_fun := false
var home_paid := 0
var shrinkers: Array = []        # {foe, t, k, size}: bad guys shrunk tiny right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.shroom_spots:
		add(p, RING)


## The SHROOM PATCH at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # the stalk: a fat white mushroom stem on a mossy base
	node.add_child(body)
	P.part(body, P.cyl(0.55, 0.6, 0.12, 14), Vector3(0, 0.06, 0), Color("5a9a4a"))
	P.part(body, P.cyl(0.26, 0.34, 0.9, 14), Vector3(0, 0.55, 0), Color("fdf4e0"))
	P.part(body, P.cyl(0.36, 0.36, 0.06, 14), Vector3(0, 0.78, 0), Color("f0e4c8"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:   # a sleepy little face on the stem
		P.part(body, P.sph(0.04), Vector3(sx * 0.1, 0.5, 0.3), Color("23233a"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	P.part(body, P.sph(0.05), Vector3(0, 0.38, 0.31), Color("ff9fb0"), Vector3(1.4, 0.6, 0.6), Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the cap: a big red cap with white spots; it squishes down when it puffs
	node.add_child(disc)
	disc.position = Vector3(0, 1.05, 0)
	P.part(disc, P.sph(0.62), Vector3.ZERO, Color("e8413b"), Vector3(1, 0.55, 1))
	P.part(disc, P.cyl(0.58, 0.58, 0.05, 16), Vector3(0, -0.02, 0), Color("fdf4e0"), Vector3.ONE, Vector3.ZERO, false)
	for k in 7:
		var a := k * TAU / 7.0
		var up := 0.18 if k % 2 == 0 else 0.26
		P.part(disc, P.sph(0.09), Vector3(cos(a) * 0.4, up, sin(a) * 0.4), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	P.part(disc, P.sph(0.1), Vector3(0, 0.34, 0), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the SHROOM PATCH: little toadstools all round it
		var patch := Node3D.new()
		node.add_child(patch)
		for k in 6:
			var a := k * TAU / 6.0 + 0.3
			var at := Vector3(cos(a) * 1.2, 0, sin(a) * 1.2)
			var hh := 0.22 + 0.08 * (k % 3)
			P.part(patch, P.cyl(0.06, 0.08, hh, 8), at + Vector3(0, hh * 0.5, 0), Color("fdf4e0"))
			P.part(patch, P.sph(0.17), at + Vector3(0, hh, 0), Color(["e8413b", "ffb020", "b48cff"][k % 3]), Vector3(1, 0.6, 1))
			P.part(patch, P.sph(0.035), at + Vector3(0.06, hh + 0.08, 0.06), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.bake(patch)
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
	mat.albedo_color = Color("c8ff8a")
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


## How far this shroom's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.shroom_far(game)


## Squish it: PFFF! The tests call it too.
func puff(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	puffs += 1
	b.echo = Workshop.shroom_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.patch_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.patch_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "MUSHROOM MAGIC! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("c8ff8a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "PFFF!", Color("c8ff8a"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("jump2", -2)
		game.sfx("item", -8)
	for c: String in ["c8ff8a", "fff4a8", "b4ffe8", "e8c8ff"]:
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
			if f.kind == "shroomkrag" and not b.boss and f.shroom_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.shroom_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.shroom_stun(game))
			_shrink(f, STUN + Workshop.shroom_stun(game))
		var pay: int = PAY + Workshop.shroom_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "TINY!", Color("c8ff8a"), 48, 0.8)


## Shrink a bad guy for `t` s: it gets tiny (TINY of its size), then grows back.
func _shrink(f, t: float) -> void:
	for d: Dictionary in shrinkers:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	shrinkers.append({"foe": f, "t": t, "k": 1.0, "size": f.scale})


func _shrinkers_step(dt: float) -> void:
	for i in range(shrinkers.size() - 1, -1, -1):
		var d: Dictionary = shrinkers[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			if is_instance_valid(f) and f.dying < 0:
				f.scale = d.size
			shrinkers.remove_at(i)
			continue
		# shrinks fast, stays tiny, and grows back in the last 0.5 s
		var want := TINY if float(d.t) > 0.5 else lerpf(1.0, TINY, float(d.t) / 0.5)
		d.k = move_toward(float(d.k), want, dt * 4.0) if float(d.t) > 0.5 else want
		f.scale = (d.size as Vector3) * float(d.k)


func step(dt: float) -> void:
	if not shrinkers.is_empty():
		_shrinkers_step(dt)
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
					puff(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).scale = Vector3(1.0 + 0.25 * exp(-float(b.t) * 6.0), maxf(0.6, 1.0 - float(b.t) * 3.0), 1.0 + 0.25 * exp(-float(b.t) * 6.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE PUFF: it puffs again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).scale = Vector3.ONE * (1.0 - 0.4 * exp(-float(b.t) * 3.0))
				if float(b.t) >= COOL - Workshop.shroom_cool(game):
					b.state = "ready"
					regrows += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
