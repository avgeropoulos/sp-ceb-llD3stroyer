extends SceneTree
## The BOSS ARENA at home: the building stands north of the arcade, walking in opens its
## menu, a boss you haven't beaten in its world is locked, a beaten one starts a REMATCH:
## you land inside its castle (gate open, no star select), the boss has 1.5x health, and
## beating it pays coins + an emerald + a ruby and counts the win (saved).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/rematch_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g
var t0 := 0
var coins0 := 0


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_rematch"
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
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("fire")
				step = 1
		1:
			if ready_in("home"):
				var h = g.home
				var at: Vector3 = h.bossgate_at
				check(at != Vector3.ZERO, "the BOSS ARENA should be built at home")
				check(at.distance_to(h.arcade_at) > 10.0 and at.distance_to(h.workshop_at) > 10.0, "not on top of the arcade or the workshop")
				var door := Vector3i(floori(at.x), int(at.y), floori(at.z) + 2)
				check(g.level.get_cell(door.x, door.y, door.z) == Level.AIR and g.level.get_cell(door.x, door.y + 2, door.z) == Level.AIR, "the door is open")
				check(g.level.get_cell(door.x + 2, door.y, door.z) == Level.GOLD_BLOCK and g.level.locked.has(Vector3i(door.x + 2, door.y, door.z)), "with a gold frame that can't be dug")
				check(BossGate.worlds().size() == Bosses.BY_WORLD.size(), "a card for every castle boss")
				for w in BossGate.worlds():
					check(ResourceLoader.exists("res://art/%s_1.png" % BossGate.kind_of(g, w)), "a picture for %s" % w)
				g.play_t = 5.0
				g.leader().position = h.bossgate_door()
				g._step_home(1.0 / 60)
				check(g.state == "home", "outside the door nothing opens")
				g.leader().position = at + Vector3(0, 0.02, 0)
				g._step_home(1.0 / 60)
				check(g.state == "bossgate", "walking in opens the BOSS ARENA (state %s)" % g.state)
				g.hud.queue_redraw()
				step = 2
		2:
			# nothing beaten yet: every card is locked
			check(not BossGate.open_for(g, "frost") and not BossGate.fight(g, "frost"), "a boss you haven't beaten is locked")
			check(g.state == "bossgate" and not Boot.rematch, "so nothing starts")
			var e := InputEventScreenTouch.new()
			e.pressed = true
			e.position = BossGate.back_rect().get_center()
			g.hud._input(e)
			check(g.state == "home" and g.leader().position.distance_to(g.home.bossgate_door()) < 0.5, "BACK puts you outside the door")
			g._step_home(1.0 / 60)
			check(g.state == "home", "you're not pulled straight back in")
			# beat 2-1 once, come back, tap its card twice
			g.cleared_w["meadow"] = 1
			g.cleared_w["frost"] = 1
			g.boss_wins = {"zippo": 2, "nonsense": 4}
			g.coins = 100
			g.ores["emerald"] = 0
			g.ores["ruby"] = 0
			g.open_bossgate()
			e.position = BossGate.rect(g.hud, 1).get_center()
			g.hud._input(e)
			check(g.bossgate_sel == 1 and g.state == "bossgate", "the first tap picks FROSTY PEAKS' boss")
			g.hud._input(e)
			check(Boot.rematch and Boot.level == "frost", "the second tap starts the rematch")
			step = 3
		3:
			if ready_in("play") and g.level.world == "frost":
				var lv = g.level
				check(not Boot.rematch and g.rematch, "the visit is a rematch")
				check(g.boss != null and is_instance_valid(g.boss) and g.boss.kind == "zippo", "ZIPPO KRAG is in his castle")
				var hp: int = int(Worlds.INFO.frost.boss_hp)
				check(g.boss.hp == int(ceil(hp * BossGate.HARD)) and g.boss.max_hp == g.boss.hp, "with 1.5x health (%d, usually %d)" % [g.boss.hp, hp])
				var p: Vector3 = g.leader().position
				check(lv.arena.has_point(Vector2(p.x, p.z)), "you start inside the castle")
				check(g.gate_open and lv.get_cell(lv.gate[0].x, lv.gate[0].y, lv.gate[0].z) == Level.AIR, "the gold gate is open")
				check(g.open_play.cel_t < 0 and g.state == "play", "no star select: straight to the fight")
				check(int(g.boss_wins.get("zippo", 0)) == 2 and not g.boss_wins.has("nonsense"), "old wins are loaded (junk dropped)")
				g.invincible = true
				coins0 = g.coins
				t0 = f
				step = 4
		4:
			if f > t0 + 30:
				var b: Foe = g.boss
				b.safe_t = 0.0
				b.hurt(999, g)
				step = 5
				t0 = f
		5:
			if g.boss_done or f > t0 + 240:
				check(g.boss_done, "the boss goes down")
				var pz := BossGate.prize("frost")
				check(int(pz.coins) == 25, "FROSTY PEAKS pays 25 coins")
				check(g.coins >= coins0 + 25 and g.ores.emerald == 1 and g.ores.ruby == 1, "the prize: coins, an emerald, a ruby (%d coins)" % (g.coins - coins0))
				check(int(g.boss_wins.get("zippo", 0)) == 3 and BossGate.total_wins(g) == 3, "and the win is counted")
				var d := Saves.read(1)
				check(int(d.get("boss_wins", {}).get("zippo", 0)) == 3, "and saved")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	if f > 60 * 120:
		print("TEST FAILED: timed out at step %d" % step)
		quit(1)
		return true
	return false
