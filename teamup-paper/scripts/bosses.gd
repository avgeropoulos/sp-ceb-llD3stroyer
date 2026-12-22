class_name Bosses
## Who guards each world's castle, and what every boss can do. Our own look-alike
## designs with made-up names: KING KRAG (the big turtle-dragon king), his kid KRAG JR.,
## the seven KRAGLINGS, and the skeleton versions DRY KRAG and DRY KRAG JR.
##
## Flying bosses (Krag Jr., Dry Krag Jr.) use foes.gd `_kragjr_open`. Walking bosses use
## `_boss_open`: they chase you, shout "!", do one of their attacks, then get tired
## (a good time to stomp them). Attacks:
##   spin      hide in the shell and dash at you, bouncing off the castle walls
##   stomp     jump high and land near you: a shockwave hurts you if you're on the ground
##   wand      three magic shots
##   ring      a ring of eight magic shots
##   balls     two bouncing spike balls
##   fire      a stream of fire breath
##   bluefire  blue fire breath (Dry Krag)
##   bones     throws a spread of bones (Dry Krag)
##   teleport  vanish and pop up next to you, then wand shots
##   rockfall  roars and boulders fall from the sky where the dust rings show (STONE KRAG)
##   bombs     throws lit BLUE BOMBS around you; one that blows up next to him hurts him (BOOM KRAG)
##   shrink    TITAN KRAG runs out of puff and shrinks: only the little guy can be hurt
##   (SHADOW KRAG has no attack of his own: he's a see-through shadow until a SPOTLIGHT catches him)
##   charge    lowers his horns and runs straight at where you stood; if he crashes into the
##             castle wall he sees stars for a long time (BULL KRAG)

