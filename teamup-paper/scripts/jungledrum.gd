class_name JungleDrums
extends Node3D
## JUNGLE DRUMS (SAFARI SAVANNA): a big red drum with a cream skin and zigzag ropes. It never moves.
##   * you:      touch it: BOOM BOOM! A ring of beat spreads out RING blocks all round. It never
##               hurts you. Then the drum needs COOL s to rest (red light).
##   * bad guys: every one the beat reaches takes DMG, DANCES on the spot for STUN s (it holds
##               still and can't hurt you meanwhile) and pays PAY coin.
##   * LION KRAG (his den has 4): a beat that reaches him (foes.gd `drum_hit`) is the only way to
##     hurt him.
##   * at home (`home_fun`): the BONGO DRUMS (a big drum and a little one): HOME_PAY coins a beat,
##     HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the beat goes
const BOSS_RING := 9.0         # ... the ones in LION KRAG's den
const SPEED := 16.0            # how fast the beat spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var booms := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var rests := 0
var home_fun := false
var home_paid := 0
var dancers: Array = []        # {foe, t, y, beat}: bad guys dancing right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.drum_spots:
		add(p, RING)


## The BONGO DRUMS at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()
	node.add_child(body)
	P.part(body, P.cyl(0.62, 0.55, 1.0, 14), Vector3(0, 0.5, 0), Color("c8413b"))
	P.part(body, P.cyl(0.64, 0.64, 0.1, 14), Vector3(0, 0.08, 0), Color("6e4527"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.66, 0.66, 0.1, 14), Vector3(0, 0.98, 0), Color("6e4527"), Vector3.ONE, Vector3.ZERO, false)
	for k in 8:   # zigzag ropes
		var a := k * TAU / 8.0
		P.part(body, P.box(Vector3(0.05, 0.9, 0.05)), Vector3(cos(a) * 0.6, 0.53, sin(a) * 0.6), Color("f0e0c0"), Vector3.ONE, Vector3(sin(a) * 0.35, 0, -cos(a) * 0.35), false)
	P.bake(body)
	var disc := Node3D.new()   # the drum skin: it bounces when you bang it
	node.add_child(disc)
	disc.position = Vector3(0, 1.05, 0)
	P.part(disc, P.cyl(0.6, 0.6, 0.06, 16), Vector3.ZERO, Color("f4e6c8"))
	P.part(disc, P.cyl(0.18, 0.18, 0.07, 12), Vector3.ZERO, Color("e8a030"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the BONGO DRUMS: a little drum next to the big one
		var bongo := Node3D.new()
		node.add_child(bongo)
		P.part(bongo, P.cyl(0.34, 0.3, 0.7, 12), Vector3(1.1, 0.35, 0.3), Color("e8a030"))
		P.part(bongo, P.cyl(0.33, 0.33, 0.05, 12), Vector3(1.1, 0.72, 0.3), Color("f4e6c8"))
		P.part(bongo, P.cyl(0.36, 0.36, 0.07, 12), Vector3(1.1, 0.65, 0.3), Color("6e4527"), Vector3.ONE, Vector3.ZERO, false)
		P.bake(bongo)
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
	mat.albedo_color = Color("ffb020")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.1), Vector3(0, 0.75, 0.62), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(0, 0.75, 0.62), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this drum's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.drum_far(game)


## Bang it. The tests call it too.
func boom(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	booms += 1
	b.echo = Workshop.drum_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.bongo_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.bongo_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "BONGO! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffb020"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "BOOM BOOM!", Color("ffb020"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("slam", -2)
		game.sfx("stomp", -4)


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
			if f.kind == "lionkrag" and not b.boss and f.drum_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.drum_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.drum_stun(game))
			_dance(f, STUN + Workshop.drum_stun(game))
		var pay: int = PAY + Workshop.drum_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "DANCE!", Color("ffb020"), 48, 0.8)


## Make a bad guy dance for `t` s: it spins round and bobs on the spot.
func _dance(f, t: float) -> void:
	for d: Dictionary in dancers:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	dancers.append({"foe": f, "t": t, "y": f.position.y, "beat": 0.0})


func _dancers_step(dt: float) -> void:
	for i in range(dancers.size() - 1, -1, -1):
		var d: Dictionary = dancers[i]
		var f = d.foe
		d.t = float(d.t) - dt
		d.beat = float(d.beat) + dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			if is_instance_valid(f) and f.dying < 0:
				f.position.y = float(d.y)
			dancers.remove_at(i)
			continue
		f.rotation.y += dt * 9.0
		f.position.y = float(d.y) + absf(sin(float(d.beat) * 8.0)) * 0.25


func step(dt: float) -> void:
	if not dancers.is_empty():
		_dancers_step(dt)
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
					boom(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).position.y = 1.05 + 0.06 * absf(sin(float(b.t) * 22.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE BOOM: it booms again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.05
				if float(b.t) >= COOL - Workshop.drum_cool(game):
					b.state = "ready"
					rests += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
