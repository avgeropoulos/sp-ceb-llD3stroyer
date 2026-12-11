class_name HeroBeacons
extends Node3D
## HERO BEACONS (HERO CITY): a big spotlight on a pole with a gold star on it. It never moves away.
##   * you:      touch it: FLASH! The lamp spins and a ring of bright hero light spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to charge up again (red light).
##   * bad guys: every one the light reaches takes DMG and gets caught in a HERO NET for STUN s
##               (it can't hurt you meanwhile), and it pays PAY coin.
##   * CAPE KRAG (his hideout has 4): a flash that reaches him (foes.gd `beacon_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the HERO BEACON (a beacon by a red cape on a stand):
##     HOME_PAY coins a flash, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in CAPE KRAG's hideout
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
var flashes := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var netted: Array = []        # {foe, t, node}: bad guys caught in a hero net right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.beacon_spots:
		add(p, RING)


## The HERO BEACON at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a round base and a blue pole
	node.add_child(body)
	P.part(body, P.cyl(0.6, 0.66, 0.16, 18), Vector3(0, 0.08, 0), Color("3a6ae8"))
	P.part(body, P.cyl(0.4, 0.4, 0.03, 18), Vector3(0, 0.175, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.07, 0.09, 1.2, 10), Vector3(0, 0.75, 0), Color("8a90a8"))
	P.bake(body)
	var disc := Node3D.new()   # the spotlight with a gold star on the front: it spins when it flashes
	node.add_child(disc)
	disc.position = Vector3(0, 1.5, 0)
	P.part(disc, P.cyl(0.3, 0.22, 0.4, 14), Vector3.ZERO, Color("3a3f4f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(disc, P.cyl(0.27, 0.27, 0.03, 14), Vector3(0, 0, 0.21), Color("fff4a8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.9)
	for k in 5:
		var a := k * TAU / 5.0 - PI / 2
		P.part(disc, P.cyl(0.0, 0.06, 0.16, 4), Vector3(cos(a) * 0.08, -sin(a) * 0.08, 0.24), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -a - PI / 2), false, 0.5)
	P.bake(disc)
	if home_fun:   # the HERO BEACON: a red hero cape on a little stand next to it
		var cape := Node3D.new()
		node.add_child(cape)
		P.part(cape, P.cyl(0.04, 0.04, 1.0, 8), Vector3(1.6, 0.5, 0.1), Color("8a90a8"))
		P.part(cape, P.box(Vector3(0.5, 0.06, 0.06)), Vector3(1.6, 1.0, 0.1), Color("8a90a8"))
		P.part(cape, P.cyl(0.25, 0.4, 0.8, 12), Vector3(1.6, 0.6, 0.06), Color("e8413b"), Vector3(1, 1, 0.3))
		P.part(cape, P.sph(0.09), Vector3(1.6, 0.75, 0.16), Color("ffd23a"), Vector3(1, 1, 0.3), Vector3.ZERO, false, 0.4)
		P.bake(cape)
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
	mat.albedo_color = Color("ffd23a")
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


## How far this beacon's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.beacon_far(game)


## Flash it: FLASH! The tests call it too.
func flash(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	flashes += 1
	b.echo = Workshop.beacon_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.signal_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.signal_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "HERO TIME! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "FLASH!", Color("ffd23a"), 56, 1.0)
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
	for c: String in ["ffd23a", "3a6ae8", "e8413b", "fdfdf4"]:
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
			if f.kind == "capekrag" and not b.boss and f.beacon_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.beacon_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.beacon_stun(game))
			_net(f, STUN + Workshop.beacon_stun(game))
		var pay: int = PAY + Workshop.beacon_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "CAUGHT!", Color("ffd23a"), 48, 0.8)


## Catch a bad guy in a hero net for `t` s: a net drops over it, then it slips away.
func _net(f, t: float) -> void:
	for d: Dictionary in netted:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the net over it, sized to it
	add_child(n)
	var P := Toys
	var r: float = maxf(0.35, f.hw * 1.15)
	var hh: float = maxf(0.5, f.height)
	P.part(n, P.cyl(r, r, 0.04, 14), Vector3(0, 0.05, 0), Color("c8c8d8"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:   # bands over the top, criss-cross
		P.part(n, P.cyl(0.025, 0.025, r * 2.0 + hh * 1.6, 5), Vector3(0, hh * 0.55, 0), Color("c8c8d8"), Vector3(1, 1, 1), Vector3(0, k * PI / 3.0, PI / 2), false)
		P.part(n, P.cyl(0.025, 0.025, hh * 1.1, 5), Vector3(cos(k * TAU / 3.0) * r, hh * 0.5, sin(k * TAU / 3.0) * r), Color("c8c8d8"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.07), Vector3(0, hh * 1.05, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	P.bake(n)
	netted.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _netted_step(dt: float) -> void:
	for i in range(netted.size() - 1, -1, -1):
		var d: Dictionary = netted[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			netted.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and it slips away at the end


func step(dt: float) -> void:
	if not netted.is_empty():
		_netted_step(dt)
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
					flash(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y += dt * 12.0   # the lamp spins round
				(b.disc as Node3D).position.y = 1.5 + 0.3 * sin(minf(float(b.t) * 4.0, PI))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE FLASH: it flashes again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.beacon_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
