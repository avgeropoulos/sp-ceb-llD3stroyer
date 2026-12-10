class_name Seesaws
extends Node3D
## SEESAWS (PLAYGROUND): a plank on a post with a big red ball on its low end. It never moves by
## itself.
##   * you:      jump on the high end: BOING! The ball flies off the other end, over THROW blocks
##               (it leans towards a bad guy who is out in front), and comes down with a THUD.
##               It never hurts you. After REST s a new ball is on the plank.
##   * bad guys: every one where the ball lands takes DMG and pays PAY coin.
##   * TEETER KRAG (his yard has 4, all aimed at the middle): land a ball on him (foes.gd
##     `seesaw_hit`): the only time he can be hurt.

const LEN := 4.0               # how long the plank is
const POST := 0.75             # how high its middle is
const TILT := 0.36             # how far it tips (radians)
const THROW := 7.0             # how far past its end the ball lands
const FLY := 0.9               # seconds the ball is in the air
const ARC := 5.0               # how high it goes
const R := 0.9                 # how close to the high end you have to land
const HIGH := 3.5              # ... and from how far up at most
const BOUNCE := 7.0            # the little hop it gives you
const AIM := 5.0               # how far the ball leans towards a bad guy
const BALL := 0.45
const BLAST := 1.8             # bad guys this close to where it lands are hit
const BOSS_BLAST := 2.8
const REST := 3.0
const DMG := 5
const PAY := 1

var game
var level: Level
var saws: Array = []           # {pos, dir, throw, plank, ball, state ("ready" / "fly" / "rest"), t, from, to}
var launches := 0              # (for the tests)
var thuds := 0
var foe_hits := 0
var boss_hits := 0
var paid := 0
var reloads := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for r: Array in lv.seesaw_spots:
		add(r[0], r[1], THROW)


## The end you jump on ...
func high_end(s: Dictionary) -> Vector3:
	return (s.pos as Vector3) - (s.dir as Vector3) * (LEN * 0.5 - 0.3)


## ... where the ball sits ...
func ball_end(s: Dictionary) -> Vector3:
	return (s.pos as Vector3) + (s.dir as Vector3) * (LEN * 0.5 - 0.4) + Vector3(0, POST - sin(TILT) * (LEN * 0.5 - 0.4) + BALL + 0.1, 0)


## ... and where it comes down when no bad guy is out in front.
func landing(s: Dictionary) -> Vector3:
	return (s.pos as Vector3) + (s.dir as Vector3) * (LEN * 0.5 + float(s.throw))


