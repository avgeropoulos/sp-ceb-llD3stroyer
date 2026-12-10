class_name BlueSwitch
extends Node3D
## The BLUE SWITCH (one in every open world): a fat blue button on the ground not far from
## where you start. Step on it: CLICK, and a ring of BLUE COINS pops up around it, but only
## for TIME s (they blink at the end). Each one is worth WORTH coins, and grabbing them all
## gives BONUS more. After REST s the switch pops up again once you've stepped away.

const PRESS := 0.9
const TIME := 10.0
const BLINK := 3.0
const N := 8
const RING := 4.0              # how far the coins are from the switch
const GRAB := 1.0
const WORTH := 5
const BONUS := 10
const REST := 20.0
const REARM := 2.2
const MIN_COINS := 6           # a spot is only good if at least this many coins have ground

var game
var level: Level
var pos := Vector3.ZERO
var found := false             # false: no good spot in this world (then there's no switch)
var cap: Node3D
var coins: Array = []          # {pos, node, got}
var t := -1.0                  # >= 0: the coins are out
var wait := 0.0
var armed := true
var presses := 0               # (for the tests)
var grabbed := 0
var all_got := 0
var _spin := 0.0


## Where the switch goes: [pos, [coin spots]] or [] if nowhere is good. The nearest good
## spot to the start, looking over the whole map on a grid.
static func spot(lv: Level) -> Array:
	var s: Vector3 = lv.start_pos
	var cands: Array = []
	for x in range(6, lv.sx - 6, 3):
		for z in range(6, lv.sz - 6, 3):
			var d := Vector2(x + 0.5 - s.x, z + 0.5 - s.z).length()
			if d >= 7.0:
				cands.append([d, x, z])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for gap: float in [1.5, -1.5, -4.0]:   # crowded worlds: closer in to the other challenges
		for c: Array in cands:
			var x: int = c[1]
			var z: int = c[2]
			var g := lv.ground_below(x + 0.5, z + 0.5, float(lv.sy - 1))
			var p := Vector3(x + 0.5, g, z + 0.5)
			if g < -50 or not Bunny._free(lv, p) or not _clear(lv, p, gap):
				continue
			var cs := []
			for i in N:
				var b: float = i * TAU / N
				var q := Vector3(p.x + cos(b) * RING, 0, p.z + sin(b) * RING)
				if q.x < 3 or q.z < 3 or q.x > lv.sx - 3 or q.z > lv.sz - 3:
					continue
				q.y = lv.ground_below(q.x, q.z, g + 3.0)
				if q.y > -50 and absf(q.y - g) <= 2.0 and Bunny._free(lv, q) and _clear(lv, q, gap - 2.5):
					cs.append(q)
			if cs.size() >= MIN_COINS:
				return [p, cs]
	return []


## Not in the boss arena, not on a sign, and `gap` outside every challenge's space.
static func _clear(lv: Level, p: Vector3, gap: float) -> bool:
	var p2 := Vector2(p.x, p.z)
	if lv.arena.grow(2.0).has_point(p2):
		return false
	for ko: Array in lv.keep_out:
		if p2.distance_to(ko[0]) < float(ko[1]) + gap:
			return false
	for sg in lv.signs:
		if (sg[0] as Vector3).distance_to(p) < 3.0:
			return false
	return true


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	var sp := spot(lv)
	if sp.is_empty():
		return
	found = true
	pos = sp[0]
	var P := Toys
	var base := Node3D.new()
	add_child(base)
	base.position = pos
	P.part(base, P.cyl(0.74, 0.8, 0.1, 14), Vector3(0, 0.05, 0), Color("23233a"))
	P.bake(base)
	cap = Node3D.new()
	add_child(cap)
	cap.position = pos + Vector3(0, 0.1, 0)
	P.part(cap, P.cyl(0.54, 0.62, 0.3, 14), Vector3(0, 0.15, 0), Color("3f7fe0"))
	P.part(cap, P.cyl(0.3, 0.3, 0.02, 12), Vector3(0, 0.31, 0), Color("9fd0ff"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(cap)
	for q: Vector3 in sp[1]:
		var n := Node3D.new()
		add_child(n)
		n.position = q + Vector3(0, 0.75, 0)
		P.part(n, P.cyl(0.36, 0.36, 0.09, 14), Vector3.ZERO, Color("3f8cff"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.6)
		P.part(n, P.cyl(0.2, 0.2, 0.1, 10), Vector3.ZERO, Color("bfe0ff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.8)
		P.bake(n)
		n.visible = false
		coins.append({"pos": q, "node": n, "got": true})


## Step on the switch. False if the coins are out, it's resting, or it's still down.
func press() -> bool:
	if not found or t >= 0 or wait > 0 or not armed:
		return false
	t = 0.0
	armed = false
	presses += 1
	grabbed = 0
	cap.position.y = pos.y - 0.12
	for c: Dictionary in coins:
		c.got = false
		(c.node as Node3D).visible = true
		game.fx.burst(c.pos + Vector3(0, 0.75, 0), Color("7fb8ff"), 5, 3, 6)
	game.sfx("bonk", -2)
	game.fx.text(pos + Vector3(0, 2.0, 0), "BLUE COINS! QUICK!", Color("7fb8ff"), 60, 1.2)
	return true


func _end() -> void:
	t = -1.0
	wait = REST
	for c: Dictionary in coins:
		c.got = true
		(c.node as Node3D).visible = false


func step(dt: float) -> void:
	if not found:
		return
	var l = game.leader()
	if t >= 0:
		t += dt
		_spin += dt * 5.0
		var time: float = TIME + Workshop.blue_time(game)
		var worth: int = WORTH + Workshop.blue_worth(game)
		var show := t < time - BLINK or int(t * 10.0) % 2 == 0
		var left := 0
		for c: Dictionary in coins:
			if c.got:
				continue
			var n: Node3D = c.node
			n.rotation.y = _spin
			n.visible = show
			var q: Vector3 = c.pos
			if Vector2(l.position.x - q.x, l.position.z - q.z).length() < GRAB and absf(l.position.y - q.y) < 2.2:
				c.got = true
				n.visible = false
				grabbed += 1
				game.coins += worth
				game.sfx("coin")
				game.fx.text(q + Vector3(0, 1.6, 0), "+%d" % worth, Color("7fb8ff"), 52, 0.7)
				game.fx.burst(q + Vector3(0, 0.75, 0), Color("7fb8ff"), 6, 3, 6)
			else:
				left += 1
		if left == 0:
			all_got += 1
			game.coins += BONUS
			game.fx.text(l.position + Vector3(0, 2.6, 0), "ALL %d! +%d" % [coins.size(), BONUS], Color("ffe14a"), 64, 1.4)
			game.sfx("item")
			_end()
		elif t >= time:
			_end()
		return
	if wait > 0:
		wait -= dt
		return
	var d := Vector2(l.position.x - pos.x, l.position.z - pos.z).length()
	if not armed:
		if d > REARM:
			armed = true
			cap.position.y = pos.y + 0.1
		return
	if d < PRESS and absf(l.position.y - pos.y) < 1.5:
		press()
