class_name BombAlley
extends Node3D
## BOMB BOWLING at home: a big blue bomb sits on its spot and 6 wooden KRAG PINS stand at the
## end of the lane. Run into the bomb and you KICK it: it rolls the way you ran, and goes BOOM
## in the middle of the pins (or when its fuse runs out, if you kicked it somewhere else). Every pin knocked over is PIN_COINS coins;
## all 6 at once is a STRIKE (STRIKE_COINS more and a gem). Step away and the pins stand up
## again with a new bomb.

const PINS := 6
const LANE := 8.0              # from the bomb to the front pin
const ROW := 1.1               # between rows of pins
const GAP := 1.3               # between pins in a row
const KICK := 1.1
const ROLL := 11.0
const FUSE := 1.5
const BLAST := 2.0
const NEAR := 4.0              # this close to the middle of the pins, it blows up as it passes
const PIN_COINS := 3
const STRIKE_COINS := 20
const REARM := 3.5
const RESET := 2.5
const GEMS := ["emerald", "ruby", "amethyst"]

var game
var level: Level
var pos := Vector3.ZERO        # where the bomb waits
var dir := Vector3.RIGHT       # down the lane
var bomb: Node3D
var bomb_at := Vector3.ZERO
var roll_dir := Vector3.ZERO
var rolling := false
var roll_t := 0.0
var last_d := 99.0
var armed := true
var wait_t := 0.0              # after the BOOM: pins lie about for a moment
var pins: Array = []           # {node, at, up, fall: Vector3, t}
var tip: Label3D
var rolls := 0
var strikes := 0
var best := 0
var last_down := 0
var rng := RandomNumberGenerator.new()


## A flat free strip of grass for the lane, clear of the other things at home.
## Returns [where the bomb waits, the lane's direction].
static func spot(lv: Level) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv), PrizeWheel.spot(lv), s]
	for off: Vector2i in [Vector2i(-12, 18), Vector2i(12, 20), Vector2i(-24, -4), Vector2i(24, -3), Vector2i(-10, -16), Vector2i(10, -17), Vector2i(-26, 16), Vector2i(26, 18), Vector2i(0, 24), Vector2i(0, -24)]:
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			var x := int(s.x) + off.x
			var z := int(s.z) + off.y
			var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
			var p := Vector3(x + 0.5, g, z + 0.5)
			if g < -50 or absf(g - s.y) > 2.5:
				continue
			if lane_free(lv, p, d, others):
				return [p, d]
	return [s + Vector3(-12, 0, 18), Vector3.RIGHT]


static func lane_free(lv: Level, p: Vector3, d: Vector3, others: Array) -> bool:
	var side := Vector3(-d.z, 0, d.x)
	for i in range(-2, int(LANE + ROW * 2) + 3):
		for j in range(-2, 3):
			var q := p + d * i + side * j
			if absf(lv.ground_below(q.x, q.z, p.y + 3.0) - p.y) > 0.01 or not Bunny._free(lv, q):
				return false
			for o: Vector3 in others:
				if q.distance_to(o) < 5.0:
					return false
	return true


