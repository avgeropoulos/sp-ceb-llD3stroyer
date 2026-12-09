class_name Garden
## The GARDEN at home: a fenced patch south of the plot with 8 plots of soil. Walk in through
## the gate to open it (state "garden"): buy a seed with coins, plant it, WATER it (it grows
## twice as fast), come back when it's ripe and pick it for more coins. Plants keep growing
## while you're off in the worlds (real time), and you can see them standing in the garden.
##
## `game.garden` is saved with the file: one entry per plot, {} when empty or
## {"crop": id, "at": unix time planted, "wet": bool}.

const CROPS := [
	{"id": "carrot", "name": "CARROT", "seed": 5, "time": 90, "sell": 20, "col": "ff8a2a"},
	{"id": "tomato", "name": "TOMATO", "seed": 12, "time": 240, "sell": 55, "col": "e8413b"},
	{"id": "corn", "name": "CORN", "seed": 25, "time": 600, "sell": 130, "col": "ffd83a"},
	{"id": "pumpkin", "name": "PUMPKIN", "seed": 50, "time": 1200, "sell": 300, "col": "f07a1a"},
	{"id": "star", "name": "STAR FRUIT", "seed": 120, "time": 2700, "sell": 500, "col": "ffe94a", "heal": true},
]
const PLOTS := 8
const COLS := 4

static var now_override := -1.0   # tests set the clock


static func now() -> float:
	return now_override if now_override >= 0 else Time.get_unix_time_from_system()


static func find(id: String) -> Dictionary:
	for c in CROPS:
		if c.id == id:
			return c
	return {}


static func plot(game, i: int) -> Dictionary:
	while game.garden.size() < PLOTS:
		game.garden.append({})
	return game.garden[i]


## How grown the plant in plot `i` is: 0 (just planted) .. 1 (ripe). -1 = nothing planted.
static func growth(game, i: int) -> float:
	var p := plot(game, i)
	var c := find(str(p.get("crop", "")))
	if c.is_empty():
		return -1.0
	var need: float = float(c.time) * (0.5 if p.get("wet", false) else 1.0)
	return clampf((now() - float(p.get("at", 0))) / need, 0.0, 1.0)


static func seconds_left(game, i: int) -> int:
	var p := plot(game, i)
	var c := find(str(p.get("crop", "")))
	if c.is_empty():
		return 0
	var need: float = float(c.time) * (0.5 if p.get("wet", false) else 1.0)
	return maxi(0, int(ceil(float(p.get("at", 0)) + need - now())))


static func plant(game, i: int, id: String) -> bool:
	var c := find(id)
	if c.is_empty() or growth(game, i) >= 0 or game.coins < int(c.seed):
		game.sfx("bonk", -8)
		return false
	game.coins -= int(c.seed)
	game.garden[i] = {"crop": id, "at": now(), "wet": false}
	if Workshop.level(game, "can") > 0:   # the WATERING CAN (workshop): watered as it's planted
		water(game, i)
	game.sfx("item", -6)
	return true


## Watering makes a growing plant take half as long (what's already grown is kept).
static func water(game, i: int) -> bool:
	var g := growth(game, i)
	var p := plot(game, i)
	if g < 0 or g >= 1.0 or p.get("wet", false):
		return false
	var c := find(str(p.crop))
	p["wet"] = true
	p["at"] = now() - g * float(c.time) * 0.5
	return true


static func water_all(game) -> int:
	var n := 0
	for i in PLOTS:
		if water(game, i):
			n += 1
	game.sfx("coin" if n > 0 else "bonk", -8)
	return n


## Picks a ripe plant: coins (and STAR FRUIT fills your hearts). Returns the coins.
static func harvest(game, i: int) -> int:
	if growth(game, i) < 1.0:
		return 0
	var c := find(str(plot(game, i).crop))
	game.garden[i] = {}
	game.coins += int(c.sell)
	game.garden_picked += 1
	if c.get("heal", false):
		game.hearts = game.max_hearts()
	game.sfx("heart" if c.get("heal", false) else "coin", -4)
	return int(c.sell)


