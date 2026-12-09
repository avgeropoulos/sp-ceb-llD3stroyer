class_name Treasure
extends Node3D
## BURIED TREASURE at home: red X marks on the grass. Stand on one and the team digs
## (a GROUND POUND on it digs it up at once): out pops a chest with coins, ores and gems.
## A new file has 2 to find, and every star you win buries one more (`treasure_dug` in the
## save counts the ones dug up); up to SHOWN are out at once.

const SHOWN := 3
const REACH := 1.0
const DIG_TIME := 1.3
const FREE := 2                # a new file's X marks

var game
var level: Level
var spots: Array = []          # [{pos, node, n}]
var cells: Array[Vector3] = [] # where an X can go (found once)
var dig_t := 0.0
var bubble: Label3D


## How many are still buried for this file.
const MAP_MORE := 3

static func waiting(g) -> int:
	return maxi(0, FREE + g.identity.stars_total() + MAP_MORE * Workshop.level(g, "map") - int(g.treasure_dug))   # (TREASURE MAP: more)


## What the `n`th chest holds (always the same for the same n).
static func prize(n: int) -> Dictionary:
	var h := hash("treasure%d" % n)
	var p := {"coins": 15 + (h % 6) * 5}
	var common := ["stone", "iron", "gold"]
	var a: String = common[(h / 7) % 3]
	p[a] = 3 + (h / 31) % 3
	var gems := ["diamond", "emerald", "ruby"]
	if n % 2 == 1:   # every other chest has gems
		p[gems[(h / 101) % 3]] = 1 + (h / 211) % 2
	if n % 5 == 4:   # ... and every fifth is a big one
		p.coins = int(p.coins) + 40
		for k in gems:
			p[k] = int(p.get(k, 0)) + 1
	return p


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	var from := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var seen := Race.flood(lv, from)
	for c: Vector2i in seen:
		var steps := int(seen[c][0])
		if steps < 14 or steps > 75 or (c.x * 7 + c.y * 13) % 5 != 0:
			continue
		var roomy := true
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if not seen.has(c + Vector2i(dx, dz)):
					roomy = false
		if roomy:
			cells.append(Vector3(c.x + 0.5, float(seen[c][1]), c.y + 0.5))
	cells.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x * 1000 + a.z < b.x * 1000 + b.z)
	bubble = Extras.bubble("TREASURE! Stand on the X to dig!", 1.6)
	add_child(bubble)
	refill()


## Put out X marks until SHOWN are out (or no more are buried).
func refill() -> void:
	if cells.is_empty():
		return
	var out := mini(SHOWN, waiting(game))
	var n := int(game.treasure_dug)
	while spots.size() < out:
		var k := n
		for s in spots:
			k = maxi(k, int(s.n) + 1)
		var p := _cell_for(k)
		if p == Vector3.INF:
			return
		spots.append({"pos": p, "node": _mark(p), "n": k})


## The spot of the `k`th treasure: hashed, but not on top of another X, ZIPPY or NIBBLES.
func _cell_for(k: int) -> Vector3:
	var h := hash("xmark%d" % k)
	for i in cells.size():
		var p: Vector3 = cells[(h + i * 37) % cells.size()]
		if not Bunny._free(level, p):
			continue
		var ok := true
		for s in spots:
			if p.distance_to(s.pos) < 8.0:
				ok = false
		if game.race and is_instance_valid(game.race) and p.distance_to(game.race.start) < 4.0:
			ok = false
		if ok:
			return p
	return Vector3.INF


func _mark(p: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = p
	for a: float in [PI / 4, -PI / 4]:
		Toys.part(n, Toys.box(Vector3(1.3, 0.05, 0.28)), Vector3(0, 0.04, 0), Color("e8413b"), Vector3.ONE, Vector3(0, a, 0), false, 0.3)
	var l := Label3D.new()   # a floating X you can spot from far away
	l.text = "X"
	l.font_size = 96
	l.outline_size = 24
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color("ff5a4a")
	l.outline_modulate = Color(0.16, 0.1, 0.22)
	l.position.y = 2.6
	n.add_child(l)
	return n


## The X the hero stands on (-1 = none).
func at(p: Vector3) -> int:
	for i in spots.size():
		var s: Vector3 = spots[i].pos
		if Vector2(p.x - s.x, p.z - s.z).length() < REACH and absf(p.y - s.y) < 0.8:
			return i
	return -1


func step(dt: float) -> void:
	var l: Hero = game.leader()
	var i := at(l.position) if l.on_floor and not game.flying and game.home.mode == "" else -1
	var near := false
	for s in spots:
		s.node.scale = Vector3.ONE * (1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.006))
		if l.position.distance_to(s.pos) < 7.0:
			near = true
			bubble.position = s.pos + Vector3(0, 1.6, 0)
	bubble.visible = near and i < 0
	if i < 0:
		dig_t = 0.0
		return
	dig_t += dt
	if fmod(dig_t, 0.22) < dt:
		game.fx.burst(spots[i].pos + Vector3(0, 0.1, 0), Color("a8743c"), 6, 3.5, 12)
		game.sfx("mine", -6)
	if dig_t >= DIG_TIME:
		dig(i)


## A GROUND POUND on an X digs it up at once (main.gd `_slam_land`).
func pound(p: Vector3) -> bool:
	var i := at(p)
	if i >= 0:
		dig(i)
	return i >= 0


func dig(i: int) -> void:
	var s: Dictionary = spots[i]
	spots.remove_at(i)
	s.node.queue_free()
	dig_t = 0.0
	var p := prize(int(s.n))
	game.treasure_dug = int(game.treasure_dug) + 1
	game.coins += int(p.coins)
	var parts := ["+%d COINS" % int(p.coins)]
	for k in Hud.ORES:
		if int(p.get(k, 0)) > 0:
			game.ores[k] = int(game.ores.get(k, 0)) + int(p[k])
			parts.append("+%d %s" % [int(p[k]), k.to_upper()])
	game.sfx("item")
	game.sfx("coin", -2)
	game.fx.burst(s.pos + Vector3(0, 0.5, 0), Color("ffe14a"), 22, 6, 9)
	game.fx.text(s.pos + Vector3(0, 1.8, 0), "TREASURE!", Color("ffe14a"), 72, 1.1)
	var left := waiting(game)
	game.hud.say("TREASURE!", "  ".join(parts) + ("" if left > 0 else "   Win a star and more gets buried!"), 3.0)
	game.save_game(false)
	refill()
