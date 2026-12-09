extends SceneTree
## Decorations that do something at home (hometoys.gd): walk up to a GOLDEN BELL and it goes
## DONG!, a FIRECRACKER BOX counts down and shoots fireworks, and so on.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/hometoys_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_hometoys"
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
				var ht: HomeToys = g.home_toys
				check(ht != null, "the home has its toys")
				for id: String in HomeToys.TOYS:
					check(not Decor.find(id).is_empty(), "%s is a decoration" % id)
				var L = g.leader()
				L.on_floor = true
				g.home.mode = ""
				var base := Vector3i(floori(L.position.x), floori(L.position.y + 0.1), floori(L.position.z))
				var bell := base + Vector3i(6, 0, 0)
				var box := base + Vector3i(6, 0, 4)
				var chair := base + Vector3i(6, 0, -4)
				g.home._put_decor(bell, "gold_bell", 0)
				g.home._put_decor(box, "cracker_box", 0)
				g.home._put_decor(chair, "chair", 0)
				var hearts0: int = g.hearts
				for i in 30:
					ht.step(1.0 / 60)
				check(ht.plays == 0, "nothing happens from far away")
				# the bell
				L.position = Vector3(bell) + Vector3(-0.4, 0.05, 0.5)
				ht.step(1.0 / 60)
				check(ht.plays == 1 and ht.used.has(bell), "walk up to the GOLDEN BELL: DONG!")
				for i in 10:
					ht.step(1.0 / 60)
				var bn: Node3D = g.home.decor[bell].node
				check(absf(bn.rotation.z) > 0.001 or bn.scale.x > 1.001, "it wobbles")
				for i in 60:
					ht.step(1.0 / 60)
				check(ht.plays == 1, "it doesn't ring again while you stand there")
				check(absf(bn.rotation.z) < 0.001 and absf(bn.scale.x - 1.0) < 0.001, "then it's still again")
				L.position = Vector3(bell) + Vector3(-4.0, 0.05, 0.5)
				ht.step(1.0 / 60)
				check(not ht.used.has(bell), "step away and it's ready again")
				L.position = Vector3(bell) + Vector3(-0.4, 0.05, 0.5)
				ht.step(1.0 / 60)
				check(ht.plays == 2, "... DONG! once more")
				# a plain chair does nothing
				L.position = Vector3(chair) + Vector3(-0.4, 0.05, 0.5)
				for i in 5:
					ht.step(1.0 / 60)
				check(ht.plays == 2, "a chair is just a chair")
				# the firecracker box: a fuse first, then BANG and fireworks; the box stays
				L.position = Vector3(box) + Vector3(-0.4, 0.05, 0.5)
				ht.step(1.0 / 60)
				check(ht.plays == 3 and ht.bangs == 0, "the FIRECRACKER BOX's fuse is lit")
				for i in int(1.5 * 60) + 3:
					ht.step(1.0 / 60)
				check(ht.bangs == 1, "3, 2, 1... BANG!")
				check(g.home.decor.has(box) and g.hearts == hearts0, "the box is still there and nothing hurt you")
				# not while building
				L.position = Vector3(bell) + Vector3(-4.0, 0.05, 0.5)
				ht.step(1.0 / 60)
				g.home.mode = "build"
				L.position = Vector3(bell) + Vector3(-0.4, 0.05, 0.5)
				ht.step(1.0 / 60)
				check(ht.plays == 3, "nothing goes off while you're building")
				g.home.mode = ""
				# REMOVE one that's wobbling: no crash
				ht.step(1.0 / 60)
				check(ht.plays == 4, "back out of BUILD it rings")
				g.home.decor[bell].node.queue_free()
				g.home.decor.erase(bell)
				for i in 5:
					ht.step(1.0 / 60)
				check(ht.live.is_empty() or ht.live[0].cell != bell, "a removed decoration is forgotten")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
