extends SceneTree
## How much is drawn? Run under xvfb: godot --fixed-fps 60 --path . --script res://tools/drawstats.gd -- [toy] <world|home>
var f := 0
var g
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
