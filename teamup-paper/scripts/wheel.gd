class_name PrizeWheel
extends Node3D
## The PRIZE WHEEL at home: walk up to it and it spins (the first spin of every visit is
## FREE, more with the LUCKY TICKET from the workshop; after that a spin costs COST coins). Where it stops is your prize: coins, gems, all
## your hearts back, or the JACKPOT. Step away and come back to spin again.

const COST := 5
const TOUCH := 1.6
const REARM := 3.0             # walk this far away before the next spin
const SPIN_TIME := 2.6
const SLICES := [
	{"name": "10 COINS", "coins": 10, "c": "ffd23a", "w": 5},
	{"name": "GEM", "gems": 1, "c": "5fd08a", "w": 3},
	{"name": "25 COINS", "coins": 25, "c": "ff9a3a", "w": 3},
	{"name": "HEARTS", "hearts": true, "c": "ff6fa8", "w": 2},
	{"name": "10 COINS", "coins": 10, "c": "ffd23a", "w": 5},
	{"name": "2 GEMS", "gems": 2, "c": "b57cff", "w": 2},
	{"name": "50 COINS", "coins": 50, "c": "ff5a4a", "w": 2},
	{"name": "JACKPOT!", "coins": 100, "diamond": 1, "c": "6fe0ff", "w": 1},
]
const GEMS := ["emerald", "ruby", "amethyst"]

var game
var level: Level
var pos := Vector3.ZERO
var disc: Node3D
var tip: Label3D
var free_left := 1             # free spins left this visit (LUCKY TICKET: more)
var armed := true
var spinning := false
var spin_t := 0.0
var from_a := 0.0
var to_a := 0.0
var last := -1                 # the slice it stopped on
var spins := 0
var rng := RandomNumberGenerator.new()


