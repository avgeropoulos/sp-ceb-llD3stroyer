class_name Geysers
extends Node3D
## GEYSERS (SPLASH PARK): a hole in the ground that shoots water up by itself: it rests for
## REST s, bubbles for WARN s, then a column of water stands for UP s. It never moves.
##   * you:      WHEE! It throws you high up in the air (it never hurts).
##   * bad guys: thrown up and hurt (DMG), once an eruption.
##   * BLAZE KRAG (his pool has 4): standing on one when it goes up puts his fire out
##     (foes.gd `geyser_hit`): the only time he can be hurt.

const R := 1.4                 # how wide the water is
const REST := 4.5
const WARN := 1.2
const UP := 1.8
const TALL := 6.0
const BOUNCE := 19.0           # how fast it throws you up
const DMG := 5
const BOSS_R := 1.5

var game
var level: Level
var list: Array = []           # {pos, node, water, bubbles, t, state ("rest" / "warn" / "up"), threw: Array, whee}
var erupts := 0                # (for the tests)
var tossed := 0
var rides := 0
var boss_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	var i := 0
	for p: Vector3 in lv.geyser_spots:
		add(p, i * 1.3)
		i += 1


## A geyser at p; `late` shifts its clock so they don't all go up together.
func add(p: Vector3, late := 0.0) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var rim := Node3D.new()
	n.add_child(rim)
	for k in 8:   # a ring of stones round a dark hole
		var a := k * TAU / 8
		P.part(rim, P.sph(0.3), Vector3(cos(a) * 0.85, 0.08, sin(a) * 0.85), Color("9aa0ac"), Vector3(1, 0.6, 1))
	P.part(rim, P.cyl(0.7, 0.7, 0.04, 14), Vector3(0, 0.02, 0), Color("2a5a8a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(rim)
	var bubbles := Node3D.new()
	n.add_child(bubbles)
	for k in 5:
		var a := k * TAU / 5 + 0.3
		P.part(bubbles, P.sph(0.14), Vector3(cos(a) * 0.35, 0.16, sin(a) * 0.35), Color("bfeaff"), Vector3.ONE, Vector3.ZERO, false)
	bubbles.visible = false
	var water := Node3D.new()
	n.add_child(water)
	P.part(water, P.cyl(R * 0.62, R * 0.8, TALL, 12), Vector3(0, TALL * 0.5, 0), Color("6fc8ff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(water, P.cyl(R * 0.3, R * 0.45, TALL * 1.04, 10), Vector3(0, TALL * 0.52, 0), Color("dff6ff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(water, P.sph(R * 0.9), Vector3(0, TALL, 0), Color("dff6ff"), Vector3(1, 0.6, 1), Vector3.ZERO, false)
	water.visible = false
	var d := {"pos": p, "node": n, "water": water, "bubbles": bubbles, "t": fposmod(REST - late, REST + 0.01), "state": "rest", "threw": [], "whee": false}
	list.append(d)
	return d


## Make it go up now (the tests use this; in the game it goes by its clock).
func erupt(c: Dictionary) -> void:
	c.state = "up"
	c.t = UP
	c.threw = []
	c.whee = false
	erupts += 1
	(c.bubbles as Node3D).visible = false
	(c.water as Node3D).visible = true
	(c.water as Node3D).scale = Vector3(1, 0.05, 1)
	var at: Vector3 = c.pos
	if at.distance_to(game.leader().position) < 30.0:
		game.sfx("slam", -8)
	game.fx.burst(at + Vector3(0, 0.4, 0), Color("bfeaff"), 16, 7, 6)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.pos
		c.t -= dt
		match c.state:
			"rest":
				if c.t <= 0:
					c.state = "warn"
					c.t = WARN
					(c.bubbles as Node3D).visible = true
			"warn":
				var b: Node3D = c.bubbles
				b.rotation.y += dt * 6.0
				b.position.y = 0.05 + 0.08 * absf(sin(c.t * 14.0))
				if c.t <= 0:
					erupt(c)
			"up":
				var w: Node3D = c.water
				var k: float = clampf((UP - c.t) / 0.25, 0.05, 1.0) * clampf(c.t / 0.3, 0.05, 1.0)
				w.scale = Vector3(1.0 + 0.06 * sin(c.t * 30.0), k, 1.0 + 0.06 * cos(c.t * 30.0))
				if c.t <= 0:
					w.visible = false
					c.state = "rest"
					c.t = REST * Workshop.geyser_rest(game)
					continue
				if absf(l.position.x - at.x) > 45.0 or absf(l.position.z - at.z) > 45.0:
					continue
				# you: WHEE!
				if not c.whee and l.position.y - at.y > -0.5 and l.position.y - at.y < 2.0 \
						and Vector2(l.position.x - at.x, l.position.z - at.z).length() < R:
					c.whee = true
					rides += 1
					l.vel.y = BOUNCE + Workshop.geyser_up(game)
					l.on_floor = false
					game.sfx("jump", -2)
					game.fx.text(l.position + Vector3(0, 2.0, 0), "WHEE!", Color("9fe8ff"), 60, 0.8)
				# bad guys
				for f in game.foes:
					if not is_instance_valid(f) or f.dying >= 0 or not f.alive or c.threw.has(f):
						continue
					if absf(f.position.y - at.y) > 2.0:
						continue
					var d := Vector2(f.position.x - at.x, f.position.z - at.z).length()
					if f.kind == "blazekrag":
						if d < BOSS_R + f.hw * 0.5:
							c.threw.append(f)
							var s0: int = f.soaks
							f.geyser_hit(game)
							if f.soaks > s0:
								boss_hits += 1
					elif not f.is_boss and d < R:
						c.threw.append(f)
						f.safe_t = 0
						f.hurt(DMG, game)
						if is_instance_valid(f) and f.dying < 0:
							f.vel.y = 9.0
						tossed += 1
						var pay: int = Workshop.geyser_coins(game)
						if pay > 0:   # SPLASH PURSE
							game.coins += pay
							game.fx.text(at + Vector3(0, 3.0, 0), "+%d" % pay, Color("ffd23a"), 54, 1.0)
