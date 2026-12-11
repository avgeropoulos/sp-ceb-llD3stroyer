class_name MusicBoxes
extends Node3D
## MUSIC BOXES (DREAMLAND): a painted music box with a crank and a little star that spins on top. It
## never moves.
##   * you:      touch it: LA LA LAAA! It plays a lullaby: a ring of music notes spreads out RING
##               blocks all round. It never hurts you. Then it needs COOL s to wind up again (red light).
##   * bad guys: every one the lullaby reaches takes DMG, FALLS ASLEEP for STUN s (it lies down,
##               holds still and can't hurt you meanwhile) and pays PAY coin.
##   * PAJAMA KRAG (his bedroom has 4): a lullaby that reaches him (foes.gd `lull_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the DREAM BOX: HOME_PAY coins a song, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the lullaby goes
const BOSS_RING := 9.0         # ... the ones in PAJAMA KRAG's bedroom
const SPEED := 16.0            # how fast the lullaby spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var songs := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var winds := 0
var home_fun := false
var home_paid := 0
var sleepers: Array = []        # {foe, t, side, z}: bad guys asleep right now (lying on their side)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.lull_spots:
		add(p, RING)


## The DREAM BOX at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # the box, its lid and the crank
	node.add_child(body)
	P.part(body, P.box(Vector3(1.1, 0.7, 0.8)), Vector3(0, 0.35, 0), Color("ff9fc0"))
	P.part(body, P.box(Vector3(1.16, 0.1, 0.86)), Vector3(0, 0.74, 0), Color("b48cff"))
	P.part(body, P.box(Vector3(1.16, 0.08, 0.86)), Vector3(0, 0.04, 0), Color("b48cff"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:   # little gold stars painted on the front
		P.part(body, P.sph(0.07), Vector3(-0.3 + k * 0.3, 0.38, 0.41), Color("ffd23a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
	P.part(body, P.cyl(0.04, 0.04, 0.25, 6), Vector3(0.66, 0.4, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	P.part(body, P.box(Vector3(0.05, 0.3, 0.05)), Vector3(0.78, 0.5, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.sph(0.06), Vector3(0.78, 0.66, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.03, 0.03, 0.3, 6), Vector3(0, 0.92, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the little star on top: it spins while the music plays
	node.add_child(disc)
	disc.position = Vector3(0, 1.12, 0)
	for k in 5:
		var a := k * TAU / 5.0
		P.part(disc, P.box(Vector3(0.09, 0.22, 0.06)), Vector3(sin(a) * 0.1, cos(a) * 0.1, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -a))
	P.part(disc, P.sph(0.08), Vector3.ZERO, Color("ffe36a"), Vector3(1, 1, 0.6), Vector3.ZERO, false, 0.6)
	P.bake(disc)
	if home_fun:   # the DREAM BOX: a crescent moon on a stick and two little clouds
		var moon := Node3D.new()
		node.add_child(moon)
		P.part(moon, P.cyl(0.03, 0.03, 1.2, 6), Vector3(-0.9, 0.6, -0.3), Color("8a8aa0"), Vector3.ONE, Vector3.ZERO, false)
		for k in 5:
			var a := -1.2 + k * 0.6
			P.part(moon, P.sph(0.12 - absf(a) * 0.04), Vector3(-0.9 + sin(a) * 0.25, 1.35 + cos(a) * 0.25, -0.3), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, true, 0.5)
		for sx in [-1.6, 1.5]:
			P.part(moon, P.sph(0.22), Vector3(sx, 0.2, 0.5), Color("fdfdf4"), Vector3(1.4, 0.8, 1.0))
			P.part(moon, P.sph(0.16), Vector3(sx + 0.22, 0.26, 0.5), Color("fdfdf4"))
		P.bake(moon)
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
	P.part(green, P.sph(0.1), Vector3(-0.4, 0.62, 0.42), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(-0.4, 0.62, 0.42), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this lull's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.lull_far(game)


## Wind it up and play it. The tests call it too.
func sing(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	songs += 1
	b.echo = Workshop.lull_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.dream_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.dream_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SWEET DREAMS! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("b48cff"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "LA LA LAAA!", Color("b48cff"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("item", -2)
		game.sfx("coin", -8)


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
			if f.kind == "pajamakrag" and not b.boss and f.lull_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.lull_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.lull_stun(game))
			_sleep(f, STUN + Workshop.lull_stun(game))
		var pay: int = PAY + Workshop.lull_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "Zzz...", Color("b48cff"), 48, 0.8)


## Put a bad guy to sleep for `t` s: it tips over onto its side and snores.
func _sleep(f, t: float) -> void:
	for d: Dictionary in sleepers:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	sleepers.append({"foe": f, "t": t, "side": 1.0 if f.get_instance_id() % 2 == 0 else -1.0, "z": 0.0})


func _sleepers_step(dt: float) -> void:
	for i in range(sleepers.size() - 1, -1, -1):
		var d: Dictionary = sleepers[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			if is_instance_valid(f) and f.dying < 0:
				f.rotation.z = 0.0
			sleepers.remove_at(i)
			continue
		f.rotation.z = move_toward(f.rotation.z, float(d.side) * PI * 0.5, dt * 6.0)
		d.z = float(d.z) + dt
		if float(d.z) > 1.1:
			d.z = 0.0
			game.fx.text(f.position + Vector3(0, f.height + 0.4, 0), "z", Color("b48cff"), 40, 0.9)


func step(dt: float) -> void:
	if not sleepers.is_empty():
		_sleepers_step(dt)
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
					sing(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 8.0
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SONG: it plays again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.y += dt * 8.0 * exp(-float(b.t) * 2.0)
				if float(b.t) >= COOL - Workshop.lull_cool(game):
					b.state = "ready"
					winds += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