static func ripe_count(game) -> int:
	var n := 0
	for i in PLOTS:
		if growth(game, i) >= 1.0:
			n += 1
	return n


# ------------------------------------------------------------------ the patch in the world
static func plot_cell(i: int) -> Vector3i:
	var spot := Level.GARDEN_SPOT
	return Vector3i(spot.position.x + 3 + (i % COLS) * 3, Level.HOME_GY - 1, spot.position.y + 4 + (i / COLS) * 3)


## Soil plots, a plank fence with a gate on the north side, and a sign. Returns the spot
## just inside the gate (walking onto it opens the garden).
static func place(lv: Level) -> Vector3:
	var spot := Level.GARDEN_SPOT
	var gy := Level.HOME_GY
	var x0 := spot.position.x + 1
	var x1 := spot.end.x - 2
	var z0 := spot.position.y + 1
	var z1 := spot.end.y - 2
	var gate := (x0 + x1) / 2
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			for y in range(gy, gy + 4):
				lv.set_cell(x, y, z, Level.AIR)
			var edge := x == x0 or x == x1 or z == z0 or z == z1
			if edge and not (z == z0 and absi(x - gate) <= 1):
				var post := (x == x0 or x == x1) and (z == z0 or z == z1)
				lv.set_cell(x, gy, z, Level.LOG if post else Level.PLANKS)
				lv.locked[Vector3i(x, gy, z)] = true
				if post:
					lv.set_cell(x, gy + 1, z, Level.LANTERN)
					lv.locked[Vector3i(x, gy + 1, z)] = true
	for i in PLOTS:
		var c := plot_cell(i)
		lv.set_cell(c.x, c.y, c.z, Level.DIRT)
		lv.locked[c] = true
	Workshop._sign(lv, "GARDEN", Vector3(gate + 0.5, gy + 3.4, z0 + 0.5), 72, Color("7be04a"))
	Workshop._sign(lv, "plant seeds - walk in!", Vector3(gate + 0.5, gy + 2.7, z0 + 0.5), 40, Color("fff2a8"))
	return Vector3(gate + 0.5, gy, z0 + 1.5)


## The plants you can see on the plots: a sprout that grows, then the ripe thing. `nodes`
## is the home's list (one Node3D per plot); it's rebuilt only when something changed.
static func show(game, lv: Level, nodes: Array, looks: Array) -> void:
	while nodes.size() < PLOTS:
		nodes.append(null)
		looks.append("")
	for i in PLOTS:
		var g := growth(game, i)
		var id := str(plot(game, i).get("crop", ""))
		var stage := -1 if g < 0 else (3 if g >= 1.0 else int(g * 3.0))
		var look := "%s%d" % [id, stage]
		if looks[i] == look:
			continue
		looks[i] = look
		if nodes[i] != null and is_instance_valid(nodes[i]):
			nodes[i].queue_free()
		nodes[i] = null
		if stage < 0:
			continue
		var c := plot_cell(i)
		var n := Node3D.new()
		n.position = Vector3(c.x + 0.5, c.y + 1.0, c.z + 0.5)
		var crop := find(id)
		var k := 0.35 + 0.22 * stage
		var green := Color("4fb35a")
		Toys.part(n, Toys.cyl(0.04 * k, 0.06 * k, 0.9 * k, 6), Vector3(0, 0.45 * k, 0), green, Vector3.ONE, Vector3.ZERO, false)
		for s in [-1, 1]:
			Toys.part(n, Toys.sph(0.2 * k), Vector3(s * 0.2 * k, 0.5 * k, 0), green, Vector3(1.3, 0.35, 0.7), Vector3(0, 0, s * 0.5), false)
		if stage == 3:   # ripe: the thing itself, big and bright
			var col := Color(crop.col)
			match id:
				"carrot":
					Toys.part(n, Toys.cyl(0.16, 0.02, 0.5, 8), Vector3(0, 0.2, 0.25), col)
					Toys.part(n, Toys.sph(0.16), Vector3(0, 0.5, 0.25), green, Vector3(1, 0.7, 1), Vector3.ZERO, false)
				"tomato":
					for s in [-1, 1]:
						Toys.part(n, Toys.sph(0.2), Vector3(s * 0.22, 0.55, 0.12), col)
				"corn":
					Toys.part(n, Toys.cap(0.13, 0.55), Vector3(0.18, 0.7, 0), col, Vector3.ONE, Vector3(0, 0, -0.3))
				"pumpkin":
					Toys.part(n, Toys.sph(0.38), Vector3(0, 0.3, 0.3), col, Vector3(1.15, 0.85, 1.15))
					Toys.part(n, Toys.cyl(0.04, 0.05, 0.14, 6), Vector3(0, 0.66, 0.3), green, Vector3.ONE, Vector3.ZERO, false)
				"star":
					var mi := MeshInstance3D.new()
					mi.mesh = OpenPlay._star_mesh()
					mi.material_override = Toys.mat(col, true, 0.8)
					mi.position = Vector3(0, 1.1, 0)
					mi.scale = Vector3.ONE * 0.45
					n.add_child(mi)
		Toys.bake(n)
		lv.add_child(n)
		nodes[i] = n


