class_name Bubblers
extends Node3D
## BUBBLE BLOWERS (BUBBLE BATH): a blue machine with a big funnel. It never moves.
##   * you:      touch it and it blows a fan of bubbles out of the funnel for BLOW s. They never
##               hurt you. Then it needs COOL s to fill up again (its light is red meanwhile).
##   * bad guys: every one the bubbles reach is stuck in a bubble for TRAP s (it can't move and
##               can't hurt you), takes DMG and pays PAY coin.
##   * MUCKY KRAG (his bathroom has 4, all pointing at the middle): wash him with the bubbles
##     (foes.gd `bubble_hit`): the only time he can be hurt.

const R := 1.0                 # how close you have to be to set it off
const REACH := 9.0             # how far the bubbles go
const HALF := 0.6              # how wide the fan is (radians, each side)
const BLOW := 2.0
const COOL := 4.0
const TRAP := 3.5
const DMG := 4
const PAY := 1
const POOL := 10               # bubbles in the air at once
const HOME_N := 5              # the BUBBLE POP at home: prize bubbles every blow
const HOME_LAST := 9.0         # ... how long they float there
const HOME_PAY := 1            # ... what popping one pays
const HOME_MAX := 15           # ... this many times a visit
const POP_R := 1.0

var game
var level: Level
var list: Array = []           # {pos, dir, reach, node, green, red, bubbles, state ("ready" / "blow" / "cool"), t, hit, boss}
var blows := 0                 # (for the tests)
var caught := 0
var boss_hits := 0
var paid := 0
var refills := 0
var home_fun := false          # true for the one at home: every blow leaves PRIZE BUBBLES to pop
var prizes: Array = []         # {node, pos, t}
var pops := 0
var pop_paid := 0


## The BUBBLE POP at home: a flat free lane near the house. [where it stands, the way it blows] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var len := REACH + 1.0
	for off: Vector2i in [Vector2i(-23, 12), Vector2i(26, 10), Vector2i(24, -8), Vector2i(-21, -8), Vector2i(16, 22), Vector2i(-16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36)]:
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
				for w in range(-3, 4):
					var q := p + dir * k + side * w
					if ok and (not Bunny._free(lv, q) or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 2, floori(q.z)) != Level.AIR):
						ok = false
			if ok:
				return [p, dir]
	return []


