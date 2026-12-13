class_name Trophies
## The TROPHY PLAZA at home, north of the BOSS ARENA: a pedestal for every boss in the game.
## Beat a boss in its world and its statue stands there for good; win its rematch in the
## BOSS ARENA and the pedestal turns to gold. Nothing to tap: it's a place to walk round.

const COLS := 10
const GAP_X := 3
const GAP_Z := 3
const ROWS := 12               # room for 120 bosses


## Every boss, in the order you meet them (TINY KRAG is the meadow's second boss).
static func kinds() -> Array:
	var out := []
	for w in Worlds.ORDER:
		if Bosses.BY_WORLD.has(w):
			out.append(Bosses.BY_WORLD[w])
			if w == "meadow":
				out.append("tiny")
	return out


static func beaten(game, kind: String) -> bool:
	if game == null:
		return false
	if kind == "tiny":
		return int(game.cleared_w.get("meadow", 0)) > 1
	for w in Bosses.BY_WORLD:
		if Bosses.BY_WORLD[w] == kind and int(game.cleared_w.get(w, 0)) > 0:
			return true
	return false


static func golden(game, kind: String) -> bool:
	return game != null and int(game.boss_wins.get(kind, 0)) > 0


static func count(game) -> int:
	var n := 0
	for k in kinds():
		if beaten(game, k):
			n += 1
	return n


## Where pedestal i stands (the block under the statue).
static func spot(i: int) -> Vector3i:
	var r := Level.TROPHY_SPOT
	return Vector3i(r.position.x + 1 + (i % COLS) * GAP_X, Level.HOME_GY, r.position.y + 1 + (i / COLS) * GAP_Z)


static func place(lv: Level) -> Vector3:
	var r := Level.TROPHY_SPOT
	var gy := Level.HOME_GY
	for x in range(r.position.x, r.end.x):   # a stone floor with red carpet lanes in front of each row
		for z in range(r.position.y, r.end.y):
			var lane := (z - r.position.y - 1) % GAP_Z == 2 and z < r.position.y + 1 + GAP_Z * ROWS
			lv.set_cell(x, gy - 1, z, Level.WOOL_RED if lane else Level.STONE_BRICK)
			lv.locked[Vector3i(x, gy - 1, z)] = true
	# the arch you walk in under (from the BOSS ARENA side)
	var ax := r.position.x + r.size.x / 2
	var az := r.end.y - 1
	for dx in [-2, 2]:
		for y in 4:
			lv.set_cell(ax + dx, gy + y, az, Level.STONE_BRICK)
			lv.locked[Vector3i(ax + dx, gy + y, az)] = true
	for dx in range(-2, 3):
		lv.set_cell(ax + dx, gy + 4, az, Level.GOLD_BLOCK)
		lv.locked[Vector3i(ax + dx, gy + 4, az)] = true
	_sign(lv, "TROPHY PLAZA", Vector3(ax + 0.5, gy + 6.0, az + 0.5), 72, Color("ffcf33"))
	refresh(lv, null)
	return Vector3(ax + 0.5, gy, az + 0.5)


## The statues, for this save file (called again when a file is loaded: home is built first).
static func refresh(lv: Level, game) -> void:
	for n in lv.get_meta("trophies", []):
		if is_instance_valid(n):
			n.queue_free()
	var made := []
	var r := Level.TROPHY_SPOT
	var ks := kinds()
	for i in ks.size():
		var k: String = ks[i]
		var c := spot(i)
		var got := beaten(game, k)
		var block := Level.GOLD_BLOCK if golden(game, k) else Level.STONE_BRICK
		if lv.get_cell(c.x, c.y, c.z) != block:
			lv.set_cell(c.x, c.y, c.z, block)
		lv.locked[c] = true
		var top := Vector3(c.x + 0.5, c.y + 1.0, c.z + 0.5)
		if got:
			var st := Toys.build(k)
			st.position = top
			st.scale = Vector3.ONE * (0.62 if Bosses.INFO[k].get("big", false) else 0.8)
			lv.add_child(st)
			Toys.bake(st)
			made.append(st)
			made.append(_sign(lv, Bosses.name_of(k), top + Vector3(0, -0.45, 0.62), 30, Color("ffe14a") if golden(game, k) else Color.WHITE))
		else:
			made.append(_sign(lv, "?", top + Vector3(0, 0.6, 0), 96, Color("9aa3ad")))
	made.append(_sign(lv, "%d / %d bosses beaten" % [count(game), ks.size()],
		Vector3(r.position.x + r.size.x / 2 + 0.5, Level.HOME_GY + 5.3, r.end.y - 0.5), 40, Color("fff2a8")))
	lv.set_meta("trophies", made)


static func _sign(lv: Level, text: String, pos: Vector3, fs: int, col: Color) -> Label3D:
	var s := Label3D.new()
	s.text = text
	s.font_size = fs
	s.outline_size = 16 if fs > 50 else 10
	s.pixel_size = 0.01 if fs > 50 else 0.008
	s.modulate = col
	s.outline_modulate = Color("2a1a0a")
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.position = pos
	lv.add_child(s)
	return s
