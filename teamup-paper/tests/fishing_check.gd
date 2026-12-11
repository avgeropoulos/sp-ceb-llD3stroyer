extends SceneTree
## FISHING at the home lake: the dock is built over the water, walking to its end starts
## fishing, tapping too soon scares the fish, a bite + taps lands it, the fish pays coins
## (double the first time), every kind can be caught and drawn, the FISH BOOK opens, the
## MASTER FISHER prize is paid once, and it's all saved.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/fishing_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	OpenPlay.select_enabled = false
	Saves.prefix = "user://test_fishing"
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
				g.choose_partner("water")
				step = 1
		1:
			if ready_in("home"):
				var h = g.home
				var d: Vector3 = h.dock_at
				check(d != Vector3.ZERO, "the dock should be built")
				var c := Vector3i(floori(d.x), int(d.y) - 1, floori(d.z))
				check(g.level.get_cell(c.x, c.y, c.z) == Level.PLANKS and g.level.locked.has(c), "planks under your feet at the end of the dock")
				check(g.level.get_cell(c.x - 1, c.y - 1, c.z) == Level.WATER, "the end of the dock is over the water")
				check(Vector2(d.x - g.level.lake.x, d.z - g.level.lake.z).length() < 8.0, "out over the lake")
				g.play_t = 5.0
				g.leader().position = h.dock_back()
				g._step_home(1.0 / 60)
				check(g.state == "home", "standing back on the dock doesn't start fishing")
				g.leader().position = d + Vector3(0, 0.02, 0)
				g._step_home(1.0 / 60)
				check(g.state == "fishing", "the end of the dock starts fishing (state %s)" % g.state)
				check(g.fishing.phase == "wait", "the bobber is out")
				# too soon
				g.fishing.t = 0.5
				Fishing.advance(g, 0.0, true)
				check(g.fishing.phase == "wait" and g.fishing.msg.begins_with("TOO SOON"), "tapping before the bite scares it off")
				# a bite that nobody taps gets away
				g.fishing.t = g.fishing.wait
				Fishing.advance(g, 0.016, false)
				check(g.fishing.phase == "bite" and not g.fishing.fish.is_empty(), "then a fish bites")
				g.fishing.t = Fishing.BITE_TIME + 0.1
				Fishing.advance(g, 0.016, false)
				check(g.fishing.phase == "wait", "too slow: it got away")
				# bite, tap, reel
				g.fishing.t = g.fishing.wait
				Fishing.advance(g, 0.016, false)
				var fish: Dictionary = g.fishing.fish
				var coins0: int = g.coins
				Fishing.advance(g, 0.016, true)
				check(g.fishing.phase == "reel", "a tap hooks it")
				for i in 40:
					if g.fishing.phase == "reel":
						Fishing.advance(g, 0.016, true)
				check(g.fishing.phase == "caught", "tapping reels it in")
				check(int(g.fish.get(fish.id, 0)) == 1, "it's in the FISH BOOK")
				check(g.coins == coins0 + 2 * int(fish.coins), "a NEW fish pays double (%d -> %d)" % [coins0, g.coins])
				g.hud.queue_redraw()
				step = 2
		2:
			# a reel nobody taps: the fish pulls free
			Fishing._cast(g)
			g.fishing.t = g.fishing.wait
			Fishing.advance(g, 0.016, false)
			Fishing.advance(g, 0.016, true)
			for i in 60 * 20:
				if g.fishing.phase == "reel":
					g.fishing.t += 0.016
					Fishing.advance(g, 0.016, false)
			check(g.fishing.phase == "wait", "a fish nobody reels pulls free")
			# only GLOW FISH is a night fish, and it never bites by day
			for i in 400:
				check(not Fishing.pick(g, i / 400.0, false).get("night", false), "no night fish by day")
			var seen := {}
			for i in 4000:
				seen[Fishing.pick(g, i / 4000.0, true).id] = true
			check(seen.size() == Fishing.FISH.size(), "every kind can bite at night (%d of %d)" % [seen.size(), Fishing.FISH.size()])
			# the workshop's FISHING ROD makes rare fish (weight < 9) bite more often
			var rare := [0, 0]
			for lv in 2:
				g.gear["rod"] = lv * 2
				for i in 2000:
					if Fishing.pick(g, i / 2000.0, false).w < 9:
						rare[lv] += 1
			g.gear.erase("rod")
			check(rare[1] > rare[0] * 1.3, "a better rod, more rare fish (%d then %d)" % [rare[0], rare[1]])
			# land every kind: ores from the chest, the master prize once
			var gold0: int = g.ores.gold
			var got_master := 0
			for it in Fishing.FISH:
				Fishing.land(g, it)
				if g.fishing.master:
					got_master += 1
			check(Fishing.kinds_caught(g) == Fishing.FISH.size(), "all kinds caught")
			check(got_master == 1 and int(g.fish.get("_master", 0)) == 1, "MASTER FISHER is paid once")
			check(g.ores.gold == gold0 + 3, "the chest and the gold fish give gold (%d)" % (g.ores.gold - gold0))
			var c0: int = g.coins
			Fishing.land(g, Fishing.FISH[0])
			check(g.coins == c0 + int(Fishing.FISH[0].coins) and not g.fishing.master, "a fish you've had before pays its plain price")
			g.hud.queue_redraw()
			step = 3
		3:
			# the book opens with a tap on its button and closes with any tap; BACK leaves
			Fishing._cast(g)
			var e := InputEventScreenTouch.new()
			e.pressed = true
			e.position = Fishing.book_rect(g.hud).get_center()
			g.hud._input(e)
			check(g.fishing.phase == "book", "FISH BOOK opens")
			g.hud.queue_redraw()
			step = 4
		4:
			var e := InputEventScreenTouch.new()
			e.pressed = true
			e.position = Vector2(400, 400)
			g.hud._input(e)
			check(g.fishing.phase == "wait", "a tap closes the book")
			e.position = Fishing.back_rect().get_center()
			g.hud._input(e)
			check(g.state == "home", "BACK stops fishing")
			check(g.leader().position.distance_to(g.home.dock_back()) < 0.5, "you stand back on the dock")
			var d := Saves.read(1)
			# (the first fish above is random, so KING may have been caught twice: compare with the game's own count)
			check(int(d.get("fish", {}).get("king", 0)) >= 1 and int(d.get("fish", {}).get("king", 0)) == int(g.fish.get("king", 0)), "the fish are saved with the file")
			g.fish = {}
			d["fish"]["nonsense"] = 5
			g._apply_save(d)
			check(Fishing.kinds_caught(g) == Fishing.FISH.size() and not g.fish.has("nonsense"), "and loaded again")
			g._step_home(1.0 / 60)
			check(g.state == "home", "you're not pulled straight back into fishing")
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
