class_name Bunny
extends Node3D
## NIBBLES THE GOLDEN BUNNY hops about the home plot (like the rabbit in the Mario 64 castle).
## Run after him: he zigzags away, but he gets tired and has to stop for a breath. Catch him
## and he hands over gems. A new chase comes every time you clear a world, a little faster
## each time (`bunny_caught` in the save).

const SEE := 7.5               # he runs when you're this close
const RUN_TIME := 3.6          # ... for this long, then he's out of breath
const REST_TIME := 1.3
const CATCH := 0.95
const SPEED0 := 6.3            # (Rocco runs 5.6 and sprints 8.7)
const SPEED_STEP := 0.2
const SPEED_MAX := 7.9

var game
var level: Level
var pos := Vector3.ZERO
var facing := Vector3(0, 0, 1)
var state := "idle"            # idle / run / rest / caught
var t := 0.0
var state_t := 0.0
var zig := 1.0
var caught_t := 0.0
var body: Node3D
var sprite: Sprite3D
var bubble: Label3D


## How many chases this file may still have: one to start with, one more per world cleared.
static func waiting(g) -> int:
	var clears := 0
	for w in g.cleared_w:
		clears += int(g.cleared_w[w])
	return maxi(0, 1 + clears - int(g.bunny_caught))


static func prize(n: int) -> Dictionary:
	return {"coins": 20 + 5 * mini(n, 10), "emerald": 2, "ruby": 2, "amethyst": 1, "diamond": 1 + (1 if n >= 5 else 0)}


