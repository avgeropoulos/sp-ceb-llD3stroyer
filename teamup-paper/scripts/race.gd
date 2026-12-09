class_name Race
extends Node3D
## ZIPPY THE SPEEDY TURTLE waits at home by a START flag (like the turtle race in Mario 64).
## Touch him: 3... 2... 1... GO! Follow the little flags to the big FINISH flag. Get there
## before he does and he pays coins and gems; every win makes him a bit faster
## (`zippy_wins` in the save). His way is found fresh at every start (a flood fill over the
## plot's walkable ground), so whatever you build, he runs around it.

const TOUCH := 1.3
const COUNT := 2.4             # the countdown
const SPEED0 := 5.0            # (Rocco runs 5.6 and sprints 8.7)
const SPEED_STEP := 0.3
const SPEED_MAX := 7.7
const WANT := 62               # steps from START to FINISH
const FINISH_R := 2.0
const AFTER := 3.0             # the result stays up this long

var game
var level: Level
var start := Vector3.ZERO
var finish := Vector3.ZERO
var pos := Vector3.ZERO
var facing := Vector3(0, 0, 1)
var state := "idle"            # idle / count / race / won / lost
var state_t := 0.0
var t := 0.0
var path: Array[Vector3] = []
var along := 0.0               # how far down the path he is (in steps)
var race_t := 0.0
var away := false              # you have to step away before a new race starts
var body: Node3D
var sprite: Sprite3D
var bubble: Label3D
var flag: Node3D
var marks: Node3D


static func prize(n: int) -> Dictionary:
	if n >= 9:
		return {"coins": 15}
	return {"coins": 30 + 10 * n, "gold": 2 + n / 2, "diamond": 1 if n >= 2 else 0, "ruby": 1 if n >= 4 else 0}


static func _walk(lv: Level, x: int, z: int, y: float) -> float:
	var old := Rect2i(Level.HOME_OLD.x + 5, Level.HOME_OLD.z + 5, 86, 86)
	if not old.has_point(Vector2i(x, z)):
		return -100.0
	var g := lv.ground_below(x + 0.5, z + 0.5, y + 1.2)
	if g < y - 1.1 or g > y + 1.1 or not Bunny._free(lv, Vector3(x + 0.5, g, z + 0.5)):
		return -100.0
	return g


## Flood fill from `from`: {cell: [steps, ground height, the cell before]}.
static func flood(lv: Level, from: Vector3) -> Dictionary:
	var c0 := Vector2i(floori(from.x), floori(from.z))
	var seen := {c0: [0, from.y, c0]}
	var queue: Array[Vector2i] = [c0]
	var i := 0
	while i < queue.size():
		var c := queue[i]
		i += 1
		var e: Array = seen[c]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if seen.has(n):
				continue
			var g := _walk(lv, n.x, n.y, float(e[1]))
			if g > -50:
				seen[n] = [int(e[0]) + 1, g, c]
				queue.append(n)
	return seen


## The way from the start to `to` (cell middles), or [] if there's none.
static func way(seen: Dictionary, to: Vector2i) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not seen.has(to):
		return out
	var c := to
	while true:
		var e: Array = seen[c]
		out.append(Vector3(c.x + 0.5, float(e[1]), c.y + 0.5))
		if e[2] == c:
			break
		c = e[2]
	out.reverse()
	return out


## The finish: a roomy spot about WANT steps away (the same one every time on the same plot).
static func pick_finish(seen: Dictionary) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_s := 1e9
	for c: Vector2i in seen:
		var roomy := true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			if not seen.has(c + d):
				roomy = false
				break
		if not roomy:
			continue
		var s := absf(int(seen[c][0]) - WANT) + (c.x * 0.001 + c.y * 0.00001)
		if s < best_s:
			best_s = s
			best = c
	return best


