class_name Dominoes
extends Node3D
## DOMINOES (GAME NIGHT): a row of giant dominoes standing on end. They never move by themselves.
##   * you:      touch one and it topples away from you, knocks the next one over, and so on
##               down the row: CLACK CLACK CLACK! They never hurt you. After REST s on the
##               floor they all stand up again.
##   * bad guys: every one a domino lands on takes DMG and pays PAY coin.
##   * DOMINO KRAG (his table has 4 rows, all pointing at the middle): topple a row onto him
##     (foes.gd `domino_hit`): the only time he can be hurt.

const N := 5                   # dominoes in a row
const GAP := 1.5               # blocks between two dominoes
const H := 2.4                 # how tall one is ...
const W := 1.3                 # ... how wide ...
const T := 0.34                # ... and how thick
const TOUCH := 0.3
const FALL := 0.32             # seconds one takes to fall
const NEXT := 0.16             # ... and how long after it starts until the next one starts
const LEAN := 1.2              # the angle (radians) of one that leans on the next
const REST := 4.0
const UP := 0.6                # seconds they take to stand up again
const DMG := 5
const PAY := 1

var game
var level: Level
var rows: Array = []           # {pos, dir, n, nodes, state ("up" / "fall" / "down" / "rise"), t, order, sign, landed, hit}
var topples := 0               # (for the tests)
var clacks := 0
var foe_hits := 0
var boss_hits := 0
var paid := 0
var stood_up := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for r: Array in lv.domino_rows:
		add_row(r[0], r[1], N)


## Where domino k of this row stands.
func at(row: Dictionary, k: int) -> Vector3:
	return (row.pos as Vector3) + (row.dir as Vector3) * (GAP * k)