## Where pin i stands: rows of 1, 2 and 3, the single pin in front.
func pin_spot(i: int) -> Vector3:
	var row := 0 if i == 0 else (1 if i < 3 else 2)
	var k: int = i - [0, 1, 3][row]
	var side := Vector3(-dir.z, 0, dir.x)
	var p: Vector3 = pos + dir * (LANE + row * ROW) + side * ((k - row * 0.5) * GAP)
	p.y = level.ground_below(p.x, p.z, pos.y + 3.0)
	if p.y < -50:
		p.y = pos.y
	return p


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	rng.randomize()
	var sp := spot(lv)
	pos = sp[0]
	dir = sp[1]
	var P := Toys
	# the lane: a strip of planks and two candy-striped posts
	var deco := Node3D.new()
	add_child(deco)
	var yaw := atan2(dir.x, dir.z)
	var mid := pos + dir * (LANE * 0.5 + 0.6)
	P.part(deco, P.box(Vector3(2.2, 0.06, LANE + 4.4)), mid + Vector3(0, 0.03, 0), Color("e0b070"), Vector3.ONE, Vector3(0, yaw, 0))
	var side := Vector3(-dir.z, 0, dir.x)
	for sd in [-1.0, 1.0]:
		P.part(deco, P.box(Vector3(0.14, 0.16, LANE + 4.4)), mid + side * sd * 1.17 + Vector3(0, 0.08, 0), Color("a86a3a"), Vector3.ONE, Vector3(0, yaw, 0))
		var post: Vector3 = pos + side * sd * 1.6 - dir * 0.2
		P.part(deco, P.cyl(0.1, 0.1, 1.5, 8), post + Vector3(0, 0.75, 0), Color("fffaf0"))
		P.part(deco, P.cyl(0.11, 0.11, 0.3, 8), post + Vector3(0, 0.5, 0), Color("e8413b"))
		P.part(deco, P.cyl(0.11, 0.11, 0.3, 8), post + Vector3(0, 1.1, 0), Color("e8413b"))
		P.part(deco, P.sph(0.17), post + Vector3(0, 1.6, 0), Color("ffd23a"))
	P.bake(deco)
	# the bomb: big, blue, with feet, eyes and a fuse
	bomb = Node3D.new()
	add_child(bomb)
	var ball := P.piv(bomb, Vector3(0, 0.55, 0))
	P.part(ball, P.sph(0.55), Vector3.ZERO, Color("2f6fe0"))
	P.part(ball, P.sph(0.2), Vector3(0.18, 0.2, -0.38), Color("8fb8ff"), Vector3(1, 1, 0.5))
	P.part(ball, P.cyl(0.14, 0.14, 0.16, 8), Vector3(0, 0.56, 0), Color("c9ccd6"))
	P.part(ball, P.cyl(0.03, 0.03, 0.3, 5), Vector3(0, 0.76, 0), Color("f4e3b0"))
	P.part(ball, P.sph(0.09), Vector3(0, 0.94, 0), Color("ffb02e"))
	for sd in [-1.0, 1.0]:
		P.part(ball, P.sph(0.09), Vector3(sd * 0.17, 0.1, 0.5), Color.WHITE, Vector3(1, 1.5, 0.5))
		P.part(ball, P.sph(0.045), Vector3(sd * 0.17, 0.1, 0.54), Color("14142a"), Vector3(1, 1.5, 0.5))
	P.bake(ball)
	bomb.set_meta("ball", ball)
	bomb.rotation.y = atan2(-dir.x, -dir.z)   # it looks at you as you run up
	# the pins: wooden KRAG cut-outs (green shell, horns, grumpy eyes)
	for i in PINS:
		var n := Node3D.new()
		add_child(n)
		P.part(n, P.cyl(0.2, 0.3, 0.7, 8), Vector3(0, 0.35, 0), Color("fffaf0"))
		P.part(n, P.cyl(0.21, 0.24, 0.14, 8), Vector3(0, 0.62, 0), Color("e8413b"))
		P.part(n, P.sph(0.27), Vector3(0, 0.95, 0), Color("f0c23a"))
		P.part(n, P.sph(0.3), Vector3(0, 0.5, 0.12), Color("2f9a4a"), Vector3(1, 1.1, 0.7))
		for sd in [-1.0, 1.0]:
			P.part(n, P.cyl(0.0, 0.06, 0.2, 5), Vector3(sd * 0.16, 1.2, 0), Color("fffaf0"), Vector3.ONE, Vector3(0, 0, -sd * 0.4))
			P.part(n, P.sph(0.05), Vector3(sd * 0.1, 1.0, -0.23), Color("14142a"))
		P.part(n, P.box(Vector3(0.3, 0.04, 0.04)), Vector3(0, 1.09, -0.22), Color("a8321e"))
		P.bake(n)
		n.rotation.y = yaw
		pins.append({"node": n, "at": Vector3.ZERO, "up": true, "fall": Vector3.ZERO, "t": 0.0})
	tip = Label3D.new()
	tip.font_size = 44
	tip.outline_size = 14
	tip.pixel_size = 0.008
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.modulate = Color("9fd0ff")
	tip.outline_modulate = Color(0.1, 0.08, 0.2)
	add_child(tip)
	tip.position = pos + Vector3(0, 2.6, 0)
	best = int(game.bowl_best)
	set_up_pins()


func set_up_pins() -> void:
	for i in PINS:
		var p: Dictionary = pins[i]
		p.at = pin_spot(i)
		p.up = true
		p.t = 0.0
		var n: Node3D = p.node
		n.position = p.at
		n.rotation = Vector3(0, atan2(dir.x, dir.z), 0)
		n.visible = true
	bomb_at = pos
	bomb.position = pos
	bomb.visible = true
	(bomb.get_meta("ball") as Node3D).rotation = Vector3.ZERO
	rolling = false
	wait_t = 0.0
	_label()


func standing() -> int:
	var n := 0
	for p in pins:
		if p.up:
			n += 1
	return n


func _label() -> void:
	if rolling:
		tip.text = ""
	elif best > 0:
		tip.text = "BOMB BOWLING\nRun into the bomb!  BEST: %d" % best
	else:
		tip.text = "BOMB BOWLING\nRun into the bomb to kick it!"


