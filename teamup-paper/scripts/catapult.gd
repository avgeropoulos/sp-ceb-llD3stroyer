class_name Catapults
extends Node3D
## CATAPULTS (KNIGHTS' FAIR): a wooden catapult aimed at a red X on the ground. Touch it:
## TWANG! Its rock flies in a high arc (FLY s) and lands on the X: THUD! Then the arm winds
## back for REST s. Nothing here ever moves by itself.
##   * you:      the rock never hurts you.
##   * bad guys: within BLAST of where it lands: hurt (DMG) and thrown up.
##   * KNIGHT KRAG (his yard has 4, all aimed at the X in the middle): a rock CLONKS him on
##     the helmet (foes.gd `rock_hit`): the only time he can be hurt.

const TOUCH := 1.2
const FLY := 1.1               # seconds the rock is in the air
const REST := 2.5
const TOP := 7.0               # how high the rock's arc goes
const BLAST := 2.6
const BOSS_R := 2.4
const DMG := 6

var game
var level: Level
var list: Array = []           # {pos, target, node, arm, rock, state ("ready" / "fly" / "rest"), t}
var shots := 0                 # (for the tests)
var lands := 0
var squashed := 0
var boss_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for sp: Array in lv.catapult_spots:
		add(sp[0], sp[1])


## A catapult at p whose rock lands on `target`.
func add(p: Vector3, target: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var dir := target - p
	dir.y = 0
	var yaw := atan2(dir.x, dir.z)
	var fixed := Node3D.new()
	n.add_child(fixed)
	fixed.rotation.y = yaw
	for s in [-1.0, 1.0]:   # the frame: two beams, four wheels, two uprights
		P.part(fixed, P.box(Vector3(0.18, 0.18, 2.2)), Vector3(s * 0.6, 0.36, 0), Color("7a5230"))
		P.part(fixed, P.box(Vector3(0.16, 1.3, 0.16)), Vector3(s * 0.6, 0.95, 0.3), Color("96663f"))
		for z in [-0.8, 0.8]:
			P.part(fixed, P.cyl(0.3, 0.3, 0.14, 10), Vector3(s * 0.74, 0.3, z), Color("4a3320"), Vector3.ONE, Vector3(0, 0, PI / 2))
	P.part(fixed, P.box(Vector3(1.4, 0.16, 0.16)), Vector3(0, 1.55, 0.3), Color("96663f"))
	P.part(fixed, P.box(Vector3(1.4, 0.14, 0.14)), Vector3(0, 0.36, -0.9), Color("7a5230"))
	P.bake(fixed)
	var arm := Node3D.new()   # the throwing arm: pivots on the cross-beam, a cup on the far end
	n.add_child(arm)
	arm.rotation.y = yaw
	var pv := Node3D.new()
	arm.add_child(pv)
	pv.position = Vector3(0, 0.5, 0.3)
	P.part(pv, P.box(Vector3(0.14, 0.14, 2.0)), Vector3(0, 0, -0.9), Color("b88a55"))
	P.part(pv, P.cyl(0.3, 0.2, 0.2, 10), Vector3(0, 0.12, -1.8), Color("4a3320"))
	pv.rotation.x = -0.25
	var rock := Node3D.new()
	add_child(rock)
	P.part(rock, P.sph(0.42), Vector3.ZERO, Color("8a8e96"), Vector3(1, 0.9, 1))
	P.part(rock, P.sph(0.2), Vector3(0.2, 0.2, 0.15), Color("a4a8b0"), Vector3.ONE, Vector3.ZERO, false)
	var d := {"pos": p, "target": target, "node": n, "arm": pv, "rock": rock, "state": "ready", "t": 0.0, "yaw": yaw}
	rock.position = _cup(d)
	list.append(d)
	return d


## Where the rock sits in the cup.
func _cup(c: Dictionary) -> Vector3:
	var back := Vector3(0, 0, -1.5).rotated(Vector3.UP, float(c.yaw))
	return (c.pos as Vector3) + back + Vector3(0, 1.15, 0)


## Fire it now (touching it does this; the tests call it).
func fire(c: Dictionary) -> bool:
	if c.state != "ready":
		return false
	c.state = "fly"
	c.t = 0.0
	shots += 1
	(c.arm as Node3D).rotation.x = 1.1
	game.sfx("swap", -2)
	game.fx.text((c.pos as Vector3) + Vector3(0, 2.6, 0), "TWANG!", Color("ffd23a"), 60, 0.8)
	return true


## Where the rock is, k = 0..1 through its flight.
func rock_at(c: Dictionary, k: float) -> Vector3:
	var a := _cup(c)
	var b: Vector3 = (c.target as Vector3) + Vector3(0, 0.4, 0)
	var p := a.lerp(b, k)
	p.y += TOP * 4.0 * k * (1.0 - k)
	return p


func _land(c: Dictionary) -> void:
	var at: Vector3 = c.target
	lands += 1
	game.fx.shake = maxf(game.fx.shake, 0.5)
	game.fx.ring(at, BLAST)
	game.fx.burst(at + Vector3(0, 0.3, 0), Color("8a8e96"), 18, 6, 6)
	if at.distance_to(game.leader().position) < 40.0:
		game.sfx("slam", -4)
	var pay := 0
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - at.y) > 3.0:
			continue
		var d := Vector2(f.position.x - at.x, f.position.z - at.z).length()
		if f.kind == "knightkrag":
			if d < BOSS_R + f.hw * 0.5:
				var c0: int = f.clonks
				f.rock_hit(game)
				if f.clonks > c0:
					boss_hits += 1
		elif not f.is_boss and d < BLAST + Workshop.rock_wide(game):
			f.safe_t = 0
			f.hurt(DMG + Workshop.rock_dmg(game), game)
			if is_instance_valid(f) and f.dying < 0:
				f.vel.y = 8.0
			squashed += 1
			pay += Workshop.rock_coins(game)
	if pay > 0:
		game.coins += pay
		game.fx.text(at + Vector3(0, 2.0, 0), "+%d" % pay, Color("ffd23a"), 56, 1.0)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.pos
		match c.state:
			"ready":
				if absf(l.position.x - at.x) < TOUCH and absf(l.position.z - at.z) < TOUCH and absf(l.position.y - at.y) < 2.5:
					fire(c)
			"fly":
				c.t += dt
				var k: float = clampf(c.t / FLY, 0.0, 1.0)
				var r: Node3D = c.rock
				r.position = rock_at(c, k)
				r.rotation.x += dt * 9.0
				if k >= 1.0:
					_land(c)
					r.visible = false
					c.state = "rest"
					c.t = REST * Workshop.catapult_rest(game)
			"rest":
				c.t -= dt
				var a: Node3D = c.arm
				a.rotation.x = lerpf(-0.25, 1.1, clampf(c.t / (REST * Workshop.catapult_rest(game)), 0.0, 1.0))
				if c.t <= 0 and Vector2(l.position.x - at.x, l.position.z - at.z).length() > TOUCH * 1.3:
					c.state = "ready"
					a.rotation.x = -0.25
					var r2: Node3D = c.rock
					r2.position = _cup(c)
					r2.rotation = Vector3.ZERO
					r2.visible = true
