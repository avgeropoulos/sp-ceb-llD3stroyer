class_name GiantClams
extends Node3D
## GIANT CLAMS (CORAL REEF): a big blue clam on the sea floor with a shiny pearl inside. It never moves.
##   * you:      touch it: SNAP! The shell slams shut and a ring of bubbles spreads out RING blocks
##               all round. It never hurts you. Then the clam needs COOL s to open again (red light).
##   * bad guys: every one the bubbles reach takes DMG, is wrapped up in a PEARL for STUN s (it holds
##               still and can't hurt you meanwhile) and pays PAY coin.
##   * OCTO KRAG (his grotto has 4): a snap that reaches him (foes.gd `clam_hit`) is the only way to
##     hurt him.
##   * at home (`home_fun`): the PEARL CLAM: HOME_PAY coins a snap, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the bubbles go
const BOSS_RING := 9.0         # ... the ones in OCTO KRAG's grotto
const SPEED := 16.0            # how fast the bubbles spread (blocks a second)
const STUN := 3.0
const OPEN := 0.85             # how wide the shell stands open
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var snaps := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var opens := 0
var home_fun := false
var home_paid := 0
var pearls: Array = []          # {foe, node, t}: bad guys wrapped in pearls right now (the foe is hidden, a pearl wobbles in its place)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.clam_spots:
		add(p, RING)


## The PEARL CLAM at home: a flat free spot near the house. [where it stands] or [].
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
	var stand := Node3D.new()   # the bottom shell, with the pearl in it
	node.add_child(stand)
	P.part(stand, P.sph(0.75), Vector3(0, 0.22, 0), Color("4a8ad8"), Vector3(1.0, 0.4, 0.85))
	for k in 5:   # ridges on the shell
		var a := -0.9 + k * 0.45
		P.part(stand, P.box(Vector3(0.06, 0.1, 0.62)), Vector3(sin(a) * 0.55, 0.1, cos(a) * 0.1), Color("2a5aa8"), Vector3.ONE, Vector3(0, a, 0), false)
	P.part(stand, P.sph(0.6), Vector3(0, 0.32, 0), Color("ffc8d8"), Vector3(1.0, 0.25, 0.8))
	P.part(stand, P.sph(0.22), Vector3(0, 0.48, 0.05), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, true, 0.5)
	P.bake(stand)
	var disc := Node3D.new()   # the top shell: it hinges at the back and snaps shut
	node.add_child(disc)
	disc.position = Vector3(0, 0.3, -0.6)
	disc.rotation.x = -OPEN
	P.part(disc, P.sph(0.75), Vector3(0, 0.0, 0.6), Color("5a9ae8"), Vector3(1.0, 0.4, 0.85))
	for k in 5:
		var a := -0.9 + k * 0.45
		P.part(disc, P.box(Vector3(0.06, 0.1, 0.62)), Vector3(sin(a) * 0.55, 0.18, 0.6 + cos(a) * 0.1), Color("2a5aa8"), Vector3.ONE, Vector3(0, a, 0), false)
	P.bake(disc)
	if home_fun:   # the PEARL CLAM: a ring of little shells and starfish round it
		var shells := Node3D.new()
		node.add_child(shells)
		for k in 8:
			var a := k * TAU / 8.0
			var at := Vector3(cos(a) * 1.7, 0, sin(a) * 1.7)
			if k % 2 == 0:
				P.part(shells, P.sph(0.18), at + Vector3(0, 0.08, 0), Color(["ffc8d8", "ffe36a"][k % 4 / 2]), Vector3(1, 0.4, 0.8))
			else:
				for m in 5:
					var sb := m * TAU / 5.0
					P.part(shells, P.box(Vector3(0.08, 0.05, 0.26)), at + Vector3(cos(sb) * 0.1, 0.04, sin(sb) * 0.1), Color("ff8a5a"), Vector3.ONE, Vector3(0, -sb + PI / 2, 0), false)
		P.bake(shells)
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
	mat.albedo_color = Color("9fe0ff")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.1), Vector3(0, 0.25, 0.78), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(0, 0.25, 0.78), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this clam's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.clam_far(game)


## Snap it shut. The tests call it too.
func snap(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	snaps += 1
	b.echo = Workshop.clam_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.pearl_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.pearl_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "A PEARL! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("9fe0ff"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SNAP!", Color("9fe0ff"), 56, 1.0)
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
		game.sfx("swap", -6)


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
			if f.kind == "octokrag" and not b.boss and f.clam_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.clam_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.clam_stun(game))
			_pearl(f, STUN + Workshop.clam_stun(game))
		var pay: int = PAY + Workshop.clam_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "A PEARL!", Color("fdfdf4"), 48, 0.8)


## Wrap a bad guy up in a pearl for `t` s: hide it and put a big wobbling pearl where it stands.
func _pearl(f, t: float) -> void:
	for fr: Dictionary in pearls:
		if fr.foe == f:
			fr.t = maxf(float(fr.t), t)
			return
	var n := Node3D.new()
	add_child(n)
	Toys.part(n, Toys.sph(0.4), Vector3(0, 0.4, 0), Color("fdf4f8"), Vector3.ONE, Vector3.ZERO, true, 0.35)
	Toys.part(n, Toys.sph(0.1), Vector3(-0.14, 0.58, 0.28), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 1.0)
	Toys.bake(n)
	n.scale = Vector3.ONE * clampf(f.height * 1.2, 1.0, 2.4)
	n.global_position = f.global_position
	f.visible = false
	pearls.append({"foe": f, "node": n, "t": t, "hop": 0.0})


func _pearls_step(dt: float) -> void:
	for i in range(pearls.size() - 1, -1, -1):
		var fr: Dictionary = pearls[i]
		var f = fr.foe
		fr.t = float(fr.t) - dt
		fr.hop = float(fr.hop) + dt
		var gone: bool = not is_instance_valid(f) or f.dying >= 0 or float(fr.t) <= 0.0
		if gone:
			if is_instance_valid(f):
				f.visible = true
				if f.dying < 0:
					game.fx.burst(f.position + Vector3(0, 0.6, 0), Color("9fe0ff"), 10, 4, 4)
			(fr.node as Node3D).queue_free()
			pearls.remove_at(i)
			continue
		var n: Node3D = fr.node
		n.global_position = f.global_position + Vector3(0, sin(float(fr.hop) * 3.0) * 0.12, 0)
		n.rotation.z = sin(float(fr.hop) * 4.0) * 0.15


func step(dt: float) -> void:
	if not pearls.is_empty():
		_pearls_step(dt)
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
					snap(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.x = -OPEN * clampf(1.0 - float(b.t) * 10.0, 0.0, 1.0)
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SNAP: it snaps again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.x = -OPEN * clampf((float(b.t) - (COOL - Workshop.clam_cool(game)) + 0.6) / 0.6, 0.0, 1.0)
				if float(b.t) >= COOL - Workshop.clam_cool(game):
					(b.disc as Node3D).rotation.x = -OPEN
					b.state = "ready"
					opens += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