static func start_spot(lv: Level) -> Vector3:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-5, 15), Vector2i(6, 15), Vector2i(-14, 12), Vector2i(16, 12), Vector2i(-14, -8), Vector2i(16, -8), Vector2i(0, 19), Vector2i(-7, 9)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5 or p.distance_to(Bunny.spot(lv)) < 4.0:
			continue
		var open := true   # room all round (not squeezed behind a sign or a chest)
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if not Bunny._free(lv, p + Vector3(dx, 0, dz)):
					open = false
		if open:
			return p
	return s + Vector3(-4, 0, 4)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	start = start_spot(lv)
	pos = start
	position = pos
	if Look.toy:
		body = _model()
		add_child(body)
	else:
		sprite = Sprite3D.new()
		sprite.texture = load("res://art/zippy.png")
		sprite.pixel_size = 1.0 / sprite.texture.get_height()
		sprite.position.y = 0.5
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(sprite)
	scale = Vector3.ONE * 1.4
	bubble = Extras.bubble("ZIPPY: race me to the flag!", 1.5)
	add_child(bubble)
	flag = _flag("FINISH", Color("ffffff"), 3.4)
	lv.add_child(flag)
	var sf := _flag("START", Color("7bff8a"), 2.2)
	lv.add_child(sf)
	sf.position = start + Vector3(0.9, 0, 0)
	marks = Node3D.new()
	lv.add_child(marks)
	plan()


## Find the finish and the way there (again at every start: the plot may have changed).
func plan() -> bool:
	var seen := flood(level, start)
	var f := pick_finish(seen)
	path = way(seen, f)
	if path.size() < 12:
		path = []
		flag.visible = false
		return false
	finish = path[path.size() - 1]
	flag.position = finish
	flag.visible = true
	for c in marks.get_children():
		c.queue_free()
	for i in range(7, path.size() - 5, 7):   # little flags show the way
		var m := Toys.part(marks, Toys.box(Vector3(0.08, 0.9, 0.08)), path[i] + Vector3(0, 0.45, 0), Color("fff3dc"), Vector3.ONE, Vector3.ZERO, false)
		Toys.part(m, Toys.box(Vector3(0.36, 0.24, 0.04)), Vector3(0.2, 0.3, 0), Color("ff5a3d") if (i / 7) % 2 == 0 else Color("ffd23d"), Vector3.ONE, Vector3.ZERO, false)
	return true


