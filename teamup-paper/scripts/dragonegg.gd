class_name DragonEggs
extends Node3D
## DRAGON EGGS (DRAGON PEAKS): a big spotted dragon egg in a twig nest. It never moves away.
##   * you:      touch it: PUFF! The top of the shell pops off, a baby dragon peeks out and blows a ring of warm
##               puff RING blocks all round. It never hurts you. Then it needs COOL s to warm up again (red light).
##   * bad guys: every one the puff reaches takes DMG and gets TOASTY: little flames dance round it for STUN s
##               (it can't hurt you meanwhile), and it pays PAY coin.
##   * DRAGON KRAG (his lair has 4): a puff that reaches him (foes.gd `egg_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the DRAGON EGG (an egg by a little pile of gold):
##     HOME_PAY coins a puff, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in DRAGON KRAG's lair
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
var hatches := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var rewarms := 0
var home_fun := false
var home_paid := 0
var toasted: Array = []        # {foe, t, node}: toasty bad guys with little flames round them right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.egg_spots:
		add(p, RING)


## The DRAGON EGG at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a twig nest and the bottom of a big spotted egg, with a baby dragon inside
	node.add_child(body)
	P.part(body, P.cyl(0.62, 0.5, 0.25, 14), Vector3(0, 0.12, 0), Color("8a5a2a"))
	for k in 8:
		var a := k * TAU / 8.0
		P.part(body, P.cyl(0.04, 0.04, 0.5, 5), Vector3(cos(a) * 0.55, 0.25, sin(a) * 0.55), Color("a8743a"), Vector3.ONE, Vector3(0.3, a, PI / 2), false)
	P.part(body, P.sph(0.38), Vector3(0, 0.55, 0), Color("fdf8e8"), Vector3(1, 1.1, 1))
	for sp in [Vector3(0.3, 0.55, 0.2), Vector3(-0.25, 0.45, 0.25), Vector3(0.05, 0.4, -0.36), Vector3(-0.2, 0.7, -0.22)]:
		P.part(body, P.sph(0.07), sp, Color("5ef08a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
	P.part(body, P.sph(0.17), Vector3(0, 0.92, 0.04), Color("5ef08a"))   # the baby dragon's head
	for sx in [-1.0, 1.0]:
		P.part(body, P.sph(0.04), Vector3(sx * 0.07, 0.97, 0.18), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(body, P.cyl(0.0, 0.035, 0.1, 6), Vector3(sx * 0.08, 1.08, 0.0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the top of the shell: it pops off when the egg puffs
	node.add_child(disc)
	disc.position = Vector3(0, 1.0, 0)
	P.part(disc, P.sph(0.34), Vector3(0, -0.05, 0), Color("fdf8e8"), Vector3(1, 0.75, 1))
	for k in 6:
		var a := k * TAU / 6.0
		P.part(disc, P.cyl(0.0, 0.07, 0.12, 4), Vector3(cos(a) * 0.3, -0.2, sin(a) * 0.3), Color("fdf8e8"), Vector3.ONE, Vector3(PI, 0, 0))
	P.part(disc, P.sph(0.07), Vector3(0.12, 0.12, 0.2), Color("5ef08a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the DRAGON EGG: a little pile of dragon gold next to it
		var gold := Node3D.new()
		node.add_child(gold)
		for k in 7:
			var a := k * 1.9
			P.part(gold, P.cyl(0.12, 0.12, 0.04, 10), Vector3(1.6 + cos(a) * 0.18 * (k % 3), 0.04 + k * 0.045, 0.1 + sin(a) * 0.18 * (k % 3)), Color("ffd23a"), Vector3.ONE, Vector3(0.2 * sin(a), 0, 0.2 * cos(a)), false, 0.3)
		P.part(gold, P.sph(0.1), Vector3(1.6, 0.42, 0.1), Color("e8413b"), Vector3.ONE, Vector3.ZERO, true, 0.5)
		P.bake(gold)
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
	mat.albedo_color = Color("ff8a2a")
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


## How far this egg's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.egg_far(game)


## Hatch it: PUFF! The tests call it too.
func hatch(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	hatches += 1
	b.echo = Workshop.egg_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.nest_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.nest_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "DRAGON GOLD! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ff8a2a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "PUFF!", Color("ff8a2a"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("break", -2)
		game.sfx("jump2", -8)
	for c: String in ["ff8a2a", "ffd23a", "e8413b", "fdfdf4"]:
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
			if f.kind == "dragonkrag" and not b.boss and f.egg_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.egg_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.egg_stun(game))
			_toast(f, STUN + Workshop.egg_stun(game))
		var pay: int = PAY + Workshop.egg_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "TOASTY!", Color("ff8a2a"), 48, 0.8)


## Make a bad guy TOASTY for `t` s: little flames dance round it, then they puff out.
func _toast(f, t: float) -> void:
	for d: Dictionary in toasted:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the little flames round it, sized to it
	add_child(n)
	var P := Toys
	var r: float = maxf(0.35, f.hw * 1.1)
	var hh: float = maxf(0.5, f.height)
	for k in 5:
		var a := k * TAU / 5.0
		P.part(n, P.cyl(0.0, 0.1, 0.26, 6), Vector3(cos(a) * r, hh * 0.35 + 0.15 * (k % 2), sin(a) * r), Color("ff8a2a"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		P.part(n, P.sph(0.07), Vector3(cos(a) * r, hh * 0.35 + 0.15 * (k % 2) - 0.08, sin(a) * r), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 0.9)
	P.bake(n)
	toasted.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _toasted_step(dt: float) -> void:
	for i in range(toasted.size() - 1, -1, -1):
		var d: Dictionary = toasted[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			toasted.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.rotation.y += dt * 4.0   # the flames dance round
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and puff out at the end


func step(dt: float) -> void:
	if not toasted.is_empty():
		_toasted_step(dt)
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
					hatch(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y += dt * 10.0   # the top of the shell pops off and spins
				(b.disc as Node3D).position.y = 1.0 + 0.8 * sin(minf(float(b.t) * 4.0, PI))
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
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.egg_cool(game):
					b.state = "ready"
					rewarms += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
