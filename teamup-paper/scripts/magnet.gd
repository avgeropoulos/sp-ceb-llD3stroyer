class_name Magnets
extends Node3D
## GIANT MAGNETS with BUTTONS (ROBOT FACTORY): a big red and blue horseshoe magnet stands on
## a post, and a few blocks away is its yellow floor button. Step on the button: BZZZT, the
## magnet switches on for ON s and drags every bad guy within PULL blocks to it. One that
## gets all the way there is zapped. It never pulls you. Then the magnet rests for REST s
## and the button pops up again once you've stepped off. ROBO KRAG's workshop has 4 of
## them: getting stuck on a magnet is the only thing that hurts him (foes.gd `magnet_hit`).

const PRESS := 0.95            # this close to the button presses it
const ON := 3.0
const PULL := 8.0
const DRAG := 6.5              # blocks a second
const STICK := 1.3             # this close to the magnet: zapped
const DMG := 5
const REST := 5.0
const REARM := 2.2
const BOSS_GAP := 5.0          # in the workshop: from each magnet to its button

var game
var level: Level
var sets: Array = []           # {magnet, button, node, cap, glow, t, wait, armed, got}
var presses := 0               # (for the tests)
var zaps := 0
var last_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for sp: Array in lv.magnet_spots:
		add(sp[0], sp[1])


func add(magnet: Vector3, button: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = magnet
	var face := button - magnet
	n.rotation.y = atan2(face.x, face.z)
	# a steel post, then the horseshoe: a red arch with two silver tips, open towards the button
	P.part(n, P.cyl(0.5, 0.6, 0.3, 10), Vector3(0, 0.15, 0), Color("5a6478"))
	P.part(n, P.cyl(0.16, 0.16, 1.5, 8), Vector3(0, 1.0, 0), Color("9aa3b3"))
	P.part(n, P.box(Vector3(1.5, 0.42, 0.42)), Vector3(0, 1.9, -0.3), Color("e8413b"))
	for s in [-1, 1]:
		P.part(n, P.box(Vector3(0.42, 0.42, 0.7)), Vector3(s * 0.54, 1.9, 0.2), Color("e8413b") if s < 0 else Color("3f7fe0"))
		P.part(n, P.box(Vector3(0.44, 0.44, 0.26)), Vector3(s * 0.54, 1.9, 0.66), Color("e9edf5"))
	P.bake(n)
	var glow := Node3D.new()   # the buzz between the tips, only while it's on
	n.add_child(glow)
	P.part(glow, P.sph(0.3), Vector3(0, 1.9, 0.75), Color("7fd4ff"), Vector3(1.6, 0.7, 0.7), Vector3.ZERO, false, 2.5)
	glow.visible = false
	var base := Node3D.new()
	add_child(base)
	base.position = button
	P.part(base, P.cyl(0.62, 0.68, 0.1, 12), Vector3(0, 0.05, 0), Color("3a2a22"))
	var wire := magnet - button
	var mid := wire * 0.5
	P.part(base, P.box(Vector3(0.06, 0.04, wire.length())), Vector3(mid.x, 0.02, mid.z), Color("23233a"), Vector3.ONE, Vector3(0, atan2(wire.x, wire.z), 0), false)
	P.bake(base)
	var cap := Node3D.new()
	add_child(cap)
	cap.position = button + Vector3(0, 0.1, 0)
	P.part(cap, P.cyl(0.46, 0.5, 0.22, 12), Vector3(0, 0.11, 0), Color("ffd23e"))
	P.bake(cap)
	var b := {"magnet": magnet, "button": button, "node": n, "cap": cap, "glow": glow, "t": -1.0, "wait": 0.0, "armed": true, "got": {}}
	sets.append(b)
	return b


## Switch this magnet on. False if it's already on, resting, or the button is still down.
func press(b: Dictionary) -> bool:
	if b.t >= 0 or b.wait > 0 or not b.armed:
		return false
	b.t = 0.0
	b.armed = false
	b.got = {}
	presses += 1
	last_hits = 0
	(b.cap as Node3D).position.y = b.button.y - 0.06
	(b.glow as Node3D).visible = true
	game.sfx("bonk", -2)
	game.fx.text(b.magnet + Vector3(0, 3.2, 0), "BZZZT!", Color("7fd4ff"), 60, 0.9)
	game.fx.ring(b.magnet, PULL + Workshop.magnet_pull(game))
	return true


func _pull(b: Dictionary, dt: float) -> void:
	var at: Vector3 = b.magnet
	var reach: float = PULL + Workshop.magnet_pull(game)
	for f in game.foes.duplicate():
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive or b.got.has(f.get_instance_id()):
			continue
		if f.is_boss and f.kind != "robokrag":
			continue
		var to := Vector2(at.x - f.position.x, at.z - f.position.z)
		var d := to.length()
		if d > reach + f.hw or absf(f.position.y - at.y) > 4.0:
			continue
		if f.kind == "robokrag" and (f.state == "sleep" or f.solid_t > 0):
			continue
		if d <= STICK + f.hw:
			b.got[f.get_instance_id()] = true
			last_hits += 1
			zaps += 1
			game.fx.burst(f.position + Vector3(0, 0.7, 0), Color("7fd4ff"), 14, 5, 6)
			if f.kind == "robokrag":
				f.magnet_hit(game)
			else:
				f.hurt(DMG, game)
			continue
		var step := minf(DRAG * dt, d - STICK - f.hw + 0.05)
		var mv := to / d * step
		f.position.x += mv.x
		f.position.z += mv.y
		f.vel.x = 0
		f.vel.z = 0


func step(dt: float) -> void:
	if sets.is_empty():
		return
	var l = game.leader()
	for b: Dictionary in sets:
		if b.t >= 0:   # switched on
			b.t += dt
			(b.glow as Node3D).scale = Vector3.ONE * (1.0 + 0.3 * absf(sin(b.t * 24.0)))
			_pull(b, dt)
			if b.t >= ON:
				b.t = -1.0
				b.wait = REST * Workshop.back_mult(game)
				(b.glow as Node3D).visible = false
				if last_hits > 1:
					game.fx.text(b.magnet + Vector3(0, 3.2, 0), "%d ZAPPED!" % last_hits, Color("ffe14a"), 56, 1.2)
			continue
		if b.wait > 0:
			b.wait -= dt
			if b.wait <= 0:
				b.wait = 0.0
				game.fx.burst(b.magnet + Vector3(0, 1.9, 0), Color("7fd4ff"), 6, 2, 3)
			continue
		var d := Vector2(l.position.x - b.button.x, l.position.z - b.button.z).length()
		if not b.armed:
			if d > REARM:   # the button pops back up
				b.armed = true
				(b.cap as Node3D).position.y = b.button.y + 0.1
			continue
		if d < PRESS and absf(l.position.y - b.button.y) < 1.5:
			press(b)
