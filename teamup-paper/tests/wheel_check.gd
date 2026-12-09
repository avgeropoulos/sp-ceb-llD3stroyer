extends SceneTree
## The PRIZE WHEEL at home (wheel.gd): the first spin is free, the next ones cost coins, it
## stops on the slice it picked and gives that prize, and you have to step away to spin again.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/wheel_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_wheel"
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


func run(w: PrizeWheel, n: int) -> void:
	for i in n:
		w.step(1.0 / 60)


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
				g.process_mode = Node.PROCESS_MODE_DISABLED
				var w: PrizeWheel = g.wheel
				check(w != null and is_instance_valid(w), "the PRIZE WHEEL stands at home")
				var lv: Level = g.level
				check(Bunny._free(lv, w.pos), "it stands on free ground")
				for o: Vector3 in [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv)]:
					check(w.pos.distance_to(o) >= 6.0, "... clear of the other things at home")
				check(w.pos.distance_to(g.leader().position) > PrizeWheel.TOUCH + 2.0, "... not right at the start")
				var total := 0
				for s in PrizeWheel.SLICES:
					total += int(s.w)
				check(PrizeWheel.SLICES.size() == 8 and int(PrizeWheel.SLICES[7].w) * 10 < total, "8 slices, the JACKPOT is rare")
				var seen := {}
				for i in 400:
					seen[w.pick_slice()] = true
				check(seen.size() == 8, "every slice can come up (%d)" % seen.size())
				# far away: nothing happens
				var L = g.leader()
				g.coins = 0
				run(w, 30)
				check(not w.spinning and w.spins == 0, "it doesn't spin by itself")
				# walk up: a FREE spin
				L.position = w.pos + Vector3(0.8, 0, 0.8)
				run(w, 2)
				check(w.spinning and w.spins == 1 and g.coins == 0, "walking up spins it, the first time for free")
				w.last = 2   # 25 COINS
				w.to_a = TAU * 4.0 + PrizeWheel.slice_angle(2)
				run(w, int(PrizeWheel.SPIN_TIME * 60) + 3)
				check(not w.spinning and g.coins == 25, "it stops and gives the prize (%d coins)" % g.coins)
				check(absf(angle_difference(w.disc.rotation.z, PrizeWheel.slice_angle(2))) < 0.01, "... with that slice at the top")
				# still standing there: no second spin
				run(w, 120)
				check(w.spins == 1, "standing there doesn't spin it again")
				# step away, come back: this one costs coins
				L.position = w.pos + Vector3(6, 0, 0)
				run(w, 3)
				L.position = w.pos + Vector3(0.8, 0, 0.8)
				run(w, 2)
				check(w.spinning and w.spins == 2 and g.coins == 25 - PrizeWheel.COST, "the next spin costs %d coins (%d left)" % [PrizeWheel.COST, g.coins])
				run(w, int(PrizeWheel.SPIN_TIME * 60) + 3)
				check(not w.spinning and w.last >= 0, "it stops again")
				# every prize
				g.coins = 100
				g.hearts = 1
				w.spin(3)
				run(w, int(PrizeWheel.SPIN_TIME * 60) + 3)
				check(g.hearts == g.max_hearts(), "HEARTS fills your hearts")
				var c0: int = g.coins
				w.spin(3)
				run(w, int(PrizeWheel.SPIN_TIME * 60) + 3)
				check(g.coins == c0 - PrizeWheel.COST + 15, "full hearts: coins instead")
				var gems0: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				w.spin(5)
				run(w, int(PrizeWheel.SPIN_TIME * 60) + 3)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems0 + 2, "2 GEMS gives two gems")
				c0 = g.coins
				var d0: int = int(g.ores.diamond)
				w.spin(7)
				run(w, int(PrizeWheel.SPIN_TIME * 60) + 3)
				check(g.coins == c0 - PrizeWheel.COST + 100 and int(g.ores.diamond) == d0 + 1, "JACKPOT: 100 coins and a diamond")
				# LUCKY TICKET (workshop): more free spins per visit
				g.gear["ticket"] = 2
				var w2 := PrizeWheel.new()
				lv.add_child(w2)
				w2.setup(g, lv)
				check(w2.free_left == 3 and w.free_left == 0, "the LUCKY TICKET gives 2 more free spins a visit")
				g.coins = 0
				check(w2.spin(0) and g.coins == 0 and w2.free_left == 2, "... and they cost nothing")
				w2.queue_free()
				g.gear.erase("ticket")
				# no coins: no spin
				g.coins = PrizeWheel.COST - 1
				check(not w.spin() and not w.spinning and g.coins == PrizeWheel.COST - 1, "no coins, no spin")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