func add(p: Vector3, dir: Vector3, throw: float) -> Dictionary:
	var P := Toys
	dir.y = 0
	dir = dir.normalized()
	var s := {"pos": p, "dir": dir, "throw": throw, "state": "ready", "t": 0.0, "from": Vector3.ZERO, "to": Vector3.ZERO}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	node.rotation.y = atan2(dir.x, dir.z)
	var base := Node3D.new()
	node.add_child(base)
	P.part(base, P.box(Vector3(0.5, POST, 0.5)), Vector3(0, POST * 0.5, 0), Color("3f6fd8"))
	P.part(base, P.box(Vector3(0.9, 0.16, 0.7)), Vector3(0, 0.08, 0), Color("2f4f9a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(base)
	var plank := Node3D.new()
	node.add_child(plank)
	plank.position = Vector3(0, POST, 0)
	P.part(plank, P.box(Vector3(0.8, 0.14, LEN)), Vector3(0, 0.07, 0), Color("ffc21e"))
	for e in [-1.0, 1.0]:   # a seat and a handle at each end
		P.part(plank, P.box(Vector3(0.84, 0.08, 0.7)), Vector3(0, 0.17, e * (LEN * 0.5 - 0.4)), Color("ff5a4a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(plank, P.box(Vector3(0.5, 0.36, 0.08)), Vector3(0, 0.32, e * (LEN * 0.5 - 0.95)), Color("3f6fd8"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(plank)
	plank.rotation.x = TILT
	var ball := Node3D.new()
	add_child(ball)
	P.part(ball, P.sph(BALL), Vector3.ZERO, Color("ff5a4a"))
	P.part(ball, P.cyl(BALL * 1.01, BALL * 1.01, 0.12, 12), Vector3.ZERO, Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(ball)
	s["plank"] = plank
	s["ball"] = ball
	ball.position = ball_end(s)
	saws.append(s)
	return s


## Fling the ball of this seesaw. The tests call it too.
func launch(s: Dictionary) -> bool:
	if s.state != "ready":
		return false
	var dir: Vector3 = s.dir
	var side := Vector3(-dir.z, 0, dir.x)
	var from := ball_end(s)
	var to := landing(s)
	var best := AIM + 0.01
	for f in game.foes:   # lean towards a bad guy out in front
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive or f.state == "sleep":
			continue
		if absf(f.position.y - (s.pos as Vector3).y) > 2.5:
			continue
		var rel: Vector3 = f.position - landing(s)
		var d := Vector2(rel.dot(dir), rel.dot(side)).length()
		if (f.position - from).dot(dir) < 2.0:
			continue
		if d < best:
			best = d
			to = Vector3(f.position.x, (s.pos as Vector3).y, f.position.z)
	s.from = from
	s.to = to
	s.state = "fly"
	s.t = 0.0
	launches += 1
	(s.plank as Node3D).rotation.x = -TILT
	game.sfx("jump", -2)
	return true


func _land(s: Dictionary) -> void:
	var at: Vector3 = s.to
	thuds += 1
	var l = game.leader()
	if at.distance_to(l.position) < 34.0:
		game.sfx("slam", -4)
		game.fx.shake = maxf(game.fx.shake, 0.35)
	game.fx.burst(at + Vector3(0, 0.3, 0), Color("ff5a4a"), 14, 5, 4)
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - at.y) > 2.5 + (f.height if f.is_boss else 0.0):
			continue
		var d := Vector2(f.position.x - at.x, f.position.z - at.z).length()
		if f.is_boss:
			if f.kind == "teeterkrag" and d < BOSS_BLAST + f.hw and f.seesaw_hit(game):
				boss_hits += 1
			continue
		if d > BLAST + f.hw:
			continue
		f.safe_t = 0
		f.hurt(DMG, game)
		foe_hits += 1
		paid += PAY
		game.coins += PAY
		game.fx.burst(f.position + Vector3(0, 0.5, 0), Color("ffd23a"), 8, 4, 3)


func step(dt: float) -> void:
	if saws.is_empty():
		return
	var l = game.leader()
	for s: Dictionary in saws:
		match s.state:
			"ready":
				var h := high_end(s)
				var dy: float = l.position.y - h.y
				if dy < 0.3 or dy > HIGH or l.vel.y > -0.5:
					continue
				if Vector2(l.position.x - h.x, l.position.z - h.z).length() < R + l.hw:
					if launch(s):
						l.vel.y = BOUNCE
			"fly":
				s.t = float(s.t) + dt
				var u := clampf(float(s.t) / FLY, 0.0, 1.0)
				var p: Vector3 = (s.from as Vector3).lerp(s.to as Vector3, u)
				p.y += ARC * 4.0 * u * (1.0 - u) + BALL * u
				(s.ball as Node3D).position = p
				(s.ball as Node3D).rotation.x += dt * 9.0
				if u >= 1.0:
					_land(s)
					s.state = "rest"
					s.t = 0.0
					(s.ball as Node3D).visible = false
			"rest":
				s.t = float(s.t) + dt
				if float(s.t) >= REST:
					s.state = "ready"
					reloads += 1
					(s.plank as Node3D).rotation.x = TILT
					(s.ball as Node3D).visible = true
					(s.ball as Node3D).position = ball_end(s)
