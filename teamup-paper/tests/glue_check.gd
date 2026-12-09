extends SceneTree
## Gluing toys into one piece (toys.gd `bake`): a tree is ONE mesh (paint + ink outline), a
## coin keeps its glow, the same toy twice shares its mesh, and characters keep every part
## their poses move (and their blinking eyes) while having far fewer pieces to draw.
## Run: godot --headless --path . --script res://tests/glue_check.gd

var failed := ""


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why


func _valid(v) -> bool:
	if v is Node:
		return is_instance_valid(v)
	if v is Array:
		for x in v:
			if not _valid(x):
				return false
	return true


func _initialize() -> void:
	Toys.bake_on = false
	var loose := Toys._all_meshes(Toys.prop("tree_a", 4.0)).size()
	Toys.bake_on = true
	var tree := Toys.prop("tree_a", 4.0)
	var ms := Toys._all_meshes(tree)
	check(loose >= 8, "a loose tree is many parts (%d)" % loose)
	# one detailed mesh for close up, one simple mesh (no outline, no shadow) for far away
	check(ms.size() == 2, "a glued tree is a near mesh and a far mesh (%d)" % ms.size())
	if ms.size() == 2:
		var far: MeshInstance3D = ms[1]
		check(ms[0].visibility_range_end == Toys.TREE_FAR and far.visibility_range_begin == Toys.TREE_FAR, "they swap at TREE_FAR")
		check(far.mesh.get_surface_count() == 1 and far.mesh.get_faces().size() < ms[0].mesh.get_faces().size() / 6, "the far one is much simpler (%d vs %d)" % [far.mesh.get_faces().size() / 3, ms[0].mesh.get_faces().size() / 3])
		check(far.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "and throws no shadow")
	var m: Mesh = ms[0].mesh
	check(m.get_surface_count() == 2, "paint and ink outline (%d surfaces)" % m.get_surface_count())
	check(m.surface_get_material(1) == Toys.outline_mat(), "the second surface is the outline")
	var box := m.get_aabb()
	check(box.size.y > 3.0 and box.size.y < 5.0 and box.position.y > -0.2, "the glued tree is tree-sized and stands on the ground (%s)" % box)
	check(ms[0].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "trees still cast shadows")
	check(Toys._all_meshes(Toys.prop("tree_a", 4.0))[0].mesh == m, "the same toy again shares the mesh")
	check(Toys._all_meshes(Toys.prop("tree_a", 3.0))[0].mesh != m, "another size is another mesh")
	# a coin glows: the glow is kept (UV.x) and the whole coin is one mesh
	var coin := Toys._all_meshes(Toys.prop("coin", 0.7))
	check(coin.size() == 1, "a glued coin is one mesh (%d)" % coin.size())
	var uv: PackedVector2Array = coin[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var glows := false
	for u in uv:
		glows = glows or u.x > 0.2
	check(glows, "the coin still glows")
	check(coin[0].visibility_range_end > 30.0, "coins aren't drawn from very far away")
	# every character: fewer pieces, and nothing the poses use is gone
	var before := 0
	var after := 0
	for kind in ["rocco", "blocky", "sparky", "grumbler", "skelly", "kragjr", "bomber", "bluebomb", "hopper", "boohoo", "penguin",
			"scorpion", "lucky", "spotty", "kingbombo", "mon:fire:0", "mon:water:2", "mon:grass:1", "kingkrag", "boomkrag"]:
		Toys.bake_on = false
		var a := Toys.build(kind)
		Toys.bake_on = true
		var b := Toys.build(kind)
		before += Toys._all_meshes(a).size()
		after += Toys._all_meshes(b).size()
		var p: Dictionary = b.get_meta("p")
		for k in p:
			check(_valid(p[k]), "%s: its part '%s' must still be there" % [kind, k])
		check(Toys._all_meshes(b).size() <= Toys._all_meshes(a).size(), "%s: never more pieces" % kind)
		a.free()
		b.free()
	check(after < before * 0.7, "characters have far fewer pieces to draw (%d -> %d)" % [before, after])
	print("pieces: %d -> %d" % [before, after])
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