## A free bit of grass a little way from the start, clear of NIBBLES, ZIPPY and the cannon.
static func spot(lv: Level) -> Vector3:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv)]
	for off: Vector2i in [Vector2i(-15, -6), Vector2i(17, -7), Vector2i(-7, 14), Vector2i(8, 15), Vector2i(-20, 11), Vector2i(21, 12), Vector2i(4, -13), Vector2i(-4, -20)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5:
			continue
		var open := true
		for o: Vector3 in others:
			if p.distance_to(o) < 6.0:
				open = false
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if not Bunny._free(lv, p + Vector3(dx, 0, dz)):
					open = false
		if open:
			return p
	return s + Vector3(-8, 0, -9)


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	rng.randomize()
	free_left = 1 + Workshop.free_spins(g)
	pos = spot(lv)
	position = pos
	var P := Toys
	var base := Node3D.new()
	add_child(base)
	P.part(base, P.cyl(0.7, 0.85, 0.25, 12), Vector3(0, 0.12, 0), Color("7a4a2a"))
	P.part(base, P.box(Vector3(0.28, 2.3, 0.28)), Vector3(0, 1.3, -0.22), Color("e8413b"))
	P.part(base, P.cyl(0.0, 0.2, 0.4, 4), Vector3(0, 3.62, 0.05), Color("fff2a0"), Vector3.ONE, Vector3(PI, 0, 0))   # the pointer
	disc = P.piv(self, Vector3(0, 2.2, 0))
	P.part(disc, P.cyl(1.3, 1.3, 0.16, 24), Vector3.ZERO, Color("fffaf0"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(disc, P.sph(0.2), Vector3(0, 0, 0.12), Color("ffd23a"))
	var n := SLICES.size()
	for i in n:
		var a := slice_angle(i)
		var d := Vector3(sin(a), cos(a), 0)
		P.part(disc, P.box(Vector3(0.62, 0.62, 0.06)), d * 0.82 + Vector3(0, 0, 0.1), Color(SLICES[i].c), Vector3.ONE, Vector3(0, 0, -a), false)
		P.part(disc, P.sph(0.07), Vector3(sin(a + PI / n), cos(a + PI / n), 0) * 1.22 + Vector3(0, 0, 0.1), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(base)
	P.bake(disc)
	tip = Label3D.new()
	tip.font_size = 44
	tip.outline_size = 14
	tip.pixel_size = 0.008
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.modulate = Color("fff2a0")
	tip.outline_modulate = Color(0.1, 0.08, 0.2)
	tip.position.y = 4.5
	add_child(tip)
	_label()


## Slice i sits at this angle (clockwise from the top) when the wheel hasn't turned.
static func slice_angle(i: int) -> float:
	return i * TAU / SLICES.size()


func _label() -> void:
	if spinning:
		tip.text = "ROUND AND ROUND..."
	elif free_left > 0:
		tip.text = "PRIZE WHEEL\nFREE SPIN! Walk up!" if free_left == 1 else "PRIZE WHEEL\n%d FREE SPINS! Walk up!" % free_left
	else:
		tip.text = "PRIZE WHEEL\n%d coins a spin" % COST


## A slice picked by its weight (the JACKPOT is the rarest).
func pick_slice() -> int:
	var total := 0
	for s in SLICES:
		total += int(s.w)
	var r := rng.randi_range(0, total - 1)
	for i in SLICES.size():
		r -= int(SLICES[i].w)
		if r < 0:
			return i
	return 0


## Start a spin (pick = the slice to land on, for the test). False if you can't pay.
func spin(pick := -1) -> bool:
	if spinning:
		return false
	if free_left <= 0 and game.coins < COST:
		game.fx.text(pos + Vector3(0, 3.9, 0), "You need %d coins!" % COST, Color("ff8a8a"), 48, 1.2)
		game.sfx("bonk", -6)
		return false
	if free_left > 0:
		free_left -= 1
	else:
		game.coins -= COST
	last = pick if pick >= 0 else pick_slice()
	spinning = true
	spin_t = 0.0
	spins += 1
	from_a = fposmod(disc.rotation.z, TAU)
	to_a = TAU * 4.0 + slice_angle(last)   # 4 whole turns, then the slice comes to the top
	game.sfx("item", -2)
	_label()
	return true


func _give() -> void:
	var s: Dictionary = SLICES[last]
	var got := ""
	if s.has("coins"):
		game.coins += int(s.coins)
		got = "+%d COINS" % int(s.coins)
	if s.has("gems"):
		for i in int(s.gems):
			var k: String = GEMS[rng.randi_range(0, GEMS.size() - 1)]
			game.ores[k] = int(game.ores.get(k, 0)) + 1
		got = "+%d GEM%s" % [int(s.gems), "" if int(s.gems) == 1 else "S"]
	if s.has("diamond"):
		game.ores["diamond"] = int(game.ores.get("diamond", 0)) + int(s.diamond)
		got = "JACKPOT! +100 COINS +1 DIAMOND"
	if s.has("hearts"):
		if game.hearts >= game.max_hearts():
			game.coins += 15
			got = "HEARTS FULL: +15 COINS"
		else:
			game.hearts = game.max_hearts()
			got = "ALL YOUR HEARTS BACK!"
	game.fx.text(pos + Vector3(0, 4.0, 0), got, Color(s.c), 60, 1.8)
	game.fx.burst(pos + Vector3(0, 2.2, 0.3), Color(s.c), 30 if s.has("diamond") else 16, 6, 6)
	game.sfx("item" if s.has("diamond") else "coin", -2)
	game.save_game(false)


func step(dt: float) -> void:
	var l = game.leader()
	var d := Vector2(l.position.x - pos.x, l.position.z - pos.z).length()
	if spinning:
		spin_t += dt
		var k := minf(spin_t / SPIN_TIME, 1.0)
		var e := 1.0 - pow(1.0 - k, 3.0)   # fast at first, slowing to a stop
		disc.rotation.z = lerpf(from_a, to_a, e)
		if k >= 1.0:
			spinning = false
			disc.rotation.z = fposmod(to_a, TAU)
			_give()
			_label()
		return
	if not armed:
		if d > REARM:
			armed = true
		return
	if d < TOUCH and absf(l.position.y - pos.y) < 2.0 and game.home.mode == "":
		armed = false
		spin()
