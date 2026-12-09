class_name StopClocks
extends Node3D
## STOP CLOCKS (TICK TOCK TOWN): a big stopwatch on a post. Touch it: TIME STOP! Every bad
## guy near you is FROZEN for FREEZE s: stock-still, and it can't hurt you, so stomp away.
## The clock then winds itself up for REST s (its face goes grey) before it works again.
## CLOCK KRAG's tower has 4 of them: stopping time is the only way to catch him
## (foes.gd `clock_hit`).

const TOUCH := 1.0             # how close you have to be
const FREEZE := 5.0
const REST := 12.0
const REACH := 40.0            # bad guys this near freeze

var game
var level: Level
var list: Array = []           # {pos, node, face, hand, wait}
var stops := 0                 # (for the tests)
var frozen := 0
var left := 0.0                # how long time is still stopped
var tick_t := 0.0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.clock_spots:
		add(p)


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var base := Node3D.new()
	n.add_child(base)
	P.part(base, P.cyl(0.09, 0.12, 1.0, 8), Vector3(0, 0.5, 0), Color("6e4526"))
	P.part(base, P.cyl(0.62, 0.62, 0.2, 20), Vector3(0, 1.6, 0), Color("ffc21e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(base, P.cyl(0.1, 0.1, 0.2, 8), Vector3(0, 2.3, 0), Color("ffc21e"))
	P.part(base, P.cyl(0.17, 0.17, 0.12, 10), Vector3(0, 2.44, 0), Color("ff4a3d"))
	P.bake(base)
	var face := Node3D.new()
	n.add_child(face)
	face.position = Vector3(0, 1.6, 0)
	var fm: MeshInstance3D = P.part(face, P.cyl(0.5, 0.5, 0.24, 20), Vector3.ZERO, Color("ffffff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	fm.material_override = fm.material_override.duplicate()   # (its own: it goes grey while it rests)
	var hand := Node3D.new()
	face.add_child(hand)
	for s in [-1, 1]:
		P.part(hand, P.box(Vector3(0.07, 0.4, 0.02)), Vector3(0, 0.18, s * 0.13), Color("2b2b3a"), Vector3.ONE, Vector3.ZERO, false)
	var d := {"pos": p, "node": n, "face": fm, "hand": hand, "wait": 0.0}
	list.append(d)
	return d


## TIME STOP: every bad guy near you freezes (CLOCK KRAG too).
func stop(c: Dictionary) -> void:
	stops += 1
	c.wait = REST * Workshop.clock_rest(game)
	c["rest"] = c.wait
	left = FREEZE + Workshop.clock_more(game)
	var pay := 0
	var l = game.leader()
	game.sfx("item", -2)
	game.fx.burst(c.pos + Vector3(0, 1.6, 0), Color("9fe8ff"), 30, 7, 6)
	game.fx.text(c.pos + Vector3(0, 3.0, 0), "TIME STOP!", Color("9fe8ff"), 90, 1.4)
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if f.kind == "clockkrag":
			f.clock_hit(game)
		elif not f.is_boss and f.position.distance_to(l.position) < REACH:
			f.stuck_t = left
			f.time_stop = true
			f.vel = Vector3.ZERO
			frozen += 1
			pay += Workshop.freeze_coins(game)
	if pay > 0:   # TICK TOCK PURSE
		game.coins += pay
		game.fx.text(l.position + Vector3(0, 2.4, 0), "+%d" % pay, Color("ffd23a"), 54, 1.0)


func step(dt: float) -> void:
	if list.is_empty():
		return
	if left > 0:   # tick... tick... tick...
		left -= dt
		tick_t -= dt
		if tick_t <= 0:
			tick_t = 0.5
			game.sfx("mine", -12)
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.pos
		if absf(l.position.x - at.x) > 45.0 or absf(l.position.z - at.z) > 45.0:
			continue
		if c.wait > 0:   # winding itself up again
			c.wait -= dt
			(c.hand as Node3D).rotation.z = -TAU * (1.0 - c.wait / float(c.get("rest", REST)))
			_tint(c, Color("8d93a3") if c.wait > 0 else Color("ffffff"))
			if c.wait <= 0:
				(c.hand as Node3D).rotation.z = 0
				game.sfx("coin", -6)
			continue
		if absf(l.position.y - at.y) < 2.5 and Vector2(l.position.x - at.x, l.position.z - at.z).length() < TOUCH:
			stop(c)
			_tint(c, Color("8d93a3"))


func _tint(c: Dictionary, col: Color) -> void:
	var m: MeshInstance3D = c.face
	if m == null or not is_instance_valid(m):
		return
	var mat = m.material_override if m.material_override else m.get_surface_override_material(0)
	if mat is StandardMaterial3D and mat.albedo_color != col:
		mat.albedo_color = col
