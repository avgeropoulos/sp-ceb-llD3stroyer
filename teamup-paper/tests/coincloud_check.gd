extends SceneTree
## The toy look draws all of a level's coins as one MultiMesh (main.gd `coin_cloud`): every
## coin has its place in it, spins, and vanishes from it when it's collected.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/coincloud_check.gd -- toy

var f := 0
var failed := ""
var g
var step := 0
var gone_i := -1
var wait := 0


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "meadow"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if step == 1:   # the collected coin's node has left the tree: its picture is gone too
		wait += 1
		if wait < 3:
			return false
		check((g.coin_xf[gone_i] as Transform3D).basis.get_scale().length() < 0.01, "a collected coin isn't drawn any more")
		for c in g.coin_nodes:
			check((g.coin_xf[int(c.get_meta("i"))] as Transform3D).basis.get_scale().length() > 0.5, "the others still are")
		print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
		quit(1 if failed != "" else 0)
		return true
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		if f > 3000:
			print("TEST FAILED: never started")
			quit(1)
			return true
		return false
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var lv: Level = g.level
	var n: int = lv.coin_spots.size()
	check(n > 50 and g.coin_nodes.size() == n, "the level has its coins (%d)" % n)
	if not Look.toy:
		check(g.coin_cloud == null, "the paper look draws its coins as pictures")
		for c in g.coin_nodes:
			check(c is Sprite3D, "a paper coin is a picture")
	else:
		check(g.coin_cloud != null and g.coin_cloud.multimesh.instance_count == n, "one MultiMesh holds every coin")
		var mm: MultiMesh = g.coin_cloud.multimesh
		check(mm.mesh != null and mm.mesh.get_surface_count() <= 3, "... as one little mesh")
		for c in g.coin_nodes:
			check(not (c is MeshInstance3D) and c.get_child_count() == 0, "a coin's node draws nothing itself")
			var i: int = c.get_meta("i")
			check((g.coin_xf[i] as Transform3D).origin.distance_to(c.position) < 0.001, "every coin is drawn where it is")
			check(c.position.distance_to(lv.coin_spots[i] - Vector3(0, 0.35, 0)) < 0.001, "... which is its spot")
		# they spin
		var lead = g.leader()
		var c0: Node3D = g.coin_nodes[0]
		var i0: int = c0.get_meta("i")
		lead.position = c0.position + Vector3(5, 0, 0)
		var b0: Basis = (g.coin_xf[i0] as Transform3D).basis
		g.play_t += 0.3
		g._update_coins(1.0 / 60)
		check(not (g.coin_xf[i0] as Transform3D).basis.is_equal_approx(b0), "a coin near you spins")
		check((g.coin_xf[i0] as Transform3D).basis.get_scale().is_equal_approx(Vector3.ONE), "... at its full size")
		# collect it
		var had: int = g.coins
		lead.position = c0.position - Vector3(0, 0.3, 0)
		g._update_coins(1.0 / 60)
		check(g.coins == had + 1 and g.coin_nodes.size() == n - 1, "walk into it: collected")
		if failed == "":
			gone_i = i0
			step = 1
			return false
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
