extends SceneTree
## How much is drawn? Run under xvfb: godot --fixed-fps 60 --path . --script res://tools/drawstats.gd -- [toy] <world|home>
var f := 0
var g
var tris := {}
var _tri_cache := {}


func _tris(m: Mesh) -> int:
	var id := m.get_instance_id()
	if not _tri_cache.has(id):
		_tri_cache[id] = m.get_faces().size() / 3
	return _tri_cache[id]


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Saves.prefix = "user://drawstats"
	var w: String = OS.get_cmdline_user_args()[-1]
	Boot.place = "home" if w == "home" else "level"
	if w != "home":
		Boot.level = w
	root.add_child(load("res://main.tscn").instantiate())
func _process(_d: float) -> bool:
	f += 1
	g = Boot.current
	Cutscene.last_funny_ms = Time.get_ticks_msec()
	if f == 240:
		var rs := RenderingServer
		print("DRAW %s %s state=%s: calls=%d prims=%d objects=%d nodes=%d texmem=%.0fMB vidmem=%.0fMB" % [OS.get_cmdline_user_args()[-1], "toy" if Look.toy else "paper", g.state,
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), root.get_tree().get_node_count(),
			rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
		# who makes the draw calls: every visible mesh, grouped by its top node's script (or class) and name
		var who := {}
		var stack: Array = [root]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			if nd is Node3D and not nd.visible:
				continue
			for c in nd.get_children():
				stack.append(c)
			if nd is GeometryInstance3D:
				var surf := 1
				if nd is MeshInstance3D and nd.mesh:
					surf = nd.mesh.get_surface_count()
				var top: Node = nd
				while top.get_parent() and top.get_parent() != g and top.get_parent() != g.level and top.get_parent() != root:
					top = top.get_parent()
				var key: String = (top.get_script().resource_path.get_file() if top.get_script() else top.get_class()) + "/" + nd.get_class()
				if not top.get_script():
					var nm := str(top.name).rstrip("0123456789@_")
					key += " " + nm + (" <" + str(top.get_meta("kind", "")) + ">")
				who[key] = who.get(key, 0) + surf
				var tr := 0
				if nd is MeshInstance3D and nd.mesh:
					tr = _tris(nd.mesh)
				elif nd is MultiMeshInstance3D and nd.multimesh and nd.multimesh.mesh:
					tr = _tris(nd.multimesh.mesh) * (nd.multimesh.visible_instance_count if nd.multimesh.visible_instance_count >= 0 else nd.multimesh.instance_count)
				tris[key] = tris.get(key, 0) + tr
		var wk := who.keys()
		wk.sort_custom(func(x, y): return who[x] > who[y])
		for k in wk.slice(0, 22):
			print("  WHO %5d  %7d tris  %s" % [who[k], tris.get(k, 0), k])
		var by := {}
		var total := 0
		var count := 0
		for fn in DirAccess.get_files_at("res://art"):
			if not fn.ends_with(".png") or not ResourceLoader.has_cached("res://art/" + fn):
				continue
			var t: Texture2D = load("res://art/" + fn)
			var bytes := t.get_width() * t.get_height() * 4
			var key := fn.split("_")[0]
			by[key] = by.get(key, 0) + bytes
			total += bytes
			count += 1
		var keys := by.keys()
		keys.sort_custom(func(x, y): return by[x] > by[y])
		print("TEX art pictures loaded: %d, %.0f MB" % [count, total / 1048576.0])
		for k in keys.slice(0, 16):
			print("  %6.1f MB  %s" % [by[k] / 1048576.0, k])
		return true
	return false
