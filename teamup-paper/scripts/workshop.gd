class_name Workshop
## The WORKSHOP at home: spend the ores and gems you dig up on GEAR that makes the whole team
## better. Every piece has levels; `game.gear` (id -> level) is saved with the file.
##
##   PICKAXE          Blocky's pickaxe hits harder (blocks break in fewer hits)
##   HEART CONTAINER  +1 heart each (up to 3 more)
##   SPRING BOOTS     everyone jumps a bit higher
##   COIN MAGNET      coins fly to you from farther away
##   ARMOR            safe for longer after a hit
##   LUCKY CHARM      bad guys drop extra coins
##   FISHING ROD      rare fish bite more often and wait longer for your tap (fishing.gd)
##   WATERING CAN     every seed you plant is watered at once (garden.gd)
##   BUBBLE SHIELD    a bubble takes the first hit (level 2: the first two) in every world
##   CLOUD FEATHER    one more jump in the air for everybody (double jumpers get a third)
##   ORE FINDER       every 4th (level 2: every 2nd) ore you dig comes with a bonus one
##   PARTNER TREATS   your partner gets more XP
##   TREASURE MAP     3 more buried treasures at home per level (treasure.gd)
##   MEGA BOMBS       BOOM FLOWER bombs blow up in a bigger circle
##   STAR CLOCK       power-ups with a timer (SUPER STAR, WING CAP, METAL CAP...) last longer
##   LUCKY TICKET     one more FREE spin of the PRIZE WHEEL per visit, per level (wheel.gd)
##   BOWLING GLOVE    BOMB BOWLING: the bomb's boom is bigger (alley.gd)
##   GOLD PINS        BOMB BOWLING: every pin pays 2 more coins per level
##   SUPER SPRINGS    trampolines throw you higher
##   PET SNACKS       your pets at home find coins and gems faster (pet.gd)
##
## The building stands on `Level.WORKSHOP_SPOT` (east of the plot, south of the ARCADE); its
## blocks are locked. Walk in through the door to open the menu (state "workshop").

