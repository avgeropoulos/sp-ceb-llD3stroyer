extends SceneTree
## The ARCADE's party games: BUMPER BASH, CRUSH DODGE and HOT BOMB each start, the
## Grumblers play (some get knocked out), the robot plays too, and every game ends
## with a result and a prize. Also: 8 arcade cards fit on the screen without overlapping.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/party_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g
var wins := 0


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	OpenPlay.select_enabled = false
	Saves.prefix = "user://test_party"
	_clean()
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func _clean() -> void:
	for ext in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]


func _play(id: String) -> MiniGames:
	g.start_minigame(id)
	var mg: MiniGames = g.minigames
	check(g.state == "minigame" and mg.id == id, "%s should start" % id)
	mg.autopilot = true
	var guard := 0
	var outs_seen := 0
	while mg.phase != "result" and guard < 60 * 90:
		guard += 1
		g.jump_pressed = false
		g.action_pressed = false
		mg.step(1.0 / 60)
		outs_seen = maxi(outs_seen, mg.out_order.size())
	print("%s: %s / %s  (out: %s, %.1f s)" % [id, mg.result_text, mg.result_sub, str(mg.out_order), guard / 60.0])
	check(mg.phase == "result", "%s should end (out %s)" % [id, str(mg.out_order)])
	check(mg.prize > 0 and mg.result_text != "", "%s gives a result and a prize" % id)
	check(outs_seen >= 1, "%s: somebody should get knocked out" % id)
	var rivals_out := 0
	for w in mg.out_order:
		if not (w is String):
			rivals_out += 1
	check(rivals_out >= 1 or "you" in mg.out_order, "%s: the Grumblers can be knocked out" % id)
	if mg.won:
		wins += 1
	var coins0: int = g.coins
	g.minigame_done(mg.prize)
	check(g.state == "home" and g.minigames == null, "back home after %s" % id)
	check(g.coins == coins0 + mg.prize, "%s prize paid" % id)
	return mg


func _process(_dt: float) -> bool:
	f += 1
	match step:
		0:
			g = Boot.current
			if is_instance_valid(g) and g.is_inside_tree() and g.state == "title":
				g.slot_pick(1)
				g.choose_partner("fire")
				step = 1
		1:
			g = Boot.current
			if is_instance_valid(g) and g.is_inside_tree() and g.state == "home":
				check(MiniGames.GAMES.size() >= 8, "8 arcade games")
				for id in ["bash", "crush", "bomb"]:
					check(not MiniGames.info(id).is_empty(), "%s is in the arcade" % id)
				# cards don't overlap and stay on screen
				var h = g.hud
				var n := MiniGames.GAMES.size()
				for i in n:
					var r: Rect2 = h.arcade_rect(i)
					check(r.position.x >= 0 and r.end.x <= h.size.x and r.end.y <= h.size.y - 80, "card %d on screen (%s in %s)" % [i, str(r), str(h.size)])
					for j in range(i + 1, n):
						check(not r.intersects(h.arcade_rect(j)), "cards %d and %d overlap" % [i, j])
				for k in 2:   # each twice: the Grumblers are a bit random
					_play("bash")
					_play("crush")
					_play("bomb")
				print("robot won %d of 6 party games" % wins)
				check(wins >= 1, "the robot should be able to win a party game")
				step = 2
		2:
			_clean()
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	if failed != "":
		_clean()
		print("TEST FAILED: " + failed)
		quit(1)
		return true
	if f > 60 * 300:
		print("TEST FAILED: timed out at step %d" % step)
		quit(1)
		return true
	return false
