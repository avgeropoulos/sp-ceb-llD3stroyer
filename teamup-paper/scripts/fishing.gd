class_name Fishing
## FISHING at the home lake. Walk to the end of the wooden dock to start (state "fishing").
##
##   wait   the bobber floats... (tap too soon and the fish swims off)
##   bite   "!" - tap quickly to hook it
##   reel   tap, tap, tap to fill the bar before the fish pulls free
##   caught the fish card (coins, NEW!), tap for another go
##   book   the FISH BOOK: every kind you've caught
##
## `game.fish` (id -> how many caught) is saved with the file. Catching every kind once pays
## a MASTER FISHER prize. Everything is drawn with shapes (no pictures to load).

const FISH := [
	{"id": "minnow", "name": "MINNOW", "w": 22, "coins": 3, "taps": 3, "col": "9fb6c9", "shape": "fish"},
	{"id": "bubble", "name": "BUBBLE FISH", "w": 18, "coins": 5, "taps": 4, "col": "5cc8f0", "shape": "round"},
	{"id": "stripy", "name": "STRIPY", "w": 16, "coins": 6, "taps": 4, "col": "ff9a3c", "shape": "stripe"},
	{"id": "sunny", "name": "SUNNY", "w": 14, "coins": 8, "taps": 5, "col": "ffd83a", "shape": "fish"},
	{"id": "puffy", "name": "PUFFY", "w": 11, "coins": 10, "taps": 5, "col": "c9a86a", "shape": "puff"},
	{"id": "crabby", "name": "CRABBY", "w": 10, "coins": 12, "taps": 6, "col": "e8413b", "shape": "crab"},
	{"id": "jelly", "name": "JELLY", "w": 10, "coins": 12, "taps": 5, "col": "e58af0", "shape": "jelly"},
	{"id": "zappy", "name": "ZAPPY EEL", "w": 8, "coins": 14, "taps": 7, "col": "7be04a", "shape": "eel"},
	{"id": "starry", "name": "STAR FISH", "w": 8, "coins": 15, "taps": 5, "col": "ff7a5c", "shape": "star"},
	{"id": "boot", "name": "OLD BOOT", "w": 7, "coins": 1, "taps": 2, "col": "7a5a3a", "shape": "boot"},
	{"id": "glow", "name": "GLOW FISH", "w": 14, "coins": 25, "taps": 6, "col": "7ffff0", "shape": "round", "night": true},
	{"id": "snappy", "name": "SNAPPY", "w": 5, "coins": 40, "taps": 9, "col": "6a7f9a", "shape": "shark"},
	{"id": "rainbow", "name": "RAINBOW FISH", "w": 4, "coins": 30, "taps": 8, "col": "ff5ca8", "shape": "rainbow"},
	{"id": "chest", "name": "TREASURE CHEST", "w": 4, "coins": 20, "taps": 8, "col": "b07a2a", "shape": "chest",
		"ores": {"iron": 3, "gold": 2, "emerald": 1, "ruby": 1}},
	{"id": "goldie", "name": "GOLD FISH", "w": 3, "coins": 50, "taps": 9, "col": "ffc21a", "shape": "fish", "ores": {"gold": 1}},
	{"id": "king", "name": "KING WHISKERS", "w": 1.5, "coins": 100, "taps": 12, "col": "5a6a8a", "shape": "cat", "ores": {"diamond": 1}},
]
const MASTER_PRIZE := 300
const BITE_TIME := 1.1          # how long the "!" waits for your tap
const DOCK_LEN := 8


static func find(id: String) -> Dictionary:
	for it in FISH:
		if it.id == id:
			return it
	return {}


static func kinds_caught(game) -> int:
	var n := 0
	for it in FISH:
		if int(game.fish.get(it.id, 0)) > 0:
			n += 1
	return n


static func total_caught(game) -> int:
	var n := 0
	for it in FISH:
		n += int(game.fish.get(it.id, 0))
	return n