func _flag(text: String, col: Color, h: float) -> Node3D:
	var n := Node3D.new()
	Toys.part(n, Toys.box(Vector3(0.14, h, 0.14)), Vector3(0, h * 0.5, 0), Color("fff3dc"))
	for i in 6:   # a checkered flag
		Toys.part(n, Toys.box(Vector3(0.3, 0.3, 0.06)), Vector3(0.22 + (i % 3) * 0.3, h - 0.2 - (i / 3) * 0.3, 0),
			Color("2a2233") if (i + i / 3) % 2 == 0 else Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.outline_size = 20
	l.pixel_size = 0.012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = col
	l.outline_modulate = Color(0.16, 0.1, 0.22)
	l.position.y = h + 0.7
	n.add_child(l)
	return n


func _model() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var S := Color("f6cf6a")
	var b := P.piv(n, Vector3.ZERO)
	b.name = "body"
	P.part(b, P.sph(0.27), Vector3(0, 0.36, -0.06), Color("2f7fe0"), Vector3(1.0, 1.0, 0.9))   # shell
	P.part(b, P.sph(0.2), Vector3(0, 0.34, 0.08), Color("fff3dc"), Vector3(0.9, 1.0, 0.7))       # tummy
	for s in [-1, 1]:
		P.part(b, P.sph(0.1), Vector3(s * 0.14, 0.07, 0.06), Color("ff5a3d"), Vector3(0.8, 0.6, 1.5))   # running shoes
		P.part(b, P.sph(0.07), Vector3(s * 0.3, 0.36, 0.06), S, Vector3(0.8, 1.6, 0.8))
	var head := P.piv(b, Vector3(0, 0.76, 0.04))
	head.name = "head"
	P.part(head, P.sph(0.2), Vector3.ZERO, S)
	P.part(head, P.cyl(0.205, 0.205, 0.07, 12), Vector3(0, 0.1, 0), Color("ff3d3d"))              # headband
	P.part(head, P.box(Vector3(0.05, 0.1, 0.22)), Vector3(0.06, 0.1, -0.28), Color("ff3d3d"), Vector3.ONE, Vector3(0.3, 0, 0))
	P.eyes(head, 0.0, 0.16, 0.08, 0.05)
	return n


func speed() -> float:
	return minf(SPEED0 + SPEED_STEP * int(game.zippy_wins), SPEED_MAX)


func racing() -> bool:
	return state == "count" or state == "race"


func _go(s: String) -> void:
	state = s
	state_t = 0.0


func begin() -> void:
	if not plan():
		game.hud.say("ZIPPY", "\"There's no room to race! Clear a path for me.\"", 2.6)
		away = true
		return
	_go("count")
	along = 0.0
	race_t = 0.0
	game.sfx("swap")
	game.hud.say("READY?", "Race ZIPPY to the FINISH flag! Follow the little flags.", COUNT)


func step(dt: float) -> void:
	t += dt
	state_t += dt
	var l: Hero = game.leader()
	var d := Vector2(l.position.x - pos.x, l.position.z - pos.z).length()
	var hop := 0.0
	match state:
		"idle":
			hop = maxf(0.0, sin(t * 4.0)) * 0.1
			if d > TOUCH * 2.2:
				away = false
			if d < TOUCH and absf(l.position.y - pos.y) < 1.6 and not away and not game.flying and game.home.mode == "":
				begin()
		"count":
			# both wait on the line
			l.position.x = start.x - 0.9
			l.position.z = start.z
			l.vel.x = 0
			l.vel.z = 0
			var n := 3 - int(state_t / (COUNT / 3.0))
			if fmod(state_t, COUNT / 3.0) < dt and n >= 1:
				game.fx.text(start + Vector3(0, 2.4, 0), str(n), Color("ffe14a"), 110, 0.7)
				game.sfx("coin", -4)
			hop = absf(sin(state_t * 9.0)) * 0.12
			if state_t >= COUNT:
				_go("race")
				game.fx.text(start + Vector3(0, 2.4, 0), "GO!", Color("7bff8a"), 130, 0.9)
				game.sfx("item")
		"race":
			race_t += dt
			along = minf(along + speed() * dt, path.size() - 1.0)
			var i := mini(int(along), path.size() - 2)
			var np: Vector3 = path[i].lerp(path[i + 1], along - i)
			var mv := np - pos
			if Vector2(mv.x, mv.z).length() > 0.001:
				facing = Vector3(mv.x, 0, mv.z).normalized()
			pos = np
			hop = absf(sin(state_t * 14.0)) * 0.18
			if game.flying:
				_end(false, "No flying in a race!")
			elif Vector2(l.position.x - finish.x, l.position.z - finish.z).length() < FINISH_R and absf(l.position.y - finish.y) < 2.5:
				_end(true, "")
			elif along >= path.size() - 1.0:
				_end(false, "\"Too slow! Race me again!\"")
		"won", "lost":
			hop = absf(sin(state_t * 10.0)) * (0.3 if state == "lost" else 0.0)
			if state_t > AFTER:
				pos = start
				away = true
				_go("idle")
	position = pos + Vector3(0, hop, 0)
	rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), 1 - exp(-dt * 14))
	if sprite:
		sprite.flip_h = facing.dot(Actor.view_right) < 0
		rotation.y = 0
	bubble.visible = state == "idle" and d < 12.0 and not away


func _end(win: bool, why: String) -> void:
	_go("won" if win else "lost")
	if not win:
		game.sfx("hurt", -4)
		game.hud.say("ZIPPY WINS!", why, AFTER)
		return
	var n := int(game.zippy_wins)
	var p := prize(n)
	game.zippy_wins = n + 1
	game.coins += int(p.coins)
	var parts := ["+%d COINS" % int(p.coins)]
	for k in Hud.ORES:
		if int(p.get(k, 0)) > 0:
			game.ores[k] = int(game.ores.get(k, 0)) + int(p[k])
			parts.append("+%d %s" % [int(p[k]), k.to_upper()])
	game.sfx("heart")
	game.sfx("item", -3)
	game.hud.say("YOU WIN!  %.1f s" % race_t, "ZIPPY: \"Wow! Next time I'll be faster!\"  " + "  ".join(parts), AFTER + 0.4)
	game.speak("I win!", game.leader().who)
	game.fx.burst(finish + Vector3(0, 1.0, 0), Color("ffe14a"), 24, 6, 8)
	game.save_game(false)
