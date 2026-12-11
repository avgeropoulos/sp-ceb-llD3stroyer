class_name PaintBuckets
extends Node3D
## PAINT BUCKETS (ART PARK): a giant bucket of paint on a little stand. It never moves.
##   * you:      touch it: SPLASH! It tips and a ring of rainbow paint spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to fill up again (red light).
##   * bad guys: every one the paint reaches takes DMG and SPINS round and round, all dizzy, in a puddle
##               of paint for STUN s (it can't hurt you meanwhile), then stops, and pays PAY coin.
##   * PAINT KRAG (his art studio has 4): paint that reaches him (foes.gd `bucket_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the PAINT EASEL (a paint bucket by an easel with a picture on it):
##     HOME_PAY coins a splash, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the paint goes
const BOSS_RING := 9.0         # ... the ones in PAINT KRAG's art studio
const SPEED := 16.0            # how fast the paint spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var splashes := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var restocks := 0
var home_fun := false
var home_paid := 0
var spinners: Array = []        # {foe, t, node}: bad guys spinning round in a puddle of paint right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.bucket_spots:
		add(p, RING)


## The PAINT EASEL at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # the stand: a little wooden crate with paint drips
	node.add_child(body)
	P.part(body, P.box(Vector3(1.0, 0.4, 1.0)), Vector3(0, 0.2, 0), Color("c8945a"))
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		P.part(body, P.box(Vector3(0.12, 0.22, 0.03)), Vector3(cos(a) * 0.51, 0.28, sin(a) * 0.51), Color(["ff5aa8", "5ab8ff", "ffd23a", "5ef08a"][k]), Vector3.ONE, Vector3(0, -a + PI / 2, 0), false)
	P.bake(body)
	var disc := Node3D.new()   # the bucket: it tips over when it splashes
	node.add_child(disc)
	disc.position = Vector3(0, 0.4, 0)
	P.part(disc, P.cyl(0.42, 0.36, 0.7, 16), Vector3(0, 0.35, 0), Color("dfe4ee"))
	P.part(disc, P.cyl(0.4, 0.4, 0.04, 16), Vector3(0, 0.69, 0), Color("ff5aa8"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:   # drips of paint down the side
		var a := k * 0.7 - 0.7
		P.part(disc, P.box(Vector3(0.1, 0.25 + k * 0.08, 0.03)), Vector3(sin(a) * 0.41, 0.56 - k * 0.04, cos(a) * 0.41), Color(["ff5aa8", "5ab8ff", "ffd23a"][k]), Vector3.ONE, Vector3(0, a, 0), false)
	P.part(disc, P.cyl(0.02, 0.02, 0.9, 6), Vector3(0, 0.85, 0), Color("3a3f4f"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	P.part(disc, P.box(Vector3(0.06, 0.6, 0.06)), Vector3(0.2, 0.9, 0.15), Color("c8945a"), Vector3.ONE, Vector3(0.3, 0, -0.3), false)
	P.part(disc, P.box(Vector3(0.1, 0.16, 0.08)), Vector3(0.3, 1.2, 0.24), Color("ffd23a"), Vector3.ONE, Vector3(0.3, 0, -0.3), false)
	P.bake(disc)
	if home_fun:   # the PAINT EASEL: an easel with a happy picture on it
		var easel := Node3D.new()
		node.add_child(easel)
		for sx in [-1.0, 1.0]:
			P.part(easel, P.box(Vector3(0.06, 1.7, 0.06)), Vector3(1.5 + sx * 0.32, 0.82, 0.1), Color("c8945a"), Vector3.ONE, Vector3(-0.15, 0, sx * -0.12))
		P.part(easel, P.box(Vector3(0.06, 1.5, 0.06)), Vector3(1.5, 0.72, -0.2), Color("c8945a"), Vector3.ONE, Vector3(0.35, 0, 0))
		P.part(easel, P.box(Vector3(0.9, 0.7, 0.05)), Vector3(1.5, 1.15, 0.2), Color("fdfdf4"), Vector3.ONE, Vector3(-0.15, 0, 0))
		P.part(easel, P.sph(0.13), Vector3(1.32, 1.28, 0.25), Color("ffd23a"), Vector3(1, 1, 0.2), Vector3(-0.15, 0, 0), false)
		P.part(easel, P.box(Vector3(0.8, 0.18, 0.02)), Vector3(1.5, 0.92, 0.26), Color("5ef08a"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
		P.part(easel, P.sph(0.1), Vector3(1.66, 1.12, 0.25), Color("e8413b"), Vector3(1, 1, 0.2), Vector3(-0.15, 0, 0), false)
		P.bake(easel)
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
	mat.albedo_color = Color("ff5aa8")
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


## How far this bucket's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.bucket_far(game)


## Tip it: SPLASH! The tests call it too.
func splash(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	splashes += 1
	b.echo = Workshop.bucket_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.easel_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.easel_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "MASTERPIECE! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ff5aa8"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SPLASH!", Color("5ab8ff"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("stomp", -2)
		game.sfx("item", -8)
	for c: String in ["ff5aa8", "5ab8ff", "ffd23a", "5ef08a"]:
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
			if f.kind == "paintkrag" and not b.boss and f.bucket_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.bucket_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.bucket_stun(game))
			_spin(f, STUN + Workshop.bucket_stun(game))
		var pay: int = PAY + Workshop.bucket_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "SPLAT!", Color("ff5aa8"), 48, 0.8)


## Splash a bad guy for `t` s: it spins round and round in a puddle of paint, then stops.
func _spin(f, t: float) -> void:
	for d: Dictionary in spinners:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the puddle of paint under it
	add_child(n)
	var c := Color(["ff5aa8", "5ab8ff", "ffd23a", "5ef08a"][f.get_instance_id() % 4])
	Toys.part(n, Toys.cyl(0.6, 0.6, 0.03, 14), Vector3(0, 0.03, 0), c, Vector3.ONE, Vector3.ZERO, false)
	Toys.part(n, Toys.cyl(0.25, 0.25, 0.03, 10), Vector3(0.55, 0.03, 0.2), c, Vector3.ONE, Vector3.ZERO, false)
	n.global_position = f.global_position
	spinners.append({"foe": f, "t": t, "node": n})


func _spinners_step(dt: float) -> void:
	for i in range(spinners.size() - 1, -1, -1):
		var d: Dictionary = spinners[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			spinners.remove_at(i)
			continue
		(d.node as Node3D).global_position = f.global_position
		if f.spin_t <= 0.0 and float(d.t) > 0.5:   # round and round, all dizzy
			f.spin(0.5, "side")


func step(dt: float) -> void:
	if not spinners.is_empty():
		_spinners_step(dt)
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
					splash(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.z = -0.9 * sin(minf(float(b.t) * 5.0, PI))   # it tips over and back
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SPLASH: it splashes again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.bucket_cool(game):
					b.state = "ready"
					restocks += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
