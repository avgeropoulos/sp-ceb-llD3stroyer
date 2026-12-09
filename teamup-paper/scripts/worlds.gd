class_name Worlds
## The worlds you fly to in the rocket. Each one is a level with its own look, song,
## bad guys and a Krag Jr. fight at the end. They unlock in order.

const ORDER := ["meadow", "frost", "dunes", "swamp", "moon", "lava", "candy", "beach", "jungle", "cloud", "toys", "crystal", "wonder", "bombs", "fort", "volcano", "giant", "city", "pirate"]

const INFO := {
	"meadow": {"name": "1-1  MEADOW MINE", "short": "MEADOW MINE", "song": "meadow", "after": "",
		"sky": ["3f8fe6", "c5e6ff", "7fb2dd"], "fog": "bfe0ff", "sun": "fff1d6", "ambient": "dce8f5",
		"map": Vector3(-14, 0, -6), "top": "grass_top", "side": "grass_side", "boss_hp": 18,
		"hello": "Go, team, go!"},
	"frost": {"name": "2-1  FROSTY PEAKS", "short": "FROSTY PEAKS", "song": "snow", "after": "meadow",
		"sky": ["8fb8e8", "eef6ff", "cfe0f2"], "fog": "e8f2ff", "sun": "eef4ff", "ambient": "e6eef8",
		"map": Vector3(4, 0, -20), "top": "snow_top", "side": "snow_side", "boss_hp": 24,
		"hello": "Brr! The ice is slippery!"},
	"dunes": {"name": "3-1  SUNSET DUNES", "short": "SUNSET DUNES", "song": "desert", "after": "frost",
		"sky": ["e8704a", "ffd29a", "f2b07a"], "fog": "ffd8a8", "sun": "ffc890", "ambient": "f8dcc0",
		"map": Vector3(20, 0, -4), "top": "sand", "side": "sandstone", "boss_hp": 30,
		"hello": "Hot hot hot! Watch for scorpions!"},
	"swamp": {"name": "4-1  SPOOKY SWAMP", "short": "SPOOKY SWAMP", "song": "spooky", "after": "dunes",
		"sky": ["2a1f45", "6a4f8a", "4a3a6a"], "fog": "6a5a8c", "sun": "ece0ff", "ambient": "c4b4e8",
		"fog_begin": 20.0, "fog_end": 85.0, "fog_density": 0.75,
		"map": Vector3(18, 0, 18), "top": "swamp_top", "side": "swamp_side", "boss_hp": 36,
		"hello": "Spooky! Watch out for skeletons in the mist!"},
	"moon": {"name": "5-1  MOON BASE", "short": "MOON BASE", "song": "moon", "after": "swamp",
		"sky": ["05081a", "1c2450", "101638"], "fog": "1c2450", "sun": "ffffff", "ambient": "b8c0e0",
		"fog_begin": 60.0, "fog_end": 220.0, "fog_density": 0.3, "gravity": 0.6,
		"map": Vector3(-22, 0, 20), "top": "moon_top", "side": "moon_rock", "boss_hp": 42,
		"hello": "Low gravity! Jump super high!"},
	"lava": {"name": "6-1  LAVA LAND", "short": "LAVA LAND", "song": "krag", "after": "moon",
		"sky": ["3a0c10", "c8502a", "6a1c14"], "fog": "a8442a", "sun": "ffb27a", "ambient": "f0b8a0", "cloud": "ff9a7a",
		"fog_begin": 30.0, "fog_end": 130.0, "fog_density": 0.6,
		"map": Vector3(-34, 0, -26), "top": "basalt", "side": "basalt", "boss_hp": 48,
		"hello": "HOT! Don't touch the lava, or OUCH! you bounce!"},
	"candy": {"name": "7-1  CANDY KINGDOM", "short": "CANDY KINGDOM", "song": "silly", "after": "lava",
		"sky": ["ff9ad2", "fff0fa", "ffc8e8"], "fog": "ffe2f2", "sun": "fff4fa", "ambient": "fbe4f2", "cloud": "ffd6ec",
		"map": Vector3(-4, 0, -40), "top": "frosting_top", "side": "frosting_side", "boss_hp": 54,
		"hello": "Yum! Lollipops, gumdrops and cake hills!"},
	"beach": {"name": "8-1  BEACH BAY", "short": "BEACH BAY", "song": "cozy", "after": "candy",
		"sky": ["2a9ef0", "c8f0ff", "8ad0f0"], "fog": "c8ecff", "sun": "fff6e0", "ambient": "e0f0f8",
		"map": Vector3(36, 0, -26), "top": "sand", "side": "sandstone", "boss_hp": 60,
		"hello": "Splash! Wade in the shallow water!"},
	"jungle": {"name": "9-1  JUNGLE JAMBOREE", "short": "JUNGLE JAMBOREE", "song": "theme", "after": "beach",
		"sky": ["3aa070", "d6f5c0", "84c894"], "fog": "c4e8bc", "sun": "fff8d0", "ambient": "d4ecd0", "cloud": "e8ffe0",
		"fog_begin": 24.0, "fog_end": 110.0, "fog_density": 0.6,
		"map": Vector3(0, 0, 36), "top": "grass_top", "side": "grass_side", "boss_hp": 66,
		"hello": "Giant mushrooms and flowers everywhere!"},
	"cloud": {"name": "10-1  CLOUD CASTLE", "short": "CLOUD CASTLE", "song": "moon", "after": "jungle",
		"sky": ["5a8cf0", "fbe8ff", "c6d8ff"], "fog": "f4ecff", "sun": "fffaf2", "ambient": "fff6ff", "cloud": "fff0fa",
		"fog_begin": 60.0, "fog_end": 220.0, "fog_density": 0.3, "gravity": 0.85,
		"map": Vector3(40, 0, 10), "top": "cloud", "side": "cloud", "boss_hp": 72,
		"hello": "High in the sky! Don't fall off the clouds!"},
	"toys": {"name": "11-1  TOY BOX TOWN", "short": "TOY BOX TOWN", "song": "silly", "after": "cloud",
		"sky": ["4ab0ff", "fff6c8", "a8dcff"], "fog": "e8f6ff", "sun": "fffbe8", "ambient": "f4f0ff", "cloud": "ffffff",
		"map": Vector3(-40, 0, 6), "top": "wool_green", "side": "wool_blue", "boss_hp": 78,
		"hello": "Giant building blocks everywhere! Let's play!"},
	"crystal": {"name": "12-1  CRYSTAL CAVERNS", "short": "CRYSTAL CAVERNS", "song": "moon", "after": "toys",
		"sky": ["1a0f3a", "6a4ab8", "2e1f5e"], "fog": "4a3a8a", "sun": "e8e0ff", "ambient": "c8c0f0", "cloud": "b8a8ff",
		"fog_begin": 30.0, "fog_end": 140.0, "fog_density": 0.5,
		"map": Vector3(24, 0, 40), "top": "stone", "side": "diamond_block", "boss_hp": 84,
		"hello": "Sparkly crystals and diamonds! Dig, Blocky, dig!"},
	"wonder": {"name": "13-1  WONDER WORLD", "short": "WONDER WORLD", "song": "theme", "after": "crystal",
		"sky": ["ff6fd8", "fff2a8", "8ad8ff"], "fog": "ffe8f8", "sun": "fffbe8", "ambient": "fff0fa", "cloud": "ffe0f4",
		"map": Vector3(-14, 0, 52), "top": "grass_top", "side": "wool_yellow", "boss_hp": 96,
		"hello": "WONDER WORLD! Giant flowers, rainbows... and WONDER KING KRAG!"},
	"bombs": {"name": "14-1  BLUE BOMB BATTLEFIELD", "short": "BLUE BOMB BATTLEFIELD", "song": "meadow", "after": "wonder",
		"sky": ["3f8fff", "dff3ff", "8ec8ff"], "fog": "e0f0ff", "sun": "fffbe8", "ambient": "f0f6ff", "cloud": "ffffff",
		"map": Vector3(18, 0, 58), "top": "grass_top", "side": "wool_blue", "boss_hp": 96,
		"hello": "BLUE BOMBS everywhere! Climb the big hill... and watch out for BOOM KRAG!"},
	"fort": {"name": "15-1  STONE SLAB FORTRESS", "short": "STONE SLAB FORTRESS", "song": "krag", "after": "bombs",
		"sky": ["5f86c0", "e6edf5", "a9bdd6"], "fog": "dfe5ee", "sun": "fff4dc", "ambient": "eef1f6", "cloud": "ffffff",
		"map": Vector3(-8, 0, 76), "top": "grass_top", "side": "stone_brick", "boss_hp": 104,
		"hello": "A stone fortress full of SLABBIES! They fall flat... then pound their backs! STONE KRAG is at the top!"},
	"volcano": {"name": "16-1  BUMPO VOLCANO", "short": "BUMPO VOLCANO", "song": "krag", "after": "fort",
		"sky": ["160a24", "8a2a1a", "3a1226"], "fog": "5a2018", "sun": "ffb27a", "ambient": "eab8a8", "cloud": "ff8a6a",
		"fog_begin": 30.0, "fog_end": 130.0, "fog_density": 0.6,
		"map": Vector3(18, 0, 84), "top": "basalt", "side": "basalt", "boss_hp": 112,
		"hello": "BUMPOS shove you around! Hit them so THEY slide into the lava! BULL KRAG is in the castle!"},
	"giant": {"name": "17-1  GIANT LAND", "short": "GIANT LAND", "song": "meadow", "after": "volcano",
		"sky": ["2f9fff", "e8f8ff", "9fd8ff"], "fog": "dff4ff", "sun": "fffbe8", "ambient": "f2f8ff", "cloud": "ffffff",
		"map": Vector3(-8, 0, 94), "top": "grass_top", "side": "dirt", "boss_hp": 96,
		"hello": "Everything is HUGE here! Giant bad guys, tiny ones too... and TITAN KRAG is TOO BIG to hurt. Until he shrinks!"},
	"city": {"name": "18-1  THE BIG CITY", "short": "THE BIG CITY", "song": "moon", "after": "giant",
		"sky": ["060a24", "232a6a", "10163c"], "fog": "1c2356", "sun": "e6ecff", "ambient": "b4bef0",
		"map": Vector3(18, 0, 104), "top": "road", "side": "stone_brick", "boss_hp": 100,
		"hello": "The city at night! Climb the skyscrapers... and SHADOW KRAG hides in the dark. Switch on a SPOTLIGHT!"},
	"pirate": {"name": "19-1  PIRATE COVE", "short": "PIRATE COVE", "song": "cozy", "after": "city",
		"sky": ["2a8fe0", "8fd6ff", "d8f4ff"], "fog": "bfe8ff", "sun": "fff6d8", "ambient": "e8f4ff",
		"map": Vector3(34, 0, 112), "top": "sand", "side": "planks", "boss_hp": 100,
		"hello": "Ahoy! Pirate ships, treasure and palm islands... and CAPTAIN KRAG in his armour. Fire the CANNONS at him!"},
}

## The home island on the sky map.
const HOME_MAP := Vector3(-2, 0, 10)


static func info(id: String) -> Dictionary:
	return INFO.get(id, INFO.meadow)


## A world is open once the one before it is cleared (the first one is always open).
static func unlocked(id: String, cleared_w: Dictionary) -> bool:
	var after: String = info(id).after
	return after == "" or int(cleared_w.get(after, 0)) > 0