## Which fish bites. The more you've caught, the luckier you are (rare ones weigh more);
## GLOW FISH only come at night. `r` is a random number 0..1.
static func pick(game, r: float, night: bool) -> Dictionary:
	var luck := 1.0 + minf(total_caught(game), 60) / 30.0   # 1x .. 3x for the rare ones
	luck += 0.75 * Workshop.level(game, "rod")              # a better FISHING ROD (workshop)
	var total := 0.0
	var ws := []
	for it in FISH:
		var w: float = it.w
		if it.get("night", false) and not night:
			w = 0.0
		elif w < 9:
			w *= luck
		ws.append(w)
		total += w
	var at := r * total
	for i in FISH.size():
		at -= ws[i]
		if at <= 0 and ws[i] > 0:
			return FISH[i]
	return FISH[0]


# ------------------------------------------------------------------ the dock
## A plank dock from the lake's east shore out over the water, with a lantern post at the
## end. Returns the spot at the end where you stand to fish.
static func place(lv: Level) -> Vector3:
	var gy := Level.HOME_GY
	var cx := floori(lv.lake.x)
	var cz := floori(lv.lake.z)
	for i in DOCK_LEN:
		var x := cx + 4 + i
		for z in range(cz - 1, cz + 2):
			lv.set_cell(x, gy - 1, z, Level.PLANKS)
			lv.locked[Vector3i(x, gy - 1, z)] = true
			for y in range(gy, gy + 3):
				lv.set_cell(x, y, z, Level.AIR)
	for p in [Vector3i(cx + 4, gy, cz - 1), Vector3i(cx + 4, gy + 1, cz - 1)]:
		lv.set_cell(p.x, p.y, p.z, Level.LOG)
		lv.locked[p] = true
	lv.set_cell(cx + 4, gy + 2, cz - 1, Level.LANTERN)
	lv.locked[Vector3i(cx + 4, gy + 2, cz - 1)] = true
	Workshop._sign(lv, "FISHING", Vector3(cx + 5.0, gy + 3.9, cz + 0.5), 72, Color("5cc8f0"))
	Workshop._sign(lv, "walk to the end!", Vector3(cx + 5.0, gy + 3.2, cz + 0.5), 40, Color("fff2a8"))
	return Vector3(cx + 4.5, gy, cz + 0.5)


# ------------------------------------------------------------------ playing (state "fishing")
static func start(game) -> void:
	game.fishing = {"phase": "wait", "t": 0.0, "wait": 1.6, "msg": "", "msg_t": 0.0, "fish": {}, "reel": 0.0,
		"new": false, "master": false, "got": 0}
	_cast(game)


static func _cast(game) -> void:
	var f: Dictionary = game.fishing
	f.phase = "wait"
	f.t = 0.0
	f.wait = randf_range(1.2, 3.6)
	f.reel = 0.0
	f.fish = {}
	f.new = false
	f.master = false


static func _say(game, s: String) -> void:
	game.fishing.msg = s
	game.fishing.msg_t = 1.6


static func back_rect() -> Rect2:
	return Rect2(24, 24, 170, 70)


static func book_rect(hud) -> Rect2:
	return Rect2(hud.size.x - 24 - 300, 24, 300, 70)


static func step(game, dt: float) -> void:
	var f: Dictionary = game.fishing
	f.t += dt
	f.msg_t = maxf(0.0, f.msg_t - dt)
	if game.pause_pressed:
		if f.phase == "book":
			_cast(game)
		else:
			game.close_fishing()
		return
	var press: bool = game.jump_pressed or game.action_pressed
	advance(game, dt, press)