## Kick the bomb this way (flat). It rolls until it reaches a pin or its fuse runs out.
func kick(way: Vector3) -> void:
	way.y = 0
	if rolling or wait_t > 0 or way.length() < 0.01:
		return
	roll_dir = way.normalized()
	rolling = true
	roll_t = 0.0
	last_d = 99.0
	rolls += 1
	armed = false
	game.sfx("bonk", -2)
	game.fx.text(bomb_at + Vector3(0, 1.8, 0), "KICK!", Color("9fd0ff"), 56, 0.6)
	_label()


func _boom() -> void:
	rolling = false
	bomb.visible = false
	var down := 0
	var blast: float = BLAST + Workshop.bowl_blast(game)
	for p in pins:
		if p.up and Vector2(p.at.x - bomb_at.x, p.at.z - bomb_at.z).length() <= blast:
			p.up = false
			p.t = 0.0
			var away: Vector3 = p.at - bomb_at
			away.y = 0
			p.fall = (away.normalized() if away.length() > 0.05 else roll_dir) * rng.randf_range(4.0, 7.0) + Vector3(0, rng.randf_range(6.0, 9.0), 0)
			down += 1
	last_down = down
	game.fx.ring(bomb_at, blast)
	game.fx.burst(bomb_at + Vector3(0, 0.6, 0), Color("6fb0ff"), 24, 8, 10)
	game.fx.shake = 0.4
	game.sfx("break")
	var at := bomb_at + Vector3(0, 2.4, 0)
	if down == 0:
		game.fx.text(at, "MISSED!", Color("ff8a8a"), 56, 1.2)
	else:
		var got: int = down * (PIN_COINS + Workshop.pin_coins(game))
		var said := "%d PIN%s! +%d COINS" % [down, "" if down == 1 else "S", got]
		if down == PINS:
			got += STRIKE_COINS
			strikes += 1
			var k: String = GEMS[rng.randi_range(0, GEMS.size() - 1)]
			var gems: int = 1 + Workshop.bonus_gems(game)
			game.ores[k] = int(game.ores.get(k, 0)) + gems
			said = "STRIKE!!! +%d COINS +%d GEM%s" % [got, gems, "" if gems == 1 else "S"]
			game.sfx("item", -2)
		game.coins += got
		game.fx.text(at, said, Color("ffe14a"), 64 if down == PINS else 56, 1.8)
		if down > best:
			best = down
			game.bowl_best = best
		game.save_game(false)
	wait_t = RESET


func step(dt: float) -> void:
	var l = game.leader()
	for p in pins:   # knocked pins fly off, tumbling
		if not p.up and p.node.visible:
			p.t += dt
			p.fall.y -= 22.0 * dt
			p.node.position += p.fall * dt
			p.node.rotation.x += dt * 9.0
			p.node.rotation.z += dt * 6.0
			if p.t > 1.4:
				p.node.visible = false
	if rolling:
		roll_t += dt
		bomb_at += roll_dir * ROLL * dt
		var gy := level.ground_below(bomb_at.x, bomb_at.z, bomb_at.y + 1.5)
		if gy > -50:
			bomb_at.y = move_toward(bomb_at.y, gy, 12.0 * dt)
		bomb.position = bomb_at
		(bomb.get_meta("ball") as Node3D).rotate(Vector3(roll_dir.z, 0, -roll_dir.x).normalized(), ROLL * dt / 0.55)
		# BOOM where it passes closest to the middle of the pins
		var mid := pos + dir * (LANE + ROW)
		var d2 := Vector2(mid.x - bomb_at.x, mid.z - bomb_at.z).length()
		var passing := d2 < NEAR and d2 > last_d
		last_d = d2
		if passing or roll_t >= FUSE:
			_boom()
		return
	var d := Vector2(l.position.x - pos.x, l.position.z - pos.z).length()
	if wait_t > 0:
		wait_t -= dt
		if wait_t <= 0:
			wait_t = 0.001   # ready: the pins come back when you've stepped away
			if d > REARM:
				set_up_pins()
				armed = true
		return
	if not armed:
		if d > REARM:
			armed = true
		return
	bomb.position.y = pos.y + absf(sin(Time.get_ticks_msec() * 0.004)) * 0.08
	if d < KICK and absf(l.position.y - pos.y) < 1.5 and game.home.mode == "":
		var way := Vector3(l.vel.x, 0, l.vel.z)
		if way.length() < 1.0:
			way = Vector3(pos.x - l.position.x, 0, pos.z - l.position.z)
		kick(way)