func add_row(p: Vector3, dir: Vector3, n: int) -> Dictionary:
	var P := Toys
	dir.y = 0
	dir = dir.normalized()
	var row := {"pos": p, "dir": dir, "n": n, "nodes": [], "state": "up", "t": 0.0, "order": [], "sign": 1.0, "landed": 0, "hit": []}
	var yaw := atan2(dir.x, dir.z)
	for k in n:
		var node := Node3D.new()
		add_child(node)
		node.position = at(row, k)
		node.rotation.y = yaw
		var body := Node3D.new()
		node.add_child(body)
		P.part(body, P.box(Vector3(W, H, T)), Vector3(0, H * 0.5, 0), Color("fdfdf4"))
		P.part(body, P.box(Vector3(W * 0.86, 0.07, T + 0.02)), Vector3(0, H * 0.5, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		var top_n := 1 + (k * 2 + rows.size()) % 6
		var bot_n := 1 + (k + rows.size() * 3) % 6
		for half in 2:
			var cnt: int = top_n if half == 0 else bot_n
			var cy := H * (0.75 if half == 0 else 0.25)
			for q in cnt:
				var px: float = [0.0, -0.3, 0.3, -0.3, 0.3, 0.0][q] if cnt % 2 == 1 else [-0.3, 0.3, -0.3, 0.3, -0.3, 0.3][q]
				var py: float = [0.0, 0.32, -0.32, -0.32, 0.32, 0.0][q] if cnt % 2 == 1 else [0.32, -0.32, -0.32, 0.32, 0.0, 0.0][q]
				for side in [-1.0, 1.0]:
					P.part(body, P.cyl(0.11, 0.11, 0.03, 8), Vector3(px, cy + py, side * (T * 0.5 + 0.005)), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		P.bake(body)
		row.nodes.append(node)
	rows.append(row)
	return row


## Knock domino k of this row over, towards +dir (sign 1) or -dir (sign -1). The tests call it too.
func push(row: Dictionary, k: int, sgn: float) -> bool:
	if row.state != "up":
		return false
	var order := []
	var j := k
	while j >= 0 and j < int(row.n):
		order.append(j)
		j += 1 if sgn > 0 else -1
	row.order = order
	row.sign = sgn
	row.state = "fall"
	row.t = 0.0
	row.landed = 0
	row.hit = []
	topples += 1
	game.sfx("swap", -4)
	return true


## How far (0 .. 1) the j-th domino to fall has fallen.
func _fallen(row: Dictionary, j: int) -> float:
	return clampf((float(row.t) - j * NEXT) / FALL, 0.0, 1.0)


func _pose(row: Dictionary) -> void:
	var dir: Vector3 = row.dir
	var yaw := atan2(dir.x, dir.z)
	var order: Array = row.order
	for j in order.size():
		var k: int = order[j]
		var top: float = PI / 2 if j == order.size() - 1 else LEAN
		var a := _fallen(row, j)
		if row.state == "rise":
			a = 1.0 - clampf(float(row.t) / UP, 0.0, 1.0)
		elif row.state == "down":
			a = 1.0
		a = a * a * top if row.state == "fall" else a * top   # it speeds up as it falls
		var node: Node3D = row.nodes[k]
		node.rotation = Vector3(a * float(row.sign), yaw, 0)


## The j-th domino of the fall has just landed: CLACK! Who is under it?
func _land(row: Dictionary, j: int) -> void:
	var order: Array = row.order
	var k: int = order[j]
	var dir: Vector3 = (row.dir as Vector3) * float(row.sign)
	var a0 := at(row, k)
	var reach: float = H if j == order.size() - 1 else GAP
	clacks += 1
	var l = game.leader()
	if a0.distance_to(l.position) < 34.0:
		game.sfx("bonk", -6 if j < order.size() - 1 else -2)
	game.fx.burst(a0 + dir * reach + Vector3(0, 0.3, 0), Color("fdfdf4"), 6, 3, 2)
	if j == order.size() - 1:
		game.fx.shake = maxf(game.fx.shake, 0.3) if a0.distance_to(l.position) < 16.0 else game.fx.shake
	var side := Vector3(-dir.z, 0, dir.x)
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - a0.y) > 2.0 + (f.height if f.is_boss else 0.0):
			continue
		var rel: Vector3 = f.position - a0
		var along := rel.dot(dir)
		var across := absf(rel.dot(side))
		if along < -f.hw - 0.1 or along > reach + f.hw + 0.2 or across > W * 0.5 + f.hw + 0.1:
			continue
		if f.is_boss:
			if f.kind == "dominokrag" and f.domino_hit(game, row):
				boss_hits += 1
			continue
		if (row.hit as Array).has(f.get_instance_id()):
			continue
		(row.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG, game)
		foe_hits += 1
		paid += PAY
		game.coins += PAY
		game.fx.burst(f.position + Vector3(0, 0.5, 0), Color("ffd23a"), 8, 4, 3)


func step(dt: float) -> void:
	if rows.is_empty():
		return
	var l = game.leader()
	for row: Dictionary in rows:
		match row.state:
			"up":
				var p0: Vector3 = row.pos
				if absf(l.position.x - p0.x) > 16.0 or absf(l.position.z - p0.z) > 16.0 or l.position.y < p0.y - 0.5 or l.position.y > p0.y + H:
					continue
				var dir: Vector3 = row.dir
				for k in int(row.n):
					var rel: Vector3 = l.position - at(row, k)
					var along := rel.dot(dir)
					var across := absf(rel.x * -dir.z + rel.z * dir.x)
					if absf(along) < T * 0.5 + TOUCH + l.hw and across < W * 0.5 + l.hw:
						push(row, k, -1.0 if along > 0 else 1.0)
						break
			"fall":
				row.t = float(row.t) + dt
				var order: Array = row.order
				while int(row.landed) < order.size() and _fallen(row, int(row.landed)) >= 1.0:
					_land(row, int(row.landed))
					row.landed = int(row.landed) + 1
				_pose(row)
				if int(row.landed) >= order.size():
					row.state = "down"
					row.t = 0.0
			"down":
				row.t = float(row.t) + dt
				if float(row.t) >= REST:
					row.state = "rise"
					row.t = 0.0
			"rise":
				row.t = float(row.t) + dt
				_pose(row)
				if float(row.t) >= UP:
					row.state = "up"
					row.order = []
					stood_up += 1
