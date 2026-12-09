class_name BopGame
extends Node3D
## BOP THE KRAGS at home: six barrels in two rows and a star button in front of them. Step on
## the button and the round starts: wooden KRAG JR heads pop up out of the barrels, one or
## two at a time. Run into one while it's up = BOP! (a point and coins). Sometimes a BLUE
## BOMB pops up instead: touch it and BOOM, you lose points (it never hurts). After TIME s
## the round is over; your best score is saved, and a good round wins a gem.

const HOLES := 6
const GAP := 2.4               # between barrels
const START := 3.4             # the button is this far in front of the barrels
const TIME := 25.0
const UP := 1.5                # a head stays up this long (shorter as you score, down to UP_MIN)
const UP_MIN := 0.8
const UP_FASTER := 0.03
const NEXT := 0.55             # a new one pops up this often (while fewer than 2 are up)
const TOUCH := 0.95
const BOP_COINS := 2
const BOMB_CHANCE := 0.18
const BOMB_COST := 3           # points lost for touching a bomb
const GEM_AT := 15             # this many bops in one round wins a gem
const PRESS := 0.9
const REARM := 2.2
const GEMS := ["emerald", "ruby", "amethyst"]

var game
var level: Level
var pos := Vector3.ZERO        # the star button
var dir := Vector3.RIGHT       # from the button to the barrels
var holes: Array = []          # {pos, head, bomb, what ("" / "krag" / "bomb"), t, y}
var cap: Node3D
var tip: Label3D
var t := -1.0                  # >= 0: a round is on
var next_t := 0.0
var score := 0
var best := 0
var armed := true
var rounds := 0                # (for the tests)
var bops := 0
var booms := 0
var gems_won := 0
var rng := RandomNumberGenerator.new()


func side() -> Vector3:
	return Vector3(-dir.z, 0, dir.x)


## Where barrel i stands: two rows of three.
func hole_pos(i: int) -> Vector3:
	return pos + dir * (START + (i / 3) * GAP) + side() * ((i % 3 - 1) * GAP)


## A flat free patch clear of the other things at home. Returns [the button's spot, the way to the barrels].
static func spot(lv: Level) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var al := BombAlley.spot(lv)
	var gk := GoalKick.spot(lv)
	var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv), PrizeWheel.spot(lv), s]
	others.append(Vector3(Level.HOME_OX + Level.PORTAL_X, Level.HOME_GY, Level.HOME_OZ + 6.5))   # the rocket pad
	for sg in lv.signs:
		others.append(sg[0])
	for k in 4:   # all along the bowling lane and the football pitch
		others.append(al[0] + al[1] * (k * 4.0))
		others.append(gk[0] + gk[1] * (k * 3.5))
	for off: Vector2i in [Vector2i(-12, 20), Vector2i(26, -16), Vector2i(-26, -18), Vector2i(-24, 3), Vector2i(24, 4), Vector2i(-10, 17), Vector2i(10, 16), Vector2i(12, 20), Vector2i(-26, 16),
			Vector2i(26, 18), Vector2i(0, 28), Vector2i(0, -28), Vector2i(30, 10), Vector2i(-30, 10), Vector2i(18, 30), Vector2i(-18, 30), Vector2i(18, -28), Vector2i(-18, -28), Vector2i(34, 0), Vector2i(-34, 0)]:
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var x := int(s.x) + off.x
			var z := int(s.z) + off.y
			var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
			var p := Vector3(x + 0.5, g, z + 0.5)
			if g < -50 or absf(g - s.y) > 2.5:
				continue
			if patch_free(lv, p, d, others):
				return [p, d]
	return [s + Vector3(-12, 0, 20), Vector3.RIGHT]


