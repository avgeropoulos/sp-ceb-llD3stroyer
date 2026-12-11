class_name MagicOrbs
extends Node3D
## MAGIC ORBS (WIZARD WOODS): a big glowing crystal ball on a stone stand. It never moves.
##   * you:      touch it: ZAP! A ring of magic spreads out RING blocks all round. It never
##               hurts you. Then the orb needs COOL s to charge up again (red light).
##   * bad guys: every one the magic reaches takes DMG, turns into a FROG for STUN s (it holds
##               still and can't hurt you meanwhile) and pays PAY coin.
##   * WIZARD KRAG (his tower has 4): a zap that reaches him (foes.gd `orb_hit`) is the only way
##     to hurt him.
##   * at home (`home_fun`): the WISHING ORB grants a wish: HOME_PAY coins a zap, HOME_MAX times
##     a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the magic goes
const BOSS_RING := 9.0         # ... the ones in WIZARD KRAG's tower
const SPEED := 16.0            # how fast the magic spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var zaps := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var charges := 0
var home_fun := false
var home_paid := 0
var frogs: Array = []          # {foe, node, t}: bad guys that are frogs right now (the foe is hidden, a frog hops in its place)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.orb_spots:
		add(p, RING)


## The WISHING ORB at home: a flat free spot near the house. [where it stands] or [].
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
	var stand := Node3D.new()
	node.add_child(stand)
	P.part(stand, P.cyl(0.55, 0.65, 0.18, 8), Vector3(0, 0.09, 0), Color("6a6a80"))
	P.part(stand, P.cyl(0.18, 0.26, 0.7, 8), Vector3(0, 0.53, 0), Color("8a8aa0"))
	P.part(stand, P.cyl(0.36, 0.22, 0.16, 8), Vector3(0, 0.95, 0), Color("ffd23a"))
	for k in 4:   # little gold claws holding the ball
		var a := k * TAU / 4.0
		P.part(stand, P.box(Vector3(0.07, 0.24, 0.07)), Vector3(cos(a) * 0.3, 1.1, sin(a) * 0.3), Color("ffd23a"), Vector3.ONE, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4), false)
	P.bake(stand)
	var disc := Node3D.new()   # the crystal ball, with stars inside
	node.add_child(disc)
	disc.position = Vector3(0, 1.42, 0)
	P.part(disc, P.sph(0.42), Vector3.ZERO, Color("b48cff"))
	for k in 3:
		var a := k * TAU / 3.0
		P.part(disc, P.sph(0.07), Vector3(cos(a) * 0.36, 0.12 * (k - 1), sin(a) * 0.36), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the WISHING ORB: a ring of little stars round it
		var stars := Node3D.new()
		node.add_child(stars)
		for k in 8:
			var a := k * TAU / 8.0
			var at := Vector3(cos(a) * 1.7, 0, sin(a) * 1.7)
			P.part(stars, P.cyl(0.04, 0.04, 0.4, 6), at + Vector3(0, 0.2, 0), Color("8a8aa0"), Vector3.ONE, Vector3.ZERO, false)
			P.part(stars, P.sph(0.13), at + Vector3(0, 0.45, 0), Color(["ffd23a", "b48cff", "9fe0ff", "ff9fc0"][k % 4]), Vector3(1, 1, 0.5))
		P.bake(stars)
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
	mat.albedo_color = Color("b48cff")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.1), Vector3(0, 0.95, 0.38), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(0, 0.95, 0.38), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this orb's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.orb_far(game)


## Zap it. The tests call it too.
func zap(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	zaps += 1
	b.echo = Workshop.orb_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.wish_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.wish_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "A WISH! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("b48cff"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "ZAP!", Color("b48cff"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("zap", -2)
		game.sfx("item", -6)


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
			if f.kind == "wizkrag" and not b.boss and f.orb_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.orb_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.orb_stun(game))
			_frog(f, STUN + Workshop.orb_stun(game))
		var pay: int = PAY + Workshop.orb_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "RIBBIT!", Color("5ef08a"), 48, 0.8)


## Turn a bad guy into a frog for `t` s: hide it and put a hopping frog where it stands.
func _frog(f, t: float) -> void:
	for fr: Dictionary in frogs:
		if fr.foe == f:
			fr.t = maxf(float(fr.t), t)
			return
	var n: Node3D = HomePet.wiz_frog()
	add_child(n)
	n.scale = Vector3.ONE * clampf(f.height * 1.6, 1.4, 3.0)
	n.global_position = f.global_position
	f.visible = false
	frogs.append({"foe": f, "node": n, "t": t, "hop": 0.0})


func _frogs_step(dt: float) -> void:
	for i in range(frogs.size() - 1, -1, -1):
		var fr: Dictionary = frogs[i]
		var f = fr.foe
		fr.t = float(fr.t) - dt
		fr.hop = float(fr.hop) + dt
		var gone: bool = not is_instance_valid(f) or f.dying >= 0 or float(fr.t) <= 0.0
		if gone:
			if is_instance_valid(f):
				f.visible = true
				if f.dying < 0:
					game.fx.burst(f.position + Vector3(0, 0.6, 0), Color("b48cff"), 10, 4, 4)
			(fr.node as Node3D).queue_free()
			frogs.remove_at(i)
			continue
		var n: Node3D = fr.node
		n.global_position = f.global_position + Vector3(0, absf(sin(float(fr.hop) * 5.0)) * 0.35, 0)
		n.rotation.y = f.rotation.y


func step(dt: float) -> void:
	if not frogs.is_empty():
		_frogs_step(dt)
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
					zap(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 6.0
				(b.disc as Node3D).scale = Vector3.ONE * (1.0 + 0.12 * sin(float(b.t) * 18.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE ZAP: it zaps again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.y += dt * 6.0 * exp(-float(b.t) * 2.0)
				(b.disc as Node3D).scale = Vector3.ONE
				if float(b.t) >= COOL - Workshop.orb_cool(game):
					b.state = "ready"
					charges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
