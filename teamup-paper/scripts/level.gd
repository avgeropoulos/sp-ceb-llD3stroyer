class_name Level
extends Node3D
## The block world: a grid of cubes you can stand on and mine, drawn with one
## MultiMesh per block type, plus the paper scenery (trees, hills, clouds).
## X runs along the level, Y is up, Z is depth (rows 0-2 are the back yard with
## trees; the team walks on rows 3-9). Each cell is one 1x1x1 block.

const LX := 200
const LY := 18
const LZ := 10
const WALK_Z0 := 3.35
const WALK_Z1 := 9.65

enum { AIR, GRASS, DIRT, STONE, IRON, GOLD, DIAMOND, BEDROCK, BRICK, MYSTERY, USED,
	PLANKS, WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_WHITE, WINDOW, IRON_BLOCK, GOLD_BLOCK, DIAMOND_BLOCK, STONE_BRICK,
	SNOW, ICE, SAND, SANDSTONE, LOG, LEAVES, WOOL_GREEN, WOOL_BLACK, ROAD, SWAMP_GRASS, MUD, MOON_DUST, MOON_ROCK,
	LAVA, BASALT, FROSTING, CAKE, CANDY_CANE, WATER, CLOUD, LANTERN, EMERALD, RUBY, AMETHYST, AMETHYST_BLOCK,
	SAPPHIRE, SAPPHIRE_BLOCK, HONEY_BLOCK, COPPER, NEON, HAY, BONE, FIREWORK_BLOCK,
	POOL_TILE, RAIL, STEEL, CLOCK_BLOCK, STRIPES, TURF,
	CASTLE_WALL, BANNER_BLOCK, FELT, STAR_BLOCK }
const NAMES := ["", "GRASS", "DIRT", "STONE", "IRON", "GOLD", "DIAMOND", "BEDROCK", "BRICK", "?", "BLOCK",
	"PLANKS", "RED", "BLUE", "YELLOW", "WHITE", "WINDOW", "IRON", "GOLD", "DIAMOND", "STONE BRICK",
	"SNOW", "ICE", "SAND", "SANDSTONE", "LOG", "LEAVES", "GREEN", "BLACK", "ROAD", "SWAMP GRASS", "MUD", "MOON DUST", "MOON ROCK",
	"LAVA", "BASALT", "FROSTING", "CAKE", "CANDY CANE", "WATER", "CLOUD", "LANTERN", "EMERALD", "RUBY", "AMETHYST", "AMETHYST",
	"SAPPHIRE", "SAPPHIRE", "HONEY", "COPPER", "NEON", "HAY", "BONE", "FIREWORK",
	"POOL TILE", "RAIL", "STEEL", "CLOCK", "STRIPES", "TURF",
	"CASTLE WALL", "BANNER", "FELT", "STAR"]
## How many pickaxe hits each block takes (999 = can't be mined).
const HITS := [0, 1, 1, 2, 3, 3, 4, 999, 2, 999, 999, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 1, 2, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1, 2, 999, 2, 1, 1, 2, 999, 1, 1, 4, 4, 4, 2, 4, 2, 1, 2, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1]
## Atlas tile for the top, sides and bottom of each block type.
const FACES := [[0, 0, 0], [0, 1, 2], [2, 2, 2], [3, 3, 3], [4, 4, 4], [5, 5, 5], [6, 6, 6], [7, 7, 7], [8, 8, 8], [9, 9, 9], [10, 10, 10],
	[11, 11, 11], [12, 12, 12], [13, 13, 13], [14, 14, 14], [15, 15, 15], [16, 16, 16], [17, 17, 17], [18, 18, 18], [19, 19, 19], [20, 20, 20],
	[21, 22, 2], [23, 23, 23], [24, 24, 24], [25, 25, 25], [26, 27, 26], [28, 28, 28], [29, 29, 29], [30, 30, 30], [31, 31, 31],
	[32, 33, 34], [34, 34, 34], [35, 36, 36], [36, 36, 36],
	[37, 37, 37], [38, 38, 38], [39, 40, 41], [41, 41, 41], [42, 42, 42], [43, 43, 43], [44, 44, 44], [45, 45, 45], [46, 46, 46], [47, 47, 47], [48, 48, 48], [49, 49, 49],
	[50, 50, 50], [51, 51, 51], [52, 52, 52], [53, 53, 53], [54, 54, 54], [55, 55, 55], [56, 56, 56], [57, 57, 57],
	[58, 58, 58], [59, 11, 11], [60, 60, 60], [61, 61, 61], [62, 62, 62], [63, 63, 63],
	[64, 64, 64], [65, 65, 65], [66, 66, 66], [67, 67, 67]]
const COLORS := [Color.WHITE, Color("60be50"), Color("96663f"), Color("8a8e96"), Color("dfbaa0"), Color("ffd23c"), Color("5ae6e6"), Color("3c3c46"), Color("c45c3a"), Color("2cbec8"), Color("967860"),
	Color("c4925a"), Color("de423c"), Color("3e6edc"), Color("face3c"), Color("ececf0"), Color("96d2f5"), Color("dcdce2"), Color("ffce3a"), Color("60e8e6"), Color("96989e"),
	Color("eef4fc"), Color("96d2f0"), Color("ecce8c"), Color("d6aa6a"), Color("70502e"), Color("3e9a44"), Color("4cb048"), Color("34343e"), Color("4a4c52"),
	Color("4a6046"), Color("543e3a"), Color("c4c6ce"), Color("96989e"),
	Color("ff8a2a"), Color("4a424c"), Color("faa8ce"), Color("ecc48c"), Color("e83440"), Color("3a96de"), Color("f4f8ff"), Color("ffd678"), Color("3ad66a"), Color("f0405a"), Color("b06ae8"), Color("b86cf0"),
	Color("3c6ef0"), Color("4478f4"), Color("ffb81e"), Color("d8804a"), Color("ff5ad0"), Color("e6c85a"), Color("f0ead8"), Color("d8323c"),
	Color("8fd4f0"), Color("a8845a"), Color("9aa3b0"), Color("f4f0e0"), Color("f08080"), Color("4aa84a"),
	Color("a4a8b2"), Color("d83a3a"), Color("2a56c8"), Color("e8413b")]
const ATLAS_TILES := 80       # pictures in art/atlas.png
const ATLAS_COLS := 16        # ... in rows of 16 (one long row got wider than some phones can load: 4096 px)
const BLOCK_TYPES := 64       # block kinds (AIR .. STAR_BLOCK)
const HOME_W := 44            # the OLD home plot was 44 x 10 (old saves are moved into the middle of the new one)
const PORTAL_X := 40.5
## The home world: a big land with the flat build plot in the middle, rolling hills,
## a lake, a ring of mountains, caves underground and the painting castle.
const HOME_SX := 192
const HOME_SY := 56
const HOME_SZ := 192
const HOME_GY := 22           # standing height on the home plot (the grass top is at HOME_GY - 1)
## Where the 96 x 96 home (saves before v3, ground at y 5) sits inside this one.
const HOME_OLD := Vector3i(48, HOME_GY - 5, 48)
const HOME_OX := 74           # where the old 44 x 10 plot (the start) sits: HOME_OLD + (26, 44)
const HOME_OZ := 92
## A flat, empty spot kept clear for the ARCADE building (x, z, width, depth; ground at HOME_GY).
const ARCADE_SPOT := Rect2i(148, 88, 14, 14)
## The same for the WORKSHOP (workshop.gd), just south of the arcade.
const WORKSHOP_SPOT := Rect2i(148, 106, 14, 13)
## The same for the GARDEN (garden.gd), south of the plot.
const GARDEN_SPOT := Rect2i(88, 146, 15, 11)
## The same for the BOSS ARENA (bossgate.gd), north of the arcade.
const BOSS_SPOT := Rect2i(148, 68, 14, 14)
## The same for the TROPHY PLAZA (trophies.gd), north of the boss arena.
const TROPHY_SPOT := Rect2i(136, 30, 30, 38)
## The painting castle (x, z, width, depth) in the north hills, door facing the plot.
const CASTLE := Rect2i(80, 14, 32, 26)
const MINE := Vector3i(44, 0, 104)       # the mine entrance west of the plot (y = ground there)

const CHECKPOINT_X := 91.0
const BOSS_X0 := 156
const BOSS_X1 := 184
const FLAG_X := 190.5

var cells := PackedByteArray()
var damage := {}
var heights := PackedInt32Array()
var mm_nodes: Array[MultiMeshInstance3D] = []
var built := false
var slots: Array = []        # per block type: which cell is drawn in each MultiMesh slot
var slot_of := {}           # cell -> Vector2i(type, slot)
var spawns: Array = []
var coin_spots: Array[Vector3] = []
var signs: Array = []
var rng := RandomNumberGenerator.new()
var width := LX               # walls stop you at x = 0 and x = width
var sx := LX                  # size of the block grid (the home world is bigger)
var sy := LY
var sz := LZ
var is_home := false
var world := "meadow"         # which world this level is (see worlds.gd)
var open := false             # a big open world (home or an open level): turning camera, walk anywhere
var hmap := PackedInt32Array() # open worlds: ground height for each (x, z)
var start_pos := Vector3(4, 5, 6.8)
var world_start := Vector2i(-1, -1)   # the open world's start spot, set before _world_extras (props can show up near it)
var arena := Rect2()          # open worlds: Krag Jr.'s castle (x, z)
var arena_y := 6              # its floor
var flag_pos := Vector3.ZERO
var gate: Array[Vector3i] = []   # the gold gate that 5 stars open
var locked := {}              # Vector3i -> true: blocks that can't be mined (castle walls)
var paintings: Array = []     # home castle: [{pos (centre on the wall), normal, w, h}] in painting order
var summit := Vector3.ZERO    # home: the top of the mountain stairs
var lake := Vector3.ZERO      # home: the middle of the lake
var cave_rooms: Array = []    # home: centres of cave rooms (for tests / lanterns)
# drawing in chunks (the big home): one MultiMesh per (chunk, top-only?, block type)
var chunked := false
var CH := 32                  # chunk size (x and z): 32 at home; an open world is one chunk
const SPARE_CHUNK := 128
var ncx := 1
var ncz := 1
var band_y := 0               # blocks below this are the "deep" band (caves): only drawn when you're near
var edge_solid := false       # outside the grid counts as solid (no faces on the world's sides)
var touched := {}             # Vector3i -> true: cells that differ from the plain height-map ground
var chunk_nodes := {}         # chunk index -> [nodes]
var _meshes: Array = []       # per type: [cube, top-only quad]
var _mats: Array = []         # per type: material
var _vis_t := 0.0
var objectives: Array = []    # the star challenges (Mario 64 style missions): {id, name, hint, pos}
var red_spots: Array = []     # RED COINS: where the 8 red coins float
var dog_spot := Vector3.ZERO  # LOST DOG: where Dennis is lost
var dog_home := Vector3.ZERO  # ... and his doghouse
var bonus := false            # a painting's BONUS COURSE (see generate_bonus)
var painting := {}            # the first giant painting (kept for old code; see world_paintings)
var world_paintings: Array = []  # the 3 GIANT PAINTINGS in an open world: see _add_painting
var bonus_tops: Array = []    # BONUS COURSE: where you stand on each platform, start to star
var bonus_star := Vector3.ZERO
var bonus_kind := "sky"       # BONUS COURSE type: sky / slide / maze / boss (PAINT_KINDS)
var bonus_floor := 0.0        # fall below this (minus a bit) and it counts as a fall
var slide_path: Array = []    # SECRET SLIDE: the middle of the slide, top to bottom
var red_bonus: Array = []     # RED COIN MAZE: where the 8 red coins are
var maze_open: Dictionary = {}   # RED COIN MAZE: floor cells you can walk on (Vector2i -> true), for the test
var summit_spot := Vector3.ZERO   # the flat 9x9 top of the big mountain (set by _course_build), where KING BOMBO waits
var team_spots: Array = []    # TEAM POWER spots (TeamPower.build): {id, kind, base, use, chest, barrier, stairs}
var team_shrine := {}         # the TEAM SHRINE: {pos, pedestals}
var keep_out: Array = []      # [center, radius]: the challenges' space
# Mario 64-style course (see _course_heights / _course_build):
var mountain := Vector2.ZERO     # its centre (x, z)
var layout := 0                # which of the 8 open-world layouts (layout_of)
var ramp_s := {}                 # Vector2i -> 0..1: cells of the spiral path (0 = bottom, 1 = top)
var cannon_spot := Vector3.ZERO  # walk into the cannon to fly to the floating island
var island_spot := Vector3.ZERO  # standing spot in the middle of the floating island
var chomp_spot := Vector3.ZERO   # the Chompy's fenced corner
var slide := false               # Frosty Peaks: the inside lane of the mountain path is an ice slide
var landmark := Vector3.ZERO     # each world's own building (cabin, mansion, ship, pyramid room)
var _c_mx := 1.0                 # -1 when the world is mirrored
var _c_top := {}                 # Vector2i -> block: the top block of a column (paths, ponds, bridges)
var _c_bridge := {}              # Vector2i -> y: wooden bridge plank at this height (air below)
var _c_mount := {}               # Vector2i -> true: columns that belong to the mountain
var step_tops: Array = []     # SKY STEPS: where you stand on each step (for the test robot)
var tower_tops: Array = []    # TALL TOWER: the same for the stairs
var top_block := GRASS        # what the ground is made of here
var sub_block := DIRT


func idx(x: int, y: int, z: int) -> int:
	return x + sx * (y + sy * z)


func inside(x: int, y: int, z: int) -> bool:
	return x >= 0 and x < sx and y >= 0 and y < sy and z >= 0 and z < sz


func get_cell(x: int, y: int, z: int) -> int:
	if not inside(x, y, z):
		return AIR
	return cells[idx(x, y, z)]


func set_cell(x: int, y: int, z: int, t: int) -> void:
	if inside(x, y, z):
		cells[idx(x, y, z)] = t
		damage.erase(Vector3i(x, y, z))
		if is_home:
			touched[Vector3i(x, y, z)] = true
		if built:
			# only this block and its 6 neighbours can change how they look
			var c := Vector3i(x, y, z)
			_refresh(c)
			for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				_refresh(c + d)


func solid(x: int, y: int, z: int) -> bool:
	if x < 0 or x >= width:
		return y < sy + 6   # invisible walls at both ends of the level
	if open and (z < 0 or z >= sz):
		return y < sy + 6   # and all round an open world
	if y < 0 or y >= sy or z < 0 or z >= sz:
		return false
	return cells[idx(x, y, z)] != AIR


## First solid cell overlapping a box whose feet are at p (or null).
func box_hit(p: Vector3, hw: float, h: float):
	var x0 := floori(p.x - hw)
	var x1 := floori(p.x + hw - 0.0001)
	var y0 := floori(p.y)
	var y1 := floori(p.y + h - 0.0001)
	var z0 := floori(p.z - hw)
	var z1 := floori(p.z + hw - 0.0001)
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				if solid(x, y, z):
					return Vector3i(x, y, z)
	return null


## Height of the ground top under (x, z), searching down from y; -100 if it's a pit.
func ground_below(x: float, z: float, y: float) -> float:
	var cx := floori(x)
	var cz := floori(z)
	for cy in range(mini(floori(y), sy - 1), -1, -1):
		if solid(cx, cy, cz):
			return cy + 1.0
	return -100.0


# ------------------------------------------------------------------ building the level
func generate(w: String = "meadow") -> void:
	world = w
	if w in OPEN_WORLDS:
		generate_open(w)
		return
	if w != "meadow":
		_generate_world(w)
		return
	rng.seed = 2026
	cells.resize(LX * LY * LZ)
	cells.fill(AIR)
	heights.resize(LX)
	# ground height per column (top of the grass is at y = h)
	for x in LX:
		heights[x] = 5
	_hgt(22, 33, 6); _hgt(36, 43, 6)
	_hgt(62, 73, 8)
	_hgt(112, 117, 7)
	_hgt(122, 123, 6); _hgt(124, 125, 7); _hgt(126, 128, 8); _hgt(129, 130, 7); _hgt(131, 131, 6)
	var pits := [[44, 46], [94, 103], [141, 143]]
	for x in LX:
		var pit := false
		for p in pits:
			if x >= p[0] and x <= p[1]:
				pit = true
		if pit:
			continue
		var h: int = heights[x]
		for z in LZ:
			set_cell(x, 0, z, BEDROCK)
			for y in range(1, h):
				var t := STONE
				if y >= h - 2:
					t = DIRT
				if y == h - 1:
					t = GRASS
				if t == STONE or (x >= 62 and x <= 73 and y >= 3 and y < h - 1):
					t = _ore(x, y)
				set_cell(x, y, z, t)
	# the wall Blocky can mine through (Rocco can double jump over it)
	for y in range(6, 9):
		for z in range(3, LZ):
			set_cell(34, y, z, STONE)
			set_cell(35, y, z, IRON if y == 7 and z == 6 else STONE)
	# ? blocks and bricks to bonk
	for x in [50, 52, 54]:
		_row(x, 8, MYSTERY, 5, 7)
	for x in [51, 53]:
		_row(x, 8, BRICK, 5, 7)
	for x in [134, 136, 138]:
		_row(x, 8, BRICK if x == 136 else MYSTERY, 4, 8)
	_row(14, 8, MYSTERY, 5, 7)
	# floating brick platforms over the big pit
	for x in [96, 97, 100, 101]:
		_row(x, 5, BRICK, 4, 8)
	_row(170, 9, MYSTERY, 5, 7)
	# coins
	for i in 5:
		coin_spots.append(Vector3(16.5 + i * 1.2, 6.5, 6.5))
	for i in 4:
		coin_spots.append(Vector3(43.5 + i * 1.3, 7.3 + sin(i * 1.0) * 0.6, 6.5))
	for i in 6:
		coin_spots.append(Vector3(64.5 + i * 1.6, 9.5, 5.5 + (i % 2) * 2))
	for i in 8:
		coin_spots.append(Vector3(94.5 + i * 1.2, 7.5 + sin(i * 0.8) * 0.8, 6.5))
	for i in 6:
		coin_spots.append(Vector3(124.5 + i, 9.7 + (i % 3) * 0.3, 6.5))
	for i in 5:
		coin_spots.append(Vector3(145.5 + i * 1.3, 6.5, 4.5 + i))
	# who lives where
	for x in [40.0, 57.0, 70.0, 88.0, 106.0, 110.0, 119.0, 133.0, 147.0]:
		spawns.append({"kind": "grumbler", "pos": Vector3(x, heights[int(x)] + 0.01, 5.5 + rng.randf_range(0, 3))})
	for x in [79.0, 115.0, 128.0]:
		spawns.append({"kind": "skelly", "pos": Vector3(x, heights[int(x)] + 0.01, 6.5)})
	spawns.append({"kind": "kragjr", "pos": Vector3(176, 10, 6.5)})
	signs = [
		[Vector3(6.5, 5, 3.6), "Hi team!\nMove with the stick.\nJUMP twice for a\nDOUBLE JUMP!"],
		[Vector3(31.5, 6, 3.6), "Tall wall!\nSWAP to BLOCKY\nand MINE through it!"],
		[Vector3(48.5, 5, 3.6), "Bonk the ? blocks\nfrom below!"],
		[Vector3(61.0, 5, 3.6), "ORE HILL!\nMine iron, gold\nand DIAMONDS!"],
		[Vector3(89.0, 5, 3.6), "CHECKPOINT!"],
		[Vector3(152.0, 5, 3.6), "DANGER!\nKrag Jr. ahead!"],
	]
	_build_mesh_nodes()
	_scenery()
	rebuild()


# ------------------------------------------------------------------ the other worlds
## Builds a world from pieces that are known to be fun and beatable. The start, the
## checkpoint (x 86-96) and the Krag Jr. arena (x 150-200) are always flat, like 1-1.
func _generate_world(w: String) -> void:
	rng.seed = {"frost": 4242, "dunes": 9001}.get(w, 7)
	top_block = SNOW if w == "frost" else SAND
	sub_block = DIRT if w == "frost" else SANDSTONE
	var foe2 := "penguin" if w == "frost" else "scorpion"
	cells.resize(LX * LY * LZ)
	cells.fill(AIR)
	heights.resize(LX)
	heights.fill(5)
	var pits := []
	var tops := {}        # x -> special top block (ice)
	var extra := []       # [x, y, z0, z1, block] rows to add after the ground
	var foes := []        # [kind, x]
	var pieces := ["hill", "pit", "qblocks", "hill2", "special", "orehill", "pit", "wall", "special", "bigpit", "qblocks", "hill", "special", "pit", "hill2"]
	var x := 15
	var used_big := false
	for piece in pieces:
		if x > 140:
			break
		if x >= 73 and x < 98:   # keep the checkpoint flat
			x = 98
			continue
		var wdt := 0
		match piece:
			"hill":
				wdt = rng.randi_range(6, 9)
				_hgt(x, x + wdt - 1, 6)
				for i in 4:
					coin_spots.append(Vector3(x + 1.5 + i * 1.2, 7.6, 6.5))
				foes.append(["grumbler", x + wdt - 2])
			"hill2":
				wdt = 8
				_hgt(x, x + 1, 6)
				_hgt(x + 2, x + 5, 7)
				_hgt(x + 6, x + 7, 6)
				foes.append([foe2, x + 4])
			"pit":
				wdt = 3 + rng.randi_range(0, 1) * 2
				pits.append([x + 1, x + wdt - 2 if wdt > 3 else x + 2])
				for i in 3:
					coin_spots.append(Vector3(x + 0.8 + i * 1.0, 7.6 + sin(i * 1.4) * 0.5, 6.5))
			"bigpit":
				if used_big or x + 12 > 150:
					continue
				used_big = true
				wdt = 12
				pits.append([x + 1, x + 10])
				var plat := ICE if w == "frost" else SANDSTONE
				for px in [x + 3, x + 4, x + 7, x + 8]:
					extra.append([px, 5, 4, 8, plat])
				for i in 8:
					coin_spots.append(Vector3(x + 1.5 + i * 1.2, 7.5 + sin(i * 0.8) * 0.8, 6.5))
			"qblocks":
				wdt = 8
				for i in 3:
					extra.append([x + 2 + i * 2, 8, 5, 7, MYSTERY])
				extra.append([x + 3, 8, 5, 7, BRICK])
				foes.append([foe2, x + 6])
			"orehill":
				wdt = 10
				_hgt(x, x + 1, 6)
				_hgt(x + 2, x + 7, 8)
				_hgt(x + 8, x + 9, 6)
				for i in 4:
					coin_spots.append(Vector3(x + 2.5 + i * 1.5, 9.5, 5.5 + (i % 2) * 2))
				foes.append(["skelly", x + 5])
			"wall":
				wdt = 6
				for y in range(6, 9):
					extra.append([x + 3, y, 3, LZ - 1, STONE])
				foes.append(["grumbler", x + 1])
			"special":
				wdt = 10
				if w == "frost":   # a slippery ice field
					for i in range(x + 1, x + 9):
						tops[i] = ICE
					for i in 5:
						coin_spots.append(Vector3(x + 1.5 + i * 1.6, 6.5, 4.5 + i))
				else:              # sandstone pillars to hop over
					for px in [x + 2, x + 5, x + 8]:
						for y in [5, 6]:
							extra.append([px, y, 3, LZ - 1, SANDSTONE])
						coin_spots.append(Vector3(px + 0.5, 8.6, 6.5))
				foes.append([foe2, x + 6])
		x += wdt + rng.randi_range(1, 3)
	# the ground
	for cx in LX:
		var pit := false
		for p in pits:
			if cx >= p[0] and cx <= p[1]:
				pit = true
		if pit:
			continue
		var h: int = heights[cx]
		for z in LZ:
			set_cell(cx, 0, z, BEDROCK)
			for y in range(1, h):
				var t := STONE
				if y >= h - 2:
					t = sub_block
				if y == h - 1:
					t = tops.get(cx, top_block)
				if t == STONE:
					t = _ore(cx, y)
				set_cell(cx, y, z, t)
	for e in extra:
		for z in range(e[2], e[3] + 1):
			set_cell(e[0], e[1], z, e[4])
	_row(170, 9, MYSTERY, 5, 7)
	for i in 5:
		coin_spots.append(Vector3(145.5 + i * 1.3, 6.5, 4.5 + i))
	# a few more along the way
	for i in 5:
		foes.append([[foe2, "grumbler", foe2, "skelly", foe2][i], [27, 58, 104, 120, 137][i]])
	# who lives where (never on top of a pit or inside a block)
	for f in foes:
		var fx: int = clampi(f[1], 20, 148)
		if heights[fx] > 0 and get_cell(fx, heights[fx] - 1, 6) != AIR and get_cell(fx, heights[fx], 6) == AIR:
			spawns.append({"kind": f[0], "pos": Vector3(fx + 0.5, heights[fx] + 0.01, 5.5 + rng.randf_range(0, 2))})
	spawns.append({"kind": "kragjr", "pos": Vector3(176, 10, 6.5)})
	var hello: String = {"frost": "FROSTY PEAKS\nThe ice is slippery!\nWatch the penguins!",
		"dunes": "SUNSET DUNES\nHop the pillars!\nScorpions lunge!"}.get(w, "")
	signs = [[Vector3(6.5, 5, 3.6), hello], [Vector3(89.0, 5, 3.6), "CHECKPOINT!"],
		[Vector3(152.0, 5, 3.6), "DANGER!\nKrag Jr. ahead!"]]
	_build_mesh_nodes()
	_scenery()
	rebuild()


## The sky map has no ground of its own (the islands are separate).
func generate_empty() -> void:
	world = "map"
	cells.resize(LX * LY * LZ)
	cells.fill(AIR)
	heights.resize(LX)
	heights.fill(0)
	_build_mesh_nodes()
	rebuild()


## The home world: the flat build plot in the middle (the 96 x 96 home from before, so old
## builds stay put), rolling hills, a lake, a ring of mountains with a stairway to a summit,
## caves underground (a mine entrance by the plot and holes in the hillsides) full of ores,
## lanterns and a lava pool, and the painting castle in the north hills.
static var prof := {}   # timing of the home's parts (tests)


func _lap(name: String, t0: int) -> int:
	prof[name] = (Time.get_ticks_usec() - t0) / 1000.0
	return Time.get_ticks_usec()


func generate_home() -> void:
	var t0 := Time.get_ticks_usec()
	is_home = true
	open = true
	chunked = true
	edge_solid = true
	sx = HOME_SX
	sy = HOME_SY
	sz = HOME_SZ
	width = HOME_SX
	band_y = HOME_GY - 4
	touched = {}
	heights.resize(sx)
	heights.fill(HOME_GY)
	if _load_home_cache(cache_path):
		_lap("cache", t0)
		return
	var gy := HOME_GY
	var n := FastNoiseLite.new()
	n.seed = 77
	n.frequency = 0.022
	n.fractal_octaves = 3
	var mn := FastNoiseLite.new()
	mn.seed = 78
	mn.frequency = 0.03
	var old := Rect2(HOME_OLD.x, HOME_OLD.z, 96, 96)
	var flats := [[old, 10.0], [Rect2(CASTLE.position.x - 3, CASTLE.position.y - 2, CASTLE.size.x + 6, CASTLE.size.y + 8), 7.0],
		[Rect2(ARCADE_SPOT.position.x, ARCADE_SPOT.position.y, ARCADE_SPOT.size.x, ARCADE_SPOT.size.y), 6.0],
		[Rect2(WORKSHOP_SPOT.position.x, WORKSHOP_SPOT.position.y, WORKSHOP_SPOT.size.x, WORKSHOP_SPOT.size.y), 4.0],
		[Rect2(GARDEN_SPOT.position.x, GARDEN_SPOT.position.y, GARDEN_SPOT.size.x, GARDEN_SPOT.size.y), 4.0],
		[Rect2(BOSS_SPOT.position.x, BOSS_SPOT.position.y, BOSS_SPOT.size.x, BOSS_SPOT.size.y), 4.0],
		[Rect2(TROPHY_SPOT.position.x, TROPHY_SPOT.position.y, TROPHY_SPOT.size.x, TROPHY_SPOT.size.y), 3.0],
		[Rect2(MINE.x - 6, MINE.z - 6, 10, 12), 5.0]]
	lake = Vector3(64.5, gy - 1, 158.5)
	var stair_z := 128
	var stair_x0 := 146
	# ---- the height of every column
	hmap.resize(sx * sz)
	var tops := PackedByteArray()
	tops.resize(sx * sz)
	for z in sz:
		for x in sx:
			var h := gy + n.get_noise_2d(x, z) * 5.0
			var d := mini(mini(x, z), mini(sx - 1 - x, sz - 1 - z))
			h = lerpf(gy, h, clampf((d - 1) / 6.0, 0.0, 1.0))   # level with the land outside at the very edge
			if d < 34:   # the mountain ring (low again right at the edge)
				var tt := clampf((d - 3) / 31.0, 0.0, 1.0)
				var amp := 30.0 * (0.4 + 0.6 * (mn.get_noise_2d(x, z) + 1.0) * 0.5)
				h += amp * sin(tt * PI) * (1.0 if d >= 3 else 0.0)
			for f in flats:
				var r: Rect2 = f[0]
				var dd := maxf(maxf(r.position.x - x, x - r.end.x + 1), maxf(r.position.y - z, z - r.end.y + 1))
				if dd <= 0:
					h = gy
				elif dd < f[1]:
					h = lerpf(gy, h, dd / f[1])
			var ld := Vector2(x + 0.5 - lake.x, z + 0.5 - lake.z).length()
			var top := GRASS
			if ld < 9.0:
				h = gy - 1
				top = WATER
			elif ld < 11.0:
				h = gy
				top = SAND
			# the mountain stairs: a 3-wide stairway climbing east to the summit
			if z >= stair_z and z < stair_z + 3 and x >= stair_x0 and x < stair_x0 + 36:
				h = gy + (x - stair_x0) / 2
			var hi := clampi(int(round(h)), 6, sy - 4)
			if top == GRASS and hi - 1 >= 42:
				top = SNOW
			elif top == GRASS and hi - 1 >= 34:
				top = STONE
			hmap[x + z * sx] = hi
			tops[x + z * sx] = top
	t0 = _lap("heights", t0)
	summit = Vector3(stair_x0 + 36.5, hmap[stair_x0 + 35 + (stair_z + 1) * sx], stair_z + 1.5)
	# ---- fill the ground: an Image whose rows are the cell rows, filled with rectangles (fast)
	var img := Image.create(sx, sy * sz, false, Image.FORMAT_R8)
	img.fill(_lum(STONE))
	for z in sz:
		img.fill_rect(Rect2i(0, sy * z, sx, 1), _lum(BEDROCK))
		for x in sx:
			var h := hmap[x + z * sx]
			var top: int = tops[x + z * sx]
			img.fill_rect(Rect2i(x, sy * z + h, 1, sy - h), _lum(AIR))
			img.set_pixel(x, sy * z + h - 1, _lum(top))
			var sub := DIRT if top == GRASS else (SAND if top in [WATER, SAND] else STONE)
			if top == SNOW:
				sub = STONE
			img.fill_rect(Rect2i(x, sy * z + h - 3, 1, 2), _lum(sub))
	cells = img.get_data()
	t0 = _lap("fill", t0)
	rng.seed = 77
	_home_old_trees()
	_home_ores()
	t0 = _lap("ores", t0)
	_home_caves()
	t0 = _lap("caves", t0)
	_home_trees(n)
	_castle_home()
	t0 = _lap("trees+castle", t0)
	# the summit: a little platform with a diamond prize
	var sp := Vector3i(int(summit.x), int(summit.y), int(summit.z))
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			_put(sp.x + dx, sp.y - 1, sp.z + dz, STONE_BRICK)
			for y in range(sp.y, sp.y + 4):
				_put(sp.x + dx, y, sp.z + dz, AIR)
	_put(sp.x + 2, sp.y, sp.z + 2, DIAMOND_BLOCK)
	_put(sp.x + 2, sp.y, sp.z - 2, GOLD_BLOCK)
	signs = [[Vector3(HOME_OX + 3.5, gy, HOME_OZ + 3.6), "HOME SWEET HOME\nBUILD and DECOR\nto make it yours!"],
		[Vector3(HOME_OX + 37.5, gy, HOME_OZ + 3.6), "ROCKET\nFly to\nthe worlds!"],
		[Vector3(MINE.x + 2.5, MINE_Y, MINE.z + 3.6), "THE MINE\nCaves and ores!\nDig with BUILD"],
		[Vector3(CASTLE.position.x + CASTLE.size.x * 0.5 + 4.5, gy, CASTLE.end.y + 2.6), "PAINTING CASTLE\nJump into a painting\nto visit a world!"],
		[Vector3(stair_x0 - 1.5, gy, stair_z - 0.6), "MOUNTAIN\nClimb the stairs\nto the summit!"],
		[summit + Vector3(-1.5, 0, -1.5), "THE SUMMIT!\nYou made it!"]]
	_build_mesh_nodes()
	_home_scenery()
	t0 = _lap("scenery", t0)
	rebuild()
	t0 = _lap("rebuild", t0)



# ------------------------------------------------------------------ the baked home
## The home's starting world is the same every time, so the app build bakes it once
## (tools/bake_home.gd, run by CI before export) and the game loads it in a blink instead
## of making it again. Without the file (tests, editor runs) the home is made as normal.
const HOME_CACHE := "res://data/home_cache.bin"
const HOME_CACHE_V := 15
static var cache_path := HOME_CACHE   # tests point this somewhere else


func save_home_cache(path: String) -> bool:
	var lists := {}
	var bufs := {}
	for k in slots.size():
		var arr: Array = slots[k]
		if arr.is_empty() or mm_nodes[k] == null:
			continue
		var ids := PackedInt32Array()
		ids.resize(arr.size())
		for i in arr.size():
			var c: Vector3i = arr[i]
			ids[i] = c.x + sx * (c.y + sy * c.z)
		lists[k] = ids
		bufs[k] = mm_nodes[k].multimesh.buffer
	var tch := PackedInt32Array()
	for c in touched:
		tch.append(c.x + sx * (c.y + sy * c.z))
	var lck := PackedInt32Array()
	for c in locked:
		lck.append(c.x + sx * (c.y + sy * c.z))
	var d := {"v": HOME_CACHE_V, "size": [sx, sy, sz], "cells": cells, "hmap": hmap, "touched": tch, "locked": lck,
		"lists": lists, "buffers": bufs, "paintings": paintings, "summit": summit, "lake": lake,
		"cave_rooms": cave_rooms, "signs": signs, "mine_y": MINE_Y}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	f.store_var(d)
	f.close()
	return true


## Loads the baked home (true) or says it can't (false: make it instead).
func _load_home_cache(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	var d = f.get_var()
	f.close()
	if not (d is Dictionary) or int(d.get("v", 0)) != HOME_CACHE_V or d.get("size", []) != [sx, sy, sz]:
		return false
	cells = d.cells
	hmap = d.hmap
	if cells.size() != sx * sy * sz or hmap.size() != sx * sz:
		return false
	var row := sx * sy
	touched = {}
	for i in (d.touched as PackedInt32Array):
		touched[Vector3i(i % sx, (i / sx) % sy, i / row)] = true
	locked = {}
	for i in (d.locked as PackedInt32Array):
		locked[Vector3i(i % sx, (i / sx) % sy, i / row)] = true
	paintings = d.paintings
	summit = d.summit
	lake = d.lake
	cave_rooms = d.cave_rooms
	signs = d.signs
	MINE_Y = d.mine_y
	_build_mesh_nodes()
	_home_scenery()
	built = true
	slot_of.clear()
	slots.clear()
	slots.resize(mm_nodes.size())
	for k in slots.size():
		slots[k] = []
	var lists: Dictionary = d.lists
	var bufs: Dictionary = d.buffers
	for k in lists:
		var ids: PackedInt32Array = lists[k]
		var pts := []
		pts.resize(ids.size())
		for j in ids.size():
			var i := ids[j]
			var c := Vector3i(i % sx, (i / sx) % sy, i / row)
			pts[j] = c
			slot_of[c] = Vector2i(k, j)
		var mm := _node(k).multimesh
		var b: PackedFloat32Array = bufs[k]
		mm.instance_count = b.size() / 16
		mm.buffer = b
		mm.visible_instance_count = pts.size()
		slots[k] = pts
	return true


## A block type as a colour the Image can store exactly (see generate_home).
static func _lum(t: int) -> Color:
	return Color((t + 0.25) / 255.0, 0, 0)


## Writes a cell during generation and remembers it differs from the plain ground.
func _put(x: int, y: int, z: int, t: int) -> void:
	if x < 0 or y < 1 or z < 0 or x >= sx or y >= sy or z >= sz:
		return
	cells[x + sx * (y + sy * z)] = t
	touched[Vector3i(x, y, z)] = true


## The trees of the old 96 x 96 home, in the same places (old saves chopped some of them).
func _home_old_trees() -> void:
	var o := HOME_OLD
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 400:
		tries += 1
		var tx := rng.randi_range(4, 91)
		var tz := rng.randi_range(4, 91)
		if tx > 26 - 6 and tx < 26 + HOME_W + 6 and tz > 44 - 8 and tz < 44 + 18:
			continue
		if get_cell(o.x + tx, HOME_GY, o.z + tz) != AIR or get_cell(o.x + tx + 2, HOME_GY + 1, o.z + tz) != AIR \
				or get_cell(o.x + tx - 2, HOME_GY + 1, o.z + tz) != AIR or get_cell(o.x + tx, HOME_GY + 1, o.z + tz + 2) != AIR \
				or get_cell(o.x + tx, HOME_GY + 1, o.z + tz - 2) != AIR:
			continue
		_tree_at(o.x + tx, o.z + tz, HOME_GY)
		placed += 1


func _tree_at(x: int, z: int, base: int, extra := 0) -> void:
	var h := rng.randi_range(4, 6) + extra
	for y in range(base, base + h):
		_put(x, y, z, LOG)
	var top := base + h
	for dy in range(-2, 2):
		var r := 2 if dy < 0 else 1
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if absi(dx) == r and absi(dz) == r and (dy == 1 or rng.randf() < 0.5):
					continue
				if inside(x + dx, top + dy, z + dz) and get_cell(x + dx, top + dy, z + dz) == AIR:
					_put(x + dx, top + dy, z + dz, LEAVES)


## Forests on the hills around the plot (none on the plot, the castle or the stairs).
func _home_trees(n: FastNoiseLite) -> void:
	var placed := 0
	for i in 900:
		if placed >= 110:
			break
		var x := rng.randi_range(4, sx - 5)
		var z := rng.randi_range(4, sz - 5)
		if _keep_clear(x, z, 3):
			continue
		if n.get_noise_2d(x * 2.0 + 500, z * 2.0) < 0.05:
			continue   # forests grow in patches
		var g := hmap[x + z * sx]
		if g > 40 or get_cell(x, g - 1, z) != GRASS or get_cell(x, g, z) != AIR:
			continue
		var ok := true
		for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			if get_cell(x + d.x, g + 2, z + d.y) != AIR:
				ok = false
		if ok:
			_tree_at(x, z, g, 1 if rng.randf() < 0.3 else 0)
			placed += 1


## Places that must stay as they are: the old plot, the castle, the arcade spot, the mine
## entrance, the lake and the mountain stairs.
func _keep_clear(x: int, z: int, m: int) -> bool:
	for r in [Rect2i(HOME_OLD.x, HOME_OLD.z, 96, 96), Rect2i(CASTLE.position - Vector2i(3, 2), CASTLE.size + Vector2i(6, 8)),
			ARCADE_SPOT, WORKSHOP_SPOT, GARDEN_SPOT, BOSS_SPOT, TROPHY_SPOT, Rect2i(MINE.x - 8, MINE.z - 6, 14, 12), Rect2i(144, 125, 44, 9)]:
		if x >= r.position.x - m and x < r.end.x + m and z >= r.position.y - m and z < r.end.y + m:
			return true
	return Vector2(x - lake.x, z - lake.z).length() < 12 + m


## Ore veins in the stone: iron everywhere, gold deeper, diamonds near the bottom.
func _home_ores() -> void:
	for i in 1400:
		var x := rng.randi_range(2, sx - 3)
		var z := rng.randi_range(2, sz - 3)
		var y := rng.randi_range(1, HOME_GY - 5)
		var t := IRON
		var r := rng.randf()
		if y < 8 and r < 0.3:
			t = DIAMOND
		elif y < 14 and r < 0.45:
			t = GOLD
		elif y < 12 and r > 0.88:   # gems, deep down
			t = RUBY
		elif y < 10 and r > 0.83 and r < 0.88:   # blue sapphires, deeper still
			t = SAPPHIRE
		elif y < 16 and r > 0.78 and r < 0.88:   # purple amethysts, fairly deep
			t = AMETHYST
		elif r > 0.9:
			t = EMERALD
		var c := Vector3i(x, y, z)
		for k in rng.randi_range(2, 5):
			if get_cell(c.x, c.y, c.z) == STONE:
				cells[idx(c.x, c.y, c.z)] = t   # same solidity: no need to remember it
			c += [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)][rng.randi() % 6]


## Caves: a mine entrance by the plot sloping down to a big room, tunnels winding off
## from it, more tunnels deep down, and a few that come out in the hillsides.
func _home_caves() -> void:
	cave_rooms = []
	# the mine: a 3-wide tunnel going down to the west, framed with logs and planks
	var mx := MINE.x
	var mz := MINE.z
	var g := hmap[mx + mz * sx]
	MINE_Y = g
	var y := g
	var x := mx
	var step := 0
	while y > 8:
		for dz in range(-1, 2):
			for dy in range(0, 4):
				_carve_cell(x, y + dy, mz + dz)
			_put(x, y - 1, mz + dz, PLANKS)
		if step % 6 == 0:
			_put(x, y + 3, mz - 2, LANTERN)
		x -= 1
		step += 1
		if step % 2 == 0:
			y -= 1
	# the entrance frame
	for dy in range(0, 4):
		_put(mx + 1, g + dy, mz - 2, LOG)
		_put(mx + 1, g + dy, mz + 2, LOG)
	for dz in range(-2, 3):
		_put(mx + 1, g + 4, mz + dz, PLANKS)
	var room := Vector3(x - 3, y + 2, mz)
	_room(room, 5.0)
	_put(int(room.x), int(room.y) + 4, int(room.z), LANTERN)
	# tunnels winding off from the mine room, and others deep down
	for i in 5:
		_worm(room, Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU), 60, 1.4, 2.2, 4, HOME_GY - 7)
	for i in 12:
		var p := Vector3(rng.randf_range(12, sx - 12), rng.randf_range(5, HOME_GY - 8), rng.randf_range(12, sz - 12))
		_worm(p, Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU), 55, 1.3, 2.3, 3, HOME_GY - 7)
	# holes in the hillsides that lead down into the caves
	var made := 0
	for i in 300:
		if made >= 5:
			break
		var hx := rng.randi_range(20, sx - 21)
		var hz := rng.randi_range(20, sz - 21)
		var hg := hmap[hx + hz * sx]
		if hg < HOME_GY + 6 or hg > HOME_GY + 16 or _keep_clear(hx, hz, 6):
			continue
		var to := Vector3(sx * 0.5, 8, sz * 0.5) - Vector3(hx, hg, hz)
		_worm(Vector3(hx, hg - 1, hz), to.normalized(), 40, 1.5, 2.1, 3, sy - 3, true)
		made += 1
	# a lava pool at the bottom of a deep cave room
	var lava_room := Vector3(sx * 0.5 + 30, 6, sz * 0.5 - 40)
	_room(lava_room, 4.0)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			# (the pool is the room's floor: under open air, whatever the tunnels did)
			if get_cell(int(lava_room.x) + dx, int(lava_room.y) - 2, int(lava_room.z) + dz) == AIR:
				_put(int(lava_room.x) + dx, int(lava_room.y) - 3, int(lava_room.z) + dz, LAVA)


var MINE_Y := HOME_GY   # the ground height at the mine entrance (set when the home is made)


func _carve_cell(x: int, y: int, z: int) -> void:
	if x < 1 or z < 1 or x >= sx - 1 or z >= sz - 1 or y < 1 or y >= sy:
		return
	if get_cell(x, y, z) != AIR:
		_put(x, y, z, AIR)


func _room(c: Vector3, r: float) -> void:
	cave_rooms.append(c)
	for dx in range(-ceili(r), ceili(r) + 1):
		for dy in range(-ceili(r * 0.6), ceili(r * 0.6) + 1):
			for dz in range(-ceili(r), ceili(r) + 1):
				if Vector3(dx, dy / 0.6, dz).length() <= r:
					_carve_cell(int(c.x) + dx, int(c.y) + dy, int(c.z) + dz)


## A wiggly tunnel. Under the build plot it stays well below the grass.
func _worm(p: Vector3, dir: Vector3, steps: int, r0: float, r1: float, ymin: int, ymax: int, from_surface := false) -> void:
	for s in steps:
		var r := rng.randf_range(r0, r1)
		var top := ymax
		if not from_surface and _keep_clear(int(p.x), int(p.z), 2):
			top = mini(ymax, HOME_GY - 7)
		var ir := ceili(r)
		for dx in range(-ir, ir + 1):
			for dy in range(-ir, ir + 1):
				for dz in range(-ir, ir + 1):
					if dx * dx + dy * dy + dz * dz <= r * r:
						var cy := int(p.y) + dy
						if cy <= top + ir:
							_carve_cell(int(p.x) + dx, cy, int(p.z) + dz)
		if s % 9 == 4:   # a lantern on the wall now and then
			var side := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
			for k in range(ir, ir + 4):
				var q := p + side * k
				if get_cell(int(q.x), int(p.y), int(q.z)) != AIR:
					_put(int(q.x), int(p.y), int(q.z), LANTERN)
					break
		dir = (dir + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.25, 0.25), rng.randf_range(-0.5, 0.5))).normalized()
		if from_surface and s < 12:
			dir.y = -0.45   # go down into the hill first
		p += dir * r * 0.8
		p.x = clampf(p.x, 4, sx - 5)
		p.z = clampf(p.z, 4, sz - 5)
		if p.y < ymin or (p.y > ymax and not from_surface):
			dir.y = -dir.y
			p.y = clampf(p.y, ymin, ymax)


## The painting castle: stone walls, red towers, a carpet down the middle and a painting
## for every world on the walls inside (HomeBase dresses them; see `paintings`).
func _castle_home() -> void:
	var gy := HOME_GY
	var x0 := CASTLE.position.x
	var z0 := CASTLE.position.y
	var x1 := CASTLE.end.x - 1
	var z1 := CASTLE.end.y - 1
	var hgt := 9
	var door := (x0 + x1) / 2
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var wall := x == x0 or x == x1 or z == z0 or z == z1
			_lock(x, gy - 1, z, STONE_BRICK if not (x == door or x == door - 1 or x == door + 1) or z == z0 else WOOL_RED)
			for y in range(gy, gy + hgt + 1):
				if wall:
					var t := STONE_BRICK
					if z == z1 and absi(x - door) <= 2 and y < gy + 5:
						t = AIR   # the door
					elif z == z1 and absi(x - door) == 3 and y < gy + 6:
						t = GOLD_BLOCK
					elif y == gy + hgt and (x + z) % 2 == 1:
						t = AIR   # battlements
					elif (x == x0 or x == x1) and y == gy + 6 and (z - z0) % 4 == 2:
						t = WINDOW
					if t == AIR:
						_put(x, y, z, AIR)
					else:
						_lock(x, y, z, t)
				else:
					_put(x, y, z, AIR)
			if not (x == x0 or x == x1 or z == z0 or z == z1):
				_lock(x, gy + hgt - 1, z, STONE_BRICK if (x + z) % 3 else WINDOW)   # the ceiling (with skylights)
	# towers at the front corners with red pointy roofs
	for cx in [x0, x1]:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				for y in range(gy, gy + hgt + 4):
					if absi(dx) == 2 or absi(dz) == 2:
						_lock(cx + dx, y, z1 + dz, STONE_BRICK)
				for k in 4:
					if absi(dx) <= 2 - k / 2 and absi(dz) <= 2 - k / 2:
						_lock(cx + dx, gy + hgt + 4 + k, z1 + dz, WOOL_RED)
	# paintings: on the back wall and both side walls, facing in
	paintings = []
	var slots_b := []
	var xs := x0 + 3   # (paintings are 3 blocks wide: one every 4 blocks)
	while xs <= x1 - 4:
		slots_b.append(xs)
		xs += 4
	for xx in slots_b:
		paintings.append({"pos": Vector3(xx + 0.5, gy + 3.2, z0 + 1.02), "normal": Vector3(0, 0, 1)})
	var zz := z0 + 3
	while zz <= z1 - 4:
		paintings.append({"pos": Vector3(x0 + 1.02, gy + 3.2, zz + 0.5), "normal": Vector3(1, 0, 0)})
		paintings.append({"pos": Vector3(x1 - 0.02, gy + 3.2, zz + 0.5), "normal": Vector3(-1, 0, 0)})
		zz += 4
	# more worlds than wall spots: the front wall too, either side of the door (inside, facing in)
	var xf := x0 + 3
	while paintings.size() < Worlds.ORDER.size() + 2 and xf <= x1 - 4:
		if absi(xf - door) >= 6:
			paintings.append({"pos": Vector3(xf + 0.5, gy + 3.2, z1 - 0.02), "normal": Vector3(0, 0, -1)})
		xf += 4
	# ... and a GALLERY WALL across the middle of the hall (a gap in the middle for the carpet),
	# with paintings on both sides
	# (more of them, nearer the back and nearer the door, when there are still more worlds: up to 4,
	# evenly spaced with 4 free rows between them and the back and front walls)
	var mid_z := (z0 + z1) / 2
	var gallery_z: Array = [mid_z - 2, mid_z + 3, mid_z - 7, mid_z + 8]
	for zm: int in gallery_z:
		if paintings.size() >= Worlds.ORDER.size() + 2:
			break
		for seg: Array in [[x0 + 4, door - 4], [door + 4, x1 - 4]]:
			for x in range(int(seg[0]), int(seg[1]) + 1):
				for y in range(gy, gy + 6):
					_lock(x, y, zm, STONE_BRICK if y < gy + 5 else GOLD_BLOCK)
		for side in [1, -1]:
			for seg0: int in [x0 + 4, door + 4]:
				for k in 2:
					if paintings.size() < Worlds.ORDER.size() + 2:
						paintings.append({"pos": Vector3(seg0 + 2.0 + k * 4, gy + 3.2, zm + (1.02 if side > 0 else -0.02)), "normal": Vector3(0, 0, side)})
	# ... and then a second row high up on the back wall (it has no windows)
	for xx in slots_b:
		if paintings.size() < Worlds.ORDER.size() + 2:
			paintings.append({"pos": Vector3(xx + 0.5, gy + 6.2, z0 + 1.02), "normal": Vector3(0, 0, 1)})
	# ... and high up on the front wall, either side of the door
	var xh := x0 + 3
	while paintings.size() < Worlds.ORDER.size() + 2 and xh <= x1 - 4:
		if absi(xh - door) >= 6:
			paintings.append({"pos": Vector3(xh + 0.5, gy + 6.2, z1 - 0.02), "normal": Vector3(0, 0, -1)})
		xh += 4
	# ... and when even that's full, the gallery walls grow taller with a high row on both sides
	for zm: int in gallery_z:
		if paintings.size() >= Worlds.ORDER.size() + 2:
			break
		for seg: Array in [[x0 + 4, door - 4], [door + 4, x1 - 4]]:
			for x in range(int(seg[0]), int(seg[1]) + 1):
				for y in range(gy + 5, gy + 8):
					_lock(x, y, zm, STONE_BRICK if y < gy + 7 else GOLD_BLOCK)
		for side in [1, -1]:
			for seg0: int in [x0 + 4, door + 4]:
				for k in 2:
					if paintings.size() < Worlds.ORDER.size() + 2:
						paintings.append({"pos": Vector3(seg0 + 2.0 + k * 4, gy + 6.2, zm + (1.02 if side > 0 else -0.02)), "normal": Vector3(0, 0, side)})
	# ... and then a high row on both side walls, in between the windows
	var zh := z0 + 4
	while paintings.size() < Worlds.ORDER.size() + 2 and zh <= z1 - 4:
		paintings.append({"pos": Vector3(x0 + 1.02, gy + 6.2, zh + 0.5), "normal": Vector3(1, 0, 0)})
		if paintings.size() < Worlds.ORDER.size() + 2:
			paintings.append({"pos": Vector3(x1 - 0.02, gy + 6.2, zh + 0.5), "normal": Vector3(-1, 0, 0)})
		zh += 4


func _lock(x: int, y: int, z: int, t: int) -> void:
	_put(x, y, z, t)
	locked[Vector3i(x, y, z)] = true


## A Minecraft-style tree: a log trunk with a blob of leaves.
func _block_tree(x: int, z: int, base := 5, snowy := false, extra := 0) -> void:
	var h := rng.randi_range(4, 6) + extra
	for y in range(base, base + h):
		cells[idx(x, y, z)] = LOG
	var top := base + h
	for dy in range(-2, 2):
		var r := 2 if dy < 0 else 1
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if absi(dx) == r and absi(dz) == r and (dy == 1 or rng.randf() < 0.5):
					continue
				if inside(x + dx, top + dy, z + dz) and cells[idx(x + dx, top + dy, z + dz)] == AIR:
					cells[idx(x + dx, top + dy, z + dz)] = SNOW if snowy and dy == 1 else LEAVES


## Clouds in this world's colour (Worlds.INFO "cloud"; white if not set).
func _tint_cloud(cl: Node3D) -> void:
	var tc := Color.WHITE if is_home else Color(String(Worlds.info(world).get("cloud", "ffffff")))
	if tc == Color.WHITE:
		return
	if cl is Sprite3D:
		cl.modulate = tc
		return
	if _cloud_mat == null:
		_cloud_mat = Toys.mat(tc)
	for ch in cl.find_children("*", "MeshInstance3D", true, false):
		(ch as MeshInstance3D).material_override = _cloud_mat


var _cloud_mat: Material


## Cloud Castle: a sea of clouds far below and around the floating islands.
func _sky_clouds() -> void:
	var c := Vector3(sx * 0.5, 0, sz * 0.5)
	for i in 60:
		var p := c + Vector3(rng.randf_range(-130, 130), rng.randf_range(-16, -4), rng.randf_range(-130, 130))
		var cl := prop("cloud", p, rng.randf_range(8, 16))
		if cl is Sprite3D:
			cl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tint_cloud(cl)
	for i in 20:
		var cl := prop("cloud", c + Vector3(rng.randf_range(-120, 120), rng.randf_range(22, 34), rng.randf_range(-120, 120)), rng.randf_range(4, 8))
		if cl is Sprite3D:
			cl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tint_cloud(cl)


## Around the home: grass going off to the hills, trees, far hills and clouds.
func _home_scenery(ground_tex := "grass_top", trees: Array = ["tree_a", "tree_b", "tree_c"], hills: Array = ["hill_a", "hill_b", "hill_c"]) -> void:
	if ground_tex == "":   # up in the sky: no ground around, just clouds below
		_sky_clouds()
		for sg in signs:
			_sign(sg)
		return
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/t_%s.png" % ground_tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(1, 1, 1)
	m.roughness = 1.0
	var far := 160.0
	# four flat strips around the plot (not under it, so digging never shows them)
	for r in [Rect2(-far, -far, sx + far * 2, far), Rect2(-far, sz, sx + far * 2, far), Rect2(-far, 0, far, sz), Rect2(sx, 0, far, sz)]:
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = r.size
		q.mesh = pm
		q.material_override = m
		q.position = Vector3(r.position.x + r.size.x * 0.5, float(HOME_GY) if is_home else 5.0, r.position.y + r.size.y * 0.5)
		add_child(q)
	# a ring of trees just outside the edge, so the edge looks like a forest
	var a := 0.0
	for side in (4 if trees.size() > 0 else 0):
		var t := -2.0
		while t < float(sx) + 2:
			var p: Vector3
			var out := rng.randf_range(1.6, 4.5)
			var gy := HOME_GY if is_home else 5
			match side:
				0: p = Vector3(t, gy, -out)
				1: p = Vector3(t, gy, sz + out)
				2: p = Vector3(-out, gy, t)
				_: p = Vector3(sx + out, gy, t)
			prop(trees[rng.randi() % trees.size()], p, rng.randf_range(3.6, 5.0), false, rng.randf() < 0.5)
			t += rng.randf_range(3.2, 5.5)
	var c := Vector3(sx * 0.5, 0, sz * 0.5)
	while a < TAU:
		var d := rng.randf_range(100, 130)
		var hs: Node3D
		if is_home:   # big snowy mountains far away all round
			d = rng.randf_range(135, 175)
			hs = prop(["hill_snow", "hill_c", "hill_snow", "hill_b"][rng.randi() % 4], c + Vector3(cos(a) * d, HOME_GY - 4, sin(a) * d), rng.randf_range(34, 52))
		else:
			hs = prop(hills[rng.randi() % hills.size()], c + Vector3(cos(a) * d, 2.5, sin(a) * d), rng.randf_range(16, 26))
		if hs is Sprite3D:
			hs.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		a += rng.randf_range(0.18, 0.3)
	for i in 30:
		var cy := rng.randf_range(24, 34) + (HOME_GY + 22 if is_home else 0)
		var cl := prop("cloud", c + Vector3(rng.randf_range(-110, 110), cy, rng.randf_range(-110, 110)), rng.randf_range(4, 8))
		if cl is Sprite3D:
			cl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_tint_cloud(cl)
	for sg in signs:
		_sign(sg)


# ------------------------------------------------------------------ open worlds
const OPEN_WORLDS := ["meadow", "frost", "dunes", "swamp", "moon", "lava", "candy", "beach", "jungle", "cloud", "toys", "crystal", "wonder", "bombs", "fort", "volcano", "giant", "city", "pirate", "dino", "spooky", "disco", "circus", "sports", "west", "factory", "hive", "clock", "festival", "splash", "train", "knight", "pinball", "rink", "games", "playground", "bath", "funhouse", "ninja", "windy", "junk", "farm", "wizard", "safari", "reef", "dream", "party", "shroom", "icecream", "artpark", "alien", "pizza", "pyramid", "dragon", "herocity", "robolab", "skatepark", "trucks", "gooey", "studio", "firestation", "construction", "treehouse", "bakery", "unicorn", "puppy", "police", "raceway", "campsite", "northpole", "library", "magicshow", "themepark", "subbay", "spacestation", "pixelpark", "chocofactory", "rainbowhills", "nightforest", "kittytown", "airport", "gumland", "frogpond", "breakfast", "market", "school", "bombfactory", "pipeland", "laundry", "rainyday", "minigolf", "snowfort", "pollenpark", "tiki", "diner", "noodle", "potty", "lighthouse", "taco", "popcornpalace", "bouncycastle"]
const OPEN_S := 96
const STAR_COINS := 40        # coins to collect for the COIN HUNT star


## Who wanders about in each open world (picked in turn). New worlds: add a line here.
const FOES_BY_WORLD := {
	"meadow": ["grumbler", "buzzer", "hopper", "grumbler", "bomber", "skelly", "spiky", "buzzer"],
	"frost": ["penguin", "roller", "boohoo", "penguin", "bomber", "skelly", "spiky", "roller"],
	"dunes": ["scorpion", "mummy", "cactusman", "scorpion", "bomber", "skelly", "spiky", "mummy"],
	"lava": ["bomber", "spiky", "skelly", "grumbler", "bomber", "cactusman", "spiky", "buzzer"],
	"candy": ["hopper", "buzzer", "grumbler", "boohoo", "hopper", "spiky", "bomber", "buzzer"],
	"beach": ["scorpion", "hopper", "buzzer", "scorpion", "spiky", "grumbler", "penguin", "hopper"],
	"jungle": ["hopper", "buzzer", "grumbler", "skelly", "hopper", "spiky", "bomber", "buzzer"],
	"cloud": ["buzzer", "boohoo", "skelly", "buzzer", "spiky", "grumbler", "boohoo", "bomber"],
	"toys": ["roller", "hopper", "bomber", "grumbler", "buzzer", "roller", "spiky", "hopper"],
	"wonder": ["hopper", "buzzer", "bomber", "boohoo", "hopper", "roller", "spiky", "grumbler"],
	"bombs": ["bluebomb", "grumbler", "bluebomb", "chompy", "bluebomb", "buzzer", "bluebomb", "bomber"],
	"fort": ["slabby", "grumbler", "slabby", "skelly", "slabby", "spiky", "slabby", "roller"],
	"volcano": ["bumpo", "spiky", "bumpo", "bomber", "bumpo", "skelly", "bumpo", "buzzer"],
	"giant": ["grumbler", "hopper", "grumbler", "spiky", "buzzer", "grumbler", "hopper", "bomber"],
	"city": ["roller", "bomber", "buzzer", "skelly", "roller", "spiky", "grumbler", "bomber"],
	"pirate": ["scorpion", "bomber", "hopper", "skelly", "buzzer", "bomber", "spiky", "skelly"],
	"dino": ["hopper", "scorpion", "grumbler", "buzzer", "spiky", "hopper", "bomber", "grumbler"],
	"spooky": ["boohoo", "skelly", "buzzer", "boohoo", "bomber", "skelly", "spiky", "boohoo"],
	"disco": ["hopper", "roller", "buzzer", "hopper", "bomber", "roller", "spiky", "grumbler"],
	"circus": ["hopper", "roller", "grumbler", "hopper", "bomber", "buzzer", "roller", "spiky"],
	"sports": ["grumbler", "hopper", "roller", "grumbler", "spiky", "hopper", "buzzer", "grumbler"],
	"west": ["scorpion", "cactusman", "roller", "scorpion", "skelly", "cactusman", "buzzer", "spiky"],
	"factory": ["roller", "spiky", "buzzer", "roller", "grumbler", "spiky", "buzzer", "hopper"],
	"hive": ["buzzer", "grumbler", "hopper", "buzzer", "grumbler", "spiky", "buzzer", "hopper"],
	"clock": ["roller", "hopper", "grumbler", "spiky", "roller", "buzzer", "grumbler", "hopper"],
	"festival": ["grumbler", "hopper", "buzzer", "grumbler", "roller", "hopper", "spiky", "grumbler"],
	"splash": ["hopper", "penguin", "buzzer", "grumbler", "hopper", "spiky", "penguin", "grumbler"],
	"train": ["grumbler", "roller", "hopper", "grumbler", "spiky", "roller", "buzzer", "grumbler"],
	"knight": ["grumbler", "skelly", "spiky", "grumbler", "hopper", "skelly", "roller", "grumbler"],
	"pinball": ["roller", "hopper", "roller", "buzzer", "spiky", "roller", "hopper", "grumbler"],
	"rink": ["penguin", "roller", "penguin", "hopper", "spiky", "penguin", "skelly", "roller"],
	"games": ["roller", "grumbler", "hopper", "roller", "spiky", "grumbler", "skelly", "hopper"],
	"playground": ["grumbler", "hopper", "grumbler", "roller", "hopper", "spiky", "grumbler", "skelly"],
	"bath": ["hopper", "roller", "grumbler", "hopper", "spiky", "roller", "skelly", "grumbler"],
	"funhouse": ["roller", "hopper", "grumbler", "roller", "spiky", "hopper", "skelly", "roller"],
	"ninja": ["hopper", "grumbler", "skelly", "hopper", "spiky", "roller", "skelly", "grumbler"],
	"windy": ["grumbler", "hopper", "roller", "grumbler", "spiky", "hopper", "skelly", "roller"],
	"junk": ["roller", "grumbler", "spiky", "roller", "hopper", "skelly", "grumbler", "spiky"],
	"farm": ["hopper", "grumbler", "roller", "hopper", "spiky", "grumbler", "skelly", "hopper"],
	"wizard": ["skelly", "hopper", "grumbler", "skelly", "spiky", "roller", "hopper", "skelly"],
	"safari": ["roller", "hopper", "grumbler", "roller", "spiky", "hopper", "grumbler", "skelly"],
	"reef": ["hopper", "roller", "spiky", "hopper", "grumbler", "roller", "hopper", "spiky"],
	"dream": ["skelly", "hopper", "roller", "skelly", "grumbler", "hopper", "skelly", "spiky"],
	"party": ["hopper", "grumbler", "roller", "hopper", "spiky", "grumbler", "hopper", "roller"],
	"shroom": ["grumbler", "hopper", "skelly", "roller", "grumbler", "spiky", "hopper", "skelly"],
	"icecream": ["hopper", "roller", "spiky", "hopper", "grumbler", "roller", "hopper", "spiky"],
	"artpark": ["grumbler", "roller", "hopper", "grumbler", "spiky", "roller", "grumbler", "hopper"],
	"alien": ["hopper", "spiky", "roller", "hopper", "grumbler", "spiky", "hopper", "roller"],
	"pizza": ["roller", "grumbler", "hopper", "roller", "grumbler", "spiky", "roller", "hopper"],
	"pyramid": ["skelly", "grumbler", "spiky", "skelly", "roller", "grumbler", "skelly", "hopper"],
	"dragon": ["hopper", "grumbler", "spiky", "hopper", "roller", "grumbler", "spiky", "hopper"],
	"herocity": ["grumbler", "roller", "hopper", "grumbler", "spiky", "roller", "hopper", "grumbler"],
	"robolab": ["roller", "spiky", "hopper", "roller", "grumbler", "spiky", "roller", "hopper"],
	"skatepark": ["hopper", "roller", "grumbler", "hopper", "roller", "spiky", "hopper", "roller"],
	"trucks": ["roller", "grumbler", "roller", "spiky", "hopper", "roller", "grumbler", "spiky"],
	"gooey": ["hopper", "grumbler", "roller", "hopper", "spiky", "grumbler", "hopper", "roller"],
	"studio": ["grumbler", "roller", "hopper", "grumbler", "spiky", "roller", "hopper", "grumbler"],
	"firestation": ["roller", "hopper", "grumbler", "spiky", "roller", "hopper", "grumbler", "roller"],
	"construction": ["grumbler", "spiky", "roller", "grumbler", "hopper", "spiky", "roller", "grumbler"],
	"treehouse": ["hopper", "grumbler", "roller", "hopper", "spiky", "grumbler", "hopper", "roller"],
	"bakery": ["roller", "grumbler", "hopper", "roller", "grumbler", "spiky", "roller", "hopper"],
	"unicorn": ["hopper", "roller", "grumbler", "hopper", "roller", "spiky", "grumbler", "hopper"],
	"puppy": ["roller", "hopper", "grumbler", "roller", "spiky", "hopper", "grumbler", "roller"],
	"police": ["grumbler", "roller", "spiky", "grumbler", "hopper", "roller", "grumbler", "spiky"],
	"raceway": ["roller", "roller", "hopper", "grumbler", "roller", "spiky", "hopper", "roller"],
	"campsite": ["grumbler", "hopper", "spiky", "grumbler", "roller", "hopper", "grumbler", "spiky"],
	"northpole": ["penguin", "roller", "hopper", "penguin", "grumbler", "spiky", "roller", "penguin"],
	"library": ["grumbler", "skelly", "hopper", "grumbler", "roller", "spiky", "skelly", "hopper"],
	"magicshow": ["hopper", "grumbler", "roller", "hopper", "skelly", "spiky", "grumbler", "roller"],
	"themepark": ["roller", "hopper", "grumbler", "roller", "spiky", "hopper", "skelly", "grumbler"],
	"subbay": ["grumbler", "roller", "spiky", "grumbler", "hopper", "roller", "skelly", "spiky"],
	"spacestation": ["hopper", "spiky", "roller", "hopper", "grumbler", "spiky", "skelly", "roller"],
	"pixelpark": ["roller", "hopper", "grumbler", "spiky", "roller", "skelly", "hopper", "grumbler"],
	"chocofactory": ["hopper", "roller", "grumbler", "hopper", "spiky", "roller", "skelly", "grumbler"],
	"rainbowhills": ["hopper", "grumbler", "roller", "spiky", "hopper", "skelly", "roller", "grumbler"],
	"nightforest": ["skelly", "hopper", "grumbler", "roller", "skelly", "spiky", "hopper", "grumbler"],
	"kittytown": ["roller", "hopper", "spiky", "grumbler", "roller", "skelly", "hopper", "spiky"],
	"airport": ["hopper", "roller", "spiky", "skelly", "hopper", "grumbler", "roller", "spiky"],
	"gumland": ["roller", "hopper", "grumbler", "spiky", "roller", "skelly", "hopper", "grumbler"],
	"frogpond": ["hopper", "roller", "grumbler", "spiky", "hopper", "skelly", "roller", "grumbler"],
	"breakfast": ["roller", "hopper", "grumbler", "skelly", "roller", "spiky", "hopper", "grumbler"],
	"market": ["roller", "grumbler", "hopper", "skelly", "roller", "spiky", "grumbler", "hopper"],
	"school": ["hopper", "roller", "grumbler", "skelly", "hopper", "spiky", "roller", "grumbler"],
	"bombfactory": ["bluebomb", "grumbler", "bluebomb", "hopper", "bluebomb", "spiky", "bluebomb", "roller"],
	"pipeland": ["grumbler", "hopper", "spiky", "grumbler", "chompy", "hopper", "roller", "buzzer"],
	"laundry": ["boohoo", "roller", "hopper", "grumbler", "boohoo", "spiky", "roller", "hopper"],
	"rainyday": ["hopper", "roller", "grumbler", "boohoo", "hopper", "spiky", "roller", "grumbler"],
	"minigolf": ["roller", "hopper", "grumbler", "spiky", "roller", "hopper", "skelly", "grumbler"],
	"snowfort": ["penguin", "roller", "hopper", "grumbler", "penguin", "spiky", "roller", "hopper"],
	"pollenpark": ["hopper", "buzzer", "grumbler", "roller", "hopper", "spiky", "buzzer", "grumbler"],
	"tiki": ["hopper", "roller", "grumbler", "scorpion", "hopper", "spiky", "roller", "grumbler"],
	"diner": ["grumbler", "roller", "hopper", "spiky", "grumbler", "skelly", "roller", "hopper"],
	"noodle": ["hopper", "grumbler", "roller", "spiky", "hopper", "skelly", "grumbler", "roller"],
	"potty": ["hopper", "roller", "grumbler", "spiky", "hopper", "boohoo", "roller", "grumbler"],
	"lighthouse": ["roller", "hopper", "grumbler", "spiky", "roller", "hopper", "skelly", "grumbler"],
	"taco": ["grumbler", "cactusman", "hopper", "roller", "spiky", "cactusman", "buzzer", "grumbler"],
	"popcornpalace": ["roller", "grumbler", "hopper", "spiky", "roller", "hopper", "skelly", "grumbler"],
	"bouncycastle": ["hopper", "roller", "grumbler", "spiky", "hopper", "buzzer", "roller", "grumbler"],
	"crystal": ["buzzer", "boohoo", "skelly", "spiky", "mummy", "bomber", "boohoo", "skelly"],
	"default": ["grumbler", "buzzer", "hopper", "bomber", "skelly", "spiky", "boohoo", "mummy"],
}


## The bad guys that live in one special spot: bats under the sky steps, a Chompy on
## its post, and a BIG GRUMBLER guarding a ? block.
func _special_foes(start: Vector2i) -> void:
	for i in [2, 4]:
		if i < step_tops.size():
			var st: Vector3 = step_tops[i]
			spawns.append({"kind": "bat", "pos": Vector3(st.x, st.y - 1.0 - 0.75, st.z)})
	if chomp_spot != Vector3.ZERO:   # in its fenced corner (Mario 64's Chain Chomp)
		spawns.append({"kind": "chompy", "pos": chomp_spot})
	else:
		var c := _free_spot(8)
		if c.x >= 0 and Vector2(c).distance_to(Vector2(start)) > 14:
			spawns.append({"kind": "chompy", "pos": Vector3(c.x + 0.5, ground_at(c.x, c.y) + 0.01, c.y + 0.5)})
	var b := _free_spot(10)
	if b.x >= 0 and Vector2(b).distance_to(Vector2(start)) > 16:
		var g := ground_at(b.x, b.y)
		spawns.append({"kind": "biggrumbler", "pos": Vector3(b.x + 0.5, g + 0.01, b.y + 0.5)})
		set_cell(b.x, g + 3, b.y + 2, MYSTERY)   # the ? block it guards
		keep_out.append([Vector2(b), 5.0])


## GIANT LAND: every wandering bad guy is a GIANT (twice the size, a lot more health) or part
## of a swarm of three TINY ones (half size, one hit). Not the camp, the bosses or the Chompy.
const GIANT_K := 2.0
const TINY_K := 0.5

func _giant_sizes() -> void:
	var extra := []
	var n := 0
	for s in spawns:
		if s.get("camp", false) or Bosses.is_boss(s.kind) or s.kind in ["kragjr", "chompy", "bat", "biggrumbler", "kingbombo", "peeper"]:
			continue
		n += 1
		if n % 3 == 0 and s.kind != "snoozy":
			s["size"] = TINY_K
			for d: Vector3 in [Vector3(1.2, 0, 0.6), Vector3(-0.8, 0, 1.1)]:
				var p: Vector3 = s.pos + d
				var g := ground_at(floori(p.x), floori(p.z))
				if absf(g - s.pos.y) < 1.5 and get_cell(floori(p.x), g, floori(p.z)) == AIR:
					extra.append({"kind": s.kind, "pos": Vector3(p.x, g + 0.01, p.z), "size": TINY_K})
		else:
			s["size"] = GIANT_K
	spawns.append_array(extra)


## The bad guys that stay where they are: 3 SNOOZY flowers in the green worlds, 3 THUMPER
## stone blocks (with clear air above the ground they slam on) in the rocky ones.
const SNOOZY_WORLDS := ["meadow", "swamp", "candy", "beach", "jungle", "wonder", "bombs", "giant", "dino"]

func _rooted_foes(start: Vector2i, w: String) -> void:
	var kind := "snoozy" if w in SNOOZY_WORLDS else "thumper"
	var made := 0
	for i in 12:
		if made >= 3:
			break
		var o := _free_spot(5)
		if o.x < 0 or Vector2(o).distance_to(Vector2(start)) < 12:
			continue
		var g := ground_at(o.x, o.y)
		var clear := true
		for y in range(g, g + (7 if kind == "thumper" else 2)):
			if get_cell(o.x, y, o.y) != AIR:
				clear = false
		var under := get_cell(o.x, g - 1, o.y)
		if not clear or under == WATER or under == LAVA or under == AIR:
			continue
		spawns.append({"kind": kind, "pos": Vector3(o.x + 0.5, g + 0.01, o.y + 0.5)})
		keep_out.append([Vector2(o), 2.5])
		made += 1
	# ... and 2 PEEPERS (big eyes) in every world, each with room to run a ring round it
	made = 0
	for i in 16:
		if made >= 2:
			break
		var o := _free_spot(6)
		if o.x < 5 or o.y < 5 or o.x > sx - 6 or o.y > sz - 6 or Vector2(o).distance_to(Vector2(start)) < 12:
			continue
		var g := ground_at(o.x, o.y)
		var flat := true
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				var gg := ground_at(o.x + dx, o.y + dz)
				var under := get_cell(o.x + dx, gg - 1, o.y + dz)
				if absi(gg - g) > 1 or under in [WATER, LAVA, AIR] or get_cell(o.x + dx, gg + 1, o.y + dz) != AIR:
					flat = false
		if not flat:
			continue
		spawns.append({"kind": "peeper", "pos": Vector3(o.x + 0.5, g + 0.01, o.y + 0.5)})
		keep_out.append([Vector2(o), 4.0])
		made += 1


## The extra Mario 64-style missions: RED COINS, BIG GRUMBLER and LOST DOG.
func _more_quests(start: Vector2i) -> void:
	# RED COINS: 8 of them, some up high (tower, sky steps, little pillars), star on a red circle
	red_spots = []
	if tower_tops.size() > 8:
		red_spots.append(tower_tops[tower_tops.size() - 1] + Vector3(0, 0.6, 0))
		red_spots.append(tower_tops[8] + Vector3(0, 0.6, 0))
	if step_tops.size() > 4:
		red_spots.append(step_tops[3] + Vector3(0, 0.6, 0))
		red_spots.append(step_tops[step_tops.size() - 1] + Vector3(0, 0.6, 0))
	if island_spot != Vector3.ZERO:   # on the floating island (take the cannon!)
		red_spots.append(island_spot + Vector3(-1.5, 0.6, 1.5))
	if not ramp_s.is_empty():   # half way up the mountain path
		var rp := ramp_point(0.55)
		red_spots.append(Vector3(floori(rp.x) + 0.5, ground_at(floori(rp.x), floori(rp.z)) + 0.6, floori(rp.z) + 0.5))
	elif landmark != Vector3.ZERO:   # in the pyramid's treasure room
		red_spots.append(landmark + Vector3(-2, 0.6, -2))
	var tries := 0
	while red_spots.size() < 8 and tries < 150:
		tries += 1
		var o := _free_spot(6)
		if o.x < 0:
			continue
		var g := ground_at(o.x, o.y)
		var hgt := 0 if red_spots.size() % 2 == 0 else 2   # every other one on a little pillar (one jump up)
		if hgt > 0 and not _open_around(o, g, 2, 5):   # (a pillar needs open air all round, or you can't jump onto it)
			if tries < 120:
				continue   # look somewhere else
			hgt = 0   # (no room anywhere: a coin on the ground then)
		for y in hgt:
			set_cell(o.x, g + y, o.y, STONE_BRICK if y < hgt - 1 else GOLD_BLOCK)
		red_spots.append(Vector3(o.x + 0.5, g + hgt + 0.6, o.y + 0.5))
		keep_out.append([Vector2(o), 3.0])
	var rs := _free_spot(6)
	for m in [5, 4, 3, 3, 3]:   # (a crowded world: look closer to things, the star needs a home)
		if rs.x < 0:
			rs = _free_spot(m)
	if rs.x >= 0 and red_spots.size() >= 6:
		var g := ground_at(rs.x, rs.y)
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var d := Vector2(dx, dz).length()
				if d > 1.4 and d < 2.4 and get_cell(rs.x + dx, g - 1, rs.y + dz) != AIR and get_cell(rs.x + dx, g, rs.y + dz) == AIR:
					set_cell(rs.x + dx, g - 1, rs.y + dz, WOOL_RED)
		keep_out.append([Vector2(rs), 4.0])
		objectives.append({"id": "reds", "name": "RED COINS", "hint": "Find the 8 red coins! The star appears in the red circle.",
			"pos": Vector3(rs.x + 0.5, g + 1.2, rs.y + 0.5)})
	# BIG GRUMBLER: the mini-boss guarding a ? block; beat him for a star
	for sp in spawns:
		if sp.kind == "biggrumbler":
			objectives.append({"id": "boss", "name": "BIG GRUMBLER", "hint": "Beat the BIG GRUMBLER!",
				"pos": sp.pos + Vector3(0, 1.4, 0)})
			break
	# LOST DOG: Dennis wandered far away; find him and walk him back to his doghouse
	var far := Vector2i(-1, -1)
	for i in 160:
		var o := _free_spot(4)
		# (south of the castle, so he never walks into its walls on the way home, and solid
		# ground all the way back, if there's such a spot)
		if o.x >= 0 and Vector2(o).distance_to(Vector2(start)) > 34 and o.y > arena.end.y + 6 \
				and (i >= 120 or _ground_line(o, start + Vector2i(6, 3))):
			far = o
			break
	if far.x >= 0:
		dog_spot = Vector3(far.x + 0.5, ground_at(far.x, far.y), far.y + 0.5)
		keep_out.append([Vector2(far), 3.0])
		var hx := start.x + 6
		var hz := start.y + 3
		var g := ground_at(hx, hz)
		for dx in 2:   # a little doghouse: planks with a red roof, open at the front
			for dz in 2:
				set_cell(hx + dx, g, hz + dz + 1, PLANKS)
				set_cell(hx + dx, g + 1, hz + dz + 1, WOOL_RED)
		dog_home = Vector3(hx + 1.0, g, hz + 0.3)
		objectives.append({"id": "dog", "name": "LOST DOG", "hint": "Dennis is lost! Find him and bring him to his doghouse.",
			"pos": dog_home + Vector3(0, 1.2, -0.6)})


## Solid ground (no holes, water, lava or cannon) all along the straight line from a to b.
func _ground_line(a: Vector2i, b: Vector2i) -> bool:
	var n := int(Vector2(a).distance_to(Vector2(b)))
	for k in n + 1:
		var p := Vector2(a).lerp(Vector2(b), float(k) / maxf(1.0, n))
		var x := roundi(p.x)
		var z := roundi(p.y)
		var g := ground_at(x, z)
		if g <= 1 or get_cell(x, g - 1, z) in [WATER, LAVA, AIR]:
			return false
		if cannon_spot != Vector3.ZERO and p.distance_to(Vector2(cannon_spot.x, cannon_spot.z)) < 3.0:
			return false   # (walking into the cannon would fly you off to the island)
	return true


## Open air (up to `up` blocks above g) and no hole within `r` of o.
func _open_around(o: Vector2i, g: int, r: int, up: int) -> bool:
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			if ground_at(o.x + dx, o.y + dz) < g - 1:
				return false
			for y in up:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return false
	return true


## The SECRET PAINTING: hung on the outside of the castle's west wall, a little too high
## to walk into, so you have to JUMP in (like Mario 64). It's the last star of the world.
## KING BOMBO ON THE SUMMIT: a 9x9 flat mesa with a staircase up one side. The star
## appears on top when he's beaten (openplay.gd). Worlds with a real mountain can set
## `summit_spot` themselves before this runs; then only the quest is added.
func _summit_quest() -> void:
	if summit_spot == Vector3.ZERO:
		var o := _free_spot(14)
		if o.x < 9 or o.y < 9 or o.x > sx - 16 or o.y > sz - 16:
			o = _free_spot(14)
		if o.x < 9 or o.y < 9 or o.x > sx - 16 or o.y > sz - 16:
			return
		var g := ground_at(o.x, o.y)
		var top := g + 6
		var block: int = STONE_BRICK
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				for y in range(maxi(1, g - 2), top):
					set_cell(o.x + dx, y, o.y + dz, block if y < top - 1 else top_block)
				locked[Vector3i(o.x + dx, top - 1, o.y + dz)] = true
		# a staircase up the south side (one block per step: an easy hop)
		for i in 6:
			for w in [-1, 0, 1]:
				var x: int = o.x + w
				var z: int = o.y + 5 + (5 - i)
				for y in range(maxi(1, g - 2), g + i + 1):
					set_cell(x, y, z, block)
		summit_spot = Vector3(o.x + 0.5, top, o.y + 0.5)
		keep_out.append([Vector2(o.x, o.y), 11.0])
	spawns.append({"kind": "kingbombo", "pos": summit_spot + Vector3(0, 0.05, -1.5)})
	objectives.append({"id": "bombo", "name": "KING BOMBO", "hint": "Climb the summit, grab King Bombo from BEHIND and throw him 3 times!",
		"pos": summit_spot + Vector3(0, 0.9, 1.5)})


# ------------------------------------------------------------------ GIANT PAINTINGS
## The four kinds of painting course and what they're called on the star select.
const PAINT_KINDS := ["sky", "slide", "maze", "boss"]
const PAINT_NAMES := {"sky": "SKY CLIMB", "slide": "SECRET SLIDE", "maze": "RED COIN MAZE", "boss": "BIG BRAWL"}
const PAINT_HINTS := {"sky": "JUMP into the painting and climb the sky platforms!",
	"slide": "JUMP into the painting and race down the slide!",
	"maze": "JUMP into the painting and find 8 red coins in the maze!",
	"boss": "JUMP into the painting and beat the BIG GRUMBLER!"}
const PAINT_W := 6.0
const PAINT_H := 4.4
const PAINT_BOTTOM := 1.5     # the picture starts this high: you have to JUMP in


## Which 3 courses this world's paintings lead to (different mixes in different worlds).
static func paint_kinds(w: String) -> Array:
	var i := maxi(0, Worlds.ORDER.find(w))
	return [PAINT_KINDS[i % 4], PAINT_KINDS[(i + 1) % 4], PAINT_KINDS[(i + 2) % 4]]


## Three GIANT PAINTINGS: one on the castle's west wall, two standing out in the world on
## their own stone walls (or on the castle's other walls if there's no good flat place).
func _painting_spot(start: Vector2i) -> void:
	world_paintings = []
	var kinds := paint_kinds(world)
	var x0 := int(arena.position.x)
	var x1 := int(arena.end.x)
	var z0 := int(arena.position.y)
	var zc := int(arena.position.y + arena.size.y * 0.5)
	var xc := int(arena.position.x + arena.size.x * 0.5)
	_add_painting(1, kinds[0], Vector3i(x0, arena_y, zc), Vector3i(-1, 0, 0), false)
	var made := 1
	var tries := 0
	while made < 3 and tries < 300:
		tries += 1
		var o := _free_spot(10)
		if o.x < 8 or o.y < 8 or o.x > sx - 9 or o.y > sz - 9:
			continue
		if Vector2(o).distance_to(Vector2(start)) < 12:
			continue
		var far := true
		for wp in world_paintings:
			if Vector2(o).distance_to(Vector2(wp.pos.x, wp.pos.z)) < 22:
				far = false
		if not far:
			continue
		# face the start (the way you come from)
		var to := Vector2(start.x - o.x, start.y - o.y)
		var n := Vector3i(signi(int(to.x)), 0, 0) if absf(to.x) > absf(to.y) else Vector3i(0, 0, signi(int(to.y)))
		if n == Vector3i.ZERO:
			n = Vector3i(0, 0, 1)
		var g := ground_at(o.x, o.y)
		if not _paint_ground_ok(Vector3i(o.x, g, o.y), n):
			continue
		made += 1
		_add_painting(made, kinds[made - 1], Vector3i(o.x, g, o.y), n, true)
	# not enough good places out in the world: the castle's north and east walls
	if made < 3:
		_add_painting(made + 1, kinds[made], Vector3i(xc, arena_y, z0), Vector3i(0, 0, -1), false)
		made += 1
	if made < 3:
		_add_painting(made + 1, kinds[made], Vector3i(x1, arena_y, zc), Vector3i(1, 0, 0), false)
		made += 1
	painting = world_paintings[0]


## A good place for a standing painting: fairly flat, no holes, water or lava.
func _paint_ground_ok(c: Vector3i, n: Vector3i) -> bool:
	if c.y < 3 or c.y > sy - 12:
		return false
	var tg := Vector3i(n.z, 0, -n.x)
	for t in range(-4, 5):
		for d in range(-1, 5):
			var q := c + tg * t + n * d
			if q.x < 1 or q.z < 1 or q.x > sx - 2 or q.z > sz - 2:
				return false
			var h := ground_at(q.x, q.z)
			if h <= 0 or absi(h - c.y) > 2:
				return false
			var top := get_cell(q.x, h - 1, q.z)
			if top in [WATER, LAVA, AIR]:
				return false
	return true


## One giant painting. `c` = the wall's middle cell at ground level, `n` = which way the
## picture faces. `build` = put up its own stone wall and flatten the ground in front.
func _add_painting(idx: int, kind: String, c: Vector3i, n: Vector3i, build: bool) -> void:
	var tg := Vector3i(n.z, 0, -n.x)
	var g := c.y
	if build:
		var wall: int = {"lava": BASALT, "candy": CAKE, "cloud": CLOUD, "swamp": STONE_BRICK, "moon": MOON_ROCK}.get(world, STONE_BRICK)
		# flatten the ground in front (and under the wall)
		for t in range(-4, 5):
			for d in range(0, 5):
				var q := c + tg * t + n * d
				for y in range(1, g):
					if get_cell(q.x, y, q.z) == AIR:
						set_cell(q.x, y, q.z, sub_block if y < g - 1 else top_block)
				if d > 0:
					for y in range(g, mini(g + 9, sy)):
						set_cell(q.x, y, q.z, AIR)
				hmap[q.x + q.z * sx] = g
		# the wall, a little wider and taller than the picture, with a gold top
		for t in range(-4, 5):
			var q := c + tg * t
			for y in range(maxi(1, g - 2), g + 7):
				set_cell(q.x, y, q.z, wall if y < g + 6 else GOLD_BLOCK)
				locked[Vector3i(q.x, y, q.z)] = true
		keep_out.append([Vector2(c.x, c.z), 8.0])
	var face := Vector3(c.x + 0.5, 0, c.z + 0.5) + Vector3(n) * 0.53
	var bottom := float(g) + PAINT_BOTTOM
	var stand := Vector3(c.x + 0.5, g + 0.01, c.z + 0.5) + Vector3(n) * 2.5
	var info := {"idx": idx, "kind": kind, "id": "painting%d" % idx, "w": PAINT_W, "h": PAINT_H, "bottom": bottom,
		"normal": Vector3(n), "tangent": Vector3(tg), "pos": Vector3(face.x, bottom + PAINT_H * 0.5, face.z),
		"stand": stand, "ground": g,
		"x": face.x, "z": face.z}   # x / z kept for old code
	world_paintings.append(info)
	if not build:
		keep_out.append([Vector2(stand.x, stand.z), 4.0])
	objectives.append({"id": info.id, "name": PAINT_NAMES[kind], "hint": PAINT_HINTS[kind],
		"pos": stand + Vector3(0, 0.9, 0)})


## A painting's BONUS COURSE: platforms floating in the sky going up and away, coins on
## them, a couple of bad guys, a ? block, and the PAINTING STAR on the last one. Every
## jump is one Rocco can make (tests/painting_check.gd jumps them all for real).
func generate_bonus(w: String, kind: String = "sky") -> void:
	world = w
	open = true
	chunked = true
	bonus = true
	bonus_kind = kind
	CH = 128
	sx = 40
	sy = 48
	sz = 84
	if kind == "slide":
		sx = 56
		sy = 60
		sz = 96
	elif kind in ["maze", "boss"]:
		sx = 40
		sy = 32
		sz = 40
	width = sx
	rng.seed = absi(hash(w + kind)) % 100000 + 31
	cells.resize(sx * sy * sz)
	cells.fill(AIR)
	heights.resize(sx)
	heights.fill(0)
	hmap.resize(sx * sz)
	hmap.fill(0)
	var top: int = {"meadow": GRASS, "frost": SNOW, "dunes": SAND, "swamp": LOG, "moon": IRON_BLOCK, "lava": STONE_BRICK,
		"candy": FROSTING, "beach": SAND, "jungle": GRASS, "cloud": CLOUD, "toys": WOOL_GREEN, "crystal": STONE, "wonder": GRASS, "bombs": GRASS, "fort": GRASS, "volcano": BASALT, "giant": GRASS, "city": ROAD, "pirate": SAND, "dino": GRASS, "spooky": SWAMP_GRASS, "disco": WOOL_BLACK, "circus": GRASS, "sports": GRASS, "west": SAND, "factory": STONE_BRICK, "hive": GRASS, "clock": STONE_BRICK, "festival": GRASS, "splash": SAND, "train": GRASS, "knight": GRASS, "pinball": FELT, "rink": SNOW, "games": PLANKS, "playground": GRASS, "bath": WOOL_WHITE, "funhouse": SANDSTONE, "ninja": GRASS, "windy": GRASS, "junk": GRASS, "farm": GRASS, "wizard": GRASS, "safari": SAND, "reef": SAND, "dream": WOOL_BLUE, "party": GRASS, "shroom": GRASS, "icecream": SAND, "artpark": GRASS, "alien": MOON_DUST, "pizza": GRASS, "pyramid": SAND, "dragon": GRASS, "herocity": GRASS, "robolab": GRASS, "skatepark": GRASS, "trucks": GRASS, "gooey": GRASS, "studio": GRASS, "firestation": GRASS, "construction": DIRT, "treehouse": GRASS, "bakery": GRASS, "unicorn": GRASS, "puppy": GRASS, "police": GRASS, "raceway": GRASS, "campsite": GRASS, "northpole": SNOW, "library": GRASS, "magicshow": GRASS, "themepark": GRASS, "subbay": SAND, "spacestation": MOON_DUST, "pixelpark": WOOL_GREEN, "chocofactory": MUD, "rainbowhills": GRASS, "nightforest": GRASS, "kittytown": GRASS, "airport": GRASS, "gumland": FROSTING, "frogpond": SWAMP_GRASS, "breakfast": PLANKS, "market": STONE_BRICK, "school": GRASS, "bombfactory": WOOL_BLUE, "pipeland": GRASS, "laundry": POOL_TILE, "rainyday": GRASS, "minigolf": GRASS, "snowfort": SNOW, "pollenpark": GRASS, "tiki": SAND, "diner": WOOL_WHITE, "noodle": GRASS, "potty": POOL_TILE, "lighthouse": SAND, "taco": SANDSTONE, "popcornpalace": WOOL_RED, "bouncycastle": WOOL_GREEN}.get(w, GRASS)
	var side: int = {"meadow": DIRT, "frost": ICE, "dunes": SANDSTONE, "swamp": PLANKS, "moon": STONE, "lava": BRICK,
		"candy": CAKE, "beach": SANDSTONE, "jungle": DIRT, "cloud": CLOUD, "toys": WOOL_BLUE, "crystal": STONE, "wonder": WOOL_YELLOW, "bombs": DIRT, "fort": STONE, "volcano": BRICK, "giant": DIRT, "city": STONE, "pirate": SANDSTONE, "dino": DIRT, "spooky": DIRT, "disco": WOOL_BLUE, "circus": DIRT, "sports": DIRT, "west": SANDSTONE, "factory": STONE, "hive": DIRT, "clock": STONE, "festival": DIRT, "splash": SANDSTONE, "train": DIRT, "knight": DIRT, "pinball": STEEL, "rink": ICE, "games": LOG, "playground": DIRT, "bath": STONE_BRICK, "funhouse": SAND, "ninja": DIRT, "windy": DIRT, "junk": DIRT, "farm": DIRT, "wizard": DIRT, "safari": SANDSTONE, "reef": SANDSTONE, "dream": WOOL_WHITE, "party": DIRT, "shroom": DIRT, "icecream": SANDSTONE, "artpark": DIRT, "alien": MOON_ROCK, "pizza": DIRT, "pyramid": SANDSTONE, "dragon": DIRT, "herocity": DIRT, "robolab": STONE, "skatepark": DIRT, "trucks": DIRT, "gooey": DIRT, "studio": DIRT, "firestation": DIRT, "construction": DIRT, "treehouse": DIRT, "bakery": DIRT, "unicorn": DIRT, "puppy": DIRT, "police": DIRT, "raceway": DIRT, "campsite": DIRT, "northpole": DIRT, "library": DIRT, "magicshow": DIRT, "themepark": DIRT, "subbay": SANDSTONE, "spacestation": MOON_ROCK, "pixelpark": DIRT, "chocofactory": CAKE, "rainbowhills": DIRT, "nightforest": DIRT, "kittytown": DIRT, "airport": DIRT, "gumland": CAKE, "frogpond": MUD, "breakfast": DIRT, "market": DIRT, "school": DIRT, "bombfactory": STONE, "pipeland": DIRT, "laundry": WOOL_WHITE, "rainyday": DIRT, "minigolf": DIRT, "snowfort": DIRT, "pollenpark": DIRT, "tiki": SANDSTONE, "diner": WOOL_BLACK, "noodle": DIRT, "potty": WOOL_WHITE, "lighthouse": SANDSTONE, "taco": BRICK, "popcornpalace": BANNER_BLOCK, "bouncycastle": WOOL_WHITE}.get(w, DIRT)
	match kind:
		"slide":
			_bonus_slide(w, top, side)
		"maze":
			_bonus_maze(w, top, side)
		"boss":
			_bonus_boss(w, top, side)
		_:
			_bonus_sky(w, top, side)
	_build_mesh_nodes()
	for sg in signs:
		_sign(sg)
	# far clouds below and around (the course floats in the painting's sky)
	for i in 36:   # kept out to the sides and below, so they never hide the jumps
		var cx := rng.randf_range(-36, -10) if i % 2 == 0 else rng.randf_range(sx + 10, sx + 36)
		var c := prop("cloud", Vector3(cx, rng.randf_range(-8, 30), rng.randf_range(-30, sz + 30)), rng.randf_range(4, 7))
		if c is Sprite3D:
			c.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rebuild()


## SKY CLIMB: platforms floating in the sky going up and away, coins on them, a couple of
## bad guys, a ? block, and the star on the last one.
func _bonus_sky(w: String, top: int, side: int) -> void:
	var colors := [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_GREEN, WOOL_WHITE]
	var p := Vector3i(18, 10, 74)
	_bonus_pad(p, 2, top, side)   # the start: a 5 x 5 landing pad
	bonus_tops.append(Vector3(p.x + 0.5, p.y + 1, p.z + 0.5))
	start_pos = Vector3(p.x + 0.5, p.y + 1.01, p.z + 0.5)
	bonus_floor = p.y + 1
	var hops := 15
	var prev_r := 2
	for i in hops:
		# forward (-z) with a gap of one or two blocks; up 0, 1 or 2; a little to the side
		var up: int = [1, 2, 0, 1, 2, 1, 0, 2][i % 8]
		var r := 2 if i in [4, 9] else 1   # wider pads with a bad guy on them
		var gap := 1 if up > 0 else 2
		var fwd := mini(prev_r + r + 1 + gap, 5 if up == 0 else 4)   # never too far from the middle of a pad
		var dx: int = [0, 2, -2, 1, -1, 2, -2, 0][rng.randi() % 8]
		if fwd >= 4:
			dx = clampi(dx, -1, 1)
		var nx := clampi(p.x + dx, 6, sx - 7)
		p = Vector3i(nx, p.y + up, p.z - fwd)
		var t: int = colors[i % colors.size()] if i % 3 == 2 else top
		_bonus_pad(p, r, t, side)
		bonus_tops.append(Vector3(p.x + 0.5, p.y + 1, p.z + 0.5))
		coin_spots.append(Vector3(p.x + 0.5, p.y + 2.0, p.z + 0.5))
		if r == 2:
			spawns.append({"kind": "grumbler", "pos": Vector3(p.x + 1.5, p.y + 1.01, p.z - 1.5)})
			coin_spots.append(Vector3(p.x - 1.5, p.y + 2.0, p.z - 1.5))
			coin_spots.append(Vector3(p.x + 1.5, p.y + 2.0, p.z + 1.5))
		if i == 6:
			set_cell(p.x - 1, p.y + 3, p.z + 1, MYSTERY)   # a power-up (over the back corner: not in the way of the next jump)
		prev_r = r
	# the end: a big gold pad with the star
	p = Vector3i(p.x, p.y + 1, p.z - (prev_r + 2 + 2))
	_bonus_pad(p, 2, GOLD_BLOCK, side)
	bonus_tops.append(Vector3(p.x + 0.5, p.y + 1, p.z + 0.5))
	bonus_star = Vector3(p.x + 0.5, p.y + 2.3, p.z - 0.5)
	for i in 5:
		coin_spots.append(Vector3(p.x - 1.5 + i * 0.75, p.y + 2.0, p.z + 1.5))
	signs = [[start_pos + Vector3(-1.5, 0, 1.2), "SKY CLIMB!\nJump to the gold\nplatform at the top!"]]


## SECRET SLIDE: a long, twisting slide down from the sky (like the Princess's Secret
## Slide). Get to the bottom fast enough and the star is yours (Bonus.SLIDE_TIME).
func _bonus_slide(w: String, top: int, side: int) -> void:
	var slick: int = ICE
	var wall: int = {"candy": CANDY_CANE, "lava": BRICK, "cloud": WOOL_WHITE}.get(w, side)
	# the path: switchbacks going away (-z) and side to side
	var pts := [Vector2(8, 88), Vector2(8, 72), Vector2(46, 72), Vector2(46, 56), Vector2(10, 56), Vector2(10, 40),
		Vector2(46, 40), Vector2(46, 24), Vector2(12, 24), Vector2(12, 8), Vector2(28, 8)]
	var y0 := 52
	var dist := 0.0
	var path_xz := {}
	var samples := []   # [x, z, floor_y]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var L := a.distance_to(b)
		var k := 0.0
		while k <= L:
			var q := a.lerp(b, k / L)
			var fy := y0 - int((dist + k) / 6.0)
			samples.append([q.x, q.y, fy])
			k += 0.5
		dist += L
	for sm in samples:
		var fy: int = sm[2]
		for ox in range(-1, 2):
			for oz in range(-1, 2):
				var cx := int(floor(sm[0])) + ox
				var cz := int(floor(sm[1])) + oz
				if not inside(cx, fy, cz):
					continue
				set_cell(cx, fy, cz, slick)
				set_cell(cx, fy - 1, cz, side)
				for y in range(fy + 1, fy + 5):   # never a ceiling over the slide
					set_cell(cx, y, cz, AIR)
				path_xz[Vector2i(cx, cz)] = mini(int(path_xz.get(Vector2i(cx, cz), 999)), fy)
	# walls on both sides so you don't fly off (only where there's no slide)
	for sm in samples:
		var fy: int = sm[2]
		for ox in range(-2, 3):
			for oz in range(-2, 3):
				var cx := int(floor(sm[0])) + ox
				var cz := int(floor(sm[1])) + oz
				if path_xz.has(Vector2i(cx, cz)) or not inside(cx, fy + 2, cz):
					continue
				for y in range(fy, fy + 3):   # 2 high above the slide: you can't step or slide over it
					set_cell(cx, y, cz, wall)
	for i in pts.size():
		var fy := y0 - int(_path_len(pts, i) / 6.0)
		slide_path.append(Vector3(pts[i].x + 0.5, fy + 1, pts[i].y + 0.5))
	# a start pad at the top and a big finish pad at the bottom
	var s0 := Vector3i(int(pts[0].x), y0, int(pts[0].y) + 3)
	_bonus_pad(s0, 2, top, side)
	for dx in range(-2, 3):   # nothing (like a slide wall) in the way of the start
		for dz in range(-2, 3):
			for y in range(y0 + 1, y0 + 5):
				set_cell(s0.x + dx, y, s0.z + dz, AIR)
	for dx in [-3, 3]:        # little rails round the start
		for dz in range(-2, 3):
			set_cell(s0.x + dx, y0 + 1, s0.z + dz, wall)
	start_pos = Vector3(s0.x + 0.5, s0.y + 1.01, s0.z + 0.5)
	var e: Vector2 = pts[pts.size() - 1]
	var ey: int = int(slide_path[slide_path.size() - 1].y) - 1
	var fin := Vector3i(int(e.x) + 4, ey, int(e.y))
	for dx in range(-4, 5):
		for dz in range(-3, 4):
			set_cell(fin.x + dx, fin.y, fin.z + dz, GOLD_BLOCK if (dx + dz) % 2 == 0 else top)
			set_cell(fin.x + dx, fin.y - 1, fin.z + dz, side)
			for y in range(fin.y + 1, fin.y + 5):
				set_cell(fin.x + dx, y, fin.z + dz, AIR)
	bonus_tops = [Vector3(start_pos.x, start_pos.y, start_pos.z), Vector3(fin.x + 0.5, fin.y + 1, fin.z + 0.5)]
	bonus_star = Vector3(fin.x + 2.5, fin.y + 2.3, fin.z + 0.5)
	bonus_floor = fin.y + 1
	for i in range(0, samples.size(), 9):
		var sm: Array = samples[i]
		coin_spots.append(Vector3(sm[0] + 0.5, sm[2] + 2.0, sm[1] + 0.5))
	signs = [[start_pos + Vector3(-1.8, 0, 1.2), "SECRET SLIDE!\nGet to the bottom\nin %d seconds!" % int(Bonus.SLIDE_TIME)]]


func _path_len(pts: Array, upto: int) -> float:
	var d := 0.0
	for i in upto:
		d += (pts[i] as Vector2).distance_to(pts[i + 1])
	return d


## RED COIN MAZE: a hedge maze on a floating island. Find the 8 red coins, then the star
## appears back at the start.
func _bonus_maze(w: String, top: int, side: int) -> void:
	var hedge: int = {"candy": CANDY_CANE, "lava": BASALT, "moon": MOON_ROCK, "cloud": WOOL_WHITE, "dunes": SANDSTONE,
		"frost": ICE, "swamp": LOG}.get(w, LEAVES)
	const N := 8                  # 8 x 8 maze rooms
	const S := 3                  # each room is 2 blocks wide + 1 hedge
	var ox := 4
	var oz := 4
	var fy := 10
	var size := N * S + 1
	for x in size:
		for z in size:
			set_cell(ox + x, fy, oz + z, top)
			set_cell(ox + x, fy - 1, oz + z, side)
			for y in range(1, 4):   # every hedge to start with
				set_cell(ox + x, fy + y, oz + z, hedge)
	# carve the rooms and a path between them (a "random walk" maze: every room reachable)
	var seen := {}
	var stack := [Vector2i(0, N - 1)]
	seen[stack[0]] = true
	var dead_ends := []
	_carve_room(ox, oz, fy, S, stack[0])
	while stack.size() > 0:
		var c: Vector2i = stack.back()
		var nbs := []
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n2: Vector2i = c + d
			if n2.x >= 0 and n2.y >= 0 and n2.x < N and n2.y < N and not seen.has(n2):
				nbs.append(n2)
		if nbs.is_empty():
			var open := 0
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var wx: int = ox + 1 + c.x * S + (2 if d.x > 0 else (-1 if d.x < 0 else 0))
				var wz: int = oz + 1 + c.y * S + (2 if d.y > 0 else (-1 if d.y < 0 else 0))
				if d.x != 0 and get_cell(wx, fy + 1, oz + 1 + c.y * S) == AIR:
					open += 1
				elif d.y != 0 and get_cell(ox + 1 + c.x * S, fy + 1, wz) == AIR:
					open += 1
			if open == 1 and c != Vector2i(0, N - 1):
				dead_ends.append(c)
			stack.pop_back()
			continue
		var nx: Vector2i = nbs[rng.randi() % nbs.size()]
		seen[nx] = true
		_carve_room(ox, oz, fy, S, nx)
		# knock out the hedge between c and nx (2 blocks wide)
		for i in 2:
			var bx := ox + 1 + mini(c.x, nx.x) * S + (2 if nx.x != c.x else i)
			var bz := oz + 1 + mini(c.y, nx.y) * S + (2 if nx.y != c.y else i)
			for y in range(1, 4):
				set_cell(bx, fy + y, bz, AIR)
		stack.append(nx)
	# a few extra openings so it isn't one long corridor
	for i in 10:
		var c := Vector2i(rng.randi_range(0, N - 2), rng.randi_range(0, N - 1))
		for k in 2:
			for y in range(1, 4):
				set_cell(ox + 1 + c.x * S + 2, fy + y, oz + 1 + c.y * S + k, AIR)
	# the red coins: dead ends first, then far rooms
	var rooms := dead_ends.duplicate()
	var all_rooms := []
	for x in N:
		for z in N:
			all_rooms.append(Vector2i(x, z))
	all_rooms.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(0, N - 1)) > Vector2(b).distance_to(Vector2(0, N - 1)))
	for r in all_rooms:
		if rooms.size() >= 8:
			break
		if not r in rooms and r != Vector2i(0, N - 1):
			rooms.append(r)
	for i in 8:
		var r: Vector2i = rooms[i]
		red_bonus.append(Vector3(ox + 1 + r.x * S + 1.0, fy + 1.6, oz + 1 + r.y * S + 1.0))
	for x in size:
		for z in size:
			if get_cell(ox + x, fy + 1, oz + z) == AIR:
				maze_open[Vector2i(ox + x, oz + z)] = true
	var st := Vector2i(0, N - 1)
	start_pos = Vector3(ox + 1 + st.x * S + 1.0, fy + 1.01, oz + 1 + st.y * S + 1.0)
	bonus_tops = [start_pos]
	bonus_star = start_pos + Vector3(0, 1.3, 0)
	bonus_floor = fy + 1
	# coins along the way
	for i in 14:
		var r: Vector2i = all_rooms[rng.randi() % all_rooms.size()]
		coin_spots.append(Vector3(ox + 1 + r.x * S + 1.0, fy + 2.0, oz + 1 + r.y * S + 1.0))
	signs = [[start_pos + Vector3(0.8, -0.01, 0.8), "RED COIN MAZE!\nFind 8 red coins.\nThe star comes here!"]]


func _carve_room(ox: int, oz: int, fy: int, S: int, c: Vector2i) -> void:
	for i in 2:
		for k in 2:
			for y in range(1, 4):
				set_cell(ox + 1 + c.x * S + i, fy + y, oz + 1 + c.y * S + k, AIR)


## BIG BRAWL: a round arena floating in the sky with the BIG GRUMBLER and his friends.
## Beat him and the star appears in the middle.
func _bonus_boss(w: String, top: int, side: int) -> void:
	var c := Vector3i(20, 10, 20)
	var r := 10
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var d := Vector2(dx, dz).length()
			if d > r + 0.3:
				continue
			set_cell(c.x + dx, c.y, c.z + dz, GOLD_BLOCK if d > r - 1.0 else (top if (dx + dz) % 2 == 0 else side))
			set_cell(c.x + dx, c.y - 1, c.z + dz, side)
			if d > r - 1.0 and (dx + dz) % 3 == 0:   # posts round the edge
				set_cell(c.x + dx, c.y + 1, c.z + dz, side)
	start_pos = Vector3(c.x + 0.5, c.y + 1.01, c.z + r - 2.5)
	bonus_tops = [start_pos]
	bonus_star = Vector3(c.x + 0.5, c.y + 2.3, c.z + 0.5)
	bonus_floor = c.y + 1
	spawns.append({"kind": "biggrumbler", "pos": Vector3(c.x + 0.5, c.y + 1.01, c.z - 4.5), "brawl": true})
	spawns.append({"kind": "grumbler", "pos": Vector3(c.x - 4.5, c.y + 1.01, c.z - 2.5)})
	spawns.append({"kind": "grumbler", "pos": Vector3(c.x + 5.5, c.y + 1.01, c.z - 2.5)})
	set_cell(c.x - 6, c.y + 4, c.z + 4, MYSTERY)   # a power-up to help
	for i in 8:
		var a := TAU * i / 8.0
		coin_spots.append(Vector3(c.x + 0.5 + cos(a) * 6.5, c.y + 2.0, c.z + 0.5 + sin(a) * 6.5))
	signs = [[start_pos + Vector3(-2.0, 0, 0.6), "BIG BRAWL!\nBeat the BIG\nGRUMBLER!"]]


## A square floating pad (radius r around c) with an under-layer, and a little point below.
func _bonus_pad(c: Vector3i, r: int, top: int, side: int) -> void:
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			set_cell(c.x + dx, c.y, c.z + dz, top)
			if absi(dx) < r and absi(dz) < r:
				set_cell(c.x + dx, c.y - 1, c.z + dz, side)
	set_cell(c.x, c.y - 2, c.z, side)


func ground_at(x: int, z: int) -> int:
	if x < 0 or z < 0 or x >= sx or z >= sz:
		return 0
	return hmap[x + z * sx]


# ------------------------------------------------------------------ Mario 64-style courses
## The shape of each world's course. H = height of the mountain's flat top, turns = how many
## times the path winds round it, style = cone / pyramid, kc = how steep the cliffs are.
const COURSE := {
	"meadow": {"H": 24, "turns": 0.75, "path": DIRT, "bridges": true, "pond": true, "garden": true},
	"frost": {"H": 27, "turns": 1.5, "path": SNOW, "slide": true, "kc": 2.0, "cabin": true},
	"dunes": {"H": 22, "style": "pyramid", "quicksand": true},
	"swamp": {"H": 18, "turns": 0.75, "path": STONE_BRICK, "mansion": true},
	"moon": {"H": 22, "turns": 0.75, "path": MOON_ROCK, "bridges": true},
	"lava": {"H": 22, "turns": 0.75, "path": STONE_BRICK, "moat": true, "bridges": true},
	"candy": {"H": 22, "turns": 1.0, "path": WOOL_WHITE, "stripes": true},
	"beach": {"H": 18, "turns": 0.75, "path": PLANKS, "ship": true},
	"jungle": {"H": 28, "turns": 1.0, "path": DIRT, "kc": 3.0, "pond": true, "bridges": true},
	"cloud": {"H": 22, "turns": 0.75, "path": PLANKS, "bridges": true},
	"toys": {"H": 24, "turns": 1.0, "path": WOOL_YELLOW, "stripes": true, "bridges": true},
	"crystal": {"H": 24, "turns": 1.0, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"wonder": {"H": 26, "turns": 1.25, "path": WOOL_WHITE, "stripes": true, "bridges": true, "pond": true},
	"bombs": {"H": 30, "turns": 1.5, "path": PLANKS, "bridges": true},
	"fort": {"H": 32, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"volcano": {"H": 28, "turns": 1.25, "path": BRICK, "moat": true, "bridges": true},
	"giant": {"H": 32, "turns": 1.5, "path": DIRT, "bridges": true, "pond": true},
	"city": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"pirate": {"H": 24, "turns": 1.0, "path": PLANKS, "bridges": true, "pond": true},
	"dino": {"H": 30, "turns": 1.5, "path": DIRT, "kc": 2.6, "bridges": true, "pond": true},
	"spooky": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"disco": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"circus": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"sports": {"H": 30, "turns": 1.5, "path": BRICK, "kc": 2.5, "bridges": true},
	"west": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"factory": {"H": 30, "turns": 1.5, "path": IRON_BLOCK, "kc": 2.5, "bridges": true},
	"hive": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"clock": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"festival": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"splash": {"H": 30, "turns": 1.5, "path": WOOL_BLUE, "kc": 2.5, "bridges": true},
	"train": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"knight": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"pinball": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"rink": {"H": 30, "turns": 1.5, "path": WOOL_BLUE, "kc": 2.5, "bridges": true},
	"games": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"playground": {"H": 30, "turns": 1.5, "path": SAND, "kc": 2.5, "bridges": true},
	"bath": {"H": 30, "turns": 1.5, "path": WOOL_BLUE, "kc": 2.5, "bridges": true},
	"funhouse": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"ninja": {"H": 30, "turns": 1.5, "path": SANDSTONE, "kc": 2.5, "bridges": true},
	"windy": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"junk": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"farm": {"H": 30, "turns": 1.5, "path": DIRT, "kc": 2.5, "bridges": true},
	"wizard": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"safari": {"H": 30, "turns": 1.5, "path": SAND, "kc": 2.5, "bridges": true},
	"reef": {"H": 30, "turns": 1.5, "path": SANDSTONE, "kc": 2.5, "bridges": true},
	"dream": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"party": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"shroom": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"icecream": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"artpark": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"alien": {"H": 30, "turns": 1.5, "path": WOOL_GREEN, "kc": 2.5, "bridges": true},
	"pizza": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"pyramid": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"dragon": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"herocity": {"H": 30, "turns": 1.5, "path": WOOL_BLUE, "kc": 2.5, "bridges": true},
	"robolab": {"H": 30, "turns": 1.5, "path": STEEL, "kc": 2.5, "bridges": true},
	"skatepark": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"trucks": {"H": 30, "turns": 1.5, "path": MUD, "kc": 2.5, "bridges": true},
	"gooey": {"H": 30, "turns": 1.5, "path": SWAMP_GRASS, "kc": 2.5, "bridges": true},
	"studio": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"firestation": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"construction": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"treehouse": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"bakery": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"unicorn": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"puppy": {"H": 30, "turns": 1.5, "path": SAND, "kc": 2.5, "bridges": true},
	"police": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"raceway": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"campsite": {"H": 30, "turns": 1.5, "path": DIRT, "kc": 2.5, "bridges": true},
	"northpole": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"library": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"magicshow": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"themepark": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"subbay": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"spacestation": {"H": 30, "turns": 1.5, "path": STEEL, "kc": 2.5, "bridges": true},
	"pixelpark": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"chocofactory": {"H": 30, "turns": 1.5, "path": CANDY_CANE, "kc": 2.5, "bridges": true},
	"rainbowhills": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"nightforest": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"kittytown": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"airport": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"gumland": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"frogpond": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"breakfast": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"market": {"H": 30, "turns": 1.5, "path": WOOL_WHITE, "kc": 2.5, "bridges": true},
	"school": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"bombfactory": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"pipeland": {"H": 30, "turns": 1.5, "path": BRICK, "kc": 2.5, "bridges": true},
	"laundry": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"rainyday": {"H": 30, "turns": 1.5, "path": ROAD, "kc": 2.5, "bridges": true},
	"minigolf": {"H": 30, "turns": 1.5, "path": BRICK, "kc": 2.5, "bridges": true},
	"snowfort": {"H": 30, "turns": 1.5, "path": ICE, "kc": 2.5, "bridges": true},
	"pollenpark": {"H": 30, "turns": 1.5, "path": STONE_BRICK, "kc": 2.5, "bridges": true},
	"tiki": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"diner": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"noodle": {"H": 30, "turns": 1.5, "path": HAY, "kc": 2.5, "bridges": true},
	"potty": {"H": 30, "turns": 1.5, "path": WOOL_BLUE, "kc": 2.5, "bridges": true},
	"lighthouse": {"H": 30, "turns": 1.5, "path": PLANKS, "kc": 2.5, "bridges": true},
	"taco": {"H": 30, "turns": 1.5, "path": WOOL_RED, "kc": 2.5, "bridges": true},
	"popcornpalace": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
	"bouncycastle": {"H": 30, "turns": 1.5, "path": WOOL_YELLOW, "kc": 2.5, "bridges": true},
}
const RAMP_R0 := 15.5   # the path starts this far from the middle of the mountain (south side) ...
const RAMP_R1 := 5.5    # ... and winds in to the flat top
const RAMP_W := 2.2     # half the path's width
const RAMP_A0 := PI / 2.0   # it starts at the south (towards the start)


func course() -> Dictionary:
	return COURSE.get(world, COURSE["meadow"])


## Where the middle of the spiral path is at s (0..1), at its walking height.
func ramp_point(s: float) -> Vector3:
	var c: Dictionary = course()
	var th: float = RAMP_A0 + s * float(c.get("turns", 0.75)) * TAU
	var r := lerpf(RAMP_R0, RAMP_R1, s)
	var h := lerpf(7.0, float(c.H), s)
	return Vector3(mountain.x + 0.5 + cos(th) * r * _c_mx, round(h), mountain.y + 0.5 + sin(th) * r)


## Downhill along the path at s (flat, normalised): the way the slide pushes you.
func ramp_down(s: float) -> Vector3:
	var a := ramp_point(clampf(s - 0.01, 0, 1))
	var b := ramp_point(clampf(s + 0.01, 0, 1))
	var d := Vector3(a.x - b.x, 0, a.z - b.z)
	return d.normalized() if d.length() > 0.001 else Vector3.ZERO


## The height of the big mountain at (x, z), or -1 if it isn't part of the mountain.
## The path winds round it (each path cell goes in `ramp_s`); between two turns of the path
## there's a wall 2 high (a guard rail you can't just step over); outside the last turn the
## side falls away as a cliff; the 9x9 top is flat.
func _mountain_h(x: int, z: int) -> float:
	var c: Dictionary = course()
	var H := float(c.H)
	var kc := float(c.get("kc", 2.2))
	var dx := float(x) - mountain.x
	var dz := float(z) - mountain.y
	if absf(dx) <= 4.0 and absf(dz) <= 4.0:
		return H
	var d := Vector2(dx, dz).length()
	if c.get("style", "cone") == "pyramid":   # Shifting Sand Land: steps all the way up
		var ring := maxi(absi(int(dx)), absi(int(dz)))
		var ph := H - (ring - 4)
		return ph if ph > 6 else -1.0
	if d > RAMP_R0 + RAMP_W + 10:
		return -1.0
	var turns := float(c.get("turns", 0.75))
	var span := turns * TAU
	var phi := fposmod(atan2(dz, dx * _c_mx) - RAMP_A0, TAU)
	var p_in := Vector2(-1, 0)    # (r, h) of the path turn just inside this cell
	var p_out := Vector2(-1, 0)   # ... and just outside
	for k in 3:
		var sk := (phi + TAU * k) / span
		if sk > 1.0:
			break
		var r := lerpf(RAMP_R0, RAMP_R1, sk)
		var h := lerpf(7.0, H, sk)
		if absf(d - r) <= RAMP_W:
			ramp_s[Vector2i(x, z)] = sk
			return round(h)
		if r < d and (p_in.x < 0 or r > p_in.x):
			p_in = Vector2(r, h)
		if r > d and (p_out.x < 0 or r < p_out.x):
			p_out = Vector2(r, h)
	var cone := H - (d - 5.5) * kc
	if p_in.x >= 0 and p_out.x >= 0:
		return round(p_in.y) + 2.0          # the wall between two turns of the path
	if p_in.x >= 0:
		return round(p_in.y) - (d - p_in.x - RAMP_W) * kc   # the cliff outside the last turn
	if p_out.x >= 0:
		return minf(H, maxf(round(p_out.y) + 2.0, cone))   # the core inside the first turn
	return cone


## Builds the Mario 64-style course into the height map: the big mountain with its spiral
## path (bridges, a lava moat, a slide), a pond, flat pads for the cannon and the Chompy.
## `P` maps a design spot to this world (mirrored worlds flip x).
func _course_heights(w: String, P: Callable) -> void:
	var c: Dictionary = course()
	mountain = Vector2(P.call(48, 52))
	_c_mx = -1.0 if P.call(10, 0).x != 10 else 1.0
	slide = c.get("slide", false)
	ramp_s = {}
	_c_top = {}
	_c_bridge = {}
	_c_mount = {}
	var reach := 22 if c.get("style", "cone") == "pyramid" else int(RAMP_R0 + RAMP_W + 10)
	for z in range(int(mountain.y) - reach, int(mountain.y) + reach + 1):
		for x in range(int(mountain.x) - reach, int(mountain.x) + reach + 1):
			if x < 1 or z < 1 or x >= sx - 1 or z >= sz - 1:
				continue
			var mh := _mountain_h(x, z)
			if mh < 0:
				continue
			var i := x + z * sx
			var cell := Vector2i(x, z)
			if ramp_s.has(cell):
				hmap[i] = int(mh)
				var off := Vector2(x - mountain.x, z - mountain.y).length() - lerpf(RAMP_R0, RAMP_R1, ramp_s[cell])
				if slide and absf(off) <= 1.0:
					_c_top[cell] = ICE   # the slide lane (the outer lane is snow, to walk up)
				else:
					_c_top[cell] = int(c.get("path", DIRT))
			elif mh > hmap[i]:
				hmap[i] = clampi(int(round(mh)), 3, sy - 6)
			else:
				continue
			_c_mount[cell] = true
	# bridges: two short pieces of the path become wooden bridges over a gap
	if c.get("bridges", false):
		for cell in ramp_s:
			var sv: float = ramp_s[cell]
			if (sv > 0.3 and sv < 0.36) or (sv > 0.62 and sv < 0.68):
				var i: int = cell.x + cell.y * sx
				_c_bridge[cell] = hmap[i] - 1
				hmap[i] = maxi(hmap[i] - 5, 4)
				_c_top.erase(cell)
	# a lava moat round the mountain, with one stone bridge where the path starts
	if c.get("moat", false):
		for z in sz:
			for x in sx:
				var d := Vector2(x - mountain.x, z - mountain.y).length()
				if d > RAMP_R0 + RAMP_W + 2.0 and d < RAMP_R0 + RAMP_W + 5.5:
					var i := x + z * sx
					if absf(x - mountain.x) < 2.2 and z > mountain.y:
						hmap[i] = 6
						_c_top[Vector2i(x, z)] = STONE_BRICK
					elif hmap[i] <= 9:
						hmap[i] = 4
						_c_top[Vector2i(x, z)] = LAVA
	# a pond with a sandy edge
	if c.get("pond", false):
		var pc: Vector2i = P.call(30, 76)
		for z in range(pc.y - 7, pc.y + 8):
			for x in range(pc.x - 7, pc.x + 8):
				var d := Vector2(x - pc.x, z - pc.y).length()
				if d < 5.0:
					hmap[x + z * sx] = 5
					_c_top[Vector2i(x, z)] = WATER
				elif d < 6.5:
					hmap[x + z * sx] = 6
					_c_top[Vector2i(x, z)] = SAND
		keep_out.append([Vector2(pc), 7.0])
	# flat pads for the cannon and the Chompy's corner
	for spot in [P.call(56, 82), P.call(80, 84)]:
		for z in range(spot.y - 5, spot.y + 6):
			for x in range(spot.x - 5, spot.x + 6):
				hmap[x + z * sx] = 6
				_c_top.erase(Vector2i(x, z))
	keep_out.append([mountain, float(reach) + 1.0])


## Puts up the course's buildings (after the ground is filled): rails on the mountain path,
## bridges, the cannon and its floating island, the Chompy's fenced corner, and each world's
## own landmark (cabin, haunted mansion, pyramid room, pirate ship, garden).
func _course_build(w: String, P: Callable, theme: int) -> void:
	var c: Dictionary = course()
	var H := int(c.H)
	summit_spot = Vector3(mountain.x + 0.5, H, mountain.y + 0.5)
	# the paths' own top blocks (ponds, the slide, the moat bridge...)
	for cell in _c_top:
		var g := ground_at(cell.x, cell.y)
		if g > 0:
			cells[idx(cell.x, g - 1, cell.y)] = _c_top[cell]
	for cell in _c_bridge:
		var y: int = _c_bridge[cell]
		cells[idx(cell.x, y, cell.y)] = PLANKS
	# the mountain's own rock under its top (white snow cliffs, sandstone, basalt...)
	var rock: int = {"frost": CLOUD, "dunes": SANDSTONE, "moon": MOON_ROCK, "lava": BASALT, "volcano": BASALT, "beach": SANDSTONE,
		"cloud": CLOUD, "swamp": STONE_BRICK}.get(w, -1)
	if rock >= 0:
		for cell in _c_mount:
			var g := ground_at(cell.x, cell.y)
			for y in range(1, g - 1):
				var t := cells[idx(cell.x, y, cell.y)]
				if t != AIR and not t in [IRON, GOLD, DIAMOND]:
					cells[idx(cell.x, y, cell.y)] = rock
			if w == "frost" and not ramp_s.has(cell) and g > 1:   # snowy cliffs: white all the way
				cells[idx(cell.x, g - 1, cell.y)] = CLOUD
	if c.get("stripes", false):   # Candy Kingdom: the mountain is a big layer cake
		for cell in _c_mount:
			var g := ground_at(cell.x, cell.y)
			for y in range(1, g - 1):
				if cells[idx(cell.x, y, cell.y)] != AIR:
					cells[idx(cell.x, y, cell.y)] = [CAKE, CAKE, WOOL_RED, CAKE, FROSTING][y % 5]
	if c.get("style", "cone") != "pyramid":
		# rail posts on the outside of the path, and coins all the way up
		var arc := 0.0
		var last := ramp_point(0)
		var next_coin := 2.0
		var next_post := 1.0
		var steps := 240
		for k in range(1, steps + 1):
			var sv := float(k) / steps
			var pt := ramp_point(sv)
			arc += Vector2(pt.x - last.x, pt.z - last.z).length()
			last = pt
			if arc >= next_coin and sv < 0.97:
				next_coin += 3.4
				var gq := ground_at(floori(pt.x), floori(pt.z))
				if get_cell(floori(pt.x), gq, floori(pt.z)) == AIR:
					coin_spots.append(Vector3(floori(pt.x) + 0.5, gq + 1.0, floori(pt.z) + 0.5))
			if arc >= next_post and not slide:
				next_post += 3.5
				var out := Vector2(pt.x - (mountain.x + 0.5), pt.z - (mountain.y + 0.5)).normalized() * (RAMP_W - 0.5)
				var q := Vector2i(floori(pt.x + out.x), floori(pt.z + out.y))
				if ramp_s.has(q) and not _c_bridge.has(q):
					set_cell(q.x, ground_at(q.x, q.y), q.y, LOG)
		var foot := ramp_point(0)
		var sg := Vector2i(floori(foot.x + 3.0 * _c_mx), floori(foot.z + 2.0))
		signs.append([Vector3(sg.x + 0.5, ground_at(sg.x, sg.y), sg.y + 0.5), "MOUNTAIN PATH\nUp to the\nSUMMIT!"])
		# a few bad guys on the way up (like the bob-ombs on the battlefield)
		var walkers: Array = FOES_BY_WORLD.get(w, FOES_BY_WORLD["default"])
		for sv in [0.22, 0.5, 0.78]:
			var pt := ramp_point(sv)
			var g := ground_at(floori(pt.x), floori(pt.z))
			spawns.append({"kind": walkers[int(sv * 10) % walkers.size()], "pos": Vector3(floori(pt.x) + 0.5, g + 0.01, floori(pt.z) + 0.5)})
	else:
		_pyramid_room(P)
	for i in 6:   # coins ring the summit
		var a := TAU * i / 6.0
		coin_spots.append(summit_spot + Vector3(cos(a) * 3.0, 1.0, sin(a) * 3.0))
	_cannon_and_island(P)
	_chomp_pen(P)
	if c.get("garden", false):
		_garden(P)
	if c.get("cabin", false):
		_cabin(P)
	if c.get("mansion", false):
		_mansion(P)
	if c.get("ship", false):
		_ship(P)
	if c.get("quicksand", false):
		for i in 7:
			var o := _free_spot(4)
			if o.x < 0:
				continue
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					if dx * dx + dz * dz <= 5:
						var g := ground_at(o.x + dx, o.y + dz)
						if g > 1 and get_cell(o.x + dx, g, o.y + dz) == AIR:
							set_cell(o.x + dx, g - 1, o.y + dz, MUD)
			keep_out.append([Vector2(o), 3.0])


## The cannon by the start, and the floating island it shoots you to.
func _cannon_and_island(P: Callable) -> void:
	var cs: Vector2i = P.call(56, 82)
	var g := ground_at(cs.x, cs.y)
	for dz in range(-1, 2):   # a stone ring round the cannon
		for dx in range(-1, 2):
			if dx != 0 or dz != 0:
				set_cell(cs.x + dx, g - 1, cs.y + dz, STONE_BRICK)
	cannon_spot = Vector3(cs.x + 0.5, g, cs.y + 0.5)
	keep_out.append([Vector2(cs), 3.0])
	signs.append([cannon_spot + Vector3(2.5 * _c_mx, 0, 1.5), "CANNON!\nWalk in, aim,\nJUMP to fire!"])
	var ic: Vector2i = P.call(22, 86)
	var iy := 21
	var top: int = top_block if top_block != LAVA else BASALT
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			var d := Vector2(dx, dz).length()
			if d <= 4.6:
				set_cell(ic.x + dx, iy - 1, ic.y + dz, top)
			if d <= 3.6:
				set_cell(ic.x + dx, iy - 2, ic.y + dz, sub_block if sub_block != top else STONE)
			if d <= 2.4:
				set_cell(ic.x + dx, iy - 3, ic.y + dz, STONE)
			if d <= 1.2:
				set_cell(ic.x + dx, iy - 4, ic.y + dz, STONE)
	island_spot = Vector3(ic.x + 0.5, iy, ic.y + 0.5)
	set_cell(ic.x + 2, iy + 2, ic.y - 2, MYSTERY)   # a power-up up there
	for i in 8:
		var a := TAU * i / 8.0
		coin_spots.append(island_spot + Vector3(cos(a) * 3.2, 1.0, sin(a) * 3.2))
	keep_out.append([Vector2(ic), 6.0])


## The Chompy on its post in a fenced corner, guarding a ? block (like Mario 64's Chain Chomp).
func _chomp_pen(P: Callable) -> void:
	var c: Vector2i = P.call(80, 84)
	var g := ground_at(c.x, c.y)
	var gap_x := -4 if _c_mx > 0 else 4   # the opening faces the start
	for k in range(-4, 5):
		for edge in [Vector2i(k, -4), Vector2i(k, 4), Vector2i(-4, k), Vector2i(4, k)]:
			if edge.x == gap_x and absi(edge.y) <= 1:
				continue
			set_cell(c.x + edge.x, g, c.y + edge.y, PLANKS)
			if (edge.x + edge.y) % 2 == 0:
				set_cell(c.x + edge.x, g + 1, c.y + edge.y, LOG)
	chomp_spot = Vector3(c.x + 0.5, g + 0.01, c.y + 0.5)
	var bx := c.x - gap_x / 2
	set_cell(bx, g, c.y - 3, GOLD_BLOCK)
	set_cell(bx, g + 3, c.y - 3, MYSTERY)
	for i in 5:
		coin_spots.append(Vector3(c.x + 0.5 + (i - 2) * 1.2, g + 1.0, c.y + 2.5))
	keep_out.append([Vector2(c), 7.0])


## A flower garden with a little fence by the start (Bob-omb Battlefield style).
func _garden(P: Callable) -> void:
	var a: Vector2i = P.call(29, 88)
	var b: Vector2i = P.call(36, 94)
	var x0 := mini(a.x, b.x)
	var x1 := maxi(a.x, b.x)
	for x in range(x0, x1 + 1):
		for z in range(a.y, b.y + 1):
			var edge := x == x0 or x == x1 or z == a.y or z == b.y
			var g := ground_at(x, z)
			if edge and not (z == a.y and absi(x - (x0 + x1) / 2) <= 0):
				set_cell(x, g, z, PLANKS)
			elif not edge and (x + z) % 2 == 0:
				prop(["flower_pink", "flower_blue", "flower_white", "flower_pink"][(x * 3 + z) % 4], Vector3(x + 0.5, g, z + 0.5), 0.6)
	keep_out.append([Vector2((x0 + x1) * 0.5, (a.y + b.y) * 0.5), 6.0])


## Frosty Peaks: a log cabin with a snowy roof by the bottom of the slide.
func _cabin(P: Callable) -> void:
	var c: Vector2i = P.call(69, 77)
	var g := ground_at(c.x, c.y)
	_house(c, g, 7, 6, 3, LOG, SNOW, WINDOW)
	landmark = Vector3(c.x + 0.5, g, c.y + 0.5)
	coin_spots.append(landmark + Vector3(0, 1.0, 0))
	keep_out.append([Vector2(c), 7.0])


## A spooky two-floor mansion with ghosts inside.
func _mansion(P: Callable) -> void:
	var c: Vector2i = P.call(68, 76)
	var g := ground_at(c.x, c.y)
	_house(c, g, 11, 9, 7, LOG, STONE_BRICK, WINDOW)
	for dx in range(-4, 5):   # the upstairs floor (with a hole for the stairs)
		for dz in range(-3, 4):
			if not (dx >= 2 and dz <= 0):
				set_cell(c.x + dx, g + 3, c.y + dz, PLANKS)
	for k in 3:   # stairs up
		set_cell(c.x + 3, g + k, c.y - 3 + k, PLANKS)
	landmark = Vector3(c.x + 0.5, g, c.y + 0.5)
	spawns.append({"kind": "boohoo", "pos": landmark + Vector3(-2, 4.01, 0)})
	spawns.append({"kind": "boohoo", "pos": landmark + Vector3(1.5, 0.01, 1.5)})
	for i in 4:
		coin_spots.append(landmark + Vector3(-3 + i * 1.5, 5.0, 1.5))
	keep_out.append([Vector2(c), 9.0])


## A box house: walls of `wall`, a stepped roof of `roof`, windows, a door at the front (+z).
func _house(c: Vector2i, g: int, w: int, d: int, hgt: int, wall: int, roof: int, win: int) -> void:
	var hx := w / 2
	var hz := d / 2
	for y in range(g, g + hgt):
		for dx in range(-hx, hx + 1):
			for dz in range(-hz, hz + 1):
				if absi(dx) != hx and absi(dz) != hz:
					continue
				var t := wall
				if y == g + 1 and dx % 3 == 0 and absi(dx) != hx:
					t = win
				if dz == hz and absi(dx) <= 1 and y < g + 2:
					t = AIR   # the door
				set_cell(c.x + dx, y, c.y + dz, t)
	for k in hz + 2:   # the roof, in steps
		var za := -hz - 1 + k
		var zb := hz + 1 - k
		if za > zb:
			break
		for dx in range(-hx - 1, hx + 2):
			set_cell(c.x + dx, g + hgt + k, c.y + za, roof)
			set_cell(c.x + dx, g + hgt + k, c.y + zb, roof)


## Beach Bay: an old pirate ship sitting in the bay.
func _ship(P: Callable) -> void:
	var a: Vector2i = P.call(7, 46)
	var b: Vector2i = P.call(22, 52)
	var x0 := mini(a.x, b.x)
	var x1 := maxi(a.x, b.x)
	var zc := (a.y + b.y) / 2
	var deck := 6
	for x in range(x0, x1 + 1):
		var t := float(x - x0) / float(x1 - x0)
		var half := int(round(3.0 * sin(t * PI) + 0.4))
		for dz in range(-half, half + 1):
			for y in range(3, deck):
				if absi(dz) == half or y == 3:
					set_cell(x, y, zc + dz, PLANKS)
			set_cell(x, deck - 1, zc + dz, PLANKS)
			if absi(dz) == half:
				set_cell(x, deck, zc + dz, PLANKS)   # the rail
	for mxx in [x0 + (x1 - x0) / 3, x0 + 2 * (x1 - x0) / 3]:
		for y in range(deck, deck + 7):
			set_cell(mxx, y, zc, LOG)
		for y in range(deck + 3, deck + 7):
			for dz in range(-2, 3):
				set_cell(mxx + 1, y, zc + dz, WOOL_WHITE)
	landmark = Vector3((x0 + x1) / 2 + 0.5, deck, zc + 0.5)
	for i in 5:
		coin_spots.append(Vector3(x0 + 2.5 + i * 2.5, deck + 1.0, zc + 0.5))
	spawns.append({"kind": "skelly", "pos": Vector3(x0 + 3.5, deck + 0.01, zc + 0.5)})
	keep_out.append([Vector2((x0 + x1) * 0.5, zc), 10.0])


## Shifting Sand Land: a tunnel into the pyramid and a treasure room inside.
func _pyramid_room(P: Callable) -> void:
	var mxz := Vector2i(int(mountain.x), int(mountain.y))
	for dz in range(5, 23):   # the tunnel from the south side
		for dx in range(-1, 2):
			for y in range(6, 9):
				set_cell(mxz.x + dx, y, mxz.y + dz, AIR)
	for dz in range(-3, 6):   # the treasure room
		for dx in range(-4, 5):
			for y in range(6, 11):
				set_cell(mxz.x + dx, y, mxz.y + dz, AIR)
			set_cell(mxz.x + dx, 5, mxz.y + dz, GOLD_BLOCK if (dx + dz) % 2 == 0 else SANDSTONE)
	set_cell(mxz.x, 9, mxz.y, MYSTERY)
	landmark = Vector3(mxz.x + 0.5, 6, mxz.y + 0.5)
	for i in 6:
		coin_spots.append(landmark + Vector3(-3 + i * 1.2, 1.0, 3.0))
	spawns.append({"kind": "mummy", "pos": landmark + Vector3(2, 0.01, -1)})
	var sgz := mxz.y + 23
	signs.append([Vector3(mxz.x + 2.5, ground_at(mxz.x + 2, sgz), sgz + 0.5), "PYRAMID\nClimb it, or\ngo inside!"])


## A big open world: rolling hills, trees, five star challenges and Krag Jr.'s castle.
## Frosty Peaks is a mirror image of the layout so it feels like a new place.
## Which of the 8 open-world layouts a world uses: bit 1 = flipped left/right, bit 2 = camp and
## cave swapped, bit 4 = tower and sky steps swapped. Worlds next to each other never match;
## Meadow keeps the first layout, and the old flipped worlds (Frosty Peaks...) stay flipped.
static func layout_of(w: String) -> int:
	var i := OPEN_WORLDS.find(w)
	if i <= 0:
		return 0
	var lay := (i * 5) % 8
	if w in ["frost", "moon", "candy", "cloud", "crystal"]:
		lay |= 1
	return lay


func generate_open(w: String) -> void:
	world = w
	open = true
	chunked = true   # flat tops are drawn as one quad instead of a whole cube (see _classify)
	CH = 128         # ... as one big chunk: more chunks meant more draw calls than they saved
	sx = OPEN_S
	sy = 40
	sz = OPEN_S
	width = sx
	rng.seed = {"meadow": 2026, "frost": 4242, "dunes": 9001, "swamp": 6666, "moon": 1969,
		"lava": 6161, "candy": 7777, "beach": 8181, "jungle": 9393, "cloud": 1010, "toys": 4680, "crystal": 4681, "wonder": 1313, "bombs": 1414, "fort": 1515, "volcano": 1616, "giant": 1717, "city": 1818, "pirate": 1919, "dino": 2020, "spooky": 2121, "disco": 2222, "circus": 2323, "sports": 2424, "west": 2525, "factory": 2626, "hive": 2727, "clock": 2828, "festival": 2930, "splash": 3030, "train": 3131, "knight": 3232, "pinball": 3333, "rink": 3434, "games": 3541, "playground": 3636, "bath": 3737, "funhouse": 3838, "ninja": 3939, "windy": 4040, "junk": 4141, "farm": 4242, "wizard": 4343, "safari": 4444, "reef": 4545, "dream": 4646, "party": 4747, "shroom": 4848, "icecream": 4949, "artpark": 5050, "alien": 5153, "pizza": 5252, "pyramid": 5353, "dragon": 5454, "herocity": 5555, "robolab": 5656, "skatepark": 5757, "trucks": 5858, "gooey": 5961, "studio": 6060, "firestation": 6161, "construction": 6262, "treehouse": 6363, "bakery": 6464, "unicorn": 6565, "puppy": 6666, "police": 6767, "raceway": 6868, "campsite": 6969, "northpole": 7070, "library": 7171, "magicshow": 7272, "themepark": 7373, "subbay": 7474, "spacestation": 7575, "pixelpark": 7678, "chocofactory": 7787, "rainbowhills": 7878, "nightforest": 7980, "kittytown": 8080, "airport": 8181, "gumland": 8282, "frogpond": 8383, "breakfast": 8484, "market": 8585, "school": 8686, "bombfactory": 8787, "pipeland": 8888, "laundry": 8989, "rainyday": 9292, "minigolf": 9595, "snowfort": 9696, "pollenpark": 9090, "tiki": 9191, "diner": 9494, "noodle": 9797, "potty": 9999, "lighthouse": 10202, "taco": 10303, "popcornpalace": 9898, "bouncycastle": 10101}[w]
	top_block = {"meadow": GRASS, "frost": SNOW, "dunes": SAND, "swamp": SWAMP_GRASS, "moon": MOON_DUST,
		"lava": BASALT, "candy": FROSTING, "beach": SAND, "jungle": GRASS, "cloud": CLOUD, "toys": WOOL_GREEN, "crystal": STONE, "wonder": GRASS, "bombs": GRASS, "fort": GRASS, "volcano": BASALT, "giant": GRASS, "city": ROAD, "pirate": SAND, "dino": GRASS, "spooky": SWAMP_GRASS, "disco": WOOL_BLACK, "circus": GRASS, "sports": GRASS, "west": SAND, "factory": STONE_BRICK, "hive": GRASS, "clock": STONE_BRICK, "festival": GRASS, "splash": SAND, "train": GRASS, "knight": GRASS, "pinball": FELT, "rink": SNOW, "games": PLANKS, "playground": GRASS, "bath": WOOL_WHITE, "funhouse": SANDSTONE, "ninja": GRASS, "windy": GRASS, "junk": DIRT, "farm": GRASS, "wizard": SWAMP_GRASS, "safari": GRASS, "reef": SAND, "dream": WOOL_BLUE, "party": GRASS, "shroom": GRASS, "icecream": SAND, "artpark": GRASS, "alien": MOON_DUST, "pizza": GRASS, "pyramid": SAND, "dragon": GRASS, "herocity": GRASS, "robolab": GRASS, "skatepark": GRASS, "trucks": GRASS, "gooey": GRASS, "studio": GRASS, "firestation": GRASS, "construction": DIRT, "treehouse": GRASS, "bakery": GRASS, "unicorn": GRASS, "puppy": GRASS, "police": GRASS, "raceway": GRASS, "campsite": GRASS, "northpole": SNOW, "library": GRASS, "magicshow": GRASS, "themepark": GRASS, "subbay": SAND, "spacestation": MOON_DUST, "pixelpark": WOOL_GREEN, "chocofactory": MUD, "rainbowhills": GRASS, "nightforest": GRASS, "kittytown": GRASS, "airport": GRASS, "gumland": FROSTING, "frogpond": SWAMP_GRASS, "breakfast": PLANKS, "market": STONE_BRICK, "school": GRASS, "bombfactory": WOOL_BLUE, "pipeland": GRASS, "laundry": POOL_TILE, "rainyday": GRASS, "minigolf": GRASS, "snowfort": SNOW, "pollenpark": GRASS, "tiki": SAND, "diner": WOOL_WHITE, "noodle": GRASS, "potty": POOL_TILE, "lighthouse": SAND, "taco": SANDSTONE, "popcornpalace": WOOL_RED, "bouncycastle": WOOL_GREEN}[w]
	sub_block = {"meadow": DIRT, "frost": DIRT, "dunes": SANDSTONE, "swamp": MUD, "moon": MOON_ROCK,
		"lava": BASALT, "candy": CAKE, "beach": SANDSTONE, "jungle": DIRT, "cloud": CLOUD, "toys": WOOL_BLUE, "crystal": STONE, "wonder": WOOL_YELLOW, "bombs": DIRT, "fort": STONE, "volcano": BASALT, "giant": DIRT, "city": STONE, "pirate": SANDSTONE, "dino": DIRT, "spooky": DIRT, "disco": WOOL_BLUE, "circus": DIRT, "sports": DIRT, "west": SANDSTONE, "factory": STONE, "hive": DIRT, "clock": STONE, "festival": DIRT, "splash": SANDSTONE, "train": DIRT, "knight": DIRT, "pinball": STEEL, "rink": ICE, "games": LOG, "playground": DIRT, "bath": STONE_BRICK, "funhouse": SAND, "ninja": DIRT, "windy": DIRT, "junk": DIRT, "farm": DIRT, "wizard": DIRT, "safari": DIRT, "reef": SANDSTONE, "dream": WOOL_WHITE, "party": DIRT, "shroom": DIRT, "icecream": SANDSTONE, "artpark": DIRT, "alien": MOON_ROCK, "pizza": DIRT, "pyramid": SANDSTONE, "dragon": DIRT, "herocity": DIRT, "robolab": STONE, "skatepark": DIRT, "trucks": DIRT, "gooey": DIRT, "studio": DIRT, "firestation": DIRT, "construction": DIRT, "treehouse": DIRT, "bakery": DIRT, "unicorn": DIRT, "puppy": DIRT, "police": DIRT, "raceway": DIRT, "campsite": DIRT, "northpole": DIRT, "library": DIRT, "magicshow": DIRT, "themepark": DIRT, "subbay": SANDSTONE, "spacestation": MOON_ROCK, "pixelpark": DIRT, "chocofactory": CAKE, "rainbowhills": DIRT, "nightforest": DIRT, "kittytown": DIRT, "airport": DIRT, "gumland": CAKE, "frogpond": MUD, "breakfast": DIRT, "market": DIRT, "school": DIRT, "bombfactory": STONE, "pipeland": DIRT, "laundry": WOOL_WHITE, "rainyday": DIRT, "minigolf": DIRT, "snowfort": DIRT, "pollenpark": DIRT, "tiki": SANDSTONE, "diner": WOOL_BLACK, "noodle": DIRT, "potty": WOOL_WHITE, "lighthouse": SANDSTONE, "taco": BRICK, "popcornpalace": BANNER_BLOCK, "bouncycastle": WOOL_WHITE}[w]
	var theme: int = {"meadow": PLANKS, "frost": SNOW, "dunes": SANDSTONE, "swamp": LOG, "moon": IRON_BLOCK,
		"lava": STONE_BRICK, "candy": CANDY_CANE, "beach": PLANKS, "jungle": LOG, "cloud": GOLD_BLOCK, "toys": WOOL_RED, "crystal": DIAMOND_BLOCK, "wonder": WOOL_WHITE, "bombs": WOOL_BLUE, "fort": STONE_BRICK, "volcano": BRICK, "giant": LOG, "city": IRON_BLOCK, "pirate": PLANKS, "dino": LOG, "spooky": STONE_BRICK, "disco": GOLD_BLOCK, "circus": WOOL_RED, "sports": WOOL_BLUE, "west": PLANKS, "factory": IRON_BLOCK, "hive": GOLD_BLOCK, "clock": GOLD_BLOCK, "festival": WOOL_RED, "splash": WOOL_BLUE, "train": LOG, "knight": STONE_BRICK, "pinball": GOLD_BLOCK, "rink": WOOL_RED, "games": WOOL_YELLOW, "playground": WOOL_YELLOW, "bath": WOOL_BLUE, "funhouse": WOOL_RED, "ninja": PLANKS, "windy": PLANKS, "junk": IRON_BLOCK, "farm": PLANKS, "wizard": STONE_BRICK, "safari": SANDSTONE, "reef": SAPPHIRE_BLOCK, "dream": STAR_BLOCK, "party": CAKE, "shroom": WOOL_RED, "icecream": FROSTING, "artpark": WOOL_YELLOW, "alien": NEON, "pizza": BRICK, "pyramid": SANDSTONE, "dragon": STONE_BRICK, "herocity": BRICK, "robolab": COPPER, "skatepark": STRIPES, "trucks": WOOL_BLACK, "gooey": WOOL_GREEN, "studio": BRICK, "firestation": BRICK, "construction": WOOL_YELLOW, "treehouse": PLANKS, "bakery": WOOL_WHITE, "unicorn": WOOL_BLUE, "puppy": WOOL_RED, "police": STONE_BRICK, "raceway": WOOL_RED, "campsite": LOG, "northpole": WOOL_RED, "library": PLANKS, "magicshow": PLANKS, "themepark": PLANKS, "subbay": PLANKS, "spacestation": PLANKS, "pixelpark": PLANKS, "chocofactory": PLANKS, "rainbowhills": PLANKS, "nightforest": PLANKS, "kittytown": PLANKS, "airport": PLANKS, "gumland": PLANKS, "frogpond": PLANKS, "breakfast": PLANKS, "market": PLANKS, "school": PLANKS, "bombfactory": PLANKS, "pipeland": PLANKS, "laundry": PLANKS, "rainyday": PLANKS, "minigolf": PLANKS, "snowfort": PLANKS, "pollenpark": PLANKS, "tiki": PLANKS, "diner": PLANKS, "noodle": PLANKS, "potty": PLANKS, "lighthouse": PLANKS, "taco": PLANKS, "popcornpalace": PLANKS, "bouncycastle": PLANKS}[w]
	var foe2: String = {"meadow": "grumbler", "frost": "penguin", "dunes": "scorpion", "swamp": "skelly", "moon": "grumbler",
		"lava": "grumbler", "candy": "hopper", "beach": "scorpion", "jungle": "hopper", "cloud": "grumbler", "toys": "roller", "crystal": "skelly", "wonder": "hopper", "bombs": "grumbler", "fort": "grumbler", "volcano": "grumbler", "giant": "hopper", "city": "roller", "pirate": "skelly", "dino": "hopper", "spooky": "boohoo", "disco": "hopper", "circus": "roller", "sports": "grumbler", "west": "scorpion", "factory": "roller", "hive": "grumbler", "clock": "roller", "festival": "hopper", "splash": "penguin", "train": "roller", "knight": "skelly", "pinball": "roller", "rink": "penguin", "games": "roller", "playground": "hopper", "bath": "hopper", "funhouse": "roller", "ninja": "skelly", "windy": "hopper", "junk": "roller", "farm": "hopper", "wizard": "skelly", "safari": "roller", "reef": "hopper", "dream": "skelly", "party": "hopper", "shroom": "skelly", "icecream": "hopper", "artpark": "roller", "alien": "spiky", "pizza": "roller", "pyramid": "skelly", "dragon": "hopper", "herocity": "roller", "robolab": "spiky", "skatepark": "hopper", "trucks": "roller", "gooey": "grumbler", "studio": "roller", "firestation": "grumbler", "construction": "spiky", "treehouse": "hopper", "bakery": "roller", "unicorn": "hopper", "puppy": "roller", "police": "spiky", "raceway": "roller", "campsite": "hopper", "northpole": "penguin", "library": "skelly", "magicshow": "hopper", "themepark": "roller", "subbay": "spiky", "spacestation": "hopper", "pixelpark": "roller", "chocofactory": "hopper", "rainbowhills": "hopper", "nightforest": "skelly", "kittytown": "roller", "airport": "hopper", "gumland": "roller", "frogpond": "hopper", "breakfast": "roller", "market": "roller", "school": "hopper", "bombfactory": "grumbler", "pipeland": "grumbler", "laundry": "hopper", "rainyday": "grumbler", "minigolf": "grumbler", "snowfort": "grumbler", "pollenpark": "hopper", "tiki": "grumbler", "diner": "grumbler", "noodle": "hopper", "potty": "hopper", "lighthouse": "grumbler", "taco": "grumbler", "popcornpalace": "hopper", "bouncycastle": "hopper"}[w]
	# every world gets one of 8 layouts (see layout_of): left/right flipped, and the camp/cave and
	# tower/sky steps swapped round, so the challenges are somewhere new in each world
	layout = layout_of(w)
	var mirror := (layout & 1) == 1
	var P := func(x: int, z: int) -> Vector2i: return Vector2i(sx - 1 - x if mirror else x, z)
	var start: Vector2i = P.call(48, 86)
	var west_low: Vector2i = P.call(18, 64)
	var west_high: Vector2i = P.call(16, 32)
	var east_low: Vector2i = P.call(77, 62)
	var east_high: Vector2i = P.call(78, 36)
	var swap_w := (layout & 2) != 0
	var swap_e := (layout & 4) != 0
	var camp: Vector2i = west_high if swap_w else west_low
	var cave: Vector2i = west_low if swap_w else west_high
	var tower: Vector2i = east_high if swap_e else east_low
	var steps: Vector2i = east_low if swap_e else east_high
	var to_wl := [start, P.call(30, 72), west_low]
	var to_wh := [start, P.call(28, 72), P.call(24, 44), west_high]
	var to_el := [start, east_low]
	var to_eh := [start, P.call(70, 70), east_high]
	arena = Rect2(30, 3, 36, 23)
	arena_y = 6
	var gate_front := Vector2i(int(arena.get_center().x), int(arena.end.y) + 3)
	# the paths from the start: round the big mountain, not over it (coins show the way)
	var trails := [to_wh if swap_w else to_wl, to_eh if swap_e else to_el, to_wl if swap_w else to_wh,
		to_el if swap_e else to_eh, [start, P.call(28, 72), P.call(24, 42), P.call(34, 32), gate_front],
		[start, P.call(48, 70)]]
	var cloud_bridges := {}
	cells.resize(sx * sy * sz)
	cells.fill(AIR)
	heights.resize(sx)
	heights.fill(6)
	hmap.resize(sx * sz)
	var craters := []
	if w == "moon":
		for i in 9:
			craters.append([Vector2(rng.randf_range(8, sx - 8), rng.randf_range(30, sz - 8)), rng.randf_range(3.5, 7.0), rng.randf_range(2.5, 4.0)])
	var n := FastNoiseLite.new()
	n.seed = rng.seed
	n.frequency = 0.03
	n.fractal_octaves = 3
	# flat places: [center, radius, height]; nothing random (trees, rocks, bad guys) grows there
	var flats := [[start, 9, 6], [camp, 9, 6], [tower, 6, 6], [steps, 10, 6], [cave, 12, 6]]
	keep_out = []
	for fl in flats:
		keep_out.append([Vector2(fl[0]), float(fl[1]) + 3.0])
	for z in sz:
		for x in sx:
			# gentle rolling ground: the course's big shapes (mountain, pads, ponds) come after
			var h := 6.0 + n.get_noise_2d(x, z) * 3.0
			if w == "frost":
				h += 0.5 + absf(n.get_noise_2d(x * 0.5 + 300, z * 0.5)) * 2.5   # snowdrifts
			elif w == "swamp":
				h = 5.0 + n.get_noise_2d(x, z) * 3.0   # low and boggy
			elif w == "lava":   # rough rocky ground with low lava pools
				h = 6.0 + n.get_noise_2d(x, z) * 5.0
			elif w == "candy":   # round cake hills
				h = 6.0 + absf(n.get_noise_2d(x * 0.7, z * 0.7)) * 5.0 - 1.0
			elif w == "beach":   # sloping down to the bay in the west
				h = 6.0 + n.get_noise_2d(x, z) * 2.5 - clampf((30 - x) * 0.12, 0, 3.5)
			elif w == "jungle":   # bumpy and lush
				h = 6.5 + n.get_noise_2d(x * 1.3, z * 1.3) * 3.0
			elif w == "toys":   # flat play-mat squares at different heights, like stacked blocks
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 6.0) * 6.0, floorf(z / 6.0) * 6.0)) * 4.0)
			elif w == "fort":   # big square stone terraces, like the floors of a fortress
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 8.0) * 8.0, floorf(z / 8.0) * 8.0)) * 5.0)
			elif w == "bouncycastle":   # a soft green bouncy floor with a yellow path and stripy bounce houses, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "popcornpalace":   # a soft red carpet floor with gold carpet paths, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "taco":   # a sunny sandstone fiesta plaza with blue and white painted tile patches, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "lighthouse":   # warm golden sand with wooden boardwalk paths, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "potty":   # a shiny blue and white tiled park floor with sparkly white tile patches, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "noodle":   # green picnic grass with a golden noodle road and red and white checked picnic cloths, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "diner":   # a shiny white diner floor with black and white checker patches, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "tiki":   # sunny island sand, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "pollenpark":   # a soft green lawn, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "snowfort":   # a snowy playground with icy slide paths, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "minigolf":   # a sunny green lawn with red brick paths, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "rainyday":   # a wet green lawn with grey streets, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "laundry":   # a big blue and white tile floor, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "pipeland":   # green rolling hills, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "bombfactory":   # a big blue factory floor, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "school":   # a sunny green school yard, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "market":   # a big tiled shop floor, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "breakfast":   # a big wooden kitchen table, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "frogpond":   # a soggy green pond meadow, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "gumland":   # a pink frosting field, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "airport":   # a windy green airfield, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "kittytown":   # a sunny kitty lawn, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "nightforest":   # a dark forest floor, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "rainbowhills":   # green rainbow hills, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "chocofactory":   # a chocolate floor, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "pixelpark":   # a pixel park lawn, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "spacestation":   # a moon dust deck, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "subbay":   # a sandy bay, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "themepark":   # a theme park, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "magicshow":   # a magic show garden, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "library":   # a library garden, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "northpole":   # a snowy toy village, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 1.9)
			elif w == "campsite":   # a woodland campsite, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 20.0) * 20.0, floorf(z / 20.0) * 20.0)) * 2.0)
			elif w == "raceway":   # a race park, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 24.0) * 24.0, floorf(z / 24.0) * 24.0)) * 2.0)
			elif w == "police":   # a town square, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 2.0)
			elif w == "puppy":   # a grassy dog park, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 2.0)
			elif w == "unicorn":   # a rainbow meadow, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 2.0)
			elif w == "bakery":   # a bakery garden, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 2.0)
			elif w == "treehouse":   # a forest floor, in wide gentle steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 2.0)
			elif w == "construction":   # a dusty building site, in wide flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 2.0)
			elif w == "firestation":   # a fire station yard, in wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 24.0) * 24.0, floorf(z / 24.0) * 24.0)) * 2.0)
			elif w == "studio":   # a movie studio lot, in big flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 26.0) * 26.0, floorf(z / 26.0) * 26.0)) * 2.5)
			elif w == "gooey":   # a gooey green gulch, in soft wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 18.0) * 18.0, floorf(z / 18.0) * 18.0)) * 3.0)
			elif w == "trucks":   # a bumpy muddy rally field, in big wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 22.0) * 22.0, floorf(z / 22.0) * 22.0)) * 3.0)
			elif w == "skatepark":   # a sunny skate park, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 18.0) * 18.0, floorf(z / 18.0) * 18.0)) * 3.0)
			elif w == "robolab":   # the yard of a big robot lab, in flat square steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 20.0) * 20.0, floorf(z / 20.0) * 20.0)) * 3.0)
			elif w == "herocity":   # a park in the middle of the city, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "dragon":   # green dragon valley hills, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "pyramid":   # sandy dunes round the pyramids, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "pizza":   # sunny little hills round the plaza, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "alien":   # a dusty alien plain, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "artpark":   # a big green park, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "icecream":   # a sunny sandy island, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "shroom":   # a mossy forest floor, in low wide steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "party":   # a big party lawn, in low flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "dream":   # soft rolling blanket hills
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "reef":   # a sandy sea floor, in gentle wavy steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 12.0) * 12.0, floorf(z / 12.0) * 12.0)) * 4.0)
			elif w == "safari":   # a wide golden plain, in low flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 16.0) * 16.0, floorf(z / 16.0) * 16.0)) * 3.0)
			elif w == "wizard":   # an enchanted wood, in wide flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 13.0) * 13.0, floorf(z / 13.0) * 13.0)) * 4.0)
			elif w == "farm":   # rolling farmland, in wide flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 15.0) * 15.0, floorf(z / 15.0) * 15.0)) * 3.5)
			elif w == "junk":   # a big junkyard, in wide flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "windy":   # a breezy hill, in wide flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "ninja":   # a quiet garden, in wide flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "funhouse":   # a big fairground yard, in flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "bath":   # a giant tiled bathroom floor, in flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "playground":   # big flat lawns, in steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "games":   # a big wooden games table, in flat steps
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "rink":   # big flat snowy terraces (a puck slides a long way)
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 14.0) * 14.0, floorf(z / 14.0) * 14.0)) * 4.0)
			elif w == "pinball":   # big flat table tops, a step up or down between them
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 12.0) * 12.0, floorf(z / 12.0) * 12.0)) * 4.0)
			elif w == "disco":   # big flat dance floors, a step up or down between them
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 10.0) * 10.0, floorf(z / 10.0) * 10.0)) * 4.0)
			elif w == "spooky":   # low, rolling graveyard hills
				h = 6.0 + n.get_noise_2d(x * 0.9, z * 0.9) * 3.5
			elif w == "dino":   # a wide green valley with tar pits in the low spots
				h = 6.0 + n.get_noise_2d(x * 0.7, z * 0.7) * 5.0
			elif w == "pirate":   # sandy islands in a shallow blue sea
				h = 5.0 + n.get_noise_2d(x * 0.8, z * 0.8) * 5.0
			elif w == "city":   # flat city blocks, some a step or two higher
				h = 6.0 + floorf(absf(n.get_noise_2d(floorf(x / 12.0) * 12.0, floorf(z / 12.0) * 12.0)) * 3.5)
			elif w == "giant":   # great big rolling hills
				h = 6.0 + absf(n.get_noise_2d(x * 0.6, z * 0.6)) * 7.0
			elif w == "volcano":   # black rock broken up by lots of lava pools
				h = 6.0 + n.get_noise_2d(x * 1.5, z * 1.5) * 5.5
			elif w == "bombs":   # a grassy battlefield: gentle hills and flat fields
				h = 6.0 + n.get_noise_2d(x * 0.8, z * 0.8) * 3.0
			elif w == "wonder":   # rolling bouncy hills
				h = 6.0 + sin(x * 0.18) * 1.5 + cos(z * 0.15) * 1.5 + n.get_noise_2d(x, z) * 1.5
			elif w == "crystal":   # rocky cave floor
				h = 6.0 + n.get_noise_2d(x * 1.2, z * 1.2) * 4.0
			elif w == "moon":   # flat dusty plains with round craters
				h = 7.0 + n.get_noise_2d(x * 0.6, z * 0.6) * 2.5
				for cr in craters:
					var cd := Vector2(x, z).distance_to(cr[0])
					if cd < cr[1]:
						h -= cos(cd / cr[1] * PI * 0.5) * cr[2]
					elif cd < cr[1] + 1.5:
						h += 1.0   # the rim
			for f in flats:
				var d := Vector2(x - f[0].x, z - f[0].y).length()
				if d < f[1]:
					h = f[2]
				elif d < f[1] + 6:
					h = lerpf(f[2], h, (d - f[1]) / 6.0)
			# the castle sits on flat ground too
			var ad := maxf(maxf(arena.position.x - 4 - x, x - arena.end.x - 4), maxf(arena.position.y - 4 - z, z - arena.end.y - 4))
			if ad < 0:
				h = arena_y
			elif ad < 6:
				h = lerpf(arena_y, h, ad / 6.0)
			hmap[x + z * sx] = clampi(int(round(h)), 3, 14)
			if w == "cloud":   # floating cloud islands: holes down to the sky
				var keep := n.get_noise_2d(x * 1.4 + 500, z * 1.4) > -0.12 or ad < 3
				for f in flats:
					if Vector2(x - f[0].x, z - f[0].y).length() < f[1] + 2:
						keep = true
				if Vector2(x, z).distance_to(Vector2(P.call(48, 52))) < RAMP_R0 + RAMP_W + 4:
					keep = true
				for pad in [P.call(56, 82), P.call(80, 84)]:
					if Vector2(x, z).distance_to(Vector2(pad)) < 6.5:
						keep = true
				if not keep:
					for ln in trails:
						for k in ln.size() - 1:
							if _near_line(Vector2(x, z), Vector2(ln[k]), Vector2(ln[k + 1]), 1.6):
								cloud_bridges[Vector2i(x, z)] = true   # a wooden bridge between the cloud islands
				hmap[x + z * sx] = 6 if keep or cloud_bridges.has(Vector2i(x, z)) else 0
	# the Mario 64-style course: the big mountain with its spiral path, ponds, pads
	_course_heights(w, P)
	for cb in cloud_bridges:
		if not _c_mount.has(cb):
			_c_bridge[cb] = 5
	# the secret cave is inside a big hill
	for z in sz:
		for x in sx:
			var d := Vector2(x - cave.x, z - cave.y).length()
			if d < 9:
				hmap[x + z * sx] = maxi(hmap[x + z * sx], 6 + int(round(cos(d / 9.0 * PI * 0.5) * 9)))
	# fill the ground
	for z in sz:
		for x in sx:
			var h := hmap[x + z * sx]
			if h <= 0:
				continue   # a hole in the clouds
			if w == "cloud":   # thin fluffy islands floating in the sky
				if _c_bridge.has(Vector2i(x, z)):
					continue   # a plank bridge (put in by _course_build)
				for y in range(3, h):
					cells[idx(x, y, z)] = CLOUD
				continue
			cells[idx(x, 0, z)] = BEDROCK
			for y in range(1, h):
				var t := STONE
				if y >= h - 2:
					t = sub_block
				if y == h - 1:
					t = top_block
					if w == "frost" and h <= 4:
						t = ICE   # frozen ponds in the low spots
					elif w in ["swamp", "dino"] and h <= 4:
						t = MUD   # muddy bog in the low spots
					elif w in ["lava", "volcano"] and h <= 4:
						t = LAVA   # lava pools: don't touch!
					elif w in ["beach", "pirate"] and h <= 4:
						t = WATER   # the sea and rock pools (shallow: you can wade)
					elif w == "candy" and h >= 11:
						t = WOOL_WHITE   # whipped cream on the tallest hills
				if t == STONE:
					t = _ore(x, y)
				cells[idx(x, y, z)] = t
	_castle(theme)
	_camp(camp, foe2)
	_tower(tower, theme)
	_cave(cave)
	_sky_steps(steps, theme)
	_fortress(tower)
	_course_build(w, P, theme)
	# coins: trails from the start to every challenge (round the mountain), and the COIN HUNT star at the start
	for ln in trails:
		for seg in ln.size() - 1:
			var a := Vector2(ln[seg])
			var b := Vector2(ln[seg + 1])
			var k := 3.0 if seg == 0 else 0.0
			var last_seg: bool = seg == ln.size() - 2
			while k < a.distance_to(b) - (4.0 if last_seg else 0.0):
				var q := a.lerp(b, k / a.distance_to(b))
				var g := ground_at(int(q.x), int(q.y))
				if g > 0 and get_cell(int(q.x), g, int(q.y)) == AIR and get_cell(int(q.x), g + 1, int(q.y)) == AIR:
					coin_spots.append(Vector3(int(q.x) + 0.5, g + 1.0, int(q.y) + 0.5))
				k += 3.2
	objectives.append({"id": "coins", "name": "COIN HUNT", "hint": "Collect %d coins in this world!" % STAR_COINS,
		"pos": Vector3(start.x + 3.5, 7.0, start.y - 2.5)})
	# ? blocks to bonk near the start
	for i in 4:
		set_cell(start.x - 3 + i * 2, 9, start.y - 6, MYSTERY)
	# ore rocks to mine (every world has one kind of gem: emeralds in the green worlds, rubies in the others)
	var gem: int = EMERALD if w in ["meadow", "swamp", "jungle", "candy", "toys", "wonder", "bombs"] else RUBY
	if w in ["moon", "cloud", "crystal", "fort", "giant", "city", "pirate", "spooky"]:
		gem = AMETHYST   # purple gems in these worlds
	if w in ["disco", "circus", "sports", "west", "factory", "hive", "clock", "festival", "splash", "train", "knight", "pinball", "rink", "games", "playground", "bath", "funhouse", "ninja", "windy", "junk", "farm", "wizard", "safari", "reef", "dream", "party", "shroom", "icecream", "artpark", "alien", "pizza", "pyramid", "dragon", "herocity", "robolab", "skatepark", "trucks", "gooey", "studio", "firestation", "construction", "treehouse", "bakery", "unicorn", "puppy", "police", "raceway", "campsite", "northpole", "library", "magicshow", "themepark", "subbay", "spacestation", "pixelpark", "chocofactory", "rainbowhills", "nightforest", "kittytown", "airport", "gumland", "frogpond", "breakfast", "market", "school", "bombfactory", "pipeland", "laundry", "rainyday", "minigolf", "snowfort", "pollenpark", "tiki", "diner", "noodle", "potty", "lighthouse", "taco", "popcornpalace", "bouncycastle"]:
		gem = SAPPHIRE   # blue gems in the newest worlds
	for i in 7:
		var o := _free_spot(10)
		if o.x < 0:
			continue
		var g := ground_at(o.x, o.y)
		for dx in 2:
			for dz in 2:
				for dy in 2:
					set_cell(o.x + dx, g + dy, o.y + dz, [IRON, GOLD, STONE, DIAMOND, gem][rng.randi() % 5] if rng.randf() < 0.6 else STONE)
	# trees
	for i in {"meadow": 34, "frost": 26, "dunes": 0, "swamp": 0, "moon": 0, "jungle": 60, "beach": 0, "lava": 0, "candy": 0, "cloud": 0, "toys": 0, "crystal": 0, "wonder": 0, "bombs": 22, "fort": 14, "volcano": 0, "giant": 18, "city": 0, "pirate": 0, "dino": 16, "spooky": 0, "disco": 0, "circus": 8, "sports": 10, "west": 0, "factory": 0, "hive": 14, "clock": 0, "festival": 10, "splash": 0, "train": 14, "knight": 16, "pinball": 0, "rink": 0, "games": 0, "playground": 8, "bath": 0, "funhouse": 0, "ninja": 0, "windy": 0, "junk": 0, "farm": 12, "wizard": 18, "safari": 0, "reef": 0, "dream": 0, "party": 0, "shroom": 0, "icecream": 0, "artpark": 0, "alien": 0, "pizza": 20, "pyramid": 0, "dragon": 24, "herocity": 20, "robolab": 16, "skatepark": 24, "trucks": 14, "gooey": 14, "studio": 14, "firestation": 14, "construction": 10, "treehouse": 16, "bakery": 12, "unicorn": 14, "puppy": 18, "police": 10, "raceway": 10, "campsite": 16, "northpole": 14, "library": 12, "magicshow": 12, "themepark": 12, "subbay": 12, "spacestation": 0, "pixelpark": 0, "chocofactory": 0, "rainbowhills": 0, "nightforest": 0, "kittytown": 0, "airport": 4, "gumland": 4, "frogpond": 4, "breakfast": 4, "market": 2, "school": 4, "bombfactory": 0, "pipeland": 4, "laundry": 0, "rainyday": 10, "minigolf": 10, "snowfort": 0, "pollenpark": 12, "tiki": 16, "diner": 8, "noodle": 8, "potty": 8, "lighthouse": 8, "taco": 8, "popcornpalace": 8, "bouncycastle": 8}[w]:
		var o := _free_spot(4)
		if o.x < 3 or o.y < 3 or o.x > sx - 4 or o.y > sz - 4:
			continue
		var g := ground_at(o.x, o.y)
		if get_cell(o.x, g, o.y) == AIR and get_cell(o.x, g - 1, o.y) != ICE:
			_block_tree(o.x, o.y, g, w in ["frost", "northpole"], 4 if w == "jungle" else (5 if w == "giant" else 0))
	if w == "dunes":   # sandstone pillars and cacti
		for i in 14:
			var o := _free_spot(3)
			if o.x < 0:
				continue
			var g := ground_at(o.x, o.y)
			for y in rng.randi_range(2, 4):
				set_cell(o.x, g + y, o.y, SANDSTONE)
		for i in 26:
			var o := _free_spot(2)
			if o.x >= 0:
				prop(["cactus_a", "cactus_b", "palm", "desert_rock"][i % 4], Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), [2.4, 1.4, 3.6, 0.8][i % 4], true)
	if w == "frost":
		for i in 10:
			var o := _free_spot(2)
			if o.x >= 0:
				prop(["snowman", "snowpile"][i % 2], Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), [1.6, 0.8][i % 2], true)
	if w == "swamp":   # dead trees, pumpkins and gravestones
		for i in 30:
			var o := _free_spot(4)
			if o.x < 3 or o.y < 3 or o.x > sx - 4 or o.y > sz - 4:
				continue
			var g := ground_at(o.x, o.y)
			if get_cell(o.x, g, o.y) == AIR:
				_dead_tree(o.x, o.y, g)
		for i in 22:
			var o := _free_spot(2)
			if o.x < 0:
				continue
			var g := ground_at(o.x, o.y)
			if i % 2 == 0:
				_decor_prop("pumpkin", Vector3(o.x + 0.5, g, o.y + 0.5), rng.randi() % 4)
			else:   # a little gravestone
				set_cell(o.x, g, o.y, STONE_BRICK)
				set_cell(o.x, g + 1, o.y, STONE_BRICK)
	if w == "moon":   # moon rocks and shiny ore
		for i in 18:
			var o := _free_spot(2)
			if o.x >= 0:
				prop("desert_rock", Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), rng.randf_range(0.7, 1.6), true)
		for i in 10:
			var o := _free_spot(3)
			if o.x < 0:
				continue
			var g := ground_at(o.x, o.y)
			for y in rng.randi_range(1, 3):
				set_cell(o.x, g + y - 1, o.y, [MOON_ROCK, DIAMOND, IRON][rng.randi() % 3])
	world_start = start
	_world_extras(w)
	if w == "meadow":
		for i in 30:
			var o := _free_spot(1)
			if o.x >= 0:
				prop(["bush", "flower_pink", "flower_blue", "flower_white"][i % 4], Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), 0.8 if i % 4 == 0 else 0.6)
	# bad guys wandering about (which ones depends on the world: FOES_BY_WORLD)
	var kinds: Array = FOES_BY_WORLD.get(w, FOES_BY_WORLD["default"])
	_special_foes(start)
	_more_quests(start)
	_painting_spot(start)
	_summit_quest()
	TeamPower.build(self, start)   # TEAM POWER spots + the TEAM SHRINE (teampower.gd)
	for i in 16:
		var o := _free_spot(6)
		if o.x < 0 or Vector2(o).distance_to(Vector2(start)) < 14:
			continue
		var g := ground_at(o.x, o.y)
		if get_cell(o.x, g, o.y) == AIR and get_cell(o.x, g + 1, o.y) == AIR:
			spawns.append({"kind": kinds[i % kinds.size()], "pos": Vector3(o.x + 0.5, g + 0.01, o.y + 0.5)})
	_rooted_foes(start, w)
	if w == "giant":
		_giant_sizes()
	start_pos = Vector3(start.x + 0.5, ground_at(start.x, start.y) + 0.01, start.y + 0.5)
	var hello: String = Worlds.info(w).short
	signs = [[start_pos + Vector3(-3, 0, -2), hello + "\nFind 5 STARS to open\nKrag Jr.'s castle!"]]
	_build_mesh_nodes()
	var tex: String = {"meadow": "grass_top", "frost": "snow_top", "dunes": "sand", "swamp": "swamp_top", "moon": "moon_top",
		"lava": "basalt", "candy": "frosting_top", "beach": "water", "jungle": "grass_top", "cloud": "", "toys": "", "crystal": "", "wonder": "grass_top", "bombs": "grass_top", "fort": "grass_top", "volcano": "basalt", "giant": "grass_top", "city": "road", "pirate": "water", "dino": "grass_top", "spooky": "", "disco": "", "circus": "grass_top", "sports": "grass_top", "west": "sand", "factory": "stone_brick", "hive": "grass_top", "clock": "stone_brick", "festival": "grass_top", "splash": "sand", "train": "grass_top", "knight": "grass_top", "pinball": "", "rink": "snow_top", "games": "", "playground": "grass_top", "bath": "", "funhouse": "", "ninja": "grass_top", "windy": "grass_top", "junk": "grass_top", "farm": "grass_top", "wizard": "swamp_top", "safari": "grass_top", "reef": "water", "dream": "", "party": "grass_top", "shroom": "grass_top", "icecream": "sand", "artpark": "grass_top", "alien": "moon_top", "pizza": "grass_top", "pyramid": "sand", "dragon": "grass_top", "herocity": "grass_top", "robolab": "grass_top", "skatepark": "grass_top", "trucks": "grass_top", "gooey": "grass_top", "studio": "grass_top", "firestation": "grass_top", "construction": "dirt", "treehouse": "grass_top", "bakery": "grass_top", "unicorn": "grass_top", "puppy": "grass_top", "police": "grass_top", "raceway": "grass_top", "campsite": "grass_top", "northpole": "snow_top", "library": "grass_top", "magicshow": "grass_top", "themepark": "grass_top", "subbay": "sand", "spacestation": "moon_top", "pixelpark": "grass_top", "chocofactory": "mud", "rainbowhills": "grass_top", "nightforest": "grass_top", "kittytown": "grass_top", "airport": "grass_top", "gumland": "frosting_top", "frogpond": "swamp_top", "breakfast": "planks", "market": "stone_brick", "school": "grass_top", "bombfactory": "wool_blue", "pipeland": "grass_top", "laundry": "pool_tile", "rainyday": "grass_top", "minigolf": "grass_top", "snowfort": "snow_top", "pollenpark": "grass_top", "tiki": "sand", "diner": "wool_white", "noodle": "grass_top", "potty": "pool_tile", "lighthouse": "sand", "taco": "sandstone", "popcornpalace": "wool_red", "bouncycastle": "wool_green"}[w]
	var trees: Array = {"meadow": ["tree_a", "tree_b", "tree_c"], "frost": ["pine_a", "pine_b"], "dunes": ["palm", "cactus_a"],
		"swamp": ["pine_b", "tree_c"], "moon": ["desert_rock"], "lava": ["desert_rock"], "candy": ["tree_c", "tree_b"],
		"beach": ["palm", "palm", "tree_c"], "jungle": ["tree_b", "palm", "tree_a"], "cloud": [], "toys": ["tree_c", "tree_a"], "crystal": ["desert_rock"], "wonder": ["tree_c", "tree_b"], "bombs": ["tree_a", "tree_b"], "fort": ["tree_b", "tree_a"], "volcano": ["desert_rock"], "giant": ["tree_a", "tree_b"], "city": [], "pirate": ["palm", "palm"], "dino": ["palm", "tree_b", "palm"], "spooky": ["desert_rock"], "disco": [], "circus": ["tree_a", "tree_c"], "sports": ["tree_a", "tree_b"], "west": ["cactus_a", "cactus_b", "desert_rock"], "factory": [], "hive": ["tree_c", "tree_a"], "clock": [], "festival": ["tree_a", "tree_c"], "splash": ["palm", "palm"], "train": ["tree_a", "tree_b"], "knight": ["tree_a", "tree_c"], "pinball": [], "rink": ["pine_a", "pine_b"], "games": [], "playground": ["tree_a", "tree_b", "tree_c"], "bath": [], "funhouse": [], "ninja": [], "windy": [], "junk": [], "farm": ["tree_a", "tree_b", "tree_c"], "wizard": ["tree_b", "tree_c"], "safari": [], "reef": ["palm", "palm"], "dream": [], "party": ["tree_c", "tree_a"], "shroom": ["tree_b", "tree_a"], "icecream": ["palm", "palm", "tree_c"], "artpark": ["tree_c", "tree_a"], "alien": ["desert_rock"], "pizza": ["tree_a", "tree_c"], "pyramid": ["palm", "desert_rock"], "dragon": ["tree_b", "tree_c"], "herocity": ["tree_a", "tree_b"], "robolab": ["tree_c"], "skatepark": ["tree_a", "tree_c"], "trucks": ["tree_b"], "gooey": ["tree_c"], "studio": ["tree_a"], "firestation": ["tree_b"], "construction": ["tree_b"], "treehouse": ["tree_a", "tree_b", "tree_c"], "bakery": ["tree_c"], "unicorn": ["tree_c", "tree_a"], "puppy": ["tree_a", "tree_b"], "police": ["tree_b"], "raceway": ["tree_b"], "campsite": ["tree_b", "tree_a", "tree_b"], "northpole": ["pine_a", "pine_b"], "library": ["tree_a", "tree_c"], "magicshow": ["tree_b", "tree_c"], "themepark": ["tree_a", "tree_b"], "subbay": ["palm", "palm", "tree_c"], "spacestation": ["desert_rock"], "pixelpark": ["tree_c", "tree_a"], "chocofactory": ["tree_c"], "rainbowhills": ["tree_c", "tree_b"], "nightforest": ["tree_b", "tree_a"], "kittytown": ["tree_a", "tree_c"], "airport": ["tree_a", "tree_b"], "gumland": ["tree_c", "tree_a"], "frogpond": ["tree_b", "tree_a"], "breakfast": ["tree_a", "tree_c"], "market": ["tree_a", "tree_c"], "school": ["tree_a", "tree_b"], "bombfactory": ["tree_a", "tree_c"], "pipeland": ["tree_a", "tree_c"], "laundry": ["cloud"], "rainyday": ["tree_b", "tree_c"], "minigolf": ["tree_a", "bush"], "snowfort": ["pine_a", "pine_b"], "pollenpark": ["bush", "tree_c"], "tiki": ["palm"], "diner": ["tree_c", "tree_a"], "noodle": ["tree_a", "bush"], "potty": ["tree_c", "bush"], "lighthouse": ["palm", "desert_rock"], "taco": ["cactus_a", "cactus_b"], "popcornpalace": ["tree_c", "bush"], "bouncycastle": ["bush", "tree_c"]}[w]
	var hills: Array = {"meadow": ["hill_a", "hill_b", "hill_c"], "frost": ["hill_snow", "hill_snow", "hill_c"], "dunes": ["hill_sand"],
		"swamp": ["hill_b", "hill_c"], "moon": ["hill_snow"], "lava": ["hill_b"], "candy": ["hill_c", "hill_a"],
		"beach": ["hill_sand", "hill_a"], "jungle": ["hill_b", "hill_a"], "cloud": [], "toys": ["hill_a", "hill_c"], "crystal": ["hill_snow"], "wonder": ["hill_c", "hill_a"], "bombs": ["hill_a", "hill_b"], "fort": ["hill_b", "hill_c"], "volcano": ["hill_b"], "giant": ["hill_a", "hill_c"], "city": ["hill_b", "hill_c"], "pirate": ["hill_sand", "hill_a"], "dino": ["hill_b", "hill_a"], "spooky": ["hill_snow"], "disco": [], "circus": ["hill_a", "hill_c"], "sports": ["hill_a", "hill_b"], "west": ["hill_sand"], "factory": ["hill_b", "hill_c"], "hive": ["hill_a", "hill_c"], "clock": ["hill_b", "hill_c"], "festival": ["hill_a", "hill_b"], "splash": ["hill_sand", "hill_a"], "train": ["hill_a", "hill_b"], "knight": ["hill_a", "hill_c"], "pinball": [], "rink": ["hill_snow", "hill_snow"], "games": [], "playground": ["hill_a", "hill_b", "hill_c"], "bath": [], "funhouse": [], "ninja": ["hill_a", "hill_b", "hill_c"], "windy": ["hill_a", "hill_b", "hill_c"], "junk": ["hill_a", "hill_b", "hill_c"], "farm": ["hill_a", "hill_b", "hill_c"], "wizard": ["hill_b", "hill_c"], "safari": ["hill_sand", "hill_a"], "reef": ["hill_sand", "hill_sand"], "dream": ["hill_c", "hill_a"], "party": ["hill_a", "hill_b"], "shroom": ["hill_b", "hill_c"], "icecream": ["hill_sand", "hill_a"], "artpark": ["hill_a", "hill_c"], "alien": ["hill_snow"], "pizza": ["hill_a", "hill_b"], "pyramid": ["hill_sand"], "dragon": ["hill_b", "hill_c"], "herocity": ["hill_a", "hill_c"], "robolab": ["hill_a", "hill_b"], "skatepark": ["hill_b", "hill_c"], "trucks": ["hill_a", "hill_b", "hill_c"], "gooey": ["hill_a", "hill_b", "hill_c"], "studio": ["hill_a", "hill_b", "hill_c"], "firestation": ["hill_a", "hill_b", "hill_c"], "construction": ["hill_a", "hill_b", "hill_c"], "treehouse": ["hill_a", "hill_b", "hill_c"], "bakery": ["hill_a", "hill_b", "hill_c"], "unicorn": ["hill_a", "hill_b", "hill_c"], "puppy": ["hill_a", "hill_b", "hill_c"], "police": ["hill_a", "hill_b", "hill_c"], "raceway": ["hill_a", "hill_b", "hill_c"], "campsite": ["hill_a", "hill_b", "hill_c"], "northpole": ["hill_snow", "hill_snow", "hill_c"], "library": ["hill_a", "hill_b", "hill_c"], "magicshow": ["hill_a", "hill_b", "hill_c"], "themepark": ["hill_a", "hill_b", "hill_c"], "subbay": ["hill_sand", "hill_a"], "spacestation": ["hill_snow"], "pixelpark": ["hill_a", "hill_c"], "chocofactory": ["hill_a", "hill_c"], "rainbowhills": ["hill_a", "hill_b"], "nightforest": ["hill_b", "hill_a"], "kittytown": ["hill_c", "hill_a"], "airport": ["hill_a", "hill_b"], "gumland": ["hill_c", "hill_a"], "frogpond": ["hill_b", "hill_a"], "breakfast": ["hill_a", "hill_c"], "market": ["hill_a", "hill_c"], "school": ["hill_a", "hill_b"], "bombfactory": ["hill_a", "hill_c"], "pipeland": ["hill_a", "hill_b"], "laundry": ["hill_snow"], "rainyday": ["hill_a", "hill_b"], "minigolf": ["hill_a", "hill_c"], "snowfort": ["hill_snow"], "pollenpark": ["hill_a", "hill_c"], "tiki": ["hill_sand"], "diner": ["hill_a", "hill_c"], "noodle": ["hill_a", "hill_b"], "potty": ["hill_a", "hill_b"], "lighthouse": ["hill_sand", "hill_b"], "taco": ["hill_sand", "hill_a"], "popcornpalace": ["hill_a", "hill_c"], "bouncycastle": ["hill_a", "hill_c"]}[w]
	_home_scenery(tex, trees, hills)
	rebuild()


func _near_line(p: Vector2, a: Vector2, b: Vector2, r: float) -> bool:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t) < r


## Decorations that make each world look like itself (and colourful).
func _world_extras(w: String) -> void:
	match w:
		"meadow":
			for i in 5:
				_block_mushroom(_free_spot(4), [WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 3])
			_flower_patches(8, ["flower_pink", "flower_blue", "flower_white", "flower_pink", "bush"])
		"bouncycastle":   # AIR PUMPS on round pads, bounce houses, giant beach balls and inflatable slides
			for i in 500:
				if boingo_spots.size() < 10:
					_boingo_spot(_free_spot(5), i)
			for i in 300:
				if bounce_houses < 9:
					_bounce_house(_free_spot(3), i)
			for i in 300:
				if giant_beach_balls < 9:
					_giant_beach_ball(_free_spot(3), i)
			for i in 300:
				if bouncy_slides < 4:
					_bouncy_slide(_free_spot(3), i)
		"popcornpalace":   # POPCORN MACHINES on round pads, popcorn tubs, ticket kiosks and velvet curtains
			for i in 500:
				if poppity_spots.size() < 10:
					_poppity_spot(_free_spot(5), i)
			for i in 300:
				if popcorn_tubs < 9:
					_popcorn_tub(_free_spot(3), i)
			for i in 300:
				if ticket_kiosks < 9:
					_ticket_kiosk(_free_spot(3), i)
			for i in 300:
				if velvet_curtains < 4:
					_velvet_curtain(_free_spot(3), i)
		"taco":   # HOT SAUCE BOTTLES on round pads, giant tacos, potted cacti, chili peppers, avocados and fiesta flag arches
			for i in 500:
				if spicy_spots.size() < 10:
					_spicy_spot(_free_spot(5), i)
			for i in 300:
				if giant_tacos < 9:
					_giant_taco(_free_spot(3), i)
			for i in 300:
				if cactus_pots < 9:
					_cactus_pot(_free_spot(3), i)
			for i in 300:
				if fiesta_arches < 4:
					_fiesta_arch(_free_spot(3), i)
		"lighthouse":   # LIGHTHOUSES on round pads, striped lighthouses, fishing boats and dock crates
			for i in 500:
				if lumo_spots.size() < 10:
					_lumo_spot(_free_spot(5), i)
			for i in 300:
				if striped_lighthouses < 4:
					_striped_lighthouse(_free_spot(3), i)
			for i in 300:
				if fishing_boats < 9:
					_fishing_boat(_free_spot(3), i)
			for i in 300:
				if crate_docks < 9:
					_dock_crates(_free_spot(3), i)
		"potty":   # GIANT PLUNGERS on round pads, giant toilets, toilet paper towers, soap bars and toothbrush trees
			for i in 500:
				if ploop_spots.size() < 10:
					_ploop_spot(_free_spot(5), i)
			for i in 300:
				if giant_toilets < 9:
					_giant_toilet(_free_spot(3), i)
			for i in 300:
				if paper_towers < 9:
					_paper_tower(_free_spot(3), i)
			for i in 300:
				if toothbrush_trees < 4:
					_toothbrush_tree(_free_spot(3), i)
		"noodle":   # SPAGHETTI POTS on round pads, giant forks, cheese and tomato picnics and giant spaghetti bowls
			for i in 500:
				if noodly_spots.size() < 10:
					_noodly_spot(_free_spot(5), i)
			# one fork, one picnic and one bowl near the start first, so you see them straight away
			# (first in front of you, the way the camera looks at the start (-z), then anywhere round it)
			var near := [func() -> bool: return giant_forks >= 1, func() -> bool: return cheese_picnics >= 1, func() -> bool: return spaghetti_bowls >= 1]
			var put := [_giant_fork, _cheese_picnic, _spaghetti_bowl]
			for j in 3:
				for pass_ in 2:
					var cone := 0.4 if pass_ == 0 else 1.0   # pass 0: within about 70 degrees of straight ahead
					for r in range(8, 30, 2):
						if near[j].call():
							break
						for k in 17:
							var a := -PI / 2 + (k - 8) / 8.0 * PI * cone
							var o := Vector2i(int(world_start.x + cos(a) * r), int(world_start.y + sin(a) * r))
							if o.x >= 3 and o.y >= 3 and o.x <= sx - 4 and o.y <= sz - 4 and _spot_ok(o.x, o.y, 3) and not near[j].call():
								put[j].call(o, k)
			for i in 600:   # (the bowls are the biggest, so they get their spots before the forks and picnics fill the grass)
				if spaghetti_bowls < 4:
					_spaghetti_bowl(_free_spot(3), i)
			for i in 300:
				if giant_forks < 9:
					_giant_fork(_free_spot(3), i)
			for i in 600:
				if cheese_picnics < 9:
					_cheese_picnic(_free_spot(3), i)
		"diner":   # BURGER GRILLS on round pads, giant burgers, fries boxes and diner signs
			for i in 500:
				if sizzle_spots.size() < 10:
					_sizzle_spot(_free_spot(5), i)
			for i in 300:
				if giant_burgers < 9:
					_giant_burger(_free_spot(3), i)
			for i in 300:
				if fries_boxes < 9:
					_fries_box(_free_spot(3), i)
			for i in 300:
				if diner_signs < 4:
					_diner_sign(_free_spot(3), i)
		"tiki":   # COCONUT PALMS on round pads, straw huts, tiki poles and flower arches
			for i in 500:
				if coconut_spots.size() < 10:
					_coconut_spot(_free_spot(5), i)
			for i in 300:
				if straw_huts < 9:
					_straw_hut(_free_spot(3), i)
			for i in 300:
				if tiki_poles < 9:
					_tiki_pole(_free_spot(3), i)
			for i in 300:
				if flower_arches < 4:
					_flower_arch(_free_spot(3), i)
		"pollenpark":   # SNEEZE FLOWERS on round pads, giant daisies, hedges and giant ladybugs
			for i in 500:
				if achoo_spots.size() < 10:
					_achoo_spot(_free_spot(5), i)
			for i in 300:
				if big_daisies < 9:
					_big_daisy(_free_spot(3), i)
			for i in 300:
				if garden_hedges < 9:
					_garden_hedge(_free_spot(3), i)
			for i in 300:
				if giant_ladybugs < 4:
					_giant_ladybug(_free_spot(3), i)
		"snowfort":   # SNOWBALL CANNONS on round pads, snow fort walls, snowball sleds and ice slides
			for i in 500:
				if splat_spots.size() < 10:
					_splat_spot(_free_spot(5), i)
			for i in 300:
				if snow_walls < 9:
					_snow_wall(_free_spot(3), i)
			for i in 300:
				if snowball_sleds < 9:
					_snowball_sled(_free_spot(3), i)
			for i in 300:
				if ice_slides < 4:
					_ice_slide(_free_spot(3), i)
		"minigolf":   # GIANT GOLF BALLS on round pads, little flag holes, sand traps and castle holes
			for i in 500:
				if fore_spots.size() < 10:
					_fore_spot(_free_spot(5), i)
			for i in 300:
				if flag_holes < 9:
					_flag_hole(_free_spot(3), i)
			for i in 300:
				if sand_traps < 9:
					_sand_trap(_free_spot(3), i)
			for i in 300:
				if castle_holes < 4:
					_castle_hole(_free_spot(3), i)
		"rainyday":   # RAIN CLOUDS on round pads, giant rain boots, rubber duck puddles and little block rainbows
			for i in 500:
				if drizzle_spots.size() < 10:
					_drizzle_spot(_free_spot(5), i)
			for i in 300:
				if boot_pairs < 9:
					_rain_boots(_free_spot(3), i)
			for i in 300:
				if duck_puddles < 9:
					_duck_puddle(_free_spot(3), i)
			for i in 300:
				if block_rainbows < 4:
					_block_rainbow(_free_spot(3), i)
		"laundry":   # WASHING MACHINES on round pads, laundry baskets, towel stacks and clotheslines
			for i in 500:
				if wash_spots.size() < 10:
					_wash_spot(_free_spot(5), i)
			for i in 300:
				if laundry_baskets < 9:
					_laundry_basket(_free_spot(3), i)
			for i in 300:
				if towel_stacks < 9:
					_towel_stack(_free_spot(3), i)
			for i in 300:
				if clotheslines < 4:
					_clothesline(_free_spot(3), i)
		"pipeland":   # WARP PIPES on round pads, giant pipes, floating blocks and spotted mushrooms
			for i in 500:
				if warp_spots.size() < 10:
					_warp_spot(_free_spot(5), i)
			for i in 300:
				if big_pipes < 9:
					_big_pipe(_free_spot(3), i)
			for i in 300:
				if block_rows < 9:
					_block_row(_free_spot(3), i)
			for i in 300:
				if spotted_shrooms < 4:
					_spotted_shroom(_free_spot(3), i)
		"bombfactory":   # BLUE BOMB BARRELS on round pads, bomb crates, blue bomb piles and conveyor belts
			for i in 500:
				if kaboom_spots.size() < 10:
					_kaboom_spot(_free_spot(5), i)
			for i in 300:
				if bomb_crates < 9:
					_bomb_crate(_free_spot(3), i)
			for i in 300:
				if bomb_piles < 9:
					_bomb_pile(_free_spot(3), i)
			for i in 300:
				if conveyor_belts < 4:
					_conveyor_belt(_free_spot(3), i)
		"school":   # SCHOOL BELLS on round pads, school desks, chalkboards and book piles
			for i in 500:
				if school_spots.size() < 10:
					_school_spot(_free_spot(5), i)
			for i in 300:
				if school_desks < 10:
					_school_desk(_free_spot(3), i)
			for i in 300:
				if book_piles < 8:
					_book_pile(_free_spot(3), i)
			for i in 300:
				if chalkboards < 4:
					_chalkboard(_free_spot(3), i)
		"market":   # CASH REGISTERS on round pads, fruit crates, can stacks and shopping carts
			for i in 500:
				if cash_spots.size() < 10:
					_cash_spot(_free_spot(5), i)
			for i in 300:
				if fruit_crates < 10:
					_fruit_crate(_free_spot(3), i)
			for i in 300:
				if can_stacks < 8:
					_can_stack(_free_spot(3), i)
			for i in 300:
				if shopping_carts < 4:
					_shopping_cart(_free_spot(3), i)
		"breakfast":   # TOASTERS on round pads, pancake stacks, juice glasses and cereal boxes
			for i in 500:
				if toast_spots.size() < 10:
					_toast_spot(_free_spot(5), i)
			for i in 300:
				if pancake_stacks < 9:
					_pancake_stack(_free_spot(3), i)
			for i in 300:
				if juice_glasses < 8:
					_juice_glass(_free_spot(3), i)
			for i in 300:
				if cereal_boxes < 4:
					_cereal_box(_free_spot(3), i)
		"frogpond":   # BIG FROGS on round pads, cattails, mossy logs and frog rocks
			for i in 500:
				if frog_spots.size() < 10:
					_frog_spot(_free_spot(5), i)
			for i in 300:
				if cattails < 10:
					_cattail(_free_spot(3), i)
			for i in 300:
				if frog_rocks < 8:
					_frog_rock(_free_spot(3), i)
			for i in 300:
				if mossy_logs < 5:
					_mossy_log(_free_spot(3), i)
		"gumland":   # GUMBALL MACHINES on round pads, giant gumballs, gumdrop piles and candy jars
			for i in 500:
				if gum_spots.size() < 10:
					_gum_spot(_free_spot(5), i)
			for i in 300:
				if giant_gumballs < 10:
					_giant_gumball(_free_spot(3), i)
			for i in 300:
				if gumdrop_piles < 8:
					_gumdrop_pile(_free_spot(3), i)
			for i in 300:
				if candy_jars < 4:
					_candy_jar(_free_spot(3), i)
		"airport":   # PROPELLERS on round pads, wind socks, suitcase piles and little control towers
			for i in 500:
				if propel_spots.size() < 10:
					_propel_spot(_free_spot(5), i)
			for i in 300:
				if wind_socks < 9:
					_wind_sock(_free_spot(3), i)
			for i in 300:
				if suitcase_piles < 8:
					_suitcase_pile(_free_spot(3), i)
			for i in 300:
				if control_towers < 4:
					_control_tower(_free_spot(3), i)
		"kittytown":   # YARN BALLS on round pads, scratching posts, fish bowls and cat beds
			for i in 500:
				if yarn_spots.size() < 10:
					_yarn_spot(_free_spot(5), i)
			for i in 300:
				if scratch_posts < 10:
					_scratch_post(_free_spot(3), i)
			for i in 300:
				if fish_bowls < 7:
					_fish_bowl(_free_spot(3), i)
			for i in 300:
				if cat_beds < 5:
					_cat_bed(_free_spot(3), i)
		"nightforest":   # FIREFLY JARS on round pads, glow mushrooms, owl stumps and moon stones
			for i in 500:
				if ffly_spots.size() < 10:
					_ffly_spot(_free_spot(5), i)
			for i in 300:
				if glow_shrooms < 10:
					_glow_shroom(_free_spot(3), i)
			for i in 300:
				if owl_stumps < 7:
					_owl_stump(_free_spot(3), i)
			for i in 300:
				if moon_stones < 5:
					_moon_stone(_free_spot(3), i)
		"rainbowhills":   # RAINBOW PRISMS on round pads, rainbow flowers, color arches and pots of gold
			for i in 500:
				if prism_spots.size() < 10:
					_prism_spot(_free_spot(5), i)
			for i in 300:
				if rainbow_flowers < 10:
					_rainbow_flower(_free_spot(3), i)
			for i in 300:
				if pot_golds < 7:
					_pot_gold(_free_spot(3), i)
			for i in 300:
				if color_arches < 5:
					_color_arch(_free_spot(3), i)
		"chocofactory":   # CHOCOLATE FOUNTAINS on round pads, chocolate bars, cocoa vats and candy cane poles
			for i in 500:
				if choc_spots.size() < 10:
					_choc_spot(_free_spot(5), i)
			for i in 300:
				if choco_bars < 10:
					_choco_bar(_free_spot(3), i)
			for i in 300:
				if candy_poles < 7:
					_candy_pole(_free_spot(3), i)
			for i in 300:
				if cocoa_vats < 5:
					_cocoa_vat(_free_spot(3), i)
		"pixelpark":   # GAME BUTTONS on round pads, pixel trees, power cubes and joystick statues
			for i in 500:
				if btn_spots.size() < 10:
					_btn_spot(_free_spot(5), i)
			for i in 300:
				if pixel_trees < 10:
					_pixel_tree(_free_spot(3), i)
			for i in 300:
				if power_cubes < 7:
					_power_cube(_free_spot(3), i)
			for i in 300:
				if joysticks < 5:
					_joystick(_free_spot(3), i)
		"spacestation":   # TELEPORTER PADS on round pads, control panels, model rockets and star windows
			for i in 500:
				if tele_spots.size() < 10:
					_tele_spot(_free_spot(5), i)
			for i in 300:
				if control_panels < 10:
					_control_panel(_free_spot(3), i)
			for i in 300:
				if rocket_models < 7:
					_rocket_model(_free_spot(3), i)
			for i in 300:
				if star_windows < 5:
					_star_window(_free_spot(3), i)
		"subbay":   # SONAR BUOYS on round pads, dock crates, red buoys and sea rocks
			for i in 500:
				if sonar_spots.size() < 10:
					_sonar_spot(_free_spot(5), i)
			for i in 300:
				if dock_crates < 10:
					_dock_crate(_free_spot(3), i)
			for i in 300:
				if red_buoys < 7:
					_red_buoy(_free_spot(3), i)
			for i in 300:
				if sea_rocks < 5:
					_sea_rock(_free_spot(3), i)
		"themepark":   # SPINNING TEACUPS on round pads, ticket booths, balloon posts and prize stands
			for i in 500:
				if cup_spots.size() < 10:
					_cup_spot(_free_spot(5), i)
			for i in 300:
				if ticket_booths < 10:
					_ticket_booth(_free_spot(3), i)
			for i in 300:
				if balloon_poles < 7:
					_balloon_pole(_free_spot(3), i)
			for i in 300:
				if prize_stands < 5:
					_prize_stand(_free_spot(3), i)
		"magicshow":   # MAGIC HATS on round felt pads, magic boxes, giant cards and curtains
			for i in 500:
				if hat_spots.size() < 10:
					_hat_spot(_free_spot(5), i)
			for i in 300:
				if magic_boxes < 10:
					_magic_box(_free_spot(3), i)
			for i in 300:
				if card_stands < 7:
					_card_stand(_free_spot(3), i)
			for i in 300:
				if curtains < 5:
					_curtain_wall(_free_spot(3), i)
		"library":   # POP-UP BOOKS on round plank pads, book stacks, bookshelves and globes
			for i in 500:
				if book_spots.size() < 10:
					_book_spot(_free_spot(5), i)
			for i in 300:
				if book_stacks < 10:
					_book_stack(_free_spot(3), i)
			for i in 300:
				if book_shelves < 7:
					_book_shelf(_free_spot(3), i)
			for i in 300:
				if globe_stands < 5:
					_globe_stand(_free_spot(3), i)
		"northpole":   # JINGLE BELLS on round red and white pads, presents, candy cane posts and Christmas trees
			for i in 500:
				if bell_spots.size() < 10:
					_bell_spot(_free_spot(5), i)
			for i in 300:
				if gift_boxes < 10:
					_present_box(_free_spot(3), i)
			for i in 300:
				if candy_posts < 8:
					_candy_post(_free_spot(3), i)
			for i in 300:
				if xmas_trees < 6:
					_xmas_tree(_free_spot(3), i)
		"campsite":   # CAMP LANTERNS on round plank pads, tents, campfires and log seats
			for i in 500:
				if camp_spots.size() < 10:
					_camp_spot(_free_spot(5), i)
			for i in 300:
				if camp_tents < 7:
					_camp_tent(_free_spot(3), i)
			for i in 300:
				if campfires < 6:
					_campfire(_free_spot(3), i)
			for i in 300:
				if log_seats < 8:
					_log_seat(_free_spot(3), i)
		"raceway":   # CHECKERED FLAGS on round checked pads, go-karts, tyre walls and finish posts
			for i in 500:
				if zoom_spots.size() < 10:
					_zoom_spot(_free_spot(5), i)
			for i in 300:
				if race_karts < 7:
					_race_kart(_free_spot(3), i)
			for i in 300:
				if tyre_walls < 10:
					_tyre_wall(_free_spot(3), i)
			for i in 300:
				if finish_posts < 6:
					_finish_post(_free_spot(3), i)
		"police":   # POLICE SIRENS on round checked pads, police cars, traffic cones and street lights
			for i in 500:
				if cop_spots.size() < 10:
					_cop_spot(_free_spot(5), i)
			for i in 300:
				if police_cars < 7:
					_police_car(_free_spot(3), i)
			for i in 300:
				if traffic_cones < 10:
					_traffic_cone(_free_spot(3), i)
			for i in 300:
				if street_lights < 6:
					_street_light(_free_spot(3), i)
		"puppy":   # SQUEAKY BONES on round paw-print pads, kennels, ball piles and bone posts
			for i in 500:
				if pup_spots.size() < 10:
					_pup_spot(_free_spot(5), i)
			for i in 300:
				if kennels < 7:
					_kennel(_free_spot(3), i)
			for i in 300:
				if ball_piles < 8:
					_ball_pile(_free_spot(3), i)
			for i in 300:
				if bone_posts < 6:
					_bone_post(_free_spot(3), i)
		"unicorn":   # MAGIC HORNS on round rainbow pads, rainbow arches, cloud puffs and star posts
			for i in 500:
				if glim_spots.size() < 10:
					_glim_spot(_free_spot(5), i)
			for i in 300:
				if rainbow_arches < 6:
					_rainbow_arch(_free_spot(4), i)
			for i in 300:
				if cloud_puffs < 8:
					_cloud_puff(_free_spot(3), i)
			for i in 300:
				if star_posts < 6:
					_star_post(_free_spot(3), i)
		"bakery":   # FLOUR PUFFERS on round checked pads, big cakes, bread loaves and cookie jars
			for i in 500:
				if flour_spots.size() < 10:
					_flour_spot(_free_spot(5), i)
			for i in 300:
				if cake_stacks < 7:
					_cake_stack(_free_spot(3), i)
			for i in 300:
				if bread_loaves < 8:
					_bread_loaf(_free_spot(3), i)
			for i in 300:
				if cookie_jars < 6:
					_cookie_jar(_free_spot(3), i)
		"treehouse":   # ACORN POPPERS on round plank pads, little trees, leaf piles and log piles
			for i in 500:
				if nut_spots.size() < 10:
					_nut_spot(_free_spot(5), i)
			for i in 300:
				if tree_forts < 8:
					_tree_fort(_free_spot(3), i)
			for i in 300:
				if leaf_piles < 8:
					_leaf_pile(_free_spot(3), i)
			for i in 300:
				if log_piles < 6:
					_log_pile(_free_spot(3), i)
		"construction":   # JACKHAMMERS on round striped pads, girder stacks, dirt piles and cement mixers
			for i in 500:
				if jack_spots.size() < 10:
					_jack_spot(_free_spot(5), i)
			for i in 300:
				if girder_stacks < 8:
					_girder_stack(_free_spot(3), i)
			for i in 300:
				if dirt_piles < 8:
					_dirt_pile(_free_spot(3), i)
			for i in 300:
				if cement_mixers < 5:
					_cement_mixer(_free_spot(3), i)
		"firestation":   # FIRE HOSES on round striped pads, hydrants, fire poles and training towers
			for i in 500:
				if hose_spots.size() < 10:
					_hose_spot(_free_spot(5), i)
			for i in 300:
				if hydrant_posts < 10:
					_hydrant_post(_free_spot(3), i)
			for i in 300:
				if fire_poles < 6:
					_fire_pole(_free_spot(3), i)
			for i in 300:
				if training_towers < 4:
					_training_tower(_free_spot(4), i)
		"studio":   # FLASH CAMERAS on round red pads, film reels, director's chairs and red carpets
			for i in 500:
				if flash_spots.size() < 10:
					_flash_spot(_free_spot(5), i)
			for i in 300:
				if film_reels < 8:
					_film_reel(_free_spot(3), i)
			for i in 300:
				if director_chairs < 6:
					_director_chair(_free_spot(3), i)
			for i in 300:
				if red_carpets < 6:
					_red_carpet(_free_spot(5), i)
		"gooey":   # GOO CANNONS on round striped pads, slime barrels, goo puddles and warning signs
			for i in 500:
				if goo_spots.size() < 10:
					_goo_spot(_free_spot(5), i)
			for i in 300:
				if slime_barrels < 10:
					_slime_barrel(_free_spot(3), i)
			for i in 300:
				if warning_signs < 6:
					_warning_sign(_free_spot(3), i)
			for i in 300:
				if goo_puddles < 6:
					_goo_puddle(_free_spot(4), i)
		"trucks":   # AIR HORNS on round checkered pads, tyre stacks, finish flags and mud pits
			for i in 500:
				if horn_spots.size() < 10:
					_horn_spot(_free_spot(5), i)
			for i in 300:
				if tire_stacks < 10:
					_tire_stack(_free_spot(3), i)
			for i in 300:
				if finish_flags < 6:
					_finish_flag(_free_spot(3), i)
			for i in 300:
				if mud_pits < 6:
					_mud_pit(_free_spot(4), i)
		"skatepark":   # BOOMBOXES on round painted pads, half pipes, grind rails and graffiti walls
			for i in 500:
				if boombox_spots.size() < 10:
					_boombox_spot(_free_spot(5), i)
			for i in 300:
				if half_pipes < 5:
					_half_pipe(_free_spot(4), i)
			for i in 300:
				if grind_rails < 8:
					_grind_rail(_free_spot(3), i)
			for i in 300:
				if graffiti_walls < 7:
					_graffiti_wall(_free_spot(3), i)
		"robolab":   # ZAP COILS on round steel pads, robot statues, copper pipes and computers
			for i in 500:
				if coil_spots.size() < 10:
					_coil_spot(_free_spot(5), i)
			for i in 300:
				if lab_robots < 7:
					_lab_robot(_free_spot(3), i)
			for i in 300:
				if copper_pipes < 8:
					_copper_pipe(_free_spot(3), i)
			for i in 300:
				if computers < 8:
					_computer(_free_spot(3), i)
		"herocity":   # HERO BEACONS on round star pads, phone booths, lamp posts and flower planters
			for i in 500:
				if beacon_spots.size() < 10:
					_beacon_spot(_free_spot(5), i)
			for i in 300:
				if phone_booths < 6:
					_phone_booth(_free_spot(3), i)
			for i in 300:
				if lamp_posts < 10:
					_lamp_post(_free_spot(3), i)
			for i in 300:
				if planters < 8:
					_planter(_free_spot(3), i)
		"dragon":   # DRAGON EGGS on round stone pads, giant bone arches, twig nests and rock spires
			for i in 500:
				if egg_spots.size() < 10:
					_egg_spot(_free_spot(5), i)
			for i in 300:
				if bone_arches < 6:
					_bone_arch(_free_spot(4), i)
			for i in 300:
				if twig_nests < 8:
					_twig_nest(_free_spot(3), i)
			for i in 300:
				if rock_spires < 8:
					_rock_spire(_free_spot(3), i)
		"pyramid":   # MUMMY JARS on round tiled pads, little pyramids, obelisks and picture walls
			for i in 500:
				if jar_spots.size() < 10:
					_jar_spot(_free_spot(5), i)
			for i in 300:
				if pyramids < 5:
					_pyramid(_free_spot(4), i)
			for i in 300:
				if obelisks < 8:
					_obelisk(_free_spot(3), i)
			for i in 300:
				if glyph_walls < 6:
					_glyph_wall(_free_spot(4), i)
		"pizza":   # PIZZA OVENS on round tiled pads, giant pizza slices, cheese blocks and tomatoes
			for i in 500:
				if oven_spots.size() < 10:
					_oven_spot(_free_spot(5), i)
			_fill_spots(5, func() -> bool: return oven_spots.size() >= 7, _oven_spot)
			for i in 300:
				if pizza_slices < 8:
					_pizza_slice(_free_spot(4), i)
			for i in 300:
				if cheese_blocks < 8:
					_cheese_block(_free_spot(3), i)
			for i in 300:
				if tomatoes < 10:
					_tomato(_free_spot(3), i)
		"alien":   # UFO BEAMS on round pads, glowing crystal spires, alien plants and crater rings
			for i in 500:
				if ufo_spots.size() < 10:
					_ufo_spot(_free_spot(5), i)
			for i in 300:
				if alien_spires < 10:
					_alien_spire(_free_spot(3), i)
			for i in 300:
				if alien_plants < 12:
					_alien_plant(_free_spot(3), i)
			for i in 300:
				if crater_rings < 6:
					_crater_ring(_free_spot(4), i)
		"artpark":   # PAINT BUCKETS on round pads, giant crayons, paint splats and paint pots
			for i in 500:
				if bucket_spots.size() < 10:
					_bucket_spot(_free_spot(5), i)
			for i in 300:
				if crayons < 12:
					_crayon(_free_spot(3), i)
			for i in 300:
				if paint_splats < 10:
					_paint_splat(_free_spot(4), i)
			for i in 300:
				if paint_pots < 6:
					_paint_pot(_free_spot(4), i)
		"icecream":   # FROST CONES on round pads, giant ice cream cones, popsicles and sundae cups
			for i in 500:
				if cone_spots.size() < 10:
					_cone_spot(_free_spot(5), i)
			for i in 300:
				if cone_towers < 10:
					_cone_tower(_free_spot(4), i)
			for i in 300:
				if popsicles < 10:
					_popsicle(_free_spot(3), i)
			for i in 300:
				if sundaes < 6:
					_sundae(_free_spot(4), i)
		"shroom":   # SHRINK SHROOMS on round pads, giant mushrooms, fallen logs and toadstool rings
			for i in 500:
				if shroom_spots.size() < 10:
					_shroom_spot(_free_spot(5), i)
			for i in 26:
				_block_mushroom(_free_spot(4), [WOOL_RED, WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 4])
			for i in 300:
				if fallen_logs < 8:
					_fallen_log(_free_spot(4), i)
			for i in 300:
				if toadstool_rings < 8:
					_toadstool_ring(_free_spot(4), i)
		"party":   # PARTY POPPERS on round pads, big presents, balloon posts and party cakes
			for i in 500:
				if popper_spots.size() < 10:
					_popper_spot(_free_spot(5), i)
			for i in 300:
				if presents < 10:
					_present(_free_spot(4), i)
			for i in 300:
				if balloon_posts < 10:
					_balloon_post(_free_spot(3), i)
			for i in 300:
				if party_cakes < 6:
					_party_cake(_free_spot(4), i)
		"dream":   # MUSIC BOXES on round pads, pillow piles, night lamps and stacks of toy blocks
			for i in 500:
				if lull_spots.size() < 10:
					_lull_spot(_free_spot(5), i)
			for i in 300:
				if pillow_piles < 10:
					_pillow_pile(_free_spot(4), i)
			for i in 300:
				if night_lamps < 10:
					_night_lamp(_free_spot(3), i)
			for i in 300:
				if toy_stacks < 8:
					_toy_stack(_free_spot(3), i)
		"reef":   # GIANT CLAMS on round pads, coral, tall seaweed and shell rocks
			for i in 500:
				if clam_spots.size() < 10:
					_clam_spot(_free_spot(5), i)
			for i in 300:
				if corals < 12:
					_coral(_free_spot(4), i)
			for i in 300:
				if kelps < 12:
					_kelp(_free_spot(3), i)
			for i in 300:
				if reef_rocks < 6:
					_reef_rock(_free_spot(5), i)
		"safari":   # JUNGLE DRUMS on round pads, flat-topped acacia trees, termite mounds and big rocks
			for i in 500:
				if drum_spots.size() < 10:
					_drum_spot(_free_spot(5), i)
			for i in 300:
				if acacias < 10:
					_acacia(_free_spot(5), i)
			for i in 300:
				if termite_mounds < 8:
					_termite_mound(_free_spot(3), i)
			for i in 300:
				if safari_rocks < 6:
					_safari_rock(_free_spot(5), i)
		"wizard":   # MAGIC ORBS on round pads, wizard towers, bubbling cauldrons and crystal clusters
			for i in 500:
				if orb_spots.size() < 10:
					_orb_spot(_free_spot(5), i)
			for i in 300:
				if wiz_towers < 4:
					_wiz_tower(_free_spot(6), i)
			for i in 300:
				if cauldrons < 8:
					_cauldron(_free_spot(4), i)
			for i in 300:
				if crystals < 10:
					_crystal_cluster(_free_spot(3), i)
		"farm":   # SPRINKLERS on round pads, red barns, scarecrows, crop patches and hay bales
			for i in 500:
				if sprinkler_spots.size() < 10:
					_sprinkler_spot(_free_spot(5), i)
			for i in 300:
				if barns < 4:
					_barn(_free_spot(6), i)
			for i in 300:
				if crop_patches < 8:
					_crop_patch(_free_spot(5), i)
			_fill_spots(5, func() -> bool: return crop_patches >= 6, _crop_patch)
			for i in 200:
				if scarecrows < 8:
					_scarecrow(_free_spot(3), i)
			for i in 200:
				if hay_bales < 8:
					_hay_bale(_free_spot(3), i)
		"junk":   # BIG MAGNETS on round steel pads, scrap heaps, old cars, tyre stacks and oil barrels
			for i in 500:
				if scrapmag_spots.size() < 10:
					_scrapmag_spot(_free_spot(5), i)
			for i in 300:
				if scrap_heaps < 8:
					_scrap_heap(_free_spot(5), i)
			for i in 300:
				if old_cars < 6:
					_old_car(_free_spot(5), i)
			for i in 200:
				if tyre_stacks < 10:
					_tyre_stack(_free_spot(3), i)
			for i in 200:
				if oil_barrels < 10:
					_oil_barrel(_free_spot(3), i)
		"windy":   # BIG FANS with their striped lanes, windmills, kites on poles, pinwheels and hay bales
			for i in 500:
				if fan_spots.size() < 10:
					_fan_spot(_free_spot(5), i)
			for i in 300:
				if windmills < 5:
					_windmill(_free_spot(6), i)
			for i in 200:
				if kite_poles < 8:
					_kite_pole(_free_spot(4), i)
			for i in 200:
				if pinwheels < 12:
					_pinwheel(_free_spot(3), i)
			for i in 200:
				if hay_bales < 10:
					_hay_bale(_free_spot(3), i)
		"ninja":   # GONGS on round stone pads, red gates, stone lanterns, bamboo and cherry trees
			for i in 500:
				if gong_spots.size() < 10:
					_gong_spot(_free_spot(5), i)
			for i in 200:
				if red_gates < 6:
					_red_gate(_free_spot(5), i)
			for i in 200:
				if cherry_trees < 10:
					_cherry_tree(_free_spot(4), i)
			for i in 200:
				if stone_lamps < 10:
					_stone_lamp(_free_spot(3), i)
			for i in 300:
				if bamboos < 14:
					_bamboo(_free_spot(3), i)
		"funhouse":   # PUNCH BOXES with their striped lanes, funny mirrors, ball pits, little tents and giant jack-in-the-boxes
			for i in 500:   # (first: a punch box wants a flat lane for its glove)
				if punch_spots.size() < 10:
					_punch_spot(_free_spot(5), i)
			for i in 400:
				if ball_pits < 5:
					_ball_pit(_free_spot(5), i)
			for i in 140:
				if fun_mirrors < 7:
					_fun_mirror(_free_spot(4), i)
			for i in 400:
				if fun_tents < 6:
					_fun_tent(_free_spot(4), i)
			for i in 300:
				if jack_boxes < 6:
					_jack_box(_free_spot(4), i)
		"bath":   # BUBBLE BLOWERS on their blue mats, rubber ducks, soap bars, shampoo bottles and sponges
			for i in 500:   # (first: a blower wants a long flat lane to blow down)
				if bubbler_spots.size() < 10:
					_bubbler_spot(_free_spot(5), i)
			for i in 140:
				if rubber_ducks < 7:
					_rubber_duck(_free_spot(5), i)
			for i in 140:
				if soap_bars < 7:
					_soap_bar(_free_spot(4), i)
			for i in 140:
				if shampoos < 8:
					_shampoo(_free_spot(3), i)
			for i in 140:
				if sponges < 7:
					_bath_sponge(_free_spot(4), i)
		"playground":   # SEESAWS in their sand strips, swing sets, slides, sandboxes and monkey bars
			for i in 500:   # (first: a seesaw wants a long flat strip for its ball to land on)
				if seesaw_spots.size() < 10:
					_seesaw_spot(_free_spot(5), i)
			for i in 140:
				if sandboxes < 5:
					_sandbox(_free_spot(6), i)   # (next: a sandbox wants a big flat square)
			_fill_spots(6, func() -> bool: return sandboxes >= 3, _sandbox)
			for i in 140:
				if swing_sets < 6:
					_swing_set(_free_spot(5), i)
			for i in 140:
				if play_slides < 6:
					_play_slide(_free_spot(5), i)
			for i in 140:
				if monkey_bars < 6:
					_monkey_bars(_free_spot(5), i)
		"games":   # rows of DOMINOES, giant dice, chess pawns, checker boards and stacks of game chips
			for i in 500:   # (first: a row of dominoes wants a long flat strip)
				if domino_rows.size() < 10:
					_domino_spot(_free_spot(5), i)
			for i in 400:
				if checker_boards < 4:
					_checker_board(_free_spot(5), i)
			for i in 140:
				if giant_dice < 6:
					_giant_die(_free_spot(6), i)
			for i in 140:
				if chess_pawns < 8:
					_chess_pawn(_free_spot(4), i)
			for i in 120:
				if chip_stacks < 12:
					_chip_stack(_free_spot(3), i)
		"rink":   # PUCKS on their little ice rinks, hockey goals, snow forts, ice arches and rink lamps
			for i in 400:   # (first: a puck wants a flat patch)
				if puck_spots.size() < 12:
					_puck_spot(_free_spot(5), i)
			for i in 140:
				if rink_goals < 6:
					_rink_goal(_free_spot(6), i)
			for i in 140:
				if rink_forts < 5:
					_rink_fort(_free_spot(6), i)
			for i in 140:
				if rink_arches < 6:
					_rink_arch(_free_spot(6), i)
			for i in 100:
				if rink_lamps < 14:
					_rink_lamp(_free_spot(3), i)
		"pinball":   # BUMPERS on their gold rings, giant steel balls, neon ramps, star lights and flippers
			for i in 400:   # (first: a bumper wants a flat patch)
				if bumper_spots.size() < 12:
					_bumper_spot(_free_spot(5), i)
			for i in 120:
				if steel_balls < 6:
					_steel_ball(_free_spot(6), i)
			for i in 160:
				if pin_ramps < 6:
					_pin_ramp(_free_spot(7), i)
			for i in 160:
				if flippers < 6:
					_flipper(_free_spot(6), i)
			for i in 100:
				if star_lights < 16:
					_star_light(_free_spot(3), i)
		"knight":   # striped tents, banners, hay targets, jousting fences, and CATAPULTS with their red X
			for i in 400:   # (first: a catapult needs flat ground, and so does its X)
				if catapult_spots.size() < 6:
					_catapult_spot(_free_spot(6), i)
			for i in 80:
				if fair_tents < 7:
					_fair_tent(_free_spot(6), i)
			for i in 200:
				if joust_fences < 5:
					_joust_fence(_free_spot(6), i)
			for i in 80:
				if hay_targets < 10:
					_hay_target(_free_spot(4), i)
			for i in 80:
				if banners < 18:
					_banner(_free_spot(3), i)
		"train":   # stations, water towers, signals, parked wagons, and TRAIN LEVERS with their tracks
			for i in 600:   # (first: a track needs a long flat strip)
				if train_spots.size() < 6:
					_train_spot(_free_spot(6), i)
			for i in 60:
				if stations < 5:
					_station(_free_spot(7), i)
			for i in 60:
				if water_towers < 7:
					_rail_tower(_free_spot(5), i)
			for i in 400:
				if wagons < 8:
					_wagon(_free_spot(5), i)
			for i in 80:
				if signals < 16:
					_signal(_free_spot(3), i)
		"splash":   # paddling pools, water slides, sun umbrellas, rubber rings, and GEYSERS
			for i in 60:   # (first: they need flat free ground)
				if geyser_spots.size() < 9:
					_geyser_spot(_free_spot(5), i)
			for i in 40:
				if pools < 6:
					_pool(_free_spot(7), i)
			_fill_spots(7, func() -> bool: return pools >= 4, _pool)
			for i in 240:
				if slides < 6:
					_water_slide(_free_spot(6), i)
			for i in 60:
				if umbrellas < 16:
					_umbrella(_free_spot(4), i)
			for i in 40:
				if swim_rings < 10:
					_swim_ring(_free_spot(4), i)
		"festival":   # lantern poles, festival gates, giant rockets, stalls, and FIRECRACKER BOXES
			for i in 60:   # (first: they need flat free ground)
				if cracker_spots.size() < 9:
					_cracker_spot(_free_spot(5), i)
			for i in 40:
				if festival_gates < 6:
					_festival_gate(_free_spot(6), i)
			for i in 40:
				if big_rockets < 8:
					_big_rocket(_free_spot(5), i)
			for i in 40:
				if stalls < 8:
					_stall(_free_spot(5), i)
			for i in 60:
				if lantern_poles < 18:
					_lantern_pole(_free_spot(3), i)
		"clock":   # clock towers, giant gears, bells, hourglasses, and STOP CLOCKS
			for i in 60:   # (first: they need flat free ground)
				if clock_spots.size() < 8:
					_clock_spot(_free_spot(5), i)
			for i in 40:
				if clock_towers < 9:
					_clock_tower(_free_spot(6), i)
			for i in 30:
				if gears < 6:
					_gear(_free_spot(6), i)
			_fill_spots(6, func() -> bool: return gears >= 4, _gear)
			for i in 40:
				if bells < 8:
					_bell(_free_spot(5), i)
			for i in 40:
				if hourglasses < 12:
					_hourglass(_free_spot(4), i)
		"hive":   # giant beehives, honeycomb walls, giant flowers, honey pots, and sticky HONEY PUDDLES
			for i in 7:
				_beehive(_free_spot(6), i)
			for i in 7:
				_honeycomb(_free_spot(5), i)
			for i in 14:
				_big_flower(_free_spot(4), i)
			for i in 10:
				_honey_pot(_free_spot(3), i)
			for i in 30:
				if honey_spots.size() < 8:
					_honey_spot(_free_spot(5), i)
		"factory":   # chimneys, giant gears, crates, pipes, robot statues, and GIANT MAGNETS with buttons
			for i in 300:   # (first: the magnets matter most)
				if magnet_spots.size() < 8:
					_magnet_spot(_free_spot(6), i)
			_fill_spots(6, func() -> bool: return magnet_spots.size() >= 6, _magnet_spot)
			for i in 8:
				_chimney(_free_spot(5), i)
			_fill_spots(5, func() -> bool: return chimneys >= 4, _chimney)
			for i in 7:
				_gear(_free_spot(6), i)
			_fill_spots(6, func() -> bool: return gears >= 4, _gear)
			for i in 14:
				_crates(_free_spot(3), i)
			for i in 8:
				_pipe(_free_spot(5), i)
			for i in 5:
				_robot_statue(_free_spot(5), i)
		"west":   # red mesas, a little wooden town, water towers, cactuses, hay, and TNT with plungers
			for i in 40:
				if mesas < 6:
					_mesa(_free_spot(7), i)
			var made_s := 0
			for i in 80:
				if made_s < 5 and _saloon(_free_spot(7), made_s):
					made_s += 1
			for i in 4:
				_water_tower(_free_spot(5))
			for i in 16:
				_block_cactus(_free_spot(3), i)
			for i in 10:
				_hay(_free_spot(3), i)
			for i in 26:
				var o := _free_spot(3)
				if o.x > 3 and o.y > 3 and o.x < sx - 4 and o.y < sz - 4:
					prop(["cactus_a", "cactus_b", "desert_rock"][i % 3], Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), [2.4, 1.4, 0.8][i % 3], true)
			for i in 80:
				if tnt_spots.size() < 8:
					_tnt_spot(_free_spot(6), i)
		"sports":   # football pitches with goals, hoops, stands, a winners' podium, and BOMB BALLS to kick
			var made_p := 0
			for i in 14:
				if made_p < 4 and _pitch(_free_spot(9), made_p):
					made_p += 1
			_fill_spots(9, func() -> bool: return pitches.size() >= 3, func(o: Vector2i, _i: int) -> void: _pitch(o, pitches.size()))
			for i in 8:
				_hoop(_free_spot(4), i)
			for i in 6:
				_stands(_free_spot(6), i)
			for i in 3:
				_podium(_free_spot(5))
			for i in 14:
				if bomb_spots.size() < made_p + 6:
					_bomb_spot(_free_spot(4))
		"circus":   # striped tents, bouncy trampolines, giant balls and flag poles
			var made_t := 0
			for i in 14:
				if made_t < 5 and _circus_tent(_free_spot(8), made_t):
					made_t += 1
			for i in 16:
				_trampoline(_free_spot(4))
			for i in 8:
				_giant_ball(_free_spot(5), i)
			for i in 10:
				_flag_pole(_free_spot(4), i)
		"disco":   # colourful dance floors, giant speakers, glowing disco towers and piano keys
			for i in 12:
				_dance_floor(_free_spot(6), i)
			for i in 10:
				_speaker(_free_spot(5), i)
			for i in 8:
				_disco_tower(_free_spot(4), i)
			for i in 6:
				_piano(_free_spot(6), i)
		"spooky":   # haunted houses, a graveyard, bare trees and glowing pumpkin lamps
			var made := 0
			for tries in 60:
				if made < 5 and _haunted_house(_free_spot(11), made):
					made += 1
			for i in 46:
				_grave(_free_spot(2), i)
			for i in 26:
				_bare_tree(_free_spot(4), i)
			for i in 22:   # glowing lamps on short posts
				var o := _free_spot(2)
				if o.x >= 0:
					var g := ground_at(o.x, o.y)
					set_cell(o.x, g, o.y, WOOL_BLACK)
					set_cell(o.x, g + 1, o.y, LANTERN)
			_flower_patches(6, ["bush", "bush", "flower_white"])
		"dino":   # giant bones, giant spotted eggs, little volcanoes, palms and ferns
			for i in 7:
				for tries in 12:   # (needs a fairly flat spot)
					if _dino_bones(_free_spot(7), i):
						break
			for i in 9:
				_dino_egg(_free_spot(4), i)
			for i in 6:
				_mini_volcano(_free_spot(7))
			for i in 24:
				var o := _free_spot(3)
				if o.x >= 0:
					prop("palm", Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), rng.randf_range(3.4, 5.2), true, rng.randf() < 0.5)
			_flower_patches(10, ["bush", "bush", "flower_white", "bush"])
		"pirate":   # pirate ships in the sea, palms, treasure piles and barrels
			for i in 6:
				_pirate_ship(i)
			for i in 30:
				var o := _free_spot(3)
				if o.x >= 0:
					prop("palm", Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), rng.randf_range(3.2, 4.8), true, rng.randf() < 0.5)
			for i in 7:   # little treasure piles: gold on a sandstone step
				var o := _free_spot(3)
				if o.x < 1:
					continue
				var g := ground_at(o.x, o.y)
				set_cell(o.x, g, o.y, GOLD if i % 2 == 0 else IRON)
				if get_cell(o.x + 1, ground_at(o.x + 1, o.y), o.y) == AIR and get_cell(o.x + 1, ground_at(o.x + 1, o.y) - 1, o.y) == SAND:
					set_cell(o.x + 1, ground_at(o.x + 1, o.y), o.y, SANDSTONE)
			for i in 12:   # barrels
				var o := _free_spot(2)
				if o.x >= 0:
					set_cell(o.x, ground_at(o.x, o.y), o.y, LOG)
			_flower_patches(3, ["flower_pink", "flower_white", "bush"])
		"city":   # skyscrapers with lit windows, street lamps and a few park trees
			for i in 16:
				_skyscraper(_free_spot(20), i)   # (well clear of the paths, pillars and pads)
			_fill_spots(20, func() -> bool: return skyscrapers >= 12, _skyscraper)
			for i in 26:   # street lamps
				var o := _free_spot(2)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				if get_cell(o.x, g, o.y) == AIR and not get_cell(o.x, g - 1, o.y) in [LAVA, WATER]:
					for y in 3:
						set_cell(o.x, g + y, o.y, WOOL_BLACK)
					set_cell(o.x, g + 3, o.y, LANTERN)
			for i in 8:
				var o := _free_spot(3)
				if o.x > 3 and o.y > 3 and o.x < sx - 4 and o.y < sz - 4:
					var g := ground_at(o.x, o.y)
					if get_cell(o.x, g, o.y) == AIR:
						_block_tree(o.x, o.y, g)
		"giant":   # giant mushrooms, giant flowers and giant bushes: everything is HUGE here
			for i in 9:
				_block_mushroom(_free_spot(4), [WOOL_RED, WOOL_YELLOW, WOOL_BLUE][i % 3])
			for i in 22:
				var o := _free_spot(3)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				if get_cell(o.x, g, o.y) == AIR and not get_cell(o.x, g - 1, o.y) in [LAVA, WATER]:
					var kind: String = ["flower_pink", "flower_blue", "flower_white", "bush"][i % 4]
					prop(kind, Vector3(o.x + 0.5, g, o.y + 0.5), rng.randf_range(2.6, 4.2) if kind != "bush" else rng.randf_range(2.4, 3.4), true)
		"volcano":   # little volcanoes with lava in the top, black spires with a glowing tip, and rocks
			for i in 9:
				var o := _free_spot(4)
				if o.x < 4 or o.x > sx - 5 or o.y < 4 or o.y > sz - 5:
					continue
				var g := ground_at(o.x, o.y)
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						var ring := maxi(absi(dx), absi(dz))
						for y in range(ground_at(o.x + dx, o.y + dz), g + 3 - ring):
							set_cell(o.x + dx, y, o.y + dz, BASALT)
				set_cell(o.x, g + 2, o.y, LAVA)
			for i in 16:
				var o := _free_spot(3)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				var hgt := rng.randi_range(3, 6)
				for y in hgt:
					set_cell(o.x, g + y, o.y, WOOL_BLACK)
				set_cell(o.x, g + hgt, o.y, LANTERN if rng.randf() < 0.5 else RUBY)
			for i in 14:
				var o := _free_spot(2)
				if o.x >= 0:
					prop("desert_rock", Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), rng.randf_range(0.8, 1.8), true)
		"lava":   # basalt spikes, some with gold on top, and rocks
			for i in 22:
				var o := _free_spot(3)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				var hgt := rng.randi_range(2, 5)
				for y in hgt:
					set_cell(o.x, g + y, o.y, BASALT)
				if rng.randf() < 0.3:
					set_cell(o.x, g + hgt, o.y, GOLD_BLOCK)
			for i in 14:
				var o := _free_spot(2)
				if o.x >= 0:
					prop("desert_rock", Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), rng.randf_range(0.8, 1.8), true)
		"candy":   # lollipop trees, gumdrops and cotton candy trees
			for i in 26:
				var o := _free_spot(4)
				if o.x < 3 or o.y < 3 or o.x > sx - 4 or o.y > sz - 4:
					continue
				_lollipop(o.x, o.y, ground_at(o.x, o.y))
			for i in 30:
				var o := _free_spot(2)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				var col: int = [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, WOOL_WHITE][i % 5]
				set_cell(o.x, g, o.y, col)
				if rng.randf() < 0.5:
					set_cell(o.x, g + 1, o.y, col)
			for i in 8:
				var o := _free_spot(4)
				if o.x >= 3 and o.y >= 3 and o.x <= sx - 4 and o.y <= sz - 4:
					_block_tree(o.x, o.y, ground_at(o.x, o.y), false, 1)
		"beach":   # palms, sandcastles and beach balls
			for i in 30:
				var o := _free_spot(3)
				if o.x >= 0:
					prop("palm", Vector3(o.x + 0.5, ground_at(o.x, o.y), o.y + 0.5), rng.randf_range(3.2, 4.6), true, rng.randf() < 0.5)
			for i in 8:
				var o := _free_spot(3)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				for dx in 2:
					for dz in 2:
						set_cell(o.x + dx, g, o.y + dz, SANDSTONE)
				set_cell(o.x, g + 1, o.y, SANDSTONE)
				set_cell(o.x + 1, g + 1, o.y + 1, SANDSTONE)
			for i in 10:
				var o := _free_spot(2)
				if o.x >= 0:
					set_cell(o.x, ground_at(o.x, o.y), o.y, [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_WHITE][i % 4])
			_flower_patches(3, ["flower_pink", "flower_white", "bush"])
		"jungle":   # giant mushrooms, flowers everywhere
			for i in 7:
				_block_mushroom(_free_spot(4), [WOOL_RED, WOOL_YELLOW, WOOL_BLUE][i % 3])
			_flower_patches(14, ["flower_pink", "flower_blue", "flower_white", "bush", "bush"])
		"cloud":   # rainbow arches and gold-and-white pillars
			for i in 5:
				var o := _free_spot(8)
				if o.x < 6 or o.x > sx - 7:
					continue
				var g := ground_at(o.x, o.y)
				var cols := [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, WOOL_WHITE]
				for k in cols.size():
					var r := 5.0 - k
					for a in 13:
						var ang := PI * a / 12.0
						set_cell(o.x + int(round(cos(ang) * r)), g + int(round(sin(ang) * r)), o.y, cols[k])
			for i in 12:
				var o := _free_spot(3)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				for y in rng.randi_range(2, 4):
					set_cell(o.x, g + y, o.y, GOLD_BLOCK if y % 2 else WOOL_WHITE)
		"toys":   # giant building blocks: stacked towers, a block castle wall, and bouncy balls
			var cols := [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN, WOOL_WHITE]
			for i in 16:   # towers of 2x2 blocks in different colours
				var o := _free_spot(3)
				if o.x < 2 or o.x > sx - 4:
					continue
				var g := ground_at(o.x, o.y)
				var hgt := rng.randi_range(2, 5)
				for k in hgt:
					var c: int = cols[rng.randi() % cols.size()]
					for dx in 2:
						for dz in 2:
							set_cell(o.x + dx, g + k, o.y + dz, c)
			for i in 6:   # big round toy balls
				var o := _free_spot(4)
				if o.x < 3 or o.x > sx - 4 or o.y < 3 or o.y > sz - 4:
					continue
				var g := ground_at(o.x, o.y)
				var c: int = cols[i % 4]
				for dx in range(-2, 3):
					for dy in range(0, 4):
						for dz in range(-2, 3):
							if Vector3(dx, dy - 1.5, dz).length() < 2.2:
								set_cell(o.x + dx, g + dy, o.y + dz, c if (dx + dy + dz) % 2 else WOOL_WHITE)
			for i in 10:   # little toy blocks scattered about
				var o := _free_spot(2)
				if o.x >= 0:
					set_cell(o.x, ground_at(o.x, o.y), o.y, cols[i % cols.size()])
			_flower_patches(4, ["flower_pink", "flower_blue", "bush"])
		"fort":   # stone towers with flags, walls with a doorway, and broken pillars
			for i in 6:   # towers: battlements on top and a red flag on a pole
				var o := _free_spot(4)
				if o.x < 4 or o.x > sx - 5 or o.y < 4 or o.y > sz - 5:
					continue
				var g := ground_at(o.x, o.y)
				var hgt := rng.randi_range(5, 8)
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						for y in hgt:
							set_cell(o.x + dx, g + y, o.y + dz, WINDOW if y == hgt - 2 and (dx == 0) != (dz == 0) else STONE_BRICK)
						if (dx + dz) % 2 == 0:
							set_cell(o.x + dx, g + hgt, o.y + dz, STONE_BRICK)
				set_cell(o.x, g + hgt, o.y, LOG)
				set_cell(o.x, g + hgt + 1, o.y, LOG)
				set_cell(o.x, g + hgt + 2, o.y, LOG)
				set_cell(o.x + 1, g + hgt + 2, o.y, WOOL_RED)
				set_cell(o.x + 2, g + hgt + 2, o.y, WOOL_RED)
			for i in 7:   # walls with a doorway you can walk through
				var o := _free_spot(5)
				if o.x < 5 or o.x > sx - 6 or o.y < 4 or o.y > sz - 5:
					continue
				var g := ground_at(o.x, o.y)
				var along_x := i % 2 == 0
				for d in range(-3, 4):
					var wx := o.x + (d if along_x else 0)
					var wz := o.y + (0 if along_x else d)
					var wg := ground_at(wx, wz)
					for y in range(wg, g + 4):
						if absi(d) <= 0 and y < g + 3:
							continue   # the doorway
						set_cell(wx, y, wz, STONE_BRICK)
					if d % 2 == 0:
						set_cell(wx, g + 4, wz, STONE_BRICK)
			for i in 10:   # pillars, some broken, some with a lantern
				var o := _free_spot(2)
				if o.x < 3 or o.x > sx - 4 or o.y < 3 or o.y > sz - 4:
					continue
				var g := ground_at(o.x, o.y)
				var hgt := rng.randi_range(1, 4)
				for y in hgt:
					set_cell(o.x, g + y, o.y, STONE)
				if hgt == 4:
					set_cell(o.x, g + 4, o.y, LANTERN)
			_flower_patches(6, ["bush", "flower_white", "flower_blue"])
		"bombs":   # giant BLUE BOMB statues, black block cannons pointing at the sky, wooden fences
			for i in 6:
				var o := _free_spot(5)
				if o.x < 4 or o.x > sx - 5 or o.y < 4 or o.y > sz - 5:
					continue
				var g := ground_at(o.x, o.y)
				for dx in range(-2, 3):   # a ball of blue blocks
					for dy in range(0, 5):
						for dz in range(-2, 3):
							if Vector3(dx, dy - 2, dz).length() <= 2.4:
								set_cell(o.x + dx, g + dy, o.y + dz, WOOL_BLUE)
				set_cell(o.x - 1, g + 3, o.y + 2, WOOL_WHITE)   # eyes
				set_cell(o.x + 1, g + 3, o.y + 2, WOOL_WHITE)
				set_cell(o.x, g + 5, o.y, IRON_BLOCK)   # the cap, the fuse and its spark
				set_cell(o.x, g + 6, o.y, LOG)
				set_cell(o.x, g + 7, o.y, GOLD_BLOCK)
			for i in 4:   # block cannons
				var o := _free_spot(3)
				if o.x < 3 or o.x > sx - 4 or o.y < 3 or o.y > sz - 4:
					continue
				var g := ground_at(o.x, o.y)
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						set_cell(o.x + dx, g, o.y + dz, STONE_BRICK)
				for y in range(1, 4):
					set_cell(o.x, g + y, o.y, WOOL_BLACK)
			for i in 8:   # little wooden fences
				var o := _free_spot(3)
				if o.x < 4 or o.x > sx - 5 or o.y < 3 or o.y > sz - 4:
					continue
				var g := ground_at(o.x, o.y)
				for dx in range(-2, 3):
					set_cell(o.x + dx, g, o.y, PLANKS)
			_flower_patches(10, ["flower_white", "flower_pink", "bush", "flower_blue"])
		"wonder":   # giant rainbow flowers, rainbow arches and big mushrooms
			var petals := [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_WHITE]
			for i in 12:   # giant flowers: a green stalk, a ring of petals and a yellow middle
				var o := _free_spot(4)
				if o.x < 3 or o.x > sx - 4 or o.y < 3 or o.y > sz - 4:
					continue
				var g := ground_at(o.x, o.y)
				var hgt := rng.randi_range(3, 6)
				for y in hgt:
					set_cell(o.x, g + y, o.y, WOOL_GREEN)
				var pc: int = petals[i % petals.size()]
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						set_cell(o.x + dx, g + hgt, o.y + dz, pc if (dx != 0 or dz != 0) else GOLD_BLOCK)
				for d in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
					set_cell(o.x + d.x, g + hgt, o.y + d.y, pc)
			for i in 4:   # rainbow arches
				var o := _free_spot(8)
				if o.x < 6 or o.x > sx - 7:
					continue
				var g := ground_at(o.x, o.y)
				var cols := [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, WOOL_WHITE]
				for k in cols.size():
					var r := 5.0 - k
					for a in 13:
						var ang := PI * a / 12.0
						set_cell(o.x + int(round(cos(ang) * r)), g + int(round(sin(ang) * r)), o.y, cols[k])
			for i in 5:
				_block_mushroom(_free_spot(4), [WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 3])
			_flower_patches(16, ["flower_pink", "flower_blue", "flower_white", "flower_pink", "bush"])
		"crystal":   # crystal spires, glowing lanterns and ore you can mine
			for i in 18:
				var o := _free_spot(3)
				if o.x < 1 or o.x > sx - 2:
					continue
				var g := ground_at(o.x, o.y)
				var c: int = [DIAMOND_BLOCK, ICE, DIAMOND_BLOCK, GOLD_BLOCK][i % 4]
				var hgt := rng.randi_range(3, 7)
				for k in hgt:
					set_cell(o.x, g + k, o.y, c)
				for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					for k in hgt / 2:
						if rng.randf() < 0.7:
							set_cell(o.x + d.x, g + k, o.y + d.y, c)
			for i in 14:   # ore rocks: diamonds and gold to dig out
				var o := _free_spot(2)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				for dx in 2:
					for dz in 2:
						set_cell(o.x + dx, g, o.y + dz, [DIAMOND, GOLD, STONE, DIAMOND, IRON][rng.randi() % 5])
			for i in 12:   # lanterns on little stone posts
				var o := _free_spot(2)
				if o.x < 0:
					continue
				var g := ground_at(o.x, o.y)
				set_cell(o.x, g, o.y, STONE_BRICK)
				set_cell(o.x, g + 1, o.y, LANTERN)


## Flower patches: a bunch of colourful flowers close together (Mario 64 meadow style).
func _flower_patches(count: int, kinds: Array) -> void:
	for i in count:
		var c := _free_spot(3)
		if c.x < 0:
			continue
		for k in 7:
			var p := c + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
			var g := ground_at(p.x, p.y)
			if g > 0 and get_cell(p.x, g, p.y) == AIR and not get_cell(p.x, g - 1, p.y) in [LAVA, WATER]:
				var kind: String = kinds[rng.randi() % kinds.size()]
				prop(kind, Vector3(p.x + 0.5, g, p.y + 0.5), 0.8 if kind == "bush" else 0.6)


## A big Minecraft-style mushroom: a white stalk with a coloured cap.
## BOUNCY CASTLE: an AIR PUMP (airpump.gd) in the middle of a round red bounce mat with yellow and white squares.
var boingo_spots: Array = []     # Vector3
var bounce_houses := 0
var giant_beach_balls := 0
var bouncy_slides := 0

func _boingo_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in boingo_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_WHITE))
	boingo_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Bouncy Castle: a bounce house (5 x 5): red and white stripy walls with a door, a puffy tower on each corner with a yellow top.
func _bounce_house(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in boingo_spots:   # (tall things keep away from the air pumps, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	var tower: int = [WOOL_BLUE, WOOL_GREEN, WOOL_RED][i % 3]
	var s := 1 if i % 2 == 0 else -1
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_RED)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var edge := absi(dx) == 2 or absi(dz) == 2
			var corner := absi(dx) == 2 and absi(dz) == 2
			if corner:
				for y in 4:
					_air_put(o.x + dx, g + y, o.y + dz, tower)
				_air_put(o.x + dx, g + 4, o.y + dz, WOOL_YELLOW)
			elif edge and not (dx == 0 and dz == 2 * s):
				_air_put(o.x + dx, g, o.y + dz, STRIPES)
				_air_put(o.x + dx, g + 1, o.y + dz, STRIPES)
	_air_put(o.x, g + 2, o.y + 2 * s, WOOL_YELLOW)
	_air_put(o.x, g + 2, o.y - 2 * s, WOOL_YELLOW)
	_air_put(o.x + 2, g + 2, o.y, WOOL_YELLOW)
	_air_put(o.x - 2, g + 2, o.y, WOOL_YELLOW)
	bounce_houses += 1
	keep_out.append([Vector2(o), 3.0])


## Bouncy Castle: a giant beach ball (5 wide): red, yellow, blue and white stripes from top to bottom and a white cap.
func _giant_beach_ball(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in boingo_spots:   # (tall things keep away from the air pumps, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	var cols := [WOOL_RED, WOOL_WHITE, WOOL_BLUE, WOOL_YELLOW, WOOL_RED, WOOL_WHITE, WOOL_BLUE, WOOL_YELLOW]
	for y in 5:
		var big := y >= 1 and y <= 3
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if big and absi(dx) == 2 and absi(dz) == 2:
					continue
				if not big and (absi(dx) == 2 or absi(dz) == 2):
					continue
				var c: int = cols[(int(floorf((atan2(float(dz), float(dx)) + PI) / (TAU / 8.0))) + i) % 8]
				if dx == 0 and dz == 0:
					c = WOOL_WHITE
				_air_put(o.x + dx, g + y, o.y + dz, c)
	giant_beach_balls += 1
	keep_out.append([Vector2(o), 3.0])


## Bouncy Castle: an inflatable slide: a tall puffy blue tower, a yellow slide down to the ground and stripy red and white rails on both sides.
func _bouncy_slide(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 4.0):
		return
	for p: Vector3 in boingo_spots:   # (tall things keep away from the air pumps, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 10.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-4, 5):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 8:
				if get_cell(x, g + y, z) != AIR:
					return
	var s := 1 if i % 2 == 0 else -1
	var hs := [5, 5, 4, 3, 2, 1, 1]
	for k in 7:
		var x := o.x + (k - 3) * s
		var h: int = hs[k]
		for y in h:
			_air_put(x, g + y, o.y, WOOL_YELLOW if y == h - 1 and k >= 2 else WOOL_BLUE)
		for dz in [-1, 1]:
			for y in h:
				_air_put(x, g + y, o.y + dz, STRIPES)
			_air_put(x, g + h, o.y + dz, WOOL_RED)
	_air_put(o.x - 3 * s, g + 5, o.y, WOOL_YELLOW)
	bouncy_slides += 1
	keep_out.append([Vector2(o), 4.0])


## POPCORN PALACE: a POPCORN MACHINE (popcornmachine.gd) in the middle of a round white mat with a red middle and a gold edge.
var poppity_spots: Array = []     # Vector3
var popcorn_tubs := 0
var ticket_kiosks := 0
var velvet_curtains := 0

func _poppity_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in poppity_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, GOLD_BLOCK if d2 > 5 else (WOOL_WHITE if d2 > 2 else WOOL_RED))
	poppity_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Popcorn Palace: a giant popcorn tub (3 x 3): red and white stripes, piled high with fluffy popcorn and a buttery bit, with popcorn spilled on the carpet round it.
func _popcorn_tub(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in poppity_spots:   # (tall things keep away from the popcorn machines, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 7:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if (absi(dx) == 2 or absi(dz) == 2) and posmod(dx * 3 + dz * 5 + i, 3) == 0:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW if posmod(dx + dz + i, 2) == 0 else WOOL_WHITE)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for y in 3:
				_air_put(o.x + dx, g + y, o.y + dz, STRIPES)
			_air_put(o.x + dx, g + 3, o.y + dz, CLOUD)
	var bu: Vector2i = [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)][i % 4]
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_air_put(o.x + c.x, g + 4, o.y + c.y, WOOL_YELLOW if c == bu else CLOUD)
	_air_put(o.x, g + 5, o.y, CLOUD)
	popcorn_tubs += 1
	keep_out.append([Vector2(o), 3.0])


## Popcorn Palace: a ticket kiosk (3 x 2): a red velvet base, a lit ticket window front and back, a gold roof, a gold star sign on top and two gold rope posts, on a gold mat.
func _ticket_kiosk(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in poppity_spots:   # (tall things keep away from the popcorn machines, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 5:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-1, 3):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW)
	for dx in range(-1, 2):
		for dz in range(0, 2):
			_air_put(o.x + dx, g, o.y + dz, BANNER_BLOCK)
			_air_put(o.x + dx, g + 1, o.y + dz, WINDOW if dx == 0 else WOOL_RED)
			_air_put(o.x + dx, g + 2, o.y + dz, GOLD_BLOCK)
	_air_put(o.x, g + 3, o.y, STAR_BLOCK)
	_air_put(o.x, g + 3, o.y + 1, STAR_BLOCK if i % 2 == 0 else FIREWORK_BLOCK)
	_air_put(o.x - 2, g, o.y - 1, GOLD_BLOCK)
	_air_put(o.x + 2, g, o.y - 1, GOLD_BLOCK)
	ticket_kiosks += 1
	keep_out.append([Vector2(o), 2.5])


## Popcorn Palace: a red velvet curtain arch (5 wide, you can walk under it): velvet sides with gold tops, a velvet top with gold stars, on a gold mat.
func _velvet_curtain(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in poppity_spots:   # (tall things keep away from the popcorn machines, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW)
	for y in 4:
		_air_put(o.x - 2, g + y, o.y, BANNER_BLOCK)
		_air_put(o.x + 2, g + y, o.y, BANNER_BLOCK)
	_air_put(o.x - 2, g + 4, o.y, GOLD_BLOCK)
	_air_put(o.x + 2, g + 4, o.y, GOLD_BLOCK)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 3, o.y, BANNER_BLOCK)
		_air_put(o.x + dx, g + 4, o.y, [STAR_BLOCK, FIREWORK_BLOCK, STAR_BLOCK, GOLD_BLOCK][(i + dx + 1) % 4] if dx != 0 else STAR_BLOCK)
	velvet_curtains += 1
	keep_out.append([Vector2(o), 3.0])


## TACO FIESTA: a HOT SAUCE BOTTLE (hotsauce.gd) in the middle of a round red and yellow tile mat with a green edge.
var spicy_spots: Array = []     # Vector3
var giant_tacos := 0
var cactus_pots := 0
var fiesta_arches := 0

func _spicy_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in spicy_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_GREEN if d2 > 5 else (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_RED))
	spicy_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Taco Fiesta: a giant taco (5 wide, 3 deep) lying on its round side: a crunchy shell with meat, lettuce, tomato and cheese poking out the top, on a blue and white tile patch.
func _giant_taco(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in spicy_spots:   # (tall things keep away from the hot sauce bottles, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-3, 4):
		for dz in range(-2, 3):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_WHITE)
	for dz in range(-1, 2):
		var z := o.y + dz
		for dx in range(-1, 2):
			_air_put(o.x + dx, g, z, HAY)
			_air_put(o.x + dx, g + 1, z, MUD)
			_air_put(o.x + dx, g + 2, z, [WOOL_GREEN, WOOL_RED, WOOL_YELLOW][(dx + dz + 3) % 3])
		for y in range(1, 4):
			_air_put(o.x - 2, g + y, z, HAY)
			_air_put(o.x + 2, g + y, z, HAY)
		if dz != 0:
			_air_put(o.x, g + 3, z, WOOL_GREEN)
	giant_tacos += 1
	keep_out.append([Vector2(o), 3.0])


## Taco Fiesta: a potted cactus (a terracotta pot, a green cactus with two arms and a red flower), or a giant chili pepper lying down, or a giant avocado half, on a blue and white tile patch.
func _cactus_pot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	for p: Vector3 in spicy_spots:   # (tall things keep away from the hot sauce bottles, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 7:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_WHITE)
	if i % 3 == 1:   # a giant chili pepper with a curly tip and a green stem
		for dx in range(-1, 2):
			_air_put(o.x + dx, g, o.y, WOOL_RED)
		_air_put(o.x + 2, g + 1, o.y, WOOL_RED)
		_air_put(o.x - 2, g, o.y, WOOL_GREEN)
		_air_put(o.x - 2, g + 1, o.y, WOOL_GREEN)
	elif i % 3 == 2:   # a giant avocado half standing up: green skin, a yellow-green middle and a brown pit
		for y in 3:
			_air_put(o.x - 1, g + y, o.y, WOOL_GREEN)
			_air_put(o.x + 1, g + y, o.y, WOOL_GREEN)
		_air_put(o.x, g, o.y, WOOL_YELLOW)
		_air_put(o.x, g + 1, o.y, MUD)
		_air_put(o.x, g + 2, o.y, WOOL_YELLOW)
		_air_put(o.x, g + 3, o.y, WOOL_GREEN)
	else:   # a potted cactus with two arms and a red flower on top
		_air_put(o.x, g, o.y, BRICK)
		for y in range(1, 5):
			_air_put(o.x, g + y, o.y, WOOL_GREEN)
		_air_put(o.x - 1, g + 2, o.y, WOOL_GREEN)
		_air_put(o.x - 1, g + 3, o.y, WOOL_GREEN)
		_air_put(o.x + 1, g + 3, o.y, WOOL_GREEN)
		_air_put(o.x + 1, g + 4, o.y, WOOL_GREEN)
		_air_put(o.x, g + 5, o.y, WOOL_RED)
	cactus_pots += 1
	keep_out.append([Vector2(o), 2.0])


## Taco Fiesta: a fiesta flag arch: two red and white striped poles hold up a string of bright paper flags (you can walk under it), on a blue and white tile patch.
func _fiesta_arch(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in spicy_spots:   # (tall things keep away from the hot sauce bottles, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-3, 4):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_WHITE)
	for y in 4:
		_air_put(o.x - 3, g + y, o.y, STRIPES)
		_air_put(o.x + 3, g + y, o.y, STRIPES)
	_air_put(o.x - 3, g + 4, o.y, FIREWORK_BLOCK)
	_air_put(o.x + 3, g + 4, o.y, FIREWORK_BLOCK)
	var fc := [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, WOOL_WHITE]
	for dx in range(-2, 3):
		_air_put(o.x + dx, g + 4, o.y, fc[(dx + 2 + i) % 5])
	for dx in [-2, 0, 2]:
		_air_put(o.x + dx, g + 3, o.y, fc[(dx + 3 + i) % 5])
	fiesta_arches += 1
	keep_out.append([Vector2(o), 3.5])


## LIGHTHOUSE COVE: a LIGHTHOUSE (lamphouse.gd) in the middle of a round red and white target mat with a yellow middle.
var lumo_spots: Array = []     # Vector3
var striped_lighthouses := 0
var fishing_boats := 0
var crate_docks := 0

func _lumo_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in lumo_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else (WOOL_WHITE if d2 > 1 else WOOL_YELLOW))
	lumo_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 7.0])


## Lighthouse Cove: a big striped lighthouse (2 x 2): red and white stripes, a glowing lantern top and a red roof, on grey rocks.
func _striped_lighthouse(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in lumo_spots:   # (tall things keep away from the little lighthouses, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 9:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			set_cell(o.x + dx, g - 1, o.y + dz, STONE)
	_air_put(o.x - 1, g, o.y - 1, STONE)
	_air_put(o.x + 2, g, o.y + 2, STONE)
	for dx in 2:
		for dz in 2:
			for y in 6:
				_air_put(o.x + dx, g + y, o.y + dz, WOOL_RED if (y / 2) % 2 == 0 else WOOL_WHITE)
			_air_put(o.x + dx, g + 6, o.y + dz, LANTERN)
			_air_put(o.x + dx, g + 7, o.y + dz, WOOL_RED)
	striped_lighthouses += 1
	keep_out.append([Vector2(o), 3.0])


## Lighthouse Cove: a little fishing boat pulled up on the sand: a blue hull with a white rim, a wooden deck, a mast and a white sail.
func _fishing_boat(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in lumo_spots:   # (tall things keep away from the little lighthouses, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, PLANKS if dz == 0 else WOOL_BLUE)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			if dz != 0 or absi(dx) == 2:
				_air_put(o.x + dx, g + 1, o.y + dz, WOOL_WHITE if absi(dx) < 2 else WOOL_BLUE)
	_air_put(o.x + (3 if i % 2 == 0 else -3), g + 1, o.y, WOOL_BLUE)
	for y in range(1, 5):
		_air_put(o.x, g + y, o.y, LOG)
	_air_put(o.x + 1, g + 2, o.y, WOOL_WHITE)
	_air_put(o.x + 1, g + 3, o.y, WOOL_WHITE)
	_air_put(o.x, g + 5, o.y, WOOL_RED)
	fishing_boats += 1
	keep_out.append([Vector2(o), 3.0])


## Lighthouse Cove: a bit of wooden dock with fish crates, a hay-colour rope coil and a lantern on a post.
func _dock_crates(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	for p: Vector3 in lumo_spots:   # (tall things keep away from the little lighthouses, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 4:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, PLANKS)
	_air_put(o.x - 2, g, o.y, PLANKS)
	_air_put(o.x - 1, g, o.y, PLANKS)
	_air_put(o.x - 2, g + 1, o.y, PLANKS)
	_air_put(o.x, g, o.y - 1, HAY)
	if i % 2 == 0:
		_air_put(o.x - 1, g, o.y + 1, WOOL_BLUE)
	_air_put(o.x + 2, g, o.y + 1, LOG)
	_air_put(o.x + 2, g + 1, o.y + 1, LOG)
	_air_put(o.x + 2, g + 2, o.y + 1, LANTERN)
	crate_docks += 1
	keep_out.append([Vector2(o), 1.8])


## POTTY PARK: a GIANT PLUNGER (bigplunger.gd) in the middle of a round blue and white tile mat with a red edge.
var ploop_spots: Array = []     # Vector3
var giant_toilets := 0
var paper_towers := 0
var toothbrush_trees := 0

func _ploop_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in ploop_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else (WOOL_WHITE if (dx + dz) % 2 == 0 else WOOL_BLUE))
	ploop_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Potty Park: a giant shiny toilet (3 wide): a white bowl with blue water in it on a foot, a tall tank at the back with a silver button, on a sparkly tile patch.
func _giant_toilet(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in ploop_spots:   # (tall things keep away from the giant plungers, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-3, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-3, 3):
			set_cell(o.x + dx, g - 1, o.y + dz, POOL_TILE if (dx + dz) % 2 == 0 else WOOL_WHITE)
	_air_put(o.x, g, o.y, WOOL_WHITE)
	_air_put(o.x, g, o.y - 1, WOOL_WHITE)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 1, o.y + dz, WOOL_BLUE if dx == 0 and dz == 0 else WOOL_WHITE)
	for dx in range(-1, 2):
		for y in 4:
			_air_put(o.x + dx, g + y, o.y - 2, IRON_BLOCK if dx == 0 and y == 3 else WOOL_WHITE)
	giant_toilets += 1
	keep_out.append([Vector2(o), 3.0])


## Potty Park: a toilet paper tower (a stepped stack of white rolls) or a big yellow soap bar, on a sparkly tile patch.
func _paper_tower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	for p: Vector3 in ploop_spots:   # (tall things keep away from the giant plungers, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 5:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			set_cell(o.x + dx, g - 1, o.y + dz, POOL_TILE if (dx + dz) % 2 == 0 else WOOL_WHITE)
	if i % 3 == 2:
		for dx in range(0, 2):
			for dz in range(0, 2):
				_air_put(o.x + dx, g, o.y + dz, WOOL_YELLOW)
	else:
		for y in 4:
			_air_put(o.x, g + y, o.y, WOOL_WHITE)
		for y in 3:
			_air_put(o.x + 1, g + y, o.y, WOOL_WHITE)
		for y in 2:
			_air_put(o.x, g + y, o.y + 1, WOOL_WHITE)
		_air_put(o.x + 1, g, o.y + 1, WOOL_WHITE)
	paper_towers += 1
	keep_out.append([Vector2(o), 1.8])


## Potty Park: a toothbrush tree: a tall coloured handle, a brush head with white bristles and a blob of striped toothpaste on top, on a sparkly tile patch.
func _toothbrush_tree(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in ploop_spots:   # (tall things keep away from the giant plungers, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 8:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, POOL_TILE if (dx + dz) % 2 == 0 else WOOL_WHITE)
	var c: int = [WOOL_RED, WOOL_GREEN, WOOL_YELLOW, WOOL_BLUE][i % 4]
	for y in 4:
		_air_put(o.x, g + y, o.y, c)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 4, o.y, c)
		_air_put(o.x + dx, g + 5, o.y, WOOL_WHITE)
		_air_put(o.x + dx, g + 6, o.y, [WOOL_BLUE, WOOL_WHITE, WOOL_RED][dx + 1])
	_air_put(o.x, g + 7, o.y, WOOL_WHITE)
	toothbrush_trees += 1
	keep_out.append([Vector2(o), 2.5])


## NOODLE TOWN: a SPAGHETTI POT (spaghettipot.gd) in the middle of a round red and white checked picnic cloth with a cheesy yellow edge.
var noodly_spots: Array = []     # Vector3
var giant_forks := 0
var cheese_picnics := 0
var spaghetti_bowls := 0

func _noodly_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in noodly_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW if d2 > 5 else (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE))
	noodly_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Noodle Town: a giant fork stuck in the ground: three silver prongs in the grass, a bar, a neck and a tall handle (noodles hang off some).
var fork_spots: Array = []   # Vector2: forks and the big dishes keep a fork's width apart
var dish_spots: Array = []   # Vector2: cheese picnics and spaghetti bowls

func _giant_fork(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for d: Vector2 in dish_spots:
		if d.distance_to(Vector2(o)) < 8.0:
			return
	for p: Vector3 in noodly_spots:   # (tall things keep away from the spaghetti pots, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 10:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in [-2, 0, 2]:   # three tall shiny prongs
		for y in 3:
			_air_put(o.x + dx, g + y, o.y, IRON_BLOCK)
	for dx in range(-2, 3):
		_air_put(o.x + dx, g + 3, o.y, IRON_BLOCK)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 4, o.y, IRON_BLOCK)
	for y in range(5, 10):
		_air_put(o.x, g + y, o.y, IRON_BLOCK)
	if i % 2 == 0:
		_air_put(o.x - 1, g + 2, o.y, HAY)
		_air_put(o.x + 1, g + 2, o.y, HAY)
	giant_forks += 1
	fork_spots.append(Vector2(o))
	keep_out.append([Vector2(o), 3.0])


## Noodle Town: a cheese and tomato picnic: a holey cheese wheel with a wedge cut out and a big red tomato with a green top, on a checked picnic cloth.
func _cheese_picnic(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for fp: Vector2 in fork_spots:   # (a fork never squeezes up against a dish)
		if fp.distance_to(Vector2(o)) < 8.0:
			return
	for d: Vector2 in dish_spots:   # (nor does another dish: their picnic cloths stay apart)
		if d.distance_to(Vector2(o)) < 6.0:
			return
	for p: Vector3 in noodly_spots:   # (tall things keep away from the spaghetti pots, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-2, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 4:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-3, 4):
		for dz in range(-2, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE)
	var s := 1 if i % 2 == 0 else -1
	for dx in [-2, -1]:
		for dz in [-1, 0]:
			_air_put(o.x + dx * s, g, o.y + dz, WOOL_YELLOW)
			if not (dx == -1 and dz == 0):
				_air_put(o.x + dx * s, g + 1, o.y + dz, WOOL_YELLOW)
	for dx in [1, 2]:
		for dz in [-1, 0]:
			_air_put(o.x + dx * s, g, o.y + dz, WOOL_RED)
			_air_put(o.x + dx * s, g + 1, o.y + dz, WOOL_RED)
	_air_put(o.x + 2 * s, g + 2, o.y - 1, WOOL_GREEN)
	cheese_picnics += 1
	dish_spots.append(Vector2(o))
	keep_out.append([Vector2(o), 3.0])


## Noodle Town: a spaghetti bowl as big as a house: a white bowl heaped with golden noodles, tomato sauce and meatballs, on a checked picnic cloth.
func _spaghetti_bowl(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 4.0):
		return
	for fp: Vector2 in fork_spots:   # (a fork never squeezes up against a dish)
		if fp.distance_to(Vector2(o)) < 8.0:
			return
	for d: Vector2 in dish_spots:   # (nor does another dish: their picnic cloths stay apart)
		if d.distance_to(Vector2(o)) < 6.0:
			return
	for p: Vector3 in noodly_spots:   # (tall things keep away from the spaghetti pots, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 10.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 7:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, WOOL_WHITE)
	for y in [1, 2]:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var rim := absi(dx) == 2 or absi(dz) == 2
				_air_put(o.x + dx, g + y, o.y + dz, WOOL_WHITE if rim else HAY)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var c := HAY
			if dx == 0 and dz == 0:
				c = WOOL_RED
			elif (dx == 1 and dz == 1) or (dx == -1 and dz == -1 and i % 2 == 0):
				c = MUD
			_air_put(o.x + dx, g + 3, o.y + dz, c)
	_air_put(o.x, g + 4, o.y, MUD)
	spaghetti_bowls += 1
	dish_spots.append(Vector2(o))
	keep_out.append([Vector2(o), 4.0])


## BURGER DINER: a BURGER GRILL (grill.gd) in the middle of a round black and white checker mat with a red edge.
var sizzle_spots: Array = []     # Vector3
var giant_burgers := 0
var fries_boxes := 0
var diner_signs := 0

func _sizzle_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in sizzle_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else (WOOL_BLACK if (dx + dz) % 2 == 0 else WOOL_WHITE))
	sizzle_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Burger Diner: a giant burger (3 x 3): bun, patty, cheese with lettuce corners, bun and a round bun top, on a checker patch.
func _giant_burger(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in sizzle_spots:   # (tall things keep away from the burger grills, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLACK if (dx + dz) % 2 == 0 else WOOL_WHITE)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var corner := dx != 0 and dz != 0
			_air_put(o.x + dx, g, o.y + dz, HAY)
			_air_put(o.x + dx, g + 1, o.y + dz, MUD)
			_air_put(o.x + dx, g + 2, o.y + dz, WOOL_GREEN if corner else WOOL_YELLOW)
			_air_put(o.x + dx, g + 3, o.y + dz, HAY)
	_air_put(o.x, g + 4, o.y, HAY)
	giant_burgers += 1
	keep_out.append([Vector2(o), 3.0])


## Burger Diner: a fries box: a red and white striped box (2 wide) full of golden fries, on a checker patch.
func _fries_box(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	for p: Vector3 in sizzle_spots:   # (tall things keep away from the burger grills, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 4:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-1, 3):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLACK if (dx + dz) % 2 == 0 else WOOL_WHITE)
	for dx in 2:
		_air_put(o.x + dx, g, o.y, STRIPES)
		_air_put(o.x + dx, g + 1, o.y, STRIPES)
		_air_put(o.x + dx, g + 2, o.y, WOOL_YELLOW)
	if i % 2 == 0:
		_air_put(o.x + (1 if i % 4 == 0 else 0), g + 3, o.y, WOOL_YELLOW)
	fries_boxes += 1
	keep_out.append([Vector2(o), 1.8])


## Burger Diner: a diner sign: a ketchup bottle and a mustard bottle hold up a bright sign (you can walk under it), on a checker patch.
func _diner_sign(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	for p: Vector3 in sizzle_spots:   # (tall things keep away from the burger grills, so you can always see them)
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 9.0:
			return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 6:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLACK if (dx + dz) % 2 == 0 else WOOL_WHITE)
	for y in 3:
		_air_put(o.x - 2, g + y, o.y, WOOL_RED)
		_air_put(o.x + 2, g + y, o.y, WOOL_YELLOW)
	_air_put(o.x - 2, g + 3, o.y, WOOL_WHITE)
	_air_put(o.x + 2, g + 3, o.y, WOOL_RED)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 3, o.y, [FIREWORK_BLOCK, NEON, STAR_BLOCK, NEON, FIREWORK_BLOCK][(i + dx + 1) % 5])
	diner_signs += 1
	keep_out.append([Vector2(o), 3.0])


## TIKI ISLAND: a COCONUT PALM (coconutpalm.gd) in the middle of a round sandy pad with a red and yellow flower garland edge.
var coconut_spots: Array = []     # Vector3
var straw_huts := 0
var tiki_poles := 0
var flower_arches := 0

func _coconut_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in coconut_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_YELLOW) if d2 > 5 else SANDSTONE)
	coconut_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Tiki Island: a straw hut: a little plank hut (3 by 3) with a door in front and a straw roof.
func _straw_hut(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 4:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			for y in 2:
				if not (dx == 0 and dz == 1):
					_air_put(o.x + dx, g + y, o.y + dz, PLANKS)
			_air_put(o.x + dx, g + 2, o.y + dz, HAY)
	_air_put(o.x, g + 2, o.y, HAY)
	_air_put(o.x, g + 3, o.y, HAY)
	straw_huts += 1
	keep_out.append([Vector2(o), 2.5])


## Tiki Island: a tiki pole: a carved wooden pole with a red and yellow painted middle and leaves on top.
func _tiki_pole(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, [WOOL_RED, WOOL_YELLOW, PLANKS][i % 3])
	_air_put(o.x, g + 2, o.y, LOG)
	_air_put(o.x, g + 3, o.y, LEAVES)
	tiki_poles += 1
	keep_out.append([Vector2(o), 1.5])


## Tiki Island: a flower arch: two wooden posts with a garland of bright flowers between them (you can walk under it).
func _flower_arch(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for y in 3:
		_air_put(o.x - 2, g + y, o.y, LOG)
		_air_put(o.x + 2, g + y, o.y, LOG)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 2, o.y, [WOOL_RED, LEAVES, WOOL_YELLOW, WOOL_WHITE, LEAVES][(i + dx + 1) % 5])
	flower_arches += 1
	keep_out.append([Vector2(o), 3.0])


## SNEEZY GARDEN: a SNEEZE FLOWER (sneezeflower.gd) in the middle of a round daisy pad (white petals round a yellow middle).
var achoo_spots: Array = []     # Vector3
var big_daisies := 0
var garden_hedges := 0
var giant_ladybugs := 0

func _achoo_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in achoo_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_WHITE if d2 > 5 else WOOL_YELLOW)
	achoo_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Sneezy Garden: a giant daisy: a green stem with a leaf, and a flower head of white (or red or blue) petals round a yellow middle.
func _big_daisy(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 5:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for y in 3:
		_air_put(o.x, g + y, o.y, WOOL_GREEN)
	_air_put(o.x + 1, g + 1, o.y, LEAVES)
	_air_put(o.x, g + 3, o.y, WOOL_YELLOW)
	var petal: int = [WOOL_WHITE, WOOL_WHITE, WOOL_RED, WOOL_BLUE][i % 4]
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_air_put(o.x + d.x, g + 3, o.y + d.y, petal)
	big_daisies += 1
	keep_out.append([Vector2(o), 2.0])


## Sneezy Garden: a hedge: a neat green hedge, 4 blocks long and 2 high.
func _garden_hedge(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var along := Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	for k in 4:
		var c := o + along * k
		if ground_at(c.x, c.y) != g:
			return
		for y in 3:
			if get_cell(c.x, g + y, c.y) != AIR:
				return
	for k in 4:
		var c := o + along * k
		_air_put(c.x, g, c.y, LEAVES)
		_air_put(c.x, g + 1, c.y, LEAVES)
	garden_hedges += 1
	keep_out.append([Vector2(o + along * 2), 2.5])


## Sneezy Garden: a giant ladybug: a red back with black spots and a black head (you can hop on it).
func _giant_ladybug(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 2:
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 3:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for dx in 2:
		_air_put(o.x + dx, g, o.y - 1, WOOL_BLACK)
		for dz in 3:
			_air_put(o.x + dx, g, o.y + dz, WOOL_RED)
		for dz in 2:
			_air_put(o.x + dx, g + 1, o.y + dz, WOOL_BLACK if (dx + dz) % 2 == 0 else WOOL_RED)
	giant_ladybugs += 1
	keep_out.append([Vector2(o), 2.5])


## SNOWBALL FORT: a SNOWBALL CANNON (snowcannon.gd) in the middle of a round wooden deck with a red and blue striped edge.
var splat_spots: Array = []     # Vector3
var snow_walls := 0
var snowball_sleds := 0
var ice_slides := 0

func _splat_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in splat_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_BLUE) if d2 > 5 else PLANKS)
	splat_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Snowball Fort: a snow fort wall: a wall of packed snow 5 long and 2 high with bumps on top and a little red flag.
func _snow_wall(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var d := Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	for k in range(-2, 3):
		var c := o + d * k
		if ground_at(c.x, c.y) != g:
			return
		for y in 5:
			if get_cell(c.x, g + y, c.y) != AIR:
				return
	for k in range(-2, 3):
		var c := o + d * k
		_air_put(c.x, g, c.y, WOOL_WHITE)
		_air_put(c.x, g + 1, c.y, WOOL_WHITE)
		if k % 2 == 0:
			_air_put(c.x, g + 2, c.y, WOOL_WHITE)
	var e := o + d * 2
	_air_put(e.x, g + 3, e.y, LOG)
	_air_put(e.x, g + 4, e.y, WOOL_RED)
	snow_walls += 1
	keep_out.append([Vector2(o), 3.0])


## Snowball Fort: a snowball sled: a giant sled (3 long, 2 wide, with a curled-up front), red, blue or green, with snowballs on it.
func _snowball_sled(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 4:
		for dz in 2:
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 3:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	var c: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN][i % 3]
	for dz in 2:
		for dx in 3:
			_air_put(o.x + dx, g, o.y + dz, c)
		_air_put(o.x + 3, g + 1, o.y + dz, c)
	_air_put(o.x, g + 1, o.y, WOOL_WHITE)
	_air_put(o.x + 1, g + 1, o.y + 1, WOOL_WHITE)
	snowball_sleds += 1
	keep_out.append([Vector2(o), 2.5])


## Snowball Fort: an ice slide: snowy steps up one side (1, 2, 3 high) and a slippery ice slope down the other, 2 wide.
func _ice_slide(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in 2:
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 5:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	var hs := [1, 2, 3, 3, 2, 1]
	for k in 6:
		for dz in 2:
			for y in int(hs[k]):
				_air_put(o.x - 2 + k, g + y, o.y + dz, WOOL_WHITE if k < 3 else ICE)
	ice_slides += 1
	keep_out.append([Vector2(o), 4.0])


## MINI GOLF: a GIANT GOLF BALL (golftee.gd) in the middle of a round green tee box with a red and white chequered edge.
var fore_spots: Array = []     # Vector3
var flag_holes := 0
var sand_traps := 0
var castle_holes := 0

func _fore_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in fore_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_WHITE if (dx + dz) % 2 == 0 else WOOL_RED) if d2 > 5 else WOOL_GREEN)
	fore_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Mini Golf: a little flag hole: a round patch of striped putting turf with a black hole, a white flag pole and a flag.
func _flag_hole(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 4:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				set_cell(o.x + dx, g - 1, o.y + dz, TURF)
	set_cell(o.x - 1, g - 1, o.y, WOOL_BLACK)
	for y in 3:
		_air_put(o.x + 1, g + y, o.y, WOOL_WHITE)
	_air_put(o.x + 2, g + 2, o.y, [WOOL_RED, WOOL_YELLOW, WOOL_BLUE][i % 3])
	flag_holes += 1
	keep_out.append([Vector2(o), 3.0])


## Mini Golf: a sand trap: an oval of sand in the lawn with a giant white golf ball (a white block) in it.
func _sand_trap(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 2:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-3, 4):
		for dz in range(-2, 3):
			if dx * dx * 4 + dz * dz * 9 <= 36:
				set_cell(o.x + dx, g - 1, o.y + dz, SAND)
	_air_put(o.x + (i % 3) - 1, g, o.y, WOOL_WHITE)
	sand_traps += 1
	keep_out.append([Vector2(o), 3.5])


## Mini Golf: a castle hole: a little castle wall with an archway in the middle for the ball, battlements and a red banner.
func _castle_hole(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 5:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-2, 3):
		for y in 2:
			if dx != 0 or y == 1:
				_air_put(o.x + dx, g + y, o.y, CASTLE_WALL)
	for dx in [-2, 0, 2]:
		_air_put(o.x + dx, g + 2, o.y, CASTLE_WALL)
	_air_put(o.x, g + 3, o.y, BANNER_BLOCK)
	castle_holes += 1
	keep_out.append([Vector2(o), 3.0])


## RAINY DAY TOWN: a RAIN CLOUD (raincloud.gd) in the middle of a round blue puddle with a yellow and red edge.
var drizzle_spots: Array = []     # Vector3
var boot_pairs := 0
var duck_puddles := 0
var block_rainbows := 0

func _drizzle_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in drizzle_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_RED) if d2 > 5 else WOOL_BLUE)
	drizzle_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Rainy Day Town: a pair of giant rain boots: two boots (a foot 2 long and a tall shaft), yellow, red or green.
func _rain_boots(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 3:
		for dz in 2:
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 4:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	var c: int = [WOOL_YELLOW, WOOL_RED, WOOL_GREEN][i % 3]
	for dx in [0, 2]:
		_air_put(o.x + dx, g, o.y, c)
		_air_put(o.x + dx, g, o.y + 1, c)
		_air_put(o.x + dx, g + 1, o.y, c)
		_air_put(o.x + dx, g + 2, o.y, c)
	boot_pairs += 1
	keep_out.append([Vector2(o), 2.5])


## Rainy Day Town: a rubber duck puddle: a round blue puddle in the ground with a big yellow rubber duck sitting in it.
func _duck_puddle(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
			for y in 3:
				if get_cell(x, g + y, z) != AIR:
					return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE)
	_air_put(o.x, g, o.y, WOOL_YELLOW)
	_air_put(o.x + 1, g, o.y, WOOL_YELLOW)
	_air_put(o.x + 1, g + 1, o.y, WOOL_YELLOW)
	_air_put(o.x + 2, g + 1, o.y, WOOL_RED)
	duck_puddles += 1
	keep_out.append([Vector2(o), 3.0])


## Rainy Day Town: a little block rainbow: red, yellow and blue arches with white cloud puffs at both feet.
func _block_rainbow(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-4, 5):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 6:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	var bands := [[WOOL_RED, [[3, 0], [3, 1], [3, 2], [2, 3], [1, 4], [0, 4]]], [WOOL_YELLOW, [[2, 0], [2, 1], [2, 2], [1, 3], [0, 3]]], [WOOL_BLUE, [[1, 0], [1, 1], [1, 2], [0, 2]]]]
	for bd: Array in bands:
		for c: Array in bd[1]:
			_air_put(o.x + int(c[0]), g + int(c[1]), o.y, bd[0])
			_air_put(o.x - int(c[0]), g + int(c[1]), o.y, bd[0])
	for sx in [-4, 4]:
		_air_put(o.x + sx, g, o.y, WOOL_WHITE)
	block_rainbows += 1
	keep_out.append([Vector2(o), 5.0])


## LAUNDRY LAND: a WASHING MACHINE (washer.gd) in the middle of a round blue bath mat with a yellow and white edge.
var wash_spots: Array = []     # Vector3
var laundry_baskets := 0
var towel_stacks := 0
var clotheslines := 0

func _wash_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in wash_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_BLUE)
	wash_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Laundry Land: a laundry basket: a wide wicker basket with two piles of clothes on top.
func _laundry_basket(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 2:
		for dz in 2:
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 3:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for dx in 2:
		for dz in 2:
			_air_put(o.x + dx, g, o.y + dz, HAY)
	_air_put(o.x, g + 1, o.y, [WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 3])
	_air_put(o.x + 1, g + 1, o.y + 1, [WOOL_WHITE, WOOL_GREEN, STRIPES][i % 3])
	laundry_baskets += 1
	keep_out.append([Vector2(o), 2.0])


## Laundry Land: a towel stack: three giant folded towels (2 wide), blue, striped and white.
func _towel_stack(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 2:
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in 2:
		_air_put(o.x + dx, g, o.y, WOOL_BLUE)
		_air_put(o.x + dx, g + 1, o.y, STRIPES)
		_air_put(o.x + dx, g + 2, o.y, WOOL_WHITE)
	towel_stacks += 1
	keep_out.append([Vector2(o), 1.8])


## Laundry Land: a clothesline: two wooden posts with giant clothes hanging between them (you can walk under them).
func _clothesline(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for y in 3:
		_air_put(o.x - 2, g + y, o.y, LOG)
		_air_put(o.x + 2, g + y, o.y, LOG)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 2, o.y, [WOOL_RED, STRIPES, WOOL_BLUE, WOOL_YELLOW, WOOL_WHITE][(i + dx + 1) % 5])
	clotheslines += 1
	keep_out.append([Vector2(o), 3.0])


## PIPE LAND: a WARP PIPE (warppipe.gd) in the middle of a round brick pad with a yellow and white edge.
var warp_spots: Array = []     # Vector3
var big_pipes := 0
var block_rows := 0
var spotted_shrooms := 0

func _warp_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in warp_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else BRICK)
	warp_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## Pipe land: a giant pipe: a fat pipe (mostly green, now and then red or blue) with a wide rim and a dark hole on top.
func _big_pipe(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.5):
		return
	var g := ground_at(o.x, o.y)
	var h := 3 + big_pipes % 3
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(dx) <= 1 and absi(dz) <= 1 and ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in h + 3:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	var col: int = [WOOL_GREEN, WOOL_GREEN, WOOL_RED, WOOL_GREEN, WOOL_GREEN, WOOL_BLUE][big_pipes % 6]
	for y in h + 2:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var rim := absi(dx) == 2 or absi(dz) == 2
				if rim and (y < h or (absi(dx) == 2 and absi(dz) == 2)):
					continue
				if y == h + 1 and not rim:
					continue
				_air_put(o.x + dx, g + y, o.y + dz, WOOL_BLACK if (y == h and not rim) else col)
	big_pipes += 1
	keep_out.append([Vector2(o), 3.5])


## Pipe land: a floating block row: bricks and ? blocks up in the air, to bonk from below.
func _block_row(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.5):
		return
	var g := ground_at(o.x, o.y)
	var along_x := block_rows % 2 == 0
	for k in range(-2, 3):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		if ground_at(x, z) != g:
			return
		for y in 6:
			if get_cell(x, g + y, z) != AIR:
				return
	for k in range(-2, 3):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		_air_put(x, g + 3, z, MYSTERY if absi(k) == 1 else BRICK)
	block_rows += 1
	keep_out.append([Vector2(o), 2.5])


## Pipe land: a big spotted mushroom: a white stalk with a wide red cap full of white spots.
func _spotted_shroom(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.5):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for y in 6:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for y in 3:
		_air_put(o.x, g + y, o.y, WOOL_WHITE)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(dx) == 2 and absi(dz) == 2:
				continue
			_air_put(o.x + dx, g + 3, o.y + dz, WOOL_WHITE if (absi(dx) + absi(dz) == 2 and (dx == 0 or dz == 0)) else WOOL_RED)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 4, o.y + dz, WOOL_WHITE if (dx == 0 and dz == 0) else WOOL_RED)
	spotted_shrooms += 1
	keep_out.append([Vector2(o), 3.0])


## BLUE BOMB FACTORY: a BLUE BOMB BARREL (bombbarrel.gd) in the middle of a round steel blast pad with a yellow and black edge.
var kaboom_spots: Array = []     # Vector3
var bomb_crates := 0
var bomb_piles := 0
var conveyor_belts := 0

func _kaboom_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in kaboom_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else STEEL)
	kaboom_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## BLUE BOMB FACTORY: a bomb crate: a wooden crate with a red lid.
func _bomb_crate(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, PLANKS)
	_air_put(o.x, g + 1, o.y, WOOL_RED)
	bomb_crates += 1
	keep_out.append([Vector2(o), 1.4])


## BLUE BOMB FACTORY: a blue bomb pile: two blue blocks with a black fuse block on top.
func _bomb_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, WOOL_BLUE)
	_air_put(o.x, g + 2, o.y, WOOL_BLACK)
	bomb_piles += 1
	keep_out.append([Vector2(o), 1.4])


## BLUE BOMB FACTORY: a conveyor belt: 3 wide of steel with a black belt on top.
func _conveyor_belt(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, STEEL)
		_air_put(o.x + dx, g + 1, o.y, ROAD)
	conveyor_belts += 1
	keep_out.append([Vector2(o), 2.0])


## SCHOOL YARD: a SCHOOL BELL (schoolbell.gd) in the middle of a round red hopscotch mat with a yellow and white edge.
var school_spots: Array = []     # Vector3
var school_desks := 0
var book_piles := 0
var chalkboards := 0

func _school_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in school_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_RED)
	school_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SCHOOL YARD: a school desk: a wooden desk top on a steel leg.
func _school_desk(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, PLANKS)
	school_desks += 1
	keep_out.append([Vector2(o), 1.4])


## SCHOOL YARD: a book pile: a blue book, a red one and a yellow one on top.
func _book_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, WOOL_RED)
	_air_put(o.x, g + 2, o.y, WOOL_YELLOW)
	book_piles += 1
	keep_out.append([Vector2(o), 1.4])


## SCHOOL YARD: a chalkboard: 3 wide of black on wooden legs.
func _chalkboard(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	_air_put(o.x - 1, g, o.y, LOG)
	_air_put(o.x + 1, g, o.y, LOG)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 1, o.y, WOOL_BLACK)
		_air_put(o.x + dx, g + 2, o.y, WOOL_BLACK)
	chalkboards += 1
	keep_out.append([Vector2(o), 2.0])


## SUPER MARKET: a CASH REGISTER (cashreg.gd) in the middle of a round blue counter mat with a red and yellow edge.
var cash_spots: Array = []     # Vector3
var fruit_crates := 0
var can_stacks := 0
var shopping_carts := 0

func _cash_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in cash_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_YELLOW) if d2 > 5 else WOOL_BLUE)
	cash_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SUPER MARKET: a fruit crate: a wooden crate with apples (or oranges, or limes) on top.
func _fruit_crate(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, PLANKS)
	_air_put(o.x, g + 1, o.y, [WOOL_RED, WOOL_YELLOW, WOOL_GREEN][i % 3])
	fruit_crates += 1
	keep_out.append([Vector2(o), 1.4])


## SUPER MARKET: a can stack: shiny cans piled up 3 high.
func _can_stack(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, IRON_BLOCK)
	_air_put(o.x, g + 1, o.y, WOOL_RED)
	_air_put(o.x, g + 2, o.y, IRON_BLOCK)
	can_stacks += 1
	keep_out.append([Vector2(o), 1.4])


## SUPER MARKET: a shopping cart: 3 wide of steel with a blue handle end.
func _shopping_cart(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, STEEL)
	_air_put(o.x - 1, g + 1, o.y, WOOL_BLUE)
	shopping_carts += 1
	keep_out.append([Vector2(o), 2.0])


## BREAKFAST TOWN: a TOASTER (toaster.gd) in the middle of a round yellow plate with a red and white checked edge.
var toast_spots: Array = []     # Vector3
var pancake_stacks := 0
var juice_glasses := 0
var cereal_boxes := 0

func _toast_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in toast_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_YELLOW)
	toast_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## BREAKFAST TOWN: a pancake stack: yellow pancakes with a drip of syrup on top.
func _pancake_stack(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_YELLOW)
	_air_put(o.x, g + 1, o.y, HONEY_BLOCK)
	pancake_stacks += 1
	keep_out.append([Vector2(o), 1.4])


## BREAKFAST TOWN: a juice glass: a glass with orange juice in it.
func _juice_glass(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_YELLOW)
	_air_put(o.x, g + 1, o.y, WINDOW)
	juice_glasses += 1
	keep_out.append([Vector2(o), 1.4])


## BREAKFAST TOWN: a cereal box: 3 wide and tall, red with a white middle.
func _cereal_box(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, WOOL_RED)
		_air_put(o.x + dx, g + 1, o.y, WOOL_WHITE if dx == 0 else WOOL_RED)
		_air_put(o.x + dx, g + 2, o.y, WOOL_RED)
	cereal_boxes += 1
	keep_out.append([Vector2(o), 2.0])


## FROGGY POND: a BIG FROG (bigfrog.gd) in the middle of a round green lily pad with a yellow flower edge.
var frog_spots: Array = []     # Vector3
var cattails := 0
var frog_rocks := 0
var mossy_logs := 0

func _frog_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in frog_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_GREEN if (dx + dz) % 2 == 0 else WOOL_YELLOW) if d2 > 5 else WOOL_GREEN)
	frog_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## FROGGY POND: a cattail: a tall green stalk with a brown top.
func _cattail(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_GREEN)
	_air_put(o.x, g + 1, o.y, WOOL_GREEN)
	_air_put(o.x, g + 2, o.y, LOG)
	cattails += 1
	keep_out.append([Vector2(o), 1.4])


## FROGGY POND: a frog rock: a grey rock with a green frog sitting on top.
func _frog_rock(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STONE)
	_air_put(o.x, g + 1, o.y, WOOL_GREEN)
	frog_rocks += 1
	keep_out.append([Vector2(o), 1.4])


## FROGGY POND: a mossy log: 3 long, lying down, with moss on the middle.
func _mossy_log(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LEAVES)
	mossy_logs += 1
	keep_out.append([Vector2(o), 2.0])


## GUMBALL LAND: a GUMBALL MACHINE (gumball.gd) in the middle of a round blue mat with a red and white candy edge.
var gum_spots: Array = []     # Vector3
var giant_gumballs := 0
var gumdrop_piles := 0
var candy_jars := 0

func _gum_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in gum_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_BLUE)
	gum_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## GUMBALL LAND: a giant gumball: a big round blob of colour (2 high, one colour).
func _giant_gumball(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	var c: int = [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN][i % 4]
	_air_put(o.x, g, o.y, c)
	_air_put(o.x, g + 1, o.y, c)
	giant_gumballs += 1
	keep_out.append([Vector2(o), 1.4])


## GUMBALL LAND: a gumdrop pile: a green gumdrop with a red one on top.
func _gumdrop_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_GREEN)
	_air_put(o.x, g + 1, o.y, WOOL_RED)
	gumdrop_piles += 1
	keep_out.append([Vector2(o), 1.4])


## GUMBALL LAND: a candy jar: 3 wide of glass on a candy cane base, with a white lid.
func _candy_jar(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, CANDY_CANE)
		_air_put(o.x + dx, g + 1, o.y, WINDOW)
	_air_put(o.x, g + 2, o.y, WOOL_WHITE)
	candy_jars += 1
	keep_out.append([Vector2(o), 2.0])


## SKY AIRPORT: a PROPELLER (propeller.gd) in the middle of a round steel landing pad with a yellow and black edge.
var propel_spots: Array = []     # Vector3
var wind_socks := 0
var suitcase_piles := 0
var control_towers := 0

func _propel_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in propel_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else STEEL)
	propel_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SKY AIRPORT: a wind sock: a steel pole with an orange and white sock on top.
func _wind_sock(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, STEEL)
	_air_put(o.x, g + 2, o.y, WOOL_WHITE)
	_air_put(o.x, g + 3, o.y, STRIPES)
	wind_socks += 1
	keep_out.append([Vector2(o), 1.4])


## SKY AIRPORT: a suitcase pile: a blue suitcase with a yellow one on top.
func _suitcase_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, WOOL_YELLOW)
	suitcase_piles += 1
	keep_out.append([Vector2(o), 1.4])


## SKY AIRPORT: a little control tower: 3 wide of white with a glass room on the middle.
func _control_tower(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, STONE_BRICK)
	_air_put(o.x, g + 1, o.y, STONE_BRICK)
	_air_put(o.x, g + 2, o.y, WINDOW)
	control_towers += 1
	keep_out.append([Vector2(o), 2.0])


## KITTY TOWN: a YARN BALL (yarnball.gd) in the middle of a round blue cushion with a red and white edge.
var yarn_spots: Array = []     # Vector3
var scratch_posts := 0
var fish_bowls := 0
var cat_beds := 0

func _yarn_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in yarn_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_BLUE)
	yarn_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## KITTY TOWN: a scratching post: a log post with a soft yellow top.
func _scratch_post(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LOG)
	_air_put(o.x, g + 2, o.y, WOOL_YELLOW)
	scratch_posts += 1
	keep_out.append([Vector2(o), 1.4])


## KITTY TOWN: a fish bowl: a glass bowl on a blue stand.
func _fish_bowl(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, WINDOW)
	fish_bowls += 1
	keep_out.append([Vector2(o), 1.4])


## KITTY TOWN: a cat bed: 3 wide of red with raised red ends.
func _cat_bed(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, WOOL_RED)
	_air_put(o.x - 1, g + 1, o.y, WOOL_RED)
	_air_put(o.x + 1, g + 1, o.y, WOOL_RED)
	cat_beds += 1
	keep_out.append([Vector2(o), 2.0])


## NIGHT FOREST: a FIREFLY JAR (fireflyjar.gd) in the middle of a round blue pad with a black edge and little glowing lanterns.
var ffly_spots: Array = []     # Vector3
var glow_shrooms := 0
var owl_stumps := 0
var moon_stones := 0

func _ffly_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in ffly_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (LANTERN if (dx + dz) % 3 == 0 else WOOL_BLACK) if d2 > 5 else WOOL_BLUE)
	ffly_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## NIGHT FOREST: a glow mushroom: a white stem with a glowing cap.
func _glow_shroom(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_WHITE)
	_air_put(o.x, g + 1, o.y, LANTERN)
	glow_shrooms += 1
	keep_out.append([Vector2(o), 1.4])


## NIGHT FOREST: an owl stump: an old tree stump, two logs high.
func _owl_stump(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LOG)
	owl_stumps += 1
	keep_out.append([Vector2(o), 1.4])


## NIGHT FOREST: a moon stone: 3 wide of stone with a glowing lantern on top in the middle.
func _moon_stone(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, STONE)
	_air_put(o.x, g + 1, o.y, LANTERN)
	moon_stones += 1
	keep_out.append([Vector2(o), 2.0])


## RAINBOW HILLS: a RAINBOW PRISM (prism.gd) in the middle of a round white pad with a rainbow edge.
var prism_spots: Array = []     # Vector3
var rainbow_flowers := 0
var pot_golds := 0
var color_arches := 0

func _prism_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in prism_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, ([WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE][posmod(dx + dz, 4)]) if d2 > 5 else WOOL_WHITE)
	prism_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## RAINBOW HILLS: a rainbow flower: a green stem with a bright colored head.
func _rainbow_flower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_GREEN)
	_air_put(o.x, g + 1, o.y, [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_WHITE][i % 4])
	rainbow_flowers += 1
	keep_out.append([Vector2(o), 1.4])


## RAINBOW HILLS: a pot of gold: a black pot with gold on top.
func _pot_gold(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLACK)
	_air_put(o.x, g + 1, o.y, GOLD_BLOCK)
	pot_golds += 1
	keep_out.append([Vector2(o), 1.4])


## RAINBOW HILLS: a color arch: red and yellow posts with a blue top, 3 wide, to walk under.
func _color_arch(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for y in 2:
		_air_put(o.x - 1, g + y, o.y, WOOL_RED)
		_air_put(o.x + 1, g + y, o.y, WOOL_YELLOW)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 2, o.y, WOOL_BLUE)
	color_arches += 1
	keep_out.append([Vector2(o), 2.0])


## CHOCOLATE FACTORY: a CHOCOLATE FOUNTAIN (chocofountain.gd) in the middle of a round pink pad with a red and white candy edge.
var choc_spots: Array = []     # Vector3
var choco_bars := 0
var candy_poles := 0
var cocoa_vats := 0

func _choc_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in choc_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_WHITE if (dx + dz) % 2 == 0 else WOOL_RED) if d2 > 5 else FROSTING)
	choc_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## CHOCOLATE FACTORY: a chocolate bar standing on end: two chocolate blocks in a red wrapper.
func _choco_bar(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_RED)
	_air_put(o.x, g + 1, o.y, MUD)
	_air_put(o.x, g + 2, o.y, MUD)
	choco_bars += 1
	keep_out.append([Vector2(o), 1.4])


## CHOCOLATE FACTORY: a candy cane pole: three candy cane blocks.
func _candy_pole(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, CANDY_CANE)
	_air_put(o.x, g + 1, o.y, CANDY_CANE)
	_air_put(o.x, g + 2, o.y, CANDY_CANE)
	candy_poles += 1
	keep_out.append([Vector2(o), 1.4])


## CHOCOLATE FACTORY: a cocoa vat: 3 wide of iron with chocolate on top.
func _cocoa_vat(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, IRON_BLOCK)
		_air_put(o.x + dx, g + 1, o.y, MUD)
	cocoa_vats += 1
	keep_out.append([Vector2(o), 2.0])


## PIXEL PARK: a GAME BUTTON (gamebutton.gd) in the middle of a round black pad with a red and blue checkered edge.
var btn_spots: Array = []     # Vector3
var pixel_trees := 0
var power_cubes := 0
var joysticks := 0

func _btn_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in btn_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_BLUE) if d2 > 5 else WOOL_BLACK)
	btn_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## PIXEL PARK: a pixel tree: a log trunk with a blocky green top.
func _pixel_tree(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LOG)
	_air_put(o.x, g + 2, o.y, WOOL_GREEN)
	_air_put(o.x, g + 3, o.y, WOOL_GREEN)
	pixel_trees += 1
	keep_out.append([Vector2(o), 1.4])


## PIXEL PARK: a power cube: a shiny star block on a black stand.
func _power_cube(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLACK)
	_air_put(o.x, g + 1, o.y, STAR_BLOCK)
	power_cubes += 1
	keep_out.append([Vector2(o), 1.4])


## PIXEL PARK: a joystick statue: a black base 3 wide with a steel stick and a red ball on top.
func _joystick(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, WOOL_BLACK)
	_air_put(o.x, g + 1, o.y, STEEL)
	_air_put(o.x, g + 2, o.y, WOOL_RED)
	joysticks += 1
	keep_out.append([Vector2(o), 2.0])


## SPACE STATION: a TELEPORTER PAD (telepad.gd) in the middle of a round iron pad with a glowing neon and black edge.
var tele_spots: Array = []     # Vector3
var control_panels := 0
var rocket_models := 0
var star_windows := 0

func _tele_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in tele_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (NEON if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else IRON_BLOCK)
	tele_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SPACE STATION: a control panel: an iron block with a glowing screen on top.
func _control_panel(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, IRON_BLOCK)
	_air_put(o.x, g + 1, o.y, NEON)
	control_panels += 1
	keep_out.append([Vector2(o), 1.4])


## SPACE STATION: a model rocket: a white body on steel with a red nose.
func _rocket_model(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, WOOL_WHITE)
	_air_put(o.x, g + 2, o.y, WOOL_WHITE)
	_air_put(o.x, g + 3, o.y, WOOL_RED)
	rocket_models += 1
	keep_out.append([Vector2(o), 1.4])


## SPACE STATION: a star window: 3 wide of steel with windows above, to look out at the stars.
func _star_window(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, STEEL)
		_air_put(o.x + dx, g + 1, o.y, WINDOW)
	star_windows += 1
	keep_out.append([Vector2(o), 2.0])


## SUBMARINE BAY: a SONAR BUOY (sonar.gd) in the middle of a round pool tile pad with a blue and white edge.
var sonar_spots: Array = []     # Vector3
var dock_crates := 0
var red_buoys := 0
var sea_rocks := 0

func _sonar_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in sonar_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else POOL_TILE)
	sonar_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SUBMARINE BAY: a stack of 2 dock crates with a yellow rope box on top.
func _dock_crate(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, PLANKS)
	_air_put(o.x, g + 1, o.y, PLANKS)
	_air_put(o.x, g + 2, o.y, HAY)
	dock_crates += 1
	keep_out.append([Vector2(o), 1.4])


## SUBMARINE BAY: a big red and white buoy standing on the sand.
func _red_buoy(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_RED)
	_air_put(o.x, g + 1, o.y, WOOL_WHITE)
	_air_put(o.x, g + 2, o.y, WOOL_RED)
	_air_put(o.x, g + 3, o.y, LANTERN)
	red_buoys += 1
	keep_out.append([Vector2(o), 1.4])


## SUBMARINE BAY: a round sea rock: 3 wide of stone with a mossy middle.
func _sea_rock(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, STONE)
	_air_put(o.x, g + 1, o.y, WOOL_GREEN)
	sea_rocks += 1
	keep_out.append([Vector2(o), 2.0])


## THEME PARK: a SPINNING TEACUP (teacup.gd) in the middle of a round blue pad with a red and white edge.
var cup_spots: Array = []     # Vector3
var ticket_booths := 0
var balloon_poles := 0
var prize_stands := 0

func _cup_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in cup_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_BLUE)
	cup_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## THEME PARK: a little ticket booth: 2 striped blocks with a red roof.
func _ticket_booth(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STRIPES)
	_air_put(o.x, g + 1, o.y, WINDOW)
	_air_put(o.x, g + 2, o.y, WOOL_RED)
	ticket_booths += 1
	keep_out.append([Vector2(o), 1.4])


## THEME PARK: a post with a bunch of balloons: a steel post with coloured blocks on top.
func _balloon_pole(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	var c := [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN]
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, STEEL)
	_air_put(o.x, g + 2, o.y, c[i % 4])
	_air_put(o.x, g + 3, o.y, c[(i + 1) % 4])
	balloon_poles += 1
	keep_out.append([Vector2(o), 1.4])


## THEME PARK: a prize stand: 3 wide of planks with prizes in a row on top.
func _prize_stand(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, PLANKS)
		_air_put(o.x + dx, g + 1, o.y, [WOOL_YELLOW, STAR_BLOCK, WOOL_YELLOW][dx + 1])
	prize_stands += 1
	keep_out.append([Vector2(o), 2.0])


## MAGIC SHOW: a MAGIC HAT (magichat.gd) in the middle of a round felt pad with a purple and black edge.
var hat_spots: Array = []     # Vector3
var magic_boxes := 0
var card_stands := 0
var curtains := 0

func _hat_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in hat_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (AMETHYST_BLOCK if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else FELT)
	hat_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## MAGIC SHOW: a magician's box: 2 striped blocks with a star on top.
func _magic_box(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STRIPES)
	_air_put(o.x, g + 1, o.y, STRIPES)
	_air_put(o.x, g + 2, o.y, STAR_BLOCK)
	magic_boxes += 1
	keep_out.append([Vector2(o), 1.4])


## MAGIC SHOW: a giant playing card standing up: 2 wide and 3 high, white with a red corner.
func _card_stand(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(0, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(0, 2):
		for y in 3:
			_air_put(o.x + dx, g + y, o.y, WOOL_RED if (dx == 0 and y == 2) or (dx == 1 and y == 0) else WOOL_WHITE)
	card_stands += 1
	keep_out.append([Vector2(o), 2.0])


## MAGIC SHOW: a little stage curtain: 3 wide and 3 high of red with a gold top.
func _curtain_wall(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, WOOL_RED)
		_air_put(o.x + dx, g + 1, o.y, WOOL_RED)
		_air_put(o.x + dx, g + 2, o.y, GOLD_BLOCK)
	curtains += 1
	keep_out.append([Vector2(o), 2.0])


## STORYBOOK LIBRARY: a POP-UP BOOK (storybook.gd) in the middle of a round plank pad with a blue and yellow edge.
var book_spots: Array = []     # Vector3
var book_stacks := 0
var book_shelves := 0
var globe_stands := 0

func _book_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in book_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_YELLOW) if d2 > 5 else PLANKS)
	book_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## STORYBOOK LIBRARY: a stack of 3 big books in different colours.
func _book_stack(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	var c := [WOOL_RED, WOOL_BLUE, WOOL_GREEN, WOOL_YELLOW]
	for y in 3:
		_air_put(o.x, g + y, o.y, c[(o.x + o.y + y) % 4])
	book_stacks += 1
	keep_out.append([Vector2(o), 1.4])


## STORYBOOK LIBRARY: a bookshelf: 3 wide and 2 high of planks with coloured books.
func _book_shelf(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, PLANKS)
		_air_put(o.x + dx, g + 1, o.y, [WOOL_RED, WOOL_BLUE, WOOL_GREEN][dx + 1])
	book_shelves += 1
	keep_out.append([Vector2(o), 2.0])


## STORYBOOK LIBRARY: a globe on a stand: a steel post with a blue and green globe.
func _globe_stand(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, WOOL_BLUE)
	_air_put(o.x, g + 2, o.y, WOOL_GREEN)
	globe_stands += 1
	keep_out.append([Vector2(o), 1.4])


## NORTH POLE: a JINGLE BELL (jinglebell.gd) in the middle of a round green pad with a red and white edge.
var bell_spots: Array = []     # Vector3
var gift_boxes := 0
var candy_posts := 0
var xmas_trees := 0

func _bell_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in bell_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_GREEN)
	bell_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## NORTH POLE: a present: a red box with a gold bow on top.
func _present_box(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_RED if o.x % 2 == 0 else WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, GOLD_BLOCK)
	gift_boxes += 1
	keep_out.append([Vector2(o), 1.4])


## NORTH POLE: a candy cane post 3 high.
func _candy_post(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	for y in 3:
		_air_put(o.x, g + y, o.y, CANDY_CANE)
	candy_posts += 1
	keep_out.append([Vector2(o), 1.4])


## NORTH POLE: a little Christmas tree: green 3 high, wide at the bottom, with a gold star on top.
func _xmas_tree(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 5:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	_air_put(o.x, g, o.y, LOG)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_air_put(o.x + d.x, g + 1, o.y + d.y, WOOL_GREEN)
	_air_put(o.x, g + 1, o.y, WOOL_GREEN)
	_air_put(o.x, g + 2, o.y, WOOL_GREEN)
	_air_put(o.x, g + 3, o.y, GOLD_BLOCK)
	xmas_trees += 1
	keep_out.append([Vector2(o), 2.2])


## CAMPSITE: a CAMP LANTERN (camplight.gd) in the middle of a round plank pad with a yellow and log edge.
var camp_spots: Array = []     # Vector3
var camp_tents := 0
var campfires := 0
var log_seats := 0

func _camp_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in camp_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else LOG) if d2 > 5 else PLANKS)
	camp_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## CAMPSITE: a little tent: 3 wide of green, with a green top in the middle and a dark door.
func _camp_tent(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	_air_put(o.x - 1, g, o.y, WOOL_GREEN)
	_air_put(o.x, g, o.y, WOOL_BLACK)
	_air_put(o.x + 1, g, o.y, WOOL_GREEN)
	_air_put(o.x, g + 1, o.y, WOOL_GREEN)
	camp_tents += 1
	keep_out.append([Vector2(o), 2.0])


## CAMPSITE: a campfire: a log with a glowing lantern block on it.
func _campfire(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LANTERN)
	campfires += 1
	keep_out.append([Vector2(o), 1.4])


## CAMPSITE: a log seat: two logs side by side.
func _log_seat(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(0, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 2:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x + 1, g, o.y, LOG)
	log_seats += 1
	keep_out.append([Vector2(o), 1.4])


## GO-KART RACEWAY: a CHECKERED FLAG (raceflag.gd) in the middle of a round road pad with a black and white edge.
var zoom_spots: Array = []     # Vector3
var race_karts := 0
var tyre_walls := 0
var finish_posts := 0

func _zoom_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in zoom_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_WHITE if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else ROAD)
	zoom_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## GO-KART RACEWAY: a parked go-kart: 3 long of red, a black seat in the middle, yellow at the front.
func _race_kart(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	_air_put(o.x - 1, g, o.y, WOOL_RED)
	_air_put(o.x, g, o.y, WOOL_RED)
	_air_put(o.x + 1, g, o.y, WOOL_YELLOW)
	_air_put(o.x, g + 1, o.y, WOOL_BLACK)
	race_karts += 1
	keep_out.append([Vector2(o), 2.0])


## GO-KART RACEWAY: a tyre wall: two black tyres with a white one on top.
func _tyre_wall(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_BLACK)
	_air_put(o.x, g + 1, o.y, WOOL_BLACK)
	_air_put(o.x, g + 2, o.y, WOOL_WHITE)
	tyre_walls += 1
	keep_out.append([Vector2(o), 1.4])


## GO-KART RACEWAY: a finish post: a steel post 3 high with a black and white checked top.
func _finish_post(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 6:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	for y in 3:
		_air_put(o.x, g + y, o.y, STEEL)
	_air_put(o.x, g + 3, o.y, WOOL_WHITE)
	_air_put(o.x, g + 4, o.y, WOOL_BLACK)
	finish_posts += 1
	keep_out.append([Vector2(o), 1.6])


## POLICE STATION: a POLICE SIREN (siren.gd) in the middle of a round stone pad with a blue and black edge.
var cop_spots: Array = []     # Vector3
var police_cars := 0
var traffic_cones := 0
var street_lights := 0

func _cop_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in cop_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else STONE_BRICK)
	cop_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## POLICE STATION: a parked police car: 3 long of blue, a white roof in the middle, a red and a blue light.
func _police_car(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, WOOL_WHITE)
	police_cars += 1
	keep_out.append([Vector2(o), 2.0])


## POLICE STATION: a traffic cone: red with a white stripe on top.
func _traffic_cone(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 2) or _dog_lane(o, 1.5):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WOOL_RED)
	_air_put(o.x, g + 1, o.y, WOOL_WHITE)
	traffic_cones += 1
	keep_out.append([Vector2(o), 1.4])


## POLICE STATION: a street light: a steel post 3 high with a lantern on top.
func _street_light(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	for y in 3:
		_air_put(o.x, g + y, o.y, STEEL)
	_air_put(o.x, g + 3, o.y, LANTERN)
	street_lights += 1
	keep_out.append([Vector2(o), 1.6])


## PUPPY PARK: a SQUEAKY BONE (squeaky.gd) in the middle of a round sandy pad with a blue and white edge.
var pup_spots: Array = []     # Vector3
var kennels := 0
var ball_piles := 0
var bone_posts := 0

func _pup_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in pup_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_BLUE if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else SAND)
	pup_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## PUPPY PARK: a little dog kennel: 3 x 2 of planks with a red roof and a doorway at the front.
func _kennel(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(0, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 4:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for dx in range(-1, 2):
		for dz in range(0, 2):
			if not (dx == 0 and dz == 0):   # (the doorway)
				_air_put(o.x + dx, g, o.y + dz, PLANKS)
			_air_put(o.x + dx, g + 1, o.y + dz, WOOL_RED)
	kennels += 1
	keep_out.append([Vector2(o), 2.4])


## PUPPY PARK: a little pile of tennis balls: a plus shape of yellow with one on top.
func _ball_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c: Vector2i in cells:
		if ground_at(o.x + c.x, o.y + c.y) != g or get_cell(o.x + c.x, g, o.y + c.y) != AIR or get_cell(o.x + c.x, g + 1, o.y + c.y) != AIR:
			return
	for c: Vector2i in cells:
		_air_put(o.x + c.x, g, o.y + c.y, WOOL_YELLOW)
	_air_put(o.x, g + 1, o.y, WOOL_GREEN)
	ball_piles += 1
	keep_out.append([Vector2(o), 2.0])


## PUPPY PARK: a giant bone stuck in the ground, 3 high.
func _bone_post(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	for y in 3:
		_air_put(o.x, g + y, o.y, BONE)
	bone_posts += 1
	keep_out.append([Vector2(o), 1.6])


## UNICORN MEADOW: a MAGIC HORN (magichorn.gd) in the middle of a round cloud pad with a rainbow edge.
var glim_spots: Array = []     # Vector3
var rainbow_arches := 0
var cloud_puffs := 0
var star_posts := 0

func _glim_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in glim_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE][posmod(dx + dz, 4)] if d2 > 5 else CLOUD)
	glim_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## UNICORN MEADOW: a little rainbow arch you can walk under: 5 wide, 4 high, a colour for every column.
func _rainbow_arch(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 5:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	var cols := [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, AMETHYST_BLOCK]
	for dx in range(-2, 3):
		_air_put(o.x + dx, g + 3, o.y, cols[dx + 2])
	for y in 3:
		_air_put(o.x - 2, g + y, o.y, cols[0])
		_air_put(o.x + 2, g + y, o.y, cols[4])
	rainbow_arches += 1
	keep_out.append([Vector2(o), 3.0])


## UNICORN MEADOW: a fluffy cloud sitting on the grass: a plus shape with a lump on top.
func _cloud_puff(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c: Vector2i in cells:
		if ground_at(o.x + c.x, o.y + c.y) != g or get_cell(o.x + c.x, g, o.y + c.y) != AIR or get_cell(o.x + c.x, g + 1, o.y + c.y) != AIR:
			return
	for c: Vector2i in cells:
		_air_put(o.x + c.x, g, o.y + c.y, CLOUD)
	_air_put(o.x, g + 1, o.y, CLOUD)
	cloud_puffs += 1
	keep_out.append([Vector2(o), 2.0])


## UNICORN MEADOW: a gold post with a star on top.
func _star_post(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, GOLD_BLOCK)
	_air_put(o.x, g + 1, o.y, GOLD_BLOCK)
	_air_put(o.x, g + 2, o.y, STAR_BLOCK)
	star_posts += 1
	keep_out.append([Vector2(o), 1.6])


## BAKERY: a FLOUR PUFFER (flourpuff.gd) in the middle of a round frosting pad with a red and white checked edge.
var flour_spots: Array = []     # Vector3
var cake_stacks := 0
var bread_loaves := 0
var cookie_jars := 0

func _flour_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in flour_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else FROSTING)
	flour_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## BAKERY: a big cake: 3 x 3 of cake, 3 x 3 of frosting on top and a candy cane candle in the middle.
func _cake_stack(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 3:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, CAKE)
			_air_put(o.x + dx, g + 1, o.y + dz, FROSTING)
	_air_put(o.x, g + 2, o.y, CANDY_CANE)
	cake_stacks += 1
	keep_out.append([Vector2(o), 2.2])


## BAKERY: a loaf of bread: 3 long on the bottom, 1 on top for the crust.
func _bread_loaf(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dz in range(-1, 2):
		if ground_at(o.x, o.y + dz) != g:
			return
		for y in 3:
			if get_cell(o.x, g + y, o.y + dz) != AIR:
				return
	for dz in range(-1, 2):
		_air_put(o.x, g, o.y + dz, SANDSTONE)
	_air_put(o.x, g + 1, o.y, SANDSTONE)
	bread_loaves += 1
	keep_out.append([Vector2(o), 2.0])


## BAKERY: a cookie jar: a glass jar 2 high with a red lid.
func _cookie_jar(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, WINDOW)
	_air_put(o.x, g + 1, o.y, WINDOW)
	_air_put(o.x, g + 2, o.y, WOOL_RED)
	cookie_jars += 1
	keep_out.append([Vector2(o), 1.6])


## TREEHOUSE FOREST: an ACORN POPPER (acornpop.gd) in the middle of a round plank pad with a green and yellow edge.
var nut_spots: Array = []     # Vector3
var tree_forts := 0
var leaf_piles := 0
var log_piles := 0

func _nut_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in nut_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_GREEN if (dx + dz) % 2 == 0 else WOOL_YELLOW) if d2 > 5 else PLANKS)
	nut_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## TREEHOUSE FOREST: a little tree: a log trunk 3 high with a 3 x 3 roof of leaves.
func _tree_fort(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 5:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for y in 3:
		_air_put(o.x, g + y, o.y, LOG)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 3, o.y + dz, LEAVES)
	_air_put(o.x, g + 4, o.y, LEAVES)
	tree_forts += 1
	keep_out.append([Vector2(o), 2.2])


## TREEHOUSE FOREST: a little pile of leaves: a plus shape with a lump on top.
func _leaf_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c: Vector2i in cells:
		if ground_at(o.x + c.x, o.y + c.y) != g or get_cell(o.x + c.x, g, o.y + c.y) != AIR or get_cell(o.x + c.x, g + 1, o.y + c.y) != AIR:
			return
	for c: Vector2i in cells:
		_air_put(o.x + c.x, g, o.y + c.y, LEAVES)
	_air_put(o.x, g + 1, o.y, LEAVES)
	leaf_piles += 1
	keep_out.append([Vector2(o), 2.0])


## TREEHOUSE FOREST: a pile of logs: 3 long on the bottom, 1 on top.
func _log_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LOG)
	log_piles += 1
	keep_out.append([Vector2(o), 2.0])


## CONSTRUCTION SITE: a JACKHAMMER (jackhammer.gd) in the middle of a round stone pad with a yellow and black edge.
var jack_spots: Array = []     # Vector3
var girder_stacks := 0
var dirt_piles := 0
var cement_mixers := 0

func _jack_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in jack_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else STONE)
	jack_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## CONSTRUCTION SITE: a stack of steel girders: 3 long and 2 high, red on the bottom.
func _girder_stack(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 3:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		_air_put(o.x + dx, g, o.y, WOOL_RED)
		_air_put(o.x + dx, g + 1, o.y, STEEL)
	girder_stacks += 1
	keep_out.append([Vector2(o), 2.0])


## CONSTRUCTION SITE: a little pile of dirt: a plus shape with a lump on top.
func _dirt_pile(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var cells := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for c: Vector2i in cells:
		if ground_at(o.x + c.x, o.y + c.y) != g or get_cell(o.x + c.x, g, o.y + c.y) != AIR or get_cell(o.x + c.x, g + 1, o.y + c.y) != AIR:
			return
	for c: Vector2i in cells:
		_air_put(o.x + c.x, g, o.y + c.y, DIRT)
	_air_put(o.x, g + 1, o.y, DIRT)
	dirt_piles += 1
	keep_out.append([Vector2(o), 2.0])


## CONSTRUCTION SITE: a cement mixer: an orange drum on a grey base.
func _cement_mixer(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if ground_at(o.x + 1, o.y) != g:
		return
	for c: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)]:
		if get_cell(o.x + c.x, g + c.y, o.y) != AIR:
			return
	_air_put(o.x, g, o.y, STONE)
	_air_put(o.x + 1, g, o.y, STONE)
	_air_put(o.x, g + 1, o.y, WOOL_YELLOW)
	_air_put(o.x + 1, g + 1, o.y, WOOL_RED)
	cement_mixers += 1
	keep_out.append([Vector2(o), 1.8])


## FIRE STATION: a FIRE HOSE (firehose.gd) in the middle of a round white pad with a red and yellow edge.
var hose_spots: Array = []     # Vector3
var hydrant_posts := 0
var fire_poles := 0
var training_towers := 0

func _hose_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in hose_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_RED if (dx + dz) % 2 == 0 else WOOL_YELLOW) if d2 > 5 else WOOL_WHITE)
	hose_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## FIRE STATION: a fire hydrant: a red block with a shiny iron cap.
func _hydrant_post(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x, g + 1, o.y) != AIR or get_cell(o.x, g + 2, o.y) != AIR:
		return
	_air_put(o.x, g, o.y, WOOL_RED)
	_air_put(o.x, g + 1, o.y, IRON_BLOCK)
	hydrant_posts += 1
	keep_out.append([Vector2(o), 1.2])


## FIRE STATION: a shiny gold fire pole, 4 blocks tall.
func _fire_pole(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 5:
		if get_cell(o.x, g + y, o.y) != AIR:
			return
	for y in 4:
		_air_put(o.x, g + y, o.y, GOLD_BLOCK)
	fire_poles += 1
	keep_out.append([Vector2(o), 1.2])


## FIRE STATION: a brick training tower, 2 x 2 and 4 tall, with a window near the top.
func _training_tower(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 2:
		for dz in 2:
			if ground_at(o.x + dx, o.y + dz) != g:
				return
			for y in 5:
				if get_cell(o.x + dx, g + y, o.y + dz) != AIR:
					return
	for dx in 2:
		for dz in 2:
			for y in 4:
				_air_put(o.x + dx, g + y, o.y + dz, WINDOW if y == 2 and dz == 1 else BRICK)
	training_towers += 1
	keep_out.append([Vector2(o) + Vector2(0.5, 0.5), 2.5])


## MOVIE STUDIO: a FLASH CAMERA (flashcam.gd) in the middle of a round red pad with an edge of yellow and white lights.
var flash_spots: Array = []     # Vector3
var film_reels := 0
var director_chairs := 0
var red_carpets := 0

func _flash_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in flash_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_RED)
	flash_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## MOVIE STUDIO: a giant film reel standing on its edge: a black 3 x 3 wheel with a white middle.
func _film_reel(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		if ground_at(o.x + dx, o.y) != g:
			return
		for y in 4:
			if get_cell(o.x + dx, g + y, o.y) != AIR:
				return
	for dx in range(-1, 2):
		for y in 3:
			_air_put(o.x + dx, g + y, o.y, WOOL_WHITE if dx == 0 and y == 1 else WOOL_BLACK)
	film_reels += 1
	keep_out.append([Vector2(o), 2.0])


## MOVIE STUDIO: a director's chair: a wooden seat with a red back.
func _director_chair(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if ground_at(o.x, o.y + 1) != g:
		return
	for c: Vector3i in [Vector3i(0, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1), Vector3i(0, 1, 1), Vector3i(0, 2, 1)]:
		if get_cell(o.x + c.x, g + c.y, o.y + c.z) != AIR:
			return
	_air_put(o.x, g, o.y, PLANKS)
	_air_put(o.x, g, o.y + 1, PLANKS)
	_air_put(o.x, g + 1, o.y + 1, WOOL_RED)
	director_chairs += 1
	keep_out.append([Vector2(o), 1.5])


## MOVIE STUDIO: a red carpet 7 long on the ground with a gold post at each end.
func _red_carpet(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-4, 5):
		if ground_at(o.x + dx, o.y) != g or get_cell(o.x + dx, g, o.y) != AIR or get_cell(o.x + dx, g + 1, o.y) != AIR or locked.has(Vector3i(o.x + dx, g - 1, o.y)):
			return
	for dx in range(-3, 4):
		set_cell(o.x + dx, g - 1, o.y, WOOL_RED)
	_air_put(o.x - 4, g, o.y, GOLD_BLOCK)
	_air_put(o.x + 4, g, o.y, GOLD_BLOCK)
	red_carpets += 1
	keep_out.append([Vector2(o), 4.0])


## GOOEY GULCH: a GOO CANNON (goocannon.gd) in the middle of a round green pad with a yellow and black edge.
var goo_spots: Array = []     # Vector3
var slime_barrels := 0
var warning_signs := 0
var goo_puddles := 0

func _goo_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in goo_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_YELLOW if (dx + dz) % 2 == 0 else WOOL_BLACK) if d2 > 5 else WOOL_GREEN)
	goo_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## GOOEY GULCH: a green slime barrel (2 high) with a black lid, sometimes knocked over on its side.
func _slime_barrel(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x, g + 2, o.y) != AIR or get_cell(o.x + 1, g, o.y) != AIR:
		return
	if i % 4 == 0:   # tipped over
		_air_put(o.x, g, o.y, WOOL_GREEN)
		_air_put(o.x + 1, g, o.y, WOOL_BLACK)
	else:
		_air_put(o.x, g, o.y, WOOL_GREEN)
		_air_put(o.x, g + 1, o.y, WOOL_BLACK)
	slime_barrels += 1
	keep_out.append([Vector2(o), 1.5])


## GOOEY GULCH: a warning sign: a black post with a yellow sign at the top.
func _warning_sign(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x, g + 3, o.y) != AIR or get_cell(o.x + 1, g + 2, o.y) != AIR:
		return
	for y in 2:
		_air_put(o.x, g + y, o.y, WOOL_BLACK)
	_air_put(o.x, g + 2, o.y, WOOL_YELLOW)
	_air_put(o.x + (1 if i % 2 == 0 else 0), g + 2, o.y + (0 if i % 2 == 0 else 1), WOOL_YELLOW)
	warning_signs += 1
	keep_out.append([Vector2(o), 1.5])


## GOOEY GULCH: a goo puddle: the ground turns to bright green slime in a little blob.
func _goo_puddle(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR or locked.has(Vector3i(o.x + dx, g - 1, o.y + dz)):
				return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_GREEN)
	goo_puddles += 1
	keep_out.append([Vector2(o), 2.5])


## MONSTER TRUCK RALLY: an AIR HORN (airhorn.gd) in the middle of a round red pad with a checkered edge.
var horn_spots: Array = []     # Vector3
var tire_stacks := 0
var finish_flags := 0
var mud_pits := 0

func _horn_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in horn_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, (WOOL_BLACK if (dx + dz) % 2 == 0 else WOOL_WHITE) if d2 > 5 else WOOL_RED)
	horn_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## MONSTER TRUCK RALLY: a stack of big black tyres (2 high), sometimes with a yellow one on top.
func _tire_stack(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x, g + 2, o.y) != AIR:
		return
	_air_put(o.x, g, o.y, WOOL_BLACK)
	_air_put(o.x, g + 1, o.y, WOOL_YELLOW if i % 3 == 0 else WOOL_BLACK)
	tire_stacks += 1
	keep_out.append([Vector2(o), 1.2])


## MONSTER TRUCK RALLY: a finish flag: a white pole with a black and white flag at the top.
func _finish_flag(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x + 1, g + 3, o.y) != AIR or get_cell(o.x, g + 4, o.y) != AIR:
		return
	for y in 4:
		_air_put(o.x, g + y, o.y, WOOL_WHITE)
	_air_put(o.x + 1, g + 3, o.y, WOOL_BLACK)
	_air_put(o.x + 1, g + 2, o.y, WOOL_WHITE)
	finish_flags += 1
	keep_out.append([Vector2(o), 1.5])


## MONSTER TRUCK RALLY: a mud pit: the ground turns to squishy mud in a little blob.
func _mud_pit(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR or locked.has(Vector3i(o.x + dx, g - 1, o.y + dz)):
				return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if dx * dx + dz * dz <= 5:
				set_cell(o.x + dx, g - 1, o.y + dz, MUD)
	mud_pits += 1
	keep_out.append([Vector2(o), 2.5])


## SKATE PARK: a BOOMBOX (boombox.gd) in the middle of a round green and yellow pad.
var boombox_spots: Array = []     # Vector3
var half_pipes := 0
var grind_rails := 0
var graffiti_walls := 0

func _boombox_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in boombox_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_GREEN if d2 > 5 else WOOL_YELLOW)
	boombox_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SKATE PARK: a little half pipe: a road floor with a step up and a wall at each end.
func _half_pipe(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR or get_cell(o.x + dx, g + 1, o.y + dz) != AIR:
				return
	for dz in range(-1, 2):
		for sx in [-1, 1]:
			_air_put(o.x + sx * 2, g, o.y + dz, WOOL_BLUE)
			_air_put(o.x + sx * 3, g, o.y + dz, WOOL_BLUE)
			_air_put(o.x + sx * 3, g + 1, o.y + dz, WOOL_WHITE)
	half_pipes += 1
	keep_out.append([Vector2(o), 3.5])


## SKATE PARK: a grind rail: three iron blocks in a row, one block high.
func _grind_rail(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	for k in range(-1, 2):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
			return
	for k in range(-1, 2):
		_air_put(o.x + (k if along_x else 0), g, o.y + (0 if along_x else k), IRON_BLOCK)
	grind_rails += 1
	keep_out.append([Vector2(o), 2.0])


## SKATE PARK: a graffiti wall: a short wall painted in bright stripes.
func _graffiti_wall(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for k in range(-1, 2):
		if ground_at(o.x + k, o.y) != g or get_cell(o.x + k, g, o.y) != AIR or get_cell(o.x + k, g + 1, o.y) != AIR:
			return
	var cols := [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE]
	for k in range(-1, 2):
		_air_put(o.x + k, g, o.y, cols[(k + 1 + i) % 4])
		_air_put(o.x + k, g + 1, o.y, cols[(k + 2 + i) % 4])
	graffiti_walls += 1
	keep_out.append([Vector2(o), 2.0])


## ROBOT LAB: a ZAP COIL (zapcoil.gd) in the middle of a round steel and copper pad.
var coil_spots: Array = []     # Vector3
var lab_robots := 0
var copper_pipes := 0
var computers := 0

func _coil_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in coil_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, STEEL if d2 > 5 else COPPER)
	coil_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## ROBOT LAB: a big blocky robot: steel legs, an iron body and a glowing lantern head.
func _lab_robot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x, g + 3, o.y) != AIR:
		return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, IRON_BLOCK)
	_air_put(o.x, g + 2, o.y, LANTERN)
	lab_robots += 1
	keep_out.append([Vector2(o), 1.2])


## ROBOT LAB: a copper pipe coming up out of the ground and bending over.
func _copper_pipe(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var dx := 1 if i % 2 == 0 else -1
	if get_cell(o.x, g, o.y) != AIR or ground_at(o.x + dx, o.y) != g or get_cell(o.x + dx, g + 2, o.y) != AIR:
		return
	for y in 3:
		_air_put(o.x, g + y, o.y, COPPER)
	_air_put(o.x + dx, g + 2, o.y, COPPER)
	copper_pipes += 1
	keep_out.append([Vector2(o), 1.5])


## ROBOT LAB: a computer: a steel desk with a glowing neon screen on top.
func _computer(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or ground_at(o.x + 1, o.y) != g or get_cell(o.x + 1, g, o.y) != AIR:
		return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x + 1, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, NEON)
	computers += 1
	keep_out.append([Vector2(o), 1.5])


## HERO CITY: a HERO BEACON (herobeacon.gd) in the middle of a round blue and yellow pad.
var beacon_spots: Array = []     # Vector3
var phone_booths := 0
var lamp_posts := 0
var planters := 0

func _beacon_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in beacon_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW if d2 > 5 else WOOL_BLUE)
	beacon_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## HERO CITY: a blue phone booth (where heroes change into their capes), with a red roof.
func _phone_booth(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	_air_put(o.x, g, o.y, WOOL_BLUE)
	_air_put(o.x, g + 1, o.y, WINDOW)
	_air_put(o.x, g + 2, o.y, WOOL_RED)
	phone_booths += 1
	keep_out.append([Vector2(o), 1.2])


## HERO CITY: a lamp post: an iron pole with a lantern on top.
func _lamp_post(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	for y in 3:
		_air_put(o.x, g + y, o.y, IRON_BLOCK)
	_air_put(o.x, g + 3, o.y, LANTERN)
	lamp_posts += 1
	keep_out.append([Vector2(o), 1.0])


## HERO CITY: a brick flower planter (1 block high) with a little bush in the middle.
func _planter(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, BRICK if (dx != 0 or dz != 0) else LEAVES)
	_air_put(o.x, g + 1, o.y, LEAVES)
	planters += 1
	keep_out.append([Vector2(o), 1.8])


## DRAGON PEAKS: a DRAGON EGG (dragonegg.gd) in the middle of a round stone pad.
var egg_spots: Array = []     # Vector3
var bone_arches := 0
var twig_nests := 0
var rock_spires := 0

func _egg_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in egg_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, STONE_BRICK if d2 > 5 else STONE)
	egg_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## DRAGON PEAKS: a giant bone arch: two bone legs and a bone across the top. You can walk under it.
func _bone_arch(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	for k in range(-2, 3):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
			return
	for k: int in [-2, 2]:
		var x: int = o.x + (k if along_x else 0)
		var z: int = o.y + (0 if along_x else k)
		for y in 3:
			_air_put(x, g + y, z, BONE)
	for k in range(-2, 3):
		_air_put(o.x + (k if along_x else 0), g + 3, o.y + (0 if along_x else k), BONE)
	bone_arches += 1
	keep_out.append([Vector2(o), 3.0])


## DRAGON PEAKS: a twig nest (logs, 1 block high) with three coloured eggs in the middle.
func _twig_nest(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if dx != 0 or dz != 0:
				_air_put(o.x + dx, g, o.y + dz, LOG)
	_air_put(o.x, g, o.y, [WOOL_GREEN, WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 4])
	twig_nests += 1
	keep_out.append([Vector2(o), 1.8])


## DRAGON PEAKS: a tall stone spire with a dark tip.
func _rock_spire(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var hgt := 3 + i % 3
	for y in hgt:
		_air_put(o.x, g + y, o.y, STONE)
	_air_put(o.x, g + hgt, o.y, BASALT)
	rock_spires += 1
	keep_out.append([Vector2(o), 1.2])


## PYRAMID SANDS: a MUMMY JAR (mummyjar.gd) in the middle of a round gold and sandstone pad.
var jar_spots: Array = []     # Vector3
var pyramids := 0
var obelisks := 0
var glyph_walls := 0

func _jar_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in jar_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, GOLD_BLOCK if d2 > 5 else SANDSTONE)
	jar_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## PYRAMID SANDS: a little stepped pyramid with a gold tip. Steps 1 block high, so you can climb it.
func _pyramid(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for y in 3:
		var r := 2 - y
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				_air_put(o.x + dx, g + y, o.y + dz, SANDSTONE)
	_air_put(o.x, g + 3, o.y, GOLD_BLOCK)
	pyramids += 1
	keep_out.append([Vector2(o), 3.0])


## PYRAMID SANDS: a tall thin obelisk with a gold tip.
func _obelisk(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var hgt := 3 + i % 2
	for y in hgt:
		_air_put(o.x, g + y, o.y, SANDSTONE)
	_air_put(o.x, g + hgt, o.y, GOLD_BLOCK)
	obelisks += 1
	keep_out.append([Vector2(o), 1.2])


## PYRAMID SANDS: a low wall with picture writing (blue and gold blocks), 2 blocks high.
func _glyph_wall(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	for k in range(-2, 3):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
			return
	for k in range(-2, 3):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		_air_put(x, g, z, SANDSTONE)
		_air_put(x, g + 1, z, [WOOL_BLUE, SANDSTONE, GOLD_BLOCK, SANDSTONE, WOOL_BLUE][k + 2])
	glyph_walls += 1
	keep_out.append([Vector2(o), 3.0])


## PIZZA PLAZA: a PIZZA OVEN (pizzaoven.gd) in the middle of a round red and white tiled pad.
var oven_spots: Array = []     # Vector3
var skyscrapers := 0
var pizza_slices := 0
var cheese_blocks := 0
var tomatoes := 0

func _oven_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in oven_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else WOOL_WHITE)
	oven_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## PIZZA PLAZA: a giant slice of pizza lying on the grass: a crust along the back, cheese, pepperoni.
## Only 1 block high, so you can hop on and run across it.
func _pizza_slice(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(0, 5):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dz in range(0, 5):   # a triangle: wide at the crust, a point at the tip
		var half := 2 - dz / 2
		for dx in range(-half, half + 1):
			var b := WOOL_YELLOW
			if dz == 0:
				b = SANDSTONE
			elif (dx + dz + i) % 3 == 0 and dz < 4:
				b = WOOL_RED
			_air_put(o.x + dx, g, o.y + dz, b)
	pizza_slices += 1
	keep_out.append([Vector2(o.x, o.y + 2), 2.5])


## PIZZA PLAZA: a big block of cheese (yellow, with a hole or two in it).
func _cheese_block(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(0, 2):
		for dz in range(0, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in range(0, 2):
		for dz in range(0, 2):
			for y in 2:
				if (dx + dz + y + i) % 4 != 0 or y == 0:
					_air_put(o.x + dx, g + y, o.y + dz, WOOL_YELLOW)
	cheese_blocks += 1
	keep_out.append([Vector2(o), 1.5])


## PIZZA PLAZA: a big red tomato with a green top.
func _tomato(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	_air_put(o.x, g, o.y, WOOL_RED)
	if i % 2 == 0:
		_air_put(o.x, g + 1, o.y, WOOL_RED)
		_air_put(o.x, g + 2, o.y, LEAVES)
	else:
		_air_put(o.x, g + 1, o.y, LEAVES)
	tomatoes += 1
	keep_out.append([Vector2(o), 1.2])


## ALIEN PLANET: a UFO BEAM (ufopad.gd) in the middle of a round landing pad.
var ufo_spots: Array = []     # Vector3
var alien_spires := 0
var alien_plants := 0
var crater_rings := 0

func _ufo_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in ufo_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_GREEN if d2 > 5 else IRON_BLOCK)
	ufo_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## ALIEN PLANET: a glowing crystal spire: a purple column getting thinner, with a glowing tip.
func _alien_spire(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var hgt := 4 + i % 3
	for y in hgt:
		_air_put(o.x, g + y, o.y, AMETHYST_BLOCK)
	_air_put(o.x + 1, g, o.y, AMETHYST_BLOCK)
	_air_put(o.x, g, o.y + 1, AMETHYST_BLOCK)
	_air_put(o.x, g + hgt, o.y, LANTERN)
	alien_spires += 1
	keep_out.append([Vector2(o), 1.5])


## ALIEN PLANET: a funny alien plant: a curly green stalk with a big glowing bulb.
func _alien_plant(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var hgt := 2 + i % 2
	for y in hgt:
		_air_put(o.x, g + y, o.y, WOOL_GREEN)
	_air_put(o.x, g + hgt, o.y, [NEON, LANTERN, WOOL_BLUE][i % 3])
	alien_plants += 1
	keep_out.append([Vector2(o), 1.2])


## ALIEN PLANET: a crater rim: a low ring of moon rock you can hop over.
func _crater_ring(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var d := absi(dx) + absi(dz)
			if d >= 3 or (absi(dx) == 2 and dz == 0) or (absi(dz) == 2 and dx == 0):
				if not (absi(dx) == 2 and absi(dz) == 2) and (dx + dz + i) % 3 != 0:
					_air_put(o.x + dx, g, o.y + dz, MOON_ROCK)
	crater_rings += 1
	keep_out.append([Vector2(o), 2.5])


## ART PARK: a PAINT BUCKET (paintbucket.gd) in the middle of a round painted pad.
var bucket_spots: Array = []     # Vector3
var crayons := 0
var paint_splats := 0
var paint_pots := 0

func _bucket_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in bucket_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else WOOL_WHITE)
	bucket_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## ART PARK: a giant crayon standing up: a tall coloured column with a pointy tip and a white wrapper band.
func _crayon(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var c: int = [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN][i % 4]
	var hgt := 4 + i % 2
	for y in hgt:
		_air_put(o.x, g + y, o.y, WOOL_WHITE if y == 1 else c)
	_air_put(o.x, g + hgt, o.y, WOOL_BLACK if i % 3 == 0 else c)
	crayons += 1
	keep_out.append([Vector2(o), 1.5])


## ART PARK: a big flat splat of paint on the grass (you can walk right over it).
func _paint_splat(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var c: int = [WOOL_BLUE, WOOL_RED, WOOL_YELLOW, WOOL_GREEN][i % 4]
	var n := 0
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(dx) + absi(dz) > 3 or (absi(dx) + absi(dz) == 3 and (dx + dz + i) % 2 == 0):
				continue
			if ground_at(o.x + dx, o.y + dz) == g and get_cell(o.x + dx, g - 1, o.y + dz) != AIR and get_cell(o.x + dx, g, o.y + dz) == AIR:
				set_cell(o.x + dx, g - 1, o.y + dz, c)
				n += 1
	if n > 0:
		paint_splats += 1


## ART PARK: a giant paint pot: a 2 x 2 white tin full of bright paint, with a brush sticking out.
func _paint_pot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN, WOOL_YELLOW][i % 4]
	for dx in 2:
		for dz in 2:
			_air_put(o.x + dx, g, o.y + dz, IRON_BLOCK)
			_air_put(o.x + dx, g + 1, o.y + dz, c)
	_air_put(o.x + 1, g + 2, o.y + 1, PLANKS)
	_air_put(o.x + 1, g + 3, o.y + 1, PLANKS)
	paint_pots += 1
	keep_out.append([Vector2(o) + Vector2(0.5, 0.5), 2.0])


## ICE CREAM ISLAND: a FROST CONE (frostcone.gd) in the middle of a round icy pad.
var cone_spots: Array = []     # Vector3
var cone_towers := 0
var popsicles := 0
var sundaes := 0

func _cone_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in cone_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE if d2 > 5 else WOOL_WHITE)
	cone_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## ICE CREAM ISLAND: a giant ice cream cone standing on its tip: a waffle cone with two big scoops.
func _cone_tower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	_air_put(o.x, g, o.y, CAKE)
	_air_put(o.x, g + 1, o.y, CAKE)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 2, o.y + dz, CAKE)
	var scoops: Array = [[WOOL_WHITE, FROSTING], [FROSTING, WOOL_YELLOW], [WOOL_GREEN, WOOL_WHITE], [WOOL_BLUE, FROSTING]][i % 4]
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 3, o.y + dz, scoops[0])
			if absi(dx) + absi(dz) < 2:
				_air_put(o.x + dx, g + 4, o.y + dz, scoops[1])
	_air_put(o.x, g + 5, o.y, WOOL_RED)   # the cherry on top
	cone_towers += 1
	keep_out.append([Vector2(o), 2.0])


## ICE CREAM ISLAND: a giant popsicle stuck in the sand: a wooden stick and a tall coloured ice.
func _popsicle(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR or get_cell(o.x + 1, g, o.y) != AIR or ground_at(o.x + 1, o.y) != g:
		return
	_air_put(o.x, g, o.y, PLANKS)
	var c: int = [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_GREEN][i % 4]
	for y in range(1, 4):
		_air_put(o.x, g + y, o.y, c)
		_air_put(o.x + 1, g + y, o.y, c)
	popsicles += 1
	keep_out.append([Vector2(o) + Vector2(0.5, 0), 1.5])


## ICE CREAM ISLAND: a big sundae cup: a glass bowl of scoops with whipped cream and a cherry.
func _sundae(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o + Vector2i(1, 1), 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 4):
		for dz in range(-1, 4):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	_air_put(o.x + 1, g, o.y + 1, WINDOW)
	for dx in 3:
		for dz in 3:
			_air_put(o.x + dx, g + 1, o.y + dz, WINDOW)
			_air_put(o.x + dx, g + 2, o.y + dz, [FROSTING, WOOL_WHITE, CAKE][(dx + dz + i) % 3])
	_air_put(o.x + 1, g + 3, o.y + 1, WOOL_WHITE)
	_air_put(o.x + 1, g + 4, o.y + 1, WOOL_RED)
	sundaes += 1
	keep_out.append([Vector2(o) + Vector2(1, 1), 2.5])


## MUSHROOM FOREST: a SHRINK SHROOM (shroom.gd) in the middle of a round mossy pad.
var shroom_spots: Array = []     # Vector3
var fallen_logs := 0
var toadstool_rings := 0

func _shroom_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in shroom_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_GREEN if d2 > 5 else WOOL_WHITE)
	shroom_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## MUSHROOM FOREST: a mossy fallen log lying on the ground.
func _fallen_log(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	for k in range(-1, 5):
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
			return
	for k in 4:
		var x := o.x + (k if along_x else 0)
		var z := o.y + (0 if along_x else k)
		_air_put(x, g, z, LOG if k % 2 == 0 else LEAVES)   # one block high: you can always hop over it
	fallen_logs += 1
	keep_out.append([Vector2(o) + (Vector2(1.5, 0) if along_x else Vector2(0, 1.5)), 2.5])


## MUSHROOM FOREST: a fairy ring: little red and white toadstools in a circle on the grass.
func _toadstool_ring(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var ring := [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1)]
	for k in ring.size():
		var d: Vector2i = ring[k]
		_air_put(o.x + d.x, g, o.y + d.y, WOOL_RED if (k + i) % 3 != 0 else WOOL_WHITE)
	toadstool_rings += 1
	keep_out.append([Vector2(o), 2.5])


## PARTY TOWN: a PARTY POPPER (popper.gd) in the middle of a round yellow pad.
var popper_spots: Array = []     # Vector3
var presents := 0
var balloon_posts := 0
var party_cakes := 0

func _popper_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in popper_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW if d2 > 5 else WOOL_WHITE)
	popper_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## PARTY TOWN: a big wrapped present: a 2 x 2 box with a ribbon across the top.
func _present(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var box: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN][i % 3]
	var ribbon: int = [WOOL_YELLOW, WOOL_WHITE][i % 2]
	for dx in 2:
		for dz in 2:
			_air_put(o.x + dx, g, o.y + dz, box)
			_air_put(o.x + dx, g + 1, o.y + dz, ribbon if (dx + dz) % 2 == 0 else box)
	_air_put(o.x, g + 2, o.y, ribbon)
	presents += 1
	keep_out.append([Vector2(o) + Vector2(0.5, 0.5), 2.0])


## PARTY TOWN: a tall post with a bunch of colourful balloons on top.
func _balloon_post(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var hgt := 3 + i % 2
	for y in hgt:
		_air_put(o.x, g + y, o.y, WOOL_WHITE)
	var cs := [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_GREEN]
	_air_put(o.x, g + hgt, o.y, cs[i % 4])
	_air_put(o.x + 1, g + hgt + 1, o.y, cs[(i + 1) % 4])
	_air_put(o.x - 1, g + hgt + 1, o.y, cs[(i + 2) % 4])
	_air_put(o.x, g + hgt + 2, o.y, cs[(i + 3) % 4])
	balloon_posts += 1
	keep_out.append([Vector2(o), 1.5])


## PARTY TOWN: a big party cake: two layers of cake and frosting with a lit candle on top.
func _party_cake(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o + Vector2i(1, 1), 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 4):
		for dz in range(-1, 4):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in 3:
		for dz in 3:
			_air_put(o.x + dx, g, o.y + dz, CAKE)
			_air_put(o.x + dx, g + 1, o.y + dz, FROSTING)
	_air_put(o.x + 1, g + 2, o.y + 1, CAKE)
	_air_put(o.x + 1, g + 3, o.y + 1, LANTERN)
	party_cakes += 1
	keep_out.append([Vector2(o) + Vector2(1, 1), 2.5])


## DREAMLAND: a MUSIC BOX (musicbox.gd) in the middle of a round starry pad.
var lull_spots: Array = []     # Vector3
var pillow_piles := 0
var night_lamps := 0
var toy_stacks := 0

func _lull_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in lull_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, STAR_BLOCK if d2 > 5 else WOOL_WHITE)
	lull_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## DREAMLAND: a soft pile of big white and blue pillows.
func _pillow_pile(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var a: int = [WOOL_WHITE, WOOL_BLUE][i % 2]
	var b: int = [WOOL_BLUE, WOOL_WHITE][i % 2]
	for dx in 2:
		_air_put(o.x + dx, g, o.y, a)
	_air_put(o.x, g + 1, o.y, b)
	_air_put(o.x + 1, g, o.y + (1 if i % 3 == 0 else -1), b)
	pillow_piles += 1
	keep_out.append([Vector2(o), 2.0])


## DREAMLAND: a tall night lamp: a post with a glowing lantern on top.
func _night_lamp(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var hgt := 3 + i % 2
	for y in hgt:
		_air_put(o.x, g + y, o.y, LOG)
	_air_put(o.x, g + hgt, o.y, LANTERN)
	night_lamps += 1
	keep_out.append([Vector2(o), 1.5])


## DREAMLAND: a wobbly stack of big toy blocks in bright colours.
func _toy_stack(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(0, 2):
		if ground_at(o.x + dx, o.y) != g or get_cell(o.x + dx, g, o.y) != AIR:
			return
	var cs := [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_GREEN]
	for y in 2 + i % 2:
		_air_put(o.x + (y % 2) * (i % 2), g + y, o.y, cs[(y + i) % 4])
	_air_put(o.x + 1, g, o.y, cs[(i + 2) % 4])
	toy_stacks += 1
	keep_out.append([Vector2(o), 1.5])


## CORAL REEF: a GIANT CLAM (giantclam.gd) in the middle of a round blue pad.
var clam_spots: Array = []     # Vector3
var corals := 0
var kelps := 0
var reef_rocks := 0

func _clam_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in clam_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, SAPPHIRE_BLOCK if d2 > 5 else SANDSTONE)
	clam_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## CORAL REEF: a bright lump of coral: a short trunk with knobbly branches.
func _coral(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c: int = [WOOL_RED, WOOL_YELLOW, AMETHYST_BLOCK, SAPPHIRE_BLOCK][i % 4]
	_air_put(o.x, g, o.y, c)
	_air_put(o.x, g + 1, o.y, c)
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if (d.x + d.y + i) % 2 == 0:
			_air_put(o.x + d.x, g + 1, o.y + d.y, c)
			_air_put(o.x + d.x, g + 2, o.y + d.y, c)
	_air_put(o.x, g + 2 + i % 2, o.y, c)
	corals += 1
	keep_out.append([Vector2(o), 2.0])


## CORAL REEF: a tall wavy strand of seaweed.
func _kelp(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	if get_cell(o.x, g, o.y) != AIR:
		return
	var hgt := 3 + i % 3
	for y in hgt:
		var sx := 1 if (y % 4 == 2) else 0
		_air_put(o.x + sx, g + y, o.y, WOOL_GREEN)
	kelps += 1
	keep_out.append([Vector2(o), 1.5])


## CORAL REEF: a big smooth rock with shells stuck on it.
func _reef_rock(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(1, 1), 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 5):
		for dz in range(-1, 5):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in 4:
		for dz in 4:
			var cx := dx - 1.5
			var cz := dz - 1.5
			if cx * cx + cz * cz <= 4.6:
				_air_put(o.x + dx, g, o.y + dz, STONE)
				if cx * cx + cz * cz <= 1.2 + (i % 2):
					_air_put(o.x + dx, g + 1, o.y + dz, SAPPHIRE_BLOCK if (dx + dz) % 3 == 0 else STONE)
	reef_rocks += 1
	keep_out.append([Vector2(o) + Vector2(1.5, 1.5), 3.0])


## SAFARI SAVANNA: a JUNGLE DRUM (jungledrum.gd) in the middle of a round sandstone pad.
var drum_spots: Array = []     # Vector3
var acacias := 0
var termite_mounds := 0
var safari_rocks := 0

func _drum_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in drum_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if d2 > 5 else SANDSTONE)
	drum_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SAFARI SAVANNA: an acacia tree: a tall thin trunk with a wide flat top of leaves.
func _acacia(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var hgt := 4 + i % 2
	for y in hgt:
		_air_put(o.x, g + y, o.y, LOG)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			if absi(dx) + absi(dz) <= 4:
				_air_put(o.x + dx, g + hgt, o.y + dz, LEAVES)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + hgt + 1, o.y + dz, LEAVES)
	acacias += 1
	keep_out.append([Vector2(o), 2.0])


## SAFARI SAVANNA: a tall lumpy termite mound.
func _termite_mound(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in 2:
		for dz in 2:
			_air_put(o.x + dx, g, o.y + dz, SANDSTONE)
	for y in range(1, 3 + i % 2):
		_air_put(o.x, g + y, o.y, SANDSTONE if y % 2 == 0 else DIRT)
	_air_put(o.x + 1, g + 1, o.y, DIRT)
	termite_mounds += 1
	keep_out.append([Vector2(o), 2.5])


## SAFARI SAVANNA: a pile of big round rocks to climb on.
func _safari_rock(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(1, 1), 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 5):
		for dz in range(-1, 5):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in 4:
		for dz in 4:
			var cx := dx - 1.5
			var cz := dz - 1.5
			if cx * cx + cz * cz <= 4.6:
				_air_put(o.x + dx, g, o.y + dz, STONE)
				if cx * cx + cz * cz <= 1.2 + (i % 2):
					_air_put(o.x + dx, g + 1, o.y + dz, STONE)
	safari_rocks += 1
	keep_out.append([Vector2(o) + Vector2(1.5, 1.5), 3.0])


## WIZARD WOODS: a MAGIC ORB (magicorb.gd) in the middle of a round purple pad.
var orb_spots: Array = []      # Vector3
var wiz_towers := 0
var cauldrons := 0
var crystals := 0

func _orb_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in orb_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, AMETHYST_BLOCK if d2 > 5 else STONE_BRICK)
	orb_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## WIZARD WOODS: a round stone tower with a window and a tall pointy purple roof.
func _wiz_tower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var hgt := 6 + i % 3
	for y in hgt:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if dx * dx + dz * dz <= 5:
					_air_put(o.x + dx, g + y, o.y + dz, WINDOW if y == hgt - 2 and dx == 0 and absi(dz) == 2 else STONE_BRICK)
	for y in 4:   # the pointy roof
		var rr := 2 - y / 2
		for dx in range(-rr, rr + 1):
			for dz in range(-rr, rr + 1):
				if dx * dx + dz * dz <= rr * rr + 1:
					_air_put(o.x + dx, g + hgt + y, o.y + dz, AMETHYST_BLOCK)
	_air_put(o.x, g + hgt + 4, o.y, LANTERN)
	wiz_towers += 1
	keep_out.append([Vector2(o), 4.0])


## WIZARD WOODS: a big black cauldron full of bubbling green potion.
func _cauldron(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, WOOL_BLACK)
			_air_put(o.x + dx, g + 1, o.y + dz, WOOL_GREEN if dx == 0 and dz == 0 else WOOL_BLACK)
	if i % 2 == 0:
		_air_put(o.x, g + 2, o.y, WOOL_GREEN)   # a big bubble
	cauldrons += 1
	keep_out.append([Vector2(o), 2.5])


## WIZARD WOODS: a cluster of shiny purple crystals.
func _crystal_cluster(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for y in 2 + i % 2:
		_air_put(o.x, g + y, o.y, AMETHYST_BLOCK)
	_air_put(o.x + 1, g, o.y, AMETHYST_BLOCK if i % 3 != 0 else SAPPHIRE_BLOCK)
	_air_put(o.x, g, o.y + 1, SAPPHIRE_BLOCK if i % 2 == 0 else AMETHYST_BLOCK)
	crystals += 1
	keep_out.append([Vector2(o), 2.0])


## SUNNY FARM: a SPRINKLER (sprinkler.gd) in the middle of a round stone pad.
var sprinkler_spots: Array = []   # Vector3
var barns := 0
var crop_patches := 0
var scarecrows := 0

func _sprinkler_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in sprinkler_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_WHITE if d2 > 5 else STONE)
	sprinkler_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## SUNNY FARM: a red barn with white corners, a white door and a plank roof.
func _barn(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o + Vector2i(3, 2), 6.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 8):
		for dz in range(-1, 6):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in 7:
		for dz in 5:
			var edge_x := dx == 0 or dx == 6
			var edge_z := dz == 0 or dz == 4
			for y in 3:
				_air_put(o.x + dx, g + y, o.y + dz, WOOL_WHITE if edge_x and edge_z else WOOL_RED)
			_air_put(o.x + dx, g + 3, o.y + dz, PLANKS)
			if dz >= 1 and dz <= 3:
				_air_put(o.x + dx, g + 4, o.y + dz, PLANKS)
			if dz == 2:
				_air_put(o.x + dx, g + 5, o.y + dz, PLANKS)
	var front := 0 if i % 2 == 0 else 4   # a white door on one long side
	for y in 2:
		set_cell(o.x + 3, g + y, o.y + front, WOOL_WHITE)
	barns += 1
	keep_out.append([Vector2(o) + Vector2(3, 2), 5.5])


## SUNNY FARM: a patch of crops in rows: leafy carrot tops or yellow corn, on dug-up dirt.
func _crop_patch(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(2, 2), 5.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in sprinkler_spots:   # never on a sprinkler's pad
		if Vector2(p.x, p.z).distance_to(Vector2(o) + Vector2(2.5, 2.5)) < 9.0:
			return
	for dx in range(-1, 6):
		for dz in range(-1, 6):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
	var crop: int = WOOL_GREEN if i % 2 == 0 else WOOL_YELLOW
	for dx in 5:
		for dz in 5:
			set_cell(o.x + dx, g - 1, o.y + dz, DIRT)
			if dz % 2 == 0 and (dx + dz + i) % 3 != 0:
				_air_put(o.x + dx, g, o.y + dz, crop)
	crop_patches += 1
	keep_out.append([Vector2(o) + Vector2(2, 2), 4.0])


## SUNNY FARM: a scarecrow: a post, blue overalls, hay arms, a hay head and a red hat.
func _scarecrow(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var side := Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LOG)
	_air_put(o.x, g + 2, o.y, WOOL_BLUE)
	_air_put(o.x + side.x, g + 2, o.y + side.y, HAY)
	_air_put(o.x - side.x, g + 2, o.y - side.y, HAY)
	_air_put(o.x, g + 3, o.y, HAY)
	_air_put(o.x, g + 4, o.y, WOOL_RED)
	scarecrows += 1
	keep_out.append([Vector2(o), 2.5])


## JUNKYARD: a BIG MAGNET (scrapmag.gd) in the middle of a round steel pad.
var scrapmag_spots: Array = []   # Vector3
var scrap_heaps := 0
var old_cars := 0
var tyre_stacks := 0
var oil_barrels := 0

func _scrapmag_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in scrapmag_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, WOOL_YELLOW if d2 > 5 else STEEL)
	scrapmag_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## JUNKYARD: a heap of scrap: iron, copper and old planks in a lumpy pile.
func _scrap_heap(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(2, 2), 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 6):
		for dz in range(-1, 6):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var mix: Array = [IRON_BLOCK, COPPER, PLANKS, STEEL, IRON_BLOCK, WOOL_BLACK]
	for dx in 5:
		for dz in 5:
			var top: int = 3 - (absi(dx - 2) + absi(dz - 2) + 1) / 2 + ((dx * 7 + dz * 3 + i) % 2)
			for y in maxi(top, 1):
				_air_put(o.x + dx, g + y, o.y + dz, mix[(dx * 5 + dz * 3 + y + i) % mix.size()])
	scrap_heaps += 1
	keep_out.append([Vector2(o) + Vector2(2, 2), 4.5])


## JUNKYARD: a rusty old car with no wheels.
func _old_car(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(2, 1), 5.0):
		return
	var d: Vector2i = Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	var sd := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	for k in range(-1, 6):
		for s in range(-1, 4):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	var c: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN, COPPER][i % 4]
	for k in 5:
		for s in 3:
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			_air_put(x, g, z, WOOL_BLACK if (k == 0 or k == 4) and s != 1 else c)
			if k >= 1 and k <= 3:
				_air_put(x, g + 1, z, WINDOW if s != 1 or k == 2 else c)
	for s in 3:
		_air_put(o.x + d.x * 2 + sd.x * s, g + 2, o.y + d.y * 2 + sd.y * s, c)
	old_cars += 1
	keep_out.append([Vector2(o + d * 2 + sd), 4.0])


## JUNKYARD: a stack of old tyres.
func _tyre_stack(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for y in 2 + i % 3:
		_air_put(o.x, g + y, o.y, WOOL_BLACK)
	tyre_stacks += 1
	keep_out.append([Vector2(o), 2.0])


## JUNKYARD: a couple of oil barrels.
func _oil_barrel(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c: int = [WOOL_BLUE, WOOL_RED, WOOL_YELLOW][i % 3]
	_air_put(o.x, g, o.y, c)
	if i % 2 == 0:
		_air_put(o.x + 1, g, o.y, c)
	oil_barrels += 1
	keep_out.append([Vector2(o), 2.0])


## WINDY HILL: a BIG FAN (fan.gd) at the start of a striped lane. [where it stands, the way it blows]
var fan_spots: Array = []
var windmills := 0
var kite_poles := 0
var pinwheels := 0
var hay_bales := 0
const FAN_LANE := 11           # how long the flat lane in front of a fan is

func _fan_spot(o: Vector2i, i: int) -> void:
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	if not _factory_ok(o, 5) or not _factory_ok(o + d * FAN_LANE, 5) or _dog_lane(o + d * 5, 9.0):
		return
	var g := ground_at(o.x, o.y)
	for r: Array in fan_spots:   # not too close to another one
		if Vector2(r[0].x, r[0].z).distance_to(Vector2(o + d * 5)) < 17.0:
			return
	for k in range(-3, FAN_LANE + 2):
		for s in range(-2, 3):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(1, FAN_LANE):   # the striped lane the wind blows down
		for s in range(-1, 2):
			set_cell(o.x + d.x * k + sd.x * s, g - 1, o.y + d.y * k + sd.y * s, WOOL_BLUE if (k + absi(s)) % 2 == 0 else WOOL_WHITE)
	for s in range(-1, 2):
		set_cell(o.x + sd.x * s, g - 1, o.y + sd.y * s, WOOL_YELLOW)
		set_cell(o.x - d.x + sd.x * s, g - 1, o.y - d.y + sd.y * s, WOOL_YELLOW)
	fan_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(d.x, 0, d.y)])
	for k in [-1, 3, 7, 10]:
		keep_out.append([Vector2(o + d * k), 3.5])


## WINDY HILL: a windmill: a stone tower with a pointed roof and four long sails.
func _windmill(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o + Vector2i(1, 1), 6.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 5):
		for dz in range(-2, 5):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for y in 7:
		for dx in 3:
			for dz in 3:
				_air_put(o.x + dx, g + y, o.y + dz, STONE_BRICK if y < 2 else (WOOL_WHITE if (y + i) % 3 != 0 else PLANKS))
	for dx in range(-1, 4):
		for dz in range(-1, 4):
			_air_put(o.x + dx, g + 7, o.y + dz, WOOL_RED)
	for dx in 3:
		for dz in 3:
			_air_put(o.x + dx, g + 8, o.y + dz, WOOL_RED)
	_air_put(o.x + 1, g + 9, o.y + 1, WOOL_RED)
	# the sails: a cross of planks on the front wall (z = -1), tips in white
	for k in range(-4, 5):
		_air_put(o.x + 1 + k, g + 5, o.y - 1, PLANKS if absi(k) < 4 else WOOL_WHITE)
		if g + 5 + k > g + 0:
			_air_put(o.x + 1, g + 5 + k, o.y - 1, PLANKS if absi(k) < 4 else WOOL_WHITE)
	windmills += 1
	keep_out.append([Vector2(o) + Vector2(1, 1), 5.5])


## WINDY HILL: a kite on a tall pole: a coloured diamond with a tail.
func _kite_pole(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var tall: int = 6 + i % 3
	var c: int = [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_GREEN][i % 4]
	for y in tall:
		_air_put(o.x, g + y, o.y, LOG if y < 2 else IRON_BLOCK)
	for k in range(-2, 3):   # the diamond
		for y in range(-2 + absi(k), 3 - absi(k)):
			_air_put(o.x + k, g + tall + 2 + y, o.y, c if (k + y) % 2 == 0 else WOOL_WHITE)
	kite_poles += 1
	keep_out.append([Vector2(o), 2.5])


## WINDY HILL: a pinwheel: a short stick with four coloured vanes.
func _pinwheel(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, LOG)
	_air_put(o.x, g + 3, o.y, WOOL_YELLOW)
	if i % 2 == 0:
		_air_put(o.x - 1, g + 3, o.y, WOOL_RED)
		_air_put(o.x + 1, g + 3, o.y, WOOL_BLUE)
	else:
		_air_put(o.x, g + 3, o.y - 1, WOOL_RED)
		_air_put(o.x, g + 3, o.y + 1, WOOL_BLUE)
	_air_put(o.x, g + 2, o.y, WOOL_GREEN)
	_air_put(o.x, g + 4, o.y, WOOL_WHITE)
	pinwheels += 1
	keep_out.append([Vector2(o), 2.0])


## WINDY HILL: a stack of hay bales.
func _hay_bale(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	_air_put(o.x, g, o.y, HAY)
	_air_put(o.x + 1, g, o.y, HAY)
	if i % 2 == 0:
		_air_put(o.x, g, o.y + 1, HAY)
		_air_put(o.x, g + 1, o.y, HAY)
	hay_bales += 1
	keep_out.append([Vector2(o), 2.5])


## NINJA GARDEN: a GONG (gong.gd) in the middle of a round stone pad.
var gong_spots: Array = []     # Vector3
var red_gates := 0
var cherry_trees := 0
var stone_lamps := 0
var bamboos := 0

func _gong_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	for p: Vector3 in gong_spots:   # not too close to another one
		if Vector2(p.x, p.z).distance_to(Vector2(o)) < 18.0:
			return
	for dx in range(-4, 5):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var d2 := dx * dx + dz * dz
			if d2 <= 10:
				set_cell(o.x + dx, g - 1, o.y + dz, STONE_BRICK if d2 > 5 else SANDSTONE)
	gong_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.0])


## NINJA GARDEN: a red gate: two posts and two beams, wide enough to walk through.
func _red_gate(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(2, 0), 5.0):
		return
	var d: Vector2i = Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	var g := ground_at(o.x, o.y)
	for k in range(-2, 7):
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	for y in 5:
		_air_put(o.x, g + y, o.y, WOOL_RED)
		_air_put(o.x + d.x * 4, g + y, o.y + d.y * 4, WOOL_RED)
	for k in range(-1, 6):
		_air_put(o.x + d.x * k, g + 5, o.y + d.y * k, WOOL_BLACK if k == -1 or k == 5 else WOOL_RED)
	for k in range(0, 5):
		_air_put(o.x + d.x * k, g + 3, o.y + d.y * k, WOOL_RED)
	red_gates += 1
	keep_out.append([Vector2(o + d * 2), 4.0])


## NINJA GARDEN: a cherry tree: a short trunk under a pink puff.
func _cherry_tree(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var tall: int = 3 + i % 2
	for y in tall:
		_air_put(o.x, g + y, o.y, LOG)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			for y in 3:
				var far: int = absi(dx) + absi(dz) + (1 if y != 1 else 0)
				if far <= 3 and not (dx == 0 and dz == 0 and y == 0):
					_air_put(o.x + dx, g + tall - 1 + y, o.y + dz, FROSTING if (dx + dz + y + i) % 4 != 0 else WOOL_WHITE)
	cherry_trees += 1
	keep_out.append([Vector2(o), 3.0])


## NINJA GARDEN: a stone lantern.
func _stone_lamp(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	_air_put(o.x, g, o.y, STONE_BRICK)
	_air_put(o.x, g + 1, o.y, STONE)
	_air_put(o.x, g + 2, o.y, LANTERN)
	_air_put(o.x, g + 3, o.y, STONE_BRICK)
	stone_lamps += 1
	keep_out.append([Vector2(o), 2.0])


## NINJA GARDEN: a clump of bamboo: thin green stalks of different heights.
func _bamboo(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var k := 0
	for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1) if i % 2 == 0 else Vector2i(1, 0)]:
		var tall: int = 4 + (i + k * 2) % 4
		for y in tall:
			_air_put(o.x + c.x, g + y, o.y + c.y, WOOL_GREEN)
		_air_put(o.x + c.x, g + tall, o.y + c.y, LEAVES)
		k += 1
	bamboos += 1
	keep_out.append([Vector2(o), 2.5])


## FUN HOUSE: a PUNCH BOX (punchbox.gd) at the start of a striped lane. [where it stands, the way it punches]
var punch_spots: Array = []
var fun_mirrors := 0
var ball_pits := 0
var fun_tents := 0
var jack_boxes := 0
const PUNCH_LANE := 8          # how long the flat lane in front of a punch box is

func _punch_spot(o: Vector2i, i: int) -> void:
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	if not _factory_ok(o, 5) or not _factory_ok(o + d * PUNCH_LANE, 5) or _dog_lane(o + d * 4, 8.0):
		return
	var g := ground_at(o.x, o.y)
	for r: Array in punch_spots:   # not too close to another one
		if Vector2(r[0].x, r[0].z).distance_to(Vector2(o + d * 4)) < 15.0:
			return
	for k in range(-3, PUNCH_LANE + 2):
		for s in range(-2, 3):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(1, PUNCH_LANE):   # the striped lane the glove flies down
		set_cell(o.x + d.x * k, g - 1, o.y + d.y * k, WOOL_RED if k % 2 == 0 else WOOL_WHITE)
	for s in range(-1, 2):
		set_cell(o.x + sd.x * s, g - 1, o.y + sd.y * s, WOOL_YELLOW)
		set_cell(o.x - d.x + sd.x * s, g - 1, o.y - d.y + sd.y * s, WOOL_YELLOW)
	punch_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(d.x, 0, d.y)])
	for k in [-1, 3, 7]:
		keep_out.append([Vector2(o + d * k), 3.5])


## FUN HOUSE: a funny mirror: a tall sheet of glass in a yellow frame.
func _fun_mirror(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o + Vector2i(1, 0), 4.0):
		return
	var d: Vector2i = Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	var g := ground_at(o.x, o.y)
	for k in range(-1, 5):
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	var tall: int = 4 + i % 2
	for k in 4:
		for y in tall + 1:
			var edge: bool = k == 0 or k == 3 or y == 0 or y == tall
			_air_put(o.x + d.x * k, g + y, o.y + d.y * k, WOOL_YELLOW if edge else WINDOW)
	fun_mirrors += 1
	keep_out.append([Vector2(o + d * 1), 3.0])


## FUN HOUSE: a ball pit: a blue rim round a square of coloured balls.
func _ball_pit(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(2, 2), 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 6):
		for dz in range(-1, 6):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
	var cols: Array = [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, WOOL_WHITE]
	for dx in 5:
		for dz in 5:
			var rim: bool = dx == 0 or dz == 0 or dx == 4 or dz == 4
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE if rim else cols[(dx * 3 + dz * 5 + i) % cols.size()])
	for c: Vector2i in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(0, 4), Vector2i(4, 4)]:
		_air_put(o.x + c.x, g, o.y + c.y, WOOL_BLUE)
	ball_pits += 1
	keep_out.append([Vector2(o) + Vector2(2, 2), 4.5])


## FUN HOUSE: a little striped tent with a flag on top.
func _fun_tent(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7) or _dog_lane(o + Vector2i(2, 2), 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 6):
		for dz in range(-1, 6):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c2: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN][i % 3]
	for y in 3:
		for dx in range(y, 5 - y):
			for dz in range(y, 5 - y):
				if y == 0 and dx == 2 and dz != 2:
					continue   # a way through
				_air_put(o.x + dx, g + y, o.y + dz, c2 if (dx + dz) % 2 == 0 else WOOL_WHITE)
	_air_put(o.x + 2, g + 3, o.y + 2, LOG)
	_air_put(o.x + 2, g + 4, o.y + 2, WOOL_YELLOW)
	fun_tents += 1
	keep_out.append([Vector2(o) + Vector2(2, 2), 4.5])


## FUN HOUSE: a giant jack-in-the-box: a striped box, a spring and a yellow head with a red hat.
func _jack_box(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o + Vector2i(1, 1), 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 4):
		for dz in range(-1, 4):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c3: int = [WOOL_BLUE, WOOL_GREEN, WOOL_RED][i % 3]
	for dx in 3:
		for dz in 3:
			for y in 2:
				_air_put(o.x + dx, g + y, o.y + dz, c3 if (dx + dz + y) % 2 == 0 else WOOL_YELLOW)
	for y in range(2, 4 + i % 2):
		_air_put(o.x + 1, g + y, o.y + 1, IRON_BLOCK)
	var top: int = 4 + i % 2
	for dx in range(0, 2):
		for dz in range(0, 2):
			for y in 2:
				_air_put(o.x + dx + (0 if i % 2 == 0 else 1) - (1 if i % 2 == 1 else 0), g + top + y, o.y + dz, WOOL_YELLOW)
	_air_put(o.x, g + top + 2, o.y, WOOL_RED)
	_air_put(o.x, g + top + 3, o.y, WOOL_RED)
	jack_boxes += 1
	keep_out.append([Vector2(o) + Vector2(1, 1), 3.5])


## BUBBLE BATH: a BUBBLE BLOWER (bubbler.gd) on a blue mat. [where it stands, the way it blows]
var bubbler_spots: Array = []
var rubber_ducks := 0
var soap_bars := 0
var shampoos := 0
var sponges := 0
const BUBBLE_LANE := 10        # how long the flat lane in front of a blower is

func _bubbler_spot(o: Vector2i, i: int) -> void:
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	if not _factory_ok(o, 5) or not _factory_ok(o + d * BUBBLE_LANE, 5) or _dog_lane(o + d * 5, 9.0):
		return
	var g := ground_at(o.x, o.y)
	for r: Array in bubbler_spots:   # not too close to another one
		if Vector2(r[0].x, r[0].z).distance_to(Vector2(o + d * 5)) < 16.0:
			return
	for k in range(-3, BUBBLE_LANE + 2):
		for s in range(-3, 4):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(-1, 2):   # the blue mat it stands on
		for s in range(-1, 2):
			set_cell(o.x + d.x * k + sd.x * s, g - 1, o.y + d.y * k + sd.y * s, WOOL_BLUE)
	for k in range(2, BUBBLE_LANE):   # ... and a fan of blue tiles where the bubbles go
		for s in range(-2, 3):
			if absi(s) <= 1 + k / 4 and (k + s) % 2 == 0:
				set_cell(o.x + d.x * k + sd.x * s, g - 1, o.y + d.y * k + sd.y * s, ICE)
	bubbler_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(d.x, 0, d.y)])
	for k in [0, 4, 8]:
		keep_out.append([Vector2(o + d * k), 4.0])


## BUBBLE BATH: a giant rubber duck: a fat yellow body, a head and a red beak.
func _rubber_duck(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(1, 1), 5.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	for k in range(-3, 5):
		for s in range(-3, 4):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	for k in range(-2, 2):   # the body
		for s in range(-1, 2):
			for y in 2:
				_air_put(o.x + d.x * k + sd.x * s, g + y, o.y + d.y * k + sd.y * s, WOOL_YELLOW)
	_air_put(o.x - d.x * 2, g + 2, o.y - d.y * 2, WOOL_YELLOW)   # the tail
	for k in range(0, 2):   # the head
		for s in range(0, 2):
			for y in range(2, 4):
				_air_put(o.x + d.x * k + sd.x * s, g + y, o.y + d.y * k + sd.y * s, WOOL_YELLOW)
	for s in range(0, 2):   # the beak
		_air_put(o.x + d.x * 2 + sd.x * s, g + 2, o.y + d.y * 2 + sd.y * s, WOOL_RED)
	rubber_ducks += 1
	keep_out.append([Vector2(o), 4.5])


## BUBBLE BATH: a bar of pink soap with a few foam bubbles on it.
func _soap_bar(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o + Vector2i(1, 1), 4.0):
		return
	var w: int = 4 if i % 2 == 0 else 2
	var dp: int = 2 if i % 2 == 0 else 4
	var g := ground_at(o.x, o.y)
	for dx in range(-1, w + 1):
		for dz in range(-1, dp + 1):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in w:
		for dz in dp:
			_air_put(o.x + dx, g, o.y + dz, FROSTING)
	_air_put(o.x, g + 1, o.y, CLOUD)
	_air_put(o.x + w - 1, g + 1, o.y + dp - 1, CLOUD)
	if i % 3 == 0:
		_air_put(o.x, g + 2, o.y, CLOUD)
	soap_bars += 1
	keep_out.append([Vector2(o) + Vector2(w * 0.5, dp * 0.5), 3.5])


## BUBBLE BATH: a shampoo bottle: a tall coloured bottle with a white cap and a spout.
func _shampoo(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 3):
		for dz in range(-1, 3):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c: int = [WOOL_GREEN, WOOL_BLUE, WOOL_RED, WOOL_YELLOW][i % 4]
	var tall: int = 4 + i % 3
	for dx in 2:
		for dz in 2:
			for y in tall:
				_air_put(o.x + dx, g + y, o.y + dz, WOOL_WHITE if y == tall / 2 else c)
			_air_put(o.x + dx, g + tall, o.y + dz, WOOL_WHITE)
	_air_put(o.x, g + tall + 1, o.y, WOOL_WHITE)
	_air_put(o.x + 1, g + tall + 1, o.y, WOOL_WHITE)
	shampoos += 1
	keep_out.append([Vector2(o) + Vector2(0.5, 0.5), 2.5])


## BUBBLE BATH: a bath sponge: a soft yellow block full of holes.
func _bath_sponge(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o + Vector2i(1, 1), 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 4):
		for dz in range(-1, 4):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	for dx in 3:
		for dz in 3:
			for y in 2 + i % 2:
				_air_put(o.x + dx, g + y, o.y + dz, SAND if (dx + dz + y) % 2 == 1 else WOOL_YELLOW)
	sponges += 1
	keep_out.append([Vector2(o) + Vector2(1, 1), 3.5])


## PLAYGROUND: a SEESAW (seesaw.gd) in a strip of sand. [the middle of the plank, the way the ball flies]
var seesaw_spots: Array = []
var swing_sets := 0
var play_slides := 0
var sandboxes := 0
var monkey_bars := 0
const SEESAW_STRIP := 11       # how far the sand strip goes past the seesaw (where the ball lands)

func _seesaw_spot(o: Vector2i, i: int) -> void:
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	if not _factory_ok(o, 5) or not _factory_ok(o + d * SEESAW_STRIP, 5) or _dog_lane(o + d * 4, 9.0):
		return
	var g := ground_at(o.x, o.y)
	for r: Array in seesaw_spots:   # not too close to another one
		if Vector2(r[0].x, r[0].z).distance_to(Vector2(o + d * 4)) < 16.0:
			return
	for k in range(-4, SEESAW_STRIP + 2):
		for s in range(-2, 3):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(-3, SEESAW_STRIP + 1):
		for s in range(-1, 2):
			set_cell(o.x + d.x * k + sd.x * s, g - 1, o.y + d.y * k + sd.y * s, SAND)
	for s in range(-1, 2):   # a red X where the ball comes down
		set_cell(o.x + d.x * 9 + sd.x * s, g - 1, o.y + d.y * 9 + sd.y * s, WOOL_RED)
	seesaw_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(d.x, 0, d.y)])
	for k in [-2, 2, 6, 10]:
		keep_out.append([Vector2(o + d * k), 3.5])


## PLAYGROUND: a swing set: two wooden posts, a bar across the top and two seats on their chains.
func _swing_set(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7) or _dog_lane(o + Vector2i(3, 0), 5.0):
		return
	var d: Vector2i = Vector2i(1, 0) if i % 2 == 0 else Vector2i(0, 1)
	var g := ground_at(o.x, o.y)
	for k in range(-1, 8):
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	for y in 5:
		_air_put(o.x, g + y, o.y, LOG)
		_air_put(o.x + d.x * 6, g + y, o.y + d.y * 6, LOG)
	for k in range(0, 7):
		_air_put(o.x + d.x * k, g + 5, o.y + d.y * k, LOG)
	for k in [2, 4]:
		_air_put(o.x + d.x * k, g + 1, o.y + d.y * k, WOOL_RED if (k + i) % 4 == 2 else WOOL_BLUE)
		for y in range(2, 5):
			_air_put(o.x + d.x * k, g + y, o.y + d.y * k, WINDOW)
	swing_sets += 1
	keep_out.append([Vector2(o + d * 1), 3.0])
	keep_out.append([Vector2(o + d * 5), 3.0])


## PLAYGROUND: a slide: a little wooden tower with a roof, and yellow steps down one side.
func _play_slide(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o + Vector2i(3, 0), 6.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	for k in range(-2, 8):
		for s in range(-1, 3):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	for k in 2:   # the tower: 2 x 2, 4 high, with a red roof on corner posts
		for s in 2:
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			for y in 4:
				_air_put(x, g + y, z, PLANKS)
			_air_put(x, g + 7, z, WOOL_RED)
	_air_put(o.x, g + 4, o.y, LOG)
	_air_put(o.x, g + 5, o.y, LOG)
	_air_put(o.x, g + 6, o.y, LOG)
	for k in range(2, 6):   # the slide: steps going down
		for s in 2:
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			for y in 5 - k:
				_air_put(x, g + y, z, WOOL_YELLOW)
	for k in [-1]:   # ... and steps up the back
		for s in 2:
			_air_put(o.x + d.x * k + sd.x * s, g, o.y + d.y * k + sd.y * s, PLANKS)
			_air_put(o.x + d.x * k + sd.x * s, g + 1, o.y + d.y * k + sd.y * s, PLANKS)
	play_slides += 1
	keep_out.append([Vector2(o), 3.5])
	keep_out.append([Vector2(o + d * 4), 3.5])


## PLAYGROUND: a sandbox: a square of sand with a wooden edge and a little sand castle.
func _sandbox(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7) or _dog_lane(o + Vector2i(3, 3), 6.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 8):
		for dz in range(-1, 8):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
	for dx in 7:
		for dz in 7:
			set_cell(o.x + dx, g - 1, o.y + dz, PLANKS if dx == 0 or dz == 0 or dx == 6 or dz == 6 else SAND)
	var cx: int = o.x + (2 if i % 2 == 0 else 4)
	var cz: int = o.y + (2 if i % 3 == 0 else 4)
	_air_put(cx, g, cz, SANDSTONE)   # the sand castle
	_air_put(cx + 1, g, cz, SANDSTONE)
	_air_put(cx, g + 1, cz, SANDSTONE)
	_air_put(cx, g + 2, cz, WOOL_RED)
	sandboxes += 1
	keep_out.append([Vector2(o) + Vector2(3, 3), 5.5])


## PLAYGROUND: monkey bars: blue posts with a striped ladder across the top.
func _monkey_bars(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7) or _dog_lane(o + Vector2i(3, 0), 5.0):
		return
	var d: Vector2i = Vector2i(1, 0) if i % 2 == 1 else Vector2i(0, 1)
	var sd := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	for k in range(-1, 7):
		for s in range(-1, 3):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR:
				return
	for k in [0, 5]:
		for s in [0, 1]:
			for y in 4:
				_air_put(o.x + d.x * k + sd.x * s, g + y, o.y + d.y * k + sd.y * s, WOOL_BLUE)
	for k in range(0, 6):
		for s in [0, 1]:
			_air_put(o.x + d.x * k + sd.x * s, g + 4, o.y + d.y * k + sd.y * s, WOOL_YELLOW if k % 2 == 0 else WOOL_RED)
	monkey_bars += 1
	keep_out.append([Vector2(o + d * 1), 3.0])
	keep_out.append([Vector2(o + d * 4), 3.0])


## GAME NIGHT: a row of DOMINOES (domino.gd) on a black-and-white strip. [first domino, direction]
var domino_rows: Array = []
var giant_dice := 0
var chess_pawns := 0
var checker_boards := 0
var chip_stacks := 0
const DOMINO_STRIP := 13       # how long the strip under a row is (the row, and where the last one lands)

func _domino_spot(o: Vector2i, i: int) -> void:
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	if not _factory_ok(o, 4) or not _factory_ok(o + d * DOMINO_STRIP, 4) or _dog_lane(o + d * 6, 8.0):
		return
	var g := ground_at(o.x, o.y)
	for r: Array in domino_rows:   # not too close to another row
		if Vector2(r[0].x, r[0].z).distance_to(Vector2(o + d * 6)) < 15.0:
			return
	for k in range(-2, DOMINO_STRIP + 1):
		for s in range(-2, 3):
			var x := o.x + d.x * k + sd.x * s
			var z := o.y + d.y * k + sd.y * s
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g + 1, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(-1, DOMINO_STRIP):
		for s in range(-1, 2):
			set_cell(o.x + d.x * k + sd.x * s, g - 1, o.y + d.y * k + sd.y * s, WOOL_WHITE if (k + s) % 2 == 0 else WOOL_BLACK)
	domino_rows.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(d.x, 0, d.y)])
	for k in [0, 4, 8, 12]:
		keep_out.append([Vector2(o + d * k), 3.5])


## GAME NIGHT: a giant die: a white cube 4 blocks across with black dots.
func _giant_die(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(2, 2), 6.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 5):
		for dz in range(-1, 5):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var pips: Array = [[[1, 1], [2, 2]], [[0, 0], [3, 3], [0, 3], [3, 0]], [[0, 0], [3, 3]], [[1, 2], [2, 1], [0, 0], [3, 3]]][i % 4]
	for dx in 4:
		for dy in 4:
			for dz in 4:
				var dot := false
				for pp: Array in pips:
					if (dy == 3 and dx == pp[0] and dz == pp[1]) or (dz == 3 and dx == pp[0] and dy == pp[1]) or (dx == 0 and dz == pp[0] and dy == pp[1]) or (dx == 3 and dz == pp[1] and dy == pp[0]) or (dz == 0 and dx == pp[1] and dy == pp[0]):
						dot = true
				_air_put(o.x + dx, g + dy, o.y + dz, WOOL_BLACK if dot else WOOL_WHITE)
	giant_dice += 1
	keep_out.append([Vector2(o) + Vector2(1.5, 1.5), 4.0])


## GAME NIGHT: a chess pawn: a round foot, a thin neck and a round head (black or white).
func _chess_pawn(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var c: int = WOOL_WHITE if i % 2 == 0 else WOOL_BLACK
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, c)
			if absi(dx) + absi(dz) <= 1:
				_air_put(o.x + dx, g + 4, o.y + dz, c)
				_air_put(o.x + dx, g + 1, o.y + dz, c)
	for y in range(2, 6):
		_air_put(o.x, g + y, o.y, c)
	chess_pawns += 1
	keep_out.append([Vector2(o), 2.5])


## GAME NIGHT: a checker board: red and black squares in the floor, with a few checkers on it.
func _checker_board(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o + Vector2i(3, 3), 7.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 7):
		for dz in range(-1, 7):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)):
				return
	for dx in 6:
		for dz in 6:
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_RED if (dx / 2 + dz / 2) % 2 == 0 else WOOL_BLACK)
	for k in 3:   # three checkers: flat 2 x 2 pieces
		var cx: int = o.x + int([0, 2, 4][k])
		var cz: int = o.y + int([2, 4, 0][(k + i) % 3])
		for dx in 2:
			for dz in 2:
				_air_put(cx + dx, g, cz + dz, WOOL_WHITE if k % 2 == 0 else WOOL_YELLOW)
	checker_boards += 1
	keep_out.append([Vector2(o) + Vector2(3, 3), 5.0])


## GAME NIGHT: a stack of game chips: flat coloured layers, 3 to 6 high.
func _chip_stack(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in 2:
		for dz in 2:
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	var cols: Array = [WOOL_RED, WOOL_WHITE, WOOL_BLUE, WOOL_WHITE, WOOL_GREEN, WOOL_WHITE]
	for y in 3 + i % 4:
		for dx in 2:
			for dz in 2:
				_air_put(o.x + dx, g + y, o.y + dz, cols[(y + i) % cols.size()])
	chip_stacks += 1
	keep_out.append([Vector2(o) + Vector2(0.5, 0.5), 2.0])


## FROSTY RINK: a PUCK (puck.gd) on the red dot in the middle of a little 7 x 7 ice rink.
var puck_spots: Array[Vector3] = []
var rink_goals := 0
var rink_forts := 0
var rink_arches := 0
var rink_lamps := 0

func _puck_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.5):
		return
	var g := ground_at(o.x, o.y)
	for sp in puck_spots:   # not too close to another one
		if Vector2(sp.x, sp.z).distance_to(Vector2(o)) < 12.0:
			return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g, z) != AIR or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			var edge := maxi(absi(dx), absi(dz)) == 3
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_BLUE if edge else (WOOL_RED if dx == 0 and dz == 0 else ICE))
	puck_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 5.5])


## FROSTY RINK: a hockey goal: a red frame 5 wide and 3 high with a white net behind it.
func _rink_goal(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	for s in range(-3, 4):
		for k in range(-1, 3):
			if ground_at(o.x + sd.x * s + d.x * k, o.y + sd.y * s + d.y * k) != g:
				return
	for s in range(-2, 3):
		for y in 3:
			var frame := absi(s) == 2 or y == 2
			if frame:
				_air_put(o.x + sd.x * s, g + y, o.y + sd.y * s, WOOL_RED)
			_air_put(o.x + sd.x * s + d.x, g + y, o.y + sd.y * s + d.y, WOOL_WHITE)   # the net
	rink_goals += 1
	keep_out.append([Vector2(o), 3.5])


## FROSTY RINK: a snow fort: a square snow wall with a door, an ice turret on every corner and a flag.
func _rink_fort(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.5):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-3, 4):
			if ground_at(o.x + dx, o.y + dz) != g:
				return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var m := maxi(absi(dx), absi(dz))
			if m != 2:
				continue
			var corner := absi(dx) == 2 and absi(dz) == 2
			if dx == 0 and dz == 2:
				continue   # the door
			for y in (4 if corner else 2):
				_air_put(o.x + dx, g + y, o.y + dz, ICE if corner and y >= 2 else SNOW)
	for y in 4:
		_air_put(o.x, g + y, o.y, LOG)
	_air_put(o.x, g + 4, o.y, [WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 3])
	_air_put(o.x + 1, g + 4, o.y, [WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 3])
	rink_forts += 1
	keep_out.append([Vector2(o), 4.0])


## FROSTY RINK: an ice arch to skate under: two ice pillars and a bar across the top.
func _rink_arch(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1)][i % 2]
	var g := ground_at(o.x, o.y)
	for k in range(-3, 4):
		if ground_at(o.x + d.x * k, o.y + d.y * k) != g:
			return
	for k in [-3, 3]:
		for y in 5:
			_air_put(o.x + d.x * k, g + y, o.y + d.y * k, ICE)
	for k in range(-3, 4):
		_air_put(o.x + d.x * k, g + 5, o.y + d.y * k, ICE if absi(k) != 0 else DIAMOND_BLOCK)
	rink_arches += 1
	for k in [-3, 3]:
		keep_out.append([Vector2(o) + Vector2(d) * k, 2.0])


## FROSTY RINK: a rink lamp: a steel pole with a lantern on top.
func _rink_lamp(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var h := 3 + i % 2
	for y in h:
		_air_put(o.x, g + y, o.y, STEEL)
	_air_put(o.x, g + h, o.y, LANTERN)
	rink_lamps += 1


## PINBALL PALACE: a BUMPER (bumper.gd) in the middle of a gold ring on a flat 5 x 5 patch.
var bumper_spots: Array[Vector3] = []
var steel_balls := 0
var pin_ramps := 0
var flippers := 0
var star_lights := 0

func _bumper_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 3.5):
		return
	var g := ground_at(o.x, o.y)
	for sp in bumper_spots:   # not too close to another one
		if Vector2(sp.x, sp.z).distance_to(Vector2(o)) < 9.0:
			return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			if ground_at(x, z) != g or get_cell(x, g - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, g - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var ring := maxi(absi(dx), absi(dz)) == 2
			set_cell(o.x + dx, g - 1, o.y + dz, GOLD_BLOCK if ring else WOOL_RED)
	bumper_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 3.0])


## PINBALL PALACE: a giant steel pinball (a ball of STEEL blocks, 5 across) resting on the table.
func _steel_ball(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 0:
				return
	for dx in range(-2, 3):
		for dy in range(0, 5):
			for dz in range(-2, 3):
				if Vector3(dx, dy - 2, dz).length() < 2.45:
					_air_put(o.x + dx, g + dy, o.y + dz, STEEL)
	_air_put(o.x - 1, g + 4, o.y + 1, WOOL_WHITE)   # its shine
	steel_balls += 1
	keep_out.append([Vector2(o), 3.5])


## PINBALL PALACE: a neon ramp: coloured steps up to a little gold platform (a good look-out).
func _pin_ramp(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o, 5.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var sd := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	for k in range(-1, 7):
		for s in range(-1, 2):
			if ground_at(o.x + d.x * k + sd.x * s, o.y + d.y * k + sd.y * s) != g:
				return
	var cols: Array = [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_WHITE]
	for k in 4:
		for s in range(-1, 2):
			for y in k + 1:
				_air_put(o.x + d.x * k + sd.x * s, g + y, o.y + d.y * k + sd.y * s, cols[k] if y == k else STEEL)
	for k in [4, 5]:
		for s in range(-1, 2):
			_air_put(o.x + d.x * k + sd.x * s, g + 3, o.y + d.y * k + sd.y * s, GOLD_BLOCK)
	for s in [-1, 1]:
		for y in 3:
			_air_put(o.x + d.x * 5 + sd.x * s, g + y, o.y + d.y * 5 + sd.y * s, STEEL)
	pin_ramps += 1
	for k in [0, 3, 5]:
		keep_out.append([Vector2(o) + Vector2(d) * k, 3.0])


## PINBALL PALACE: a giant flipper: a long red bar on a steel post, tipped up at one end.
func _flipper(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 3.5):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var g := ground_at(o.x, o.y)
	for k in 6:
		if absi(ground_at(o.x + d.x * k, o.y + d.y * k) - g) > 0:
			return
	_air_put(o.x, g, o.y, STEEL)
	_air_put(o.x, g + 1, o.y, GOLD_BLOCK)
	for k in range(0, 6):
		_air_put(o.x + d.x * k, g + 1 + k / 2, o.y + d.y * k, WOOL_RED if k > 0 else GOLD_BLOCK)
	_air_put(o.x + d.x * 5, g + 4, o.y + d.y * 5, WOOL_WHITE)
	flippers += 1
	keep_out.append([Vector2(o) + Vector2(d) * 2.5, 3.5])


## PINBALL PALACE: a star light: a steel pole with a lantern and a gold cap.
func _star_light(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var h := 3 + i % 2
	for y in h:
		_air_put(o.x, g + y, o.y, STEEL)
	_air_put(o.x, g + h, o.y, LANTERN)
	_air_put(o.x, g + h + 1, o.y, [WOOL_RED, WOOL_YELLOW, WOOL_GREEN][i % 3])
	star_lights += 1


## KNIGHTS' FAIR: a CATAPULT and the red X its rock lands on (catapult.gd).
var catapult_spots: Array = []   # [[Vector3 catapult, Vector3 target]]
var fair_tents := 0
var joust_fences := 0
var hay_targets := 0
var banners := 0
const CATAPULT_RANGE := 9

func _catapult_spot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 3.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var t := o + d * CATAPULT_RANGE
	if not _factory_ok(t, 5) or _dog_lane(t, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for sp: Array in catapult_spots:   # not on top of another one
		if Vector2(sp[0].x, sp[0].z).distance_to(Vector2(o)) < CATAPULT_RANGE + 6 or Vector2(sp[1].x, sp[1].z).distance_to(Vector2(t)) < 8:
			return
	for c: Vector2i in [o, t]:   # two flat 3 x 3 patches at the same height
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var x := c.x + dx
				var z := c.y + dz
				var gg := ground_at(x, z)
				if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)) or locked.has(Vector3i(x, g - 1, z)):
					return
	for k in range(2, CATAPULT_RANGE - 1):   # nothing tall in between (the rock flies over small things)
		if ground_at(o.x + d.x * k, o.y + d.y * k) - g > 2:
			return
	for c: Vector2i in [o, t]:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var x := c.x + dx
				var z := c.y + dz
				for y in range(g, g + 6):
					if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
						set_cell(x, y, z, AIR)
				var red := c == t and absi(dx) == absi(dz)   # the X
				set_cell(x, g - 1, z, WOOL_RED if red else (WOOL_WHITE if c == t else STONE_BRICK))
				hmap[x + z * sx] = g
		keep_out.append([Vector2(c), 3.5])
	catapult_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(t.x + 0.5, g, t.y + 0.5)])


## KNIGHTS' FAIR: a striped tent: a pyramid of STRIPES with a door hole and a flag on top.
func _fair_tent(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 1:
				return
	var a: int = [STRIPES, WOOL_BLUE, STRIPES, WOOL_YELLOW][i % 4]
	for y in 3:
		var r := 2 - y
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) < r:
					continue   # hollow
				if y == 0 and dx == 0 and dz == r:
					continue   # the door
				_air_put(o.x + dx, g + y, o.y + dz, a if (dx + dz + y) % 2 == 0 or a == STRIPES else WOOL_WHITE)
	_air_put(o.x, g + 2, o.y, a)
	_air_put(o.x, g + 3, o.y, LOG)
	_air_put(o.x, g + 4, o.y, WOOL_RED)
	fair_tents += 1
	keep_out.append([Vector2(o), 4.0])


## KNIGHTS' FAIR: a jousting fence: a long low rail of planks with a striped post at each end.
func _joust_fence(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 9) or _dog_lane(o, 4.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1)][i % 2]
	var g := ground_at(o.x, o.y)
	for k in range(-4, 5):
		if ground_at(o.x + d.x * k, o.y + d.y * k) != g:
			return
	for k in range(-4, 5):
		_air_put(o.x + d.x * k, g, o.y + d.y * k, PLANKS)
	for k in [-4, 4]:
		_air_put(o.x + d.x * k, g + 1, o.y + d.y * k, STRIPES)
		_air_put(o.x + d.x * k, g + 2, o.y + d.y * k, GOLD_BLOCK)
	joust_fences += 1
	for k in [-3, 0, 3]:
		keep_out.append([Vector2(o) + Vector2(d) * k, 2.5])


## KNIGHTS' FAIR: a practice target: a hay bale body, a hay head and wooden arms.
func _hay_target(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 2.5):
		return
	var g := ground_at(o.x, o.y)
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, HAY)
	_air_put(o.x, g + 2, o.y, HAY)
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1)][i % 2]
	_air_put(o.x + d.x, g + 1, o.y + d.y, PLANKS)
	_air_put(o.x - d.x, g + 1, o.y - d.y, WOOL_RED if i % 3 == 0 else PLANKS)
	hay_targets += 1


## KNIGHTS' FAIR: a banner: a tall pole with a coloured flag.
func _banner(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	var a: int = [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN][i % 4]
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1)][i % 2]
	for y in 5:
		_air_put(o.x, g + y, o.y, LOG)
	for y in [3, 4]:
		_air_put(o.x + d.x, g + y, o.y + d.y, a)
	_air_put(o.x + d.x * 2, g + 4, o.y + d.y * 2, a)
	_air_put(o.x, g + 5, o.y, GOLD_BLOCK)
	banners += 1


## TRAIN TOWN: a TRAIN LEVER with a straight piece of track in front of it (train.gd).
var train_spots: Array = []    # [[Vector3 lever, Vector3 direction (unit), float length]]
var stations := 0
var water_towers := 0
var wagons := 0
var signals := 0
const TRACK_LEN := 11

func _train_spot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 3.0):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var side := Vector2i(-d.y, d.x)
	var g := ground_at(o.x, o.y)
	var cells: Array = []
	for k in range(-1, TRACK_LEN + 1):
		for s in range(-1, 2):
			var c := o + d * k + side * s
			if not _factory_ok(c, 3) or _dog_lane(c, 2.0):
				return
			var gg := ground_at(c.x, c.y)
			if absi(gg - g) > 1 or get_cell(c.x, gg - 1, c.y) in [WATER, LAVA, AIR] or locked.has(Vector3i(c.x, gg - 1, c.y)) or locked.has(Vector3i(c.x, g, c.y)) or locked.has(Vector3i(c.x, g - 1, c.y)):
				return
			cells.append([c, s])
	for sp: Array in train_spots:   # not across another track
		if Vector2(sp[0].x, sp[0].z).distance_to(Vector2(o)) < TRACK_LEN + 3:
			return
	for cs: Array in cells:
		var c: Vector2i = cs[0]
		for y in range(g, g + 6):
			if get_cell(c.x, y, c.y) != AIR and not locked.has(Vector3i(c.x, y, c.y)):
				set_cell(c.x, y, c.y, AIR)
		set_cell(c.x, g - 1, c.y, STONE if int(cs[1]) != 0 else RAIL)
		hmap[c.x + c.y * sx] = g
	train_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(d.x, 0, d.y), float(TRACK_LEN - 1)])
	for k in [1, 5, 9]:
		keep_out.append([Vector2(o) + Vector2(d) * k, 3.5])


## TRAIN TOWN: a little station: a plank platform, a brick hut and a red roof on posts.
func _station(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o, 5.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-2, 3):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 1:
				return
	var roof: int = [WOOL_RED, WOOL_GREEN, WOOL_BLUE][i % 3]
	for dx in range(-3, 4):
		for dz in range(-2, 3):
			_air_put(o.x + dx, g, o.y + dz, PLANKS)   # the platform
	for dx in range(-1, 2):   # the hut (a door hole on one side)
		for dz in range(-1, 1):
			for y in range(1, 4):
				if not (dx == 0 and dz == 0 and y < 3):
					_air_put(o.x + dx, g + y, o.y + dz, BRICK)
	for dx in [-3, 3]:   # posts
		for y in range(1, 4):
			_air_put(o.x + dx, g + y, o.y + 2, LOG)
	for dx in range(-3, 4):   # the roof
		for dz in range(-2, 3):
			_air_put(o.x + dx, g + 4, o.y + dz, roof if (dx + 3) % 2 == 0 else WOOL_WHITE)
	stations += 1
	keep_out.append([Vector2(o), 5.0])


## TRAIN TOWN: a water tower: a round tank on four legs.
func _rail_tower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	var h := 4 + i % 2
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 1:
				return
			for y in h:
				_air_put(o.x + dx, g + y, o.y + dz, LOG)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + h, o.y + dz, PLANKS)
			for y in range(1, 3):
				_air_put(o.x + dx, g + h + y, o.y + dz, WOOL_BLUE if (dx == 0 and dz == 0) else LOG)
			_air_put(o.x + dx, g + h + 3, o.y + dz, WOOL_RED)
	_air_put(o.x, g + h + 4, o.y, WOOL_RED)
	water_towers += 1
	keep_out.append([Vector2(o), 2.5])


## TRAIN TOWN: a parked wagon: a coloured box on black wheels, full of coal, gold or hay.
func _wagon(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 3.0):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 0:
				return
	var a: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN, WOOL_YELLOW][i % 4]
	var load_t: int = [BASALT, GOLD_BLOCK, HAY, COPPER][i % 4]
	for dx in [-2, 2]:
		for dz in [-1, 1]:
			_air_put(o.x + dx, g, o.y + dz, WOOL_BLACK)   # wheels
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 1, o.y + dz, a)
			if absi(dx) == 2 or absi(dz) == 1:
				_air_put(o.x + dx, g + 2, o.y + dz, a)
			else:
				_air_put(o.x + dx, g + 2, o.y + dz, load_t)
	wagons += 1
	keep_out.append([Vector2(o), 3.5])


## TRAIN TOWN: a railway signal: a pole with a red and a green light.
func _signal(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 3) or _dog_lane(o, 2.0):
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		_air_put(o.x, g + y, o.y, WOOL_BLACK)
	_air_put(o.x, g + 3, o.y, WOOL_RED if i % 2 == 0 else WOOL_GREEN)
	_air_put(o.x, g + 4, o.y, WOOL_GREEN if i % 2 == 0 else WOOL_RED)
	_air_put(o.x, g + 5, o.y, WOOL_BLACK)
	signals += 1


## SPLASH PARK: a paddling pool (a white rim round shallow water).
var pools := 0
var slides := 0
var umbrellas := 0
var swim_rings := 0
var geyser_spots: Array = []   # [Vector3: the middle of each GEYSER] (geyser.gd)

func _pool(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o, 5.0):
		return
	var g := ground_at(o.x, o.y)
	var rx := 3 + i % 2
	var rz := 2 + (i / 2) % 2
	for dx in range(-rx, rx + 1):
		for dz in range(-rz, rz + 1):
			var x := o.x + dx
			var z := o.y + dz
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-rx, rx + 1):
		for dz in range(-rz, rz + 1):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			var rim := absi(dx) == rx or absi(dz) == rz
			set_cell(x, g - 1, z, POOL_TILE if rim else WATER)
			if not rim:
				set_cell(x, g - 2, z, POOL_TILE)
			hmap[x + z * sx] = g
	pools += 1
	keep_out.append([Vector2(o), rx + 2.0])


## SPLASH PARK: a water slide: a ladder tower and a chute of blue steps running down from it.
func _water_slide(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var h := 5 + i % 2
	for k in range(0, h + 2):
		if absi(ground_at(o.x + d.x * k, o.y + d.y * k) - g) > 1:
			return
	var a: int = [WOOL_YELLOW, WOOL_RED, WOOL_GREEN][i % 3]
	for y in h:   # the tower
		_air_put(o.x, g + y, o.y, LOG)
		_air_put(o.x - d.x, g + y, o.y - d.y, PLANKS if y % 2 == 0 else LOG)
	_air_put(o.x, g + h, o.y, a)
	_air_put(o.x - d.x, g + h, o.y - d.y, a)
	for k in range(1, h + 1):   # the chute: one step lower each block, with sides
		var y := g + h - k
		var x := o.x + d.x * k
		var z := o.y + d.y * k
		for yy in range(g, y):
			if k % 2 == 0 and yy < y - 1:
				continue
			_air_put(x, yy, z, WOOL_BLUE if yy == y - 1 else LOG)
		_air_put(x - d.y, y, z + d.x, a)
		_air_put(x + d.y, y, z - d.x, a)
	slides += 1
	keep_out.append([Vector2(o) + Vector2(d) * (h * 0.5), h * 0.5 + 2.5])


## SPLASH PARK: a sun umbrella (a pole and a striped 3 x 3 top).
func _umbrella(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 2.5):
		return
	var g := ground_at(o.x, o.y)
	var a: int = [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN][i % 4]
	for y in 3:
		_air_put(o.x, g + y, o.y, LOG)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 3, o.y + dz, a if (dx + dz + 2) % 2 == 0 else WOOL_WHITE)
	_air_put(o.x, g + 4, o.y, a)
	umbrellas += 1


## SPLASH PARK: a giant rubber ring lying on the sand.
func _swim_ring(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 2.5):
		return
	var g := ground_at(o.x, o.y)
	var a: int = [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE][i % 4]
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if dx == 0 and dz == 0:
				continue
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 0:
				continue
			_air_put(o.x + dx, g, o.y + dz, a if (dx + dz + 2) % 2 == 1 else WOOL_WHITE)
	swim_rings += 1
	keep_out.append([Vector2(o), 2.5])


## SPLASH PARK: a GEYSER: a hole ringed with stone on a flat 3 x 3 patch.
func _geyser_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 8):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			set_cell(x, g - 1, z, ICE if dx == 0 and dz == 0 else STONE_BRICK)
			hmap[x + z * sx] = g
	geyser_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 3.5])


## FIREWORK FESTIVAL: a wooden pole with a glowing lantern hanging from its arm.
var lantern_poles := 0
var festival_gates := 0
var big_rockets := 0
var stalls := 0
var cracker_spots: Array = []  # [Vector3: where each FIRECRACKER BOX stands] (cracker.gd)

func _lantern_pole(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4) or _dog_lane(o, 2.5):
		return
	var g := ground_at(o.x, o.y)
	var h := 4 + i % 2
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	for y in h:
		_air_put(o.x, g + y, o.y, LOG)
	_air_put(o.x + d.x, g + h - 1, o.y + d.y, PLANKS)
	_air_put(o.x + d.x, g + h - 2, o.y + d.y, LANTERN)
	if i % 3 == 0:   # a second lantern on the other side
		_air_put(o.x - d.x, g + h - 1, o.y - d.y, PLANKS)
		_air_put(o.x - d.x, g + h - 2, o.y - d.y, LANTERN)
	lantern_poles += 1


## FIREWORK FESTIVAL: a big red gate (two posts and two beams, the top one wider) with lanterns.
func _festival_gate(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8) or _dog_lane(o, 6.0):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	for s in [-2, 2]:
		var x: int = o.x + (s if along_x else 0)
		var z: int = o.y + (0 if along_x else s)
		if absi(ground_at(x, z) - g) > 1:
			return
	for s in [-2, 2]:
		var x: int = o.x + (s if along_x else 0)
		var z: int = o.y + (0 if along_x else s)
		for y in 6:
			_air_put(x, g + y, z, WOOL_RED)
	for a in range(-3, 4):
		_air_put(o.x + (a if along_x else 0), g + 4, o.y + (0 if along_x else a), WOOL_RED)
	for a in range(-4, 5):
		_air_put(o.x + (a if along_x else 0), g + 6, o.y + (0 if along_x else a), WOOL_BLACK if absi(a) == 4 else WOOL_RED)
	for s in [-1, 1]:
		_air_put(o.x + (s if along_x else 0), g + 3, o.y + (0 if along_x else s), LANTERN)
	_air_put(o.x, g + 5, o.y, GOLD_BLOCK)
	festival_gates += 1
	keep_out.append([Vector2(o), 5.0])


## FIREWORK FESTIVAL: a giant firework rocket standing on its stick (red and white stripes, gold tip).
func _big_rocket(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5) or _dog_lane(o, 3.5):
		return
	var g := ground_at(o.x, o.y)
	var a: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN, WOOL_YELLOW][i % 4]
	var h := 5 + i % 3
	for y in 3:
		_air_put(o.x, g + y, o.y, LOG)   # the stick
	for y in h:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if absi(dx) + absi(dz) <= 1:
					_air_put(o.x + dx, g + 3 + y, o.y + dz, a if y % 2 == 0 else WOOL_WHITE)
	_air_put(o.x, g + 3 + h, o.y, a)
	_air_put(o.x, g + 4 + h, o.y, GOLD_BLOCK)
	big_rockets += 1
	keep_out.append([Vector2(o), 3.0])


## FIREWORK FESTIVAL: a festival stall (a counter, four posts and a striped roof).
func _stall(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6) or _dog_lane(o, 4.5):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-1, 2):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 1:
				return
	var a: int = [WOOL_RED, WOOL_BLUE, WOOL_YELLOW, WOOL_GREEN][i % 4]
	for dx in range(-2, 3):
		_air_put(o.x + dx, g, o.y, PLANKS)   # the counter
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + 3, o.y + dz, a if (dx + 2) % 2 == 0 else WOOL_WHITE)
	for sxx in [-2, 2]:
		for szz in [-1, 1]:
			for y in 3:
				_air_put(o.x + sxx, g + y, o.y + szz, LOG)
	_air_put(o.x, g + 1, o.y, [GOLD_BLOCK, CAKE, LANTERN, CANDY_CANE][i % 4])   # what it sells
	stalls += 1
	keep_out.append([Vector2(o), 4.0])


## FIREWORK FESTIVAL: a FIRECRACKER BOX on a flat 3 x 3 red-edged patch.
func _cracker_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 8):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			set_cell(x, g - 1, z, WOOL_YELLOW if dx == 0 and dz == 0 else WOOL_RED)
			hmap[x + z * sx] = g
	cracker_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 3.5])


## TICK TOCK TOWN: a stone clock tower with a white clock face on every side and a red roof.
var clock_towers := 0
var bells := 0
var hourglasses := 0
var clock_spots: Array = []    # [Vector3: where each STOP CLOCK stands] (stopclock.gd)

func _clock_tower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7):
		return
	var g := ground_at(o.x, o.y)
	var h := 9 + i % 4
	var wall: int = [STONE_BRICK, BRICK, STONE_BRICK, PLANKS][i % 4]
	for y in h:
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var edge := absi(dx) == 2 or absi(dz) == 2
				if not edge:
					continue
				var b := wall
				if y >= h - 4 and y <= h - 2 and (absi(dx) <= 1 or absi(dz) <= 1):   # the clock face
					b = WOOL_WHITE
					if y == h - 3 and (dx == 0 or dz == 0):
						b = WOOL_BLACK   # the middle
					elif y == h - 2 and (dx == 0 or dz == 0):
						b = WOOL_BLACK   # the long hand points up
					elif y == h - 3 and (dx == 1 or dz == 1):
						b = WOOL_BLACK   # the short hand points sideways
				_air_put(o.x + dx, g + y, o.y + dz, b)
	for k in 3:   # the roof: a little pyramid with a gold tip
		var r := 3 - k
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if k == 2 or absi(dx) == r or absi(dz) == r or k == 0:
					_air_put(o.x + dx, g + h + k, o.y + dz, WOOL_RED if i % 2 == 0 else WOOL_BLUE)
	_air_put(o.x, g + h + 3, o.y, GOLD_BLOCK)
	for y in 2:   # the door
		if get_cell(o.x, g + y, o.y + 2) == wall:
			set_cell(o.x, g + y, o.y + 2, AIR)
	clock_towers += 1
	keep_out.append([Vector2(o), 5.0])


## TICK TOCK TOWN: a big golden bell hanging in a wooden frame.
func _bell(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	for s in [-2, 2]:
		var x: int = o.x + (s if along_x else 0)
		var z: int = o.y + (0 if along_x else s)
		for y in 6:
			_air_put(x, g + y, z, LOG)
	for a in range(-2, 3):
		_air_put(o.x + (a if along_x else 0), g + 6, o.y + (0 if along_x else a), PLANKS)
	_air_put(o.x, g + 5, o.y, GOLD_BLOCK)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var side := absi(dx) + absi(dz)
			if side <= 1:
				_air_put(o.x + dx, g + 4, o.y + dz, GOLD_BLOCK)
			if side >= 1:
				_air_put(o.x + dx, g + 3, o.y + dz, GOLD_BLOCK)
	_air_put(o.x, g + 2, o.y, IRON_BLOCK)   # the clapper
	bells += 1
	keep_out.append([Vector2(o), 4.0])


## TICK TOCK TOWN: a giant hourglass (wooden ends, white glass, sand inside).
func _hourglass(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5):
		return
	var g := ground_at(o.x, o.y)
	var rows: Array = [1, 1, 0, 1, 1]
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g, o.y + dz, PLANKS)
			_air_put(o.x + dx, g + 6, o.y + dz, PLANKS)
	for y in 5:
		var r: int = rows[y]
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var mid := dx == 0 and dz == 0
				var b := WINDOW
				if mid and r == 1:
					b = SAND if (y < 2 or i % 2 == 0) else WINDOW
				elif r == 0:
					b = SAND
				_air_put(o.x + dx, g + 1 + y, o.y + dz, b)
	hourglasses += 1
	keep_out.append([Vector2(o), 3.0])


## TICK TOCK TOWN: a STOP CLOCK on a flat 3 x 3 gold-edged patch.
func _clock_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 8):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			set_cell(x, g - 1, z, WOOL_WHITE if dx == 0 and dz == 0 else GOLD_BLOCK)
			hmap[x + z * sx] = g
	clock_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 3.5])


## HONEY HIVE HILLS: a giant striped beehive (a dome of yellow and gold rings with a dark door).
var beehives := 0
var honeycombs := 0
var big_flowers := 0
var honey_spots: Array = []    # [Vector3: the middle of each HONEY PUDDLE] (honey.gd)

func _beehive(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7):
		return
	var g := ground_at(o.x, o.y)
	var rs: Array = [3.2, 3.6, 3.6, 3.2, 2.6, 1.8, 0.9] if i % 2 == 0 else [2.6, 3.0, 2.6, 2.0, 1.2]
	for y in rs.size():
		var rr: float = rs[y]
		var r := ceili(rr)
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				var d := Vector2(dx, dz).length()
				if d <= rr and (d > rr - 1.3 or y == rs.size() - 1):
					_air_put(o.x + dx, g + y, o.y + dz, WOOL_YELLOW if y % 2 == 0 else GOLD_BLOCK)
	var front := ceili(rs[0])   # the door: a dark hole in the front
	for y in 2:
		for k in range(front - 2, front + 1):
			if get_cell(o.x, g + y, o.y + k) in [WOOL_YELLOW, GOLD_BLOCK]:
				set_cell(o.x, g + y, o.y + k, AIR)
	beehives += 1
	keep_out.append([Vector2(o), 5.5])


## HONEY HIVE HILLS: a wall of honeycomb (gold cells with yellow rims, some of them empty).
func _honeycomb(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 7):
		return
	var g := ground_at(o.x, o.y)
	var along_x := i % 2 == 0
	var n := 5 + i % 3
	var h := 4 + i % 2
	for a in n:
		var x := o.x + (a - n / 2 if along_x else 0)
		var z := o.y + (0 if along_x else a - n / 2)
		if absi(ground_at(x, z) - g) > 1:
			continue
		for y in h:
			var cell := (a + y * 2) % 3 == 1
			if cell and (a * 7 + y * 3 + i) % 4 == 0:
				continue   # an empty cell: a hole to peek through
			_air_put(x, g + y, z, GOLD_BLOCK if cell else WOOL_YELLOW)
	honeycombs += 1
	keep_out.append([Vector2(o), n * 0.5 + 1.5])


## HONEY HIVE HILLS: a giant flower: a green stalk, a ring of petals and a yellow middle.
func _big_flower(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 5):
		return
	var g := ground_at(o.x, o.y)
	var h := 3 + i % 3
	var col: int = [WOOL_RED, WOOL_WHITE, WOOL_BLUE, WOOL_RED, WOOL_WHITE][i % 5]
	for y in h:
		_air_put(o.x, g + y, o.y, WOOL_GREEN)
	if h > 3:
		_air_put(o.x + 1, g + 1, o.y, WOOL_GREEN)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			_air_put(o.x + dx, g + h, o.y + dz, WOOL_YELLOW if dx == 0 and dz == 0 else col)
	big_flowers += 1


## HONEY HIVE HILLS: a pot of honey (a log barrel with gold on top).
func _honey_pot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4):
		return
	var g := ground_at(o.x, o.y)
	_air_put(o.x, g, o.y, LOG)
	_air_put(o.x, g + 1, o.y, GOLD_BLOCK)
	if i % 3 == 0:
		_air_put(o.x + 1, g, o.y, LOG)
		_air_put(o.x + 1, g + 1, o.y, WOOL_YELLOW)


## HONEY HIVE HILLS: a sticky HONEY PUDDLE on a flat 5 x 5 patch.
func _honey_spot(o: Vector2i, _i: int) -> void:
	if not _factory_ok(o, 8):
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			set_cell(x, g - 1, z, WOOL_YELLOW if absi(dx) == 2 or absi(dz) == 2 else GOLD_BLOCK)
			hmap[x + z * sx] = g
	honey_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 4.5])


## ROBOT FACTORY: a tall brick chimney with a striped top.
var chimneys := 0
var gears := 0
var magnet_spots: Array = []   # [[Vector3 magnet, Vector3 button]] (magnet.gd)

## Is this spot on the straight way from where Dennis is lost to his doghouse? (Tall scenery
## keeps off it, so walking him home is never blocked.)
func _dog_lane(o: Vector2i, r: float) -> bool:
	if dog_spot == Vector3.ZERO:
		return false
	var a := Vector2(dog_spot.x, dog_spot.z)
	var b := Vector2(dog_home.x, dog_home.z)
	return Geometry2D.get_closest_point_to_segment(Vector2(o), a, b).distance_to(Vector2(o)) < r


func _factory_ok(o: Vector2i, m: int) -> bool:
	if o.x < m or o.y < m or o.x > sx - m - 1 or o.y > sz - m - 1:
		return false
	return not Rect2(arena.position - Vector2(9, 9), arena.size + Vector2(18, 18)).has_point(Vector2(o))


func _chimney(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6):
		return
	var g := ground_at(o.x, o.y)
	var h := 8 + i % 4
	for y in h:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if y < 2 or (absi(dx) + absi(dz) < 2):
					_air_put(o.x + dx, g + y, o.y + dz, (WOOL_RED if y % 2 == 0 else WOOL_WHITE) if y >= h - 3 else BRICK)
	chimneys += 1
	keep_out.append([Vector2(o), 3.0])


## ROBOT FACTORY: a giant gear standing on its edge (a ring of iron with teeth and spokes).
func _gear(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 8):
		return
	var g := ground_at(o.x, o.y)
	var r := 3 + i % 2
	var along_x := i % 2 == 0
	var col: int = [IRON_BLOCK, GOLD_BLOCK, IRON_BLOCK, WOOL_YELLOW][i % 4]
	for a in range(-r - 1, r + 2):
		for y in range(-r - 1, r + 2):
			var d := Vector2(a, y).length()
			var tooth := (a == 0 or y == 0 or absi(a) == absi(y)) and d > r and d < r + 1.6
			var ring := d <= r + 0.3 and d >= r - 1.1
			var spoke := (a == 0 or y == 0) and d < r
			if ring or tooth or spoke:
				var x := o.x + (a if along_x else 0)
				var z := o.y + (0 if along_x else a)
				_air_put(x, g + r + 1 + y, z, col)
	gears += 1
	keep_out.append([Vector2(o), r + 2.0])


## ROBOT FACTORY: a stack of crates.
func _crates(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 4):
		return
	var g := ground_at(o.x, o.y)
	_air_put(o.x, g, o.y, PLANKS)
	_air_put(o.x + 1, g, o.y, LOG if i % 2 == 0 else PLANKS)
	if i % 2 == 0:
		_air_put(o.x, g + 1, o.y, PLANKS)
	if i % 3 == 0:
		_air_put(o.x, g, o.y + 1, PLANKS)
		_air_put(o.x + 1, g, o.y + 1, GOLD_BLOCK if i % 6 == 0 else LOG)


## ROBOT FACTORY: a fat pipe going up, along and down again.
func _pipe(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 9):
		return
	var g := ground_at(o.x, o.y)
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1)][i % 2]
	var col: int = [WOOL_GREEN, WOOL_BLUE, WOOL_YELLOW, WOOL_RED][i % 4]
	var n := 5 + i % 3
	var h := 3 + i % 2
	var g2 := ground_at(o.x + d.x * n, o.y + d.y * n)
	if absi(g2 - g) > 2:
		return
	for y in range(g, g + h + 1):
		_air_put(o.x, y, o.y, col)
	for y in range(g2, g + h + 1):
		_air_put(o.x + d.x * n, y, o.y + d.y * n, col)
	for k in range(1, n):
		_air_put(o.x + d.x * k, g + h, o.y + d.y * k, IRON_BLOCK if k == n / 2 else col)
	keep_out.append([Vector2(o) + Vector2(d) * (n * 0.5), n * 0.5 + 1.5])


## ROBOT FACTORY: a big blocky robot (legs, body, arms, a head with glowing eyes).
func _robot_statue(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 6):
		return
	var g := ground_at(o.x, o.y)
	var col: int = [WOOL_BLUE, WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_WHITE][i % 5]
	for y in 2:
		_air_put(o.x - 1, g + y, o.y, IRON_BLOCK)
		_air_put(o.x + 1, g + y, o.y, IRON_BLOCK)
	for dx in range(-1, 2):
		for y in range(2, 5):
			_air_put(o.x + dx, g + y, o.y, col if not (dx == 0 and y == 3) else GOLD_BLOCK)
	for y in range(2, 5):
		_air_put(o.x - 2, g + y, o.y, IRON_BLOCK)
		_air_put(o.x + 2, g + y, o.y, IRON_BLOCK)
	for dx in range(-1, 2):
		_air_put(o.x + dx, g + 5, o.y, LANTERN if dx != 0 else IRON_BLOCK)
		_air_put(o.x + dx, g + 6, o.y, IRON_BLOCK)
	_air_put(o.x, g + 7, o.y, WOOL_RED)
	keep_out.append([Vector2(o), 3.5])


## ROBOT FACTORY: a GIANT MAGNET and its BUTTON, 6 blocks apart on flat open ground.
func _magnet_spot(o: Vector2i, i: int) -> void:
	if not _factory_ok(o, 9):
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var g := ground_at(o.x, o.y)
	for k in range(-1, 8):
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(-1, 8):   # level the strip: an iron walkway from the button to the magnet
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			set_cell(x, g - 1, z, IRON_BLOCK if s == 0 and k >= 0 and k <= 6 else STONE_BRICK)
			hmap[x + z * sx] = g
	magnet_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(o.x + d.x * 6 + 0.5, g, o.y + d.y * 6 + 0.5)])
	keep_out.append([Vector2(o) + Vector2(d) * 3.0, 5.5])


## WILD WEST CANYON: a flat-topped red rock (stripes of sandstone and brick).
var mesas := 0
var saloons: Array = []        # [Vector2i: each wooden house's front door]
var tnt_spots: Array = []      # [[Vector3 barrel, Vector3 plunger]] (tnt.gd)

func _mesa(o: Vector2i, i: int) -> void:
	if o.x < 8 or o.y < 8 or o.x > sx - 9 or o.y > sz - 9:
		return
	if Rect2(arena.position - Vector2(9, 9), arena.size + Vector2(18, 18)).has_point(Vector2(o)):
		return
	var g := ground_at(o.x, o.y)
	var r := 3 + i % 2
	var h := 5 + i % 3
	for y in h:
		var rr: float = r + 0.4 - (0.9 if y == h - 1 else 0.0) - y * 0.12
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if Vector2(dx, dz).length() <= rr:
					_air_put(o.x + dx, g + y, o.y + dz, BRICK if y % 3 == 1 else SANDSTONE)
	mesas += 1
	keep_out.append([Vector2(o), r + 2.0])


## WILD WEST CANYON: a wooden house with a tall false front, a porch and a doorway.
func _saloon(o: Vector2i, i: int) -> bool:
	if o.x < 7 or o.y < 7 or o.x > sx - 8 or o.y > sz - 8:
		return false
	if Rect2(arena.position - Vector2(9, 9), arena.size + Vector2(18, 18)).has_point(Vector2(o)):
		return false
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		for dz in range(-2, 4):
			var gg := ground_at(o.x + dx, o.y + dz)
			if absi(gg - g) > 1 or get_cell(o.x + dx, gg - 1, o.y + dz) in [WATER, LAVA, AIR]:
				return false
	var trim: int = [WOOL_RED, WOOL_BLUE, WOOL_GREEN, WOOL_YELLOW, WOOL_WHITE][i % 5]
	for dx in range(-3, 4):
		for dz in range(-2, 4):
			for y in range(g, g + 7):
				if get_cell(o.x + dx, y, o.y + dz) != AIR and not locked.has(Vector3i(o.x + dx, y, o.y + dz)):
					set_cell(o.x + dx, y, o.y + dz, AIR)
			set_cell(o.x + dx, g - 1, o.y + dz, PLANKS)
			hmap[o.x + dx + (o.y + dz) * sx] = g
	for dx in range(-3, 4):
		for dz in range(-2, 2):
			var wall := absi(dx) == 3 or dz == -2 or dz == 1
			for y in 4:
				if y == 3:
					set_cell(o.x + dx, g + y, o.y + dz, PLANKS)   # the roof
				elif wall:
					var door := dz == 1 and dx == 0 and y < 2
					var win := (dz == 1 and absi(dx) == 2 and y == 1) or (absi(dx) == 3 and dz == 0 and y == 1)
					if not door:
						set_cell(o.x + dx, g + y, o.y + dz, WINDOW if win else PLANKS)
	for dx in range(-3, 4):   # the tall false front, with a coloured stripe
		set_cell(o.x + dx, g + 4, o.y + 1, trim)
		if absi(dx) <= 2:
			set_cell(o.x + dx, g + 5, o.y + 1, PLANKS)
	for dx in [-3, 3]:   # the porch: two posts and a roof
		for y in 3:
			set_cell(o.x + dx, g + y, o.y + 3, LOG)
	for dx in range(-3, 4):
		for dz in [2, 3]:
			set_cell(o.x + dx, g + 3, o.y + dz, PLANKS)
	set_cell(o.x - 2, g, o.y - 1, GOLD_BLOCK)   # something shiny inside
	saloons.append(Vector2i(o.x, o.y + 1))
	keep_out.append([Vector2(o), 6.5])
	return true


## WILD WEST CANYON: a water tower on four legs.
func _water_tower(o: Vector2i) -> void:
	if o.x < 5 or o.y < 5 or o.x > sx - 6 or o.y > sz - 6:
		return
	var g := ground_at(o.x, o.y)
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 1:
				return
	for dx in [-1, 1]:
		for dz in [-1, 1]:
			for y in 4:
				_air_put(o.x + dx, g + y, o.y + dz, LOG)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for y in [4, 5]:
				_air_put(o.x + dx, g + y, o.y + dz, PLANKS)
	_air_put(o.x, g + 6, o.y, WOOL_BLUE)
	keep_out.append([Vector2(o), 3.0])


## WILD WEST CANYON: a tall green cactus with arms.
func _block_cactus(o: Vector2i, i: int) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	var h := 3 + i % 3
	for y in h:
		_air_put(o.x, g + y, o.y, WOOL_GREEN)
	var ax := 1 if i % 2 == 0 else 0
	_air_put(o.x + ax, g + 1, o.y + (1 - ax), WOOL_GREEN)
	_air_put(o.x + ax * 2, g + 1, o.y + (1 - ax) * 2, WOOL_GREEN)
	_air_put(o.x + ax * 2, g + 2, o.y + (1 - ax) * 2, WOOL_GREEN)
	if h > 3:
		_air_put(o.x - ax, g + 2, o.y - (1 - ax), WOOL_GREEN)


## WILD WEST CANYON: bales of hay.
func _hay(o: Vector2i, i: int) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	_air_put(o.x, g, o.y, WOOL_YELLOW)
	_air_put(o.x + 1, g, o.y, WOOL_YELLOW)
	if i % 2 == 0:
		_air_put(o.x, g + 1, o.y, WOOL_YELLOW)
	if i % 3 == 0:
		_air_put(o.x, g, o.y + 1, WOOL_YELLOW)


## WILD WEST CANYON: a TNT barrel and its PLUNGER, 5 blocks apart on flat open ground.
func _tnt_spot(o: Vector2i, i: int) -> void:
	if o.x < 8 or o.y < 8 or o.x > sx - 9 or o.y > sz - 9:
		return
	var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][i % 4]
	var g := ground_at(o.x, o.y)
	for k in range(-1, 7):
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			var gg := ground_at(x, z)
			if absi(gg - g) > 1 or get_cell(x, gg - 1, z) in [WATER, LAVA, AIR] or locked.has(Vector3i(x, gg - 1, z)) or locked.has(Vector3i(x, g, z)):
				return
	for k in range(-1, 7):   # level the strip
		for s in range(-1, 2):
			var x := o.x + d.x * k - d.y * s
			var z := o.y + d.y * k + d.x * s
			for y in range(g, g + 5):
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			set_cell(x, g - 1, z, PLANKS if s == 0 and k >= 0 and k <= 5 else SAND)
			hmap[x + z * sx] = g
	tnt_spots.append([Vector3(o.x + 0.5, g, o.y + 0.5), Vector3(o.x + d.x * 5 + 0.5, g, o.y + d.y * 5 + 0.5)])
	keep_out.append([Vector2(o) + Vector2(d) * 2.5, 5.0])


## SPORTS PARK: a football pitch: striped grass with white lines, a goal at each end and a
## BOMB BALL on the centre spot (kickbomb.gd).
var pitches: Array = []        # [Vector2i: the middle of each pitch]
var bomb_spots: Array = []     # [Vector3: where a BOMB BALL waits]
var hoops := 0

func _pitch(o: Vector2i, _i: int) -> bool:
	if o.x < 10 or o.y < 8 or o.x > sx - 11 or o.y > sz - 9:
		return false
	if Rect2(arena.position - Vector2(10, 8), arena.size + Vector2(20, 16)).has_point(Vector2(o)):
		return false
	var g := ground_at(o.x, o.y)
	for dx in range(-7, 8):
		for dz in range(-4, 5):
			var gg := ground_at(o.x + dx, o.y + dz)
			if absi(gg - g) > 1 or get_cell(o.x + dx, gg - 1, o.y + dz) in [WATER, LAVA, AIR]:
				return false   # too bumpy (or wet) here
	for dx in range(-7, 8):
		for dz in range(-4, 5):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(g, g + 6):   # level it: fill dips, clear bumps
				if get_cell(x, y, z) != AIR and not locked.has(Vector3i(x, y, z)):
					set_cell(x, y, z, AIR)
			var line := absi(dx) == 7 or absi(dz) == 4 or dx == 0
			set_cell(x, g - 1, z, WOOL_WHITE if line else (WOOL_GREEN if posmod(floori((dx + 7) / 2.0), 2) == 0 else GRASS))
			hmap[x + z * sx] = g
	for sd in [-1, 1]:   # the goals: white posts and a bar
		for dz in range(-2, 3):
			for y in 3:
				if absi(dz) == 2 or y == 2:
					_air_put(o.x + sd * 7, g + y, o.y + dz, WOOL_WHITE)
	pitches.append(o)
	bomb_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 9.0])
	return true


## SPORTS PARK: a basketball hoop: a pole, a white board and a red ring.
func _hoop(o: Vector2i, i: int) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		_air_put(o.x, g + y, o.y, IRON_BLOCK)
	for dz in range(-1, 2):
		for y in [4, 5]:
			_air_put(o.x, g + y, o.y + dz, WOOL_WHITE)
	var sd := 1 if i % 2 == 0 else -1
	_air_put(o.x + sd, g + 4, o.y, WOOL_RED)
	hoops += 1


## SPORTS PARK: a little stand of seats in three rising rows.
func _stands(o: Vector2i, i: int) -> void:
	if o.x < 6 or o.y < 6 or o.x > sx - 7 or o.y > sz - 7:
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 4):
		if absi(ground_at(o.x + dx, o.y) - g) > 1:
			return
	var seat: int = [WOOL_RED, WOOL_BLUE, WOOL_YELLOW][i % 3]
	for row in 3:
		for dx in range(-3, 4):
			for y in row + 1:
				_air_put(o.x + dx, g + y, o.y + row, seat if y == row else PLANKS)


## SPORTS PARK: the winners' podium (gold in the middle).
func _podium(o: Vector2i) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	for y in 3:
		_air_put(o.x, g + y, o.y, GOLD_BLOCK)
	for y in 2:
		_air_put(o.x - 1, g + y, o.y, IRON_BLOCK)
	_air_put(o.x + 1, g, o.y, BRICK)


## SPORTS PARK: a BOMB BALL out in the open, on a white spot.
func _bomb_spot(o: Vector2i) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g or get_cell(o.x + dx, g, o.y + dz) != AIR:
				return
	if get_cell(o.x, g - 1, o.y) in [WATER, LAVA, AIR]:
		return
	set_cell(o.x, g - 1, o.y, WOOL_WHITE)
	bomb_spots.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 3.0])


## BIG TOP CIRCUS: a round striped tent with a pointed roof, a doorway and a gem inside.
const TENT_STRIPES := [[WOOL_RED, WOOL_WHITE], [WOOL_BLUE, WOOL_YELLOW], [WOOL_GREEN, WOOL_WHITE]]
var tents: Array = []          # [Vector2i: the middle of each tent]
## TRAMPOLINES: a 3x3 blue pad with a white middle, set into the ground. Stand on one and
## BOING: you fly TRAMP_V up (main.gd `tramp_check`). STILT KRAG's castle has 4 more.
const TRAMP_R := 1.5
const TRAMP_V := 21.0
var trampolines: Array = []    # [Vector3: the middle of each one, at ground height]

func _circus_tent(o: Vector2i, i: int) -> bool:
	if o.x < 9 or o.y < 9 or o.x > sx - 10 or o.y > sz - 10:
		return false
	if Rect2(arena.position - Vector2(9, 9), arena.size + Vector2(18, 18)).has_point(Vector2(o)):
		return false   # not up against the castle (its gate, the painting on its wall)
	var g := ground_at(o.x, o.y)
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 2:
				return false   # too bumpy here
	var cols: Array = TENT_STRIPES[i % TENT_STRIPES.size()]
	for dx in range(-5, 6):
		for dz in range(-5, 6):
			var r := Vector2(dx, dz).length()
			if r > 5.4:
				continue
			var x := o.x + dx
			var z := o.y + dz
			for y in range(ground_at(x, z), g):   # a level floor
				_air_put(x, y, z, PLANKS)
			var stripe: int = cols[posmod(floori(atan2(dz, dx) / TAU * 16.0), 2)]
			if r > 4.4:   # the wall
				for y in 4:
					if dz > 0 and absi(dx) <= 1 and y < 3:
						continue   # the doorway
					_air_put(x, g + y, z, stripe)
			for k in 5:   # the roof: rings that get smaller
				var rr := 5.4 - k * 1.1
				if r <= rr and r > rr - 1.1:
					_air_put(x, g + 4 + k, z, stripe)
	_air_put(o.x, g + 9, o.y, GOLD_BLOCK)
	_air_put(o.x, g + 3, o.y, LANTERN)
	_air_put(o.x - 2, g, o.y - 2, AMETHYST if i % 2 == 0 else GOLD)
	tents.append(o)
	keep_out.append([Vector2(o), 8.0])
	return true


func _trampoline(o: Vector2i) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			if ground_at(o.x + dx, o.y + dz) != g:
				return   # only on flat ground
			for y in range(g, g + 9):
				if get_cell(o.x + dx, y, o.y + dz) != AIR:
					return   # ... with open sky above
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			set_cell(o.x + dx, g - 1, o.y + dz, WOOL_WHITE if dx == 0 and dz == 0 else WOOL_BLUE)
	trampolines.append(Vector3(o.x + 0.5, g, o.y + 0.5))
	keep_out.append([Vector2(o), 3.0])


## Which trampoline this spot is on (-1: none).
func tramp_at(p: Vector3) -> int:
	for i in trampolines.size():
		var t: Vector3 = trampolines[i]
		if absf(p.x - t.x) <= TRAMP_R and absf(p.z - t.z) <= TRAMP_R and absf(p.y - t.y) < 0.6:
			return i
	return -1


## BIG TOP CIRCUS: a giant striped ball.
func _giant_ball(o: Vector2i, i: int) -> void:
	if o.x < 5 or o.y < 5 or o.x > sx - 6 or o.y > sz - 6:
		return
	var g := ground_at(o.x, o.y)
	var cols: Array = TENT_STRIPES[(i + 1) % TENT_STRIPES.size()]
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				if Vector3(dx, dy, dz).length() <= 2.3:
					_air_put(o.x + dx, g + 2 + dy, o.y + dz, GOLD_BLOCK if dy == 0 else cols[posmod(dx + dz, 2)])


## BIG TOP CIRCUS: a tall pole with a string of coloured flags.
func _flag_pole(o: Vector2i, i: int) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	var hgt := 6 + i % 3
	for y in hgt:
		_air_put(o.x, g + y, o.y, PLANKS)
	_air_put(o.x, g + hgt, o.y, LANTERN)
	for k in range(1, 4):
		_air_put(o.x + k, g + hgt - k, o.y, [WOOL_RED, WOOL_YELLOW, WOOL_BLUE, WOOL_GREEN][(i + k) % 4])


## DISCO PARK: a square dance floor of coloured tiles set into the ground.
const DISCO_COLORS := [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE]
var dance_floors: Array = []   # [Vector2i: the middle of each one]
var speakers := 0

func _dance_floor(o: Vector2i, i: int) -> void:
	if o.x < 6 or o.y < 6 or o.x > sx - 7 or o.y > sz - 7:
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-3, 3):
		for dz in range(-3, 3):
			if ground_at(o.x + dx, o.y + dz) != g:
				return   # only on flat ground
	for dx in range(-3, 3):
		for dz in range(-3, 3):
			var c: int = DISCO_COLORS[(floori((dx + 3) / 2.0) + floori((dz + 3) / 2.0) * 2 + i) % 4]
			set_cell(o.x + dx, g - 1, o.y + dz, c)
	dance_floors.append(o)


## DISCO PARK: a giant loudspeaker: a black box with two glowing cones.
func _speaker(o: Vector2i, i: int) -> void:
	if o.x < 5 or o.y < 5 or o.x > sx - 6 or o.y > sz - 6:
		return
	var g := ground_at(o.x, o.y)
	var hgt := 4 + i % 2 * 2
	for dx in 3:
		for dz in 2:
			for y in hgt:
				var cone := dx == 1 and (y == 1 or y == hgt - 2)
				_air_put(o.x + dx, g + y, o.y + dz, LANTERN if cone else WOOL_BLACK)
	speakers += 1


## DISCO PARK: a tall thin tower of coloured lights with a gold ball on top.
func _disco_tower(o: Vector2i, i: int) -> void:
	if o.x < 0:
		return
	var g := ground_at(o.x, o.y)
	var hgt := 5 + i % 3
	for y in hgt:
		_air_put(o.x, g + y, o.y, DISCO_COLORS[(y + i) % 4] if y % 2 == 0 else LANTERN)
	_air_put(o.x, g + hgt, o.y, GOLD_BLOCK)


## DISCO PARK: a row of giant piano keys (white, with raised black ones) to hop along.
func _piano(o: Vector2i, i: int) -> void:
	if o.x < 9 or o.y < 5 or o.x > sx - 10 or o.y > sz - 6:
		return
	var g := ground_at(o.x, o.y)
	for dx in range(-6, 7):
		if absi(ground_at(o.x + dx, o.y) - g) > 1:
			return
	for dx in range(-6, 7):
		for dz in 3:
			var gg := ground_at(o.x + dx, o.y + dz)
			if get_cell(o.x + dx, gg, o.y + dz) == AIR:
				set_cell(o.x + dx, gg - 1, o.y + dz, WOOL_WHITE)
		if posmod(dx, 2) == 1 and posmod(dx, 7) != 5:
			_air_put(o.x + dx, ground_at(o.x + dx, o.y + 2), o.y + 2, WOOL_BLACK)


## SPOOKY HOLLOW: a gravestone (a stone slab, some with a cross on top).
var graves := 0
var haunted: Array = []   # [Vector2i: where each haunted house stands]

func _grave(o: Vector2i, i: int) -> void:
	if o.x < 0:
		return
	var g := ground_at(o.x, o.y)
	_air_put(o.x, g, o.y, STONE_BRICK)
	_air_put(o.x, g + 1, o.y, STONE)
	if i % 3 == 0 and o.x > 3 and o.x < sx - 4:   # a cross
		_air_put(o.x, g + 2, o.y, STONE)
		_air_put(o.x - 1, g + 1, o.y, STONE)
		_air_put(o.x + 1, g + 1, o.y, STONE)
	graves += 1


## SPOOKY HOLLOW: a bare black tree with crooked branches.
func _bare_tree(o: Vector2i, i: int) -> void:
	if o.x < 5 or o.y < 5 or o.x > sx - 6 or o.y > sz - 6:
		return
	var g := ground_at(o.x, o.y)
	var hgt := 4 + i % 3
	for y in hgt:
		_air_put(o.x, g + y, o.y, LOG)
	for k in 4:
		var d: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)][k]
		if (i + k) % 3 == 0:
			continue
		var y := g + hgt - 1 - (k % 2)
		_air_put(o.x + d.x, y, o.y + d.y, LOG)
		_air_put(o.x + d.x * 2, y + 1, o.y + d.y * 2, LOG)


## SPOOKY HOLLOW: a crooked haunted house: dark walls, lit windows, a pointed roof you can
## climb, an open door and a lantern (and a gem) inside.
func _haunted_house(o: Vector2i, i: int) -> bool:
	if o.x < 9 or o.y < 9 or o.x > sx - 10 or o.y > sz - 10:
		return false
	var g := ground_at(o.x, o.y)
	for dx in range(-4, 5):
		for dz in range(-3, 4):
			if absi(ground_at(o.x + dx, o.y + dz) - g) > 2:
				return false   # too bumpy here
	var hgt := 5 + i % 2
	for dx in range(-4, 5):
		for dz in range(-3, 4):
			var x := o.x + dx
			var z := o.y + dz
			for y in range(ground_at(x, z), g):   # a level floor
				_air_put(x, y, z, STONE_BRICK)
			var wall := absi(dx) == 4 or absi(dz) == 3
			for y in hgt:
				if not wall:
					continue
				var door := dz == 3 and absi(dx) <= 0 and y < 3
				var win := y in [2, 3] and ((absi(dz) == 3 and absi(dx) == 2) or (absi(dx) == 4 and dz == 0))
				if door:
					continue
				_air_put(x, g + y, z, LANTERN if (win and (dx + i) % 2 == 0) else (WINDOW if win else (WOOL_BLACK if (y + dx + dz) % 5 else PLANKS)))
	for r in 5:   # the pointed roof
		for dx in range(-4 + r, 5 - r):
			for dz in range(-3, 4):
				if dx == -4 + r or dx == 4 - r or absi(dz) == 3:
					_air_put(o.x + dx, g + hgt + r, o.y + dz, WOOL_BLACK if absi(dz) < 3 else PLANKS)
	for y in range(g, g + 3):   # the doorway is always open, even where the ground was a bit higher
		set_cell(o.x, y, o.y + 3, AIR)
	hmap[o.x + (o.y + 3) * sx] = g
	_air_put(o.x, g + 3, o.y, LANTERN)   # (hangs in the middle of the room)
	_air_put(o.x - 2, g, o.y - 1, AMETHYST if i % 2 == 0 else GOLD)
	haunted.append(o)
	keep_out.append([Vector2(o), 7.0])
	return true


## DINO VALLEY: the rib cage of a giant dinosaur (4 white arches you can walk under, a spine
## along the top and a skull at one end).
var bones: Array = []   # [Vector2i: where each skeleton lies]

func _air_put(x: int, y: int, z: int, t: int) -> void:
	if inside(x, y, z) and get_cell(x, y, z) == AIR:
		set_cell(x, y, z, t)


func _dino_bones(o: Vector2i, i: int) -> bool:
	if o.x < 9 or o.y < 9 or o.x > sx - 10 or o.y > sz - 10:
		return false
	for b: Vector2i in bones:
		if absi(b.x - o.x) < 14 and absi(b.y - o.y) < 14:
			return false
	var g := ground_at(o.x, o.y)
	for d in range(-5, 6):
		for s in range(-2, 3):
			var gg := ground_at(o.x + (d if i % 2 == 0 else s), o.y + (s if i % 2 == 0 else d))
			if absi(gg - g) > 2:
				return false   # too bumpy here
	for d in range(-4, 5):
		var rib := d % 2 == 0 and d < 4
		for s in range(-2, 3):
			var x := o.x + (d if i % 2 == 0 else s)
			var z := o.y + (s if i % 2 == 0 else d)
			if s == 0 and d <= 4:
				_air_put(x, g + 4, z, WOOL_WHITE)   # the spine
			if rib:
				if absi(s) == 2:
					for y in range(ground_at(x, z), g + 3):
						_air_put(x, y, z, WOOL_WHITE)
				elif absi(s) == 1:
					_air_put(x, g + 3, z, WOOL_WHITE)
	# the skull: a 3 x 3 x 3 block with two dark eyes, on the +d end
	for a in range(5, 8):
		for s in range(-1, 2):
			for y in range(2, 5):
				var x := o.x + (a if i % 2 == 0 else s)
				var z := o.y + (s if i % 2 == 0 else a)
				var eye := a == 6 and absi(s) == 1 and y == 3
				_air_put(x, g + y, z, WOOL_BLACK if eye else WOOL_WHITE)
	bones.append(o)
	return true


## DINO VALLEY: a giant spotted egg standing on the grass.
func _dino_egg(o: Vector2i, i: int) -> void:
	if o.x < 4 or o.y < 4 or o.x > sx - 5 or o.y > sz - 5:
		return
	var g := ground_at(o.x, o.y)
	var spot: int = [WOOL_GREEN, WOOL_YELLOW, WOOL_BLUE][i % 3]
	for y in 4:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if (y == 0 or y == 3) and absi(dx) + absi(dz) == 2:
					continue   # rounded top and bottom
				_air_put(o.x + dx, g + y, o.y + dz, spot if (dx + dz * 2 + y * 3 + i) % 4 == 0 else WOOL_WHITE)


## DINO VALLEY: a little volcano, lava bubbling in the top (don't touch!).
func _mini_volcano(o: Vector2i) -> void:
	if o.x < 7 or o.y < 7 or o.x > sx - 8 or o.y > sz - 8:
		return
	var g := ground_at(o.x, o.y)
	for y in 4:
		var r := 4 - y
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if dx * dx + dz * dz <= r * r + 1:
					_air_put(o.x + dx, g + y, o.y + dz, LAVA if (y == 3 and absi(dx) + absi(dz) <= 1) else BASALT)


## PIRATE COVE: a wooden ship in the shallow sea: a deck to walk on (the bow is a little
## staircase), a rail, a mast with a white sail and a black flag, and gold on the back deck.
var ships: Array = []   # [Vector3i: the middle of each deck]

func _pirate_ship(i: int) -> void:
	for tries in 300:
		var cx := rng.randi_range(9, sx - 10)
		var cz := rng.randi_range(5, sz - 6)
		if Rect2(arena.position - Vector2(10, 7), arena.size + Vector2(20, 14)).has_point(Vector2(cx, cz)):
			continue
		var ok := true
		for k in keep_out:
			if Vector2(cx, cz).distance_to(k[0]) < k[1] + 4.0:
				ok = false
		for s: Vector3i in ships:
			if absi(s.x - cx) < 18 and absi(s.z - cz) < 9:
				ok = false
		if not ok:
			continue
		var wet := 0
		for dx in range(-8, 9):
			for dz in range(-4, 5):
				var g := ground_at(cx + dx, cz + dz)
				if g > 6 or get_cell(cx + dx, g, cz + dz) != AIR:
					ok = false
				elif get_cell(cx + dx, g - 1, cz + dz) == WATER:
					wet += 1
		if not ok or wet < (60 if tries < 100 else 36):
			continue
		var dir := 1 if i % 2 == 0 else -1   # which way the bow points
		var y0 := 4
		for dx in range(-6, 7):
			var hw := 2 if absi(dx) <= 4 else (1 if absi(dx) == 5 else 0)
			var bow := dx * dir
			for dz in range(-hw, hw + 1):
				var x := cx + dx
				var z := cz + dz
				for y in range(ground_at(x, z), y0 + 1):
					set_cell(x, y, z, PLANKS)   # the hull, down to the sea floor
				if bow <= 5:
					set_cell(x, y0 + 1, z, PLANKS)   # the deck (the bow tip is one lower: a step up)
				if bow <= -4:
					set_cell(x, y0 + 2, z, PLANKS)   # the raised back deck
				elif bow <= 4 and absi(dz) == hw and dx % 2 == 0:
					set_cell(x, y0 + 2, z, LOG)   # rail posts
		for y in range(y0 + 2, y0 + 11):
			set_cell(cx, y, cz, LOG)   # the mast
		for dz in range(-2, 3):
			for y in range(y0 + 5, y0 + 10):
				if absi(dz) < 2 or (y > y0 + 5 and y < y0 + 9):
					set_cell(cx + dir, y, cz + dz, WOOL_WHITE)   # the sail
		set_cell(cx - dir, y0 + 10, cz, WOOL_BLACK)   # the pirate flag
		set_cell(cx - dir * 2, y0 + 10, cz, WOOL_BLACK)
		set_cell(cx - dir * 5, y0 + 3, cz, GOLD_BLOCK if i % 3 == 0 else GOLD)   # treasure on the back deck
		set_cell(cx - dir * 5, y0 + 3, cz + 1, LANTERN)
		ships.append(Vector3i(cx, y0 + 2, cz))
		return


## THE BIG CITY: a tower block with rows of windows (some lit), a flat roof you can stand on
## with a rim, and sometimes an antenna with a light on top.
func _skyscraper(o: Vector2i, i: int) -> void:
	var r := 2 + i % 2   # 5 x 5 or 7 x 7
	if o.x < r + 3 or o.y < r + 3 or o.x > sx - r - 4 or o.y > sz - r - 4:
		return
	var g := 99
	var g_hi := 0
	for dx in range(-r - 1, r + 2):   # (one block of room all round)
		for dz in range(-r - 1, r + 2):
			var gg := ground_at(o.x + dx, o.y + dz)
			if get_cell(o.x + dx, gg, o.y + dz) != AIR or not get_cell(o.x + dx, gg - 1, o.y + dz) in [ROAD, STONE]:
				return   # something's there already (a path, a pillar, a tree, a pond)
			g = mini(g, gg)
			g_hi = maxi(g_hi, gg)
	if g_hi - g > 1:
		return   # not on a slope or over a ledge
	var hgt := mini(rng.randi_range(8, 17), sy - g - 6)
	skyscrapers += 1
	var wall: int = [STONE_BRICK, IRON_BLOCK, BRICK, WOOL_BLUE, STONE][i % 5]
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var edge := absi(dx) == r or absi(dz) == r
			for y in hgt:
				if not edge and y < hgt - 1:
					continue   # hollow inside (a solid roof)
				var t := wall
				if edge and y % 3 == 1 and y < hgt - 1 and (dx + dz + r * 2) % 2 == 1 and absi(dx) != absi(dz):
					t = LANTERN if rng.randf() < 0.45 else WINDOW
				set_cell(o.x + dx, g + y, o.y + dz, t)
			if edge and (dx + dz) % 2 == 0:
				set_cell(o.x + dx, g + hgt, o.y + dz, wall)   # a rim round the roof
	if i % 3 == 0:
		for y in 3:
			set_cell(o.x, g + hgt + y, o.y, WOOL_BLACK)
		set_cell(o.x, g + hgt + 3, o.y, RUBY if i % 2 == 0 else LANTERN)


func _block_mushroom(o: Vector2i, cap: int) -> void:
	if o.x < 3 or o.y < 3 or o.x > sx - 4 or o.y > sz - 4:
		return
	var g := ground_at(o.x, o.y)
	var h := rng.randi_range(3, 5)
	for y in h:
		set_cell(o.x, g + y, o.y, WOOL_WHITE)
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			if absi(dx) == 2 and absi(dz) == 2:
				continue
			set_cell(o.x + dx, g + h, o.y + dz, cap)
	set_cell(o.x, g + h + 1, o.y, cap)


## A lollipop tree: a white stick with a big round candy on top.
func _lollipop(x: int, z: int, g: int) -> void:
	var h := rng.randi_range(3, 5)
	for y in h:
		set_cell(x, g + y, z, WOOL_WHITE)
	var col: int = [WOOL_RED, WOOL_YELLOW, WOOL_GREEN, WOOL_BLUE, CANDY_CANE][rng.randi() % 5]
	var top := g + h + 1
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			set_cell(x + dx, top + dy, z, col if (dx + dy) % 2 == 0 else (WOOL_WHITE if col != CANDY_CANE else WOOL_RED))


## A spooky dead tree: a bare trunk with crooked branches.
func _dead_tree(x: int, z: int, base: int) -> void:
	var h := rng.randi_range(4, 6)
	for y in range(base, base + h):
		cells[idx(x, y, z)] = LOG
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if rng.randf() < 0.6:
			var y := base + h - rng.randi_range(1, 2)
			for k in range(1, 3):
				var c := Vector3i(x + d.x * k, y + k - 1, z + d.y * k)
				if inside(c.x, c.y, c.z) and cells[idx(c.x, c.y, c.z)] == AIR:
					cells[idx(c.x, c.y, c.z)] = LOG


## A decoration standing in the world (a 3D toy, or its paper picture).
func _decor_prop(id: String, pos: Vector3, r := 0) -> Node3D:
	if Look.toy:
		var m := Decor.model(id)
		m.position = pos
		m.rotation.y = r * PI / 2
		add_child(m)
		return m
	return paper("decor_" + id, pos, 1.0)


## A random spot on open ground away from the challenges and the castle (or -1, -1).
func _free_spot(keep: float) -> Vector2i:
	for tries in 60:
		var x := rng.randi_range(3, sx - 4)
		var z := rng.randi_range(3, sz - 4)
		if _spot_ok(x, z, keep):
			return Vector2i(x, z)
	return Vector2i(-1, -1)


func _spot_ok(x: int, z: int, keep: float) -> bool:
	if Rect2(arena.position - Vector2(5, 5), arena.size + Vector2(10, 10)).has_point(Vector2(x, z)):
		return false
	for k in keep_out:
		if Vector2(x, z).distance_to(k[0]) < k[1] + keep * 0.3:
			return false
	var g := ground_at(x, z)
	return g > 0 and get_cell(x, g, z) == AIR and get_cell(x, g + 1, z) == AIR and get_cell(x, g + 2, z) == AIR \
			and not get_cell(x, g - 1, z) in [LAVA, WATER]


## The worlds have 8 layouts, so random tries can miss the free ground: this walks the whole map,
## in a shuffled order, and calls place(spot, i) on every free spot until enough() says stop.
func _fill_spots(keep: float, enough: Callable, place: Callable) -> void:
	var spots: Array[Vector2i] = []
	for z in range(4, sz - 4, 2):
		for x in range(4, sx - 4, 2):
			spots.append(Vector2i(x, z))
	for k in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var t := spots[k]
		spots[k] = spots[j]
		spots[j] = t
	var i := 0
	for o in spots:
		if enough.call():
			return
		if _spot_ok(o.x, o.y, keep):
			place.call(o, i)
			i += 1


## Krag Jr.'s castle: tall stone walls (can't be mined), a gold gate in the front.
func _castle(theme: int) -> void:
	var x0 := int(arena.position.x)
	var x1 := int(arena.end.x)
	var z0 := int(arena.position.y)
	var z1 := int(arena.end.y)
	var top := arena_y + 6
	var mid := (x0 + x1) / 2
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			var wall := x == x0 or x == x1 or z == z0 or z == z1
			for y in range(1, top + 1 if wall else arena_y):
				var c := Vector3i(x, y, z)
				if wall:
					var t := STONE_BRICK
					if z == z1 and absi(x - mid) <= 1 and y >= arena_y and y < arena_y + 4:
						t = GOLD_BLOCK
						gate.append(c)
					elif y == top and (x + z) % 2 == 0:
						t = AIR   # battlements
					if t != AIR:
						cells[idx(x, y, z)] = t
						locked[c] = true
				elif y == arena_y - 1:
					cells[idx(x, y, z)] = STONE_BRICK if (x + z) % 2 == 0 else theme
					locked[c] = true
	flag_pos = Vector3(mid + 0.5, arena_y, z0 + 4.5)
	spawns.append({"kind": "kragjr", "pos": Vector3(mid + 0.5, arena_y + 4.5, (z0 + z1) * 0.5)})
	signs.append([Vector3(mid + 3.5, arena_y, z1 + 1.6), "KRAG JR.'S CASTLE\n5 STARS open\nthe gold gate!"])


func _camp(c: Vector2i, foe2: String) -> void:
	var g := ground_at(c.x, c.y)
	for i in 5:
		var a := TAU * i / 5.0
		var p := Vector3(c.x + 0.5 + cos(a) * 4.0, g + 0.01, c.y + 0.5 + sin(a) * 4.0)
		spawns.append({"kind": ["grumbler", foe2, "grumbler", "skelly", foe2][i], "pos": p, "camp": true})
	objectives.append({"id": "camp", "name": "BAD GUY CAMP", "hint": "Beat all 5 bad guys at the camp!",
		"pos": Vector3(c.x + 0.5, g + 0.9, c.y + 0.5)})


## A tower with stairs going round it; the star is on the top.
func _tower(c: Vector2i, theme: int) -> void:
	var g := ground_at(c.x, c.y)
	var ring := []
	for i in 4:
		ring.append(Vector2i(-2 + i, -2))
	for i in 4:
		ring.append(Vector2i(2, -2 + i))
	for i in 4:
		ring.append(Vector2i(2 - i, 2))
	for i in 4:
		ring.append(Vector2i(-2, 2 - i))
	var height := ring.size() + 1
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for y in range(g, g + height):
				set_cell(c.x + dx, y, c.y + dz, STONE_BRICK if (y - g) % 4 else theme)
	for i in ring.size():
		var r: Vector2i = ring[i]
		set_cell(c.x + r.x, g + i, c.y + r.y, theme if i % 2 else STONE_BRICK)
		tower_tops.append(Vector3(c.x + r.x + 0.5, g + i + 1, c.y + r.y + 0.5))
	tower_tops.append(Vector3(c.x + 0.5, g + height, c.y + 0.5))
	set_cell(c.x, g + height + 3, c.y, MYSTERY)
	objectives.append({"id": "tower", "name": "TALL TOWER", "hint": "Climb the stairs round the tower!",
		"pos": Vector3(c.x + 0.5, g + height + 0.9, c.y + 0.5)})


## The tower stands in a little fortress: a wall with battlements and a gateway facing the start.
func _fortress(c: Vector2i) -> void:
	var g := ground_at(c.x, c.y)
	for k in range(-5, 6):
		for e in [Vector2i(k, -5), Vector2i(k, 5), Vector2i(-5, k), Vector2i(5, k)]:
			if e.y == 5 and absi(e.x) <= 1:
				continue   # the gateway (south, towards the start)
			for y in range(g, g + 3):
				set_cell(c.x + e.x, y, c.y + e.y, STONE_BRICK)
			if (e.x + e.y) % 2 == 0:
				set_cell(c.x + e.x, g + 3, c.y + e.y, STONE_BRICK)


## A hill with a tunnel; the end is blocked with rock: dig through with Blocky!
func _cave(c: Vector2i) -> void:
	var g := 6
	for z in range(c.y - 2, c.y + 12):
		for x in range(c.x, c.x + 2):
			for y in range(g, g + 3):
				set_cell(x, y, z, AIR)
	for z in range(c.y - 4, c.y + 1):
		for x in range(c.x - 2, c.x + 4):
			for y in range(g, g + 4):
				set_cell(x, y, z, AIR)
	for x in range(c.x, c.x + 2):   # the rock plug
		for y in range(g, g + 3):
			set_cell(x, y, c.y + 2, [STONE, IRON, STONE][y - g])
			set_cell(x, y, c.y + 3, [STONE, GOLD, STONE][y - g])
	for p in [Vector3i(c.x - 3, g + 1, c.y - 2), Vector3i(c.x + 4, g + 1, c.y - 3), Vector3i(c.x, g + 4, c.y - 2)]:
		set_cell(p.x, p.y, p.z, DIAMOND)
	objectives.append({"id": "cave", "name": "SECRET CAVE", "hint": "Dig through the rock with Blocky!",
		"pos": Vector3(c.x + 1.0, g + 0.9, c.y - 2.0)})


## Floating platforms going up and up to a little island in the sky.
func _sky_steps(c: Vector2i, theme: int) -> void:
	var g := ground_at(c.x, c.y)
	var p := Vector2i(c.x - 2, c.y + 6)
	var y := g + 1
	# each step is 2 blocks higher with a 1-block gap: an easy jump for Rocco
	var hops := [Vector2i(3, 0), Vector2i(0, -3), Vector2i(-3, 0), Vector2i(0, -3), Vector2i(3, 0), Vector2i(0, -3), Vector2i(-3, 0)]
	for hop in hops:
		for dx in 2:
			for dz in 2:
				set_cell(p.x + dx, y, p.y + dz, theme)
		step_tops.append(Vector3(p.x + 1.0, y + 1, p.y + 1.0))
		p += hop
		y += 2
	for dx in range(-2, 2):   # the island (kept out from over the last steps, so no head bumps)
		for dz in range(-1, 3):
			set_cell(p.x + dx, y, p.y + dz, theme)
	step_tops.append(Vector3(p.x, y + 1, p.y + 1.0))
	objectives.append({"id": "sky", "name": "SKY STEPS", "hint": "Jump up the floating steps! Rocco's double jump helps!",
		"pos": Vector3(p.x, y + 1.9, p.y + 1.0)})


func _hgt(a: int, b: int, h: int) -> void:
	for x in range(a, b + 1):
		heights[x] = h


func _row(x: int, y: int, t: int, z0: int, z1: int) -> void:
	for z in range(z0, z1 + 1):
		set_cell(x, y, z, t)


func _ore(x: int, y: int) -> int:
	var rich := x >= 62 and x <= 73
	var r := rng.randf()
	if r < (0.05 if rich else 0.012):
		return DIAMOND
	if r < (0.14 if rich else 0.03):
		return GOLD
	if r < (0.3 if rich else 0.07):
		return IRON
	return STONE


# ------------------------------------------------------------------ drawing the blocks
func _cube_mesh(t: int, top_only := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aw := 72.0 * ATLAS_COLS
	var ah := 72.0 * ceili(float(ATLAS_TILES) / ATLAS_COLS)
	# [normal, 4 corners (counter-clockwise seen from outside), face slot]
	var faces := [
		[Vector3.UP, [Vector3(0, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, 0), Vector3(0, 1, 0)], 0],
		[Vector3.DOWN, [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)], 2],
		[Vector3.BACK, [Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1)], 1],
		[Vector3.FORWARD, [Vector3(1, 0, 0), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 1, 0)], 1],
		[Vector3.RIGHT, [Vector3(1, 0, 1), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(1, 1, 1)], 1],
		[Vector3.LEFT, [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(0, 1, 0)], 1],
	]
	for f in faces:
		if top_only and f[0] != Vector3.UP:
			continue   # flat ground only ever shows its top: 2 triangles instead of 12
		var tile: int = FACES[t][f[2]]
		var tx := tile % ATLAS_COLS
		var ty := tile / ATLAS_COLS
		var u0 := (tx * 72 + 4.5) / aw
		var u1 := (tx * 72 + 67.5) / aw
		var v0 := (ty * 72 + 4.5) / ah
		var v1 := (ty * 72 + 67.5) / ah
		# corners go bottom-left, bottom-right, top-right, top-left (top face: front-left first)
		var uvs := [Vector2(u0, v1), Vector2(u1, v1), Vector2(u1, v0), Vector2(u0, v0)]
		var shade := 1.0
		if f[0] == Vector3.DOWN:
			shade = 0.6
		elif f[0] != Vector3.UP:
			shade = 0.86
		var c: Array = f[1]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_color(Color(shade, shade, shade))
			st.set_normal(f[0])
			st.set_uv(uvs[i])
			st.add_vertex(c[i])
	return st.commit()


func _build_mesh_nodes() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://art/atlas.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	_meshes.clear()
	_mats.clear()
	for t in BLOCK_TYPES:
		_meshes.append([_cube_mesh(t), _cube_mesh(t, true)] if t != AIR else [null, null])
		var m: StandardMaterial3D = mat
		if t == LAVA or t == LANTERN:   # lava and lanterns glow
			m = mat.duplicate()
			m.emission_enabled = true
			m.emission_texture = mat.albedo_texture
			m.emission_energy_multiplier = 0.9 if t == LAVA else 1.3
		elif t == WINDOW:   # windows light up at night (sky.gd turns the glow up)
			m = mat.duplicate()
			m.emission_enabled = true
			m.emission = Color(1.0, 0.85, 0.5)
			m.emission_energy_multiplier = 0.0
		elif t == WATER:   # water is shiny
			m = mat.duplicate()
			m.roughness = 0.15
			m.metallic_specular = 0.9
		_mats.append(m)
	if chunked:   # nodes are made when a chunk first needs that block type
		ncx = ceili(sx / float(CH))
		ncz = ceili(sz / float(CH))
		mm_nodes.resize(ncx * ncz * 2 * 2 * BLOCK_TYPES)
		return
	for t in BLOCK_TYPES:
		_new_node(t, t, false, false)


## Plain ground doesn't cast shadows (nor do flat top-only quads: nothing is under them).
## Drawing every ground block a second time into the shadow map was nearly half of what a
## phone drew at home. Trees, built blocks, heroes and bad guys still cast theirs.
const GROUND_TYPES := [GRASS, DIRT, STONE, BEDROCK, IRON, GOLD, DIAMOND, EMERALD, RUBY, AMETHYST, SAPPHIRE, SNOW, ICE, SAND, SANDSTONE,
	SWAMP_GRASS, MUD, MOON_DUST, MOON_ROCK, BASALT, FROSTING, CAKE, WATER, CLOUD, ROAD]

## One MultiMesh node for a key (see _key): its block type, top-only or full cubes.
func _new_node(key: int, t: int, top_only: bool, deep: bool) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true   # every block gets its own gentle colour (see block_color)
	if t != AIR:
		mm.mesh = _meshes[t][1 if top_only else 0]
	mmi.multimesh = mm
	mmi.material_override = _mats[t]
	if t == LAVA or t == LANTERN or deep or top_only or t in GROUND_TYPES:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	if chunked:
		mm_nodes[key] = mmi
		var ci := key / (BLOCK_TYPES * 2)
		if not chunk_nodes.has(ci):
			chunk_nodes[ci] = []
		chunk_nodes[ci].append(mmi)
	else:
		mm_nodes.append(mmi)
	return mmi


## Which MultiMesh a block goes in. Plain levels: just its type. The big home: also which
## chunk (32 x 32, deep band or not) and whether only its top shows.
func _key(c: Vector3i, t: int, top_only: bool) -> int:
	if not chunked:
		return t
	var ci := ((c.z / CH) * ncx + c.x / CH) * 2 + (0 if c.y < band_y else 1)
	return (ci * 2 + (1 if top_only else 0)) * BLOCK_TYPES + t


func _node(key: int) -> MultiMeshInstance3D:
	var n: MultiMeshInstance3D = mm_nodes[key]
	if n == null:
		var ci := key / (BLOCK_TYPES * 2)
		n = _new_node(key, key % BLOCK_TYPES, (key / BLOCK_TYPES) % 2 == 1, ci % 2 == 0)
	return n


## The big home: deep (cave) chunks are only drawn near you or when you're underground,
## so the tablet doesn't draw every cave wall in the world all the time.
func _process(dt: float) -> void:
	if not chunked or not built:
		return
	_vis_t -= dt
	if _vis_t > 0:
		return
	_vis_t = 0.25
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var under := p.y < band_y + 2
	for ci in chunk_nodes:
		if ci % 2 == 1:
			continue   # the surface band is always drawn
		var cc: int = ci / 2
		var r := Rect2((cc % ncx) * CH, (cc / ncx) * CH, CH, CH)
		var dx := maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0)
		var dz := maxf(maxf(r.position.y - p.z, p.z - r.end.y), 0.0)
		var show := under or Vector2(dx, dz).length() < 26.0
		for n in chunk_nodes[ci]:
			n.visible = show


# ------------------------------------------------------------------ colour variation
## Every block gets a slightly different colour: a tiny random brightness change, plus big
## soft colour patches across the world (yellow-green to deep-green grass, autumn trees,
## peach / pink / lavender frosting...). Multiplied into the texture by the block material.
var _tint: FastNoiseLite
var _tint2: FastNoiseLite

## [colour A, colour B] for the big patches, per block type. Instance colours can only
## darken or tint (they're capped at 1), so the textures are bright and these pull them.
const PATCHES := {
	GRASS: [Color(1.0, 0.98, 0.52), Color(0.68, 0.9, 0.96)],
	SWAMP_GRASS: [Color(1.0, 0.94, 0.82), Color(0.82, 0.9, 1.0)],
	SAND: [Color(1.0, 0.97, 0.86), Color(0.96, 0.86, 0.74)],
	SNOW: [Color(1.0, 1.0, 1.0), Color(0.86, 0.92, 1.0)],
	FROSTING: [Color(1.0, 1.0, 0.7), Color(0.82, 0.88, 1.0)],
	CLOUD: [Color(1.0, 0.92, 0.97), Color(0.9, 0.95, 1.0)],
	MOON_DUST: [Color(1.0, 0.98, 0.94), Color(0.9, 0.93, 1.0)],
	BASALT: [Color(1.0, 0.86, 0.84), Color(0.84, 0.84, 0.96)],
	DIRT: [Color(1.0, 0.96, 0.9), Color(0.88, 0.9, 0.92)],
	STONE: [Color(1.0, 0.98, 0.95), Color(0.9, 0.93, 1.0)],
}
## Leaf colours (the leaf texture is light grey; these colour it).
const LEAF_GREEN := [Color(0.28, 0.6, 0.27), Color(0.42, 0.7, 0.24)]
const LEAF_AUTUMN := [Color(0.98, 0.78, 0.22), Color(0.98, 0.52, 0.16), Color(0.86, 0.26, 0.18)]
const LEAF_CANDY := [Color(1.0, 0.6, 0.82), Color(0.78, 0.66, 1.0), Color(1.0, 0.86, 0.5)]


func block_color(c: Vector3i, t: int) -> Color:
	if _tint == null:
		_tint = FastNoiseLite.new()
		_tint.seed = hash(world) & 0xffff
		_tint.frequency = 0.045
		_tint2 = FastNoiseLite.new()
		_tint2.seed = (hash(world) >> 8) & 0xffff
		_tint2.frequency = 0.2
	var hh := (c.x * 73856093) ^ (c.y * 19349663) ^ (c.z * 83492791)
	var j := float(hh & 1023) / 1023.0
	var b := 0.92 + j * 0.08
	if t == LEAVES:
		var v := _tint2.get_noise_2d(c.x * 0.3, c.z * 0.3)   # whole trees share a colour
		var autumn: bool = world in ["meadow", "frost"] or is_home
		if autumn and v > 0.12:   # autumn trees: yellow, orange or red leaves
			return (LEAF_AUTUMN[int((v - 0.12) * 12.0) % 3] as Color) * b
		if world == "candy":   # cotton candy treetops
			return (LEAF_CANDY[int(absf(v) * 9.0) % 3] as Color) * b
		var g: Color = (LEAF_GREEN[0] as Color).lerp(LEAF_GREEN[1], (v + 1.0) * 0.5)
		if world == "jungle":
			g = g.lerp(Color(0.2, 0.55, 0.26), 0.4)
		elif world == "swamp":
			g = g.lerp(Color(0.36, 0.42, 0.3), 0.5)
		return g * b
	if PATCHES.has(t):
		var p := (_tint.get_noise_2d(c.x, c.z) + 1.0) * 0.5
		var pc: Array = PATCHES[t]
		var col: Color = (pc[0] as Color).lerp(pc[1], clampf((p - 0.5) * 2.2 + 0.5, 0.0, 1.0)) * b
		if t == GRASS and world == "jungle":
			col *= Color(0.8, 0.96, 0.8)
		return col
	return Color(b, b, b)


func _exposed(x: int, y: int, z: int) -> bool:
	return _classify(x, y, z) >= 0


## The MultiMesh key for this cell, or -1 when nothing of it shows (air or buried).
func _classify(x: int, y: int, z: int) -> int:
	if not inside(x, y, z):
		return -1
	var i := idx(x, y, z)
	var t: int = cells[i]
	if t == AIR:
		return -1
	var up := sx
	var back := sx * sy
	var up_air := y + 1 >= sy or cells[i + up] == AIR
	var side_air: bool
	if edge_solid:   # outside the grid is solid
		side_air = (x + 1 < sx and cells[i + 1] == AIR) or (x > 0 and cells[i - 1] == AIR) \
			or (z + 1 < sz and cells[i + back] == AIR) or (z > 0 and cells[i - back] == AIR)
	else:
		side_air = x == 0 or x == sx - 1 or cells[i - 1] == AIR or cells[i + 1] == AIR \
			or z + 1 >= sz or cells[i + back] == AIR or (z > 0 and cells[i - back] == AIR)
	var down_air := y > 0 and cells[i - up] == AIR
	if not (up_air or side_air or down_air):
		return -1
	return _key(Vector3i(x, y, z), t, up_air and not side_air and not down_air)


## Draws every visible block once (at the start). After that, set_cell() only
## touches the few blocks around a change, so mining never freezes the game.
## Each MultiMesh keeps spare room; slots[key] says which block is in each slot.
func rebuild() -> void:
	built = true
	slot_of.clear()
	slots.clear()
	slots.resize(mm_nodes.size())
	for k in slots.size():
		slots[k] = []
	var lists := {}
	if is_home and hmap.size() == sx * sz:
		_collect_fast(lists)
	else:
		_collect_all(lists)
	for k in mm_nodes.size():
		var pts: Array = lists.get(k, [])
		if k % BLOCK_TYPES == AIR or (pts.is_empty() and chunked):
			if mm_nodes[k] != null:
				mm_nodes[k].multimesh.visible_instance_count = 0
			continue
		var mm := _node(k).multimesh
		var t := k % BLOCK_TYPES
		mm.instance_count = pts.size() + (SPARE_CHUNK if chunked else SPARE)
		mm.buffer = _buffer(pts, t, mm.instance_count)
		for i in pts.size():
			slot_of[pts[i]] = Vector2i(k, i)
		slots[k] = pts
		mm.visible_instance_count = pts.size()


## All the transforms + colours of a MultiMesh at once (much faster than one by one).
func _buffer(pts: Array, t: int, count: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(count * 16)
	for i in count:
		var o := i * 16
		b[o] = 1.0
		b[o + 5] = 1.0
		b[o + 10] = 1.0
		if i < pts.size():
			var c: Vector3i = pts[i]
			b[o + 3] = c.x
			b[o + 7] = c.y
			b[o + 11] = c.z
			var col := block_color(c, t)
			b[o + 12] = col.r
			b[o + 13] = col.g
			b[o + 14] = col.b
			b[o + 15] = col.a
		else:
			b[o + 15] = 1.0
	return b


## Every cell, row by row (plain levels).
func _collect_all(lists: Dictionary) -> void:
	for z in sz:
		for y in sy:
			var base := idx(0, y, z)
			if cells.slice(base, base + sx).count(AIR) == sx:
				continue   # a whole row of sky: nothing to draw
			var up := sx
			var back := sx * sy
			for x in sx:
				var i := base + x
				var t: int = cells[i]
				if t == AIR:
					continue
				var k := -1
				if chunked and not edge_solid:   # (the open worlds: _classify() written out, it's every block)
					var up_air := y + 1 >= sy or cells[i + up] == AIR
					var side_air := x == 0 or x == sx - 1 or cells[i - 1] == AIR or cells[i + 1] == AIR \
						or z + 1 >= sz or cells[i + back] == AIR or (z > 0 and cells[i - back] == AIR)
					var down_air := y > 0 and cells[i - up] == AIR
					if up_air or side_air or down_air:
						var ci := ((z / CH) * ncx + x / CH) * 2 + (0 if y < band_y else 1)
						k = (ci * 2 + (1 if up_air and not side_air and not down_air else 0)) * BLOCK_TYPES + t
				elif chunked:
					k = _classify(x, y, z)
				# same test as _classify(), written out so plain levels draw quickly
				elif y + 1 >= sy or cells[i + up] == AIR or z + 1 >= sz or cells[i + back] == AIR \
						or x == 0 or x == sx - 1 or cells[i - 1] == AIR or cells[i + 1] == AIR \
						or (y > 0 and cells[i - up] == AIR) or (z > 0 and cells[i - back] == AIR):
					k = t
				if k >= 0:
					if not lists.has(k):
						lists[k] = []
					lists[k].append(Vector3i(x, y, z))


## The big home: only cells that can show. That's the top of each height-map column down
## to its lowest neighbour, plus every cell that was changed (caves, trees, buildings) and
## the cells next to it. Exact, but skips the millions of buried cells.
func _collect_fast(lists: Dictionary) -> void:
	var seen := PackedByteArray()
	seen.resize(cells.size())
	var cand := PackedInt32Array()
	var row := sx * sy
	# 1. the top of each height-map column down to its lowest neighbour
	for z in sz:
		for x in sx:
			var h := hmap[x + z * sx]
			var lo := h - 1
			if x > 0:
				lo = mini(lo, hmap[x - 1 + z * sx])
			if x + 1 < sx:
				lo = mini(lo, hmap[x + 1 + z * sx])
			if z > 0:
				lo = mini(lo, hmap[x + (z - 1) * sx])
			if z + 1 < sz:
				lo = mini(lo, hmap[x + (z + 1) * sx])
			var i := x + sx * (maxi(lo, 0) + sy * z)
			for y in range(maxi(lo, 0), mini(h, sy)):
				if seen[i] == 0:
					seen[i] = 1
					cand.append(i)
				i += sx
	# 2. every changed cell and its 6 neighbours
	for c in touched:
		var x: int = c.x
		var y: int = c.y
		var z: int = c.z
		var i := x + sx * (y + sy * z)
		for d in 7:
			var j := i
			match d:
				1:
					if x + 1 >= sx: continue
					j = i + 1
				2:
					if x < 1: continue
					j = i - 1
				3:
					if y + 1 >= sy: continue
					j = i + sx
				4:
					if y < 1: continue
					j = i - sx
				5:
					if z + 1 >= sz: continue
					j = i + row
				6:
					if z < 1: continue
					j = i - row
			if seen[j] == 0:
				seen[j] = 1
				cand.append(j)
	# 3. which of those show, and in which MultiMesh (same test as _classify, written out)
	for i in cand:
		var t: int = cells[i]
		if t == AIR:
			continue
		var x := i % sx
		var y := (i / sx) % sy
		var z := i / row
		var up_air := y + 1 >= sy or cells[i + sx] == AIR
		var side_air := (x + 1 < sx and cells[i + 1] == AIR) or (x > 0 and cells[i - 1] == AIR) \
			or (z + 1 < sz and cells[i + row] == AIR) or (z > 0 and cells[i - row] == AIR)
		var down_air := y > 0 and cells[i - sx] == AIR
		if not (up_air or side_air or down_air):
			continue
		var ci := ((z / CH) * ncx + x / CH) * 2 + (0 if y < band_y else 1)
		var k := (ci * 2 + (1 if up_air and not side_air and not down_air else 0)) * BLOCK_TYPES + t
		if not lists.has(k):
			lists[k] = []
		lists[k].append(Vector3i(x, y, z))


const SPARE := 2000


func _refresh(c: Vector3i) -> void:
	if not inside(c.x, c.y, c.z):
		return
	var k := _classify(c.x, c.y, c.z)
	if slot_of.has(c):
		var e: Vector2i = slot_of[c]
		if e.x == k:
			return
		_hide(c, e)
	if k >= 0:
		_show(c, k)


func _show(c: Vector3i, key: int) -> void:
	var arr: Array = slots[key]
	var mm := _node(key).multimesh
	if arr.size() >= mm.instance_count:
		_grow(key)   # ran out of spare room (lots of building): make room for this one only
	mm.set_instance_transform(arr.size(), Transform3D(Basis.IDENTITY, Vector3(c)))
	mm.set_instance_color(arr.size(), block_color(c, key % BLOCK_TYPES))
	slot_of[c] = Vector2i(key, arr.size())
	arr.append(c)
	mm.visible_instance_count = arr.size()


func _grow(key: int) -> void:
	var arr: Array = slots[key]
	var mm := _node(key).multimesh
	mm.instance_count = arr.size() + (SPARE_CHUNK * 4 if chunked else SPARE)
	mm.buffer = _buffer(arr, key % BLOCK_TYPES, mm.instance_count)
	mm.visible_instance_count = arr.size()


func _hide(c: Vector3i, e: Vector2i) -> void:
	var arr: Array = slots[e.x]
	var mm: MultiMesh = mm_nodes[e.x].multimesh
	var last: Vector3i = arr.back()
	if last != c:   # move the last block into the freed slot
		arr[e.y] = last
		mm.set_instance_transform(e.y, Transform3D(Basis.IDENTITY, Vector3(last)))
		mm.set_instance_color(e.y, block_color(last, e.x % BLOCK_TYPES))
		slot_of[last] = Vector2i(e.x, e.y)
	arr.pop_back()
	slot_of.erase(c)
	mm.visible_instance_count = arr.size()


# ------------------------------------------------------------------ scenery
const TOY_PROPS := ["tree_a", "tree_b", "tree_c", "bush", "flower_pink", "flower_blue", "flower_white", "cloud",
	"hill_a", "hill_b", "hill_c", "coin", "heart", "flag", "sign", "spark", "arrow", "spikeball", "dennis", "shot_water", "shot_fire",
	"pine_a", "pine_b", "snowman", "snowpile", "cactus_a", "cactus_b", "palm", "desert_rock", "hill_snow", "hill_sand", "rocket"]


## A prop standing with its bottom at pos: a 3D toy in the toy look, else a paper cutout.
func prop(tex_name: String, pos: Vector3, size: float, shadow := false, flip := false) -> Node3D:
	if Look.toy and tex_name in TOY_PROPS:
		var t := Toys.prop(tex_name, size)
		t.position = pos
		if flip:
			t.rotation.y = PI
		add_child(t)
		return t
	return paper(tex_name, pos, size, shadow, flip)


func paper(tex_name: String, pos: Vector3, size: float, shadow := false, flip := false) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load("res://art/" + tex_name + ".png")
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = false
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if shadow else SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.pixel_size = size / s.texture.get_height()
	s.position = pos + Vector3(0, size * 0.5, 0)
	s.flip_h = flip
	add_child(s)
	return s


func _scenery() -> void:
	var trees: Array = {"frost": ["pine_a", "pine_b", "pine_a", "snowman"], "dunes": ["cactus_a", "palm", "cactus_b", "palm"]}.get(world, ["tree_a", "tree_b", "tree_c"])
	var smalls: Array = {"frost": ["snowpile", "snowpile", "desert_rock"], "dunes": ["desert_rock", "cactus_b", "desert_rock"]}.get(world, ["bush", "flower_pink", "flower_blue", "flower_white", "flower_pink"])
	var hills: Array = {"frost": ["hill_snow", "hill_snow", "hill_c"], "dunes": ["hill_sand", "hill_sand", "hill_sand"]}.get(world, ["hill_a", "hill_b", "hill_c"])
	var x := 2.0
	while x < width - 2:
		var cx := int(x)
		if solid(cx, heights[cx] - 1, 1):
			var tk: String = trees[rng.randi() % trees.size()]
			prop(tk, Vector3(x, heights[cx], rng.randf_range(0.8, 2.2)), rng.randf_range(3.2, 4.4) * (0.5 if tk == "snowman" else 1.0), true, rng.randf() < 0.5)
		x += rng.randf_range(3.0, 7.0)
	x = 1.0
	while x < width - 1:
		var cx := int(x)
		if solid(cx, heights[cx] - 1, 2):
			var what: String = smalls[rng.randi() % smalls.size()]
			prop(what, Vector3(x, heights[cx], rng.randf_range(2.1, 2.9)), 0.8 if what in ["bush", "snowpile", "desert_rock"] else (1.2 if what == "cactus_b" else 0.6))
		x += rng.randf_range(1.2, 3.0)
	# far hills and clouds (they're big and far so they move slowly: parallax for free)
	var hx := -20.0
	while hx < width + 40:
		var h: String = hills[rng.randi() % hills.size()]
		var hs := prop(h, Vector3(hx, -2, rng.randf_range(-34, -22)), rng.randf_range(9, 16))
		if hs is Sprite3D:
			hs.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		hx += rng.randf_range(10, 18)
	for i in 34:
		var c := prop("cloud", Vector3(rng.randf_range(-20, width + 30), rng.randf_range(13, 20), rng.randf_range(-30, -10)), rng.randf_range(2.5, 4.5))
		if c is Sprite3D:
			c.modulate = Color(1, 1, 1, 0.95)
	for s in signs:
		_sign(s)


func _sign(s: Array) -> void:
		var board := prop("sign", s[0], 2.3)
		var label := Label3D.new()
		label.text = s[1]
		label.font_size = 34
		label.pixel_size = 0.0058
		label.outline_size = 0
		label.modulate = Color("4a2c14")
		label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		label.position = board.position + Vector3(0, 0.43, 0.03)
		if Look.toy:
			label.position = s[0] + Vector3(0, 1.36, 0.07)
			label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		label.width = 320
		label.no_depth_test = false
		add_child(label)
		var lines: int = String(s[1]).count("\n") + 1
		if lines > 3:
			label.font_size = 28