const INFO := {
	"kragjr": {"name": "KRAG JR.", "fly": true, "hint": "Stomp him when he swoops down!"},
	"drykragjr": {"name": "DRY KRAG JR.", "fly": true, "shot": "blueflame", "hint": "Stomp his bony copter when he swoops!"},
	"zippo": {"name": "ZIPPO KRAG", "attacks": ["spin", "wand", "spin"], "speed": 3.0,
		"hint": "He spins in his shell! Stomp him when he's tired."},
	"rocko": {"name": "ROCKO KRAG", "attacks": ["stomp", "stomp", "balls"], "speed": 2.2,
		"hint": "Jump when he lands so the shockwave misses you!"},
	"maestro": {"name": "MAESTRO KRAG", "attacks": ["wand", "ring", "wand"], "speed": 2.4,
		"hint": "Dodge his magic music notes, then stomp!"},
	"glamma": {"name": "GLAMMA KRAG", "attacks": ["ring", "balls", "spin"], "speed": 2.8,
		"hint": "Watch out for her sparkly rings!"},
	"bruto": {"name": "BRUTO KRAG", "attacks": ["fire", "stomp"], "speed": 2.0,
		"hint": "Big and grumpy! Get behind him when he breathes fire."},
	"specs": {"name": "SPECS KRAG", "attacks": ["teleport", "wand", "teleport"], "speed": 2.6,
		"hint": "He teleports! Keep moving and stomp him."},
	"tiny": {"name": "TINY KRAG", "attacks": ["balls", "spin", "balls"], "speed": 3.4,
		"hint": "Small and super fast! Stomp him when he stops."},
	"kingkrag": {"name": "KING KRAG", "attacks": ["fire", "stomp", "spin", "balls"], "speed": 2.2, "big": true,
		"hint": "The big boss! Fire, stomps and shell spins. You can do it!"},
	"toykrag": {"name": "TOY KRAG", "attacks": ["spin", "balls", "stomp", "balls"], "speed": 3.0,
		"hint": "A giant wind-up toy! Stomp him when he winds down."},
	"crystalkrag": {"name": "CRYSTAL KRAG", "attacks": ["ring", "stomp", "teleport", "balls"], "speed": 2.4, "big": true,
		"hint": "Shiny and tough! Dodge his crystal rings, then stomp!"},
	"wonderkrag": {"name": "WONDER KING KRAG", "attacks": ["wonder", "fire", "stomp", "wonder", "spin", "balls"], "speed": 2.4, "big": true,
		"hint": "He touched a WONDER FLOWER! Anything can happen... stomp him!"},
	"boomkrag": {"name": "BOOM KRAG", "attacks": ["bombs", "stomp", "bombs", "balls", "spin"], "speed": 2.4, "big": true,
		"hint": "He throws BLUE BOMBS! Lead him to them so they blow up next to HIM!"},
	"stonekrag": {"name": "STONE KRAG", "attacks": ["rockfall", "stomp", "rockfall", "spin", "stomp"], "speed": 2.3, "big": true,
		"hint": "Rocks fall where the dust rings are! Keep moving, then stomp him!"},
	"bullkrag": {"name": "BULL KRAG", "attacks": ["charge", "stomp", "charge", "fire", "charge"], "speed": 2.5, "big": true,
		"hint": "He CHARGES! Stand by the wall, step aside, and he crashes into it!"},
	"titankrag": {"name": "TITAN KRAG", "attacks": ["stomp", "fire", "shrink", "stomp", "balls", "shrink"], "speed": 2.0, "big": true,
		"hint": "He's TOO BIG to hurt! When he runs out of puff he SHRINKS: stomp the little guy!"},
	"shadowkrag": {"name": "SHADOW KRAG", "attacks": ["wand", "stomp", "teleport", "ring", "spin"], "speed": 2.6, "big": true,
		"hint": "Your hits go right through him! Touch a SPOTLIGHT and lead him into the light!"},
	"captainkrag": {"name": "CAPTAIN KRAG", "attacks": ["balls", "stomp", "spin", "balls", "fire"], "speed": 2.4, "big": true,
		"hint": "His armour goes CLANG! Touch a CANNON to shoot him, then stomp while he's dizzy!"},
	"rexkrag": {"name": "REX KRAG", "attacks": ["charge", "stomp", "fire", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "He's TOO FIERCE! Touch a DINO EGG: the baby dino bites his tail. Then stomp!"},
	"spookkrag": {"name": "SPOOK KRAG", "attacks": ["teleport", "wand", "ring", "stomp", "spin"], "speed": 2.5, "big": true,
		"hint": "A GHOST when you look at him! Run away, then turn and hit him!"},
	"discokrag": {"name": "DISCO KRAG", "attacks": ["spin", "stomp", "ring", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO GROOVY! When he calls a colour, run to that dance pad!"},
	"stiltkrag": {"name": "STILT KRAG", "attacks": ["stomp", "balls", "charge", "stomp", "ring"], "speed": 2.5, "big": true,
		"hint": "TOO TALL! Bounce on a TRAMPOLINE and land on his head!"},
	"champkrag": {"name": "CHAMP KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.7, "big": true,
		"hint": "TOO TOUGH! Run into a BOMB BALL to kick it at him!"},
	"bouncekrag": {"name": "BOUNCE KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO SQUISHY! Puff an AIR PUMP when he's near it: PSSHHH-BOING!"},
	"popcornkrag": {"name": "POPCORN KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO POPPY! Pop a POPCORN MACHINE when he's near it: POP-POP-POP!"},
	"tacokrag": {"name": "TACO KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO CRUNCHY! Whoosh a HOT SAUCE BOTTLE when he's near it: SIZZLE-WHOOSH!"},
	"foghornkrag": {"name": "FOGHORN KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO FOGGY! Light up a LIGHTHOUSE when he's near it: WHOOOM!"},
	"plungerkrag": {"name": "PLUNGER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO SQUEAKY CLEAN! Ploop a GIANT PLUNGER when he's near it: PLOOP!"},
	"noodlekrag": {"name": "NOODLE KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO TANGLY! Slurp a SPAGHETTI POT when he's near it: SLURP-SPLOOSH!"},
	"burgerkrag": {"name": "BURGER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO GREASY! Sizzle a BURGER GRILL when he's near it: SIZZLE-SIZZLE!"},
	"tikikrag": {"name": "TIKI KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.5, "big": true,
		"hint": "TOO HARD-HEADED! Shake a COCONUT PALM when he's near it: BONK-BONK!"},
	"blossomkrag": {"name": "BLOSSOM KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO PETAL-PROOF! Tickle a SNEEZE FLOWER when he's near it: AH-AH-ACHOO!"},
	"snowballkrag": {"name": "SNOWBALL KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO TOASTY! Fire a SNOWBALL CANNON when he's near it: SPLAT-SPLAT!"},
	"golferkrag": {"name": "GOLFER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO FANCY! Tap a GIANT GOLF BALL when he's near it: FORE!"},
	"stormkrag": {"name": "STORM KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO DRY! Poke a RAIN CLOUD when he's near it: PITTER-PATTER SPLASH!"},
	"sockkrag": {"name": "SOCK KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO STINKY! Spin a WASHING MACHINE when he's near it: SPLOOSH-SPIN!"},
	"chomperkrag": {"name": "CHOMPER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO CHOMPY! Bloop a WARP PIPE when he's near it: BLOOP-WHOOSH!"},
	"megabombkrag": {"name": "MEGA BOMB KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO BOMB-PROOF! Blow-up a BLUE BOMB BARREL when he's near it: KA-BOOM!"},
	"teacherkrag": {"name": "TEACHER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO CLEVER! Ring-ring a SCHOOL BELL when he's near it: RING RING!"},
	"shopkrag": {"name": "SHOPPER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO BUSY SHOPPING! Ching a CASH REGISTER when he's near it: CHA-CHING!"},
	"wafflekrag": {"name": "WAFFLE KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO CRISPY! Toast-pop a TOASTER when he's near it: POP-UP!"},
	"frogkrag": {"name": "FROG KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO SLIPPERY! Ribbit a BIG FROG when he's near it: RIBBIT!"},
	"gumballkrag": {"name": "GUMBALL KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO STRETCHY! Gum-pop a GUMBALL MACHINE when he's near it: POP!"},
	"pilotkrag": {"name": "PILOT KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO HIGH-FLYING! Whirl a PROPELLER when he's near it: WHIRR!"},
	"kittykrag": {"name": "KITTY KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.4, "big": true,
		"hint": "TOO PURRFECT! Tangle a YARN BALL when he's near it: MEOW!"},
	"owlkrag": {"name": "OWL KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.3, "big": true,
		"hint": "TOO SHADOWY! Flicker a FIREFLY JAR when he's near it: GLOW!"},
	"rainbowkrag": {"name": "RAINBOW KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.3, "big": true,
		"hint": "TOO COLORFUL! Gleam a RAINBOW PRISM when he's near it: GLEAM!"},
	"chocokrag": {"name": "CHOCO KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.2, "big": true,
		"hint": "TOO SUGARY! Splosh a CHOCOLATE FOUNTAIN when he's near it: SPLOSH!"},
	"pixelkrag": {"name": "PIXEL KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.3, "big": true,
		"hint": "TOO GLITCHY! Blip a GAME BUTTON when he's near it: BLIP!"},
	"astrokrag": {"name": "ASTRO KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.2, "big": true,
		"hint": "TOO COSMIC! Warp a TELEPORTER PAD when he's near it: WARP!"},
	"subkrag": {"name": "SUB KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.0, "big": true,
		"hint": "TOO SALTY! Ping a SONAR BUOY when he's near it: PING!"},
	"coasterkrag": {"name": "COASTER KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.3, "big": true,
		"hint": "TOO TWIRLY! Spin a SPINNING TEACUP when he's near it: WHEEE!"},
	"magickrag": {"name": "MAGICIAN KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.1, "big": true,
		"hint": "TOO TRICKSY! Tap a MAGIC HAT when he's near it: TA-DA!"},
	"bookkrag": {"name": "BOOKWORM KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.0, "big": true,
		"hint": "TOO CLEVER! Open a POP-UP BOOK when he's near it: POP!"},
	"elfkrag": {"name": "ELF KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.1, "big": true,
		"hint": "TOO JOLLY! Ring a JINGLE BELL when he's near it: JINGLE!"},
	"bearkrag": {"name": "BEAR KRAG", "attacks": ["stomp", "charge", "balls", "spin", "stomp"], "speed": 3.0, "big": true,
		"hint": "TOO GRUMPY! Shine a CAMP LANTERN when he's near it: FLASH!"},
	"speedkrag": {"name": "SPEEDY KRAG", "attacks": ["stomp", "charge", "balls", "spin", "charge"], "speed": 3.4, "big": true,
		"hint": "TOO SPEEDY! Wave a CHECKERED FLAG when he's near it: VROOM!"},
	"robberkrag": {"name": "ROBBER KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO TRICKY! Set off a POLICE SIREN when he's near it: WEE-OO!"},
	"puppykrag": {"name": "PUPPY KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO FLUFFY! Squeak a SQUEAKY BONE when he's near it: SQUEAK!"},
	"unicornkrag": {"name": "UNICORN KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO SPARKLY! Shimmer a MAGIC HORN when he's near it: SHIMMER!"},
	"bakerkrag": {"name": "BAKER KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO CRUSTY! Puff a FLOUR PUFFER when he's near it: POOF!"},
	"squirrelkrag": {"name": "SQUIRREL KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO BUSHY! Pop an ACORN POPPER when he's near it: POP-POP!"},
	"diggerkrag": {"name": "DIGGER KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO HARD-HATTED! Start a JACKHAMMER when he's near it: RAT-A-TAT!"},
	"smokykrag": {"name": "SMOKY KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO SMOKY! Turn on a FIRE HOSE when he's near it: SPLOOSH!"},
	"moviekrag": {"name": "MOVIE KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO FAMOUS! Snap a FLASH CAMERA when he's near it: SAY CHEESE!"},
	"goopkrag": {"name": "GOOP KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO GOOEY! Fire a GOO CANNON when he's near it: BLORP!"},
	"truckkrag": {"name": "TRUCK KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO REVVED UP! Honk an AIR HORN when he's near it: HONK!"},
	"skaterkrag": {"name": "SKATER KRAG", "attacks": ["charge", "spin", "balls", "charge", "stomp"], "speed": 3.2, "big": true,
		"hint": "TOO RAD! Jam a BOOMBOX when he's near it: JAM!"},
	"boltkrag": {"name": "BOLT KRAG", "attacks": ["charge", "stomp", "balls", "spin", "stomp"], "speed": 3.0, "big": true,
		"hint": "TOO METAL! Zap a ZAP COIL when he's near it: ZAP!"},
	"capekrag": {"name": "CAPE KRAG", "attacks": ["charge", "stomp", "balls", "spin", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO SUPER! Flash a HERO BEACON when he's near it: FLASH!"},
	"dragonkrag": {"name": "DRAGON KRAG", "attacks": ["charge", "balls", "stomp", "spin", "balls"], "speed": 3.0, "big": true,
		"hint": "TOO SCALY! Hatch a DRAGON EGG when he's near it: PUFF!"},
	"pharaohkrag": {"name": "PHARAOH KRAG", "attacks": ["stomp", "spin", "balls", "stomp", "charge"], "speed": 3.0, "big": true,
		"hint": "TOO ROYAL! Open a MUMMY JAR when he's near it: WHOOSH!"},
	"pizzakrag": {"name": "PIZZA KRAG", "attacks": ["stomp", "balls", "charge", "stomp", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO CHEESY! Bake a PIZZA OVEN when he's near it: SPLAT!"},
	"zorpkrag": {"name": "ZORP KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO SPACEY! Call a UFO BEAM when he's near it: ZWOOP!"},
	"paintkrag": {"name": "PAINT KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO ARTSY! Tip a PAINT BUCKET when he's near it: SPLASH!"},
	"scoopkrag": {"name": "SCOOP KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO STICKY! Blast a FROST CONE when he's near it: BRRR!"},
	"shroomkrag": {"name": "SHROOM KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO BIG! Puff a SHRINK SHROOM when he's near it: PFFF!"},
	"partykrag": {"name": "PARTY KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO BOUNCY! Pull a PARTY POPPER when he's near it: POP!"},
	"pajamakrag": {"name": "PAJAMA KRAG", "attacks": ["charge", "balls", "stomp", "spin", "balls"], "speed": 2.9, "big": true,
		"hint": "TOO WIDE AWAKE! Wind a MUSIC BOX when he's near it: LA LA LAAA!"},
	"octokrag": {"name": "OCTO KRAG", "attacks": ["balls", "spin", "charge", "balls", "stomp"], "speed": 2.8, "big": true,
		"hint": "TOO SLIPPERY! Touch a GIANT CLAM when he's near it: SNAP!"},
	"lionkrag": {"name": "LION KRAG", "attacks": ["charge", "stomp", "charge", "spin", "balls"], "speed": 3.1, "big": true,
		"hint": "TOO WILD! Bang a JUNGLE DRUM when he's near it: BOOM BOOM!"},
	"wizkrag": {"name": "WIZARD KRAG", "attacks": ["charge", "balls", "spin", "balls", "stomp"], "speed": 2.7, "big": true,
		"hint": "TOO MAGICAL! Zap a MAGIC ORB when he's near it: RIBBIT!"},
	"farmkrag": {"name": "FARMER KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.8, "big": true,
		"hint": "TOO MUDDY! Turn on a SPRINKLER when he's near it: SPLOOSH!"},
	"junkkrag": {"name": "JUNK KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO RUSTY! Switch on a BIG MAGNET when he's near it: CLANG!"},
	"balloonkrag": {"name": "BALLOON KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 2.5, "big": true,
		"hint": "TOO FLOATY! Touch a BIG FAN when he's in front of it: WHOOSH!"},
	"ninjakrag": {"name": "NINJA KRAG", "attacks": ["charge", "spin", "balls", "charge", "stomp"], "speed": 3.0, "big": true,
		"hint": "TOO SNEAKY! Ring a GONG when he's near it: BONG!"},
	"gigglekrag": {"name": "GIGGLE KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO SILLY! Touch a PUNCH BOX when he's in front of it: POW!"},
	"muckykrag": {"name": "MUCKY KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO MUDDY! Touch a BUBBLE BLOWER when he's in front of it: SQUEAKY CLEAN!"},
	"teeterkrag": {"name": "TEETER KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO STRONG! Jump on the high end of a SEESAW when he's in front of it: KA-BONK!"},
	"dominokrag": {"name": "DOMINO KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO STURDY! Touch the first DOMINO of a row when he's in the middle: TIMBER!"},
	"hockeykrag": {"name": "HOCKEY KRAG", "attacks": ["stomp", "charge", "balls", "stomp", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO PADDED! Run into a PUCK so it slides into him: BONK!"},
	"pinballkrag": {"name": "PINBALL KRAG", "attacks": ["charge", "spin", "charge", "stomp", "charge"], "speed": 2.8, "big": true,
		"hint": "TOO BOUNCY! Get a BUMPER between you and him when he charges: BOING!"},
	"knightkrag": {"name": "KNIGHT KRAG", "attacks": ["charge", "spin", "stomp", "charge", "balls"], "speed": 2.6, "big": true,
		"hint": "TOO SHINY! Fire a CATAPULT when he's on the red X: CLONK!"},
	"steamkrag": {"name": "STEAM KRAG", "attacks": ["charge", "stomp", "charge", "balls", "spin"], "speed": 2.6, "big": true,
		"hint": "TOO HEAVY! Pull a TRAIN LEVER when he's on its track: CHOO CHOO!"},
	"blazekrag": {"name": "BLAZE KRAG", "attacks": ["charge", "balls", "stomp", "charge", "spin"], "speed": 2.7, "big": true,
		"hint": "TOO HOT! Get him onto a GEYSER when it goes up: SOAKED!"},
	"rocketkrag": {"name": "ROCKET KRAG", "attacks": ["stomp", "charge", "stomp", "balls", "spin"], "speed": 2.8, "big": true,
		"hint": "TOO JUMPY! Light a FIRECRACKER BOX and get him next to it: BANG!"},
	"clockkrag": {"name": "CLOCK KRAG", "attacks": ["balls", "charge", "stomp", "balls", "spin"], "speed": 2.6, "big": true,
		"hint": "He DODGES every hit! Touch a STOP CLOCK to freeze time!"},
	"buzzkrag": {"name": "BUZZ KRAG", "attacks": ["charge", "balls", "charge", "stomp", "spin"], "speed": 3.2, "big": true,
		"hint": "TOO FAST! Lead him into a HONEY PUDDLE and he's stuck!"},
	"robokrag": {"name": "ROBO KRAG", "attacks": ["charge", "stomp", "balls", "charge", "spin"], "speed": 2.7, "big": true,
		"hint": "STEEL! Get him near a GIANT MAGNET and touch its BUTTON!"},
	"banditkrag": {"name": "BANDIT KRAG", "attacks": ["charge", "balls", "stomp", "charge", "spin"], "speed": 3.0, "big": true,
		"hint": "TOO QUICK! Get him near a TNT barrel and touch its PLUNGER!"},
	"drykrag": {"name": "DRY KRAG", "attacks": ["bluefire", "bones", "stomp"], "speed": 2.0, "big": true, "rebuild": true,
		"hint": "A skeleton King Krag! He might not stay down..."},
}

## The castle boss of each world. Meadow is Krag Jr. the first time and Tiny Krag after.
const BY_WORLD := {"meadow": "kragjr", "frost": "zippo", "dunes": "rocko", "swamp": "drykragjr", "moon": "maestro",
	"lava": "drykrag", "candy": "glamma", "beach": "bruto", "jungle": "specs", "cloud": "kingkrag",
	"toys": "toykrag", "crystal": "crystalkrag", "wonder": "wonderkrag",
	"bombs": "boomkrag", "fort": "stonekrag", "volcano": "bullkrag", "giant": "titankrag", "city": "shadowkrag", "pirate": "captainkrag", "dino": "rexkrag", "spooky": "spookkrag", "disco": "discokrag", "circus": "stiltkrag", "sports": "champkrag", "west": "banditkrag", "factory": "robokrag", "hive": "buzzkrag", "clock": "clockkrag", "festival": "rocketkrag", "splash": "blazekrag", "train": "steamkrag", "knight": "knightkrag", "pinball": "pinballkrag", "rink": "hockeykrag", "games": "dominokrag", "playground": "teeterkrag", "bath": "muckykrag", "funhouse": "gigglekrag", "ninja": "ninjakrag", "windy": "balloonkrag", "junk": "junkkrag", "farm": "farmkrag", "wizard": "wizkrag", "safari": "lionkrag", "reef": "octokrag", "dream": "pajamakrag", "party": "partykrag", "shroom": "shroomkrag", "icecream": "scoopkrag", "artpark": "paintkrag", "alien": "zorpkrag", "pizza": "pizzakrag", "pyramid": "pharaohkrag", "dragon": "dragonkrag", "herocity": "capekrag", "robolab": "boltkrag", "skatepark": "skaterkrag", "trucks": "truckkrag", "gooey": "goopkrag", "studio": "moviekrag", "firestation": "smokykrag", "construction": "diggerkrag", "treehouse": "squirrelkrag", "bakery": "bakerkrag", "unicorn": "unicornkrag", "puppy": "puppykrag", "police": "robberkrag", "raceway": "speedkrag", "campsite": "bearkrag", "northpole": "elfkrag", "library": "bookkrag", "magicshow": "magickrag", "themepark": "coasterkrag", "subbay": "subkrag", "spacestation": "astrokrag", "pixelpark": "pixelkrag", "chocofactory": "chocokrag", "rainbowhills": "rainbowkrag", "nightforest": "owlkrag", "kittytown": "kittykrag", "airport": "pilotkrag", "gumland": "gumballkrag", "frogpond": "frogkrag", "breakfast": "wafflekrag", "market": "shopkrag", "school": "teacherkrag", "bombfactory": "megabombkrag", "pipeland": "chomperkrag", "laundry": "sockkrag", "rainyday": "stormkrag", "minigolf": "golferkrag", "snowfort": "snowballkrag", "pollenpark": "blossomkrag", "tiki": "tikikrag", "diner": "burgerkrag", "noodle": "noodlekrag", "potty": "plungerkrag", "lighthouse": "foghornkrag", "taco": "tacokrag", "popcornpalace": "popcornkrag", "bouncycastle": "bouncekrag"}
const KRAGLINGS := ["zippo", "rocko", "maestro", "glamma", "bruto", "specs", "tiny"]


static func is_boss(kind: String) -> bool:
	return INFO.has(kind)


static func flies(kind: String) -> bool:
	return INFO.has(kind) and INFO[kind].get("fly", false)


static func name_of(kind: String) -> String:
	return INFO[kind].name if INFO.has(kind) else "KRAG JR."


static func for_world(world: String, times_cleared := 0) -> String:
	if world == "meadow" and times_cleared > 0:
		return "tiny"
	return BY_WORLD.get(world, "kragjr")


## How many times this save file has cleared a world (0 for tests / no file).
static func cleared_in_save(slot: int, world: String) -> int:
	if slot <= 0:
		return 0
	var d := Saves.read(slot)
	return int(d.get("cleared_w", {}).get(world, 0))
