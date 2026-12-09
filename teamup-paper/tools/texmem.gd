extends SceneTree
## Picture memory over time. Run under xvfb: godot --fixed-fps 60 --path . --script res://tools/texmem.gd -- [nowarm]
var f := 0
func _initialize() -> void:
	Cutscene.enabled = false
	Saves.prefix = "user://texmem"
	Boot.place = "title"
	var m = load("res://main.tscn").instantiate()
	m.ready.connect(_initialize2)
	root.add_child(m)
func _initialize2() -> void:
	var g = Boot.current
	var a := OS.get_cmdline_user_args()
	var kids := {}
	for c in g.get_children():
		kids[c.get_class() + ":" + str(c.get_script().resource_path.get_file() if c.get_script() else "")] = 1
	print("KIDS ", kids.keys())
	for nm in ["level", "weather", "fireworks", "daynight", "fx", "identity", "open_play"]:
		if a.has("no" + nm) and g.get(nm) != null:
			g.get(nm).visible = false
	if a.has("nolevelkids"):
		for c in g.level.get_children():
			if not (c is MeshInstance3D or c is MultiMeshInstance3D) and c is Node3D:
				c.visible = false
	if a.has("nomesh"):
		for c in g.level.get_children():
			if c is MeshInstance3D or c is MultiMeshInstance3D:
				c.visible = false
	if a.has("noall"):
		g.visible = false
	if a.has("nohud"):
		g.hud.visible = false


func _process(_d: float) -> bool:
	f += 1
	var g = Boot.current
	var a := OS.get_cmdline_user_args()
	if f == 1 and a.has("nowarm"):
		g.hud.warm_sizes = []
	if f == 1 and a.has("nohud"):
		g.hud.visible = false
	if f == 1 and a.has("no3dwarm"):
		g.warm_t = -1.0
	if f == 1 and a.has("nosun"):
		for c in g.get_children():
			if c is DirectionalLight3D:
				c.shadow_enabled = false
	if f in [1, 3, 30, 120]:
		var rs := RenderingServer
		print("MEM f=%d state=%s warm_left=%d tex=%.0fMB video=%.0fMB" % [f, g.state, g.hud.warm_sizes.size(), rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	return f >= 120