## One moment of fishing; `press` = the button (or a tap on the water) just went down.
static func advance(game, dt: float, press: bool) -> void:
	var f: Dictionary = game.fishing
	match f.phase:
		"wait":
			if press and f.t > 0.35:
				_say(game, "TOO SOON! WAIT FOR THE !")
				game.sfx("bonk", -8)
				_cast(game)
			elif f.t >= f.wait:
				f.phase = "bite"
				f.t = 0.0
				f.fish = pick(game, randf(), game.daynight != null and game.daynight.is_night())
				game.sfx("alert", -6)
		"bite":
			if press:
				f.phase = "reel"
				f.t = 0.0
				f.reel = 1.0 / float(f.fish.taps)
				game.sfx("coin", -6)
			elif f.t > BITE_TIME + 0.3 * Workshop.level(game, "rod"):
				_say(game, "IT GOT AWAY!")
				_cast(game)
		"reel":
			# the fish pulls back a little all the time; big ones pull harder
			f.reel = maxf(0.0, f.reel - dt * (0.10 + 0.012 * float(f.fish.taps)))
			if press:
				f.reel += 1.0 / float(f.fish.taps)
				game.sfx("swap", -10)
			if f.reel >= 1.0:
				land(game, f.fish)
			elif f.reel <= 0.0 and f.t > 1.0:
				_say(game, "IT GOT AWAY!")
				_cast(game)
		"caught":
			if press and f.t > 0.5:
				_cast(game)
		"book":
			if press and f.t > 0.3:
				_cast(game)


## The fish is yours: coins (and sometimes ores), the FISH BOOK, the MASTER FISHER prize.
static func land(game, fish: Dictionary) -> void:
	var f: Dictionary = game.fishing
	f.phase = "caught"
	f.t = 0.0
	f.fish = fish
	f.new = int(game.fish.get(fish.id, 0)) == 0
	f.master = false
	game.fish[fish.id] = int(game.fish.get(fish.id, 0)) + 1
	f.got = int(fish.coins) * (2 if f.new else 1)
	game.coins += f.got
	var o: Dictionary = fish.get("ores", {})
	for k in o:
		game.ores[k] = int(game.ores.get(k, 0)) + int(o[k])
	game.sfx("heart" if f.new else "item", -4)
	if kinds_caught(game) == FISH.size() and int(game.fish.get("_master", 0)) == 0:
		game.fish["_master"] = 1
		game.coins += MASTER_PRIZE
		f.master = true


static func tap(game, hud, p: Vector2) -> void:
	var f: Dictionary = game.fishing
	if f.phase == "book":
		f.t = 0.0
		_cast(game)
		return
	if back_rect().grow(10).has_point(p):
		game.close_fishing()
		return
	if book_rect(hud).grow(10).has_point(p):
		f.phase = "book"
		f.t = 0.0
		game.sfx("swap", -8)
		return
	advance(game, 0.0, true)


# ------------------------------------------------------------------ drawing
static func _button(hud, r: Rect2, label: String, col: Color) -> void:
	hud.draw_rect(r, col)
	hud.draw_rect(r, Color.WHITE, false, 3.0)
	hud.txt(label, Vector2(r.position.x, r.position.y + 46), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 6)


