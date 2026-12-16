extends SceneTree
## Nobody slips through the invisible walls round an open world: a hero shoved into the wall at the
## edge (a knockback, a dash) used to be pushed out on the FAR side of it, stuck outside the map.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/edge_check.gd

var g
var f := 0
var failed := ""


func _initialize() -> void:
	Look.loaded = true
	Cutscene.enabled = false
	OpenPlay.select_enabled = false
	Saves.prefix = "user://edge_check"
	Boot.place = "level"
	Boot.level = "meadow"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: ", why)


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if f > 60 * 60:
		check(false, "timed out")
	if failed == "" and not (is_instance_valid(g) and g.is_inside_tree() and g.state == "play" and g.level and g.level.open):
		return false
	if failed == "":
		var h: Hero = g.leader()
		var lv: Level = g.level
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		var tries := 0
		for side in 4:
			for k in 60:
				# start right at the edge, or a little way INTO the wall (as a hard knockback could leave you)
				var along := rng.randf_range(6, lv.sx - 6)
				var into := rng.randf_range(-0.05, 0.6)
				var p := Vector3.ZERO
				match side:
					0: p = Vector3(along, 0, lv.sz - h.hw + into)
					1: p = Vector3(along, 0, h.hw - into)
					2: p = Vector3(lv.width - h.hw + into, 0, along)
					3: p = Vector3(h.hw - into, 0, along)
				var gx := clampi(floori(p.x), 0, lv.sx - 1)
				var gz := clampi(floori(p.z), 0, lv.sz - 1)
				p.y = lv.ground_at(gx, gz) + 0.01
				h.position = p
				h.on_floor = true
				h.vel = Vector3(rng.randf_range(-9, 9), rng.randf_range(-2, 6), rng.randf_range(-9, 9))
				for i in 20:
					h.vel.y -= Actor.GRAVITY / 60.0
					h.move(1.0 / 60)
					tries += 1
					var q := h.position
					if q.x < 0 or q.z < 0 or q.x > lv.width or q.z > lv.sz:
						check(false, "a hero got outside the world at %s (started at %s)" % [q, p])
						break
		print("edge pushes tried: %d" % tries)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit()
	return true