static func patch_free(lv: Level, p: Vector3, d: Vector3, others: Array) -> bool:
	var sd := Vector3(-d.z, 0, d.x)
	for i in range(-2, int(START + GAP) + 3):
		for j in range(-4, 5):
			var q := p + d * i + sd * j
			if absf(lv.ground_below(q.x, q.z, p.y + 3.0) - p.y) > 0.01 or not Bunny._free(lv, q):
				return false
			for o: Vector3 in others:
				if q.distance_to(o) < 5.0:
					return false
	return true


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	rng.randomize()
	var sp := spot(lv)
	pos = sp[0]
	dir = sp[1]
	best = int(game.bop_best)
	var P := Toys
	var yaw := atan2(dir.x, dir.z)
	var deco := Node3D.new()
	add_child(deco)
	P.part(deco, P.box(Vector3(GAP * 3 + 0.6, 0.05, GAP * 2 + 0.6)), pos + dir * (START + GAP * 0.5) + Vector3(0, 0.025, 0), Color("c9a25a"), Vector3.ONE, Vector3(0, yaw, 0))
	P.part(deco, P.cyl(0.74, 0.8, 0.1, 14), pos + Vector3(0, 0.05, 0), Color("23233a"))
	for i in HOLES:   # the barrels
		var hp := hole_pos(i)
		P.part(deco, P.cyl(0.62, 0.56, 0.6, 12), hp + Vector3(0, 0.3, 0), Color("a86a3a"))
		P.part(deco, P.cyl(0.64, 0.64, 0.07, 12), hp + Vector3(0, 0.12, 0), Color("5a6478"))
		P.part(deco, P.cyl(0.64, 0.64, 0.07, 12), hp + Vector3(0, 0.5, 0), Color("5a6478"))
		P.part(deco, P.cyl(0.52, 0.52, 0.02, 12), hp + Vector3(0, 0.6, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(deco)
	cap = Node3D.new()
	add_child(cap)
	cap.position = pos + Vector3(0, 0.1, 0)
	P.part(cap, P.cyl(0.54, 0.62, 0.3, 14), Vector3(0, 0.15, 0), Color("ffd23e"))
	P.part(cap, P.cyl(0.3, 0.3, 0.02, 5), Vector3(0, 0.31, 0), Color("ff4a3d"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(cap)
	for i in HOLES:
		var hp := hole_pos(i)
		# a wooden KRAG JR head: yellow with green hair tuft, little horns, angry eyes, a bib
		var head := Node3D.new()
		add_child(head)
		P.part(head, P.sph(0.42), Vector3(0, 0.4, 0), Color("f0c23a"))
		P.part(head, P.sph(0.2), Vector3(0, 0.26, -0.3), Color("fbe3a8"), Vector3(1.3, 0.8, 0.9))
		P.part(head, P.sph(0.13), Vector3(0, 0.82, 0), Color("e8413b"), Vector3(0.8, 1.5, 0.8))
		for s2 in [-1.0, 1.0]:
			P.part(head, P.cyl(0.0, 0.07, 0.2, 5), Vector3(s2 * 0.26, 0.74, 0), Color("fffaf0"), Vector3.ONE, Vector3(0, 0, -s2 * 0.5))
			P.part(head, P.sph(0.08), Vector3(s2 * 0.15, 0.5, -0.34), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			P.part(head, P.sph(0.04), Vector3(s2 * 0.15, 0.5, -0.41), Color("14142a"), Vector3.ONE, Vector3.ZERO, false)
			P.part(head, P.box(Vector3(0.18, 0.04, 0.04)), Vector3(s2 * 0.15, 0.6, -0.38), Color("14142a"), Vector3.ONE, Vector3(0, 0, s2 * 0.45), false)
		P.part(head, P.cyl(0.3, 0.36, 0.12, 10), Vector3(0, 0.02, 0), Color("fdfdff"))
		P.bake(head)
		head.rotation.y = yaw
		head.visible = false
		# a blue bomb with a lit fuse and two white eyes
		var bomb := Node3D.new()
		add_child(bomb)
		P.part(bomb, P.sph(0.4), Vector3(0, 0.4, 0), Color("3f7fe0"))
		P.part(bomb, P.cyl(0.1, 0.1, 0.1, 8), Vector3(0, 0.8, 0), Color("c9ccd6"))
		P.part(bomb, P.cyl(0.02, 0.02, 0.16, 4), Vector3(0, 0.92, 0), Color("f4e3b0"), Vector3.ONE, Vector3.ZERO, false)
		P.part(bomb, P.sph(0.07), Vector3(0, 1.03, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		for s2 in [-1.0, 1.0]:
			P.part(bomb, P.sph(0.07), Vector3(s2 * 0.13, 0.46, -0.34), Color("fdfdff"), Vector3(0.8, 1.3, 0.6), Vector3.ZERO, false)
		P.bake(bomb)
		bomb.rotation.y = yaw
		bomb.visible = false
		holes.append({"pos": hp, "head": head, "bomb": bomb, "what": "", "t": 0.0, "y": 0.0})
	tip = Label3D.new()
	tip.font_size = 44
	tip.outline_size = 14
	tip.pixel_size = 0.008
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.modulate = Color("ffe9a0")
	tip.outline_modulate = Color(0.1, 0.08, 0.2)
	add_child(tip)
	tip.position = pos + dir * (START + GAP * 0.5) + Vector3(0, 3.0, 0)
	_tip()


func _tip() -> void:
	if t >= 0:
		tip.text = "BOPS: %d   TIME: %d" % [score, ceili(TIME + Workshop.bop_time(game) - t)]
	elif best > 0:
		tip.text = "BOP THE KRAGS\nBEST: %d" % best
	else:
		tip.text = "BOP THE KRAGS\nStep on the star!"


func up_time() -> float:
	return maxf(UP_MIN, UP - UP_FASTER * score)


## Start a round. False if one is on or the button is still down.
func start() -> bool:
	if t >= 0 or not armed:
		return false
	t = 0.0
	next_t = 0.4
	score = 0
	armed = false
	rounds += 1
	cap.position.y = pos.y - 0.12
	game.sfx("bonk", -2)
	game.fx.text(pos + Vector3(0, 2.2, 0), "GO! BOP THE KRAGS!", Color("ffe14a"), 64, 1.2)
	return true


## Something pops up out of barrel i. what: "krag" or "bomb".
func pop(i: int, what: String) -> void:
	var h: Dictionary = holes[i]
	h.what = what
	h.t = 0.0
	(h.head as Node3D).visible = what == "krag"
	(h.bomb as Node3D).visible = what == "bomb"


func _hide(h: Dictionary) -> void:
	h.what = ""
	(h.head as Node3D).visible = false
	(h.bomb as Node3D).visible = false


func _finish() -> void:
	t = -1.0
	for h: Dictionary in holes:
		_hide(h)
	var said := "TIME! %d BOPS" % score
	if score >= GEM_AT:
		var k: String = GEMS[rng.randi() % GEMS.size()]
		var n: int = 1 + Workshop.bonus_gems(game)
		game.ores[k] = int(game.ores.get(k, 0)) + n
		gems_won += n
		said += "  +%d GEM%s" % [n, "" if n == 1 else "S"]
	if score > best:
		best = score
		game.bop_best = best
		said += "  NEW BEST!"
	game.fx.text(pos + dir * START + Vector3(0, 2.6, 0), said, Color("ffe14a"), 64, 2.0)
	game.sfx("clear" if score >= GEM_AT else "item")
	game.save_game(false)
	_tip()


func step(dt: float) -> void:
	var l = game.leader()
	if game.home and game.home.mode != "":   # (decorating: nothing happens)
		return
	if t < 0:
		var d := Vector2(l.position.x - pos.x, l.position.z - pos.z).length()
		if not armed:
			if d > REARM:
				armed = true
				cap.position.y = pos.y + 0.1
		elif d < PRESS and absf(l.position.y - pos.y) < 1.5:
			start()
		return
	t += dt
	next_t -= dt
	var up := 0
	var free: Array = []
	for i in HOLES:
		var h: Dictionary = holes[i]
		if h.what == "":
			free.append(i)
			continue
		up += 1
		h.t += dt
		var life := up_time()
		var k := clampf(minf(h.t / 0.12, (life - h.t) / 0.12), 0.0, 1.0)   # it slides up and back down
		var n: Node3D = h.head if h.what == "krag" else h.bomb
		n.position = h.pos + Vector3(0, 0.55 * k + 0.05, 0)
		if Vector2(l.position.x - h.pos.x, l.position.z - h.pos.z).length() < TOUCH and absf(l.position.y - h.pos.y) < 2.6 and k > 0.5:
			if h.what == "krag":
				score += 1
				bops += 1
				game.coins += BOP_COINS + Workshop.bop_coins(game)
				game.sfx("stomp")
				game.fx.burst(h.pos + Vector3(0, 1.0, 0), Color("ffe14a"), 10, 5, 8)
				game.fx.text(h.pos + Vector3(0, 2.0, 0), "BOP!", Color("ffe14a"), 56, 0.6)
			else:
				score = maxi(0, score - BOMB_COST)
				booms += 1
				game.sfx("break")
				game.fx.ring(h.pos, 2.0)
				game.fx.burst(h.pos + Vector3(0, 0.8, 0), Color("5a9fff"), 22, 8, 10)
				game.fx.text(h.pos + Vector3(0, 2.0, 0), "BOOM! -%d" % BOMB_COST, Color("7fb8ff"), 56, 0.9)
				game.fx.shake = maxf(game.fx.shake, 0.35)
			_hide(h)
		elif h.t >= life:
			_hide(h)
	if next_t <= 0 and up < 2 and not free.is_empty():
		next_t = NEXT
		pop(free[rng.randi() % free.size()], "bomb" if rng.randf() < BOMB_CHANCE else "krag")
	if t >= TIME + Workshop.bop_time(game):
		_finish()
	else:
		_tip()
