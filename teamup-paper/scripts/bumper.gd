class_name Bumpers
extends Node3D
## BUMPERS (PINBALL PALACE): a fat round pinball bumper with a red cap. It never moves.
##   * you:      run or jump into one: BOING! You're bounced away (BOUNCE) with a little hop,
##               never hurt. The first PAY_MAX bounces off each bumper pay PAY coin each: DING!
##   * bad guys: one that touches it is bounced away and takes DMG.
##   * PINBALL KRAG (his table has 4): charge him into one (foes.gd `bumper_hit`): the only
##     time he can be hurt.

const R := 0.85                # how fat a bumper is
const TOUCH := 0.45            # ... and how close to its side counts as touching
const HIGH := 1.5
const BOUNCE := 11.0
const HOP := 7.0
const COOL := 0.35             # seconds before the same bumper bounces again
const DMG := 3
const PAY := 1
const PAY_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, node, cap, flash, cool, paid}
var bounces := 0               # (for the tests)
var foe_bounces := 0
var paid := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.bumper_spots:
		add(p)


## The BUMPER PARK at home: 3 bumpers in a triangle on a flat, empty patch (so you can bounce
## from one to the next), away from the other things there. [] if there's no room.
const PARK_SIDE := 5.0

static func home_spots(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-23, 12), Vector2i(24, -8), Vector2i(16, 22), Vector2i(-16, 22), Vector2i(4, 23), Vector2i(-6, -19), Vector2i(30, 0), Vector2i(-28, 0), Vector2i(34, 14), Vector2i(-32, 16), Vector2i(12, -22), Vector2i(-18, -22)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5:
			continue
		var ok := true
		for a: Vector3 in avoid:
			if p.distance_to(a) < 10.0:
				ok = false
		for dx in range(-5, 6):
			for dz in range(-5, 6):
				if ok and not Bunny._free(lv, p + Vector3(dx, 0, dz)):
					ok = false
		if not ok:
			continue
		var out := []
		for k in 3:
			var a2 := TAU * k / 3.0
			out.append(p + Vector3(sin(a2), 0, cos(a2)) * (PARK_SIDE / sqrt(3.0)))
		return out
	return []


func add(p: Vector3) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var fixed := Node3D.new()
	n.add_child(fixed)
	P.part(fixed, P.cyl(R * 0.9, R, 0.5, 18), Vector3(0, 0.25, 0), Color("f4f6ff"))
	P.part(fixed, P.cyl(R * 0.93, R * 0.93, 0.12, 18), Vector3(0, 0.3, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(fixed, P.cyl(R * 0.6, R * 0.6, 0.5, 14), Vector3(0, 0.75, 0), Color("c4cede"))
	P.bake(fixed)
	var cap := Node3D.new()   # the cap pops up and flashes on a bounce
	n.add_child(cap)
	cap.position.y = 1.0
	P.part(cap, P.cyl(R * 1.05, R * 1.05, 0.22, 18), Vector3(0, 0.11, 0), Color("e8413b"))
	P.part(cap, P.cyl(R * 0.5, R * 0.8, 0.16, 18), Vector3(0, 0.3, 0), Color("ff6a5a"))
	for k in 5:   # a white star on top
		var a := TAU * k / 5.0
		P.part(cap, P.box(Vector3(0.14, 0.03, 0.4)), Vector3(sin(a) * 0.16, 0.39, cos(a) * 0.16), Color("fdfdff"), Vector3.ONE, Vector3(0, a, 0), false)
	var d := {"pos": p, "node": n, "cap": cap, "flash": 0.0, "cool": 0.0, "paid": 0}
	list.append(d)
	return d


## The cap pops and the bumper rests for COOL s.
func flash(c: Dictionary) -> void:
	c.flash = 0.3
	c.cool = COOL


## Bounce the hero off this bumper now (walking into it does this; the tests call it).
func bounce_hero(c: Dictionary) -> bool:
	if float(c.cool) > 0:
		return false
	var l = game.leader()
	var at: Vector3 = c.pos
	var away := Vector3(l.position.x - at.x, 0, l.position.z - at.z)
	away = away.normalized() if away.length() > 0.05 else -Vector3(l.facing.x, 0, l.facing.z).normalized()
	l.position = Vector3(at.x, l.position.y, at.z) + away * (R + TOUCH + l.hw + 0.05)
	l.vel = Vector3(away.x * BOUNCE, HOP + Workshop.bumper_hop(game), away.z * BOUNCE)
	l.slam = ""
	l.long_t = 0
	l.trick = ""
	game.blj_end()
	flash(c)
	bounces += 1
	game.sfx("jump2", -2)
	game.fx.burst(at + Vector3(0, 0.8, 0) + away * R, Color("ffd23a"), 8, 4, 3)
	game.fx.text(at + Vector3(0, 2.2, 0), "BOING!", Color("ff5aa8"), 56, 0.6)
	if int(c.paid) < PAY_MAX + Workshop.bumper_pays(game):
		c.paid = int(c.paid) + 1
		var pay: int = PAY + Workshop.bumper_coins(game)
		paid += pay
		game.coins += pay
		game.sfx("coin", -4)
	return true


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.pos
		c.cool = maxf(0.0, float(c.cool) - dt)
		if float(c.flash) > 0 or (c.cap as Node3D).position.y != 1.0:
			c.flash = maxf(0.0, float(c.flash) - dt)
			var cap: Node3D = c.cap
			cap.position.y = 1.0 + sin(float(c.flash) / 0.3 * PI) * 0.35
			cap.scale = Vector3.ONE * (1.0 + float(c.flash) * 0.6)
		if float(c.cool) > 0:
			continue
		var dy: float = l.position.y - at.y
		if dy > -0.5 and dy < HIGH and Vector2(l.position.x - at.x, l.position.z - at.z).length() < R + TOUCH + l.hw:
			bounce_hero(c)
			continue
		for f in game.foes:
			if not is_instance_valid(f) or f.dying >= 0 or not f.alive or f.is_boss:
				continue
			if absf(f.position.y - at.y) > HIGH:
				continue
			var d := Vector2(f.position.x - at.x, f.position.z - at.z)
			if d.length() < R + f.hw + 0.1:
				var away := Vector3(d.x, 0, d.y).normalized() if d.length() > 0.05 else Vector3.RIGHT
				f.safe_t = 0
				f.hurt(DMG + Workshop.bumper_dmg(game), game)
				if is_instance_valid(f) and f.dying < 0:
					f.position += away * 0.6
					f.vel = away * BOUNCE * 0.7 + Vector3(0, HOP, 0)
				foe_bounces += 1
				flash(c)
				if at.distance_to(l.position) < 30.0:
					game.sfx("jump2", -8)
				game.fx.burst(at + Vector3(0, 0.8, 0) + away * R, Color("ff5aa8"), 8, 4, 3)
				break
