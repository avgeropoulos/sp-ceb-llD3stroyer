class_name GoalKick
extends Node3D
## GOAL KICK at home: a football goal with a wooden KRAG keeper sliding from post to post, and a
## bomb ball waiting on the spot. Run into the ball and you KICK it the way you ran. Past the
## keeper and between the posts = GOAL! (coins, more for every goal in a row; every 5th in a
## row a gem). Into the keeper = SAVED, wide = MISSED: the row starts again. The keeper gets
## faster the longer your row is. Step away and a new ball comes.

const DIST := 9.0              # from the ball to the goal line
const GOAL_W := 5.0            # between the posts
const GOAL_H := 2.4
const KEEP_HW := 0.75          # half the keeper's width
const KEEP_SPAN := 1.7         # how far he slides each way
const KEEP_SPEED := 1.4        # (radians a second; + KEEP_FASTER per goal in a row, up to KEEP_MAX)
const KEEP_FASTER := 0.15
const KEEP_MAX := 3.2
const KICK := 1.1
const ROLL := 12.0
const FUSE := 1.6
const GOAL_COINS := 6
const ROW_COINS := 2           # more coins per goal already in the row (up to ROW_CAP goals)
const ROW_CAP := 10
const GEM_EVERY := 5
const REARM := 3.5
const RESET := 1.6
const GEMS := ["emerald", "ruby", "amethyst"]

var game
var level: Level
var pos := Vector3.ZERO        # where the ball waits
var dir := Vector3.RIGHT       # towards the goal
var ball: Node3D
var ball_at := Vector3.ZERO
var roll_dir := Vector3.ZERO
var rolling := false
var roll_t := 0.0
var armed := true
var wait_t := 0.0
var keeper: Node3D
var keep_a := 0.0              # the keeper's swing (his offset is sin(keep_a) * KEEP_SPAN)
var tip: Label3D
var kicks := 0                 # (for the tests)
var goals := 0
var row := 0                   # goals in a row
var best := 0
var last := ""                 # "goal", "saved" or "missed"
var rng := RandomNumberGenerator.new()


## A flat free strip of grass, clear of the other things at home. Returns [the ball's spot, the way to the goal].
static func spot(lv: Level) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var al := BombAlley.spot(lv)
	var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv), PrizeWheel.spot(lv), s]
	others.append(Vector3(Level.HOME_OX + Level.PORTAL_X, Level.HOME_GY, Level.HOME_OZ + 6.5))   # the rocket pad
	for sg in lv.signs:
		others.append(sg[0])
	for k in 4:   # all along the bowling lane
		others.append(al[0] + al[1] * (k * 4.0))
	for off: Vector2i in [Vector2i(12, 20), Vector2i(-26, 16), Vector2i(26, 18), Vector2i(24, -3), Vector2i(-24, -4), Vector2i(10, -17), Vector2i(-10, -16), Vector2i(0, 26), Vector2i(0, -26), Vector2i(-12, 18), Vector2i(30, 8), Vector2i(-30, 8), Vector2i(18, 28), Vector2i(-18, 28), Vector2i(18, -26), Vector2i(-18, -26)]:
		for d: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var x := int(s.x) + off.x
			var z := int(s.z) + off.y
			var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
			var p := Vector3(x + 0.5, g, z + 0.5)
			if g < -50 or absf(g - s.y) > 2.5:
				continue
			if pitch_free(lv, p, d, others):
				return [p, d]
	return [s + Vector3(12, 0, 20), Vector3.RIGHT]


static func pitch_free(lv: Level, p: Vector3, d: Vector3, others: Array) -> bool:
	var side := Vector3(-d.z, 0, d.x)
	for i in range(-2, int(DIST) + 4):
		for j in range(-3, 4):
			var q := p + d * i + side * j
			if absf(lv.ground_below(q.x, q.z, p.y + 3.0) - p.y) > 0.01 or not Bunny._free(lv, q):
				return false
			for o: Vector3 in others:
				if q.distance_to(o) < 5.0:
					return false
	return true


func side() -> Vector3:
	return Vector3(-dir.z, 0, dir.x)


## Where the keeper stands now (he slides along the goal line).
func keeper_off() -> float:
	return sin(keep_a) * KEEP_SPAN


