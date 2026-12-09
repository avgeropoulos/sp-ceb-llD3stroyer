class_name Crackers
extends Node3D
## FIRECRACKER BOXES (FIREWORK FESTIVAL): a red box of fireworks that never moves. Touch it
## and its fuse is lit: 3... 2... 1... BANG! Fireworks shoot up, and every bad guy within
## BLAST of it is blown away. Your own fireworks never hurt you. A new box pops up at the
## same spot after BACK s. ROCKET KRAG's stage has 4 of them: a BANG right next to him is
## the only thing that makes him dizzy (foes.gd `cracker_hit`).

const TOUCH := 1.1             # how close you have to be to light it
const FUSE := 2.5
const BLAST := 4.0
const BOSS_R := 4.5            # ROCKET KRAG has to be this close
const DMG := 6
const BACK := 10.0

var game
var level: Level
var list: Array = []           # {pos, node, spark, state ("ready" / "lit" / "gone"), t, count}
var lit := 0                   # (for the tests)
var booms := 0
var blasted := 0
var boss_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.cracker_spots:
		add(p)


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var box := Node3D.new()
	n.add_child(box)
	P.part(box, P.box(Vector3(0.9, 0.7, 0.9)), Vector3(0, 0.35, 0), Color("e8413b"))
	P.part(box, P.box(Vector3(0.92, 0.14, 0.92)), Vector3(0, 0.35, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 4:   # four little rockets poking out of the top
		var x := -0.2 + (k % 2) * 0.4
		var z := -0.2 + (k / 2) * 0.4
		var c: Color = [Color("3f8fff"), Color("4cd06a"), Color("ffd23a"), Color("c77dff")][k]
		P.part(box, P.cyl(0.09, 0.09, 0.4, 8), Vector3(x, 0.85, z), c)
		P.part(box, P.cyl(0.0, 0.11, 0.18, 8), Vector3(x, 1.14, z), Color("fdfdff"))
	P.part(box, P.cyl(0.02, 0.02, 0.3, 5), Vector3(0.5, 0.6, 0), Color("6e4526"), Vector3.ONE, Vector3(0, 0, -0.9))   # the fuse
	P.bake(box)
	var spark: MeshInstance3D = P.part(n, P.sph(0.12), Vector3(0.64, 0.72, 0), Color("fff2a0"), Vector3.ONE, Vector3.ZERO, false, 2.5)
	spark.visible = false
	var d := {"pos": p, "node": n, "spark": spark, "state": "ready", "t": 0.0, "count": 0}
	list.append(d)
	return d


## Light the fuse (it does nothing if it's already lit or gone).
func light(c: Dictionary) -> void:
	if c.state != "ready":
		return
	c.state = "lit"
	c.t = FUSE - Workshop.fuse_less(game)
	c["fuse"] = c.t
	c.count = 0
	lit += 1
	(c.spark as Node3D).visible = true
	game.sfx("alert", -6)


func _boom(c: Dictionary) -> void:
	booms += 1
	c.state = "gone"
	c.t = BACK * Workshop.back_mult(game)
	(c.node as Node3D).visible = false
	(c.spark as Node3D).visible = false
	var at: Vector3 = c.pos
	game.sfx("slam", -2)
	game.fx.shake = maxf(game.fx.shake, 0.5)
	var reach: float = BLAST + Workshop.cracker_more(game)
	var pay := 0
	game.fx.ring(at, reach)
	game.fx.burst(at + Vector3(0, 0.6, 0), Color("ffd23a"), 30, 9, 4)
	game.fx.burst(at + Vector3(0, 0.6, 0), Color("ff4f6d"), 20, 7, 6)
	game.fx.text(at + Vector3(0, 2.4, 0), "BANG!", Color("ffd23a"), 90, 1.2)
	if game.fireworks and is_instance_valid(game.fireworks) and game.fireworks.live_nodes() < Fireworks.MAX_LIVE - 6:
		for k in 3:
			game.fireworks._launch(at + Vector3(-0.3 + k * 0.3, 0.8, 0), "star")
	for f in game.foes.duplicate():
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		var d := Vector2(f.position.x - at.x, f.position.z - at.z).length()
		if absf(f.position.y - at.y) > 5.0:
			continue
		if f.kind == "rocketkrag":
			if d < BOSS_R + Workshop.cracker_more(game) + f.hw * 0.5:
				var b0: int = f.bangs
				f.cracker_hit(game)
				if f.bangs > b0:
					boss_hits += 1
		elif not f.is_boss and d < reach:
			f.safe_t = 0
			f.hurt(DMG, game)
			blasted += 1
			pay += Workshop.cracker_coins(game)
	if pay > 0:   # PARTY BOX
		game.coins += pay
		game.fx.text(at + Vector3(0, 3.2, 0), "+%d" % pay, Color("ffd23a"), 54, 1.0)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.pos
		var n: Node3D = c.node
		match c.state:
			"lit":   # (a lit fuse burns down wherever you are)
				c.t -= dt
				var fuse: float = float(c.get("fuse", FUSE))
				var k: float = 1.0 - c.t / fuse
				n.rotation.z = sin(c.t * 40.0) * 0.06 * (0.4 + k)
				n.scale = Vector3.ONE * (1.0 + 0.12 * k + 0.05 * sin(c.t * 22.0))
				(c.spark as Node3D).scale = Vector3.ONE * (0.8 + 0.5 * absf(sin(c.t * 30.0)))
				var num := ceili(c.t / (fuse / 3.0))
				if num != c.count and num >= 1:
					c.count = num
					game.fx.text(at + Vector3(0, 2.0, 0), str(num), Color("fff2a0"), 70, 0.6)
					game.sfx("mine", -6)
				if c.t <= 0:
					n.rotation.z = 0
					n.scale = Vector3.ONE
					_boom(c)
			"gone":
				c.t -= dt
				if c.t <= 0.5:   # a new box pops up
					n.visible = true
					n.scale = Vector3.ONE * clampf(1.0 - c.t / 0.5, 0.05, 1.0)
				if c.t <= 0:
					n.scale = Vector3.ONE
					c.state = "ready"
			_:
				if absf(l.position.x - at.x) > 45.0 or absf(l.position.z - at.z) > 45.0:
					continue
				if absf(l.position.y - at.y) < 2.5 and Vector2(l.position.x - at.x, l.position.z - at.z).length() < TOUCH:
					light(c)
