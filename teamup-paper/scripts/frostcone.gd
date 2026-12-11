class_name FrostCones
extends Node3D
## FROST CONES (ICE CREAM ISLAND): a giant ice cream cone with a frosty scoop. It never moves.
##   * you:      touch it: BRRR! Its scoop wobbles and a ring of icy frost spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to fill up again (red light).
##   * bad guys: every one the frost reaches takes DMG and gets FROZEN in a block of ice for STUN s
##               (it can't hurt you meanwhile), then thaws out, and pays PAY coin.
##   * SCOOP KRAG (his ice cream parlour has 4): frost that reaches him (foes.gd `cone_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the SUNDAE STAND (a frost cone by a striped ice cream cart):
##     HOME_PAY coins a blast, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the frost goes
const BOSS_RING := 9.0         # ... the ones in SCOOP KRAG's ice cream parlour
const SPEED := 16.0            # how fast the frost spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var blasts := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var refills := 0
var home_fun := false
var home_paid := 0
var chillers: Array = []        # {foe, t, node}: bad guys frozen in a block of ice right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.cone_spots:
		add(p, RING)


## The SUNDAE STAND at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # the cone: a criss-cross waffle cone on a little icy stand
	node.add_child(body)
	P.part(body, P.cyl(0.55, 0.6, 0.12, 14), Vector3(0, 0.06, 0), Color("bfe8ff"))
	P.part(body, P.cyl(0.44, 0.08, 1.0, 14), Vector3(0, 0.62, 0), Color("d89a50"))
	for k in 3:   # waffle lines round the cone
		var rr := 0.17 + k * 0.1
		P.part(body, P.cyl(rr + 0.02, rr + 0.02, 0.05, 14), Vector3(0, 0.4 + k * 0.25, 0), Color("a86a30"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the scoops: they wobble when it blasts
	node.add_child(disc)
	disc.position = Vector3(0, 1.12, 0)
	P.part(disc, P.sph(0.5), Vector3(0, 0.1, 0), Color("bfe8ff"), Vector3(1, 0.85, 1))
	P.part(disc, P.sph(0.36), Vector3(0, 0.55, 0), Color("ff9fc0"), Vector3(1, 0.85, 1))
	P.part(disc, P.sph(0.1), Vector3(0, 0.88, 0), Color("e8413b"))
	for k in 8:
		var a := k * 2.4
		P.part(disc, P.box(Vector3(0.1, 0.03, 0.03)), Vector3(cos(a) * 0.3, 0.45 + (k % 3) * 0.1, sin(a) * 0.3), Color(["5ab8ff", "ffd23a", "5ef08a"][k % 3]), Vector3.ONE, Vector3(0, a, 0), false)
	P.bake(disc)
	if home_fun:   # the SUNDAE STAND: a little striped ice cream cart with a sunshade
		var cart := Node3D.new()
		node.add_child(cart)
		P.part(cart, P.box(Vector3(0.9, 0.6, 0.6)), Vector3(1.5, 0.5, 0.1), Color("fdfdf4"))
		for k in 3:
			P.part(cart, P.box(Vector3(0.12, 0.6, 0.62)), Vector3(1.2 + k * 0.3, 0.5, 0.1), Color("ff9fc0"), Vector3.ONE, Vector3.ZERO, false)
		for sx in [-1.0, 1.0]:
			P.part(cart, P.cyl(0.16, 0.16, 0.06, 12), Vector3(1.5 + sx * 0.3, 0.16, 0.42), Color("3a3f4f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		P.part(cart, P.cyl(0.03, 0.03, 1.1, 6), Vector3(1.5, 1.3, 0.1), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(cart, P.cyl(0.0, 0.7, 0.3, 12), Vector3(1.5, 1.9, 0.1), Color("5ab8ff"))
		P.bake(cart)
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
	mat.albedo_color = Color("a8e8ff")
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


## How far this cone's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.cone_far(game)


## Blast it: BRRR! The tests call it too.
func blast(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	blasts += 1
	b.echo = Workshop.cone_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.cart_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.cart_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "YUMMY! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("a8e8ff"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "BRRR!", Color("a8e8ff"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("zap", -4)
		game.sfx("item", -8)
	for c: String in ["a8e8ff", "ffffff", "ff9fc0", "fff4a8"]:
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
			if f.kind == "scoopkrag" and not b.boss and f.cone_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.cone_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.cone_stun(game))
			_chill(f, STUN + Workshop.cone_stun(game))
		var pay: int = PAY + Workshop.cone_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "FROZEN!", Color("a8e8ff"), 48, 0.8)


## Freeze a bad guy in a block of ice for `t` s, then it thaws out.
func _chill(f, t: float) -> void:
	for d: Dictionary in chillers:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the ice block round it
	add_child(n)
	var w: float = maxf(0.7, f.hw * 2.2)
	var hgt: float = maxf(0.8, f.height * 1.1)
	var ice := MeshInstance3D.new()   # see-through, so you can still see who's stuck inside
	ice.mesh = Toys.box(Vector3(w, hgt, w))
	ice.position = Vector3(0, hgt * 0.5, 0)
	ice.material_override = _ice_mat()
	ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(ice)
	Toys.part(n, Toys.box(Vector3(w * 0.3, 0.05, 0.02)), Vector3(-w * 0.2, hgt * 0.8, w * 0.51), Color("ffffff"), Vector3.ONE, Vector3(0, 0, 0.6), false, 0.8)
	n.global_position = f.global_position
	chillers.append({"foe": f, "t": t, "node": n})


static var _ice: StandardMaterial3D

static func _ice_mat() -> StandardMaterial3D:
	if _ice == null:   # one shared material: a new material on a phone costs a hitch
		_ice = StandardMaterial3D.new()
		_ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ice.albedo_color = Color(0.75, 0.92, 1.0, 0.4)
		_ice.roughness = 0.15
		_ice.emission_enabled = true
		_ice.emission = Color(0.3, 0.45, 0.55)
	return _ice


func _chillers_step(dt: float) -> void:
	for i in range(chillers.size() - 1, -1, -1):
		var d: Dictionary = chillers[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			chillers.remove_at(i)
			continue
		(d.node as Node3D).global_position = f.global_position
		(d.node as Node3D).scale = Vector3.ONE * (1.0 if float(d.t) > 0.5 else 0.6 + 0.8 * float(d.t))   # melting at the end


func step(dt: float) -> void:
	if not chillers.is_empty():
		_chillers_step(dt)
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
					blast(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.z = 0.3 * sin(float(b.t) * 18.0) * exp(-float(b.t) * 3.0)
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE BLAST: it blasts again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.cone_cool(game):
					b.state = "ready"
					refills += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