func keeper_speed() -> float:
	return minf(KEEP_MAX, KEEP_SPEED + KEEP_FASTER * row) * Workshop.keeper_mult(game)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	rng.randomize()
	var sp := spot(lv)
	pos = sp[0]
	dir = sp[1]
	var P := Toys
	var yaw := atan2(dir.x, dir.z)
	var sd := side()
	var line := pos + dir * DIST
	var deco := Node3D.new()
	add_child(deco)
	# the grass strip, the penalty spot and the goal line
	P.part(deco, P.box(Vector3(GOAL_W + 1.6, 0.05, DIST + 3.0)), pos + dir * (DIST * 0.5 + 0.2) + Vector3(0, 0.025, 0), Color("58b84e"), Vector3.ONE, Vector3(0, yaw, 0))
	P.part(deco, P.box(Vector3(GOAL_W + 0.4, 0.07, 0.16)), line + Vector3(0, 0.035, 0), Color("fdfdff"), Vector3.ONE, Vector3(0, yaw, 0))
	P.part(deco, P.cyl(0.55, 0.55, 0.07, 14), pos + Vector3(0, 0.035, 0), Color("fdfdff"))
	# the goal: two posts, a crossbar and a see-through net
	for s2 in [-1.0, 1.0]:
		P.part(deco, P.cyl(0.11, 0.11, GOAL_H, 8), line + sd * s2 * GOAL_W * 0.5 + Vector3(0, GOAL_H * 0.5, 0), Color("fdfdff"))
		P.part(deco, P.box(Vector3(0.08, 0.08, 1.5)), line + sd * s2 * GOAL_W * 0.5 + dir * 0.75 + Vector3(0, GOAL_H, 0), Color("fdfdff"), Vector3.ONE, Vector3(0, yaw, 0))
	P.part(deco, P.box(Vector3(GOAL_W + 0.22, 0.2, 0.2)), line + Vector3(0, GOAL_H, 0), Color("fdfdff"), Vector3.ONE, Vector3(0, yaw, 0))
	for k in 6:   # the net: thin white strings at the back
		P.part(deco, P.box(Vector3(0.04, GOAL_H, 0.04)), line + dir * 1.5 + sd * ((k - 2.5) * GOAL_W / 5.0) + Vector3(0, GOAL_H * 0.5, 0), Color("e8eef8"), Vector3.ONE, Vector3(0, yaw, 0), false)
	for k in 4:
		P.part(deco, P.box(Vector3(GOAL_W, 0.04, 0.04)), line + dir * 1.5 + Vector3(0, GOAL_H * (k + 1) / 4.0, 0), Color("e8eef8"), Vector3.ONE, Vector3(0, yaw, 0), false)
	P.bake(deco)
	# the keeper: a wooden KRAG cut-out with big gloves, on a little cart
	keeper = Node3D.new()
	add_child(keeper)
	P.part(keeper, P.box(Vector3(0.9, 0.12, 0.4)), Vector3(0, 0.1, 0), Color("a86a3a"))
	P.part(keeper, P.cyl(0.3, 0.42, 0.95, 8), Vector3(0, 0.62, 0), Color("f0c23a"))
	P.part(keeper, P.sph(0.44), Vector3(0, 0.7, 0.16), Color("2f9a4a"), Vector3(1, 1.1, 0.7))
	P.part(keeper, P.sph(0.36), Vector3(0, 1.3, 0), Color("f0c23a"))
	P.part(keeper, P.box(Vector3(0.4, 0.05, 0.05)), Vector3(0, 1.47, -0.3), Color("a8321e"))
	for s2 in [-1.0, 1.0]:
		P.part(keeper, P.cyl(0.0, 0.08, 0.26, 5), Vector3(s2 * 0.22, 1.66, 0), Color("fffaf0"), Vector3.ONE, Vector3(0, 0, -s2 * 0.4))
		P.part(keeper, P.sph(0.06), Vector3(s2 * 0.13, 1.36, -0.31), Color("14142a"))
		P.part(keeper, P.box(Vector3(0.36, 0.12, 0.12)), Vector3(s2 * 0.5, 0.95, 0), Color("f0c23a"))
		P.part(keeper, P.sph(0.2), Vector3(s2 * 0.75, 1.0, 0), Color("e8413b"), Vector3(1, 1.2, 0.7))
	P.bake(keeper)
	keeper.rotation.y = yaw
	# the ball: a bomb with football patches
	ball = Node3D.new()
	add_child(ball)
	var b := P.piv(ball, Vector3(0, 0.5, 0))
	P.part(b, P.sph(0.5), Vector3.ZERO, Color("2f6fe0"))
	P.part(b, P.cyl(0.13, 0.13, 0.14, 8), Vector3(0, 0.52, 0), Color("c9ccd6"))
	P.part(b, P.cyl(0.028, 0.028, 0.26, 5), Vector3(0, 0.7, 0), Color("f4e3b0"))
	P.part(b, P.sph(0.08), Vector3(0, 0.86, 0), Color("ffb02e"))
	for k in 5:
		var a := k * TAU / 5
		P.part(b, P.sph(0.13), Vector3(cos(a) * 0.36, -0.12, sin(a) * 0.36), Color("fdfdff"), Vector3(1, 1, 0.45), Vector3(0, -a + PI / 2, 0))
	P.bake(b)
	ball.set_meta("ball", b)
	tip = Label3D.new()
	tip.font_size = 44
	tip.outline_size = 14
	tip.pixel_size = 0.008
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.modulate = Color("b8ffb0")
	tip.outline_modulate = Color(0.1, 0.08, 0.2)
	add_child(tip)
	tip.position = pos + Vector3(0, 2.6, 0)
	best = int(game.goal_best)
	_place_keeper()
	new_ball()