# ------------------------------------------------------------------ the menu (state "garden")
static func rect(hud, i: int) -> Rect2:
	var s: Vector2 = hud.size
	var w := minf(250.0, (s.x - 60.0) / COLS - 14.0)
	var h := minf(190.0, (s.y - 250.0) / 2.0 - 12.0)
	var x0 := (s.x - (w + 14.0) * COLS + 14.0) * 0.5
	return Rect2(x0 + (i % COLS) * (w + 14.0), 108 + (i / COLS) * (h + 12.0), w, h)


static func seed_rect(hud, k: int) -> Rect2:
	var s: Vector2 = hud.size
	var w := minf(170.0, (s.x - 300.0) / CROPS.size() - 10.0)
	return Rect2(24 + k * (w + 10.0), s.y - 118, w, 96)


static func water_rect(hud) -> Rect2:
	return Rect2(hud.size.x - 24 - 220, hud.size.y - 118, 220, 96)


static func back_rect() -> Rect2:
	return Rect2(24, 24, 170, 70)


## A tap (or the button) on plot `i`: pick it if it's ripe, else choose it.
static func poke(game, i: int) -> void:
	game.garden_sel = i
	if growth(game, i) >= 1.0:
		var got := harvest(game, i)
		game.garden_msg = "+%d COINS!" % got
		game.garden_msg_t = 1.6
	else:
		game.sfx("swap", -8)


static func step(game, dt: float) -> void:
	game.garden_msg_t = maxf(0.0, game.garden_msg_t - dt)
	var n := PLOTS
	if Input.is_action_just_pressed("left"):
		game.garden_sel = (game.garden_sel + n - 1) % n
	if Input.is_action_just_pressed("right"):
		game.garden_sel = (game.garden_sel + 1) % n
	if Input.is_action_just_pressed("down") or Input.is_action_just_pressed("up"):
		game.garden_sel = (game.garden_sel + COLS) % n
	if game.jump_pressed:   # pick it, or plant the best seed you can pay for
		var i: int = game.garden_sel
		if growth(game, i) >= 1.0:
			poke(game, i)
		elif growth(game, i) < 0:
			for k in range(CROPS.size() - 1, -1, -1):
				if game.coins >= int(CROPS[k].seed):
					plant(game, i, CROPS[k].id)
					break
	elif game.action_pressed:
		water_all(game)
	elif game.pause_pressed:
		game.close_garden()