## Where he waits: on the grass a little way from the start (the first free spot).
static func spot(lv: Level) -> Vector3:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8) if lv.is_home else lv.start_pos
	for off: Vector2i in [Vector2i(9, -7), Vector2i(-9, -7), Vector2i(12, 6), Vector2i(-12, 6), Vector2i(0, -11), Vector2i(6, 9)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		if g > -50 and absf(g - s.y) < 2.5 and _free(lv, Vector3(x + 0.5, g, z + 0.5)):
			return Vector3(x + 0.5, g, z + 0.5)
	return s + Vector3(4, 0, -4)


static func _free(lv: Level, p: Vector3) -> bool:
	var x := floori(p.x)
	var z := floori(p.z)
	var y := floori(p.y + 0.1)
	if lv.get_cell(x, y, z) != Level.AIR or lv.get_cell(x, y + 1, z) != Level.AIR:
		return false
	var under := lv.get_cell(x, y - 1, z)
	return under != Level.AIR and under != Level.WATER and under != Level.LAVA


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	pos = spot(lv)
	position = pos
	if Look.toy:
		body = _model()
		add_child(body)
	else:
		sprite = Sprite3D.new()
		sprite.texture = load("res://art/bunny.png")
		sprite.pixel_size = 1.0 / sprite.texture.get_height()
		sprite.position.y = 0.5
		sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sprite.shaded = false
		sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(sprite)
	scale = Vector3.ONE * 1.5   # a big bunny: easy to spot from across the plot
	bubble = Extras.bubble("NIBBLES: catch me if you can!", 1.5)
	add_child(bubble)


func _model() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var G := Color("ffcf33")
	var b := P.piv(n, Vector3.ZERO)
	b.name = "body"
	P.part(b, P.sph(0.26), Vector3(0, 0.26, -0.04), G, Vector3(0.95, 0.9, 1.15))
	P.part(b, P.sph(0.1), Vector3(0, 0.3, -0.34), Color.WHITE)                       # tail
	for s in [-1, 1]:
		P.part(b, P.sph(0.1), Vector3(s * 0.15, 0.07, 0.1), G, Vector3(0.8, 0.6, 1.6))   # feet
	var head := P.piv(b, Vector3(0, 0.56, 0.14))
	head.name = "head"
	P.part(head, P.sph(0.2), Vector3.ZERO, G)
	for s in [-1, 1]:
		P.part(head, P.sph(0.08), Vector3(s * 0.09, 0.3, -0.02), G, Vector3(0.7, 2.6, 0.5), Vector3(0, 0, -s * 0.18))
		P.part(head, P.sph(0.05), Vector3(s * 0.09, 0.3, 0.015), Color("ff9ab8"), Vector3(0.6, 2.6, 0.4), Vector3(0, 0, -s * 0.18))
	P.part(head, P.sph(0.035), Vector3(0, -0.03, 0.19), Color("ff7a9a"))               # nose
	P.eyes(head, 0.08, 0.05, 0.17, 0.05)
	return n


func speed() -> float:
	return minf(SPEED0 + SPEED_STEP * int(game.bunny_caught), SPEED_MAX)


## Can he hop from where he is to `np`? (the plot's grass: no walls, no water, one block up or down)
func _ok(np: Vector3) -> Vector3:
	var old := Rect2(Level.HOME_OLD.x + 6, Level.HOME_OLD.z + 6, 84, 84)
	if not old.has_point(Vector2(np.x, np.z)):
		return Vector3.INF
	var g := level.ground_below(np.x, np.z, pos.y + 1.2)
	if g < pos.y - 1.2 or g > pos.y + 1.1:
		return Vector3.INF
	var q := Vector3(np.x, g, np.z)
	return q if _free(level, q) else Vector3.INF


func step(dt: float) -> void:
	t += dt
	state_t += dt
	var l: Hero = game.leader()
	if state == "caught":
		caught_t -= dt
		position.y = pos.y + (1.2 - caught_t) * 0.6
		rotation.y += dt * 14.0
		if caught_t <= 0:
			game.fx.burst(position + Vector3(0, 0.4, 0), Color("ffe14a"), 18, 5, 7)
			queue_free()
			game.bunny = null
		return
	var to := Vector3(pos.x - l.position.x, 0, pos.z - l.position.z)
	var d := to.length()
	var hop := 0.0
	match state:
		"idle":
			hop = maxf(0.0, sin(t * 3.0)) * 0.08
			if d < SEE and not game.flying:
				_go("run")
				game.sfx("swap", -6)
		"rest":
			if state_t > REST_TIME:
				_go("run" if d < SEE else "idle")
		"run":
			if state_t > RUN_TIME:
				_go("rest")
				game.fx.text(pos + Vector3(0, 1.3, 0), "PHEW!", Color.WHITE, 44, 0.9)
			elif d > SEE * 1.8:
				_go("idle")
			else:
				if fmod(state_t, 0.7) < dt:
					zig = -zig
				var away := to.normalized() if d > 0.05 else facing
				var want := away.rotated(Vector3.UP, zig * 0.55)
				var moved := false
				for a: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2, -2.2, PI]:
					var dir := want.rotated(Vector3.UP, a)
					var q := _ok(pos + dir * 0.6)
					if q != Vector3.INF:
						var np := pos + dir * speed() * dt
						var g := level.ground_below(np.x, np.z, pos.y + 1.2)
						pos = Vector3(np.x, g if g > pos.y - 1.3 and g < pos.y + 1.2 else pos.y, np.z)
						facing = dir
						moved = true
						break
				if not moved:   # cornered!
					_go("rest")
				hop = absf(sin(state_t * 13.0)) * 0.35
	position = pos + Vector3(0, hop, 0)
	rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), 1 - exp(-dt * 14))
	if sprite:
		sprite.flip_h = facing.dot(Actor.view_right) < 0
		rotation.y = 0
	if body:
		body.scale = Vector3(1, 0.82 + absf(sin(t * 7.0)) * 0.1, 1) if state == "rest" else Vector3.ONE
	bubble.visible = state == "idle" and d < 12.0
	if d < CATCH and absf(l.position.y - pos.y) < 1.6 and not game.flying:
		catch()


func _go(s: String) -> void:
	state = s
	state_t = 0.0


func catch() -> void:
	if state == "caught":
		return
	_go("caught")
	caught_t = 1.2
	bubble.visible = false
	var n := int(game.bunny_caught)
	var p := prize(n)
	game.bunny_caught = n + 1
	game.coins += int(p.coins)
	var parts := ["+%d COINS" % int(p.coins)]
	for k in Hud.ORES:
		if p.has(k):
			game.ores[k] = int(game.ores.get(k, 0)) + int(p[k])
			parts.append("+%d %s" % [int(p[k]), k.to_upper()])
	game.sfx("heart")
	game.sfx("item", -3)
	game.hud.say("GOTCHA!", "NIBBLES: \"You got me! Take these!\"  " + "  ".join(parts), 3.4)
	game.speak("Gotcha!", game.leader().who)
	game.fx.burst(pos + Vector3(0, 0.5, 0), Color("ffe14a"), 20, 5, 8)
	game.save_game(false)
