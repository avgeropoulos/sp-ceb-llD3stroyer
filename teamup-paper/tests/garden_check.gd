extends SceneTree
## The GARDEN at home: the fenced patch is built with 8 soil plots, walking in through the
## gate opens it, seeds cost coins, plants grow with the clock (twice as fast when watered),
## ripe ones are picked for coins (STAR FRUIT fills your hearts), you can see the plants on
## the plots, and it's all saved.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/garden_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	OpenPlay.select_enabled = false
	Saves.prefix = "user://test_garden"
	for ext in ["", ".bak", ".tmp", ".prev"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]


func ready_in(state: String) -> bool:
	g = Boot.current
	return is_instance_valid(g) and g.is_inside_tree() and g.state == state


func _process(_dt: float) -> bool:
	f += 1
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("grass")
				step = 1
		1:
			if ready_in("home"):
				var h = g.home
				Garden.now_override = 1000.0
				check(h.garden_at != Vector3.ZERO, "the garden should be built")
				for i in Garden.PLOTS:
					var c := Garden.plot_cell(i)
					check(g.level.get_cell(c.x, c.y, c.z) == Level.DIRT and g.level.locked.has(c), "plot %d is soil" % i)
					check(g.level.get_cell(c.x, c.y + 1, c.z) == Level.AIR, "nothing stands on plot %d" % i)
				var gate := Vector3i(floori(h.garden_at.x), int(h.garden_at.y), floori(h.garden_at.z) - 1)
				check(g.level.get_cell(gate.x, gate.y, gate.z) == Level.AIR, "the gate is open")
				check(g.level.get_cell(gate.x + 4, gate.y, gate.z) == Level.PLANKS, "a fence either side of it")
				g.play_t = 5.0
				g.leader().position = h.garden_door()
				g._step_home(1.0 / 60)
				check(g.state == "home", "outside the gate nothing opens")
				g.leader().position = h.garden_at + Vector3(0, 0.02, 0)
				g._step_home(1.0 / 60)
				check(g.state == "garden", "walking in opens the GARDEN (state %s)" % g.state)
				# seeds cost coins
				g.coins = 4
				check(not Garden.plant(g, 0, "carrot") and Garden.growth(g, 0) < 0, "4 coins: no carrot seed")
				g.coins = 1000
				check(Garden.plant(g, 0, "carrot") and g.coins == 995, "a carrot seed costs 5")
				check(not Garden.plant(g, 0, "tomato"), "a plot holds one plant")
				check(is_equal_approx(Garden.growth(g, 0), 0.0) and Garden.seconds_left(g, 0) == 90, "just planted: 90 s to go")
				check(Garden.harvest(g, 0) == 0, "not ripe: nothing to pick")
				Garden.now_override = 1045.0
				check(is_equal_approx(Garden.growth(g, 0), 0.5), "half grown after 45 s")
				# water: what's grown is kept, the rest takes half as long
				check(Garden.water(g, 0) and not Garden.water(g, 0), "watered once")
				check(is_equal_approx(Garden.growth(g, 0), 0.5) and Garden.seconds_left(g, 0) == 23, "then 23 s to go, not 45 (%d)" % Garden.seconds_left(g, 0))
				Garden.now_override = 1068.0
				check(Garden.growth(g, 0) >= 1.0 and Garden.ripe_count(g) == 1, "ripe")
				var c0: int = g.coins
				check(Garden.harvest(g, 0) == 20 and g.coins == c0 + 20 and Garden.growth(g, 0) < 0, "picked for 20 coins, the plot is empty again")
				# star fruit heals
				check(Garden.plant(g, 3, "star"), "a star fruit seed")
				g.hearts = 1
				Garden.now_override += 2700.0
				check(Garden.harvest(g, 3) == 500 and g.hearts == g.max_hearts(), "STAR FRUIT: 500 coins and full hearts")
				check(g.garden_picked == 2, "it counts what you pick")
				# the workshop's WATERING CAN waters a seed the moment it's planted
				g.gear["can"] = 1
				check(Garden.plant(g, 7, "carrot") and g.garden[7].wet and not Garden.water(g, 7), "the WATERING CAN waters new seeds")
				g.gear.erase("can")
				g.garden[7] = {}
				# every crop grows and can be drawn, small to ripe
				for k in Garden.CROPS.size():
					check(Garden.plant(g, k, Garden.CROPS[k].id), "plant %s" % Garden.CROPS[k].id)
				check(Garden.water_all(g) == 5 and Garden.water_all(g) == 0, "WATER ALL waters each once")
				Garden.now_override += 200.0   # carrot and tomato ripe, the others on their way
				check(Garden.ripe_count(g) == 2, "two are ripe after a few minutes (%d)" % Garden.ripe_count(g))
				h.garden_t = 0.0
				h.garden_step(g, 0.1)
				var shown := 0
				for n in h.garden_nodes:
					if n != null and is_instance_valid(n):
						shown += 1
				check(shown == 5, "the 5 plants stand on their plots (%d)" % shown)
				g.hud.queue_redraw()
				step = 2
		2:
			# taps: a ripe plot is picked, a seed plants in the chosen empty plot, BACK leaves
			var e := InputEventScreenTouch.new()
			e.pressed = true
			var c0: int = g.coins
			e.position = Garden.rect(g.hud, 0).get_center()
			g.hud._input(e)
			check(g.coins == c0 + 20 and Garden.growth(g, 0) < 0, "a tap picks the ripe carrot")
			e.position = Garden.rect(g.hud, 6).get_center()
			g.hud._input(e)
			check(g.garden_sel == 6, "a tap chooses an empty plot")
			e.position = Garden.seed_rect(g.hud, 3).get_center()
			g.hud._input(e)
			check(str(g.garden[6].get("crop", "")) == "pumpkin", "a tap on a seed plants it there")
			e.position = Garden.water_rect(g.hud).get_center()
			g.hud._input(e)
			check(g.garden[6].wet, "WATER ALL waters the new one")
			e.position = Garden.back_rect().get_center()
			g.hud._input(e)
			check(g.state == "home", "BACK leaves the garden")
			check(g.leader().position.distance_to(g.home.garden_door()) < 0.5, "you stand outside the gate")
			var d := Saves.read(1)
			check(d.get("garden", []).size() == Garden.PLOTS and str(d.garden[6].get("crop", "")) == "pumpkin", "the garden is saved")
			g.garden = []
			d["garden"][1] = {"crop": "nonsense", "at": 5}
			g._apply_save(d)
			check(str(g.garden[6].crop) == "pumpkin" and g.garden[6].wet and g.garden[1].is_empty() and g.garden_picked == 3, "and loaded again (junk dropped)")
			g._step_home(1.0 / 60)
			check(g.state == "home", "you're not pulled straight back in")
			Garden.now_override = -1.0
			step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	if f > 60 * 60:
		print("TEST FAILED: timed out at step %d" % step)
		quit(1)
		return true
	return false
