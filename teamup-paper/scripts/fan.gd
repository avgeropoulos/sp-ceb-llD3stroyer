class_name Fans
extends Node3D
## BIG FANS (WINDY HILL): a big blue fan in a round cage. It never moves.
##   * you:      touch it and it blows down its lane for BLOW s: WHOOSH! The wind never hurts
##               or pushes you. Then it needs COOL s to rest (red light).
##   * bad guys: every one in the lane takes DMG once, pays PAY coin, and is blown along the
##               lane (PUSH blocks a second) for as long as the fan blows. It can't hurt you
##               meanwhile.
##   * BALLOON KRAG (his yard has 4, all pointing at the middle): wind that reaches him
##     (foes.gd `wind_hit`) is the only way to hurt him.
##   * at home (`home_fun`): the KITE FAN blows a kite up high: it pays HOME_PAY coins when it
##     gets to the top, HOME_MAX times a visit.

const R := 1.0                 # how close you have to be to switch it on
const REACH := 10.0            # how far the wind goes
const WIDE := 1.4              # ... and how far to each side
const BLOW := 2.5              # how long it blows
const COOL := 3.5
const PUSH := 6.0              # how fast a bad guy is blown along
const DMG := 4
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5
const KITE_TOP := 5.0          # how high the kite at home flies

var game
var level: Level
var list: Array = []           # {pos, dir, reach, node, blades, green, red, state ("ready" / "blow" / "cool"), t, hit, boss}
var blows := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var rests := 0
var pushed := 0.0              # how far bad guys have been blown, all together
var home_fun := false
var kite: Node3D
var kite_base := Vector3.ZERO
var kite_h := 0.0
var kite_tops := 0
var kite_paid := 0
var kite_done := false         # (this blow already paid)
var puff_t := 0.0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for r: Array in lv.fan_spots:
		add(r[0], r[1], REACH)


## The KITE FAN at home: a flat free lane near the house. [where the fan stands, the way it blows] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var len := REACH + 1.0
	for off: Vector2i in [Vector2i(26, 10), Vector2i(-21, -8), Vector2i(24, -8), Vector2i(-23, 12), Vector2i(16, 22), Vector2i(-16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42), Vector2i(18, 44), Vector2i(-18, 44), Vector2i(52, 0), Vector2i(-52, 0)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5:
			continue
		for dir: Vector3 in [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]:
			var ok := true
			var mid := p + dir * (len * 0.5)
			for a: Vector3 in avoid:
				if mid.distance_to(a) < len * 0.5 + 6.0:
					ok = false
			var side := Vector3(-dir.z, 0, dir.x)
			for k in range(-2, int(ceilf(len)) + 2):
				for w in range(-2, 3):
					var q := p + dir * k + side * w
					if ok and (not Bunny._free(lv, q) or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 2, floori(q.z)) != Level.AIR or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 3, floori(q.z)) != Level.AIR):
						ok = false
			if ok:
				return [p, dir]
	return []


