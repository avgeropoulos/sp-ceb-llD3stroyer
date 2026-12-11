class_name Sprinklers
extends Node3D
## SPRINKLERS (SUNNY FARM): a garden sprinkler on a green pipe, with two spinning arms. It never moves.
##   * you:      touch it: SPLOOSH! A ring of water sprays out RING blocks all round. It never
##               hurts you. Then the sprinkler needs COOL s to fill up again (red light).
##   * bad guys: every one the spray reaches takes DMG, slips and holds still for STUN s (it
##               can't hurt you meanwhile) and pays PAY coin.
##   * FARMER KRAG (his farmyard has 4): a spray that reaches him (foes.gd `sprinkler_hit`) is the
##     only way to hurt him.
##   * at home (`home_fun`): the FLOWER SPRINKLER waters its flower bed: HOME_PAY coins a spray,
##     HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the spray goes
const BOSS_RING := 9.0         # ... the ones in FARMER KRAG's farmyard
const SPEED := 16.0            # how fast the spray spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var sprays := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var dries := 0
var home_fun := false
var home_paid := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.sprinkler_spots:
		add(p, RING)


## The FLOWER SPRINKLER at home: a flat free spot near the house. [where it stands] or [].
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
	var pipe := Node3D.new()
	node.add_child(pipe)
	P.part(pipe, P.cyl(0.55, 0.62, 0.16, 14), Vector3(0, 0.08, 0), Color("3a3f4f"))
	P.part(pipe, P.cyl(0.11, 0.11, 1.0, 10), Vector3(0, 0.66, 0), Color("3cb85a"))
	P.part(pipe, P.cyl(0.16, 0.16, 0.16, 10), Vector3(0, 0.3, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)   # the tap
	P.part(pipe, P.box(Vector3(0.36, 0.08, 0.08)), Vector3(0.18, 0.3, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(pipe)
	var disc := Node3D.new()   # the spinning head
	node.add_child(disc)
	disc.position = Vector3(0, 1.2, 0)
	P.part(disc, P.cyl(0.2, 0.2, 0.22, 12), Vector3.ZERO, Color("d9a91e"))
	for sx in [-1.0, 1.0]:
		P.part(disc, P.box(Vector3(0.62, 0.09, 0.09)), Vector3(sx * 0.4, 0.03, 0), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
		P.part(disc, P.box(Vector3(0.09, 0.2, 0.09)), Vector3(sx * 0.68, 0.1, 0), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the FLOWER SPRINKLER's flower bed
		var bed := Node3D.new()
		node.add_child(bed)
		for k in 8:
			var a := k * TAU / 8.0
			var at := Vector3(cos(a) * 1.7, 0, sin(a) * 1.7)
			P.part(bed, P.cyl(0.04, 0.04, 0.5, 6), at + Vector3(0, 0.25, 0), Color("3cb85a"), Vector3.ONE, Vector3.ZERO, false)
			P.part(bed, P.sph(0.17), at + Vector3(0, 0.55, 0), Color(["ff5c9a", "ffd23a", "ffffff", "c8a0ff"][k % 4]))
			P.part(bed, P.sph(0.07), at + Vector3(0, 0.6, 0.12), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, false)
		P.bake(bed)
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
	mat.albedo_color = Color("8fd8ff")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.12), Vector3(0, 1.05, 0.14), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.12), Vector3(0, 1.05, 0.14), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this sprinkler's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.spray_far(game)


## Ring it. The tests call it too.
func spray(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	sprays += 1
	b.echo = Workshop.spray_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.flower_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.flower_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SPLISH SPLASH! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 0.8, 0), Color("ff5c9a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SPLOOSH!", Color("8fd8ff"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("swap", -2)
		game.sfx("item", -8)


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
			if f.kind == "farmkrag" and not b.boss and f.sprinkler_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.spray_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.spray_stun(game))
		var pay: int = PAY + Workshop.spray_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "SPLASH!", Color("8fd8ff"), 48, 0.8)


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
					spray(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 14.0
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # TWIRL: it sprays again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.y += dt * 14.0 * exp(-float(b.t) * 2.0)
				if float(b.t) >= COOL - Workshop.spray_cool(game):
					b.state = "ready"
					dries += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