static func draw(game, hud) -> void:
	var s: Vector2 = hud.size
	var f: Dictionary = game.fishing
	var t: float = hud.title_t
	var night: bool = game.daynight != null and game.daynight.is_night()
	var wy := s.y * 0.42   # the water line
	hud.draw_rect(Rect2(0, 0, s.x, wy), Color("1b2450") if night else Color("8fd3ff"))
	hud.draw_circle(Vector2(s.x * 0.8, wy * 0.42), 46, Color("f4f1d0") if night else Color("fff3a0"))
	# far shore
	for i in 9:
		var hx := s.x * (i / 8.0)
		hud.draw_circle(Vector2(hx, wy + 30), 90 + 30 * sin(i * 2.3), Color("243a2a") if night else Color("58b05a"))
	hud.draw_rect(Rect2(0, wy, s.x, s.y - wy), Color("123a66") if night else Color("2f8fd6"))
	for i in 6:
		var y := wy + 26 + i * (s.y - wy) / 6.0
		var x := fposmod(t * (20 + i * 9) + i * 211.0, s.x + 200.0) - 100.0
		hud.draw_rect(Rect2(x, y, 110, 5), Color(1, 1, 1, 0.22))
		hud.draw_rect(Rect2(fposmod(x + s.x * 0.5, s.x + 200.0) - 100.0, y + 12, 70, 4), Color(1, 1, 1, 0.16))
	# the dock and the rod
	hud.draw_rect(Rect2(0, wy - 26, s.x * 0.2, 26), Color("9a6a3a"))
	hud.draw_rect(Rect2(0, wy - 26, s.x * 0.2, 6), Color("c08a4c"))
	for i in 3:
		hud.draw_rect(Rect2(s.x * 0.2 * (i / 3.0) + 20, wy, 14, 70), Color("6a4526"))
	var tip := Vector2(s.x * 0.34, wy - 190)
	hud.draw_line(Vector2(s.x * 0.12, wy - 40), tip, Color("5a3a1a"), 8.0)
	# the bobber
	var bob := Vector2(s.x * 0.56, wy + 34 + 5 * sin(t * 3.0))
	if f.phase == "bite":
		bob.y += 22 + 6 * sin(t * 30.0)
	elif f.phase == "reel":
		bob.x = lerpf(s.x * 0.56, s.x * 0.3, f.reel) + 10 * sin(t * 22.0)
		bob.y += 14
	if f.phase in ["wait", "bite", "reel"]:
		hud.draw_line(tip, bob, Color(1, 1, 1, 0.9), 2.0)
		for k in 2:
			var rr := fposmod(t * 40.0 + k * 30.0, 60.0)
			hud.draw_arc(bob + Vector2(0, 8), 14 + rr, 0, TAU, 20, Color(1, 1, 1, 0.5 * (1.0 - rr / 60.0)), 2.0)
		hud.draw_circle(bob, 15, Color("23182e"))
		hud.draw_circle(bob, 12, Color.WHITE)
		hud.draw_rect(Rect2(bob.x - 12, bob.y - 12, 24, 12), Color("e8413b"))
		hud.draw_circle(bob + Vector2(0, -12), 4, Color("23182e"))
	_button(hud, back_rect(), "BACK", Color(0.13, 0.17, 0.33))
	_button(hud, book_rect(hud), "FISH BOOK %d/%d" % [kinds_caught(game), FISH.size()], Color(0.1, 0.4, 0.55))
	hud.txt("FISHING", Vector2(0, 80), 60, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x, 14)
	match f.phase:
		"wait":
			hud.txt("WAIT FOR A BITE...", Vector2(0, s.y - 60), 36, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x, 10)
		"bite":
			var k := 1.0 + 0.15 * sin(t * 26.0)
			hud.draw_circle(bob + Vector2(0, -90), 46 * k, Color("23182e"))
			hud.draw_circle(bob + Vector2(0, -90), 40 * k, Color("ffd23a"))
			hud.txt("!", Vector2(bob.x - 40, bob.y - 66), 68, Color("e8413b"), HORIZONTAL_ALIGNMENT_CENTER, 80, 8)
			hud.txt("TAP NOW!", Vector2(0, s.y - 60), 48, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 12)
		"reel":
			# the fish's shadow under the bobber, and the reel bar
			draw_fish(hud, f.fish, bob + Vector2(30, 70), 1.1, t, Color(0, 0, 0, 0.35))
			var bw := minf(520.0, s.x - 120.0)
			var b := Rect2((s.x - bw) * 0.5, s.y - 150, bw, 40)
			hud.draw_rect(b.grow(5), Color("23182e"))
			hud.draw_rect(b, Color(1, 1, 1, 0.25))
			hud.draw_rect(Rect2(b.position, Vector2(b.size.x * clampf(f.reel, 0, 1), b.size.y)), Color("3fc06a"))
			hud.txt("TAP TAP TAP! REEL IT IN!", Vector2(0, s.y - 60), 40, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 12)
		"caught":
			_draw_caught(game, hud)
		"book":
			_draw_book(game, hud)
	if f.msg_t > 0 and f.phase != "book":
		hud.txt(f.msg, Vector2(0, s.y * 0.3), 40, Color("ffb0a0"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 12)


static func _draw_caught(game, hud) -> void:
	var s: Vector2 = hud.size
	var f: Dictionary = game.fishing
	var fish: Dictionary = f.fish
	var w := minf(520.0, s.x - 80.0)
	var r := Rect2((s.x - w) * 0.5, s.y * 0.5 - 170, w, 340)
	hud.paper_card(r, Color(fish.col).darkened(0.15), 60, false, Color(0.97, 0.94, 0.86))
	hud.txt("YOU CAUGHT A", Vector2(r.position.x, r.position.y + 42), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, w, 6)
	var pop := minf(1.0, f.t * 4.0)
	draw_fish(hud, fish, r.get_center() + Vector2(0, -20), 2.2 * pop, hud.title_t)
	var dark := Color(0.13, 0.09, 0.18)
	hud.txt(fish.name + "!", Vector2(r.position.x, r.end.y - 96), 40, dark, HORIZONTAL_ALIGNMENT_CENTER, w, 0)
	var line := "+%d COINS" % f.got
	var o: Dictionary = fish.get("ores", {})
	for k in o:
		line += "  +%d %s" % [int(o[k]), k.to_upper()]
	hud.txt(line, Vector2(r.position.x, r.end.y - 54), 28, Color("b07a00"), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
	hud.txt("TAP TO FISH AGAIN", Vector2(r.position.x, r.end.y - 18), 22, Color(0.4, 0.36, 0.44), HORIZONTAL_ALIGNMENT_CENTER, w, 0)
	if f.new:
		hud.txt("NEW! x2", Vector2(r.end.x - 170, r.position.y + 104), 34, Color("e8413b"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	if f.master:
		hud.txt("MASTER FISHER! +%d COINS" % MASTER_PRIZE, Vector2(0, r.position.y - 20), 40, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 12)


static func _draw_book(game, hud) -> void:
	var s: Vector2 = hud.size
	hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.05, 0.12, 0.2, 0.94))
	hud.txt("FISH BOOK  %d/%d" % [kinds_caught(game), FISH.size()], Vector2(0, 76), 52, Color("5cc8f0"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 12)
	var cols := 4
	var rows := int(ceil(FISH.size() / float(cols)))
	var cw := (s.x - 60.0) / cols
	var ch := (s.y - 150.0) / rows
	for i in FISH.size():
		var it: Dictionary = FISH[i]
		var r := Rect2(30 + (i % cols) * cw + 6, 100 + (i / cols) * ch + 6, cw - 12, ch - 12)
		var n := int(game.fish.get(it.id, 0))
		hud.draw_rect(r, Color(1, 1, 1, 0.12 if n > 0 else 0.05))
		hud.draw_rect(r, Color(1, 1, 1, 0.3), false, 2.0)
		var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.42)
		var k := minf(1.0, r.size.y / 130.0)
		if n > 0:
			draw_fish(hud, it, c, k, hud.title_t + i)
			hud.txt(it.name, Vector2(r.position.x, r.end.y - 10), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 4)
			hud.txt("x%d" % n, Vector2(r.position.x + 8, r.position.y + 24), 18, Color("ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 4)
		else:
			draw_fish(hud, it, c, k, 0.0, Color(0, 0, 0, 0.45))
			hud.txt("???" if not it.get("night", false) else "??? (AT NIGHT)", Vector2(r.position.x, r.end.y - 10), 18, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 4)
	hud.txt("TAP TO GO BACK", Vector2(0, s.y - 16), 22, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, s.x, 5)


static func _oval(c: Vector2, rx: float, ry: float, n := 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## One fish (or boot, or chest...) about 80*k wide around `c`, facing left. `shade` set =
## just its shadow shape in that colour.
static func draw_fish(hud, fish: Dictionary, c: Vector2, k: float, t: float, shade := Color(0, 0, 0, 0)) -> void:
	if k <= 0.01:
		return
	var flat := shade.a > 0
	var col: Color = shade if flat else Color(fish.col)
	var dark: Color = shade if flat else Color(0.13, 0.09, 0.18)
	var lite: Color = shade if flat else col.lightened(0.45)
	var wag := sin(t * 7.0) * 6.0 * k
	var shape: String = fish.shape
	match shape:
		"boot":
			hud.draw_rect(Rect2(c.x - 14 * k, c.y - 30 * k, 26 * k, 44 * k), col)
			hud.draw_rect(Rect2(c.x - 36 * k, c.y + 4 * k, 48 * k, 20 * k), col)
			hud.draw_rect(Rect2(c.x - 38 * k, c.y + 22 * k, 52 * k, 6 * k), dark)
			hud.draw_rect(Rect2(c.x - 14 * k, c.y - 30 * k, 26 * k, 7 * k), lite)
			return
		"chest":
			hud.draw_rect(Rect2(c.x - 34 * k, c.y - 22 * k, 68 * k, 46 * k), col)
			hud.draw_rect(Rect2(c.x - 34 * k, c.y - 22 * k, 68 * k, 16 * k), lite)
			hud.draw_rect(Rect2(c.x - 34 * k, c.y - 8 * k, 68 * k, 5 * k), dark)
			hud.draw_rect(Rect2(c.x - 6 * k, c.y - 10 * k, 12 * k, 14 * k), shade if flat else Color("ffd23a"))
			return
		"star":
			var pts := PackedVector2Array()
			for i in 10:
				var a := TAU * i / 10.0 - PI / 2 + sin(t * 2.0) * 0.1
				pts.append(c + Vector2(cos(a), sin(a)) * (34.0 if i % 2 == 0 else 15.0) * k)
			hud.draw_colored_polygon(pts, col)
			if not flat:
				hud.draw_circle(c + Vector2(-7 * k, -3 * k), 3.5 * k, dark)
				hud.draw_circle(c + Vector2(7 * k, -3 * k), 3.5 * k, dark)
			return
		"crab":
			for sx in [-1.0, 1.0]:
				hud.draw_line(c + Vector2(sx * 20 * k, 0), c + Vector2(sx * 40 * k, -18 * k + wag * 0.5), col, 6 * k)
				hud.draw_circle(c + Vector2(sx * 42 * k, -22 * k + wag * 0.5), 10 * k, col)
				for j in 3:
					hud.draw_line(c + Vector2(sx * 14 * k, 8 * k), c + Vector2(sx * (26 + j * 6) * k, (22 + j * 2) * k), col, 4 * k)
			hud.draw_colored_polygon(_oval(c, 28 * k, 19 * k), col)
			if not flat:
				hud.draw_circle(c + Vector2(-9 * k, -20 * k), 5 * k, Color.WHITE)
				hud.draw_circle(c + Vector2(9 * k, -20 * k), 5 * k, Color.WHITE)
				hud.draw_circle(c + Vector2(-9 * k, -20 * k), 2.5 * k, dark)
				hud.draw_circle(c + Vector2(9 * k, -20 * k), 2.5 * k, dark)
			return
		"jelly":
			for j in 4:
				var x := c.x + (j - 1.5) * 12 * k
				hud.draw_line(Vector2(x, c.y), Vector2(x + sin(t * 5.0 + j) * 6 * k, c.y + 34 * k), lite, 4 * k)
			var dome := PackedVector2Array()
			for i in 13:
				var a := PI + PI * i / 12.0
				dome.append(c + Vector2(cos(a) * 28 * k, sin(a) * 26 * k))
			hud.draw_colored_polygon(dome, col)
			if not flat:
				hud.draw_circle(c + Vector2(-8 * k, -9 * k), 3.5 * k, dark)
				hud.draw_circle(c + Vector2(8 * k, -9 * k), 3.5 * k, dark)
			return
		"eel":
			var prev := c + Vector2(-44 * k, 0)
			for i in 12:
				var x := -44.0 + (i + 1) * 8.0
				var p := c + Vector2(x * k, sin(t * 6.0 + i * 0.8) * 8 * k)
				hud.draw_line(prev, p, col, (16.0 - i * 0.7) * k)
				prev = p
			hud.draw_circle(c + Vector2(-44 * k, 0), 10 * k, col)
			if not flat:
				hud.draw_circle(c + Vector2(-47 * k, -3 * k), 3 * k, dark)
				for i in 3:
					hud.draw_line(c + Vector2((-10 + i * 16) * k, -16 * k), c + Vector2((-4 + i * 16) * k, -24 * k), Color("fff36a"), 3 * k)
			return
	# fish-shaped ones: tail, body, fin, eye
	var rx := 34.0 * k
	var ry := 20.0 * k
	if shape in ["round", "puff"]:
		rx = 26.0 * k
		ry = 25.0 * k
	elif shape in ["shark", "cat"]:
		rx = 42.0 * k
		ry = 19.0 * k
	hud.draw_colored_polygon(PackedVector2Array([c + Vector2(rx - 6 * k, 0), c + Vector2(rx + 22 * k, -18 * k + wag),
		c + Vector2(rx + 22 * k, 18 * k + wag)]), col.darkened(0.0 if flat else 0.2))
	if shape == "puff":
		for i in 10:
			var a := TAU * i / 10.0
			hud.draw_line(c + Vector2(cos(a), sin(a)) * ry, c + Vector2(cos(a), sin(a)) * (ry + 9 * k), dark, 3 * k)
	if shape == "shark":
		hud.draw_colored_polygon(PackedVector2Array([c + Vector2(-8 * k, -ry + 2), c + Vector2(10 * k, -ry - 22 * k), c + Vector2(18 * k, -ry + 4)]), col)
	hud.draw_colored_polygon(_oval(c, rx, ry), col)
	if flat:
		return
	if shape == "stripe":
		for i in 3:
			hud.draw_rect(Rect2(c.x + (-14 + i * 14) * k, c.y - ry * 0.8, 6 * k, ry * 1.6), Color.WHITE)
	elif shape == "rainbow":
		var cs := ["ff5c5c", "ffb02e", "ffe94a", "5ad86a", "5cc8f0", "b07af0"]
		for i in 6:
			hud.draw_rect(Rect2(c.x + (-20 + i * 8) * k, c.y - ry * (0.85 - absf(i - 2.5) * 0.08), 8 * k, ry * (1.7 - absf(i - 2.5) * 0.16)), Color(cs[i]))
	elif shape == "cat":
		for sy in [-1.0, 1.0]:
			hud.draw_line(c + Vector2(-rx + 6 * k, 6 * k), c + Vector2(-rx - 20 * k, (6 + sy * 10) * k + wag * 0.4), dark, 2.5 * k)
		# a little crown
		hud.draw_colored_polygon(PackedVector2Array([c + Vector2(-16 * k, -ry), c + Vector2(-18 * k, -ry - 16 * k), c + Vector2(-9 * k, -ry - 8 * k),
			c + Vector2(-2 * k, -ry - 18 * k), c + Vector2(5 * k, -ry - 8 * k), c + Vector2(14 * k, -ry - 16 * k), c + Vector2(12 * k, -ry)]), Color("ffd23a"))
	else:
		hud.draw_colored_polygon(_oval(c + Vector2(4 * k, 6 * k), rx * 0.5, ry * 0.45), lite)
	if shape == "shark":
		hud.draw_line(c + Vector2(-rx + 6 * k, 8 * k), c + Vector2(-rx + 24 * k, 8 * k), Color.WHITE, 4 * k)
	hud.draw_circle(c + Vector2(-rx * 0.55, -ry * 0.25), 6 * k, Color.WHITE)
	hud.draw_circle(c + Vector2(-rx * 0.6, -ry * 0.25), 3.2 * k, dark)
