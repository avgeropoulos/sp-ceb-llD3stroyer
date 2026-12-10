class_name PunchBoxes
extends Node3D
## PUNCH BOXES (FUN HOUSE): a striped box with a big red boxing glove on a spring. It never
## moves.
##   * you:      touch the box and, after a tiny wind-up, the glove springs out down its lane:
##               POW! It never hurts you. Then it needs COOL s to wind back up (red light).
##   * bad guys: every one in the lane takes DMG, is knocked flying and pays PAY coin.
##   * GIGGLE KRAG (his fun house has 4, all pointing at the middle): punch him (foes.gd
##     `punch_hit`): the only time he can be hurt.

const R := 1.0                 # how close you have to be to set it off
const REACH := 7.0             # how far the glove goes
const WIDE := 0.9              # ... and how far to each side it hits
const WIND := 0.25             # the wind-up (seconds)
const OUT := 0.14              # how long the glove takes to get all the way out ...
const HOLD := 0.35             # ... stays there ...
const BACK := 0.5              # ... and takes to come back
const COOL := 3.0
const KNOCK := 11.0            # how fast a punched bad guy flies off
const DMG := 6
const PAY := 1
const HOME_PAY := 3            # the PUNCH BAG at home: a punch on the bag pays this
const HOME_MAX := 5            # ... this many times a visit

var game
var level: Level
var list: Array = []           # {pos, dir, reach, node, glove, spring, green, red, state ("ready" / "wind" / "out" / "hold" / "back" / "cool"), t, hit, boss}
var punches := 0               # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var rewinds := 0
var home_fun := false          # true for the one at home: every punch hits the PUNCH BAG
var bag: Node3D
var bag_t := 9.0
var bag_hits := 0
var bag_paid := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for r: Array in lv.punch_spots:
		add(r[0], r[1], REACH)


## The PUNCH BAG at home: a flat free lane near the house. [where the box stands, the way it punches] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var len := REACH + 2.0
	for off: Vector2i in [Vector2i(24, -8), Vector2i(-23, 12), Vector2i(26, 10), Vector2i(-21, -8), Vector2i(16, 22), Vector2i(-16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36)]:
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


