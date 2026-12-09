class_name Honey
extends Node3D
## Sticky HONEY PUDDLES (HONEY HIVE HILLS): a golden puddle that never moves. A bad guy that
## walks into it is STUCK for STICK s: it wriggles on the spot and can't hurt you, so stomp
## it. You never stick. BUZZ KRAG's hive has 4 of them: getting stuck in honey is the only
## thing that slows him down (foes.gd `honey_hit`); that puddle is used up and oozes back
## after BACK s.

const R := 1.5                 # the puddle's size
const STICK := 4.0
const BACK := 8.0
const BOSS_R := 1.2            # BUZZ KRAG has to step right in

var game
var level: Level
var puddles: Array = []        # {pos, node, wait}
var caught := 0                # (for the tests)
var boss_caught := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.honey_spots:
		add(p)


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	P.part(n, P.cyl(R, R + 0.1, 0.07, 18), Vector3(0, 0.035, 0), Color("ffb81e"))
	P.part(n, P.cyl(R * 0.7, R * 0.74, 0.03, 16), Vector3(-0.1, 0.085, 0.08), Color("ffd45a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 5:   # blobs round the edge and two shiny spots
		var a := k * TAU / 5 + 0.4
		P.part(n, P.sph(0.3), Vector3(cos(a) * (R + 0.05), 0.02, sin(a) * (R + 0.05)), Color("ffb81e"), Vector3(1, 0.22, 1))
	P.part(n, P.sph(0.16), Vector3(0.5, 0.1, -0.4), Color("fff3c0"), Vector3(1, 0.2, 0.6), Vector3.ZERO, false)
	P.part(n, P.sph(0.1), Vector3(-0.6, 0.1, 0.3), Color("fff3c0"), Vector3(1, 0.2, 0.6), Vector3.ZERO, false)
	P.bake(n)
	var d := {"pos": p, "node": n, "wait": 0.0}
	puddles.append(d)
	return d


func step(dt: float) -> void:
	if puddles.is_empty():
		return
	var l = game.leader()
	for p: Dictionary in puddles:
		var at: Vector3 = p.pos
		if p.wait > 0:   # used up: it oozes back
			p.wait -= dt
			var k := clampf(1.0 - p.wait / 1.2, 0.0, 1.0)
			(p.node as Node3D).visible = p.wait < 1.2
			(p.node as Node3D).scale = Vector3(k, 1, k)
			continue
		if absf(l.position.x - at.x) > 45.0 or absf(l.position.z - at.z) > 45.0:
			continue
		for f in game.foes:
			if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
				continue
			if absf(f.position.y - at.y) > 1.2:   # (flying ones go over it)
				continue
			var d := Vector2(f.position.x - at.x, f.position.z - at.z).length()
			if f.kind == "buzzkrag":
				if d < BOSS_R + f.hw * 0.5 and f.solid_t <= 0 and f.state != "sleep":
					var s0: int = f.stucks
					f.honey_hit(game)
					if f.stucks > s0:
						boss_caught += 1
						p.wait = BACK * Workshop.back_mult(game)
						(p.node as Node3D).visible = false
						game.sfx("slam", -4)
						break
			elif not f.is_boss and d < R and f.stuck_t <= 0 and f.unstick_t <= 0:
				f.stuck_t = STICK + Workshop.honey_more(game)
				caught += 1
				game.fx.burst(f.position + Vector3(0, 0.3, 0), Color("ffc21e"), 8, 3, 6)
				game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "STUCK!", Color("ffe14a"), 48, 0.8)
