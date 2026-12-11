class_name UfoPads
extends Node3D
## UFO BEAMS (ALIEN PLANET): a little UFO hovering over a landing pad. It never moves away.
##   * you:      touch the pad: ZWOOP! The UFO spins and a ring of green beam light spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to charge up again (red light).
##   * bad guys: every one the beam reaches takes DMG and is BEAMED UP: it floats up in a green beam of
##               light for STUN s (it can't hurt you meanwhile), then drops back down, and pays PAY coin.
##   * ZORP KRAG (his space base has 4): a beam that reaches him (foes.gd `ufo_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the UFO PAD (a UFO beam by a little rocket):
##     HOME_PAY coins a beam, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the beam goes
const BOSS_RING := 9.0         # ... the ones in ZORP KRAG's space base
const SPEED := 16.0            # how fast the beam spreads (blocks a second)
const STUN := 3.0
const LIFT := 2.0               # how high the beam lifts a bad guy
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var beams := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var beamed: Array = []        # {foe, t, y, up, node}: bad guys floating up in a beam right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.ufo_spots:
		add(p, RING)


## The UFO PAD at home: a flat free spot near the house. [where it stands] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-23, 12), Vector2i(24, -8), Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-16, 22), Vector2i(16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42), Vector2i(18, 44), Vector2i(-18, 44), Vector2i(30, 42), Vector2i(-30, 42), Vector2i(50, 22), Vector2i(-50, 22), Vector2i(52, -8), Vector2i(-52, -8), Vector2i(42, 34), Vector2i(-42, 34), Vector2i(0, 48), Vector2i(12, 50), Vector2i(-12, 50), Vector2i(-26, -14), Vector2i(30, -16)]:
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
	var body := Node3D.new()   # the landing pad: a round metal pad with lights round the edge
	node.add_child(body)
	P.part(body, P.cyl(0.6, 0.66, 0.14, 18), Vector3(0, 0.07, 0), Color("8a90a8"))
	P.part(body, P.cyl(0.42, 0.42, 0.03, 18), Vector3(0, 0.15, 0), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
	for k in 6:
		var a := k * TAU / 6.0
		P.part(body, P.sph(0.05), Vector3(cos(a) * 0.55, 0.16, sin(a) * 0.55), Color("fff4a8"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	P.bake(body)
	var disc := Node3D.new()   # the UFO: it bobs over the pad, and spins when it beams
	node.add_child(disc)
	disc.position = Vector3(0, 1.5, 0)
	P.part(disc, P.sph(0.6), Vector3.ZERO, Color("b8c0d8"), Vector3(1, 0.28, 1))
	P.part(disc, P.sph(0.28), Vector3(0, 0.14, 0), Color("9fffd0"), Vector3(1, 0.8, 1), Vector3.ZERO, true, 0.4)
	P.part(disc, P.sph(0.09), Vector3(0, 0.22, 0.18), Color("7dff8a"))   # a little green alien inside
	for sx in [-1.0, 1.0]:
		P.part(disc, P.sph(0.025), Vector3(sx * 0.035, 0.25, 0.26), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 8:
		var a := k * TAU / 8.0
		P.part(disc, P.sph(0.05), Vector3(cos(a) * 0.5, -0.04, sin(a) * 0.5), Color(["ff8ac8", "ffd23a", "5ab8ff", "7dff8a"][k % 4]), Vector3.ONE, Vector3.ZERO, false, 0.9)
	P.bake(disc)
	if home_fun:   # the UFO PAD: a little red and white rocket next to it
		var rocket := Node3D.new()
		node.add_child(rocket)
		P.part(rocket, P.cyl(0.22, 0.22, 1.0, 12), Vector3(1.5, 0.7, 0.1), Color("fdfdf4"))
		P.part(rocket, P.cyl(0.0, 0.22, 0.4, 12), Vector3(1.5, 1.4, 0.1), Color("e8413b"))
		P.part(rocket, P.cyl(0.1, 0.1, 0.03, 10), Vector3(1.5, 0.9, 0.32), Color("8ad0ff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.4)
		for k in 3:
			var a := k * TAU / 3.0
			P.part(rocket, P.box(Vector3(0.05, 0.36, 0.22)), Vector3(1.5 + cos(a) * 0.24, 0.3, 0.1 + sin(a) * 0.24), Color("e8413b"), Vector3.ONE, Vector3(0, -a, 0))
		P.bake(rocket)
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
	mat.albedo_color = Color("7dff8a")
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


## How far this ufo's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.ufo_far(game)


## Call it: ZWOOP! The tests call it too.
func beam(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	beams += 1
	b.echo = Workshop.ufo_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.pad_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.pad_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "OUT OF THIS WORLD! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("7dff8a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "ZWOOP!", Color("7dff8a"), 56, 1.0)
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
		game.sfx("jump2", -8)
	for c: String in ["7dff8a", "c8ffd0", "b48cff", "fff4a8"]:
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
			if f.kind == "zorpkrag" and not b.boss and f.ufo_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.ufo_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.ufo_stun(game))
			_beam_up(f, STUN + Workshop.ufo_stun(game))
		var pay: int = PAY + Workshop.ufo_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "BEAMED UP!", Color("7dff8a"), 48, 0.8)


## Beam a bad guy up for `t` s: it floats up in a green beam of light, then drops back down.
func _beam_up(f, t: float) -> void:
	for d: Dictionary in beamed:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the beam of light round it
	add_child(n)
	var ray := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.7
	cm.height = 3.0
	cm.radial_segments = 12
	cm.rings = 1
	ray.mesh = cm
	ray.position = Vector3(0, 1.5, 0)
	ray.material_override = _beam_mat()
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ray)
	n.global_position = f.global_position
	beamed.append({"foe": f, "t": t, "y": f.position.y, "up": 0.0, "node": n})


static var _beam: StandardMaterial3D

static func _beam_mat() -> StandardMaterial3D:
	if _beam == null:   # one shared material: a new material on a phone costs a hitch
		_beam = StandardMaterial3D.new()
		_beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam.albedo_color = Color(0.5, 1.0, 0.55, 0.3)
	return _beam


func _beamed_step(dt: float) -> void:
	for i in range(beamed.size() - 1, -1, -1):
		var d: Dictionary = beamed[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			if is_instance_valid(f) and f.dying < 0:
				f.position.y = float(d.y)
			(d.node as Node3D).queue_free()
			beamed.remove_at(i)
			continue
		d.up = minf(float(d.up) + dt * 3.0, LIFT)
		var h := float(d.up) * minf(1.0, float(d.t) / 0.5)   # up it goes, and down at the end
		f.position.y = float(d.y) + h
		(d.node as Node3D).global_position = Vector3(f.position.x, float(d.y), f.position.z)


func step(dt: float) -> void:
	if not beamed.is_empty():
		_beamed_step(dt)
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
					beam(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y += dt * 14.0   # the UFO spins
				(b.disc as Node3D).position.y = 1.5 + 0.25 * sin(minf(float(b.t) * 4.0, PI))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE BEAM: it beams again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.ufo_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