## The PUNCH BAG: a fat striped bag on a post, right where the glove ends up.
func add_bag(p: Vector3) -> void:
	var P := Toys
	var post := Node3D.new()
	add_child(post)
	post.position = p
	P.part(post, P.box(Vector3(0.16, 3.0, 0.16)), Vector3(0, 1.5, 0.9), Color("8a5a35"))
	P.part(post, P.box(Vector3(0.14, 0.14, 1.0)), Vector3(0, 2.95, 0.45), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(post)
	bag = Node3D.new()
	add_child(bag)
	bag.position = p + Vector3(0, 2.9, 0)
	P.part(bag, P.box(Vector3(0.04, 0.5, 0.04)), Vector3(0, -0.25, 0), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
	P.part(bag, P.cyl(0.42, 0.36, 1.5, 12), Vector3(0, -1.25, 0), Color("e8413b"))
	P.part(bag, P.cyl(0.43, 0.41, 0.24, 12), Vector3(0, -1.0, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(bag, P.cyl(0.39, 0.38, 0.24, 12), Vector3(0, -1.6, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(bag)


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
	P.part(body, P.box(Vector3(1.1, 1.1, 1.0)), Vector3(0, 0.55, 0), Color("3f6fd8"))
	for k in 3:
		P.part(body, P.box(Vector3(1.12, 0.14, 1.02)), Vector3(0, 0.25 + k * 0.32, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.box(Vector3(0.7, 0.7, 0.06)), Vector3(0, 0.6, 0.5), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)   # the hole the glove lives in
	P.part(body, P.cyl(0.08, 0.08, 0.5, 8), Vector3(0.62, 0.7, -0.2), Color("c4cede"), Vector3.ONE, Vector3(0, 0, PI / 2), false)   # the crank
	P.part(body, P.sph(0.1), Vector3(0.88, 0.7, -0.2), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var spring := Node3D.new()
	node.add_child(spring)
	spring.position = Vector3(0, 0.6, 0.5)
	P.part(spring, P.box(Vector3(0.22, 0.22, 1.0)), Vector3(0, 0, 0.5), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(spring)
	var glove := Node3D.new()
	node.add_child(glove)
	P.part(glove, P.sph(0.42), Vector3(0, 0, 0.1), Color("e8413b"), Vector3(1.0, 1.0, 1.1))
	P.part(glove, P.sph(0.17), Vector3(0.36, -0.02, 0.06), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)   # the thumb
	P.part(glove, P.cyl(0.3, 0.3, 0.2, 12), Vector3(0, 0, -0.32), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.bake(glove)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.12), Vector3(-0.35, 1.18, 0.2), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.12), Vector3(-0.35, 1.18, 0.2), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["glove"] = glove
	b["spring"] = spring
	b["green"] = green
	b["red"] = red
	list.append(b)
	_pose(b, 0.0)
	return b


## How far out the glove is (0 .. 1).
func out_of(b: Dictionary) -> float:
	match b.state:
		"out":
			return clampf(float(b.t) / OUT, 0.0, 1.0)
		"hold":
			return 1.0
		"back":
			return 1.0 - clampf(float(b.t) / BACK, 0.0, 1.0)
	return 0.0


func _pose(b: Dictionary, k: float) -> void:
	var far: float = 0.5 + k * (float(b.reach) - 0.9)
	if b.state == "wind":
		far = 0.5 - 0.25 * clampf(float(b.t) / WIND, 0.0, 1.0)   # it pulls back first
	(b.glove as Node3D).position = Vector3(0, 0.6, 0.5 + maxf(far, 0.2))
	(b.spring as Node3D).scale = Vector3(1, 1, maxf(far, 0.05))


## Is this spot in the lane of box b? (hw: how wide the thing standing there is)
func in_lane(b: Dictionary, at: Vector3, hw: float) -> bool:
	var dir: Vector3 = b.dir
	var rel: Vector3 = at - (b.pos as Vector3)
	var along := rel.dot(dir)
	var across := absf(rel.x * -dir.z + rel.z * dir.x)
	return along > 0.5 and along < float(b.reach) + hw + Workshop.punch_far(game) and across < WIDE + hw


## Set it off. The tests call it too.
func punch(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	b.state = "wind"
	b.t = 0.0
	b.hit = []
	b.boss = false
	punches += 1
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	game.sfx("swap", -2)
	return true


func _pow(b: Dictionary) -> void:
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
			if f.kind == "gigglekrag" and not b.boss and f.punch_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.vel += dir * KNOCK + Vector3(0, 5, 0)
		f.hurt(DMG + Workshop.punch_dmg(game), game)
		foe_hits += 1
		var pay: int = PAY + Workshop.punch_coins(game)
		paid += pay
		game.coins += pay
		game.fx.burst(f.position + Vector3(0, 0.5, 0), Color("ffd23a"), 10, 5, 3)
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "POW!", Color("ff5a4a"), 52, 0.8)
	if home_fun and bag != null:
		bag_hits += 1
		bag_t = 0.0
		if bag_paid < HOME_MAX + Workshop.bag_more(game):
			bag_paid += 1
			var win: int = HOME_PAY + Workshop.bag_coins(game)
			game.coins += win
			game.fx.text(bag.position + Vector3(0, 0.6, 0), "POW! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.sfx("coin")
		else:
			game.fx.text(bag.position + Vector3(0, 0.6, 0), "POW!", Color("fdfdf4"), 56, 1.0)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	if bag != null and bag_t < 3.0:   # the bag swings after a punch
		bag_t += dt
		var d0: Vector3 = list[0].dir
		var sw := 0.7 * exp(-bag_t * 1.4) * sin(bag_t * 6.0)
		bag.rotation = Vector3(d0.z * sw, 0, -d0.x * sw)
	for b: Dictionary in list:
		match b.state:
			"ready":
				var p0: Vector3 = b.pos
				if absf(l.position.y - p0.y) > 1.6:
					continue
				if Vector2(l.position.x - p0.x, l.position.z - p0.z).length() < R + l.hw:
					punch(b)
			"wind":
				b.t = float(b.t) + dt
				_pose(b, 0.0)
				if float(b.t) >= WIND:
					b.state = "out"
					b.t = 0.0
					if (b.pos as Vector3).distance_to(l.position) < 34.0:
						game.sfx("slam", -5)
			"out":
				b.t = float(b.t) + dt
				_pose(b, out_of(b))
				if float(b.t) >= OUT:
					_pow(b)
					b.state = "hold"
					b.t = 0.0
			"hold":
				b.t = float(b.t) + dt
				if float(b.t) >= HOLD:
					b.state = "back"
					b.t = 0.0
			"back":
				b.t = float(b.t) + dt
				_pose(b, out_of(b))
				if float(b.t) >= BACK:
					b.state = "cool"
					b.t = 0.0
					_pose(b, 0.0)
			"cool":
				b.t = float(b.t) + dt
				if float(b.t) >= COOL - Workshop.punch_cool(game):
					b.state = "ready"
					rewinds += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