const ITEMS := [
	{"id": "pick", "name": "PICKAXE", "what": "Blocky digs faster", "color": "8a8e96",
		"levels": [{"stone": 10, "iron": 6}, {"iron": 6, "gold": 6}, {"gold": 6, "diamond": 5}],
		"names": ["IRON PICKAXE", "GOLD PICKAXE", "DIAMOND PICKAXE"]},
	{"id": "heart", "name": "HEART CONTAINER", "what": "+1 heart", "color": "e8413b",
		"levels": [{"gold": 4, "ruby": 3}, {"diamond": 3, "ruby": 6}, {"diamond": 5, "emerald": 6, "ruby": 10}]},
	{"id": "boots", "name": "SPRING BOOTS", "what": "Jump higher", "color": "3fc06a",
		"levels": [{"iron": 5, "emerald": 3}, {"gold": 5, "emerald": 7}]},
	{"id": "magnet", "name": "COIN MAGNET", "what": "Coins fly to you", "color": "3f7fd9",
		"levels": [{"stone": 12, "iron": 8}, {"iron": 12, "ruby": 3}]},
	{"id": "armor", "name": "ARMOR", "what": "Safe longer after a hit", "color": "9aa3ad",
		"levels": [{"iron": 10}, {"diamond": 4, "emerald": 3}]},
	{"id": "charm", "name": "LUCKY CHARM", "what": "Bad guys drop more coins", "color": "e0a800",
		"levels": [{"gold": 8}, {"gold": 10, "emerald": 4, "ruby": 4}]},
	{"id": "rod", "name": "FISHING ROD", "what": "More rare fish bite", "color": "2f9fd6",
		"levels": [{"iron": 6, "emerald": 2}, {"gold": 6, "ruby": 4}]},
	{"id": "can", "name": "WATERING CAN", "what": "Seeds water themselves", "color": "3fb0a0",
		"levels": [{"stone": 15, "iron": 8, "emerald": 2}]},
	{"id": "robot", "name": "MINING ROBOT", "what": "Digs ore while you're away", "color": "c9772e",
		"levels": [{"stone": 20, "iron": 12}, {"iron": 15, "gold": 10}, {"gold": 12, "diamond": 6, "ruby": 4}]},
	{"id": "shoes", "name": "RUNNING SHOES", "what": "Run faster", "color": "ff7a3c",
		"levels": [{"stone": 10, "gold": 5}, {"gold": 8, "diamond": 4, "emerald": 4}]},
	{"id": "battery", "name": "SUPER BATTERY", "what": "SUPER fills up faster", "color": "f0c020",
		"levels": [{"iron": 8, "gold": 6}, {"diamond": 5, "emerald": 5, "ruby": 5}]},
	{"id": "bag", "name": "BOMB BAG", "what": "BOOM FLOWER: more bombs", "color": "3a4a8a",
		"levels": [{"iron": 12, "ruby": 3}, {"gold": 10, "diamond": 4, "ruby": 6}]},
	{"id": "shield", "name": "BUBBLE SHIELD", "what": "Blocks the first hit in a world", "color": "6fd8ff",
		"levels": [{"iron": 10, "diamond": 3}, {"gold": 10, "diamond": 6, "emerald": 6}]},
	{"id": "feather", "name": "CLOUD FEATHER", "what": "One more jump in the air", "color": "f4f8ff",
		"levels": [{"gold": 12, "diamond": 8, "emerald": 8}]},
	{"id": "finder", "name": "ORE FINDER", "what": "Bonus ore when you dig", "color": "b06ad9",
		"levels": [{"stone": 25, "iron": 10}, {"gold": 10, "emerald": 5, "ruby": 5}]},
	{"id": "treats", "name": "PARTNER TREATS", "what": "Your partner levels up faster", "color": "ff8fc0",
		"levels": [{"gold": 6, "emerald": 4}, {"diamond": 5, "emerald": 6, "ruby": 6}]},
	{"id": "map", "name": "TREASURE MAP", "what": "3 more buried treasures at home", "color": "b06ae8",
		"levels": [{"gold": 6, "amethyst": 4}, {"diamond": 4, "amethyst": 8}, {"emerald": 6, "ruby": 6, "amethyst": 12}]},
	{"id": "bigbomb", "name": "MEGA BOMBS", "what": "BOOM FLOWER: bigger booms", "color": "5a7fff",
		"levels": [{"iron": 10, "amethyst": 4}, {"gold": 8, "ruby": 5, "amethyst": 8}]},
	{"id": "clock", "name": "STAR CLOCK", "what": "Power-ups last longer", "color": "ffd23a",
		"levels": [{"gold": 8, "amethyst": 5}, {"diamond": 5, "emerald": 5, "amethyst": 10}]},
	{"id": "ticket", "name": "LUCKY TICKET", "what": "+1 free PRIZE WHEEL spin", "color": "ff6fa8",
		"levels": [{"gold": 5, "amethyst": 3}, {"diamond": 3, "ruby": 4, "amethyst": 7}]},
	{"id": "glove", "name": "BOWLING GLOVE", "what": "BOMB BOWLING: bigger boom", "color": "4f9fff",
		"levels": [{"iron": 12, "emerald": 3}, {"gold": 10, "emerald": 6, "amethyst": 5}]},
	{"id": "goldpins", "name": "GOLD PINS", "what": "+2 coins a bowling pin", "color": "ffcf33",
		"levels": [{"gold": 8, "ruby": 3}, {"gold": 14, "diamond": 4, "ruby": 6}]},
	{"id": "springs", "name": "SUPER SPRINGS", "what": "Trampolines bounce higher", "color": "5fd06a",
		"levels": [{"iron": 14, "emerald": 4}, {"gold": 8, "diamond": 4, "emerald": 8}]},
	{"id": "snacks", "name": "PET SNACKS", "what": "Pets find things faster", "color": "ff9a3a",
		"levels": [{"stone": 30, "ruby": 3}, {"gold": 8, "ruby": 6, "amethyst": 6}]},
	{"id": "kickboots", "name": "KICKING BOOTS", "what": "BOMB BALLS: bigger boom", "color": "2f6fe0",
		"levels": [{"iron": 14, "ruby": 3}, {"gold": 10, "ruby": 6, "amethyst": 6}]},
	{"id": "bigtnt", "name": "BIG TNT", "what": "TNT: bigger KABOOM", "color": "d8372e",
		"levels": [{"iron": 14, "gold": 6}, {"gold": 12, "diamond": 4, "ruby": 8}]},
	{"id": "quick", "name": "QUICK DELIVERY", "what": "Bombs and barrels come back faster", "color": "ff9a3a",
		"levels": [{"stone": 40, "iron": 10}, {"gold": 10, "emerald": 6, "amethyst": 4}]},
	{"id": "boombank", "name": "BOOM BANK", "what": "Booms pay coins for each bad guy", "color": "ffcf33",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 14, "diamond": 5, "emerald": 6}]},
	{"id": "lasso", "name": "LASSO", "what": "Dizzy bosses stay dizzy longer", "color": "c98a4a",
		"levels": [{"iron": 12, "amethyst": 4}, {"diamond": 6, "ruby": 6, "amethyst": 8}]},
	{"id": "whistle", "name": "REF'S WHISTLE", "what": "GOAL KICK: slower keeper", "color": "c9ccd6",
		"levels": [{"iron": 12, "emerald": 3}, {"gold": 8, "emerald": 6, "amethyst": 5}]},
	{"id": "goldball", "name": "GOLDEN BALL", "what": "+3 coins a goal", "color": "ffd23a",
		"levels": [{"gold": 8, "ruby": 3}, {"gold": 14, "diamond": 4, "ruby": 6}]},
	{"id": "luckygem", "name": "LUCKY GEM", "what": "+1 gem for a STRIKE or 5 goals", "color": "b06ae8",
		"levels": [{"diamond": 4, "amethyst": 6}, {"diamond": 8, "emerald": 8, "amethyst": 12}]},
	{"id": "bigmagnet", "name": "SUPER MAGNET", "what": "Magnets pull from farther away", "color": "e8413b",
		"levels": [{"iron": 16, "ruby": 3}, {"iron": 30, "diamond": 4, "ruby": 6}]},
	{"id": "stickyhoney", "name": "EXTRA STICKY HONEY", "what": "Bad guys stay stuck longer", "color": "ffb81e",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 14, "emerald": 6, "amethyst": 6}]},
	{"id": "blueclock", "name": "BLUE CLOCK", "what": "Blue coins stay 3 s longer", "color": "3f7fe0",
		"levels": [{"iron": 12, "diamond": 2}, {"gold": 10, "diamond": 6, "amethyst": 4}]},
	{"id": "bluepurse", "name": "BLUE PURSE", "what": "Blue coins are worth +2", "color": "5a9fff",
		"levels": [{"gold": 8, "diamond": 3}, {"gold": 14, "diamond": 6, "emerald": 6}]},
	{"id": "hardhat", "name": "HARD HAT", "what": "THUMPERS can't hurt you", "color": "ffd23a",
		"levels": [{"iron": 20, "gold": 8, "diamond": 3}]},
	{"id": "squashcup", "name": "SQUASH CUP", "what": "+3 coins for a squashed bad guy", "color": "9aa3b3",
		"levels": [{"stone": 40, "gold": 6}, {"gold": 12, "ruby": 5, "amethyst": 5}]},
	{"id": "bopglove", "name": "BOP GLOVE", "what": "BOP THE KRAGS: +1 coin a bop", "color": "e8413b",
		"levels": [{"iron": 12, "ruby": 3}, {"gold": 10, "ruby": 6, "emerald": 5}]},
	{"id": "boptimer", "name": "LONG ROUND", "what": "BOP THE KRAGS: 5 s more", "color": "c9a25a",
		"levels": [{"stone": 30, "emerald": 3}, {"gold": 8, "emerald": 6, "amethyst": 6}]},
	{"id": "longfreeze", "name": "LONG FREEZE", "what": "STOP CLOCKS freeze 2 s longer", "color": "9fe8ff",
		"levels": [{"iron": 14, "diamond": 3}, {"gold": 10, "diamond": 6, "sapphire": 5}]},
	{"id": "quickwind", "name": "QUICK WIND", "what": "STOP CLOCKS are ready sooner", "color": "ffc21e",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "ruby": 5}]},
	{"id": "bigbang", "name": "BIG BANG", "what": "FIRECRACKERS: bigger BANG", "color": "e8413b",
		"levels": [{"stone": 30, "ruby": 3}, {"iron": 16, "ruby": 6, "sapphire": 5}]},
	{"id": "shortfuse", "name": "SHORT FUSE", "what": "FIRECRACKERS go BANG sooner", "color": "6e4526",
		"levels": [{"stone": 25, "iron": 10}, {"iron": 14, "gold": 8, "ruby": 4}]},
	{"id": "partybox", "name": "PARTY BOX", "what": "+3 coins for a bad guy in a BANG", "color": "ffd23a",
		"levels": [{"gold": 8, "ruby": 3}, {"gold": 12, "ruby": 6, "emerald": 5}]},
	{"id": "tickpurse", "name": "TICK TOCK PURSE", "what": "+2 coins for every frozen bad guy", "color": "b48bff",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "diamond": 4}]},
	{"id": "petbag", "name": "PET BACKPACK", "what": "Pets find 1 more each time", "color": "5fc45a",
		"levels": [{"stone": 30, "emerald": 4}, {"gold": 10, "emerald": 6, "sapphire": 5}]},
	{"id": "saddle", "name": "DINO SADDLE", "what": "DASH THE DINO runs faster", "color": "c4925a",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "gold": 8, "sapphire": 6}]},
	{"id": "bigspout", "name": "BIG SPOUT", "what": "GEYSERS throw you higher", "color": "7fd4ff",
		"levels": [{"stone": 30, "sapphire": 3}, {"gold": 10, "sapphire": 6, "diamond": 4}]},
	{"id": "busygeyser", "name": "BUSY GEYSERS", "what": "GEYSERS go up more often", "color": "bfeaff",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "emerald": 4}]},
	{"id": "splashpurse", "name": "SPLASH PURSE", "what": "+3 coins for a bad guy on a GEYSER", "color": "3f8fff",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "ruby": 4}]},
	{"id": "express", "name": "EXPRESS TRAIN", "what": "TRAIN LEVERS are ready sooner", "color": "e8413b",
		"levels": [{"iron": 14, "gold": 6}, {"iron": 18, "gold": 10, "sapphire": 5}]},
	{"id": "cowcatcher", "name": "COWCATCHER", "what": "TRAINS bonk a wider path", "color": "ffd23a",
		"levels": [{"iron": 16, "ruby": 3}, {"iron": 20, "ruby": 6, "sapphire": 5}]},
	{"id": "heavytrain", "name": "HEAVY TRAIN", "what": "TRAINS bonk harder", "color": "3a3f4f",
		"levels": [{"stone": 35, "iron": 12}, {"iron": 18, "diamond": 5, "amethyst": 5}]},
	{"id": "goldticket", "name": "GOLDEN TICKET", "what": "+3 coins for a bad guy a TRAIN bonks", "color": "ffc21e",
		"levels": [{"gold": 8, "amethyst": 3}, {"gold": 12, "amethyst": 6, "sapphire": 5}]},
	{"id": "toybox", "name": "TOY BOX", "what": "+2 coins when a decoration plays", "color": "ff8fc0",
		"levels": [{"gold": 6, "emerald": 3}, {"gold": 10, "emerald": 6, "sapphire": 4}]},
	{"id": "fastcrank", "name": "FAST CRANK", "what": "CATAPULTS are ready sooner", "color": "b88a55",
		"levels": [{"stone": 30, "iron": 10}, {"iron": 18, "gold": 8, "sapphire": 5}]},
	{"id": "bigrock", "name": "BIG ROCK", "what": "CATAPULT rocks squash a wider patch", "color": "8a8e96",
		"levels": [{"stone": 40, "ruby": 3}, {"stone": 60, "ruby": 6, "amethyst": 5}]},
	{"id": "heavyrock", "name": "HEAVY ROCK", "what": "CATAPULT rocks hit harder", "color": "5a606a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "sapphire": 5}]},
	{"id": "knightpurse", "name": "KNIGHT'S PURSE", "what": "+3 coins for a bad guy a rock squashes", "color": "ffc21e",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "longbolt", "name": "LONG LIGHTNING", "what": "THUNDER jumps to more bad guys", "color": "fff27a",
		"levels": [{"gold": 8, "amethyst": 3}, {"gold": 12, "amethyst": 6, "diamond": 5}]},
	{"id": "farbolt", "name": "FAR LIGHTNING", "what": "THUNDER jumps farther", "color": "b48bff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "ruby": 5}]},
	{"id": "skypass", "name": "SKY TRAIN PASS", "what": "+5 coins for a SKY TRAIN lap", "color": "7fd4ff",
		"levels": [{"iron": 12, "gold": 6}, {"iron": 16, "gold": 10, "sapphire": 5}]},
	{"id": "fastsky", "name": "FAST SKY TRAIN", "what": "The SKY TRAIN goes faster", "color": "e8413b",
		"levels": [{"iron": 14, "ruby": 3}, {"iron": 18, "ruby": 6, "emerald": 5}]},
	{"id": "superspring", "name": "SUPER SPRINGS", "what": "BUMPERS bounce you higher", "color": "ff5aa8",
		"levels": [{"iron": 12, "gold": 6}, {"iron": 16, "gold": 10, "sapphire": 5}]},
	{"id": "bumperbank", "name": "BUMPER BANK", "what": "Each BUMPER pays 5 more times", "color": "ffc21e",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "goldbumper", "name": "GOLDEN BUMPERS", "what": "+1 coin for every paying bounce", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "amethyst": 5}]},
	{"id": "hardrubber", "name": "HARD RUBBER", "what": "BUMPERS hit bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "sapphire": 5}]},
	{"id": "bigboomer", "name": "BIG BOOMERANG", "what": "BOOMERANGS hit harder", "color": "3fbf5f",
		"levels": [{"stone": 30, "emerald": 3}, {"iron": 16, "emerald": 6, "diamond": 5}]},
	{"id": "farboomer", "name": "LONG THROW", "what": "BOOMERANGS fly farther", "color": "9cff9a",
		"levels": [{"iron": 12, "emerald": 3}, {"iron": 16, "emerald": 6, "amethyst": 5}]},
	{"id": "twinboomer", "name": "TWIN BOOMERANGS", "what": "Throw 2 BOOMERANGS at a time", "color": "ffe36a",
		"levels": [{"gold": 14, "emerald": 8, "sapphire": 6}]},
	{"id": "boomerpurse", "name": "BOOMERANG PURSE", "what": "+2 coins for every BOOMERANG hit", "color": "ffc21e",
		"levels": [{"gold": 8, "amethyst": 3}, {"gold": 12, "amethyst": 6, "ruby": 5}]},
	{"id": "fastpuck", "name": "WAXED PUCKS", "what": "PUCKS slide faster", "color": "bfe6ff",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "farpuck", "name": "LONG SLIDE", "what": "PUCKS slide 6 blocks farther", "color": "7fd4ff",
		"levels": [{"stone": 40, "iron": 10}, {"iron": 16, "gold": 8, "sapphire": 5}]},
	{"id": "heavypuck", "name": "HEAVY PUCKS", "what": "PUCKS hit bad guys harder", "color": "5a6a8a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "widepuck", "name": "WIDE PUCKS", "what": "PUCKS bonk bad guys farther to the side", "color": "c4cede",
		"levels": [{"iron": 12, "gold": 6}, {"iron": 16, "gold": 10, "amethyst": 5}]},
	{"id": "puckpurse", "name": "PUCK PURSE", "what": "+1 coin for every PUCK bonk", "color": "ffc21e",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "homingpuck", "name": "PUCK WHISTLE", "what": "PUCKS pop back to their dot sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "goalpurse", "name": "GOAL PURSE", "what": "+2 coins for every paying GOAL at home", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "goalbank", "name": "GOAL BANK", "what": "4 more GOALS pay every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "heavydomino", "name": "HEAVY DOMINOES", "what": "DOMINOES squash bad guys harder", "color": "fdfdf4",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "widedomino", "name": "WIDE DOMINOES", "what": "DOMINOES squash bad guys farther to the side", "color": "c4cede",
		"levels": [{"iron": 12, "gold": 6}, {"iron": 16, "gold": 10, "amethyst": 5}]},
	{"id": "dominopurse", "name": "DOMINO PURSE", "what": "+1 coin for every bad guy a DOMINO squashes", "color": "ffc21e",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quicksetup", "name": "QUICK SET-UP", "what": "DOMINOES stand up again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "runpurse", "name": "RUN PURSE", "what": "+2 coins for every paying DOMINO RUN at home", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "runbank", "name": "RUN BANK", "what": "3 more DOMINO RUNS pay every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "pingspring", "name": "PING SPRING", "what": "BUMPLE's PING bounces bad guys higher", "color": "ff5aa8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "slapwax", "name": "STICK WAX", "what": "PUCKY's SLAP SHOT slides bad guys farther", "color": "bfe6ff",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "heavyball", "name": "HEAVY BALL", "what": "SEESAW balls hit bad guys harder", "color": "ff5a4a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "bigball", "name": "BIG BALL", "what": "SEESAW balls hit bad guys farther from where they land", "color": "ff8a6a",
		"levels": [{"iron": 12, "gold": 6}, {"iron": 16, "gold": 10, "amethyst": 5}]},
	{"id": "smartball", "name": "SMART BALL", "what": "SEESAW balls lean farther towards a bad guy", "color": "9cd8ff",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "ballpurse", "name": "BALL PURSE", "what": "+1 coin for every bad guy a SEESAW ball hits", "color": "ffc21e",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickball", "name": "QUICK BALL", "what": "a new SEESAW ball rolls up sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "springplank", "name": "SPRINGY PLANK", "what": "a SEESAW hops you higher", "color": "ffd23a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "tosspurse", "name": "TOSS PURSE", "what": "+2 coins for every paying SEESAW TOSS at home", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "tossbank", "name": "TOSS BANK", "what": "3 more SEESAW TOSSES pay every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "longbubbles", "name": "LONG BUBBLES", "what": "BUBBLE BLOWERS blow farther", "color": "9fe0ff",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "stickybubbles", "name": "STICKY BUBBLES", "what": "bad guys stay stuck in a bubble longer", "color": "ff9fd0",
		"levels": [{"gold": 8, "amethyst": 3}, {"gold": 12, "amethyst": 6, "emerald": 5}]},
	{"id": "soapybubbles", "name": "SOAPY BUBBLES", "what": "bubbles hit bad guys harder", "color": "dff4ff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "bubblepurse", "name": "BUBBLE PURSE", "what": "+1 coin for every bad guy stuck in a bubble", "color": "ffc21e",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickrefill", "name": "QUICK REFILL", "what": "BUBBLE BLOWERS fill up sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "morebubbles", "name": "MORE BUBBLES", "what": "+1 PRIZE BUBBLE every blow at home", "color": "ffe36a",
		"levels": [{"iron": 12, "gold": 6}, {"iron": 16, "gold": 10, "amethyst": 5}]},
	{"id": "poppurse", "name": "POP PURSE", "what": "+1 coin for every paying PRIZE BUBBLE at home", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "popbank", "name": "POP BANK", "what": "5 more PRIZE BUBBLES pay every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "longspring", "name": "LONG SPRING", "what": "PUNCH BOX gloves reach farther", "color": "c4cede",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "ironglove", "name": "IRON GLOVE", "what": "PUNCH BOX gloves hit bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "glovepurse", "name": "GLOVE PURSE", "what": "+1 coin for every bad guy a glove punches", "color": "ffc21e",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "fastcrank2", "name": "QUICK WIND-UP", "what": "PUNCH BOXES wind back up sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "bagpurse", "name": "BAG PURSE", "what": "+2 coins for every paying punch on the PUNCH BAG at home", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "bagbank", "name": "BAG BANK", "what": "3 more punches on the PUNCH BAG pay every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bubblewand", "name": "BUBBLE WAND", "what": "BUBBLY's BUBBLE holds a bad guy longer", "color": "9fe0ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "bigtile", "name": "BIG TILE", "what": "DOTSO's TOPPLE reaches a bad guy farther away", "color": "fdfdf4",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "biggong", "name": "BIG GONG", "what": "A GONG's ring of sound goes farther", "color": "ffc21e",
		"levels": [{"gold": 10, "sapphire": 3}, {"gold": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "loudgong", "name": "LOUD GONG", "what": "A GONG's ring hits bad guys harder", "color": "e89a1a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "gongpurse", "name": "GONG PURSE", "what": "+1 coin for every bad guy a GONG's ring reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "softmallet", "name": "SOFT MALLET", "what": "GONGS are ready to ring again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longbong", "name": "LONG BONG", "what": "A GONG's ring makes bad guys hold still longer", "color": "c8a0ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "echo", "name": "ECHO", "what": "Every GONG rings one more time by itself", "color": "9fe0ff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "luckypurse", "name": "LUCKY PURSE", "what": "+2 coins for every paying bong on the LUCKY GONG at home", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "luckybank", "name": "LUCKY BANK", "what": "3 more bongs on the LUCKY GONG pay every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigfan", "name": "BIGGER FAN", "what": "A BIG FAN's wind goes farther", "color": "9fe0ff",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "widewind", "name": "WIDE WIND", "what": "A BIG FAN's wind is wider", "color": "dff4ff",
		"levels": [{"iron": 10, "emerald": 3}, {"iron": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongwind", "name": "STRONG WIND", "what": "A BIG FAN's wind hits bad guys harder", "color": "5ab8ff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "windpurse", "name": "WIND PURSE", "what": "+1 coin for every bad guy a BIG FAN blows", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "longgust", "name": "LONG GUST", "what": "BIG FANS blow for longer", "color": "c8a0ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "fastfan", "name": "QUICK REST", "what": "BIG FANS are ready to blow again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "kitepurse", "name": "KITE PURSE", "what": "+2 coins every time the KITE at home pays", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "kitebank", "name": "KITE BANK", "what": "The KITE at home pays 3 more times every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigscrapmag", "name": "BIGGER MAGNET", "what": "A BIG MAGNET pulls from farther away", "color": "e8413b",
		"levels": [{"iron": 12, "sapphire": 3}, {"iron": 16, "sapphire": 6, "diamond": 4}]},
	{"id": "longpull", "name": "LONG PULL", "what": "BIG MAGNETS pull for longer", "color": "c8a0ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "hardclank", "name": "HARD CLANK", "what": "A BIG MAGNET hits bad guys harder", "color": "c4cede",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "scrappurse", "name": "SCRAP PURSE", "what": "+1 coin for every bad guy a BIG MAGNET pulls", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "superglue", "name": "SUPER STICK", "what": "Bad guys stay stuck to a BIG MAGNET longer", "color": "9fe0ff",
		"levels": [{"iron": 10, "emerald": 3}, {"iron": 14, "emerald": 6, "diamond": 4}]},
	{"id": "coolcoil", "name": "COOL COIL", "what": "BIG MAGNETS are ready again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "coinmagpurse", "name": "MAGNET PURSE", "what": "+2 coins every time the COIN MAGNET at home pays", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "coinmagbank", "name": "MAGNET BANK", "what": "The COIN MAGNET at home pays 3 more times every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigspray", "name": "BIG SPRAY", "what": "A SPRINKLER sprays farther", "color": "8fd8ff",
		"levels": [{"iron": 10, "sapphire": 3}, {"iron": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "hardspray", "name": "HARD SPRAY", "what": "A SPRINKLER's spray hits bad guys harder", "color": "3f7fd9",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "spraypurse", "name": "SPRAY PURSE", "what": "+1 coin for every bad guy a SPRINKLER sprays", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickfill", "name": "QUICK FILL", "what": "SPRINKLERS are ready again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "slippy", "name": "SLIPPY SPLASH", "what": "Sprayed bad guys slip and hold still longer", "color": "c8a0ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "twirl", "name": "TWIRL", "what": "Every SPRINKLER sprays one more time by itself", "color": "9fe0ff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "flowerpurse", "name": "FLOWER PURSE", "what": "+2 coins every time the FLOWER SPRINKLER at home pays", "color": "ff5c9a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "flowerbank", "name": "FLOWER BANK", "what": "The FLOWER SPRINKLER at home pays 3 more times every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigorb", "name": "BIG ORB", "what": "A MAGIC ORB's magic goes farther", "color": "b48cff",
		"levels": [{"gold": 10, "amethyst": 3}, {"gold": 14, "amethyst": 6, "diamond": 4}]},
	{"id": "strongzap", "name": "STRONG ZAP", "what": "A MAGIC ORB's zap hits bad guys harder", "color": "ffe36a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "orbpurse", "name": "ORB PURSE", "what": "+1 coin for every bad guy a MAGIC ORB zaps", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickcharge", "name": "QUICK CHARGE", "what": "MAGIC ORBS are ready again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longfrog", "name": "LONG FROG", "what": "Zapped bad guys stay frogs longer", "color": "5ef08a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublezap", "name": "DOUBLE ZAP", "what": "Every MAGIC ORB zaps one more time by itself", "color": "9fe0ff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "wishpurse", "name": "WISH PURSE", "what": "+2 coins every time the WISHING ORB at home pays", "color": "ff9fc0",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "wishbank", "name": "WISH BANK", "what": "The WISHING ORB at home pays 3 more times every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigdrum", "name": "BIG DRUM", "what": "A JUNGLE DRUM's beat goes farther", "color": "c8413b",
		"levels": [{"gold": 10, "sapphire": 3}, {"gold": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "loudboom", "name": "LOUD BOOM", "what": "A JUNGLE DRUM's beat hits bad guys harder", "color": "e8a030",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "drumpurse", "name": "DRUM PURSE", "what": "+1 coin for every bad guy a JUNGLE DRUM's beat reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickbeat", "name": "QUICK BEAT", "what": "JUNGLE DRUMS are ready again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longdance", "name": "LONG DANCE", "what": "Bad guys dance longer", "color": "ff9fc0",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleboom", "name": "DOUBLE BOOM", "what": "Every JUNGLE DRUM booms one more time by itself", "color": "9fe0ff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "bongopurse", "name": "BONGO PURSE", "what": "+2 coins every time the BONGO DRUMS at home pay", "color": "ffb020",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "bongobank", "name": "BONGO BANK", "what": "The BONGO DRUMS at home pay 3 more times every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigclam", "name": "BIG CLAM", "what": "A GIANT CLAM's bubbles go farther", "color": "4a8ad8",
		"levels": [{"gold": 10, "sapphire": 3}, {"gold": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "hardsnap", "name": "HARD SNAP", "what": "A GIANT CLAM's snap hits bad guys harder", "color": "9fe0ff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "clampurse", "name": "CLAM PURSE", "what": "+1 coin for every bad guy a GIANT CLAM's bubbles reach", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quicksnap", "name": "QUICK SNAP", "what": "GIANT CLAMS open again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longpearl", "name": "LONG PEARL", "what": "Bad guys stay wrapped in pearls longer", "color": "fdf4f8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesnap", "name": "DOUBLE SNAP", "what": "Every GIANT CLAM snaps one more time by itself", "color": "5a9ae8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "pearlpurse", "name": "PEARL PURSE", "what": "+2 coins every time the PEARL CLAM at home pays", "color": "ffc8d8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "pearlbank", "name": "PEARL BANK", "what": "The PEARL CLAM at home pays 3 more times every visit", "color": "ffe36a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "biglull", "name": "BIG LULLABY", "what": "A MUSIC BOX's lullaby goes farther", "color": "b48cff",
		"levels": [{"gold": 10, "sapphire": 3}, {"gold": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "dreambonk", "name": "DREAMY BONK", "what": "A MUSIC BOX's lullaby hits bad guys harder", "color": "ff9fc0",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "lullpurse", "name": "LULLABY PURSE", "what": "+1 coin for every bad guy a MUSIC BOX's lullaby reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quicktune", "name": "QUICK TUNE", "what": "MUSIC BOXES are wound up again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longnap", "name": "LONG NAP", "what": "Bad guys sleep longer", "color": "9fe0ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesong", "name": "DOUBLE SONG", "what": "Every MUSIC BOX plays one more time by itself", "color": "ffe36a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "dreampurse", "name": "DREAM PURSE", "what": "+2 coins every time the DREAM BOX at home pays", "color": "ffc8d8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "dreambank", "name": "DREAM BANK", "what": "The DREAM BOX at home pays 3 more times every visit", "color": "b48cff",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigpop", "name": "BIG POP", "what": "A PARTY POPPER's confetti goes farther", "color": "ff5aa8",
		"levels": [{"gold": 10, "sapphire": 3}, {"gold": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "hardpop", "name": "HARD POP", "what": "A PARTY POPPER's confetti hits bad guys harder", "color": "ffd23a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "partypurse", "name": "PARTY PURSE", "what": "+1 coin for every bad guy a PARTY POPPER's confetti reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickpop", "name": "QUICK POP", "what": "PARTY POPPERS are loaded again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longfloat", "name": "LONG FLOAT", "what": "Bad guys float on their balloons longer", "color": "5ab8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublepop", "name": "DOUBLE POP", "what": "Every PARTY POPPER pops one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "cakepurse", "name": "CAKE PURSE", "what": "+2 coins every time the PARTY CAKE at home pays", "color": "ff9fc0",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "cakebank", "name": "CAKE BANK", "what": "The PARTY CAKE at home pays 3 more times every visit", "color": "f0c890",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigspore", "name": "BIG SPORES", "what": "A SHRINK SHROOM's spores go farther", "color": "c8ff8a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardspore", "name": "HARD SPORES", "what": "A SHRINK SHROOM's spores hit bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "sporepurse", "name": "SPORE PURSE", "what": "+1 coin for every bad guy a SHRINK SHROOM's spores reach", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickspore", "name": "QUICK SPORES", "what": "SHRINK SHROOMS grow their spores again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longshrink", "name": "LONG SHRINK", "what": "Bad guys stay tiny longer", "color": "b4ffe8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublespore", "name": "DOUBLE PUFF", "what": "Every SHRINK SHROOM puffs one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "patchpurse", "name": "PATCH PURSE", "what": "+2 coins every time the SHROOM PATCH at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "patchbank", "name": "PATCH BANK", "what": "The SHROOM PATCH at home pays 3 more times every visit", "color": "fdf4e0",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigfrost", "name": "BIG FROST", "what": "A FROST CONE's frost goes farther", "color": "a8e8ff",
		"levels": [{"gold": 10, "sapphire": 3}, {"gold": 14, "sapphire": 6, "diamond": 4}]},
	{"id": "hardfrost", "name": "HARD FROST", "what": "A FROST CONE's frost hits bad guys harder", "color": "5ab8ff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "frostpurse", "name": "FROST PURSE", "what": "+1 coin for every bad guy a FROST CONE's frost reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "sapphire": 3}, {"gold": 12, "sapphire": 6, "emerald": 5}]},
	{"id": "quickfrost", "name": "QUICK FROST", "what": "FROST CONES fill up again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longchill", "name": "LONG CHILL", "what": "Bad guys stay frozen longer", "color": "dff4ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublefrost", "name": "DOUBLE BLAST", "what": "Every FROST CONE blasts one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "cartpurse", "name": "CART PURSE", "what": "+2 coins every time the SUNDAE STAND at home pays", "color": "ff9fc0",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "cartbank", "name": "CART BANK", "what": "The SUNDAE STAND at home pays 3 more times every visit", "color": "fdfdf4",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigsplash", "name": "BIG SPLASH", "what": "A PAINT BUCKET's paint goes farther", "color": "ff5aa8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "diamond": 4}]},
	{"id": "hardsplash", "name": "HARD SPLASH", "what": "A PAINT BUCKET's paint hits bad guys harder", "color": "5ab8ff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "paintpurse", "name": "PAINT PURSE", "what": "+1 coin for every bad guy a PAINT BUCKET's paint reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "ruby": 3}, {"gold": 12, "ruby": 6, "emerald": 5}]},
	{"id": "quicksplash", "name": "QUICK SPLASH", "what": "PAINT BUCKETS fill up again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longspin", "name": "LONG SPIN", "what": "Bad guys spin round longer", "color": "b48cff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesplash", "name": "DOUBLE SPLASH", "what": "Every PAINT BUCKET splashes one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "easelpurse", "name": "EASEL PURSE", "what": "+2 coins every time the PAINT EASEL at home pays", "color": "c8945a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "easelbank", "name": "EASEL BANK", "what": "The PAINT EASEL at home pays 3 more times every visit", "color": "fdfdf4",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbeam", "name": "BIG BEAM", "what": "A UFO BEAM goes farther", "color": "7dff8a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardbeam", "name": "HARD BEAM", "what": "A UFO BEAM hits bad guys harder", "color": "b48cff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "beampurse", "name": "BEAM PURSE", "what": "+1 coin for every bad guy a UFO BEAM reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbeam", "name": "QUICK BEAM", "what": "UFO BEAMS charge up again sooner", "color": "9cff9a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longlift", "name": "LONG LIFT", "what": "Bad guys float in the beam longer", "color": "c8ffd0",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebeam", "name": "DOUBLE BEAM", "what": "Every UFO BEAM beams one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "padpurse", "name": "PAD PURSE", "what": "+2 coins every time the UFO PAD at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "padbank", "name": "PAD BANK", "what": "The UFO PAD at home pays 3 more times every visit", "color": "b8c0d8",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbake", "name": "BIG BAKE", "what": "A PIZZA OVEN's ring goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hotoven", "name": "HOT OVEN", "what": "A PIZZA OVEN hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "pizzapurse", "name": "PIZZA PURSE", "what": "+1 coin for every bad guy a PIZZA OVEN reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbake", "name": "QUICK BAKE", "what": "PIZZA OVENS heat up again sooner", "color": "ff8a2a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsquash", "name": "LONG SQUASH", "what": "Bad guys stay squashed flat longer", "color": "e8b070",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebake", "name": "DOUBLE BAKE", "what": "Every PIZZA OVEN bakes one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "ovenpurse", "name": "OVEN PURSE", "what": "+2 coins every time the PIZZA OVEN at home pays", "color": "c86a3a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "ovenbank", "name": "OVEN BANK", "what": "The PIZZA OVEN at home pays 3 more times every visit", "color": "fdfdf4",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigwrap", "name": "BIG WRAP", "what": "A MUMMY JAR's ring goes farther", "color": "fdf4e0",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "tightwrap", "name": "TIGHT WRAP", "what": "A MUMMY JAR hits bad guys harder", "color": "e8c890",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "wrappurse", "name": "WRAP PURSE", "what": "+1 coin for every bad guy a MUMMY JAR reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickwrap", "name": "QUICK WRAP", "what": "MUMMY JARS fill up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longwrap", "name": "LONG WRAP", "what": "Bad guys stay wrapped up longer", "color": "fdf4e0",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublewrap", "name": "DOUBLE WRAP", "what": "Every MUMMY JAR wraps one more time by itself", "color": "5ef08a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "jarpurse", "name": "JAR PURSE", "what": "+2 coins every time the MUMMY JAR at home pays", "color": "ffd23a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "jarbank", "name": "JAR BANK", "what": "The MUMMY JAR at home pays 3 more times every visit", "color": "e8c890",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigpuff", "name": "BIG PUFF", "what": "A DRAGON EGG's puff goes farther", "color": "ff8a2a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hotpuff", "name": "HOT PUFF", "what": "A DRAGON EGG hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "eggpurse", "name": "EGG PURSE", "what": "+1 coin for every bad guy a DRAGON EGG reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickhatch", "name": "QUICK HATCH", "what": "DRAGON EGGS warm up again sooner", "color": "5ef08a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longtoast", "name": "LONG TOAST", "what": "Bad guys stay toasty longer", "color": "ffb36b",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublehatch", "name": "DOUBLE PUFF", "what": "Every DRAGON EGG puffs one more time by itself", "color": "fdf8e8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "nestpurse", "name": "NEST PURSE", "what": "+2 coins every time the DRAGON EGG at home pays", "color": "a8743a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "nestbank", "name": "NEST BANK", "what": "The DRAGON EGG at home pays 3 more times every visit", "color": "8a5a2a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigflash", "name": "BIG FLASH", "what": "A HERO BEACON's light goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "superflash", "name": "SUPER FLASH", "what": "A HERO BEACON hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "heropurse", "name": "HERO PURSE", "what": "+1 coin for every bad guy a HERO BEACON reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickflash", "name": "QUICK FLASH", "what": "HERO BEACONS charge up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "strongnet", "name": "STRONG NET", "what": "Bad guys stay caught in the net longer", "color": "c8c8d8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleflash", "name": "DOUBLE FLASH", "what": "Every HERO BEACON flashes one more time by itself", "color": "fff4a8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "capepurse", "name": "CAPE PURSE", "what": "+2 coins every time the HERO BEACON at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "capebank", "name": "CAPE BANK", "what": "The HERO BEACON at home pays 3 more times every visit", "color": "3a6ae8",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigzap", "name": "BIG ZAP", "what": "A ZAP COIL's sparks go farther", "color": "6ad8ff",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "powerzap", "name": "POWER ZAP", "what": "A ZAP COIL hits bad guys harder", "color": "3a6ae8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "boltpurse", "name": "BOLT PURSE", "what": "+1 coin for every bad guy a ZAP COIL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "fastcoil", "name": "FAST COIL", "what": "ZAP COILS charge up again sooner", "color": "c87a3a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longjolt", "name": "LONG JOLT", "what": "Bad guys stay jolted longer", "color": "fdfdf4",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "twinzap", "name": "TWIN ZAP", "what": "Every ZAP COIL zaps one more time by itself", "color": "6ad8ff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "robopurse", "name": "ROBO PURSE", "what": "+2 coins every time the ZAP COIL at home pays", "color": "8a90a8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "robobank", "name": "ROBO BANK", "what": "The ZAP COIL at home pays 3 more times every visit", "color": "c87a3a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbeat", "name": "BIG BEAT", "what": "A BOOMBOX's music goes farther", "color": "ff5ab4",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "loudbeat", "name": "LOUD BEAT", "what": "A BOOMBOX hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "beatpurse", "name": "BEAT PURSE", "what": "+1 coin for every bad guy a BOOMBOX reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "fastbeat", "name": "FAST BEAT", "what": "BOOMBOXES are ready again sooner", "color": "6ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longgroove", "name": "LONG GROOVE", "what": "Bad guys keep dancing longer", "color": "5ef08a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebeat", "name": "DOUBLE BEAT", "what": "Every BOOMBOX jams one more time by itself", "color": "ff5ab4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "skatepurse", "name": "SKATE PURSE", "what": "+2 coins every time the BOOMBOX at home pays", "color": "5ef08a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "skatebank", "name": "SKATE BANK", "what": "The BOOMBOX at home pays 3 more times every visit", "color": "e8413b",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bighonk", "name": "BIG HONK", "what": "An AIR HORN's honk goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "loudhonk", "name": "LOUD HONK", "what": "An AIR HORN hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "honkpurse", "name": "HONK PURSE", "what": "+1 coin for every bad guy an AIR HORN reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickhonk", "name": "QUICK HONK", "what": "AIR HORNS pump up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longstars", "name": "LONG STARS", "what": "Bad guys stay dazed longer", "color": "ffd23a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublehonk", "name": "DOUBLE HONK", "what": "Every AIR HORN honks one more time by itself", "color": "d8dde8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "truckpurse", "name": "TRUCK PURSE", "what": "+2 coins every time the AIR HORN at home pays", "color": "3a6ae8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "truckbank", "name": "TRUCK BANK", "what": "The AIR HORN at home pays 3 more times every visit", "color": "e8413b",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigblorp", "name": "BIG BLORP", "what": "A GOO CANNON's slime goes farther", "color": "7ef04a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "gloopyblorp", "name": "GLOOPY BLORP", "what": "A GOO CANNON hits bad guys harder", "color": "3ac85a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "blorppurse", "name": "BLORP PURSE", "what": "+1 coin for every bad guy a GOO CANNON reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickblorp", "name": "QUICK BLORP", "what": "GOO CANNONS fill up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longgoo", "name": "LONG GOO", "what": "Bad guys stay slimed longer", "color": "7ef04a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleblorp", "name": "DOUBLE BLORP", "what": "Every GOO CANNON blorps one more time by itself", "color": "c8ff8a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "gooeypurse", "name": "GOOEY PURSE", "what": "+2 coins every time the GOO CANNON at home pays", "color": "3ac85a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "gooeybank", "name": "GOOEY BANK", "what": "The GOO CANNON at home pays 3 more times every visit", "color": "7ef04a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "megaflash", "name": "MEGA FLASH", "what": "A FLASH CAMERA's flash goes farther", "color": "fff4a8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "brightflash", "name": "BRIGHT FLASH", "what": "A FLASH CAMERA hits bad guys harder", "color": "ffd23a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "flashpurse", "name": "FLASH PURSE", "what": "+1 coin for every bad guy a FLASH CAMERA reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "speedyflash", "name": "SPEEDY FLASH", "what": "FLASH CAMERAS charge up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longdazzle", "name": "LONG DAZZLE", "what": "Bad guys stay dazzled longer", "color": "ff8ad8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "encoreflash", "name": "ENCORE FLASH", "what": "Every FLASH CAMERA snaps one more time by itself", "color": "fffbe0",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "moviepurse", "name": "MOVIE PURSE", "what": "+2 coins every time the FLASH CAMERA at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "moviebank", "name": "MOVIE BANK", "what": "The FLASH CAMERA at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bighose", "name": "BIG HOSE", "what": "A FIRE HOSE's water goes farther", "color": "6ad8ff",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "powerhose", "name": "POWER HOSE", "what": "A FIRE HOSE hits bad guys harder", "color": "3a8ae8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "hosepurse", "name": "HOSE PURSE", "what": "+1 coin for every bad guy a FIRE HOSE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickhose", "name": "QUICK HOSE", "what": "FIRE HOSES fill up again sooner", "color": "e8413b",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsoak", "name": "LONG SOAK", "what": "Bad guys stay soaked longer", "color": "6ad8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublehose", "name": "DOUBLE HOSE", "what": "Every FIRE HOSE splooshes one more time by itself", "color": "bfe6ff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "firepurse", "name": "FIRE PURSE", "what": "+2 coins every time the FIRE HOSE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "firebank", "name": "FIRE BANK", "what": "The FIRE HOSE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigjack", "name": "BIG JACK", "what": "A JACKHAMMER's rumble goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardjack", "name": "HARD JACK", "what": "A JACKHAMMER hits bad guys harder", "color": "8a90a8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "jackpurse", "name": "JACK PURSE", "what": "+1 coin for every bad guy a JACKHAMMER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickjack", "name": "QUICK JACK", "what": "JACKHAMMERS cool down again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longshake", "name": "LONG SHAKE", "what": "Bad guys stay shaken longer", "color": "c9a06a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublejack", "name": "DOUBLE JACK", "what": "Every JACKHAMMER rattles one more time by itself", "color": "ffb02e",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "sitepurse", "name": "SITE PURSE", "what": "+2 coins every time the JACKHAMMER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "sitebank", "name": "SITE BANK", "what": "The JACKHAMMER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigacorn", "name": "BIG ACORN", "what": "An ACORN POPPER's acorns go farther", "color": "c98a4a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardacorn", "name": "HARD ACORN", "what": "An ACORN POPPER hits bad guys harder", "color": "6a4a2a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "acornpurse", "name": "ACORN PURSE", "what": "+1 coin for every bad guy an ACORN POPPER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickacorn", "name": "QUICK ACORN", "what": "ACORN POPPERS fill up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longconk", "name": "LONG CONK", "what": "Bad guys stay conked longer", "color": "ffb02e",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleacorn", "name": "DOUBLE POP", "what": "Every ACORN POPPER pops one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "treepurse", "name": "TREE PURSE", "what": "+2 coins every time the ACORN POPPER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "treebank", "name": "TREE BANK", "what": "The ACORN POPPER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigsack", "name": "BIG SACK", "what": "A FLOUR PUFFER's flour goes farther", "color": "f4ead8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongpuff", "name": "STRONG PUFF", "what": "A FLOUR PUFFER hits bad guys harder", "color": "8a90a8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "puffpurse", "name": "PUFF PURSE", "what": "+1 coin for every bad guy a FLOUR PUFFER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickpuff", "name": "QUICK PUFF", "what": "FLOUR PUFFERS fill up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longflour", "name": "LONG FLOUR", "what": "Bad guys stay floured longer", "color": "fdfdf4",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublepuff", "name": "DOUBLE PUFF", "what": "Every FLOUR PUFFER puffs one more time by itself", "color": "ff8ac0",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "bakepurse", "name": "BAKE PURSE", "what": "+2 coins every time the FLOUR PUFFER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "bakebank", "name": "BAKE BANK", "what": "The FLOUR PUFFER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bighorn", "name": "BIG HORN", "what": "A MAGIC HORN's sparkles go farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "brighthorn", "name": "BRIGHT HORN", "what": "A MAGIC HORN hits bad guys harder", "color": "ff8ad8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "hornpurse", "name": "HORN PURSE", "what": "+1 coin for every bad guy a MAGIC HORN reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickhorn", "name": "QUICK HORN", "what": "MAGIC HORNS fill up again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longglitter", "name": "LONG GLITTER", "what": "Bad guys stay glittered longer", "color": "c88aff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublehorn", "name": "DOUBLE HORN", "what": "Every MAGIC HORN shimmers one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "unipurse", "name": "UNICORN PURSE", "what": "+2 coins every time the MAGIC HORN at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "unibank", "name": "UNICORN BANK", "what": "The MAGIC HORN at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbone", "name": "BIG BONE", "what": "A SQUEAKY BONE's squeak goes farther", "color": "fdfdf4",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "loudsqueak", "name": "LOUD SQUEAK", "what": "A SQUEAKY BONE hits bad guys harder", "color": "6ad8ff",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "squeakpurse", "name": "SQUEAK PURSE", "what": "+1 coin for every bad guy a SQUEAKY BONE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicksqueak", "name": "QUICK SQUEAK", "what": "SQUEAKY BONES get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longlick", "name": "LONG LICK", "what": "Bad guys stay licked longer", "color": "ff8ac0",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesqueak", "name": "DOUBLE SQUEAK", "what": "Every SQUEAKY BONE squeaks one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "dogpurse", "name": "DOGGY PURSE", "what": "+2 coins every time the SQUEAKY BONE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "dogbank", "name": "DOGGY BANK", "what": "The SQUEAKY BONE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigsiren", "name": "BIG SIREN", "what": "A POLICE SIREN's light goes farther", "color": "3a8ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "loudsiren", "name": "LOUD SIREN", "what": "A POLICE SIREN hits bad guys harder", "color": "ff4a4a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "sirenpurse", "name": "SIREN PURSE", "what": "+1 coin for every bad guy a POLICE SIREN reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicksiren", "name": "QUICK SIREN", "what": "POLICE SIRENS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longhalt", "name": "LONG HALT", "what": "Bad guys stay halted longer", "color": "e8413b",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesiren", "name": "DOUBLE SIREN", "what": "Every POLICE SIREN wails one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "policepurse", "name": "POLICE PURSE", "what": "+2 coins every time the POLICE SIREN at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "policebank", "name": "POLICE BANK", "what": "The POLICE SIREN at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigflag", "name": "BIG FLAG", "what": "A CHECKERED FLAG's wind goes farther", "color": "fdfdf4",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "fastflag", "name": "FAST FLAG", "what": "A CHECKERED FLAG hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "flagpurse", "name": "FLAG PURSE", "what": "+1 coin for every bad guy a CHECKERED FLAG reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickflag", "name": "QUICK FLAG", "what": "CHECKERED FLAGS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longskid", "name": "LONG SKID", "what": "Bad guys stay spun out longer", "color": "23233a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleflag", "name": "DOUBLE FLAG", "what": "Every CHECKERED FLAG waves one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "trackpurse", "name": "TRACK PURSE", "what": "+2 coins every time the CHECKERED FLAG at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "trackbank", "name": "TRACK BANK", "what": "The CHECKERED FLAG at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "biglantern", "name": "BIG LANTERN", "what": "A CAMP LANTERN's light goes farther", "color": "ffe68a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "brightlantern", "name": "BRIGHT LANTERN", "what": "A CAMP LANTERN hits bad guys harder", "color": "ffb02e",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "lanternpurse", "name": "LANTERN PURSE", "what": "+1 coin for every bad guy a CAMP LANTERN reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicklantern", "name": "QUICK LANTERN", "what": "CAMP LANTERNS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longshine", "name": "LONG SHINE", "what": "Bad guys stay starstruck longer", "color": "8a5a2a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublelantern", "name": "DOUBLE LANTERN", "what": "Every CAMP LANTERN shines one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "tentpurse", "name": "TENT PURSE", "what": "+2 coins every time the CAMP LANTERN at home pays", "color": "4a9a3a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "tentbank", "name": "TENT BANK", "what": "The CAMP LANTERN at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbell", "name": "BIG BELL", "what": "A JINGLE BELL's ring goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "loudbell", "name": "LOUD BELL", "what": "A JINGLE BELL hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "bellpurse", "name": "BELL PURSE", "what": "+1 coin for every bad guy a JINGLE BELL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbell", "name": "QUICK BELL", "what": "JINGLE BELLS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longjingle", "name": "LONG JINGLE", "what": "Bad guys stay jingled longer", "color": "5ec04a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebell", "name": "DOUBLE BELL", "what": "Every JINGLE BELL jingles one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "elfpurse", "name": "ELF PURSE", "what": "+2 coins every time the JINGLE BELL at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "elfbank", "name": "ELF BANK", "what": "The JINGLE BELL at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbook", "name": "BIG BOOK", "what": "A POP-UP BOOK's pages fly farther", "color": "3a8ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "scarybook", "name": "SCARY BOOK", "what": "A POP-UP BOOK hits bad guys harder", "color": "5ec04a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "bookpurse", "name": "BOOK PURSE", "what": "+1 coin for every bad guy a POP-UP BOOK reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbook", "name": "QUICK BOOK", "what": "POP-UP BOOKS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longstory", "name": "LONG STORY", "what": "Bad guys stay surprised longer", "color": "e8413b",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebook", "name": "DOUBLE BOOK", "what": "Every POP-UP BOOK pops one more time by itself", "color": "5ec04a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "shelfpurse", "name": "SHELF PURSE", "what": "+2 coins every time the POP-UP BOOK at home pays", "color": "8a5a2a",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "shelfbank", "name": "SHELF BANK", "what": "The POP-UP BOOK at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bighat", "name": "BIG HAT", "what": "A MAGIC HAT's sparkles fly farther", "color": "a85ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "tallhat", "name": "TALL HAT", "what": "A MAGIC HAT hits bad guys harder", "color": "23233a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "hatpurse", "name": "HAT PURSE", "what": "+1 coin for every bad guy a MAGIC HAT reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "swifthat", "name": "SWIFT HAT", "what": "MAGIC HATS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longpoof", "name": "LONG POOF", "what": "Bad guys keep their bunny ears longer", "color": "ff9ac4",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "twinhat", "name": "TWIN HAT", "what": "Every MAGIC HAT does its trick one more time by itself", "color": "a85ae8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "showpurse", "name": "SHOW PURSE", "what": "+2 coins every time the MAGIC HAT at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "showbank", "name": "SHOW BANK", "what": "The MAGIC HAT at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigcup", "name": "BIG CUP", "what": "A SPINNING TEACUP's wind goes farther", "color": "ff8ac0",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "fastcup", "name": "FAST CUP", "what": "A SPINNING TEACUP hits bad guys harder", "color": "3a8ae8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "cuppurse", "name": "CUP PURSE", "what": "+1 coin for every bad guy a SPINNING TEACUP reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickcup", "name": "QUICK CUP", "what": "SPINNING TEACUPS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longwhirl", "name": "LONG WHIRL", "what": "Bad guys stay dizzy longer", "color": "ffd23a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublecup", "name": "DOUBLE CUP", "what": "Every SPINNING TEACUP spins one more time by itself", "color": "ff8ac0",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "fairpurse", "name": "FAIR PURSE", "what": "+2 coins every time the SPINNING TEACUP at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "fairbank", "name": "FAIR BANK", "what": "The SPINNING TEACUP at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigsonar", "name": "BIG SONAR", "what": "A SONAR BUOY's ping goes farther", "color": "3ab8e8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "loudsonar", "name": "LOUD SONAR", "what": "A SONAR BUOY hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "sonarpurse", "name": "SONAR PURSE", "what": "+1 coin for every bad guy a SONAR BUOY reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicksonar", "name": "QUICK SONAR", "what": "SONAR BUOYS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longping", "name": "LONG PING", "what": "Bad guys' ears ring longer", "color": "8ad8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesonar", "name": "DOUBLE SONAR", "what": "Every SONAR BUOY pings one more time by itself", "color": "3ab8e8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "baypurse", "name": "BAY PURSE", "what": "+2 coins every time the SONAR BUOY at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "baybank", "name": "BAY BANK", "what": "The SONAR BUOY at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigtele", "name": "BIG TELE", "what": "A TELEPORTER PAD's beam goes farther", "color": "8a5aff",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongtele", "name": "STRONG TELE", "what": "A TELEPORTER PAD hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "telepurse", "name": "TELE PURSE", "what": "+1 coin for every bad guy a TELEPORTER PAD reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicktele", "name": "QUICK TELE", "what": "TELEPORTER PADS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longbeam", "name": "LONG BEAM", "what": "Bad guys stay mixed up longer", "color": "c4a8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubletele", "name": "DOUBLE TELE", "what": "Every TELEPORTER PAD warps one more time by itself", "color": "8a5aff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "deckpurse", "name": "DECK PURSE", "what": "+2 coins every time the TELEPORTER PAD at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "deckbank", "name": "DECK BANK", "what": "The TELEPORTER PAD at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbtn", "name": "BIG BUTTON", "what": "A GAME BUTTON's pixel wave goes farther", "color": "e8413b",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongbtn", "name": "STRONG BUTTON", "what": "A GAME BUTTON hits bad guys harder", "color": "c83a2a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "btnpurse", "name": "BUTTON PURSE", "what": "+1 coin for every bad guy a GAME BUTTON reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbtn", "name": "QUICK BUTTON", "what": "GAME BUTTONS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longpixel", "name": "LONG PIXEL", "what": "Bad guys stay scrambled longer", "color": "5ec04a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebtn", "name": "DOUBLE BLIP", "what": "Every GAME BUTTON blips one more time by itself", "color": "c88aff",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "pixelpurse", "name": "PIXEL PURSE", "what": "+2 coins every time the GAME BUTTON at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "pixelbank", "name": "PIXEL BANK", "what": "The GAME BUTTON at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigchoc", "name": "BIG CHOC", "what": "A CHOCOLATE FOUNTAIN's wave goes farther", "color": "8a5a3a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongchoc", "name": "STRONG CHOC", "what": "A CHOCOLATE FOUNTAIN hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "chocpurse", "name": "CHOC PURSE", "what": "+1 coin for every bad guy a CHOCOLATE FOUNTAIN reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickchoc", "name": "QUICK CHOC", "what": "CHOCOLATE FOUNTAINS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longfudge", "name": "LONG FUDGE", "what": "Bad guys stay fudgy longer", "color": "a86a3a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublechoc", "name": "DOUBLE CHOC", "what": "Every CHOCOLATE FOUNTAIN sploshes one more time by itself", "color": "f4a8c8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "chocopurse", "name": "CHOCO PURSE", "what": "+2 coins every time the CHOCOLATE FOUNTAIN at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "chocobank", "name": "CHOCO BANK", "what": "The CHOCOLATE FOUNTAIN at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigprism", "name": "BIG PRISM", "what": "A RAINBOW PRISM's light goes farther", "color": "c88aff",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongprism", "name": "STRONG PRISM", "what": "A RAINBOW PRISM hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "prismpurse", "name": "PRISM PURSE", "what": "+1 coin for every bad guy a RAINBOW PRISM reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickprism", "name": "QUICK PRISM", "what": "RAINBOW PRISMS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longrainbow", "name": "LONG RAINBOW", "what": "Bad guys stay rainbowed longer", "color": "5ec04a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleprism", "name": "DOUBLE PRISM", "what": "Every RAINBOW PRISM gleams one more time by itself", "color": "ff9a2e",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "huepurse", "name": "HUE PURSE", "what": "+2 coins every time the RAINBOW PRISM at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "huebank", "name": "HUE BANK", "what": "The RAINBOW PRISM at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigjar", "name": "BIG JAR", "what": "A FIREFLY JAR's fireflies go farther", "color": "e8ff8a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongjar", "name": "STRONG JAR", "what": "A FIREFLY JAR hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "bugpurse", "name": "FIREFLY PURSE", "what": "+1 coin for every bad guy a FIREFLY JAR reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickjar", "name": "QUICK JAR", "what": "FIREFLY JARS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsnooze", "name": "LONG SNOOZE", "what": "Bad guys stay sleepy longer", "color": "8a9ac8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublejar", "name": "DOUBLE GLOW", "what": "Every FIREFLY JAR flickers one more time by itself", "color": "c8ff5a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "duskpurse", "name": "DUSK PURSE", "what": "+2 coins every time the FIREFLY JAR at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "duskbank", "name": "DUSK BANK", "what": "The FIREFLY JAR at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigyarn", "name": "BIG YARN", "what": "A YARN BALL's yarn goes farther", "color": "f48ab8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongyarn", "name": "STRONG YARN", "what": "A YARN BALL hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "yarnpurse", "name": "YARN PURSE", "what": "+1 coin for every bad guy a YARN BALL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickyarn", "name": "QUICK YARN", "what": "YARN BALLS get ready again sooner", "color": "3a6ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longknot", "name": "LONG KNOT", "what": "Bad guys stay knotted longer", "color": "8ad8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleyarn", "name": "DOUBLE YARN", "what": "Every YARN BALL tangles one more time by itself", "color": "e86aa0",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "purrpurse", "name": "PURR PURSE", "what": "+2 coins every time the YARN BALL at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "purrbank", "name": "PURR BANK", "what": "The YARN BALL at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigprop", "name": "BIG PROPELLER", "what": "A PROPELLER's wind goes farther", "color": "e8413b",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongprop", "name": "STRONG PROPELLER", "what": "A PROPELLER hits bad guys harder", "color": "3a6ae8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "proppurse", "name": "PROP PURSE", "what": "+1 coin for every bad guy a PROPELLER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickprop", "name": "QUICK PROPELLER", "what": "PROPELLERS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsweep", "name": "LONG GUST", "what": "Bad guys stay windswept longer", "color": "b8bcc8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublewhirl", "name": "DOUBLE WHIRL", "what": "Every PROPELLER whirls one more time by itself", "color": "ff9a2e",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "jetpurse", "name": "JET PURSE", "what": "+2 coins every time the PROPELLER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "jetbank", "name": "JET BANK", "what": "The PROPELLER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "biggum", "name": "BIG GUM", "what": "A GUMBALL MACHINE's gum goes farther", "color": "ff6ab4",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "stronggum", "name": "STRONG GUM", "what": "A GUMBALL MACHINE hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "gumpurse", "name": "GUM PURSE", "what": "+1 coin for every bad guy a GUMBALL MACHINE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickgum", "name": "QUICK GUM", "what": "GUMBALL MACHINES get ready again sooner", "color": "3a8ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longgum", "name": "LONG GUM", "what": "Bad guys stay gummed longer", "color": "c88aff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublegum", "name": "DOUBLE BUBBLE", "what": "Every GUMBALL MACHINE pops one more time by itself", "color": "ff9a2e",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "chewpurse", "name": "CHEW PURSE", "what": "+2 coins every time the GUMBALL MACHINE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "chewbank", "name": "CHEW BANK", "what": "The GUMBALL MACHINE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigfrogup", "name": "BIG FROG", "what": "A BIG FROG's splash goes farther", "color": "5ec04a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongfrog", "name": "STRONG FROG", "what": "A BIG FROG hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "frogpurse", "name": "FROG PURSE", "what": "+1 coin for every bad guy a BIG FROG reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickfrog", "name": "QUICK FROG", "what": "BIG FROGS get ready again sooner", "color": "3a8ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longcroak", "name": "LONG SOAK", "what": "Bad guys stay soggy longer", "color": "8ad8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublefrog", "name": "DOUBLE CROAK", "what": "Every BIG FROG ribbits one more time by itself", "color": "4aa83a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "croakpurse", "name": "CROAK PURSE", "what": "+2 coins every time the BIG FROG at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "croakbank", "name": "CROAK BANK", "what": "The BIG FROG at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigtoast", "name": "BIG TOASTER", "what": "A TOASTER's butter goes farther", "color": "ffb43a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongtoast", "name": "STRONG TOASTER", "what": "A TOASTER hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "toastpurse", "name": "TOAST PURSE", "what": "+1 coin for every bad guy a TOASTER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicktoast", "name": "QUICK TOASTER", "what": "TOASTERS get ready again sooner", "color": "3a8ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longbutter", "name": "LONG BUTTER", "what": "Bad guys stay buttered longer", "color": "ffe680",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubletoast", "name": "DOUBLE TOAST", "what": "Every TOASTER pops one more time by itself", "color": "d89a4a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "brunchpurse", "name": "BRUNCH PURSE", "what": "+2 coins every time the TOASTER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "brunchbank", "name": "BRUNCH BANK", "what": "The TOASTER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigreg", "name": "BIG REGISTER", "what": "A CASH REGISTER's ring goes farther", "color": "3a8ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongreg", "name": "STRONG REGISTER", "what": "A CASH REGISTER hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "regpurse", "name": "TILL PURSE", "what": "+1 coin for every bad guy a CASH REGISTER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickreg", "name": "QUICK REGISTER", "what": "CASH REGISTERS get ready again sooner", "color": "5ec04a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longtag", "name": "STICKY TAGS", "what": "Bad guys stay price tagged longer", "color": "fdfdf4",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublereg", "name": "DOUBLE CHING", "what": "Every CASH REGISTER chings one more time by itself", "color": "ffb43a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "shoppurse", "name": "SHOP PURSE", "what": "+2 coins every time the CASH REGISTER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "shopbank", "name": "SHOP BANK", "what": "The CASH REGISTER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigring", "name": "BIG BELL", "what": "A SCHOOL BELL's ring goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardbell", "name": "HARD BELL", "what": "A SCHOOL BELL hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "lunchpurse", "name": "LUNCH PURSE", "what": "+1 coin for every bad guy a SCHOOL BELL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "fastbell", "name": "FAST BELL", "what": "SCHOOL BELLS get ready again sooner", "color": "3a8ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longchalk", "name": "LONG CHALK", "what": "Bad guys stay chalked longer", "color": "f4f4f0",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "twobell", "name": "DOUBLE RING", "what": "Every SCHOOL BELL rings one more time by itself", "color": "ffb43a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "recesspurse", "name": "RECESS PURSE", "what": "+2 coins every time the SCHOOL BELL at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "recessbank", "name": "RECESS BANK", "what": "The SCHOOL BELL at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbarrel", "name": "BIG BARREL", "what": "A BLUE BOMB BARREL's blast goes farther", "color": "3a6ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongbarrel", "name": "STRONG BARREL", "what": "A BLUE BOMB BARREL hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "barrelpurse", "name": "BARREL PURSE", "what": "+1 coin for every bad guy a BLUE BOMB BARREL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbarrel", "name": "QUICK BARREL", "what": "BLUE BOMB BARRELS get ready again sooner", "color": "8ab8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsoot", "name": "LONG SOOT", "what": "Bad guys stay sooty longer", "color": "3a3a4a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublekaboom", "name": "DOUBLE KA-BOOM", "what": "Every BLUE BOMB BARREL blows up one more time by itself", "color": "2a4ac8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "fusepurse", "name": "FUSE PURSE", "what": "+2 coins every time the BLUE BOMB BARREL at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "fusebank", "name": "FUSE BANK", "what": "The BLUE BOMB BARREL at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigpipe", "name": "BIG PIPE", "what": "A WARP PIPE's swirl goes farther", "color": "3ab84a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongpipe", "name": "STRONG PIPE", "what": "A WARP PIPE hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "swirlpurse", "name": "SWIRL PURSE", "what": "+1 coin for every bad guy a WARP PIPE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickpipe", "name": "QUICK PIPE", "what": "WARP PIPES get ready again sooner", "color": "3a8ae8",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longwarp", "name": "LONG WARP", "what": "Bad guys stay warped longer", "color": "8af07a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebloop", "name": "DOUBLE BLOOP", "what": "Every WARP PIPE bloops one more time by itself", "color": "2fc84a",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "plumbpurse", "name": "PLUMBER PURSE", "what": "+2 coins every time the WARP PIPE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "plumbbank", "name": "PLUMBER BANK", "what": "The WARP PIPE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigwasher", "name": "BIG WASHER", "what": "A WASHING MACHINE's suds go farther", "color": "2f9be8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongwasher", "name": "STRONG WASHER", "what": "A WASHING MACHINE hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "washerpurse", "name": "WASHER PURSE", "what": "+1 coin for every bad guy a WASHING MACHINE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickwasher", "name": "QUICK WASHER", "what": "WASHING MACHINES get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsuds", "name": "LONG SUDS", "what": "Bad guys stay sudsy longer", "color": "bfe6ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublespin", "name": "DOUBLE SPIN", "what": "Every WASHING MACHINE spins one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "sudspurse", "name": "SUDS PURSE", "what": "+2 coins every time the WASHING MACHINE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "sudsbank", "name": "SUDS BANK", "what": "The WASHING MACHINE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigcloud", "name": "BIG CLOUD", "what": "A RAIN CLOUD's rain goes farther", "color": "3a8ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "heavyrain", "name": "HEAVY RAIN", "what": "A RAIN CLOUD hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "rainpurse", "name": "RAIN PURSE", "what": "+1 coin for every bad guy a RAIN CLOUD reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickcloud", "name": "QUICK CLOUD", "what": "RAIN CLOUDS get ready again sooner", "color": "8ad0ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longdrench", "name": "LONG DRENCH", "what": "Bad guys stay drenched longer", "color": "6ab8f4",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubledrizzle", "name": "DOUBLE DRIZZLE", "what": "Every RAIN CLOUD rains one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "puddlepurse", "name": "PUDDLE PURSE", "what": "+2 coins every time the RAIN CLOUD at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "puddlebank", "name": "PUDDLE BANK", "what": "The RAIN CLOUD at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigtee", "name": "BIG TEE", "what": "A GIANT GOLF BALL's golf balls go farther", "color": "e8413b",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardswing", "name": "HARD SWING", "what": "A GIANT GOLF BALL hits bad guys harder", "color": "3a6ae8",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "teepurse", "name": "TEE PURSE", "what": "+1 coin for every bad guy a GIANT GOLF BALL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicktee", "name": "QUICK TEE", "what": "GIANT GOLF BALLS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longputt", "name": "LONG PUTT", "what": "Bad guys stay putted longer", "color": "5ec04a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublefore", "name": "DOUBLE FORE", "what": "Every GIANT GOLF BALL goes FORE one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "holepurse", "name": "HOLE PURSE", "what": "+2 coins every time the GIANT GOLF BALL at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "holebank", "name": "HOLE BANK", "what": "The GIANT GOLF BALL at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigcannon", "name": "BIG CANNON", "what": "A SNOWBALL CANNON's snowballs fly farther", "color": "3a8ae8",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardpack", "name": "HARD PACK", "what": "A SNOWBALL CANNON hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "cannonpurse", "name": "CANNON PURSE", "what": "+1 coin for every bad guy a SNOWBALL CANNON reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickcannon", "name": "QUICK CANNON", "what": "SNOWBALL CANNONS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longshiver", "name": "LONG SHIVER", "what": "Bad guys stay snowy longer", "color": "bfe8ff",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesplat", "name": "DOUBLE SPLAT", "what": "Every SNOWBALL CANNON fires one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "flurrypurse", "name": "FLURRY PURSE", "what": "+2 coins every time the SNOWBALL CANNON at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "flurrybank", "name": "FLURRY BANK", "what": "The SNOWBALL CANNON at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigbloom", "name": "BIG BLOOM", "what": "A SNEEZE FLOWER's pollen goes farther", "color": "ffd23a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongsneeze", "name": "STRONG SNEEZE", "what": "A SNEEZE FLOWER hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "pollenpurse", "name": "POLLEN PURSE", "what": "+1 coin for every bad guy a SNEEZE FLOWER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickbloom", "name": "QUICK BLOOM", "what": "SNEEZE FLOWERS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsniffle", "name": "LONG SNIFFLE", "what": "Bad guys stay sneezy longer", "color": "ffe04a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleachoo", "name": "DOUBLE ACHOO", "what": "Every SNEEZE FLOWER sneezes one more time by itself", "color": "ff6aa8",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "petalpurse", "name": "PETAL PURSE", "what": "+2 coins every time the SNEEZE FLOWER at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "petalbank", "name": "PETAL BANK", "what": "The SNEEZE FLOWER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigpalm", "name": "BIG PALM", "what": "A COCONUT PALM's coconuts roll farther", "color": "ff8a1e",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "strongpalm", "name": "STRONG PALM", "what": "A COCONUT PALM hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "palmpurse", "name": "PALM PURSE", "what": "+1 coin for every bad guy a COCONUT PALM reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickpalm", "name": "QUICK PALM", "what": "COCONUT PALMS grow new coconuts sooner", "color": "5ec04a",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longbonk", "name": "LONG BONK", "what": "Bad guys stay bonked longer", "color": "a8743e",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublebonk", "name": "DOUBLE BONK", "what": "Every COCONUT PALM shakes one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "luaupurse", "name": "LUAU PURSE", "what": "+2 coins every time the COCONUT PALM at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "luaubank", "name": "LUAU BANK", "what": "The COCONUT PALM at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "biggrill", "name": "BIG GRILL", "what": "A BURGER GRILL's smoke goes farther", "color": "ffb84a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hotgrill", "name": "HOT GRILL", "what": "A BURGER GRILL hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "grillpurse", "name": "GRILL PURSE", "what": "+1 coin for every bad guy a BURGER GRILL reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickgrill", "name": "QUICK GRILL", "what": "BURGER GRILLS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longsauce", "name": "LONG SAUCE", "what": "Bad guys stay saucy longer", "color": "ff6a4a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublesizzle", "name": "DOUBLE SIZZLE", "what": "Every BURGER GRILL sizzles one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "ketchuppurse", "name": "KETCHUP PURSE", "what": "+2 coins every time the BURGER GRILL at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "ketchupbank", "name": "KETCHUP BANK", "what": "The BURGER GRILL at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigpot", "name": "BIG POT", "what": "A SPAGHETTI POT's noodles fly farther", "color": "ffd86a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hotboil", "name": "HOT BOIL", "what": "A SPAGHETTI POT hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "pastapurse", "name": "PASTA PURSE", "what": "+1 coin for every bad guy a SPAGHETTI POT reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickboil", "name": "QUICK BOIL", "what": "SPAGHETTI POTS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longnoodle", "name": "LONG NOODLE", "what": "Bad guys stay noodled longer", "color": "f2c94a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleslurp", "name": "DOUBLE SLURP", "what": "Every SPAGHETTI POT slurps one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "meatballpurse", "name": "MEATBALL PURSE", "what": "+2 coins every time the SPAGHETTI POT at home pays", "color": "a0522d",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "meatballbank", "name": "MEATBALL BANK", "what": "The SPAGHETTI POT at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigplunge", "name": "BIG PLUNGER", "what": "A GIANT PLUNGER's air puff goes farther", "color": "8ad8ff",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardploop", "name": "HARD PLOOP", "what": "A GIANT PLUNGER hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "plungerpurse", "name": "PLUNGER PURSE", "what": "+1 coin for every bad guy a GIANT PLUNGER reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickplunge", "name": "QUICK PLUNGER", "what": "GIANT PLUNGERS get ready again sooner", "color": "5ab8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "stickyplunge", "name": "STICKY PLUNGER", "what": "Bad guys stay plunged longer", "color": "ff6a8a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleploop", "name": "DOUBLE PLOOP", "what": "Every GIANT PLUNGER ploops one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "flushpurse", "name": "FLUSH PURSE", "what": "+2 coins every time the GIANT PLUNGER at home pays", "color": "3a8ae8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "flushbank", "name": "FLUSH BANK", "what": "The GIANT PLUNGER at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "biglamp", "name": "BIG LAMP", "what": "A LIGHTHOUSE's beam goes farther", "color": "fff07a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "brightbeam", "name": "BRIGHT BEAM", "what": "A LIGHTHOUSE hits bad guys harder", "color": "ff9a2a",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "lamppurse", "name": "LAMP PURSE", "what": "+1 coin for every bad guy a LIGHTHOUSE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicklamp", "name": "QUICK LAMP", "what": "LIGHTHOUSES get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longglint", "name": "LONG GLINT", "what": "Bad guys stay dazzled longer", "color": "fff4a8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublewhooom", "name": "DOUBLE WHOOOM", "what": "Every LIGHTHOUSE shines one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "tidepurse", "name": "TIDE PURSE", "what": "+2 coins every time the LIGHTHOUSE at home pays", "color": "3a8ae8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "tidebank", "name": "TIDE BANK", "what": "The LIGHTHOUSE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigsauce", "name": "BIG SAUCE", "what": "A HOT SAUCE BOTTLE's spicy steam goes farther", "color": "ff8a3a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "extrahot", "name": "EXTRA HOT", "what": "A HOT SAUCE BOTTLE hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "saucepurse", "name": "SAUCE PURSE", "what": "+1 coin for every bad guy a HOT SAUCE BOTTLE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quicksauce", "name": "QUICK SAUCE", "what": "HOT SAUCE BOTTLES get ready again sooner", "color": "5ab8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longspicy", "name": "LONG SPICY", "what": "Bad guys stay spicy longer", "color": "ff6a4a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doublewhoosh", "name": "DOUBLE WHOOSH", "what": "Every HOT SAUCE BOTTLE whooshes one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "salsapurse", "name": "SALSA PURSE", "what": "+2 coins every time the HOT SAUCE BOTTLE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "salsabank", "name": "SALSA BANK", "what": "The HOT SAUCE BOTTLE at home pays 3 more times every visit", "color": "5ec04a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "bigpopper", "name": "BIG POPPER", "what": "A POPCORN MACHINE's popcorn flies farther", "color": "ffe27a",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hotpopper", "name": "HOT POPPER", "what": "A POPCORN MACHINE hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "popperpurse", "name": "POPPER PURSE", "what": "+1 coin for every bad guy a POPCORN MACHINE reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickpopper", "name": "QUICK POPPER", "what": "POPCORN MACHINES get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "extrabutter", "name": "EXTRA BUTTER", "what": "Bad guys stay buttered longer", "color": "ffc83a",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "extrapop", "name": "EXTRA POP", "what": "Every POPCORN MACHINE pops one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "kettlepurse", "name": "KETTLE PURSE", "what": "+2 coins every time the POPCORN MACHINE at home pays", "color": "e8413b",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "kettlebank", "name": "KETTLE BANK", "what": "The POPCORN MACHINE at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
	{"id": "widepump", "name": "WIDE PUMP", "what": "An AIR PUMP's air puffs go farther", "color": "9ee0ff",
		"levels": [{"gold": 10, "emerald": 3}, {"gold": 14, "emerald": 6, "diamond": 4}]},
	{"id": "hardpump", "name": "HARD PUMP", "what": "An AIR PUMP hits bad guys harder", "color": "e8413b",
		"levels": [{"stone": 40, "iron": 12}, {"iron": 18, "diamond": 5, "ruby": 5}]},
	{"id": "pumppurse", "name": "PUMP PURSE", "what": "+1 coin for every bad guy an AIR PUMP reaches", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "sapphire": 5}]},
	{"id": "quickpump", "name": "QUICK PUMP", "what": "AIR PUMPS get ready again sooner", "color": "8ad8ff",
		"levels": [{"iron": 10, "emerald": 3}, {"stone": 40, "iron": 14}]},
	{"id": "longpuffy", "name": "LONG PUFFY", "what": "Bad guys stay puffed up longer", "color": "ff7ab8",
		"levels": [{"iron": 12, "amethyst": 3}, {"iron": 16, "amethyst": 6, "diamond": 4}]},
	{"id": "doubleboing", "name": "DOUBLE BOING", "what": "Every AIR PUMP puffs one more time by itself", "color": "8a5bc4",
		"levels": [{"gold": 12, "amethyst": 4}, {"gold": 16, "amethyst": 8, "diamond": 6}]},
	{"id": "beachballpurse", "name": "BEACH BALL PURSE", "what": "+2 coins every time the AIR PUMP at home pays", "color": "3a8ae8",
		"levels": [{"gold": 10, "ruby": 3}, {"gold": 14, "ruby": 6, "sapphire": 5}]},
	{"id": "beachballbank", "name": "BEACH BALL BANK", "what": "The AIR PUMP at home pays 3 more times every visit", "color": "ffd23a",
		"levels": [{"gold": 8, "emerald": 3}, {"gold": 12, "emerald": 6, "amethyst": 5}]},
]
const COLS := 4
const PAGE := 8               # cards on the screen at once (MORE shows the next 8)


static func find(id: String) -> Dictionary:
	for it in ITEMS:
		if it.id == id:
			return it
	return {}


static func level(game, id: String) -> int:
	return clampi(int(game.gear.get(id, 0)), 0, find(id).levels.size())


static func maxed(game, id: String) -> bool:
	return level(game, id) >= find(id).levels.size()


## What the next level costs ({} when it's as good as it gets).
static func cost(game, id: String) -> Dictionary:
	return {} if maxed(game, id) else find(id).levels[level(game, id)]


static func can_make(game, id: String) -> bool:
	if maxed(game, id):
		return false
	var c := cost(game, id)
	for k in c:
		if int(game.ores.get(k, 0)) < int(c[k]):
			return false
	return true


static func make(game, id: String) -> bool:
	if not can_make(game, id):
		game.sfx("bonk", -4)
		return false
	var c := cost(game, id)
	for k in c:
		game.ores[k] -= int(c[k])
	game.gear[id] = level(game, id) + 1
	if id == "heart":
		game.hearts = game.max_hearts()
	game.sfx("heart")
	game.sfx("item", -4)
	game.hud.say(title(game, id) + "!", find(id).what + "!", 2.2)
	game.save_game(false)
	return true


## The name of what you have now (or of the first level).
static func title(game, id: String) -> String:
	var it := find(id)
	var lv := level(game, id)
	if it.has("names"):
		return it.names[clampi(lv - 1, 0, it.names.size() - 1)]
	return it.name if it.levels.size() == 1 or lv <= 1 else "%s %d" % [it.name, lv]


# ------------------------------------------------------------------ what the gear does
static func pick_power(game) -> int:
	return 1 + level(game, "pick")


static func jump_mult(game) -> float:
	return 1.0 + 0.05 * level(game, "boots")


static func coin_reach(game) -> float:
	return 0.9 + 1.3 * level(game, "magnet")


static func safe_time(game) -> float:
	return 1.4 + 0.6 * level(game, "armor")


static func extra_coins(game) -> int:
	return level(game, "charm")


static func speed_mult(game) -> float:
	return 1.0 + 0.06 * level(game, "shoes")


static func super_mult(game) -> float:
	return 1.0 + 0.4 * level(game, "battery")


## MEGA BOMBS: how much wider a BOOM FLOWER bomb's blast is.
static func boom_mult(game) -> float:
	return 1.0 + 0.35 * level(game, "bigbomb")


## STAR CLOCK: how much longer timed power-ups last.
static func time_mult(game) -> float:
	return 1.0 + 0.25 * level(game, "clock")


## LUCKY TICKET: extra free spins of the PRIZE WHEEL per visit.
static func free_spins(game) -> int:
	return level(game, "ticket")


## BOWLING GLOVE: how much wider the bowling bomb's boom is (blocks).
static func bowl_blast(game) -> float:
	return 0.35 * level(game, "glove")


## GOLD PINS: extra coins for every bowling pin.
static func pin_coins(game) -> int:
	return 2 * level(game, "goldpins")


## SUPER SPRINGS: how much harder trampolines throw you.
static func spring_mult(game) -> float:
	return 1.0 + 0.12 * level(game, "springs")


## KICKING BOOTS: how much wider a kicked BOMB BALL's boom is (blocks).
static func kick_blast(game) -> float:
	return 0.5 * level(game, "kickboots")


## BIG TNT: how much wider a TNT barrel's KABOOM is (blocks).
static func tnt_blast(game) -> float:
	return 0.6 * level(game, "bigtnt")


## QUICK DELIVERY: bomb balls and TNT barrels take this much of their usual time to come back.
static func back_mult(game) -> float:
	return 1.0 - 0.3 * level(game, "quick")


## BOOM BANK: coins for every bad guy a bomb ball or TNT boom hits.
static func boom_coins(game) -> int:
	return 3 * level(game, "boombank")


static func pay_boom(game, at: Vector3, hits: int) -> void:
	var got: int = hits * boom_coins(game)
	if got > 0:
		game.coins += got
		game.fx.text(at + Vector3(0, 3.4, 0), "BOOM BANK +%d" % got, Color("ffd23a"), 48, 1.2)


## LASSO: how much longer a dizzy boss stays dizzy (seconds).
static func dizzy_more(game) -> float:
	return 1.0 * level(game, "lasso")


## REF'S WHISTLE: the GOAL KICK keeper slides at this much of his usual speed.
static func keeper_mult(game) -> float:
	return 1.0 - 0.15 * level(game, "whistle")


## GOLDEN BALL: extra coins for every goal.
static func goal_coins(game) -> int:
	return 3 * level(game, "goldball")


## LUCKY GEM: extra gems for a bowling STRIKE or 5 goals in a row.
static func bonus_gems(game) -> int:
	return level(game, "luckygem")


## SUPER MAGNET: how much farther a GIANT MAGNET pulls (blocks).
static func magnet_pull(game) -> float:
	return 2.0 * level(game, "bigmagnet")


## EXTRA STICKY HONEY: how much longer a bad guy stays stuck in honey (seconds).
static func honey_more(game) -> float:
	return 1.5 * level(game, "stickyhoney")


## BLUE CLOCK: how much longer the blue coins stay (seconds).
static func blue_time(game) -> float:
	return 3.0 * level(game, "blueclock")


## BLUE PURSE: how much more a blue coin is worth.
static func blue_worth(game) -> int:
	return 2 * level(game, "bluepurse")


## HARD HAT: a THUMPER landing on you doesn't hurt.
static func hard_hat(game) -> bool:
	return level(game, "hardhat") > 0


## SQUASH CUP: extra coins for every bad guy a THUMPER squashes.
static func squash_coins(game) -> int:
	return 3 * level(game, "squashcup")


## BOP GLOVE: extra coins for every bop.
static func bop_coins(game) -> int:
	return level(game, "bopglove")


## LONG ROUND: how much longer a round of BOP THE KRAGS is (seconds).
static func bop_time(game) -> float:
	return 5.0 * level(game, "boptimer")


## LONG FREEZE: how much longer a STOP CLOCK freezes the bad guys (seconds).
static func clock_more(game) -> float:
	return 2.0 * level(game, "longfreeze")


## QUICK WIND: STOP CLOCKS rest this much of their usual time.
static func clock_rest(game) -> float:
	return 1.0 - 0.25 * level(game, "quickwind")


## BIG BANG: how much bigger a FIRECRACKER BOX's blast is (blocks).
static func cracker_more(game) -> float:
	return 1.0 * level(game, "bigbang")


## SHORT FUSE: how much shorter a FIRECRACKER BOX's fuse is (seconds).
static func fuse_less(game) -> float:
	return 0.5 * level(game, "shortfuse")


## PARTY BOX: coins for every bad guy a FIRECRACKER BOX blows away.
static func cracker_coins(game) -> int:
	return 3 * level(game, "partybox")


## TICK TOCK PURSE: coins for every bad guy a STOP CLOCK freezes.
static func freeze_coins(game) -> int:
	return 2 * level(game, "tickpurse")


## PET BACKPACK: how many more coins (or ores, or gems) a pet finds each time.
static func pet_more(game) -> int:
	return level(game, "petbag")


## DINO SADDLE: DASH THE DINO runs this much faster.
static func dash_mult(game) -> float:
	return 1.0 + 0.1 * level(game, "saddle")


## BIG SPOUT: how much faster a GEYSER throws you up.
static func geyser_up(game) -> float:
	return 3.0 * level(game, "bigspout")


## BUSY GEYSERS: GEYSERS rest this much of their usual time.
static func geyser_rest(game) -> float:
	return 1.0 - 0.25 * level(game, "busygeyser")


## SPLASH PURSE: coins for every bad guy a GEYSER throws.
static func geyser_coins(game) -> int:
	return 3 * level(game, "splashpurse")


## EXPRESS TRAIN: TRAIN LEVERS rest this much of their usual time.
static func train_rest(game) -> float:
	return 1.0 - 0.3 * level(game, "express")


## COWCATCHER: how much wider a TRAIN's path is (blocks, each side).
static func train_wide(game) -> float:
	return 0.6 * level(game, "cowcatcher")


## HEAVY TRAIN: how much harder a TRAIN bonks.
static func train_dmg(game) -> int:
	return 3 * level(game, "heavytrain")


## GOLDEN TICKET: coins for every bad guy a TRAIN bonks.
static func train_coins(game) -> int:
	return 3 * level(game, "goldticket")


## FAST CRANK: CATAPULTS wind back in this much of their usual time.
static func catapult_rest(game) -> float:
	return 1.0 - 0.3 * level(game, "fastcrank")


## BIG ROCK: how much wider a CATAPULT rock's landing is (blocks).
static func rock_wide(game) -> float:
	return 0.8 * level(game, "bigrock")


## HEAVY ROCK: how much harder a rock hits.
static func rock_dmg(game) -> int:
	return 3 * level(game, "heavyrock")


## KNIGHT'S PURSE: coins for every bad guy a rock squashes.
static func rock_coins(game) -> int:
	return 3 * level(game, "knightpurse")


## LONG LIGHTNING: how many more bad guys THUNDER jumps to.
static func bolt_more(game) -> int:
	return level(game, "longbolt")


## FAR LIGHTNING: how much farther THUNDER jumps (blocks).
static func bolt_far(game) -> float:
	return 2.0 * level(game, "farbolt")


## SKY TRAIN PASS: more coins for a whole lap.
static func sky_coins(game) -> int:
	return 5 * level(game, "skypass")


## FAST SKY TRAIN: a lap takes this much of its usual time.
static func sky_lap(game) -> float:
	return 1.0 - 0.2 * level(game, "fastsky")


## BIG DRUM / LOUD BOOM / DRUM PURSE / QUICK BEAT / LONG DANCE / DOUBLE BOOM (JUNGLE DRUMS).
static func drum_far(game) -> float:
	return 1.5 * level(game, "bigdrum")


static func drum_dmg(game) -> int:
	return 2 * level(game, "loudboom")


static func drum_coins(game) -> int:
	return level(game, "drumpurse")


static func drum_cool(game) -> float:
	return 1.2 * level(game, "quickbeat")


static func drum_stun(game) -> float:
	return 1.0 * level(game, "longdance")


static func drum_echo(game) -> int:
	return level(game, "doubleboom")


## BONGO PURSE: more coins every time the BONGO DRUMS at home pay.
static func bongo_coins(game) -> int:
	return 2 * level(game, "bongopurse")


## BONGO BANK: how many more times the BONGO DRUMS at home pay every visit.
static func bongo_more(game) -> int:
	return 3 * level(game, "bongobank")


## WIDE PUMP / HARD PUMP / PUMP PURSE / QUICK PUMP / LONG PUFFY / DOUBLE BOING (AIR PUMPS).
static func boingo_far(game) -> float:
	return 1.5 * level(game, "widepump")


static func boingo_dmg(game) -> int:
	return 2 * level(game, "hardpump")


static func boingo_coins(game) -> int:
	return level(game, "pumppurse")


static func boingo_cool(game) -> float:
	return 1.2 * level(game, "quickpump")


static func boingo_stun(game) -> float:
	return 1.0 * level(game, "longpuffy")


static func boingo_echo(game) -> int:
	return level(game, "doubleboing")


## BEACH BALL PURSE: more coins every time the AIR PUMP at home pays.
static func inflate_coins(game) -> int:
	return 2 * level(game, "beachballpurse")


## BEACH BALL BANK: how many more times the AIR PUMP at home pays every visit.
static func inflate_more(game) -> int:
	return 3 * level(game, "beachballbank")


## BIG POPPER / HOT POPPER / POPPER PURSE / QUICK POPPER / EXTRA BUTTER / EXTRA POP (POPCORN MACHINES).
static func poppity_far(game) -> float:
	return 1.5 * level(game, "bigpopper")


static func poppity_dmg(game) -> int:
	return 2 * level(game, "hotpopper")


static func poppity_coins(game) -> int:
	return level(game, "popperpurse")


static func poppity_cool(game) -> float:
	return 1.2 * level(game, "quickpopper")


static func poppity_stun(game) -> float:
	return 1.0 * level(game, "extrabutter")


static func poppity_echo(game) -> int:
	return level(game, "extrapop")


## KETTLE PURSE: more coins every time the POPCORN MACHINE at home pays.
static func kettle_coins(game) -> int:
	return 2 * level(game, "kettlepurse")


## KETTLE BANK: how many more times the POPCORN MACHINE at home pays every visit.
static func kettle_more(game) -> int:
	return 3 * level(game, "kettlebank")


## BIG SAUCE / EXTRA HOT / SAUCE PURSE / QUICK SAUCE / LONG SPICY / DOUBLE WHOOSH (HOT SAUCE BOTTLES).
static func spicy_far(game) -> float:
	return 1.5 * level(game, "bigsauce")


static func spicy_dmg(game) -> int:
	return 2 * level(game, "extrahot")


static func spicy_coins(game) -> int:
	return level(game, "saucepurse")


static func spicy_cool(game) -> float:
	return 1.2 * level(game, "quicksauce")


static func spicy_stun(game) -> float:
	return 1.0 * level(game, "longspicy")


static func spicy_echo(game) -> int:
	return level(game, "doublewhoosh")


## SALSA PURSE: more coins every time the HOT SAUCE BOTTLE at home pays.
static func salsa_coins(game) -> int:
	return 2 * level(game, "salsapurse")


## SALSA BANK: how many more times the HOT SAUCE BOTTLE at home pays every visit.
static func salsa_more(game) -> int:
	return 3 * level(game, "salsabank")


## BIG LAMP / BRIGHT BEAM / LAMP PURSE / QUICK LAMP / LONG GLINT / DOUBLE WHOOOM (LIGHTHOUSES).
static func lumo_far(game) -> float:
	return 1.5 * level(game, "biglamp")


static func lumo_dmg(game) -> int:
	return 2 * level(game, "brightbeam")


static func lumo_coins(game) -> int:
	return level(game, "lamppurse")


static func lumo_cool(game) -> float:
	return 1.2 * level(game, "quicklamp")


static func lumo_stun(game) -> float:
	return 1.0 * level(game, "longglint")


static func lumo_echo(game) -> int:
	return level(game, "doublewhooom")


## TIDE PURSE: more coins every time the LIGHTHOUSE at home pays.
static func foghorn_coins(game) -> int:
	return 2 * level(game, "tidepurse")


## TIDE BANK: how many more times the LIGHTHOUSE at home pays every visit.
static func foghorn_more(game) -> int:
	return 3 * level(game, "tidebank")


## BIG PLUNGER / HARD PLOOP / PLUNGER PURSE / QUICK PLUNGER / STICKY PLUNGER / DOUBLE PLOOP (GIANT PLUNGERS).
static func ploop_far(game) -> float:
	return 1.5 * level(game, "bigplunge")


static func ploop_dmg(game) -> int:
	return 2 * level(game, "hardploop")


static func ploop_coins(game) -> int:
	return level(game, "plungerpurse")


static func ploop_cool(game) -> float:
	return 1.2 * level(game, "quickplunge")


static func ploop_stun(game) -> float:
	return 1.0 * level(game, "stickyplunge")


static func ploop_echo(game) -> int:
	return level(game, "doubleploop")


## FLUSH PURSE: more coins every time the GIANT PLUNGER at home pays.
static func flush_coins(game) -> int:
	return 2 * level(game, "flushpurse")


## FLUSH BANK: how many more times the GIANT PLUNGER at home pays every visit.
static func flush_more(game) -> int:
	return 3 * level(game, "flushbank")


## BIG POT / HOT BOIL / PASTA PURSE / QUICK BOIL / LONG NOODLE / DOUBLE SLURP (SPAGHETTI POTS).
static func noodly_far(game) -> float:
	return 1.5 * level(game, "bigpot")


static func noodly_dmg(game) -> int:
	return 2 * level(game, "hotboil")


static func noodly_coins(game) -> int:
	return level(game, "pastapurse")


static func noodly_cool(game) -> float:
	return 1.2 * level(game, "quickboil")


static func noodly_stun(game) -> float:
	return 1.0 * level(game, "longnoodle")


static func noodly_echo(game) -> int:
	return level(game, "doubleslurp")


## MEATBALL PURSE: more coins every time the SPAGHETTI POT at home pays.
static func linguine_coins(game) -> int:
	return 2 * level(game, "meatballpurse")


## MEATBALL BANK: how many more times the SPAGHETTI POT at home pays every visit.
static func linguine_more(game) -> int:
	return 3 * level(game, "meatballbank")


## BIG GRILL / HOT GRILL / GRILL PURSE / QUICK GRILL / LONG SAUCE / DOUBLE SIZZLE (BURGER GRILLS).
static func sizzle_far(game) -> float:
	return 1.5 * level(game, "biggrill")


static func sizzle_dmg(game) -> int:
	return 2 * level(game, "hotgrill")


static func sizzle_coins(game) -> int:
	return level(game, "grillpurse")


static func sizzle_cool(game) -> float:
	return 1.2 * level(game, "quickgrill")


static func sizzle_stun(game) -> float:
	return 1.0 * level(game, "longsauce")


static func sizzle_echo(game) -> int:
	return level(game, "doublesizzle")


## KETCHUP PURSE: more coins every time the BURGER GRILL at home pays.
static func ketchup_coins(game) -> int:
	return 2 * level(game, "ketchuppurse")


## KETCHUP BANK: how many more times the BURGER GRILL at home pays every visit.
static func ketchup_more(game) -> int:
	return 3 * level(game, "ketchupbank")


## BIG PALM / STRONG PALM / PALM PURSE / QUICK PALM / LONG BONK / DOUBLE BONK (COCONUT PALMS).
static func coconut_far(game) -> float:
	return 1.5 * level(game, "bigpalm")


static func coconut_dmg(game) -> int:
	return 2 * level(game, "strongpalm")


static func coconut_coins(game) -> int:
	return level(game, "palmpurse")


static func coconut_cool(game) -> float:
	return 1.2 * level(game, "quickpalm")


static func coconut_stun(game) -> float:
	return 1.0 * level(game, "longbonk")


static func coconut_echo(game) -> int:
	return level(game, "doublebonk")


## LUAU PURSE: more coins every time the COCONUT PALM at home pays.
static func luau_coins(game) -> int:
	return 2 * level(game, "luaupurse")


## LUAU BANK: how many more times the COCONUT PALM at home pays every visit.
static func luau_more(game) -> int:
	return 3 * level(game, "luaubank")


## BIG BLOOM / STRONG SNEEZE / POLLEN PURSE / QUICK BLOOM / LONG SNIFFLE / DOUBLE ACHOO (SNEEZE FLOWERS).
static func achoo_far(game) -> float:
	return 1.5 * level(game, "bigbloom")


static func achoo_dmg(game) -> int:
	return 2 * level(game, "strongsneeze")


static func achoo_coins(game) -> int:
	return level(game, "pollenpurse")


static func achoo_cool(game) -> float:
	return 1.2 * level(game, "quickbloom")


static func achoo_stun(game) -> float:
	return 1.0 * level(game, "longsniffle")


static func achoo_echo(game) -> int:
	return level(game, "doubleachoo")


## PETAL PURSE: more coins every time the SNEEZE FLOWER at home pays.
static func petal_coins(game) -> int:
	return 2 * level(game, "petalpurse")


## PETAL BANK: how many more times the SNEEZE FLOWER at home pays every visit.
static func petal_more(game) -> int:
	return 3 * level(game, "petalbank")


## BIG CANNON / HARD PACK / CANNON PURSE / QUICK CANNON / LONG SHIVER / DOUBLE SPLAT (SNOWBALL CANNONS).
static func splat_far(game) -> float:
	return 1.5 * level(game, "bigcannon")


static func splat_dmg(game) -> int:
	return 2 * level(game, "hardpack")


static func splat_coins(game) -> int:
	return level(game, "cannonpurse")


static func splat_cool(game) -> float:
	return 1.2 * level(game, "quickcannon")


static func splat_stun(game) -> float:
	return 1.0 * level(game, "longshiver")


static func splat_echo(game) -> int:
	return level(game, "doublesplat")


## FLURRY PURSE: more coins every time the SNOWBALL CANNON at home pays.
static func flurry_coins(game) -> int:
	return 2 * level(game, "flurrypurse")


## FLURRY BANK: how many more times the SNOWBALL CANNON at home pays every visit.
static func flurry_more(game) -> int:
	return 3 * level(game, "flurrybank")


## BIG TEE / HARD SWING / TEE PURSE / QUICK TEE / LONG PUTT / DOUBLE FORE (GIANT GOLF BALLS).
static func fore_far(game) -> float:
	return 1.5 * level(game, "bigtee")


static func fore_dmg(game) -> int:
	return 2 * level(game, "hardswing")


static func fore_coins(game) -> int:
	return level(game, "teepurse")


static func fore_cool(game) -> float:
	return 1.2 * level(game, "quicktee")


static func fore_stun(game) -> float:
	return 1.0 * level(game, "longputt")


static func fore_echo(game) -> int:
	return level(game, "doublefore")


## HOLE PURSE: more coins every time the GIANT GOLF BALL at home pays.
static func putt_coins(game) -> int:
	return 2 * level(game, "holepurse")


## HOLE BANK: how many more times the GIANT GOLF BALL at home pays every visit.
static func putt_more(game) -> int:
	return 3 * level(game, "holebank")


## BIG CLOUD / HEAVY RAIN / RAIN PURSE / QUICK CLOUD / LONG DRENCH / DOUBLE DRIZZLE (RAIN CLOUDS).
static func drizzle_far(game) -> float:
	return 1.5 * level(game, "bigcloud")


static func drizzle_dmg(game) -> int:
	return 2 * level(game, "heavyrain")


static func drizzle_coins(game) -> int:
	return level(game, "rainpurse")


static func drizzle_cool(game) -> float:
	return 1.2 * level(game, "quickcloud")


static func drizzle_stun(game) -> float:
	return 1.0 * level(game, "longdrench")


static func drizzle_echo(game) -> int:
	return level(game, "doubledrizzle")


## PUDDLE PURSE: more coins every time the RAIN CLOUD at home pays.
static func puddle_coins(game) -> int:
	return 2 * level(game, "puddlepurse")


## PUDDLE BANK: how many more times the RAIN CLOUD at home pays every visit.
static func puddle_more(game) -> int:
	return 3 * level(game, "puddlebank")


## BIG WASHER / STRONG WASHER / WASHER PURSE / QUICK WASHER / LONG SUDS / DOUBLE SPIN (WASHING MACHINES).
static func wash_far(game) -> float:
	return 1.5 * level(game, "bigwasher")


static func wash_dmg(game) -> int:
	return 2 * level(game, "strongwasher")


static func wash_coins(game) -> int:
	return level(game, "washerpurse")


static func wash_cool(game) -> float:
	return 1.2 * level(game, "quickwasher")


static func wash_stun(game) -> float:
	return 1.0 * level(game, "longsuds")


static func wash_echo(game) -> int:
	return level(game, "doublespin")


## SUDS PURSE: more coins every time the WASHING MACHINE at home pays.
static func suds_coins(game) -> int:
	return 2 * level(game, "sudspurse")


## SUDS BANK: how many more times the WASHING MACHINE at home pays every visit.
static func suds_more(game) -> int:
	return 3 * level(game, "sudsbank")


## BIG PIPE / STRONG PIPE / SWIRL PURSE / QUICK PIPE / LONG WARP / DOUBLE BLOOP (WARP PIPES).
static func warp_far(game) -> float:
	return 1.5 * level(game, "bigpipe")


static func warp_dmg(game) -> int:
	return 2 * level(game, "strongpipe")


static func warp_coins(game) -> int:
	return level(game, "swirlpurse")


static func warp_cool(game) -> float:
	return 1.2 * level(game, "quickpipe")


static func warp_stun(game) -> float:
	return 1.0 * level(game, "longwarp")


static func warp_echo(game) -> int:
	return level(game, "doublebloop")


## PLUMBER PURSE: more coins every time the WARP PIPE at home pays.
static func plumb_coins(game) -> int:
	return 2 * level(game, "plumbpurse")


## PLUMBER BANK: how many more times the WARP PIPE at home pays every visit.
static func plumb_more(game) -> int:
	return 3 * level(game, "plumbbank")


## BIG BARREL / STRONG BARREL / BARREL PURSE / QUICK BARREL / LONG SOOT / DOUBLE KA-BOOM (BLUE BOMB BARRELS).
static func kaboom_far(game) -> float:
	return 1.5 * level(game, "bigbarrel")


static func kaboom_dmg(game) -> int:
	return 2 * level(game, "strongbarrel")


static func kaboom_coins(game) -> int:
	return level(game, "barrelpurse")


static func kaboom_cool(game) -> float:
	return 1.2 * level(game, "quickbarrel")


static func kaboom_stun(game) -> float:
	return 1.0 * level(game, "longsoot")


static func kaboom_echo(game) -> int:
	return level(game, "doublekaboom")


## FUSE PURSE: more coins every time the BLUE BOMB BARREL at home pays.
static func fuse_coins(game) -> int:
	return 2 * level(game, "fusepurse")


## FUSE BANK: how many more times the BLUE BOMB BARREL at home pays every visit.
static func fuse_more(game) -> int:
	return 3 * level(game, "fusebank")


## BIG BELL / HARD BELL / LUNCH PURSE / FAST BELL / LONG CHALK / DOUBLE RING (SCHOOL BELLS).
static func school_far(game) -> float:
	return 1.5 * level(game, "bigring")


static func school_dmg(game) -> int:
	return 2 * level(game, "hardbell")


static func school_coins(game) -> int:
	return level(game, "lunchpurse")


static func school_cool(game) -> float:
	return 1.2 * level(game, "fastbell")


static func school_stun(game) -> float:
	return 1.0 * level(game, "longchalk")


static func school_echo(game) -> int:
	return level(game, "twobell")


## RECESS PURSE: more coins every time the SCHOOL BELL at home pays.
static func recess_coins(game) -> int:
	return 2 * level(game, "recesspurse")


## RECESS BANK: how many more times the SCHOOL BELL at home pays every visit.
static func recess_more(game) -> int:
	return 3 * level(game, "recessbank")


## BIG REGISTER / STRONG REGISTER / TILL PURSE / QUICK REGISTER / STICKY TAGS / DOUBLE CHING (CASH REGISTERS).
static func cash_far(game) -> float:
	return 1.5 * level(game, "bigreg")


static func cash_dmg(game) -> int:
	return 2 * level(game, "strongreg")


static func cash_coins(game) -> int:
	return level(game, "regpurse")


static func cash_cool(game) -> float:
	return 1.2 * level(game, "quickreg")


static func cash_stun(game) -> float:
	return 1.0 * level(game, "longtag")


static func cash_echo(game) -> int:
	return level(game, "doublereg")


## SHOP PURSE: more coins every time the CASH REGISTER at home pays.
static func shop_coins(game) -> int:
	return 2 * level(game, "shoppurse")


## SHOP BANK: how many more times the CASH REGISTER at home pays every visit.
static func shop_more(game) -> int:
	return 3 * level(game, "shopbank")


## BIG TOASTER / STRONG TOASTER / TOAST PURSE / QUICK TOASTER / LONG BUTTER / DOUBLE TOAST (TOASTERS).
static func toast_far(game) -> float:
	return 1.5 * level(game, "bigtoast")


static func toast_dmg(game) -> int:
	return 2 * level(game, "strongtoast")


static func toast_coins(game) -> int:
	return level(game, "toastpurse")


static func toast_cool(game) -> float:
	return 1.2 * level(game, "quicktoast")


static func toast_stun(game) -> float:
	return 1.0 * level(game, "longbutter")


static func toast_echo(game) -> int:
	return level(game, "doubletoast")


## BRUNCH PURSE: more coins every time the TOASTER at home pays.
static func brunch_coins(game) -> int:
	return 2 * level(game, "brunchpurse")


## BRUNCH BANK: how many more times the TOASTER at home pays every visit.
static func brunch_more(game) -> int:
	return 3 * level(game, "brunchbank")


## BIG FROG / STRONG FROG / FROG PURSE / QUICK FROG / LONG SOAK / DOUBLE CROAK (BIG FROGS).
static func frog_far(game) -> float:
	return 1.5 * level(game, "bigfrogup")


static func frog_dmg(game) -> int:
	return 2 * level(game, "strongfrog")


static func frog_coins(game) -> int:
	return level(game, "frogpurse")


static func frog_cool(game) -> float:
	return 1.2 * level(game, "quickfrog")


static func frog_stun(game) -> float:
	return 1.0 * level(game, "longcroak")


static func frog_echo(game) -> int:
	return level(game, "doublefrog")


## CROAK PURSE: more coins every time the BIG FROG at home pays.
static func croak_coins(game) -> int:
	return 2 * level(game, "croakpurse")


## CROAK BANK: how many more times the BIG FROG at home pays every visit.
static func croak_more(game) -> int:
	return 3 * level(game, "croakbank")


## BIG GUM / STRONG GUM / GUM PURSE / QUICK GUM / LONG GUM / DOUBLE BUBBLE (GUMBALL MACHINES).
static func gum_far(game) -> float:
	return 1.5 * level(game, "biggum")


static func gum_dmg(game) -> int:
	return 2 * level(game, "stronggum")


static func gum_coins(game) -> int:
	return level(game, "gumpurse")


static func gum_cool(game) -> float:
	return 1.2 * level(game, "quickgum")


static func gum_stun(game) -> float:
	return 1.0 * level(game, "longgum")


static func gum_echo(game) -> int:
	return level(game, "doublegum")


## CHEW PURSE: more coins every time the GUMBALL MACHINE at home pays.
static func chew_coins(game) -> int:
	return 2 * level(game, "chewpurse")


## CHEW BANK: how many more times the GUMBALL MACHINE at home pays every visit.
static func chew_more(game) -> int:
	return 3 * level(game, "chewbank")


## BIG PROPELLER / STRONG PROPELLER / PROP PURSE / QUICK PROPELLER / LONG GUST / DOUBLE WHIRL (PROPELLERS).
static func propel_far(game) -> float:
	return 1.5 * level(game, "bigprop")


static func propel_dmg(game) -> int:
	return 2 * level(game, "strongprop")


static func propel_coins(game) -> int:
	return level(game, "proppurse")


static func propel_cool(game) -> float:
	return 1.2 * level(game, "quickprop")


static func propel_stun(game) -> float:
	return 1.0 * level(game, "longsweep")


static func propel_echo(game) -> int:
	return level(game, "doublewhirl")


## JET PURSE: more coins every time the PROPELLER at home pays.
static func jet_coins(game) -> int:
	return 2 * level(game, "jetpurse")


## JET BANK: how many more times the PROPELLER at home pays every visit.
static func jet_more(game) -> int:
	return 3 * level(game, "jetbank")


## BIG YARN / STRONG YARN / YARN PURSE / QUICK YARN / LONG KNOT / DOUBLE YARN (YARN BALLS).
static func yarn_far(game) -> float:
	return 1.5 * level(game, "bigyarn")


static func yarn_dmg(game) -> int:
	return 2 * level(game, "strongyarn")


static func yarn_coins(game) -> int:
	return level(game, "yarnpurse")


static func yarn_cool(game) -> float:
	return 1.2 * level(game, "quickyarn")


static func yarn_stun(game) -> float:
	return 1.0 * level(game, "longknot")


static func yarn_echo(game) -> int:
	return level(game, "doubleyarn")


## PURR PURSE: more coins every time the YARN BALL at home pays.
static func purr_coins(game) -> int:
	return 2 * level(game, "purrpurse")


## PURR BANK: how many more times the YARN BALL at home pays every visit.
static func purr_more(game) -> int:
	return 3 * level(game, "purrbank")


## BIG JAR / STRONG JAR / FIREFLY PURSE / QUICK JAR / LONG SNOOZE / DOUBLE GLOW (FIREFLY JARS).
static func ffly_far(game) -> float:
	return 1.5 * level(game, "bigjar")


static func ffly_dmg(game) -> int:
	return 2 * level(game, "strongjar")


static func ffly_coins(game) -> int:
	return level(game, "bugpurse")


static func ffly_cool(game) -> float:
	return 1.2 * level(game, "quickjar")


static func ffly_stun(game) -> float:
	return 1.0 * level(game, "longsnooze")


static func ffly_echo(game) -> int:
	return level(game, "doublejar")


## DUSK PURSE: more coins every time the FIREFLY JAR at home pays.
static func dusk_coins(game) -> int:
	return 2 * level(game, "duskpurse")


## DUSK BANK: how many more times the FIREFLY JAR at home pays every visit.
static func dusk_more(game) -> int:
	return 3 * level(game, "duskbank")


## BIG PRISM / STRONG PRISM / PRISM PURSE / QUICK PRISM / LONG RAINBOW / DOUBLE PRISM (RAINBOW PRISMS).
static func prism_far(game) -> float:
	return 1.5 * level(game, "bigprism")


static func prism_dmg(game) -> int:
	return 2 * level(game, "strongprism")


static func prism_coins(game) -> int:
	return level(game, "prismpurse")


static func prism_cool(game) -> float:
	return 1.2 * level(game, "quickprism")


static func prism_stun(game) -> float:
	return 1.0 * level(game, "longrainbow")


static func prism_echo(game) -> int:
	return level(game, "doubleprism")


## HUE PURSE: more coins every time the RAINBOW PRISM at home pays.
static func hue_coins(game) -> int:
	return 2 * level(game, "huepurse")


## HUE BANK: how many more times the RAINBOW PRISM at home pays every visit.
static func hue_more(game) -> int:
	return 3 * level(game, "huebank")


## BIG CHOC / STRONG CHOC / CHOC PURSE / QUICK CHOC / LONG FUDGE / DOUBLE CHOC (CHOCOLATE FOUNTAINS).
static func choc_far(game) -> float:
	return 1.5 * level(game, "bigchoc")


static func choc_dmg(game) -> int:
	return 2 * level(game, "strongchoc")


static func choc_coins(game) -> int:
	return level(game, "chocpurse")


static func choc_cool(game) -> float:
	return 1.2 * level(game, "quickchoc")


static func choc_stun(game) -> float:
	return 1.0 * level(game, "longfudge")


static func choc_echo(game) -> int:
	return level(game, "doublechoc")


## CHOCO PURSE: more coins every time the CHOCOLATE FOUNTAIN at home pays.
static func choco_coins(game) -> int:
	return 2 * level(game, "chocopurse")


## CHOCO BANK: how many more times the CHOCOLATE FOUNTAIN at home pays every visit.
static func choco_more(game) -> int:
	return 3 * level(game, "chocobank")


## BIG BUTTON / STRONG BUTTON / BUTTON PURSE / QUICK BUTTON / LONG PIXEL / DOUBLE BLIP (GAME BUTTONS).
static func btn_far(game) -> float:
	return 1.5 * level(game, "bigbtn")


static func btn_dmg(game) -> int:
	return 2 * level(game, "strongbtn")


static func btn_coins(game) -> int:
	return level(game, "btnpurse")


static func btn_cool(game) -> float:
	return 1.2 * level(game, "quickbtn")


static func btn_stun(game) -> float:
	return 1.0 * level(game, "longpixel")


static func btn_echo(game) -> int:
	return level(game, "doublebtn")


## PIXEL PURSE: more coins every time the GAME BUTTON at home pays.
static func pixel_coins(game) -> int:
	return 2 * level(game, "pixelpurse")


## PIXEL BANK: how many more times the GAME BUTTON at home pays every visit.
static func pixel_more(game) -> int:
	return 3 * level(game, "pixelbank")


## BIG TELE / STRONG TELE / TELE PURSE / QUICK TELE / LONG BEAM / DOUBLE TELE (TELEPORTER PADS).
static func tele_far(game) -> float:
	return 1.5 * level(game, "bigtele")


static func tele_dmg(game) -> int:
	return 2 * level(game, "strongtele")


static func tele_coins(game) -> int:
	return level(game, "telepurse")


static func tele_cool(game) -> float:
	return 1.2 * level(game, "quicktele")


static func tele_stun(game) -> float:
	return 1.0 * level(game, "longbeam")


static func tele_echo(game) -> int:
	return level(game, "doubletele")


## DECK PURSE: more coins every time the TELEPORTER PAD at home pays.
static func deck_coins(game) -> int:
	return 2 * level(game, "deckpurse")


## DECK BANK: how many more times the TELEPORTER PAD at home pays every visit.
static func deck_more(game) -> int:
	return 3 * level(game, "deckbank")


## BIG SONAR / LOUD SONAR / SONAR PURSE / QUICK SONAR / LONG PING / DOUBLE SONAR (SONAR BUOYS).
static func sonar_far(game) -> float:
	return 1.5 * level(game, "bigsonar")


static func sonar_dmg(game) -> int:
	return 2 * level(game, "loudsonar")


static func sonar_coins(game) -> int:
	return level(game, "sonarpurse")


static func sonar_cool(game) -> float:
	return 1.2 * level(game, "quicksonar")


static func sonar_stun(game) -> float:
	return 1.0 * level(game, "longping")


static func sonar_echo(game) -> int:
	return level(game, "doublesonar")


## BAY PURSE: more coins every time the SONAR BUOY at home pays.
static func bay_coins(game) -> int:
	return 2 * level(game, "baypurse")


## BAY BANK: how many more times the SONAR BUOY at home pays every visit.
static func bay_more(game) -> int:
	return 3 * level(game, "baybank")


## BIG CUP / FAST CUP / CUP PURSE / QUICK CUP / LONG WHIRL / DOUBLE CUP (SPINNING TEACUPS).
static func cup_far(game) -> float:
	return 1.5 * level(game, "bigcup")


static func cup_dmg(game) -> int:
	return 2 * level(game, "fastcup")


static func cup_coins(game) -> int:
	return level(game, "cuppurse")


static func cup_cool(game) -> float:
	return 1.2 * level(game, "quickcup")


static func cup_stun(game) -> float:
	return 1.0 * level(game, "longwhirl")


static func cup_echo(game) -> int:
	return level(game, "doublecup")


## FAIR PURSE: more coins every time the SPINNING TEACUP at home pays.
static func fair_coins(game) -> int:
	return 2 * level(game, "fairpurse")


## FAIR BANK: how many more times the SPINNING TEACUP at home pays every visit.
static func fair_more(game) -> int:
	return 3 * level(game, "fairbank")


## BIG HAT / TALL HAT / HAT PURSE / SWIFT HAT / LONG POOF / TWIN HAT (MAGIC HATS).
static func hat_far(game) -> float:
	return 1.5 * level(game, "bighat")


static func hat_dmg(game) -> int:
	return 2 * level(game, "tallhat")


static func hat_coins(game) -> int:
	return level(game, "hatpurse")


static func hat_cool(game) -> float:
	return 1.2 * level(game, "swifthat")


static func hat_stun(game) -> float:
	return 1.0 * level(game, "longpoof")


static func hat_echo(game) -> int:
	return level(game, "twinhat")


## SHOW PURSE: more coins every time the MAGIC HAT at home pays.
static func show_coins(game) -> int:
	return 2 * level(game, "showpurse")


## SHOW BANK: how many more times the MAGIC HAT at home pays every visit.
static func show_more(game) -> int:
	return 3 * level(game, "showbank")


## BIG BOOK / SCARY BOOK / BOOK PURSE / QUICK BOOK / LONG STORY / DOUBLE BOOK (POP-UP BOOKS).
static func book_far(game) -> float:
	return 1.5 * level(game, "bigbook")


static func book_dmg(game) -> int:
	return 2 * level(game, "scarybook")


static func book_coins(game) -> int:
	return level(game, "bookpurse")


static func book_cool(game) -> float:
	return 1.2 * level(game, "quickbook")


static func book_stun(game) -> float:
	return 1.0 * level(game, "longstory")


static func book_echo(game) -> int:
	return level(game, "doublebook")


## SHELF PURSE: more coins every time the POP-UP BOOK at home pays.
static func shelf_coins(game) -> int:
	return 2 * level(game, "shelfpurse")


## SHELF BANK: how many more times the POP-UP BOOK at home pays every visit.
static func shelf_more(game) -> int:
	return 3 * level(game, "shelfbank")


## BIG BELL / LOUD BELL / BELL PURSE / QUICK BELL / LONG JINGLE / DOUBLE BELL (JINGLE BELLS).
static func bell_far(game) -> float:
	return 1.5 * level(game, "bigbell")


static func bell_dmg(game) -> int:
	return 2 * level(game, "loudbell")


static func bell_coins(game) -> int:
	return level(game, "bellpurse")


static func bell_cool(game) -> float:
	return 1.2 * level(game, "quickbell")


static func bell_stun(game) -> float:
	return 1.0 * level(game, "longjingle")


static func bell_echo(game) -> int:
	return level(game, "doublebell")


## ELF PURSE: more coins every time the JINGLE BELL at home pays.
static func elf_coins(game) -> int:
	return 2 * level(game, "elfpurse")


## ELF BANK: how many more times the JINGLE BELL at home pays every visit.
static func elf_more(game) -> int:
	return 3 * level(game, "elfbank")


## BIG LANTERN / BRIGHT LANTERN / LANTERN PURSE / QUICK LANTERN / LONG SHINE / DOUBLE LANTERN (CAMP LANTERNS).
static func camp_far(game) -> float:
	return 1.5 * level(game, "biglantern")


static func camp_dmg(game) -> int:
	return 2 * level(game, "brightlantern")


static func camp_coins(game) -> int:
	return level(game, "lanternpurse")


static func camp_cool(game) -> float:
	return 1.2 * level(game, "quicklantern")


static func camp_stun(game) -> float:
	return 1.0 * level(game, "longshine")


static func camp_echo(game) -> int:
	return level(game, "doublelantern")


## TENT PURSE: more coins every time the CAMP LANTERN at home pays.
static func tent_coins(game) -> int:
	return 2 * level(game, "tentpurse")


## TENT BANK: how many more times the CAMP LANTERN at home pays every visit.
static func tent_more(game) -> int:
	return 3 * level(game, "tentbank")


## BIG FLAG / FAST FLAG / FLAG PURSE / QUICK FLAG / LONG SKID / DOUBLE FLAG (CHECKERED FLAGS).
static func zoom_far(game) -> float:
	return 1.5 * level(game, "bigflag")


static func zoom_dmg(game) -> int:
	return 2 * level(game, "fastflag")


static func zoom_coins(game) -> int:
	return level(game, "flagpurse")


static func zoom_cool(game) -> float:
	return 1.2 * level(game, "quickflag")


static func zoom_stun(game) -> float:
	return 1.0 * level(game, "longskid")


static func zoom_echo(game) -> int:
	return level(game, "doubleflag")


## TRACK PURSE: more coins every time the CHECKERED FLAG at home pays.
static func track_coins(game) -> int:
	return 2 * level(game, "trackpurse")


## TRACK BANK: how many more times the CHECKERED FLAG at home pays every visit.
static func track_more(game) -> int:
	return 3 * level(game, "trackbank")


## BIG SIREN / LOUD SIREN / SIREN PURSE / QUICK SIREN / LONG HALT / DOUBLE SIREN (POLICE SIRENS).
static func cop_far(game) -> float:
	return 1.5 * level(game, "bigsiren")


static func cop_dmg(game) -> int:
	return 2 * level(game, "loudsiren")


static func cop_coins(game) -> int:
	return level(game, "sirenpurse")


static func cop_cool(game) -> float:
	return 1.2 * level(game, "quicksiren")


static func cop_stun(game) -> float:
	return 1.0 * level(game, "longhalt")


static func cop_echo(game) -> int:
	return level(game, "doublesiren")


## POLICE PURSE: more coins every time the POLICE SIREN at home pays.
static func police_coins(game) -> int:
	return 2 * level(game, "policepurse")


## POLICE BANK: how many more times the POLICE SIREN at home pays every visit.
static func police_more(game) -> int:
	return 3 * level(game, "policebank")


## BIG BONE / LOUD SQUEAK / SQUEAK PURSE / QUICK SQUEAK / LONG LICK / DOUBLE SQUEAK (SQUEAKY BONES).
static func pup_far(game) -> float:
	return 1.5 * level(game, "bigbone")


static func pup_dmg(game) -> int:
	return 2 * level(game, "loudsqueak")


static func pup_coins(game) -> int:
	return level(game, "squeakpurse")


static func pup_cool(game) -> float:
	return 1.2 * level(game, "quicksqueak")


static func pup_stun(game) -> float:
	return 1.0 * level(game, "longlick")


static func pup_echo(game) -> int:
	return level(game, "doublesqueak")


## DOGGY PURSE: more coins every time the SQUEAKY BONE at home pays.
static func dog_coins(game) -> int:
	return 2 * level(game, "dogpurse")


## DOGGY BANK: how many more times the SQUEAKY BONE at home pays every visit.
static func dog_more(game) -> int:
	return 3 * level(game, "dogbank")


## BIG HORN / BRIGHT HORN / HORN PURSE / QUICK HORN / LONG GLITTER / DOUBLE HORN (MAGIC HORNS).
static func glim_far(game) -> float:
	return 1.5 * level(game, "bighorn")


static func glim_dmg(game) -> int:
	return 2 * level(game, "brighthorn")


static func glim_coins(game) -> int:
	return level(game, "hornpurse")


static func glim_cool(game) -> float:
	return 1.2 * level(game, "quickhorn")


static func glim_stun(game) -> float:
	return 1.0 * level(game, "longglitter")


static func glim_echo(game) -> int:
	return level(game, "doublehorn")


## UNICORN PURSE: more coins every time the MAGIC HORN at home pays.
static func uni_coins(game) -> int:
	return 2 * level(game, "unipurse")


## UNICORN BANK: how many more times the MAGIC HORN at home pays every visit.
static func uni_more(game) -> int:
	return 3 * level(game, "unibank")


## BIG SACK / STRONG PUFF / PUFF PURSE / QUICK PUFF / LONG FLOUR / DOUBLE PUFF (FLOUR PUFFERS).
static func flour_far(game) -> float:
	return 1.5 * level(game, "bigsack")


static func flour_dmg(game) -> int:
	return 2 * level(game, "strongpuff")


static func flour_coins(game) -> int:
	return level(game, "puffpurse")


static func flour_cool(game) -> float:
	return 1.2 * level(game, "quickpuff")


static func flour_stun(game) -> float:
	return 1.0 * level(game, "longflour")


static func flour_echo(game) -> int:
	return level(game, "doublepuff")


## BAKE PURSE: more coins every time the FLOUR PUFFER at home pays.
static func bake_coins(game) -> int:
	return 2 * level(game, "bakepurse")


## BAKE BANK: how many more times the FLOUR PUFFER at home pays every visit.
static func bake_more(game) -> int:
	return 3 * level(game, "bakebank")


## BIG ACORN / HARD ACORN / ACORN PURSE / QUICK ACORN / LONG CONK / DOUBLE POP (ACORN POPPERS).
static func nut_far(game) -> float:
	return 1.5 * level(game, "bigacorn")


static func nut_dmg(game) -> int:
	return 2 * level(game, "hardacorn")


static func nut_coins(game) -> int:
	return level(game, "acornpurse")


static func nut_cool(game) -> float:
	return 1.2 * level(game, "quickacorn")


static func nut_stun(game) -> float:
	return 1.0 * level(game, "longconk")


static func nut_echo(game) -> int:
	return level(game, "doubleacorn")


## TREE PURSE: more coins every time the ACORN POPPER at home pays.
static func tree_coins(game) -> int:
	return 2 * level(game, "treepurse")


## TREE BANK: how many more times the ACORN POPPER at home pays every visit.
static func tree_more(game) -> int:
	return 3 * level(game, "treebank")


## BIG JACK / HARD JACK / JACK PURSE / QUICK JACK / LONG SHAKE / DOUBLE JACK (JACKHAMMERS).
static func jack_far(game) -> float:
	return 1.5 * level(game, "bigjack")


static func jack_dmg(game) -> int:
	return 2 * level(game, "hardjack")


static func jack_coins(game) -> int:
	return level(game, "jackpurse")


static func jack_cool(game) -> float:
	return 1.2 * level(game, "quickjack")


static func jack_stun(game) -> float:
	return 1.0 * level(game, "longshake")


static func jack_echo(game) -> int:
	return level(game, "doublejack")


## SITE PURSE: more coins every time the JACKHAMMER at home pays.
static func site_coins(game) -> int:
	return 2 * level(game, "sitepurse")


## SITE BANK: how many more times the JACKHAMMER at home pays every visit.
static func site_more(game) -> int:
	return 3 * level(game, "sitebank")


## BIG HOSE / POWER HOSE / HOSE PURSE / QUICK HOSE / LONG SOAK / DOUBLE HOSE (FIRE HOSES).
static func hose_far(game) -> float:
	return 1.5 * level(game, "bighose")


static func hose_dmg(game) -> int:
	return 2 * level(game, "powerhose")


static func hose_coins(game) -> int:
	return level(game, "hosepurse")


static func hose_cool(game) -> float:
	return 1.2 * level(game, "quickhose")


static func hose_stun(game) -> float:
	return 1.0 * level(game, "longsoak")


static func hose_echo(game) -> int:
	return level(game, "doublehose")


## FIRE PURSE: more coins every time the FIRE HOSE at home pays.
static func station_coins(game) -> int:
	return 2 * level(game, "firepurse")


## FIRE BANK: how many more times the FIRE HOSE at home pays every visit.
static func station_more(game) -> int:
	return 3 * level(game, "firebank")


## MEGA FLASH / BRIGHT FLASH / FLASH PURSE / SPEEDY FLASH / LONG DAZZLE / ENCORE FLASH (FLASH CAMERAS).
static func flash_far(game) -> float:
	return 1.5 * level(game, "megaflash")


static func flash_dmg(game) -> int:
	return 2 * level(game, "brightflash")


static func flash_coins(game) -> int:
	return level(game, "flashpurse")


static func flash_cool(game) -> float:
	return 1.2 * level(game, "speedyflash")


static func flash_stun(game) -> float:
	return 1.0 * level(game, "longdazzle")


static func flash_echo(game) -> int:
	return level(game, "encoreflash")


## MOVIE PURSE: more coins every time the FLASH CAMERA at home pays.
static func studio_coins(game) -> int:
	return 2 * level(game, "moviepurse")


## MOVIE BANK: how many more times the FLASH CAMERA at home pays every visit.
static func studio_more(game) -> int:
	return 3 * level(game, "moviebank")


## BIG BLORP / GLOOPY BLORP / BLORP PURSE / QUICK BLORP / LONG GOO / DOUBLE BLORP (GOO CANNONS).
static func goo_far(game) -> float:
	return 1.5 * level(game, "bigblorp")


static func goo_dmg(game) -> int:
	return 2 * level(game, "gloopyblorp")


static func goo_coins(game) -> int:
	return level(game, "blorppurse")


static func goo_cool(game) -> float:
	return 1.2 * level(game, "quickblorp")


static func goo_stun(game) -> float:
	return 1.0 * level(game, "longgoo")


static func goo_echo(game) -> int:
	return level(game, "doubleblorp")


## GOOEY PURSE: more coins every time the GOO CANNON at home pays.
static func gulch_coins(game) -> int:
	return 2 * level(game, "gooeypurse")


## GOOEY BANK: how many more times the GOO CANNON at home pays every visit.
static func gulch_more(game) -> int:
	return 3 * level(game, "gooeybank")


## BIG HONK / LOUD HONK / HONK PURSE / QUICK HONK / LONG STARS / DOUBLE HONK (AIR HORNS).
static func horn_far(game) -> float:
	return 1.5 * level(game, "bighonk")


static func horn_dmg(game) -> int:
	return 2 * level(game, "loudhonk")


static func horn_coins(game) -> int:
	return level(game, "honkpurse")


static func horn_cool(game) -> float:
	return 1.2 * level(game, "quickhonk")


static func horn_stun(game) -> float:
	return 1.0 * level(game, "longstars")


static func horn_echo(game) -> int:
	return level(game, "doublehonk")


## TRUCK PURSE: more coins every time the AIR HORN at home pays.
static func rally_coins(game) -> int:
	return 2 * level(game, "truckpurse")


## TRUCK BANK: how many more times the AIR HORN at home pays every visit.
static func rally_more(game) -> int:
	return 3 * level(game, "truckbank")


## BIG BEAT / LOUD BEAT / BEAT PURSE / FAST BEAT / LONG GROOVE / DOUBLE BEAT (BOOMBOXES).
static func boombox_far(game) -> float:
	return 1.5 * level(game, "bigbeat")


static func boombox_dmg(game) -> int:
	return 2 * level(game, "loudbeat")


static func boombox_coins(game) -> int:
	return level(game, "beatpurse")


static func boombox_cool(game) -> float:
	return 1.2 * level(game, "fastbeat")


static func boombox_stun(game) -> float:
	return 1.0 * level(game, "longgroove")


static func boombox_echo(game) -> int:
	return level(game, "doublebeat")


## SKATE PURSE: more coins every time the BOOMBOX at home pays.
static func park_coins(game) -> int:
	return 2 * level(game, "skatepurse")


## SKATE BANK: how many more times the BOOMBOX at home pays every visit.
static func park_more(game) -> int:
	return 3 * level(game, "skatebank")


## BIG ZAP / POWER ZAP / BOLT PURSE / FAST COIL / LONG JOLT / TWIN ZAP (ZAP COILS).
static func coil_far(game) -> float:
	return 1.5 * level(game, "bigzap")


static func coil_dmg(game) -> int:
	return 2 * level(game, "powerzap")


static func coil_coins(game) -> int:
	return level(game, "boltpurse")


static func coil_cool(game) -> float:
	return 1.2 * level(game, "fastcoil")


static func coil_stun(game) -> float:
	return 1.0 * level(game, "longjolt")


static func coil_echo(game) -> int:
	return level(game, "twinzap")


## ROBO PURSE: more coins every time the ZAP COIL at home pays.
static func lab_coins(game) -> int:
	return 2 * level(game, "robopurse")


## ROBO BANK: how many more times the ZAP COIL at home pays every visit.
static func lab_more(game) -> int:
	return 3 * level(game, "robobank")


## BIG FLASH / SUPER FLASH / HERO PURSE / QUICK FLASH / STRONG NET / DOUBLE FLASH (HERO BEACONS).
static func beacon_far(game) -> float:
	return 1.5 * level(game, "bigflash")


static func beacon_dmg(game) -> int:
	return 2 * level(game, "superflash")


static func beacon_coins(game) -> int:
	return level(game, "heropurse")


static func beacon_cool(game) -> float:
	return 1.2 * level(game, "quickflash")


static func beacon_stun(game) -> float:
	return 1.0 * level(game, "strongnet")


static func beacon_echo(game) -> int:
	return level(game, "doubleflash")


## CAPE PURSE: more coins every time the HERO BEACON at home pays.
static func signal_coins(game) -> int:
	return 2 * level(game, "capepurse")


## CAPE BANK: how many more times the HERO BEACON at home pays every visit.
static func signal_more(game) -> int:
	return 3 * level(game, "capebank")


## BIG PUFF / HOT PUFF / EGG PURSE / QUICK HATCH / LONG TOAST / DOUBLE PUFF (DRAGON EGGS).
static func egg_far(game) -> float:
	return 1.5 * level(game, "bigpuff")


static func egg_dmg(game) -> int:
	return 2 * level(game, "hotpuff")


static func egg_coins(game) -> int:
	return level(game, "eggpurse")


static func egg_cool(game) -> float:
	return 1.2 * level(game, "quickhatch")


static func egg_stun(game) -> float:
	return 1.0 * level(game, "longtoast")


static func egg_echo(game) -> int:
	return level(game, "doublehatch")


## NEST PURSE: more coins every time the DRAGON EGG at home pays.
static func nest_coins(game) -> int:
	return 2 * level(game, "nestpurse")


## NEST BANK: how many more times the DRAGON EGG at home pays every visit.
static func nest_more(game) -> int:
	return 3 * level(game, "nestbank")


## BIG WRAP / TIGHT WRAP / WRAP PURSE / QUICK WRAP / LONG WRAP / DOUBLE WRAP (MUMMY JARS).
static func jar_far(game) -> float:
	return 1.5 * level(game, "bigwrap")


static func jar_dmg(game) -> int:
	return 2 * level(game, "tightwrap")


static func jar_coins(game) -> int:
	return level(game, "wrappurse")


static func jar_cool(game) -> float:
	return 1.2 * level(game, "quickwrap")


static func jar_stun(game) -> float:
	return 1.0 * level(game, "longwrap")


static func jar_echo(game) -> int:
	return level(game, "doublewrap")


## JAR PURSE: more coins every time the MUMMY JAR at home pays.
static func mummy_coins(game) -> int:
	return 2 * level(game, "jarpurse")


## JAR BANK: how many more times the MUMMY JAR at home pays every visit.
static func mummy_more(game) -> int:
	return 3 * level(game, "jarbank")


## BIG BAKE / HOT OVEN / PIZZA PURSE / QUICK BAKE / LONG SQUASH / DOUBLE BAKE (PIZZA OVENS).
static func oven_far(game) -> float:
	return 1.5 * level(game, "bigbake")


static func oven_dmg(game) -> int:
	return 2 * level(game, "hotoven")


static func oven_coins(game) -> int:
	return level(game, "pizzapurse")


static func oven_cool(game) -> float:
	return 1.2 * level(game, "quickbake")


static func oven_stun(game) -> float:
	return 1.0 * level(game, "longsquash")


static func oven_echo(game) -> int:
	return level(game, "doublebake")


## OVEN PURSE: more coins every time the PIZZA OVEN at home pays.
static func pizza_coins(game) -> int:
	return 2 * level(game, "ovenpurse")


## OVEN BANK: how many more times the PIZZA OVEN at home pays every visit.
static func pizza_more(game) -> int:
	return 3 * level(game, "ovenbank")


## BIG BEAM / HARD BEAM / BEAM PURSE / QUICK BEAM / LONG LIFT / DOUBLE BEAM (UFO BEAMS).
static func ufo_far(game) -> float:
	return 1.5 * level(game, "bigbeam")


static func ufo_dmg(game) -> int:
	return 2 * level(game, "hardbeam")


static func ufo_coins(game) -> int:
	return level(game, "beampurse")


static func ufo_cool(game) -> float:
	return 1.2 * level(game, "quickbeam")


static func ufo_stun(game) -> float:
	return 1.0 * level(game, "longlift")


static func ufo_echo(game) -> int:
	return level(game, "doublebeam")


## PAD PURSE: more coins every time the UFO PAD at home pays.
static func pad_coins(game) -> int:
	return 2 * level(game, "padpurse")


## PAD BANK: how many more times the UFO PAD at home pays every visit.
static func pad_more(game) -> int:
	return 3 * level(game, "padbank")


## BIG SPLASH / HARD SPLASH / PAINT PURSE / QUICK SPLASH / LONG SPIN / DOUBLE SPLASH (PAINT BUCKETS).
static func bucket_far(game) -> float:
	return 1.5 * level(game, "bigsplash")


static func bucket_dmg(game) -> int:
	return 2 * level(game, "hardsplash")


static func bucket_coins(game) -> int:
	return level(game, "paintpurse")


static func bucket_cool(game) -> float:
	return 1.2 * level(game, "quicksplash")


static func bucket_stun(game) -> float:
	return 1.0 * level(game, "longspin")


static func bucket_echo(game) -> int:
	return level(game, "doublesplash")


## EASEL PURSE: more coins every time the PAINT EASEL at home pays.
static func easel_coins(game) -> int:
	return 2 * level(game, "easelpurse")


## EASEL BANK: how many more times the PAINT EASEL at home pays every visit.
static func easel_more(game) -> int:
	return 3 * level(game, "easelbank")


## BIG FROST / HARD FROST / FROST PURSE / QUICK FROST / LONG CHILL / DOUBLE BLAST (FROST CONES).
static func cone_far(game) -> float:
	return 1.5 * level(game, "bigfrost")


static func cone_dmg(game) -> int:
	return 2 * level(game, "hardfrost")


static func cone_coins(game) -> int:
	return level(game, "frostpurse")


static func cone_cool(game) -> float:
	return 1.2 * level(game, "quickfrost")


static func cone_stun(game) -> float:
	return 1.0 * level(game, "longchill")


static func cone_echo(game) -> int:
	return level(game, "doublefrost")


## CART PURSE: more coins every time the SUNDAE STAND at home pays.
static func cart_coins(game) -> int:
	return 2 * level(game, "cartpurse")


## CART BANK: how many more times the SUNDAE STAND at home pays every visit.
static func cart_more(game) -> int:
	return 3 * level(game, "cartbank")


## BIG SPORES / HARD SPORES / SPORE PURSE / QUICK SPORES / LONG SHRINK / DOUBLE PUFF (SHRINK SHROOMS).
static func shroom_far(game) -> float:
	return 1.5 * level(game, "bigspore")


static func shroom_dmg(game) -> int:
	return 2 * level(game, "hardspore")


static func shroom_coins(game) -> int:
	return level(game, "sporepurse")


static func shroom_cool(game) -> float:
	return 1.2 * level(game, "quickspore")


static func shroom_stun(game) -> float:
	return 1.0 * level(game, "longshrink")


static func shroom_echo(game) -> int:
	return level(game, "doublespore")


## PATCH PURSE: more coins every time the SHROOM PATCH at home pays.
static func patch_coins(game) -> int:
	return 2 * level(game, "patchpurse")


## PATCH BANK: how many more times the SHROOM PATCH at home pays every visit.
static func patch_more(game) -> int:
	return 3 * level(game, "patchbank")


## BIG POP / HARD POP / PARTY PURSE / QUICK POP / LONG FLOAT / DOUBLE POP (PARTY POPPERS).
static func popper_far(game) -> float:
	return 1.5 * level(game, "bigpop")


static func popper_dmg(game) -> int:
	return 2 * level(game, "hardpop")


static func popper_coins(game) -> int:
	return level(game, "partypurse")


static func popper_cool(game) -> float:
	return 1.2 * level(game, "quickpop")


static func popper_stun(game) -> float:
	return 1.0 * level(game, "longfloat")


static func popper_echo(game) -> int:
	return level(game, "doublepop")


## CAKE PURSE: more coins every time the PARTY CAKE at home pays.
static func cake_coins(game) -> int:
	return 2 * level(game, "cakepurse")


## CAKE BANK: how many more times the PARTY CAKE at home pays every visit.
static func cake_more(game) -> int:
	return 3 * level(game, "cakebank")


## BIG LULLABY / DREAMY BONK / LULLABY PURSE / QUICK TUNE / LONG NAP / DOUBLE SONG (MUSIC BOXES).
static func lull_far(game) -> float:
	return 1.5 * level(game, "biglull")


static func lull_dmg(game) -> int:
	return 2 * level(game, "dreambonk")


static func lull_coins(game) -> int:
	return level(game, "lullpurse")


static func lull_cool(game) -> float:
	return 1.2 * level(game, "quicktune")


static func lull_stun(game) -> float:
	return 1.0 * level(game, "longnap")


static func lull_echo(game) -> int:
	return level(game, "doublesong")


## DREAM PURSE: more coins every time the DREAM BOX at home pays.
static func dream_coins(game) -> int:
	return 2 * level(game, "dreampurse")


## DREAM BANK: how many more times the DREAM BOX at home pays every visit.
static func dream_more(game) -> int:
	return 3 * level(game, "dreambank")


## BIG CLAM / HARD SNAP / CLAM PURSE / QUICK SNAP / LONG PEARL / DOUBLE SNAP (GIANT CLAMS).
static func clam_far(game) -> float:
	return 1.5 * level(game, "bigclam")


static func clam_dmg(game) -> int:
	return 2 * level(game, "hardsnap")


static func clam_coins(game) -> int:
	return level(game, "clampurse")


static func clam_cool(game) -> float:
	return 1.2 * level(game, "quicksnap")


static func clam_stun(game) -> float:
	return 1.0 * level(game, "longpearl")


static func clam_echo(game) -> int:
	return level(game, "doublesnap")


## PEARL PURSE: more coins every time the PEARL CLAM at home pays.
static func pearl_coins(game) -> int:
	return 2 * level(game, "pearlpurse")


## PEARL BANK: how many more times the PEARL CLAM at home pays every visit.
static func pearl_more(game) -> int:
	return 3 * level(game, "pearlbank")


## BIG ORB / STRONG ZAP / ORB PURSE / QUICK CHARGE / LONG FROG / DOUBLE ZAP (MAGIC ORBS).
static func orb_far(game) -> float:
	return 1.5 * level(game, "bigorb")


static func orb_dmg(game) -> int:
	return 2 * level(game, "strongzap")


static func orb_coins(game) -> int:
	return level(game, "orbpurse")


static func orb_cool(game) -> float:
	return 1.2 * level(game, "quickcharge")


static func orb_stun(game) -> float:
	return 1.0 * level(game, "longfrog")


static func orb_echo(game) -> int:
	return level(game, "doublezap")


## WISH PURSE: more coins every time the WISHING ORB at home pays.
static func wish_coins(game) -> int:
	return 2 * level(game, "wishpurse")


## WISH BANK: how many more times the WISHING ORB at home pays every visit.
static func wish_more(game) -> int:
	return 3 * level(game, "wishbank")


## BIG SPRAY / HARD SPRAY / SPRAY PURSE / QUICK FILL / SLIPPY SPLASH / TWIRL (SPRINKLERS).
static func spray_far(game) -> float:
	return 1.5 * level(game, "bigspray")


static func spray_dmg(game) -> int:
	return 2 * level(game, "hardspray")


static func spray_coins(game) -> int:
	return level(game, "spraypurse")


static func spray_cool(game) -> float:
	return 1.2 * level(game, "quickfill")


static func spray_stun(game) -> float:
	return 1.0 * level(game, "slippy")


static func spray_echo(game) -> int:
	return level(game, "twirl")


## FLOWER PURSE: more coins every time the FLOWER SPRINKLER at home pays.
static func flower_coins(game) -> int:
	return 2 * level(game, "flowerpurse")


## FLOWER BANK: how many more times the FLOWER SPRINKLER at home pays every visit.
static func flower_more(game) -> int:
	return 3 * level(game, "flowerbank")


## BIGGER MAGNET / LONG PULL / HARD CLANK / SCRAP PURSE / SUPER STICK / COOL COIL (BIG MAGNETS).
static func scrapmag_far(game) -> float:
	return 1.5 * level(game, "bigscrapmag")


static func scrapmag_time(game) -> float:
	return 0.75 * level(game, "longpull")


static func scrapmag_dmg(game) -> int:
	return 2 * level(game, "hardclank")


static func scrapmag_coins(game) -> int:
	return level(game, "scrappurse")


static func scrapmag_stick(game) -> float:
	return 1.0 * level(game, "superglue")


static func scrapmag_cool(game) -> float:
	return 1.2 * level(game, "coolcoil")


## MAGNET PURSE: more coins every time the COIN MAGNET at home pays.
static func coinmag_coins(game) -> int:
	return 2 * level(game, "coinmagpurse")


## MAGNET BANK: how many more times the COIN MAGNET at home pays every visit.
static func coinmag_more(game) -> int:
	return 3 * level(game, "coinmagbank")


## BIGGER FAN / WIDE WIND / STRONG WIND / WIND PURSE / LONG GUST / QUICK REST (BIG FANS).
static func fan_far(game) -> float:
	return 1.5 * level(game, "bigfan")


static func fan_wide(game) -> float:
	return 0.5 * level(game, "widewind")


static func fan_dmg(game) -> int:
	return 2 * level(game, "strongwind")


static func fan_coins(game) -> int:
	return level(game, "windpurse")


static func fan_time(game) -> float:
	return 0.75 * level(game, "longgust")


static func fan_cool(game) -> float:
	return 1.0 * level(game, "fastfan")


## KITE PURSE: more coins every time the KITE at home pays.
static func kite_coins(game) -> int:
	return 2 * level(game, "kitepurse")


## KITE BANK: how many more times the KITE at home pays every visit.
static func kite_more(game) -> int:
	return 3 * level(game, "kitebank")


## BIG GONG / LOUD GONG / GONG PURSE / SOFT MALLET / LONG BONG / ECHO (GONGS).
static func gong_far(game) -> float:
	return 1.5 * level(game, "biggong")


static func gong_dmg(game) -> int:
	return 2 * level(game, "loudgong")


static func gong_coins(game) -> int:
	return level(game, "gongpurse")


static func gong_cool(game) -> float:
	return 1.2 * level(game, "softmallet")


static func gong_stun(game) -> float:
	return 1.0 * level(game, "longbong")


static func gong_echo(game) -> int:
	return level(game, "echo")


## LUCKY PURSE: more coins for every paying bong on the LUCKY GONG at home.
static func lucky_coins(game) -> int:
	return 2 * level(game, "luckypurse")


## LUCKY BANK: how many more bongs on the LUCKY GONG pay every visit.
static func lucky_more(game) -> int:
	return 3 * level(game, "luckybank")


## LONG SPRING / IRON GLOVE / GLOVE PURSE / QUICK WIND-UP (PUNCH BOXES).
static func punch_far(game) -> float:
	return 1.5 * level(game, "longspring")


static func punch_dmg(game) -> int:
	return 3 * level(game, "ironglove")


static func punch_coins(game) -> int:
	return level(game, "glovepurse")


static func punch_cool(game) -> float:
	return 0.9 * level(game, "fastcrank2")


## BAG PURSE: more coins for every paying punch on the PUNCH BAG at home.
static func bag_coins(game) -> int:
	return 2 * level(game, "bagpurse")


## BAG BANK: how many more punches on the PUNCH BAG pay every visit.
static func bag_more(game) -> int:
	return 3 * level(game, "bagbank")


## BUBBLE WAND: how much longer BUBBLY's BUBBLE holds a bad guy (seconds).
static func bubbly_stick(game) -> float:
	return 1.0 * level(game, "bubblewand")


## BIG TILE: how much farther DOTSO's TOPPLE reaches.
static func topple_far(game) -> float:
	return 1.5 * level(game, "bigtile")


## MORE BUBBLES: more PRIZE BUBBLES every blow at home.
static func pop_count(game) -> int:
	return level(game, "morebubbles")


## POP PURSE: more coins for every paying PRIZE BUBBLE at home.
static func pop_coins(game) -> int:
	return level(game, "poppurse")


## POP BANK: how many more PRIZE BUBBLES pay every visit.
static func pop_more(game) -> int:
	return 5 * level(game, "popbank")


## LONG BUBBLES / STICKY BUBBLES / SOAPY BUBBLES / BUBBLE PURSE / QUICK REFILL (BUBBLE BLOWERS).
static func bubble_far(game) -> float:
	return 2.0 * level(game, "longbubbles")


static func bubble_trap(game) -> float:
	return 1.5 * level(game, "stickybubbles")


static func bubble_dmg(game) -> int:
	return 3 * level(game, "soapybubbles")


static func bubble_coins(game) -> int:
	return level(game, "bubblepurse")


static func bubble_cool(game) -> float:
	return 1.2 * level(game, "quickrefill")


## HEAVY BALL: how much harder a SEESAW ball hits a bad guy.
static func seesaw_dmg(game) -> int:
	return 3 * level(game, "heavyball")


## BIG BALL: how much farther from where it lands a SEESAW ball hits bad guys.
static func seesaw_blast(game) -> float:
	return 0.5 * level(game, "bigball")


## SMART BALL: how much farther a SEESAW ball leans towards a bad guy.
static func seesaw_aim(game) -> float:
	return 1.5 * level(game, "smartball")


## BALL PURSE: more coins for every bad guy a SEESAW ball hits.
static func seesaw_coins(game) -> int:
	return level(game, "ballpurse")


## QUICK BALL: how much sooner a new SEESAW ball rolls up (seconds).
static func seesaw_rest(game) -> float:
	return 0.9 * level(game, "quickball")


## SPRINGY PLANK: how much higher a SEESAW hops you.
static func seesaw_hop(game) -> float:
	return 2.5 * level(game, "springplank")


## TOSS PURSE: more coins for every paying SEESAW TOSS at home.
static func toss_coins(game) -> int:
	return 2 * level(game, "tosspurse")


## TOSS BANK: how many more SEESAW TOSSES pay every visit.
static func toss_more(game) -> int:
	return 3 * level(game, "tossbank")


## HEAVY DOMINOES: how much harder a DOMINO squashes a bad guy.
static func domino_dmg(game) -> int:
	return 3 * level(game, "heavydomino")


## WIDE DOMINOES: how much farther to the side a DOMINO squashes bad guys.
static func domino_wide(game) -> float:
	return 0.35 * level(game, "widedomino")


## DOMINO PURSE: more coins for every bad guy a DOMINO squashes.
static func domino_coins(game) -> int:
	return level(game, "dominopurse")


## QUICK SET-UP: how much sooner DOMINOES stand up again (seconds).
static func domino_rest(game) -> float:
	return 1.2 * level(game, "quicksetup")


## RUN PURSE: more coins for every paying DOMINO RUN at home.
static func run_coins(game) -> int:
	return 2 * level(game, "runpurse")


## RUN BANK: how many more DOMINO RUNS pay every visit.
static func run_more(game) -> int:
	return 3 * level(game, "runbank")


## PING SPRING: how much higher BUMPLE's PING bounces a bad guy.
static func ping_up(game) -> float:
	return 3.0 * level(game, "pingspring")


## STICK WAX: how much faster PUCKY's SLAP SHOT slides a bad guy away.
static func slap_push(game) -> float:
	return 4.0 * level(game, "slapwax")


## WAXED PUCKS: how much faster a PUCK slides.
static func puck_fast(game) -> float:
	return 3.0 * level(game, "fastpuck")


## LONG SLIDE: how much farther a PUCK slides.
static func puck_far(game) -> float:
	return 6.0 * level(game, "farpuck")


## HEAVY PUCKS: how much harder a PUCK hits a bad guy.
static func puck_dmg(game) -> int:
	return 3 * level(game, "heavypuck")


## WIDE PUCKS: how much farther to the side a PUCK bonks bad guys.
static func puck_wide(game) -> float:
	return 0.3 * level(game, "widepuck")


## PUCK PURSE: more coins for every PUCK bonk.
static func puck_coins(game) -> int:
	return level(game, "puckpurse")


## PUCK WHISTLE: how much sooner a PUCK pops back to its dot (seconds).
static func puck_home(game) -> float:
	return 2.0 * level(game, "homingpuck")


## GOAL PURSE: more coins for every paying GOAL at home.
static func pond_coins(game) -> int:
	return 2 * level(game, "goalpurse")


## GOAL BANK: how many more GOALS pay every visit.
static func pond_more(game) -> int:
	return 4 * level(game, "goalbank")


## SUPER SPRINGS: how much higher a BUMPER bounces you.
static func bumper_hop(game) -> float:
	return 3.0 * level(game, "superspring")


## BUMPER BANK: how many more bounces off each BUMPER pay.
static func bumper_pays(game) -> int:
	return 5 * level(game, "bumperbank")


## GOLDEN BUMPERS: more coins for every paying bounce.
static func bumper_coins(game) -> int:
	return level(game, "goldbumper")


## HARD RUBBER: how much harder a BUMPER hits a bad guy.
static func bumper_dmg(game) -> int:
	return 3 * level(game, "hardrubber")


## BIG BOOMERANG: how much harder a BOOMERANG hits.
static func boomer_dmg(game) -> int:
	return 2 * level(game, "bigboomer")


## LONG THROW: how much longer a BOOMERANG flies out (seconds).
static func boomer_far(game) -> float:
	return 0.25 * level(game, "farboomer")


## TWIN BOOMERANGS: how many more BOOMERANGS can be out.
static func boomer_more(game) -> int:
	return level(game, "twinboomer")


## BOOMERANG PURSE: coins for every BOOMERANG hit.
static func boomer_coins(game) -> int:
	return 2 * level(game, "boomerpurse")


## TOY BOX: coins when a decoration at home plays its sound.
static func toy_coins(game) -> int:
	return 2 * level(game, "toybox")


## PET SNACKS: pets wait this much of their usual time between finds.
static func pet_wait(game) -> float:
	return 1.0 - 0.25 * level(game, "snacks")


static func more_bombs(game) -> int:
	return level(game, "bag")


static func shields(game) -> int:
	return level(game, "shield")


## Jumps a hero has in the air (CLOUD FEATHER adds one for everybody).
static func air_jumps(game, who: String) -> int:
	return (1 if who in Team.DOUBLE_JUMPERS else 0) + level(game, "feather")


## ORE FINDER: is the `n`th ore dug a lucky one (+1)?
static func bonus_ore(game, n: int) -> bool:
	var lv := level(game, "finder")
	return lv > 0 and n % (4 if lv == 1 else 2) == 0


static func xp_mult(game) -> float:
	return 1.0 + 0.5 * level(game, "treats")


# ------------------------------------------------------------------ the MINING ROBOT
## It digs while you're out in the worlds: one ore for every ROBOT_SECS you play there, up to
## ROBOT_MAX a level. You get them when you come home.
const ROBOT_SECS := 25.0
const ROBOT_MAX := 12
const ROBOT_DIGS := [[], ["stone", "iron"], ["stone", "iron", "gold", "iron"], ["iron", "gold", "diamond", "gold", "emerald", "ruby", "amethyst"]]


static func robot_tick(game, dt: float) -> void:
	var lv := level(game, "robot")
	if lv > 0:
		game.robot_t = minf(game.robot_t + dt, ROBOT_SECS * ROBOT_MAX * lv)


## Home again: hands over what it dug ({} when there's nothing).
static func robot_collect(game) -> Dictionary:
	var lv := level(game, "robot")
	var n := int(game.robot_t / ROBOT_SECS)
	if lv <= 0 or n <= 0:
		return {}
	game.robot_t -= n * ROBOT_SECS
	var digs: Array = ROBOT_DIGS[lv]
	var got := {}
	for i in n:
		var k: String = digs[i % digs.size()]
		got[k] = int(got.get(k, 0)) + 1
		game.ores[k] = int(game.ores.get(k, 0)) + 1
	var parts := []
	for k in Hud.ORES:
		if got.has(k):
			parts.append("+%d %s" % [got[k], k.to_upper()])
	game.hud.say("MINING ROBOT!", "It dug for you: " + "  ".join(parts), 3.2)
	game.sfx("item")
	return got


# ------------------------------------------------------------------ the building
## A stone workshop with a plank roof, a chimney, an anvil and a furnace. Returns the middle of its floor.
static func place(lv: Level) -> Vector3:
	var spot := Level.WORKSHOP_SPOT
	var cx := spot.position.x + spot.size.x / 2
	var cz := spot.position.y + spot.size.y / 2 - 1
	var gy := Level.HOME_GY
	for x in range(-3, 4):
		for z in range(-2, 3):
			for y in range(0, 6):
				var p := Vector3i(cx + x, gy + y, cz + z)
				var edge := absi(x) == 3 or absi(z) == 2
				var t := Level.AIR
				if y == 5:
					t = Level.PLANKS
				elif edge:
					t = Level.STONE_BRICK if y < 3 else Level.PLANKS
					if absi(x) == 3 and absi(z) == 2:
						t = Level.LOG   # corner posts
					if z == 2 and x == 0 and y < 2:
						t = Level.AIR   # the door
					elif y == 2 and (x == -2 or x == 2) and z == 2:
						t = Level.WINDOW
				lv.set_cell(p.x, p.y, p.z, t)
				if t != Level.AIR or edge or y == 5:
					lv.locked[p] = true
	for x in range(-2, 3):
		for z in range(-1, 2):
			lv.set_cell(cx + x, gy - 1, cz + z, Level.STONE)
			lv.locked[Vector3i(cx + x, gy - 1, cz + z)] = true
	# the anvil, the furnace (it glows) and the chimney
	for b in [[Vector3i(cx - 2, gy, cz - 1), Level.IRON_BLOCK], [Vector3i(cx + 2, gy, cz - 1), Level.STONE_BRICK],
			[Vector3i(cx + 2, gy + 1, cz - 1), Level.LANTERN], [Vector3i(cx + 2, gy + 6, cz - 1), Level.BRICK],
			[Vector3i(cx + 2, gy + 7, cz - 1), Level.BRICK]]:
		lv.set_cell(b[0].x, b[0].y, b[0].z, b[1])
		lv.locked[b[0]] = true
	for z in range(3, 5):
		for y in range(0, 3):
			lv.set_cell(cx, gy + y, cz + z, Level.AIR)
	_sign(lv, "WORKSHOP", Vector3(cx + 0.5, gy + 6.9, cz + 2.6), 72, Color("ffb02e"))
	_sign(lv, "MAKE GEAR - walk in!", Vector3(cx + 0.5, gy + 6.15, cz + 2.6), 40, Color("fff2a8"))
	return Vector3(cx + 0.5, gy, cz + 0.5)


static func _sign(lv: Level, text: String, pos: Vector3, fs: int, col: Color) -> void:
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


# ------------------------------------------------------------------ the menu (state "workshop")
static func rect(hud, i: int) -> Rect2:
	var s: Vector2 = hud.size
	var w := minf(300.0, (s.x - 40.0) / COLS - 16.0)
	var h := minf(250.0, (s.y - 190.0) / 2.0 - 14.0)
	var x0 := (s.x - (w + 16.0) * COLS + 16.0) * 0.5
	i %= PAGE
	return Rect2(x0 + (i % COLS) * (w + 16.0), 116 + (i / COLS) * (h + 14.0), w, h)


static func back_rect() -> Rect2:
	return Rect2(24, 24, 170, 70)


static func more_rect(hud) -> Rect2:
	return Rect2(hud.size.x - 24 - 190, 24, 190, 70)


static func pages() -> int:
	return (ITEMS.size() + PAGE - 1) / PAGE


static func page(game) -> int:
	return clampi(game.workshop_sel, 0, ITEMS.size() - 1) / PAGE


static func next_page(game) -> void:
	game.workshop_sel = ((page(game) + 1) % pages()) * PAGE
	game.sfx("swap", -8)


static func step(game) -> void:
	var n := ITEMS.size()
	if Input.is_action_just_pressed("left"):
		game.workshop_sel = (game.workshop_sel + n - 1) % n
	if Input.is_action_just_pressed("right"):
		game.workshop_sel = (game.workshop_sel + 1) % n
	if Input.is_action_just_pressed("down"):
		game.workshop_sel = (game.workshop_sel + COLS) % n
	if Input.is_action_just_pressed("up"):
		game.workshop_sel = (game.workshop_sel + n - COLS) % n
	if game.jump_pressed or game.action_pressed:
		make(game, ITEMS[game.workshop_sel].id)
	elif game.pause_pressed:
		game.close_workshop()


static func tap(game, hud, p: Vector2) -> void:
	if back_rect().grow(10).has_point(p):
		game.close_workshop()
		return
	if pages() > 1 and more_rect(hud).grow(10).has_point(p):
		next_page(game)
		return
	for i in range(page(game) * PAGE, mini(ITEMS.size(), page(game) * PAGE + PAGE)):
		if rect(hud, i).has_point(p):
			if game.workshop_sel == i:   # second tap on the same card: make it
				make(game, ITEMS[i].id)
			else:
				game.workshop_sel = i
				game.sfx("swap", -8)
			return


static func draw(game, hud) -> void:
	var s: Vector2 = hud.size
	hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0.16, 0.1, 0.06, 0.96))
	hud.txt("WORKSHOP", Vector2(0, 86), 68, Color("ffb02e"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 14)
	var br := back_rect()
	hud.draw_rect(br, Color(0.13, 0.17, 0.33))
	hud.draw_rect(br, Color.WHITE, false, 3.0)
	hud.txt("BACK", Vector2(br.position.x, br.position.y + 48), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 6)
	# what you have
	var ox := (s.x - 96.0 * Hud.ORES.size()) * 0.5
	var oy := s.y - 50.0
	for o in Hud.ORES:
		hud.draw_texture_rect(hud.img("t_" + o), Rect2(ox, oy, 34, 34), false)
		hud.txt(str(game.ores[o]), Vector2(ox + 40, oy + 28), 26)
		ox += 96
	if pages() > 1:
		var mr := more_rect(hud)
		hud.draw_rect(mr, Color("c9772e"))
		hud.draw_rect(mr, Color.WHITE, false, 3.0)
		hud.txt("MORE  %d / %d" % [page(game) + 1, pages()], Vector2(mr.position.x, mr.position.y + 46), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x, 6)
	for i in range(page(game) * PAGE, mini(ITEMS.size(), page(game) * PAGE + PAGE)):
		var it: Dictionary = ITEMS[i]
		var r := rect(hud, i)
		var sel: bool = game.workshop_sel == i
		var lv := level(game, it.id)
		var top: int = it.levels.size()
		hud.paper_card(r, Color(it.color), 52, sel, Color(0.97, 0.94, 0.86))
		hud.txt(it.name, Vector2(r.position.x, r.position.y + 37), 24 if r.size.x > 290 else 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 6)
		var dark := Color(0.13, 0.09, 0.18)
		hud.txt(it.what, Vector2(r.position.x, r.position.y + 84), 20 if r.size.x > 290 else 18, dark, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
		# level pips
		var px := r.position.x + r.size.x * 0.5 - top * 17.0
		for k in top:
			hud.draw_circle(Vector2(px + 17 + k * 34, r.position.y + 112), 11, dark)
			hud.draw_circle(Vector2(px + 17 + k * 34, r.position.y + 112), 8, Color("ffd23a") if k < lv else Color(1, 1, 1, 0.55))
		var y := r.position.y + 140
		if lv >= top:
			hud.txt("ALL DONE!", Vector2(r.position.x, y + 34), 28, Color("2f9a4c"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 0)
			continue
		var c: Dictionary = it.levels[lv]
		var step := minf(84.0, (r.size.x - 16.0) / c.size())
		var cw := c.size() * step
		var cx := r.position.x + (r.size.x - cw) * 0.5
		for k in c:
			var have: bool = int(game.ores.get(k, 0)) >= int(c[k])
			hud.draw_texture_rect(hud.img("t_" + k), Rect2(cx, y, 34, 34), false)
			hud.draw_rect(Rect2(cx, y, 34, 34), dark, false, 2.0)
			hud.txt(str(int(c[k])), Vector2(cx + 40, y + 28), 26, Color("2f9a4c") if have else Color("d0342c"), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
			cx += step
		var ok := can_make(game, it.id)
		var label := ("TAP AGAIN: MAKE!" if sel else "MAKE") if ok else "NEED MORE"
		var bw := minf(230.0, r.size.x - 40.0)
		var b := Rect2(r.position.x + (r.size.x - bw) * 0.5, r.end.y - 58, bw, 44)
		hud.draw_rect(b, Color("3fc06a") if ok else Color(0.6, 0.6, 0.62))
		hud.draw_rect(b, dark, false, 2.0)
		hud.txt(label, Vector2(b.position.x, b.position.y + 31), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, 5)
