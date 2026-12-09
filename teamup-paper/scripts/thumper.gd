class_name Thumpers
extends Node3D
## THUMPERS (the castle, lava, spooky and factory worlds): a grumpy stone block that floats
## in the air and never moves from its spot. Walk under it and it shakes for a moment, then
## THUMPS down. Being under it hurts, but so it does for bad guys: lure them under it and
## they get SQUASHED (coins!). Then it slowly goes back up.

const WORLDS := ["fort", "lava", "spooky", "factory"]
const COUNT := 4
const UP := 4.6                # how high it floats (its bottom, above the ground)
const SIZE := 1.8
const SEE := 1.6               # walk this close under it and it starts to shake
const SHAKE := 0.45
const FALL := 24.0
const DOWN := 1.1
const RISE := 2.6
const HIT := 1.2               # under it when it lands: ouch
const SQUASH := 1.7            # bad guys this close when it lands are squashed
const DMG := 6
const SQUASH_COINS := 3
const GAP := 14.0              # between two thumpers
const START_GAP := 12.0

var game
var level: Level
var list: Array = []           # {pos, node, y, state, t}
var thumps := 0                # (for the tests)
var squashed := 0
var ouch := 0


## Where they go: flat free 3 x 3 spots with open air above, spread out over the map.
static func spots(lv: Level) -> Array:
	var out: Array = []
	if not WORLDS.has(lv.world):
		return out
	var s: Vector3 = lv.start_pos
	var cands: Array = []
	for x in range(8, lv.sx - 8, 2):
		for z in range(8, lv.sz - 8, 2):
			var d := Vector2(x + 0.5 - s.x, z + 0.5 - s.z).length()
			if d >= START_GAP:
				cands.append([d, x, z])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	for c: Array in cands:
		var x: int = c[1]
		var z: int = c[2]
		var g := lv.ground_below(x + 0.5, z + 0.5, float(lv.sy - 1))
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or not BlueSwitch._clear(lv, p, 1.0):
			continue
		var ok := true
		for o: Vector3 in out:
			if o.distance_to(p) < GAP:
				ok = false
		if not ok:
			continue
		var gy := floori(g + 0.1)
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if not Bunny._free(lv, Vector3(x + dx + 0.5, g, z + dz + 0.5)):
					ok = false
				for y in range(gy, gy + 8):
					if lv.get_cell(x + dx, y, z + dz) != Level.AIR:
						ok = false
		if ok:
			out.append(p)
			if out.size() >= COUNT:
				break
	return out


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	var bs = g.blue_switch
	for p: Vector3 in spots(lv):
		if bs and is_instance_valid(bs) and bs.found and bs.pos.distance_to(p) < BlueSwitch.RING + 2.5:
			continue
		add(p)


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	var h := SIZE * 0.5
	P.part(n, P.box(Vector3(SIZE, SIZE, SIZE)), Vector3(0, h, 0), Color("8d96a6"))
	P.part(n, P.box(Vector3(SIZE + 0.12, 0.22, SIZE + 0.12)), Vector3(0, 0.11, 0), Color("5a6478"))
	P.part(n, P.box(Vector3(SIZE + 0.12, 0.22, SIZE + 0.12)), Vector3(0, SIZE - 0.11, 0), Color("5a6478"))
	for k in 4:   # a grumpy face on every side: eyes, slanted brows, a row of teeth
		var f := Node3D.new()
		n.add_child(f)
		f.position = Vector3(0, h, 0)
		f.rotation.y = k * PI / 2
		var z := h + 0.01
		for s in [-1.0, 1.0]:
			P.part(f, P.box(Vector3(0.34, 0.3, 0.03)), Vector3(s * 0.36, 0.2, z), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			P.part(f, P.box(Vector3(0.14, 0.16, 0.04)), Vector3(s * 0.3, 0.16, z + 0.01), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.part(f, P.box(Vector3(0.5, 0.11, 0.05)), Vector3(s * 0.36, 0.42, z + 0.01), Color("23233a"), Vector3.ONE, Vector3(0, 0, -s * 0.4), false)
		P.part(f, P.box(Vector3(0.9, 0.24, 0.03)), Vector3(0, -0.36, z), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		for j in 4:
			P.part(f, P.box(Vector3(0.16, 0.16, 0.04)), Vector3(-0.3 + j * 0.2, -0.36, z + 0.01), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(n)
	n.position = p + Vector3(0, UP, 0)
	var t := {"pos": p, "node": n, "y": UP, "state": "wait", "t": randf() * 6.0}
	list.append(t)
	return t


func _land(t: Dictionary) -> void:
	thumps += 1
	var at: Vector3 = t.pos
	var l = game.leader()
	game.fx.burst(at + Vector3(0, 0.2, 0), Color("c9ccd6"), 16, 6, 8)
	game.fx.shake = maxf(game.fx.shake, 0.35)
	if at.distance_to(l.position) < 30.0:
		game.sfx("slam")
	if Vector2(l.position.x - at.x, l.position.z - at.z).length() < HIT and l.position.y < at.y + 1.2 and l.position.y > at.y - 2.0:
		if Workshop.hard_hat(game):
			game.fx.text(l.position + Vector3(0, 2.2, 0), "HARD HAT!", Color("ffd23a"), 52, 0.8)
		else:
			var h0: int = game.hearts
			game.hurt_hero(at + Vector3(0.01, 0, 0.01))
			if game.hearts < h0:
				ouch += 1
	var got := 0
	for f in game.foes.duplicate():
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive or f.is_boss:
			continue
		if Vector2(f.position.x - at.x, f.position.z - at.z).length() < SQUASH and absf(f.position.y - at.y) < 2.0:
			f.hurt(DMG, game)
			got += 1
	if got > 0:
		squashed += got
		var pay: int = (SQUASH_COINS + Workshop.squash_coins(game)) * got
		game.coins += pay
		game.fx.text(at + Vector3(0, SIZE + 1.2, 0), "SQUASH! +%d" % pay, Color("ffe14a"), 60, 1.1)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for t: Dictionary in list:
		var at: Vector3 = t.pos
		var n: Node3D = t.node
		var d := Vector2(l.position.x - at.x, l.position.z - at.z).length()
		if d > 40.0 and t.state == "wait":
			continue
		t.t += dt
		match t.state:
			"wait":
				n.position = at + Vector3(0, UP + sin(t.t * 1.6) * 0.12, 0)
				if d < SEE and l.position.y > at.y - 1.0 and l.position.y < at.y + UP - 0.5:
					t.state = "shake"
					t.t = 0.0
			"shake":
				n.position = at + Vector3(sin(t.t * 70.0) * 0.07, UP, cos(t.t * 55.0) * 0.07)
				if t.t >= SHAKE:
					t.state = "fall"
					t.y = UP
			"fall":
				t.y = maxf(0.0, t.y - FALL * dt)
				n.position = at + Vector3(0, t.y, 0)
				if t.y <= 0.0:
					t.state = "down"
					t.t = 0.0
					_land(t)
			"down":
				if t.t >= DOWN:
					t.state = "rise"
			"rise":
				t.y = minf(UP, t.y + RISE * dt)
				n.position = at + Vector3(0, t.y, 0)
				if t.y >= UP:
					t.state = "wait"
					t.t = 0.0
		# it's solid: you can't walk into it while it's low
		if t.state in ["down", "rise"] and d < SIZE * 0.5 + 0.3 and l.position.y < at.y + t.y + SIZE - 0.2 and l.position.y + 1.3 > at.y + t.y:
			var out := Vector2(l.position.x - at.x, l.position.z - at.z)
			if out.length() < 0.05:
				out = Vector2(1, 0)
			out = out.normalized() * (SIZE * 0.5 + 0.3)
			l.position.x = at.x + out.x
			l.position.z = at.z + out.y
