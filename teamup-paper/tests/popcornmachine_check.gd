extends SceneTree
## The POPCORN MACHINE at home: pop it for coins (popcornmachine.gd `home_spot`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/popcornmachine_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_popcornmachine"
	for ext in ["", ".bak", ".tmp", ".prev"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func ready_in(state: String) -> bool:
	g = Boot.current
	return is_instance_valid(g) and g.is_inside_tree() and g.state == state


func _process(_dt: float) -> bool:
	f += 1
	if f > 4000:
		print("TEST FAILED: timed out (step %d)" % step)
		quit(1)
		return true
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("fire")
				step = 1
		1:
			if ready_in("home"):
				var hg: PopcornMachines = g.home_poppity
				check(hg != null and hg.list.size() == 1 and hg.home_fun, "the home has its POPCORN MACHINE")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var b: Dictionary = hg.list[0]
				var p0: Vector3 = b.pos
				for a: Vector3 in [p0, p0 + Vector3(2, 0, 0), p0 + Vector3(-2, 0, 0), p0 + Vector3(0, 0, 2), p0 + Vector3(0, 0, -2)]:
					check(Bunny._free(g.level, a), "the popcorn machine stands on free ground")
				check(p0.distance_to(g.home_cannon.spot) > 5.0 and p0.distance_to(g.sky_train.spot) > 5.0, "... away from the cannon and the SKY TRAIN")
				for bp: Dictionary in g.home_bumpers.list:
					check(p0.distance_to(bp.pos) > 4.0, "... away from the BUMPER PARK")
				for c: Dictionary in g.home_pucks.list:
					check(p0.distance_to(c.home) > 4.0, "... away from the PUCK POND")
				for r: Dictionary in g.home_dominoes.rows:
					for k in int(r.n):
						check(p0.distance_to(g.home_dominoes.at(r, k)) > 3.5, "... away from the DOMINO RUN")
				for s: Dictionary in g.home_seesaws.saws:
					check(p0.distance_to(s.pos) > 4.0 and p0.distance_to(g.home_seesaws.landing(s)) > 4.0, "... away from the SEESAW TOSS")
				for bb: Dictionary in g.home_bubbler.list:
					check(p0.distance_to(bb.pos) > 4.0 and p0.distance_to(bb.pos + bb.dir * 5.0) > 3.5, "... away from the BUBBLE POP")
				for pb: Dictionary in g.home_puncher.list:
					for k in 8:
						check(p0.distance_to(pb.pos + pb.dir * float(k)) > 3.5, "... and away from the PUNCH BAG")
				check(p0.distance_to(g.home_gong.list[0].pos) > 6.0, "... away from the LUCKY GONG")
				for fb: Dictionary in g.home_fan.list:
					for k in 12:
						check(p0.distance_to(fb.pos + fb.dir * float(k)) > 3.5, "... away from the KITE FAN")
				check(p0.distance_to(g.home_magnet.list[0].pos) > 6.0, "... away from the COIN MAGNET")
				check(p0.distance_to(g.home_sprinkler.list[0].pos) > 6.0, "... away from the FLOWER SPRINKLER")
				check(p0.distance_to(g.home_orb.list[0].pos) > 6.0, "... away from the WISHING ORB")
				check(p0.distance_to(g.home_drum.list[0].pos) > 6.0, "... away from the BONGO DRUMS")
				check(p0.distance_to(g.home_clam.list[0].pos) > 6.0, "... away from the PEARL CLAM")
				check(p0.distance_to(g.home_lull.list[0].pos) > 6.0, "... away from the DREAM BOX")
				check(p0.distance_to(g.home_popper.list[0].pos) > 6.0, "... away from the PARTY CAKE")
				check(p0.distance_to(g.home_shroom.list[0].pos) > 6.0, "... away from the SHROOM PATCH")
				check(p0.distance_to(g.home_cone.list[0].pos) > 6.0, "... away from the SUNDAE STAND")
				check(p0.distance_to(g.home_bucket.list[0].pos) > 6.0, "... away from the PAINT EASEL")
				check(p0.distance_to(g.home_ufo.list[0].pos) > 6.0, "... away from the UFO PAD")
				check(p0.distance_to(g.home_oven.list[0].pos) > 6.0, "... away from the PIZZA OVEN")
				check(p0.distance_to(g.home_jar.list[0].pos) > 6.0, "... away from the MUMMY JAR")
				check(p0.distance_to(g.home_egg.list[0].pos) > 6.0, "... away from the DRAGON EGG")
				check(p0.distance_to(g.home_beacon.list[0].pos) > 6.0, "... away from the HERO BEACON")
				check(p0.distance_to(g.home_coil.list[0].pos) > 6.0, "... away from the ZAP COIL")
				check(p0.distance_to(g.home_boombox.list[0].pos) > 6.0, "... away from the BOOMBOX")
				check(p0.distance_to(g.home_horn.list[0].pos) > 6.0, "... away from the AIR HORN")
				check(p0.distance_to(g.home_goo.list[0].pos) > 6.0, "... away from the GOO CANNON")
				check(p0.distance_to(g.home_flash.list[0].pos) > 6.0, "... away from the FLASH CAMERA")
				check(p0.distance_to(g.home_hose.list[0].pos) > 6.0, "... away from the FIRE HOSE")
				check(p0.distance_to(g.home_jack.list[0].pos) > 6.0, "... away from the JACKHAMMER")
				check(p0.distance_to(g.home_nut.list[0].pos) > 6.0, "... away from the ACORN POPPER")
				check(p0.distance_to(g.home_flour.list[0].pos) > 6.0, "... away from the FLOUR PUFFER")
				check(p0.distance_to(g.home_glim.list[0].pos) > 6.0, "... away from the MAGIC HORN")
				check(p0.distance_to(g.home_pup.list[0].pos) > 6.0, "... away from the SQUEAKY BONE")
				check(p0.distance_to(g.home_cop.list[0].pos) > 6.0, "... away from the POLICE SIREN")
				check(p0.distance_to(g.home_zoom.list[0].pos) > 6.0, "... away from the CHECKERED FLAG")
				check(p0.distance_to(g.home_camp.list[0].pos) > 6.0, "... away from the CAMP LANTERN")
				check(p0.distance_to(g.home_bell.list[0].pos) > 6.0, "... away from the JINGLE BELL")
				check(p0.distance_to(g.home_book.list[0].pos) > 6.0, "... away from the POP-UP BOOK")
				check(p0.distance_to(g.home_hat.list[0].pos) > 6.0, "... away from the MAGIC HAT")
				check(p0.distance_to(g.home_cup.list[0].pos) > 6.0, "... away from the SPINNING TEACUP")
				check(p0.distance_to(g.home_sonar.list[0].pos) > 6.0, "... away from the SONAR BUOY")
				check(p0.distance_to(g.home_tele.list[0].pos) > 6.0, "... away from the TELEPORTER PAD")
				check(p0.distance_to(g.home_btn.list[0].pos) > 6.0, "... away from the GAME BUTTON")
				check(p0.distance_to(g.home_choc.list[0].pos) > 6.0, "... away from the CHOCOLATE FOUNTAIN")
				check(p0.distance_to(g.home_prism.list[0].pos) > 6.0, "... away from the RAINBOW PRISM")
				check(p0.distance_to(g.home_ffly.list[0].pos) > 6.0, "... away from the FIREFLY JAR")
				check(p0.distance_to(g.home_yarn.list[0].pos) > 6.0, "... away from the YARN BALL")
				check(p0.distance_to(g.home_prop.list[0].pos) > 6.0, "... away from the PROPELLER")
				check(p0.distance_to(g.home_gum.list[0].pos) > 6.0, "... away from the GUMBALL MACHINE")
				check(p0.distance_to(g.home_frog.list[0].pos) > 6.0, "... away from the BIG FROG")
				check(p0.distance_to(g.home_toast.list[0].pos) > 6.0, "... away from the TOASTER")
				check(p0.distance_to(g.home_till.list[0].pos) > 6.0, "... away from the CASH REGISTER")
				check(p0.distance_to(g.home_school.list[0].pos) > 6.0, "... away from the SCHOOL BELL")
				check(p0.distance_to(g.home_kaboom.list[0].pos) > 6.0, "... away from the BLUE BOMB BARREL")
				check(p0.distance_to(g.home_warp.list[0].pos) > 6.0, "... away from the WARP PIPE")
				check(p0.distance_to(g.home_wash.list[0].pos) > 6.0, "... away from the WASHING MACHINE")
				check(p0.distance_to(g.home_drizzle.list[0].pos) > 6.0, "... away from the RAIN CLOUD")
				check(p0.distance_to(g.home_fore.list[0].pos) > 6.0, "... away from the GIANT GOLF BALL")
				check(p0.distance_to(g.home_splat.list[0].pos) > 6.0, "... away from the SNOWBALL CANNON")
				check(p0.distance_to(g.home_achoo.list[0].pos) > 6.0, "... away from the SNEEZE FLOWER")
				check(p0.distance_to(g.home_coconut.list[0].pos) > 6.0, "... away from the COCONUT PALM")
				check(p0.distance_to(g.home_sizzle.list[0].pos) > 6.0, "... away from the BURGER GRILL")
				check(p0.distance_to(g.home_noodly.list[0].pos) > 6.0, "... away from the SPAGHETTI POT")
				check(p0.distance_to(g.home_ploop.list[0].pos) > 6.0, "... away from the GIANT PLUNGER")
				check(p0.distance_to(g.home_lumo.list[0].pos) > 6.0, "... away from the LIGHTHOUSE")
				check(p0.distance_to(g.home_spicy.list[0].pos) > 6.0, "... and away from the HOT SAUCE BOTTLE")
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(p0.distance_to(op) > 6.0, "not on top of another game (%.1f)" % p0.distance_to(op))
				check(p0.distance_to(L.position) < 80.0, "not far from the house (%.1f)" % p0.distance_to(L.position))
				L.position = p0 + Vector3(7, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hg.step(1.0 / 60)
				check(hg.kernelbursts == 0, "nothing happens by itself")
				var coins0: int = g.coins
				L.position = p0 + Vector3(0.5, 0.05, 0)
				hg.step(1.0 / 60)
				check(hg.kernelbursts == 1 and g.coins == coins0 + PopcornMachines.HOME_PAY, "touch it: POP-POP-POP! The popcorn machine pays %d coins (%d)" % [PopcornMachines.HOME_PAY, g.coins - coins0])
				L.position = p0 + Vector3(7, 0.05, 0)
				var all_n: int = int((PopcornMachines.RING / PopcornMachines.SPEED + PopcornMachines.COOL) * 60) + 10
				for r in PopcornMachines.HOME_MAX + 1:
					for i in all_n:
						hg.step(1.0 / 60)
					check(hg.kernelburst(b), "it pops again")
				check(hg.kernelbursts == PopcornMachines.HOME_MAX + 2, "it works every time (%d)" % hg.kernelbursts)
				check(g.coins == coins0 + PopcornMachines.HOME_PAY * PopcornMachines.HOME_MAX, "only the first %d pay (%d)" % [PopcornMachines.HOME_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