## The kite at home: a red diamond with a tail of bows, on a string from a little peg.
func add_kite(p: Vector3) -> void:
	var P := Toys
	var peg := Node3D.new()
	add_child(peg)
	peg.position = p
	P.part(peg, P.cyl(0.08, 0.1, 0.3, 8), Vector3(0, 0.15, 0), Color("8a5a35"))
	P.bake(peg)
	kite = Node3D.new()
	add_child(kite)
	kite_base = p + Vector3(0, 1.2, 0)
	kite.position = kite_base
	P.part(kite, P.box(Vector3(0.9, 0.9, 0.05)), Vector3.ZERO, Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 4))
	P.part(kite, P.box(Vector3(1.24, 0.05, 0.06)), Vector3.ZERO, Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(kite, P.box(Vector3(0.05, 1.24, 0.06)), Vector3.ZERO, Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		P.part(kite, P.box(Vector3(0.22, 0.1, 0.04)), Vector3(0.08 * (1 if k % 2 == 0 else -1), -0.85 - k * 0.25, 0), [Color("ffd23a"), Color("3f6fd8"), Color("3fbf5f")][k], Vector3.ONE, Vector3.ZERO, false)
	P.bake(kite)


func add(p: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var P := Toys
	dir.y = 0
	dir = dir.normalized()
	var b := {"pos": p, "dir": dir, "reach": reach, "state": "ready", "t": 0.0, "hit": [], "boss": false}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	node.rotation.y = atan2(dir.x, dir.z)
	var body := Node3D.new()
	node.add_child(body)
	P.part(body, P.box(Vector3(1.2, 0.3, 0.9)), Vector3(0, 0.15, 0), Color("3a3f4f"))
	P.part(body, P.box(Vector3(0.3, 0.9, 0.3)), Vector3(0, 0.7, -0.1), Color("3f6fd8"))
	P.part(body, P.cyl(1.05, 1.05, 0.3, 20), Vector3(0, 1.5, 0), Color("3f6fd8"), Vector3.ONE, Vector3(PI / 2, 0, 0))   # the cage
	P.part(body, P.cyl(0.92, 0.92, 0.32, 20), Vector3(0, 1.5, 0), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.bake(body)
	var blades := Node3D.new()
	node.add_child(blades)
	blades.position = Vector3(0, 1.5, 0.18)
	for k in 4:
		P.part(blades, P.box(Vector3(0.34, 0.8, 0.05)), Vector3(sin(k * PI / 2) * 0.45, cos(k * PI / 2) * 0.45, 0), Color("dff4ff"), Vector3.ONE, Vector3(0, 0.3, -k * PI / 2), false)
	P.part(blades, P.sph(0.16), Vector3.ZERO, Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(blades)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.13), Vector3(0, 2.68, 0), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.13), Vector3(0, 2.68, 0), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["blades"] = blades
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## Is this spot in the wind of fan b? (hw: how wide the thing standing there is)
func in_lane(b: Dictionary, at: Vector3, hw: float) -> bool:
	var dir: Vector3 = b.dir
	var rel: Vector3 = at - (b.pos as Vector3)
	var along := rel.dot(dir)
	var across := absf(rel.x * -dir.z + rel.z * dir.x)
	return along > 0.5 and along < float(b.reach) + hw + Workshop.fan_far(game) and across < WIDE + hw + Workshop.fan_wide(game)


## How long this fan blows.
func blow_time() -> float:
	return BLOW + Workshop.fan_time(game)


## Switch it on. The tests call it too.
func blow(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	b.state = "blow"
	b.t = 0.0
	b.hit = []
	b.boss = false
	blows += 1
	kite_done = false
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	game.sfx("swap", -2)
	if (b.pos as Vector3).distance_to(game.leader().position) < 34.0:
		game.fx.text((b.pos as Vector3) + Vector3(0, 3.2, 0), "WHOOSH!", Color("9fe0ff"), 60, 0.9)
	return true


func _wind(b: Dictionary, dt: float) -> void:
	var p0: Vector3 = b.pos
	var dir: Vector3 = b.dir
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - p0.y) > 2.5 + (f.height if f.is_boss else 0.0):
			continue
		if not in_lane(b, f.position, f.hw):
			continue
		if f.is_boss:
			if f.kind == "balloonkrag" and not b.boss and f.wind_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if not (b.hit as Array).has(f.get_instance_id()):
			(b.hit as Array).append(f.get_instance_id())
			f.safe_t = 0
			f.hurt(DMG + Workshop.fan_dmg(game), game)
			foe_hits += 1
			var pay: int = PAY + Workshop.fan_coins(game)
			paid += pay
			game.coins += pay
			game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "WHOOSH!", Color("9fe0ff"), 48, 0.8)
			if f.dying >= 0:
				continue
		f.stuck_t = maxf(f.stuck_t, 0.25)   # it can't walk or hurt you in the wind
		var q: Vector3 = f.position + dir * PUSH * dt
		if Bunny._free(level, q + dir * f.hw):
			f.position = q
			pushed += PUSH * dt


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	if kite != null:   # the kite sinks back down by itself
		var up := false
		for b: Dictionary in list:
			if b.state == "blow":
				up = true
		kite_h = clampf(kite_h + (dt * KITE_TOP / (BLOW * 0.7) if up else -dt * 1.6), 0.0, KITE_TOP)
		kite.position = kite_base + Vector3(0, kite_h, 0) + (list[0].dir as Vector3) * (kite_h * 0.25)
		kite.rotation.z = 0.15 * sin(Time.get_ticks_msec() * 0.004) * (1.0 if kite_h > 0.1 else 0.0)
		if home_fun and up and kite_h >= KITE_TOP and not kite_done:
			kite_done = true
			kite_tops += 1
			if kite_paid < HOME_MAX + Workshop.kite_more(game):
				kite_paid += 1
				var win: int = HOME_PAY + Workshop.kite_coins(game)
				game.coins += win
				game.fx.text(kite.position + Vector3(0, 1.0, 0), "UP HIGH! +%d" % win, Color("ffd23a"), 64, 1.2)
				game.sfx("coin")
			else:
				game.fx.text(kite.position + Vector3(0, 1.0, 0), "UP HIGH!", Color("fdfdf4"), 56, 1.0)
	for b: Dictionary in list:
		match b.state:
			"ready":
				var p0: Vector3 = b.pos
				if absf(l.position.y - p0.y) > 1.6:
					continue
				if Vector2(l.position.x - p0.x, l.position.z - p0.z).length() < R + l.hw:
					blow(b)
			"blow":
				b.t = float(b.t) + dt
				(b.blades as Node3D).rotation.z += dt * 26.0
				_wind(b, dt)
				puff_t -= dt
				if puff_t <= 0 and (b.pos as Vector3).distance_to(l.position) < 34.0:   # little white puffs flying down the lane
					puff_t = 0.12
					var along: float = fposmod(float(b.t) * PUSH * 2.0, float(b.reach))
					game.fx.burst((b.pos as Vector3) + (b.dir as Vector3) * along + Vector3(0, 1.2, 0), Color("f4fbff"), 2, 2, 0, 0.8)
				if float(b.t) >= blow_time():
					b.state = "cool"
					b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.blades as Node3D).rotation.z += dt * 26.0 * maxf(0.0, 1.0 - float(b.t) / 1.5)
				if float(b.t) >= COOL - Workshop.fan_cool(game):
					b.state = "ready"
					rests += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
