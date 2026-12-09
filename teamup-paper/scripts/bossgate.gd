class_name BossGate
## The BOSS ARENA at home: a dark castle with KING KRAG's statue on the roof. Walk in and
## there's a card for every world's castle boss. A boss you've beaten in its world can be
## fought again any time: you land INSIDE its castle (no stars needed), the boss is tougher
## (`HARD` times the health) and beating it pays coins, an EMERALD and a RUBY. Each win is
## counted (`game.boss_wins`, kind -> wins: the gold stars on the cards).
##
## The building stands on `Level.BOSS_SPOT` (north of the ARCADE), its blocks are locked.
## Menu state: "bossgate". `fight()` sets `Boot.rematch` and flies to the world; main.gd
## calls `begin()` when it has loaded and `won()` when the boss is beaten.

const HARD := 1.5
const COLS := 5


## The worlds with a castle boss, in order.
static func worlds() -> Array:
	var out := []
	for w in Worlds.ORDER:
		if Bosses.BY_WORLD.has(w):
			out.append(w)
	return out


static func kind_of(game, w: String) -> String:
	return Bosses.for_world(w, int(game.cleared_w.get(w, 0)))


## Only bosses you've already beaten in their world.
static func open_for(game, w: String) -> bool:
	return int(game.cleared_w.get(w, 0)) > 0


static func prize(w: String) -> Dictionary:
	return {"coins": 20 + 5 * maxi(Worlds.ORDER.find(w), 0), "emerald": 1, "ruby": 1}


static func wins(game, kind: String) -> int:
	return int(game.boss_wins.get(kind, 0))


static func total_wins(game) -> int:
	var n := 0
	for k in game.boss_wins:
		n += int(game.boss_wins[k])
	return n


static func fight(game, w: String) -> bool:
	if not open_for(game, w):
		game.sfx("bonk", -4)
		game.hud.say("LOCKED!", "Beat this boss in its world first!", 2.0)
		return false
	game.sfx("alert")
	game.note("rematch " + w)
	game.save_game(false)
	Boot.rematch = true
	Boot.level = w
	game.go("level", game.slot)
	return true


## The world has loaded for a rematch: straight into the castle, gate open, a tougher boss.
static func begin(game) -> void:
	Boot.rematch = false
	var lv: Level = game.level
	if game.open_play == null or lv.arena.size.x <= 0:
		return
	game.rematch = true
	for c in lv.gate:
		lv.set_cell(c.x, c.y, c.z, Level.AIR)
	game.gate_open = true
	var mid := (int(lv.arena.position.x) + int(lv.arena.end.x)) / 2
	var p := Vector3(mid + 0.5, lv.arena_y + 0.05, int(lv.arena.end.y) - 2.5)
	var hs: Dictionary = game.heroes
	var k := 0
	for id in ["rocco", "blocky", "mon"]:
		if hs.has(id) and is_instance_valid(hs[id]):
			hs[id].position = p + Vector3([0.0, 1.2, -1.2][k], 0.3 if id == "mon" else 0.0, [0.0, 0.6, 0.6][k])
			hs[id].vel = Vector3.ZERO
		k += 1
	game.safe_pos = p
	game.checkpoint = p
	if is_instance_valid(game.boss):
		game.boss.hp = int(ceil(game.boss.max_hp * HARD))
		game.boss.max_hp = game.boss.hp
		game.hud.say("REMATCH: " + game.boss.boss_name() + "!", "Tougher this time! Beat him for coins and gems!", 3.2)


## The boss went down in a rematch: the prize.
static func won(game, f) -> void:
	var p := prize(game.level.world)
	game.coins += int(p.coins)
	game.ores["emerald"] += int(p.emerald)
	game.ores["ruby"] += int(p.ruby)
	game.boss_wins[f.kind] = wins(game, f.kind) + 1
	game.fx.text(f.position + Vector3(0, f.height + 1.2, 0.4), "+%d!" % int(p.coins), Color("ffd23a"), 72)
	game.hud.say(f.boss_name() + " BEATEN AGAIN!", "+%d COINS, +1 EMERALD, +1 RUBY! Run to the flag!" % int(p.coins), 3.4)


