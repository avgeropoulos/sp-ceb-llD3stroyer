extends SceneTree
## BOP THE KRAGS at home (bop.gd): step on the star button, then run into the KRAG JR heads
## that pop out of the barrels (a point and coins each), but not the blue bombs.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/bop_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_bop"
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


func run(a: BopGame, n: int) -> void:
	for i in n:
		a.step(1.0 / 60)


## No new ones pop up by themselves while the test places them.
func hold(a: BopGame) -> void:
	a.next_t = 999.0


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
				var a: BopGame = g.bop
				check(a != null and is_instance_valid(a), "BOP THE KRAGS is at home")
				var lv: Level = g.level
				var al: BombAlley = g.alley
				var gk: GoalKick = g.goal_kick
				var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv), PrizeWheel.spot(lv), al.pos, al.pos + al.dir * BombAlley.LANE, gk.pos, gk.pos + gk.dir * GoalKick.DIST]
				others.append(HomeBase.PAD)
				for sg in lv.signs:
					others.append(sg[0])
				check(BopGame.patch_free(lv, a.pos, a.dir, others), "its patch is flat, free and clear of the other things at home")
				check(a.holes.size() == BopGame.HOLES, "six barrels")
				for i in BopGame.HOLES:
					check(Bunny._free(lv, a.holes[i].pos), "every barrel stands on free ground")
					for j in i:
						check(a.holes[i].pos.distance_to(a.holes[j].pos) >= BopGame.GAP - 0.01, "the barrels are apart")
				var L = g.leader()
				check(a.pos.distance_to(L.position) > 6.0, "it isn't right at the start")
				g.coins = 0
				var gems0: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				L.position = a.pos - a.dir * 5.0
				L.vel = Vector3.ZERO
				run(a, 120)
				check(a.t < 0 and a.rounds == 0, "nothing happens until you step on the star")
				for h: Dictionary in a.holes:
					check(not h.head.visible and not h.bomb.visible, "the barrels are empty")
				# not while decorating
				g.home.mode = "decor"
				L.position = a.pos + Vector3(0.1, 0.05, 0)
				run(a, 5)
				check(a.rounds == 0, "no round while you're decorating")
				g.home.mode = ""
				run(a, 1)
				check(a.t >= 0 and a.rounds == 1 and a.cap.position.y < a.pos.y, "step on the star: GO")
				# heads pop up by themselves, never more than two at once, and go back down
				var seen := 0
				var most := 0
				for i in 300:
					run(a, 1)
					var up := 0
					for h: Dictionary in a.holes:
						if h.what != "":
							up += 1
					most = maxi(most, up)
					seen = maxi(seen, up)
				check(seen >= 1 and most <= 2, "things pop up, at most two at once (%d)" % most)
				check(a.score == 0 and g.coins == 0, "standing on the star scores nothing")
				# bop one
				hold(a)
				for h: Dictionary in a.holes:
					a._hide(h)
				a.pop(2, "krag")
				run(a, 12)
				check(a.holes[2].head.visible and a.holes[2].head.position.y > a.holes[2].pos.y + 0.4, "a KRAG JR head is up")
				L.position = a.holes[2].pos + Vector3(0.4, 0.05, 0.3)
				run(a, 1)
				check(a.score == 1 and a.bops == 1 and g.coins == BopGame.BOP_COINS, "run into it: BOP! (%d)" % a.score)
				check(a.holes[2].what == "" and not a.holes[2].head.visible, "it's gone")
				# one you don't reach goes back down
				L.position = a.pos
				a.pop(4, "krag")
				hold(a)
				run(a, int(a.up_time() * 60) + 3)
				check(a.holes[4].what == "" and a.score == 1, "too slow: it goes back down")
				# a blue bomb costs points and never hurts
				for i in 4:
					a.pop(0, "krag")
					hold(a)
					run(a, 12)
					L.position = a.holes[0].pos + Vector3(0.3, 0.05, 0)
					run(a, 1)
					L.position = a.pos
				check(a.score == 5, "five bops (%d)" % a.score)
				check(a.up_time() < BopGame.UP, "they get quicker as you score")
				var h0: int = g.hearts
				g.invincible = false
				a.pop(5, "bomb")
				hold(a)
				run(a, 12)
				check(a.holes[5].bomb.visible and not a.holes[5].head.visible, "a BLUE BOMB is up")
				L.position = a.holes[5].pos + Vector3(0.3, 0.05, 0)
				run(a, 1)
				check(a.booms == 1 and a.score == 5 - BopGame.BOMB_COST, "touch a bomb: BOOM, points gone (%d)" % a.score)
				check(g.hearts == h0, "... but it never hurts")
				# a big round wins a gem and is saved as the best
				L.position = a.pos
				a.score = BopGame.GEM_AT
				a.t = BopGame.TIME - 0.05
				hold(a)
				run(a, 6)
				check(a.t < 0, "TIME: the round is over")
				for h: Dictionary in a.holes:
					check(h.what == "" and not h.head.visible and not h.bomb.visible, "everything goes back down")
				check(a.best == BopGame.GEM_AT and g.bop_best == BopGame.GEM_AT, "the best is kept")
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems0 + 1, "a big round wins a gem")
				check(int(g.save_data(false).get("bop_best", 0)) == BopGame.GEM_AT, "the best is in the save file")
				run(a, 60)
				check(a.t < 0 and a.rounds == 1, "no new round while you stand on the star")
				L.position = a.pos - a.dir * 5.0
				run(a, 2)
				check(a.armed and a.cap.position.y > a.pos.y, "step away: the star pops up again")
				L.position = a.pos
				run(a, 1)
				check(a.rounds == 2 and a.score == 0, "a new round starts from 0")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
