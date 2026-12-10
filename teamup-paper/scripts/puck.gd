class_name Pucks
extends Node3D
## PUCKS (FROSTY RINK): a giant black hockey puck. It sits still until you touch it.
##   * you:      run into one and it SLIDES straight away from you (SLIDE blocks a second, up to
##               FAR blocks) until it meets a wall or an edge. It never hurts you, and you can
##               push it again from where it stopped. Left alone for HOME_T s away from its red
##               dot, it pops back there.
##   * bad guys: every one it slides into takes DMG (once a slide) and pays PAY coin.
##   * HOCKEY KRAG (his rink has 4): slide one into him (foes.gd `puck_hit`): the only time he
##     can be hurt.

const R := 0.7                 # how wide a puck is
const TOUCH := 0.35            # ... and how close to its side counts as touching
const HIGH := 1.2
const SLIDE := 13.0
const FAR := 18.0
const COOL := 0.3              # seconds after it stops before it can be pushed again
const HOME_T := 6.0
const DMG := 4
const PAY := 1

var game
var level: Level
var list: Array = []           # {home, at, node, dir, left, state ("rest" / "slide" / "stop"), t, cool, hit}
var pushes := 0                # (for the tests)
var foe_hits := 0
var boss_hits := 0
var walls := 0
var went_home := 0
var paid := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.puck_spots:
		add(p)


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var body := Node3D.new()
	n.add_child(body)
	P.part(body, P.cyl(R, R, 0.42, 20), Vector3(0, 0.21, 0), Color("23233a"))
	P.part(body, P.cyl(R * 1.01, R * 1.01, 0.1, 20), Vector3(0, 0.21, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(R * 0.55, R * 0.55, 0.03, 16), Vector3(0, 0.435, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(R * 0.3, R * 0.3, 0.03, 12), Vector3(0, 0.45, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var d := {"home": p, "at": p, "node": n, "dir": Vector3.ZERO, "left": 0.0, "state": "rest", "t": 0.0, "cool": 0.0, "hit": []}
	list.append(d)
	return d


## Send this puck sliding that way now (walking into it does this; the tests call it).
func push(c: Dictionary, dir: Vector3) -> bool:
	dir.y = 0
	if c.state == "slide" or float(c.cool) > 0 or dir.length() < 0.05:
		return false
	c.dir = dir.normalized()
	c.left = FAR
	c.state = "slide"
	c.t = 0.0
	c.hit = []
	pushes += 1
	game.sfx("swap", -2)
	game.fx.burst((c.at as Vector3) + Vector3(0, 0.3, 0), Color("eaf6ff"), 8, 4, 3)
	return true


func _stop(c: Dictionary, wall: bool) -> void:
	c.state = "stop" if (c.at as Vector3).distance_to(c.home) > 0.3 else "rest"
	c.t = 0.0
	c.cool = COOL
	if wall:
		walls += 1
		if (c.at as Vector3).distance_to(game.leader().position) < 30.0:
			game.sfx("bonk", -6)
		game.fx.burst((c.at as Vector3) + (c.dir as Vector3) * R + Vector3(0, 0.3, 0), Color("eaf6ff"), 6, 3, 2)


## Can a puck be here? (floor under it, no block in it)
func room(p: Vector3) -> bool:
	var y := int(floorf(p.y + 0.3))
	return level.solid(int(floorf(p.x)), y - 1, int(floorf(p.z))) and not level.solid(int(floorf(p.x)), y, int(floorf(p.z)))


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.at
		c.cool = maxf(0.0, float(c.cool) - dt)
		if c.state != "slide":
			var dy: float = l.position.y - at.y
			var away := Vector3(at.x - l.position.x, 0, at.z - l.position.z)
			if dy > -0.5 and dy < HIGH and away.length() < R + TOUCH + l.hw:
				if away.length() < 0.05:
					away = Vector3(l.facing.x, 0, l.facing.z)
				push(c, away)
			elif c.state == "stop":
				c.t = float(c.t) + dt
				if float(c.t) >= HOME_T:   # nobody wants it: back to its red dot
					game.fx.burst(at + Vector3(0, 0.3, 0), Color("eaf6ff"), 10, 4, 3)
					c.at = c.home
					c.state = "rest"
					(c.node as Node3D).position = c.home
					game.fx.burst((c.home as Vector3) + Vector3(0, 0.3, 0), Color("eaf6ff"), 10, 4, 3)
					went_home += 1
			continue
		var dir: Vector3 = c.dir
		var d := minf(SLIDE * dt, float(c.left))
		var nxt := at + dir * d
		if not room(nxt + dir * R):
			_stop(c, level.solid(int(floorf((nxt + dir * R).x)), int(floorf(at.y + 0.3)), int(floorf((nxt + dir * R).z))))
			continue
		at = nxt
		c.at = at
		c.left = float(c.left) - d
		var node: Node3D = c.node
		node.position = at
		node.rotation.y += dt * 9.0
		var stopped := false
		for f in game.foes:
			if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
				continue
			if absf(f.position.y - at.y) > 1.5 + (f.height if f.is_boss else 0.0):
				continue
			if Vector2(f.position.x - at.x, f.position.z - at.z).length() > R + f.hw + 0.15:
				continue
			if f.is_boss:
				if f.kind == "hockeykrag" and f.puck_hit(game, c):
					boss_hits += 1
				stopped = true
				break
			if (c.hit as Array).has(f.get_instance_id()):
				continue
			(c.hit as Array).append(f.get_instance_id())
			f.safe_t = 0
			f.hurt(DMG, game)
			foe_hits += 1
			paid += PAY
			game.coins += PAY
			if is_instance_valid(f) and f.dying < 0:
				f.vel = dir * 5.0 + Vector3(0, 5.0, 0)
			game.fx.burst(at + Vector3(0, 0.5, 0), Color("ffd23a"), 8, 4, 3)
			if at.distance_to(l.position) < 30.0:
				game.sfx("stomp", -4)
		if stopped:
			_stop(c, false)
		elif float(c.left) <= 0.001:
			_stop(c, false)