# ------------------------------------------------------------------ the building
## A dark stone castle with corner towers, a gold door and a statue on the roof. Returns the
## middle of its floor.
static func place(lv: Level) -> Vector3:
	var spot := Level.BOSS_SPOT
	var cx := spot.position.x + spot.size.x / 2
	var cz := spot.position.y + spot.size.y / 2 - 1
	var gy := Level.HOME_GY
	for x in range(-4, 5):
		for z in range(-2, 3):
			var edge := absi(x) == 4 or absi(z) == 2
			var corner := absi(x) == 4 and absi(z) == 2
			for y in range(0, 9):
				var p := Vector3i(cx + x, gy + y, cz + z)
				var t := Level.AIR
				if corner:
					t = Level.LANTERN if y == 8 else Level.STONE_BRICK
				elif y == 5:
					t = Level.STONE_BRICK
				elif y == 6:
					t = Level.STONE_BRICK if edge and (x + z) % 2 == 0 else Level.AIR   # battlements
				elif y < 5 and edge:
					t = Level.STONE_BRICK
					if z == 2 and absi(x) <= 1 and y < 3:
						t = Level.AIR          # the door
					elif z == 2 and (absi(x) == 2 and y < 4 or absi(x) <= 1 and y == 3):
						t = Level.GOLD_BLOCK   # its gold frame
					elif z == 2 and absi(x) == 3 and y >= 1 and y <= 3:
						t = Level.WOOL_RED     # banners
				lv.set_cell(p.x, p.y, p.z, t)
				if t != Level.AIR or (edge and y < 7):
					lv.locked[p] = true
	for x in range(-3, 4):
		for z in range(-1, 2):
			lv.set_cell(cx + x, gy - 1, cz + z, Level.WOOL_RED if (x + z) % 2 == 0 else Level.WOOL_BLACK)
			lv.locked[Vector3i(cx + x, gy - 1, cz + z)] = true
	for z in range(3, 5):
		for x in range(-1, 2):
			for y in range(0, 3):
				lv.set_cell(cx + x, gy + y, cz + z, Level.AIR)
	var statue := Toys.build("kingkrag")
	statue.position = Vector3(cx + 0.5, gy + 6.0, cz + 0.5)
	statue.scale = Vector3.ONE * 1.25
	lv.add_child(statue)
	Toys.bake(statue)
	Workshop._sign(lv, "BOSS ARENA", Vector3(cx + 0.5, gy + 4.6, cz + 2.7), 72, Color("ff5a4a"))
	Workshop._sign(lv, "Fight the bosses again!", Vector3(cx + 0.5, gy + 3.9, cz + 2.7), 40, Color("fff2a8"))
	return Vector3(cx + 0.5, gy, cz + 0.5)


# ------------------------------------------------------------------ the menu (state "bossgate")
static func rect(hud, i: int) -> Rect2:
	var s: Vector2 = hud.size
	var w := minf(236.0, (s.x - 40.0) / COLS - 12.0)
	var h := minf(196.0, (s.y - 176.0) / 3.0 - 10.0)
	var x0 := (s.x - (w + 12.0) * COLS + 12.0) * 0.5
	return Rect2(x0 + (i % COLS) * (w + 12.0), 110 + (i / COLS) * (h + 10.0), w, h)


static func back_rect() -> Rect2:
	return Rect2(24, 24, 170, 70)


