class_name Decor
## Decorations for the home base: what they're called, what they cost, and their 3D models.
## Placing one pays its price; picking it up gives the coins back.
## Items with "paint" can be coloured: the parts made with paint() take the colour
## (blankets, cushions, seats, frames), the rest (wood legs, metal, books) stays.
## "h" is how tall the paper picture stands (default 1.0).

## Paint colours: 0 = the item's own colours, then the paint pots.
const PAINTS := [Color(0, 0, 0, 0), Color("e8413b"), Color("ff8a1f"), Color("ffd23a"), Color("4cb048"), Color("2cbec8"),
	Color("3f7fd9"), Color("8a5bc4"), Color("ff6fa8"), Color("f2f2f6"), Color("34343e")]
const PAINT_NAMES := ["ITS OWN COLOURS", "RED", "ORANGE", "YELLOW", "GREEN", "TEAL", "BLUE", "PURPLE", "PINK", "WHITE", "BLACK"]

const ITEMS := [
	{"id": "flowers", "name": "FLOWER POT", "coins": 3, "paint": true},
	{"id": "bush", "name": "BUSH", "coins": 3},
	{"id": "fence", "name": "FENCE", "coins": 2, "paint": true},
	{"id": "tree", "name": "TREE", "coins": 8, "h": 2.6},
	{"id": "pumpkin", "name": "PUMPKIN", "coins": 4},
	{"id": "lamp", "name": "LAMP", "coins": 8, "paint": true, "h": 2.6},
	{"id": "chair", "name": "CHAIR", "coins": 5, "paint": true},
	{"id": "table", "name": "TABLE", "coins": 8, "paint": true},
	{"id": "bench", "name": "BENCH", "coins": 10, "paint": true},
	{"id": "bed", "name": "BED", "coins": 15, "paint": true},
	{"id": "campfire", "name": "CAMPFIRE", "coins": 8},
	{"id": "mailbox", "name": "MAILBOX", "coins": 5, "paint": true, "h": 1.4},
	{"id": "fountain", "name": "FOUNTAIN", "coins": 25, "h": 1.4},
	{"id": "plush_water", "name": "SPLASHY PLUSH", "coins": 12},
	{"id": "plush_grass", "name": "SEEDY PLUSH", "coins": 12},
	{"id": "plush_fire", "name": "EMBER PLUSH", "coins": 12},
	{"id": "plush_spark", "name": "SPARKY PLUSH", "coins": 12},
	{"id": "trophy", "name": "KRAG JR. TROPHY", "coins": 0, "need_clear": true, "h": 1.4},
	# furniture (new items always go at the end)
	{"id": "bed_bunk", "name": "BUNK BED", "coins": 25, "paint": true, "h": 2.0},
	{"id": "bed_canopy", "name": "CANOPY BED", "coins": 30, "paint": true, "h": 2.1},
	{"id": "bed_car", "name": "RACE CAR BED", "coins": 30, "paint": true, "h": 1.1},
	{"id": "sleeping_bag", "name": "SLEEPING BAG", "coins": 6, "paint": true, "h": 0.8},
	{"id": "hammock", "name": "HAMMOCK", "coins": 12, "paint": true, "h": 1.3},
	{"id": "sofa", "name": "SOFA", "coins": 20, "paint": true, "h": 1.1},
	{"id": "armchair", "name": "ARMCHAIR", "coins": 12, "paint": true, "h": 1.0},
	{"id": "beanbag", "name": "BEANBAG", "coins": 8, "paint": true, "h": 0.8},
	{"id": "bookshelf", "name": "BOOKSHELF", "coins": 15, "paint": true, "h": 1.9},
	{"id": "tv", "name": "TV", "coins": 20, "paint": true, "h": 1.3},
	{"id": "rug", "name": "RUG", "coins": 6, "paint": true, "h": 0.7},
	{"id": "desk", "name": "DESK", "coins": 12, "paint": true, "h": 1.1},
	{"id": "wardrobe", "name": "WARDROBE", "coins": 18, "paint": true, "h": 1.9},
	{"id": "plant", "name": "PLANT POT", "coins": 5, "paint": true, "h": 1.3},
	{"id": "toybox", "name": "TOY BOX", "coins": 10, "paint": true, "h": 0.9},
	{"id": "rainbow_cup", "name": "RAINBOW CUP", "coins": 0, "need": "kart", "h": 1.5},
	{"id": "mecha_trophy", "name": "MECHA KRAG TROPHY", "coins": 0, "need": "mecha", "h": 1.8},
	{"id": "arcade_cab", "name": "ARCADE MACHINE", "coins": 30, "paint": true, "h": 1.9},
	{"id": "piano", "name": "PIANO", "coins": 25, "paint": true, "h": 1.3},
	{"id": "aquarium", "name": "FISH TANK", "coins": 20, "h": 1.4},
	{"id": "trampoline", "name": "TRAMPOLINE", "coins": 15, "paint": true, "h": 0.8},
	{"id": "telescope", "name": "TELESCOPE", "coins": 18, "paint": true, "h": 1.6},
	{"id": "wonder_trophy", "name": "WONDER KRAG TROPHY", "coins": 0, "need": "wonder", "h": 1.8},
	# pirate, city and playground things
	{"id": "treasure_chest", "name": "TREASURE CHEST", "coins": 20, "h": 1.0},
	{"id": "pirate_flag", "name": "PIRATE FLAG", "coins": 10, "h": 2.3},
	{"id": "toy_cannon", "name": "TOY CANNON", "coins": 15, "paint": true, "h": 1.1},
	{"id": "barrel", "name": "BARREL", "coins": 5, "h": 1.0},
	{"id": "palm", "name": "PALM TREE", "coins": 10, "h": 3.0},
	{"id": "street_lamp", "name": "STREET LAMP", "coins": 12, "h": 2.3},
	{"id": "anchor", "name": "ANCHOR", "coins": 12, "h": 1.4},
	{"id": "ship_wheel", "name": "SHIP WHEEL", "coins": 12, "h": 1.5},
	{"id": "snowman", "name": "SNOWMAN", "coins": 8, "h": 1.6},
	{"id": "toy_rocket", "name": "TOY ROCKET", "coins": 15, "paint": true, "h": 1.8},
	{"id": "slide", "name": "SLIDE", "coins": 20, "paint": true, "h": 1.7},
	{"id": "gem_statue", "name": "GEM STATUE", "coins": 40, "h": 1.7},
	# spooky, disco and dino things
	{"id": "pumpkin_lamp", "name": "PUMPKIN LAMP", "coins": 10, "h": 0.8},
	{"id": "gravestone", "name": "GRAVESTONE", "coins": 8, "h": 1.0},
	{"id": "bare_tree", "name": "SPOOKY TREE", "coins": 12, "h": 2.4},
	{"id": "disco_ball", "name": "DISCO BALL", "coins": 25, "h": 2.4},
	{"id": "speaker", "name": "BIG SPEAKER", "coins": 15, "paint": true, "h": 1.5},
	{"id": "dance_tile", "name": "DANCE TILE", "coins": 6, "h": 0.2},
	{"id": "dino_bone", "name": "DINO BONE", "coins": 8, "h": 0.5},
	{"id": "dino_egg", "name": "DINO EGG", "coins": 12, "h": 1.0},
	{"id": "toy_volcano", "name": "LITTLE VOLCANO", "coins": 20, "h": 1.1},
	# circus and bowling things
	{"id": "circus_tent", "name": "LITTLE TENT", "coins": 20, "paint": true, "h": 1.7},
	{"id": "striped_ball", "name": "CIRCUS BALL", "coins": 10, "paint": true, "h": 1.0},
	{"id": "bunting", "name": "PARTY FLAGS", "coins": 8, "h": 2.2},
	{"id": "krag_pin", "name": "KRAG PIN", "coins": 6, "h": 1.3},
	{"id": "bomb_statue", "name": "BLUE BOMB STATUE", "coins": 25, "h": 1.5},
	{"id": "popcorn", "name": "POPCORN CART", "coins": 18, "paint": true, "h": 1.6},
	# sports things
	{"id": "toy_goal", "name": "LITTLE GOAL", "coins": 14, "h": 1.2},
	{"id": "bomb_ball", "name": "BOMB BALL", "coins": 10, "h": 1.0},
	{"id": "hoop", "name": "BASKET HOOP", "coins": 16, "paint": true, "h": 1.8},
	{"id": "podium", "name": "WINNERS' PODIUM", "coins": 20, "paint": true, "h": 0.9},
	{"id": "gold_cup", "name": "GOLD CUP", "coins": 30, "h": 1.2},
	{"id": "scoreboard", "name": "SCOREBOARD", "coins": 22, "h": 1.6},
	# wild west things
	{"id": "hay_bale", "name": "HAY BALE", "coins": 6, "h": 0.8},
	{"id": "wagon_wheel", "name": "WAGON WHEEL", "coins": 10, "h": 1.2},
	{"id": "tnt_barrel", "name": "TNT BARREL", "coins": 14, "h": 1.3},
	{"id": "water_tower", "name": "WATER TOWER", "coins": 24, "h": 1.8},
	{"id": "camp_fire", "name": "STONE FIRE PIT", "coins": 16, "h": 0.9},
	{"id": "cowboy_hat", "name": "HAT ON A POST", "coins": 12, "paint": true, "h": 1.3},
	# robot factory things
	{"id": "big_gear", "name": "BIG GEAR", "coins": 14, "paint": true, "h": 1.3},
	{"id": "toy_magnet", "name": "GIANT MAGNET", "coins": 18, "h": 1.5},
	{"id": "toy_robot", "name": "TOY ROBOT", "coins": 20, "paint": true, "h": 1.4},
	{"id": "chimney", "name": "LITTLE CHIMNEY", "coins": 16, "h": 1.8},
	{"id": "crates", "name": "STACK OF CRATES", "coins": 8, "h": 1.1},
	{"id": "bent_pipe", "name": "BENT PIPE", "coins": 12, "paint": true, "h": 1.2},
	# honey hive things
	{"id": "beehive", "name": "BEEHIVE", "coins": 18, "h": 1.5},
	{"id": "honey_pot", "name": "HONEY POT", "coins": 10, "h": 0.9},
	{"id": "honeycomb", "name": "HONEYCOMB", "coins": 14, "h": 1.3},
	{"id": "giant_flower", "name": "GIANT FLOWER", "coins": 12, "paint": true, "h": 1.7},
	{"id": "toy_bee", "name": "BUZZY BEE", "coins": 16, "h": 1.4},
	{"id": "honey_dipper", "name": "HONEY SPOON", "coins": 8, "h": 1.2},
	# tick tock town things
	{"id": "grand_clock", "name": "GRANDFATHER CLOCK", "coins": 20, "paint": true, "h": 2.0},
	{"id": "alarm_clock", "name": "ALARM CLOCK", "coins": 14, "paint": true, "h": 1.1},
	{"id": "hourglass", "name": "HOURGLASS", "coins": 12, "h": 1.2},
	{"id": "gold_bell", "name": "GOLDEN BELL", "coins": 18, "h": 1.6},
	{"id": "cuckoo_clock", "name": "CUCKOO CLOCK", "coins": 16, "h": 1.7},
	{"id": "toy_stopwatch", "name": "STOP CLOCK", "coins": 15, "h": 1.5},
	# firework festival things
	{"id": "paper_lantern", "name": "PAPER LANTERN", "coins": 12, "paint": true, "h": 1.7},
	{"id": "red_gate", "name": "FESTIVAL GATE", "coins": 22, "paint": true, "h": 2.0},
	{"id": "toy_firework", "name": "BIG ROCKET", "coins": 16, "paint": true, "h": 1.9},
	{"id": "cracker_box", "name": "FIRECRACKER BOX", "coins": 14, "h": 1.1},
	{"id": "fest_stall", "name": "FESTIVAL STALL", "coins": 20, "paint": true, "h": 1.7},
	{"id": "big_drum", "name": "BIG DRUM", "coins": 18, "h": 1.5},
	# splash park things
	{"id": "sun_umbrella", "name": "SUN UMBRELLA", "coins": 16, "paint": true, "h": 2.0},
	{"id": "rubber_ring", "name": "RUBBER RING", "coins": 12, "paint": true, "h": 1.2},
	{"id": "beach_ball", "name": "BEACH BALL", "coins": 10, "h": 0.9},
	{"id": "toy_geyser", "name": "LITTLE GEYSER", "coins": 20, "h": 1.9},
	{"id": "kiddie_pool", "name": "PADDLING POOL", "coins": 18, "paint": true, "h": 0.6},
	{"id": "ice_cart", "name": "ICE CREAM CART", "coins": 22, "paint": true, "h": 1.8},
	# train town things
	{"id": "toy_train", "name": "TOY TRAIN", "coins": 24, "paint": true, "h": 1.3},
	{"id": "rail_signal", "name": "RAILWAY SIGNAL", "coins": 14, "h": 2.0},
	{"id": "water_tank", "name": "WATER TOWER", "coins": 20, "paint": true, "h": 2.0},
	{"id": "station_bench", "name": "STATION BENCH", "coins": 12, "paint": true, "h": 0.9},
	{"id": "luggage", "name": "SUITCASES", "coins": 10, "paint": true, "h": 1.1},
	{"id": "rail_lever", "name": "TRAIN LEVER", "coins": 16, "h": 1.3},
	# knights' fair things
	{"id": "toy_catapult", "name": "TOY CATAPULT", "coins": 24, "h": 1.3},
	{"id": "fair_tent", "name": "FAIR TENT", "coins": 22, "paint": true, "h": 1.9},
	{"id": "banner_pole", "name": "BANNER", "coins": 12, "paint": true, "h": 2.2},
	{"id": "hay_knight", "name": "HAY KNIGHT", "coins": 14, "h": 1.7},
	{"id": "shield_rack", "name": "SHIELD RACK", "coins": 16, "paint": true, "h": 1.2},
	{"id": "knight_armor", "name": "SUIT OF ARMOUR", "coins": 26, "h": 1.9},
	# pinball palace things
	{"id": "toy_bumper", "name": "BUMPER", "coins": 22, "paint": true, "h": 1.3},
	{"id": "big_pinball", "name": "BIG PINBALL", "coins": 14, "h": 1.2},
	{"id": "toy_flipper", "name": "FLIPPER", "coins": 16, "paint": true, "h": 0.8},
	{"id": "neon_star", "name": "NEON STAR", "coins": 18, "h": 2.0},
	{"id": "score_sign", "name": "SCORE SIGN", "coins": 20, "paint": true, "h": 2.2},
	{"id": "ball_plunger", "name": "BALL LAUNCHER", "coins": 18, "h": 1.2},
	# frosty rink things
	{"id": "toy_puck", "name": "BIG PUCK", "coins": 14, "paint": true, "h": 0.6},
	{"id": "hockey_goal", "name": "HOCKEY GOAL", "coins": 22, "paint": true, "h": 1.5},
	{"id": "hockey_sticks", "name": "HOCKEY STICKS", "coins": 14, "paint": true, "h": 1.6},
	{"id": "ice_penguin", "name": "ICE PENGUIN", "coins": 24, "h": 1.5},
	{"id": "snow_fort", "name": "SNOW FORT", "coins": 20, "paint": true, "h": 1.7},
	{"id": "cocoa_stand", "name": "COCOA STAND", "coins": 26, "paint": true, "h": 2.3},
	# game night things
	{"id": "big_domino", "name": "BIG DOMINO", "coins": 14, "h": 1.7},
	{"id": "big_die", "name": "BIG DIE", "coins": 16, "paint": true, "h": 1.1},
	{"id": "chess_pawn", "name": "CHESS PAWN", "coins": 16, "paint": true, "h": 1.6},
	{"id": "checker_table", "name": "CHECKERS TABLE", "coins": 24, "h": 1.0},
	{"id": "chip_stack", "name": "GAME CHIPS", "coins": 12, "paint": true, "h": 0.9},
	{"id": "card_house", "name": "HOUSE OF CARDS", "coins": 22, "h": 1.8},
	# playground things
	{"id": "toy_seesaw", "name": "TOY SEESAW", "coins": 18, "paint": true, "h": 1.0},
	{"id": "swing_set", "name": "SWING SET", "coins": 26, "paint": true, "h": 2.2},
	{"id": "toy_slide", "name": "LITTLE SLIDE", "coins": 24, "paint": true, "h": 1.7},
	{"id": "sand_box", "name": "SANDBOX", "coins": 16, "h": 0.6},
	{"id": "spring_horse", "name": "SPRING HORSE", "coins": 20, "paint": true, "h": 1.2},
	{"id": "merry_go", "name": "MERRY-GO-ROUND", "coins": 28, "paint": true, "h": 1.1},
	# bubble bath things
	{"id": "rubber_duck", "name": "RUBBER DUCK", "coins": 16, "paint": true, "h": 1.0},
	{"id": "bath_tub", "name": "BUBBLE TUB", "coins": 28, "paint": true, "h": 1.2},
	{"id": "soap_bar", "name": "BAR OF SOAP", "coins": 12, "paint": true, "h": 0.6},
	{"id": "towel_rack", "name": "TOWEL RACK", "coins": 18, "paint": true, "h": 1.5},
	{"id": "toy_shower", "name": "SHOWER", "coins": 24, "h": 2.2},
	{"id": "shampoo", "name": "SHAMPOO BOTTLE", "coins": 14, "paint": true, "h": 1.3},
	# fun house things
	{"id": "toy_punchbox", "name": "PUNCH BOX", "coins": 22, "paint": true, "h": 1.2},
	{"id": "funny_mirror", "name": "FUNNY MIRROR", "coins": 20, "paint": true, "h": 2.0},
	{"id": "ball_pit", "name": "BALL PIT", "coins": 24, "paint": true, "h": 0.7},
	{"id": "jack_box", "name": "JACK-IN-THE-BOX", "coins": 22, "paint": true, "h": 1.7},
	{"id": "mini_tent", "name": "STRIPED TENT", "coins": 26, "paint": true, "h": 1.9},
	{"id": "juggle_pins", "name": "JUGGLING PINS", "coins": 12, "h": 0.9},
	# ninja garden things
	{"id": "mini_gong", "name": "LITTLE GONG", "coins": 24, "paint": true, "h": 1.6},
	{"id": "garden_gate", "name": "RED GATE", "coins": 28, "paint": true, "h": 2.4},
	{"id": "cherry_tree", "name": "CHERRY TREE", "coins": 22, "h": 2.2},
	{"id": "stone_lantern", "name": "STONE LANTERN", "coins": 18, "h": 1.4},
	{"id": "bamboo_pot", "name": "BAMBOO POT", "coins": 14, "paint": true, "h": 1.8},
	{"id": "ninja_dummy", "name": "NINJA DUMMY", "coins": 20, "paint": true, "h": 1.6},
	# windy hill things
	{"id": "desk_fan", "name": "BIG FAN", "coins": 22, "paint": true, "h": 1.6},
	{"id": "toy_windmill", "name": "WINDMILL", "coins": 30, "paint": true, "h": 2.6},
	{"id": "kite_stand", "name": "KITE", "coins": 18, "paint": true, "h": 2.4},
	{"id": "pinwheel_pot", "name": "PINWHEELS", "coins": 12, "h": 1.2},
	{"id": "hay_stack", "name": "HAY BALES", "coins": 14, "h": 1.1},
	{"id": "weather_vane", "name": "WEATHER VANE", "coins": 20, "h": 2.2},
	# junkyard things
	{"id": "junk_magnet", "name": "SCRAP MAGNET", "coins": 22, "paint": true, "h": 1.8},
	{"id": "tyre_swing", "name": "TYRE SWING", "coins": 24, "paint": true, "h": 2.4},
	{"id": "oil_drum", "name": "OIL DRUM", "coins": 12, "paint": true, "h": 1.0},
	{"id": "junk_robot", "name": "JUNK ROBOT", "coins": 28, "paint": true, "h": 1.7},
	{"id": "scrap_pile", "name": "SCRAP PILE", "coins": 14, "h": 0.9},
	{"id": "old_sign", "name": "OLD SIGN", "coins": 16, "h": 1.8},
	# sunny farm things
	{"id": "toy_tractor", "name": "TOY TRACTOR", "coins": 26, "paint": true, "h": 1.2},
	{"id": "chicken_coop", "name": "CHICKEN COOP", "coins": 24, "paint": true, "h": 1.6},
	{"id": "watering_can", "name": "WATERING CAN", "coins": 12, "paint": true, "h": 0.8},
	{"id": "milk_churn", "name": "MILK CHURN", "coins": 14, "paint": true, "h": 1.0},
	{"id": "sunflower_pot", "name": "SUNFLOWERS", "coins": 16, "h": 1.8},
	{"id": "farm_gate", "name": "FARM GATE", "coins": 18, "h": 1.2},
	# wizard woods things
	{"id": "toy_cauldron", "name": "CAULDRON", "coins": 22, "paint": true, "h": 1.0},
	{"id": "frog_statue", "name": "FROG STATUE", "coins": 20, "paint": true, "h": 1.0},
	{"id": "crystal_ball", "name": "CRYSTAL BALL", "coins": 26, "paint": true, "h": 1.3},
	{"id": "wizard_hat", "name": "WIZARD HAT", "coins": 16, "paint": true, "h": 1.6},
	{"id": "spell_book", "name": "SPELL BOOK", "coins": 14, "h": 1.1},
	{"id": "star_lamp", "name": "STAR LAMP", "coins": 18, "h": 1.8},
	# safari savanna things
	{"id": "toy_elephant", "name": "TOY ELEPHANT", "coins": 26, "paint": true, "h": 1.3},
	{"id": "bongo_drum", "name": "BONGO DRUMS", "coins": 18, "paint": true, "h": 0.9},
	{"id": "toy_giraffe", "name": "TOY GIRAFFE", "coins": 24, "paint": true, "h": 1.9},
	{"id": "safari_jeep", "name": "SAFARI JEEP", "coins": 28, "paint": true, "h": 1.1},
	{"id": "acacia_tree", "name": "ACACIA TREE", "coins": 20, "h": 1.9},
	{"id": "lion_rock", "name": "LION ROCK", "coins": 22, "h": 1.4},
	# coral reef things
	{"id": "toy_octopus", "name": "TOY OCTOPUS", "coins": 24, "paint": true, "h": 1.1},
	{"id": "fish_tank", "name": "FISH TANK", "coins": 26, "h": 1.3},
	{"id": "toy_submarine", "name": "TOY SUBMARINE", "coins": 28, "paint": true, "h": 1.2},
	{"id": "coral_lamp", "name": "CORAL LAMP", "coins": 18, "h": 1.5},
	{"id": "sea_shell", "name": "GIANT SEA SHELL", "coins": 20, "paint": true, "h": 1.0},
	{"id": "starfish_rug", "name": "STARFISH RUG", "coins": 14, "paint": true, "h": 0.1},
	# dreamland things
	{"id": "teddy_bear", "name": "TEDDY BEAR", "coins": 22, "paint": true, "h": 1.1},
	{"id": "toy_sheep", "name": "TOY SHEEP", "coins": 20, "h": 0.9},
	{"id": "moon_lamp", "name": "MOON LAMP", "coins": 18, "h": 1.5},
	{"id": "star_mobile", "name": "STAR MOBILE", "coins": 20, "h": 1.9},
	{"id": "rocking_horse", "name": "ROCKING HORSE", "coins": 26, "paint": true, "h": 1.3},
	{"id": "dream_catcher", "name": "DREAM CATCHER", "coins": 16, "h": 1.7},
	# party town things
	{"id": "birthday_cake", "name": "BIRTHDAY CAKE", "coins": 24, "paint": true, "h": 1.0},
	{"id": "pinata", "name": "PINATA", "coins": 22, "paint": true, "h": 1.8},
	{"id": "balloon_bunch", "name": "BALLOON BUNCH", "coins": 16, "h": 1.9},
	{"id": "present_pile", "name": "PRESENT PILE", "coins": 20, "paint": true, "h": 1.1},
	{"id": "gumball_machine", "name": "GUMBALL MACHINE", "coins": 26, "paint": true, "h": 1.5},
	{"id": "cupcake_lamp", "name": "CUPCAKE LAMP", "coins": 18, "h": 1.3},
	# mushroom forest things
	{"id": "mushroom_house", "name": "MUSHROOM HOUSE", "coins": 28, "paint": true, "h": 1.9},
	{"id": "mushroom_lamp", "name": "MUSHROOM LAMP", "coins": 18, "h": 1.4},
	{"id": "garden_gnome", "name": "GARDEN GNOME", "coins": 16, "paint": true, "h": 1.2},
	{"id": "tree_stump", "name": "TREE STUMP", "coins": 12, "h": 0.8},
	{"id": "snail_statue", "name": "SNAIL STATUE", "coins": 18, "paint": true, "h": 0.9},
	{"id": "toadstool_seats", "name": "TOADSTOOL SEATS", "coins": 20, "paint": true, "h": 0.7},
	# ice cream island things
	{"id": "ice_cream_truck", "name": "ICE CREAM TRUCK", "coins": 30, "paint": true, "h": 1.7},
	{"id": "milkshake", "name": "GIANT MILKSHAKE", "coins": 20, "paint": true, "h": 1.6},
	{"id": "giant_popsicle", "name": "GIANT POPSICLE", "coins": 16, "paint": true, "h": 1.6},
	{"id": "sprinkle_donut", "name": "SPRINKLE DONUT", "coins": 18, "paint": true, "h": 0.5},
	{"id": "cone_lamp", "name": "CONE LAMP", "coins": 18, "h": 1.5},
	{"id": "scoop_chair", "name": "SCOOP CHAIR", "coins": 22, "paint": true, "h": 0.9},
	# art park things
	{"id": "artist_easel", "name": "ARTIST EASEL", "coins": 20, "h": 1.7},
	{"id": "crayon_box", "name": "CRAYON BOX", "coins": 18, "paint": true, "h": 1.2},
	{"id": "palette_rug", "name": "PALETTE RUG", "coins": 16, "h": 0.1},
	{"id": "paint_cans", "name": "PAINT CANS", "coins": 14, "h": 0.7},
	{"id": "twisty_sculpture", "name": "TWISTY SCULPTURE", "coins": 26, "paint": true, "h": 1.8},
	{"id": "giant_pencil", "name": "GIANT PENCIL", "coins": 16, "paint": true, "h": 1.9},
	# alien planet things
	{"id": "flying_saucer", "name": "FLYING SAUCER", "coins": 26, "h": 1.4},
	{"id": "alien_statue", "name": "ALIEN STATUE", "coins": 22, "paint": true, "h": 1.6},
	{"id": "crystal_cluster", "name": "CRYSTAL CLUSTER", "coins": 20, "h": 1.3},
	{"id": "satellite_dish", "name": "SATELLITE DISH", "coins": 18, "paint": true, "h": 1.5},
	{"id": "space_plant", "name": "SPACE PLANT", "coins": 14, "h": 1.2},
	{"id": "moon_rock_seat", "name": "MOON ROCK SEAT", "coins": 12, "h": 0.6},
	# pizza plaza things
	{"id": "pizza_oven", "name": "PIZZA OVEN", "coins": 24, "h": 1.3},
	{"id": "spinning_pizza", "name": "SPINNING PIZZA", "coins": 22, "h": 1.6},
	{"id": "cafe_table", "name": "CAFE TABLE", "coins": 18, "paint": true, "h": 0.8},
	{"id": "cheese_wedge", "name": "CHEESE WEDGE", "coins": 14, "h": 0.8},
	{"id": "pizza_rug", "name": "PIZZA RUG", "coins": 16, "h": 0.1},
	{"id": "pasta_bowl", "name": "PASTA BOWL", "coins": 16, "paint": true, "h": 0.7},
	# pyramid sands things
	{"id": "mummy_case", "name": "MUMMY CASE", "coins": 26, "h": 1.8},
	{"id": "sphinx_statue", "name": "SPHINX STATUE", "coins": 24, "paint": true, "h": 1.1},
	{"id": "gold_pyramid", "name": "GOLD PYRAMID", "coins": 20, "h": 1.2},
	{"id": "tall_obelisk", "name": "TALL OBELISK", "coins": 16, "paint": true, "h": 2.0},
	{"id": "camel_toy", "name": "CAMEL TOY", "coins": 18, "h": 1.2},
	{"id": "treasure_urn", "name": "TREASURE URN", "coins": 14, "h": 0.9},
	# dragon peaks things
	{"id": "dragon_statue", "name": "DRAGON STATUE", "coins": 28, "paint": true, "h": 1.7},
	{"id": "dragon_egg_nest", "name": "DRAGON EGG NEST", "coins": 22, "h": 0.9},
	{"id": "gold_hoard", "name": "GOLD HOARD", "coins": 20, "h": 0.7},
	{"id": "knight_shield", "name": "KNIGHT SHIELD", "coins": 16, "paint": true, "h": 1.3},
	{"id": "bone_bench", "name": "BONE BENCH", "coins": 14, "h": 0.6},
	{"id": "fire_bowl", "name": "FIRE BOWL", "coins": 18, "h": 1.0},
	# hero city things
	{"id": "hero_statue", "name": "HERO STATUE", "coins": 28, "paint": true, "h": 1.8},
	{"id": "phone_booth", "name": "PHONE BOOTH", "coins": 22, "paint": true, "h": 1.9},
	{"id": "comic_stack", "name": "COMIC STACK", "coins": 12, "h": 0.6},
	{"id": "hero_mask_sign", "name": "HERO MASK SIGN", "coins": 16, "paint": true, "h": 1.4},
	{"id": "fire_hydrant", "name": "FIRE HYDRANT", "coins": 12, "paint": true, "h": 0.8},
	{"id": "star_trophy", "name": "STAR TROPHY", "coins": 24, "h": 1.1},
	# robot lab things
	{"id": "robot_buddy", "name": "ROBOT BUDDY", "coins": 26, "paint": true, "h": 1.5},
	{"id": "plasma_ball", "name": "PLASMA BALL", "coins": 22, "h": 1.1},
	{"id": "control_panel", "name": "CONTROL PANEL", "coins": 18, "paint": true, "h": 1.2},
	{"id": "oil_can", "name": "OIL CAN", "coins": 10, "paint": true, "h": 0.8},
	{"id": "lab_flasks", "name": "LAB FLASKS", "coins": 16, "h": 1.0},
	{"id": "robot_arm", "name": "ROBOT ARM", "coins": 24, "paint": true, "h": 1.7},
	# skate park things
	{"id": "skate_ramp", "name": "SKATE RAMP", "coins": 24, "paint": true, "h": 0.9},
	{"id": "big_speaker", "name": "BIG SPEAKER", "coins": 22, "paint": true, "h": 1.6},
	{"id": "graffiti_board", "name": "GRAFFITI BOARD", "coins": 16, "h": 1.4},
	{"id": "traffic_cone", "name": "TRAFFIC CONE", "coins": 8, "h": 0.8},
	{"id": "skate_helmet", "name": "SKATE HELMET", "coins": 14, "paint": true, "h": 0.6},
	{"id": "giant_sneaker", "name": "GIANT SNEAKER", "coins": 20, "paint": true, "h": 0.8},
	# monster truck rally things
	{"id": "monster_truck", "name": "MONSTER TRUCK", "coins": 30, "paint": true, "h": 1.3},
	{"id": "traffic_light", "name": "TRAFFIC LIGHT", "coins": 18, "h": 1.9},
	{"id": "checkered_flag", "name": "CHECKERED FLAG", "coins": 12, "h": 1.8},
	{"id": "giant_tire", "name": "GIANT TYRE", "coins": 14, "paint": true, "h": 0.9},
	{"id": "gas_pump", "name": "GAS PUMP", "coins": 20, "paint": true, "h": 1.5},
	{"id": "tool_chest", "name": "TOOL CHEST", "coins": 16, "paint": true, "h": 1.1},
	# gooey gulch things
	{"id": "slime_blob", "name": "SLIME BUDDY", "coins": 24, "paint": true, "h": 1.0},
	{"id": "goo_fountain", "name": "GOO FOUNTAIN", "coins": 26, "h": 1.4},
	{"id": "goo_lamp", "name": "GOO LAMP", "coins": 16, "h": 1.3},
	{"id": "slime_drum", "name": "SLIME DRUM", "coins": 14, "paint": true, "h": 1.1},
	{"id": "hazard_sign", "name": "SLIPPERY SIGN", "coins": 10, "h": 1.6},
	{"id": "slime_jar", "name": "SLIME JAR", "coins": 12, "h": 0.8},
	# movie studio things
	{"id": "stage_light", "name": "STAGE LIGHT", "coins": 22, "h": 1.7},
	{"id": "clapperboard", "name": "CLAPPERBOARD", "coins": 14, "h": 1.0},
	{"id": "walk_star", "name": "STAR TILE", "coins": 12, "paint": true, "h": 0.2},
	{"id": "directors_chair", "name": "DIRECTOR'S CHAIR", "coins": 18, "paint": true, "h": 1.3},
	{"id": "movie_poster", "name": "MOVIE POSTER", "coins": 16, "h": 1.7},
	{"id": "film_projector", "name": "FILM PROJECTOR", "coins": 24, "h": 1.2},
	# fire station things
	{"id": "fire_truck", "name": "FIRE TRUCK", "coins": 30, "paint": true, "h": 1.2},
	{"id": "fire_bell", "name": "FIRE BELL", "coins": 18, "h": 1.5},
	{"id": "fire_helmet", "name": "FIRE HELMET", "coins": 14, "paint": true, "h": 0.7},
	{"id": "extinguisher", "name": "EXTINGUISHER", "coins": 12, "h": 1.0},
	{"id": "hose_reel", "name": "HOSE REEL", "coins": 16, "h": 1.1},
	{"id": "fire_ladder", "name": "FIRE LADDER", "coins": 14, "h": 1.7},
	# construction site things
	{"id": "toy_digger", "name": "TOY DIGGER", "coins": 30, "paint": true, "h": 1.3},
	{"id": "toy_crane", "name": "TOY CRANE", "coins": 26, "h": 1.7},
	{"id": "wheelbarrow", "name": "WHEELBARROW", "coins": 14, "paint": true, "h": 0.8},
	{"id": "brick_pile", "name": "BRICK PILE", "coins": 12, "h": 0.7},
	{"id": "road_barrier", "name": "ROAD BARRIER", "coins": 12, "h": 1.0},
	{"id": "cement_bag", "name": "CEMENT BAGS", "coins": 10, "h": 0.6},
	# treehouse forest things
	{"id": "toy_treehouse", "name": "TOY TREEHOUSE", "coins": 30, "paint": true, "h": 1.6},
	{"id": "tire_swing", "name": "TIRE SWING", "coins": 22, "h": 1.7},
	{"id": "birdhouse", "name": "BIRDHOUSE", "coins": 14, "paint": true, "h": 1.4},
	{"id": "acorn_pile", "name": "ACORN PILE", "coins": 10, "h": 0.5},
	{"id": "log_bench", "name": "LOG BENCH", "coins": 12, "h": 0.6},
	{"id": "pine_tree", "name": "LITTLE PINE TREE", "coins": 14, "h": 1.6},
	# bakery things
	{"id": "stand_mixer", "name": "STAND MIXER", "coins": 26, "paint": true, "h": 0.95},
	{"id": "cupcake_tower", "name": "CUPCAKE TOWER", "coins": 24, "h": 1.3},
	{"id": "bread_basket", "name": "BREAD BASKET", "coins": 12, "h": 0.6},
	{"id": "rolling_pin", "name": "ROLLING PIN", "coins": 10, "h": 0.4},
	{"id": "cookie_plate", "name": "COOKIE PLATE", "coins": 12, "h": 0.4},
	{"id": "flour_sack", "name": "FLOUR SACK", "coins": 10, "h": 0.75},
	# unicorn meadow things
	{"id": "rocking_unicorn", "name": "ROCKING UNICORN", "coins": 30, "paint": true, "h": 1.2},
	{"id": "rainbow_slide", "name": "RAINBOW SLIDE", "coins": 26, "h": 1.3},
	{"id": "magic_wand", "name": "MAGIC WAND", "coins": 14, "h": 1.2},
	{"id": "cloud_cushion", "name": "CLOUD CUSHION", "coins": 12, "h": 0.5},
	{"id": "rainbow_rug", "name": "RAINBOW RUG", "coins": 14, "h": 0.1},
	{"id": "crystal_heart", "name": "CRYSTAL HEART", "coins": 16, "h": 1.0},
	# puppy park things
	{"id": "toy_doghouse", "name": "TOY DOG HOUSE", "coins": 28, "paint": true, "h": 1.1},
	{"id": "ball_launcher", "name": "BALL LAUNCHER", "coins": 24, "h": 1.0},
	{"id": "dog_bowl", "name": "DOG BOWL", "coins": 10, "paint": true, "h": 0.3},
	{"id": "dog_bed", "name": "DOG BED", "coins": 14, "paint": true, "h": 0.4},
	{"id": "paw_rug", "name": "PAW PRINT RUG", "coins": 12, "h": 0.1},
	{"id": "biscuit_jar", "name": "BISCUIT JAR", "coins": 12, "h": 0.8},
	# police station things
	{"id": "toy_police_car", "name": "TOY POLICE CAR", "coins": 28, "h": 0.9},
	{"id": "jail_cell", "name": "TOY JAIL", "coins": 22, "h": 1.3},
	{"id": "big_badge", "name": "BIG BADGE", "coins": 14, "h": 1.1},
	{"id": "stop_sign", "name": "STOP SIGN", "coins": 12, "h": 1.4},
	{"id": "police_desk", "name": "POLICE DESK", "coins": 18, "paint": true, "h": 0.8},
	{"id": "donut_box", "name": "DONUT BOX", "coins": 10, "h": 0.3},
	# go-kart raceway things
	{"id": "toy_gokart", "name": "TOY GO-KART", "coins": 28, "paint": true, "h": 0.7},
	{"id": "start_lights", "name": "START LIGHTS", "coins": 22, "h": 1.7},
	{"id": "tyre_stack", "name": "TYRE STACK", "coins": 10, "h": 0.8},
	{"id": "finish_arch", "name": "FINISH ARCH", "coins": 24, "h": 1.6},
	{"id": "race_helmet", "name": "RACE HELMET", "coins": 14, "paint": true, "h": 1.1},
	{"id": "pit_toolbox", "name": "PIT TOOLBOX", "coins": 12, "paint": true, "h": 0.6},
	# campsite things
	{"id": "toy_canoe", "name": "TOY CANOE", "coins": 24, "paint": true, "h": 0.5},
	{"id": "owl_post", "name": "OWL POST", "coins": 20, "h": 1.5},
	{"id": "camp_backpack", "name": "CAMP BACKPACK", "coins": 12, "paint": true, "h": 0.8},
	{"id": "smores_plate", "name": "S'MORES PLATE", "coins": 10, "h": 0.3},
	{"id": "camp_cooler", "name": "CAMP COOLER", "coins": 12, "paint": true, "h": 0.6},
	{"id": "camp_sign", "name": "CAMP SIGNPOST", "coins": 14, "h": 1.4},
	# north pole things
	{"id": "toy_sleigh", "name": "TOY SLEIGH", "coins": 30, "paint": true, "h": 0.8},
	{"id": "xmas_tree", "name": "CHRISTMAS TREE", "coins": 26, "h": 1.6},
	{"id": "gift_stack", "name": "GIFT STACK", "coins": 16, "h": 0.7},
	{"id": "snow_globe", "name": "SNOW GLOBE", "coins": 18, "h": 0.9},
	{"id": "gingerbread_house", "name": "GINGERBREAD HOUSE", "coins": 22, "h": 0.9},
	{"id": "milk_cookies", "name": "MILK AND COOKIES", "coins": 8, "h": 0.4},
	# storybook library things
	{"id": "toy_bookworm", "name": "TOY BOOKWORM", "coins": 22, "h": 0.8},
	{"id": "abc_blocks", "name": "ABC BLOCKS", "coins": 14, "h": 0.8},
	{"id": "book_tower", "name": "BOOK TOWER", "coins": 16, "h": 1.2},
	{"id": "world_globe", "name": "WORLD GLOBE", "coins": 18, "h": 1.1},
	{"id": "reading_beanbag", "name": "READING BEANBAG", "coins": 16, "paint": true, "h": 0.7},
	{"id": "giant_crayon", "name": "GIANT CRAYON", "coins": 12, "h": 1.5},
	# magic show things
	{"id": "hat_bunny", "name": "TOP HAT BUNNY", "coins": 20, "h": 0.9},
	{"id": "trick_box", "name": "TRICK BOX", "coins": 16, "h": 0.8},
	{"id": "magic_trunk", "name": "MAGIC TRUNK", "coins": 18, "h": 0.8},
	{"id": "stage_curtain", "name": "STAGE CURTAIN", "coins": 20, "paint": true, "h": 1.8},
	{"id": "dove_cage", "name": "DOVE CAGE", "coins": 16, "h": 1.0},
	{"id": "magic_cape", "name": "MAGIC CAPE", "coins": 14, "h": 1.5},
	# theme park things
	{"id": "toy_carousel", "name": "TOY CAROUSEL", "coins": 24, "h": 1.3},
	{"id": "toy_coaster", "name": "TOY COASTER", "coins": 22, "h": 1.0},
	{"id": "cotton_candy", "name": "COTTON CANDY STAND", "coins": 16, "h": 1.4},
	{"id": "ferris_wheel", "name": "TOY FERRIS WHEEL", "coins": 24, "h": 1.7},
	{"id": "ring_toss", "name": "RING TOSS", "coins": 12, "h": 0.8},
	{"id": "ticket_stand", "name": "TICKET STAND", "coins": 14, "paint": true, "h": 1.5},
	# submarine bay things
	{"id": "sonar_screen", "name": "SONAR SCREEN", "coins": 22, "h": 1.0},
	{"id": "diving_helmet", "name": "DIVING HELMET", "coins": 20, "h": 0.9},
	{"id": "porthole", "name": "PORTHOLE WINDOW", "coins": 14, "h": 1.0},
	{"id": "life_ring", "name": "LIFE RING", "coins": 10, "h": 1.1},
	{"id": "toy_periscope", "name": "TOY PERISCOPE", "coins": 16, "paint": true, "h": 1.5},
	{"id": "message_bottle", "name": "MESSAGE IN A BOTTLE", "coins": 12, "h": 0.7},
	# space station things
	{"id": "space_radio", "name": "SPACE RADIO", "coins": 20, "h": 1.3},
	{"id": "toy_astronaut", "name": "TOY ASTRONAUT", "coins": 22, "h": 1.1},
	{"id": "planet_mobile", "name": "PLANET MOBILE", "coins": 18, "h": 1.8},
	{"id": "moon_globe", "name": "MOON GLOBE", "coins": 14, "h": 1.0},
	{"id": "star_map", "name": "STAR MAP", "coins": 12, "paint": true, "h": 1.4},
	{"id": "astro_snacks", "name": "SPACE SNACK BOX", "coins": 10, "h": 0.6},
	# pixel park things
	{"id": "arcade_cabinet", "name": "ARCADE CABINET", "coins": 26, "h": 1.8},
	{"id": "pixel_heart", "name": "PIXEL HEART", "coins": 16, "h": 0.8},
	{"id": "giant_controller", "name": "GIANT CONTROLLER", "coins": 18, "h": 0.5},
	{"id": "high_score_board", "name": "HIGH SCORE BOARD", "coins": 14, "h": 1.6},
	{"id": "pixel_rug", "name": "PIXEL RUG", "coins": 10, "paint": true, "h": 0.05},
	{"id": "coin_stack", "name": "PIXEL COIN STACK", "coins": 12, "h": 0.9},
	# chocolate factory things
	{"id": "choco_bunny", "name": "CHOCOLATE BUNNY", "coins": 20, "h": 1.1},
	{"id": "toy_conveyor", "name": "TOY CONVEYOR BELT", "coins": 22, "h": 0.7},
	{"id": "giant_lollipop", "name": "GIANT LOLLIPOP", "coins": 14, "h": 1.7},
	{"id": "cocoa_mug", "name": "COCOA MUG", "coins": 12, "h": 0.8},
	{"id": "choco_bench", "name": "CHOCOLATE BAR BENCH", "coins": 16, "h": 0.6},
	{"id": "wrapper_rug", "name": "CANDY WRAPPER RUG", "coins": 10, "paint": true, "h": 0.05},
	# rainbow hills things
	{"id": "sun_catcher", "name": "SUN CATCHER", "coins": 18, "h": 1.6},
	{"id": "pot_of_gold", "name": "POT OF GOLD", "coins": 24, "h": 0.7},
	{"id": "rainbow_bridge", "name": "RAINBOW BRIDGE", "coins": 20, "h": 1.0},
	{"id": "cloud_couch", "name": "CLOUD COUCH", "coins": 16, "h": 0.7},
	{"id": "rainbow_windsock", "name": "RAINBOW WINDSOCK", "coins": 12, "h": 1.8},
	{"id": "stripe_rug", "name": "RAINBOW STRIPE RUG", "coins": 10, "paint": true, "h": 0.05},
	# night forest things
	{"id": "star_projector", "name": "STAR PROJECTOR", "coins": 22, "h": 0.6},
	{"id": "hoot_owl", "name": "HOOT OWL", "coins": 18, "h": 1.4},
	{"id": "firefly_lantern", "name": "FIREFLY LANTERN", "coins": 16, "h": 1.6},
	{"id": "mushroom_stool", "name": "MUSHROOM STOOL", "coins": 12, "h": 0.6},
	{"id": "bat_house", "name": "BAT HOUSE", "coins": 14, "h": 1.7},
	{"id": "moon_rug", "name": "MOON RUG", "coins": 10, "paint": true, "h": 0.05},
	# kitty town things
	{"id": "cat_tower", "name": "CAT TREE TOWER", "coins": 24, "h": 1.8},
	{"id": "squeaky_mouse", "name": "SQUEAKY MOUSE", "coins": 14, "h": 0.4},
	{"id": "cat_bowl", "name": "KITTY FOOD BOWL", "coins": 8, "h": 0.3},
	{"id": "kitty_bed", "name": "KITTY BED", "coins": 16, "paint": true, "h": 0.5},
	{"id": "yarn_basket", "name": "YARN BASKET", "coins": 12, "h": 0.6},
	{"id": "fish_poster", "name": "FISH POSTER", "coins": 10, "h": 1.3},
	# sky airport things
	{"id": "toy_jet", "name": "TOY JET", "coins": 22, "h": 0.8},
	{"id": "tower_radio", "name": "TOWER RADIO", "coins": 16, "h": 0.6},
	{"id": "hot_air_balloon", "name": "HOT AIR BALLOON", "coins": 26, "paint": true, "h": 2.2},
	{"id": "luggage_cart", "name": "LUGGAGE CART", "coins": 14, "h": 0.9},
	{"id": "windsock_pole", "name": "WIND SOCK", "coins": 10, "h": 1.8},
	{"id": "runway_rug", "name": "RUNWAY RUG", "coins": 10, "h": 0.05},
	# gumball land things
	{"id": "bubble_blower", "name": "BUBBLE GUM BLOWER", "coins": 18, "h": 1.0},
	{"id": "gum_dispenser", "name": "GUM DISPENSER", "coins": 16, "h": 0.9},
	{"id": "giant_gumdrop", "name": "GIANT GUMDROP", "coins": 12, "paint": true, "h": 0.8},
	{"id": "bubble_chair", "name": "BUBBLE CHAIR", "coins": 20, "paint": true, "h": 1.0},
	{"id": "sweet_lamp", "name": "LOLLIPOP LAMP", "coins": 14, "h": 1.6},
	{"id": "gumball_rug", "name": "GUMBALL RUG", "coins": 10, "h": 0.05},
	# froggy pond things
	{"id": "frog_fountain", "name": "FROG FOUNTAIN", "coins": 22, "h": 0.9},
	{"id": "ringding_toy", "name": "RING-DING FROG TOY", "coins": 20, "h": 0.8},
	{"id": "lily_lamp", "name": "LILY LAMP", "coins": 14, "h": 1.2},
	{"id": "cattail_vase", "name": "CATTAIL VASE", "coins": 10, "h": 1.2},
	{"id": "frog_stool", "name": "FROG STOOL", "coins": 12, "paint": true, "h": 0.5},
	{"id": "pond_rug", "name": "POND RUG", "coins": 10, "h": 0.05},
	# breakfast town things
	{"id": "pancake_tower", "name": "PANCAKE TOWER", "coins": 18, "h": 0.9},
	{"id": "egg_timer", "name": "EGG TIMER", "coins": 12, "h": 0.4},
	{"id": "cereal_bowl", "name": "CEREAL BOWL", "coins": 10, "h": 0.4},
	{"id": "juice_jug", "name": "JUICE JUG", "coins": 12, "h": 0.6},
	{"id": "breakfast_table", "name": "BREAKFAST TABLE", "coins": 24, "paint": true, "h": 0.8},
	{"id": "egg_rug", "name": "FRIED EGG RUG", "coins": 10, "h": 0.05},
	# super market things
	{"id": "toy_till", "name": "TOY TILL", "coins": 16, "h": 0.5},
	{"id": "toy_cart", "name": "TOY SHOPPING CART", "coins": 18, "h": 0.8},
	{"id": "fruit_stand", "name": "FRUIT STAND", "coins": 20, "h": 1.0},
	{"id": "snack_shelf", "name": "SNACK SHELF", "coins": 18, "paint": true, "h": 1.4},
	{"id": "shop_sign", "name": "OPEN SIGN", "coins": 10, "h": 1.4},
	{"id": "checkout_rug", "name": "CHECKOUT RUG", "coins": 10, "h": 0.05},
	# school yard things
	{"id": "school_bus_toy", "name": "TOY SCHOOL BUS", "coins": 20, "h": 0.6},
	{"id": "abc_toy", "name": "ABC BLOCKS", "coins": 14, "h": 0.6},
	{"id": "school_backpack", "name": "BACKPACK", "coins": 12, "paint": true, "h": 0.6},
	{"id": "pencil_cup", "name": "PENCIL CUP", "coins": 8, "h": 0.5},
	{"id": "ruler_bench", "name": "RULER BENCH", "coins": 16, "h": 0.5},
	{"id": "abc_rug", "name": "ABC RUG", "coins": 10, "h": 0.05},
	# blue bomb factory things
	{"id": "bomb_plush", "name": "BLUE BOMB PLUSHIE", "coins": 16, "h": 0.6},
	{"id": "factory_whistle", "name": "FACTORY WHISTLE", "coins": 18, "h": 0.8},
	{"id": "bomb_crate", "name": "BOMB CRATE", "coins": 10, "paint": true, "h": 0.5},
	{"id": "mini_conveyor", "name": "MINI CONVEYOR", "coins": 20, "h": 0.5},
	{"id": "fuse_lamp", "name": "FUSE LAMP", "coins": 14, "h": 0.8},
	{"id": "boom_rug", "name": "BOOM RUG", "coins": 10, "h": 0.05},
	# pipe land things
	{"id": "toy_warp_pipe", "name": "TOY WARP PIPE", "coins": 14, "paint": true, "h": 0.85},
	{"id": "coin_block_lamp", "name": "COIN BLOCK LAMP", "coins": 16, "h": 0.8},
	{"id": "pipe_planter", "name": "PIPE PLANTER", "coins": 12, "h": 0.9},
	{"id": "pipe_bench", "name": "PIPE BENCH", "coins": 18, "paint": true, "h": 0.7},
	{"id": "mushroom_buddy", "name": "MUSHROOM BUDDY", "coins": 16, "h": 0.8},
	{"id": "shroom_spot_rug", "name": "SPOTTY MUSHROOM RUG", "coins": 10, "h": 0.05},
	# laundry land things
	{"id": "toy_washer", "name": "TOY WASHER", "coins": 16, "h": 0.62},
	{"id": "laundry_basket", "name": "LAUNDRY BASKET", "coins": 10, "h": 0.5},
	{"id": "sock_clothesline", "name": "SOCK CLOTHESLINE", "coins": 12, "h": 0.9},
	{"id": "bubble_lamp", "name": "BUBBLE LAMP", "coins": 12, "h": 1.0},
	{"id": "sock_puppet_show", "name": "SOCK PUPPET SHOW", "coins": 16, "paint": true, "h": 1.1},
	{"id": "bubbly_bath_mat", "name": "BUBBLY BATH MAT", "coins": 10, "h": 0.05},
	# rainy day town things
	{"id": "squelchy_boots", "name": "SQUELCHY BOOTS", "coins": 12, "h": 0.5},
	{"id": "toy_raincloud", "name": "TOY RAIN CLOUD", "coins": 14, "h": 1.0},
	{"id": "umbrella_stand", "name": "UMBRELLA STAND", "coins": 12, "h": 0.85},
	{"id": "rainbow_lamp", "name": "RAINBOW LAMP", "coins": 14, "h": 0.75},
	{"id": "raincoat_hook", "name": "RAINCOAT HOOK", "coins": 14, "paint": true, "h": 1.45},
	{"id": "puddle_rug", "name": "PUDDLE RUG", "coins": 10, "h": 0.05},
	# mini golf things
	{"id": "golf_windmill", "name": "GOLF WINDMILL", "coins": 16, "h": 1.1},
	{"id": "golf_cart_toy", "name": "TOY GOLF CART", "coins": 16, "h": 0.76},
	{"id": "golf_bag", "name": "GOLF BAG", "coins": 12, "h": 0.95},
	{"id": "flag_pin", "name": "FLAG PIN", "coins": 10, "h": 1.02},
	{"id": "golf_trophy", "name": "GOLF TROPHY", "coins": 14, "h": 0.7},
	{"id": "putting_rug", "name": "PUTTING GREEN RUG", "coins": 10, "h": 0.05},
	# snowball fort things
	{"id": "wheee_sled", "name": "WHEEE SLED", "coins": 14, "paint": true, "h": 0.4},
	{"id": "snowball_pile", "name": "SNOWBALL PILE", "coins": 10, "h": 0.56},
	{"id": "snowball_wall", "name": "SNOWBALL WALL", "coins": 12, "h": 0.75},
	{"id": "scarf_rack", "name": "SCARF RACK", "coins": 12, "h": 1.1},
	{"id": "igloo_lamp", "name": "IGLOO LAMP", "coins": 14, "h": 0.45},
	{"id": "snow_angel_rug", "name": "SNOW ANGEL RUG", "coins": 10, "h": 0.05},
	# sneezy garden things
	{"id": "sniffly_daisy", "name": "SNIFFLY DAISY", "coins": 14, "h": 0.9},
	{"id": "splishy_can", "name": "SPLISHY CAN", "coins": 12, "paint": true, "h": 0.55},
	{"id": "bird_bath", "name": "BIRD BATH", "coins": 14, "h": 0.8},
	{"id": "ladybug_stool", "name": "LADYBUG STOOL", "coins": 12, "h": 0.45},
	{"id": "flower_bench", "name": "FLOWER BENCH", "coins": 16, "paint": true, "h": 0.75},
	{"id": "petal_rug", "name": "PETAL RUG", "coins": 10, "h": 0.05},
	# tiki island things
	{"id": "toy_ukulele", "name": "UKULELE", "coins": 14, "h": 0.75},
	{"id": "smiling_tiki", "name": "SMILING TIKI", "coins": 18, "h": 0.95},
	{"id": "coconut_drink", "name": "COCONUT DRINK", "coins": 8, "h": 0.45},
	{"id": "little_straw_hut", "name": "LITTLE STRAW HUT", "coins": 20, "paint": true, "h": 1.0},
	{"id": "pineapple_lamp", "name": "PINEAPPLE LAMP", "coins": 14, "h": 0.8},
	{"id": "surf_rug", "name": "SURF RUG", "coins": 10, "h": 0.05},
	# burger diner things
	{"id": "diner_jukebox", "name": "DOO-WOP JUKEBOX", "coins": 18, "h": 0.95},
	{"id": "shake_lamp", "name": "MILKSHAKE LAMP", "coins": 14, "h": 1.0},
	{"id": "fries_stand", "name": "FRIES STAND", "coins": 16, "paint": true, "h": 1.2},
	{"id": "diner_booth", "name": "DINER BOOTH", "coins": 18, "paint": true, "h": 0.8},
	{"id": "ketchup_bottle", "name": "KETCHUP BOTTLE", "coins": 12, "h": 0.85},
	{"id": "checker_rug", "name": "CHECKER RUG", "coins": 10, "h": 0.05},
	# noodle town pasta things
	{"id": "pasta_pot", "name": "BLUB BLUB PASTA POT", "coins": 16, "h": 0.75},
	{"id": "cheese_grater", "name": "SCRITCH GRATER", "coins": 14, "h": 0.8},
	{"id": "fork_lamp", "name": "GIANT FORK LAMP", "coins": 14, "h": 1.3},
	{"id": "meatball_beanbag", "name": "MEATBALL BEANBAG", "coins": 14, "h": 0.6},
	{"id": "tomato_stool", "name": "TOMATO STOOL", "coins": 10, "h": 0.42},
	{"id": "picnic_rug", "name": "PICNIC RUG", "coins": 10, "h": 0.05},
	# potty park things
	{"id": "toy_toilet", "name": "TOY TOILET", "coins": 18, "h": 0.9},
	{"id": "rubber_plunger", "name": "RUBBER PLUNGER", "coins": 12, "h": 0.9},
	{"id": "tp_tower", "name": "PAPER ROLL TOWER", "coins": 14, "h": 0.75},
	{"id": "toothbrush_lamp", "name": "TOOTHBRUSH LAMP", "coins": 16, "h": 1.15},
	{"id": "soap_stool", "name": "SOAP STOOL", "coins": 14, "paint": true, "h": 0.4},
	{"id": "tile_rug", "name": "TILE RUG", "coins": 10, "h": 0.05},
	# lighthouse cove things
	{"id": "brass_foghorn", "name": "FOGHORN", "coins": 18, "h": 0.95},
	{"id": "ship_bell", "name": "SHIP BELL", "coins": 16, "h": 0.85},
	{"id": "rope_coil", "name": "ROPE COIL", "coins": 10, "h": 0.3},
	{"id": "lobster_pot", "name": "LOBSTER POT", "coins": 16, "h": 0.6},
	{"id": "harbor_lantern", "name": "HARBOR LANTERN", "coins": 14, "paint": true, "h": 0.75},
	{"id": "dock_rug", "name": "STRIPED DOCK RUG", "coins": 10, "h": 0.05},
	# taco fiesta things
	{"id": "shaka_maracas", "name": "SHAKA MARACAS", "coins": 14, "h": 0.7},
	{"id": "sizzle_sauce", "name": "SIZZLE SAUCE", "coins": 12, "h": 0.85},
	{"id": "chili_lamp", "name": "CHILI PEPPER LAMP", "coins": 16, "h": 1.15},
	{"id": "fiesta_cactus", "name": "POTTED CACTUS", "coins": 14, "paint": true, "h": 1.0},
	{"id": "taco_beanbag", "name": "TACO BEANBAG", "coins": 18, "h": 0.6},
	{"id": "fiesta_rug", "name": "FIESTA RUG", "coins": 10, "h": 0.05},
	# popcorn palace snack bar things
	{"id": "giant_popcorn_tub", "name": "GIANT POPCORN TUB", "coins": 16, "h": 0.9},
	{"id": "ticket_machine", "name": "TICKET MACHINE", "coins": 18, "h": 1.0},
	{"id": "velvet_seat", "name": "RED VELVET SEAT", "coins": 18, "paint": true, "h": 0.85},
	{"id": "giant_soda_cup", "name": "GIANT SODA CUP", "coins": 14, "h": 1.2},
	{"id": "marquee_lamp", "name": "MARQUEE LAMP", "coins": 16, "h": 1.35},
	{"id": "red_carpet_rug", "name": "RED CARPET RUG", "coins": 10, "h": 0.05},
	# bouncy castle things
	{"id": "mini_bounce_house", "name": "MINI BOUNCE HOUSE", "coins": 20, "paint": true, "h": 0.95},
	{"id": "toy_air_horn", "name": "TOY AIR HORN", "coins": 14, "h": 0.6},
	{"id": "hoppy_ball", "name": "HOPPY BALL", "coins": 16, "h": 0.75},
	{"id": "blowup_chair", "name": "BLOW-UP CHAIR", "coins": 16, "paint": true, "h": 0.7},
	{"id": "blowup_dino", "name": "BLOW-UP DINO", "coins": 18, "h": 0.9},
	{"id": "bounce_rug", "name": "STRIPY BOUNCE RUG", "coins": 10, "h": 0.05},
]


## Trophies you have to earn first (KRAG JR. TROPHY: beat a castle; RAINBOW CUP: win the
## kart race; MECHA KRAG TROPHY: beat Mecha Krag).
static func locked(it: Dictionary, g) -> bool:
	if it.get("need_clear", false) and g.cleared <= 0:
		return true
	match String(it.get("need", "")):
		"kart":
			return not g.kart_star
		"mecha":
			return g.mecha_beaten <= 0
		"wonder":
			return int(g.cleared_w.get("wonder", 0)) <= 0
	return false


static func why_locked(it: Dictionary) -> String:
	match String(it.get("need", "")):
		"kart":
			return "trophies: win the RAINBOW ROAD race!"
		"mecha":
			return "trophies: beat MECHA KRAG!"
		"wonder":
			return "trophies: beat WONDER KING KRAG!"
	return "trophies: beat Krag Jr.!"


static func find(id: String) -> Dictionary:
	for it in ITEMS:
		if it.id == id:
			return it
	return {}


static func paintable(id: String) -> bool:
	return find(id).get("paint", false)


## A part that takes the paint colour (shade 1.0 = the main colour, lower = a darker trim).
static func paint(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, scl := Vector3.ONE, rot := Vector3.ZERO, shade := 1.0, glow := 0.0) -> MeshInstance3D:
	var mi := Toys.part(parent, mesh, pos, c, scl, rot, true, glow)
	mi.set_meta("paint", shade)
	return mi


## Colours a model's paint parts (colour 0 = leave its own colours).
static func recolour(n: Node3D, col: int) -> void:
	if col <= 0 or col >= PAINTS.size():
		return
	for mi in Toys._all_meshes(n):
		if mi.has_meta("paint"):
			var m: StandardMaterial3D = mi.material_override
			var c: Color = PAINTS[col]
			var sh: float = mi.get_meta("paint")
			c = Color(c.r * sh, c.g * sh, c.b * sh)
			mi.material_override = Toys.mat(c, m.next_pass != null, m.emission_energy_multiplier if m.emission_enabled else 0.0)


## The model with paint parts in plain white and everything else black (for tools/render_decor.gd:
## the paper look uses this picture to know which pixels to colour, and how shaded they are).
static func mask_model(id: String) -> Node3D:
	var n := model(id)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	for mi in Toys._all_meshes(n):
		if mi.has_meta("paint"):
			var sh: float = mi.get_meta("paint")
			var w := StandardMaterial3D.new()
			w.albedo_color = Color(sh, sh, sh)
			w.roughness = 0.8
			w.metallic_specular = 0.25
			w.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
			mi.material_override = w
		else:
			mi.material_override = black
	return n


## The 3D model, feet at y = 0, about one block wide, facing +Z.
static func model(id: String) -> Node3D:
	var r := Node3D.new()
	var P := Toys.part
	match id:
		"flowers":
			paint(r, Toys.cyl(0.22, 0.16, 0.3, 12), Vector3(0, 0.15, 0), Color("c8643c"))
			P.call(r, Toys.cyl(0.2, 0.2, 0.04, 12), Vector3(0, 0.3, 0), Color("6b4226"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				var a := k * TAU / 5
				var col: Color = [Color("ff6fa8"), Color("ffd23a"), Color("7fb8ff"), Color("ff7a4a"), Color("ffffff")][k]
				P.call(r, Toys.cyl(0.012, 0.012, 0.3, 5), Vector3(cos(a) * 0.09, 0.45, sin(a) * 0.09), Color("3f9a48"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.08), Vector3(cos(a) * 0.1, 0.62, sin(a) * 0.1), col)
		"bush":
			for c in [[-0.18, 0.22, 0.24], [0.16, 0.24, 0.26], [0.0, 0.38, 0.26]]:
				P.call(r, Toys.sph(c[2]), Vector3(c[0], c[1], 0), Color("53b85c"))
			P.call(r, Toys.sph(0.05), Vector3(0.1, 0.5, 0.18), Color("ff6a7a"))
		"fence":
			for x in [-0.4, 0.0, 0.4]:
				paint(r, Toys.box(Vector3(0.12, 0.7, 0.1)), Vector3(x, 0.35, 0), Color("f2efe6"))
				paint(r, Toys.cyl(0.0, 0.085, 0.12, 4), Vector3(x, 0.76, 0), Color("f2efe6"), Vector3.ONE, Vector3(0, PI / 4, 0))
			for y in [0.25, 0.52]:
				paint(r, Toys.box(Vector3(1.0, 0.09, 0.06)), Vector3(0, y, 0.05), Color("f2efe6"))
		"tree":
			var t := Toys.prop("tree_a", 3.2)
			r.add_child(t)
		"pumpkin":
			for k in 6:
				var a := k * TAU / 6
				P.call(r, Toys.sph(0.2), Vector3(cos(a) * 0.12, 0.24, sin(a) * 0.12), Color("ff8a1f"), Vector3(0.8, 1.0, 0.8))
			P.call(r, Toys.sph(0.22), Vector3(0, 0.25, 0), Color("ff8a1f"))
			P.call(r, Toys.cyl(0.03, 0.04, 0.14, 6), Vector3(0, 0.5, 0), Color("4f7a2a"))
			# a happy carved face that glows
			for sx in [-0.09, 0.09]:
				P.call(r, Toys.cyl(0.0, 0.05, 0.05, 3), Vector3(sx, 0.3, 0.3), Color("ffe36a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 1.5)
			P.call(r, Toys.box(Vector3(0.2, 0.04, 0.04)), Vector3(0, 0.18, 0.31), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, false, 1.5)
		"lamp":
			P.call(r, Toys.cyl(0.14, 0.18, 0.1, 10), Vector3(0, 0.05, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.04, 0.04, 1.6, 8), Vector3(0, 0.85, 0), Color("3a3f4f"))
			paint(r, Toys.box(Vector3(0.3, 0.32, 0.3)), Vector3(0, 1.75, 0), Color("fff2a8"), Vector3.ONE, Vector3.ZERO, 1.0, 1.6)
			P.call(r, Toys.cyl(0.0, 0.26, 0.16, 4), Vector3(0, 1.98, 0), Color("3a3f4f"), Vector3.ONE, Vector3(0, PI / 4, 0))
		"chair":
			paint(r, Toys.box(Vector3(0.5, 0.08, 0.5)), Vector3(0, 0.42, 0), Color("c4925a"))
			paint(r, Toys.box(Vector3(0.5, 0.5, 0.08)), Vector3(0, 0.7, -0.21), Color("c4925a"))
			for x in [-0.2, 0.2]:
				for z in [-0.2, 0.2]:
					P.call(r, Toys.box(Vector3(0.07, 0.42, 0.07)), Vector3(x, 0.21, z), Color("8a5a35"))
		"table":
			paint(r, Toys.box(Vector3(0.9, 0.08, 0.7)), Vector3(0, 0.62, 0), Color("c4925a"))
			for x in [-0.38, 0.38]:
				for z in [-0.28, 0.28]:
					P.call(r, Toys.box(Vector3(0.08, 0.6, 0.08)), Vector3(x, 0.3, z), Color("8a5a35"))
			P.call(r, Toys.cyl(0.1, 0.12, 0.04, 12), Vector3(0.15, 0.68, 0.05), Color.WHITE)
			P.call(r, Toys.sph(0.07), Vector3(0.15, 0.73, 0.05), Color("ff4f6d"))
		"bench":
			paint(r, Toys.box(Vector3(0.95, 0.08, 0.4)), Vector3(0, 0.42, 0), Color("c4925a"))
			paint(r, Toys.box(Vector3(0.95, 0.3, 0.06)), Vector3(0, 0.7, -0.18), Color("c4925a"))
			for x in [-0.4, 0.4]:
				P.call(r, Toys.box(Vector3(0.08, 0.42, 0.36)), Vector3(x, 0.21, 0), Color("3a3f4f"))
		"bed":
			P.call(r, Toys.box(Vector3(0.9, 0.3, 1.6)), Vector3(0, 0.25, 0.3), Color("8a5a35"))
			P.call(r, Toys.box(Vector3(0.84, 0.16, 1.5)), Vector3(0, 0.46, 0.3), Color("f2f2f6"))
			paint(r, Toys.box(Vector3(0.86, 0.12, 1.0)), Vector3(0, 0.5, 0.55), Color("3f7fd9"))
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.3)), Vector3(0, 0.58, -0.3), Color.WHITE)
			P.call(r, Toys.box(Vector3(0.9, 0.7, 0.1)), Vector3(0, 0.45, -0.5), Color("8a5a35"))
		"campfire":
			for k in 5:
				var a := k * TAU / 5
				P.call(r, Toys.sph(0.09), Vector3(cos(a) * 0.32, 0.07, sin(a) * 0.32), Color("8a8e96"))
			for k in 3:
				P.call(r, Toys.cyl(0.05, 0.05, 0.6, 6), Vector3(0, 0.08, 0), Color("6b4226"), Vector3.ONE, Vector3(PI / 2, k * PI / 3, 0))
			Toys._flame(r, Vector3(0, 0.1, 0), 0.42)
		"mailbox":
			P.call(r, Toys.box(Vector3(0.08, 0.9, 0.08)), Vector3(0, 0.45, 0), Color("8a5a35"))
			paint(r, Toys.box(Vector3(0.28, 0.26, 0.42)), Vector3(0, 0.98, 0), Color("3f7fd9"))
			paint(r, Toys.cyl(0.14, 0.14, 0.42, 12), Vector3(0, 1.11, 0), Color("3f7fd9"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.03, 0.18, 0.06)), Vector3(0.17, 1.12, 0.1), Color("e8413b"))
		"fountain":
			P.call(r, Toys.cyl(0.48, 0.5, 0.26, 20), Vector3(0, 0.13, 0), Color("b8bcc4"))
			P.call(r, Toys.cyl(0.4, 0.4, 0.04, 20), Vector3(0, 0.25, 0), Color("5ab4ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			P.call(r, Toys.cyl(0.08, 0.1, 0.6, 10), Vector3(0, 0.5, 0), Color("b8bcc4"))
			P.call(r, Toys.cyl(0.22, 0.16, 0.1, 14), Vector3(0, 0.82, 0), Color("b8bcc4"))
			for k in 6:
				var a := k * TAU / 6
				P.call(r, Toys.sph(0.05), Vector3(cos(a) * 0.2, 0.92 + (k % 2) * 0.06, sin(a) * 0.2), Color("8fd0ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
			P.call(r, Toys.sph(0.07), Vector3(0, 1.0, 0), Color("cdeeff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
		"plush_water", "plush_grass", "plush_fire":
			var body := Node3D.new()
			body.scale = Vector3.ONE * 0.7
			r.add_child(body)
			Toys._critter(body, {}, id.substr(6), 0)
			for n in body.get_children():
				n.rotation.y = 0.0
		"plush_spark":
			var body := Node3D.new()
			body.scale = Vector3.ONE * 0.75
			r.add_child(body)
			Toys._sparky(body, {}, 0)
		"trophy":
			P.call(r, Toys.box(Vector3(0.5, 0.18, 0.5)), Vector3(0, 0.09, 0), Color("6b4226"))
			P.call(r, Toys.cyl(0.08, 0.14, 0.3, 10), Vector3(0, 0.33, 0), Color("ffcf33"))
			P.call(r, Toys.cyl(0.3, 0.12, 0.38, 14), Vector3(0, 0.66, 0), Color("ffcf33"))
			for sx in [-1, 1]:
				P.call(r, Toys.cyl(0.03, 0.03, 0.22, 6), Vector3(sx * 0.32, 0.68, 0), Color("ffcf33"), Vector3.ONE, Vector3(0, 0, PI / 2))
			Toys.star_badge(r, Vector3(0, 0.66, 0.24), 0.1)
			# a tiny Krag Jr. hover-pot on top
			P.call(r, Toys.hemi(0.13), Vector3(0, 0.98, 0), Color("8a5bc4"), Vector3.ONE, Vector3(PI, 0, 0))
			P.call(r, Toys.sph(0.08), Vector3(0, 1.04, 0), Color("59c25a"))
		"rainbow_cup":   # a big gold cup with a rainbow ring and a star
			P.call(r, Toys.box(Vector3(0.6, 0.2, 0.6)), Vector3(0, 0.1, 0), Color("4a2c6e"))
			P.call(r, Toys.cyl(0.1, 0.16, 0.3, 10), Vector3(0, 0.35, 0), Color("ffcf33"))
			P.call(r, Toys.cyl(0.36, 0.14, 0.46, 16), Vector3(0, 0.73, 0), Color("ffcf33"))
			for sx in [-1, 1]:
				P.call(r, Toys.cyl(0.035, 0.035, 0.26, 6), Vector3(sx * 0.4, 0.76, 0), Color("ffcf33"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for k in 6:
				P.call(r, Toys.cyl(0.37, 0.37, 0.035, 18), Vector3(0, 0.56 + k * 0.045, 0), Color.from_hsv(k / 6.0, 0.7, 1.0), Vector3.ONE, Vector3.ZERO, false, 0.6)
			Toys.star_badge(r, Vector3(0, 1.2, 0), 0.2)
		"mecha_trophy":   # a little statue of Mecha Krag
			P.call(r, Toys.box(Vector3(0.7, 0.2, 0.7)), Vector3(0, 0.1, 0), Color("34343e"))
			for sx in [-1, 1]:
				P.call(r, Toys.box(Vector3(0.16, 0.5, 0.18)), Vector3(sx * 0.14, 0.45, 0), Color("8a8e96"))
				P.call(r, Toys.box(Vector3(0.12, 0.34, 0.12)), Vector3(sx * 0.32, 0.92, 0), Color("8a8e96"))
			P.call(r, Toys.box(Vector3(0.5, 0.5, 0.36)), Vector3(0, 0.95, 0), Color("4cb048"))
			P.call(r, Toys.hemi(0.28), Vector3(0, 1.12, -0.12), Color("2f7a3a"), Vector3(1, 0.8, 1), Vector3(-PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.34, 0.28, 0.3)), Vector3(0, 1.36, 0.04), Color("8a8e96"))
			for sx in [-1, 1]:
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.08, 1.4, 0.2), Color("ff3b3b"), Vector3.ONE, Vector3.ZERO, false, 2.0)
				P.call(r, Toys.cyl(0.0, 0.05, 0.16, 6), Vector3(sx * 0.12, 1.56, 0), Color("fff2dc"))
		_:
			_furniture(r, id)
	for mi in Toys._all_meshes(r):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return r


const WOOD := Color("c4925a")
const DWOOD := Color("8a5a35")
const METAL := Color("3a3f4f")
const GOLD_C := Color("ffcf33")


## The newer furniture (beds, sofa, shelves...).
static func _furniture(r: Node3D, id: String) -> void:
	var P := Toys.part
	match id:
		"arcade_cab":   # a tall arcade machine with a glowing screen and a joystick
			paint(r, Toys.box(Vector3(0.7, 1.7, 0.6)), Vector3(0, 0.85, -0.05), Color("8a5bc4"))
			P.call(r, Toys.box(Vector3(0.56, 0.44, 0.04)), Vector3(0, 1.3, 0.26), Color("2b2340"), Vector3.ONE, Vector3(-0.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.48, 0.36, 0.02)), Vector3(0, 1.3, 0.29), Color("54c8ff"), Vector3.ONE, Vector3(-0.15, 0, 0), false, 1.6)
			P.call(r, Toys.box(Vector3(0.7, 0.08, 0.32)), Vector3(0, 0.92, 0.36), Color("2b2340"))
			P.call(r, Toys.cyl(0.02, 0.02, 0.14, 6), Vector3(-0.14, 1.02, 0.38), Color("3a3f4f"))
			P.call(r, Toys.sph(0.05), Vector3(-0.14, 1.1, 0.38), Color("e8413b"))
			for k in 3:
				P.call(r, Toys.cyl(0.035, 0.035, 0.03, 10), Vector3(0.04 + k * 0.09, 0.97, 0.38), Color.from_hsv(k / 3.0, 0.8, 1.0), Vector3.ONE, Vector3.ZERO, false, 1.0)
			P.call(r, Toys.box(Vector3(0.6, 0.16, 0.04)), Vector3(0, 1.62, 0.27), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 1.2)
		"piano":   # an upright piano with black and white keys
			paint(r, Toys.box(Vector3(1.1, 1.1, 0.42)), Vector3(0, 0.55, -0.1), Color("2b2340"))
			P.call(r, Toys.box(Vector3(1.06, 0.08, 0.26)), Vector3(0, 0.72, 0.22), Color("f6f4ee"))
			for k in 7:
				P.call(r, Toys.box(Vector3(0.06, 0.05, 0.14)), Vector3(-0.42 + k * 0.14 + 0.07, 0.78, 0.18), Color("1a1a22"), Vector3.ONE, Vector3.ZERO, false)
			for x in [-0.48, 0.48]:
				paint(r, Toys.box(Vector3(0.08, 0.7, 0.3)), Vector3(x, 0.35, 0.22), Color("2b2340"), Vector3.ONE, Vector3.ZERO, 0.85)
			P.call(r, Toys.box(Vector3(0.36, 0.26, 0.03)), Vector3(0, 0.98, 0.13), Color("fff6e0"))   # music sheet
			for k in 3:
				P.call(r, Toys.box(Vector3(0.26, 0.015, 0.01)), Vector3(0, 0.92 + k * 0.06, 0.15), Color("2b2340"), Vector3.ONE, Vector3.ZERO, false)
		"aquarium":   # a fish tank with fish, weeds and bubbles
			P.call(r, Toys.box(Vector3(1.0, 0.5, 0.5)), Vector3(0, 0.25, 0), WOOD.darkened(0.2))
			var glass := MeshInstance3D.new()   # see-through water (drawn last, so the fish show)
			glass.mesh = Toys.box(Vector3(0.96, 0.62, 0.46))
			var gm := StandardMaterial3D.new()
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.albedo_color = Color(0.45, 0.82, 1.0, 0.35)
			gm.roughness = 0.1
			glass.material_override = gm
			glass.position = Vector3(0, 0.82, 0)
			r.add_child(glass)
			P.call(r, Toys.box(Vector3(1.0, 0.05, 0.5)), Vector3(0, 1.15, 0), WOOD.darkened(0.2))
			P.call(r, Toys.box(Vector3(0.92, 0.08, 0.42)), Vector3(0, 0.55, 0), Color("f0d090"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.cap(0.025, 0.3), Vector3(-0.35 + k * 0.08, 0.72, -0.1), Color("3f9a48"), Vector3.ONE, Vector3(0, 0, (k - 1) * 0.3), false)
			for f in [[0.15, 0.86, Color("ff8a1f")], [-0.1, 0.98, Color("ffd23a")], [0.3, 1.02, Color("ff6fa8")]]:
				P.call(r, Toys.sph(0.07), Vector3(f[0], f[1], 0.1), f[2], Vector3(1.4, 0.9, 0.6), Vector3.ZERO, false, 0.5)
				P.call(r, Toys.cyl(0.0, 0.05, 0.08, 3), Vector3(f[0] - 0.11, f[1], 0.1), f[2], Vector3.ONE, Vector3(0, 0, PI / 2), false, 0.5)
			for k in 4:
				P.call(r, Toys.sph(0.025), Vector3(0.05 + (k % 2) * 0.03, 0.7 + k * 0.08, 0.15), Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 0.8)
		"trampoline":   # a round trampoline with springs
			for k in 4:
				var a := k * TAU / 4 + PI / 4
				P.call(r, Toys.cyl(0.03, 0.03, 0.4, 6), Vector3(cos(a) * 0.42, 0.2, sin(a) * 0.42), METAL)
			paint(r, Toys.cyl(0.52, 0.52, 0.08, 24), Vector3(0, 0.42, 0), Color("3f7fd9"))
			P.call(r, Toys.cyl(0.42, 0.42, 0.02, 24), Vector3(0, 0.47, 0), Color("2b2340"), Vector3.ONE, Vector3.ZERO, false)
			for k in 8:
				var a := k * TAU / 8
				P.call(r, Toys.cyl(0.012, 0.012, 0.1, 4), Vector3(cos(a) * 0.46, 0.47, sin(a) * 0.46), Color("dfe2ea"), Vector3.ONE, Vector3(0, 0, PI / 2 + a), false)
		"telescope":   # a telescope on a tripod, looking at the sky
			for k in 3:
				var a := k * TAU / 3
				P.call(r, Toys.cyl(0.025, 0.03, 1.0, 6), Vector3(cos(a) * 0.16, 0.48, sin(a) * 0.16), DWOOD, Vector3.ONE, Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3))
			var tube := Toys.piv(r, Vector3(0, 1.02, 0))
			tube.rotation = Vector3(-0.7, 0.4, 0)
			paint(tube, Toys.cyl(0.11, 0.08, 0.9, 14), Vector3(0, 0.2, 0), Color("3f7fd9"))
			P.call(tube, Toys.cyl(0.12, 0.12, 0.06, 14), Vector3(0, 0.62, 0), GOLD_C)
			P.call(tube, Toys.cyl(0.1, 0.1, 0.02, 14), Vector3(0, 0.66, 0), Color("cfefff"), Vector3.ONE, Vector3.ZERO, false, 1.0)
			P.call(tube, Toys.cyl(0.04, 0.04, 0.12, 8), Vector3(0, -0.28, 0), METAL)
		"wonder_trophy":   # a little statue of Wonder King Krag on a rainbow stand
			P.call(r, Toys.box(Vector3(0.7, 0.2, 0.7)), Vector3(0, 0.1, 0), Color("4a2c6e"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.72, 0.03, 0.72)), Vector3(0, 0.215 + k * 0.03, 0), Color.from_hsv(k / 5.0, 0.7, 1.0), Vector3.ONE, Vector3.ZERO, false, 0.5)
			P.call(r, Toys.sph(0.34), Vector3(0, 0.72, -0.05), Color("8a5bc4"), Vector3(1, 0.9, 0.9))   # shell
			for k in 5:
				P.call(r, Toys.cyl(0.0, 0.05, 0.14, 6), Vector3((k - 2) * 0.12, 1.0, -0.12), Color("fff2dc"))
			P.call(r, Toys.sph(0.2), Vector3(0, 1.08, 0.18), Color("f2c14e"))   # head
			for sx in [-1, 1]:
				P.call(r, Toys.cyl(0.0, 0.05, 0.16, 6), Vector3(sx * 0.13, 1.25, 0.12), Color("fff2dc"), Vector3.ONE, Vector3(0, 0, -sx * 0.4))
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.07, 1.12, 0.35), Color("1a1a22"))
			for k in 6:   # rainbow hair
				P.call(r, Toys.sph(0.07), Vector3((k - 2.5) * 0.07, 1.27, 0.06), Color.from_hsv(k / 6.0, 0.8, 1.0), Vector3.ONE, Vector3.ZERO, false, 0.8)
			Toys.star_badge(r, Vector3(0, 0.5, 0.36), 0.1)
		"bed_bunk":
			for x in [-0.45, 0.45]:
				for z in [-0.48, 1.08]:
					P.call(r, Toys.box(Vector3(0.1, 1.85, 0.1)), Vector3(x, 0.92, z), DWOOD)
			for lv in [[0.22, 0.9], [1.12, 1.0]]:
				var y: float = lv[0]
				P.call(r, Toys.box(Vector3(0.9, 0.14, 1.6)), Vector3(0, y, 0.3), DWOOD)
				P.call(r, Toys.box(Vector3(0.84, 0.14, 1.5)), Vector3(0, y + 0.13, 0.3), Color("f2f2f6"))
				paint(r, Toys.box(Vector3(0.86, 0.1, 1.0)), Vector3(0, y + 0.17, 0.55), Color("4cb048"), Vector3.ONE, Vector3.ZERO, lv[1])
				P.call(r, Toys.box(Vector3(0.48, 0.1, 0.28)), Vector3(0, y + 0.24, -0.28), Color.WHITE)
			P.call(r, Toys.box(Vector3(0.06, 0.12, 1.5)), Vector3(-0.45, 1.5, 0.3), DWOOD)   # rail on top
			for k in 4:   # ladder at the foot
				P.call(r, Toys.box(Vector3(0.5, 0.05, 0.05)), Vector3(0.1, 0.45 + k * 0.28, 1.14), WOOD)
		"bed_canopy":
			P.call(r, Toys.box(Vector3(0.95, 0.3, 1.6)), Vector3(0, 0.25, 0.3), Color("f2efe6"))
			P.call(r, Toys.box(Vector3(0.88, 0.16, 1.5)), Vector3(0, 0.46, 0.3), Color("f2f2f6"))
			paint(r, Toys.box(Vector3(0.9, 0.12, 1.0)), Vector3(0, 0.5, 0.55), Color("ff6fa8"))
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.3)), Vector3(0, 0.58, -0.3), Color.WHITE)
			P.call(r, Toys.box(Vector3(0.95, 0.8, 0.1)), Vector3(0, 0.5, -0.5), Color("f2efe6"))
			for x in [-0.46, 0.46]:
				for z in [-0.5, 1.1]:
					P.call(r, Toys.cyl(0.035, 0.035, 2.0, 8), Vector3(x, 1.0, z), Color("ffd23a"))
			paint(r, Toys.box(Vector3(1.02, 0.08, 1.7)), Vector3(0, 2.0, 0.3), Color("ff6fa8"), Vector3.ONE, Vector3.ZERO, 0.9)
			for x in [-0.5, 0.5]:   # curtains tied at the posts
				paint(r, Toys.cyl(0.06, 0.12, 1.4, 10), Vector3(x, 1.27, -0.45), Color("ff6fa8"), Vector3.ONE, Vector3.ZERO, 0.8)
				paint(r, Toys.cyl(0.06, 0.12, 1.4, 10), Vector3(x, 1.27, 1.05), Color("ff6fa8"), Vector3.ONE, Vector3.ZERO, 0.8)
			Toys.star_badge(r, Vector3(0, 0.75, -0.44), 0.09)
		"bed_car":
			paint(r, Toys.box(Vector3(1.0, 0.42, 1.8)), Vector3(0, 0.33, 0.3), Color("e8413b"))
			paint(r, Toys.box(Vector3(1.0, 0.24, 0.4)), Vector3(0, 0.66, -0.4), Color("e8413b"), Vector3.ONE, Vector3.ZERO, 0.85)
			paint(r, Toys.box(Vector3(1.1, 0.06, 0.3)), Vector3(0, 0.98, -0.55), Color("e8413b"), Vector3.ONE, Vector3.ZERO, 0.75)
			for x in [-0.4, 0.4]:
				P.call(r, Toys.box(Vector3(0.06, 0.2, 0.06)), Vector3(x, 0.86, -0.55), METAL)
			P.call(r, Toys.box(Vector3(0.82, 0.12, 1.2)), Vector3(0, 0.58, 0.45), Color("f2f2f6"))
			P.call(r, Toys.box(Vector3(0.84, 0.1, 0.7)), Vector3(0, 0.62, 0.75), Color("3a3f4f"))
			P.call(r, Toys.box(Vector3(0.24, 0.43, 0.08)), Vector3(0, 0.34, 1.2), Color.WHITE)
			for x in [-0.33, 0.33]:
				P.call(r, Toys.sph(0.07), Vector3(x, 0.42, 1.2), Color("fff2a8"), Vector3.ONE, Vector3.ZERO, true, 1.2)
			for x in [-0.53, 0.53]:
				for z in [-0.3, 0.9]:
					P.call(r, Toys.cyl(0.2, 0.2, 0.12, 14), Vector3(x, 0.2, z), Color("23232b"), Vector3.ONE, Vector3(0, 0, PI / 2))
					P.call(r, Toys.cyl(0.09, 0.09, 0.13, 10), Vector3(x * 1.02, 0.2, z), Color("b8bcc4"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"sleeping_bag":
			paint(r, Toys.cap(0.2, 1.5), Vector3(0, 0.12, 0.3), Color("4cb048"), Vector3(1.6, 1.0, 0.55), Vector3(PI / 2, 0, 0))
			paint(r, Toys.box(Vector3(0.5, 0.05, 0.7)), Vector3(0, 0.23, 0.55), Color("4cb048"), Vector3.ONE, Vector3.ZERO, 0.8)
			P.call(r, Toys.cap(0.11, 0.5), Vector3(0, 0.12, -0.42), Color.WHITE, Vector3(1, 1, 0.6), Vector3(0, 0, PI / 2))
		"hammock":
			for x in [-0.75, 0.75]:
				P.call(r, Toys.box(Vector3(0.1, 1.25, 0.1)), Vector3(x, 0.62, 0), DWOOD)
				P.call(r, Toys.box(Vector3(0.3, 0.06, 0.3)), Vector3(x, 0.03, 0), DWOOD)
			paint(r, Toys.sph(0.5), Vector3(0, 0.62, 0), Color("ff8a1f"), Vector3(1.35, 0.32, 0.6))
			paint(r, Toys.box(Vector3(1.0, 0.04, 0.4)), Vector3(0, 0.74, 0), Color("ff8a1f"), Vector3.ONE, Vector3.ZERO, 0.85)
			for x in [-0.68, 0.68]:
				P.call(r, Toys.cyl(0.015, 0.015, 0.5, 4), Vector3(x * 0.92, 0.95, 0), Color("e9dcc0"), Vector3.ONE, Vector3(0, 0, -signf(x) * 0.7))
		"sofa":
			paint(r, Toys.box(Vector3(1.15, 0.3, 0.62)), Vector3(0, 0.28, 0), Color("3f7fd9"), Vector3.ONE, Vector3.ZERO, 0.85)
			for x in [-0.27, 0.27]:
				paint(r, Toys.box(Vector3(0.5, 0.14, 0.5)), Vector3(x, 0.5, 0.04), Color("3f7fd9"))
			paint(r, Toys.box(Vector3(1.15, 0.5, 0.18)), Vector3(0, 0.66, -0.23), Color("3f7fd9"), Vector3.ONE, Vector3.ZERO, 0.85)
			for x in [-0.57, 0.57]:
				paint(r, Toys.box(Vector3(0.16, 0.42, 0.62)), Vector3(x, 0.44, 0), Color("3f7fd9"), Vector3.ONE, Vector3.ZERO, 0.8)
				for z in [-0.24, 0.24]:
					P.call(r, Toys.box(Vector3(0.08, 0.13, 0.08)), Vector3(x * 0.9, 0.06, z), DWOOD)
			P.call(r, Toys.box(Vector3(0.28, 0.24, 0.1)), Vector3(-0.3, 0.68, -0.08), Color("ffd23a"), Vector3.ONE, Vector3(0.2, 0.3, 0.1))
		"armchair":
			paint(r, Toys.box(Vector3(0.7, 0.3, 0.62)), Vector3(0, 0.28, 0), Color("8a5bc4"), Vector3.ONE, Vector3.ZERO, 0.85)
			paint(r, Toys.box(Vector3(0.48, 0.14, 0.5)), Vector3(0, 0.5, 0.04), Color("8a5bc4"))
			paint(r, Toys.box(Vector3(0.7, 0.6, 0.18)), Vector3(0, 0.7, -0.23), Color("8a5bc4"), Vector3.ONE, Vector3.ZERO, 0.85)
			for x in [-0.33, 0.33]:
				paint(r, Toys.box(Vector3(0.14, 0.42, 0.62)), Vector3(x, 0.44, 0), Color("8a5bc4"), Vector3.ONE, Vector3.ZERO, 0.8)
				for z in [-0.24, 0.24]:
					P.call(r, Toys.box(Vector3(0.08, 0.13, 0.08)), Vector3(x * 0.9, 0.06, z), DWOOD)
		"beanbag":
			paint(r, Toys.sph(0.42), Vector3(0, 0.28, 0), Color("ff8a1f"), Vector3(1.1, 0.68, 1.1))
			paint(r, Toys.sph(0.3), Vector3(0, 0.44, -0.16), Color("ff8a1f"), Vector3(1.1, 0.9, 0.7), Vector3.ZERO, 0.9)
		"bookshelf":
			for x in [-0.43, 0.43]:
				paint(r, Toys.box(Vector3(0.08, 1.75, 0.4)), Vector3(x, 0.875, 0), WOOD)
			for y in [0.04, 0.47, 0.9, 1.33, 1.72]:
				paint(r, Toys.box(Vector3(0.94, 0.06, 0.4)), Vector3(0, y, 0), WOOD)
			paint(r, Toys.box(Vector3(0.86, 1.72, 0.04)), Vector3(0, 0.87, -0.18), WOOD, Vector3.ONE, Vector3.ZERO, 0.75)
			var cols := [Color("e8413b"), Color("3f7fd9"), Color("ffd23a"), Color("4cb048"), Color("8a5bc4"), Color("ff8a1f"), Color("2cbec8")]
			for row in 3:
				var x := -0.38
				var k := row * 3
				while x < 0.3:
					var w := 0.07 + float((k * 7) % 3) * 0.02
					var hb := 0.26 + float((k * 5) % 4) * 0.03
					P.call(r, Toys.box(Vector3(w, hb, 0.28)), Vector3(x + w * 0.5, 0.07 + row * 0.43 + hb * 0.5, 0.02), cols[k % cols.size()], Vector3.ONE, Vector3.ZERO, false)
					x += w + 0.015
					k += 1
		"tv":
			paint(r, Toys.box(Vector3(1.0, 0.42, 0.45)), Vector3(0, 0.21, 0), WOOD)
			P.call(r, Toys.box(Vector3(0.44, 0.3, 0.02)), Vector3(-0.24, 0.21, 0.23), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.44, 0.3, 0.02)), Vector3(0.24, 0.21, 0.23), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.2, 0.08, 0.16)), Vector3(0, 0.46, 0), METAL)
			P.call(r, Toys.box(Vector3(0.95, 0.58, 0.08)), Vector3(0, 0.82, 0), Color("23232b"))
			P.call(r, Toys.box(Vector3(0.85, 0.48, 0.02)), Vector3(0, 0.82, 0.045), Color("54c8ff"), Vector3.ONE, Vector3.ZERO, false, 0.9)
			P.call(r, Toys.sph(0.09), Vector3(-0.1, 0.8, 0.06), Color("ffd83b"), Vector3(1, 1, 0.3), Vector3.ZERO, false, 0.6)
		"rug":
			paint(r, Toys.cyl(0.62, 0.62, 0.03, 28), Vector3(0, 0.015, 0), Color("e8413b"), Vector3(1, 1, 0.8), Vector3.ZERO, 0.75)
			paint(r, Toys.cyl(0.48, 0.48, 0.035, 28), Vector3(0, 0.02, 0), Color("e8413b"), Vector3(1, 1, 0.8))
			P.call(r, Toys.cyl(0.2, 0.2, 0.04, 20), Vector3(0, 0.025, 0), Color("ffd23a"), Vector3(1, 1, 0.8), Vector3.ZERO, false)
		"desk":
			paint(r, Toys.box(Vector3(1.0, 0.07, 0.55)), Vector3(0, 0.72, 0), WOOD)
			paint(r, Toys.box(Vector3(0.36, 0.66, 0.5)), Vector3(0.3, 0.34, 0), WOOD, Vector3.ONE, Vector3.ZERO, 0.85)
			for y in [0.18, 0.5]:
				P.call(r, Toys.sph(0.03), Vector3(0.3, y, 0.26), Color("ffcf33"))
			for z in [-0.22, 0.22]:
				P.call(r, Toys.box(Vector3(0.06, 0.7, 0.06)), Vector3(-0.45, 0.35, z), METAL)
			P.call(r, Toys.box(Vector3(0.42, 0.03, 0.28)), Vector3(-0.15, 0.77, 0.05), Color("b8bcc4"))
			P.call(r, Toys.box(Vector3(0.42, 0.28, 0.03)), Vector3(-0.15, 0.92, -0.09), Color("b8bcc4"), Vector3.ONE, Vector3(-0.25, 0, 0))
			P.call(r, Toys.box(Vector3(0.36, 0.22, 0.01)), Vector3(-0.15, 0.92, -0.07), Color("8fd0ff"), Vector3.ONE, Vector3(-0.25, 0, 0), false, 0.8)
		"wardrobe":
			paint(r, Toys.box(Vector3(0.95, 1.8, 0.55)), Vector3(0, 0.95, 0), WOOD, Vector3.ONE, Vector3.ZERO, 0.85)
			for x in [-0.235, 0.235]:
				paint(r, Toys.box(Vector3(0.44, 1.6, 0.03)), Vector3(x, 0.98, 0.285), WOOD)
				P.call(r, Toys.sph(0.035), Vector3(x * 0.25, 1.0, 0.31), Color("ffcf33"))
			paint(r, Toys.box(Vector3(1.02, 0.08, 0.6)), Vector3(0, 1.88, 0), WOOD, Vector3.ONE, Vector3.ZERO, 0.7)
			for x in [-0.4, 0.4]:
				P.call(r, Toys.box(Vector3(0.08, 0.06, 0.08)), Vector3(x, 0.03, 0), DWOOD)
		"plant":
			paint(r, Toys.cyl(0.21, 0.15, 0.36, 14), Vector3(0, 0.18, 0), Color("c8643c"))
			paint(r, Toys.cyl(0.23, 0.23, 0.06, 14), Vector3(0, 0.36, 0), Color("c8643c"), Vector3.ONE, Vector3.ZERO, 0.85)
			P.call(r, Toys.cyl(0.19, 0.19, 0.03, 14), Vector3(0, 0.38, 0), Color("6b4226"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.02, 0.025, 0.6, 6), Vector3(0, 0.68, 0), Color("3f8a3a"))
			for k in 6:
				var a := k * TAU / 6 + 0.3
				var y := 0.6 + (k % 3) * 0.2
				P.call(r, Toys.sph(0.16), Vector3(cos(a) * 0.17, y, sin(a) * 0.17), Color("3fae4a") if k % 2 else Color("57c45a"), Vector3(1.3, 0.35, 0.7), Vector3(0, -a, 0.5))
		"toybox":
			paint(r, Toys.box(Vector3(0.82, 0.48, 0.52)), Vector3(0, 0.24, 0), Color("3f7fd9"))
			paint(r, Toys.box(Vector3(0.86, 0.06, 0.56)), Vector3(0, 0.62, -0.38), Color("3f7fd9"), Vector3.ONE, Vector3(-1.2, 0, 0), 0.85)
			P.call(r, Toys.box(Vector3(0.84, 0.06, 0.06)), Vector3(0, 0.36, 0.27), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			Toys.star_badge(r, Vector3(0, 0.22, 0.27), 0.08)
			P.call(r, Toys.sph(0.13), Vector3(-0.2, 0.55, 0.05), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.18, 0.18, 0.18)), Vector3(0.18, 0.54, 0.02), Color("ffd23a"), Vector3.ONE, Vector3(0.3, 0.5, 0.2))
			P.call(r, Toys.sph(0.1), Vector3(0.02, 0.6, -0.08), Color("a8743f"))
			for x in [-0.07, 0.11]:
				P.call(r, Toys.sph(0.04), Vector3(x, 0.69, -0.08), Color("a8743f"))
		"treasure_chest":   # an open chest full of gold coins and gems
			P.call(r, Toys.box(Vector3(0.84, 0.42, 0.54)), Vector3(0, 0.21, 0), DWOOD)
			P.call(r, Toys.box(Vector3(0.88, 0.07, 0.58)), Vector3(0, 0.4, 0), GOLD_C)
			P.call(r, Toys.box(Vector3(0.84, 0.08, 0.54)), Vector3(0, 0.7, -0.33), DWOOD, Vector3.ONE, Vector3(-1.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.88, 0.1, 0.08)), Vector3(0, 0.94, -0.44), GOLD_C, Vector3.ONE, Vector3(-1.15, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.12, 0.16, 0.04)), Vector3(0, 0.3, 0.28), GOLD_C)
			for k in 7:
				var a := k * TAU / 7
				P.call(r, Toys.cyl(0.09, 0.09, 0.03, 10), Vector3(cos(a) * 0.24, 0.47 + (k % 3) * 0.03, sin(a) * 0.13), GOLD_C, Vector3.ONE, Vector3(0.3 * sin(a), 0, 0.3 * cos(a)), false, 0.4)
			P.call(r, Toys.sph(0.08), Vector3(-0.12, 0.54, 0.02), Color("f0405a"), Vector3.ONE, Vector3.ZERO, false, 0.6)
			P.call(r, Toys.sph(0.08), Vector3(0.14, 0.55, -0.04), Color("3ad66a"), Vector3.ONE, Vector3.ZERO, false, 0.6)
			P.call(r, Toys.sph(0.07), Vector3(0.02, 0.58, 0.06), Color("b06ae8"), Vector3.ONE, Vector3.ZERO, false, 0.6)
		"pirate_flag":   # a black flag with a white skull dot on a tall pole
			P.call(r, Toys.cyl(0.04, 0.05, 2.1, 8), Vector3(0, 1.05, 0), DWOOD)
			P.call(r, Toys.sph(0.07), Vector3(0, 2.14, 0), GOLD_C)
			P.call(r, Toys.box(Vector3(0.8, 0.5, 0.03)), Vector3(0.44, 1.78, 0), Color("23252e"))
			P.call(r, Toys.sph(0.12), Vector3(0.44, 1.82, 0.02), Color.WHITE, Vector3(1, 1, 0.3), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.14, 0.08, 0.02)), Vector3(0.44, 1.69, 0.03), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
			for sx in [-0.045, 0.045]:
				P.call(r, Toys.sph(0.025), Vector3(0.44 + sx, 1.83, 0.055), Color("23252e"), Vector3.ONE, Vector3.ZERO, false)
		"toy_cannon":   # a little cannon on wooden wheels
			for sx in [-1, 1]:
				P.call(r, Toys.cyl(0.26, 0.26, 0.1, 12), Vector3(sx * 0.34, 0.26, 0), DWOOD, Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.box(Vector3(0.5, 0.14, 0.6)), Vector3(0, 0.26, 0), WOOD)
			paint(r, Toys.cyl(0.17, 0.24, 0.95, 14), Vector3(0, 0.58, 0.14), Color("2f5fae"), Vector3.ONE, Vector3(1.1, 0, 0))
			paint(r, Toys.sph(0.25), Vector3(0, 0.38, -0.24), Color("2f5fae"))
			P.call(r, Toys.cyl(0.19, 0.19, 0.06, 14), Vector3(0, 0.78, 0.53), GOLD_C, Vector3.ONE, Vector3(1.1, 0, 0))
		"barrel":
			P.call(r, Toys.cyl(0.3, 0.3, 0.8, 14), Vector3(0, 0.4, 0), WOOD)
			P.call(r, Toys.cyl(0.36, 0.36, 0.36, 14), Vector3(0, 0.4, 0), WOOD)
			for y in [0.16, 0.64]:
				P.call(r, Toys.cyl(0.33, 0.33, 0.06, 14), Vector3(0, y, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.27, 0.27, 0.02, 14), Vector3(0, 0.81, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
		"palm":
			r.add_child(Toys.prop("palm", 3.4))
		"street_lamp":   # a tall black lamp post with a glowing light
			P.call(r, Toys.cyl(0.14, 0.18, 0.2, 10), Vector3(0, 0.1, 0), METAL)
			P.call(r, Toys.cyl(0.05, 0.06, 1.7, 8), Vector3(0, 0.95, 0), METAL)
			P.call(r, Toys.box(Vector3(0.34, 0.06, 0.34)), Vector3(0, 1.8, 0), METAL)
			P.call(r, Toys.box(Vector3(0.26, 0.3, 0.26)), Vector3(0, 1.98, 0), Color("fff2a0"), Vector3.ONE, Vector3.ZERO, false, 2.2)
			P.call(r, Toys.cyl(0.0, 0.24, 0.16, 4), Vector3(0, 2.2, 0), METAL, Vector3.ONE, Vector3(0, PI / 4, 0))
		"anchor":   # a big iron anchor leaning on its ring
			P.call(r, Toys.box(Vector3(0.12, 1.0, 0.1)), Vector3(0, 0.6, 0), Color("6a7080"))
			P.call(r, Toys.box(Vector3(0.5, 0.1, 0.1)), Vector3(0, 0.95, 0), Color("6a7080"))
			for k in 8:
				var a := k * TAU / 8
				P.call(r, Toys.sph(0.05), Vector3(cos(a) * 0.12, 1.22 + sin(a) * 0.12, 0), Color("6a7080"))
			for sx in [-1, 1]:
				P.call(r, Toys.box(Vector3(0.36, 0.11, 0.1)), Vector3(sx * 0.17, 0.2, 0), Color("6a7080"), Vector3.ONE, Vector3(0, 0, sx * 0.6))
				P.call(r, Toys.cyl(0.0, 0.1, 0.2, 4), Vector3(sx * 0.36, 0.38, 0), Color("6a7080"), Vector3.ONE, Vector3(0, 0, sx * -0.3))
		"ship_wheel":   # a ship's steering wheel on a stand
			P.call(r, Toys.box(Vector3(0.2, 0.7, 0.2)), Vector3(0, 0.35, -0.08), DWOOD)
			P.call(r, Toys.box(Vector3(0.5, 0.08, 0.4)), Vector3(0, 0.04, -0.08), DWOOD)
			var wheel := Toys.piv(r, Vector3(0, 0.9, 0.06))
			for k in 12:
				var a := k * TAU / 12
				P.call(wheel, Toys.box(Vector3(0.2, 0.08, 0.07)), Vector3(cos(a) * 0.36, sin(a) * 0.36, 0), WOOD, Vector3.ONE, Vector3(0, 0, a + PI / 2))
			for k in 4:
				var a := k * TAU / 8
				P.call(wheel, Toys.box(Vector3(1.0, 0.05, 0.05)), Vector3.ZERO, DWOOD, Vector3.ONE, Vector3(0, 0, a))
			P.call(wheel, Toys.cyl(0.09, 0.09, 0.1, 10), Vector3.ZERO, GOLD_C, Vector3.ONE, Vector3(PI / 2, 0, 0))
		"snowman":
			P.call(r, Toys.sph(0.36), Vector3(0, 0.34, 0), Color("f6f8ff"))
			P.call(r, Toys.sph(0.27), Vector3(0, 0.84, 0), Color("f6f8ff"))
			P.call(r, Toys.sph(0.2), Vector3(0, 1.22, 0), Color("f6f8ff"))
			P.call(r, Toys.cyl(0.0, 0.045, 0.2, 6), Vector3(0, 1.21, 0.26), Color("ff8a1f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx in [-0.07, 0.07]:
				P.call(r, Toys.sph(0.03), Vector3(sx, 1.28, 0.17), Color("23252e"), Vector3.ONE, Vector3.ZERO, false)
			for y in [0.74, 0.88]:
				P.call(r, Toys.sph(0.03), Vector3(0, y, 0.26), Color("23252e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.24, 0.24, 0.03, 12), Vector3(0, 1.38, 0), Color("23252e"))
			P.call(r, Toys.cyl(0.15, 0.15, 0.2, 12), Vector3(0, 1.49, 0), Color("23252e"))
			P.call(r, Toys.cyl(0.21, 0.21, 0.07, 12), Vector3(0, 1.04, 0), Color("e8413b"))
			for sx in [-1, 1]:
				P.call(r, Toys.cyl(0.02, 0.02, 0.4, 5), Vector3(sx * 0.4, 0.92, 0), DWOOD, Vector3.ONE, Vector3(0, 0, sx * -1.0))
		"toy_rocket":   # a rocket standing on its fins
			paint(r, Toys.cyl(0.24, 0.24, 0.9, 14), Vector3(0, 0.75, 0), Color("f2f2f6"))
			paint(r, Toys.cyl(0.0, 0.24, 0.42, 14), Vector3(0, 1.41, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.11), Vector3(0, 0.95, 0.2), Color("8fd0ff"), Vector3(1, 1, 0.5), Vector3.ZERO, true, 0.6)
			for k in 3:
				var a := k * TAU / 3 + 0.5
				paint(r, Toys.box(Vector3(0.06, 0.42, 0.3)), Vector3(cos(a) * 0.27, 0.3, sin(a) * 0.27), Color("e8413b"), Vector3.ONE, Vector3(0, -a + PI / 2, 0))
			P.call(r, Toys.cyl(0.16, 0.2, 0.14, 12), Vector3(0, 0.24, 0), METAL)
			P.call(r, Toys.cyl(0.14, 0.0, 0.22, 10), Vector3(0, 0.08, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 1.6)
		"slide":   # a playground slide with a ladder
			for sx in [-1, 1]:
				P.call(r, Toys.box(Vector3(0.06, 1.3, 0.06)), Vector3(sx * 0.26, 0.65, -0.42), METAL)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.5, 0.05, 0.06)), Vector3(0, 0.25 + k * 0.3, -0.42), METAL)
			paint(r, Toys.box(Vector3(0.6, 0.06, 0.34)), Vector3(0, 1.28, -0.28), Color("ffd23a"))
			paint(r, Toys.box(Vector3(0.52, 0.06, 1.5)), Vector3(0, 0.68, 0.38), Color("e8413b"), Vector3.ONE, Vector3(0.98, 0, 0))
			for sx in [-1, 1]:
				paint(r, Toys.box(Vector3(0.05, 0.16, 1.5)), Vector3(sx * 0.28, 0.74, 0.38), Color("e8413b"), Vector3.ONE, Vector3(0.98, 0, 0), 0.8)
		"gem_statue":   # a tall statue made of every gem, on a stone stand
			P.call(r, Toys.box(Vector3(0.7, 0.24, 0.7)), Vector3(0, 0.12, 0), Color("8a8e96"))
			var cols := [Color("5ae6e6"), Color("3ad66a"), Color("f0405a"), Color("b06ae8"), Color("ffd23c")]
			for k in 5:
				var a := k * TAU / 5
				P.call(r, Toys.cyl(0.0, 0.13, 0.5 + (k % 2) * 0.2, 6), Vector3(cos(a) * 0.2, 0.5 + (k % 2) * 0.1, sin(a) * 0.2), cols[k], Vector3.ONE, Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3), true, 0.8)
			P.call(r, Toys.cyl(0.0, 0.17, 1.1, 6), Vector3(0, 0.8, 0), Color("b06ae8"), Vector3.ONE, Vector3.ZERO, true, 1.0)
		"pumpkin_lamp":   # a carved pumpkin with a glowing face
			P.call(r, Toys.sph(0.36), Vector3(0, 0.3, 0), Color("ff8a1f"), Vector3(1.1, 0.85, 1.0))
			P.call(r, Toys.cyl(0.04, 0.06, 0.16, 6), Vector3(0, 0.66, 0), Color("3fae4a"))
			for sx in [-1, 1]:
				P.call(r, Toys.cyl(0.0, 0.08, 0.1, 3), Vector3(sx * 0.14, 0.4, 0.33), Color("fff2a0"), Vector3(1, 1, 0.3), Vector3.ZERO, false, 2.4)
			P.call(r, Toys.box(Vector3(0.3, 0.07, 0.03)), Vector3(0, 0.2, 0.36), Color("fff2a0"), Vector3.ONE, Vector3.ZERO, false, 2.4)
		"gravestone":   # a round-topped stone slab on a little mound
			P.call(r, Toys.box(Vector3(0.7, 0.12, 0.4)), Vector3(0, 0.06, 0), Color("6a5a48"))
			P.call(r, Toys.box(Vector3(0.52, 0.6, 0.14)), Vector3(0, 0.42, 0), Color("9aa0aa"))
			P.call(r, Toys.cyl(0.26, 0.26, 0.14, 14), Vector3(0, 0.72, 0), Color("9aa0aa"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.3, 0.05, 0.02)), Vector3(0, 0.56, 0.075), Color("5a606a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.2, 0.05, 0.02)), Vector3(0, 0.44, 0.075), Color("5a606a"), Vector3.ONE, Vector3.ZERO, false)
		"bare_tree":   # a black tree with crooked bare branches
			var BK := Color("2a2230")
			P.call(r, Toys.cyl(0.1, 0.17, 1.3, 8), Vector3(0, 0.65, 0), BK)
			P.call(r, Toys.cyl(0.05, 0.09, 0.9, 6), Vector3(0.28, 1.5, 0), BK, Vector3.ONE, Vector3(0, 0, -0.7))
			P.call(r, Toys.cyl(0.05, 0.09, 0.8, 6), Vector3(-0.24, 1.55, 0.05), BK, Vector3.ONE, Vector3(0.2, 0, 0.65))
			P.call(r, Toys.cyl(0.03, 0.05, 0.5, 5), Vector3(0.62, 1.95, 0), BK, Vector3.ONE, Vector3(0, 0, 0.3))
			P.call(r, Toys.cyl(0.03, 0.05, 0.5, 5), Vector3(-0.52, 2.0, 0.08), BK, Vector3.ONE, Vector3(0, 0, -0.35))
			P.call(r, Toys.cyl(0.03, 0.05, 0.45, 5), Vector3(0.02, 1.5, 0.0), BK)
		"disco_ball":   # a mirror ball on a tall stand, with little coloured lights
			P.call(r, Toys.cyl(0.26, 0.32, 0.12, 12), Vector3(0, 0.06, 0), METAL)
			P.call(r, Toys.cyl(0.04, 0.04, 1.7, 8), Vector3(0, 0.95, 0), METAL)
			P.call(r, Toys.sph(0.4), Vector3(0, 2.0, 0), Color("dfe6f2"), Vector3.ONE, Vector3.ZERO, true, 0.5)
			var dc := [Color("ff5a4a"), Color("ffd23a"), Color("5fd06a"), Color("4f9fff"), Color("ff6fd0"), Color("ffffff")]
			for k in 12:
				var a := k * TAU / 6
				var up := 0.2 if k < 6 else -0.2
				P.call(r, Toys.box(Vector3(0.1, 0.1, 0.03)), Vector3(cos(a + up) * 0.37, 2.0 + up, sin(a + up) * 0.37), dc[k % 6], Vector3.ONE, Vector3(0, -a - up + PI / 2, 0), false, 1.8)
		"speaker":   # a tall loudspeaker with two cones
			paint(r, Toys.box(Vector3(0.7, 1.4, 0.55)), Vector3(0, 0.7, 0), Color("2a2c3a"))
			P.call(r, Toys.cyl(0.24, 0.24, 0.06, 16), Vector3(0, 0.45, 0.28), Color("14141c"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.1, 0.1, 0.08, 12), Vector3(0, 0.45, 0.29), Color("8a8e96"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.cyl(0.15, 0.15, 0.06, 14), Vector3(0, 1.05, 0.28), Color("14141c"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.06, 0.06, 0.08, 10), Vector3(0, 1.05, 0.29), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.8)
		"dance_tile":   # a flat tile of four glowing colours
			P.call(r, Toys.box(Vector3(0.96, 0.08, 0.96)), Vector3(0, 0.04, 0), Color("23252e"))
			var tc := [Color("ff5a4a"), Color("ffd23a"), Color("5fd06a"), Color("4f9fff")]
			for k in 4:
				P.call(r, Toys.box(Vector3(0.42, 0.05, 0.42)), Vector3((k % 2) * 0.46 - 0.23, 0.09, (k / 2) * 0.46 - 0.23), tc[k], Vector3.ONE, Vector3.ZERO, false, 0.9)
		"dino_bone":   # a big white bone
			var BN := Color("f6f0e0")
			P.call(r, Toys.cyl(0.09, 0.09, 0.8, 8), Vector3(0, 0.16, 0), BN, Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					P.call(r, Toys.sph(0.14), Vector3(sx * 0.44, 0.16, sz * 0.09), BN)
		"dino_egg":   # a spotted egg in a nest of twigs
			P.call(r, Toys.cyl(0.5, 0.56, 0.16, 12), Vector3(0, 0.08, 0), Color("8a5a35"))
			P.call(r, Toys.sph(0.34), Vector3(0, 0.52, 0), Color("fff6e0"), Vector3(1, 1.3, 1))
			for k in 6:
				var a := k * TAU / 6
				P.call(r, Toys.sph(0.08), Vector3(cos(a) * 0.3, 0.5 + sin(a * 2.0) * 0.22, sin(a) * 0.3), Color("5fbf4a"), Vector3(1, 1, 1), Vector3.ZERO, false)
		"toy_volcano":   # a little volcano with glowing lava in the top
			P.call(r, Toys.cyl(0.2, 0.62, 0.9, 12), Vector3(0, 0.45, 0), Color("5a4a48"))
			P.call(r, Toys.cyl(0.19, 0.19, 0.04, 12), Vector3(0, 0.91, 0), Color("ff7a1f"), Vector3.ONE, Vector3.ZERO, false, 2.2)
			for k in 3:
				var a := k * TAU / 3 + 0.4
				P.call(r, Toys.box(Vector3(0.07, 0.5, 0.03)), Vector3(cos(a) * 0.3, 0.6, sin(a) * 0.3), Color("ff7a1f"), Vector3.ONE, Vector3(sin(a) * 0.42, -a + PI / 2, -cos(a) * 0.42), false, 1.8)
			P.call(r, Toys.sph(0.07), Vector3(0.05, 1.05, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"circus_tent":   # a little striped tent with a flag on top
			for k in 12:
				var a := k * TAU / 12
				if k % 2 == 0:
					paint(r, Toys.box(Vector3(0.36, 0.7, 0.06)), Vector3(cos(a) * 0.62, 0.35, sin(a) * 0.62), Color("e8413b"), Vector3.ONE, Vector3(0, -a + PI / 2, 0))
				else:
					P.call(r, Toys.box(Vector3(0.36, 0.7, 0.06)), Vector3(cos(a) * 0.62, 0.35, sin(a) * 0.62), Color("fffaf0"), Vector3.ONE, Vector3(0, -a + PI / 2, 0))
			paint(r, Toys.cyl(0.0, 0.74, 0.7, 12), Vector3(0, 1.05, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.4, 0.76, 0.08, 12), Vector3(0, 0.72, 0), Color("fffaf0"))
			P.call(r, Toys.cyl(0.02, 0.02, 0.3, 5), Vector3(0, 1.5, 0), METAL)
			P.call(r, Toys.box(Vector3(0.2, 0.12, 0.02)), Vector3(0.1, 1.58, 0), Color("ffd23a"))
		"striped_ball":   # a big circus ball with a gold band and stars
			paint(r, Toys.sph(0.45), Vector3(0, 0.45, 0), Color("3f8fff"))
			P.call(r, Toys.cyl(0.455, 0.455, 0.14, 20), Vector3(0, 0.45, 0), Color("ffd23a"))
			P.call(r, Toys.sph(0.2), Vector3(0, 0.74, 0), Color("fffaf0"), Vector3(1, 0.6, 1))
			P.call(r, Toys.sph(0.2), Vector3(0, 0.16, 0), Color("fffaf0"), Vector3(1, 0.6, 1))
		"bunting":   # two poles with a string of coloured flags between them
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.04, 0.05, 2.0, 6), Vector3(sd * 0.44, 1.0, 0), WOOD)
				P.call(r, Toys.sph(0.07), Vector3(sd * 0.44, 2.04, 0), GOLD_C)
			P.call(r, Toys.box(Vector3(0.88, 0.02, 0.02)), Vector3(0, 1.9, 0), Color("fffaf0"))
			var fc := [Color("e8413b"), Color("ffd23a"), Color("3f8fff"), Color("5fd06a"), Color("ff6fa8")]
			for k in 5:
				P.call(r, Toys.cyl(0.0, 0.08, 0.18, 3), Vector3(-0.32 + k * 0.16, 1.8, 0), fc[k], Vector3(1, 1, 0.3), Vector3(PI, 0, 0))
		"krag_pin":   # a bowling pin painted like a Krag
			P.call(r, Toys.cyl(0.18, 0.28, 0.66, 10), Vector3(0, 0.33, 0), Color("fffaf0"))
			P.call(r, Toys.cyl(0.19, 0.22, 0.12, 10), Vector3(0, 0.6, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.25), Vector3(0, 0.9, 0), Color("f0c23a"))
			P.call(r, Toys.sph(0.28), Vector3(0, 0.46, -0.1), Color("2f9a4a"), Vector3(1, 1.1, 0.7))
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.0, 0.055, 0.18, 5), Vector3(sd * 0.15, 1.13, 0), Color("fffaf0"), Vector3.ONE, Vector3(0, 0, -sd * 0.4))
				P.call(r, Toys.sph(0.045), Vector3(sd * 0.09, 0.95, 0.21), Color("14142a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.28, 0.035, 0.035)), Vector3(0, 1.03, 0.2), Color("a8321e"), Vector3.ONE, Vector3.ZERO, false)
		"bomb_statue":   # a big blue bomb on a stone stand (it never goes off)
			P.call(r, Toys.box(Vector3(0.8, 0.3, 0.8)), Vector3(0, 0.15, 0), Color("9aa3ad"))
			P.call(r, Toys.sph(0.46), Vector3(0, 0.78, 0), Color("2f6fe0"))
			P.call(r, Toys.sph(0.16), Vector3(-0.16, 0.98, 0.3), Color("8fb8ff"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.12, 0.12, 0.14, 8), Vector3(0, 1.26, 0), METAL)
			P.call(r, Toys.cyl(0.025, 0.025, 0.22, 5), Vector3(0, 1.42, 0), Color("f4e3b0"))
			P.call(r, Toys.sph(0.07), Vector3(0, 1.55, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.075), Vector3(sd * 0.15, 0.84, 0.42), Color.WHITE, Vector3(1, 1.5, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.038), Vector3(sd * 0.15, 0.84, 0.455), Color("14142a"), Vector3(1, 1.5, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.11), Vector3(sd * 0.2, 0.36, 0.12), Color("ffb02e"), Vector3(1, 0.7, 1.4))
		"popcorn":   # a popcorn cart with a striped roof
			paint(r, Toys.box(Vector3(0.8, 0.5, 0.5)), Vector3(0, 0.55, 0), Color("e8413b"))
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.16, 0.16, 0.06, 12), Vector3(sd * 0.3, 0.16, 0.26), DWOOD, Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.025, 0.025, 0.6, 5), Vector3(sd * 0.36, 1.1, 0.2), METAL)
				P.call(r, Toys.cyl(0.025, 0.025, 0.6, 5), Vector3(sd * 0.36, 1.1, -0.2), METAL)
			P.call(r, Toys.box(Vector3(0.7, 0.4, 0.4)), Vector3(0, 1.0, 0), Color(0.8, 0.92, 1.0), Vector3.ONE, Vector3.ZERO, false)
			for k in 7:
				P.call(r, Toys.sph(0.09), Vector3(-0.24 + (k % 4) * 0.16, 0.88 + (k / 4) * 0.12, 0.05 * (k % 2)), Color("fff2a0"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(0.92, 0.1, 0.62)), Vector3(0, 1.45, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.3, 0.11, 0.63)), Vector3(0, 1.45, 0), Color("fffaf0"))
		"toy_goal":   # a little football goal with a net
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.04, 0.04, 1.0, 6), Vector3(sd * 0.44, 0.5, 0.2), Color("fdfdff"))
				P.call(r, Toys.box(Vector3(0.04, 0.04, 0.5)), Vector3(sd * 0.44, 1.0, -0.05), Color("fdfdff"))
				P.call(r, Toys.box(Vector3(0.03, 1.0, 0.03)), Vector3(sd * 0.44, 0.5, -0.3), Color("e8eef8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.94, 0.07, 0.07)), Vector3(0, 1.0, 0.2), Color("fdfdff"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.025, 1.0, 0.025)), Vector3(-0.3 + k * 0.15, 0.5, -0.3), Color("e8eef8"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.88, 0.025, 0.025)), Vector3(0, 0.25 + k * 0.3, -0.3), Color("e8eef8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.9, 0.03, 0.5)), Vector3(0, 0.015, -0.05), Color("58b84e"))
		"bomb_ball":   # a bomb with football patches, on a little tee (it never goes off)
			P.call(r, Toys.cyl(0.3, 0.36, 0.1, 12), Vector3(0, 0.05, 0), Color("fdfdff"))
			P.call(r, Toys.sph(0.4), Vector3(0, 0.5, 0), Color("2f6fe0"))
			for k in 5:
				var a := k * TAU / 5
				P.call(r, Toys.sph(0.13), Vector3(cos(a) * 0.3, 0.6, sin(a) * 0.3), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.1, 0.1, 0.12, 8), Vector3(0, 0.92, 0), METAL)
			P.call(r, Toys.cyl(0.022, 0.022, 0.2, 5), Vector3(0, 1.06, 0), Color("f4e3b0"))
			P.call(r, Toys.sph(0.06), Vector3(0, 1.18, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"hoop":   # a basketball hoop on a pole, with a ball
			P.call(r, Toys.cyl(0.2, 0.26, 0.1, 10), Vector3(0, 0.05, -0.3), METAL)
			P.call(r, Toys.cyl(0.05, 0.05, 1.5, 8), Vector3(0, 0.75, -0.3), METAL)
			paint(r, Toys.box(Vector3(0.8, 0.56, 0.06)), Vector3(0, 1.46, -0.24), Color("fdfdff"))
			P.call(r, Toys.box(Vector3(0.3, 0.22, 0.07)), Vector3(0, 1.36, -0.235), Color("e8413b"))
			P.call(r, Toys.cyl(0.2, 0.2, 0.04, 12), Vector3(0, 1.25, 0.0), Color("ff7a2e"))
			P.call(r, Toys.cyl(0.13, 0.19, 0.26, 8), Vector3(0, 1.11, 0.0), Color("e8eef8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.16), Vector3(0.3, 0.16, 0.2), Color("ff8a3a"))
		"podium":   # 1-2-3 steps for the winners
			paint(r, Toys.box(Vector3(0.32, 0.8, 0.5)), Vector3(0, 0.4, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.32, 0.56, 0.5)), Vector3(-0.32, 0.28, 0), Color("c9ccd6"))
			P.call(r, Toys.box(Vector3(0.32, 0.36, 0.5)), Vector3(0.32, 0.18, 0), Color("c98a4a"))
			P.call(r, Toys.box(Vector3(0.06, 0.22, 0.02)), Vector3(0, 0.5, 0.255), Color("14142a"), Vector3.ONE, Vector3.ZERO, false)
			for dx in [-0.04, 0.04]:
				P.call(r, Toys.box(Vector3(0.05, 0.18, 0.02)), Vector3(-0.32 + dx, 0.34, 0.255), Color("14142a"), Vector3.ONE, Vector3.ZERO, false)
			for dx in [-0.08, 0.0, 0.08]:
				P.call(r, Toys.box(Vector3(0.045, 0.14, 0.02)), Vector3(0.32 + dx, 0.2, 0.255), Color("14142a"), Vector3.ONE, Vector3.ZERO, false)
		"gold_cup":   # a big shiny cup with two handles
			P.call(r, Toys.box(Vector3(0.5, 0.2, 0.5)), Vector3(0, 0.1, 0), DWOOD)
			P.call(r, Toys.cyl(0.07, 0.16, 0.3, 10), Vector3(0, 0.35, 0), GOLD_C)
			P.call(r, Toys.cyl(0.32, 0.12, 0.5, 14), Vector3(0, 0.75, 0), GOLD_C)
			P.call(r, Toys.cyl(0.34, 0.34, 0.05, 14), Vector3(0, 1.0, 0), Color("fff2a0"))
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.16, 0.05, 0.05)), Vector3(sd * 0.36, 0.9, 0), GOLD_C)
				P.call(r, Toys.box(Vector3(0.05, 0.3, 0.05)), Vector3(sd * 0.43, 0.76, 0), GOLD_C)
				P.call(r, Toys.box(Vector3(0.2, 0.05, 0.05)), Vector3(sd * 0.32, 0.62, 0), GOLD_C)
			P.call(r, Toys.sph(0.07), Vector3(0, 0.76, 0.24), Color("e8413b"), Vector3(1, 1, 0.5), Vector3.ZERO, false, 1.0)
		"scoreboard":   # a scoreboard on two legs: 3 - 0
			for sd in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.04, 0.05, 0.8, 6), Vector3(sd * 0.36, 0.4, 0), METAL)
			P.call(r, Toys.box(Vector3(0.96, 0.7, 0.12)), Vector3(0, 1.15, 0), Color("23233a"))
			P.call(r, Toys.box(Vector3(1.0, 0.08, 0.14)), Vector3(0, 1.53, 0), Color("ffd23a"))
			for seg in [[-0.28, 1.32, 0.2, 0.05], [-0.28, 1.15, 0.2, 0.05], [-0.28, 0.98, 0.2, 0.05], [-0.19, 1.23, 0.05, 0.2], [-0.19, 1.06, 0.05, 0.2]]:   # 3
				P.call(r, Toys.box(Vector3(seg[2], seg[3], 0.02)), Vector3(seg[0], seg[1], 0.065), Color("ffe14a"), Vector3.ONE, Vector3.ZERO, false, 1.5)
			for seg in [[0.28, 1.32, 0.2, 0.05], [0.28, 0.98, 0.2, 0.05], [0.19, 1.15, 0.05, 0.36], [0.37, 1.15, 0.05, 0.36]]:   # 0
				P.call(r, Toys.box(Vector3(seg[2], seg[3], 0.02)), Vector3(seg[0], seg[1], 0.065), Color("ff6a5a"), Vector3.ONE, Vector3.ZERO, false, 1.5)
			P.call(r, Toys.box(Vector3(0.1, 0.04, 0.02)), Vector3(0, 1.15, 0.065), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		"hay_bale":   # a yellow bale tied with two ropes
			P.call(r, Toys.box(Vector3(0.9, 0.6, 0.6)), Vector3(0, 0.3, 0), Color("e8c84a"))
			for sx in [-0.22, 0.22]:
				P.call(r, Toys.box(Vector3(0.05, 0.62, 0.62)), Vector3(sx, 0.3, 0), Color("a86a3a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				P.call(r, Toys.box(Vector3(0.03, 0.16, 0.03)), Vector3(-0.36 + k * 0.18, 0.66, 0.1 * (k % 2) - 0.05), Color("f4dc70"), Vector3.ONE, Vector3(0, 0, 0.3 - 0.15 * k), false)
		"wagon_wheel":   # a wooden wheel leaning on a post
			P.call(r, Toys.cyl(0.05, 0.06, 1.0, 6), Vector3(0, 0.5, -0.2), WOOD)
			var wh := Toys.piv(r, Vector3(0, 0.52, 0.02))
			wh.rotation = Vector3(-0.25, 0, 0)
			for k in 12:   # the rim, as a ring of short planks
				var a := k * TAU / 12
				P.call(wh, Toys.box(Vector3(0.27, 0.08, 0.08)), Vector3(cos(a) * 0.46, sin(a) * 0.46, 0), DWOOD, Vector3.ONE, Vector3(0, 0, a + PI / 2))
			for k in 4:
				P.call(wh, Toys.box(Vector3(0.9, 0.05, 0.05)), Vector3.ZERO, WOOD, Vector3.ONE, Vector3(0, 0, k * PI / 4), false)
			P.call(wh, Toys.cyl(0.09, 0.09, 0.12, 10), Vector3.ZERO, METAL, Vector3.ONE, Vector3(PI / 2, 0, 0))
		"tnt_barrel":   # a red TNT barrel (it never goes off at home)
			P.call(r, Toys.cyl(0.38, 0.38, 0.9, 12), Vector3(0, 0.45, 0), Color("d8372e"))
			P.call(r, Toys.cyl(0.4, 0.4, 0.07, 12), Vector3(0, 0.12, 0), Color("3a2a22"))
			P.call(r, Toys.cyl(0.4, 0.4, 0.07, 12), Vector3(0, 0.78, 0), Color("3a2a22"))
			P.call(r, Toys.cyl(0.395, 0.395, 0.26, 12), Vector3(0, 0.45, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			for j in [-1, 0, 1]:
				P.call(r, Toys.box(Vector3(0.06, 0.18, 0.02)), Vector3(sin(j * 0.25) * 0.4, 0.45, cos(j * 0.25) * 0.4), Color("23233a"), Vector3.ONE, Vector3(0, j * 0.25, 0), false)
			P.call(r, Toys.cyl(0.025, 0.025, 0.26, 5), Vector3(0, 1.02, 0), Color("f4e3b0"))
			P.call(r, Toys.sph(0.07), Vector3(0, 1.17, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"water_tower":   # a little water tower on four legs
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.04, 0.05, 1.0, 5), Vector3(sx * 0.3, 0.5, sz * 0.3), DWOOD, Vector3.ONE, Vector3(sz * 0.08, 0, -sx * 0.08))
			P.call(r, Toys.cyl(0.42, 0.4, 0.5, 12), Vector3(0, 1.22, 0), WOOD)
			P.call(r, Toys.cyl(0.43, 0.43, 0.05, 12), Vector3(0, 1.1, 0), METAL)
			P.call(r, Toys.cyl(0.43, 0.43, 0.05, 12), Vector3(0, 1.34, 0), METAL)
			P.call(r, Toys.cyl(0.0, 0.48, 0.3, 12), Vector3(0, 1.62, 0), Color("c45c3a"))
			P.call(r, Toys.box(Vector3(0.05, 0.5, 0.05)), Vector3(0.44, 0.9, 0), METAL, Vector3.ONE, Vector3(0, 0, 0.2), false)
		"camp_fire":   # logs in a ring of stones, with a glowing flame
			for k in 7:
				var a := k * TAU / 7
				P.call(r, Toys.sph(0.11), Vector3(cos(a) * 0.4, 0.07, sin(a) * 0.4), Color("9aa3ad"), Vector3(1, 0.7, 1))
			for k in 3:
				P.call(r, Toys.cyl(0.06, 0.06, 0.6, 6), Vector3(0, 0.12, 0), DWOOD, Vector3.ONE, Vector3(PI / 2 - 0.3, k * TAU / 3, 0))
			P.call(r, Toys.cyl(0.0, 0.2, 0.55, 8), Vector3(0, 0.45, 0), Color("ff8a2e"), Vector3.ONE, Vector3.ZERO, false, 2.0)
			P.call(r, Toys.cyl(0.0, 0.11, 0.36, 6), Vector3(0.03, 0.4, 0.03), Color("ffe14a"), Vector3.ONE, Vector3.ZERO, false, 2.5)
		"cowboy_hat":   # a cowboy hat hanging on a wooden post
			P.call(r, Toys.cyl(0.06, 0.07, 1.0, 6), Vector3(0, 0.5, 0), WOOD)
			P.call(r, Toys.box(Vector3(0.5, 0.06, 0.08)), Vector3(0, 0.7, 0), WOOD)
			paint(r, Toys.cyl(0.42, 0.42, 0.04, 16), Vector3(0, 1.02, 0), Color("6e4526"))
			paint(r, Toys.cyl(0.18, 0.24, 0.24, 12), Vector3(0, 1.14, 0), Color("6e4526"))
			P.call(r, Toys.cyl(0.245, 0.245, 0.06, 12), Vector3(0, 1.06, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"big_gear":   # a gear standing on its edge on a little stand
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.3)), Vector3(0, 0.06, 0), METAL)
			var gr := Toys.piv(r, Vector3(0, 0.68, 0))
			paint(gr, Toys.cyl(0.42, 0.42, 0.14, 16), Vector3.ZERO, Color("ffd23e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for k in 8:
				var a := k * TAU / 8
				paint(gr, Toys.box(Vector3(0.16, 0.16, 0.14)), Vector3(cos(a) * 0.48, sin(a) * 0.48, 0), Color("ffd23e"), Vector3.ONE, Vector3(0, 0, a))
			P.call(gr, Toys.cyl(0.12, 0.12, 0.18, 10), Vector3.ZERO, METAL, Vector3.ONE, Vector3(PI / 2, 0, 0))
		"toy_magnet":   # a red and blue horseshoe magnet on a post (it never pulls anything at home)
			P.call(r, Toys.cyl(0.3, 0.36, 0.16, 10), Vector3(0, 0.08, 0), Color("5a6478"))
			P.call(r, Toys.cyl(0.08, 0.08, 0.8, 8), Vector3(0, 0.56, 0), METAL)
			P.call(r, Toys.box(Vector3(0.9, 0.26, 0.26)), Vector3(0, 1.08, -0.18), Color("e8413b"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.26, 0.26, 0.42)), Vector3(sx * 0.32, 1.08, 0.12), Color("e8413b") if sx < 0 else Color("3f7fe0"))
				P.call(r, Toys.box(Vector3(0.27, 0.27, 0.16)), Vector3(sx * 0.32, 1.08, 0.4), Color("e9edf5"))
		"toy_robot":   # a boxy robot with an antenna and glowing eyes
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.16, 0.34, 0.2)), Vector3(sx * 0.15, 0.17, 0), METAL)
				P.call(r, Toys.box(Vector3(0.12, 0.42, 0.14)), Vector3(sx * 0.37, 0.6, 0), METAL)
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.11, 1.02, 0.2), Color("ffe14a"), Vector3.ONE, Vector3.ZERO, false, 2.0)
			paint(r, Toys.box(Vector3(0.56, 0.5, 0.36)), Vector3(0, 0.6, 0), Color("3f7fe0"))
			P.call(r, Toys.box(Vector3(0.2, 0.14, 0.02)), Vector3(0, 0.64, 0.185), Color("ffd23e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.44, 0.32, 0.34)), Vector3(0, 1.02, 0), METAL)
			P.call(r, Toys.cyl(0.02, 0.02, 0.18, 5), Vector3(0, 1.27, 0), METAL)
			P.call(r, Toys.sph(0.05), Vector3(0, 1.38, 0), Color("ff4a3d"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"chimney":   # a brick chimney with a red and white top and a puff of smoke
			P.call(r, Toys.cyl(0.26, 0.34, 1.0, 10), Vector3(0, 0.5, 0), Color("b5553c"))
			P.call(r, Toys.cyl(0.25, 0.26, 0.14, 10), Vector3(0, 1.07, 0), Color("fdfdff"))
			P.call(r, Toys.cyl(0.24, 0.25, 0.14, 10), Vector3(0, 1.21, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.27, 0.27, 0.06, 10), Vector3(0, 1.31, 0), Color("3a2a22"))
			P.call(r, Toys.sph(0.16), Vector3(0.04, 1.5, 0), Color("e9edf5"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.12), Vector3(0.16, 1.66, 0.04), Color("e9edf5"), Vector3.ONE, Vector3.ZERO, false)
		"crates":   # three wooden crates
			for c: Array in [[-0.24, 0.22, 0.0, 0.0], [0.24, 0.22, 0.05, 0.3], [0.0, 0.66, 0.02, 0.15]]:
				var cr := Toys.piv(r, Vector3(c[0], c[1], c[2]))
				cr.rotation.y = c[3]
				P.call(cr, Toys.box(Vector3(0.44, 0.44, 0.44)), Vector3.ZERO, WOOD)
				for sx in [-1.0, 1.0]:
					P.call(cr, Toys.box(Vector3(0.06, 0.46, 0.46)), Vector3(sx * 0.19, 0, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
		"bent_pipe":   # a fat pipe that comes up and bends over
			paint(r, Toys.cyl(0.2, 0.2, 0.8, 12), Vector3(0, 0.4, 0), Color("3fae5a"))
			paint(r, Toys.cyl(0.25, 0.25, 0.1, 12), Vector3(0, 0.05, 0), Color("3fae5a"))
			paint(r, Toys.sph(0.2), Vector3(0, 0.82, 0), Color("3fae5a"))
			paint(r, Toys.cyl(0.2, 0.2, 0.4, 12), Vector3(0.2, 0.82, 0), Color("3fae5a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			paint(r, Toys.cyl(0.25, 0.25, 0.1, 12), Vector3(0.44, 0.82, 0), Color("3fae5a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.16, 0.16, 0.02, 12), Vector3(0.495, 0.82, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"beehive":   # a striped hive on a wooden stand, with a dark door
			P.call(r, Toys.box(Vector3(0.8, 0.1, 0.8)), Vector3(0, 0.3, 0), WOOD)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.04, 0.04, 0.3, 5), Vector3(sx * 0.3, 0.15, sz * 0.3), DWOOD)
			var rs: Array = [0.36, 0.44, 0.46, 0.4, 0.3, 0.16]
			for k in rs.size():
				P.call(r, Toys.cyl(rs[k] * 0.92, rs[k], 0.17, 14), Vector3(0, 0.43 + k * 0.16, 0), Color("ffc21e") if k % 2 == 0 else Color("e89a14"))
			P.call(r, Toys.cyl(0.11, 0.11, 0.04, 10), Vector3(0, 0.62, 0.43), Color("3a2a22"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"honey_pot":   # a round pot with honey dripping over the rim
			P.call(r, Toys.sph(0.36), Vector3(0, 0.34, 0), Color("c47a3a"), Vector3(1, 0.9, 1))
			P.call(r, Toys.cyl(0.26, 0.28, 0.1, 12), Vector3(0, 0.66, 0), Color("a86a3a"))
			P.call(r, Toys.cyl(0.24, 0.24, 0.04, 12), Vector3(0, 0.71, 0), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				var a := k * TAU / 3 + 0.5
				P.call(r, Toys.sph(0.09), Vector3(cos(a) * 0.27, 0.6 - k * 0.05, sin(a) * 0.27), Color("ffc21e"), Vector3(1, 1.6 + k * 0.4, 1), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.3, 0.16, 0.02)), Vector3(0, 0.34, 0.345), Color("fdf3d0"), Vector3.ONE, Vector3.ZERO, false)
		"honeycomb":   # a slab of six-sided cells, some full of honey
			for k in 7:
				var hx: float = [0.0, -0.3, 0.3, -0.15, 0.15, -0.3, 0.3][k]
				var hy: float = [0.55, 0.55, 0.55, 0.29, 0.29, 0.03, 0.03][k] + 0.2
				if k >= 5:
					hy = 0.82 + 0.2 - 0.26 * 0.0
					hx = [-0.15, 0.15][k - 5]
				P.call(r, Toys.cyl(0.17, 0.17, 0.2, 6), Vector3(hx, hy, 0), Color("e89a14"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.12, 0.12, 0.21, 6), Vector3(hx, hy, 0), Color("ffd45a") if k % 3 != 1 else Color("7a4a14"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.7, 0.08, 0.3)), Vector3(0, 0.04, 0), WOOD)
			P.call(r, Toys.box(Vector3(0.08, 0.3, 0.08)), Vector3(0, 0.2, 0), WOOD)
		"giant_flower":   # a tall stalk with two leaves and a big head of petals
			P.call(r, Toys.cyl(0.05, 0.06, 1.1, 6), Vector3(0, 0.55, 0), Color("3fae5a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.16), Vector3(sx * 0.18, 0.45 + sx * 0.1, 0), Color("3fae5a"), Vector3(1.4, 0.3, 0.7), Vector3(0, 0, sx * 0.5))
			var fh := Toys.piv(r, Vector3(0, 1.25, 0.04))
			fh.rotation.x = -0.25
			for k in 7:
				var a := k * TAU / 7
				paint(fh, Toys.sph(0.17), Vector3(cos(a) * 0.26, sin(a) * 0.26, 0), Color("ff6fa8"), Vector3(1, 1, 0.4))
			P.call(fh, Toys.sph(0.18), Vector3(0, 0, 0.05), Color("ffd23e"), Vector3(1, 1, 0.5))
		"toy_bee":   # a fat striped bee on a wire, with two little wings
			P.call(r, Toys.cyl(0.24, 0.28, 0.08, 10), Vector3(0, 0.04, 0), DWOOD)
			P.call(r, Toys.cyl(0.02, 0.02, 0.8, 5), Vector3(0, 0.45, 0), METAL)
			var bee := Toys.piv(r, Vector3(0, 0.98, 0))
			P.call(bee, Toys.sph(0.26), Vector3.ZERO, Color("ffd23e"), Vector3(1.25, 1, 1))
			for sx in [-0.1, 0.12]:
				P.call(bee, Toys.cyl(0.255, 0.255, 0.08, 12), Vector3(sx, 0, 0), Color("2b2b3a"), Vector3(1, 1, 1), Vector3(0, 0, PI / 2), false)
			P.call(bee, Toys.sph(0.17), Vector3(0.3, 0.03, 0), Color("2b2b3a"))
			for sz in [-1.0, 1.0]:
				P.call(bee, Toys.sph(0.04), Vector3(0.42, 0.08, sz * 0.08), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
				P.call(bee, Toys.sph(0.16), Vector3(-0.02, 0.26, sz * 0.14), Color("dff3ff"), Vector3(0.8, 0.2, 1.2), Vector3(sz * 0.5, 0, 0), false)
			P.call(bee, Toys.cyl(0.0, 0.05, 0.14, 6), Vector3(-0.36, 0, 0), Color("2b2b3a"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"honey_dipper":   # a wooden honey spoon standing in a little jar
			P.call(r, Toys.cyl(0.2, 0.18, 0.36, 12), Vector3(0, 0.18, 0), Color("bfe0ff"))
			P.call(r, Toys.cyl(0.17, 0.15, 0.2, 12), Vector3(0, 0.13, 0), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, false)
			var dp := Toys.piv(r, Vector3(0, 0.2, 0))
			dp.rotation.z = -0.3
			P.call(dp, Toys.cyl(0.025, 0.025, 0.8, 6), Vector3(0, 0.4, 0), WOOD)
			for k in 4:
				P.call(dp, Toys.cyl(0.09, 0.09, 0.04, 10), Vector3(0, 0.02 + k * 0.07, 0), WOOD)
		"grand_clock":   # a tall wooden clock with a white face and a swinging gold weight
			paint(r, Toys.box(Vector3(0.56, 0.12, 0.36)), Vector3(0, 0.06, 0), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, 0.8)
			paint(r, Toys.box(Vector3(0.44, 1.1, 0.3)), Vector3(0, 0.67, 0), Color("8a5a35"))
			paint(r, Toys.box(Vector3(0.6, 0.56, 0.36)), Vector3(0, 1.5, 0), Color("8a5a35"))
			paint(r, Toys.box(Vector3(0.68, 0.08, 0.42)), Vector3(0, 1.82, 0), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, 0.8)
			P.call(r, Toys.cyl(0.21, 0.21, 0.04, 16), Vector3(0, 1.5, 0.185), Color("fdfdff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.03, 0.17, 0.02)), Vector3(0, 1.57, 0.21), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.12, 0.03, 0.02)), Vector3(0.05, 1.5, 0.21), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.26, 0.7, 0.02)), Vector3(0, 0.7, 0.155), Color("2b2b3a"), Vector3.ONE, Vector3.ZERO, false)
			var pend := Toys.piv(r, Vector3(0, 1.0, 0.17))
			pend.rotation.z = 0.25
			P.call(pend, Toys.box(Vector3(0.025, 0.5, 0.02)), Vector3(0, -0.25, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(pend, Toys.cyl(0.08, 0.08, 0.03, 10), Vector3(0, -0.5, 0), GOLD_C, Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"alarm_clock":   # a round clock on two feet with two bells and a hammer on top
			var ac := Toys.piv(r, Vector3(0, 0.52, 0))
			paint(ac, Toys.cyl(0.42, 0.42, 0.26, 18), Vector3.ZERO, Color("e8413b"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(ac, Toys.cyl(0.34, 0.34, 0.28, 18), Vector3.ZERO, Color("fdfdff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(ac, Toys.box(Vector3(0.04, 0.26, 0.02)), Vector3(0, 0.11, 0.15), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(ac, Toys.box(Vector3(0.18, 0.04, 0.02)), Vector3(0.08, 0, 0.15), METAL, Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.04, 0.05, 0.2, 6), Vector3(sx * 0.26, 0.09, 0), METAL, Vector3.ONE, Vector3(0, 0, sx * 0.4))
				P.call(r, Toys.sph(0.15), Vector3(sx * 0.27, 0.98, 0), GOLD_C, Vector3(1, 0.75, 1))
			P.call(r, Toys.cyl(0.02, 0.02, 0.2, 5), Vector3(0, 1.02, 0), METAL)
			P.call(r, Toys.sph(0.06), Vector3(0, 1.12, 0), METAL)
		"hourglass":   # two glass bulbs with sand, between wooden ends on three posts
			for y in [0.05, 1.11]:
				P.call(r, Toys.cyl(0.36, 0.36, 0.1, 14), Vector3(0, y, 0), DWOOD)
			for k in 3:
				var a2 := k * TAU / 3
				P.call(r, Toys.cyl(0.03, 0.03, 0.96, 6), Vector3(cos(a2) * 0.3, 0.58, sin(a2) * 0.3), WOOD)
			P.call(r, Toys.cyl(0.05, 0.27, 0.46, 12), Vector3(0, 0.33, 0), Color("cfeaff"))
			P.call(r, Toys.cyl(0.27, 0.05, 0.46, 12), Vector3(0, 0.83, 0), Color("cfeaff"))
			P.call(r, Toys.cyl(0.17, 0.285, 0.24, 12), Vector3(0, 0.22, 0), Color("f2c76a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.165, 0.06, 0.16, 12), Vector3(0, 0.68, 0), Color("f2c76a"), Vector3.ONE, Vector3.ZERO, false)
		"gold_bell":   # a golden bell hanging in a wooden frame
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.12, 1.5, 0.12)), Vector3(sx * 0.5, 0.75, 0), DWOOD)
				P.call(r, Toys.box(Vector3(0.2, 0.08, 0.4)), Vector3(sx * 0.5, 0.04, 0), DWOOD)
			P.call(r, Toys.box(Vector3(1.24, 0.12, 0.16)), Vector3(0, 1.52, 0), WOOD)
			var bl := Toys.piv(r, Vector3(0, 1.42, 0))
			bl.rotation.z = 0.18
			P.call(bl, Toys.cyl(0.03, 0.03, 0.14, 6), Vector3(0, -0.05, 0), METAL)
			P.call(bl, Toys.cyl(0.14, 0.3, 0.42, 14), Vector3(0, -0.32, 0), GOLD_C)
			P.call(bl, Toys.cyl(0.36, 0.36, 0.06, 14), Vector3(0, -0.55, 0), GOLD_C)
			P.call(bl, Toys.sph(0.08), Vector3(0, -0.64, 0), METAL)
		"cuckoo_clock":   # a little wooden house clock on a post, with a bird peeking out of its door
			P.call(r, Toys.cyl(0.22, 0.26, 0.08, 10), Vector3(0, 0.04, 0), DWOOD)
			P.call(r, Toys.cyl(0.05, 0.05, 0.8, 6), Vector3(0, 0.45, 0), DWOOD)
			P.call(r, Toys.box(Vector3(0.62, 0.6, 0.34)), Vector3(0, 1.12, 0), WOOD)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.5, 0.07, 0.42)), Vector3(sx * 0.17, 1.52, 0), Color("c94a3a"), Vector3.ONE, Vector3(0, 0, -sx * 0.7))
			P.call(r, Toys.cyl(0.15, 0.15, 0.03, 14), Vector3(0, 1.03, 0.18), Color("fdfdff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.025, 0.12, 0.02)), Vector3(0, 1.08, 0.2), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.14, 0.14, 0.02)), Vector3(0, 1.31, 0.175), Color("2b2b3a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.07), Vector3(0, 1.31, 0.24), Color("5ab0ff"))
			P.call(r, Toys.cyl(0.0, 0.025, 0.07, 5), Vector3(0, 1.31, 0.33), Color("ffb81e"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"toy_stopwatch":   # a gold stopwatch on a post, like the STOP CLOCKS in TICK TOCK TOWN (it never stops time at home)
			P.call(r, Toys.cyl(0.24, 0.28, 0.08, 10), Vector3(0, 0.04, 0), DWOOD)
			P.call(r, Toys.cyl(0.05, 0.06, 0.6, 8), Vector3(0, 0.36, 0), DWOOD)
			P.call(r, Toys.cyl(0.4, 0.4, 0.16, 18), Vector3(0, 0.98, 0), GOLD_C, Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.32, 0.32, 0.18, 18), Vector3(0, 0.98, 0), Color("fdfdff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.04, 0.26, 0.02)), Vector3(0, 1.08, 0.1), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.06, 0.06, 0.12, 8), Vector3(0, 1.43, 0), GOLD_C)
			P.call(r, Toys.cyl(0.1, 0.1, 0.07, 10), Vector3(0, 1.52, 0), Color("ff4a3d"))
		"paper_lantern":   # a round paper lantern glowing on a wooden pole
			P.call(r, Toys.cyl(0.2, 0.24, 0.08, 10), Vector3(0, 0.04, 0), DWOOD)
			P.call(r, Toys.cyl(0.04, 0.05, 1.5, 6), Vector3(0, 0.8, 0), DWOOD)
			P.call(r, Toys.box(Vector3(0.5, 0.06, 0.06)), Vector3(0.2, 1.52, 0), DWOOD)
			P.call(r, Toys.cyl(0.01, 0.01, 0.14, 4), Vector3(0.4, 1.42, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.sph(0.24), Vector3(0.4, 1.12, 0), Color("ff5a3a"), Vector3(1, 1.15, 1), Vector3.ZERO, 1.0, 0.8)
			for y in [1.36, 0.88]:
				P.call(r, Toys.cyl(0.11, 0.11, 0.05, 10), Vector3(0.4, y, 0), METAL)
			P.call(r, Toys.cyl(0.015, 0.015, 0.16, 4), Vector3(0.4, 0.78, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
		"red_gate":   # a festival gate: two posts and two beams, the top one wider and curved up at the ends
			for sx in [-1.0, 1.0]:
				paint(r, Toys.cyl(0.09, 0.1, 1.8, 10), Vector3(sx * 0.6, 0.9, 0), Color("e8413b"))
				P.call(r, Toys.cyl(0.14, 0.14, 0.12, 10), Vector3(sx * 0.6, 0.06, 0), METAL)
				P.call(r, Toys.box(Vector3(0.3, 0.1, 0.2)), Vector3(sx * 0.88, 1.92, 0), METAL, Vector3.ONE, Vector3(0, 0, sx * 0.3))
			paint(r, Toys.box(Vector3(1.5, 0.12, 0.14)), Vector3(0, 1.42, 0), Color("e8413b"))
			paint(r, Toys.box(Vector3(1.8, 0.14, 0.2)), Vector3(0, 1.78, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(1.6, 0.08, 0.24)), Vector3(0, 1.89, 0), METAL)
			P.call(r, Toys.box(Vector3(0.22, 0.24, 0.06)), Vector3(0, 1.6, 0), GOLD_C)
		"toy_firework":   # a striped firework rocket standing on its stick
			P.call(r, Toys.cyl(0.22, 0.26, 0.08, 10), Vector3(0, 0.04, 0), DWOOD)
			P.call(r, Toys.cyl(0.03, 0.03, 0.9, 6), Vector3(0, 0.5, 0), WOOD)
			paint(r, Toys.cyl(0.2, 0.2, 0.7, 12), Vector3(0, 1.2, 0), Color("3f8fff"))
			for y in [1.02, 1.36]:
				P.call(r, Toys.cyl(0.205, 0.205, 0.12, 12), Vector3(0, y, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.24, 0.36, 12), Vector3(0, 1.73, 0), GOLD_C)
			P.call(r, Toys.cyl(0.015, 0.015, 0.2, 4), Vector3(0.12, 0.8, 0), Color("6e4526"), Vector3.ONE, Vector3(0, 0, -0.5), false)
		"cracker_box":   # a red box of little rockets, like the FIRECRACKER BOXES (it never goes BANG at home)
			P.call(r, Toys.box(Vector3(0.8, 0.6, 0.8)), Vector3(0, 0.3, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.82, 0.12, 0.82)), Vector3(0, 0.3, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				var cx := -0.18 + (k % 2) * 0.36
				var cz := -0.18 + (k / 2) * 0.36
				P.call(r, Toys.cyl(0.08, 0.08, 0.34, 8), Vector3(cx, 0.74, cz), [Color("3f8fff"), Color("4cd06a"), Color("ffd23a"), Color("c77dff")][k])
				P.call(r, Toys.cyl(0.0, 0.1, 0.16, 8), Vector3(cx, 0.99, cz), Color("fdfdff"))
			P.call(r, Toys.cyl(0.02, 0.02, 0.26, 5), Vector3(0.45, 0.52, 0), Color("6e4526"), Vector3.ONE, Vector3(0, 0, -0.9), false)
		"fest_stall":   # a little stall: a counter, four posts and a striped roof
			P.call(r, Toys.box(Vector3(1.3, 0.5, 0.5)), Vector3(0, 0.25, 0.1), WOOD)
			P.call(r, Toys.box(Vector3(1.4, 0.06, 0.6)), Vector3(0, 0.53, 0.1), DWOOD)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.04, 0.04, 1.4, 6), Vector3(sx * 0.62, 0.7, 0.1 + sz * 0.26), DWOOD)
			for k in 5:
				var px := -0.58 + k * 0.29
				if k % 2 == 0:
					paint(r, Toys.box(Vector3(0.29, 0.08, 0.86)), Vector3(px, 1.46, 0.1), Color("e8413b"), Vector3.ONE, Vector3(0.18, 0, 0))
				else:
					P.call(r, Toys.box(Vector3(0.29, 0.08, 0.86)), Vector3(px, 1.46, 0.1), Color("fdfdff"), Vector3.ONE, Vector3(0.18, 0, 0))
			P.call(r, Toys.sph(0.1), Vector3(-0.3, 0.66, 0.1), Color("ff8fc0"))
			P.call(r, Toys.sph(0.1), Vector3(0.05, 0.66, 0.1), Color("ffd23a"))
			P.call(r, Toys.cyl(0.08, 0.06, 0.16, 8), Vector3(0.38, 0.64, 0.1), Color("7fd4ff"))
		"big_drum":   # a big festival drum on a wooden stand, with two sticks
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.1, 0.7, 0.1)), Vector3(sx * 0.4, 0.35, 0), DWOOD, Vector3.ONE, Vector3(0, 0, sx * 0.2))
				P.call(r, Toys.box(Vector3(0.14, 0.08, 0.6)), Vector3(sx * 0.46, 0.04, 0), DWOOD)
			var dr := Toys.piv(r, Vector3(0, 0.98, 0))
			P.call(dr, Toys.cyl(0.42, 0.42, 0.56, 16), Vector3.ZERO, Color("c94a3a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(dr, Toys.cyl(0.46, 0.46, 0.2, 16), Vector3.ZERO, Color("e8413b"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sz in [-1.0, 1.0]:
				P.call(dr, Toys.cyl(0.4, 0.4, 0.04, 16), Vector3(0, 0, sz * 0.28), Color("f6ecc0"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(dr, Toys.cyl(0.43, 0.43, 0.05, 16), Vector3(0, 0, sz * 0.24), GOLD_C, Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.025, 0.025, 0.4, 5), Vector3(sx * 0.14, 1.42, 0.34), WOOD, Vector3.ONE, Vector3(0.9, 0, sx * 0.3))
		"sun_umbrella":   # a striped sun umbrella over a little round table
			P.call(r, Toys.cyl(0.26, 0.3, 0.08, 12), Vector3(0, 0.04, 0), METAL)
			P.call(r, Toys.cyl(0.035, 0.035, 1.75, 6), Vector3(0, 0.9, 0), Color("fdfdff"))
			P.call(r, Toys.cyl(0.42, 0.42, 0.05, 14), Vector3(0, 0.62, 0), WOOD)
			paint(r, Toys.cyl(0.0, 0.85, 0.4, 12), Vector3(0, 1.72, 0), Color("e8413b"))
			for k in 6:
				var a := k * TAU / 6.0 + TAU / 24.0
				P.call(r, Toys.box(Vector3(0.2, 0.03, 0.42)), Vector3(sin(a) * 0.44, 1.735, cos(a) * 0.44), Color("fdfdff"), Vector3.ONE, Vector3(0.44, a, 0), false)
			P.call(r, Toys.sph(0.06), Vector3(0, 1.95, 0), GOLD_C)
		"rubber_ring":   # a big rubber swim ring standing up, with white stripes
			P.call(r, Toys.cyl(0.3, 0.34, 0.06, 12), Vector3(0, 0.03, 0), WOOD)
			for k in 16:
				var a := k * TAU / 16.0
				var at := Vector3(sin(a) * 0.4, 0.62 + cos(a) * 0.4, 0)
				if k % 4 == 0:
					P.call(r, Toys.sph(0.165), at, Color("fdfdff"), Vector3(1, 1, 1.02), Vector3.ZERO, k == 0)
				else:
					paint(r, Toys.sph(0.16), at, Color("ff8a2a"))
		"beach_ball":   # a beach ball in six colours
			var bb := Toys.piv(r, Vector3(0, 0.42, 0))
			P.call(bb, Toys.sph(0.4), Vector3.ZERO, Color("fdfdff"))
			for k in 6:
				var a := k * TAU / 6.0
				P.call(bb, Toys.sph(0.2), Vector3(sin(a) * 0.215, 0, cos(a) * 0.215), [Color("e8413b"), Color("ffd23a"), Color("3f8fff"), Color("4cd06a"), Color("ff8a2a"), Color("c77dff")][k], Vector3(1, 1.75, 1), Vector3.ZERO, false)
			P.call(bb, Toys.cyl(0.08, 0.08, 0.81, 8), Vector3.ZERO, Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		"toy_geyser":   # a ring of stones with a column of water shooting up
			for k in 8:
				var a := k * TAU / 8.0
				P.call(r, Toys.sph(0.16), Vector3(sin(a) * 0.42, 0.1, cos(a) * 0.42), Color("9aa3ad") if k % 2 == 0 else Color("7d8791"), Vector3(1.1, 0.8, 1.1))
			P.call(r, Toys.cyl(0.36, 0.36, 0.06, 12), Vector3(0, 0.05, 0), Color("3f8fff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.13, 0.2, 1.5, 10), Vector3(0, 0.8, 0), Color("7fd4ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.26), Vector3(0, 1.6, 0), Color("fdfdff"), Vector3(1, 0.8, 1), Vector3.ZERO, false)
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.sph(0.09), Vector3(sin(a) * 0.3, 1.42 - (k % 2) * 0.3, cos(a) * 0.3), Color("cfefff"), Vector3.ONE, Vector3.ZERO, false)
		"kiddie_pool":   # a round blow-up paddling pool with a rubber duck in it
			paint(r, Toys.cyl(0.8, 0.8, 0.34, 18), Vector3(0, 0.17, 0), Color("3f8fff"))
			P.call(r, Toys.cyl(0.82, 0.82, 0.08, 18), Vector3(0, 0.3, 0), Color("fdfdff"))
			P.call(r, Toys.cyl(0.68, 0.68, 0.03, 18), Vector3(0, 0.345, 0), Color("7fd4ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.13), Vector3(0.2, 0.42, 0.1), Color("ffd23a"), Vector3(1.2, 0.85, 1))
			P.call(r, Toys.sph(0.09), Vector3(0.3, 0.55, 0.1), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.1, 0.03, 0.07)), Vector3(0.4, 0.54, 0.1), Color("ff8a2a"), Vector3.ONE, Vector3.ZERO, false)
		"ice_cart":   # an ice cream cart: a box on two wheels, a striped roof and a giant cone on top
			paint(r, Toys.box(Vector3(1.1, 0.6, 0.6)), Vector3(0, 0.6, 0), Color("ff8fc0"))
			P.call(r, Toys.box(Vector3(1.16, 0.06, 0.66)), Vector3(0, 0.92, 0), Color("fdfdff"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.24, 0.24, 0.08, 14), Vector3(sx * 0.36, 0.24, 0.34), DWOOD, Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.03, 0.03, 0.8, 6), Vector3(sx * 0.5, 1.3, -0.24), METAL)
			P.call(r, Toys.box(Vector3(0.5, 0.05, 0.05)), Vector3(-0.78, 0.8, 0), METAL)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.3, 0.06, 0.72)), Vector3(-0.45 + k * 0.3, 1.7, 0), Color("fdfdff") if k % 2 == 0 else Color("7fd4ff"))
			P.call(r, Toys.cyl(0.14, 0.0, 0.34, 10), Vector3(0.25, 1.12, 0.05), Color("e2b06a"))
			P.call(r, Toys.sph(0.16), Vector3(0.25, 1.36, 0.05), Color("fff2c8"))
			P.call(r, Toys.sph(0.05), Vector3(0.25, 1.52, 0.05), Color("e8413b"))
		"toy_train":   # a little steam engine on a piece of track
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(1.9, 0.05, 0.06)), Vector3(0, 0.05, sx * 0.3), METAL)
			for k in 5:
				P.call(r, Toys.box(Vector3(0.14, 0.04, 0.8)), Vector3(-0.8 + k * 0.4, 0.02, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(1.4, 0.24, 0.6)), Vector3(0, 0.36, 0), Color("e8413b"))
			paint(r, Toys.cyl(0.26, 0.26, 0.8, 12), Vector3(0.22, 0.72, 0), Color("2e7fd8"), Vector3.ONE, Vector3(0, 0, PI / 2))
			paint(r, Toys.box(Vector3(0.5, 0.66, 0.62)), Vector3(-0.44, 0.8, 0), Color("2e7fd8"))
			P.call(r, Toys.box(Vector3(0.6, 0.06, 0.72)), Vector3(-0.44, 1.16, 0), GOLD_C)
			P.call(r, Toys.cyl(0.1, 0.08, 0.3, 8), Vector3(0.42, 1.1, 0), Color("23233a"))
			P.call(r, Toys.cyl(0.14, 0.1, 0.07, 8), Vector3(0.42, 1.27, 0), GOLD_C)
			P.call(r, Toys.sph(0.09), Vector3(0.64, 0.72, 0), Color("ffe98a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				for k in 3:
					P.call(r, Toys.cyl(0.15, 0.15, 0.07, 10), Vector3(-0.45 + k * 0.45, 0.2, sx * 0.32), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"rail_signal":   # a railway signal: a striped pole, a red light and a green light
			P.call(r, Toys.cyl(0.2, 0.24, 0.1, 10), Vector3(0, 0.05, 0), Color("23233a"))
			for k in 5:
				P.call(r, Toys.cyl(0.05, 0.05, 0.3, 8), Vector3(0, 0.25 + k * 0.3, 0), Color("fdfdff") if k % 2 == 0 else Color("23233a"), Vector3.ONE, Vector3.ZERO, k == 0)
			P.call(r, Toys.box(Vector3(0.3, 0.6, 0.18)), Vector3(0, 1.68, 0), Color("23233a"))
			P.call(r, Toys.sph(0.1), Vector3(0, 1.82, 0.08), Color("ff4a3d"), Vector3.ONE, Vector3.ZERO, false, 1.4)
			P.call(r, Toys.sph(0.1), Vector3(0, 1.54, 0.08), Color("4cd06a"), Vector3.ONE, Vector3.ZERO, false, 1.2)
			P.call(r, Toys.box(Vector3(0.36, 0.05, 0.24)), Vector3(0, 2.0, 0), Color("23233a"))
		"water_tank":   # a water tower: a round wooden tank on four legs, with a spout
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.05, 0.06, 1.0, 6), Vector3(sx * 0.34, 0.5, sz * 0.34), DWOOD, Vector3.ONE, Vector3(sz * 0.08, 0, -sx * 0.08))
			P.call(r, Toys.box(Vector3(0.95, 0.06, 0.95)), Vector3(0, 1.02, 0), DWOOD)
			paint(r, Toys.cyl(0.46, 0.46, 0.66, 14), Vector3(0, 1.38, 0), Color("b5533c"))
			for y in [1.16, 1.6]:
				P.call(r, Toys.cyl(0.475, 0.475, 0.05, 14), Vector3(0, y, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.52, 0.28, 14), Vector3(0, 1.85, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.5, 6), Vector3(0.6, 1.2, 0), METAL, Vector3.ONE, Vector3(0, 0, 1.0))
		"station_bench":   # a station bench: slats on iron legs
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.07, 0.42, 0.5)), Vector3(sx * 0.6, 0.21, 0), Color("23233a"))
				P.call(r, Toys.box(Vector3(0.07, 0.5, 0.07)), Vector3(sx * 0.6, 0.62, -0.22), Color("23233a"))
			for k in 3:
				paint(r, Toys.box(Vector3(1.4, 0.05, 0.14)), Vector3(0, 0.44, -0.16 + k * 0.17), Color("4cd06a"))
			for k in 2:
				paint(r, Toys.box(Vector3(1.4, 0.14, 0.05)), Vector3(0, 0.62 + k * 0.18, -0.24), Color("4cd06a"))
		"luggage":   # a pile of three suitcases with gold corners
			paint(r, Toys.box(Vector3(0.9, 0.34, 0.56)), Vector3(0, 0.17, 0), Color("b5533c"))
			P.call(r, Toys.box(Vector3(0.92, 0.06, 0.58)), Vector3(0, 0.17, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.7, 0.3, 0.46)), Vector3(0.04, 0.49, 0), Color("2e7fd8"), Vector3.ONE, Vector3(0, 0.25, 0))
			P.call(r, Toys.box(Vector3(0.5, 0.26, 0.36)), Vector3(-0.04, 0.77, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, -0.3, 0))
			P.call(r, Toys.box(Vector3(0.16, 0.08, 0.04)), Vector3(-0.04, 0.94, 0), DWOOD, Vector3.ONE, Vector3(0, -0.3, 0), false)
			P.call(r, Toys.sph(0.05), Vector3(0.3, 0.2, 0.29), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(-0.3, 0.2, 0.29), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
		"rail_lever":   # a big red train lever in its iron box
			P.call(r, Toys.box(Vector3(0.7, 0.3, 0.5)), Vector3(0, 0.15, 0), Color("3a3f4f"))
			P.call(r, Toys.box(Vector3(0.1, 0.05, 0.4)), Vector3(0, 0.31, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			var lv := Toys.piv(r, Vector3(0, 0.3, 0))
			lv.rotation.x = -0.5
			P.call(lv, Toys.cyl(0.045, 0.045, 0.8, 6), Vector3(0, 0.4, 0), METAL)
			P.call(lv, Toys.sph(0.14), Vector3(0, 0.85, 0), Color("e8413b"))
		"toy_catapult":   # a little wooden catapult with a rock in its cup
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(1.3, 0.12, 0.12)), Vector3(0, 0.26, sx * 0.36), DWOOD)
				P.call(r, Toys.box(Vector3(0.1, 0.8, 0.1)), Vector3(0.2, 0.62, sx * 0.36), WOOD)
				for x in [-0.45, 0.45]:
					P.call(r, Toys.cyl(0.2, 0.2, 0.1, 10), Vector3(x, 0.2, sx * 0.46), Color("4a3320"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.1, 0.1, 0.84)), Vector3(0.2, 1.0, 0), WOOD)
			var arm := Toys.piv(r, Vector3(0.2, 0.36, 0))
			arm.rotation.z = 0.35
			P.call(arm, Toys.box(Vector3(1.2, 0.09, 0.09)), Vector3(-0.5, 0, 0), Color("b88a55"))
			P.call(arm, Toys.cyl(0.2, 0.13, 0.14, 10), Vector3(-1.05, 0.08, 0), Color("4a3320"))
			P.call(arm, Toys.sph(0.17), Vector3(-1.05, 0.26, 0), Color("8a8e96"))
		"fair_tent":   # a round striped tent with a pointed roof and a little flag
			for k in 10:
				var a := TAU * k / 10.0
				if k == 0:
					continue   # the door
				if k % 2 == 0:
					paint(r, Toys.box(Vector3(0.36, 0.9, 0.06)), Vector3(sin(a) * 0.56, 0.45, cos(a) * 0.56), Color("e8413b"), Vector3.ONE, Vector3(0, a, 0))
				else:
					P.call(r, Toys.box(Vector3(0.36, 0.9, 0.06)), Vector3(sin(a) * 0.56, 0.45, cos(a) * 0.56), Color("fdfdff"), Vector3.ONE, Vector3(0, a, 0))
			paint(r, Toys.cyl(0.0, 0.72, 0.7, 12), Vector3(0, 1.25, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.74, 0.74, 0.07, 12), Vector3(0, 0.92, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.025, 0.025, 0.36, 6), Vector3(0, 1.74, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.24, 0.14, 0.02)), Vector3(0.13, 1.84, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
		"banner_pole":   # a tall pole with a long banner and a gold ball on top
			P.call(r, Toys.cyl(0.16, 0.2, 0.1, 10), Vector3(0, 0.05, 0), DWOOD)
			P.call(r, Toys.cyl(0.04, 0.05, 2.0, 6), Vector3(0, 1.05, 0), WOOD)
			P.call(r, Toys.box(Vector3(0.6, 0.04, 0.04)), Vector3(0.24, 1.95, 0), WOOD, Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(0.46, 1.0, 0.03)), Vector3(0.3, 1.43, 0), Color("2e7fd8"))
			P.call(r, Toys.box(Vector3(0.47, 0.12, 0.035)), Vector3(0.3, 1.5, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.09), Vector3(0, 2.1, 0), GOLD_C)
		"hay_knight":   # a practice knight made of hay, with a bucket helmet and a wooden shield
			P.call(r, Toys.cyl(0.05, 0.06, 0.6, 6), Vector3(0, 0.3, 0), DWOOD)
			P.call(r, Toys.cyl(0.3, 0.26, 0.6, 10), Vector3(0, 0.85, 0), Color("e8c24a"))
			P.call(r, Toys.box(Vector3(1.1, 0.1, 0.1)), Vector3(0, 0.98, 0), DWOOD)
			P.call(r, Toys.sph(0.24), Vector3(0, 1.34, 0), Color("f0d060"))
			P.call(r, Toys.cyl(0.2, 0.25, 0.26, 10), Vector3(0, 1.5, 0), Color("9aa3b0"))
			P.call(r, Toys.cyl(0.26, 0.26, 0.05, 12), Vector3(-0.5, 0.95, 0.08), Color("e8413b"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.07), Vector3(-0.5, 0.95, 0.12), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
		"shield_rack":   # a wooden rack with three shields
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 1.1, 0.08)), Vector3(sx * 0.7, 0.55, 0), DWOOD)
			for y in [0.3, 0.95]:
				P.call(r, Toys.box(Vector3(1.5, 0.07, 0.07)), Vector3(0, y, 0), DWOOD)
			for k in 3:
				var x := -0.42 + k * 0.42
				if k == 1:
					paint(r, Toys.cyl(0.2, 0.2, 0.05, 12), Vector3(x, 0.66, 0.07), Color("2e7fd8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				else:
					P.call(r, Toys.cyl(0.2, 0.2, 0.05, 12), Vector3(x, 0.66, 0.07), [Color("e8413b"), Color.WHITE, Color("4cd06a")][k], Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.sph(0.06), Vector3(x, 0.66, 0.11), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
		"knight_armor":   # an empty suit of armour on a stand, holding a spear
			P.call(r, Toys.cyl(0.34, 0.38, 0.1, 12), Vector3(0, 0.05, 0), DWOOD)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.1, 0.12, 0.62, 8), Vector3(sx * 0.14, 0.41, 0), Color("9aa3b0"))
				P.call(r, Toys.cyl(0.08, 0.09, 0.56, 8), Vector3(sx * 0.38, 1.0, 0), Color("9aa3b0"))
				P.call(r, Toys.sph(0.14), Vector3(sx * 0.36, 1.3, 0), Color("c4cede"))
			P.call(r, Toys.cyl(0.3, 0.24, 0.62, 10), Vector3(0, 1.02, 0), Color("c4cede"))
			P.call(r, Toys.cyl(0.31, 0.31, 0.06, 10), Vector3(0, 0.78, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.22), Vector3(0, 1.54, 0), Color("9aa3b0"), Vector3(1, 1.1, 1))
			P.call(r, Toys.box(Vector3(0.26, 0.04, 0.06)), Vector3(0, 1.56, 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.sph(0.08 - k * 0.012), Vector3(0, 1.8 + k * 0.05, -0.04 - k * 0.08), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.025, 0.025, 1.8, 6), Vector3(0.5, 0.95, 0.06), DWOOD)
			P.call(r, Toys.cyl(0.0, 0.06, 0.22, 6), Vector3(0.5, 1.92, 0.06), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
		"toy_bumper":   # a pinball bumper: white base, gold band, a red cap with a star
			P.call(r, Toys.cyl(0.5, 0.56, 0.4, 16), Vector3(0, 0.2, 0), Color("f4f6ff"))
			P.call(r, Toys.cyl(0.54, 0.54, 0.1, 16), Vector3(0, 0.26, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.34, 0.34, 0.4, 12), Vector3(0, 0.6, 0), Color("c4cede"))
			paint(r, Toys.cyl(0.62, 0.62, 0.2, 16), Vector3(0, 0.9, 0), Color("e8413b"))
			paint(r, Toys.cyl(0.3, 0.5, 0.14, 16), Vector3(0, 1.07, 0), Color("ff6a5a"))
			for k in 5:
				var a := TAU * k / 5.0
				P.call(r, Toys.box(Vector3(0.09, 0.03, 0.26)), Vector3(sin(a) * 0.1, 1.15, cos(a) * 0.1), Color("fdfdff"), Vector3.ONE, Vector3(0, a, 0), false)
		"big_pinball":   # a big shiny steel ball on a little stand
			P.call(r, Toys.cyl(0.3, 0.36, 0.1, 12), Vector3(0, 0.05, 0), METAL)
			P.call(r, Toys.sph(0.52), Vector3(0, 0.6, 0), Color("c4cede"))
			P.call(r, Toys.sph(0.16), Vector3(-0.18, 0.86, 0.3), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.07), Vector3(0.22, 0.42, 0.4), Color("e4eaf4"), Vector3.ONE, Vector3.ZERO, false)
		"toy_flipper":   # a pinball flipper: a fat red bar on a gold pin, tipped up
			P.call(r, Toys.cyl(0.2, 0.24, 0.3, 12), Vector3(-0.5, 0.15, 0), METAL)
			var fl := Toys.piv(r, Vector3(-0.5, 0.4, 0))
			fl.rotation.z = 0.3
			paint(fl, Toys.box(Vector3(1.2, 0.2, 0.3)), Vector3(0.55, 0, 0), Color("e8413b"))
			paint(fl, Toys.cyl(0.2, 0.2, 0.2, 12), Vector3(0, 0, 0), Color("e8413b"))
			paint(fl, Toys.cyl(0.14, 0.14, 0.2, 10), Vector3(1.15, 0, 0), Color("e8413b"))
			P.call(fl, Toys.cyl(0.1, 0.1, 0.24, 10), Vector3(0, 0, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(fl, Toys.box(Vector3(1.0, 0.04, 0.32)), Vector3(0.55, 0.1, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		"neon_star":   # a glowing star on a tall pole
			P.call(r, Toys.cyl(0.2, 0.24, 0.1, 10), Vector3(0, 0.05, 0), METAL)
			P.call(r, Toys.cyl(0.045, 0.045, 1.4, 6), Vector3(0, 0.75, 0), METAL)
			for k in 5:
				var a := TAU * k / 5.0
				P.call(r, Toys.cyl(0.0, 0.14, 0.42, 4), Vector3(sin(a) * 0.26, 1.62 + cos(a) * 0.26, 0), Color("ffe14a"), Vector3.ONE, Vector3(0, 0, -a), false, 1.6)
			P.call(r, Toys.sph(0.2), Vector3(0, 1.62, 0), Color("fff6c0"), Vector3(1, 1, 0.5), Vector3.ZERO, false, 1.8)
		"score_sign":   # a score board: a dark screen with bright lights, on two legs
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.05, 0.05, 1.0, 6), Vector3(sx * 0.5, 0.5, 0), METAL)
			paint(r, Toys.box(Vector3(1.4, 0.8, 0.16)), Vector3(0, 1.4, 0), Color("3f5fe0"))
			P.call(r, Toys.box(Vector3(1.2, 0.56, 0.04)), Vector3(0, 1.4, 0.08), Color("16182c"), Vector3.ONE, Vector3.ZERO, false)
			for k in 4:   # four glowing digits
				P.call(r, Toys.box(Vector3(0.16, 0.34, 0.03)), Vector3(-0.39 + k * 0.26, 1.4, 0.1), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 1.5)
			for k in 6:   # little lights along the top
				P.call(r, Toys.sph(0.05), Vector3(-0.6 + k * 0.24, 1.84, 0.04), [Color("ff5aa8"), Color("7fd4ff"), Color("8fe07a")][k % 3], Vector3.ONE, Vector3.ZERO, false, 1.5)
		"ball_plunger":   # a ball launcher: a spring, a red knob and a steel ball waiting on top
			P.call(r, Toys.box(Vector3(0.5, 0.2, 0.5)), Vector3(0, 0.1, 0), METAL)
			for k in 4:
				P.call(r, Toys.cyl(0.16, 0.16, 0.05, 10), Vector3(0, 0.28 + k * 0.12, 0), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.05, 0.05, 0.5, 6), Vector3(0, 0.45, 0), Color("8a8e96"))
			P.call(r, Toys.cyl(0.22, 0.22, 0.08, 12), Vector3(0, 0.74, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.2), Vector3(0, 0.98, 0), Color("c4cede"))
			P.call(r, Toys.sph(0.06), Vector3(-0.07, 1.08, 0.12), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		"toy_puck":   # a giant hockey puck: black, a coloured band, a gold dot on top
			P.call(r, Toys.cyl(0.6, 0.6, 0.4, 20), Vector3(0, 0.2, 0), Color("23233a"))
			paint(r, Toys.cyl(0.61, 0.61, 0.12, 20), Vector3(0, 0.2, 0), Color("fdfdff"))
			P.call(r, Toys.cyl(0.32, 0.32, 0.03, 14), Vector3(0, 0.41, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.16, 0.16, 0.03, 10), Vector3(0, 0.425, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"hockey_goal":   # a hockey goal: a coloured frame, a white net and a puck in it
			for sx in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.12, 1.3, 0.12)), Vector3(sx * 0.8, 0.65, 0.3), Color("e8413b"))
				paint(r, Toys.box(Vector3(0.08, 0.08, 0.8)), Vector3(sx * 0.8, 0.04, -0.1), Color("e8413b"))
			paint(r, Toys.box(Vector3(1.72, 0.12, 0.12)), Vector3(0, 1.3, 0.3), Color("e8413b"))
			P.call(r, Toys.box(Vector3(1.6, 1.3, 0.05)), Vector3(0, 0.62, -0.3), Color("fdfdff"), Vector3.ONE, Vector3(-0.42, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.04, 1.2, 0.7)), Vector3(sx * 0.78, 0.6, -0.05), Color("eef2fa"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.16, 0.16, 0.1, 12), Vector3(0.2, 0.05, 0.1), Color("23233a"))
		"hockey_sticks":   # two crossed hockey sticks on a stand, with a puck
			P.call(r, Toys.box(Vector3(0.9, 0.12, 0.4)), Vector3(0, 0.06, 0), DWOOD)
			for sx in [-1.0, 1.0]:
				var st := Toys.piv(r, Vector3(0, 0.12, 0))
				st.rotation.z = sx * 0.42
				P.call(st, Toys.box(Vector3(0.08, 1.5, 0.06)), Vector3(0, 0.75, sx * 0.04), WOOD)
				paint(st, Toys.box(Vector3(0.1, 0.34, 0.07)), Vector3(0, 1.3, sx * 0.04), Color("e8413b"))
				P.call(st, Toys.box(Vector3(0.4, 0.1, 0.06)), Vector3(-sx * 0.18, 0.06, sx * 0.04), Color("23233a"))
			P.call(r, Toys.cyl(0.14, 0.14, 0.09, 12), Vector3(0, 0.17, 0.12), Color("23233a"))
		"ice_penguin":   # a penguin carved out of clear blue ice, on a snowy block
			P.call(r, Toys.box(Vector3(0.8, 0.24, 0.7)), Vector3(0, 0.12, 0), Color("f4f8ff"))
			P.call(r, Toys.sph(0.36), Vector3(0, 0.68, 0), Color("9fdcff"), Vector3(1.0, 1.3, 0.9))
			P.call(r, Toys.sph(0.24), Vector3(0, 1.2, 0), Color("bfe6ff"))
			P.call(r, Toys.sph(0.2), Vector3(0, 0.66, 0.2), Color("e4f6ff"), Vector3(1.0, 1.5, 0.6), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.07, 0.18, 6), Vector3(0, 1.17, 0.26), Color("7fd4ff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.12), Vector3(sx * 0.36, 0.72, 0), Color("7fd4ff"), Vector3(0.4, 1.8, 0.9), Vector3(0, 0, sx * 0.3), false)
				P.call(r, Toys.sph(0.09), Vector3(sx * 0.16, 0.28, 0.12), Color("7fd4ff"), Vector3(1.2, 0.5, 1.6), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.1, 1.26, 0.2), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false, 1.2)
		"snow_fort":   # a little snow fort: a round wall with battlements, a door and a flag
			P.call(r, Toys.cyl(0.7, 0.78, 0.8, 14), Vector3(0, 0.4, 0), Color("f4f8ff"))
			for k in 6:
				var a := TAU * k / 6.0
				P.call(r, Toys.box(Vector3(0.26, 0.24, 0.2)), Vector3(sin(a) * 0.62, 0.92, cos(a) * 0.62), Color("e4eefa"), Vector3.ONE, Vector3(0, a, 0))
			P.call(r, Toys.box(Vector3(0.34, 0.5, 0.06)), Vector3(0, 0.25, 0.75), Color("5a6a8a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.03, 0.03, 0.9, 6), Vector3(0, 1.2, 0), DWOOD)
			paint(r, Toys.box(Vector3(0.4, 0.26, 0.03)), Vector3(0.22, 1.5, 0), Color("e8413b"))
		"cocoa_stand":   # a hot cocoa stand: a counter, a striped roof and two steaming mugs
			P.call(r, Toys.box(Vector3(1.3, 0.8, 0.6)), Vector3(0, 0.4, 0), WOOD)
			P.call(r, Toys.box(Vector3(1.4, 0.08, 0.7)), Vector3(0, 0.84, 0), DWOOD)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.04, 0.04, 1.0, 6), Vector3(sx * 0.6, 1.36, -0.24), DWOOD)
			for k in 5:
				var cc: Color = Color("e8413b") if k % 2 == 0 else Color("fdfdff")
				if k % 2 == 0:
					paint(r, Toys.box(Vector3(0.3, 0.08, 0.9)), Vector3(-0.6 + k * 0.3, 1.9, 0), cc, Vector3.ONE, Vector3(0.2, 0, 0))
				else:
					P.call(r, Toys.box(Vector3(0.3, 0.08, 0.9)), Vector3(-0.6 + k * 0.3, 1.9, 0), cc, Vector3.ONE, Vector3(0.2, 0, 0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.11, 0.09, 0.2, 10), Vector3(sx * 0.3, 0.98, 0.1), Color("fdfdff"))
				P.call(r, Toys.cyl(0.09, 0.09, 0.02, 10), Vector3(sx * 0.3, 1.08, 0.1), Color("6a3a1a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.3, 1.24, 0.1), Color("f4f6ff"), Vector3(1, 1.4, 1), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.045), Vector3(sx * 0.3 + 0.04, 1.38, 0.1), Color("f4f6ff"), Vector3.ONE, Vector3.ZERO, false)
		"big_domino":   # a giant domino standing on end: 5 dots over 3
			P.call(r, Toys.box(Vector3(0.8, 1.5, 0.24)), Vector3(0, 0.75, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.68, 0.05, 0.26)), Vector3(0, 0.75, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for side in [-1.0, 1.0]:
				for d: Vector2 in [Vector2(-0.2, 1.3), Vector2(0.2, 1.3), Vector2(0, 1.12), Vector2(-0.2, 0.94), Vector2(0.2, 0.94), Vector2(-0.2, 0.56), Vector2(0, 0.38), Vector2(0.2, 0.2)]:
					P.call(r, Toys.cyl(0.07, 0.07, 0.02, 8), Vector3(d.x, d.y, side * 0.125), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"big_die":   # a big die, tipped up on one corner edge
			var die := Toys.piv(r, Vector3(0, 0.56, 0))
			die.rotation = Vector3(0.0, 0.5, 0.0)
			paint(die, Toys.box(Vector3(0.9, 0.9, 0.9)), Vector3.ZERO, Color("fdfdf4"))
			for d: Vector2 in [Vector2(-0.24, 0.24), Vector2(0, 0), Vector2(0.24, -0.24)]:   # three on the front
				P.call(die, Toys.cyl(0.08, 0.08, 0.02, 8), Vector3(d.x, d.y, 0.455), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for d: Vector2 in [Vector2(-0.24, 0.24), Vector2(0.24, 0.24), Vector2(-0.24, -0.24), Vector2(0.24, -0.24), Vector2(0, 0)]:   # five on top
				P.call(die, Toys.cyl(0.08, 0.08, 0.02, 8), Vector3(d.x, 0.455, d.y), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for d: Vector2 in [Vector2(-0.22, 0.22), Vector2(0.22, -0.22)]:   # two on the side
				P.call(die, Toys.cyl(0.08, 0.08, 0.02, 8), Vector3(0.455, d.x, d.y), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"chess_pawn":   # a chess pawn: a wide foot, a thin neck, a collar and a round head
			paint(r, Toys.cyl(0.4, 0.46, 0.18, 14), Vector3(0, 0.09, 0), Color("fdfdf4"))
			paint(r, Toys.cyl(0.16, 0.32, 0.7, 12), Vector3(0, 0.53, 0), Color("fdfdf4"))
			paint(r, Toys.cyl(0.26, 0.26, 0.08, 12), Vector3(0, 0.92, 0), Color("fdfdf4"))
			paint(r, Toys.sph(0.28), Vector3(0, 1.22, 0), Color("fdfdf4"))
		"checker_table":   # a little table with a checker board and a game going on
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.08, 0.6, 0.08)), Vector3(sx * 0.46, 0.3, sz * 0.46), DWOOD)
			P.call(r, Toys.box(Vector3(1.14, 0.08, 1.14)), Vector3(0, 0.64, 0), WOOD)
			for cx in 4:
				for cz in 4:
					P.call(r, Toys.box(Vector3(0.25, 0.02, 0.25)), Vector3(-0.375 + cx * 0.25, 0.69, -0.375 + cz * 0.25), Color("e8413b") if (cx + cz) % 2 == 0 else Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for d: Vector3 in [Vector3(-0.375, 0, -0.375), Vector3(0.125, 0, -0.375), Vector3(-0.125, 0, 0.125), Vector3(0.375, 0, 0.375), Vector3(-0.375, 0, 0.375)]:
				P.call(r, Toys.cyl(0.09, 0.09, 0.05, 10), Vector3(d.x, 0.73, d.z), Color("fdfdf4") if d.z < 0 else Color("ffd23a"))
		"chip_stack":   # two stacks of game chips, one taller than the other
			for k in 6:
				if k % 2 == 0:
					paint(r, Toys.cyl(0.26, 0.26, 0.1, 14), Vector3(-0.2, 0.05 + k * 0.1, 0), Color("e8413b"))
				else:
					P.call(r, Toys.cyl(0.26, 0.26, 0.1, 14), Vector3(-0.2, 0.05 + k * 0.1, 0), Color("fdfdf4"))
			for k in 3:
				P.call(r, Toys.cyl(0.26, 0.26, 0.1, 14), Vector3(0.36, 0.05 + k * 0.1, 0.12), [Color("3f7fe0"), Color("fdfdf4"), Color("3fbf5f")][k])
			P.call(r, Toys.cyl(0.26, 0.26, 0.1, 14), Vector3(0.1, 0.05, 0.5), GOLD_C, Vector3.ONE, Vector3.ZERO)
		"card_house":   # a house of cards: two tents below, one on top
			for lvl in 2:
				for t2 in (2 - lvl):
					var bx: float = (-0.36 + t2 * 0.72) if lvl == 0 else 0.0
					var by: float = lvl * 0.82
					for sx in [-1.0, 1.0]:
						var card := Toys.piv(r, Vector3(bx + sx * 0.17, by + 0.4, 0))
						card.rotation.z = sx * 0.4
						P.call(card, Toys.box(Vector3(0.04, 0.84, 0.56)), Vector3.ZERO, Color("fdfdf4"))
						P.call(card, Toys.box(Vector3(0.045, 0.2, 0.2)), Vector3(0, 0.0, 0), Color("e8413b") if (t2 + lvl) % 2 == 0 else Color("23233a"), Vector3.ONE, Vector3(PI / 4, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.9, 0.04, 0.56)), Vector3(0, 0.8, 0), Color("f4f0e0"))   # the card lying across the two tents
		"toy_seesaw":   # a little seesaw: a blue post, a tipped plank with two seats and handles
			P.call(r, Toys.box(Vector3(0.24, 0.42, 0.3)), Vector3(0, 0.21, 0), Color("3f6fd8"))
			var plank := Toys.piv(r, Vector3(0, 0.44, 0))
			plank.rotation.z = 0.3
			paint(plank, Toys.box(Vector3(1.7, 0.08, 0.34)), Vector3.ZERO, Color("ffc21e"))
			for sx in [-1.0, 1.0]:
				P.call(plank, Toys.box(Vector3(0.34, 0.05, 0.36)), Vector3(sx * 0.66, 0.06, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
				P.call(plank, Toys.box(Vector3(0.05, 0.2, 0.24)), Vector3(sx * 0.42, 0.14, 0), Color("3f6fd8"), Vector3.ONE, Vector3.ZERO, false)
		"swing_set":   # a swing set: an A-frame at each end, a bar on top, two seats on their chains
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var leg := Toys.piv(r, Vector3(sx * 0.9, 1.0, sz * 0.3))
					leg.rotation.x = sz * 0.3
					paint(leg, Toys.box(Vector3(0.09, 2.05, 0.09)), Vector3.ZERO, Color("3f6fd8"))
			paint(r, Toys.box(Vector3(1.95, 0.1, 0.1)), Vector3(0, 1.98, 0), Color("3f6fd8"))
			for sx in [-0.42, 0.42]:
				for dx in [-0.16, 0.16]:
					P.call(r, Toys.box(Vector3(0.025, 1.4, 0.025)), Vector3(sx + dx, 1.25, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.42, 0.05, 0.2)), Vector3(sx, 0.54, 0), Color("e8413b") if sx < 0 else Color("ffc21e"))
		"toy_slide":   # a little slide: a ladder up the back, a platform, and a chute down the front
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.07, 1.25, 0.07)), Vector3(-0.62, 0.62, sz * 0.24), Color("3f6fd8"))
				P.call(r, Toys.box(Vector3(0.07, 1.6, 0.07)), Vector3(-0.2, 0.8, sz * 0.24), Color("3f6fd8"))
				P.call(r, Toys.box(Vector3(0.05, 0.3, 0.05)), Vector3(-0.41, 1.5, sz * 0.24), Color("3f6fd8"), Vector3(9, 0.25, 1), Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.05, 0.05, 0.5)), Vector3(-0.64, 0.22 + k * 0.28, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.5, 0.06, 0.52)), Vector3(-0.41, 1.2, 0), WOOD)
			var chute := Toys.piv(r, Vector3(0.38, 0.62, 0))
			chute.rotation.z = -0.78
			paint(chute, Toys.box(Vector3(1.7, 0.06, 0.46)), Vector3.ZERO, Color("ffc21e"))
			for sz in [-1.0, 1.0]:
				paint(chute, Toys.box(Vector3(1.7, 0.16, 0.04)), Vector3(0, 0.08, sz * 0.24), Color("e8413b"))
		"sand_box":   # a sandbox: a wooden frame full of sand, a sand castle, a bucket and a spade
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.1, 0.24, 1.6)), Vector3(sx * 0.75, 0.12, 0), WOOD)
				P.call(r, Toys.box(Vector3(1.6, 0.24, 0.1)), Vector3(0, 0.12, sx * 0.75), WOOD)
			P.call(r, Toys.box(Vector3(1.42, 0.16, 1.42)), Vector3(0, 0.08, 0), Color("f1d78a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.2, 0.26, 0.24, 10), Vector3(-0.3, 0.28, -0.25), Color("e6c56a"))
			P.call(r, Toys.cyl(0.1, 0.14, 0.18, 8), Vector3(-0.3, 0.49, -0.25), Color("e6c56a"))
			P.call(r, Toys.cyl(0.0, 0.05, 0.14, 4), Vector3(-0.3, 0.64, -0.25), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.17, 0.12, 0.24, 10), Vector3(0.35, 0.28, 0.25), Color("3f7fe0"))
			P.call(r, Toys.box(Vector3(0.04, 0.04, 0.4)), Vector3(0.05, 0.19, 0.42), Color("e8413b"), Vector3.ONE, Vector3(0, 0.7, 0), false)
		"spring_horse":   # a spring horse: a fat spring, a little horse on top with a handle
			for k in 4:
				P.call(r, Toys.cyl(0.13, 0.13, 0.05, 10), Vector3(0, 0.06 + k * 0.1, 0), METAL, Vector3.ONE, Vector3.ZERO, k == 0)
			paint(r, Toys.sph(0.3), Vector3(0, 0.64, 0), Color("e8413b"), Vector3(0.7, 0.75, 1.35))
			paint(r, Toys.sph(0.17), Vector3(0, 0.98, 0.38), Color("e8413b"), Vector3(0.8, 1.0, 1.2))
			P.call(r, Toys.box(Vector3(0.14, 0.3, 0.14)), Vector3(0, 0.82, 0.3), Color("e8413b"), Vector3.ONE, Vector3(0.5, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.1, 1.02, 0.5), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.0, 0.04, 0.1, 4), Vector3(sx * 0.08, 1.17, 0.32), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.44, 0.04, 0.04)), Vector3(0, 0.95, 0.2), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.05, 0.1, 0.2)), Vector3(0, 1.12, 0.28), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.06, 0.2, 0.06)), Vector3(0, 0.66, -0.42), Color("ffc21e"), Vector3.ONE, Vector3(-0.6, 0, 0), false)
		"merry_go":   # a merry-go-round: a round deck in pie slices, a post and four curved rails
			paint(r, Toys.cyl(0.85, 0.85, 0.12, 16), Vector3(0, 0.2, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.2, 0.3, 0.14, 10), Vector3(0, 0.07, 0), METAL)
			for k in 4:
				var a := TAU * k / 4.0
				P.call(r, Toys.box(Vector3(0.5, 0.02, 0.5)), Vector3(sin(a) * 0.42, 0.265, cos(a) * 0.42), Color("ffc21e") if k % 2 == 0 else Color("3f6fd8"), Vector3.ONE, Vector3(0, a + PI / 4, 0), false)
				P.call(r, Toys.box(Vector3(0.04, 0.7, 0.04)), Vector3(sin(a) * 0.7, 0.6, cos(a) * 0.7), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.04, 0.04, 0.7)), Vector3(sin(a) * 0.35, 0.94, cos(a) * 0.35), Color("fdfdf4"), Vector3.ONE, Vector3(0, a, 0), false)
			P.call(r, Toys.cyl(0.07, 0.07, 0.8, 8), Vector3(0, 0.62, 0), Color("fdfdf4"))
			P.call(r, Toys.sph(0.1), Vector3(0, 1.04, 0), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, false)
		"rubber_duck":   # a rubber duck: a fat body, a tail, a round head and an orange beak
			paint(r, Toys.sph(0.42), Vector3(0, 0.34, 0), Color("ffd23a"), Vector3(0.9, 0.75, 1.2))
			paint(r, Toys.sph(0.16), Vector3(0, 0.5, -0.46), Color("ffd23a"), Vector3(0.8, 0.8, 1.2))
			paint(r, Toys.sph(0.26), Vector3(0, 0.74, 0.26), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.2, 0.07, 0.2)), Vector3(0, 0.7, 0.52), Color("ff7a2e"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.12, 0.82, 0.46), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.16), Vector3(sx * 0.34, 0.36, -0.02), Color("f2b82a"), Vector3(0.4, 0.8, 1.4), Vector3.ZERO, false)
		"bath_tub":   # a bath tub on four gold feet, full of bubbles, with a tap
			paint(r, Toys.box(Vector3(1.7, 0.6, 0.9)), Vector3(0, 0.5, 0), Color("fdfdf4"))
			paint(r, Toys.box(Vector3(1.84, 0.1, 1.04)), Vector3(0, 0.82, 0), Color("fdfdf4"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.1), Vector3(sx * 0.68, 0.1, sz * 0.32), GOLD_C)
			for b: Vector3 in [Vector3(-0.5, 0.95, 0.1), Vector3(-0.15, 1.02, -0.12), Vector3(0.2, 0.96, 0.14), Vector3(0.5, 1.0, -0.08), Vector3(0.0, 0.92, 0.22), Vector3(-0.36, 0.92, -0.2), Vector3(0.34, 0.9, -0.24)]:
				P.call(r, Toys.sph(0.17), b, Color("dff4ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.07, 0.3, 0.07)), Vector3(0.8, 1.0, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.24, 0.07, 0.07)), Vector3(0.7, 1.14, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
		"soap_bar":   # a bar of soap in a little dish, with two bubbles
			P.call(r, Toys.box(Vector3(0.9, 0.08, 0.6)), Vector3(0, 0.04, 0), Color("bfe8ff"))
			paint(r, Toys.box(Vector3(0.7, 0.22, 0.44)), Vector3(0, 0.19, 0), Color("ff9fd0"))
			P.call(r, Toys.box(Vector3(0.4, 0.02, 0.2)), Vector3(0, 0.305, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.11), Vector3(0.28, 0.42, 0.1), Color("dff4ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.07), Vector3(0.12, 0.52, -0.08), Color("dff4ff"), Vector3.ONE, Vector3.ZERO, false)
		"towel_rack":   # a towel rack: two posts, a bar, and a striped towel hanging over it
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 1.4, 0.08)), Vector3(sx * 0.6, 0.7, 0), WOOD)
				P.call(r, Toys.box(Vector3(0.2, 0.06, 0.5)), Vector3(sx * 0.6, 0.03, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(1.3, 0.06, 0.06)), Vector3(0, 1.34, 0), WOOD)
			for sz in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.8, 0.8 if sz > 0 else 0.5, 0.04)), Vector3(0, 1.36 - (0.4 if sz > 0 else 0.25), sz * 0.06), Color("5ec8ff"))
				for k in 2:
					P.call(r, Toys.box(Vector3(0.82, 0.08, 0.045)), Vector3(0, (0.7 if sz > 0 else 1.2) + k * 0.16, sz * 0.06), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"toy_shower":   # a shower: a tiled tray, a tall pipe, a round head and drops of water
			P.call(r, Toys.box(Vector3(1.0, 0.1, 1.0)), Vector3(0, 0.05, 0), Color("bfe8ff"))
			P.call(r, Toys.box(Vector3(0.08, 2.0, 0.08)), Vector3(0, 1.05, -0.42), Color("c4cede"))
			P.call(r, Toys.box(Vector3(0.08, 0.08, 0.4)), Vector3(0, 2.05, -0.24), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.26, 0.1, 0.12, 12), Vector3(0, 1.96, 0), Color("c4cede"))
			for d: Vector3 in [Vector3(-0.12, 1.6, 0.05), Vector3(0.1, 1.42, -0.06), Vector3(0, 1.18, 0.1), Vector3(-0.1, 0.9, -0.04), Vector3(0.12, 0.66, 0.06), Vector3(-0.04, 0.4, 0)]:
				P.call(r, Toys.sph(0.05), d, Color("5ec8ff"), Vector3(1, 1.6, 1), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.07, 0.07, 0.05, 8), Vector3(sx * 0.14, 1.0, -0.38), Color("e8413b") if sx < 0 else Color("3f7fe0"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"shampoo":   # a shampoo bottle: a fat bottle, a white label, a cap and a pump
			paint(r, Toys.cyl(0.26, 0.3, 0.8, 12), Vector3(0, 0.4, 0), Color("5edc8a"))
			P.call(r, Toys.cyl(0.29, 0.31, 0.3, 12), Vector3(0, 0.42, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.12, 0.24, 0.14, 10), Vector3(0, 0.87, 0), Color("5edc8a"))
			P.call(r, Toys.cyl(0.08, 0.08, 0.2, 8), Vector3(0, 1.03, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.1, 0.06, 0.3)), Vector3(0, 1.15, 0.08), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.07), Vector3(0, 0.44, 0.3), Color("ff9fd0"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
		"toy_punchbox":   # a little punch box: a striped box with a boxing glove on a short spring
			paint(r, Toys.box(Vector3(0.8, 0.8, 0.7)), Vector3(0, 0.4, -0.2), Color("3f6fd8"))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.82, 0.1, 0.72)), Vector3(0, 0.18 + k * 0.24, -0.2), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.16, 0.16, 0.5)), Vector3(0, 0.5, 0.36), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.3), Vector3(0, 0.5, 0.72), Color("e8413b"), Vector3(1, 1, 1.1))
			P.call(r, Toys.sph(0.12), Vector3(0.26, 0.48, 0.68), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.22, 0.22, 0.14, 10), Vector3(0, 0.5, 0.42), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"funny_mirror":   # a funny mirror: a wavy sheet of glass in a fat frame on two feet
			paint(r, Toys.box(Vector3(1.0, 1.9, 0.12)), Vector3(0, 1.0, 0), Color("ffc21e"))
			P.call(r, Toys.box(Vector3(0.8, 1.66, 0.14)), Vector3(0, 1.0, 0), Color("bfe8ff"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.5 - k * 0.1, 0.05, 0.15)), Vector3(-0.08 + k * 0.08, 0.6 + k * 0.4, 0), Color("fdfdff"), Vector3.ONE, Vector3(0, 0, 0.5), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.16, 0.1, 0.6)), Vector3(sx * 0.4, 0.05, 0), DWOOD)
			P.call(r, Toys.sph(0.12), Vector3(0, 2.0, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"ball_pit":   # a ball pit: a round soft rim full of coloured balls
			paint(r, Toys.cyl(0.9, 0.9, 0.4, 16), Vector3(0, 0.2, 0), Color("3f6fd8"))
			P.call(r, Toys.cyl(0.78, 0.78, 0.42, 16), Vector3(0, 0.2, 0), Color("2a4a9a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 14:
				var a := k * 2.4
				var rr := 0.12 + 0.55 * fposmod(k * 0.37, 1.0)
				P.call(r, Toys.sph(0.15), Vector3(cos(a) * rr, 0.42 + 0.05 * (k % 3), sin(a) * rr), [Color("e8413b"), Color("ffd23a"), Color("3fbf5f"), Color("5ec8ff"), Color("ff9fd0")][k % 5], Vector3.ONE, Vector3.ZERO, false)
		"jack_box":   # a jack-in-the-box: a box with a crank, a spring, and a smiling head in a pointed hat
			paint(r, Toys.box(Vector3(0.8, 0.7, 0.8)), Vector3(0, 0.35, 0), Color("3fbf5f"))
			P.call(r, Toys.box(Vector3(0.82, 0.1, 0.82)), Vector3(0, 0.35, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.8, 0.05, 0.8)), Vector3(0, 0.95, -0.42), Color("3fbf5f"), Vector3.ONE, Vector3(-1.2, 0, 0))   # the lid, flipped open
			P.call(r, Toys.cyl(0.04, 0.04, 0.3, 6), Vector3(0.52, 0.4, 0), METAL, Vector3.ONE, Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.sph(0.07), Vector3(0.68, 0.4, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.cyl(0.14, 0.14, 0.05, 10), Vector3(0, 0.76 + k * 0.1, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.26), Vector3(0, 1.26, 0), Color("ffe9c8"))
			P.call(r, Toys.cyl(0.0, 0.2, 0.36, 10), Vector3(0, 1.62, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.06), Vector3(0, 1.82, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(0, 1.24, 0.26), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)   # a red nose
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.1, 1.32, 0.23), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		"mini_tent":   # a striped tent: a round wall, a pointed roof in two colours, a flag
			paint(r, Toys.cyl(0.8, 0.8, 0.8, 12), Vector3(0, 0.4, 0), Color("e8413b"))
			for k in 6:
				var a2 := k * TAU / 6.0
				P.call(r, Toys.box(Vector3(0.28, 0.8, 0.04)), Vector3(sin(a2) * 0.79, 0.4, cos(a2) * 0.79), Color("fdfdf4"), Vector3.ONE, Vector3(0, a2, 0), false)
			P.call(r, Toys.box(Vector3(0.4, 0.6, 0.05)), Vector3(0, 0.3, 0.8), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)   # the way in
			paint(r, Toys.cyl(0.0, 0.95, 0.8, 12), Vector3(0, 1.2, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.96, 0.96, 0.08, 12), Vector3(0, 0.82, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.03, 0.3, 0.03)), Vector3(0, 1.72, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.24, 0.14, 0.02)), Vector3(0.12, 1.8, 0), Color("3f6fd8"), Vector3.ONE, Vector3.ZERO, false)
		"juggle_pins":   # three juggling pins and two balls
			for k in 3:
				var pin := Toys.piv(r, Vector3(-0.4 + k * 0.4, 0, 0.1 * (k % 2)))
				pin.rotation.z = [0.0, 0.0, -1.35][k]
				pin.position.y = [0.0, 0.0, 0.14][k]
				P.call(pin, Toys.cyl(0.05, 0.12, 0.4, 10), Vector3(0, 0.2, 0), Color("fdfdf4"))
				P.call(pin, Toys.sph(0.14), Vector3(0, 0.46, 0), [Color("e8413b"), Color("3f6fd8"), Color("ffd23a")][k], Vector3(1, 1.3, 1))
				P.call(pin, Toys.cyl(0.04, 0.06, 0.24, 8), Vector3(0, 0.72, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(pin, Toys.sph(0.05), Vector3(0, 0.85, 0), [Color("e8413b"), Color("3f6fd8"), Color("ffd23a")][k], Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.12), Vector3(-0.2, 0.12, 0.45), Color("3fbf5f"))
			P.call(r, Toys.sph(0.12), Vector3(0.25, 0.12, -0.35), Color("ff9fd0"))
		"mini_gong":   # a little gong: a golden disc hanging in a red frame
			for sx in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.12, 1.5, 0.12)), Vector3(sx * 0.6, 0.75, 0), Color("d8332e"))
				P.call(r, Toys.box(Vector3(0.28, 0.08, 0.4)), Vector3(sx * 0.6, 0.04, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(1.6, 0.14, 0.18)), Vector3(0, 1.52, 0), Color("d8332e"))
			P.call(r, Toys.cyl(0.45, 0.45, 0.08, 16), Vector3(0, 0.82, 0), Color("ffc21e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.16, 0.16, 0.12, 12), Vector3(0, 0.82, 0), Color("ffe36a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.03, 0.26, 0.03)), Vector3(sx * 0.25, 1.36, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"garden_gate":   # a red garden gate: two posts, two beams, a dark roof beam
			for sx in [-1.0, 1.0]:
				paint(r, Toys.cyl(0.11, 0.13, 2.1, 10), Vector3(sx * 0.8, 1.05, 0), Color("d8332e"))
				P.call(r, Toys.cyl(0.17, 0.17, 0.12, 10), Vector3(sx * 0.8, 0.06, 0), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(2.0, 0.14, 0.16)), Vector3(0, 1.62, 0), Color("d8332e"))
			paint(r, Toys.box(Vector3(2.4, 0.16, 0.22)), Vector3(0, 2.14, 0), Color("d8332e"))
			P.call(r, Toys.box(Vector3(2.7, 0.1, 0.3)), Vector3(0, 2.28, 0), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.14, 0.4, 0.1)), Vector3(0, 1.88, 0), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, false)
		"cherry_tree":   # a little cherry tree: a bent trunk under pink puffs
			P.call(r, Toys.cyl(0.1, 0.16, 1.0, 8), Vector3(0, 0.5, 0), DWOOD, Vector3.ONE, Vector3(0, 0, 0.12))
			P.call(r, Toys.cyl(0.06, 0.09, 0.6, 8), Vector3(0.22, 1.15, 0), DWOOD, Vector3.ONE, Vector3(0, 0, -0.7), false)
			for k in 6:
				var a3 := k * TAU / 6.0
				P.call(r, Toys.sph(0.42), Vector3(cos(a3) * 0.45 - 0.05, 1.55 + 0.12 * (k % 2), sin(a3) * 0.45), Color("ffb0d0") if k % 3 != 0 else Color("ffd6e6"))
			P.call(r, Toys.sph(0.5), Vector3(-0.05, 1.85, 0), Color("ff9fc6"))
			for k in 4:
				P.call(r, Toys.sph(0.05), Vector3(-0.5 + k * 0.33, 0.03, 0.3 - 0.2 * (k % 2)), Color("ffb0d0"), Vector3(1, 0.3, 1), Vector3.ZERO, false)
		"stone_lantern":   # a stone lantern: a foot, a post, a glowing box under a wide cap
			P.call(r, Toys.cyl(0.32, 0.38, 0.16, 6), Vector3(0, 0.08, 0), Color("8a90a0"))
			P.call(r, Toys.cyl(0.12, 0.14, 0.6, 6), Vector3(0, 0.46, 0), Color("9aa0b0"))
			P.call(r, Toys.cyl(0.3, 0.2, 0.1, 6), Vector3(0, 0.8, 0), Color("8a90a0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.34, 0.3, 0.34)), Vector3(0, 1.0, 0), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, false, 1.2)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.06, 0.32, 0.06)), Vector3([-0.17, 0.17, -0.17, 0.17][k], 1.0, [-0.17, -0.17, 0.17, 0.17][k]), Color("8a90a0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.08, 0.46, 0.22, 6), Vector3(0, 1.26, 0), Color("6a7080"))
			P.call(r, Toys.sph(0.08), Vector3(0, 1.4, 0), Color("6a7080"), Vector3.ONE, Vector3.ZERO, false)
		"bamboo_pot":   # bamboo in a pot: three ringed green stalks with leaves
			paint(r, Toys.cyl(0.36, 0.28, 0.4, 12), Vector3(0, 0.2, 0), Color("3f6fd8"))
			P.call(r, Toys.cyl(0.3, 0.3, 0.04, 12), Vector3(0, 0.4, 0), Color("5a3a20"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				var bx: float = [-0.12, 0.1, 0.02][k]
				var bz: float = [0.0, 0.08, -0.12][k]
				var bh: float = [1.3, 1.0, 0.75][k]
				P.call(r, Toys.cyl(0.05, 0.05, bh, 8), Vector3(bx, 0.4 + bh * 0.5, bz), Color("5fbf4f"))
				for j in int(bh / 0.3):
					P.call(r, Toys.cyl(0.06, 0.06, 0.03, 8), Vector3(bx, 0.6 + j * 0.3, bz), Color("3f8f3a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.3, 0.02, 0.1)), Vector3(bx + 0.14, 0.4 + bh, bz), Color("7fdc5a"), Vector3.ONE, Vector3(0, k * 1.3, 0.5), false)
				P.call(r, Toys.box(Vector3(0.26, 0.02, 0.1)), Vector3(bx - 0.12, 0.3 + bh, bz), Color("7fdc5a"), Vector3.ONE, Vector3(0, k * 1.3, -0.5), false)
		"ninja_dummy":   # a training dummy: a straw body on a post, with a headband and two stick arms
			P.call(r, Toys.cyl(0.3, 0.3, 0.1, 12), Vector3(0, 0.05, 0), DWOOD)
			P.call(r, Toys.cyl(0.06, 0.06, 0.5, 8), Vector3(0, 0.3, 0), WOOD, Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.26, 0.3, 0.7, 12), Vector3(0, 0.85, 0), Color("e8c878"))
			P.call(r, Toys.cyl(0.31, 0.31, 0.08, 12), Vector3(0, 0.75, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.05, 0.05, 1.1, 8), Vector3(0, 0.98, 0), WOOD, Vector3.ONE, Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.sph(0.24), Vector3(0, 1.42, 0), Color("e8c878"))
			P.call(r, Toys.cyl(0.245, 0.245, 0.09, 12), Vector3(0, 1.48, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.07, 0.06, 0.3)), Vector3(0.05, 1.48, -0.36), Color("e8413b"), Vector3.ONE, Vector3(0.3, 0.2, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.07, 0.02, 0.02)), Vector3(sx * 0.09, 1.4, 0.22), Color("1e2a44"), Vector3.ONE, Vector3(0, 0, sx * 0.4), false)
		"desk_fan":   # a big fan: a foot, a post, a round cage with four blades
			P.call(r, Toys.box(Vector3(0.8, 0.16, 0.6)), Vector3(0, 0.08, 0), Color("3a3f4f"))
			paint(r, Toys.box(Vector3(0.18, 0.7, 0.18)), Vector3(0, 0.5, -0.05), Color("3f6fd8"))
			paint(r, Toys.cyl(0.62, 0.62, 0.18, 18), Vector3(0, 1.05, 0), Color("3f6fd8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.54, 0.54, 0.2, 18), Vector3(0, 1.05, 0), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.2, 0.46, 0.03)), Vector3(sin(k * PI / 2) * 0.27, 1.05 + cos(k * PI / 2) * 0.27, 0.12), Color("dff4ff"), Vector3.ONE, Vector3(0, 0.3, -k * PI / 2), false)
			P.call(r, Toys.sph(0.1), Vector3(0, 1.05, 0.14), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"toy_windmill":   # a windmill: a white tower, a red roof, four sails
			paint(r, Toys.cyl(0.4, 0.55, 1.6, 8), Vector3(0, 0.8, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.3, 0.5, 0.05)), Vector3(0, 0.25, 0.5), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.55, 0.6, 8), Vector3(0, 1.9, 0), Color("e8413b"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.2, 0.9, 0.03)), Vector3(sin(k * PI / 2 + 0.4) * 0.5, 1.6 + cos(k * PI / 2 + 0.4) * 0.5, 0.48), WOOD, Vector3.ONE, Vector3(0, 0, -(k * PI / 2 + 0.4)), false)
			P.call(r, Toys.sph(0.08), Vector3(0, 1.6, 0.5), DWOOD, Vector3.ONE, Vector3.ZERO, false)
		"kite_stand":   # a kite on a stick: a coloured diamond with a tail of bows
			P.call(r, Toys.cyl(0.04, 0.05, 1.6, 6), Vector3(0, 0.8, 0), WOOD)
			P.call(r, Toys.cyl(0.2, 0.22, 0.1, 10), Vector3(0, 0.05, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(0.6, 0.6, 0.04)), Vector3(0, 1.9, 0.05), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 4))
			P.call(r, Toys.box(Vector3(0.82, 0.03, 0.05)), Vector3(0, 1.9, 0.08), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.03, 0.82, 0.05)), Vector3(0, 1.9, 0.08), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.16, 0.08, 0.03)), Vector3(0.06 * (1 if k % 2 == 0 else -1), 1.38 - k * 0.18, 0.1), [Color("ffd23a"), Color("3f6fd8"), Color("3fbf5f")][k], Vector3.ONE, Vector3.ZERO, false)
		"pinwheel_pot":   # three pinwheels in a little pot
			P.call(r, Toys.cyl(0.26, 0.2, 0.3, 10), Vector3(0, 0.15, 0), Color("c8733a"))
			for k in 3:
				var px: float = [-0.14, 0.14, 0.0][k]
				var pz: float = [0.0, 0.04, -0.12][k]
				var ph: float = [0.8, 0.65, 0.95][k]
				P.call(r, Toys.cyl(0.02, 0.02, ph, 6), Vector3(px, 0.3 + ph * 0.5, pz), Color("3fbf5f"), Vector3.ONE, Vector3.ZERO, false)
				for j in 4:
					P.call(r, Toys.box(Vector3(0.1, 0.18, 0.02)), Vector3(px + sin(j * PI / 2 + k) * 0.09, 0.3 + ph + cos(j * PI / 2 + k) * 0.09, pz + 0.03), [Color("e8413b"), Color("ffd23a"), Color("3f6fd8"), Color("ff9fd0")][j], Vector3.ONE, Vector3(0, 0, -(j * PI / 2 + k)), false)
		"hay_stack":   # two round hay bales and a little one on top
			for k in 2:
				P.call(r, Toys.cyl(0.35, 0.35, 0.6, 14), Vector3(-0.32 + k * 0.64, 0.35, 0), Color("e8c860"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.36, 0.36, 0.06, 14), Vector3(-0.32 + k * 0.64, 0.35, 0.2), Color("c8a040"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.5, 0.3, 0.4)), Vector3(0, 0.85, 0), Color("f0d070"))
			P.call(r, Toys.box(Vector3(0.52, 0.04, 0.42)), Vector3(0, 0.85, 0), Color("a0622a"), Vector3.ONE, Vector3.ZERO, false)
		"weather_vane":   # a weather vane: a tall post, N-E-S-W arms and a little rooster arrow
			P.call(r, Toys.cyl(0.04, 0.05, 2.0, 6), Vector3(0, 1.0, 0), METAL)
			P.call(r, Toys.cyl(0.18, 0.22, 0.1, 10), Vector3(0, 0.05, 0), DWOOD, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.7, 0.03, 0.03)), Vector3(0, 1.6, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.03, 0.03, 0.7)), Vector3(0, 1.6, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.sph(0.05), Vector3([0.36, -0.36, 0, 0][k], 1.6, [0, 0, 0.36, -0.36][k]), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.7, 0.04, 0.03)), Vector3(0, 1.95, 0), GOLD_C, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.1, 0.16, 4), Vector3(0.38, 1.95, 0), GOLD_C, Vector3.ONE, Vector3(0, 0, -PI / 2), false)
			P.call(r, Toys.sph(0.14), Vector3(-0.2, 2.1, 0), GOLD_C, Vector3(1.2, 1, 0.4))
			P.call(r, Toys.box(Vector3(0.1, 0.18, 0.03)), Vector3(-0.35, 2.12, 0), GOLD_C, Vector3.ONE, Vector3(0, 0, 0.5), false)
		"junk_magnet":   # a big horseshoe magnet on a post, with silver tips and little sparks
			P.call(r, Toys.cyl(0.4, 0.45, 0.14, 12), Vector3(0, 0.07, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.08, 0.1, 0.7, 8), Vector3(0, 0.45, 0), METAL)
			paint(r, Toys.box(Vector3(0.9, 0.24, 0.28)), Vector3(0, 0.85, 0), Color("e8413b"))
			for sx in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.24, 0.6, 0.28)), Vector3(sx * 0.33, 1.22, 0), Color("e8413b"))
				P.call(r, Toys.box(Vector3(0.26, 0.18, 0.3)), Vector3(sx * 0.33, 1.6, 0), Color("dfe6f4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.03, 0.14, 0.03)), Vector3(sx * 0.33, 1.78, 0), Color("ffe36a"), Vector3.ONE, Vector3(0, 0, sx * 0.4), false, 1.2)
		"tyre_swing":   # a tyre swing hanging from a wooden frame
			for sx in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.12, 2.3, 0.12)), Vector3(sx * 0.65, 1.15, 0), DWOOD)
			paint(r, Toys.box(Vector3(1.5, 0.14, 0.16)), Vector3(0, 2.3, 0), DWOOD)
			P.call(r, Toys.box(Vector3(0.02, 1.0, 0.02)), Vector3(0, 1.75, 0), Color("c8a060"), Vector3.ONE, Vector3.ZERO, false)
			var ty := TorusMesh.new()
			ty.inner_radius = 0.16
			ty.outer_radius = 0.36
			ty.rings = 16
			ty.ring_segments = 8
			P.call(r, ty, Vector3(0, 1.08, 0), Color("2b2b33"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"oil_drum":   # an oil drum with two rings and a drip
			paint(r, Toys.cyl(0.34, 0.34, 0.95, 14), Vector3(0, 0.48, 0), Color("3f6fd8"))
			for k in 2:
				P.call(r, Toys.cyl(0.355, 0.355, 0.05, 14), Vector3(0, 0.28 + k * 0.42, 0), Color("2a3a6a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.06, 0.06, 0.04, 8), Vector3(0.15, 0.97, 0.1), Color("6a7080"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.18, 0.18, 0.01, 10), Vector3(0.35, 0.01, 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"junk_robot":   # a little robot made of junk: a can body, a box head, spring arms, bolt eyes
			P.call(r, Toys.box(Vector3(0.18, 0.4, 0.18)), Vector3(-0.15, 0.2, 0), METAL)
			P.call(r, Toys.box(Vector3(0.18, 0.4, 0.18)), Vector3(0.15, 0.2, 0), METAL)
			paint(r, Toys.cyl(0.32, 0.32, 0.6, 12), Vector3(0, 0.7, 0), Color("c8733a"))
			P.call(r, Toys.cyl(0.33, 0.33, 0.04, 12), Vector3(0, 0.88, 0), Color("8a90a0"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(0.5, 0.4, 0.42)), Vector3(0, 1.22, 0), Color("8a90a0"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.07, 0.07, 0.04, 10), Vector3(sx * 0.12, 1.26, 0.22), Color("ffe36a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 1.0)
				for k in 4:
					P.call(r, Toys.cyl(0.07, 0.07, 0.04, 8), Vector3(sx * (0.38 + k * 0.08), 0.8 - k * 0.05, 0), Color("c4cede"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.box(Vector3(0.2, 0.04, 0.02)), Vector3(0, 1.1, 0.22), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.02, 0.02, 0.3, 6), Vector3(0.1, 1.55, 0), METAL, Vector3.ONE, Vector3(0, 0, -0.3), false)
			P.call(r, Toys.sph(0.05), Vector3(0.15, 1.7, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"scrap_pile":   # a little heap of scrap: plates, a wheel, a pipe
			P.call(r, Toys.box(Vector3(0.7, 0.3, 0.6)), Vector3(0, 0.15, 0), Color("8a90a0"), Vector3.ONE, Vector3(0, 0.3, 0))
			P.call(r, Toys.box(Vector3(0.5, 0.22, 0.4)), Vector3(0.1, 0.4, -0.05), Color("c8733a"), Vector3.ONE, Vector3(0.2, 0.8, 0.1))
			P.call(r, Toys.cyl(0.06, 0.06, 0.8, 8), Vector3(-0.1, 0.55, 0.1), Color("6a7080"), Vector3.ONE, Vector3(0.3, 0, 1.1))
			var wh := TorusMesh.new()
			wh.inner_radius = 0.1
			wh.outer_radius = 0.22
			wh.rings = 12
			wh.ring_segments = 6
			P.call(r, wh, Vector3(0.3, 0.55, 0.2), Color("2b2b33"), Vector3.ONE, Vector3(1.2, 0, 0.3))
		"old_sign":   # a crooked old sign on a post: JUNK
			P.call(r, Toys.box(Vector3(0.1, 1.5, 0.1)), Vector3(0, 0.75, 0), DWOOD)
			P.call(r, Toys.box(Vector3(1.0, 0.45, 0.06)), Vector3(0, 1.45, 0.06), Color("e8c860"), Vector3.ONE, Vector3(0, 0, 0.08))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.12, 0.24, 0.02)), Vector3(-0.3 + k * 0.2, 1.45 + 0.016 * (k - 1.5), 0.1), Color("23233a"), Vector3.ONE, Vector3(0, 0, 0.08), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.42, 1.45 + sx * 0.03, 0.1), METAL, Vector3.ONE, Vector3.ZERO, false)
		"toy_tractor":   # a little red tractor: big back wheels, small front ones, a cab and a chimney
			paint(r, Toys.box(Vector3(0.6, 0.35, 1.1)), Vector3(0, 0.5, 0.05), Color("e8413b"))
			paint(r, Toys.box(Vector3(0.62, 0.55, 0.45)), Vector3(0, 0.95, -0.25), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.5, 0.3, 0.02)), Vector3(0, 1.02, -0.02), Color("9fe0ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.7, 0.06, 0.55)), Vector3(0, 1.25, -0.25), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.05, 0.05, 0.35, 8), Vector3(0.15, 0.85, 0.4), METAL, Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.38, 0.38, 0.18, 14), Vector3(sx * 0.4, 0.38, -0.3), Color("2b2b33"), Vector3.ONE, Vector3(0, 0, PI / 2))
				P.call(r, Toys.cyl(0.16, 0.16, 0.2, 10), Vector3(sx * 0.4, 0.38, -0.3), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
				P.call(r, Toys.cyl(0.2, 0.2, 0.14, 12), Vector3(sx * 0.36, 0.2, 0.45), Color("2b2b33"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"chicken_coop":   # a little wooden hen house on legs, with a ramp and a white hen peeking out
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.08, 0.4, 0.08)), Vector3(sx * 0.4, 0.2, sz * 0.3), DWOOD)
			paint(r, Toys.box(Vector3(0.95, 0.65, 0.75)), Vector3(0, 0.72, 0), Color("c8733a"))
			P.call(r, Toys.box(Vector3(1.05, 0.08, 0.5)), Vector3(0, 1.17, -0.2), Color("e8413b"), Vector3.ONE, Vector3(0.5, 0, 0))
			P.call(r, Toys.box(Vector3(1.05, 0.08, 0.5)), Vector3(0, 1.17, 0.2), Color("e8413b"), Vector3.ONE, Vector3(-0.5, 0, 0))
			P.call(r, Toys.box(Vector3(0.32, 0.36, 0.02)), Vector3(0, 0.66, 0.38), Color("3a2a20"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.3, 0.04, 0.6)), Vector3(0, 0.25, 0.62), WOOD, Vector3.ONE, Vector3(-0.6, 0, 0))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.66, 0.42), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.06, 0.08, 0.04)), Vector3(0, 0.8, 0.45), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.06, 0.04, 0.08)), Vector3(0, 0.66, 0.57), Color("ffb020"), Vector3.ONE, Vector3.ZERO, false)
		"watering_can":   # a green watering can with a long spout and a handle
			paint(r, Toys.cyl(0.26, 0.28, 0.5, 14), Vector3(0, 0.25, 0), Color("3cb85a"))
			P.call(r, Toys.cyl(0.04, 0.05, 0.55, 8), Vector3(0, 0.42, 0.38), Color("3cb85a"), Vector3.ONE, Vector3(1.0, 0, 0))
			P.call(r, Toys.cyl(0.08, 0.05, 0.06, 10), Vector3(0, 0.6, 0.6), Color("ffd23a"), Vector3.ONE, Vector3(1.0, 0, 0), false)
			for sz in [-0.18, 0.08]:
				P.call(r, Toys.box(Vector3(0.06, 0.24, 0.06)), Vector3(0, 0.6, sz), Color("2a8a44"))
			P.call(r, Toys.box(Vector3(0.06, 0.06, 0.32)), Vector3(0, 0.72, -0.05), Color("2a8a44"))
		"milk_churn":   # a shiny milk churn with a lid and two handles
			paint(r, Toys.cyl(0.26, 0.3, 0.6, 14), Vector3(0, 0.3, 0), Color("dfe6f4"))
			P.call(r, Toys.cyl(0.14, 0.26, 0.2, 14), Vector3(0, 0.7, 0), Color("dfe6f4"))
			P.call(r, Toys.cyl(0.15, 0.15, 0.12, 12), Vector3(0, 0.86, 0), Color("c4cede"))
			P.call(r, Toys.cyl(0.18, 0.18, 0.04, 12), Vector3(0, 0.94, 0), Color("3f7fd9"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.16, 0.05)), Vector3(sx * 0.29, 0.7, 0), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.27, 0.27, 0.06, 14), Vector3(0, 0.35, 0), Color("3f7fd9"), Vector3.ONE, Vector3.ZERO, false)
		"sunflower_pot":   # three tall sunflowers in a clay pot
			P.call(r, Toys.cyl(0.32, 0.24, 0.4, 12), Vector3(0, 0.2, 0), Color("c8733a"))
			P.call(r, Toys.cyl(0.29, 0.29, 0.04, 12), Vector3(0, 0.39, 0), Color("5a3a22"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				var at := Vector3([-0.2, 0.2, 0.0][k], 0, [0.06, 0.06, -0.1][k])
				var hh: float = [1.0, 0.8, 1.2][k]
				P.call(r, Toys.cyl(0.03, 0.03, hh, 6), at + Vector3(0, 0.4 + hh * 0.5, 0), Color("3cb85a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.2, 0.2, 0.04, 14), at + Vector3(0, 0.42 + hh, 0.03), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.09, 0.09, 0.06, 10), at + Vector3(0, 0.42 + hh, 0.06), Color("6e4527"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"farm_gate":   # a white farm gate with a cross brace, between two posts
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.14, 1.2, 0.14)), Vector3(sx * 0.75, 0.6, 0), DWOOD)
			for k in 3:
				P.call(r, Toys.box(Vector3(1.36, 0.1, 0.06)), Vector3(0, 0.3 + k * 0.32, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(1.5, 0.09, 0.05)), Vector3(0, 0.62, 0.03), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, 0.42))
		"toy_cauldron":   # a round black cauldron on three little legs, full of bubbling green potion
			for k in 3:
				var a := k * TAU / 3.0
				P.call(r, Toys.cyl(0.05, 0.05, 0.2, 6), Vector3(cos(a) * 0.3, 0.1, sin(a) * 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.sph(0.45), Vector3(0, 0.55, 0), Color("2b2b33"), Vector3(1.0, 0.8, 1.0))
			P.call(r, Toys.cyl(0.4, 0.4, 0.06, 16), Vector3(0, 0.86, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.34, 0.34, 0.04, 16), Vector3(0, 0.88, 0), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false, 0.6)
			for k in 3:
				P.call(r, Toys.sph(0.07 + 0.02 * k), Vector3(-0.12 + k * 0.12, 0.93 + 0.03 * k, 0.05 - 0.05 * k), Color("9cff9a"), Vector3.ONE, Vector3.ZERO, false, 0.6)
		"frog_statue":   # a happy green frog sitting on a lily pad
			P.call(r, Toys.cyl(0.5, 0.5, 0.06, 16), Vector3(0, 0.03, 0), Color("3cb85a"))
			paint(r, Toys.sph(0.36), Vector3(0, 0.4, 0), Color("6ab04a"), Vector3(1.0, 0.85, 0.95))
			for sx in [-1.0, 1.0]:
				paint(r, Toys.sph(0.14), Vector3(sx * 0.17, 0.74, 0.12), Color("6ab04a"))
				P.call(r, Toys.sph(0.09), Vector3(sx * 0.17, 0.78, 0.22), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.045), Vector3(sx * 0.17, 0.79, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.12), Vector3(sx * 0.28, 0.12, 0.25), Color("6ab04a"), Vector3(1.0, 0.5, 1.3))
			P.call(r, Toys.box(Vector3(0.3, 0.04, 0.02)), Vector3(0, 0.48, 0.34), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.12), Vector3(0, 0.3, 0.27), Color("e8f0b0"), Vector3(1.4, 1.0, 0.6), Vector3.ZERO, false)
		"crystal_ball":   # a glowing purple crystal ball on a gold stand
			P.call(r, Toys.cyl(0.3, 0.38, 0.12, 8), Vector3(0, 0.06, 0), Color("5a3aa0"))
			P.call(r, Toys.cyl(0.14, 0.2, 0.45, 8), Vector3(0, 0.35, 0), GOLD_C)
			paint(r, Toys.cyl(0.26, 0.16, 0.1, 8), Vector3(0, 0.62, 0), GOLD_C)
			P.call(r, Toys.sph(0.34), Vector3(0, 0.95, 0), Color("b48cff"), Vector3.ONE, Vector3.ZERO, true, 0.5)
			for k in 3:
				var a := k * TAU / 3.0
				P.call(r, Toys.sph(0.05), Vector3(cos(a) * 0.2, 0.95 + 0.1 * (k - 1), sin(a) * 0.2 + 0.1), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false, 1.0)
		"wizard_hat":   # a tall pointy wizard hat with gold stars, on a little stand
			P.call(r, Toys.cyl(0.04, 0.04, 0.6, 6), Vector3(0, 0.3, 0), DWOOD)
			P.call(r, Toys.cyl(0.25, 0.3, 0.06, 10), Vector3(0, 0.03, 0), DWOOD)
			paint(r, Toys.cyl(0.5, 0.5, 0.05, 18), Vector3(0, 0.62, 0), Color("5a3aa0"))
			paint(r, Toys.cyl(0.02, 0.32, 0.9, 14), Vector3(0, 1.08, -0.04), Color("5a3aa0"), Vector3.ONE, Vector3(-0.12, 0, 0))
			for k in 3:
				P.call(r, Toys.sph(0.05), Vector3(0.14 * cos(k * 2.1), 0.85 + k * 0.17, 0.26 - k * 0.08), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"spell_book":   # a big open spell book on a stand, with a glowing star on one page
			P.call(r, Toys.cyl(0.06, 0.08, 0.75, 8), Vector3(0, 0.38, 0), DWOOD)
			P.call(r, Toys.cyl(0.25, 0.3, 0.06, 10), Vector3(0, 0.03, 0), DWOOD)
			P.call(r, Toys.box(Vector3(0.7, 0.05, 0.45)), Vector3(0, 0.8, 0), Color("8a3a3a"), Vector3.ONE, Vector3(0.5, 0, 0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.31, 0.03, 0.4)), Vector3(sx * 0.16, 0.85, 0.02), Color("f8f0d8"), Vector3.ONE, Vector3(0.5, 0, sx * -0.12))
			P.call(r, Toys.sph(0.05), Vector3(0.17, 0.93, 0.0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 1.0)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.2, 0.01, 0.02)), Vector3(-0.16, 0.89 - k * 0.04, 0.08 - k * 0.07), Color("5a3aa0"), Vector3.ONE, Vector3(0.5, 0, 0), false)
		"star_lamp":   # a curly lamp post with a glowing star on top
			P.call(r, Toys.cyl(0.25, 0.3, 0.08, 10), Vector3(0, 0.04, 0), METAL)
			P.call(r, Toys.cyl(0.05, 0.06, 1.3, 8), Vector3(0, 0.7, 0), Color("5a3aa0"))
			P.call(r, Toys.box(Vector3(0.3, 0.3, 0.08)), Vector3(0, 1.55, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 4), true, 1.2)
			P.call(r, Toys.box(Vector3(0.3, 0.3, 0.08)), Vector3(0, 1.55, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 1.2)
		"toy_elephant":   # a chubby grey toy elephant with big ears and a curly trunk
			paint(r, Toys.sph(0.42), Vector3(0, 0.62, -0.05), Color("9aa3b5"), Vector3(1.0, 0.9, 1.2))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.11, 0.12, 0.35, 10), Vector3(sx * 0.22, 0.18, sz * 0.25 - 0.05), Color("8a93a5"))
				paint(r, Toys.sph(0.26), Vector3(sx * 0.32, 0.92, 0.28), Color("9aa3b5"), Vector3(0.3, 1.0, 0.9))
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.12, 0.98, 0.5), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.sph(0.26), Vector3(0, 0.9, 0.36), Color("9aa3b5"))
			for k in 4:
				P.call(r, Toys.sph(0.09 - k * 0.012), Vector3(0, 0.75 - k * 0.12, 0.55 + k * 0.04), Color("9aa3b5"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.04, 0.16, 0.04)), Vector3(0.12, 0.72, 0.56), Color("fdfdf4"), Vector3.ONE, Vector3(0.6, 0, 0), false)
		"bongo_drum":   # two bongo drums joined together, one big and one little
			for k in 2:
				var x := -0.2 + k * 0.42
				var rr: float = [0.26, 0.2][k]
				paint(r, Toys.cyl(rr, rr * 0.85, 0.6 - k * 0.1, 12), Vector3(x, 0.3 - k * 0.05, 0), Color("e8a030"))
				P.call(r, Toys.cyl(rr + 0.01, rr + 0.01, 0.04, 12), Vector3(x, 0.61 - k * 0.1, 0), Color("f4e6c8"))
				P.call(r, Toys.cyl(rr + 0.03, rr + 0.03, 0.06, 12), Vector3(x, 0.55 - k * 0.1, 0), Color("6e4527"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.2, 0.12, 0.12)), Vector3(0.0, 0.35, 0), Color("6e4527"))
		"toy_giraffe":   # a tall spotty toy giraffe with a long neck and little horns
			paint(r, Toys.box(Vector3(0.36, 0.3, 0.6)), Vector3(0, 0.62, 0), Color("f0c050"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.05, 0.05, 0.5, 8), Vector3(sx * 0.12, 0.25, sz * 0.22), Color("f0c050"))
			paint(r, Toys.box(Vector3(0.14, 0.85, 0.14)), Vector3(0, 1.15, 0.25), Color("f0c050"), Vector3.ONE, Vector3(0.25, 0, 0))
			paint(r, Toys.box(Vector3(0.18, 0.18, 0.3)), Vector3(0, 1.6, 0.42), Color("f0c050"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.02, 0.02, 0.12, 6), Vector3(sx * 0.05, 1.75, 0.36), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.05, 1.82, 0.36), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.07, 1.64, 0.53), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 6:
				P.call(r, Toys.box(Vector3(0.1, 0.1, 0.02)), Vector3([-0.1, 0.08, -0.05, 0.1, 0.0, -0.12][k], [0.7, 0.62, 0.55, 0.72, 1.0, 1.25][k], [0.31, 0.31, 0.31, 0.31, 0.33, 0.35][k]), Color("a0602a"), Vector3.ONE, Vector3.ZERO, false)
		"safari_jeep":   # a little green safari jeep with a spare wheel on the back
			paint(r, Toys.box(Vector3(0.7, 0.32, 1.1)), Vector3(0, 0.42, 0), Color("6a8a3a"))
			P.call(r, Toys.box(Vector3(0.66, 0.06, 0.4)), Vector3(0, 0.9, -0.15), Color("f0e0c0"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.04, 0.32, 0.04)), Vector3(sx * 0.3, 0.74, 0.02), METAL, Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.04, 0.32, 0.04)), Vector3(sx * 0.3, 0.74, -0.32), METAL, Vector3.ONE, Vector3.ZERO, false)
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.17, 0.17, 0.12, 12), Vector3(sx * 0.36, 0.17, sz * 0.36), Color("2b2b33"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.box(Vector3(0.6, 0.2, 0.03)), Vector3(0, 0.7, 0.36), Color("9fe0ff"), Vector3.ONE, Vector3(-0.3, 0, 0), false)
			P.call(r, Toys.cyl(0.16, 0.16, 0.1, 12), Vector3(0, 0.45, -0.6), Color("2b2b33"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.22, 0.48, 0.56), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, false, 1.0)
		"acacia_tree":   # a little acacia tree: a thin bent trunk and a wide flat top
			P.call(r, Toys.cyl(0.3, 0.34, 0.12, 10), Vector3(0, 0.06, 0), Color("c8733a"))
			P.call(r, Toys.cyl(0.06, 0.08, 1.2, 8), Vector3(0, 0.7, 0), Color("8a5a35"), Vector3.ONE, Vector3(0, 0, 0.12))
			P.call(r, Toys.cyl(0.04, 0.05, 0.4, 6), Vector3(0.15, 1.2, 0), Color("8a5a35"), Vector3.ONE, Vector3(0, 0, -0.6))
			P.call(r, Toys.cyl(0.7, 0.75, 0.16, 14), Vector3(0.05, 1.42, 0), Color("6a9a3a"))
			P.call(r, Toys.cyl(0.45, 0.6, 0.12, 14), Vector3(0.1, 1.55, 0), Color("7aac44"))
		"lion_rock":   # a big round rock with a proud little lion statue on top
			P.call(r, Toys.sph(0.5), Vector3(0, 0.3, 0), Color("a8a090"), Vector3(1.2, 0.7, 1.0))
			paint(r, Toys.sph(0.2), Vector3(0, 0.82, 0), Color("e8c060"), Vector3(1.0, 0.9, 1.3))
			P.call(r, Toys.sph(0.2), Vector3(0, 1.08, 0.18), Color("e8862a"))
			P.call(r, Toys.sph(0.13), Vector3(0, 1.08, 0.28), Color("e8c060"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.025), Vector3(sx * 0.05, 1.12, 0.4), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(0, 1.05, 0.41), Color("8a3a3a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.02, 0.02, 0.3, 6), Vector3(0, 0.85, -0.32), Color("e8c060"), Vector3.ONE, Vector3(-0.8, 0, 0), false)
		"toy_octopus":   # a round pink toy octopus with eight curly legs
			paint(r, Toys.sph(0.38), Vector3(0, 0.62, 0), Color("e86a9a"), Vector3(1.0, 1.1, 1.0))
			for k in 8:
				var a := k * TAU / 8.0
				paint(r, Toys.sph(0.11), Vector3(cos(a) * 0.32, 0.2, sin(a) * 0.32), Color("e86a9a"), Vector3(1.0, 0.8, 1.0))
				P.call(r, Toys.sph(0.09), Vector3(cos(a) * 0.52, 0.08, sin(a) * 0.52), Color("e86a9a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.1), Vector3(sx * 0.14, 0.7, 0.32), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.14, 0.7, 0.4), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(0, 0.5, 0.36), Color("8a2a4a"), Vector3(1.4, 0.7, 1), Vector3.ZERO, false)
		"fish_tank":   # a glass fish tank on a little stand, with two orange fish and weed
			P.call(r, Toys.box(Vector3(1.1, 0.5, 0.55)), Vector3(0, 0.25, 0), Color("6e4527"))
			P.call(r, Toys.box(Vector3(1.04, 0.66, 0.5)), Vector3(0, 0.84, 0), Color("6ac8f0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
			P.call(r, Toys.box(Vector3(1.08, 0.05, 0.54)), Vector3(0, 1.19, 0), Color("3a3f4f"))
			P.call(r, Toys.box(Vector3(1.0, 0.08, 0.46)), Vector3(0, 0.55, 0), Color("f0dca0"), Vector3.ONE, Vector3.ZERO, false)
			for k in 2:
				var fx := -0.2 + k * 0.38
				var fy := 0.85 + k * 0.12
				P.call(r, Toys.sph(0.1), Vector3(fx, fy, 0.24), Color("ff8a2a"), Vector3(1.4, 1.0, 0.6), Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.08, 0.12, 0.03)), Vector3(fx - 0.17, fy, 0.24), Color("ff8a2a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.05, 0.3 + k * 0.08, 0.05)), Vector3(0.3 - k * 0.3, 0.74 + k * 0.04, -0.12), Color("4ab04a"), Vector3.ONE, Vector3(0, 0, 0.15 * (k - 1)), false)
		"toy_submarine":   # a chubby yellow toy submarine with round windows and a periscope
			paint(r, Toys.sph(0.4), Vector3(0, 0.5, 0), Color("ffd23a"), Vector3(1.0, 0.95, 1.8))
			paint(r, Toys.box(Vector3(0.3, 0.26, 0.4)), Vector3(0, 0.95, 0.05), Color("ffd23a"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.3, 6), Vector3(0, 1.22, 0.05), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.06, 0.06, 0.14)), Vector3(0, 1.36, 0.1), METAL, Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				for sx in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.09, 0.09, 0.05, 10), Vector3(sx * 0.38, 0.55, -0.3 + k * 0.3), Color("9fe0ff"), Vector3.ONE, Vector3(0, 0, PI / 2), false, 0.3)
			P.call(r, Toys.box(Vector3(0.04, 0.3, 0.12)), Vector3(0, 0.5, -0.74), Color("e8862a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.3, 0.04, 0.12)), Vector3(0, 0.5, -0.74), Color("e8862a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.5)), Vector3(0, 0.06, 0), Color("4a8ad8"))
		"coral_lamp":   # a branchy pink coral that glows like a lamp
			P.call(r, Toys.cyl(0.24, 0.3, 0.14, 10), Vector3(0, 0.07, 0), Color("f0dca0"))
			P.call(r, Toys.cyl(0.07, 0.09, 0.7, 8), Vector3(0, 0.45, 0), Color("ff7a9a"), Vector3.ONE, Vector3.ZERO, true, 0.4)
			for k in 4:
				var a := k * TAU / 4.0 + 0.4
				P.call(r, Toys.cyl(0.05, 0.06, 0.5, 8), Vector3(cos(a) * 0.14, 0.85 + 0.08 * (k % 2), sin(a) * 0.14), Color("ff7a9a"), Vector3.ONE, Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5), true, 0.4)
				P.call(r, Toys.sph(0.08), Vector3(cos(a) * 0.27, 1.1 + 0.08 * (k % 2), sin(a) * 0.27), Color("ffc8d8"), Vector3.ONE, Vector3.ZERO, false, 1.0)
			P.call(r, Toys.sph(0.09), Vector3(0, 1.32, 0), Color("ffc8d8"), Vector3.ONE, Vector3.ZERO, false, 1.0)
		"sea_shell":   # a giant fan-shaped sea shell standing up
			for k in 7:
				var a := -1.2 + k * 0.4
				paint(r, Toys.box(Vector3(0.16, 0.85, 0.1)), Vector3(sin(a) * 0.32, 0.45 + cos(a) * 0.28, 0), Color("ffc8a8"), Vector3.ONE, Vector3(0, 0, -a))
				P.call(r, Toys.box(Vector3(0.03, 0.8, 0.12)), Vector3(sin(a + 0.2) * 0.36, 0.47 + cos(a + 0.2) * 0.3, 0), Color("e89a7a"), Vector3.ONE, Vector3(0, 0, -a - 0.2), false)
			P.call(r, Toys.box(Vector3(0.3, 0.16, 0.16)), Vector3(0, 0.08, 0), Color("e89a7a"))
		"teddy_bear":   # a cuddly brown teddy bear sitting down, with a red bow
			paint(r, Toys.sph(0.32), Vector3(0, 0.34, 0), Color("b07a4a"), Vector3(1.0, 1.05, 0.9))
			P.call(r, Toys.sph(0.18), Vector3(0, 0.3, 0.2), Color("e8c8a0"), Vector3(1.0, 1.2, 0.6))
			paint(r, Toys.sph(0.24), Vector3(0, 0.82, 0.02), Color("b07a4a"))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.76, 0.22), Color("e8c8a0"), Vector3(1.2, 0.9, 0.8))
			P.call(r, Toys.sph(0.035), Vector3(0, 0.8, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				paint(r, Toys.sph(0.09), Vector3(sx * 0.18, 1.02, 0), Color("b07a4a"))
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.09, 0.88, 0.21), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				paint(r, Toys.sph(0.11), Vector3(sx * 0.32, 0.4, 0.08), Color("b07a4a"), Vector3(0.8, 1.3, 0.8))
				paint(r, Toys.sph(0.12), Vector3(sx * 0.18, 0.1, 0.26), Color("b07a4a"), Vector3(0.9, 0.8, 1.3))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.08, 0.6, 0.2), Color("e8413b"), Vector3(1.2, 0.8, 0.6), Vector3.ZERO, false)
		"toy_sheep":   # a fluffy white toy sheep with a black face and legs
			for k in 7:
				var a := k * TAU / 7.0
				P.call(r, Toys.sph(0.2), Vector3(cos(a) * 0.18, 0.5 + sin(a * 2.0) * 0.05, sin(a) * 0.24), Color("fdfdf4"))
			P.call(r, Toys.sph(0.26), Vector3(0, 0.56, 0), Color("fdfdf4"))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.62, 0.36), Color("3a3f4f"), Vector3(0.9, 1.1, 1.0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.06, 0.66, 0.48), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.12, 0.05, 0.06)), Vector3(sx * 0.16, 0.66, 0.34), Color("3a3f4f"), Vector3.ONE, Vector3(0, 0, sx * 0.4), false)
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.04, 0.04, 0.32, 6), Vector3(sx * 0.12, 0.16, sz * 0.15), Color("3a3f4f"))
		"moon_lamp":   # a glowing crescent moon on a little stand
			P.call(r, Toys.cyl(0.22, 0.26, 0.1, 10), Vector3(0, 0.05, 0), Color("6a6aa0"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.72, 6), Vector3(0, 0.44, 0), Color("8a8aa0"), Vector3.ONE, Vector3.ZERO, false)
			for k in 11:   # a fat "C": thick in the middle, pointy at both tips
				var a := 0.9 + k * 0.45
				var thick := 0.05 + 0.11 * sin(float(k) / 10.0 * PI)
				P.call(r, Toys.sph(thick), Vector3(cos(a) * 0.3, 1.0 + sin(a) * 0.3, 0), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, true, 0.9)
			P.call(r, Toys.sph(0.03), Vector3(-0.3, 1.06, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"star_mobile":   # a hanging mobile: a pole with a hoop and little stars and moons on strings
			P.call(r, Toys.cyl(0.22, 0.26, 0.08, 10), Vector3(0, 0.04, 0), Color("b48cff"))
			P.call(r, Toys.cyl(0.03, 0.03, 1.7, 6), Vector3(-0.5, 0.85, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.6, 0.04, 0.04)), Vector3(-0.2, 1.7, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.4, 0.4, 0.04, 16), Vector3(0.1, 1.6, 0), Color("ff9fc0"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				var a := k * TAU / 5.0
				var at := Vector3(0.1 + cos(a) * 0.36, 0, sin(a) * 0.36)
				var hang := 0.3 + 0.1 * (k % 2)
				P.call(r, Toys.cyl(0.008, 0.008, hang, 4), at + Vector3(0, 1.6 - hang * 0.5, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.08), at + Vector3(0, 1.58 - hang, 0), Color(["ffd23a", "9fe0ff", "ffd23a", "ff9fc0", "ffe36a"][k]), Vector3(1, 1, 0.4), Vector3.ZERO, true, 0.4)
		"rocking_horse":   # a wooden rocking horse on curved rockers
			for sx in [-1.0, 1.0]:
				for k in 7:
					var a := -0.9 + k * 0.3
					P.call(r, Toys.box(Vector3(0.05, 0.06, 0.2)), Vector3(sx * 0.18, 0.15 - cos(a) * 0.12 + 0.12, sin(a) * 0.6), Color("8a5a35"), Vector3.ONE, Vector3(-a * 0.5, 0, 0), false)
				P.call(r, Toys.cyl(0.035, 0.035, 0.4, 6), Vector3(sx * 0.14, 0.38, 0.25), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.035, 0.035, 0.4, 6), Vector3(sx * 0.14, 0.38, -0.25), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.box(Vector3(0.32, 0.28, 0.72)), Vector3(0, 0.7, 0), Color("fdfdf4"))
			paint(r, Toys.box(Vector3(0.18, 0.4, 0.18)), Vector3(0, 0.98, 0.3), Color("fdfdf4"), Vector3.ONE, Vector3(0.35, 0, 0))
			paint(r, Toys.box(Vector3(0.2, 0.18, 0.32)), Vector3(0, 1.2, 0.44), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.06, 0.4, 0.3)), Vector3(0, 1.08, 0.22), Color("e8413b"), Vector3.ONE, Vector3(0.35, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.36, 0.06, 0.3)), Vector3(0, 0.86, -0.05), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.06, 0.06, 0.25)), Vector3(0, 0.66, -0.45), Color("e8413b"), Vector3.ONE, Vector3(0.6, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.1, 1.25, 0.55), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"dream_catcher":   # a dream catcher: a hoop with a web, beads and feathers, on a stand
			P.call(r, Toys.cyl(0.2, 0.24, 0.08, 10), Vector3(0, 0.04, 0), Color("8a5a35"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.9, 6), Vector3(0, 0.5, 0), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
			for k in 16:
				var a := k * TAU / 16.0
				P.call(r, Toys.box(Vector3(0.06, 0.12, 0.05)), Vector3(cos(a) * 0.32, 1.28 + sin(a) * 0.32, 0), Color("c8873a"), Vector3.ONE, Vector3(0, 0, a), false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.6, 0.012, 0.012)), Vector3(0, 1.28, 0.01), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, k * PI / 3.0), false)
			P.call(r, Toys.sph(0.05), Vector3(0, 1.28, 0.02), Color("9fe0ff"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				var x := -0.2 + k * 0.2
				P.call(r, Toys.cyl(0.008, 0.008, 0.2, 4), Vector3(x, 0.86, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.04), Vector3(x, 0.78, 0), Color(["ff9fc0", "9fe0ff", "ffd23a"][k]), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.07, 0.2, 0.02)), Vector3(x, 0.64, 0), Color(["b48cff", "fdfdf4", "b48cff"][k]), Vector3.ONE, Vector3.ZERO, false)
		"toy_bookworm":   # a smiley green bookworm with round glasses poking out of a book
			P.call(r, Toys.box(Vector3(0.6, 0.12, 0.44)), Vector3(0, 0.06, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.56, 0.1, 0.42)), Vector3(0.01, 0.1, 0), Color("fdfdf4"))
			for k in 3:
				P.call(r, Toys.sph(0.12 - k * 0.01), Vector3(0, 0.2 + k * 0.16, -0.04 + k * 0.05), Color("5ec04a"))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.66, 0.12), Color("6ad04a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.055, 0.055, 0.02, 12), Vector3(sx * 0.06, 0.69, 0.25), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.04, 0.04, 0.02, 12), Vector3(sx * 0.06, 0.69, 0.255), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(r, Toys.sph(0.018), Vector3(sx * 0.06, 0.69, 0.27), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.1, 0.02, 0.02)), Vector3(0, 0.6, 0.26), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"abc_blocks":   # three wooden letter blocks: A, B and C
			var bc := [Color("e8413b"), Color("3a8ae8"), Color("5ec04a")]
			var at := [Vector3(-0.17, 0.15, 0), Vector3(0.17, 0.15, 0.02), Vector3(0, 0.45, 0.01)]
			for k in 3:
				P.call(r, Toys.box(Vector3(0.3, 0.3, 0.3)), at[k], Color("f4d8a8"), Vector3.ONE, Vector3(0, k * 0.2, 0))
				P.call(r, Toys.box(Vector3(0.18, 0.18, 0.02)), (at[k] as Vector3) + Vector3(0, 0, 0.15), bc[k], Vector3.ONE, Vector3(0, k * 0.2, 0), false)
		"book_tower":   # a wobbly tower of big colourful books
			var cols := ["e8413b", "3a8ae8", "ffd23a", "5ec04a", "ff8ac0", "8a5ae8", "ff7a1a"]
			for k in 7:
				P.call(r, Toys.box(Vector3(0.6 - (k % 3) * 0.06, 0.14, 0.44 - (k % 2) * 0.04)), Vector3(0.03 * ((k % 3) - 1), 0.07 + k * 0.15, 0), Color(cols[k]), Vector3.ONE, Vector3(0, (k % 4 - 1.5) * 0.15, 0))
				P.call(r, Toys.box(Vector3(0.54 - (k % 3) * 0.06, 0.1, 0.4 - (k % 2) * 0.04)), Vector3(0.03 * ((k % 3) - 1) + 0.04, 0.07 + k * 0.15, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, (k % 4 - 1.5) * 0.15, 0))
		"world_globe":   # a spinning world globe on a wooden stand
			P.call(r, Toys.cyl(0.22, 0.26, 0.08, 14), Vector3(0, 0.04, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.45, 8), Vector3(0, 0.3, 0), Color("8a5a2a"))
			P.call(r, Toys.sph(0.32), Vector3(0, 0.78, 0), Color("3a8ae8"))
			for k in 4:
				var a := k * 1.7
				P.call(r, Toys.sph(0.12), Vector3(cos(a) * 0.24, 0.78 + sin(k * 2.1) * 0.15, sin(a) * 0.24), Color("5ec04a"), Vector3(1.2, 0.8, 1.2))
			P.call(r, Toys.cyl(0.36, 0.36, 0.03, 20), Vector3(0, 0.78, 0), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0.4))
		"reading_beanbag":   # a squishy beanbag with a little open book on it
			paint(r, Toys.sph(0.4), Vector3(0, 0.28, 0), Color("ff8ac0"), Vector3(1.1, 0.7, 1.1))
			paint(r, Toys.sph(0.3), Vector3(0, 0.45, -0.2), Color("ff8ac0"), Vector3(1.1, 0.9, 0.7), Vector3.ZERO, 0.9)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.14, 0.02, 0.18)), Vector3(sx * 0.07, 0.56, 0.12), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, sx * 0.15))
		"giant_crayon":   # a giant purple crayon standing up, with a paper wrapper and a pointy tip
			P.call(r, Toys.cyl(0.13, 0.13, 1.1, 14), Vector3(0, 0.55, 0), Color("8a5ae8"))
			P.call(r, Toys.cyl(0.135, 0.135, 0.7, 14), Vector3(0, 0.5, 0), Color("c4a8f8"))
			for k in 2:
				P.call(r, Toys.cyl(0.138, 0.138, 0.05, 14), Vector3(0, 0.25 + k * 0.5, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.13, 0.3, 14), Vector3(0, 1.25, 0), Color("8a5ae8"))
		"hat_bunny":   # a white bunny popping out of a black top hat
			P.call(r, Toys.cyl(0.36, 0.36, 0.04, 20), Vector3(0, 0.02, 0), Color("23233a"))
			P.call(r, Toys.cyl(0.24, 0.24, 0.4, 20), Vector3(0, 0.24, 0), Color("23233a"))
			P.call(r, Toys.cyl(0.245, 0.245, 0.08, 20), Vector3(0, 0.1, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.16), Vector3(0, 0.5, 0), Color("fdfdf4"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.07, 0.26, 0.04)), Vector3(sx * 0.07, 0.72, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -sx * 0.15))
				P.call(r, Toys.box(Vector3(0.035, 0.18, 0.02)), Vector3(sx * 0.07, 0.72, 0.025), Color("ff9ac4"), Vector3.ONE, Vector3(0, 0, -sx * 0.15), false)
				P.call(r, Toys.sph(0.025), Vector3(sx * 0.06, 0.54, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(0, 0.49, 0.16), Color("ff9ac4"), Vector3.ONE, Vector3.ZERO, false)
		"trick_box":   # a magician's box with stars and a big question mark
			P.call(r, Toys.box(Vector3(0.6, 0.6, 0.6)), Vector3(0, 0.3, 0), Color("5a2a8a"))
			P.call(r, Toys.box(Vector3(0.64, 0.06, 0.64)), Vector3(0, 0.63, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.08, 0.2, 0.02)), Vector3(0.04, 0.38, 0.31), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.16, 0.06, 0.02)), Vector3(0.0, 0.47, 0.31), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.06, 0.06, 0.02)), Vector3(0.0, 0.18, 0.31), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.sph(0.04), Vector3(-0.2 + (k % 2) * 0.4, 0.15 + (k / 2) * 0.32, 0.3), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"magic_trunk":   # a big red and gold trunk with a star lock
			P.call(r, Toys.box(Vector3(0.9, 0.5, 0.5)), Vector3(0, 0.25, 0), Color("b8282e"))
			P.call(r, Toys.cyl(0.25, 0.25, 0.9, 16), Vector3(0, 0.5, 0), Color("c8323a"), Vector3(1, 1, 0.5), Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.6, 0.52)), Vector3(sx * 0.35, 0.33, 0), Color("ffd23a"))
			P.call(r, Toys.sph(0.06), Vector3(0, 0.45, 0.26), Color("ffd23a"))
		"stage_curtain":   # a little stage with red curtains and a gold top
			P.call(r, Toys.box(Vector3(1.3, 0.12, 0.5)), Vector3(0, 0.06, 0), Color("8a5a2a"))
			for sx in [-1.0, 1.0]:
				for k in 3:
					paint(r, Toys.cyl(0.08, 0.1, 1.5, 8), Vector3(sx * (0.5 - k * 0.1), 0.85, -0.1 + k * 0.04), Color("c8323a"))
			paint(r, Toys.box(Vector3(1.3, 0.24, 0.12)), Vector3(0, 1.62, -0.08), Color("c8323a"))
			P.call(r, Toys.box(Vector3(1.36, 0.08, 0.16)), Vector3(0, 1.76, -0.08), Color("ffd23a"))
			P.call(r, Toys.sph(0.12), Vector3(0, 1.62, 0.0), Color("ffd23a"))
		"dove_cage":   # a round gold bird cage with a little white dove
			P.call(r, Toys.cyl(0.3, 0.32, 0.06, 16), Vector3(0, 0.03, 0), Color("ffd23a"))
			for k in 8:
				var a := TAU * k / 8.0
				P.call(r, Toys.cyl(0.015, 0.015, 0.7, 6), Vector3(cos(a) * 0.28, 0.4, sin(a) * 0.28), Color("ffd23a"))
			P.call(r, Toys.sph(0.3), Vector3(0, 0.75, 0), Color("ffd23a"), Vector3(1, 0.35, 1))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.9, 0), Color("ffd23a"))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.28, 0), Color("fdfdf4"), Vector3(1.3, 1, 1))
			P.call(r, Toys.sph(0.06), Vector3(0.1, 0.38, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.04, 0.03, 0.03)), Vector3(0.17, 0.38, 0), Color("ffb02e"))
		"mini_bounce_house":   # a little blow-up bounce house: puffy walls, a stripy floor, four puffy towers with balls on top
			P.call(r, Toys.box(Vector3(0.84, 0.1, 0.84)), Vector3(0, 0.05, 0), Color("ffd23a"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.21, 0.012, 0.8)), Vector3(-0.315 + k * 0.21, 0.106, 0), Color("e8413b" if k % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			for sz in [-1.0, 1.0]:
				paint(r, Toys.cap(0.07, 0.72), Vector3(0, 0.2, sz * 0.36), Color("3a8ae8"), Vector3.ONE, Vector3(0, 0, PI / 2))
				paint(r, Toys.cap(0.07, 0.72), Vector3(0, 0.34, -0.36), Color("3a8ae8"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				paint(r, Toys.cap(0.07, 0.72), Vector3(sx * 0.36, 0.2, 0), Color("3a8ae8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				paint(r, Toys.cap(0.07, 0.72), Vector3(sx * 0.36, 0.34, 0), Color("3a8ae8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			var tc := ["e8413b", "4ac05a", "ffd23a", "ff6aa8"]
			var tk := 0
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cap(0.1, 0.62), Vector3(sx * 0.36, 0.38, sz * 0.36), Color(tc[tk]))
					P.call(r, Toys.cyl(0.0, 0.11, 0.16, 12), Vector3(sx * 0.36, 0.76, sz * 0.36), Color(tc[(tk + 2) % 4]))
					P.call(r, Toys.sph(0.045), Vector3(sx * 0.36, 0.86, sz * 0.36), Color("fdfdf4"))
					P.call(r, Toys.sph(0.025), Vector3(sx * 0.36 - 0.05, 0.5, sz * 0.36 + 0.07), Color("ffffff"), Vector3(0.6, 2.0, 0.5), Vector3.ZERO, false)
					tk += 1
			P.call(r, Toys.box(Vector3(0.3, 0.12, 0.03)), Vector3(0, 0.48, -0.37), Color("fdfdf4"))
			P.call(r, Toys.sph(0.035), Vector3(-0.07, 0.48, -0.35), Color("ff6aa8"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.035), Vector3(0.07, 0.48, -0.35), Color("3a8ae8"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
		"toy_air_horn":   # a toy air horn: a big squeezy red bulb on a shiny yellow horn, on a little stand
			P.call(r, Toys.cyl(0.16, 0.18, 0.06, 16), Vector3(0, 0.03, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.14, 8), Vector3(0, 0.13, 0), Color("c8ccd4"))
			P.call(r, Toys.sph(0.15), Vector3(-0.2, 0.3, 0), Color("e8413b"), Vector3(1.1, 1, 1))
			P.call(r, Toys.sph(0.035), Vector3(-0.25, 0.37, 0.1), Color("ff9a9a"), Vector3(0.7, 1.4, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.04, 0.045, 0.08, 10), Vector3(-0.04, 0.3, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.035, 0.035, 0.16, 10), Vector3(0.06, 0.3, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.17, 0.035, 0.3, 18), Vector3(0.28, 0.3, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -PI / 2))
			P.call(r, Toys.cyl(0.13, 0.13, 0.02, 18), Vector3(0.43, 0.3, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.sph(0.03), Vector3(0.2, 0.37, 0.09), Color("ffffff"), Vector3(2.0, 0.6, 0.5), Vector3.ZERO, false)
		"hoppy_ball":   # an orange sit-on hopper ball with two bendy handles and a big happy face
			P.call(r, Toys.sph(0.3), Vector3(0, 0.3, 0), Color("ff8a2a"), Vector3(1, 0.95, 1))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cap(0.045, 0.22), Vector3(sx * 0.1, 0.62, -0.02), Color("ff8a2a"), Vector3.ONE, Vector3(0, 0, -sx * 0.35))
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.15, 0.72, -0.02), Color("ff8a2a"))
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.1, 0.38, 0.26), Color("fdfdf4"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.1, 0.375, 0.285), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.01), Vector3(sx * 0.1 - 0.01, 0.39, 0.31), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.18, 0.3, 0.23), Color("ff5a7a"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.08), Vector3(0, 0.26, 0.27), Color("8a2a1f"), Vector3(1.4, 0.6, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.12, 0.022, 0.02)), Vector3(0, 0.285, 0.295), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(-0.12, 0.48, 0.15), Color("ffc89a"), Vector3(0.8, 1.6, 0.5), Vector3.ZERO, false)
		"blowup_chair":   # a comfy puffy blow-up armchair made of fat round tubes, with a stripy cushion
			paint(r, Toys.cyl(0.32, 0.32, 0.18, 20), Vector3(0, 0.09, 0), Color("ff6aa8"))
			paint(r, Toys.cap(0.11, 0.68), Vector3(0, 0.3, -0.24), Color("ff6aa8"), Vector3.ONE, Vector3(0, 0, PI / 2))
			paint(r, Toys.cap(0.11, 0.6), Vector3(0, 0.5, -0.27), Color("ff6aa8"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				paint(r, Toys.cap(0.1, 0.5), Vector3(sx * 0.28, 0.3, 0.02), Color("ff6aa8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.24, 0.24, 0.06, 20), Vector3(0, 0.21, 0.04), Color("ffd23a"))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.06, 0.012, 0.4)), Vector3(-0.12 + k * 0.12, 0.245, 0.04), Color("3a8ae8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(-0.15, 0.56, -0.17), Color("ffffff"), Vector3(2.4, 0.7, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.02, 0.02, 0.05, 8), Vector3(0.3, 0.3, 0.27), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"blowup_dino":   # a puffy green blow-up dino toy with a long neck, a round tummy, spots and a friendly smile
			P.call(r, Toys.sph(0.24), Vector3(0, 0.26, 0), Color("4ac05a"), Vector3(1.2, 1, 1))
			P.call(r, Toys.sph(0.17), Vector3(0, 0.24, 0.12), Color("c8f0a0"), Vector3(1, 1, 0.7))
			P.call(r, Toys.cap(0.08, 0.42), Vector3(0.18, 0.5, 0), Color("4ac05a"), Vector3.ONE, Vector3(0, 0, -0.45))
			P.call(r, Toys.sph(0.12), Vector3(0.3, 0.74, 0), Color("4ac05a"), Vector3(1.3, 1, 1))
			P.call(r, Toys.cap(0.06, 0.34), Vector3(-0.32, 0.18, 0), Color("4ac05a"), Vector3.ONE, Vector3(0, 0, -1.2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cap(0.06, 0.2), Vector3(0.1, 0.07, sx * 0.13), Color("4ac05a"))
				P.call(r, Toys.cap(0.06, 0.2), Vector3(-0.12, 0.07, sx * 0.13), Color("4ac05a"))
				P.call(r, Toys.sph(0.035), Vector3(0.36, 0.78, sx * 0.07), Color("fdfdf4"), Vector3(1, 1.2, 0.6), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.02), Vector3(0.38, 0.78, sx * 0.08), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.04), Vector3(0.43, 0.7, 0), Color("8a2a1f"), Vector3(0.5, 0.5, 1.4), Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.sph(0.05), Vector3(-0.16 + k * 0.12, 0.47 - absf(k - 1.5) * 0.04, 0), Color("ffd23a"), Vector3(0.7, 1.2, 0.5))
			var ds := [[-0.12, 0.36, 0.2], [0.08, 0.4, 0.19], [-0.2, 0.24, -0.2], [0.12, 0.3, -0.21]]
			for d in ds:
				P.call(r, Toys.sph(0.035), Vector3(d[0], d[1], d[2]), Color("2f8a3c"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.04), Vector3(-0.1, 0.42, 0.13), Color("ffffff"), Vector3(0.7, 1.6, 0.5), Vector3.ZERO, false)
		"bounce_rug":   # a soft stripy bounce mat in red, yellow, blue and green with puffy round edges
			var rc := ["e8413b", "ffd23a", "3a8ae8", "4ac05a", "e8413b", "ffd23a"]
			for k in 6:
				P.call(r, Toys.box(Vector3(0.18, 0.04, 0.9)), Vector3(-0.45 + k * 0.18, 0.02, 0), Color(rc[k]), Vector3.ONE, Vector3.ZERO, false)
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.cap(0.035, 1.12), Vector3(0, 0.035, sz * 0.47), Color("fdfdf4"), Vector3(1, 0.7, 1), Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cap(0.035, 0.98), Vector3(sx * 0.56, 0.035, 0), Color("fdfdf4"), Vector3(1, 0.7, 1), Vector3(PI / 2, 0, 0))
		"giant_popcorn_tub":   # a giant red and white striped popcorn tub piled high with buttery popcorn and a gold star badge
			P.call(r, Toys.cyl(0.26, 0.19, 0.55, 20), Vector3(0, 0.275, 0), Color("fdfdf4"))
			for k in 8:
				var ta := k * TAU / 8.0 + TAU / 16.0
				P.call(r, Toys.box(Vector3(0.1, 0.555, 0.025)), Vector3(cos(ta) * 0.235, 0.275, sin(ta) * 0.235), Color("e8413b"), Vector3.ONE, Vector3(0.127, PI / 2 - ta, 0), false)
			P.call(r, Toys.cyl(0.275, 0.275, 0.04, 20), Vector3(0, 0.56, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.07), Vector3(0, 0.3, 0.235), Color("ffc83a"), Vector3(1, 1, 0.3))
			for k in 20:
				var pa := k * 2.4
				var pr := 0.04 + (k % 5) * 0.05
				P.call(r, Toys.sph(0.065 + (k % 3) * 0.01), Vector3(cos(pa) * pr, 0.6 + (0.26 - pr) * 0.6 + (k % 2) * 0.02, sin(pa) * pr), Color("ffe27a" if k % 5 == 3 else "fff0c0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
		"ticket_machine":   # a red and gold ticket machine with a blue screen, a big green button and a strip of orange tickets
			P.call(r, Toys.box(Vector3(0.44, 0.08, 0.36)), Vector3(0, 0.04, 0), Color("ffc83a"))
			P.call(r, Toys.box(Vector3(0.4, 0.7, 0.32)), Vector3(0, 0.43, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.42, 0.04, 0.34)), Vector3(0, 0.8, 0), Color("ffc83a"))
			P.call(r, Toys.hemi(0.18), Vector3(0, 0.82, 0), Color("e8413b"), Vector3(1, 0.6, 0.85))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.94, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 0.5)
			P.call(r, Toys.box(Vector3(0.26, 0.14, 0.02)), Vector3(0, 0.63, 0.165), Color("8ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
			P.call(r, Toys.sph(0.035), Vector3(0, 0.63, 0.177), Color("ffd23a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.055, 0.055, 0.04, 14), Vector3(0.1, 0.44, 0.17), Color("5ec04a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.03, 0.03, 0.02, 10), Vector3(-0.1, 0.44, 0.165), Color("ffc83a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.2, 0.025, 0.02)), Vector3(-0.04, 0.32, 0.165), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.12, 0.012, 0.1)), Vector3(-0.04, 0.31, 0.215), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.12, 0.085, 0.012)), Vector3(-0.04, 0.26 - k * 0.088, 0.265 + k * 0.012), Color("ffb02e" if k % 2 == 0 else "ffc85a"), Vector3.ONE, Vector3(0.12, 0, 0))
				P.call(r, Toys.sph(0.015), Vector3(-0.04, 0.26 - k * 0.088, 0.274 + k * 0.012), Color("e8413b"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
		"velvet_seat":   # a comfy red velvet snack bar seat with gold armrests, gold buttons and a cup holder
			P.call(r, Toys.box(Vector3(0.56, 0.06, 0.42)), Vector3(0, 0.03, 0), Color("4a2a2a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.07, 0.46, 0.42)), Vector3(sx * 0.27, 0.29, 0), Color("4a2a2a"))
				P.call(r, Toys.box(Vector3(0.09, 0.04, 0.44)), Vector3(sx * 0.27, 0.53, 0), Color("ffc83a"))
			P.call(r, Toys.cyl(0.05, 0.045, 0.05, 12), Vector3(0.27, 0.565, 0.13), Color("23233a"))
			P.call(r, Toys.cyl(0.04, 0.035, 0.1, 12), Vector3(0.27, 0.62, 0.13), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.008, 0.008, 0.1, 6), Vector3(0.28, 0.71, 0.13), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -0.2))
			paint(r, Toys.box(Vector3(0.47, 0.13, 0.38)), Vector3(0, 0.25, 0.02), Color("c8243a"))
			paint(r, Toys.box(Vector3(0.47, 0.5, 0.12)), Vector3(0, 0.56, -0.16), Color("c8243a"), Vector3.ONE, Vector3(-0.12, 0, 0))
			paint(r, Toys.cap(0.06, 0.47), Vector3(0, 0.81, -0.19), Color("c8243a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for b in [[-0.1, 0.5], [0.1, 0.5], [0.0, 0.64]]:
				P.call(r, Toys.sph(0.022), Vector3(b[0], b[1], -0.09 + (b[1] - 0.5) * 0.12), Color("ffc83a"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
		"giant_soda_cup":   # a giant blue soda cup with a white band, a gold star, a dome lid, a striped straw and fizzy bubbles
			P.call(r, Toys.cyl(0.22, 0.16, 0.7, 20), Vector3(0, 0.35, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.208, 0.193, 0.16, 20), Vector3(0, 0.42, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(0, 0.42, 0.205), Color("ffc83a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.235, 0.235, 0.04, 20), Vector3(0, 0.72, 0), Color("fdfdf4"))
			P.call(r, Toys.hemi(0.2), Vector3(0, 0.74, 0), Color("eaf4ff"), Vector3(1, 0.35, 1))
			for k in 3:
				P.call(r, Toys.cyl(0.025, 0.025, 0.15, 8), Vector3(0.05 + k * 0.03, 0.81 + k * 0.145, 0), Color("e8413b" if k % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3(0, 0, -0.2))
			for q in [[-0.09, 0.86, 0.05], [-0.13, 0.94, -0.02], [-0.06, 1.0, 0.0]]:
				P.call(r, Toys.sph(0.025), Vector3(q[0], q[1], q[2]), Color("dff4ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
			for q in [[0.08, 0.3], [-0.1, 0.58], [0.12, 0.62]]:
				P.call(r, Toys.sph(0.014), Vector3(q[0], q[1], sqrt(0.04 - q[0] * q[0]) + 0.01 - (0.6 - q[1]) * 0.03), Color("ffffff"), Vector3(1, 1.4, 0.5), Vector3.ZERO, false)
		"marquee_lamp":   # a gold lamp with a big shiny gold star on top in a ring of glowing light bulbs
			P.call(r, Toys.cyl(0.18, 0.2, 0.06, 18), Vector3(0, 0.03, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.19, 0.19, 0.02, 18), Vector3(0, 0.065, 0), Color("ffc83a"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.8, 10), Vector3(0, 0.46, 0), Color("ffc83a"))
			P.call(r, Toys.sph(0.085), Vector3(0, 1.0, 0), Color("ffd23a"), Vector3(1, 1, 0.5), Vector3.ZERO, true, 0.4)
			for k in 5:
				var sa := k * TAU / 5.0
				P.call(r, Toys.cyl(0.0, 0.08, 0.2, 4), Vector3(sin(sa) * 0.13, 1.0 + cos(sa) * 0.13, 0), Color("ffd23a"), Vector3(1, 1, 0.45), Vector3(0, 0, -sa), true, 0.4)
			for k in 12:
				var ba := k * TAU / 12.0 + 0.26
				P.call(r, Toys.sph(0.03), Vector3(sin(ba) * 0.3, 1.0 + cos(ba) * 0.3, 0), Color("fff4c8"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"red_carpet_rug":   # a long red carpet with a gold edge and three gold stars
			P.call(r, Toys.box(Vector3(0.72, 0.03, 1.4)), Vector3(0, 0.015, 0), Color("ffc83a"))
			P.call(r, Toys.box(Vector3(0.6, 0.012, 1.28)), Vector3(0, 0.036, 0), Color("d8243a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				for s in 5:
					var sa := s * TAU / 5.0
					P.call(r, Toys.box(Vector3(0.04, 0.008, 0.11)), Vector3(sin(sa) * 0.045, 0.046, -0.4 + k * 0.4 + cos(sa) * 0.045), Color("ffd23a"), Vector3.ONE, Vector3(0, sa, 0), false)
		"shaka_maracas":   # two big striped maracas crossed in a little wooden stand, with bright zig-zag bands
			P.call(r, Toys.box(Vector3(0.44, 0.08, 0.26)), Vector3(0, 0.04, 0), Color("b8743a"))
			P.call(r, Toys.box(Vector3(0.36, 0.02, 0.18)), Vector3(0, 0.09, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			var mc := [["e8413b", "ffd23a", "3aa8e8"], ["5ec04a", "ff8ac8", "ffb02e"]]
			for m in 2:
				var sx := -1.0 if m == 0 else 1.0
				var tilt := Vector3(0, 0, -sx * 0.38)
				P.call(r, Toys.cyl(0.03, 0.035, 0.34, 10), Vector3(sx * 0.07, 0.25, 0), Color("c8884a"), Vector3.ONE, tilt)
				var hp := Vector3(sx * 0.15, 0.5, 0)
				P.call(r, Toys.sph(0.14), hp, Color(mc[m][0]), Vector3(1, 1.15, 1), tilt)
				P.call(r, Toys.cyl(0.142, 0.142, 0.04, 16), hp, Color(mc[m][1]), Vector3.ONE, tilt, false)
				P.call(r, Toys.cyl(0.115, 0.115, 0.03, 16), hp + Vector3(sx * 0.03, 0.08, 0), Color(mc[m][2]), Vector3.ONE, tilt, false)
				P.call(r, Toys.cyl(0.115, 0.115, 0.03, 16), hp + Vector3(-sx * 0.03, -0.08, 0), Color(mc[m][2]), Vector3.ONE, tilt, false)
				P.call(r, Toys.sph(0.03), hp + Vector3(sx * 0.06, 0.16, 0), Color(mc[m][1]), Vector3.ONE, Vector3.ZERO, false)
		"sizzle_sauce":   # a happy orange hot sauce bottle with a green cap, a chili pepper on its label and puffs of steam
			P.call(r, Toys.cyl(0.17, 0.18, 0.46, 18), Vector3(0, 0.23, 0), Color("ff7a2a"))
			P.call(r, Toys.sph(0.17), Vector3(0, 0.46, 0), Color("ff7a2a"), Vector3(1, 0.55, 1))
			P.call(r, Toys.cyl(0.06, 0.09, 0.14, 14), Vector3(0, 0.58, 0), Color("ff7a2a"))
			P.call(r, Toys.cyl(0.08, 0.08, 0.1, 14), Vector3(0, 0.69, 0), Color("4aa83a"))
			P.call(r, Toys.cyl(0.02, 0.05, 0.07, 10), Vector3(0, 0.775, 0), Color("4aa83a"))
			P.call(r, Toys.cyl(0.185, 0.185, 0.24, 18), Vector3(0, 0.24, 0), Color("fff1d0"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.032), Vector3(sx * 0.055, 0.3, 0.17), Color("ffffff"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.019), Vector3(sx * 0.055, 0.297, 0.186), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.02), Vector3(sx * 0.11, 0.25, 0.16), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.035), Vector3(0, 0.245, 0.175), Color("7a1f2b"), Vector3(1.4, 0.55, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.cap(0.02, 0.1), Vector3(0, 0.17, 0.185), Color("e8312b"), Vector3(1, 1, 0.5), Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.sph(0.018), Vector3(-0.06, 0.175, 0.185), Color("4aa83a"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			for q in [[-0.06, 0.9, 0.06], [0.05, 0.98, 0.07], [-0.02, 1.07, 0.05]]:
				P.call(r, Toys.sph(q[2]), Vector3(q[0], q[1], 0), Color("ffe0d0"), Vector3.ONE, Vector3.ZERO, false, 0.3)
		"chili_lamp":   # a giant glowing red chili pepper lamp with a curly green stem on a gold stand
			P.call(r, Toys.cyl(0.16, 0.2, 0.06, 18), Vector3(0, 0.03, 0), Color("d9a520"))
			P.call(r, Toys.cyl(0.025, 0.025, 0.36, 8), Vector3(0, 0.24, 0), Color("d9a520"))
			P.call(r, Toys.cap(0.14, 0.62), Vector3(0.02, 0.68, 0), Color("ff3a2a"), Vector3.ONE, Vector3(0, 0, 0.18), true, 0.6)
			P.call(r, Toys.sph(0.1), Vector3(0.1, 0.4, 0), Color("ff3a2a"), Vector3(0.9, 1, 0.9), Vector3.ZERO, false, 0.6)
			P.call(r, Toys.sph(0.04), Vector3(-0.03, 0.82, 0.12), Color("ffd0c0"), Vector3(1, 2.2, 0.5), Vector3(0, 0, 0.18), false, 0.6)
			P.call(r, Toys.cyl(0.12, 0.09, 0.06, 14), Vector3(-0.025, 0.99, 0), Color("4aa83a"), Vector3.ONE, Vector3(0, 0, 0.18))
			for k in 4:
				var la := k * TAU / 4.0
				P.call(r, Toys.sph(0.05), Vector3(-0.025 + cos(la) * 0.09, 0.98, sin(la) * 0.09), Color("4aa83a"), Vector3(1.3, 0.5, 1.3), Vector3.ZERO, false)
			P.call(r, Toys.cap(0.025, 0.14), Vector3(-0.06, 1.07, 0), Color("3a8a2a"), Vector3.ONE, Vector3(0, 0, 0.6))
		"fiesta_cactus":   # a friendly green cactus with two arms, a pink flower and a sleepy smile in a painted pot
			paint(r, Toys.cyl(0.2, 0.15, 0.24, 18), Vector3(0, 0.12, 0), Color("e8823a"))
			paint(r, Toys.cyl(0.22, 0.22, 0.06, 18), Vector3(0, 0.26, 0), Color("e8823a"))
			P.call(r, Toys.cyl(0.205, 0.205, 0.03, 18), Vector3(0, 0.12, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.19, 0.19, 0.02, 18), Vector3(0, 0.29, 0), Color("8a5a2e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cap(0.11, 0.6), Vector3(0, 0.58, 0), Color("4ab04a"))
			P.call(r, Toys.cap(0.055, 0.22), Vector3(-0.15, 0.56, 0), Color("4ab04a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cap(0.055, 0.2), Vector3(-0.22, 0.65, 0), Color("4ab04a"))
			P.call(r, Toys.cap(0.05, 0.2), Vector3(0.14, 0.66, 0), Color("4ab04a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cap(0.05, 0.18), Vector3(0.2, 0.74, 0), Color("4ab04a"))
			for k in 5:
				P.call(r, Toys.sph(0.055), Vector3(cos(k * 1.26) * 0.05, 0.88 + (k % 2) * 0.01, sin(k * 1.26) * 0.05), Color("ff8ac8"), Vector3(1, 0.6, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.035), Vector3(0, 0.9, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.045, 0.012, 0.01)), Vector3(sx * 0.04, 0.64, 0.105), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.018), Vector3(sx * 0.07, 0.6, 0.1), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.025), Vector3(0, 0.585, 0.105), Color("7a1f2b"), Vector3(1.4, 0.6, 0.4), Vector3.ZERO, false)
			for q in [[-0.07, 0.5], [0.07, 0.75], [-0.05, 0.8], [0.08, 0.45]]:
				P.call(r, Toys.cyl(0.004, 0.004, 0.04, 4), Vector3(q[0], q[1], 0.1), Color("fff8d8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"taco_beanbag":   # a squishy beanbag shaped like a giant taco shell with lettuce, tomato and cheese cushions
			P.call(r, Toys.hemi(0.42), Vector3(0, 0.36, 0), Color("f2c14e"), Vector3(1.2, 0.85, 0.7), Vector3(PI, 0, 0))
			P.call(r, Toys.cyl(0.4, 0.4, 0.03, 20), Vector3(0, 0.35, 0), Color("8a4a26"), Vector3(1.2, 1, 0.62), Vector3.ZERO, false)
			for k in 6:
				P.call(r, Toys.sph(0.1), Vector3(-0.38 + k * 0.152, 0.4 + (k % 2) * 0.02, 0.0), Color("5ec04a"), Vector3(1, 0.6, 2.2))
			for k in 3:
				P.call(r, Toys.sph(0.08), Vector3(-0.25 + k * 0.25, 0.46, 0.04), Color("e8413b"), Vector3(1, 0.6, 1))
			for k in 7:
				P.call(r, Toys.box(Vector3(0.025, 0.12, 0.025)), Vector3(-0.33 + k * 0.11, 0.48, -0.06 + (k % 3) * 0.05), Color("ffb02e"), Vector3.ONE, Vector3(0, 0, -0.5 + (k % 3) * 0.5), false)
			for q in [[-0.3, 0.3], [0.2, 0.22], [0.0, 0.3], [-0.12, 0.17], [0.33, 0.3]]:
				P.call(r, Toys.sph(0.03), Vector3(q[0], q[1], 0.25), Color("d8962e"), Vector3(1.3, 1, 0.4), Vector3.ZERO, false)
		"fiesta_rug":   # a bright striped fiesta rug in red, orange, yellow, green, blue and pink with a white fringe
			var rc := ["e8413b", "ff8a2a", "ffd23a", "5ec04a", "3a8ae8", "ff6ab4", "e8413b"]
			for k in 7:
				P.call(r, Toys.box(Vector3(0.16, 0.03, 0.8)), Vector3(-0.48 + k * 0.16, 0.015, 0), Color(rc[k]), Vector3.ONE, Vector3.ZERO, k == 0)
				P.call(r, Toys.box(Vector3(0.02, 0.012, 0.8)), Vector3(-0.4 + k * 0.16, 0.034, 0), Color("fff8e8"), Vector3.ONE, Vector3.ZERO, false)
			for k in 12:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.025, 0.012, 0.08)), Vector3(-0.52 + k * 0.095, 0.01, sz * 0.43), Color("fff8e8"), Vector3.ONE, Vector3.ZERO, false)
		"brass_foghorn":   # a big shiny brass foghorn on a wooden post, with a red air drum and a pump handle
			P.call(r, Toys.cyl(0.2, 0.24, 0.08, 18), Vector3(0, 0.04, 0), Color("8a5a2e"))
			P.call(r, Toys.cyl(0.06, 0.07, 0.42, 12), Vector3(0, 0.29, -0.04), Color("a0703a"))
			P.call(r, Toys.cyl(0.12, 0.12, 0.3, 16), Vector3(0, 0.56, -0.08), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.125, 0.125, 0.03, 16), Vector3(sx * 0.14, 0.56, -0.08), Color("ffc21e"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.cyl(0.05, 0.05, 0.12, 10), Vector3(0, 0.56, 0.04), Color("e8b03a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.05, 0.22, 0.36, 20), Vector3(0, 0.6, 0.28), Color("f0c040"), Vector3.ONE, Vector3(-PI / 2 - 0.2, 0, 0))
			P.call(r, Toys.cyl(0.19, 0.19, 0.012, 20), Vector3(0, 0.64, 0.457), Color("7a4a1a"), Vector3.ONE, Vector3(PI / 2 - 0.2, 0, 0), false)
			P.call(r, Toys.cyl(0.015, 0.015, 0.26, 6), Vector3(-0.08, 0.8, -0.08), Color("3a3f4a"))
			P.call(r, Toys.sph(0.045), Vector3(-0.08, 0.94, -0.08), Color("e8413b"))
		"ship_bell":   # a shiny gold ship bell hanging in a little wooden frame, with a rope to pull
			P.call(r, Toys.box(Vector3(0.56, 0.06, 0.3)), Vector3(0, 0.03, 0), Color("8a5a2e"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.07, 0.76, 0.07)), Vector3(sx * 0.22, 0.42, 0), Color("a0703a"))
			P.call(r, Toys.box(Vector3(0.56, 0.07, 0.09)), Vector3(0, 0.8, 0), Color("a0703a"))
			P.call(r, Toys.cyl(0.02, 0.02, 0.08, 8), Vector3(0, 0.73, 0), Color("3a3f4a"))
			P.call(r, Toys.hemi(0.08), Vector3(0, 0.62, 0), Color("ffc21e"))
			P.call(r, Toys.cyl(0.08, 0.15, 0.2, 18), Vector3(0, 0.52, 0), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, true, 0.15)
			P.call(r, Toys.cyl(0.16, 0.16, 0.03, 18), Vector3(0, 0.425, 0), Color("e8a010"))
			P.call(r, Toys.sph(0.035), Vector3(0, 0.4, 0), Color("8a5a2e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.012, 0.012, 0.2, 6), Vector3(0, 0.3, 0), Color("d8b070"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(0, 0.19, 0), Color("d8b070"), Vector3(1, 1.3, 1))
			P.call(r, Toys.box(Vector3(0.1, 0.03, 0.01)), Vector3(0, 0.55, 0.128), Color("fff4b0"), Vector3.ONE, Vector3(0, 0, 0.3), false, 0.5)
		"rope_coil":   # a big neat coil of sailor rope with a loose end tied in a knot
			for k in 5:
				P.call(r, Toys.cyl(0.32 - k * 0.02, 0.32 - k * 0.02, 0.05, 22), Vector3(0, 0.025 + k * 0.05, 0), Color("d8b070" if k % 2 == 0 else "c49a58"))
			P.call(r, Toys.cyl(0.13, 0.13, 0.255, 16), Vector3(0, 0.125, 0), Color("6a4a2a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cap(0.035, 0.36), Vector3(0.36, 0.05, 0.16), Color("d8b070"), Vector3.ONE, Vector3(PI / 2, 0.6, 0))
			P.call(r, Toys.sph(0.06), Vector3(0.48, 0.05, 0.34), Color("c49a58"))
		"lobster_pot":   # a wooden lobster pot with blue netting, a smiling little red lobster inside and a striped float on top
			P.call(r, Toys.box(Vector3(0.62, 0.05, 0.42)), Vector3(0, 0.025, 0), Color("8a5a2e"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.04, 0.38, 0.04)), Vector3(sx * 0.29, 0.21, sz * 0.19), Color("a0703a"))
			for yy in [0.07, 0.33]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.62, 0.03, 0.03)), Vector3(0, yy, sz * 0.19), Color("5ab8e8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.62, 0.035, 0.42)), Vector3(0, 0.41, 0), Color("a0703a"))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.17, 0.0), Color("e8413b"), Vector3(1.0, 0.9, 1.2))
			P.call(r, Toys.sph(0.06), Vector3(0, 0.15, -0.12), Color("e8413b"), Vector3(1.1, 0.7, 1))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.13, 0.2, 0.1), Color("e8413b"), Vector3(0.9, 0.8, 1.3))
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.04, 0.24, 0.1), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.016), Vector3(sx * 0.04, 0.24, 0.127), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(0, 0.17, 0.115), Color("7a1f2b"), Vector3(1.3, 0.5, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.006, 0.006, 0.26, 4), Vector3(0, 0.52, 0), Color("d8b070"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.09), Vector3(0, 0.56, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.092, 0.092, 0.05, 16), Vector3(0, 0.56, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"harbor_lantern":   # a sailor's lantern with a warm glowing light, a little pointy roof and a ring handle on top
			paint(r, Toys.cyl(0.17, 0.19, 0.08, 4), Vector3(0, 0.04, 0), Color("2a2f3a"), Vector3.ONE, Vector3(0, PI / 4, 0))
			P.call(r, Toys.box(Vector3(0.22, 0.32, 0.22)), Vector3(0, 0.25, 0), Color("ffd870"), Vector3.ONE, Vector3.ZERO, false, 1.1)
			P.call(r, Toys.sph(0.06), Vector3(0, 0.24, 0), Color("ff9a2a"), Vector3(1, 1.5, 1), Vector3.ZERO, false, 1.4)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					paint(r, Toys.box(Vector3(0.035, 0.34, 0.035)), Vector3(sx * 0.115, 0.25, sz * 0.115), Color("2a2f3a"))
			paint(r, Toys.cyl(0.17, 0.17, 0.04, 4), Vector3(0, 0.43, 0), Color("2a2f3a"), Vector3.ONE, Vector3(0, PI / 4, 0))
			paint(r, Toys.cyl(0.02, 0.15, 0.14, 4), Vector3(0, 0.52, 0), Color("2a2f3a"), Vector3.ONE, Vector3(0, PI / 4, 0))
			P.call(r, Toys.cyl(0.07, 0.07, 0.015, 14), Vector3(0, 0.66, 0), Color("ffc21e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.045, 0.045, 0.02, 14), Vector3(0, 0.66, 0), Color("2a2f3a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"dock_rug":   # a red and white striped rug with a wooden plank edge, like a seaside dock
			P.call(r, Toys.box(Vector3(1.2, 0.03, 0.9)), Vector3(0, 0.015, 0), Color("a0703a"))
			for k in 7:
				P.call(r, Toys.box(Vector3(0.14, 0.012, 0.76)), Vector3(-0.45 + k * 0.15, 0.036, 0), Color("e8413b" if k % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(1.2, 0.006, 0.01)), Vector3(0, 0.033, sz * 0.4), Color("6a4a2a"), Vector3.ONE, Vector3.ZERO, false)
		"toy_toilet":   # a shiny white toy toilet with blue water, the lid up, a tall tank and a silver flush handle
			P.call(r, Toys.cyl(0.12, 0.16, 0.24, 16), Vector3(0, 0.12, 0.04), Color("fdfdfd"), Vector3(1, 1, 1.15))
			P.call(r, Toys.cyl(0.24, 0.15, 0.2, 20), Vector3(0, 0.33, 0.04), Color("fdfdfd"), Vector3(1, 1, 1.2))
			P.call(r, Toys.cyl(0.25, 0.25, 0.04, 20), Vector3(0, 0.45, 0.04), Color("eef2f8"), Vector3(1, 1, 1.2))
			P.call(r, Toys.cyl(0.18, 0.18, 0.01, 20), Vector3(0, 0.472, 0.04), Color("6ac8f0"), Vector3(1, 1, 1.2), Vector3.ZERO, false, 0.2)
			P.call(r, Toys.box(Vector3(0.46, 0.44, 0.17)), Vector3(0, 0.6, -0.31), Color("fdfdfd"))
			P.call(r, Toys.box(Vector3(0.5, 0.05, 0.21)), Vector3(0, 0.845, -0.31), Color("eef2f8"))
			P.call(r, Toys.cyl(0.24, 0.24, 0.035, 20), Vector3(0, 0.7, -0.2), Color("f4f6fa"), Vector3(1, 1, 1.1), Vector3(PI / 2 - 0.12, 0, 0))
			P.call(r, Toys.box(Vector3(0.12, 0.035, 0.035)), Vector3(0.15, 0.76, -0.215), Color("c8ccd4"))
			P.call(r, Toys.sph(0.025), Vector3(0.21, 0.76, -0.215), Color("c8ccd4"))
			for k in 3:
				var sp := Vector3(-0.3 + k * 0.3, 0.95 - (k % 2) * 0.1, 0.1)
				P.call(r, Toys.box(Vector3(0.09, 0.02, 0.02)), sp, Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
				P.call(r, Toys.box(Vector3(0.02, 0.09, 0.02)), sp, Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"rubber_plunger":   # a big red rubber plunger with a happy face, a wooden handle and a red knob
			P.call(r, Toys.cyl(0.2, 0.21, 0.04, 20), Vector3(0, 0.02, 0), Color("c82a2e"))
			P.call(r, Toys.hemi(0.19), Vector3(0, 0.03, 0), Color("e8413b"), Vector3(1, 0.85, 1))
			P.call(r, Toys.sph(0.035), Vector3(-0.07, 0.14, 0.09), Color("ffa0a0"), Vector3(1, 0.6, 0.5), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.032), Vector3(sx * 0.058, 0.11, 0.135), Color("fdfdf4"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.017), Vector3(sx * 0.058, 0.107, 0.15), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(0, 0.06, 0.18), Color("7a1f2b"), Vector3(1.4, 0.5, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.035, 0.035, 0.62, 10), Vector3(0, 0.47, 0), Color("e0a868"))
			P.call(r, Toys.cyl(0.042, 0.042, 0.07, 10), Vector3(0, 0.74, 0), Color("c88a4a"))
			P.call(r, Toys.sph(0.065), Vector3(0, 0.82, 0), Color("e8413b"))
		"tp_tower":   # a pyramid of six fluffy toilet paper rolls with one loose paper end hanging down
			var tp := [[-0.23, 0.11], [0.0, 0.11], [0.23, 0.11], [-0.115, 0.33], [0.115, 0.33], [0.0, 0.55]]
			for q in tp:
				P.call(r, Toys.cyl(0.11, 0.11, 0.2, 18), Vector3(q[0], q[1], 0), Color("fdfdfd"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.042, 0.042, 0.205, 12), Vector3(q[0], q[1], 0), Color("c8a070"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(r, Toys.cyl(0.028, 0.028, 0.21, 10), Vector3(q[0], q[1], 0), Color("8a6a4a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.1, 0.16, 0.006)), Vector3(0.0, 0.47, 0.112), Color("f8f8f8"), Vector3.ONE, Vector3(0, 0, 0.05), false)
		"toothbrush_lamp":   # a giant blue toothbrush standing on a tile base, with a glowing swirl of striped toothpaste on top
			P.call(r, Toys.box(Vector3(0.36, 0.08, 0.36)), Vector3(0, 0.04, 0), Color("6ac0f0"))
			P.call(r, Toys.box(Vector3(0.3, 0.012, 0.3)), Vector3(0, 0.086, 0), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cap(0.075, 0.74), Vector3(0, 0.45, 0), Color("3a8ae8"))
			P.call(r, Toys.cap(0.078, 0.22), Vector3(0, 0.36, 0), Color("8ad8ff"))
			P.call(r, Toys.box(Vector3(0.4, 0.1, 0.16)), Vector3(0.1, 0.84, 0), Color("3a8ae8"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.06, 0.12, 0.13)), Vector3(-0.02 + k * 0.065, 0.95, 0), Color("fdfdfd"))
			var tc := ["fdfdfd", "3ab0f0", "fdfdfd", "ff6a8a", "fdfdfd"]
			for k in 5:
				P.call(r, Toys.sph(0.075 - k * 0.009), Vector3(-0.01 + k * 0.065, 1.05 + (k % 2) * 0.025 + k * 0.015, 0), Color(tc[k]), Vector3(1, 0.75, 1), Vector3.ZERO, k == 0, 0.7)
		"soap_stool":   # a comfy stool made of a giant soap bar on four shiny silver legs, with a little sparkle
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.03, 0.035, 0.14, 8), Vector3(sx * 0.19, 0.07, sz * 0.11), Color("c8ccd4"))
			paint(r, Toys.box(Vector3(0.56, 0.2, 0.36)), Vector3(0, 0.24, 0), Color("ff9ac8"))
			paint(r, Toys.cap(0.1, 0.56), Vector3(0, 0.24, 0.13), Color("ff9ac8"), Vector3(1, 1, 0.6), Vector3(0, 0, PI / 2))
			paint(r, Toys.cap(0.1, 0.56), Vector3(0, 0.24, -0.13), Color("ff9ac8"), Vector3(1, 1, 0.6), Vector3(0, 0, PI / 2))
			paint(r, Toys.box(Vector3(0.46, 0.025, 0.26)), Vector3(0, 0.35, 0), Color("ffc8e0"), Vector3.ONE, Vector3.ZERO, 1.15)
			P.call(r, Toys.box(Vector3(0.09, 0.02, 0.02)), Vector3(0.15, 0.42, 0.05), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
			P.call(r, Toys.box(Vector3(0.02, 0.09, 0.02)), Vector3(0.15, 0.42, 0.05), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"tile_rug":   # a blue and white tile rug with a shiny white edge, like a sparkly bathroom floor
			P.call(r, Toys.box(Vector3(1.1, 0.03, 1.1)), Vector3(0, 0.015, 0), Color("f4f8ff"))
			for ix in 5:
				for iz in 5:
					P.call(r, Toys.box(Vector3(0.18, 0.012, 0.18)), Vector3(-0.38 + ix * 0.19, 0.036, -0.38 + iz * 0.19), Color("4aa8e8" if (ix + iz) % 2 == 0 else "dff4ff"), Vector3.ONE, Vector3.ZERO, false)
		"pasta_pot":   # a silver pasta pot on a little stove with blue flames, noodles and popping bubbles
			P.call(r, Toys.box(Vector3(0.6, 0.18, 0.6)), Vector3(0, 0.09, 0), Color("3a3f4a"))
			P.call(r, Toys.cyl(0.05, 0.05, 0.02, 10), Vector3(-0.18, 0.12, 0.305), Color("e8413b"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.cyl(0.05, 0.05, 0.02, 10), Vector3(0.18, 0.12, 0.305), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for k in 6:
				var fa := k * TAU / 6.0
				P.call(r, Toys.cyl(0.0, 0.035, 0.08, 6), Vector3(cos(fa) * 0.16, 0.22, sin(fa) * 0.16), Color("5ab8ff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
			P.call(r, Toys.cyl(0.23, 0.21, 0.34, 20), Vector3(0, 0.42, 0), Color("c8d0dc"))
			P.call(r, Toys.cyl(0.25, 0.25, 0.04, 20), Vector3(0, 0.59, 0), Color("eef2f8"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.1, 0.04, 0.12)), Vector3(sx * 0.28, 0.52, 0), Color("23233a"))
			P.call(r, Toys.cyl(0.215, 0.215, 0.02, 20), Vector3(0, 0.6, 0), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
			for k in 6:
				var na := k * TAU / 6.0 + 0.3
				P.call(r, Toys.cap(0.016, 0.12 + (k % 2) * 0.06), Vector3(cos(na) * 0.245, 0.55, sin(na) * 0.245), Color("f2d27a"), Vector3.ONE, Vector3(0, 0, 0.2 if k % 2 == 0 else -0.2), false)
			for k in 5:
				P.call(r, Toys.cap(0.016, 0.2), Vector3(-0.1 + k * 0.05, 0.62, -0.05 + (k % 2) * 0.08), Color("f2d27a"), Vector3.ONE, Vector3(0.3, k * 0.7, PI / 2), false)
			var bu := [[-0.08, 0.68, 0.04, 0.04], [0.09, 0.72, -0.05, 0.035], [0.0, 0.8, 0.02, 0.03], [-0.04, 0.9, -0.04, 0.022]]
			for q in bu:
				P.call(r, Toys.sph(q[3]), Vector3(q[0], q[1], q[2]), Color("ffffff"), Vector3.ONE, Vector3.ZERO, true, 0.3)
		"cheese_grater":   # a tall shiny cheese grater with a black handle, a cheese block and a pile of cheese
			P.call(r, Toys.cyl(0.11, 0.17, 0.6, 4), Vector3(0, 0.3, 0), Color("c8d0dc"), Vector3.ONE, Vector3(0, PI / 4, 0))
			for row in 5:
				for col in 3:
					P.call(r, Toys.box(Vector3(0.035, 0.018, 0.01)), Vector3(-0.06 + col * 0.06, 0.1 + row * 0.1, 0.165 - row * 0.012), Color("4a5060"), Vector3.ONE, Vector3(0.1, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.1, 0.03, 0.1)), Vector3(0, 0.61, 0), Color("dce4ee"))
			P.call(r, Toys.cap(0.035, 0.24), Vector3(0, 0.68, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.015, 0.015, 0.08, 6), Vector3(sx * 0.09, 0.64, 0), Color("dce4ee"))
			P.call(r, Toys.box(Vector3(0.2, 0.14, 0.16)), Vector3(0.3, 0.07, 0.05), Color("ffd23a"), Vector3.ONE, Vector3(0, 0.3, 0))
			P.call(r, Toys.sph(0.025), Vector3(0.28, 0.1, 0.14), Color("e0a82a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.02), Vector3(0.34, 0.05, 0.13), Color("e0a82a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.hemi(0.12), Vector3(-0.12, 0.0, 0.22), Color("ffe27a"), Vector3(1, 0.6, 1))
			for k in 6:
				P.call(r, Toys.box(Vector3(0.06, 0.012, 0.012)), Vector3(-0.15 + (k % 3) * 0.04, 0.05 + (k / 3) * 0.02, 0.2 + (k % 2) * 0.05), Color("f2c94a"), Vector3.ONE, Vector3(0, k * 0.9, 0), false)
		"fork_lamp":   # a giant silver fork lamp with a glowing twirl of spaghetti and a meatball on its prongs
			P.call(r, Toys.cyl(0.2, 0.24, 0.06, 20), Vector3(0, 0.03, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.04, 0.05, 0.62, 10), Vector3(0, 0.37, 0), Color("dce4ee"))
			P.call(r, Toys.box(Vector3(0.28, 0.08, 0.05)), Vector3(0, 0.72, 0), Color("dce4ee"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.04, 0.34, 0.04)), Vector3(-0.12 + k * 0.08, 0.93, 0), Color("dce4ee"))
			P.call(r, Toys.sph(0.2), Vector3(0, 0.92, 0), Color("ffe08a"), Vector3(1, 0.75, 0.75), Vector3.ZERO, true, 0.7)
			for k in 4:
				P.call(r, Toys.cyl(0.205 - k * 0.01, 0.205 - k * 0.01, 0.025, 20), Vector3(0, 0.82 + k * 0.065, 0), Color("e8c060"), Vector3(1, 1, 0.78), Vector3(0, 0, 0.12 if k % 2 == 0 else -0.12), false, 0.4)
			P.call(r, Toys.sph(0.09), Vector3(0, 1.17, 0), Color("8a4a2a"))
			P.call(r, Toys.sph(0.04), Vector3(0.02, 1.26, 0), Color("4aa83a"), Vector3(1.4, 0.35, 0.7), Vector3.ZERO, false)
		"meatball_beanbag":   # a big squishy brown meatball beanbag with a splash of tomato sauce and a basil leaf on top
			P.call(r, Toys.sph(0.36), Vector3(0, 0.28, 0), Color("8a4a2a"), Vector3(1, 0.78, 1))
			var bm := [[0.2, 0.36, 0.2], [-0.24, 0.3, 0.15], [0.05, 0.22, 0.32], [-0.1, 0.42, -0.2], [0.25, 0.2, -0.18], [-0.28, 0.18, -0.08]]
			for q in bm:
				P.call(r, Toys.sph(0.04), Vector3(q[0], q[1], q[2]), Color("6a3a20"), Vector3(1, 0.7, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.22), Vector3(0, 0.5, 0), Color("e8413b"), Vector3(1, 0.3, 1))
			for k in 4:
				var da := k * TAU / 4.0 + 0.4
				P.call(r, Toys.sph(0.05), Vector3(cos(da) * 0.2, 0.46, sin(da) * 0.2), Color("e8413b"), Vector3(1, 1.4, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.08), Vector3(0.03, 0.56, 0), Color("4aa83a"), Vector3(1.5, 0.3, 0.7), Vector3(0, 0.5, 0.15))
		"tomato_stool":   # a squashy round red tomato to sit on, with a green leafy star and a little stem on top
			P.call(r, Toys.sph(0.24), Vector3(0, 0.2, 0), Color("e8413b"), Vector3(1, 0.8, 1))
			P.call(r, Toys.sph(0.06), Vector3(-0.1, 0.27, 0.16), Color("ff8a7a"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
			for k in 5:
				var la := k * TAU / 5.0
				P.call(r, Toys.sph(0.07), Vector3(cos(la) * 0.08, 0.38, sin(la) * 0.08), Color("4aa83a"), Vector3(1.5, 0.25, 0.6), Vector3(0, -la, 0), false)
			P.call(r, Toys.cyl(0.015, 0.02, 0.07, 6), Vector3(0, 0.42, 0), Color("3f8a2a"))
		"picnic_rug":   # a red and white checked picnic cloth to have a pasta picnic on
			P.call(r, Toys.box(Vector3(1.1, 0.03, 1.1)), Vector3(0, 0.015, 0), Color("fdfdf4"))
			for ix in 6:
				for iz in 6:
					if (ix + iz) % 2 == 0:
						P.call(r, Toys.box(Vector3(0.18, 0.012, 0.18)), Vector3(-0.45 + ix * 0.18, 0.036, -0.45 + iz * 0.18), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"diner_jukebox":   # a red and gold jukebox with a rainbow arch on top, a window full of records, a speaker and coloured buttons
			P.call(r, Toys.box(Vector3(0.56, 0.08, 0.36)), Vector3(0, 0.04, 0), Color("8a5a2e"))
			P.call(r, Toys.box(Vector3(0.52, 0.56, 0.32)), Vector3(0, 0.36, 0), Color("e8413b"))
			var ja := ["ff5a5a", "ffb02e", "ffd23a", "5ec04a", "3a8ae8"]
			for k in 5:
				P.call(r, Toys.cyl(0.26 - k * 0.035, 0.26 - k * 0.035, 0.33 + k * 0.004, 20), Vector3(0, 0.64, 0), Color(ja[k]), Vector3.ONE, Vector3(PI / 2, 0, 0), k == 0)
			P.call(r, Toys.cyl(0.1, 0.1, 0.35, 16), Vector3(0, 0.64, 0), Color("fff4c8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.6)
			P.call(r, Toys.box(Vector3(0.36, 0.2, 0.02)), Vector3(0, 0.48, 0.165), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.cyl(0.055, 0.055, 0.01, 14), Vector3(-0.11 + k * 0.11, 0.48, 0.178), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(r, Toys.cyl(0.02, 0.02, 0.012, 10), Vector3(-0.11 + k * 0.11, 0.48, 0.182), Color(["e8413b", "ffd23a", "3a8ae8"][k]), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for k in 4:
				P.call(r, Toys.sph(0.025), Vector3(-0.15 + k * 0.1, 0.34, 0.17), Color(ja[k]), Vector3(1, 1, 0.5), Vector3.ZERO, false, 0.4)
			P.call(r, Toys.box(Vector3(0.4, 0.18, 0.02)), Vector3(0, 0.18, 0.165), Color("ffc83a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.36, 0.014, 0.01)), Vector3(0, 0.12 + k * 0.04, 0.178), Color("8a5a2e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cap(0.02, 0.1), Vector3(0.3, 0.9, 0.0), Color("23233a"), Vector3.ONE, Vector3(0, 0, -0.2), false)
			P.call(r, Toys.sph(0.035), Vector3(0.28, 0.84, 0.0), Color("23233a"), Vector3(1.2, 0.9, 1), Vector3.ZERO, false)
		"shake_lamp":   # a giant glowing strawberry milkshake lamp with whipped cream, a cherry and a striped straw
			P.call(r, Toys.cyl(0.16, 0.2, 0.06, 18), Vector3(0, 0.03, 0), Color("dce4ee"))
			P.call(r, Toys.cyl(0.03, 0.05, 0.14, 10), Vector3(0, 0.13, 0), Color("dce4ee"))
			P.call(r, Toys.cyl(0.2, 0.09, 0.5, 18), Vector3(0, 0.45, 0), Color("ffa8cc"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.cyl(0.205, 0.205, 0.04, 18), Vector3(0, 0.69, 0), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.18), Vector3(0, 0.74, 0), Color("fdfdf4"), Vector3(1, 0.6, 1))
			P.call(r, Toys.sph(0.12), Vector3(0, 0.82, 0), Color("fdfdf4"), Vector3(1, 0.7, 1))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.91, 0), Color("e8213b"), Vector3.ONE, Vector3.ZERO, true, 0.3)
			P.call(r, Toys.cyl(0.006, 0.006, 0.06, 5), Vector3(0.01, 0.97, 0), Color("4a8a2a"), Vector3.ONE, Vector3(0, 0, -0.4), false)
			for k in 4:
				P.call(r, Toys.cyl(0.022, 0.022, 0.08, 8), Vector3(0.1 + k * 0.022, 0.8 + k * 0.07, -0.05), Color("e8413b" if k % 2 == 0 else "ffffff"), Vector3.ONE, Vector3(0, 0, -0.3))
		"fries_stand":   # a little fries cart with a red and white striped roof, two wheels and a giant box of golden fries on top
			paint(r, Toys.box(Vector3(0.7, 0.4, 0.4)), Vector3(0, 0.32, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.72, 0.04, 0.42)), Vector3(0, 0.53, 0), Color("dce4ee"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.12, 0.12, 0.05, 16), Vector3(sx * 0.24, 0.12, 0.22), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.04, 0.04, 0.06, 10), Vector3(sx * 0.24, 0.12, 0.23), Color("dce4ee"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(r, Toys.cyl(0.02, 0.02, 0.5, 8), Vector3(sx * 0.32, 0.8, -0.15), Color("dce4ee"))
			for k in 6:
				P.call(r, Toys.box(Vector3(0.14, 0.04, 0.5)), Vector3(-0.35 + k * 0.14, 1.07, -0.05), Color("e8413b" if k % 2 == 0 else "ffffff"), Vector3.ONE, Vector3(0.18, 0, 0))
			P.call(r, Toys.box(Vector3(0.24, 0.24, 0.18)), Vector3(0, 0.67, 0.02), Color("e8413b"))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.67, 0.115), Color("ffd23a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			for k in 7:
				P.call(r, Toys.box(Vector3(0.032, 0.2, 0.032)), Vector3(-0.09 + k * 0.03, 0.83 + (k % 3) * 0.025, 0.0 + (k % 2) * 0.05), Color("ffc83a"), Vector3.ONE, Vector3(0, 0, -0.25 + (k % 4) * 0.15))
		"diner_booth":   # a comfy diner booth: two padded benches, a white table, a burger and sauce bottles
			for sz in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.8, 0.22, 0.26)), Vector3(0, 0.11, sz * 0.36), Color("e8413b"))
				paint(r, Toys.box(Vector3(0.8, 0.5, 0.1)), Vector3(0, 0.45, sz * 0.47), Color("e8413b"))
				P.call(r, Toys.cap(0.05, 0.8), Vector3(0, 0.7, sz * 0.47), Color("dce4ee"), Vector3.ONE, Vector3(0, 0, PI / 2))
				P.call(r, Toys.box(Vector3(0.82, 0.03, 0.27)), Vector3(0, 0.235, sz * 0.36), Color("dce4ee"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.04, 0.12, 0.42, 12), Vector3(0, 0.21, 0), Color("dce4ee"))
			P.call(r, Toys.box(Vector3(0.66, 0.05, 0.4)), Vector3(0, 0.44, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.67, 0.025, 0.41)), Vector3(0, 0.41, 0), Color("dce4ee"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.03, 0.035, 0.12, 10), Vector3(0.2, 0.525, 0.05), Color("e8413b"))
			P.call(r, Toys.cyl(0.008, 0.03, 0.04, 8), Vector3(0.2, 0.605, 0.05), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.03, 0.035, 0.12, 10), Vector3(0.27, 0.525, -0.03), Color("ffd23a"))
			P.call(r, Toys.cyl(0.008, 0.03, 0.04, 8), Vector3(0.27, 0.605, -0.03), Color("e8413b"))
			P.call(r, Toys.cyl(0.11, 0.1, 0.015, 16), Vector3(-0.12, 0.475, 0), Color("ffffff"))
			P.call(r, Toys.cyl(0.07, 0.065, 0.025, 14), Vector3(-0.12, 0.495, 0), Color("e8a850"))
			P.call(r, Toys.cyl(0.075, 0.075, 0.02, 14), Vector3(-0.12, 0.515, 0), Color("7a4426"))
			P.call(r, Toys.hemi(0.07), Vector3(-0.12, 0.525, 0), Color("f0b058"), Vector3(1, 0.8, 1))
		"ketchup_bottle":   # a giant red ketchup bottle with a white cap, a tomato label, a happy face and a splat
			P.call(r, Toys.cyl(0.18, 0.19, 0.5, 18), Vector3(0, 0.25, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.18), Vector3(0, 0.5, 0), Color("e8413b"), Vector3(1, 0.7, 1))
			P.call(r, Toys.cyl(0.09, 0.1, 0.08, 14), Vector3(0, 0.63, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.015, 0.06, 0.14, 12), Vector3(0, 0.74, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.19, 0.195, 0.16, 18), Vector3(0, 0.22, 0), Color("fdfdf4"), Vector3(1, 1, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(0, 0.22, 0.18), Color("e8413b"), Vector3(1, 0.9, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.03, 0.02, 0.02)), Vector3(0, 0.28, 0.2), Color("5ec04a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.028), Vector3(sx * 0.06, 0.4, 0.17), Color("23233a"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.009), Vector3(sx * 0.06 - 0.008, 0.41, 0.183), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(0, 0.345, 0.168), Color("7a1f2b"), Vector3(1.2, 0.5, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.12, 0.12, 0.012, 16), Vector3(0.24, 0.006, 0.16), Color("e8413b"), Vector3(1, 1, 0.7), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.035), Vector3(0.33, 0.012, 0.12), Color("e8413b"), Vector3(1, 0.4, 1), Vector3.ZERO, false)
		"checker_rug":   # a black and white checker rug with a red edge, like a diner floor
			P.call(r, Toys.box(Vector3(1.1, 0.03, 1.1)), Vector3(0, 0.015, 0), Color("e8413b"))
			for ix in 5:
				for iz in 5:
					P.call(r, Toys.box(Vector3(0.19, 0.012, 0.19)), Vector3(-0.38 + ix * 0.19, 0.036, -0.38 + iz * 0.19), Color("23233a" if (ix + iz) % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"toy_ukulele":   # a little yellow ukulele standing on a stand, with four strings and a pink flower
			P.call(r, Toys.box(Vector3(0.36, 0.04, 0.24)), Vector3(0, 0.02, 0), Color("8a5a2e"))
			P.call(r, Toys.box(Vector3(0.04, 0.2, 0.04)), Vector3(0, 0.12, -0.08), Color("8a5a2e"))
			P.call(r, Toys.cyl(0.17, 0.17, 0.06, 20), Vector3(0, 0.2, 0), Color("ffc23a"), Vector3(1, 1, 1.1), Vector3(PI / 2 - 0.15, 0, 0))
			P.call(r, Toys.cyl(0.13, 0.13, 0.06, 20), Vector3(0, 0.39, -0.03), Color("ffc23a"), Vector3(1, 1, 1.1), Vector3(PI / 2 - 0.15, 0, 0))
			P.call(r, Toys.cyl(0.05, 0.05, 0.065, 16), Vector3(0, 0.3, 0.0), Color("3a2414"), Vector3.ONE, Vector3(PI / 2 - 0.15, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.07, 0.3, 0.035)), Vector3(0, 0.6, -0.06), Color("8a5a2e"), Vector3.ONE, Vector3(-0.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.1, 0.1, 0.04)), Vector3(0, 0.78, -0.09), Color("6a3e1e"), Vector3.ONE, Vector3(-0.15, 0, 0))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.006, 0.55, 0.006)), Vector3(-0.024 + k * 0.016, 0.5, 0.0), Color("fdfdf4"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.1, 0.02, 0.02)), Vector3(0, 0.15, 0.04), Color("6a3e1e"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
			for k in 5:
				var ua := k * TAU / 5.0
				P.call(r, Toys.sph(0.03), Vector3(0.1 + cos(ua) * 0.03, 0.14 + sin(ua) * 0.03, 0.06), Color("ff6ab4"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.018), Vector3(0.1, 0.14, 0.07), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"smiling_tiki":   # a smiling carved wooden tiki statue with big happy eyes, rosy cheeks and leaves on its head
			P.call(r, Toys.cyl(0.24, 0.26, 0.08, 16), Vector3(0, 0.04, 0), Color("8a5a2e"))
			P.call(r, Toys.box(Vector3(0.36, 0.66, 0.3)), Vector3(0, 0.41, 0), Color("c08040"))
			P.call(r, Toys.box(Vector3(0.38, 0.05, 0.32)), Vector3(0, 0.2, 0), Color("26b0a0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.38, 0.05, 0.32)), Vector3(0, 0.72, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.32, 0.04, 0.04)), Vector3(0, 0.63, 0.15), Color("7a4a22"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.08, 0.55, 0.15), Color("fdfdf4"), Vector3(1.1, 0.9, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.08, 0.545, 0.18), Color("2b2233"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.012), Vector3(sx * 0.08 - 0.01, 0.56, 0.195), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.13, 0.43, 0.15), Color("ff8a6a"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.05, 0.16, 0.1)), Vector3(sx * 0.2, 0.33, 0.04), Color("a86a32"))
			P.call(r, Toys.box(Vector3(0.05, 0.09, 0.05)), Vector3(0, 0.47, 0.16), Color("9a6230"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.09), Vector3(0, 0.36, 0.15), Color("5a2a18"), Vector3(1.4, 0.55, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.17, 0.025, 0.02)), Vector3(0, 0.375, 0.185), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.035), Vector3(0, 0.34, 0.18), Color("ff7a9a"), Vector3(1.4, 0.6, 0.5), Vector3.ZERO, false)
			for k in 5:
				var la := -1.0 + k * 0.5
				P.call(r, Toys.cap(0.05, 0.32), Vector3(-sin(la) * 0.15, 0.76 + cos(la) * 0.15, 0), Color("4ec04a") if k % 2 == 0 else Color("2f9a3a"), Vector3(1, 1, 0.35), Vector3(0, 0, la))
		"coconut_drink":   # a half coconut full of pink juice, with a bendy straw, a paper umbrella and a lime slice
			P.call(r, Toys.hemi(0.18), Vector3(0, 0.18, 0), Color("6a3e1e"), Vector3(1, -1, 1))
			P.call(r, Toys.cyl(0.165, 0.165, 0.02, 20), Vector3(0, 0.18, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.14, 0.14, 0.025, 20), Vector3(0, 0.185, 0), Color("ff7aa8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.06, 0.07, 0.04, 12), Vector3(0, 0.02, 0), Color("5a3418"))
			P.call(r, Toys.cyl(0.012, 0.012, 0.26, 8), Vector3(0.05, 0.3, 0.02), Color("5ab8ff"), Vector3.ONE, Vector3(0, 0, -0.25))
			P.call(r, Toys.cyl(0.012, 0.012, 0.08, 8), Vector3(0.1, 0.44, 0.02), Color("5ab8ff"), Vector3.ONE, Vector3(0, 0, -1.3))
			P.call(r, Toys.cyl(0.006, 0.006, 0.26, 6), Vector3(-0.07, 0.3, -0.03), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, 0.2), false)
			P.call(r, Toys.cyl(0.0, 0.11, 0.06, 10), Vector3(-0.1, 0.43, -0.03), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, 0.2))
			P.call(r, Toys.cyl(0.07, 0.07, 0.02, 14), Vector3(0.15, 0.18, 0.06), Color("7ad04a"), Vector3.ONE, Vector3(PI / 2, 0.5, 0))
			P.call(r, Toys.cyl(0.055, 0.055, 0.022, 14), Vector3(0.15, 0.18, 0.06), Color("d8f0a0"), Vector3.ONE, Vector3(PI / 2, 0.5, 0), false)
		"little_straw_hut":   # a little round island hut with painted walls, a round door and a shaggy straw roof
			P.call(r, Toys.cyl(0.4, 0.42, 0.06, 18), Vector3(0, 0.03, 0), Color("c8955a"))
			paint(r, Toys.cyl(0.32, 0.34, 0.48, 18), Vector3(0, 0.3, 0), Color("ffb070"))
			P.call(r, Toys.box(Vector3(0.16, 0.26, 0.04)), Vector3(0, 0.19, 0.32), Color("6a3e1e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.08, 0.08, 0.04, 14), Vector3(0, 0.32, 0.32), Color("6a3e1e"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.1, 0.1, 0.04)), Vector3(sx * 0.22, 0.36, 0.25), Color("8adcff"), Vector3.ONE, Vector3(0, sx * 0.6, 0), false)
			P.call(r, Toys.cyl(0.0, 0.5, 0.42, 18), Vector3(0, 0.74, 0), Color("e8c060"))
			P.call(r, Toys.cyl(0.5, 0.52, 0.05, 18), Vector3(0, 0.54, 0), Color("d8a848"))
			for k in 3:
				P.call(r, Toys.cyl(0.42 - k * 0.13, 0.43 - k * 0.13, 0.025, 18), Vector3(0, 0.6 + k * 0.1, 0), Color("c8963a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(0, 0.96, 0), Color("ff6ab4"))
		"pineapple_lamp":   # a glowing golden pineapple lamp with a criss-cross pattern and a green leafy top
			P.call(r, Toys.cyl(0.13, 0.15, 0.05, 16), Vector3(0, 0.025, 0), Color("8a5a2e"))
			P.call(r, Toys.sph(0.17), Vector3(0, 0.27, 0), Color("ffc23a"), Vector3(1, 1.3, 1), Vector3.ZERO, true, 0.5)
			for k in 8:
				var pa := k * TAU / 8.0
				for j in 3:
					var py := 0.15 + j * 0.11
					var pr := 0.17 * sqrt(maxf(0.0, 1.0 - pow((py - 0.27) / 0.221, 2.0)))
					P.call(r, Toys.sph(0.018), Vector3(cos(pa + j * 0.4) * pr, py, sin(pa + j * 0.4) * pr), Color("d8862a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 7:
				var la := k * TAU / 7.0
				P.call(r, Toys.cap(0.04, 0.28), Vector3(cos(la) * 0.05, 0.6, sin(la) * 0.05), Color("4ec04a") if k % 2 == 0 else Color("2f9a3a"), Vector3(0.4, 1, 1), Vector3(0, -la, -0.4))
			P.call(r, Toys.cap(0.04, 0.3), Vector3(0, 0.62, 0), Color("3ab04a"), Vector3(1, 1, 0.4))
		"surf_rug":   # a long surfboard rug in sunny orange with a teal stripe and a pink flower
			P.call(r, Toys.box(Vector3(0.42, 0.04, 0.6)), Vector3(0, 0.02, 0), Color("ff9a3a"))
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.21, 0.21, 0.04, 24), Vector3(0, 0.02, sz * 0.3), Color("ff9a3a"), Vector3(1, 1, 1.5))
			P.call(r, Toys.box(Vector3(0.07, 0.012, 1.08)), Vector3(0, 0.045, 0), Color("26b0a0"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.025, 0.012, 0.92)), Vector3(sx * 0.08, 0.045, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				var ra := k * TAU / 5.0
				P.call(r, Toys.cyl(0.05, 0.05, 0.012, 12), Vector3(cos(ra) * 0.06, 0.052, 0.28 + sin(ra) * 0.06), Color("ff6ab4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.04, 0.04, 0.014, 12), Vector3(0, 0.058, 0.28), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"sniffly_daisy":   # a terracotta pot with a big white daisy with a sleepy little face, about to sneeze
			P.call(r, Toys.cyl(0.2, 0.15, 0.28, 16), Vector3(0, 0.14, 0), Color("d8743a"))
			P.call(r, Toys.cyl(0.22, 0.22, 0.06, 16), Vector3(0, 0.28, 0), Color("c8622a"))
			P.call(r, Toys.cyl(0.19, 0.19, 0.02, 16), Vector3(0, 0.305, 0), Color("6a4226"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.025, 0.03, 0.36, 8), Vector3(0, 0.48, 0), Color("3aa83a"))
			P.call(r, Toys.sph(0.09), Vector3(0.08, 0.4, 0), Color("4cc04a"), Vector3(1.3, 0.3, 0.6), Vector3(0, 0, 0.5))
			P.call(r, Toys.sph(0.08), Vector3(-0.07, 0.46, 0), Color("4cc04a"), Vector3(1.3, 0.3, 0.6), Vector3(0, 0, -0.5))
			for k in 10:
				var da := k * TAU / 10.0
				P.call(r, Toys.sph(0.07), Vector3(sin(da) * 0.15, 0.7 + cos(da) * 0.15, 0.0), Color("fdfdf4"), Vector3(0.6, 1.3, 0.3), Vector3(0, 0, -da))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.7, 0.02), Color("ffd23a"), Vector3(1, 1, 0.55))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.035, 0.012, 0.01)), Vector3(sx * 0.035, 0.725, 0.075), Color("2b2233"), Vector3.ONE, Vector3(0, 0, sx * 0.45), false)
				P.call(r, Toys.sph(0.016), Vector3(sx * 0.06, 0.685, 0.068), Color("ff8a8a"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.018), Vector3(0, 0.67, 0.075), Color("c8323a"), Vector3(1, 0.8, 0.4), Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.sph(0.025 - k * 0.005), Vector3(0.14 + k * 0.05, 0.86 + k * 0.05, 0.04), Color("ffe04a"), Vector3.ONE, Vector3.ZERO, false)
		"splishy_can":   # a big watering can with a long spout, a round sprinkler head and a few water drops
			paint(r, Toys.cyl(0.2, 0.22, 0.4, 16), Vector3(0, 0.2, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.21, 0.21, 0.035, 16), Vector3(0, 0.4, 0), Color("d8dde6"))
			P.call(r, Toys.cyl(0.225, 0.225, 0.03, 16), Vector3(0, 0.05, 0), Color("d8dde6"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.03, 0.045, 0.42, 8), Vector3(0.28, 0.32, 0), Color("3a8ae8"), Vector3.ONE, Vector3(0, 0, -0.85))
			P.call(r, Toys.cyl(0.08, 0.045, 0.06, 12), Vector3(0.44, 0.47, 0), Color("d8dde6"), Vector3.ONE, Vector3(0, 0, -0.85))
			P.call(r, Toys.box(Vector3(0.3, 0.045, 0.05)), Vector3(-0.08, 0.53, 0), Color("d8dde6"))
			P.call(r, Toys.box(Vector3(0.045, 0.14, 0.05)), Vector3(-0.21, 0.47, 0), Color("d8dde6"))
			for k in 3:
				P.call(r, Toys.sph(0.025), Vector3(0.53 + k * 0.03, 0.4 - k * 0.09, -0.04 + k * 0.04), Color("8ad8ff"), Vector3(1, 1.4, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(0, 0.22, 0.2), Color("ffd23a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.022), Vector3(0, 0.22, 0.215), Color("f08a1a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
		"bird_bath":   # a stone bird bath with blue water and a little round yellow bird sitting on the rim
			P.call(r, Toys.cyl(0.2, 0.24, 0.08, 16), Vector3(0, 0.04, 0), Color("b8b4aa"))
			P.call(r, Toys.cyl(0.08, 0.11, 0.5, 12), Vector3(0, 0.33, 0), Color("c8c4ba"))
			P.call(r, Toys.cyl(0.34, 0.14, 0.14, 20), Vector3(0, 0.63, 0), Color("c8c4ba"))
			P.call(r, Toys.cyl(0.3, 0.3, 0.02, 20), Vector3(0, 0.69, 0), Color("6ac0f0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(-0.1, 0.705, 0.08), Color("ffffff"), Vector3(1, 0.3, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.08), Vector3(0.24, 0.77, 0.12), Color("ffd23a"))
			P.call(r, Toys.sph(0.06), Vector3(0.24, 0.86, 0.15), Color("ffd23a"))
			P.call(r, Toys.cyl(0.0, 0.02, 0.05, 6), Vector3(0.24, 0.85, 0.22), Color("f08a1a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.013), Vector3(0.24 + sx * 0.03, 0.88, 0.2), Color("2b2233"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.035), Vector3(0.24 + sx * 0.07, 0.77, 0.12), Color("f0c020"), Vector3(0.5, 1, 1.2), Vector3.ZERO, false)
		"ladybug_stool":   # a round red ladybug seat with black spots, a black head with friendly eyes and little legs
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.03, 0.03, 0.16, 8), Vector3(sx * 0.17, 0.08, sz * 0.15), Color("2b2233"))
			P.call(r, Toys.hemi(0.3), Vector3(0, 0.15, 0), Color("e8413b"), Vector3(1, 0.85, 1.1))
			P.call(r, Toys.cyl(0.3, 0.3, 0.03, 20), Vector3(0, 0.15, 0), Color("2b2233"), Vector3(1, 1, 1.1), Vector3.ZERO, false)
			for s in [[0.12, 0.36, 0.05], [-0.12, 0.36, 0.05], [0.16, 0.3, -0.13], [-0.16, 0.3, -0.13], [0.2, 0.27, 0.16], [-0.2, 0.27, 0.16]]:
				P.call(r, Toys.sph(0.05), Vector3(s[0], s[1], s[2]), Color("2b2233"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.13), Vector3(0, 0.22, 0.32), Color("2b2233"), Vector3(1.1, 0.85, 0.8))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.045), Vector3(sx * 0.055, 0.26, 0.41), Color("ffffff"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.022), Vector3(sx * 0.055, 0.255, 0.43), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.008, 0.008, 0.12, 5), Vector3(sx * 0.06, 0.36, 0.36), Color("2b2233"), Vector3.ONE, Vector3(0.4, 0, sx * -0.4), false)
				P.call(r, Toys.sph(0.02), Vector3(sx * 0.085, 0.415, 0.385), Color("2b2233"), Vector3.ONE, Vector3.ZERO, false)
		"flower_bench":   # a wooden garden bench with a flower box full of pink, yellow and white flowers at each end
			paint(r, Toys.box(Vector3(0.9, 0.06, 0.32)), Vector3(0, 0.34, 0), Color("c8884a"))
			paint(r, Toys.box(Vector3(0.9, 0.2, 0.05)), Vector3(0, 0.55, -0.15), Color("c8884a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 0.34, 0.28)), Vector3(sx * 0.36, 0.17, 0), Color("8a5a3a"))
				P.call(r, Toys.box(Vector3(0.05, 0.3, 0.05)), Vector3(sx * 0.36, 0.5, -0.15), Color("8a5a3a"))
				P.call(r, Toys.box(Vector3(0.22, 0.2, 0.3)), Vector3(sx * 0.6, 0.1, 0), Color("d8743a"))
				P.call(r, Toys.box(Vector3(0.2, 0.02, 0.28)), Vector3(sx * 0.6, 0.2, 0), Color("6a4226"), Vector3.ONE, Vector3.ZERO, false)
				var fc := ["ff6aa8", "ffd23a", "fdfdf4", "ff6aa8"]
				for k in 4:
					var fx: float = sx * 0.6 + (-0.05 if k % 2 == 0 else 0.05)
					var fz: float = 0.08 if k >= 2 else -0.08
					P.call(r, Toys.cyl(0.01, 0.01, 0.12, 5), Vector3(fx, 0.26, fz), Color("3aa83a"), Vector3.ONE, Vector3.ZERO, false)
					P.call(r, Toys.sph(0.05), Vector3(fx, 0.33, fz), Color(fc[k]), Vector3(1, 0.6, 1))
					P.call(r, Toys.sph(0.02), Vector3(fx, 0.36, fz), Color("f08a1a"), Vector3.ONE, Vector3.ZERO, false)
		"petal_rug":   # a round flower-shaped rug: pink petals round a sunny yellow middle
			for k in 8:
				var ra := k * TAU / 8.0
				P.call(r, Toys.cyl(0.2, 0.2, 0.03, 18), Vector3(cos(ra) * 0.36, 0.015, sin(ra) * 0.36), Color("ff8ac0"), Vector3(1.3, 1, 0.85), Vector3(0, -ra, 0))
			P.call(r, Toys.cyl(0.36, 0.36, 0.035, 24), Vector3(0, 0.018, 0), Color("ffb0d8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.22, 0.22, 0.04, 24), Vector3(0, 0.02, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 8:
				var rb := k * TAU / 8.0 + 0.4
				P.call(r, Toys.cyl(0.022, 0.022, 0.01, 8), Vector3(cos(rb) * 0.13, 0.045, sin(rb) * 0.13), Color("f08a1a"), Vector3.ONE, Vector3.ZERO, false)
		"wheee_sled":   # a little sled with a curled-up front, shiny runners and a yellow pull rope
			paint(r, Toys.box(Vector3(0.42, 0.06, 0.76)), Vector3(0, 0.2, -0.04), Color("e8413b"))
			paint(r, Toys.cyl(0.08, 0.08, 0.42, 14), Vector3(0, 0.27, 0.36), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.43, 0.065, 0.02)), Vector3(0, 0.2, -0.3 + k * 0.22), Color("8a3a2a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.04, 0.04, 0.86)), Vector3(sx * 0.17, 0.02, 0.0), Color("b8c0cc"))
				P.call(r, Toys.cyl(0.07, 0.07, 0.04, 14), Vector3(sx * 0.17, 0.09, 0.42), Color("b8c0cc"), Vector3.ONE, Vector3(0, 0, PI / 2))
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.03, 0.17, 0.03)), Vector3(sx * 0.17, 0.1, sz * 0.26), Color("b8c0cc"))
			P.call(r, Toys.cyl(0.012, 0.012, 0.36, 6), Vector3(0, 0.27, 0.6), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2 + 0.25, 0, 0), false)
			P.call(r, Toys.sph(0.03), Vector3(0, 0.23, 0.78), Color("ffd23a"))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.235, -0.05), Color("ffd23a"), Vector3(1, 0.3, 1), Vector3.ZERO, false)
		"snowball_pile":   # a pyramid of snowballs on a wooden tray, and the top snowball has a happy face
			P.call(r, Toys.box(Vector3(0.6, 0.08, 0.6)), Vector3(0, 0.04, 0), Color("b07a44"))
			P.call(r, Toys.box(Vector3(0.62, 0.025, 0.62)), Vector3(0, 0.08, 0), Color("8a5a2a"), Vector3.ONE, Vector3.ZERO, false)
			for ix in 3:
				for iz in 3:
					P.call(r, Toys.sph(0.09), Vector3(-0.18 + ix * 0.18, 0.17, -0.18 + iz * 0.18), Color("fdfdff"))
			for ix in 2:
				for iz in 2:
					P.call(r, Toys.sph(0.09), Vector3(-0.09 + ix * 0.18, 0.31, -0.09 + iz * 0.18), Color("f4f8ff"))
			P.call(r, Toys.sph(0.095), Vector3(0, 0.45, 0), Color("fdfdff"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.016), Vector3(sx * 0.03, 0.47, 0.085), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.017), Vector3(sx * 0.055, 0.44, 0.08), Color("ff9ab8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.sph(0.01), Vector3(-0.02 + k * 0.02, 0.43 - (k % 2) * 0.008, 0.093), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"snowball_wall":   # a little curved fort wall made of stacked round snowballs, with a red flag
			for k in 5:
				var x := -0.44 + k * 0.22
				P.call(r, Toys.sph(0.12), Vector3(x, 0.11, -x * x * 0.5), Color("fdfdff"))
			for k in 4:
				var x := -0.33 + k * 0.22
				P.call(r, Toys.sph(0.115), Vector3(x, 0.3, -x * x * 0.5), Color("f2f6ff"))
			for x in [-0.33, 0.11]:
				P.call(r, Toys.sph(0.1), Vector3(x + 0.11, 0.47, -(x + 0.11) * (x + 0.11) * 0.5), Color("fdfdff"))
			P.call(r, Toys.cyl(0.015, 0.015, 0.7, 6), Vector3(0.44, 0.45, -0.1), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.22, 0.14, 0.02)), Vector3(0.55, 0.72, -0.1), Color("e8413b"))
			P.call(r, Toys.sph(0.025), Vector3(0.44, 0.81, -0.1), Color("ffd23a"))
		"scarf_rack":   # a wooden stand with two cosy striped scarves and a pair of green mittens hanging on it
			P.call(r, Toys.cyl(0.2, 0.24, 0.05, 16), Vector3(0, 0.025, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.03, 0.035, 1.0, 8), Vector3(0, 0.52, 0), Color("b07a44"))
			P.call(r, Toys.sph(0.05), Vector3(0, 1.04, 0), Color("b07a44"))
			P.call(r, Toys.cyl(0.02, 0.02, 0.56, 8), Vector3(0, 0.9, 0), Color("b07a44"), Vector3.ONE, Vector3(0, 0, PI / 2))
			var sc := [["e8413b", "fdfdf4"], ["3a8ae8", "ffd23a"]]
			for s in 2:
				var x := -0.17 + s * 0.34
				P.call(r, Toys.box(Vector3(0.11, 0.05, 0.1)), Vector3(x, 0.925, 0), Color(sc[s][0]))
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.11, 0.46, 0.025)), Vector3(x, 0.68, sz * 0.04), Color(sc[s][0]))
					for k in 3:
						P.call(r, Toys.box(Vector3(0.115, 0.04, 0.03)), Vector3(x, 0.52 + k * 0.11, sz * 0.04), Color(sc[s][1]), Vector3.ONE, Vector3.ZERO, false)
					for k in 3:
						P.call(r, Toys.box(Vector3(0.02, 0.05, 0.02)), Vector3(x - 0.035 + k * 0.035, 0.43, sz * 0.04), Color(sc[s][1]), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.05, 0.3, 0.05), Color("5ec04a"), Vector3(0.8, 1.2, 0.5))
				P.call(r, Toys.sph(0.025), Vector3(sx * 0.1, 0.32, 0.05), Color("5ec04a"))
				P.call(r, Toys.box(Vector3(0.08, 0.025, 0.035)), Vector3(sx * 0.05, 0.235, 0.05), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.006, 0.006, 0.45, 4), Vector3(0, 0.55, 0.04), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"igloo_lamp":   # a little snow igloo lamp with ice brick lines, a warm glowing door and a blue light on top
			P.call(r, Toys.hemi(0.36), Vector3(0, 0, 0), Color("f4f8ff"))
			for bh in [0.1, 0.2, 0.28]:
				var br := 0.36 * sqrt(1.0 - pow(bh / 0.36, 2.0)) + 0.006
				P.call(r, Toys.cyl(br, br, 0.012, 20), Vector3(0, bh, 0), Color("a8d0f0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.24, 0.2, 0.2)), Vector3(0, 0.1, 0.32), Color("f4f8ff"))
			P.call(r, Toys.cyl(0.12, 0.12, 0.2, 14), Vector3(0, 0.2, 0.32), Color("f4f8ff"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.14, 0.13, 0.02)), Vector3(0, 0.07, 0.425), Color("ffc84a"), Vector3.ONE, Vector3.ZERO, false, 0.9)
			P.call(r, Toys.cyl(0.07, 0.07, 0.02, 14), Vector3(0, 0.135, 0.425), Color("ffc84a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.9)
			P.call(r, Toys.sph(0.05), Vector3(0, 0.38, 0), Color("8ad0ff"), Vector3.ONE, Vector3.ZERO, true, 0.8)
		"snow_angel_rug":   # a round icy blue rug with a white snow angel and little snowflake dots
			P.call(r, Toys.cyl(0.52, 0.52, 0.03, 28), Vector3(0, 0.015, 0), Color("fdfdf4"), Vector3(1.2, 1, 1))
			P.call(r, Toys.cyl(0.48, 0.48, 0.04, 28), Vector3(0, 0.02, 0), Color("7fc0ee"), Vector3(1.2, 1, 1))
			P.call(r, Toys.cyl(0.075, 0.075, 0.012, 16), Vector3(0, 0.045, -0.24), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.1), Vector3(sx * 0.17, 0.045, -0.1), Color("fdfdff"), Vector3(2.0, 0.08, 0.8), Vector3(0, sx * 0.55, 0), false)
			P.call(r, Toys.sph(0.1), Vector3(0, 0.045, 0.02), Color("fdfdff"), Vector3(0.8, 0.08, 1.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.1), Vector3(0, 0.045, 0.2), Color("fdfdff"), Vector3(2.0, 0.08, 0.9), Vector3.ZERO, false)
			var dots := [[-0.45, -0.18], [0.46, -0.2], [-0.4, 0.22], [0.42, 0.2], [0.0, -0.4], [-0.18, 0.38], [0.2, 0.38]]
			for d in dots:
				for k in 3:
					P.call(r, Toys.box(Vector3(0.07, 0.01, 0.014)), Vector3(d[0], 0.046, d[1]), Color("fdfdff"), Vector3.ONE, Vector3(0, k * PI / 3.0, 0), false)
		"golf_windmill":   # a little mini golf windmill hole: a striped white tower, a red roof, four turning sails and a doorway
			P.call(r, Toys.box(Vector3(0.9, 0.04, 0.72)), Vector3(0, 0.02, 0.04), Color("5ec04a"))
			P.call(r, Toys.cyl(0.2, 0.28, 0.66, 10), Vector3(0, 0.37, 0), Color("fdfdf4"))
			for y: float in [0.24, 0.5]:
				var wr := 0.29 - (y - 0.04) * 0.121
				P.call(r, Toys.cyl(wr, wr, 0.06, 10), Vector3(0, y, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.27, 0.3, 10), Vector3(0, 0.85, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.17, 0.2, 0.04)), Vector3(0, 0.12, 0.265), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.1, 0.1, 0.03)), Vector3(0, 0.45, 0.24), Color("8fd0ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.035, 0.035, 0.1, 8), Vector3(0, 0.68, 0.25), Color("8a5a2a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for k in 4:
				var a := k * PI / 2.0 + 0.4
				P.call(r, Toys.box(Vector3(0.1, 0.38, 0.02)), Vector3(-sin(a) * 0.23, 0.68 + cos(a) * 0.23, 0.31), Color(["ffd23a", "3a8ae8"][k % 2]), Vector3.ONE, Vector3(0, 0, a))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.68, 0.33), Color("ffd23a"))
			P.call(r, Toys.sph(0.05), Vector3(0.28, 0.09, 0.3), Color("fdfdfa"))
		"golf_cart_toy":   # a little white toy golf cart with a green roof, a red seat, yellow headlights and a golf bag in the back
			P.call(r, Toys.box(Vector3(0.44, 0.16, 0.72)), Vector3(0, 0.2, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.44, 0.12, 0.18)), Vector3(0, 0.34, 0.27), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.38, 0.08, 0.2)), Vector3(0, 0.32, -0.04), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.38, 0.2, 0.05)), Vector3(0, 0.44, -0.15), Color("e8413b"))
			for sx in [-1.0, 1.0]:
				for pz in [0.2, -0.33]:
					P.call(r, Toys.cyl(0.015, 0.015, 0.44, 6), Vector3(sx * 0.2, 0.5, pz), Color("c8d0dc"))
				for wz in [0.24, -0.24]:
					P.call(r, Toys.cyl(0.09, 0.09, 0.06, 14), Vector3(sx * 0.23, 0.09, wz), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
					P.call(r, Toys.cyl(0.04, 0.04, 0.065, 10), Vector3(sx * 0.235, 0.09, wz), Color("c8d0dc"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.13, 0.34, 0.365), Color("ffd23a"), Vector3(1, 1, 0.5))
			P.call(r, Toys.box(Vector3(0.5, 0.04, 0.64)), Vector3(0, 0.73, -0.06), Color("3fb84a"))
			P.call(r, Toys.cyl(0.06, 0.06, 0.015, 14), Vector3(0.08, 0.46, 0.15), Color("23233a"), Vector3.ONE, Vector3(-0.9, 0, 0))
			P.call(r, Toys.cyl(0.065, 0.065, 0.28, 12), Vector3(0, 0.38, -0.27), Color("3a6ae8"))
			for k in 3:
				P.call(r, Toys.sph(0.035), Vector3(-0.04 + k * 0.04, 0.55, -0.27), Color(["ffd23a", "e8413b", "5ec04a"][k]))
		"golf_bag":   # a blue golf bag with white bands, a yellow strap and clubs with fluffy pompom covers
			P.call(r, Toys.cyl(0.16, 0.17, 0.62, 16), Vector3(0, 0.31, 0), Color("3a6ae8"))
			for y in [0.05, 0.59]:
				P.call(r, Toys.cyl(0.175, 0.175, 0.06, 16), Vector3(0, y, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.18, 0.2, 0.06)), Vector3(0, 0.24, 0.17), Color("2a4aa8"))
			P.call(r, Toys.box(Vector3(0.05, 0.46, 0.04)), Vector3(0.12, 0.34, -0.15), Color("ffd23a"), Vector3.ONE, Vector3(0, 0.6, 0))
			var cc := ["e8413b", "ffd23a", "5ec04a", "ff8ab0"]
			for k in 4:
				var bx: float = [-0.06, 0.06, -0.06, 0.06][k]
				var bz: float = [-0.05, -0.05, 0.05, 0.05][k]
				P.call(r, Toys.cyl(0.018, 0.018, 0.22, 6), Vector3(bx, 0.7, bz), Color("c8d0dc"))
				P.call(r, Toys.sph(0.065), Vector3(bx, 0.83, bz), Color(cc[k]))
				P.call(r, Toys.sph(0.03), Vector3(bx, 0.9, bz), Color("fdfdf4"))
		"flag_pin":   # a mini golf hole on a round green with a white pole, a red flag with a yellow number one and a golf ball
			P.call(r, Toys.cyl(0.3, 0.32, 0.04, 20), Vector3(0, 0.02, 0), Color("5ec04a"))
			P.call(r, Toys.cyl(0.06, 0.06, 0.01, 14), Vector3(0, 0.043, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.016, 0.016, 0.98, 6), Vector3(0, 0.52, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.32, 0.2, 0.02)), Vector3(0.16, 0.9, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.035, 0.13, 0.03)), Vector3(0.17, 0.9, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.03, 0.03, 0.03)), Vector3(0.15, 0.95, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.045), Vector3(0.14, 0.085, 0.14), Color("fdfdfa"))
		"golf_trophy":   # a shiny gold golf trophy cup with handles and a golf ball in it, on a green and wooden stand
			P.call(r, Toys.box(Vector3(0.32, 0.1, 0.32)), Vector3(0, 0.05, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.24, 0.08, 0.24)), Vector3(0, 0.14, 0), Color("3fb84a"))
			P.call(r, Toys.box(Vector3(0.14, 0.05, 0.02)), Vector3(0, 0.05, 0.165), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.03, 0.07, 0.16, 12), Vector3(0, 0.26, 0), Color("ffc83a"))
			P.call(r, Toys.cyl(0.17, 0.07, 0.24, 18), Vector3(0, 0.46, 0), Color("ffc83a"))
			P.call(r, Toys.cyl(0.19, 0.19, 0.03, 18), Vector3(0, 0.585, 0), Color("ffd84a"))
			for sx in [-1.0, 1.0]:
				for t in 7:
					var ha := -1.4 + t * 0.47
					P.call(r, Toys.sph(0.026), Vector3(sx * (0.15 + cos(ha) * 0.08), 0.47 + sin(ha) * 0.08, 0), Color("ffc83a"))
			P.call(r, Toys.sph(0.06), Vector3(0, 0.6, 0), Color("ffffff"))
			P.call(r, Toys.sph(0.03), Vector3(-0.1, 0.5, 0.13), Color("fff6c0"), Vector3.ONE, Vector3.ZERO, false)
		"putting_rug":   # a soft putting green rug with light green stripes, a little hole and a golf ball
			P.call(r, Toys.box(Vector3(0.7, 0.04, 0.7)), Vector3(0, 0.02, 0), Color("3fb84a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.35, 0.35, 0.04, 24), Vector3(sx * 0.35, 0.02, 0), Color("3fb84a"))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.12, 0.012, 0.66)), Vector3(-0.3 + k * 0.3, 0.045, 0), Color("6ad85a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.07, 0.07, 0.014, 16), Vector3(0.48, 0.05, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(-0.45, 0.07, 0.08), Color("fdfdfa"))
		"squelchy_boots":   # a pair of shiny yellow rain boots with red tops, standing in a little blue puddle
			P.call(r, Toys.cyl(0.36, 0.36, 0.02, 20), Vector3(0, 0.01, 0), Color("6ab8f4"), Vector3(1.2, 1, 0.9), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.16, 0.1, 0.3)), Vector3(sx * 0.13, 0.06, 0.05), Color("ffd23a"))
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.13, 0.06, 0.19), Color("ffd23a"), Vector3(1, 0.62, 0.7))
				P.call(r, Toys.cyl(0.09, 0.09, 0.34, 14), Vector3(sx * 0.13, 0.27, -0.03), Color("ffd23a"))
				P.call(r, Toys.cyl(0.1, 0.1, 0.05, 14), Vector3(sx * 0.13, 0.45, -0.03), Color("e8413b"))
				P.call(r, Toys.box(Vector3(0.17, 0.025, 0.31)), Vector3(sx * 0.13, 0.02, 0.05), Color("5a4a3a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.025), Vector3(sx * 0.13 - 0.04, 0.33, 0.06), Color("ffffff"), Vector3(0.6, 1.6, 0.4), Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.sph(0.025), Vector3(-0.32 + k * 0.21, 0.05, 0.3 - (k % 2) * 0.55), Color("8ad0ff"), Vector3(0.7, 1.3, 0.7), Vector3.ZERO, false)
		"toy_raincloud":   # a big fluffy grey toy cloud with a happy face on a little stand, with blue raindrops hanging under it
			P.call(r, Toys.cyl(0.24, 0.27, 0.06, 18), Vector3(0, 0.03, 0), Color("8a9ab8"))
			P.call(r, Toys.cyl(0.03, 0.035, 0.62, 8), Vector3(0, 0.37, -0.12), Color("ffd23a"))
			var cp := [[0.0, 0.8, 0.0, 0.25], [-0.25, 0.72, 0.0, 0.18], [0.25, 0.72, 0.0, 0.19], [-0.12, 0.95, -0.04, 0.17], [0.13, 0.94, -0.05, 0.17], [0.0, 0.78, -0.15, 0.2], [-0.37, 0.67, -0.03, 0.12], [0.38, 0.67, -0.03, 0.11]]
			for c in cp:
				P.call(r, Toys.sph(c[3]), Vector3(c[0], c[1], c[2]), Color("c4ccd8"))
			P.call(r, Toys.sph(0.33), Vector3(0, 0.64, -0.04), Color("98a4b8"), Vector3(1.25, 0.32, 0.7))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.075, 0.83, 0.235), Color("23233a"), Vector3(1, 1.25, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.013), Vector3(sx * 0.075 - 0.01, 0.85, 0.255), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.15, 0.76, 0.21), Color("ff9ab8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
			for k in 5:
				var sa := -0.6 + k * 0.3
				P.call(r, Toys.sph(0.014), Vector3(sin(sa) * 0.06, 0.77 - cos(sa) * 0.025, 0.25), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			var dr := [[-0.26, 0.47, 0.05], [-0.12, 0.4, 0.08], [0.12, 0.44, 0.08], [0.27, 0.38, 0.03]]
			for d in dr:
				P.call(r, Toys.cyl(0.005, 0.005, 0.66 - d[1] - 0.08, 4), Vector3(d[0], (0.62 + d[1]) / 2.0 + 0.02, d[2]), Color("c8d0dc"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.04), Vector3(d[0], d[1], d[2]), Color("4aa8ff"), Vector3(0.75, 1.35, 0.75))
		"umbrella_stand":   # a tall blue pot holding three closed umbrellas (red, yellow and green) with curly handles
			P.call(r, Toys.cyl(0.17, 0.15, 0.42, 16), Vector3(0, 0.21, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.18, 0.18, 0.04, 16), Vector3(0, 0.42, 0), Color("2a6ac8"))
			P.call(r, Toys.cyl(0.175, 0.175, 0.03, 16), Vector3(0, 0.12, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			var uc := ["e8413b", "ffd23a", "5ec04a"]
			for k in 3:
				var ua := k * TAU / 3.0
				var ux := cos(ua) * 0.07
				var uz := sin(ua) * 0.07
				var lean := Vector3(sin(ua) * 0.12, 0, -cos(ua) * 0.12)
				P.call(r, Toys.cyl(0.08, 0.02, 0.42, 10), Vector3(ux, 0.6, uz), Color(uc[k]), Vector3.ONE, lean)
				P.call(r, Toys.cyl(0.012, 0.012, 0.1, 6), Vector3(ux * 1.5, 0.81, uz * 1.5), Color("8a5a2a"), Vector3.ONE, lean)
				P.call(r, Toys.sph(0.035), Vector3(ux * 1.6, 0.87, uz * 1.6), Color("8a5a2a"), Vector3(1.4, 0.8, 0.8), Vector3(0, -ua, 0))
		"rainbow_lamp":   # a glowing little rainbow arch (red, orange, yellow, green and blue) standing on two fluffy white clouds
			var rc := ["e8413b", "ff9a3a", "ffd23a", "5ec04a", "3a8ae8"]
			for b in 5:
				var rr := 0.42 - b * 0.06
				for k in 13:
					var ra := PI * float(k) / 12.0
					P.call(r, Toys.sph(0.04), Vector3(cos(ra) * rr, 0.08 + sin(ra) * rr, 0), Color(rc[b]), Vector3.ONE, Vector3.ZERO, false, 0.5)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.11), Vector3(sx * 0.33, 0.09, 0), Color("ffffff"))
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.46, 0.07, 0.02), Color("ffffff"))
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.22, 0.07, 0.03), Color("ffffff"))
		"raincoat_hook":   # a coat stand with a yellow raincoat and a yellow rain hat on top
			paint(r, Toys.cyl(0.2, 0.22, 0.05, 16), Vector3(0, 0.025, 0), Color("8a5a2a"))
			paint(r, Toys.cyl(0.035, 0.04, 1.25, 10), Vector3(0, 0.65, 0), Color("8a5a2a"))
			for k in 3:
				var ka := k * TAU / 3.0
				paint(r, Toys.box(Vector3(0.05, 0.04, 0.22)), Vector3(cos(ka) * 0.1, 0.05, sin(ka) * 0.1), Color("8a5a2a"), Vector3.ONE, Vector3(0, -ka + PI / 2, 0))
			P.call(r, Toys.cyl(0.19, 0.19, 0.025, 18), Vector3(0, 1.3, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.09, 0.11, 0.12, 14), Vector3(0, 1.37, 0), Color("ffd23a"))
			P.call(r, Toys.sph(0.09), Vector3(0, 1.43, 0), Color("ffd23a"), Vector3(1, 0.5, 1))
			P.call(r, Toys.cyl(0.115, 0.115, 0.025, 14), Vector3(0, 1.33, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.13, 0.21, 0.56, 14), Vector3(0, 0.78, 0.09), Color("ffd23a"))
			P.call(r, Toys.sph(0.12), Vector3(0, 1.12, 0.05), Color("ffd23a"), Vector3(1, 1.05, 0.95))
			P.call(r, Toys.sph(0.075), Vector3(0, 1.1, 0.13), Color("4a3a2a"), Vector3(1, 1.2, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.015, 0.5, 0.01)), Vector3(0, 0.78, 0.24), Color("d8a820"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
			for k in 3:
				P.call(r, Toys.sph(0.022), Vector3(0.035, 0.95 - k * 0.14, 0.215 + k * 0.022), Color("e8413b"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cap(0.05, 0.4), Vector3(sx * 0.17, 0.82, 0.1), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, sx * 0.18))
				P.call(r, Toys.cyl(0.055, 0.055, 0.04, 10), Vector3(sx * 0.2, 0.64, 0.1), Color("e8413b"), Vector3.ONE, Vector3(0, 0, sx * 0.18), false)
		"puddle_rug":   # a soft rug shaped like a big blue rain puddle, with ripple rings and a few raindrop splashes
			var pb := [[0.0, 0.0, 0.42], [-0.38, 0.1, 0.28], [0.36, -0.08, 0.3], [0.1, 0.26, 0.24], [-0.1, -0.25, 0.22]]
			for b in pb:
				P.call(r, Toys.cyl(b[2], b[2], 0.04, 24), Vector3(b[0], 0.02, b[1]), Color("6ab8f4"))
			for b in pb:
				P.call(r, Toys.cyl(b[2] * 0.82, b[2] * 0.82, 0.012, 24), Vector3(b[0], 0.045, b[1]), Color("8acbf8"), Vector3.ONE, Vector3.ZERO, false)
			var rp := [[-0.05, 0.02, 0.2], [0.38, -0.08, 0.12], [-0.38, 0.1, 0.11]]
			for q in rp:
				P.call(r, Toys.cyl(q[2], q[2], 0.008, 24), Vector3(q[0], 0.054, q[1]), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(q[2] - 0.03, q[2] - 0.03, 0.008, 24), Vector3(q[0], 0.058, q[1]), Color("8acbf8"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.03, 0.03, 0.008, 12), Vector3(q[0], 0.062, q[1]), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		"toy_washer":   # a little white toy washing machine with a round window full of suds, a dial and buttons
			P.call(r, Toys.box(Vector3(0.5, 0.55, 0.44)), Vector3(0, 0.3, 0), Color("f6f8fc"))
			P.call(r, Toys.box(Vector3(0.51, 0.04, 0.45)), Vector3(0, 0.1, 0), Color("8fd0ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.52, 0.04, 0.46)), Vector3(0, 0.595, 0), Color("dce4ee"))
			P.call(r, Toys.box(Vector3(0.5, 0.1, 0.02)), Vector3(0, 0.5, 0.225), Color("bfe3ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.035, 0.035, 0.03, 12), Vector3(0.15, 0.5, 0.235), Color("8a94a4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			var wb := ["e8413b", "ffd23a", "5ec04a"]
			for k in 3:
				P.call(r, Toys.sph(0.022), Vector3(-0.18 + k * 0.06, 0.5, 0.235), Color(wb[k]), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.16, 0.16, 0.03, 20), Vector3(0, 0.28, 0.225), Color("c8d0dc"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.12, 0.12, 0.02, 20), Vector3(0, 0.28, 0.24), Color("7cc8f4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for k in 3:
				P.call(r, Toys.sph(0.04), Vector3(-0.05 + k * 0.05, 0.23 + (k % 2) * 0.03, 0.25), Color("fdfdf4"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.02), Vector3(-0.06, 0.34, 0.252), Color("ffffff"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.03, 0.035, 0.03, 8), Vector3(sx * 0.19, 0.015, sz * 0.16), Color("8a94a4"))
		"laundry_basket":   # a wicker laundry basket full of clothes, with a striped sock hanging over the side
			P.call(r, Toys.cyl(0.3, 0.25, 0.34, 16), Vector3(0, 0.17, 0), Color("d8a860"))
			for k in 3:
				var bh := 0.07 + k * 0.1
				P.call(r, Toys.cyl(0.262 + bh * 0.147, 0.262 + bh * 0.147, 0.025, 16), Vector3(0, bh, 0), Color("b8884a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.32, 0.32, 0.05, 16), Vector3(0, 0.34, 0), Color("b8884a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.04, 0.05, 0.14)), Vector3(sx * 0.31, 0.29, 0), Color("b8884a"))
			P.call(r, Toys.sph(0.13), Vector3(-0.08, 0.37, 0.02), Color("ff6a6a"), Vector3(1, 0.6, 1))
			P.call(r, Toys.sph(0.12), Vector3(0.1, 0.38, -0.06), Color("6aa8ff"), Vector3(1, 0.6, 1))
			P.call(r, Toys.sph(0.1), Vector3(0.03, 0.41, 0.12), Color("ffd23a"), Vector3(1, 0.5, 1))
			P.call(r, Toys.cap(0.04, 0.2), Vector3(0.14, 0.28, 0.31), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.043, 0.043, 0.03, 10), Vector3(0.14, 0.3, 0.31), Color("ff5a6e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.045), Vector3(0.15, 0.19, 0.33), Color("ff5a6e"))
		"sock_clothesline":   # a little clothesline with three striped socks pegged on it with yellow clothespins
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.1, 0.12, 0.05, 12), Vector3(sx * 0.55, 0.025, 0), Color("8a94a4"))
				P.call(r, Toys.cyl(0.025, 0.025, 0.85, 8), Vector3(sx * 0.55, 0.45, 0), Color("c8d0dc"))
			P.call(r, Toys.cyl(0.008, 0.008, 1.1, 6), Vector3(0, 0.8, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
			var sc := ["ff5a6e", "3a8ae8", "8a5bc4"]
			for k in 3:
				var x := -0.32 + k * 0.32
				P.call(r, Toys.cap(0.05, 0.3), Vector3(x, 0.63, 0), Color("fdfdf4"))
				P.call(r, Toys.cap(0.05, 0.2), Vector3(x + 0.06, 0.5, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, PI / 2))
				for y in [0.6, 0.7]:
					P.call(r, Toys.cyl(0.053, 0.053, 0.035, 10), Vector3(x, y, 0), Color(sc[k]), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.056), Vector3(x + 0.14, 0.5, 0), Color(sc[k]))
				P.call(r, Toys.box(Vector3(0.03, 0.1, 0.06)), Vector3(x, 0.8, 0), Color("ffd23a"))
		"bubble_lamp":   # a glowing blue bubble tube lamp with soap bubbles rising inside and two floating out of the top
			P.call(r, Toys.cyl(0.17, 0.19, 0.08, 18), Vector3(0, 0.04, 0), Color("5a6a8a"))
			P.call(r, Toys.cyl(0.13, 0.13, 0.62, 18), Vector3(0, 0.39, 0), Color("8ad8ff"), Vector3.ONE, Vector3.ZERO, true, 0.7)
			P.call(r, Toys.cyl(0.15, 0.15, 0.05, 18), Vector3(0, 0.725, 0), Color("5a6a8a"))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.76, 0), Color("c8d0dc"))
			for k in 8:
				var la := k * 1.4
				P.call(r, Toys.sph(0.045 - (k % 3) * 0.008), Vector3(cos(la) * 0.11, 0.15 + k * 0.07, sin(la) * 0.11), Color("ffffff"), Vector3(1, 1, 1), Vector3.ZERO, false, 0.4)
			P.call(r, Toys.sph(0.055), Vector3(0.1, 0.88, 0.02), Color("ffc8ec"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.sph(0.04), Vector3(-0.08, 0.95, -0.02), Color("e0d0ff"), Vector3.ONE, Vector3.ZERO, true, 0.6)
		"sock_puppet_show":   # a little puppet theatre with a red curtain and a big striped sock puppet with button eyes
			paint(r, Toys.box(Vector3(0.9, 0.45, 0.3)), Vector3(0, 0.225, 0), Color("ff9a3a"))
			for sx in [-1.0, 1.0]:
				paint(r, Toys.box(Vector3(0.12, 0.5, 0.3)), Vector3(sx * 0.39, 0.7, 0), Color("ff9a3a"))
			paint(r, Toys.box(Vector3(0.94, 0.14, 0.32)), Vector3(0, 1.02, 0), Color("ff9a3a"))
			P.call(r, Toys.box(Vector3(0.66, 0.5, 0.02)), Vector3(0, 0.7, -0.12), Color("3a2a5a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 6:
				P.call(r, Toys.sph(0.065), Vector3(-0.28 + k * 0.112, 0.945, 0.12), Color("e8413b"), Vector3(1, 0.8, 0.5))
			P.call(r, Toys.box(Vector3(0.92, 0.04, 0.32)), Vector3(0, 0.45, 0), Color("ffd23a"))
			P.call(r, Toys.cap(0.1, 0.42), Vector3(0, 0.55, 0.04), Color("ffffff"))
			for y in [0.5, 0.62]:
				P.call(r, Toys.cyl(0.104, 0.104, 0.045, 14), Vector3(0, y, 0.04), Color("ff5a6e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.13), Vector3(0, 0.74, 0.1), Color("ffffff"), Vector3(1, 0.85, 1.35))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.75, 0.22), Color("ffd23a"), Vector3(1.0, 0.8, 0.72))
			P.call(r, Toys.sph(0.075), Vector3(0, 0.67, 0.22), Color("e8413b"), Vector3(1.1, 0.5, 1.0))
			P.call(r, Toys.sph(0.032), Vector3(0, 0.67, 0.29), Color("ff8ab0"), Vector3(1.3, 0.5, 0.7), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.042, 0.042, 0.016, 12), Vector3(sx * 0.062, 0.835, 0.15), Color("23233a"), Vector3.ONE, Vector3(0.6, 0, 0), false)
				for hx in [-0.012, 0.012]:
					P.call(r, Toys.sph(0.009), Vector3(sx * 0.062 + hx, 0.842, 0.158), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"bubbly_bath_mat":   # a soft light blue bath mat with round ends, covered in white soap bubbles
			P.call(r, Toys.box(Vector3(0.7, 0.04, 0.7)), Vector3(0, 0.02, 0), Color("7fc8f0"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.35, 0.35, 0.04, 24), Vector3(sx * 0.35, 0.02, 0), Color("7fc8f0"))
			var mb := [[-0.45, 0.1, 0.1], [-0.18, -0.16, 0.07], [0.04, 0.12, 0.11], [0.3, -0.1, 0.08], [0.5, 0.16, 0.06], [-0.3, 0.2, 0.05]]
			for b in mb:
				P.call(r, Toys.cyl(b[2], b[2], 0.012, 16), Vector3(b[0], 0.045, b[1]), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(b[2] * 0.72, b[2] * 0.72, 0.012, 16), Vector3(b[0], 0.05, b[1]), Color("a8dcf8"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(b[2] * 0.18), Vector3(b[0] - b[2] * 0.35, 0.055, b[1] - b[2] * 0.35), Color("ffffff"), Vector3(1, 0.3, 1), Vector3.ZERO, false)
		"toy_warp_pipe":   # a little green warp pipe with a fat rim and a swirl of green sparkles over its hole
			paint(r, Toys.cyl(0.22, 0.22, 0.56, 16), Vector3(0, 0.28, 0), Color("34a844"), Vector3.ONE, Vector3.ZERO, 0.88)
			paint(r, Toys.cyl(0.29, 0.29, 0.17, 16), Vector3(0, 0.64, 0), Color("3ec04e"))
			P.call(r, Toys.cyl(0.235, 0.235, 0.012, 16), Vector3(0, 0.728, 0), Color("143a1c"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.05, 0.46, 0.03)), Vector3(-0.1, 0.28, 0.192), Color("fdfdf4"), Vector3.ONE, Vector3(0, -0.5, 0), false)
			P.call(r, Toys.box(Vector3(0.06, 0.12, 0.03)), Vector3(-0.135, 0.64, 0.252), Color("fdfdf4"), Vector3.ONE, Vector3(0, -0.5, 0), false)
			for k in 7:
				var a := k * 1.35
				var rr := 0.03 + k * 0.026
				P.call(r, Toys.sph(0.028 + k * 0.004), Vector3(cos(a) * rr, 0.76 + k * 0.016, sin(a) * rr), Color(["8af07a", "fdfdf4", "3ad84a"][k % 3]), Vector3.ONE, Vector3.ZERO, false, 1.0)
		"coin_block_lamp":   # a glowing golden ? block lamp with a shiny gold coin popping out of the top
			P.call(r, Toys.box(Vector3(0.5, 0.5, 0.5)), Vector3(0, 0.25, 0), Color("ffc21e"), Vector3.ONE, Vector3.ZERO, true, 0.3)
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.025), Vector3(sx * 0.2, 0.25 + sy * 0.2, 0.25), Color("a86a14"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			for q in [[-0.055, 0.42], [0.0, 0.42], [0.055, 0.42], [-0.11, 0.365], [0.11, 0.365], [0.11, 0.31], [0.055, 0.255], [0.0, 0.2], [0.0, 0.09]]:
				P.call(r, Toys.box(Vector3(0.055, 0.055, 0.02)), Vector3(q[0], q[1], 0.255), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			P.call(r, Toys.cyl(0.11, 0.11, 0.03, 16), Vector3(0, 0.68, 0), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.6)
			P.call(r, Toys.box(Vector3(0.03, 0.1, 0.036)), Vector3(0, 0.68, 0), Color("e8a014"), Vector3.ONE, Vector3.ZERO, false, 0.3)
		"pipe_planter":   # a short red pipe used as a flower pot, with three bright tulips
			P.call(r, Toys.cyl(0.19, 0.19, 0.34, 16), Vector3(0, 0.17, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.25, 0.25, 0.12, 16), Vector3(0, 0.4, 0), Color("f05a4a"))
			P.call(r, Toys.cyl(0.21, 0.21, 0.012, 16), Vector3(0, 0.462, 0), Color("6a4226"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.04, 0.28, 0.02)), Vector3(-0.085, 0.17, 0.168), Color("ffc8c0"), Vector3.ONE, Vector3(0, -0.5, 0), false)
			for k in 3:
				var a := k * TAU / 3.0 + 0.4
				var at := Vector3(cos(a) * 0.09, 0.0, sin(a) * 0.09)
				P.call(r, Toys.cyl(0.012, 0.012, 0.3, 5), at + Vector3(0, 0.6, 0), Color("3f9a48"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.07), at + Vector3(0, 0.78, 0), Color(["ffd23a", "ff6fa8", "b48cff"][k]), Vector3(1, 1.25, 1))
				P.call(r, Toys.sph(0.03), at + Vector3(0, 0.79, 0.06), Color(["ff8a2a", "ffd23a", "ffd23a"][k]), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.1, 0.55, 0.05), Color("4fb35a"), Vector3(1, 0.3, 0.55), Vector3(0, 0, sx * 0.5))
		"pipe_bench":   # a fat green pipe lying on two brick blocks, to sit on
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.3, 0.24, 0.34)), Vector3(sx * 0.36, 0.12, 0), Color("c8643c"))
				P.call(r, Toys.box(Vector3(0.31, 0.02, 0.35)), Vector3(sx * 0.36, 0.12, 0), Color("f0d8c0"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.02, 0.11, 0.35)), Vector3(sx * 0.36 + 0.03, 0.06, 0), Color("f0d8c0"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.02, 0.11, 0.35)), Vector3(sx * 0.36 - 0.06, 0.18, 0), Color("f0d8c0"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.19, 0.19, 1.0, 16), Vector3(0, 0.43, 0), Color("34a844"), Vector3.ONE, Vector3(0, 0, PI / 2), 0.88)
			for sx in [-1.0, 1.0]:
				paint(r, Toys.cyl(0.24, 0.24, 0.13, 16), Vector3(sx * 0.53, 0.43, 0), Color("3ec04e"), Vector3.ONE, Vector3(0, 0, PI / 2))
				P.call(r, Toys.cyl(0.19, 0.19, 0.012, 16), Vector3(sx * 0.597, 0.43, 0), Color("143a1c"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
			P.call(r, Toys.box(Vector3(0.84, 0.03, 0.06)), Vector3(0, 0.591, 0.11), Color("fdfdf4"), Vector3.ONE, Vector3(0.6, 0, 0), false)
		"mushroom_buddy":   # a happy little mushroom with a smiley face and a green cap with white spots
			P.call(r, Toys.cyl(0.15, 0.19, 0.44, 14), Vector3(0, 0.22, 0), Color("fdf4dc"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.032), Vector3(sx * 0.06, 0.3, 0.155), Color("23233a"), Vector3(1, 1.5, 0.6), Vector3(0, sx * 0.38, 0), false)
				P.call(r, Toys.sph(0.011), Vector3(sx * 0.06 + 0.008, 0.318, 0.173), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.115, 0.235, 0.125), Color("ff9fb0"), Vector3(1, 0.7, 0.4), Vector3(0, sx * 0.75, 0), false)
			for q in [[-0.06, 0.235, 0.161], [-0.03, 0.222, 0.169], [0.0, 0.218, 0.172], [0.03, 0.222, 0.169], [0.06, 0.235, 0.161]]:
				P.call(r, Toys.sph(0.014), Vector3(q[0], q[1], q[2]), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.36), Vector3(0, 0.56, 0), Color("4fbf4a"), Vector3(1, 0.62, 1))
			for k in 6:
				var a := TAU * k / 6.0 + 0.3
				var nrm := Vector3(cos(a) * 0.48, 0.88, sin(a) * 0.48)
				P.call(r, Toys.sph(0.075), Vector3(cos(a) * 0.245, 0.722, sin(a) * 0.245), Color("fdfdf4"), Vector3(1, 0.4, 1), Vector3(atan2(nrm.z, nrm.y), 0, -asin(nrm.x)), false)
			P.call(r, Toys.sph(0.08), Vector3(0, 0.775, 0), Color("fdfdf4"), Vector3(1, 0.4, 1), Vector3.ZERO, false)
		"shroom_spot_rug":   # a round red mushroom cap rug with a cream edge and big white spots
			P.call(r, Toys.cyl(0.8, 0.8, 0.04, 28), Vector3(0, 0.02, 0), Color("fdf4dc"))
			P.call(r, Toys.cyl(0.7, 0.7, 0.045, 28), Vector3(0, 0.024, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			for s in [[0.0, 0.0, 0.17], [0.42, 0.18, 0.12], [-0.38, 0.26, 0.11], [0.12, -0.45, 0.13], [-0.3, -0.34, 0.1], [0.46, -0.22, 0.09], [-0.1, 0.5, 0.1], [-0.52, -0.04, 0.08], [0.3, 0.46, 0.08]]:
				P.call(r, Toys.cyl(s[2], s[2], 0.012, 14), Vector3(s[0], 0.05, s[1]), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"bomb_plush":   # a soft blue bomb plushie with big eyes, little feet and a felt fuse
			P.call(r, Toys.sph(0.26), Vector3(0, 0.3, 0), Color("3a6ae8"))
			P.call(r, Toys.cyl(0.07, 0.08, 0.08, 12), Vector3(0, 0.58, 0), Color("8a8f9a"))
			P.call(r, Toys.cyl(0.015, 0.015, 0.12, 6), Vector3(0.02, 0.66, 0), Color("c8a46a"), Vector3.ONE, Vector3(0, 0, -0.4))
			P.call(r, Toys.sph(0.04), Vector3(0.05, 0.72, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.09, 0.36, 0.22), Color("fdfdf4"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.09, 0.36, 0.26), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.13, 0.05, 0.06), Color("ffc81a"), Vector3(1, 0.6, 1.4))
		"factory_whistle":   # a shiny brass steam whistle on a little blue pipe stand
			P.call(r, Toys.box(Vector3(0.4, 0.1, 0.4)), Vector3(0, 0.05, 0), Color("3a6ae8"))
			P.call(r, Toys.cyl(0.05, 0.05, 0.4, 10), Vector3(0, 0.3, 0), Color("8a8f9a"))
			P.call(r, Toys.cyl(0.1, 0.1, 0.25, 14), Vector3(0, 0.62, 0), Color("e8b84a"))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.75, 0), Color("e8b84a"), Vector3(1, 0.5, 1))
			P.call(r, Toys.box(Vector3(0.12, 0.04, 0.02)), Vector3(0, 0.55, 0.1), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.2, 0.03, 0.03)), Vector3(0.12, 0.66, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, 0.4))
		"bomb_crate":   # a wooden crate with a big blue bomb painted on the front
			paint(r, Toys.box(Vector3(0.5, 0.45, 0.5)), Vector3(0, 0.23, 0), Color("c8945a"))
			for sy in [0.04, 0.42]:
				P.call(r, Toys.box(Vector3(0.52, 0.05, 0.52)), Vector3(0, sy, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.12, 0.12, 0.01, 16), Vector3(0, 0.23, 0.255), Color("3a6ae8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.03, 0.08, 0.01)), Vector3(0.05, 0.38, 0.256), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -0.4), false)
		"mini_conveyor":   # a little conveyor belt with rollers and three blue toy bombs riding on it
			P.call(r, Toys.box(Vector3(1.2, 0.06, 0.4)), Vector3(0, 0.36, 0), Color("2a2e38"))
			for k in 7:
				P.call(r, Toys.cyl(0.04, 0.04, 0.42, 8), Vector3(-0.54 + k * 0.18, 0.32, 0), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.06, 0.32, 0.06)), Vector3(sx * 0.52, 0.16, sz * 0.16), Color("8a8f9a"))
			for k in 3:
				P.call(r, Toys.sph(0.09), Vector3(-0.36 + k * 0.36, 0.48, 0), Color("3a6ae8"))
				P.call(r, Toys.sph(0.025), Vector3(-0.34 + k * 0.36, 0.59, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"fuse_lamp":   # a lamp shaped like a big blue bomb, with a glowing yellow spark on top
			P.call(r, Toys.cyl(0.18, 0.2, 0.06, 16), Vector3(0, 0.03, 0), Color("23233a"))
			P.call(r, Toys.sph(0.24), Vector3(0, 0.3, 0), Color("3a6ae8"))
			P.call(r, Toys.sph(0.07), Vector3(-0.08, 0.38, 0.17), Color("8ab8ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.06, 0.07, 0.07, 12), Vector3(0, 0.56, 0), Color("8a8f9a"))
			P.call(r, Toys.cyl(0.015, 0.015, 0.12, 6), Vector3(0.02, 0.64, 0), Color("c8a46a"), Vector3.ONE, Vector3(0, 0, -0.4))
			P.call(r, Toys.sph(0.07), Vector3(0.05, 0.72, 0), Color("fff27a"), Vector3.ONE, Vector3.ZERO, false)
		"boom_rug":   # a round blue rug with a big yellow star burst in the middle
			P.call(r, Toys.cyl(0.65, 0.65, 0.04, 24), Vector3(0, 0.02, 0), Color("3a6ae8"))
			for k in 8:
				var a := TAU * k / 8.0
				P.call(r, Toys.box(Vector3(0.14, 0.012, 0.5)), Vector3(cos(a) * 0.2, 0.045, sin(a) * 0.2), Color("ffd23a" if k % 2 == 0 else "ff9a2e"), Vector3.ONE, Vector3(0, -a + PI / 2, 0), false)
			P.call(r, Toys.cyl(0.15, 0.15, 0.014, 16), Vector3(0, 0.05, 0), Color("fff27a"), Vector3.ONE, Vector3.ZERO, false)
		"school_bus_toy":   # a yellow toy school bus with windows, black stripes and wheels
			P.call(r, Toys.box(Vector3(1.0, 0.4, 0.45)), Vector3(0, 0.3, 0), Color("ffc81a"))
			P.call(r, Toys.box(Vector3(0.25, 0.25, 0.44)), Vector3(0.6, 0.22, 0), Color("ffc81a"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.16, 0.13, 0.46)), Vector3(-0.35 + k * 0.22, 0.4, 0), Color("8ad8ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(1.01, 0.03, 0.46)), Vector3(0, 0.24, 0), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.09, 0.09, 0.06, 12), Vector3(sx * 0.3 + 0.08, 0.09, sz * 0.22), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.04), Vector3(0.73, 0.25, 0.15), Color("fdfdf4"))
		"abc_toy":   # a little tower of wooden ABC blocks in red, blue and green
			var lc := ["e8413b", "3a6ae8", "5ec04a"]
			for k in 3:
				P.call(r, Toys.box(Vector3(0.22, 0.22, 0.22)), Vector3(-0.12 + (k % 2) * 0.24 - (k / 2) * 0.12, 0.11 + (k / 2) * 0.22, 0), Color("f8d89a"), Vector3.ONE, Vector3(0, k * 0.3, 0))
				P.call(r, Toys.box(Vector3(0.12, 0.12, 0.01)), Vector3(-0.12 + (k % 2) * 0.24 - (k / 2) * 0.12, 0.11 + (k / 2) * 0.22, 0.115), Color(lc[k]), Vector3.ONE, Vector3(0, k * 0.3, 0), false)
		"school_backpack":   # a puffy backpack with a front pocket and two straps
			paint(r, Toys.box(Vector3(0.45, 0.55, 0.22)), Vector3(0, 0.3, 0), Color("3a8ae8"))
			paint(r, Toys.sph(0.23), Vector3(0, 0.56, 0), Color("3a8ae8"), Vector3(1, 0.5, 0.5))
			P.call(r, Toys.box(Vector3(0.32, 0.22, 0.08)), Vector3(0, 0.2, 0.13), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.2, 0.03, 0.02)), Vector3(0, 0.3, 0.17), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.5, 0.04)), Vector3(sx * 0.14, 0.33, -0.13), Color("23233a"))
		"pencil_cup":   # a red cup full of colouring pencils
			P.call(r, Toys.cyl(0.12, 0.1, 0.25, 14), Vector3(0, 0.13, 0), Color("e8413b"))
			var pc := ["ffd23a", "3a8ae8", "5ec04a", "ff8ac8", "ff9a2e"]
			for k in 5:
				var a := TAU * k / 5.0
				P.call(r, Toys.cyl(0.02, 0.02, 0.35, 6), Vector3(cos(a) * 0.05, 0.3, sin(a) * 0.05), Color(pc[k]), Vector3.ONE, Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2))
		"ruler_bench":   # a bench shaped like a big yellow ruler with little marks
			P.call(r, Toys.box(Vector3(1.4, 0.08, 0.4)), Vector3(0, 0.42, 0), Color("ffd23a"))
			for k in 13:
				P.call(r, Toys.box(Vector3(0.015, 0.01, 0.12 if k % 2 == 0 else 0.07)), Vector3(-0.6 + k * 0.1, 0.465, 0.13), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 0.4, 0.35)), Vector3(sx * 0.55, 0.2, 0), Color("a86a3a"))
		"abc_rug":   # a rug of bright squares in a grid, like an ABC play mat
			var rc := ["e8413b", "ffd23a", "3a8ae8", "5ec04a"]
			for k in 12:
				P.call(r, Toys.box(Vector3(0.38, 0.04, 0.38)), Vector3(-0.6 + (k % 4) * 0.4, 0.02, -0.4 + (k / 4) * 0.4), Color(rc[(k + k / 4) % 4]))
		"toy_till":   # a little pink toy cash register with a coin drawer and big buttons
			P.call(r, Toys.box(Vector3(0.5, 0.22, 0.4)), Vector3(0, 0.11, 0), Color("ff8ac8"))
			P.call(r, Toys.box(Vector3(0.44, 0.06, 0.2)), Vector3(0, 0.25, 0.06), Color("fdfdf4"), Vector3.ONE, Vector3(-0.3, 0, 0))
			var bc := ["e8413b", "ffd23a", "3a8ae8", "5ec04a"]
			for k in 4:
				P.call(r, Toys.cyl(0.035, 0.035, 0.03, 10), Vector3(-0.15 + k * 0.1, 0.29, 0.07), Color(bc[k]), Vector3.ONE, Vector3(-0.3, 0, 0))
			P.call(r, Toys.box(Vector3(0.24, 0.14, 0.04)), Vector3(0, 0.38, -0.14), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.4, 0.06, 0.02)), Vector3(0, 0.07, 0.21), Color("ffd23a"))
		"toy_cart":   # a little red shopping cart with wheels and a loaf of bread in it
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.05, 0.05, 0.04, 10), Vector3(sx * 0.2, 0.05, sz * 0.15), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.box(Vector3(0.5, 0.04, 0.36)), Vector3(0, 0.15, 0), Color("b8bcc8"))
			P.call(r, Toys.box(Vector3(0.55, 0.3, 0.4)), Vector3(0, 0.38, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.5, 0.26, 0.35)), Vector3(0, 0.42, 0), Color("c8281e"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.02, 0.02, 0.4, 6), Vector3(-0.35, 0.62, 0), Color("3a6ae8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.12), Vector3(0.05, 0.55, 0), Color("d89a4a"), Vector3(1.6, 0.8, 0.9))
		"fruit_stand":   # a wooden stand with a striped roof and three crates of fruit
			P.call(r, Toys.box(Vector3(1.0, 0.5, 0.5)), Vector3(0, 0.25, 0), Color("a86a3a"))
			var fc := ["e8413b", "ff9a2e", "5ec04a"]
			for k in 3:
				for m in 3:
					P.call(r, Toys.sph(0.07), Vector3(-0.3 + k * 0.3 + (m - 1) * 0.07, 0.55, (m % 2) * 0.08 - 0.04), Color(fc[k]))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.025, 0.025, 0.6, 6), Vector3(sx * 0.45, 0.8, -0.2), Color("a86a3a"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.22, 0.04, 0.5)), Vector3(-0.44 + k * 0.22, 1.1, -0.05), Color("e8413b" if k % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3(-0.25, 0, 0))
		"snack_shelf":   # a little shelf full of colourful snack boxes and cans
			paint(r, Toys.box(Vector3(0.9, 1.3, 0.35)), Vector3(0, 0.65, -0.05), Color("3a8ae8"))
			var sc := ["e8413b", "ffd23a", "5ec04a", "ff9a2e", "c88aff", "fdfdf4"]
			for row in 3:
				P.call(r, Toys.box(Vector3(0.84, 0.03, 0.3)), Vector3(0, 0.2 + row * 0.4, 0.05), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				for k in 4:
					P.call(r, Toys.box(Vector3(0.14, 0.24, 0.1)), Vector3(-0.3 + k * 0.2, 0.34 + row * 0.4, 0.16), Color(sc[(row * 2 + k) % 6]), Vector3.ONE, Vector3.ZERO, false)
		"shop_sign":   # a green OPEN sign on a pole, with a little red and white awning
			P.call(r, Toys.cyl(0.25, 0.28, 0.06, 14), Vector3(0, 0.03, 0), Color("6a6a7a"))
			P.call(r, Toys.cyl(0.03, 0.03, 1.0, 8), Vector3(0, 0.55, 0), Color("6a6a7a"))
			P.call(r, Toys.box(Vector3(0.7, 0.3, 0.05)), Vector3(0, 1.15, 0), Color("5ec04a"))
			P.call(r, Toys.box(Vector3(0.6, 0.18, 0.02)), Vector3(0, 1.15, 0.03), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.08, 0.1, 0.01)), Vector3(-0.18 + k * 0.12, 1.15, 0.045), Color("2a8a3a"), Vector3.ONE, Vector3.ZERO, false)
		"checkout_rug":   # a long checkout belt rug in black with yellow stripes
			P.call(r, Toys.box(Vector3(2.0, 0.04, 0.7)), Vector3(0, 0.02, 0), Color("3a3a4a"))
			for k in 6:
				P.call(r, Toys.box(Vector3(0.06, 0.01, 0.6)), Vector3(-0.85 + k * 0.34, 0.045, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"pancake_tower":   # a tall stack of pancakes on a plate with butter and syrup dripping down
			P.call(r, Toys.cyl(0.4, 0.35, 0.04, 18), Vector3(0, 0.02, 0), Color("fdfdf4"))
			for k in 6:
				P.call(r, Toys.cyl(0.3, 0.3, 0.1, 18), Vector3(0, 0.09 + k * 0.11, 0), Color("e8b060" if k % 2 == 0 else "d89a4a"))
			P.call(r, Toys.cyl(0.31, 0.29, 0.03, 18), Vector3(0, 0.73, 0), Color("c8641a"))
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				P.call(r, Toys.cyl(0.035, 0.03, 0.25 + (k % 2) * 0.15, 6), Vector3(cos(a) * 0.29, 0.6 - (k % 2) * 0.07, sin(a) * 0.29), Color("c8641a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.14, 0.07, 0.14)), Vector3(0, 0.78, 0), Color("ffe680"), Vector3.ONE, Vector3(0, 0.5, 0))
		"egg_timer":   # a little egg-shaped kitchen timer with a white face and a red dial
			P.call(r, Toys.sph(0.17), Vector3(0, 0.2, 0), Color("ffd23a"), Vector3(1, 1.2, 1))
			P.call(r, Toys.cyl(0.11, 0.11, 0.02, 16), Vector3(0, 0.22, 0.16), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.02, 0.09, 0.01)), Vector3(0, 0.25, 0.18), Color("e8413b"), Vector3.ONE, Vector3(0, 0, 0.6), false)
			P.call(r, Toys.cyl(0.05, 0.05, 0.05, 10), Vector3(0, 0.42, 0), Color("e8413b"))
		"cereal_bowl":   # a blue bowl of crunchy cereal hoops in milk, with a spoon
			P.call(r, Toys.cyl(0.32, 0.2, 0.22, 18), Vector3(0, 0.11, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.29, 0.29, 0.02, 18), Vector3(0, 0.21, 0), Color("fdfdf4"))
			var cc := ["ff9a2e", "e8413b", "ffd23a", "5ec04a", "c88aff"]
			for k in 9:
				var a := k * 2.4
				var d := 0.05 + (k % 3) * 0.08
				P.call(r, Toys.cyl(0.04, 0.04, 0.02, 8), Vector3(cos(a) * d, 0.235, sin(a) * d), Color(cc[k % 5]), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.04, 0.02, 0.4)), Vector3(0.18, 0.28, -0.05), Color("b8bcc8"), Vector3.ONE, Vector3(0.4, 0.4, 0))
		"juice_jug":   # a glass jug of orange juice with a handle
			P.call(r, Toys.cyl(0.15, 0.17, 0.45, 16), Vector3(0, 0.23, 0), Color("ff9a2e"))
			P.call(r, Toys.cyl(0.16, 0.16, 0.08, 16), Vector3(0, 0.49, 0), Color("d8f0ff"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.06, 6), Vector3(0.12, 0.52, 0), Color("d8f0ff"), Vector3.ONE, Vector3(0, 0, -0.8))
			P.call(r, Toys.cyl(0.11, 0.11, 0.04, 12), Vector3(-0.2, 0.28, 0), Color("d8f0ff"), Vector3(1, 1, 0.5), Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.05), Vector3(0.06, 0.3, 0.17), Color("5ec04a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
		"breakfast_table":   # a little round table with a checked cloth, two plates and a flower
			paint(r, Toys.cyl(0.55, 0.55, 0.06, 20), Vector3(0, 0.72, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.08, 0.1, 0.7, 10), Vector3(0, 0.35, 0), Color("a86a3a"))
			P.call(r, Toys.cyl(0.3, 0.32, 0.04, 16), Vector3(0, 0.02, 0), Color("a86a3a"))
			for k in 8:
				var a := TAU * k / 8.0
				P.call(r, Toys.box(Vector3(0.12, 0.01, 0.12)), Vector3(cos(a) * 0.4, 0.755, sin(a) * 0.4), Color("fdfdf4"), Vector3.ONE, Vector3(0, -a, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.14, 0.12, 0.02, 14), Vector3(sx * 0.25, 0.77, 0.05), Color("fdfdf4"))
				P.call(r, Toys.cyl(0.07, 0.07, 0.015, 12), Vector3(sx * 0.25, 0.785, 0.05), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.04, 0.05, 0.14, 8), Vector3(0, 0.82, -0.2), Color("8ad8ff"))
			P.call(r, Toys.sph(0.06), Vector3(0, 0.95, -0.2), Color("ff8ac8"))
		"egg_rug":   # a big rug shaped like a fried egg
			P.call(r, Toys.cyl(0.9, 0.9, 0.04, 26), Vector3(0, 0.02, 0), Color("fdfdf4"), Vector3(1.2, 1, 0.9))
			P.call(r, Toys.cyl(0.32, 0.32, 0.06, 20), Vector3(0.12, 0.04, 0.05), Color("ffc83a"))
		"frog_fountain":   # a stone pond bowl with a green frog spitting a stream of water
			P.call(r, Toys.cyl(0.5, 0.45, 0.25, 20), Vector3(0, 0.12, 0), Color("8a8e96"))
			P.call(r, Toys.cyl(0.43, 0.43, 0.02, 20), Vector3(0, 0.24, 0), Color("3a8ae8"))
			P.call(r, Toys.sph(0.16), Vector3(-0.2, 0.38, 0), Color("5ec04a"), Vector3(1, 0.8, 1))
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.06), Vector3(-0.15, 0.52, sz * 0.07), Color("5ec04a"))
				P.call(r, Toys.sph(0.03), Vector3(-0.11, 0.54, sz * 0.07), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				P.call(r, Toys.sph(0.04), Vector3(-0.02 + k * 0.08, 0.44 + sin(k * 0.7) * 0.14 - k * 0.03, 0), Color("8ad8ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.12, 0.12, 0.02, 12), Vector3(0.22, 0.26, 0.15), Color("4aa83a"))
		"ringding_toy":   # a blue singing frog toy with racing goggles and a big grin: RING DING!
			P.call(r, Toys.cyl(0.3, 0.32, 0.08, 16), Vector3(0, 0.04, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.16), Vector3(0, 0.28, 0), Color("4a8ad8"), Vector3(0.9, 1.1, 0.8))
			P.call(r, Toys.sph(0.17), Vector3(0, 0.55, 0.02), Color("4a8ad8"), Vector3(1.15, 0.9, 1))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.1, 0.68, 0.08), Color("fdfdf4"))
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.1, 0.69, 0.15), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.05, 0.05, 0.25, 6), Vector3(sx * 0.15, 0.08, 0.05), Color("4a8ad8"), Vector3.ONE, Vector3(0, 0, sx * 0.3))
			P.call(r, Toys.sph(0.19), Vector3(0, 0.71, -0.07), Color("6a4a2a"), Vector3(1.05, 0.45, 0.95))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.05, 0.05, 0.03, 12), Vector3(sx * 0.08, 0.79, 0.04), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2 - 0.5, 0, 0))
			P.call(r, Toys.box(Vector3(0.2, 0.04, 0.02)), Vector3(0, 0.49, 0.18), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"lily_lamp":   # a lamp with a pink water lily flower for a shade
			P.call(r, Toys.cyl(0.25, 0.25, 0.05, 16), Vector3(0, 0.03, 0), Color("4aa83a"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.85, 8), Vector3(0, 0.45, 0), Color("4aa83a"))
			for k in 6:
				var a := TAU * k / 6.0
				P.call(r, Toys.sph(0.14), Vector3(cos(a) * 0.14, 0.95, sin(a) * 0.14), Color("ff8ac8"), Vector3(0.6, 1, 0.6), Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5))
			P.call(r, Toys.sph(0.09), Vector3(0, 0.95, 0), Color("ffd23a"))
		"cattail_vase":   # a tall blue vase full of brown cattails
			P.call(r, Toys.cyl(0.12, 0.16, 0.45, 14), Vector3(0, 0.23, 0), Color("3a6ae8"))
			for k in 4:
				var a := k * 1.6
				P.call(r, Toys.cyl(0.012, 0.012, 0.7, 4), Vector3(cos(a) * 0.06, 0.75, sin(a) * 0.06), Color("4aa83a"), Vector3.ONE, Vector3(sin(a) * 0.15, 0, cos(a) * 0.15), false)
				P.call(r, Toys.cyl(0.035, 0.035, 0.18, 8), Vector3(cos(a) * 0.1, 1.05 + (k % 2) * 0.05, sin(a) * 0.1), Color("8a5a3a"))
		"frog_stool":   # a round green stool with frog eyes on the edge
			paint(r, Toys.cyl(0.25, 0.22, 0.4, 16), Vector3(0, 0.2, 0), Color("5ec04a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.1, 0.42, 0.18), Color("fdfdf4"))
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.1, 0.43, 0.24), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.2, 0.02, 0.01)), Vector3(0, 0.3, 0.25), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"pond_rug":   # a round blue pond rug with lily pads and a little pink flower
			P.call(r, Toys.cyl(0.9, 0.9, 0.04, 28), Vector3(0, 0.02, 0), Color("3a8ae8"))
			for k in 5:
				var a := k * 1.3
				var d := 0.3 + (k % 3) * 0.17
				P.call(r, Toys.cyl(0.14, 0.14, 0.01, 14), Vector3(cos(a) * d, 0.045, sin(a) * d), Color("4aa83a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(0.3, 0.06, 0), Color("ff8ac8"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
		"bubble_blower":   # a pink pump on a stand blowing a big bubble gum bubble
			P.call(r, Toys.cyl(0.25, 0.3, 0.12, 16), Vector3(0, 0.06, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.12, 0.12, 0.45, 12), Vector3(0, 0.33, 0), Color("ff6ab4"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.3, 6), Vector3(0, 0.7, 0), Color("b8bcc8"))
			P.call(r, Toys.box(Vector3(0.3, 0.06, 0.06)), Vector3(0, 0.86, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.25, 8), Vector3(0.2, 0.45, 0), Color("ff6ab4"), Vector3.ONE, Vector3(0, 0, -PI / 2))
			P.call(r, Toys.sph(0.28), Vector3(0.6, 0.48, 0), Color("ff8ac8"))
			P.call(r, Toys.sph(0.07), Vector3(0.68, 0.58, 0.18), Color("ffd8ec"), Vector3.ONE, Vector3.ZERO, false)
		"gum_dispenser":   # a tall blue gumball dispenser with a crank and a little coin slot
			P.call(r, Toys.box(Vector3(0.4, 0.4, 0.35)), Vector3(0, 0.2, 0), Color("3a6ae8"))
			P.call(r, Toys.box(Vector3(0.14, 0.1, 0.02)), Vector3(0, 0.12, 0.18), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.07, 0.07, 0.05, 12), Vector3(0, 0.3, 0.19), Color("b8bcc8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.14, 0.03, 0.03)), Vector3(0, 0.3, 0.22), Color("e8413b"), Vector3.ONE, Vector3(0, 0, 0.5))
			var gc := ["ff6ab4", "ffd23a", "5ec04a", "ff9a2e", "c88aff", "e8413b"]
			P.call(r, Toys.sph(0.16), Vector3(0, 0.58, 0), Color("ff6ab4"))   # a ball of gumballs (glass would hide them)
			for k in 12:
				var a := k * 2.4
				var yy := -0.15 + (k % 4) * 0.1
				var rr := sqrt(maxf(0.0, 0.04 - yy * yy * 0.9)) + 0.03
				P.call(r, Toys.sph(0.07), Vector3(cos(a) * rr * 0.9, 0.58 + yy, sin(a) * rr * 0.9 + 0.03), Color(gc[k % 6]))
			P.call(r, Toys.cyl(0.08, 0.12, 0.08, 12), Vector3(0, 0.82, 0), Color("3a6ae8"))
		"giant_gumdrop":   # a big squishy gumdrop covered in sugar
			paint(r, Toys.cyl(0.18, 0.4, 0.55, 18), Vector3(0, 0.28, 0), Color("5ec04a"))
			paint(r, Toys.sph(0.2), Vector3(0, 0.55, 0), Color("5ec04a"), Vector3(1, 0.6, 1))
			for k in 10:
				var a := k * 2.4
				P.call(r, Toys.box(Vector3(0.03, 0.03, 0.03)), Vector3(cos(a) * (0.22 + (k % 3) * 0.05), 0.15 + (k % 4) * 0.1, sin(a) * (0.22 + (k % 3) * 0.05) + 0.06), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"bubble_chair":   # a round bubble chair hanging open at the front, with a soft cushion
			P.call(r, Toys.cyl(0.25, 0.3, 0.06, 16), Vector3(0, 0.03, 0), Color("b8bcc8"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.2, 8), Vector3(0, 0.15, 0), Color("b8bcc8"))
			paint(r, Toys.sph(0.45), Vector3(0, 0.65, -0.08), Color("ff6ab4"), Vector3(1, 1, 0.75))
			P.call(r, Toys.sph(0.36), Vector3(0, 0.62, 0.08), Color("ffd8ec"), Vector3(1, 0.95, 0.55))
			P.call(r, Toys.cyl(0.3, 0.3, 0.1, 16), Vector3(0, 0.36, 0.06), Color("ffd23a"))
		"sweet_lamp":   # a lamp that looks like a giant swirly lollipop
			P.call(r, Toys.cyl(0.2, 0.25, 0.08, 14), Vector3(0, 0.04, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.035, 0.035, 1.2, 8), Vector3(0, 0.62, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.32, 0.32, 0.1, 22), Vector3(0, 1.32, 0), Color("ff6ab4"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for k in 3:
				P.call(r, Toys.cyl(0.26 - k * 0.08, 0.26 - k * 0.08, 0.11, 20), Vector3(0, 1.32, 0.002 * k), Color("fdfdf4" if k % 2 == 0 else "ff6ab4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"gumball_rug":   # a round white rug covered in coloured gumball spots
			P.call(r, Toys.cyl(0.9, 0.9, 0.04, 28), Vector3(0, 0.02, 0), Color("fdfdf4"))
			var rc := ["ff6ab4", "ffd23a", "3a8ae8", "5ec04a", "ff9a2e", "c88aff", "e8413b"]
			for k in 12:
				var a := k * 2.39
				var d := 0.2 + (k % 4) * 0.17
				P.call(r, Toys.cyl(0.09, 0.09, 0.01, 12), Vector3(cos(a) * d, 0.045, sin(a) * d), Color(rc[k % 7]), Vector3.ONE, Vector3.ZERO, false)
		"toy_jet":   # a shiny blue toy jet with wings, a tail fin and a round window
			P.call(r, Toys.cyl(0.18, 0.12, 1.1, 14), Vector3(0, 0.4, 0), Color("3a6ae8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.18), Vector3(0, 0.4, 0.55), Color("3a6ae8"), Vector3(1, 1, 1.3))
			P.call(r, Toys.sph(0.1), Vector3(0, 0.5, 0.52), Color("8ad8ff"), Vector3(1, 0.7, 1.2))
			P.call(r, Toys.box(Vector3(1.3, 0.05, 0.3)), Vector3(0, 0.38, 0.05), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.5, 0.04, 0.18)), Vector3(0, 0.45, -0.5), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.04, 0.3, 0.2)), Vector3(0, 0.6, -0.52), Color("e8413b"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.06, 0.06, 0.22, 10), Vector3(sx * 0.35, 0.31, 0.08), Color("b8bcc8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.04, 0.2, 0.04)), Vector3(0, 0.12, 0.3), Color("6a6a7a"))
			P.call(r, Toys.box(Vector3(0.5, 0.04, 0.04)), Vector3(0, 0.12, -0.15), Color("6a6a7a"))
			P.call(r, Toys.box(Vector3(0.6, 0.04, 0.5)), Vector3(0, 0.02, 0), Color("6a6a7a"))
		"tower_radio":   # a little control tower radio with a microphone and blinking lights
			P.call(r, Toys.box(Vector3(0.6, 0.35, 0.35)), Vector3(0, 0.18, 0), Color("6a6a7a"))
			P.call(r, Toys.box(Vector3(0.5, 0.15, 0.02)), Vector3(0, 0.24, 0.18), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			var lc := ["e8413b", "5ec04a", "ffd23a"]
			for k in 3:
				P.call(r, Toys.sph(0.03), Vector3(-0.15 + k * 0.15, 0.08, 0.18), Color(lc[k]), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.01, 0.01, 0.4, 4), Vector3(0.22, 0.55, 0), Color("b8bcc8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.015, 0.015, 0.25, 6), Vector3(-0.2, 0.45, 0.05), Color("23233a"), Vector3.ONE, Vector3(0.3, 0, 0))
			P.call(r, Toys.sph(0.05), Vector3(-0.2, 0.58, 0.09), Color("23233a"))
		"hot_air_balloon":   # a striped hot air balloon tied over a little basket
			P.call(r, Toys.box(Vector3(0.4, 0.3, 0.4)), Vector3(0, 0.15, 0), Color("c8963a"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.01, 0.01, 0.6, 4), Vector3(sx * 0.17, 0.6, sz * 0.17), Color("8a5a3a"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.sph(0.6), Vector3(0, 1.5, 0), Color("e8413b"), Vector3(1, 1.15, 1))
			for k in 4:
				P.call(r, Toys.sph(0.6), Vector3(0, 1.5, 0), Color("ffd23a"), Vector3(0.08, 1.17, 1.02), Vector3(0, k * PI / 4, 0), false)
			P.call(r, Toys.cyl(0.2, 0.12, 0.2, 14), Vector3(0, 0.88, 0), Color("e8413b"))
		"luggage_cart":   # a little airport cart with a red and a yellow suitcase
			P.call(r, Toys.box(Vector3(0.8, 0.06, 0.5)), Vector3(0, 0.15, 0), Color("b8bcc8"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.07, 0.07, 0.05, 12), Vector3(sx * 0.3, 0.07, sz * 0.22), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.02, 0.02, 0.6, 6), Vector3(-0.4, 0.45, 0), Color("b8bcc8"))
			P.call(r, Toys.box(Vector3(0.45, 0.32, 0.18)), Vector3(0.05, 0.34, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.3, 0.25, 0.16)), Vector3(0.05, 0.63, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.12, 0.04, 0.04)), Vector3(0.05, 0.78, 0), Color("23233a"))
		"windsock_pole":   # a pole with an orange and white striped wind sock blowing out
			P.call(r, Toys.cyl(0.04, 0.05, 1.8, 8), Vector3(0, 0.9, 0), Color("b8bcc8"))
			for k in 4:
				P.call(r, Toys.cyl(0.14 - k * 0.022, 0.14 - k * 0.025, 0.16, 12), Vector3(0.12 + k * 0.16, 1.68 - k * 0.02, 0), Color("ff9a2e" if k % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"runway_rug":   # a grey runway rug with white dashes and lights on the edges
			P.call(r, Toys.box(Vector3(2.4, 0.04, 0.9)), Vector3(0, 0.02, 0), Color("6a6a7a"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.24, 0.01, 0.07)), Vector3(-0.96 + k * 0.48, 0.045, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.03), Vector3(-0.96 + k * 0.48, 0.05, sz * 0.4), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"cat_tower":   # a tall cat tree with fuzzy platforms, a cubby and a dangling toy
			P.call(r, Toys.box(Vector3(0.8, 0.1, 0.6)), Vector3(0, 0.05, 0), Color("c8a878"))
			P.call(r, Toys.cyl(0.08, 0.08, 1.6, 10), Vector3(-0.2, 0.85, 0), Color("e8d0a0"))
			P.call(r, Toys.cyl(0.08, 0.08, 1.0, 10), Vector3(0.25, 0.55, 0), Color("e8d0a0"))
			P.call(r, Toys.box(Vector3(0.44, 0.34, 0.4)), Vector3(0.18, 0.3, 0), Color("a86a3a"))
			P.call(r, Toys.cyl(0.11, 0.11, 0.02, 14), Vector3(0.18, 0.3, 0.2), Color("4a2a10"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.5, 0.08, 0.45)), Vector3(0.2, 1.06, 0), Color("a86a3a"))
			P.call(r, Toys.box(Vector3(0.5, 0.08, 0.45)), Vector3(-0.2, 1.65, 0), Color("a86a3a"))
			P.call(r, Toys.cyl(0.006, 0.006, 0.3, 4), Vector3(0.38, 0.88, 0.1), Color("dcdcdc"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(0.38, 0.72, 0.1), Color("f48ab8"))
		"squeaky_mouse":   # a gray toy mouse with pink ears and a long tail
			P.call(r, Toys.sph(0.18), Vector3(0, 0.15, 0), Color("b8bcc8"), Vector3(1, 0.8, 1.5))
			P.call(r, Toys.sph(0.03), Vector3(0, 0.17, 0.28), Color("f48ab8"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.08, 0.08, 0.02, 14), Vector3(sx * 0.1, 0.28, 0.12), Color("f48ab8"), Vector3.ONE, Vector3(PI / 2 - 0.3, 0, 0))
				P.call(r, Toys.sph(0.02), Vector3(sx * 0.05, 0.22, 0.22), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.01, 0.01, 0.4, 6), Vector3(0.08, 0.06, -0.38), Color("f48ab8"), Vector3.ONE, Vector3(PI / 2, 0.4, 0))
		"cat_bowl":   # a blue kitty food bowl full of fishy crunchies
			P.call(r, Toys.cyl(0.26, 0.2, 0.14, 18), Vector3(0, 0.07, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.2, 0.2, 0.02, 18), Vector3(0, 0.13, 0), Color("c88a4a"))
			for k in 7:
				P.call(r, Toys.sph(0.03), Vector3(sin(k * 2.1) * 0.12, 0.15, cos(k * 1.7) * 0.12), Color("a86a3a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.14, 0.05, 0.01)), Vector3(0, 0.08, 0.22), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"kitty_bed":   # a round puffy kitty bed with a soft cushion
			paint(r, Toys.cyl(0.42, 0.42, 0.24, 20), Vector3(0, 0.12, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.32, 0.32, 0.1, 20), Vector3(0, 0.22, 0), Color("fdfdf4"))
			for k in 10:
				var a := TAU * k / 10.0
				P.call(r, Toys.sph(0.1), Vector3(cos(a) * 0.38, 0.26, sin(a) * 0.38), Color("e8413b"))
		"yarn_basket":   # a wicker basket full of colorful yarn balls
			P.call(r, Toys.cyl(0.3, 0.25, 0.3, 16), Vector3(0, 0.15, 0), Color("c8963a"))
			P.call(r, Toys.cyl(0.31, 0.31, 0.04, 16), Vector3(0, 0.3, 0), Color("a8762a"))
			var yc := ["f48ab8", "8ad8ff", "ffd23a", "5ec04a"]
			for k in 4:
				P.call(r, Toys.sph(0.12), Vector3(-0.1 + (k % 2) * 0.2, 0.38 + (k / 2) * 0.06, -0.08 + (k / 2) * 0.14), Color(yc[k]))
		"fish_poster":   # a poster of a big orange fish on a little stand
			P.call(r, Toys.box(Vector3(0.06, 1.0, 0.06)), Vector3(0, 0.5, -0.05), Color("6a6a7a"))
			P.call(r, Toys.box(Vector3(0.7, 0.5, 0.03)), Vector3(0, 1.0, 0), Color("8ad8ff"))
			P.call(r, Toys.sph(0.14), Vector3(0.05, 1.0, 0.03), Color("ff9a2e"), Vector3(1.5, 1, 0.3))
			P.call(r, Toys.cyl(0.0, 0.1, 0.14, 3), Vector3(-0.2, 1.0, 0.03), Color("ff9a2e"), Vector3(1, 1, 0.3), Vector3(0, 0, PI / 2))
			P.call(r, Toys.sph(0.02), Vector3(0.16, 1.03, 0.07), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"star_projector":   # a little round night light that shines stars and a moon up the walls
			P.call(r, Toys.cyl(0.26, 0.3, 0.1, 18), Vector3(0, 0.05, 0), Color("3a4a8a"))
			P.call(r, Toys.sph(0.26), Vector3(0, 0.22, 0), Color("5a6ab8"), Vector3(1, 0.9, 1))
			for k in 8:
				var a := TAU * k / 8.0
				P.call(r, Toys.sph(0.035), Vector3(cos(a) * 0.2, 0.3 + sin(k * 1.3) * 0.06, sin(a) * 0.2), Color("ffe88a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(0, 0.47, 0), Color("ffe88a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.0, 0.08, 0.06, 5), Vector3(0, 0.52, 0), Color("ffe88a"), Vector3.ONE, Vector3.ZERO, false)
		"hoot_owl":   # a round brown owl with big yellow eyes on a branch post
			P.call(r, Toys.cyl(0.18, 0.22, 0.06, 14), Vector3(0, 0.03, 0), Color("6a4a2a"))
			P.call(r, Toys.cyl(0.05, 0.06, 0.7, 8), Vector3(0, 0.38, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.6, 0.07, 0.08)), Vector3(0, 0.73, 0), Color("8a5a2a"))
			P.call(r, Toys.sph(0.24), Vector3(0, 0.98, 0), Color("a86a3a"), Vector3(1, 1.15, 0.95))
			P.call(r, Toys.sph(0.16), Vector3(0, 0.92, 0.12), Color("e8c898"), Vector3(1, 1.1, 0.6))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.08, 0.08, 0.04, 14), Vector3(sx * 0.09, 1.08, 0.2), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
				P.call(r, Toys.cyl(0.04, 0.04, 0.05, 12), Vector3(sx * 0.09, 1.08, 0.21), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(r, Toys.cyl(0.0, 0.05, 0.12, 4), Vector3(sx * 0.13, 1.27, 0.0), Color("8a5a3a"), Vector3.ONE, Vector3(0, 0, sx * -0.3))
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.06, 0.76, 0.08), Color("ff9a2e"))
			P.call(r, Toys.cyl(0.0, 0.04, 0.08, 4), Vector3(0, 1.0, 0.25), Color("ff9a2e"), Vector3.ONE, Vector3(PI / 2 + 0.3, 0, 0))
		"firefly_lantern":   # a tall post with a glass lantern full of glowing fireflies
			P.call(r, Toys.cyl(0.18, 0.2, 0.06, 14), Vector3(0, 0.03, 0), Color("3a3a4a"))
			P.call(r, Toys.cyl(0.03, 0.03, 1.2, 8), Vector3(0, 0.63, 0), Color("3a3a4a"))
			P.call(r, Toys.box(Vector3(0.26, 0.04, 0.26)), Vector3(0, 1.25, 0), Color("3a3a4a"))
			P.call(r, Toys.box(Vector3(0.22, 0.28, 0.22)), Vector3(0, 1.41, 0), Color("a8d8c8"))
			P.call(r, Toys.cyl(0.0, 0.2, 0.12, 4), Vector3(0, 1.61, 0), Color("3a3a4a"), Vector3.ONE, Vector3(0, PI / 4, 0))
			for k in 5:
				P.call(r, Toys.sph(0.03), Vector3(sin(k * 2.3) * 0.06, 1.32 + k * 0.04, cos(k * 1.9) * 0.06), Color("e8ff8a"), Vector3.ONE, Vector3.ZERO, false)
		"mushroom_stool":   # a little red mushroom with white spots to sit on
			P.call(r, Toys.cyl(0.12, 0.15, 0.4, 14), Vector3(0, 0.2, 0), Color("f4ece0"))
			P.call(r, Toys.sph(0.32), Vector3(0, 0.44, 0), Color("e8413b"), Vector3(1, 0.5, 1))
			for k in 6:
				var a := TAU * k / 6.0
				P.call(r, Toys.sph(0.05), Vector3(cos(a) * 0.2, 0.53, sin(a) * 0.2), Color("fdfdf4"), Vector3(1, 0.5, 1))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.6, 0), Color("fdfdf4"), Vector3(1, 0.5, 1))
		"bat_house":   # a little wooden bat house on a pole, with a sleepy bat hanging under it
			P.call(r, Toys.cyl(0.18, 0.2, 0.06, 14), Vector3(0, 0.03, 0), Color("6a4a2a"))
			P.call(r, Toys.cyl(0.04, 0.04, 1.2, 8), Vector3(0, 0.63, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.36, 0.4, 0.2)), Vector3(0, 1.35, 0.03), Color("a86a3a"))
			P.call(r, Toys.box(Vector3(0.28, 0.05, 0.28)), Vector3(-0.11, 1.62, 0.03), Color("6a3a1a"), Vector3.ONE, Vector3(0, 0, 0.6))
			P.call(r, Toys.box(Vector3(0.28, 0.05, 0.28)), Vector3(0.11, 1.62, 0.03), Color("6a3a1a"), Vector3.ONE, Vector3(0, 0, -0.6))
			P.call(r, Toys.box(Vector3(0.22, 0.04, 0.01)), Vector3(0, 1.2, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(0.1, 1.07, 0.12), Color("4a3a5a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.0, 0.07, 0.1, 3), Vector3(0.1 + sx * 0.06, 1.05, 0.12), Color("4a3a5a"), Vector3(1, 1, 0.3), Vector3(0, 0, PI))
		"moon_rug":   # a round night blue rug with a yellow moon and stars
			paint(r, Toys.cyl(0.6, 0.6, 0.03, 24), Vector3(0, 0.015, 0), Color("2a3a7a"))
			P.call(r, Toys.cyl(0.18, 0.18, 0.035, 18), Vector3(-0.15, 0.02, -0.05), Color("ffe88a"))
			P.call(r, Toys.cyl(0.15, 0.15, 0.04, 18), Vector3(-0.07, 0.025, -0.1), Color("2a3a7a"))
			for k in 6:
				P.call(r, Toys.sph(0.04), Vector3(0.15 + sin(k * 1.9) * 0.25, 0.03, cos(k * 2.3) * 0.3), Color("ffe88a"), Vector3(1, 0.3, 1), Vector3.ZERO, false)
		"sun_catcher":   # a sparkly glass star hanging from a stand, throwing rainbow dots
			P.call(r, Toys.cyl(0.22, 0.25, 0.06, 16), Vector3(0, 0.03, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.025, 0.025, 1.4, 8), Vector3(-0.25, 0.7, 0), Color("c8a878"))
			P.call(r, Toys.box(Vector3(0.4, 0.04, 0.04)), Vector3(-0.07, 1.4, 0), Color("c8a878"))
			P.call(r, Toys.cyl(0.006, 0.006, 0.25, 4), Vector3(0.1, 1.27, 0), Color("dcdcdc"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				var a := TAU * k / 5.0
				P.call(r, Toys.cyl(0.0, 0.07, 0.18, 4), Vector3(0.1 + sin(a) * 0.1, 1.0 + cos(a) * 0.1, 0), Color("c8e8ff"), Vector3(1, 1, 0.4), Vector3(0, 0, -a))
			P.call(r, Toys.sph(0.08), Vector3(0.1, 1.0, 0), Color("e8f8ff"), Vector3(1, 1, 0.5))
			var rc := ["e8413b", "ff9a2e", "ffd23a", "5ec04a", "3a8ae8", "8a5aff"]
			for k in 6:
				P.call(r, Toys.sph(0.03), Vector3(-0.1 + k * 0.08, 0.015, 0.25), Color(rc[k]), Vector3(1, 0.3, 1), Vector3.ZERO, false)
		"pot_of_gold":   # a black pot overflowing with gold coins
			P.call(r, Toys.sph(0.32), Vector3(0, 0.3, 0), Color("23233a"), Vector3(1, 0.9, 1))
			P.call(r, Toys.cyl(0.3, 0.3, 0.06, 20), Vector3(0, 0.55, 0), Color("3a3a4a"))
			P.call(r, Toys.sph(0.27), Vector3(0, 0.56, 0), Color("ffd23a"), Vector3(1, 0.4, 1))
			for k in 7:
				var a := TAU * k / 7.0
				P.call(r, Toys.cyl(0.06, 0.06, 0.02, 12), Vector3(cos(a) * 0.17, 0.66 + (k % 2) * 0.03, sin(a) * 0.17), Color("f0b82a"), Vector3.ONE, Vector3(0.4, a, 0.3))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.2, 0.04, 0.1), Color("23233a"))
		"rainbow_bridge":   # a little arched rainbow you can look at, with fluffy clouds at both feet
			var bc := ["e8413b", "ff9a2e", "ffd23a", "5ec04a", "3a8ae8", "8a5aff"]
			for band in 6:
				var rad := 0.7 - band * 0.07
				for k in 13:
					var a := PI * k / 12.0
					P.call(r, Toys.box(Vector3(rad * PI / 12.0 + 0.02, 0.075, 0.12)), Vector3(cos(a) * rad, sin(a) * rad + 0.08, 0), Color(bc[band]), Vector3.ONE, Vector3(0, 0, a + PI / 2))
			for sx in [-1.0, 1.0]:
				for k in 3:
					P.call(r, Toys.sph(0.12), Vector3(sx * (0.55 + k * 0.1), 0.1 + (k % 2) * 0.05, 0.02), Color("fdfdf4"))
		"cloud_couch":   # a puffy white cloud sofa with little rainbow pillows
			for k in 4:
				P.call(r, Toys.sph(0.24), Vector3(-0.36 + k * 0.24, 0.22, 0.05), Color("fdfdf4"), Vector3(1, 0.85, 1.2))
			for k in 3:
				P.call(r, Toys.sph(0.22), Vector3(-0.24 + k * 0.24, 0.5, -0.18), Color("f4f4fc"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.2), Vector3(sx * 0.5, 0.4, 0.0), Color("f4f4fc"))
			P.call(r, Toys.box(Vector3(0.2, 0.18, 0.08)), Vector3(-0.15, 0.48, 0.02), Color("f48ab8"), Vector3.ONE, Vector3(-0.3, 0, 0.2))
			P.call(r, Toys.box(Vector3(0.2, 0.18, 0.08)), Vector3(0.18, 0.48, 0.02), Color("8ad8ff"), Vector3.ONE, Vector3(-0.3, 0, -0.2))
		"rainbow_windsock":   # a rainbow striped windsock on a tall pole
			P.call(r, Toys.cyl(0.2, 0.22, 0.06, 14), Vector3(0, 0.03, 0), Color("6a6a7a"))
			P.call(r, Toys.cyl(0.025, 0.025, 1.7, 8), Vector3(0, 0.85, 0), Color("b8bcc8"))
			var wc := ["e8413b", "ff9a2e", "ffd23a", "5ec04a", "3a8ae8"]
			for k in 5:
				P.call(r, Toys.cyl(0.13 - k * 0.018, 0.14 - k * 0.018, 0.13, 14), Vector3(0.1 + k * 0.13, 1.55 - k * 0.03, 0), Color(wc[k]), Vector3.ONE, Vector3(0, 0, PI / 2 - 0.2))
		"stripe_rug":   # a flat rug with rainbow stripes
			var sc := ["e8413b", "ff9a2e", "ffd23a", "5ec04a", "3a8ae8", "8a5aff"]
			for k in 6:
				paint(r, Toys.box(Vector3(1.0, 0.03, 0.12)), Vector3(0, 0.015, -0.3 + k * 0.12), Color(sc[k]))
		"choco_bunny":   # a big chocolate bunny sitting up, with a pink bow and a shiny gold foil bottom
			P.call(r, Toys.cyl(0.3, 0.32, 0.12, 18), Vector3(0, 0.06, 0), Color("ffd23a"))
			P.call(r, Toys.sph(0.3), Vector3(0, 0.38, 0), Color("7a4a2a"), Vector3(1, 1.15, 0.95))
			P.call(r, Toys.sph(0.2), Vector3(0, 0.76, 0.04), Color("7a4a2a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.08, 1.02, 0.0), Color("7a4a2a"), Vector3(0.8, 2.4, 0.6), Vector3(0, 0, sx * -0.15))
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.08, 0.8, 0.21), Color("3a1a0a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.12, 0.56, 0.22), Color("8a5a3a"))
			P.call(r, Toys.sph(0.04), Vector3(0, 0.74, 0.23), Color("f48ab8"))
			P.call(r, Toys.sph(0.06), Vector3(-0.06, 0.6, 0.17), Color("f48ab8"), Vector3(1.2, 0.8, 0.6))
			P.call(r, Toys.sph(0.06), Vector3(0.06, 0.6, 0.17), Color("f48ab8"), Vector3(1.2, 0.8, 0.6))
		"toy_conveyor":   # a little factory conveyor belt carrying chocolates, with a big red button
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 0.4, 0.4)), Vector3(sx * 0.5, 0.2, 0), Color("8a8a9a"))
			P.call(r, Toys.box(Vector3(1.1, 0.06, 0.36)), Vector3(0, 0.42, 0), Color("23233a"))
			for k in 4:
				P.call(r, Toys.cyl(0.05, 0.05, 0.38, 10), Vector3(-0.42 + k * 0.28, 0.38, 0), Color("b8bcc8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.16, 0.1, 0.16)), Vector3(-0.3 + k * 0.3, 0.5, 0), Color(["6a3a1a", "a86a3a", "6a3a1a"][k]))
			P.call(r, Toys.box(Vector3(0.2, 0.3, 0.2)), Vector3(0.55, 0.15, 0.32), Color("4a4a5a"))
			P.call(r, Toys.cyl(0.06, 0.07, 0.06, 12), Vector3(0.55, 0.33, 0.32), Color("e8413b"))
		"giant_lollipop":   # a giant swirly lollipop on a white stick
			P.call(r, Toys.cyl(0.18, 0.2, 0.08, 14), Vector3(0, 0.04, 0), Color("f48ab8"))
			P.call(r, Toys.cyl(0.04, 0.04, 1.2, 8), Vector3(0, 0.64, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.4, 0.4, 0.1, 24), Vector3(0, 1.36, 0), Color("f48ab8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for k in 3:
				P.call(r, Toys.cyl(0.32 - k * 0.1, 0.32 - k * 0.1, 0.11 + k * 0.005, 22), Vector3(0, 1.36, 0.002 * k), Color(["fdfdf4", "e8413b", "ffd23a"][k]), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.07, 0.07, 0.13, 12), Vector3(0, 1.36, 0.006), Color("8ad8ff"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"cocoa_mug":   # a big mug of hot cocoa with marshmallows
			P.call(r, Toys.cyl(0.32, 0.28, 0.6, 20), Vector3(0, 0.3, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.29, 0.29, 0.02, 20), Vector3(0, 0.6, 0), Color("6a3a1a"))
			P.call(r, Toys.cyl(0.33, 0.33, 0.06, 20), Vector3(0, 0.15, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.12, 0.12, 0.08, 14), Vector3(0.36, 0.33, 0), Color("e8413b"), Vector3(1, 1.6, 1), Vector3(PI / 2, 0, 0))
			for k in 4:
				var a := TAU * k / 4.0 + 0.4
				P.call(r, Toys.box(Vector3(0.09, 0.07, 0.09)), Vector3(cos(a) * 0.14, 0.64, sin(a) * 0.14), Color("fdfdf4"), Vector3.ONE, Vector3(0, a, 0.2))
		"choco_bench":   # a bench that is a giant chocolate bar with squares, a bite out of one end
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.1, 0.3, 0.4)), Vector3(sx * 0.5, 0.15, 0), Color("4a2a10"))
			for k in 5:
				var wide := 0.22 if k < 4 else 0.14
				P.call(r, Toys.box(Vector3(wide, 0.14, 0.44)), Vector3(-0.48 + k * 0.24 - (0.04 if k == 4 else 0.0), 0.37, 0), Color("7a4a2a"))
			P.call(r, Toys.box(Vector3(0.5, 0.15, 0.46)), Vector3(-0.38, 0.36, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.52, 0.04, 0.48)), Vector3(-0.38, 0.36, 0), Color("ffd23a"))
		"wrapper_rug":   # a flat rug like a giant candy wrapper, twisted at both ends
			paint(r, Toys.box(Vector3(1.0, 0.03, 0.6)), Vector3(0, 0.015, 0), Color("e8413b"))
			paint(r, Toys.box(Vector3(0.6, 0.035, 0.3)), Vector3(0, 0.02, 0), Color("fdfdf4"))
			for sx in [-1.0, 1.0]:
				for tw in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.34, 0.03, 0.12)), Vector3(sx * 0.62, 0.017, tw * 0.1), Color("ffd23a"), Vector3.ONE, Vector3(0, tw * sx * 0.45, 0))
		"arcade_cabinet":   # a tall arcade game cabinet with a glowing screen, a joystick and buttons
			P.call(r, Toys.box(Vector3(0.7, 1.7, 0.6)), Vector3(0, 0.85, 0), Color("3a3ac8"))
			P.call(r, Toys.box(Vector3(0.72, 0.2, 0.62)), Vector3(0, 1.62, 0.01), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.5, 0.4, 0.02)), Vector3(0, 1.2, 0.3), Color("1a1a2a"), Vector3.ONE, Vector3.ZERO, false)
			var pc := ["ffd23a", "5ec04a", "e8413b", "8ad8ff"]
			for k in 4:
				P.call(r, Toys.box(Vector3(0.06, 0.06, 0.01)), Vector3(-0.15 + k * 0.1, 1.15 + (k % 2) * 0.12, 0.32), Color(pc[k]), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.72, 0.08, 0.3)), Vector3(0, 0.88, 0.35), Color("23233a"))
			P.call(r, Toys.cyl(0.02, 0.02, 0.12, 6), Vector3(-0.15, 0.98, 0.38), Color("b8bcc8"))
			P.call(r, Toys.sph(0.045), Vector3(-0.15, 1.05, 0.38), Color("e8413b"))
			for k in 2:
				P.call(r, Toys.cyl(0.04, 0.04, 0.03, 10), Vector3(0.08 + k * 0.12, 0.93, 0.38), Color(["ffd23a", "3a8ae8"][k]))
		"pixel_heart":   # a big blocky red heart made of little cubes, on a stand
			P.call(r, Toys.box(Vector3(0.5, 0.08, 0.3)), Vector3(0, 0.04, 0), Color("23233a"))
			var rows := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
			for y in rows.size():
				for x in 7:
					if rows[y][x] == "1":
						P.call(r, Toys.box(Vector3(0.11, 0.11, 0.12)), Vector3((x - 3) * 0.11, 0.67 - y * 0.11, 0), Color("ff5a7a" if x == 1 and y == 1 else "e8314b"))
		"giant_controller":   # a giant game controller lying on the floor
			P.call(r, Toys.box(Vector3(1.0, 0.18, 0.5)), Vector3(0, 0.09, 0), Color("4a4a5a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.25, 0.25, 0.18, 16), Vector3(sx * 0.5, 0.09, 0.05), Color("4a4a5a"))
			P.call(r, Toys.box(Vector3(0.24, 0.05, 0.08)), Vector3(-0.42, 0.2, 0.02), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.08, 0.05, 0.24)), Vector3(-0.42, 0.2, 0.02), Color("23233a"))
			var bc := ["e8413b", "ffd23a", "5ec04a", "3a8ae8"]
			for k in 4:
				var a := TAU * k / 4.0
				P.call(r, Toys.cyl(0.045, 0.045, 0.05, 10), Vector3(0.42 + cos(a) * 0.09, 0.2, 0.02 + sin(a) * 0.09), Color(bc[k]))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 0.03, 0.04)), Vector3(sx * 0.07, 0.19, 0.05), Color("b8bcc8"))
		"high_score_board":   # a black score board on two legs with bright yellow numbers
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 1.0, 0.08)), Vector3(sx * 0.4, 0.5, 0), Color("6a6a7a"))
			P.call(r, Toys.box(Vector3(1.0, 0.6, 0.1)), Vector3(0, 1.2, 0), Color("1a1a2a"))
			P.call(r, Toys.box(Vector3(1.04, 0.1, 0.12)), Vector3(0, 1.52, 0), Color("e8413b"))
			for row in 3:
				for k in 5:
					P.call(r, Toys.box(Vector3(0.1, 0.1, 0.01)), Vector3(-0.3 + k * 0.15, 1.36 - row * 0.15, 0.06), Color(["ffd23a", "5ef08a", "8ad8ff"][row]), Vector3(0.8, 0.7, 1), Vector3.ZERO, false)
		"pixel_rug":   # a flat rug of colorful squares, like a game screen
			var rc := ["e8413b", "3a8ae8", "ffd23a", "5ec04a"]
			for x in 5:
				for z in 4:
					paint(r, Toys.box(Vector3(0.24, 0.03, 0.24)), Vector3((x - 2) * 0.24, 0.015, (z - 1.5) * 0.24), Color(rc[(x + z * 2) % 4]))
		"coin_stack":   # a tall stack of big blocky gold coins
			for k in 6:
				P.call(r, Toys.cyl(0.24, 0.24, 0.1, 8), Vector3(sin(k * 1.7) * 0.03, 0.06 + k * 0.12, cos(k * 1.3) * 0.03), Color("ffd23a" if k % 2 == 0 else "f0b82a"))
			P.call(r, Toys.cyl(0.2, 0.2, 0.06, 8), Vector3(0.1, 0.8, 0.05), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0.3))
			P.call(r, Toys.box(Vector3(0.05, 0.2, 0.02)), Vector3(0.1, 0.8, 0.09), Color("f0b82a"), Vector3.ONE, Vector3(0, 0, 0.3), false)
		"space_radio":   # a silver radio box with a dish on top and blinking lights
			P.call(r, Toys.box(Vector3(0.6, 0.5, 0.4)), Vector3(0, 0.25, 0), Color("b8c0c8"))
			P.call(r, Toys.box(Vector3(0.4, 0.2, 0.02)), Vector3(0, 0.3, 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.sph(0.03), Vector3(-0.12 + k * 0.12, 0.3, 0.22), Color(["e8413b", "ffd23a", "5ef08a"][k]), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.03, 0.03, 0.4, 8), Vector3(0.15, 0.7, 0), Color("8a8a9a"))
			P.call(r, Toys.cyl(0.25, 0.04, 0.12, 18), Vector3(0.15, 0.95, 0.05), Color("e8e8f0"), Vector3.ONE, Vector3(0.6, 0, 0))
			P.call(r, Toys.cyl(0.015, 0.015, 0.4, 6), Vector3(-0.2, 0.7, 0), Color("8a8a9a"))
			P.call(r, Toys.sph(0.04), Vector3(-0.2, 0.92, 0), Color("e8413b"))
		"toy_astronaut":   # a chubby toy astronaut in a white suit with a gold visor, waving a little flag
			P.call(r, Toys.box(Vector3(0.36, 0.4, 0.26)), Vector3(0, 0.45, 0), Color("f4f4f8"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.13, 0.26, 0.15)), Vector3(sx * 0.1, 0.13, 0), Color("f4f4f8"))
				P.call(r, Toys.box(Vector3(0.12, 0.08, 0.17)), Vector3(sx * 0.1, 0.04, 0.01), Color("8a8a9a"))
			P.call(r, Toys.box(Vector3(0.1, 0.3, 0.12)), Vector3(-0.24, 0.5, 0), Color("f4f4f8"))
			P.call(r, Toys.box(Vector3(0.1, 0.3, 0.12)), Vector3(0.26, 0.72, 0), Color("f4f4f8"), Vector3.ONE, Vector3(0, 0, 0.5))
			P.call(r, Toys.cyl(0.015, 0.015, 0.4, 6), Vector3(0.36, 0.92, 0), Color("8a8a9a"))
			P.call(r, Toys.box(Vector3(0.18, 0.12, 0.01)), Vector3(0.45, 1.05, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.24, 0.3, 0.12)), Vector3(0, 0.48, -0.18), Color("b8c0c8"))
			P.call(r, Toys.box(Vector3(0.14, 0.1, 0.02)), Vector3(0, 0.5, 0.14), Color("3a8ae8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.21), Vector3(0, 0.84, 0), Color("f4f4f8"))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.84, 0.15), Color("ffc83a"), Vector3(1.1, 0.85, 0.5))
		"planet_mobile":   # colorful planets and a sun hanging from a stand
			P.call(r, Toys.cyl(0.25, 0.28, 0.06, 16), Vector3(0, 0.03, 0), Color("4a4a6a"))
			P.call(r, Toys.cyl(0.03, 0.03, 1.5, 8), Vector3(0, 0.78, 0), Color("8a8a9a"))
			P.call(r, Toys.box(Vector3(1.0, 0.03, 0.03)), Vector3(0, 1.52, 0), Color("8a8a9a"))
			P.call(r, Toys.sph(0.12), Vector3(0, 1.66, 0), Color("ffd23a"))
			var pc := ["3a8ae8", "e8613b", "5ec04a", "c88aff"]
			for k in 4:
				var px := -0.45 + k * 0.3
				P.call(r, Toys.cyl(0.006, 0.006, 0.3, 4), Vector3(px, 1.36, 0), Color("dcdcdc"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.08 + (k % 2) * 0.03), Vector3(px, 1.17, 0), Color(pc[k]))
			P.call(r, Toys.cyl(0.16, 0.16, 0.01, 18), Vector3(-0.15, 1.17, 0), Color("ffd8a0"), Vector3.ONE, Vector3(0.4, 0, 0.3), false)
		"moon_globe":   # a gray moon with craters on a little stand
			P.call(r, Toys.cyl(0.2, 0.24, 0.06, 16), Vector3(0, 0.03, 0), Color("4a3a6a"))
			P.call(r, Toys.cyl(0.03, 0.03, 0.25, 8), Vector3(0, 0.18, 0), Color("ffd23a"))
			P.call(r, Toys.sph(0.32), Vector3(0, 0.62, 0), Color("c8c8d0"))
			for k in 7:
				var a := TAU * k / 7.0
				P.call(r, Toys.sph(0.06 + (k % 3) * 0.02), Vector3(cos(a) * 0.24, 0.62 + sin(a * 2.0) * 0.18, sin(a) * 0.24 + 0.04), Color("9a9aa8"), Vector3(1, 1, 0.4))
		"star_map":   # a dark blue star map on an easel, with stars and a dotted path
			P.call(r, Toys.box(Vector3(0.06, 1.3, 0.06)), Vector3(-0.3, 0.65, -0.12), Color("8a5a2a"), Vector3.ONE, Vector3(-0.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.06, 1.3, 0.06)), Vector3(0.3, 0.65, -0.12), Color("8a5a2a"), Vector3.ONE, Vector3(-0.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.06, 1.0, 0.06)), Vector3(0, 0.5, -0.32), Color("8a5a2a"), Vector3.ONE, Vector3(0.35, 0, 0))
			paint(r, Toys.box(Vector3(0.8, 0.6, 0.04)), Vector3(0, 0.95, -0.02), Color("1a2a5a"), Vector3.ONE, Vector3(-0.15, 0, 0))
			for k in 9:
				var sx := -0.32 + fmod(k * 0.37, 0.64)
				var sy := 0.72 + fmod(k * 0.23, 0.46)
				P.call(r, Toys.sph(0.022 + (k % 3) * 0.008), Vector3(sx, sy, 0.02 + (sy - 0.95) * 0.15), Color("ffe88a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.05), Vector3(0.22, 1.12, 0.05), Color("e8613b"))
		"astro_snacks":   # a little box of space food pouches
			P.call(r, Toys.box(Vector3(0.6, 0.3, 0.4)), Vector3(0, 0.15, 0), Color("e8e8f0"))
			P.call(r, Toys.box(Vector3(0.62, 0.05, 0.42)), Vector3(0, 0.3, 0), Color("3a8ae8"))
			var sc := ["e8413b", "5ec04a", "ffd23a"]
			for k in 3:
				P.call(r, Toys.box(Vector3(0.13, 0.22, 0.04)), Vector3(-0.17 + k * 0.17, 0.4, 0.02), Color("c8c8d0"), Vector3.ONE, Vector3(0, 0, (k - 1) * 0.15))
				P.call(r, Toys.box(Vector3(0.1, 0.08, 0.01)), Vector3(-0.17 + k * 0.17, 0.4, 0.045), Color(sc[k]), Vector3.ONE, Vector3(0, 0, (k - 1) * 0.15), false)
		"sonar_screen":   # a round green sonar screen with a sweeping line and blips, on a little desk
			P.call(r, Toys.box(Vector3(0.7, 0.5, 0.45)), Vector3(0, 0.25, 0), Color("6a7a8a"))
			P.call(r, Toys.box(Vector3(0.6, 0.45, 0.2)), Vector3(0, 0.72, -0.08), Color("4a5a6a"), Vector3.ONE, Vector3(-0.25, 0, 0))
			P.call(r, Toys.cyl(0.2, 0.2, 0.03, 20), Vector3(0, 0.74, 0.04), Color("1a4a2a"), Vector3.ONE, Vector3(PI / 2 - 0.25, 0, 0))
			P.call(r, Toys.box(Vector3(0.18, 0.015, 0.01)), Vector3(0.08, 0.76, 0.06), Color("5ef08a"), Vector3.ONE, Vector3(-0.25, 0, 0.5), false)
			for k in 3:
				P.call(r, Toys.sph(0.025), Vector3(-0.1 + k * 0.08, 0.7 + (k % 2) * 0.08, 0.06), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.cyl(0.03, 0.03, 0.03, 10), Vector3(-0.2 + k * 0.2, 0.52, 0.2), Color(["e8413b", "ffd23a", "5ec04a"][k]), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"diving_helmet":   # an old brass diving helmet with round glass windows and bolts
			P.call(r, Toys.cyl(0.36, 0.4, 0.14, 20), Vector3(0, 0.07, 0), Color("c8963a"))
			P.call(r, Toys.sph(0.36), Vector3(0, 0.46, 0), Color("d8a64a"))
			P.call(r, Toys.cyl(0.17, 0.17, 0.08, 18), Vector3(0, 0.46, 0.36), Color("c8963a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.13, 0.13, 0.09, 18), Vector3(0, 0.46, 0.37), Color("8ad8ff"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.08, 0.08, 0.05, 14), Vector3(sx * 0.33, 0.48, 0.05), Color("8ad8ff"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for k in 6:
				var a := TAU * k / 6.0
				P.call(r, Toys.sph(0.03), Vector3(cos(a) * 0.38, 0.12, sin(a) * 0.38), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.06, 0.06, 0.1, 10), Vector3(0, 0.84, 0), Color("c8963a"))
		"porthole":   # a round ship window with a brass rim, showing the deep blue sea and a little fish
			P.call(r, Toys.box(Vector3(0.12, 0.1, 0.5)), Vector3(0, 0.05, 0), Color("6a7a8a"))
			P.call(r, Toys.cyl(0.4, 0.4, 0.1, 22), Vector3(0, 0.55, 0), Color("c8963a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.32, 0.32, 0.11, 22), Vector3(0, 0.55, 0), Color("2a6ab8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.07), Vector3(0.04, 0.52, 0.06), Color("ff9a2e"), Vector3(1.4, 1, 0.5))
			P.call(r, Toys.cyl(0.0, 0.05, 0.06, 6), Vector3(-0.09, 0.52, 0.06), Color("ff9a2e"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for k in 8:
				var a := TAU * k / 8.0
				P.call(r, Toys.sph(0.03), Vector3(cos(a) * 0.36, 0.55 + sin(a) * 0.36, 0.06), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"life_ring":   # a red and white life ring hanging on a wooden post
			P.call(r, Toys.box(Vector3(0.12, 1.0, 0.12)), Vector3(0, 0.5, -0.22), Color("8a5a2a"))
			for k in 12:
				var a := TAU * k / 12.0
				P.call(r, Toys.sph(0.09), Vector3(cos(a) * 0.28, 0.62 + sin(a) * 0.28, 0.06), Color("e8413b" if (k / 3) % 2 == 0 else "fdfdf4"))
		"toy_periscope":   # a tall yellow toy periscope poking up out of a little blue sea
			paint(r, Toys.cyl(0.32, 0.36, 0.12, 18), Vector3(0, 0.06, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.06, 0.06, 1.2, 10), Vector3(0, 0.66, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.14, 0.14, 0.3)), Vector3(0, 1.3, 0.08), Color("ffd23a"))
			P.call(r, Toys.cyl(0.05, 0.05, 0.02, 12), Vector3(0, 1.3, 0.23), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"message_bottle":   # a green glass bottle lying on the sand with a rolled-up note inside
			P.call(r, Toys.cyl(0.3, 0.34, 0.06, 16), Vector3(0, 0.03, 0), Color("f4dca0"))
			P.call(r, Toys.cyl(0.12, 0.12, 0.4, 14), Vector3(0, 0.18, 0), Color("6ac08a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.04, 0.1, 0.12, 12), Vector3(0.26, 0.18, 0), Color("6ac08a"), Vector3.ONE, Vector3(0, 0, -PI / 2))
			P.call(r, Toys.cyl(0.045, 0.045, 0.06, 10), Vector3(0.35, 0.18, 0), Color("8a5a2a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.06, 0.06, 0.26, 10), Vector3(-0.02, 0.18, 0.0), Color("f4e8c8"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"toy_carousel":   # a little merry-go-round: a striped roof, gold poles and ponies
			P.call(r, Toys.cyl(0.55, 0.58, 0.12, 20), Vector3(0, 0.06, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.08, 0.08, 1.0, 10), Vector3(0, 0.6, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.0, 0.62, 0.3, 12), Vector3(0, 1.18, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.0, 0.5, 0.25, 12), Vector3(0, 1.22, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, PI / 12, 0))
			P.call(r, Toys.sph(0.06), Vector3(0, 1.36, 0), Color("ffd23a"))
			var pc := ["fdfdf4", "ff8ac0", "8ad8ff", "ffd23a"]
			for k in 4:
				var a := TAU * k / 4.0
				var o := Vector3(cos(a) * 0.4, 0, sin(a) * 0.4)
				P.call(r, Toys.cyl(0.02, 0.02, 0.95, 6), o + Vector3(0, 0.58, 0), Color("ffd23a"))
				P.call(r, Toys.box(Vector3(0.1, 0.14, 0.26)), o + Vector3(0, 0.45 + (k % 2) * 0.1, 0), Color(pc[k]), Vector3.ONE, Vector3(0, -a, 0))
				P.call(r, Toys.box(Vector3(0.08, 0.14, 0.08)), o + Vector3(0, 0.58 + (k % 2) * 0.1, 0) + Vector3(-sin(a), 0, cos(a)) * 0.12, Color(pc[k]), Vector3.ONE, Vector3(0, -a, 0))
		"toy_coaster":   # a little roller coaster hill with a red car at the top
			for k in 7:
				var x := -0.6 + k * 0.2
				var h := 0.75 * exp(-x * x * 4.0)
				P.call(r, Toys.cyl(0.02, 0.02, h + 0.06, 6), Vector3(x, (h + 0.06) / 2.0, 0), Color("b8bcc8"))
				P.call(r, Toys.box(Vector3(0.22, 0.04, 0.3)), Vector3(x, h + 0.08, 0), Color("3a8ae8"), Vector3.ONE, Vector3(0, 0, atan(-6.0 * x * exp(-x * x * 4.0))))
			P.call(r, Toys.box(Vector3(0.24, 0.14, 0.24)), Vector3(0, 0.92, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.06), Vector3(0, 1.03, 0), Color("ffd23a"))
		"cotton_candy":   # a cotton candy stand: a striped cart with big pink and blue clouds of candy
			P.call(r, Toys.box(Vector3(0.7, 0.6, 0.45)), Vector3(0, 0.36, 0), Color("fdfdf4"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.1, 0.6, 0.46)), Vector3(-0.27 + k * 0.18, 0.36, 0), Color("ff8ac0"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.05, 0.05, 0.08, 10), Vector3(sx * 0.3, 0.04, 0.24), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.015, 0.015, 0.4, 6), Vector3(-0.15, 0.86, 0), Color("fdfdf4"))
			P.call(r, Toys.sph(0.17), Vector3(-0.15, 1.12, 0), Color("ffb8dc"), Vector3(1, 1.2, 1))
			P.call(r, Toys.cyl(0.015, 0.015, 0.36, 6), Vector3(0.17, 0.84, 0.05), Color("fdfdf4"))
			P.call(r, Toys.sph(0.15), Vector3(0.17, 1.07, 0.05), Color("a8d8ff"), Vector3(1, 1.2, 1))
		"ferris_wheel":   # a little ferris wheel with coloured seats on two legs
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 1.0, 0.05)), Vector3(sx * 0.25, 0.48, 0.12), Color("b8bcc8"), Vector3.ONE, Vector3(0, 0, sx * 0.25))
				P.call(r, Toys.box(Vector3(0.05, 1.0, 0.05)), Vector3(sx * 0.25, 0.48, -0.12), Color("b8bcc8"), Vector3.ONE, Vector3(0, 0, sx * 0.25))
			for k in 24:
				var a := TAU * k / 24.0
				P.call(r, Toys.box(Vector3(0.05, 0.18, 0.05)), Vector3(cos(a) * 0.58, 0.95 + sin(a) * 0.58, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, a))
			P.call(r, Toys.cyl(0.08, 0.08, 0.3, 10), Vector3(0, 0.95, 0), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			var sc := ["ffd23a", "3a8ae8", "5ec04a", "ff8ac0", "e8413b", "a85ae8"]
			for k in 6:
				var a := TAU * k / 6.0
				P.call(r, Toys.box(Vector3(0.03, 0.6, 0.03)), Vector3(cos(a) * 0.3, 0.95 + sin(a) * 0.3, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, a + PI / 2))
				P.call(r, Toys.box(Vector3(0.16, 0.13, 0.2)), Vector3(cos(a) * 0.62, 0.84 + sin(a) * 0.62, 0), Color(sc[k]))
		"ring_toss":   # a ring toss game: three bottles on a little table and rings to throw
			P.call(r, Toys.box(Vector3(0.7, 0.4, 0.45)), Vector3(0, 0.2, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.74, 0.04, 0.49)), Vector3(0, 0.42, 0), Color("fdfdf4"))
			for k in 3:
				P.call(r, Toys.cyl(0.05, 0.06, 0.2, 10), Vector3(-0.22 + k * 0.22, 0.54, 0), Color("5ec04a"))
				P.call(r, Toys.cyl(0.02, 0.03, 0.1, 8), Vector3(-0.22 + k * 0.22, 0.69, 0), Color("5ec04a"))
			P.call(r, Toys.cyl(0.08, 0.08, 0.02, 14), Vector3(0.0, 0.52, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.08, 0.08, 0.02, 14), Vector3(0.22, 0.46, 0.14), Color("3a8ae8"))
		"ticket_stand":   # a little ticket stand with a striped roof and a TICKETS sign
			paint(r, Toys.box(Vector3(0.7, 0.9, 0.5)), Vector3(0, 0.45, 0), Color("3a8ae8"))
			P.call(r, Toys.box(Vector3(0.5, 0.3, 0.02)), Vector3(0, 0.62, 0.26), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.74, 0.06, 0.6)), Vector3(0, 0.42, 0.06), Color("fdfdf4"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.16, 0.06, 0.66)), Vector3(-0.32 + k * 0.16, 1.0, 0.04), Color("e8413b" if k % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3(0.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.5, 0.18, 0.04)), Vector3(0, 1.2, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.38, 0.05, 0.02)), Vector3(0, 1.2, 0.025), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"magic_cape":   # a black magic cape with a red lining on a coat stand
			P.call(r, Toys.cyl(0.18, 0.22, 0.06, 12), Vector3(0, 0.03, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.03, 0.03, 1.4, 8), Vector3(0, 0.72, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.12, 0.34, 0.9, 14), Vector3(0, 0.9, 0), Color("23233a"))
			P.call(r, Toys.cyl(0.11, 0.33, 0.88, 14), Vector3(0, 0.9, 0.02), Color("c8323a"), Vector3(1, 1, 0.9))
			P.call(r, Toys.sph(0.06), Vector3(0, 1.38, 0.08), Color("ffd23a"))
		"toy_sleigh":   # a red sleigh with curly gold runners and a sack of toys
			paint(r, Toys.box(Vector3(0.6, 0.3, 0.9)), Vector3(0, 0.35, 0), Color("e8413b"))
			paint(r, Toys.box(Vector3(0.6, 0.3, 0.12)), Vector3(0, 0.55, -0.4), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.62, 0.05, 0.92)), Vector3(0, 0.51, 0), Color("ffd23a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 0.05, 1.1)), Vector3(sx * 0.26, 0.04, 0.05), Color("ffd23a"))
				P.call(r, Toys.cyl(0.1, 0.1, 0.05, 12), Vector3(sx * 0.26, 0.14, 0.6), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2))
				for z in [-0.3, 0.3]:
					P.call(r, Toys.box(Vector3(0.04, 0.18, 0.04)), Vector3(sx * 0.26, 0.14, z), Color("ffd23a"))
			P.call(r, Toys.sph(0.22), Vector3(0, 0.62, -0.15), Color("8a5a2a"), Vector3(1, 1.1, 1))
			P.call(r, Toys.box(Vector3(0.14, 0.14, 0.14)), Vector3(0.1, 0.84, -0.1), Color("3a8ae8"))
			P.call(r, Toys.sph(0.07), Vector3(-0.08, 0.84, -0.2), Color("5ec04a"))
		"xmas_tree":   # a Christmas tree with coloured baubles and a gold star on top
			P.call(r, Toys.cyl(0.12, 0.12, 0.2, 8), Vector3(0, 0.1, 0), Color("6b3a1a"))
			for k in 3:
				P.call(r, Toys.cyl(0.02, 0.5 - k * 0.12, 0.5, 14), Vector3(0, 0.42 + k * 0.32, 0), Color("2e8a3a"))
			var bc := [Color("e8413b"), Color("ffd23a"), Color("3a8ae8"), Color("ff8ac0"), Color("fdfdf4")]
			for k in 9:
				var a := k * 2.4
				var h := 0.3 + (k % 3) * 0.32
				var rr := 0.42 - (k % 3) * 0.12
				P.call(r, Toys.sph(0.05), Vector3(cos(a) * rr, h, sin(a) * rr), bc[k % 5], Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.box(Vector3(0.06, 0.14, 0.04)), Vector3(sin(a) * 0.06, 1.5 + cos(a) * 0.06, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -a), false)
		"gift_stack":   # a stack of wrapped presents with ribbons
			var cols := [["e8413b", "ffd23a"], ["3a8ae8", "fdfdf4"], ["5ec04a", "e8413b"], ["ff8ac0", "fdfdf4"]]
			var at := [Vector3(-0.2, 0.18, 0.0), Vector3(0.22, 0.14, 0.12), Vector3(0.0, 0.14, -0.28), Vector3(-0.1, 0.5, -0.02)]
			var sz := [0.36, 0.28, 0.28, 0.26]
			for k in 4:
				var c: Array = cols[k]
				var s := float(sz[k])
				P.call(r, Toys.box(Vector3.ONE * s), at[k], Color(c[0]), Vector3.ONE, Vector3(0, k * 0.4, 0))
				P.call(r, Toys.box(Vector3(s + 0.02, s + 0.02, 0.06)), at[k], Color(c[1]), Vector3.ONE, Vector3(0, k * 0.4, 0))
				P.call(r, Toys.box(Vector3(0.06, s + 0.02, s + 0.02)), at[k], Color(c[1]), Vector3.ONE, Vector3(0, k * 0.4, 0))
		"snow_globe":   # a snow globe with a little snowy house inside, on a wooden base
			P.call(r, Toys.cyl(0.3, 0.34, 0.18, 16), Vector3(0, 0.09, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.16, 0.14, 0.16)), Vector3(0, 0.3, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.02, 0.14, 0.1, 4), Vector3(0, 0.42, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, PI / 4, 0))
			P.call(r, Toys.cyl(0.26, 0.26, 0.03, 16), Vector3(0, 0.2, 0), Color("fdfdf4"))
			P.call(r, Toys.sph(0.32), Vector3(0, 0.48, 0), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, true, 0.4)
		"gingerbread_house":   # a gingerbread house with white icing and sweets
			P.call(r, Toys.box(Vector3(0.6, 0.4, 0.5)), Vector3(0, 0.2, 0), Color("b8743a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.42, 0.06, 0.6)), Vector3(sx * 0.16, 0.56, 0), Color("b8743a"), Vector3.ONE, Vector3(0, 0, -sx * 0.75))
				P.call(r, Toys.box(Vector3(0.44, 0.03, 0.62)), Vector3(sx * 0.17, 0.6, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -sx * 0.75))
			P.call(r, Toys.box(Vector3(0.16, 0.24, 0.02)), Vector3(0, 0.12, 0.26), Color("6b3a1a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.12, 0.12, 0.02)), Vector3(sx * 0.18, 0.24, 0.26), Color("ffd23a"))
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.26, 0.38, 0.26), Color("e8413b" if sx < 0 else "5ec04a"), Vector3.ONE, Vector3.ZERO, false)
		"milk_cookies":   # a glass of milk and a plate of cookies
			P.call(r, Toys.cyl(0.3, 0.26, 0.04, 16), Vector3(0, 0.02, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.09, 0.08, 0.3, 12), Vector3(0.12, 0.19, -0.06), Color("fdfdf4"))
			for k in 3:
				P.call(r, Toys.cyl(0.08, 0.08, 0.03, 12), Vector3(-0.1 + k * 0.05, 0.05 + k * 0.03, 0.08 - k * 0.02), Color("c98a4a"))
		"toy_canoe":   # a little wooden canoe with a paddle across it
			paint(r, Toys.sph(0.5), Vector3(0, 0.14, 0), Color("c0603a"), Vector3(0.55, 0.3, 2.2))
			P.call(r, Toys.sph(0.44), Vector3(0, 0.2, 0), Color("6b3a1a"), Vector3(0.5, 0.22, 2.05))
			for k in 2:
				P.call(r, Toys.box(Vector3(0.46, 0.04, 0.1)), Vector3(0, 0.27, -0.3 + k * 0.6), Color("c99a5a"))
			P.call(r, Toys.cyl(0.03, 0.03, 1.1, 6), Vector3(0.05, 0.36, 0), Color("c99a5a"), Vector3.ONE, Vector3(PI / 2, 0, 0.3))
			P.call(r, Toys.box(Vector3(0.14, 0.03, 0.28)), Vector3(0.11, 0.41, 0.58), Color("c99a5a"), Vector3.ONE, Vector3(0, 0, 0.3))
		"owl_post":   # a brown owl sitting on a wooden post
			P.call(r, Toys.box(Vector3(0.18, 1.0, 0.18)), Vector3(0, 0.5, 0), Color("8a5a2a"))
			P.call(r, Toys.sph(0.22), Vector3(0, 1.2, 0), Color("8a6a4a"), Vector3(1, 1.2, 0.9))
			P.call(r, Toys.sph(0.14), Vector3(0, 1.16, 0.12), Color("e8d0a8"), Vector3(1, 1.2, 0.6))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.09, 1.3, 0.16), Color("fdfdf4"))
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.09, 1.3, 0.22), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.06, 0.1, 0.06)), Vector3(sx * 0.13, 1.47, 0), Color("8a6a4a"), Vector3.ONE, Vector3(0, 0, -sx * 0.3))
			P.call(r, Toys.box(Vector3(0.05, 0.06, 0.06)), Vector3(0, 1.22, 0.22), Color("ffb02e"))
		"camp_backpack":   # a big green hiking backpack with a rolled-up blanket on top
			paint(r, Toys.box(Vector3(0.5, 0.6, 0.3)), Vector3(0, 0.3, 0), Color("4a9a3a"))
			P.call(r, Toys.box(Vector3(0.36, 0.22, 0.1)), Vector3(0, 0.22, 0.19), Color("3a7a2a"))
			P.call(r, Toys.cyl(0.1, 0.1, 0.54, 10), Vector3(0, 0.7, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.5, 0.04)), Vector3(sx * 0.15, 0.35, -0.17), Color("23233a"))
		"smores_plate":   # a plate of s'mores: biscuits, chocolate and a fluffy marshmallow
			P.call(r, Toys.cyl(0.36, 0.3, 0.04, 18), Vector3(0, 0.02, 0), Color("fdfdf4"))
			for k in 3:
				var a := k * TAU / 3.0
				var at := Vector3(cos(a) * 0.17, 0.06, sin(a) * 0.17)
				P.call(r, Toys.box(Vector3(0.14, 0.03, 0.14)), at, Color("d8a060"), Vector3.ONE, Vector3(0, a, 0))
				P.call(r, Toys.box(Vector3(0.12, 0.02, 0.12)), at + Vector3(0, 0.025, 0), Color("6b3a1a"), Vector3.ONE, Vector3(0, a, 0))
				P.call(r, Toys.cyl(0.06, 0.06, 0.06, 10), at + Vector3(0, 0.065, 0), Color("fdfdf4"))
				P.call(r, Toys.box(Vector3(0.14, 0.03, 0.14)), at + Vector3(0, 0.11, 0), Color("d8a060"), Vector3.ONE, Vector3(0, a, 0))
		"camp_cooler":   # a blue and white cooler box
			paint(r, Toys.box(Vector3(0.7, 0.42, 0.42)), Vector3(0, 0.21, 0), Color("3a8ae8"))
			P.call(r, Toys.box(Vector3(0.72, 0.1, 0.44)), Vector3(0, 0.46, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.3, 0.05, 0.06)), Vector3(0, 0.53, 0), Color("fdfdf4"))
		"camp_sign":   # a wooden signpost with arrows: CAMP, LAKE and WOODS
			P.call(r, Toys.box(Vector3(0.12, 1.3, 0.12)), Vector3(0, 0.65, 0), Color("8a5a2a"))
			var arm := [Color("c99a5a"), Color("b0804a"), Color("c99a5a")]
			for k in 3:
				var dx := 0.22 if k % 2 == 0 else -0.22
				P.call(r, Toys.box(Vector3(0.5, 0.14, 0.04)), Vector3(dx, 1.15 - k * 0.22, 0.07), arm[k], Vector3.ONE, Vector3(0, k * 0.3, 0))
				P.call(r, Toys.box(Vector3(0.3, 0.03, 0.01)), Vector3(dx, 1.15 - k * 0.22, 0.095), Color("3a2a1a"), Vector3.ONE, Vector3(0, k * 0.3, 0), false)
		"toy_gokart":   # a little red go-kart with a seat, a steering wheel and big black tyres
			paint(r, Toys.box(Vector3(0.6, 0.12, 1.1)), Vector3(0, 0.2, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.66, 0.1, 0.2)), Vector3(0, 0.22, 0.6), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.36, 0.3, 0.1)), Vector3(0, 0.4, -0.25), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.36, 0.06, 0.3)), Vector3(0, 0.29, -0.12), Color("23233a"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.3, 6), Vector3(0, 0.38, 0.18), Color("8a90a8"), Vector3.ONE, Vector3(-0.8, 0, 0))
			P.call(r, Toys.cyl(0.11, 0.11, 0.03, 12), Vector3(0, 0.49, 0.1), Color("23233a"), Vector3.ONE, Vector3(-0.8, 0, 0))
			P.call(r, Toys.box(Vector3(0.6, 0.04, 0.12)), Vector3(0, 0.6, -0.38), Color("23233a"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.15, 0.15, 0.14, 12), Vector3(sx * 0.37, 0.15, sz * 0.38), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
					P.call(r, Toys.cyl(0.07, 0.07, 0.15, 8), Vector3(sx * 0.37, 0.15, sz * 0.38), Color("b8bcc8"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"start_lights":   # race start lights on a gantry: red, red, yellow, green
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.05, 0.06, 1.5, 8), Vector3(sx * 0.6, 0.75, 0), Color("8a90a8"))
			P.call(r, Toys.box(Vector3(1.3, 0.3, 0.2)), Vector3(0, 1.5, 0), Color("23233a"))
			var lamp := [Color("e8413b"), Color("e8413b"), Color("ffd23e"), Color("5ef08a")]
			for k in 4:
				P.call(r, Toys.cyl(0.1, 0.1, 0.03, 12), Vector3(-0.42 + k * 0.28, 1.5, 0.11), lamp[k], Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"tyre_stack":   # three black tyres stacked up, with a red and white one on top
			for k in 3:
				P.call(r, Toys.cyl(0.36, 0.36, 0.24, 16), Vector3(0, 0.12 + k * 0.25, 0), Color("23233a" if k < 2 else "e8413b"))
			P.call(r, Toys.cyl(0.37, 0.37, 0.06, 16), Vector3(0, 0.62, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.17, 0.17, 0.02, 12), Vector3(0, 0.76, 0), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
		"finish_arch":   # a FINISH arch with a black and white checked top
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.16, 1.3, 0.16)), Vector3(sx * 0.7, 0.65, 0), Color("fdfdf4"))
			for fx in 10:
				for fy in 2:
					P.call(r, Toys.box(Vector3(0.16, 0.16, 0.12)), Vector3(-0.72 + fx * 0.16, 1.36 + fy * 0.16, 0), Color("fdfdf4" if (fx + fy) % 2 == 0 else "23233a"))
		"race_helmet":   # a shiny racing helmet on a little stand
			P.call(r, Toys.cyl(0.2, 0.24, 0.1, 12), Vector3(0, 0.05, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.4, 8), Vector3(0, 0.3, 0), Color("3a3f4f"))
			paint(r, Toys.sph(0.32), Vector3(0, 0.75, 0), Color("e8413b"), Vector3(1, 0.95, 1.05))
			P.call(r, Toys.box(Vector3(0.08, 0.04, 0.68)), Vector3(0, 1.06, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.44, 0.16, 0.06)), Vector3(0, 0.76, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, true, 0.2)
		"pit_toolbox":   # a red pit toolbox on wheels with a spanner on top
			paint(r, Toys.box(Vector3(0.6, 0.45, 0.4)), Vector3(0, 0.3, 0), Color("e8413b"))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.5, 0.02, 0.02)), Vector3(0, 0.18 + k * 0.13, 0.21), Color("b8bcc8"))
			P.call(r, Toys.box(Vector3(0.4, 0.04, 0.06)), Vector3(0.02, 0.55, 0), Color("b8bcc8"), Vector3.ONE, Vector3(0, 0.4, 0))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.24, 0.04, 0.14), Color("23233a"))
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.24, 0.04, -0.14), Color("23233a"))
		"toy_police_car":   # a black and white police car with a blue and red light bar
			P.call(r, Toys.box(Vector3(1.2, 0.3, 0.6)), Vector3(0, 0.3, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(1.22, 0.12, 0.62)), Vector3(0, 0.2, 0), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.6, 0.24, 0.56)), Vector3(-0.05, 0.57, 0), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.5, 0.18, 0.58)), Vector3(-0.05, 0.58, 0), Color("bfe6ff"))
			P.call(r, Toys.box(Vector3(0.14, 0.08, 0.16)), Vector3(-0.05, 0.73, -0.1), Color("3a8ae8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.14, 0.08, 0.16)), Vector3(-0.05, 0.73, 0.1), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.13, 0.13, 0.08, 12), Vector3(sx * 0.38, 0.13, sz * 0.31), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"jail_cell":   # a little toy jail with grey bars and a gold lock
			P.call(r, Toys.box(Vector3(0.9, 0.08, 0.6)), Vector3(0, 0.04, 0), Color("5a5f6f"))
			P.call(r, Toys.box(Vector3(0.9, 0.08, 0.6)), Vector3(0, 1.2, 0), Color("5a5f6f"))
			for k in 7:
				P.call(r, Toys.cyl(0.025, 0.025, 1.12, 6), Vector3(-0.42 + k * 0.14, 0.62, 0.28), Color("9aa0ad"))
				P.call(r, Toys.cyl(0.025, 0.025, 1.12, 6), Vector3(-0.42 + k * 0.14, 0.62, -0.28), Color("9aa0ad"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 1.12, 0.6)), Vector3(sx * 0.45, 0.62, 0), Color("9aa0ad"))
			P.call(r, Toys.box(Vector3(0.12, 0.14, 0.05)), Vector3(0.14, 0.6, 0.31), Color("ffd23e"))
		"big_badge":   # a giant gold police star badge on a stand
			P.call(r, Toys.box(Vector3(0.4, 0.06, 0.3)), Vector3(0, 0.03, 0), Color("2a4fb8"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.4, 8), Vector3(0, 0.25, 0), Color("2a4fb8"))
			for k in 6:
				var a := k * TAU / 6.0
				P.call(r, Toys.box(Vector3(0.12, 0.3, 0.05)), Vector3(sin(a) * 0.14, 0.75 + cos(a) * 0.14, 0), Color("ffc21e"), Vector3.ONE, Vector3(0, 0, -a))
				P.call(r, Toys.sph(0.04), Vector3(sin(a) * 0.3, 0.75 + cos(a) * 0.3, 0), Color("ffc21e"))
			P.call(r, Toys.cyl(0.18, 0.18, 0.06, 16), Vector3(0, 0.75, 0), Color("ffd23e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.1, 0.1, 0.02, 16), Vector3(0, 0.75, 0.035), Color("2a4fb8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"stop_sign":   # a red STOP sign on a pole
			P.call(r, Toys.cyl(0.04, 0.05, 1.0, 8), Vector3(0, 0.5, 0), Color("9aa0ad"))
			P.call(r, Toys.cyl(0.3, 0.3, 0.04, 8), Vector3(0, 1.1, 0.03), Color("e8413b"), Vector3.ONE, Vector3(PI / 2, PI / 8, 0))
			P.call(r, Toys.box(Vector3(0.36, 0.09, 0.02)), Vector3(0, 1.1, 0.06), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"police_desk":   # a front desk with a bell and a little blue light
			paint(r, Toys.box(Vector3(1.1, 0.7, 0.45)), Vector3(0, 0.35, 0), Color("2a4fb8"))
			P.call(r, Toys.box(Vector3(1.16, 0.05, 0.5)), Vector3(0, 0.72, 0), Color("c99a5a"))
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.02)), Vector3(0, 0.45, 0.23), Color("ffd23e"))
			P.call(r, Toys.cyl(0.07, 0.09, 0.07, 12), Vector3(0.35, 0.78, 0), Color("ffd23e"))
			P.call(r, Toys.sph(0.07), Vector3(-0.38, 0.8, 0), Color("3a8ae8"), Vector3.ONE, Vector3.ZERO, false)
		"donut_box":   # an open box of donuts with sprinkles
			P.call(r, Toys.box(Vector3(0.7, 0.1, 0.5)), Vector3(0, 0.05, 0), Color("ff8ac0"))
			P.call(r, Toys.box(Vector3(0.7, 0.4, 0.03)), Vector3(0, 0.25, -0.26), Color("ff8ac0"), Vector3.ONE, Vector3(-0.3, 0, 0))
			var icing := [Color("ff5aa8"), Color("6b3a1a"), Color("fdfdf4"), Color("ffd23e"), Color("6ad8ff"), Color("ff5aa8")]
			for k in 6:
				var at := Vector3(-0.22 + (k % 3) * 0.22, 0.13, -0.1 + (k / 3) * 0.2)
				P.call(r, Toys.cyl(0.09, 0.09, 0.05, 12), at, Color("e8b060"))
				P.call(r, Toys.cyl(0.085, 0.085, 0.02, 12), at + Vector3(0, 0.03, 0), icing[k])
		"toy_doghouse":   # a little dog house with a red roof, a round door and a name sign
			paint(r, Toys.box(Vector3(0.8, 0.6, 0.8)), Vector3(0, 0.3, 0), Color("c99a5a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.58, 0.08, 0.95)), Vector3(sx * 0.21, 0.78, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -sx * 0.7))
			P.call(r, Toys.box(Vector3(0.36, 0.4, 0.02)), Vector3(0, 0.2, 0.41), Color("3a2a1a"))
			P.call(r, Toys.cyl(0.18, 0.18, 0.02, 14), Vector3(0, 0.4, 0.41), Color("3a2a1a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.box(Vector3(0.36, 0.1, 0.02)), Vector3(0, 0.66, 0.41), Color("fdfdf4"))
		"ball_launcher":   # a tennis ball launcher with a ball in the cup
			P.call(r, Toys.box(Vector3(0.5, 0.5, 0.5)), Vector3(0, 0.25, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.18, 0.14, 0.45, 12), Vector3(0, 0.6, 0.1), Color("ffb02e"), Vector3.ONE, Vector3(0.4, 0, 0))
			P.call(r, Toys.sph(0.13), Vector3(0, 0.85, 0.2), Color("d8f04a"))
			P.call(r, Toys.box(Vector3(0.2, 0.06, 0.02)), Vector3(0, 0.3, 0.26), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
		"dog_bowl":   # a dog bowl full of biscuits
			paint(r, Toys.cyl(0.32, 0.26, 0.16, 16), Vector3(0, 0.08, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.26, 0.26, 0.04, 16), Vector3(0, 0.15, 0), Color("a8692e"))
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.box(Vector3(0.08, 0.04, 0.05)), Vector3(cos(a) * 0.14, 0.18, sin(a) * 0.14), Color("c98a4a"), Vector3.ONE, Vector3(0, a, 0))
		"dog_bed":   # a soft round dog bed with a bone pillow
			paint(r, Toys.cyl(0.55, 0.5, 0.22, 18), Vector3(0, 0.11, 0), Color("3a8ae8"))
			P.call(r, Toys.cyl(0.42, 0.42, 0.08, 18), Vector3(0, 0.2, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.05, 0.05, 0.3, 8), Vector3(0, 0.27, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.16, 0.27, 0), Color("fdfdf4"))
		"paw_rug":   # a round rug with big paw prints
			P.call(r, Toys.cyl(0.7, 0.7, 0.02, 24), Vector3(0, 0.01, 0), Color("6ad8ff"))
			for k in 2:
				var at := Vector3(-0.22 + k * 0.44, 0.03, -0.1 + k * 0.2)
				P.call(r, Toys.cyl(0.13, 0.13, 0.01, 12), at, Color("fdfdf4"))
				for t in 3:
					P.call(r, Toys.cyl(0.05, 0.05, 0.01, 8), at + Vector3(-0.1 + t * 0.1, 0, -0.17 + absf(t - 1) * 0.04), Color("fdfdf4"))
		"biscuit_jar":   # a glass jar of bone biscuits with a red lid
			P.call(r, Toys.cyl(0.22, 0.22, 0.5, 14), Vector3(0, 0.25, 0), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, true, 0.4)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.18, 0.06, 0.06)), Vector3(0.04 * (k % 2), 0.1 + k * 0.1, 0.05 * (k % 3) - 0.05), Color("c98a4a"), Vector3.ONE, Vector3(0, k * 0.8, 0))
			P.call(r, Toys.cyl(0.24, 0.24, 0.08, 14), Vector3(0, 0.54, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.06), Vector3(0, 0.62, 0), Color("e8413b"))
		"rocking_unicorn":   # a white rocking unicorn with a rainbow mane and a golden horn
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.1, 1.2)), Vector3(sx * 0.2, 0.08, 0), Color("ff8ad8"), Vector3.ONE, Vector3.ZERO)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.box(Vector3(0.08, 0.35, 0.08)), Vector3(sx * 0.15, 0.3, sz * 0.3), Color("fdfdf4"))
			paint(r, Toys.box(Vector3(0.36, 0.32, 0.8)), Vector3(0, 0.6, 0), Color("fdfdf4"))
			paint(r, Toys.box(Vector3(0.3, 0.3, 0.32)), Vector3(0, 0.92, 0.42), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.0, 0.06, 0.3, 8), Vector3(0, 1.15, 0.5), Color("ffd23a"), Vector3.ONE, Vector3(0.4, 0, 0))
			for k in 4:
				P.call(r, Toys.sph(0.09), Vector3(0, 0.98 - k * 0.12, 0.22 - k * 0.04), Color(["ff4a4a", "ffd23a", "5ec04a", "3a8ae8"][k]))
			P.call(r, Toys.sph(0.11), Vector3(0, 0.6, -0.45), Color("c88aff"), Vector3(0.7, 1.4, 0.7))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.15, 0.96, 0.56), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"rainbow_slide":   # a little slide with a rainbow chute and a ladder
			var cols := ["ff4a4a", "ffd23a", "5ec04a", "3a8ae8", "c88aff"]
			for k in 5:
				P.call(r, Toys.box(Vector3(0.1, 0.05, 1.2)), Vector3(-0.2 + k * 0.1, 0.62, 0.2), Color(cols[k]), Vector3.ONE, Vector3(-0.75, 0, 0))
			P.call(r, Toys.box(Vector3(0.6, 0.06, 0.4)), Vector3(0, 1.05, -0.4), Color("fdfdf4"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 1.05, 0.05)), Vector3(sx * 0.25, 0.52, -0.6), Color("ff8ad8"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.5, 0.04, 0.05)), Vector3(0, 0.2 + k * 0.24, -0.6), Color("ff8ad8"))
		"magic_wand":   # a wand standing in a little pot, with a gold star on top
			P.call(r, Toys.cyl(0.18, 0.14, 0.22, 12), Vector3(0, 0.11, 0), Color("c88aff"))
			P.call(r, Toys.cyl(0.025, 0.025, 0.85, 8), Vector3(0, 0.6, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(0.24, 0.24, 0.06)), Vector3(0, 1.05, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 4), true, 0.7)
			P.call(r, Toys.box(Vector3(0.24, 0.24, 0.06)), Vector3(0, 1.05, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 0.7)
		"cloud_cushion":   # a puffy cloud to sit on
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.sph(0.22), Vector3(cos(a) * 0.3, 0.18, sin(a) * 0.3), Color("fdfdf4"))
			P.call(r, Toys.sph(0.3), Vector3(0, 0.25, 0), Color("ffffff"), Vector3(1, 0.7, 1))
		"rainbow_rug":   # a round rug with rainbow rings
			var cs := ["c88aff", "3a8ae8", "5ec04a", "ffd23a", "ff4a4a"]
			for k in 5:
				P.call(r, Toys.cyl(0.7 - k * 0.13, 0.7 - k * 0.13, 0.02, 24), Vector3(0, 0.01 + k * 0.005, 0), Color(cs[k]))
		"crystal_heart":   # a shiny pink crystal heart on a little stand
			P.call(r, Toys.cyl(0.2, 0.25, 0.12, 12), Vector3(0, 0.06, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.04, 0.06, 0.2, 8), Vector3(0, 0.2, 0), Color("ffd23a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.2), Vector3(sx * 0.13, 0.7, 0), Color("ff8ad8"), Vector3(1, 1, 0.6), Vector3.ZERO, true, 0.8)
			P.call(r, Toys.box(Vector3(0.36, 0.36, 0.2)), Vector3(0, 0.5, 0), Color("ff8ad8"), Vector3.ONE, Vector3(0, 0, PI / 4), true, 0.8)
		"stand_mixer":   # a shiny stand mixer with a bowl and a whisk
			paint(r, Toys.box(Vector3(0.7, 0.12, 0.45)), Vector3(0, 0.06, 0), Color("ff8ac0"))
			paint(r, Toys.box(Vector3(0.2, 0.7, 0.3)), Vector3(-0.25, 0.45, 0), Color("ff8ac0"))
			paint(r, Toys.sph(0.26), Vector3(0.0, 0.85, 0), Color("ff8ac0"), Vector3(1.6, 0.8, 0.9))
			P.call(r, Toys.cyl(0.2, 0.14, 0.26, 14), Vector3(0.12, 0.25, 0), Color("d8dde8"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.sph(0.16), Vector3(0.12, 0.38, 0), Color("fdfdf4"), Vector3(1, 0.4, 1))
			P.call(r, Toys.cyl(0.02, 0.02, 0.3, 6), Vector3(0.18, 0.6, 0), Color("8a90a8"))
		"cupcake_tower":   # three plates of cupcakes on a stand
			P.call(r, Toys.cyl(0.04, 0.04, 1.1, 8), Vector3(0, 0.55, 0), Color("d8dde8"))
			for k in 3:
				var rr := 0.5 - k * 0.14
				var y := 0.1 + k * 0.4
				P.call(r, Toys.cyl(rr, rr, 0.03, 16), Vector3(0, y, 0), Color("fdfdf4"))
				for c in 4 - k:
					var a := c * TAU / float(4 - k)
					var at := Vector3(cos(a) * (rr - 0.12), y + 0.08, sin(a) * (rr - 0.12))
					P.call(r, Toys.cyl(0.07, 0.05, 0.1, 10), at, Color(["ff8ac0", "6ad8ff", "ffd23a"][(c + k) % 3]))
					P.call(r, Toys.sph(0.08), at + Vector3(0, 0.08, 0), Color("fdfdf4"), Vector3(1, 0.8, 1))
		"bread_basket":   # a wicker basket of bread loaves and a baguette
			P.call(r, Toys.cyl(0.4, 0.32, 0.25, 14), Vector3(0, 0.13, 0), Color("c99a5a"))
			P.call(r, Toys.sph(0.16), Vector3(-0.12, 0.28, 0.05), Color("d8a060"), Vector3(1.4, 0.8, 1))
			P.call(r, Toys.sph(0.14), Vector3(0.14, 0.27, -0.08), Color("c98a4a"), Vector3(1.3, 0.8, 1))
			P.call(r, Toys.cyl(0.05, 0.05, 0.7, 8), Vector3(0.05, 0.38, 0.08), Color("e8b070"), Vector3.ONE, Vector3(0, 0, 1.1))
		"rolling_pin":   # a wooden rolling pin with red handles
			P.call(r, Toys.cyl(0.1, 0.1, 0.7, 12), Vector3(0, 0.12, 0), Color("e8c48a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.04, 0.04, 0.18, 8), Vector3(sx * 0.44, 0.12, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"cookie_plate":   # a plate of chocolate chip cookies
			P.call(r, Toys.cyl(0.42, 0.36, 0.05, 18), Vector3(0, 0.03, 0), Color("fdfdf4"))
			for k in 5:
				var a := k * TAU / 5.0
				var at := Vector3(cos(a) * 0.22, 0.08 + 0.02 * k, sin(a) * 0.22) if k < 4 else Vector3(0, 0.14, 0)
				P.call(r, Toys.cyl(0.12, 0.12, 0.04, 12), at, Color("d8a060"))
				P.call(r, Toys.sph(0.025), at + Vector3(0.04, 0.025, 0.02), Color("4a321a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.025), at + Vector3(-0.05, 0.025, -0.03), Color("4a321a"), Vector3.ONE, Vector3.ZERO, false)
		"flour_sack":   # a big sack of flour tied at the top, with a blue label
			P.call(r, Toys.sph(0.32), Vector3(0, 0.32, 0), Color("f4ead8"), Vector3(1, 1.15, 0.85))
			P.call(r, Toys.cyl(0.1, 0.15, 0.16, 10), Vector3(0, 0.7, 0), Color("f4ead8"))
			P.call(r, Toys.cyl(0.11, 0.11, 0.04, 10), Vector3(0, 0.66, 0), Color("c98a4a"))
			P.call(r, Toys.box(Vector3(0.34, 0.18, 0.02)), Vector3(0, 0.32, 0.27), Color("3a8ae8"), Vector3.ONE, Vector3.ZERO, false)
		"toy_treehouse":   # a little wooden house on a trunk, with a red roof and a ladder
			P.call(r, Toys.cyl(0.14, 0.18, 0.9, 10), Vector3(0, 0.45, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.9, 0.08, 0.9)), Vector3(0, 0.92, 0), Color("c99a5a"))
			paint(r, Toys.box(Vector3(0.7, 0.45, 0.7)), Vector3(0, 1.18, 0), Color("e8c48a"))
			P.call(r, Toys.box(Vector3(0.2, 0.3, 0.02)), Vector3(0, 1.12, 0.36), Color("4a321a"))
			P.call(r, Toys.box(Vector3(0.16, 0.14, 0.02)), Vector3(0.2, 1.25, 0.36), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.6, 0.06, 0.9)), Vector3(sx * 0.2, 1.52, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -sx * 0.6))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.04, 0.95, 0.04)), Vector3(sx * 0.14, 0.45, 0.5), Color("c99a5a"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.3, 0.03, 0.04)), Vector3(0, 0.15 + k * 0.22, 0.5), Color("c99a5a"))
		"tire_swing":   # a tire hanging on a rope from a branch on a post
			P.call(r, Toys.cyl(0.07, 0.09, 1.6, 8), Vector3(-0.5, 0.8, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(1.0, 0.1, 0.1)), Vector3(-0.05, 1.55, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.015, 0.015, 0.8, 4), Vector3(0.25, 1.12, 0), Color("e8c48a"))
			P.call(r, Toys.cyl(0.25, 0.25, 0.14, 16), Vector3(0.25, 0.6, 0), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.12, 0.12, 0.16, 12), Vector3(0.25, 0.6, 0), Color("5ec04a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"birdhouse":   # a little birdhouse on a pole, with a round door and a perch
			P.call(r, Toys.cyl(0.04, 0.05, 0.9, 8), Vector3(0, 0.45, 0), Color("8a5a2a"))
			paint(r, Toys.box(Vector3(0.35, 0.35, 0.3)), Vector3(0, 1.07, 0), Color("3a8ae8"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.28, 0.04, 0.38)), Vector3(sx * 0.1, 1.31, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -sx * 0.7))
			P.call(r, Toys.cyl(0.06, 0.06, 0.02, 12), Vector3(0, 1.1, 0.16), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.012, 0.012, 0.12, 4), Vector3(0, 1.0, 0.2), Color("c99a5a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"acorn_pile":   # a little pile of shiny acorns
			for k in 7:
				var a := k * TAU / 6.0
				var at := Vector3(0, 0.3, 0) if k == 6 else Vector3(cos(a) * 0.22, 0.1, sin(a) * 0.22)
				P.call(r, Toys.sph(0.1), at, Color("c98a4a"), Vector3(1, 1.2, 1))
				P.call(r, Toys.sph(0.1), at + Vector3(0, 0.08, 0), Color("6a4a2a"), Vector3(1.05, 0.5, 1.05))
		"log_bench":   # a log split in half to sit on, on two little stumps
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.13, 0.15, 0.3, 10), Vector3(sx * 0.4, 0.15, 0), Color("8a5a2a"))
			P.call(r, Toys.cyl(0.18, 0.18, 1.2, 12), Vector3(0, 0.36, 0), Color("a8692e"), Vector3(1, 1, 0.7), Vector3(0, 0, PI / 2))
			P.call(r, Toys.box(Vector3(1.2, 0.03, 0.22)), Vector3(0, 0.46, 0), Color("e8c48a"))
		"pine_tree":   # a little pine tree in 3 green layers
			P.call(r, Toys.cyl(0.08, 0.1, 0.4, 8), Vector3(0, 0.2, 0), Color("8a5a2a"))
			for k in 3:
				P.call(r, Toys.cyl(0.02, 0.55 - k * 0.14, 0.55, 10), Vector3(0, 0.6 + k * 0.33, 0), Color("2e8a3e" if k % 2 == 0 else "3aa04a"))
		"toy_digger":   # a yellow digger with tracks, a cab and a big scoop arm
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.22, 0.3, 1.1)), Vector3(sx * 0.36, 0.15, 0), Color("23233a"))
			paint(r, Toys.box(Vector3(0.8, 0.3, 0.9)), Vector3(0, 0.45, -0.05), Color("ffd23a"))
			paint(r, Toys.box(Vector3(0.5, 0.45, 0.45)), Vector3(-0.1, 0.82, -0.15), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.4, 0.3, 0.02)), Vector3(-0.1, 0.85, 0.08), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			P.call(r, Toys.box(Vector3(0.12, 0.12, 0.7)), Vector3(0.25, 0.85, 0.5), Color("ffb02e"), Vector3.ONE, Vector3(0.5, 0, 0))
			P.call(r, Toys.box(Vector3(0.12, 0.12, 0.5)), Vector3(0.25, 0.75, 0.95), Color("ffb02e"), Vector3.ONE, Vector3(-0.9, 0, 0))
			P.call(r, Toys.box(Vector3(0.35, 0.25, 0.25)), Vector3(0.25, 0.42, 1.08), Color("6a6f80"), Vector3.ONE, Vector3(0.3, 0, 0))
		"toy_crane":   # a tall yellow crane with a hook hanging down
			P.call(r, Toys.box(Vector3(0.6, 0.15, 0.6)), Vector3(0, 0.08, 0), Color("6a6f80"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.18, 0.28, 0.18)), Vector3(0, 0.3 + k * 0.28, 0), Color("ffd23a" if k % 2 == 0 else "ffb02e"))
			P.call(r, Toys.box(Vector3(1.4, 0.14, 0.14)), Vector3(0.4, 1.6, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.25, 0.25, 0.25)), Vector3(-0.35, 1.5, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.015, 0.015, 0.6, 4), Vector3(0.95, 1.25, 0), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.12, 0.14, 0.06)), Vector3(0.95, 0.9, 0), Color("e8413b"))
		"wheelbarrow":   # a wheelbarrow full of dirt with one wheel at the front
			paint(r, Toys.box(Vector3(0.55, 0.3, 0.8)), Vector3(0, 0.45, 0), Color("3a8ae8"))
			P.call(r, Toys.box(Vector3(0.48, 0.06, 0.7)), Vector3(0, 0.6, 0), Color("a8805a"))
			P.call(r, Toys.sph(0.22), Vector3(0, 0.62, 0), Color("a8805a"), Vector3(1, 0.4, 1.4))
			P.call(r, Toys.cyl(0.16, 0.16, 0.1, 14), Vector3(0, 0.16, 0.5), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 0.05, 0.6)), Vector3(sx * 0.22, 0.4, -0.55), Color("c9a06a"), Vector3.ONE, Vector3(-0.3, 0, 0))
				P.call(r, Toys.box(Vector3(0.05, 0.3, 0.05)), Vector3(sx * 0.2, 0.15, -0.2), Color("6a6f80"))
		"brick_pile":   # a neat pile of red bricks
			for k in 3:
				for j in 3 - k:
					P.call(r, Toys.box(Vector3(0.36, 0.18, 0.5)), Vector3(-0.38 + j * 0.38 + k * 0.19, 0.1 + k * 0.19, 0), Color("c9583a" if (j + k) % 2 == 0 else "b84a30"))
		"road_barrier":   # a white barrier with red stripes and a flashing orange light
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 0.7, 0.3)), Vector3(sx * 0.45, 0.35, 0), Color("6a6f80"))
			P.call(r, Toys.box(Vector3(1.1, 0.25, 0.06)), Vector3(0, 0.62, 0), Color("fdfdf4"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.12, 0.26, 0.07)), Vector3(-0.39 + k * 0.26, 0.62, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, 0.6))
			P.call(r, Toys.sph(0.08), Vector3(0.45, 0.82, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		"cement_bag":   # two grey cement bags stacked up
			for k in 2:
				P.call(r, Toys.box(Vector3(0.7, 0.2, 0.45)), Vector3(0.05 * k, 0.11 + k * 0.21, 0), Color("c9c2b0"), Vector3.ONE, Vector3(0, 0.2 * k, 0))
				P.call(r, Toys.box(Vector3(0.3, 0.12, 0.02)), Vector3(0.05 * k, 0.12 + k * 0.21, 0.23), Color("e8413b"), Vector3.ONE, Vector3(0, 0.2 * k, 0), false)
		"fire_truck":   # a little red fire truck with a ladder on top and a light
			paint(r, Toys.box(Vector3(0.8, 0.5, 1.5)), Vector3(0, 0.45, -0.1), Color("e8413b"))
			paint(r, Toys.box(Vector3(0.8, 0.4, 0.5)), Vector3(0, 0.75, 0.55), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.7, 0.24, 0.02)), Vector3(0, 0.82, 0.805), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			P.call(r, Toys.box(Vector3(0.82, 0.06, 1.5)), Vector3(0, 0.35, -0.1), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				for sz in [-0.55, 0.5]:
					P.call(r, Toys.cyl(0.18, 0.18, 0.14, 14), Vector3(sx * 0.42, 0.18, sz), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
				P.call(r, Toys.box(Vector3(0.05, 0.05, 1.1)), Vector3(sx * 0.18, 0.76, -0.25), Color("d8dde8"))
			for k in 5:
				P.call(r, Toys.box(Vector3(0.36, 0.04, 0.04)), Vector3(0, 0.76, -0.7 + k * 0.22), Color("d8dde8"))
			P.call(r, Toys.box(Vector3(0.3, 0.1, 0.12)), Vector3(0, 1.0, 0.55), Color("4a8aff"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		"fire_bell":   # a big shiny brass bell hanging from a red frame
			P.call(r, Toys.box(Vector3(0.7, 0.1, 0.4)), Vector3(0, 0.05, 0), Color("6a6f80"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 1.4, 0.08)), Vector3(sx * 0.3, 0.75, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.7, 0.08, 0.1)), Vector3(0, 1.42, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.12, 0.28, 0.4, 16), Vector3(0, 1.1, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.sph(0.07), Vector3(0, 0.86, 0), Color("c9772e"))
		"fire_helmet":   # a big red fire helmet with a gold badge and a long back brim
			paint(r, Toys.sph(0.4), Vector3(0, 0.2, 0), Color("e8413b"), Vector3(1, 0.9, 1.1))
			paint(r, Toys.cyl(0.5, 0.5, 0.06, 20), Vector3(0, 0.1, -0.08), Color("e8413b"), Vector3(1, 1, 1.25))
			P.call(r, Toys.box(Vector3(0.06, 0.12, 0.7)), Vector3(0, 0.52, 0), Color("c9302b"))
			P.call(r, Toys.box(Vector3(0.24, 0.26, 0.05)), Vector3(0, 0.42, 0.38), Color("ffd23a"), Vector3.ONE, Vector3(-0.4, 0, 0), true, 0.6)
		"extinguisher":   # a red fire extinguisher with a black hose and a silver handle
			P.call(r, Toys.cyl(0.18, 0.18, 0.7, 14), Vector3(0, 0.35, 0), Color("e8413b"))
			P.call(r, Toys.sph(0.18), Vector3(0, 0.7, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.05, 0.05, 0.12, 8), Vector3(0, 0.88, 0), Color("d8dde8"))
			P.call(r, Toys.box(Vector3(0.3, 0.04, 0.06)), Vector3(0.05, 0.95, 0), Color("d8dde8"), Vector3.ONE, Vector3(0, 0, 0.2))
			P.call(r, Toys.cyl(0.03, 0.03, 0.6, 6), Vector3(0.2, 0.6, 0.05), Color("23233a"), Vector3.ONE, Vector3(0, 0, -0.2))
			P.call(r, Toys.box(Vector3(0.22, 0.2, 0.02)), Vector3(0, 0.38, 0.18), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"hose_reel":   # a big reel of yellow hose on a red stand
			P.call(r, Toys.box(Vector3(0.7, 0.08, 0.4)), Vector3(0, 0.04, 0), Color("6a6f80"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.8, 0.1)), Vector3(sx * 0.3, 0.45, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.35, 0.35, 0.48, 20), Vector3(0, 0.6, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.4, 0.4, 0.04, 20), Vector3(0.25, 0.6, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.4, 0.4, 0.04, 20), Vector3(-0.25, 0.6, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
			P.call(r, Toys.cyl(0.06, 0.06, 0.5, 8), Vector3(0, 0.25, 0.32), Color("ffd23a"), Vector3.ONE, Vector3(0.9, 0, 0))
			P.call(r, Toys.cyl(0.05, 0.03, 0.15, 8), Vector3(0, 0.08, 0.55), Color("ffb02e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		"fire_ladder":   # a tall silver ladder leaning up
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 1.6, 0.06)), Vector3(sx * 0.22, 0.8, -0.1), Color("d8dde8"), Vector3.ONE, Vector3(-0.15, 0, 0), true, 0.6)
			for k in 6:
				P.call(r, Toys.box(Vector3(0.44, 0.04, 0.04)), Vector3(0, 0.2 + k * 0.25, -0.07 - k * 0.0375), Color("e8413b"))
		"stage_light":   # a big round spotlight on a stand, shining a little beam
			P.call(r, Toys.cyl(0.3, 0.34, 0.08, 16), Vector3(0, 0.04, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.04, 0.04, 1.0, 8), Vector3(0, 0.55, 0), Color("6a6f80"))
			P.call(r, Toys.box(Vector3(0.6, 0.05, 0.05)), Vector3(0, 1.05, 0), Color("6a6f80"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 0.4, 0.05)), Vector3(sx * 0.28, 1.25, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.24, 0.2, 0.5, 16), Vector3(0, 1.35, 0.05), Color("23233a"), Vector3.ONE, Vector3(PI / 2 - 0.3, 0, 0))
			P.call(r, Toys.cyl(0.2, 0.2, 0.03, 16), Vector3(0, 1.43, 0.3), Color("fff4a8"), Vector3.ONE, Vector3(PI / 2 - 0.3, 0, 0), false, 0.95)
		"clapperboard":   # a giant black and white clapperboard standing up
			P.call(r, Toys.box(Vector3(0.9, 0.65, 0.08)), Vector3(0, 0.33, 0), Color("23233a"))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.7, 0.03, 0.02)), Vector3(0, 0.2 + k * 0.14, 0.05), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.92, 0.14, 0.09)), Vector3(0, 0.72, 0), Color("fdfdf4"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.1, 0.15, 0.1)), Vector3(-0.33 + k * 0.22, 0.72, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, 0.5))
			P.call(r, Toys.box(Vector3(0.92, 0.14, 0.09)), Vector3(0.05, 0.9, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, 0.3))
		"walk_star":   # a pink tile with a big gold star on it, like a movie star's
			paint(r, Toys.box(Vector3(0.9, 0.08, 0.9)), Vector3(0, 0.04, 0), Color("e88ab8"))
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.box(Vector3(0.12, 0.04, 0.36)), Vector3(sin(a) * 0.16, 0.1, cos(a) * 0.16), Color("ffd23a"), Vector3.ONE, Vector3(0, a, 0), false, 0.8)
			P.call(r, Toys.cyl(0.12, 0.12, 0.04, 10), Vector3(0, 0.1, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"directors_chair":   # a wooden director's chair with a red seat and back
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 1.2, 0.06)), Vector3(sx * 0.3, 0.6, -0.2), Color("c9a06a"))
				P.call(r, Toys.box(Vector3(0.06, 0.6, 0.06)), Vector3(sx * 0.3, 0.3, 0.2), Color("c9a06a"))
				P.call(r, Toys.box(Vector3(0.06, 0.06, 0.5)), Vector3(sx * 0.3, 0.75, 0.0), Color("c9a06a"))
				P.call(r, Toys.box(Vector3(0.06, 0.7, 0.06)), Vector3(sx * 0.3, 0.25, 0.0), Color("c9a06a"), Vector3.ONE, Vector3(0.6, 0, 0))
			paint(r, Toys.box(Vector3(0.6, 0.05, 0.42)), Vector3(0, 0.6, 0), Color("e8413b"))
			paint(r, Toys.box(Vector3(0.6, 0.3, 0.04)), Vector3(0, 1.0, -0.2), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.36, 0.08, 0.02)), Vector3(0, 1.0, -0.17), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		"movie_poster":   # a movie poster on a stand: KRAG with a big red title
			P.call(r, Toys.box(Vector3(0.5, 0.08, 0.3)), Vector3(0, 0.04, 0), Color("3a3f4f"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.4, 0.06)), Vector3(sx * 0.2, 0.25, -0.02), Color("3a3f4f"))
			P.call(r, Toys.box(Vector3(0.8, 1.25, 0.06)), Vector3(0, 0.95, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.68, 1.1, 0.02)), Vector3(0, 0.95, 0.04), Color("2a2a5a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.02)), Vector3(0, 1.34, 0.055), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.18), Vector3(0, 0.9, 0.05), Color("2f8a3c"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.12), Vector3(0, 1.1, 0.055), Color("efb24a"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.sph(0.03), Vector3(-0.22 + k * 0.22, 0.5, 0.055), Color("fff4a8"), Vector3(1, 1, 0.3), Vector3.ZERO, false, 0.9)
		"film_projector":   # an old film projector with two big reels on top and a lens
			P.call(r, Toys.box(Vector3(0.5, 0.45, 0.7)), Vector3(0, 0.45, 0), Color("6a6f80"))
			P.call(r, Toys.box(Vector3(0.6, 0.22, 0.5)), Vector3(0, 0.11, 0), Color("3a3f4f"))
			P.call(r, Toys.cyl(0.1, 0.13, 0.25, 12), Vector3(0, 0.45, 0.45), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.09, 0.09, 0.02, 12), Vector3(0, 0.45, 0.58), Color("fff4a8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.9)
			for sz in [-0.18, 0.2]:
				P.call(r, Toys.cyl(0.26, 0.26, 0.06, 18), Vector3(0, 0.98, sz), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
				P.call(r, Toys.cyl(0.08, 0.08, 0.08, 8), Vector3(0, 0.98, sz), Color("d8dde8"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"slime_blob":   # a big friendly see-through slime with a happy face and a shiny spot
			paint(r, Toys.sph(0.5), Vector3(0, 0.42, 0), Color("7ef04a"), Vector3(1.15, 0.85, 1.1))
			P.call(r, Toys.sph(0.12), Vector3(-0.22, 0.68, 0.28), Color("e8ffd8"), Vector3(1, 0.7, 0.5), Vector3.ZERO, false, 0.7)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.15, 0.5, 0.5), Color("23233a"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.07), Vector3(0, 0.34, 0.56), Color("23233a"), Vector3(1.4, 0.6, 0.4), Vector3.ZERO, false)
			for k in 4:
				var a := k * TAU / 4.0 + 0.4
				P.call(r, Toys.sph(0.1), Vector3(cos(a) * 0.55, 0.06, sin(a) * 0.5), Color("7ef04a"), Vector3(1.2, 0.5, 1.2))
		"goo_fountain":   # a stone bowl with a blob of green goo bubbling up out of the middle
			P.call(r, Toys.cyl(0.6, 0.48, 0.35, 18), Vector3(0, 0.18, 0), Color("9aa3ad"))
			P.call(r, Toys.cyl(0.52, 0.52, 0.04, 18), Vector3(0, 0.36, 0), Color("7ef04a"), Vector3.ONE, Vector3.ZERO, false, 0.5)
			P.call(r, Toys.cyl(0.08, 0.1, 0.6, 10), Vector3(0, 0.66, 0), Color("9aa3ad"))
			P.call(r, Toys.sph(0.22), Vector3(0, 1.08, 0), Color("7ef04a"), Vector3(1, 0.8, 1), Vector3.ZERO, false, 0.5)
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.sph(0.07), Vector3(cos(a) * 0.2, 0.95 - 0.12 * (k % 2), sin(a) * 0.2), Color("c8ff8a"), Vector3(1, 1.5, 1), Vector3.ZERO, false, 0.5)
		"goo_lamp":   # a tall lamp full of floating green goo bubbles
			P.call(r, Toys.cyl(0.22, 0.28, 0.25, 14), Vector3(0, 0.13, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.18, 0.2, 0.8, 14), Vector3(0, 0.65, 0), Color("b8f8c0"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			P.call(r, Toys.cyl(0.12, 0.2, 0.2, 14), Vector3(0, 1.15, 0), Color("6a6f80"))
			for k in 4:
				P.call(r, Toys.sph(0.07 + 0.02 * (k % 2)), Vector3(0.06 * ((k % 3) - 1), 0.4 + k * 0.17, 0.16), Color("3ac85a"), Vector3(1, 1, 0.5), Vector3.ZERO, false, 0.8)
		"slime_drum":   # a striped drum with green slime spilling over the top
			paint(r, Toys.cyl(0.36, 0.36, 0.95, 16), Vector3(0, 0.48, 0), Color("3a3f4f"))
			for y in [0.3, 0.7]:
				P.call(r, Toys.cyl(0.37, 0.37, 0.1, 16), Vector3(0, y, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.34, 0.34, 0.06, 16), Vector3(0, 0.97, 0), Color("7ef04a"), Vector3.ONE, Vector3.ZERO, false, 0.5)
			for k in 3:
				var a := k * TAU / 3.0
				P.call(r, Toys.sph(0.07), Vector3(cos(a) * 0.36, 0.85 - 0.1 * k, sin(a) * 0.36), Color("7ef04a"), Vector3(1, 2.2, 1), Vector3.ZERO, false, 0.5)
		"hazard_sign":   # a yellow diamond sign on a post: a little slipping stick figure
			P.call(r, Toys.box(Vector3(0.36, 0.08, 0.36)), Vector3(0, 0.04, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.04, 0.04, 1.2, 8), Vector3(0, 0.62, 0), Color("8a90a8"))
			P.call(r, Toys.box(Vector3(0.5, 0.5, 0.04)), Vector3(0, 1.28, 0.03), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 4))
			P.call(r, Toys.box(Vector3(0.56, 0.56, 0.03)), Vector3(0, 1.28, 0.0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 4))
			P.call(r, Toys.sph(0.05), Vector3(-0.04, 1.4, 0.06), Color("23233a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.04, 0.2, 0.02)), Vector3(0.0, 1.27, 0.06), Color("23233a"), Vector3.ONE, Vector3(0, 0, -0.6), false)
			P.call(r, Toys.box(Vector3(0.2, 0.04, 0.02)), Vector3(0.02, 1.13, 0.06), Color("7ef04a"), Vector3.ONE, Vector3.ZERO, false)
		"slime_jar":   # a glass jar of glowing green slime with a cork lid
			P.call(r, Toys.cyl(0.25, 0.25, 0.46, 16), Vector3(0, 0.23, 0), Color("7ef04a"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.cyl(0.26, 0.26, 0.12, 16), Vector3(0, 0.52, 0), Color("dceeff"), Vector3.ONE, Vector3.ZERO, true, 0.4)
			P.call(r, Toys.box(Vector3(0.05, 0.3, 0.02)), Vector3(-0.12, 0.26, 0.24), Color("e8ffd8"), Vector3.ONE, Vector3.ZERO, false, 0.7)
			P.call(r, Toys.cyl(0.2, 0.22, 0.14, 14), Vector3(0, 0.65, 0), Color("c9a06a"))
		"monster_truck":   # a little monster truck with huge wheels
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.32, 0.32, 0.26, 14), Vector3(sx * 0.48, 0.32, sz * 0.5), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
					P.call(r, Toys.cyl(0.14, 0.14, 0.28, 10), Vector3(sx * 0.48, 0.32, sz * 0.5), Color("d8dde8"), Vector3.ONE, Vector3(0, 0, PI / 2), true, 0.6)
			paint(r, Toys.box(Vector3(0.8, 0.3, 1.3)), Vector3(0, 0.72, 0), Color("3a6ae8"))
			paint(r, Toys.box(Vector3(0.7, 0.3, 0.6)), Vector3(0, 1.0, -0.1), Color("3a6ae8"))
			P.call(r, Toys.box(Vector3(0.6, 0.22, 0.02)), Vector3(0, 1.0, 0.205), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.28, 0.76, 0.66), Color("fff4a8"), Vector3(1, 1, 0.4), Vector3.ZERO, false, 0.8)
			P.call(r, Toys.box(Vector3(0.05, 0.08, 1.3)), Vector3(0.3, 0.88, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.05, 0.08, 1.3)), Vector3(-0.3, 0.88, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"traffic_light":   # a traffic light on a pole: red, yellow and green
			P.call(r, Toys.box(Vector3(0.4, 0.08, 0.4)), Vector3(0, 0.04, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.05, 0.05, 1.0, 8), Vector3(0, 0.55, 0), Color("6a6f80"))
			P.call(r, Toys.box(Vector3(0.32, 0.8, 0.3)), Vector3(0, 1.45, 0), Color("23233a"))
			for k in 3:
				P.call(r, Toys.sph(0.09), Vector3(0, 1.7 - k * 0.24, 0.15), Color(["e8413b", "ffd23a", "5ef08a"][k]), Vector3(1, 1, 0.4), Vector3.ZERO, false, 0.9)
		"checkered_flag":   # a big black and white racing flag on a pole
			P.call(r, Toys.box(Vector3(0.36, 0.08, 0.36)), Vector3(0, 0.04, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.035, 0.035, 1.75, 8), Vector3(-0.3, 0.88, 0), Color("d8dde8"))
			for ix in 4:
				for iy in 3:
					P.call(r, Toys.box(Vector3(0.18, 0.16, 0.02)), Vector3(-0.17 + ix * 0.18, 1.6 - iy * 0.16, 0), Color("23233a" if (ix + iy) % 2 == 0 else "fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.06), Vector3(-0.3, 1.78, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 0.5)
		"giant_tire":   # a huge tyre lying down, painted on the inside
			P.call(r, Toys.cyl(0.6, 0.6, 0.45, 20), Vector3(0, 0.25, 0), Color("23233a"))
			paint(r, Toys.cyl(0.3, 0.3, 0.47, 16), Vector3(0, 0.25, 0), Color("ffd23a"))
			for k in 10:
				var a := k * TAU / 10.0
				P.call(r, Toys.box(Vector3(0.1, 0.4, 0.1)), Vector3(cos(a) * 0.58, 0.25, sin(a) * 0.58), Color("3a3f4f"), Vector3.ONE, Vector3(0, -a, 0))
		"gas_pump":   # an old red gas pump with a round top and a hose
			paint(r, Toys.box(Vector3(0.5, 1.1, 0.4)), Vector3(0, 0.55, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.22, 0.22, 0.12, 16), Vector3(0, 1.25, 0), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.5)
			P.call(r, Toys.box(Vector3(0.36, 0.25, 0.02)), Vector3(0, 0.8, 0.205), Color("fdf8f0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.03, 0.03, 0.55, 6), Vector3(0.28, 0.6, 0.1), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.08, 0.18, 0.08)), Vector3(0.28, 0.3, 0.1), Color("6a6f80"))
		"tool_chest":   # a red rolling tool chest with drawers
			paint(r, Toys.box(Vector3(0.8, 0.9, 0.45)), Vector3(0, 0.55, 0), Color("e8413b"))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.7, 0.02, 0.02)), Vector3(0, 0.3 + k * 0.2, 0.235), Color("d8dde8"), Vector3.ONE, Vector3.ZERO, false, 0.5)
				P.call(r, Toys.box(Vector3(0.2, 0.03, 0.03)), Vector3(0, 0.38 + k * 0.2, 0.24), Color("8a90a8"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.05), Vector3(sx * 0.34, 0.05, sz * 0.17), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.3, 0.06, 0.06)), Vector3(0.1, 1.04, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0.4, 0))
		"skate_ramp":   # a little wooden kicker ramp with a skateboard on it
			paint(r, Toys.box(Vector3(1.0, 0.08, 1.2)), Vector3(0, 0.32, 0), Color("c89a6a"), Vector3.ONE, Vector3(0.5, 0, 0))
			P.call(r, Toys.box(Vector3(1.0, 0.6, 0.08)), Vector3(0, 0.3, -0.52), Color("a8743a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 0.55, 1.1)), Vector3(sx * 0.5, 0.25, -0.02), Color("a8743a"), Vector3(1, 1, 1), Vector3(0.5, 0, 0))
			P.call(r, Toys.box(Vector3(0.24, 0.04, 0.7)), Vector3(0, 0.42, 0.05), Color("5ef08a"), Vector3.ONE, Vector3(0.5, 0, 0))
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.04), Vector3(0, 0.38 + sz * 0.15, 0.05 - sz * 0.27), Color("ffd23a"), Vector3(2.5, 1, 1), Vector3.ZERO, false)
		"big_speaker":   # a tall black speaker with two big round speakers
			paint(r, Toys.box(Vector3(0.7, 1.4, 0.6)), Vector3(0, 0.7, 0), Color("3a3f4f"))
			for k in 2:
				var y := 0.45 + k * 0.6
				var rr := 0.25 if k == 0 else 0.16
				P.call(r, Toys.cyl(rr, rr, 0.04, 18), Vector3(0, y, 0.3), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
				P.call(r, Toys.cyl(rr * 0.4, rr * 0.4, 0.06, 12), Vector3(0, y, 0.31), Color("8a90a8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.5)
			P.call(r, Toys.box(Vector3(0.4, 0.05, 0.02)), Vector3(0, 1.3, 0.305), Color("ff5ab4"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"graffiti_board":   # a board on legs, sprayed with bright colours and a big star
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.08, 1.2, 0.08)), Vector3(sx * 0.5, 0.6, 0), Color("6a6f80"))
			P.call(r, Toys.box(Vector3(1.2, 0.8, 0.06)), Vector3(0, 0.95, 0), Color("fdf8f0"))
			var gc := ["ff5ab4", "6ad8ff", "5ef08a", "ffd23a"]
			for k in 4:
				P.call(r, Toys.sph(0.2), Vector3(-0.4 + k * 0.27, 0.85 + 0.12 * sin(k * 2.1), 0.035), Color(gc[k]), Vector3(1.3, 0.8, 0.1), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.16, 0.16, 0.02, 5), Vector3(0.1, 1.12, 0.045), Color("e8413b"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"traffic_cone":   # an orange traffic cone with white stripes
			P.call(r, Toys.box(Vector3(0.5, 0.06, 0.5)), Vector3(0, 0.03, 0), Color("ff8a2a"))
			P.call(r, Toys.cyl(0.04, 0.2, 0.7, 14), Vector3(0, 0.4, 0), Color("ff8a2a"))
			P.call(r, Toys.cyl(0.145, 0.163, 0.08, 14), Vector3(0, 0.3, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.1, 0.118, 0.08, 14), Vector3(0, 0.5, 0), Color("fdfdf4"))
		"skate_helmet":   # a shiny round skate helmet on a little stand
			P.call(r, Toys.cyl(0.08, 0.15, 0.25, 10), Vector3(0, 0.12, 0), Color("6a6f80"))
			paint(r, Toys.sph(0.3), Vector3(0, 0.32, 0), Color("3a6ae8"), Vector3(1, 0.8, 1.15), Vector3.ZERO, true, 0.6)
			P.call(r, Toys.box(Vector3(0.04, 0.05, 0.5)), Vector3(0, 0.55, 0), Color("fdfdf4"))
			P.call(r, Toys.cyl(0.07, 0.07, 0.02, 5), Vector3(0.22, 0.4, 0.1), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"giant_sneaker":   # a huge high-top sneaker with laces
			P.call(r, Toys.box(Vector3(0.55, 0.12, 1.1)), Vector3(0, 0.06, 0.05), Color("fdfdf4"))
			paint(r, Toys.box(Vector3(0.5, 0.3, 0.95)), Vector3(0, 0.27, 0.05), Color("e8413b"))
			paint(r, Toys.box(Vector3(0.5, 0.42, 0.45)), Vector3(0, 0.55, -0.2), Color("e8413b"))
			P.call(r, Toys.sph(0.26), Vector3(0, 0.22, 0.48), Color("fdfdf4"), Vector3(1, 0.6, 0.6))
			for k in 4:
				P.call(r, Toys.box(Vector3(0.34, 0.03, 0.04)), Vector3(0, 0.36 + k * 0.1, 0.03 - k * 0.07), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.07, 0.07, 0.02, 5), Vector3(0.26, 0.35, 0.05), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		"robot_buddy":   # a friendly boxy robot with a screen face and an antenna
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.18, 0.4, 0.22)), Vector3(sx * 0.15, 0.2, 0), Color("6a6f80"))
				P.call(r, Toys.box(Vector3(0.24, 0.08, 0.3)), Vector3(sx * 0.15, 0.04, 0.04), Color("3a3f4f"))
				paint(r, Toys.cyl(0.06, 0.06, 0.4, 8), Vector3(sx * 0.4, 0.66, 0), Color("8a90a8"), Vector3.ONE, Vector3(0, 0, sx * 0.4))
				P.call(r, Toys.sph(0.08), Vector3(sx * 0.48, 0.48, 0), Color("6a6f80"))
			paint(r, Toys.box(Vector3(0.6, 0.5, 0.4)), Vector3(0, 0.65, 0), Color("8a90a8"))
			for k in 3:
				P.call(r, Toys.sph(0.04), Vector3(-0.12 + k * 0.12, 0.7, 0.21), Color(["e8413b", "ffd23a", "4ac070"][k]), Vector3.ONE, Vector3.ZERO, false, 0.6)
			paint(r, Toys.box(Vector3(0.46, 0.36, 0.38)), Vector3(0, 1.1, 0), Color("d8dde8"))
			P.call(r, Toys.box(Vector3(0.36, 0.22, 0.02)), Vector3(0, 1.1, 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.04), Vector3(sx * 0.08, 1.13, 0.215), Color("6ad8ff"), Vector3(1, 1, 0.4), Vector3.ZERO, false, 0.8)
			P.call(r, Toys.box(Vector3(0.12, 0.03, 0.02)), Vector3(0, 1.04, 0.215), Color("6ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
			P.call(r, Toys.cyl(0.015, 0.015, 0.25, 5), Vector3(0, 1.4, 0), Color("6a6f80"))
			P.call(r, Toys.sph(0.06), Vector3(0, 1.54, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false, 0.7)
		"plasma_ball":   # a glass ball full of purple and blue sparks on a black stand
			P.call(r, Toys.cyl(0.2, 0.3, 0.35, 12), Vector3(0, 0.175, 0), Color("23233a"))
			P.call(r, Toys.sph(0.36), Vector3(0, 0.7, 0), Color("4a3a8a"), Vector3.ONE, Vector3.ZERO, true, 0.4)
			for k in 10:   # sparks crackling over the glass
				var a := k * TAU / 10.0
				var e := 0.5 * sin(k * 1.7)
				var d := Vector3(cos(a) * cos(e), sin(e), sin(a) * cos(e))
				P.call(r, Toys.box(Vector3(0.03, 0.16, 0.03)), Vector3(0, 0.7, 0) + d * 0.35, Color(["e8a8ff", "6ad8ff"][k % 2]), Vector3.ONE, Vector3(0.6 * cos(k * 2.3), -a, 0.6 * sin(k * 1.3)), false, 0.9)
			P.call(r, Toys.sph(0.06), Vector3(0, 1.07, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		"control_panel":   # a sloped desk full of buttons, dials and a big red button
			paint(r, Toys.box(Vector3(0.9, 0.6, 0.5)), Vector3(0, 0.3, 0), Color("8a90a8"))
			paint(r, Toys.box(Vector3(0.9, 0.08, 0.5)), Vector3(0, 0.68, 0.04), Color("8a90a8"), Vector3.ONE, Vector3(0.45, 0, 0))
			for k in 4:
				P.call(r, Toys.cyl(0.04, 0.04, 0.05, 8), Vector3(-0.3 + k * 0.14, 0.74, 0.12), Color(["4ac070", "ffd23a", "3a6ae8", "4ac070"][k]), Vector3.ONE, Vector3(0.45, 0, 0), false, 0.6)
			P.call(r, Toys.cyl(0.08, 0.08, 0.06, 12), Vector3(0.28, 0.76, 0.1), Color("e8413b"), Vector3.ONE, Vector3(0.45, 0, 0), false, 0.6)
			P.call(r, Toys.box(Vector3(0.6, 0.35, 0.05)), Vector3(0, 1.0, -0.2), Color("23233a"))
			P.call(r, Toys.box(Vector3(0.5, 0.25, 0.02)), Vector3(0, 1.0, -0.17), Color("4ac070"), Vector3.ONE, Vector3.ZERO, false, 0.7)
		"oil_can":   # a little oil can with a long spout
			paint(r, Toys.cyl(0.2, 0.24, 0.4, 12), Vector3(0, 0.2, 0), Color("4ac070"))
			P.call(r, Toys.cyl(0.08, 0.18, 0.15, 12), Vector3(0, 0.47, 0), Color("8a90a8"))
			P.call(r, Toys.cyl(0.015, 0.035, 0.45, 6), Vector3(0.15, 0.58, 0), Color("8a90a8"), Vector3.ONE, Vector3(0, 0, -0.9))
			P.call(r, Toys.cyl(0.03, 0.03, 0.3, 6), Vector3(-0.14, 0.42, 0), Color("6a6f80"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"lab_flasks":   # a little table with three bubbly coloured flasks
			P.call(r, Toys.box(Vector3(0.8, 0.06, 0.45)), Vector3(0, 0.5, 0), Color("d8dde8"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.025, 0.025, 0.5, 6), Vector3(sx * 0.35, 0.25, sz * 0.18), Color("8a90a8"))
			var fc := ["4ac070", "e8413b", "6ad8ff"]
			for k in 3:
				var x := -0.25 + k * 0.25
				P.call(r, Toys.sph(0.11), Vector3(x, 0.64, 0), Color(fc[k]), Vector3(1, 0.9, 1), Vector3.ZERO, true, 0.5)
				P.call(r, Toys.cyl(0.035, 0.035, 0.18, 8), Vector3(x, 0.8, 0), Color("e8f4ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
				P.call(r, Toys.sph(0.03), Vector3(x + 0.02, 0.94, 0), Color(fc[k]), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"robot_arm":   # a big yellow factory robot arm with a claw
			P.call(r, Toys.cyl(0.35, 0.4, 0.2, 14), Vector3(0, 0.1, 0), Color("3a3f4f"))
			paint(r, Toys.box(Vector3(0.2, 0.8, 0.2)), Vector3(0, 0.55, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, 0.3))
			P.call(r, Toys.sph(0.14), Vector3(-0.12, 0.95, 0), Color("3a3f4f"))
			paint(r, Toys.box(Vector3(0.16, 0.7, 0.16)), Vector3(0.12, 1.2, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -1.0))
			P.call(r, Toys.sph(0.1), Vector3(0.42, 1.42, 0), Color("3a3f4f"))
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.05, 0.22, 0.05)), Vector3(0.52, 1.32, sz * 0.07), Color("8a90a8"), Vector3.ONE, Vector3(sz * 0.4, 0, 0.3))
		"hero_statue":   # a hero standing proud, fists on hips, cape flying
			P.call(r, Toys.box(Vector3(0.8, 0.2, 0.8)), Vector3(0, 0.1, 0), Color("8a90a8"))
			for sx in [-1.0, 1.0]:
				paint(r, Toys.cyl(0.08, 0.07, 0.5, 8), Vector3(sx * 0.11, 0.45, 0), Color("3a6ae8"))
				P.call(r, Toys.box(Vector3(0.14, 0.1, 0.22)), Vector3(sx * 0.11, 0.24, 0.04), Color("e8413b"))
				paint(r, Toys.cyl(0.06, 0.06, 0.38, 8), Vector3(sx * 0.27, 0.95, 0), Color("3a6ae8"), Vector3.ONE, Vector3(0, 0, sx * 0.7))
				P.call(r, Toys.sph(0.07), Vector3(sx * 0.33, 0.82, 0.02), Color("ffcf9e"))
			paint(r, Toys.cyl(0.2, 0.16, 0.5, 10), Vector3(0, 0.95, 0), Color("3a6ae8"))
			P.call(r, Toys.box(Vector3(0.3, 0.06, 0.24)), Vector3(0, 0.72, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.11, 0.11, 0.03, 5), Vector3(0, 1.02, 0.17), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			P.call(r, Toys.sph(0.16), Vector3(0, 1.38, 0), Color("ffcf9e"))
			P.call(r, Toys.sph(0.165), Vector3(0, 1.45, -0.02), Color("3a2a1a"), Vector3(1, 0.7, 1))
			P.call(r, Toys.box(Vector3(0.3, 0.07, 0.04)), Vector3(0, 1.4, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.5, 0.75, 0.04)), Vector3(0, 0.85, -0.28), Color("e8413b"), Vector3.ONE, Vector3(-0.35, 0, 0))
		"phone_booth":   # a tall red city phone booth with windows
			paint(r, Toys.box(Vector3(0.7, 1.7, 0.7)), Vector3(0, 0.85, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.76, 0.1, 0.76)), Vector3(0, 1.75, 0), Color("c8302a"))
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.02)), Vector3(0, 1.55, 0.36), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 3:
				P.call(r, Toys.box(Vector3(0.48, 0.28, 0.02)), Vector3(0, 0.6 + k * 0.32, 0.355), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
				P.call(r, Toys.box(Vector3(0.02, 0.28, 0.48)), Vector3(0.355, 0.6 + k * 0.32, 0), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
			P.call(r, Toys.sph(0.06), Vector3(0, 1.85, 0), Color("ffd23a"))
		"comic_stack":   # a wobbly pile of colourful comic books
			var cc := ["e8413b", "3a6ae8", "ffd23a", "4ac070", "a83aa8", "ff8a2a"]
			for k in 6:
				P.call(r, Toys.box(Vector3(0.5, 0.08, 0.36)), Vector3(0.02 * sin(k * 2.0), 0.05 + k * 0.09, 0.02 * cos(k * 1.7)), Color(cc[k]), Vector3.ONE, Vector3(0, k * 0.25, 0))
			P.call(r, Toys.sph(0.08), Vector3(0, 0.58, 0), Color("ffffff"), Vector3(1.4, 0.2, 1), Vector3.ZERO, false)
		"hero_mask_sign":   # a sign on a pole with a big black hero mask
			P.call(r, Toys.box(Vector3(0.4, 0.08, 0.3)), Vector3(0, 0.04, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.04, 0.04, 0.9, 6), Vector3(0, 0.5, 0), Color("6a6f80"))
			paint(r, Toys.box(Vector3(0.8, 0.5, 0.06)), Vector3(0, 1.1, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.56, 0.16, 0.03)), Vector3(0, 1.12, 0.045), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.13, 1.12, 0.06), Color("ffffff"), Vector3(1.2, 0.8, 0.3), Vector3.ZERO, false)
		"fire_hydrant":   # a short red fire hydrant
			paint(r, Toys.cyl(0.16, 0.18, 0.5, 12), Vector3(0, 0.3, 0), Color("e8413b"))
			P.call(r, Toys.cyl(0.22, 0.22, 0.06, 12), Vector3(0, 0.05, 0), Color("c8302a"))
			paint(r, Toys.sph(0.17), Vector3(0, 0.56, 0), Color("e8413b"), Vector3(1, 0.8, 1))
			P.call(r, Toys.cyl(0.05, 0.05, 0.08, 6), Vector3(0, 0.71, 0), Color("ffd23a"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.07, 0.07, 0.12, 8), Vector3(sx * 0.2, 0.38, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2))
		"star_trophy":   # a shiny gold trophy with a star on top
			P.call(r, Toys.box(Vector3(0.4, 0.15, 0.4)), Vector3(0, 0.075, 0), Color("3a2a1a"))
			P.call(r, Toys.cyl(0.06, 0.12, 0.3, 10), Vector3(0, 0.3, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.cyl(0.25, 0.1, 0.3, 14), Vector3(0, 0.6, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.07, 0.07, 0.03, 10), Vector3(sx * 0.27, 0.62, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2), false, 0.6)
			P.call(r, Toys.cyl(0.16, 0.16, 0.05, 5), Vector3(0, 0.92, 0), Color("ffe066"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.7)
		"dragon_statue":   # a friendly green dragon sitting up, with wings and a curly tail
			P.call(r, Toys.box(Vector3(0.8, 0.15, 0.7)), Vector3(0, 0.075, 0), Color("8a90a8"))
			paint(r, Toys.sph(0.32), Vector3(0, 0.5, 0), Color("4ac070"), Vector3(1, 1.15, 0.95))
			P.call(r, Toys.sph(0.22), Vector3(0, 0.45, 0.16), Color("ffe08a"), Vector3(0.9, 1.1, 0.6))
			paint(r, Toys.sph(0.24), Vector3(0, 1.02, 0.1), Color("4ac070"), Vector3(1, 0.95, 1.1))
			P.call(r, Toys.sph(0.13), Vector3(0, 0.98, 0.3), Color("4ac070"), Vector3(1, 0.8, 1.1))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.1, 1.1, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.0, 0.05, 0.18, 6), Vector3(sx * 0.12, 1.28, 0.02), Color("ffd23a"), Vector3.ONE, Vector3(-0.3, 0, -sx * 0.3), false)
				P.call(r, Toys.sph(0.3), Vector3(sx * 0.35, 0.8, -0.22), Color("a83aa8"), Vector3(1.0, 0.8, 0.08), Vector3(0, sx * 0.6, sx * 0.5))
				P.call(r, Toys.sph(0.09), Vector3(sx * 0.16, 0.18, 0.22), Color("4ac070"), Vector3(1, 0.7, 1.3))
			for k in 4:
				P.call(r, Toys.sph(0.08 - k * 0.012), Vector3(0.12 + k * 0.1, 0.22 + 0.03 * k, -0.3 - k * 0.06), Color("4ac070"))
		"dragon_egg_nest":   # a twig nest with three big spotted dragon eggs
			P.call(r, Toys.cyl(0.55, 0.45, 0.22, 14), Vector3(0, 0.11, 0), Color("8a5a2a"))
			for k in 8:
				var a := k * TAU / 8.0
				P.call(r, Toys.cyl(0.03, 0.03, 0.45, 5), Vector3(cos(a) * 0.5, 0.22, sin(a) * 0.5), Color("a8743a"), Vector3.ONE, Vector3(0.3, a, PI / 2), false)
			var ec := [["fdf8e8", "5ef08a"], ["ffe0e8", "e8413b"], ["e0f0ff", "3a6ae8"]]
			for k in 3:
				var a := k * TAU / 3.0
				var p := Vector3(cos(a) * 0.2, 0.42, sin(a) * 0.2)
				P.call(r, Toys.sph(0.18), p, Color(ec[k][0]), Vector3(1, 1.3, 1))
				P.call(r, Toys.sph(0.05), p + Vector3(cos(a) * 0.17, 0.05, sin(a) * 0.17), Color(ec[k][1]), Vector3(1, 1, 0.4), Vector3.ZERO, false)
		"gold_hoard":   # a dragon's pile of gold coins with a jewel on top
			P.call(r, Toys.sph(0.55), Vector3(0, 0.12, 0), Color("ffd23a"), Vector3(1, 0.45, 1), Vector3.ZERO, true, 0.2)
			for k in 9:
				var a := k * 2.3
				var rr := 0.15 + 0.05 * (k % 4)
				P.call(r, Toys.cyl(0.08, 0.08, 0.03, 10), Vector3(cos(a) * rr, 0.3 + 0.03 * (k % 3), sin(a) * rr), Color("ffe066"), Vector3.ONE, Vector3(0.4 * sin(a), 0, 0.4 * cos(a)), false, 0.3)
			P.call(r, Toys.sph(0.1), Vector3(0, 0.44, 0), Color("e8413b"), Vector3(1, 1.2, 1), Vector3.ZERO, true, 0.5)
			P.call(r, Toys.box(Vector3(0.2, 0.14, 0.14)), Vector3(0.35, 0.22, 0.2), Color("8a5a2a"), Vector3.ONE, Vector3(0, 0.5, 0))
		"knight_shield":   # a big knight's shield on a stand, with a dragon on it
			P.call(r, Toys.box(Vector3(0.5, 0.1, 0.4)), Vector3(0, 0.05, 0), Color("8a5a2a"))
			P.call(r, Toys.box(Vector3(0.06, 0.5, 0.06)), Vector3(0, 0.3, -0.08), Color("8a5a2a"))
			paint(r, Toys.cyl(0.42, 0.42, 0.08, 18), Vector3(0, 0.85, 0), Color("3a6ae8"), Vector3(1, 1, 1.25), Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.44, 0.44, 0.06, 18), Vector3(0, 0.85, -0.02), Color("ffd23a"), Vector3(1, 1, 1.25), Vector3(PI / 2, 0, 0))
			P.call(r, Toys.sph(0.12), Vector3(0, 0.88, 0.06), Color("4ac070"), Vector3(1.4, 1, 0.3), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.07), Vector3(0.16, 1.0, 0.06), Color("4ac070"), Vector3(1, 1, 0.3), Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.09), Vector3(sx * 0.12, 0.98, 0.05), Color("a83aa8"), Vector3(1.2, 0.6, 0.2), Vector3(0, 0, sx * 0.5), false)
		"bone_bench":   # a bench made of big white bones
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.07, 0.07, 0.45, 8), Vector3(sx * 0.45, 0.22, 0), Color("f4ecd8"))
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.08), Vector3(sx * 0.45 + sz * 0.05, 0.02, sz * 0.05), Color("f4ecd8"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.12, 0.12, 1.2, 10), Vector3(0, 0.5, 0), Color("f4ecd8"), Vector3(1, 1, 1.7), Vector3(0, 0, PI / 2))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.12), Vector3(sx * 0.62, 0.5, sz * 0.1), Color("f4ecd8"))
		"fire_bowl":   # a stone bowl on a stand with a cheery fire in it
			P.call(r, Toys.cyl(0.18, 0.28, 0.5, 10), Vector3(0, 0.25, 0), Color("6a6f80"))
			P.call(r, Toys.cyl(0.42, 0.25, 0.25, 14), Vector3(0, 0.62, 0), Color("8a90a8"))
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.cyl(0.0, 0.1, 0.3, 6), Vector3(cos(a) * 0.15, 0.85, sin(a) * 0.15), Color("ff8a2a"), Vector3.ONE, Vector3.ZERO, false, 0.9)
			P.call(r, Toys.cyl(0.0, 0.14, 0.42, 6), Vector3(0, 0.92, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		"mummy_case":   # a standing gold mummy case with a friendly painted face
			P.call(r, Toys.box(Vector3(0.6, 0.1, 0.4)), Vector3(0, 0.05, 0), Color("e8c890"))
			P.call(r, Toys.sph(0.34), Vector3(0, 0.75, 0), Color("ffd23a"), Vector3(0.95, 2.0, 0.6))
			P.call(r, Toys.sph(0.22), Vector3(0, 1.45, 0.06), Color("3a6ae8"), Vector3(1.2, 1.1, 0.8))
			P.call(r, Toys.sph(0.16), Vector3(0, 1.42, 0.16), Color("e8b070"), Vector3(1, 1.15, 0.6))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.035), Vector3(sx * 0.06, 1.46, 0.25), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.box(Vector3(0.5, 0.05, 0.04)), Vector3(0, 0.45 + k * 0.18, 0.2 - absf(k - 1.5) * 0.01), Color("3a6ae8"), Vector3(1.0 - k * 0.06, 1, 1), Vector3.ZERO, false)
		"sphinx_statue":   # a little lying-down sphinx
			P.call(r, Toys.box(Vector3(0.6, 0.12, 1.1)), Vector3(0, 0.06, 0), Color("e8c890"))
			paint(r, Toys.box(Vector3(0.5, 0.35, 0.8)), Vector3(0, 0.3, -0.1), Color("e8b070"))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.13, 0.12, 0.4)), Vector3(sx * 0.16, 0.18, 0.42), Color("e8b070"))
			paint(r, Toys.box(Vector3(0.32, 0.36, 0.3)), Vector3(0, 0.65, 0.2), Color("e8b070"))
			P.call(r, Toys.box(Vector3(0.46, 0.4, 0.2)), Vector3(0, 0.62, 0.12), Color("3a6ae8"))
			for k in 3:
				P.call(r, Toys.box(Vector3(0.47, 0.04, 0.21)), Vector3(0, 0.5 + k * 0.12, 0.12), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.03), Vector3(sx * 0.07, 0.7, 0.36), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"gold_pyramid":   # a shiny gold pyramid with a glowing tip
			P.call(r, Toys.cyl(0.0, 0.75, 1.0, 4), Vector3(0, 0.5, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, PI / 4, 0))
			P.call(r, Toys.cyl(0.0, 0.2, 0.26, 4), Vector3(0, 0.95, 0), Color("fff4a8"), Vector3.ONE, Vector3(0, PI / 4, 0), false, 0.6)
			P.call(r, Toys.box(Vector3(0.16, 0.26, 0.02)), Vector3(0, 0.15, 0.37), Color("8a5a2a"), Vector3.ONE, Vector3.ZERO, false)
		"tall_obelisk":   # a tall sandstone obelisk with picture writing and a gold tip
			P.call(r, Toys.box(Vector3(0.5, 0.14, 0.5)), Vector3(0, 0.07, 0), Color("e8c890"))
			paint(r, Toys.cyl(0.14, 0.22, 1.6, 4), Vector3(0, 0.94, 0), Color("e8c890"), Vector3.ONE, Vector3(0, PI / 4, 0))
			P.call(r, Toys.cyl(0.0, 0.14, 0.24, 4), Vector3(0, 1.86, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, PI / 4, 0))
			for k in 4:
				P.call(r, Toys.sph(0.04), Vector3(0, 0.5 + k * 0.28, 0.18 - k * 0.012), [Color("3a6ae8"), Color("e8413b"), Color("3a6ae8"), Color("5ef08a")][k], Vector3(1, 1, 0.3), Vector3.ZERO, false)
		"camel_toy":   # a funny toy camel with two humps
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.05, 0.04, 0.55, 6), Vector3(sx * 0.13, 0.28, sz * 0.22), Color("c8945a"))
			P.call(r, Toys.sph(0.25), Vector3(0, 0.66, 0), Color("d8a868"), Vector3(0.9, 0.7, 1.4))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.88, -0.15), Color("d8a868"))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.88, 0.15), Color("d8a868"))
			P.call(r, Toys.cyl(0.06, 0.07, 0.4, 8), Vector3(0, 0.85, 0.42), Color("d8a868"), Vector3.ONE, Vector3(0.5, 0, 0))
			P.call(r, Toys.sph(0.1), Vector3(0, 1.05, 0.55), Color("d8a868"), Vector3(1, 0.9, 1.3))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.025), Vector3(sx * 0.06, 1.09, 0.63), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.3, 0.04, 0.4)), Vector3(0, 0.98, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"treasure_urn":   # a round urn full of gold coins
			P.call(r, Toys.sph(0.32), Vector3(0, 0.36, 0), Color("c86a3a"), Vector3(1, 1.05, 1))
			P.call(r, Toys.cyl(0.2, 0.2, 0.16, 14), Vector3(0, 0.72, 0), Color("c86a3a"))
			P.call(r, Toys.cyl(0.33, 0.33, 0.05, 16), Vector3(0, 0.38, 0), Color("3a6ae8"), Vector3.ONE, Vector3.ZERO, false)
			for k in 5:
				var a := k * TAU / 5.0
				P.call(r, Toys.cyl(0.06, 0.06, 0.02, 10), Vector3(cos(a) * 0.08, 0.82 + 0.02 * (k % 2), sin(a) * 0.08), Color("ffd23a"), Vector3.ONE, Vector3(0.3, a, 0), false, 0.3)
		"pizza_oven":   # a brick dome pizza oven with a fire inside and a chimney
			P.call(r, Toys.cyl(0.62, 0.66, 0.3, 18), Vector3(0, 0.15, 0), Color("b8bcc8"))
			P.call(r, Toys.sph(0.56), Vector3(0, 0.3, 0), Color("c86a3a"), Vector3(1, 0.95, 1))
			P.call(r, Toys.sph(0.24), Vector3(0, 0.42, 0.4), Color("2a1a14"), Vector3(1, 0.9, 0.5), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.11), Vector3(0, 0.38, 0.48), Color("ff8a2a"), Vector3(1.3, 0.8, 0.5), Vector3.ZERO, false, 0.9)
			P.call(r, Toys.cyl(0.09, 0.09, 0.45, 8), Vector3(0.2, 0.95, -0.2), Color("8a4a2a"))
			for k in 6:
				var a := k * TAU / 6.0 + 0.3
				P.call(r, Toys.box(Vector3(0.14, 0.07, 0.02)), Vector3(cos(a) * 0.4, 0.55 + 0.1 * (k % 2), sin(a) * 0.4), Color("a8502a"), Vector3.ONE, Vector3(0, -a + PI / 2, 0), false)
		"spinning_pizza":   # a pizza sign on a pole, with a happy chef pizza on top
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.5)), Vector3(0, 0.06, 0), Color("8a90a8"))
			P.call(r, Toys.cyl(0.05, 0.05, 1.0, 8), Vector3(0, 0.6, 0), Color("b8bcc8"))
			P.call(r, Toys.cyl(0.5, 0.5, 0.08, 20), Vector3(0, 1.3, 0), Color("e8b070"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.43, 0.43, 0.03, 20), Vector3(0, 1.3, 0.05), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for k in 6:
				var a := k * TAU / 6.0
				P.call(r, Toys.cyl(0.07, 0.07, 0.02, 10), Vector3(cos(a) * 0.27, 1.3 + sin(a) * 0.27, 0.07), Color("c8302a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.05), Vector3(sx * 0.1, 1.36, 0.08), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.16, 0.03, 0.02)), Vector3(0, 1.22, 0.08), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"cafe_table":   # a little round cafe table with a checked cloth and two chairs
			P.call(r, Toys.cyl(0.05, 0.05, 0.7, 8), Vector3(0, 0.35, 0), Color("6a6f80"))
			paint(r, Toys.cyl(0.42, 0.42, 0.05, 16), Vector3(0, 0.72, 0), Color("fdfdf4"))
			for k in 4:
				var a := k * TAU / 4.0 + 0.4
				P.call(r, Toys.box(Vector3(0.2, 0.02, 0.2)), Vector3(cos(a) * 0.22, 0.755, sin(a) * 0.22), Color("e8413b"), Vector3.ONE, Vector3(0, a, 0), false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.32, 0.05, 0.32)), Vector3(sx * 0.65, 0.42, 0), Color("c8945a"))
				P.call(r, Toys.box(Vector3(0.05, 0.42, 0.32)), Vector3(sx * 0.8, 0.65, 0), Color("c8945a"))
				P.call(r, Toys.cyl(0.03, 0.03, 0.4, 6), Vector3(sx * 0.65, 0.2, 0), Color("6a6f80"), Vector3.ONE, Vector3.ZERO, false)
		"cheese_wedge":   # a big wedge of yellow cheese with holes
			P.call(r, Toys.box(Vector3(0.9, 0.6, 0.6)), Vector3(0, 0.3, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.9, 0.62, 0.62)), Vector3(0.2, 0.62, 0), Color("ffd23a"), Vector3(1, 0.5, 1), Vector3(0, 0, -0.55))
			for h in [[-0.2, 0.35, 0.31, 0.09], [0.15, 0.2, 0.31, 0.07], [0.3, 0.42, 0.31, 0.05], [-0.3, 0.18, -0.31, 0.08]]:
				P.call(r, Toys.cyl(h[3], h[3], 0.02, 10), Vector3(h[0], h[1], h[2]), Color("e8b020"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"pizza_rug":   # a round rug that looks like a big pizza
			P.call(r, Toys.cyl(0.95, 0.95, 0.04, 24), Vector3(0, 0.02, 0), Color("e8b070"))
			P.call(r, Toys.cyl(0.82, 0.82, 0.02, 24), Vector3(0, 0.045, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 9:
				var a := k * TAU / 9.0
				var rr := 0.55 if k % 2 == 0 else 0.3
				P.call(r, Toys.cyl(0.11, 0.11, 0.02, 10), Vector3(cos(a) * rr, 0.06, sin(a) * rr), Color("c8302a"), Vector3.ONE, Vector3.ZERO, false)
			for k in 4:
				P.call(r, Toys.sph(0.04), Vector3(cos(k * 1.7) * 0.45, 0.06, sin(k * 1.7) * 0.45), Color("4ac070"), Vector3(1.5, 0.3, 0.8), Vector3.ZERO, false)
		"pasta_bowl":   # a big bowl of spaghetti and meatballs
			paint(r, Toys.cyl(0.5, 0.3, 0.4, 18), Vector3(0, 0.2, 0), Color("fdfdf4"))
			P.call(r, Toys.sph(0.44), Vector3(0, 0.42, 0), Color("ffe08a"), Vector3(1, 0.4, 1))
			for k in 8:
				var a := k * 0.8
				P.call(r, Toys.cyl(0.02, 0.02, 0.5, 6), Vector3(cos(a) * 0.18, 0.52, sin(a) * 0.18), Color("ffe08a"), Vector3.ONE, Vector3(PI / 2, a, 0.5), false)
			P.call(r, Toys.sph(0.2), Vector3(0, 0.55, 0), Color("c8302a"), Vector3(1.2, 0.4, 1.2), Vector3.ZERO, false)
			for m in [[0.12, 0.08], [-0.1, 0.1], [0.0, -0.14]]:
				P.call(r, Toys.sph(0.09), Vector3(m[0], 0.62, m[1]), Color("8a4a2a"))
		"flying_saucer":   # a little flying saucer on three legs, with lights all round
			for k in 3:
				var a := k * TAU / 3.0
				P.call(r, Toys.cyl(0.03, 0.03, 0.75, 6), Vector3(cos(a) * 0.4, 0.35, sin(a) * 0.4), Color("8a90a8"), Vector3.ONE, Vector3(sin(a) * 0.3, 0, -cos(a) * 0.3), false)
			P.call(r, Toys.sph(0.75), Vector3(0, 0.85, 0), Color("b8c0d8"), Vector3(1, 0.28, 1))
			P.call(r, Toys.sph(0.34), Vector3(0, 1.02, 0), Color("9fffd0"), Vector3(1, 0.8, 1), Vector3.ZERO, true, 0.4)
			P.call(r, Toys.sph(0.11), Vector3(0, 1.1, 0.12), Color("7dff8a"))
			var lc := ["ff8ac8", "ffd23a", "5ab8ff", "7dff8a"]
			for k in 10:
				var a := k * TAU / 10.0
				P.call(r, Toys.sph(0.08), Vector3(cos(a) * 0.74, 0.85, sin(a) * 0.74), Color(lc[k % 4]), Vector3.ONE, Vector3.ZERO, false, 0.9)
		"alien_statue":   # a big friendly green alien waving, with antennae
			P.call(r, Toys.box(Vector3(0.6, 0.2, 0.6)), Vector3(0, 0.1, 0), Color("8a90a8"))
			paint(r, Toys.sph(0.26), Vector3(0, 0.55, 0), Color("7dff8a"), Vector3(1, 1.3, 0.9))
			paint(r, Toys.sph(0.3), Vector3(0, 1.08, 0), Color("7dff8a"), Vector3(1.1, 0.95, 1))
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.09), Vector3(sx * 0.13, 1.1, 0.24), Color("23233a"), Vector3(1, 1.3, 0.6), Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.02, 0.02, 0.3, 6), Vector3(sx * 0.14, 1.45, 0), Color("4ac070"), Vector3.ONE, Vector3(0, 0, -sx * 0.4), false)
				P.call(r, Toys.sph(0.06), Vector3(sx * 0.21, 1.6, 0), Color("fff4a8"), Vector3.ONE, Vector3.ZERO, false, 0.9)
			P.call(r, Toys.cyl(0.05, 0.05, 0.45, 8), Vector3(0.36, 0.86, 0), Color("7dff8a"), Vector3.ONE, Vector3(0, 0, -0.6))
			P.call(r, Toys.cyl(0.05, 0.05, 0.35, 8), Vector3(-0.3, 0.5, 0), Color("7dff8a"), Vector3.ONE, Vector3(0, 0, -0.3))
			P.call(r, Toys.box(Vector3(0.14, 0.03, 0.02)), Vector3(0, 0.95, 0.29), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		"crystal_cluster":   # a glowing cluster of purple crystals on a rock
			P.call(r, Toys.sph(0.4), Vector3(0, 0.12, 0), Color("6a6f80"), Vector3(1.2, 0.5, 1))
			var cr := [[0.0, 0.0, 1.1, 0.0], [0.22, 0.08, 0.7, 0.5], [-0.2, 0.1, 0.8, -0.45], [0.05, -0.22, 0.6, 0.35], [-0.12, -0.18, 0.5, -0.3]]
			for c in cr:
				P.call(r, Toys.cyl(0.0, 0.11, float(c[2]), 6), Vector3(c[0], 0.2 + float(c[2]) * 0.5, c[1]), Color("b48cff"), Vector3.ONE, Vector3(float(c[1]) * 2.0, 0, -float(c[0]) * 2.0), true, 0.5)
		"satellite_dish":   # a white dish pointing up at the stars
			P.call(r, Toys.box(Vector3(0.5, 0.12, 0.5)), Vector3(0, 0.06, 0), Color("8a90a8"))
			P.call(r, Toys.cyl(0.06, 0.06, 0.7, 8), Vector3(0, 0.45, 0), Color("b8bcc8"))
			paint(r, Toys.cyl(0.55, 0.12, 0.25, 18), Vector3(0.05, 0.95, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -0.5))
			P.call(r, Toys.cyl(0.02, 0.02, 0.45, 6), Vector3(0.2, 1.2, 0), Color("8a90a8"), Vector3.ONE, Vector3(0, 0, -0.5), false)
			P.call(r, Toys.sph(0.05), Vector3(0.31, 1.4, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		"space_plant":   # a funny alien plant: curly stalks with glowing bulbs
			P.call(r, Toys.cyl(0.25, 0.2, 0.3, 12), Vector3(0, 0.15, 0), Color("6a6f80"))
			var sp := [[0.0, 0.0, 0.9, "7dff8a"], [0.14, 0.06, 0.65, "5ab8ff"], [-0.13, -0.05, 0.75, "ff8ac8"]]
			for c in sp:
				P.call(r, Toys.cyl(0.03, 0.03, float(c[2]), 6), Vector3(c[0], 0.3 + float(c[2]) * 0.5, c[1]), Color("4ac070"), Vector3.ONE, Vector3(c[1] * 2.0, 0, -c[0] * 2.0), false)
				P.call(r, Toys.sph(0.1), Vector3(float(c[0]) * 1.6, 0.32 + float(c[2]), float(c[1]) * 1.6), Color(c[3]), Vector3.ONE, Vector3.ZERO, true, 0.7)
		"moon_rock_seat":   # a bumpy grey moon rock to sit on, with little craters
			P.call(r, Toys.sph(0.45), Vector3(0, 0.28, 0), Color("b8bcc8"), Vector3(1.2, 0.65, 1))
			for c in [[0.2, 0.15], [-0.25, 0.05], [0.0, -0.3], [-0.1, 0.32]]:
				P.call(r, Toys.cyl(0.08, 0.08, 0.02, 10), Vector3(c[0], 0.56, c[1]), Color("8a90a8"), Vector3.ONE, Vector3.ZERO, false)
		"artist_easel":   # a wooden easel with a sunny picture on it
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.box(Vector3(0.06, 1.7, 0.06)), Vector3(sx * 0.32, 0.82, 0.1), Color("c8945a"), Vector3.ONE, Vector3(-0.15, 0, sx * -0.12))
			P.call(r, Toys.box(Vector3(0.06, 1.5, 0.06)), Vector3(0, 0.72, -0.25), Color("c8945a"), Vector3.ONE, Vector3(0.35, 0, 0))
			P.call(r, Toys.box(Vector3(0.8, 0.05, 0.12)), Vector3(0, 0.72, 0.18), Color("a86a30"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.9, 0.7, 0.05)), Vector3(0, 1.12, 0.2), Color("fdfdf4"), Vector3.ONE, Vector3(-0.15, 0, 0))
			P.call(r, Toys.box(Vector3(0.84, 0.3, 0.02)), Vector3(0, 1.25, 0.24), Color("8ad0ff"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
			P.call(r, Toys.sph(0.12), Vector3(-0.22, 1.3, 0.26), Color("ffd23a"), Vector3(1, 1, 0.2), Vector3(-0.15, 0, 0), false, 0.3)
			P.call(r, Toys.box(Vector3(0.84, 0.2, 0.02)), Vector3(0, 0.88, 0.25), Color("5ef08a"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
			P.call(r, Toys.box(Vector3(0.12, 0.2, 0.02)), Vector3(0.22, 1.02, 0.25), Color("e8413b"), Vector3.ONE, Vector3(-0.15, 0, 0), false)
		"crayon_box":   # a big open box of crayons
			paint(r, Toys.box(Vector3(0.9, 0.6, 0.4)), Vector3(0, 0.3, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.92, 0.14, 0.42)), Vector3(0, 0.42, 0), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
			var cs := ["e8413b", "ff8a2a", "ffd23a", "5ef08a", "5ab8ff", "b48cff", "ff5aa8"]
			for k in 7:
				var x := -0.36 + k * 0.12
				var hh := 0.5 + 0.1 * float(k % 3)
				P.call(r, Toys.cyl(0.05, 0.05, hh, 8), Vector3(x, 0.4 + hh * 0.5, 0), Color(cs[k]))
				P.call(r, Toys.cyl(0.0, 0.05, 0.1, 8), Vector3(x, 0.45 + hh, 0), Color(cs[k]), Vector3.ONE, Vector3.ZERO, false)
		"palette_rug":   # a rug shaped like a painter's palette, with blobs of paint
			P.call(r, Toys.cyl(0.85, 0.85, 0.04, 22), Vector3(0, 0.02, 0), Color("e8c890"), Vector3(1.2, 1, 0.85))
			P.call(r, Toys.cyl(0.16, 0.16, 0.05, 12), Vector3(0.55, 0.025, 0.3), Color("a07850"), Vector3.ONE, Vector3.ZERO, false)
			var blobs := [[-0.6, -0.1, "e8413b"], [-0.35, -0.45, "ffd23a"], [0.05, -0.55, "5ef08a"], [0.45, -0.4, "5ab8ff"], [-0.5, 0.35, "b48cff"], [-0.1, 0.45, "fdfdf4"]]
			for bl in blobs:
				P.call(r, Toys.sph(0.14), Vector3(bl[0], 0.05, bl[1]), Color(bl[2]), Vector3(1, 0.35, 1), Vector3.ZERO, false)
		"paint_cans":   # three paint cans, one with a brush resting on it
			var cans := [[Vector3(-0.3, 0, 0), "e8413b"], [Vector3(0.3, 0, 0.05), "5ab8ff"], [Vector3(0, 0, -0.32), "ffd23a"]]
			for c in cans:
				P.call(r, Toys.cyl(0.2, 0.2, 0.42, 14), c[0] + Vector3(0, 0.21, 0), Color("dfe4ee"))
				P.call(r, Toys.cyl(0.2, 0.2, 0.2, 14), c[0] + Vector3(0, 0.2, 0), Color(c[1]), Vector3(1.02, 1, 1.02), Vector3.ZERO, false)
				P.call(r, Toys.cyl(0.18, 0.18, 0.02, 14), c[0] + Vector3(0, 0.43, 0), Color(c[1]), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.05, 0.5, 0.05)), Vector3(-0.3, 0.6, 0), Color("c8945a"), Vector3.ONE, Vector3(0, 0, 0.5), false)
			P.call(r, Toys.box(Vector3(0.09, 0.12, 0.06)), Vector3(-0.42, 0.82, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, 0.5), false)
		"twisty_sculpture":   # a twisty modern sculpture: blocks spiralling up on a plinth
			P.call(r, Toys.box(Vector3(0.6, 0.3, 0.6)), Vector3(0, 0.15, 0), Color("fdfdf4"))
			var tc := ["e8413b", "ff8a2a", "ffd23a", "5ef08a", "5ab8ff", "b48cff"]
			for k in 6:
				paint(r, Toys.box(Vector3(0.36, 0.2, 0.18)), Vector3(0, 0.42 + k * 0.22, 0), Color(tc[k]), Vector3.ONE, Vector3(0, k * 0.5, 0.15 * sin(k)))
			P.call(r, Toys.sph(0.14), Vector3(0, 1.75, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, true, 0.4)
		"giant_pencil":   # a giant yellow pencil standing on its eraser
			P.call(r, Toys.cyl(0.16, 0.16, 0.2, 6), Vector3(0, 0.1, 0), Color("ff9fc0"))
			P.call(r, Toys.cyl(0.165, 0.165, 0.12, 6), Vector3(0, 0.26, 0), Color("b8bcc8"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.16, 0.16, 1.2, 6), Vector3(0, 0.92, 0), Color("ffd23a"))
			P.call(r, Toys.cyl(0.04, 0.16, 0.3, 6), Vector3(0, 1.67, 0), Color("e8c890"))
			P.call(r, Toys.cyl(0.0, 0.045, 0.08, 6), Vector3(0, 1.86, 0), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
		"ice_cream_truck":   # a little ice cream truck with a giant cone on the roof
			paint(r, Toys.box(Vector3(1.5, 0.8, 0.8)), Vector3(0, 0.6, 0), Color("fdfdf4"))
			P.call(r, Toys.box(Vector3(1.52, 0.12, 0.82)), Vector3(0, 0.3, 0), Color("ff9fc0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.5, 0.55, 0.78)), Vector3(0.95, 0.48, 0), Color("ff9fc0"))
			P.call(r, Toys.box(Vector3(0.04, 0.3, 0.6)), Vector3(1.2, 0.62, 0), Color("a8e8ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
			P.call(r, Toys.box(Vector3(0.7, 0.36, 0.04)), Vector3(-0.15, 0.68, 0.41), Color("5ab8ff"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-0.5, 0.85]:
				for sz in [-1.0, 1.0]:
					P.call(r, Toys.cyl(0.17, 0.17, 0.1, 12), Vector3(sx, 0.17, sz * 0.4), Color("3a3f4f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			P.call(r, Toys.cyl(0.2, 0.04, 0.45, 12), Vector3(-0.2, 1.22, 0), Color("d89a50"), Vector3.ONE, Vector3(PI, 0, 0))
			P.call(r, Toys.sph(0.24), Vector3(-0.2, 1.5, 0), Color("ff9fc0"))
			P.call(r, Toys.sph(0.07), Vector3(-0.2, 1.74, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		"milkshake":   # a giant pink milkshake in a tall glass with cream, a cherry and a straw
			P.call(r, Toys.cyl(0.38, 0.28, 1.0, 16), Vector3(0, 0.5, 0), Color("ff9fc0"))
			P.call(r, Toys.cyl(0.4, 0.4, 0.05, 16), Vector3(0, 0.98, 0), Color("dff4ff"), Vector3.ONE, Vector3.ZERO, false, 0.2)
			for k in 3:
				P.call(r, Toys.sph(0.3 - k * 0.07), Vector3(0, 1.1 + k * 0.14, 0), Color("fdfdf4"), Vector3(1, 0.7, 1))
			P.call(r, Toys.sph(0.08), Vector3(0, 1.48, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.035, 0.035, 0.8, 8), Vector3(0.14, 1.3, 0.05), Color("5ab8ff"), Vector3.ONE, Vector3(0, 0, -0.3), false)
		"giant_popsicle":   # a giant two-colour popsicle on its stick, stuck in a stand
			P.call(r, Toys.cyl(0.3, 0.34, 0.12, 12), Vector3(0, 0.06, 0), Color("a8e8ff"))
			P.call(r, Toys.box(Vector3(0.14, 0.5, 0.06)), Vector3(0, 0.35, 0), Color("e8c890"))
			paint(r, Toys.box(Vector3(0.5, 0.45, 0.22)), Vector3(0, 0.82, 0), Color("ff8a2a"))
			paint(r, Toys.box(Vector3(0.5, 0.45, 0.22)), Vector3(0, 1.27, 0), Color("ff5aa8"))
			P.call(r, Toys.sph(0.25), Vector3(0, 1.48, 0), Color("ff5aa8"), Vector3(1, 0.3, 0.44))
			P.call(r, Toys.box(Vector3(0.06, 0.3, 0.01)), Vector3(-0.15, 1.1, 0.115), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
		"sprinkle_donut":   # a big pink donut with sprinkles, flat on the floor
			paint(r, Toys.cyl(0.6, 0.6, 0.3, 20), Vector3(0, 0.15, 0), Color("d89a50"))
			P.call(r, Toys.cyl(0.58, 0.58, 0.08, 20), Vector3(0, 0.31, 0), Color("ff9fc0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.2, 0.2, 0.34, 14), Vector3(0, 0.18, 0), Color("6a4a30"), Vector3.ONE, Vector3.ZERO, false)
			for k in 14:
				var a := k * 2.4
				var rr := 0.3 + 0.18 * float(k % 3) / 2.0
				P.call(r, Toys.box(Vector3(0.09, 0.025, 0.025)), Vector3(cos(a) * rr, 0.36, sin(a) * rr), Color(["5ab8ff", "ffd23a", "5ef08a", "fdfdf4"][k % 4]), Vector3.ONE, Vector3(0, a, 0), false)
		"cone_lamp":   # an ice cream cone lamp: the scoop glows
			P.call(r, Toys.cyl(0.22, 0.26, 0.08, 12), Vector3(0, 0.04, 0), Color("a86a30"))
			P.call(r, Toys.cyl(0.26, 0.05, 0.9, 12), Vector3(0, 0.55, 0), Color("d89a50"))
			for k in 3:
				P.call(r, Toys.cyl(0.11 + k * 0.06, 0.11 + k * 0.06, 0.04, 12), Vector3(0, 0.35 + k * 0.25, 0), Color("a86a30"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.3), Vector3(0, 1.12, 0), Color("bfe8ff"), Vector3.ONE, Vector3.ZERO, true, 0.8)
			P.call(r, Toys.sph(0.07), Vector3(0, 1.43, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false, 0.4)
		"scoop_chair":   # a squishy chair shaped like a big scoop of ice cream in a bowl
			P.call(r, Toys.cyl(0.45, 0.3, 0.3, 16), Vector3(0, 0.15, 0), Color("d89a50"))
			paint(r, Toys.sph(0.55), Vector3(0, 0.45, 0), Color("bfe8ff"), Vector3(1, 0.6, 1))
			paint(r, Toys.sph(0.4), Vector3(0, 0.62, -0.3), Color("bfe8ff"), Vector3(1.2, 0.9, 0.6))
			for k in 6:
				var a := k * 1.1
				P.call(r, Toys.box(Vector3(0.08, 0.02, 0.02)), Vector3(cos(a) * 0.25, 0.75, sin(a) * 0.2), Color(["ff5aa8", "ffd23a", "5ef08a"][k % 3]), Vector3.ONE, Vector3(0, a, 0), false)
		"mushroom_house":   # a fairy house: a fat mushroom stalk with a door and windows, and a big spotted cap
			P.call(r, Toys.cyl(0.42, 0.5, 1.0, 16), Vector3(0, 0.5, 0), Color("fdf4e0"))
			P.call(r, Toys.box(Vector3(0.3, 0.5, 0.06)), Vector3(0, 0.27, 0.46), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.03), Vector3(0.09, 0.27, 0.5), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
			for a in [-0.9, 0.9]:
				P.call(r, Toys.cyl(0.09, 0.09, 0.05, 10), Vector3(sin(a) * 0.44, 0.72, cos(a) * 0.44), Color("ffe08a"), Vector3.ONE, Vector3(PI / 2, a, 0), false, 0.8)
			paint(r, Toys.sph(0.85), Vector3(0, 1.25, 0), Color("e8413b"), Vector3(1, 0.6, 1))
			P.call(r, Toys.cyl(0.8, 0.8, 0.05, 18), Vector3(0, 1.2, 0), Color("fdf4e0"), Vector3.ONE, Vector3.ZERO, false)
			for k in 8:
				var a := k * TAU / 8.0
				var rr := 0.62 if k % 2 == 0 else 0.4
				var up := 1.25 + 0.51 * sqrt(1.0 - (rr / 0.85) * (rr / 0.85))
				P.call(r, Toys.sph(0.13), Vector3(cos(a) * rr, up, sin(a) * rr), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
			P.call(r, Toys.sph(0.14), Vector3(0, 1.76, 0), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.06, 0.06, 0.3, 8), Vector3(0.3, 1.7, -0.2), Color("8a8a8a"), Vector3.ONE, Vector3.ZERO, false)
		"mushroom_lamp":   # three glowing blue mushrooms of different sizes
			for k in 3:
				var at := Vector3([-0.22, 0.2, 0.02][k], 0, [0.1, 0.05, -0.2][k])
				var hh: float = [0.7, 0.5, 1.0][k]
				P.call(r, Toys.cyl(0.05, 0.07, hh, 8), at + Vector3(0, hh * 0.5, 0), Color("e8f4ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
				P.call(r, Toys.sph([0.2, 0.16, 0.26][k]), at + Vector3(0, hh, 0), Color(["5ab8ff", "8ae8ff", "b48cff"][k]), Vector3(1, 0.6, 1), Vector3.ZERO, true, 0.9)
		"garden_gnome":   # a little garden gnome with a pointy red hat and a white beard
			P.call(r, Toys.cyl(0.24, 0.28, 0.1, 12), Vector3(0, 0.05, 0), Color("6a6a6a"))
			paint(r, Toys.cyl(0.16, 0.24, 0.45, 12), Vector3(0, 0.32, 0), Color("3a7ad0"))
			P.call(r, Toys.box(Vector3(0.36, 0.05, 0.36)), Vector3(0, 0.34, 0), Color("4a3020"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.16), Vector3(0, 0.66, 0.02), Color("f8c8a0"))
			P.call(r, Toys.sph(0.14), Vector3(0, 0.55, 0.1), Color("fdfdf4"), Vector3(1, 1.3, 0.8))
			P.call(r, Toys.sph(0.05), Vector3(0, 0.66, 0.17), Color("ff9a8a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-1.0, 1.0]:
				P.call(r, Toys.sph(0.025), Vector3(sx * 0.06, 0.72, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.0, 0.18, 0.45, 12), Vector3(0, 0.96, -0.02), Color("e8413b"), Vector3.ONE, Vector3(-0.2, 0, 0))
		"tree_stump":   # a mossy tree stump with rings on top and a little mushroom
			P.call(r, Toys.cyl(0.4, 0.46, 0.55, 14), Vector3(0, 0.28, 0), Color("8a5a35"))
			P.call(r, Toys.cyl(0.41, 0.41, 0.03, 14), Vector3(0, 0.56, 0), Color("e8c890"), Vector3.ONE, Vector3.ZERO, false)
			for k in 2:
				P.call(r, Toys.cyl(0.25 - k * 0.12, 0.25 - k * 0.12, 0.035, 14), Vector3(0, 0.565, 0), Color("c8a070"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.2), Vector3(-0.3, 0.1, 0.25), Color("5a9a4a"), Vector3(1.2, 0.5, 1))
			P.call(r, Toys.cyl(0.03, 0.03, 0.18, 6), Vector3(0.36, 0.09, 0.22), Color("fdf4e0"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.09), Vector3(0.36, 0.18, 0.22), Color("e8413b"), Vector3(1, 0.6, 1), Vector3.ZERO, false)
		"snail_statue":   # a friendly snail with a big swirly shell
			paint(r, Toys.sph(0.2), Vector3(0.05, 0.12, 0), Color("c8e070"), Vector3(2.6, 0.6, 1))
			P.call(r, Toys.cyl(0.08, 0.1, 0.4, 10), Vector3(0.5, 0.28, 0), Color("c8e070"), Vector3.ONE, Vector3(0, 0, -0.3))
			for sz in [-1.0, 1.0]:
				P.call(r, Toys.cyl(0.015, 0.015, 0.2, 4), Vector3(0.58, 0.55, sz * 0.05), Color("c8e070"), Vector3.ONE, Vector3(sz * 0.3, 0, -0.3), false)
				P.call(r, Toys.sph(0.035), Vector3(0.62, 0.65, sz * 0.08), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.sph(0.36), Vector3(-0.1, 0.48, 0), Color("ffb020"), Vector3(1, 1, 0.7))
			for k in 3:
				P.call(r, Toys.cyl(0.26 - k * 0.08, 0.26 - k * 0.08, 0.04, 16), Vector3(-0.1 + k * 0.02, 0.5 + k * 0.02, 0.24), Color(["c86a10", "ffd23a", "c86a10"][k]), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		"toadstool_seats":   # a little round toadstool table with two toadstool stools
			var tops := [[Vector3(0, 0, 0), 0.38, 0.55, "e8413b"], [Vector3(-0.6, 0, 0.3), 0.22, 0.35, "ffb020"], [Vector3(0.6, 0, 0.3), 0.22, 0.35, "b48cff"]]
			for tp in tops:
				P.call(r, Toys.cyl(0.08, 0.11, tp[2], 10), tp[0] + Vector3(0, tp[2] * 0.5, 0), Color("fdf4e0"))
				paint(r, Toys.cyl(tp[1] * 0.85, tp[1], 0.12, 14), tp[0] + Vector3(0, tp[2] + 0.06, 0), Color(tp[3]))
				for k in 4:
					var a := k * TAU / 4.0 + 0.4
					P.call(r, Toys.sph(0.04), tp[0] + Vector3(cos(a) * tp[1] * 0.6, tp[2] + 0.13, sin(a) * tp[1] * 0.6), Color("fdfdf4"), Vector3(1, 0.4, 1), Vector3.ZERO, false)
		"birthday_cake":   # a big three-layer birthday cake with drippy icing and candles
			for k in 3:
				var rr := 0.55 - k * 0.14
				var y0 := 0.02 + k * 0.3
				paint(r, Toys.cyl(rr, rr, 0.26, 18), Vector3(0, y0 + 0.13, 0), Color("ff9fc0"))
				P.call(r, Toys.cyl(rr + 0.02, rr + 0.02, 0.06, 18), Vector3(0, y0 + 0.26, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
				for m in 6:
					var a := m * TAU / 6.0 + k
					P.call(r, Toys.sph(0.05), Vector3(cos(a) * (rr + 0.01), y0 + 0.2, sin(a) * (rr + 0.01)), Color("fdfdf4"), Vector3(1, 1.6, 1), Vector3.ZERO, false)
			for m in 4:
				var a := m * TAU / 4.0
				var at := Vector3(cos(a) * 0.14, 0.96, sin(a) * 0.14)
				P.call(r, Toys.cyl(0.025, 0.025, 0.2, 6), at, Color(["5ab8ff", "ffd23a", "5ef08a", "ff5aa8"][m]), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.sph(0.04), at + Vector3(0, 0.14, 0), Color("ffb020"), Vector3(1, 1.5, 1), Vector3.ZERO, false, 1.0)
		"pinata":   # a colourful donkey pinata hanging from a stand
			P.call(r, Toys.box(Vector3(0.9, 0.08, 0.3)), Vector3(0, 0.04, 0), Color("8a5a35"))
			P.call(r, Toys.cyl(0.04, 0.04, 1.7, 6), Vector3(-0.4, 0.88, 0), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.6, 0.05, 0.05)), Vector3(-0.12, 1.72, 0), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.008, 0.008, 0.3, 4), Vector3(0.12, 1.56, 0), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			var cs := ["ff5aa8", "ffd23a", "5ab8ff", "5ef08a", "ff8a2a"]
			for k in 5:
				paint(r, Toys.box(Vector3(0.1, 0.32, 0.3)), Vector3(-0.08 + k * 0.1, 1.2, 0), Color(cs[k]))
			paint(r, Toys.box(Vector3(0.16, 0.3, 0.2)), Vector3(0.38, 1.38, 0), Color("ff5aa8"), Vector3.ONE, Vector3(0, 0, -0.4))
			paint(r, Toys.box(Vector3(0.2, 0.14, 0.18)), Vector3(0.5, 1.5, 0), Color("ffd23a"))
			P.call(r, Toys.box(Vector3(0.05, 0.14, 0.05)), Vector3(0.46, 1.64, 0.05), Color("5ab8ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.05, 0.14, 0.05)), Vector3(0.46, 1.64, -0.05), Color("5ab8ff"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.sph(0.025), Vector3(0.56, 1.54, 0.1), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-0.04, 0.24]:
				for sz in [-0.1, 0.1]:
					P.call(r, Toys.box(Vector3(0.06, 0.22, 0.06)), Vector3(sx, 0.94, sz), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.box(Vector3(0.04, 0.2, 0.04)), Vector3(-0.2, 1.18, 0), Color("ff8a2a"), Vector3.ONE, Vector3(0, 0, 0.5), false)
		"balloon_bunch":   # a bunch of shiny balloons tied to a little weight
			P.call(r, Toys.cyl(0.12, 0.14, 0.14, 10), Vector3(0, 0.07, 0), Color("ffd23a"))
			var bs := [[0.0, 1.55, 0.0, "ff5aa8"], [-0.28, 1.4, 0.1, "5ab8ff"], [0.28, 1.42, -0.05, "5ef08a"], [-0.12, 1.2, -0.2, "ffd23a"], [0.16, 1.18, 0.2, "b48cff"]]
			for bb in bs:
				var top := Vector3(bb[0], bb[1], bb[2])
				var mid := top * 0.5 + Vector3(0, 0.1, 0)
				P.call(r, Toys.cyl(0.006, 0.006, top.length(), 4), mid, Color("fdfdf4"), Vector3.ONE, Vector3(atan2(top.z, top.y), 0, -atan2(top.x, top.y)), false)
				P.call(r, Toys.sph(0.2), top, Color(bb[3]), Vector3(1, 1.15, 1))
				P.call(r, Toys.sph(0.045), top + Vector3(-0.07, 0.08, 0.16), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		"present_pile":   # a pile of three wrapped presents with bows
			var ps := [[Vector3(-0.22, 0.25, 0), Vector3(0.5, 0.5, 0.5), "ff5aa8", "ffd23a"], [Vector3(0.3, 0.18, 0.1), Vector3(0.36, 0.36, 0.36), "5ab8ff", "fdfdf4"], [Vector3(-0.15, 0.7, 0.02), Vector3(0.34, 0.4, 0.34), "5ef08a", "ff5aa8"]]
			for pp in ps:
				paint(r, Toys.box(pp[1]), pp[0], Color(pp[2]))
				P.call(r, Toys.box(Vector3(pp[1].x + 0.02, pp[1].y + 0.02, 0.08)), pp[0], Color(pp[3]), Vector3.ONE, Vector3.ZERO, false)
				P.call(r, Toys.box(Vector3(0.08, pp[1].y + 0.02, pp[1].z + 0.02)), pp[0], Color(pp[3]), Vector3.ONE, Vector3.ZERO, false)
				for sx in [-1.0, 1.0]:
					P.call(r, Toys.sph(0.07), pp[0] + Vector3(sx * 0.07, pp[1].y * 0.5 + 0.05, 0), Color(pp[3]), Vector3(1.2, 0.8, 0.6), Vector3(0, 0, sx * 0.5), false)
		"gumball_machine":   # a red gumball machine with a glass globe full of gumballs
			paint(r, Toys.cyl(0.22, 0.28, 0.5, 12), Vector3(0, 0.25, 0), Color("e8413b"))
			P.call(r, Toys.box(Vector3(0.12, 0.1, 0.04)), Vector3(0, 0.3, 0.25), METAL, Vector3.ONE, Vector3.ZERO, false)
			P.call(r, Toys.cyl(0.05, 0.05, 0.04, 10), Vector3(0, 0.42, 0.24), METAL, Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			paint(r, Toys.cyl(0.24, 0.24, 0.08, 12), Vector3(0, 0.54, 0), Color("e8413b"))
			# the globe is a ball of gumballs (a solid glass ball would hide them)
			for k in 26:
				var yy := 1.0 - 2.0 * (k + 0.5) / 26.0
				var rr := sqrt(1.0 - yy * yy)
				var a := k * 2.4
				P.call(r, Toys.sph(0.085), Vector3(cos(a) * rr * 0.3, 0.92 + yy * 0.3, sin(a) * rr * 0.3), Color(["ff5aa8", "ffd23a", "5ab8ff", "5ef08a", "fdfdf4"][k % 5]), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.08, 0.12, 0.1, 10), Vector3(0, 1.3, 0), Color("e8413b"))
		"cupcake_lamp":   # a giant glowing cupcake with a cherry on top
			paint(r, Toys.cyl(0.36, 0.26, 0.42, 14), Vector3(0, 0.21, 0), Color("ff9fc0"))
			for k in 8:
				var a := k * TAU / 8.0
				P.call(r, Toys.box(Vector3(0.04, 0.4, 0.04)), Vector3(cos(a) * 0.31, 0.21, sin(a) * 0.31), Color("ff7ab0"), Vector3.ONE, Vector3(sin(a) * 0.2, 0, -cos(a) * 0.2), false)
			P.call(r, Toys.sph(0.4), Vector3(0, 0.56, 0), Color("fff4f8"), Vector3(1, 0.6, 1), Vector3.ZERO, true, 0.6)
			P.call(r, Toys.sph(0.28), Vector3(0, 0.78, 0), Color("fff4f8"), Vector3(1, 0.7, 1), Vector3.ZERO, true, 0.6)
			P.call(r, Toys.sph(0.16), Vector3(0, 0.95, 0), Color("fff4f8"), Vector3.ONE, Vector3.ZERO, true, 0.6)
			P.call(r, Toys.sph(0.09), Vector3(0, 1.14, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, true, 0.4)
			for k in 7:
				var a := k * 1.9
				P.call(r, Toys.box(Vector3(0.06, 0.02, 0.02)), Vector3(cos(a) * 0.24, 0.66 + (k % 3) * 0.1, sin(a) * 0.24), Color(["5ab8ff", "ffd23a", "5ef08a"][k % 3]), Vector3.ONE, Vector3(0, a, 0), false)
		"starfish_rug":   # a big flat orange starfish rug
			for k in 5:
				var a := k * TAU / 5.0
				paint(r, Toys.box(Vector3(0.36, 0.05, 0.85)), Vector3(sin(a) * 0.38, 0.03, cos(a) * 0.38), Color("ff8a5a"), Vector3.ONE, Vector3(0, a, 0))
				for m in 3:
					P.call(r, Toys.sph(0.04), Vector3(sin(a) * (0.2 + m * 0.2), 0.07, cos(a) * (0.2 + m * 0.2)), Color("ffd8b8"), Vector3.ONE, Vector3.ZERO, false)
			paint(r, Toys.cyl(0.3, 0.3, 0.06, 10), Vector3(0, 0.035, 0), Color("ff8a5a"))
