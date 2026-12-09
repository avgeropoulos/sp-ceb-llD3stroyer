class_name TntBarrels
extends Node3D
## TNT barrels with PLUNGERS (WILD WEST CANYON): a red barrel stands still, and a few blocks
## away is its plunger, a wooden box with a T handle, joined by a wire. Touch the plunger:
## CLICK, the handle goes down, the fuse fizzes for a moment and the barrel goes KABOOM. The
## boom hits every bad guy near the barrel, never you. A new barrel comes back a few seconds
## later, and the handle pops up again once you've stepped away. BANDIT KRAG's hideout has 4
## of them: a TNT boom is the only thing that hurts him (foes.gd `tnt_hit`).

const PRESS := 0.95            # this close to the plunger presses it
const FUSE := 0.45
const BLAST := 4.0
const DMG := 5
const BACK := 6.0              # a new barrel after this long
const REARM := 2.2             # ... and the handle only pops up once you're this far from it
const BOSS_GAP := 4.5          # in the hideout: from each barrel to its plunger

var game
var level: Level
var sets: Array = []           # {barrel, plunger, node, handle, t, wait, armed}
var presses := 0               # (for the tests)
var booms := 0
var last_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for sp: Array in lv.tnt_spots:
		add(sp[0], sp[1])


func add(barrel: Vector3, plunger: Vector3) -> Dictionary:
	var P := Toys
	# the barrel: red, with dark hoops, a white label and a fuse
	var n := Node3D.new()
	add_child(n)
	n.position = barrel
	P.part(n, P.cyl(0.46, 0.46, 1.0, 12), Vector3(0, 0.5, 0), Color("d8372e"))
	P.part(n, P.cyl(0.48, 0.48, 0.08, 12), Vector3(0, 0.14, 0), Color("3a2a22"))
	P.part(n, P.cyl(0.48, 0.48, 0.08, 12), Vector3(0, 0.86, 0), Color("3a2a22"))
	P.part(n, P.cyl(0.475, 0.475, 0.3, 12), Vector3(0, 0.5, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
	for k in 4:   # "TNT" all round, as three dark marks
		var a := k * TAU / 4
		for j in [-1, 0, 1]:
			var aa: float = a + j * 0.22
			P.part(n, P.box(Vector3(0.07, 0.2, 0.02)), Vector3(sin(aa) * 0.48, 0.5, cos(aa) * 0.48), Color("23233a"), Vector3.ONE, Vector3(0, aa, 0), false)
	P.part(n, P.cyl(0.03, 0.03, 0.3, 5), Vector3(0, 1.14, 0), Color("f4e3b0"))
	P.part(n, P.sph(0.08), Vector3(0, 1.32, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
	P.bake(n)
	# the plunger: a wooden box, a T handle that goes down, and a wire along the ground
	var box := Node3D.new()
	add_child(box)
	box.position = plunger
	P.part(box, P.box(Vector3(0.7, 0.5, 0.5)), Vector3(0, 0.25, 0), Color("a86a3a"))
	P.part(box, P.box(Vector3(0.74, 0.08, 0.54)), Vector3(0, 0.5, 0), Color("6e4526"))
	P.part(box, P.box(Vector3(0.3, 0.16, 0.02)), Vector3(0, 0.26, 0.255), Color("d8372e"), Vector3.ONE, Vector3.ZERO, false)
	var wire := barrel - plunger
	var mid := wire * 0.5
	P.part(box, P.box(Vector3(0.06, 0.04, wire.length())), Vector3(mid.x, 0.02, mid.z), Color("23233a"), Vector3.ONE, Vector3(0, atan2(wire.x, wire.z), 0), false)
	P.bake(box)
	var handle := Node3D.new()
	add_child(handle)
	handle.position = plunger + Vector3(0, 0.5, 0)
	P.part(handle, P.cyl(0.04, 0.04, 0.5, 6), Vector3(0, 0.25, 0), Color("c9ccd6"))
	P.part(handle, P.box(Vector3(0.5, 0.09, 0.09)), Vector3(0, 0.52, 0), Color("d8372e"))
	P.bake(handle)
	var b := {"barrel": barrel, "plunger": plunger, "node": n, "handle": handle, "t": -1.0, "wait": 0.0, "armed": true}
	sets.append(b)
	return b


## Push this plunger down. False if its barrel is gone or already fizzing.
func press(b: Dictionary) -> bool:
	if b.t >= 0 or b.wait > 0 or not b.armed:
		return false
	b.t = 0.0
	b.armed = false
	presses += 1
	(b.handle as Node3D).position.y = b.plunger.y + 0.22
	game.sfx("bonk", -2)
	game.fx.text(b.plunger + Vector3(0, 1.8, 0), "CLICK!", Color("ffd9a0"), 52, 0.6)
	return true


func _boom(b: Dictionary) -> void:
	b.t = -1.0
	b.wait = BACK * Workshop.back_mult(game)
	b.node.visible = false
	booms += 1
	var at: Vector3 = b.barrel
	var hits := 0
	var blast: float = BLAST + Workshop.tnt_blast(game)
	for f in game.foes.duplicate():
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if Vector2(f.position.x - at.x, f.position.z - at.z).length() < blast + f.hw and absf(f.position.y - at.y) < 4.0:
			hits += 1
			if f.kind == "banditkrag":
				f.tnt_hit(game)
			else:
				f.hurt(1 if f.is_boss else DMG, game)
	last_hits = hits
	game.fx.ring(at, blast)
	Workshop.pay_boom(game, at, hits)
	game.fx.burst(at + Vector3(0, 0.7, 0), Color("ff8a2e"), 30, 9, 11)
	game.fx.burst(at + Vector3(0, 0.7, 0), Color("ffe14a"), 14, 6, 8)
	game.fx.shake = maxf(game.fx.shake, 0.5)
	game.sfx("break")
	if hits > 1:
		game.fx.text(at + Vector3(0, 2.6, 0), "%d IN ONE KABOOM!" % hits, Color("ffe14a"), 56, 1.2)
	else:
		game.fx.text(at + Vector3(0, 2.6, 0), "KABOOM!", Color("ffb02e"), 60, 0.9)


func step(dt: float) -> void:
	if sets.is_empty():
		return
	var l = game.leader()
	for b: Dictionary in sets:
		if b.t >= 0:   # fizzing
			b.t += dt
			(b.node as Node3D).scale = Vector3.ONE * (1.0 + 0.12 * absf(sin(b.t * 30.0)))
			if b.t >= FUSE:
				(b.node as Node3D).scale = Vector3.ONE
				_boom(b)
			continue
		var d := Vector2(l.position.x - b.plunger.x, l.position.z - b.plunger.z).length()
		if b.wait > 0:
			b.wait -= dt
			if b.wait <= 0:   # a new barrel
				b.wait = 0.0
				b.node.visible = true
				game.fx.burst(b.barrel + Vector3(0, 0.5, 0), Color("ffb02e"), 8, 3, 4)
			continue
		if not b.armed:
			if d > REARM:   # the handle pops back up
				b.armed = true
				(b.handle as Node3D).position.y = b.plunger.y + 0.5
			continue
		if d < PRESS and absf(l.position.y - b.plunger.y) < 1.5:
			press(b)