## At home a blow leaves PRIZE BUBBLES floating in the lane: walk into one to pop it.
func _prizes(b: Dictionary) -> void:
	var P := Toys
	var dir: Vector3 = b.dir
	var side := Vector3(-dir.z, 0, dir.x)
	for pr: Dictionary in prizes:
		(pr.node as Node3D).queue_free()
	prizes = []
	var n: int = HOME_N + Workshop.pop_count(game)
	for k in n:
		var node := Node3D.new()
		add_child(node)
		P.part(node, P.sph(0.42), Vector3.ZERO, Color("8fd0ff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(node, P.cyl(0.2, 0.2, 0.06, 10), Vector3(0, 0, 0.3), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		P.part(node, P.sph(0.1), Vector3(-0.16, 0.2, 0.3), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.bake(node)
		var along := 2.0 + (float(b.reach) - 3.0) * (k + 0.5) / n
		var at: Vector3 = (b.pos as Vector3) + dir * along + side * ([-0.9, 0.9, 0.0][k % 3] * (0.4 + along * 0.12)) + Vector3(0, 1.0, 0)
		node.position = at
		prizes.append({"node": node, "pos": at, "t": 0.0})


func _pop_step(dt: float, l) -> void:
	for pr: Dictionary in prizes.duplicate():
		pr.t = float(pr.t) + dt
		var node: Node3D = pr.node
		var at: Vector3 = pr.pos
		node.position = at + Vector3(0, 0.15 * sin(float(pr.t) * 3.0 + at.x), 0)
		node.rotation.y += dt * 1.5
		var hit: bool = Vector2(l.position.x - at.x, l.position.z - at.z).length() < POP_R + l.hw and absf(l.position.y - at.y) < 2.2
		if hit:
			pops += 1
			game.sfx("coin")
			game.fx.burst(at, Color("dff4ff"), 10, 3, 4)
			if pop_paid < HOME_MAX + Workshop.pop_more(game):
				pop_paid += 1
				var win: int = HOME_PAY + Workshop.pop_coins(game)
				game.coins += win
				game.fx.text(at + Vector3(0, 0.8, 0), "POP! +%d" % win, Color("ffd23a"), 52, 0.9)
			else:
				game.fx.text(at + Vector3(0, 0.8, 0), "POP!", Color("fdfdf4"), 48, 0.8)
		if hit or float(pr.t) >= HOME_LAST:
			node.queue_free()
			prizes.erase(pr)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for r: Array in lv.bubbler_spots:
		add(r[0], r[1], REACH)


func add(p: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var P := Toys
	dir.y = 0
	dir = dir.normalized()
	var b := {"pos": p, "dir": dir, "reach": reach, "state": "ready", "t": 0.0, "hit": [], "boss": false, "bubbles": []}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	node.rotation.y = atan2(dir.x, dir.z)
	var body := Node3D.new()
	node.add_child(body)
	P.part(body, P.box(Vector3(1.0, 1.0, 0.9)), Vector3(0, 0.5, 0), Color("3f8fe6"))
	P.part(body, P.box(Vector3(1.1, 0.14, 1.0)), Vector3(0, 0.07, 0), Color("2f5fa8"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.55, 0.22, 0.6, 12), Vector3(0, 0.62, 0.7), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(body, P.cyl(0.57, 0.57, 0.06, 12), Vector3(0, 0.62, 1.0), Color("ff7fb0"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.part(body, P.cyl(0.3, 0.3, 0.5, 10), Vector3(0, 1.25, -0.1), Color("bfe8ff"))   # the soap tank
	P.part(body, P.cyl(0.33, 0.33, 0.06, 10), Vector3(0, 1.52, -0.1), Color("2f5fa8"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.13), Vector3(0.3, 1.08, 0.3), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.13), Vector3(0.3, 1.08, 0.3), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	for k in POOL:
		var bub := Node3D.new()
		add_child(bub)
		P.part(bub, P.sph(0.22), Vector3.ZERO, Color("8fd0ff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(bub, P.sph(0.06), Vector3(-0.08, 0.1, 0.16), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.bake(bub)
		bub.visible = false
		(b.bubbles as Array).append(bub)
	b["node"] = node
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## Is this spot in the fan of bubbles of blower b? (hw: how wide the thing standing there is)
func in_fan(b: Dictionary, at: Vector3, hw: float) -> bool:
	var dir: Vector3 = b.dir
	var rel: Vector3 = at - (b.pos as Vector3)
	var along := rel.dot(dir)
	var across := absf(rel.x * -dir.z + rel.z * dir.x)
	return along > 0.4 and along < float(b.reach) + hw + Workshop.bubble_far(game) and across < 0.7 + along * tan(HALF) + hw


## Start blowing. The tests call it too.
func blow(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	b.state = "blow"
	b.t = 0.0
	b.hit = []
	b.boss = false
	blows += 1
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	game.sfx("swap", -2)
	if home_fun:
		_prizes(b)
	return true


func _catch(b: Dictionary) -> void:
	var p0: Vector3 = b.pos
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - p0.y) > 2.5 + (f.height if f.is_boss else 0.0):
			continue
		if not in_fan(b, f.position, f.hw):
			continue
		if f.is_boss:
			if f.kind == "muckykrag" and not b.boss and f.bubble_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.stuck_t = TRAP + Workshop.bubble_trap(game)
		f.hurt(DMG + Workshop.bubble_dmg(game), game)
		caught += 1
		var pay: int = PAY + Workshop.bubble_coins(game)
		paid += pay
		game.coins += pay
		game.fx.burst(f.position + Vector3(0, 0.5, 0), Color("dff4ff"), 10, 3, 5)
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "BUBBLED!", Color("9fe0ff"), 48, 0.8)


func _float(b: Dictionary) -> void:
	var dir: Vector3 = b.dir
	var side := Vector3(-dir.z, 0, dir.x)
	var bubs: Array = b.bubbles
	for k in bubs.size():
		var bub: Node3D = bubs[k]
		var u := fposmod(float(b.t) * 0.9 + k / float(bubs.size()), 1.0)
		bub.visible = b.state == "blow"
		if not bub.visible:
			continue
		var along := 1.0 + u * (float(b.reach) - 1.0)
		var sway := sin(k * 2.4 + u * 5.0) * (0.3 + along * tan(HALF) * 0.75)
		bub.position = (b.pos as Vector3) + dir * along + side * sway + Vector3(0, 0.7 + u * 1.4 + 0.3 * sin(k * 1.7 + u * 9.0), 0)
		bub.scale = Vector3.ONE * (0.6 + u * 1.2)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	if home_fun and not prizes.is_empty():
		_pop_step(dt, l)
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
				_catch(b)
				_float(b)
				if float(b.t) >= BLOW:
					b.state = "cool"
					b.t = 0.0
					_float(b)
			"cool":
				b.t = float(b.t) + dt
				if float(b.t) >= COOL - Workshop.bubble_cool(game):
					b.state = "ready"
					refills += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
