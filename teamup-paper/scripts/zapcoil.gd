class_name ZapCoils
extends Node3D
## ZAP COILS (ROBOT LAB): a tall copper coil with a shiny ball on top. It never moves away.
##   * you:      touch it: ZAP! The ball spins and a ring of blue sparks spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to charge up again (red light).
##   * bad guys: every one the sparks reach takes DMG and gets JOLTED (all buzzy) for STUN s
##               (it can't hurt you meanwhile), and it pays PAY coin.
##   * BOLT KRAG (his lab has 4): a zap that reaches him (foes.gd `coil_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the ZAP COIL (a coil by a little helper robot):
##     HOME_PAY coins a zap, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in BOLT KRAG's lab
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
var zaps := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var jolted: Array = []        # {foe, t, node}: jolted bad guys with sparks round them right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.coil_spots:
		add(p, RING)


## The ZAP COIL at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a round steel base and a tall copper coil
	node.add_child(body)
	P.part(body, P.cyl(0.6, 0.66, 0.16, 18), Vector3(0, 0.08, 0), Color("8a90a8"))
	P.part(body, P.cyl(0.18, 0.22, 1.3, 12), Vector3(0, 0.8, 0), Color("6a6f80"))
	for k in 6:   # the coil's copper rings
		P.part(body, P.cyl(0.3 - k * 0.02, 0.3 - k * 0.02, 0.09, 14), Vector3(0, 0.35 + k * 0.18, 0), Color("c87a3a"), Vector3.ONE, Vector3.ZERO, true, 0.5)
	P.bake(body)
	var disc := Node3D.new()   # the shiny ball on top with a ring round it: it spins when it zaps
	node.add_child(disc)
	disc.position = Vector3(0, 1.7, 0)
	P.part(disc, P.sph(0.28), Vector3.ZERO, Color("d8dde8"), Vector3.ONE, Vector3.ZERO, true, 0.8)
	P.part(disc, P.cyl(0.42, 0.42, 0.05, 16), Vector3.ZERO, Color("6ad8ff"), Vector3.ONE, Vector3(0.3, 0, 0), false, 0.6)
	P.bake(disc)
	if home_fun:   # the ZAP COIL: a little helper robot standing next to it
		var bot := Node3D.new()
		node.add_child(bot)
		P.part(bot, P.box(Vector3(0.5, 0.5, 0.4)), Vector3(1.6, 0.45, 0.1), Color("8a90a8"))
		P.part(bot, P.box(Vector3(0.36, 0.3, 0.3)), Vector3(1.6, 0.88, 0.1), Color("d8dde8"))
		for sx in [-1.0, 1.0]:
			P.part(bot, P.sph(0.05), Vector3(1.6 + sx * 0.08, 0.9, 0.26), Color("6ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
			P.part(bot, P.box(Vector3(0.1, 0.2, 0.1)), Vector3(1.6 + sx * 0.12, 0.1, 0.1), Color("6a6f80"))
		P.part(bot, P.cyl(0.015, 0.015, 0.2, 5), Vector3(1.6, 1.12, 0.1), Color("6a6f80"))
		P.part(bot, P.sph(0.05), Vector3(1.6, 1.24, 0.1), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false, 0.6)
		P.bake(bot)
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
	mat.albedo_color = Color("6ad8ff")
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


## How far this coil's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.coil_far(game)


## Zap it: ZAP! The tests call it too.
func shock(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	zaps += 1
	b.echo = Workshop.coil_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.lab_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.lab_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "ROBO POWER! +%d" % win, Color("6ad8ff"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("6ad8ff"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("fdfdf4"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "ZAP!", Color("6ad8ff"), 56, 1.0)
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
	for c: String in ["6ad8ff", "fdfdf4", "c87a3a", "3a6ae8"]:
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
			if f.kind == "boltkrag" and not b.boss and f.coil_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.coil_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.coil_stun(game))
			_jolt(f, STUN + Workshop.coil_stun(game))
		var pay: int = PAY + Workshop.coil_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "JOLTED!", Color("6ad8ff"), 48, 0.8)


## Jolt a bad guy for `t` s: little blue sparks zigzag round it, then they fizzle out.
func _jolt(f, t: float) -> void:
	for d: Dictionary in jolted:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the sparks round it, sized to it
	add_child(n)
	var P := Toys
	var r: float = maxf(0.35, f.hw * 1.1)
	var hh: float = maxf(0.5, f.height)
	for k in 4:   # 4 little lightning bolts, two zigzag bits each
		var a := k * TAU / 4.0
		var c := Vector3(cos(a) * r, hh * 0.6, sin(a) * r)
		P.part(n, P.box(Vector3(0.05, 0.3, 0.05)), c + Vector3(0, 0.12, 0), Color("6ad8ff"), Vector3.ONE, Vector3(0, 0, 0.5), false, 0.8)
		P.part(n, P.box(Vector3(0.05, 0.3, 0.05)), c - Vector3(0, 0.12, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -0.5), false, 0.8)
	P.bake(n)
	jolted.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _jolted_step(dt: float) -> void:
	for i in range(jolted.size() - 1, -1, -1):
		var d: Dictionary = jolted[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			jolted.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fizzle out at the end
		n.rotation.y += dt * 9.0   # (buzzing round)


func step(dt: float) -> void:
	if not jolted.is_empty():
		_jolted_step(dt)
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
					shock(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y += dt * 14.0   # the ball spins round
				(b.disc as Node3D).position.y = 1.7 + 0.2 * sin(minf(float(b.t) * 4.0, PI))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # TWIN ZAP: it zaps again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.coil_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