func _place_keeper() -> void:
	keeper.position = pos + dir * (DIST - 0.4) + side() * keeper_off()


func new_ball() -> void:
	ball_at = pos
	ball.position = pos
	ball.visible = true
	(ball.get_meta("ball") as Node3D).rotation = Vector3.ZERO
	rolling = false
	wait_t = 0.0
	_label()


func _label() -> void:
	if rolling:
		tip.text = ""
	elif row > 0:
		tip.text = "GOAL KICK\n%d IN A ROW!  BEST: %d" % [row, best]
	elif best > 0:
		tip.text = "GOAL KICK\nKick it past the keeper!  BEST: %d" % best
	else:
		tip.text = "GOAL KICK\nRun into the ball to kick it past the keeper!"


func kick(way: Vector3) -> void:
	way.y = 0
	if rolling or wait_t > 0 or way.length() < 0.01:
		return
	roll_dir = way.normalized()
	rolling = true
	roll_t = 0.0
	kicks += 1
	armed = false
	game.sfx("bonk", -2)
	game.fx.text(ball_at + Vector3(0, 1.8, 0), "KICK!", Color("9fd0ff"), 56, 0.6)
	_label()


func _end(what: String) -> void:
	rolling = false
	ball.visible = false
	last = what
	var at := ball_at + Vector3(0, 2.4, 0)
	game.fx.burst(ball_at + Vector3(0, 0.6, 0), Color("6fb0ff"), 20, 7, 9)
	game.sfx("break")
	if what == "goal":
		var got: int = GOAL_COINS + ROW_COINS * mini(row, ROW_CAP) + Workshop.goal_coins(game)
		row += 1
		goals += 1
		game.coins += got
		var said := "GOAL! +%d COINS" % got
		if row % GEM_EVERY == 0:
			var k: String = GEMS[rng.randi_range(0, GEMS.size() - 1)]
			var gems: int = 1 + Workshop.bonus_gems(game)
			game.ores[k] = int(game.ores.get(k, 0)) + gems
			said = "%d IN A ROW!!! +%d COINS +%d GEM%s" % [row, got, gems, "" if gems == 1 else "S"]
			game.sfx("item", -2)
		else:
			game.sfx("coin")
		game.fx.text(at, said, Color("ffe14a"), 60, 1.6)
		game.fx.shake = maxf(game.fx.shake, 0.3)
		if row > best:
			best = row
			game.goal_best = best
		game.save_game(false)
	else:
		row = 0
		game.fx.text(at, "SAVED!" if what == "saved" else "MISSED!", Color("ff8a8a"), 56, 1.2)
	wait_t = RESET


func step(dt: float) -> void:
	var l = game.leader()
	keep_a += keeper_speed() * dt
	_place_keeper()
	if rolling:
		roll_t += dt
		var before: float = (ball_at - pos).dot(dir)
		ball_at += roll_dir * ROLL * dt
		var gy := level.ground_below(ball_at.x, ball_at.z, ball_at.y + 1.5)
		if gy > -50:
			ball_at.y = move_toward(ball_at.y, gy, 12.0 * dt)
		ball.position = ball_at
		(ball.get_meta("ball") as Node3D).rotate(Vector3(roll_dir.z, 0, -roll_dir.x).normalized(), ROLL * dt / 0.5)
		var along: float = (ball_at - pos).dot(dir)
		if before < DIST and along >= DIST:   # it crosses the goal line
			var off: float = (ball_at - pos).dot(side())
			if absf(off) > GOAL_W * 0.5 - 0.3:
				_end("missed")
			elif absf(off - keeper_off()) < KEEP_HW + 0.45:
				_end("saved")
			else:
				_end("goal")
		elif roll_t >= FUSE:
			_end("missed")
		return
	var d := Vector2(l.position.x - pos.x, l.position.z - pos.z).length()
	if wait_t > 0:
		wait_t -= dt
		if wait_t <= 0:
			wait_t = 0.001   # ready: a new ball comes when you've stepped away
			if d > REARM:
				new_ball()
				armed = true
		return
	if not armed:
		if d > REARM:
			armed = true
		return
	ball.position.y = pos.y + absf(sin(Time.get_ticks_msec() * 0.004)) * 0.08
	if d < KICK and absf(l.position.y - pos.y) < 1.5 and game.home.mode == "":
		var way := Vector3(l.vel.x, 0, l.vel.z)
		if way.length() < 1.0:
			way = Vector3(pos.x - l.position.x, 0, pos.z - l.position.z)
		kick(way)
