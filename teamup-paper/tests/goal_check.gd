extends SceneTree
## GOAL KICK at home (goalkick.gd): the ball stays put until you run into it, then rolls the
## way you kicked it. Past the keeper = GOAL (coins, more for a row, a gem every 5th), into
## the keeper = SAVED, wide = MISSED, and a new ball only comes once you've stepped away.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/goal_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_goal"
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


func run(a: GoalKick, n: int) -> void:
	for i in n:
		a.step(1.0 / 60)


## Kick straight at the goal with the keeper frozen at this swing. Returns what happened.
func shoot(a: GoalKick, keep_a: float, aim: float) -> String:
	var L = g.leader()
	L.position = a.pos - a.dir * 6.0
	L.vel = Vector3.ZERO
	run(a, int(GoalKick.RESET * 60) + 5)
	check(a.ball.visible and not a.rolling, "a new ball is waiting")
	var way := (a.dir * GoalKick.DIST + a.side() * aim).normalized()
	L.position = a.pos - way * 0.8
	L.vel = way * 6.0
	var n0 := a.kicks
	a.last = ""
	for i in 200:
		a.keep_a = keep_a   # hold the keeper still
		a.step(1.0 / 60)
		if a.last != "":
			break
	check(a.kicks == n0 + 1, "running into the ball kicks it")
	return a.last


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
				var a: GoalKick = g.goal_kick
				check(a != null and is_instance_valid(a), "GOAL KICK is at home")
				var lv: Level = g.level
				var al: BombAlley = g.alley
				var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv), PrizeWheel.spot(lv), al.pos, al.pos + al.dir * BombAlley.LANE]
				others.append(HomeBase.PAD)
				for sg in lv.signs:
					others.append(sg[0])
				check(GoalKick.pitch_free(lv, a.pos, a.dir, others), "the pitch is flat, free and clear of the other things at home")
				var L = g.leader()
				check(a.pos.distance_to(L.position) > 6.0, "it isn't right at the start")
				g.coins = 0
				var gems0: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				run(a, 120)
				check(not a.rolling and a.kicks == 0 and a.ball_at.distance_to(a.pos) < 0.01, "the ball stays put")
				var k0: Vector3 = a.keeper.position
				run(a, 30)
				check(a.keeper.position.distance_to(k0) > 0.2, "the keeper slides along the goal line")
				check(absf(a.keeper_off()) <= GoalKick.KEEP_SPAN + 0.01 and GoalKick.KEEP_SPAN + GoalKick.KEEP_HW < GoalKick.GOAL_W * 0.5 + 0.01, "... between the posts")
				# keeper far left, shot to the right: GOAL
				check(shoot(a, -PI / 2, 1.2) == "goal", "past the keeper is a GOAL (%s)" % a.last)
				check(g.coins == GoalKick.GOAL_COINS and a.row == 1 and g.goal_best == 1, "a goal pays %d coins (%d)" % [GoalKick.GOAL_COINS, g.coins])
				check(not a.ball.visible, "the ball is gone")
				run(a, 300)
				check(not a.ball.visible and a.kicks == 1, "no new ball while you stand there")
				# a second goal in a row pays more
				check(shoot(a, PI / 2, -1.2) == "goal", "a second goal")
				check(g.coins == GoalKick.GOAL_COINS * 2 + GoalKick.ROW_COINS and a.row == 2, "a row pays more (%d)" % g.coins)
				check(a.keeper_speed() > GoalKick.KEEP_SPEED, "the keeper gets faster")
				# straight at the keeper: SAVED, the row starts again
				var c0: int = g.coins
				check(shoot(a, 0.0, 0.0) == "saved", "into the keeper is SAVED (%s)" % a.last)
				check(g.coins == c0 and a.row == 0 and g.goal_best == 2, "no coins, the row is over, the best stays")
				# wide of the post: MISSED
				check(shoot(a, 0.0, GoalKick.GOAL_W * 0.5 + 1.0) == "missed", "wide is MISSED (%s)" % a.last)
				# backwards: the fuse runs out
				check(shoot(a, 0.0, 0.0) == "saved", "(saved again)")
				L.position = a.pos - a.dir * 6.0
				run(a, int(GoalKick.RESET * 60) + 5)
				L.position = a.pos + a.dir * 0.8
				L.vel = -a.dir * 6.0
				a.last = ""
				run(a, int(GoalKick.FUSE * 60) + 10)
				check(a.last == "missed", "kicked the wrong way: MISSED (%s)" % a.last)
				# 5 in a row: a gem
				for i in GoalKick.GEM_EVERY:
					check(shoot(a, -PI / 2, 1.2) == "goal", "goal %d of the row" % (i + 1))
				check(a.row == GoalKick.GEM_EVERY and g.goal_best == GoalKick.GEM_EVERY, "5 in a row")
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems0 + 1, "... is a gem")
				check(a.keeper_speed() <= GoalKick.KEEP_MAX, "the keeper never gets too fast")
				# not while decorating
				L.position = a.pos - a.dir * 6.0
				run(a, int(GoalKick.RESET * 60) + 5)
				g.home.mode = "decor"
				L.position = a.pos - a.dir * 0.8
				L.vel = a.dir * 6.0
				var n1: int = a.kicks
				run(a, 5)
				check(a.kicks == n1, "no kick while you're decorating")
				g.home.mode = ""
				check(int(g.save_data(false).get("goal_best", 0)) == GoalKick.GEM_EVERY, "the best is in the save file")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(0 if failed == "" else 1)
			return true
	return false