static func step(game) -> void:
	var ws := worlds()
	var n := ws.size()
	if Input.is_action_just_pressed("left"):
		game.bossgate_sel = (game.bossgate_sel + n - 1) % n
	if Input.is_action_just_pressed("right"):
		game.bossgate_sel = (game.bossgate_sel + 1) % n
	if Input.is_action_just_pressed("down"):
		game.bossgate_sel = (game.bossgate_sel + COLS) % n
	if Input.is_action_just_pressed("up"):
		game.bossgate_sel = (game.bossgate_sel + n - COLS) % n
	if game.jump_pressed or game.action_pressed:
		fight(game, ws[game.bossgate_sel])
	elif game.pause_pressed:
		game.close_bossgate()


static func tap(game, hud, p: Vector2) -> void:
	if back_rect().grow(10).has_point(p):
		game.close_bossgate()
		return
	var ws := worlds()
	for i in ws.size():
		if rect(hud, i).has_point(p):
			if game.bossgate_sel == i:   # second tap on the same card: fight
				fight(game, ws[i])
			else:
				game.bossgate_sel = i
				game.sfx("swap", -8)
			return


static func draw(game, hud) -> void:
	var s: Vector2 = hud.size
	hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.12, 0.05, 0.07, 0.97))
	hud.txt("BOSS ARENA", Vector2(0, 80), 62, Color("ff5a4a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 14)
	var br := back_rect()
	hud.draw_rect(br, Color(0.13, 0.17, 0.33))
	hud.draw_rect(br, Color.WHITE, false, 3.0)
	hud.txt("BACK", Vector2(br.position.x, br.position.y + 48), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 6)
	var ws := worlds()
	var dark := Color(0.13, 0.09, 0.18)
	for i in ws.size():
		var w: String = ws[i]
		var r := rect(hud, i)
		var sel: bool = game.bossgate_sel == i
		var ok := open_for(game, w)
		var kind := kind_of(game, w)
		var small := r.size.x < 200 or r.size.y < 170
		hud.paper_card(r, Color("b8322c") if ok else Color(0.42, 0.42, 0.46), 34, sel, Color(0.97, 0.94, 0.86) if ok else Color(0.78, 0.78, 0.8))
		hud.txt(Bosses.name_of(kind), Vector2(r.position.x, r.position.y + 25), 17 if small else 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 5)
		var pic := Rect2(r.position.x + 10, r.position.y + 38, r.size.x - 20, r.size.y - 38 - 52)
		if ok:
			hud.fit(hud.img(kind + "_1"), pic)
		else:
			hud.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var t: Texture2D = hud.img(kind + "_1")
			var k := minf(pic.size.x / t.get_width(), pic.size.y / t.get_height())
			var sz := Vector2(t.get_width(), t.get_height()) * k
			hud.draw_texture_rect(t, Rect2(pic.get_center() - sz * 0.5, sz), false, Color(0, 0, 0, 0.55))
			hud.txt("?", Vector2(r.position.x, pic.get_center().y + 18), 48, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8)
		hud.txt(String(Worlds.INFO[w].short), Vector2(r.position.x, r.end.y - 34), 15 if small else 17, dark, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
		var line := "BEAT IT IN ITS WORLD"
		var col := Color(0.35, 0.35, 0.4)
		if ok:
			var n := wins(game, kind)
			line = "TAP AGAIN: FIGHT!" if sel else ("WON %d TIME%s" % [n, "" if n == 1 else "S"] if n > 0 else "FIGHT!")
			col = Color("d0342c") if sel or n == 0 else Color("b07a00")
		hud.txt(line, Vector2(r.position.x, r.end.y - 12), 15 if small else 18, col, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
	var sw: String = ws[clampi(game.bossgate_sel, 0, ws.size() - 1)]
	var foot := "Beat a boss in its world and you can fight it here again."
	if open_for(game, sw):
		foot = "Win: +%d coins, +1 emerald, +1 ruby.  Bosses beaten again: %d" % [int(prize(sw).coins), total_wins(game)]
	hud.txt(foot, Vector2(0, s.y - 22), 24, Color("fff2a8"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 6)
