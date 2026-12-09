class_name HomePet
extends Node3D
## PIP THE BABY DINO: beat REX KRAG (World 20) and one of the baby dinos comes to live at
## your home. He follows whoever you steer in little hops, sits and looks at you when you
## stop, gives you a heart when you come close to pet him, and now and then digs up a coin.

const FOLLOW := 3.2            # he starts moving when you're farther than this
const SPEED := 7.5
const FAR := 22.0              # ... and pops up beside you when you're this far (rocket, cannon)
const PET := 1.2
const PET_EVERY := 8.0
const DIG_EVERY := 45.0

var game
var level: Level
var pos := Vector3.ZERO
var body: Node3D
var tag: Label3D
var t := 0.0
var pet_cool := 0.0
var dig_t := DIG_EVERY
var moving := false
var pets := 0                  # (for the test)
var coins_dug := 0


## Does this file have him yet?
static func has(g) -> bool:
	return int(g.cleared_w.get("dino", 0)) > 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	body = Toys.baby_dino()
	add_child(body)
	tag = Label3D.new()
	tag.text = "PIP"
	tag.font_size = 40
	tag.outline_size = 12
	tag.pixel_size = 0.007
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("c8ff9a")
	tag.outline_modulate = Color(0.1, 0.08, 0.2)
	tag.position.y = 1.3
	add_child(tag)
	_beside(g.leader().position)


func _beside(p: Vector3) -> void:
	for off: Vector3 in [Vector3(-1.5, 0, 1.0), Vector3(1.5, 0, 1.0), Vector3(0, 0, 2.0), Vector3(0, 0, -2.0), Vector3.ZERO]:
		var q := p + off
		var g := level.ground_below(q.x, q.z, p.y + 2.0)
		if g > -50 and absf(g - p.y) < 3.0:
			pos = Vector3(q.x, g, q.z)
			position = pos
			return
	pos = p
	position = pos


func step(dt: float) -> void:
	t += dt
	pet_cool = maxf(0, pet_cool - dt)
	var l = game.leader()
	var to: Vector3 = l.position - pos
	var flat := Vector3(to.x, 0, to.z)
	var d := flat.length()
	moving = false
	if d > FAR or absf(to.y) > 9.0:
		if l.on_floor:
			_beside(l.position)
	elif d > FOLLOW:
		var stp := flat.normalized() * minf(SPEED, d * 2.2) * dt
		var q := pos + stp
		var g := level.ground_below(q.x, q.z, pos.y + 1.6)
		if g > -50 and g - pos.y < 1.3 and level.get_cell(floori(q.x), floori(g - 0.5), floori(q.z)) != Level.LAVA:
			pos = Vector3(q.x, move_toward(pos.y, g, 14.0 * dt) if g < pos.y else g, q.z)
			moving = true
	if d > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), minf(1.0, dt * 8.0))
	position = pos
	body.position.y = absf(sin(t * 11.0)) * 0.22 if moving else 0.0
	body.rotation.x = -0.12 if moving else sin(t * 2.0) * 0.05
	# come close: a heart
	if d < PET and absf(to.y) < 1.5 and pet_cool <= 0 and game.home.mode == "":
		pet_cool = PET_EVERY
		pets += 1
		game.fx.text(pos + Vector3(0, 1.6, 0), "PIP loves you!", Color("ff6fa8"), 48, 1.0)
		game.sfx("heart", -10)
	# now and then he digs up a coin for you
	if not moving and d < 8.0:
		dig_t -= dt
		if dig_t <= 0:
			dig_t = DIG_EVERY
			coins_dug += 1
			game.coins += 1
			game.fx.burst(pos + Vector3(0, 0.2, 0), Color("96663f"), 10, 3, 4)
			game.fx.text(pos + Vector3(0, 1.6, 0), "PIP found a coin!", Color("ffd23a"), 44, 1.2)
			game.sfx("coin", -4)
