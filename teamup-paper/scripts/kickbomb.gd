class_name KickBombs
extends Node3D
## BOMB BALLS (SPORTS PARK): big blue bombs that stay put until you run into one. Then you
## KICK it: it rolls the way you ran and goes BOOM on the first bad guy (or wall) it meets,
## or when its fuse runs out. The boom hits every bad guy near it, never you. A new ball
## pops up on the same spot a few seconds later. CHAMP KRAG's castle has 3 of them: a
## bomb ball is the only thing that hurts him (foes.gd `bomb_ball_hit`).

const KICK := 1.0
const ROLL := 12.0
const FUSE := 1.6
const BLAST := 2.6
const DMG := 4
const BACK := 5.0              # a new ball after this long
const REARM := 2.2             # ... and it can't be kicked again until you've stepped this far away

var game
var level: Level
var balls: Array = []          # {home, at, node, ball, dir, rolling, t, wait, armed}
var kicks := 0                 # (for the tests)
var booms := 0
var last_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.bomb_spots:
		add(p)


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var ball := P.piv(n, Vector3(0, 0.5, 0))
	P.part(ball, P.sph(0.5), Vector3.ZERO, Color("2f6fe0"))
	P.part(ball, P.sph(0.18), Vector3(-0.17, 0.2, 0.33), Color("8fb8ff"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
	P.part(ball, P.cyl(0.13, 0.13, 0.14, 8), Vector3(0, 0.52, 0), Color("c9ccd6"))
	P.part(ball, P.cyl(0.028, 0.028, 0.26, 5), Vector3(0, 0.7, 0), Color("f4e3b0"))
	P.part(ball, P.sph(0.08), Vector3(0, 0.86, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
	for k in 5:   # white patches, like a football
		var a := k * TAU / 5
		P.part(ball, P.sph(0.13), Vector3(cos(a) * 0.36, -0.12, sin(a) * 0.36), Color("fdfdff"), Vector3(1, 1, 0.45), Vector3(0, -a + PI / 2, 0), false)
	P.bake(ball)
	var b := {"home": p, "at": p, "node": n, "ball": ball, "dir": Vector3.ZERO, "rolling": false, "t": 0.0, "wait": 0.0, "armed": true}
	balls.append(b)
	return b


## Kick ball b this way (flat). False if it's already rolling or not there.
func kick(b: Dictionary, way: Vector3) -> bool:
	way.y = 0
	if b.rolling or b.wait > 0 or way.length() < 0.01:
		return false
	b.dir = way.normalized()
	b.rolling = true
	b.t = 0.0
	b.armed = false
	kicks += 1
	game.sfx("bonk", -2)
	game.fx.text(b.at + Vector3(0, 1.8, 0), "KICK!", Color("9fd0ff"), 56, 0.6)
	return true


func _boom(b: Dictionary) -> void:
	b.rolling = false
	b.wait = BACK * Workshop.back_mult(game)
	b.node.visible = false
	booms += 1
	var at: Vector3 = b.at
	var hits := 0
	var blast: float = BLAST + Workshop.kick_blast(game)
	for f in game.foes.duplicate():
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if Vector2(f.position.x - at.x, f.position.z - at.z).length() < blast + f.hw and absf(f.position.y - at.y) < 4.0:
			hits += 1
			if f.kind == "champkrag":
				f.bomb_ball_hit(game)
			else:
				f.hurt(1 if f.is_boss else DMG, game)
	last_hits = hits
	game.fx.ring(at, blast)
	Workshop.pay_boom(game, at, hits)
	game.fx.burst(at + Vector3(0, 0.6, 0), Color("6fb0ff"), 24, 8, 10)
	game.fx.shake = maxf(game.fx.shake, 0.4)
	game.sfx("break")
	if hits > 1:
		game.fx.text(at + Vector3(0, 2.4, 0), "%d IN ONE BOOM!" % hits, Color("ffe14a"), 56, 1.2)


func step(dt: float) -> void:
	if balls.is_empty():
		return
	var l = game.leader()
	for b: Dictionary in balls:
		if b.rolling:
			b.t += dt
			var nxt: Vector3 = b.at + b.dir * ROLL * dt
			var gy: float = level.ground_below(nxt.x, nxt.z, b.at.y + 1.2)
			var wall: bool = level.solid(floori(nxt.x), floori(b.at.y + 1.3), floori(nxt.z)) or gy > b.at.y + 1.05
			var hit: bool = wall or b.t >= FUSE or gy < b.at.y - 6.0
			if not wall:
				b.at = Vector3(nxt.x, move_toward(b.at.y, gy, 14.0 * dt) if gy > -50 else b.at.y, nxt.z)
			for f in game.foes:
				if is_instance_valid(f) and f.dying < 0 and f.alive and absf(f.position.y - b.at.y) < 3.0 \
						and Vector2(f.position.x - b.at.x, f.position.z - b.at.z).length() < f.hw + 0.6:
					hit = true
			b.node.position = b.at
			(b.ball as Node3D).rotate(Vector3(b.dir.z, 0, -b.dir.x).normalized(), ROLL * dt / 0.5)
			if hit:
				_boom(b)
			continue
		var d := Vector2(l.position.x - b.home.x, l.position.z - b.home.z).length()
		if b.wait > 0:
			b.wait -= dt
			if b.wait <= 0:   # a new ball pops up on its spot
				b.wait = 0.0
				b.at = b.home
				b.node.position = b.home
				b.node.visible = true
				(b.ball as Node3D).rotation = Vector3.ZERO
				b.armed = d > REARM
				game.fx.burst(b.home + Vector3(0, 0.5, 0), Color("8fb8ff"), 8, 3, 4)
			continue
		if not b.armed:
			if d > REARM:
				b.armed = true
			continue
		if d < KICK and absf(l.position.y - b.home.y) < 1.5:
			var way := Vector3(l.vel.x, 0, l.vel.z)
			if way.length() < 1.0:
				way = Vector3(b.home.x - l.position.x, 0, b.home.z - l.position.z)
			kick(b, way)