static func tap(game, hud, p: Vector2) -> void:
	if back_rect().grow(10).has_point(p):
		game.close_garden()
		return
	if water_rect(hud).has_point(p):
		var n := water_all(game)
		game.garden_msg = "SPLASH! %d WATERED" % n if n > 0 else "NOTHING TO WATER"
		game.garden_msg_t = 1.4
		return
	for i in PLOTS:
		if rect(hud, i).has_point(p):
			poke(game, i)
			return
	for k in CROPS.size():
		if seed_rect(hud, k).has_point(p):
			if growth(game, game.garden_sel) >= 0:   # that plot is taken: use the first empty one
				for i in PLOTS:
					if growth(game, i) < 0:
						game.garden_sel = i
						break
			if not plant(game, game.garden_sel, CROPS[k].id):
				game.garden_msg = "NOT ENOUGH COINS" if game.coins < int(CROPS[k].seed) else "NO EMPTY PLOT"
				game.garden_msg_t = 1.4
			return


static func _clock(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


static func draw(game, hud) -> void:
	var s: Vector2 = hud.size
	var dark := Color(0.13, 0.09, 0.18)
	hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.09, 0.2, 0.1, 1.0))
	hud.txt("GARDEN", Vector2(0, 82), 64, Color("9cf06a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 14)
	var br := back_rect()
	hud.draw_rect(br, Color(0.13, 0.17, 0.33))
	hud.draw_rect(br, Color.WHITE, false, 3.0)
	hud.txt("BACK", Vector2(br.position.x, br.position.y + 48), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 6)
	hud.txt("COINS: %d" % game.coins, Vector2(s.x - 330, 70), 34, Color("ffd23a"), HORIZONTAL_ALIGNMENT_RIGHT, 300, 8)
	for i in PLOTS:
		var r := rect(hud, i)
		var g := growth(game, i)
		var sel: bool = game.garden_sel == i
		var ripe := g >= 1.0
		hud.paper_card(r, Color("3fae4a") if ripe else Color("8a5a35"), 40, sel, Color(0.93, 0.86, 0.72))
		var c := Vector2(r.get_center().x, r.position.y + 40 + (r.size.y - 40) * 0.5)
		hud.draw_rect(Rect2(r.position.x + 14, r.end.y - 34, r.size.x - 28, 20), Color("6b4226"))   # the soil
		if g < 0:
			hud.txt("EMPTY", Vector2(r.position.x, r.position.y + 29), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 5)
			hud.txt("pick a seed" if sel else "tap", Vector2(r.position.x, c.y), 20, Color(0.4, 0.33, 0.25), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
			continue
		var p := plot(game, i)
		var crop := find(str(p.crop))
		hud.txt(crop.name, Vector2(r.position.x, r.position.y + 29), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 5)
		draw_crop(hud, crop, Vector2(c.x, r.end.y - 34), minf(1.0, (r.size.y - 90) / 90.0), g, hud.title_t + i)
		if ripe:
			hud.txt("TAP TO PICK! +%d" % int(crop.sell), Vector2(r.position.x, r.position.y + 64), 20, Color("2f9a4c"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
		else:
			hud.txt(_clock(seconds_left(game, i)), Vector2(r.position.x + 10, r.position.y + 66), 22, dark, HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
			if p.get("wet", false):
				hud.draw_circle(Vector2(r.end.x - 22, r.position.y + 60), 9, Color("3f9fff"))
			var b := Rect2(r.position.x + 14, r.end.y - 12, r.size.x - 28, 7)
			hud.draw_rect(b, Color(0, 0, 0, 0.3))
			hud.draw_rect(Rect2(b.position, Vector2(b.size.x * g, b.size.y)), Color("3fc06a"))
	# the seed shop and the watering can
	for k in CROPS.size():
		var crop: Dictionary = CROPS[k]
		var r := seed_rect(hud, k)
		var ok: bool = game.coins >= int(crop.seed)
		hud.draw_rect(r, Color(0.97, 0.94, 0.86) if ok else Color(0.6, 0.6, 0.58))
		hud.draw_rect(r, dark, false, 3.0)
		draw_crop(hud, crop, Vector2(r.position.x + 34, r.end.y - 14), 0.5, 1.0, 0.0)
		hud.txt(crop.name, Vector2(r.position.x + 62, r.position.y + 28), 17, dark, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 66, 0)
		hud.txt("%d coins" % int(crop.seed), Vector2(r.position.x + 62, r.position.y + 54), 18, Color("b07a00") if ok else Color("d0342c"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		hud.txt("%s  +%d" % [_clock(int(crop.time)), int(crop.sell)], Vector2(r.position.x + 62, r.position.y + 80), 16, Color(0.35, 0.3, 0.4), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
	var wr := water_rect(hud)
	hud.draw_rect(wr, Color("2f7fd9"))
	hud.draw_rect(wr, Color.WHITE, false, 3.0)
	hud.txt("WATER ALL", Vector2(wr.position.x, wr.position.y + 44), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, wr.size.x, 6)
	hud.txt("grows 2x faster", Vector2(wr.position.x, wr.position.y + 76), 18, Color("d8ecff"), HORIZONTAL_ALIGNMENT_CENTER, wr.size.x, 4)
	if game.garden_msg_t > 0:
		hud.txt(game.garden_msg, Vector2(0, s.y - 136), 34, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 10)


## A plant standing on the soil line at `base`: a sprout that gets taller, then the ripe crop.
static func draw_crop(hud, crop: Dictionary, base: Vector2, k: float, g: float, t: float) -> void:
	var green := Color("3f9a48")
	var dark := Color(0.13, 0.09, 0.18)
	var col := Color(crop.col)
	var sway := sin(t * 2.0) * 3.0 * k
	var h := (18.0 + 52.0 * g) * k
	var top := base + Vector2(sway, -h)
	hud.draw_line(base, top, green, 6.0 * k)
	for sgn in [-1.0, 1.0]:
		var lf := base.lerp(top, 0.55)
		hud.draw_colored_polygon(PackedVector2Array([lf, lf + Vector2(sgn * 22 * k * (0.4 + g * 0.6), -10 * k), lf + Vector2(sgn * 14 * k * (0.4 + g * 0.6), 6 * k)]), green)
	if g < 1.0:
		if g > 0.5:   # a little green bud
			hud.draw_circle(top, 7 * k, green.lightened(0.3))
		return
	match str(crop.id):
		"carrot":
			hud.draw_colored_polygon(PackedVector2Array([base + Vector2(-13 * k, -30 * k), base + Vector2(13 * k, -30 * k), base + Vector2(0, 8 * k)]), col)
			hud.draw_circle(top, 12 * k, green.lightened(0.2))
		"tomato":
			for sgn in [-1.0, 1.0]:
				hud.draw_circle(top + Vector2(sgn * 15 * k, 16 * k), 15 * k, dark)
				hud.draw_circle(top + Vector2(sgn * 15 * k, 16 * k), 12.5 * k, col)
		"corn":
			var pts := PackedVector2Array()
			for i in 14:
				var a := TAU * i / 14.0
				pts.append(top + Vector2(14 * k, 14 * k) + Vector2(cos(a) * 11 * k, sin(a) * 24 * k))
			hud.draw_colored_polygon(pts, col)
			hud.draw_line(top + Vector2(4 * k, 30 * k), top + Vector2(14 * k, 6 * k), green, 5 * k)
		"pumpkin":
			hud.draw_circle(base + Vector2(0, -20 * k), 28 * k, dark)
			hud.draw_circle(base + Vector2(0, -20 * k), 25 * k, col)
			hud.draw_arc(base + Vector2(0, -20 * k), 14 * k, -1.2, 1.2, 10, col.darkened(0.25), 3 * k)
			hud.draw_arc(base + Vector2(0, -20 * k), 14 * k, PI - 1.2, PI + 1.2, 10, col.darkened(0.25), 3 * k)
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10.0 - PI / 2 + sin(t * 3.0) * 0.15
				pts.append(top + Vector2(cos(a), sin(a)) * (24.0 if i % 2 == 0 else 11.0) * k)
			hud.draw_colored_polygon(pts, col)
			hud.draw_circle(top, 5 * k, Color.WHITE)
