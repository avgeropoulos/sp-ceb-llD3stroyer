class_name Toys
## The chunky 3D toy look: every character and prop is built from simple shapes
## (spheres, capsules, boxes) with cartoon shading and a dark outline, and moved
## by hand-written animations (legs swing, arms pump, Blocky swings his pickaxe).
## Models face +Z and stand with their feet at y = 0. Our own designs.

const INK := Color(0.12, 0.08, 0.16)

static var _mats := {}
static var _meshes := {}
static var _outline: StandardMaterial3D


static func outline_mat() -> StandardMaterial3D:
	if _outline == null:
		_outline = StandardMaterial3D.new()
		_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline.albedo_color = INK
		_outline.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline.grow = true
		_outline.grow_amount = 0.022
	return _outline


static func mat(c: Color, outline := true, glow := 0.0) -> StandardMaterial3D:
	var k := "%s|%s|%s" % [c.to_html(), outline, glow]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.8
		m.metallic_specular = 0.25
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		if glow > 0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		if outline:
			m.next_pass = outline_mat()
		_mats[k] = m
	return _mats[k]


# ------------------------------------------------------------------ shapes
static var _scenery := false   # building a tree, cloud, rock...: big balls get fewer corners too


static func sph(r: float) -> Mesh:
	var k := ("S%.3f" if _scenery else "s%.3f") % r
	if not _meshes.has(k):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2
		# (little balls need few corners: this is most of what a phone has to draw)
		var tiny := r < 0.1 or (_scenery and r < 0.22)   # (berries, coconuts, pebbles)
		m.radial_segments = 8 if tiny else (12 if r < 0.3 or _scenery else 16)
		m.rings = 4 if tiny else (6 if r < 0.3 or _scenery else 8)
		_meshes[k] = m
	return _meshes[k]


static func hemi(r: float) -> Mesh:
	var k := "h%.3f" % r
	if not _meshes.has(k):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r
		m.is_hemisphere = true
		m.radial_segments = 12 if r < 0.3 else 16
		m.rings = 4 if r < 0.3 else 5
		_meshes[k] = m
	return _meshes[k]


static func cap(r: float, h: float) -> Mesh:
	var k := "c%.3f_%.3f" % [r, h]
	if not _meshes.has(k):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = maxf(h, r * 2.01)
		m.radial_segments = 8 if r < 0.1 else 12
		m.rings = 3
		_meshes[k] = m
	return _meshes[k]


static func box(s: Vector3) -> Mesh:
	var k := "b%s" % s
	if not _meshes.has(k):
		var m := BoxMesh.new()
		m.size = s
		_meshes[k] = m
	return _meshes[k]


static func cyl(top: float, bottom: float, h: float, seg := 16) -> Mesh:
	var k := "y%.3f_%.3f_%.3f_%d" % [top, bottom, h, seg]
	if not _meshes.has(k):
		var m := CylinderMesh.new()
		m.top_radius = top
		m.bottom_radius = bottom
		m.height = h
		m.radial_segments = seg
		m.rings = 1
		_meshes[k] = m
	return _meshes[k]


static func part(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, scl := Vector3.ONE, rot := Vector3.ZERO, outline := true, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat(c, outline, glow)
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi


## A BABY DINO (REX KRAG's eggs hatch them; PIP the pet at home is one too).
static func baby_dino(G := Color("5fbf4a")) -> Node3D:
	var n := Node3D.new()
	part(n, sph(0.3), Vector3(0, 0.34, 0), G, Vector3(1, 0.9, 1.25))
	part(n, sph(0.22), Vector3(0, 0.62, 0.3), G)
	part(n, cyl(0.0, 0.14, 0.45, 8), Vector3(0, 0.34, -0.48), G, Vector3.ONE, Vector3(-PI / 2, 0, 0))
	for s in [-1, 1]:
		part(n, sph(0.045), Vector3(s * 0.1, 0.68, 0.47), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		part(n, cyl(0.06, 0.07, 0.2, 6), Vector3(s * 0.14, 0.1, 0.02), G.darkened(0.15))
	part(n, box(Vector3(0.2, 0.05, 0.04)), Vector3(0, 0.54, 0.5), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
	return n


static func piv(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


## Eyes being built right now go here (build() collects them so characters can blink).
static var _eye_sink = null


static func eyes(head: Node3D, y: float, z: float, gap: float, r: float, angry := false) -> void:
	for s in [-1, 1]:
		var e := piv(head, Vector3(s * gap, y, z))   # each eye is one piece: squash it to blink
		part(e, sph(r), Vector3.ZERO, Color.WHITE, Vector3(1, 1.25, 0.6), Vector3.ZERO, false)
		part(e, sph(r * 0.55), Vector3(0, -r * 0.1, r * 0.35), Color("1e2a44"), Vector3(1, 1.2, 0.6), Vector3.ZERO, false)
		part(e, sph(r * 0.18), Vector3(r * 0.2, r * 0.35, r * 0.6), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
		if _eye_sink != null:
			_eye_sink.append(e)
		if angry:
			part(head, box(Vector3(r * 2.2, r * 0.45, r * 0.4)), Vector3(s * gap, y + r * 1.45, z + r * 0.2), INK, Vector3.ONE, Vector3(0, 0, -s * 0.45), false)


static func star_badge(parent: Node3D, pos: Vector3, r: float) -> void:
	part(parent, cyl(r, r, r * 0.35, 5), pos, Color("ffcf33"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)


# ------------------------------------------------------------------ characters
## Builds the model for a character. Returns a Node3D whose meta "p" holds its moving parts.
static func build(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Toy"
	var body := piv(root, Vector3.ZERO)
	var p := {"body": body}
	_eye_sink = []
	match kind:
		"rocco":
			_rocco(body, p)
		"blocky":
			_blocky(body, p)
		"sparky":
			_sparky(body, p)
		"sparky:1", "sparky:2":   # ZAPPER (and MEGA ZAPPER)
			var inner := piv(body, Vector3.ZERO)
			inner.scale = Vector3.ONE * (1.3 if kind == "sparky:1" else 1.5)
			_sparky(inner, p, 1 if kind == "sparky:1" else 2)
			kind = "sparky:1"
		"grumbler":
			_grumbler(body, p)
		"penguin":
			_penguin(body, p)
		"scorpion":
			_scorpion(body, p)
		"skelly":
			_skelly(body, p)
		"kragjr":
			_kragjr(body, p)
		"drykragjr":
			_drykragjr(body, p)
		"buzzer", "hopper", "boohoo", "bomber", "chompy", "spiky", "bat", "mummy", "roller", "cactusman", "biggrumbler", "slabby", "bumpo", "snoozy", "thumper", "peeper":
			_foe2(body, p, kind)
		"lucky", "alix", "petal", "spotty", "brawlo", "kiko", "bolt":
			_friend(body, p, kind)
		"twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy":
			_critter_hero(body, p, kind)
		"bluebomb":   # a BLUE BOMB (moves like a BOMBER)
			_foe2(body, p, "bluebomb")
			kind = "bomber"
		"kingbombo":   # a giant walking bomb with a crown (posed like a BOMBER)
			_king_bombo(body, p)
			kind = "bomber"
	if Bosses.is_boss(kind) and not Bosses.flies(kind):
		_turtle_boss(body, p, kind)
	if kind.begins_with("mon:"):
		var bits := kind.split(":")
		_critter(body, p, bits[1], int(bits[2]), bits.size() > 3 and bits[3] == "mega")
		kind = "mon"
	p["eyes"] = _eye_sink
	_eye_sink = null
	p["seed"] = randf() * 10.0   # so not everyone blinks at the same moment
	root.set_meta("p", p)
	root.set_meta("kind", kind)
	bake_character(root)
	for mi in _all_meshes(root):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return root


# ------------------------------------------------------------------ gluing a toy into one piece
## A toy that doesn't move its parts (a tree, a flower, a sign) is glued into ONE mesh: the
## colours go into the corners (vertex colours) and the ink outline is a second surface. A
## tree was 9 parts = 18 things to draw; glued it is 2. A level has hundreds of them, so
## this is most of what the 3D TOYS look had to draw. Glued meshes are kept by `key` and
## shared. Glowing or see-through parts are left as they are.
static var bake_on := true
static var _baked := {}
## The glued toys' paint: the colour is in the corners, and so is how much it glows (UV.x),
## so glowing parts (coins, clouds, lanterns) are glued in with the rest.
const BAKE_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap;
// The corner colours are screen (sRGB) colours. The phone renderers (Vulkan: "mobile" and
// "forward_plus") want light values, so they need the sRGB step or everything glued looks
// washed out; the SAFE renderer (gl_compatibility) takes them as they are.
uniform float to_linear = 0.0;
varying float glow;
void vertex() {
	glow = UV.x;
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (to_linear > 0.5) {
		c = mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
	}
	ALBEDO = c;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	EMISSION = c * glow;
}
"""
static var _bake_mat: ShaderMaterial


static func bake_mat() -> ShaderMaterial:
	if _bake_mat == null:
		var sh := Shader.new()
		sh.code = BAKE_SHADER
		_bake_mat = ShaderMaterial.new()
		_bake_mat.shader = sh
		_bake_mat.set_shader_parameter("to_linear", 0.0 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0)
	return _bake_mat


static func _can_glue(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as StandardMaterial3D
	return m != null and mi.mesh != null and mi.visible and mi.mesh.get_surface_count() == 1 \
		and (not m.emission_enabled or m.emission.is_equal_approx(m.albedo_color)) and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.albedo_texture == null \
		and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.cull_mode == BaseMaterial3D.CULL_BACK


static func bake(r: Node3D, _key := "") -> void:
	if not bake_on:
		return
	var parts := []
	for mi in _all_meshes(r):
		if _can_glue(mi):
			parts.append(mi)
	_glue(r, parts)


## A character: its arms, legs and head still move, so only the parts that sit together on
## one joint are glued (a head's hair, nose, ears and hat become one piece). Anything the
## poses move by itself (everything in the "p" list, the blinking eyes) is left alone.
static func bake_character(root: Node3D) -> void:
	if not bake_on:
		return
	var keep := {}
	_collect(root.get_meta("p", {}), keep)
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		var parts := []
		for c in nd.get_children():
			if c is MeshInstance3D and c.get_child_count() == 0 and not keep.has(c) and _can_glue(c):
				parts.append(c)
			else:
				stack.append(c)
		_glue(nd, parts)


static func _collect(v, keep: Dictionary) -> void:
	if v is Node:
		keep[v] = true
	elif v is Array:
		for x in v:
			_collect(x, keep)
	elif v is Dictionary:
		for k in v:
			_collect(v[k], keep)


## Glues `parts` (meshes somewhere under `r`) into one mesh that becomes a child of `r`.
static func _glue(r: Node3D, parts: Array) -> void:
	if parts.size() < 2:
		return
	# the same parts in the same places are the same glued mesh (shared)
	var sig := []
	var xs := []
	var shadows := false
	for mi in parts:
		var x := Transform3D.IDENTITY
		var nd: Node3D = mi
		while nd != r:
			x = nd.transform * x
			nd = nd.get_parent()
		xs.append(x)
		var m: StandardMaterial3D = mi.material_override
		sig.append([mi.mesh.get_instance_id(), x, m.get_instance_id()])
		shadows = shadows or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key := hash(sig)
	if not _baked.has(key):
		var bv := PackedVector3Array()
		var bn := PackedVector3Array()
		var bc := PackedColorArray()
		var bu := PackedVector2Array()
		var bi := PackedInt32Array()
		var ov := PackedVector3Array()
		var on := PackedVector3Array()
		var oi := PackedInt32Array()
		for k in parts.size():
			var mi: MeshInstance3D = parts[k]
			var x: Transform3D = xs[k]
			var arr: Array = mi.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = x * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var nb := x.basis.inverse().transposed()
			for i in nrm.size():
				nrm[i] = (nb * nrm[i]).normalized()
			var idx := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			else:
				idx.resize(v.size())
				for i in v.size():
					idx[i] = i
			if x.basis.determinant() < 0:   # mirrored: turn the triangles round
				for i in range(0, idx.size() - 2, 3):
					var sw := idx[i]
					idx[i] = idx[i + 1]
					idx[i + 1] = sw
			var m: StandardMaterial3D = mi.material_override
			var cols := PackedColorArray()
			cols.resize(v.size())
			cols.fill(Color(m.albedo_color, 1.0))
			var uv := PackedVector2Array()
			uv.resize(v.size())
			uv.fill(Vector2(m.emission_energy_multiplier if m.emission_enabled else 0.0, 0))
			var base := bv.size()
			var n0 := bi.size()
			bi.resize(n0 + idx.size())
			for i in idx.size():
				bi[n0 + i] = idx[i] + base
			bv.append_array(v)
			bn.append_array(nrm)
			bc.append_array(cols)
			bu.append_array(uv)
			if m.next_pass != null:
				base = ov.size()
				n0 = oi.size()
				oi.resize(n0 + idx.size())
				for i in idx.size():
					oi[n0 + i] = idx[i] + base
				ov.append_array(v)
				on.append_array(nrm)
		var mesh := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = bv
		a[Mesh.ARRAY_NORMAL] = bn
		a[Mesh.ARRAY_COLOR] = bc
		a[Mesh.ARRAY_TEX_UV] = bu
		a[Mesh.ARRAY_INDEX] = bi
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(0, bake_mat())
		if not ov.is_empty():
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = ov
			b[Mesh.ARRAY_NORMAL] = on
			b[Mesh.ARRAY_INDEX] = oi
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
			mesh.surface_set_material(1, outline_mat())
		_baked[key] = mesh
	for mi in parts:
		mi.get_parent().remove_child(mi)
		mi.free()
	var one := MeshInstance3D.new()
	one.name = "Glued"
	one.mesh = _baked[key]
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(one)


static func _all_meshes(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out += _all_meshes(c)
	return out


static func _rocco(b: Node3D, p: Dictionary) -> void:
	var RED := Color("e8413b")
	var DRED := Color("a92a2f")
	var SKIN := Color("f7c69c")
	var JEAN := Color("3d74db")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.12, 0.5, 0))
		part(leg, cap(0.085, 0.4), Vector3(0, -0.2, 0), JEAN)
		part(leg, sph(0.12), Vector3(0, -0.44, 0.05), Color.WHITE, Vector3(1, 0.6, 1.45))
		p["legL" if s < 0 else "legR"] = leg
	part(b, cyl(0.2, 0.21, 0.16), Vector3(0, 0.56, 0), JEAN)
	part(b, cap(0.22, 0.5), Vector3(0, 0.8, 0), RED, Vector3(1, 1, 0.85))
	star_badge(b, Vector3(0.06, 0.86, 0.19), 0.06)
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * 0.27, 0.98, 0))
		part(arm, cap(0.07, 0.36), Vector3(0, -0.15, 0), RED)
		part(arm, sph(0.085), Vector3(0, -0.35, 0), SKIN)
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 1.1, 0))
	p["head"] = head
	part(head, sph(0.3), Vector3(0, 0.2, 0), SKIN)
	part(head, sph(0.25), Vector3(0, 0.24, -0.13), Color("6b3d1f"), Vector3(1.12, 0.92, 0.8))
	for s in [-1, 1]:
		part(head, sph(0.07), Vector3(s * 0.3, 0.18, -0.02), SKIN)
	eyes(head, 0.24, 0.27, 0.1, 0.08)
	part(head, sph(0.055), Vector3(0, 0.15, 0.31), Color("e09d74"))
	part(head, box(Vector3(0.12, 0.025, 0.02)), Vector3(0, 0.06, 0.28), Color("7a1f2b"), Vector3.ONE, Vector3.ZERO, false)
	part(head, hemi(0.315), Vector3(0, 0.27, 0), RED, Vector3(1, 0.85, 1))
	part(head, cyl(0.2, 0.2, 0.035), Vector3(0, 0.29, 0.25), DRED, Vector3(1, 1, 1.25))
	star_badge(head, Vector3(0, 0.42, 0.24), 0.07)


static func _blocky(b: Node3D, p: Dictionary) -> void:
	var SHIRT := Color("3f7fd9")
	var PANTS := Color("2f4a9c")
	var SKIN := Color("e2a77c")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.12, 0.52, 0))
		part(leg, box(Vector3(0.18, 0.42, 0.2)), Vector3(0, -0.2, 0), PANTS)
		part(leg, box(Vector3(0.21, 0.13, 0.3)), Vector3(0, -0.44, 0.04), Color("4a3424"))
		p["legL" if s < 0 else "legR"] = leg
	part(b, box(Vector3(0.5, 0.55, 0.3)), Vector3(0, 0.82, 0), SHIRT)
	part(b, box(Vector3(0.51, 0.06, 0.31)), Vector3(0, 0.57, 0), Color("6a4a2e"), Vector3.ONE, Vector3.ZERO, false)   # belt
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * 0.33, 1.03, 0))
		part(arm, box(Vector3(0.14, 0.42, 0.16)), Vector3(0, -0.17, 0), SHIRT)
		part(arm, box(Vector3(0.14, 0.12, 0.16)), Vector3(0, -0.42, 0), SKIN)
		p["armL" if s < 0 else "armR"] = arm
	# pickaxe in the right hand, pointing forward
	var pick := piv(p.armR, Vector3(0, -0.42, 0.02))
	part(pick, cyl(0.028, 0.028, 0.75, 8), Vector3(0, 0, 0.22), Color("a8743f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	part(pick, box(Vector3(0.06, 0.5, 0.07)), Vector3(0, 0, 0.58), Color("b8c4cf"), Vector3.ONE, Vector3(0, 0, 0))
	p["pick"] = pick
	var head := piv(b, Vector3(0, 1.12, 0))
	p["head"] = head
	part(head, box(Vector3(0.44, 0.42, 0.42)), Vector3(0, 0.21, 0), SKIN)
	part(head, box(Vector3(0.45, 0.14, 0.43)), Vector3(0, 0.38, -0.02), Color("3b2a20"), Vector3.ONE, Vector3.ZERO, false)
	part(head, box(Vector3(0.44, 0.12, 0.08)), Vector3(0, 0.05, 0.2), Color("5a3e2c"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		var e := piv(head, Vector3(s * 0.1, 0.24, 0.215))
		part(e, box(Vector3(0.09, 0.08, 0.02)), Vector3.ZERO, Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
		part(e, box(Vector3(0.05, 0.07, 0.02)), Vector3(0.02, -0.005, 0.01), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		if _eye_sink != null:
			_eye_sink.append(e)
		part(head, box(Vector3(0.11, 0.025, 0.02)), Vector3(s * 0.1, 0.31, 0.215), Color("3b2a20"), Vector3.ONE, Vector3.ZERO, false)
	# blocky brown hair: a flat top, the back of the head, and a fringe at the front
	part(head, box(Vector3(0.47, 0.1, 0.46)), Vector3(0, 0.46, -0.01), Color("3b2a20"))
	part(head, box(Vector3(0.47, 0.3, 0.1)), Vector3(0, 0.3, -0.19), Color("3b2a20"), Vector3.ONE, Vector3.ZERO, false)
	part(head, box(Vector3(0.47, 0.06, 0.06)), Vector3(0, 0.39, 0.2), Color("3b2a20"), Vector3.ONE, Vector3.ZERO, false)


## SPARKY (stage 0), ZAPPER (1) and MEGA ZAPPER (2): an electric puffball that grows a
## crest of lightning, glowing cheeks and a crackling bolt tail.
static func _sparky(b: Node3D, p: Dictionary, stage := 0) -> void:
	p["glow"] = []
	p["orbit"] = []
	var Y := Color(["ffd83b", "f5c518", "ffcf1f"][stage])
	var BLUE := Color("54c8ff")
	for s in [-1, 1]:
		var foot := piv(b, Vector3(s * 0.15, 0.06, 0.06))
		part(foot, sph(0.1), Vector3.ZERO, Color("ff9a3c"), Vector3(1, 0.6, 1.4))
		p["legL" if s < 0 else "legR"] = foot
	var core := piv(b, Vector3(0, 0.42, 0))
	p["core"] = core
	part(core, sph(0.38), Vector3.ZERO, Y)
	part(core, sph(0.24), Vector3(0, -0.07, 0.2), Color("fff1a8"), Vector3(1, 1, 0.6), Vector3.ZERO, false)
	for i in 4:
		part(core, box(Vector3(0.1, 0.035, 0.03)), Vector3(-0.15 + i * 0.1, -0.07, 0.355), BLUE, Vector3.ONE, Vector3(0, 0, 0.7 if i % 2 == 0 else -0.7), false)
	eyes(core, 0.08, 0.3, 0.13, 0.1, stage >= 1)
	for s in [-1, 1]:   # cheeks (they glow once it evolves)
		var ch := part(core, sph(0.06), Vector3(s * 0.25, -0.04, 0.27), BLUE if stage >= 1 else Color("ff9a9a"), Vector3(1, 0.8, 0.4), Vector3.ZERO, false, 1.3 if stage >= 1 else 0.0)
		if stage >= 1:
			ch.set_meta("base", ch.scale)
			p.glow.append(ch)
	for s in [-1, 1]:
		var ant := piv(core, Vector3(s * 0.12, 0.32, 0))
		part(ant, cyl(0.02, 0.02, 0.3, 6), Vector3(s * 0.04, 0.14, 0), INK, Vector3.ONE, Vector3(0, 0, -s * 0.3), false)
		if stage == 0:
			part(ant, sph(0.075), Vector3(s * 0.09, 0.3, 0), BLUE, Vector3.ONE, Vector3.ZERO, true, 0.8)
		else:   # lightning-bolt tips
			for k in 2:
				var bolt := part(ant, box(Vector3(0.06, 0.18, 0.05)), Vector3(s * (0.08 + k * 0.04), 0.3 + k * 0.13, 0), BLUE, Vector3.ONE, Vector3(0, 0, 0.5 - k), true, 1.2)
				bolt.set_meta("base", bolt.scale)
				p.glow.append(bolt)
		p["antL" if s < 0 else "antR"] = ant
	if stage >= 1:   # a crest of yellow spikes with blue lightning tips
		for k in 5:
			var a := (k - 2) * 0.32
			part(core, cyl(0.0, 0.07, 0.24 + (2 - absi(k - 2)) * 0.06, 6), Vector3(sin(a) * 0.2, 0.3, -0.1 - absi(k - 2) * 0.03), Color("f5b800"), Vector3.ONE, Vector3(-0.35, 0, -a))
	var tail := piv(core, Vector3(0, 0, -0.36))
	if stage == 0:
		part(tail, box(Vector3(0.08, 0.22, 0.06)), Vector3(0, 0.06, -0.05), Color("e8aa1c"), Vector3.ONE, Vector3(0.6, 0, 0))
		part(tail, box(Vector3(0.08, 0.2, 0.06)), Vector3(0, 0.18, -0.14), Color("e8aa1c"), Vector3.ONE, Vector3(-0.6, 0, 0))
	else:   # a big zig-zag bolt tail that crackles
		var segs := [[0.06, -0.05, 0.6], [0.2, -0.16, -0.6], [0.34, -0.26, 0.6], [0.48, -0.36, -0.5]]
		for k in segs.size():
			var sg: Array = segs[k]
			var tb := part(tail, box(Vector3(0.1 + stage * 0.02, 0.2, 0.07)), Vector3(0, sg[0], sg[1]), Y.darkened(0.08) if k % 2 == 0 else BLUE, Vector3.ONE, Vector3(sg[2], 0, 0), true, 0.0 if k % 2 == 0 else 1.0)
			if k % 2 == 1:
				tb.set_meta("base", tb.scale)
				p.glow.append(tb)
	p["tail"] = tail
	if stage >= 1:   # crackling sparks round it
		var o := piv(b, Vector3(0, 0.5, 0))
		p.orbit.append(o)
		for k in 4 + stage * 2:
			var a := k * TAU / (4 + stage * 2)
			var sp := part(o, box(Vector3(0.03, 0.12, 0.03)), Vector3(cos(a) * (0.5 + stage * 0.1), sin(a * 3) * 0.1, sin(a) * (0.5 + stage * 0.1)), BLUE, Vector3.ONE, Vector3(0, 0, 0.6), false, 1.6)
			sp.set_meta("base", sp.scale)
			p.glow.append(sp)
	if stage == 2:   # MEGA: a crown of bolts and gold armour
		var crown := piv(core, Vector3(0, 0.62, 0))
		p.orbit.append(crown)
		for k in 6:
			var a := k * TAU / 6
			var cb := part(crown, cyl(0.0, 0.05, 0.18, 4), Vector3(cos(a) * 0.18, 0, sin(a) * 0.18), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 1.6)
			cb.set_meta("base", cb.scale)
			p.glow.append(cb)
		for s in [-1, 1]:
			part(core, sph(0.13), Vector3(s * 0.33, 0.1, 0.05), Color("ffd23a"), Vector3(0.5, 0.8, 1.1), Vector3(0, 0, s * 0.4))


static func _grumbler(b: Node3D, p: Dictionary) -> void:
	var PURPLE := Color("8a5bc4")
	for s in [-1, 1]:
		var foot := piv(b, Vector3(s * 0.2, 0.07, 0.05))
		part(foot, sph(0.13), Vector3.ZERO, Color("4a2f66"), Vector3(1, 0.6, 1.3))
		p["legL" if s < 0 else "legR"] = foot
	var core := piv(b, Vector3(0, 0.47, 0))
	p["core"] = core
	part(core, sph(0.42), Vector3.ZERO, PURPLE)
	part(core, sph(0.1), Vector3(-0.17, 0.2, 0.3), Color("a77ddb"), Vector3(1.4, 0.8, 0.5), Vector3.ZERO, false)
	part(core, cyl(0.0, 0.1, 0.3, 10), Vector3(0, 0.5, 0), Color("f2e7d0"))
	eyes(core, 0.06, 0.34, 0.14, 0.09, true)
	part(core, cyl(0.0, 0.035, 0.08, 6), Vector3(0.06, -0.14, 0.38), Color.WHITE, Vector3.ONE, Vector3(PI, 0, 0), false)


static func _skelly(b: Node3D, p: Dictionary) -> void:
	var BONE := Color("f1eee4")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.1, 0.62, 0))
		part(leg, cap(0.045, 0.58), Vector3(0, -0.29, 0), BONE)
		part(leg, sph(0.07), Vector3(0, -0.58, 0.05), BONE, Vector3(1, 0.6, 1.5))
		p["legL" if s < 0 else "legR"] = leg
	part(b, cap(0.04, 0.5), Vector3(0, 0.92, -0.03), BONE)
	for i in 3:
		part(b, cap(0.03, 0.34 - i * 0.04), Vector3(0, 1.05 - i * 0.1, 0.02), BONE, Vector3.ONE, Vector3(0, 0, PI / 2))
	part(b, cyl(0.15, 0.12, 0.08), Vector3(0, 0.66, 0), BONE)
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * 0.2, 1.15, 0))
		part(arm, cap(0.04, 0.48), Vector3(0, -0.22, 0), BONE)
		p["armL" if s < 0 else "armR"] = arm
	# bow in the left hand
	var bow := piv(p.armL, Vector3(0, -0.45, 0.05))
	for i in 5:
		var a := -0.9 + i * 0.45
		part(bow, box(Vector3(0.05, 0.2, 0.05)), Vector3(0, sin(a) * 0.38, cos(a) * 0.14), Color("8a5a2b"), Vector3.ONE, Vector3(-a * 0.6, 0, 0))
	part(bow, cyl(0.006, 0.006, 0.76, 4), Vector3(0, 0, 0.0), Color("dddddd"), Vector3.ONE, Vector3.ZERO, false)
	p["bow"] = bow
	var head := piv(b, Vector3(0, 1.22, 0))
	p["head"] = head
	part(head, sph(0.2), Vector3(0, 0.16, 0), BONE)
	part(head, box(Vector3(0.22, 0.09, 0.18)), Vector3(0, 0.0, 0.06), BONE)
	for s in [-1, 1]:
		part(head, sph(0.055), Vector3(s * 0.08, 0.17, 0.17), INK, Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
	part(head, sph(0.022), Vector3(0.08, 0.18, 0.2), Color("ff5a4a"), Vector3.ONE, Vector3.ZERO, false, 2.0)


static func _kragjr(b: Node3D, p: Dictionary) -> void:
	var GREEN := Color("59c25a")
	var POT := Color("8a5bc4")
	# the hover-pot (open bowl) with a yellow band and a propeller underneath
	part(b, hemi(0.82), Vector3(0, 0.85, 0), POT, Vector3(1, 0.85, 1), Vector3(PI, 0, 0))
	part(b, cyl(0.84, 0.84, 0.14, 24), Vector3(0, 0.84, 0), Color("ffcf33"))
	for i in 6:
		var a := i * TAU / 6
		part(b, sph(0.06), Vector3(sin(a) * 0.82, 0.84, cos(a) * 0.82), Color("ffcf33"))
	part(b, cyl(0.05, 0.05, 0.2, 8), Vector3(0, 0.1, 0), Color("7c8794"))
	var prop := piv(b, Vector3(0, 0.02, 0))
	for s in [-1, 1]:
		part(prop, box(Vector3(0.75, 0.03, 0.14)), Vector3(s * 0.38, 0, 0), Color("c9d3dc"), Vector3.ONE, Vector3(0.25 * s, 0, 0))
	p["prop"] = prop
	# the little dragon in it
	var kid := piv(b, Vector3(0, 0.95, 0))
	p["core"] = kid
	part(kid, sph(0.32), Vector3(0, 0.2, 0), GREEN)
	for s in [-1, 1]:
		var arm := piv(kid, Vector3(s * 0.3, 0.32, 0.05))
		part(arm, cap(0.07, 0.3), Vector3(0, -0.1, 0.06), GREEN, Vector3.ONE, Vector3(0.6, 0, 0))
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(kid, Vector3(0, 0.62, 0))
	p["head"] = head
	part(head, sph(0.36), Vector3.ZERO, GREEN)
	part(head, sph(0.2), Vector3(0, -0.08, 0.3), Color("8be08a"), Vector3(1.2, 0.8, 1))
	for s in [-1, 1]:
		part(head, sph(0.025), Vector3(s * 0.07, -0.04, 0.48), INK, Vector3.ONE, Vector3.ZERO, false)
	eyes(head, 0.1, 0.27, 0.13, 0.085)
	part(head, box(Vector3(0.16, 0.04, 0.04)), Vector3(-0.13, 0.25, 0.28), INK, Vector3.ONE, Vector3(0, 0, 0.4), false)
	part(head, box(Vector3(0.16, 0.04, 0.04)), Vector3(0.13, 0.25, 0.28), INK, Vector3.ONE, Vector3(0, 0, -0.4), false)
	for i in 4:
		var a := -0.5 + i * 0.4
		part(head, cyl(0.0, 0.09, 0.26, 8), Vector3(0, 0.3 + cos(a) * 0.05, -0.05 + sin(a) * 0.3), Color("ff8c2a"), Vector3.ONE, Vector3(-a * 1.2 - 0.3, 0, 0))


# ------------------------------------------------------------------ animation
## Poses the model of an actor for this frame from its animation name and timer.
static func pose(a, dt: float) -> void:
	var toy: Node3D = a.model
	var p: Dictionary = toy.get_meta("p")
	var kind: String = toy.get_meta("kind")
	var t: float = a.anim_t
	var anim: String = a.anim
	var b: Node3D = p.body
	# turn to face where we're going (a little toward the camera so you see faces)
	var f: Vector3 = a.facing
	var yaw0: float = toy.rotation.y
	if f.length() > 0.1:
		var fv: Vector3 = f + Actor.view_back * 0.55
		var want := atan2(fv.x, fv.z)
		toy.rotation.y = lerp_angle(toy.rotation.y, want, 1 - exp(-dt * 12))
	# how fast we're going and turning: lean forward when running, bank into turns
	var spd := Vector2(a.vel.x, a.vel.z).length()
	var turning := wrapf(toy.rotation.y - yaw0, -PI, PI) / maxf(dt, 0.001)
	var moving: bool = anim in ["run", "walk"]
	var lean_to := clampf(spd / 7.0, 0.0, 1.5) * 0.13 if moving else 0.0
	var roll_to := clampf(-turning * 0.05, -0.3, 0.3) * clampf(spd / 4.0, 0.0, 1.0)
	var ease_k := 1 - exp(-dt * 10)
	p["lean"] = lerpf(p.get("lean", 0.0), lean_to, ease_k)
	p["roll"] = lerpf(p.get("roll", 0.0), roll_to, ease_k)
	# landing recovery (knees give a little after a big fall) and skids (a sharp stop from a run)
	var was_vy: float = p.get("vy", 0.0)
	var was_spd: float = p.get("spd", 0.0)
	if was_vy < -6.0 and absf(a.vel.y) < 1.0 and anim not in ["jump", "fall", "slam", "long", "dive"]:
		p["land_t"] = 0.2
	if was_spd > 5.5 and spd < 1.5 and anim not in ["run", "walk", "jump", "fall"]:
		p["skid_t"] = 0.28
	p["land_t"] = maxf(0.0, p.get("land_t", 0.0) - dt)
	p["skid_t"] = maxf(0.0, p.get("skid_t", 0.0) - dt)
	p["vy"] = a.vel.y
	p["spd"] = spd
	# somersault for double jumps / slams, and squash & stretch
	var sq: Vector2 = a.squash
	if anim == "jump" and a.vel.y > 5.0:   # stretch on the way up
		sq *= Vector2(0.93, 1.08)
	b.scale = Vector3(sq.x, sq.y, sq.x)
	b.position = Vector3.ZERO
	b.rotation.x = 0.0
	b.rotation.z = 0.0
	if a.spin_t > 0:   # front flip, back flip (Rocco's BACKFLIP) or side flip (SIDE FLIP)
		match a.flip:
			"back":
				b.rotation.x = -a._ease_spin() * TAU
			"side":
				b.rotation.z = a._ease_spin() * TAU
			_:
				b.rotation.x = a._ease_spin() * TAU
	b.rotation.x += p.lean
	b.rotation.z += p.roll
	b.rotation.y = 0.0
	# blink every few seconds (and keep the eyes shut while hurt)
	var clock: float = Time.get_ticks_msec() * 0.001 + p.seed
	var shut := fmod(clock, 3.3 + fmod(p.seed, 1.0)) < 0.12 or anim == "hurt"
	for e in p.eyes:
		e.scale.y = 0.15 if shut else 1.0
	if p.has("glow"):   # partner effects: glowing parts pulse, auras circle
		var pulse := 1.0 + sin(clock * 5.0) * 0.12
		for g in p.glow:
			if is_instance_valid(g):
				g.scale = (g.get_meta("base") as Vector3) * pulse
		for k in p.orbit.size():
			var o: Node3D = p.orbit[k]
			o.rotation.y = clock * (1.6 if k % 2 == 0 else -1.1)
		if p.has("flower"):
			p.flower.rotation.y = sin(clock * 0.8) * 0.3

	if p.has("spark"):   # BOOMER's fuse fizzles
		p.spark.scale = Vector3.ONE * (0.8 + absf(sin(clock * 17.0)) * 0.5)
	if p.has("star"):    # TWINKLE's star turns and twinkles
		p.star.rotation.y = clock * 1.5
	if p.has("nose"):    # RUDY's nose glows on and off
		p.nose.scale = Vector3.ONE * (0.9 + absf(sin(clock * 3.0)) * 0.3)
	if p.has("tail"):    # REXY wags his tail
		p.tail.rotation.y = sin(clock * 6.0) * 0.35
	toy.position.x = a.sprite.position.x   # the shake Krag Jr. does before a dive
	toy.visible = not (a.flash_t > 0 and int(a.flash_t * 20) % 2 == 1)
	for k in ["legL", "legR", "armL", "armR", "head"]:
		if p.has(k):
			p[k].rotation = Vector3.ZERO
	match kind:
		"rocco", "blocky", "skelly", "lucky", "alix", "petal", "spotty", "brawlo", "kiko", "bolt", "twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy":
			_pose_person(p, kind, anim, t)
			_pose_grab(a, p, t)
		"sparky", "sparky:1":
			_pose_sparky(p, anim, t)
		"mon":
			_pose_critter(p, anim, t)
		"grumbler":
			var s := sin(t * 10)
			p.legL.position.z = 0.05 + s * 0.1
			p.legR.position.z = 0.05 - s * 0.1
			p.core.rotation.z = s * 0.12
			if anim == "flat":
				b.scale = Vector3(1.5, 0.22, 1.5)
		"penguin":
			var s := sin(t * 9)
			p.core.rotation.z = s * 0.15
			p.legL.position.z = 0.1 + s * 0.08
			p.legR.position.z = 0.1 - s * 0.08
			if anim == "slide":
				b.rotation.x = PI / 2 * 0.95
				b.position.y = 0.3
				b.position.z = -0.1
			elif anim == "flat":
				b.scale = Vector3(1.5, 0.22, 1.5)
		"scorpion":
			var s := sin(t * 14)
			p.legL.rotation.y = s * 0.3
			p.legR.rotation.y = -s * 0.3
			p.tail.rotation.x = -0.2 + sin(t * 3) * 0.1
			if anim == "aim":
				p.tail.rotation.x = 0.7
				p.core.position.z = -0.05
			elif anim == "flat":
				b.scale = Vector3(1.5, 0.22, 1.5)
		"kragjr", "drykragjr":
			p.prop.rotation.y += dt * 30
			b.position.y = sin(t * 3) * 0.06
			p.armL.rotation.x = -0.4 + sin(t * 6) * 0.4
			p.armR.rotation.x = -0.4 - sin(t * 6) * 0.4
			if anim == "angry":
				p.head.rotation.z = sin(t * 40) * 0.15
				p.armL.rotation.x = -2.6
				p.armR.rotation.x = -2.6
	if kind in FOES2:
		_pose_foe2(p, kind, anim, t)
	if p.has("boss"):
		_pose_boss(p, anim, t)
	if a.spin_t > 0:   # flip around the middle of the body (not around the feet)
		var mid := Vector3(0, a.height * 0.5, 0)
		b.position += mid - b.basis * mid


static func _pose_person(p: Dictionary, kind: String, anim: String, t: float) -> void:
	var b: Node3D = p.body
	var vy: float = p.get("vy", 0.0)
	for k in ["armL", "armR"]:
		p[k].rotation = Vector3.ZERO
	match anim:
		"run", "walk":
			var spd := 13.0 if anim == "run" else 7.0
			var s := sin(t * spd)
			var c := cos(t * spd)
			p.legL.rotation.x = s * 0.95
			p.legR.rotation.x = -s * 0.95
			p.armL.rotation.x = -s * 1.0 - 0.15   # arms swing opposite the legs, elbows a bit forward
			p.armR.rotation.x = s * 1.0 - 0.15
			p.armL.rotation.z = -0.12
			p.armR.rotation.z = 0.12
			b.position.y = absf(c) * 0.07           # bounce on every step
			b.rotation.y = s * 0.12                  # hips twist with the stride
			p.head.rotation.y = -s * 0.1             # the head stays looking ahead
			p.head.rotation.x = 0.06 - absf(c) * 0.05
		"jump":
			if vy > 3.0:   # going up: one knee up, one arm punching the sky
				p.legL.rotation.x = -1.1
				p.legR.rotation.x = 0.35
				p.armR.rotation.x = -2.9
				p.armL.rotation.x = 0.6
				p.armL.rotation.z = -0.5
				p.head.rotation.x = -0.15
			else:          # near the top: tuck in
				p.legL.rotation.x = -1.3
				p.legR.rotation.x = -1.0
				p.armL.rotation.x = -0.9
				p.armR.rotation.x = -0.9
				p.armL.rotation.z = -0.6
				p.armR.rotation.z = 0.6
				b.position.y = 0.12
		"fall":   # arms out like wings, legs reaching for the ground
			var w := sin(t * 14) * 0.15
			p.legL.rotation.x = 0.25
			p.legR.rotation.x = -0.35
			p.armL.rotation.z = -1.35 + w
			p.armR.rotation.z = 1.35 - w
			p.head.rotation.x = 0.2
		"slam", "flip", "backflip":   # tucked into a ball
			p.legL.rotation.x = -1.4
			p.legR.rotation.x = -1.4
			p.armL.rotation.x = -1.3
			p.armR.rotation.x = -1.3
			b.position.y = 0.25
		"long":   # LONG JUMP: stretched out flat, arms reaching forward, legs trailing
			b.rotation.x += 1.0
			b.position.z -= 0.42
			b.position.y = 0.25
			p.armL.rotation.x = -2.5
			p.armR.rotation.x = -2.5
			p.armL.rotation.z = -0.25
			p.armR.rotation.z = 0.25
			p.legL.rotation.x = 0.55
			p.legR.rotation.x = 0.9
			p.head.rotation.x = -0.75
		"dive", "slide":   # DIVE / belly slide: superman flat, arms out front
			b.rotation.x += 1.42
			b.position.z -= 0.62
			b.position.y = 0.3 if anim == "dive" else 0.22
			p.armL.rotation.x = -2.95
			p.armR.rotation.x = -2.95
			p.armL.rotation.z = -0.2
			p.armR.rotation.z = 0.2
			p.legL.rotation.x = 0.15 + (sin(t * 20) * 0.08 if anim == "slide" else 0.0)
			p.legR.rotation.x = 0.25
			p.head.rotation.x = -1.1
		"wallkick":   # WALL KICK: one leg kicking back, arms flung out
			p.legL.rotation.x = 1.2
			p.legR.rotation.x = -0.6
			p.armL.rotation.z = -1.7
			p.armR.rotation.z = 1.7
			p.armR.rotation.x = -0.6
			p.head.rotation.x = -0.25
			b.rotation.x -= 0.15
		"sideflip":   # SIDE FLIP: arms up, legs together
			p.armL.rotation.x = -2.9
			p.armR.rotation.x = -2.9
			p.armL.rotation.z = -0.3
			p.armR.rotation.z = 0.3
			p.legL.rotation.x = -0.3
			p.legR.rotation.x = -0.3
		"hurt":   # flinch back, head shaking
			p.armL.rotation.z = -2.2
			p.armR.rotation.z = 2.2
			p.head.rotation.x = -0.4
			p.head.rotation.z = sin(t * 30) * 0.15
			p.legL.rotation.x = 0.5
			b.rotation.x -= 0.25
		"win":   # a little dance: hop, wave one arm then the other, wiggle
			var beat := t * 5.0
			var side := 1.0 if int(beat / PI) % 2 == 0 else -1.0
			b.position.y = absf(sin(beat)) * 0.28
			b.rotation.z += sin(beat) * 0.12
			b.rotation.y = sin(t * 2.5) * 0.5
			p.armL.rotation.x = -2.9 if side > 0 else -0.4
			p.armR.rotation.x = -2.9 if side < 0 else -0.4
			p.armL.rotation.z = -0.3 + sin(t * 18) * 0.25 * (1 if side > 0 else 0)
			p.armR.rotation.z = 0.3 - sin(t * 18) * 0.25 * (1 if side < 0 else 0)
			p.legL.rotation.x = -absf(sin(beat)) * 0.6
			p.head.rotation.z = sin(beat) * 0.2
		"mine":   # wind up, strike hard, follow through
			var ph := fmod(t, 0.3) / 0.3
			var arm := 0.0
			var bend := 0.0
			if ph < 0.4:
				arm = lerpf(-0.8, -3.0, ease(ph / 0.4, 0.6))
				bend = lerpf(0.0, -0.12, ph / 0.4)
			elif ph < 0.6:
				arm = lerpf(-3.0, 0.8, ease((ph - 0.4) / 0.2, 2.5))
				bend = lerpf(-0.12, 0.3, (ph - 0.4) / 0.2)
			else:
				arm = lerpf(0.8, -0.8, ease((ph - 0.6) / 0.4, 0.5))
				bend = lerpf(0.3, 0.0, (ph - 0.6) / 0.4)
			p.armR.rotation.x = arm
			p.armL.rotation.x = arm * 0.5 - 0.3
			b.rotation.x += bend
			p.legL.rotation.x = -0.25
			p.legR.rotation.x = 0.2
		"aim":
			p.armL.rotation.x = -1.55
			p.armR.rotation.x = -1.5
			p.armR.rotation.y = 0.5
			p.head.rotation.y = 0.2
		_:   # idle: breathing, arms swaying, looking around now and then
			var br := sin(t * 2.6)
			b.position.y = br * 0.012
			b.scale.y *= 1.0 + br * 0.015
			p.armL.rotation.z = -0.12 - br * 0.05
			p.armR.rotation.z = 0.12 + br * 0.05
			var look := fmod(t, 6.0)
			var hy := 0.0
			if look > 2.0 and look < 3.4:
				hy = 0.45
			elif look > 4.0 and look < 5.2:
				hy = -0.4
			p.head.rotation.y = lerpf(p.get("head_y", 0.0), hy, 0.08)
			p["head_y"] = p.head.rotation.y
			p.head.rotation.x = br * 0.03
			# now and then a big stretch (arms up, up on the toes), so standing still looks alive
			var st := fmod(t + p.get("seed", 0.0) * 3.0, 11.0)
			if st > 8.6 and st < 10.0:
				var k := sin((st - 8.6) / 1.4 * PI)
				p.armL.rotation.x = -2.8 * k
				p.armR.rotation.x = -2.8 * k
				p.armL.rotation.z = -0.12 - 0.35 * k
				p.armR.rotation.z = 0.12 + 0.35 * k
				b.position.y += 0.05 * k
				b.scale.y *= 1.0 + 0.04 * k
				p.head.rotation.x = -0.25 * k
	var sk: float = p.get("skid_t", 0.0)
	if sk > 0 and anim not in ["run", "walk", "jump", "fall"]:   # skidding to a stop: lean back, arms out
		var k := sk / 0.28
		b.rotation.x -= 0.32 * k
		p.armL.rotation.z = -1.1 * k
		p.armR.rotation.z = 1.1 * k
		p.legL.rotation.x = -0.5 * k
		p.legR.rotation.x = 0.3 * k
	var ld: float = p.get("land_t", 0.0)
	if ld > 0 and anim not in ["jump", "fall"]:   # landed hard: knees bend, arms swing down
		var k := sin(ld / 0.2 * PI)
		b.position.y -= 0.09 * k
		b.scale.y *= 1.0 - 0.07 * k
		p.legL.rotation.x -= 0.45 * k
		p.legR.rotation.x -= 0.45 * k
		p.armL.rotation.z -= 0.4 * k
		p.armR.rotation.z += 0.4 * k
	if kind in ["blocky", "alix"] and anim != "mine":
		p.armR.rotation.x -= 0.5   # holds the pickaxe up a bit


static func _pose_sparky(p: Dictionary, anim: String, t: float) -> void:
	var b: Node3D = p.body
	match anim:
		"run":   # boing boing: squashes when it lands, ears flop behind
			var hop := absf(sin(t * 14))
			b.position.y = hop * 0.16
			b.scale.y *= 0.88 + hop * 0.16
			b.scale.x *= 1.08 - hop * 0.1
			p.legL.position.z = 0.06 + sin(t * 14) * 0.12
			p.legR.position.z = 0.06 - sin(t * 14) * 0.12
			p.tail.rotation.x = sin(t * 14) * 0.3
			p.antL.rotation.x = -0.3 - hop * 0.3
			p.antR.rotation.x = -0.3 - hop * 0.3
		"jump", "fall":
			b.position.y = 0.05
			p.core.rotation.x = -0.25
			p.legL.position.z = -0.05
			p.legR.position.z = 0.15
		"zap", "hurt":
			var s := 1.0 + sin(t * 50) * 0.06
			p.core.scale = Vector3(s, s, s)
			p.antL.rotation.z = sin(t * 40) * 0.4
			p.antR.rotation.z = -sin(t * 40) * 0.4
			return
		"win":
			b.position.y = absf(sin(t * 7)) * 0.35
		_:
			b.position.y = sin(t * 3) * 0.02
			b.scale.y *= 1.0 + sin(t * 3) * 0.025
			p.antL.rotation.z = sin(t * 2.5) * 0.15
			p.antR.rotation.z = -sin(t * 2.5 + 0.5) * 0.15
			p.antL.rotation.x = 0.0
			p.antR.rotation.x = 0.0
			p.tail.rotation.x = sin(t * 4) * 0.2
			var hop := fmod(t, 6.0)
			if hop > 5.5:   # bounces in place now and then
				b.position.y = sin((hop - 5.5) / 0.5 * PI) * 0.2
	p.core.scale = Vector3.ONE
	p.core.rotation.x = 0.0 if anim != "jump" and anim != "fall" else p.core.rotation.x


# ------------------------------------------------------------------ props
static func prop(kind: String, size: float) -> Node3D:
	var r := Node3D.new()
	_scenery = kind.begins_with("tree") or kind.begins_with("hill") or kind in ["bush", "cloud", "palm", "desert_rock", "snowpile", "cactus_a"]
	match kind:
		"tree_a", "tree_b", "tree_c":
			var greens := {"tree_a": Color("4fb35a"), "tree_b": Color("3b9d52"), "tree_c": Color("7fbf3f")}
			var g: Color = greens[kind]
			var k := size / 4.0
			part(r, cyl(0.13 * k, 0.2 * k, 2.0 * k, 10), Vector3(0, 1.0 * k, 0), Color("8a5a35"))
			part(r, sph(0.95 * k), Vector3(0, 2.55 * k, 0), g)
			part(r, sph(0.7 * k), Vector3(-0.65 * k, 2.15 * k, 0.2 * k), g)
			part(r, sph(0.7 * k), Vector3(0.65 * k, 2.2 * k, -0.1 * k), g)
			part(r, sph(0.5 * k), Vector3(0.1 * k, 3.2 * k, 0.1 * k), g.lightened(0.2))
			for i in 3:
				var a := i * 2.1
				part(r, sph(0.1 * k), Vector3(sin(a) * 0.75 * k, 2.4 * k + i * 0.2 * k, cos(a) * 0.75 * k), Color("ff6a7a"))
		"bush":
			for x in [-0.25, 0.0, 0.25]:
				part(r, sph(0.25 + (0.08 if x == 0.0 else 0.0)), Vector3(x, 0.2, 0), Color("53b85c"))
		"flower_pink", "flower_blue", "flower_white":
			var cols := {"flower_pink": Color("ff8fc0"), "flower_blue": Color("7fb8ff"), "flower_white": Color("ffffff")}
			part(r, cyl(0.015, 0.015, 0.35, 5), Vector3(0, 0.17, 0), Color("3f9a48"), Vector3.ONE, Vector3.ZERO, false)
			part(r, sph(0.09), Vector3(0, 0.38, 0), cols[kind], Vector3(1, 0.6, 1))
			part(r, sph(0.04), Vector3(0, 0.42, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"cloud":
			var k := size / 3.0
			for c in [[0.0, 0.0, 1.0], [-1.0, -0.2, 0.75], [1.0, -0.15, 0.8], [0.4, 0.45, 0.65]]:
				part(r, sph(c[2] * k), Vector3(c[0] * k, c[1] * k, 0), Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 0.35)
		"pine_a", "pine_b":
			var k := size / 4.0
			var g := Color("2f7a52") if kind == "pine_a" else Color("3a8a5a")
			part(r, cyl(0.12 * k, 0.16 * k, 1.0 * k, 8), Vector3(0, 0.5 * k, 0), Color("6b4226"))
			for i in 3:
				var w := (1.1 - i * 0.3) * k
				part(r, cyl(0.0, w, 1.2 * k, 10), Vector3(0, (1.3 + i * 0.75) * k, 0), g)
				part(r, cyl(0.0, w * 0.85, 0.35 * k, 10), Vector3(0, (1.55 + i * 0.75) * k, 0), Color("f4f8ff"), Vector3.ONE, Vector3.ZERO, false)
		"snowman":
			var k := size / 2.0
			part(r, sph(0.42 * k), Vector3(0, 0.4 * k, 0), Color("f4f8ff"))
			part(r, sph(0.3 * k), Vector3(0, 1.0 * k, 0), Color("f4f8ff"))
			part(r, sph(0.22 * k), Vector3(0, 1.45 * k, 0), Color("f4f8ff"))
			part(r, cyl(0.0, 0.05 * k, 0.25 * k, 6), Vector3(0, 1.45 * k, 0.28 * k), Color("ff8a1f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			for sx in [-0.08, 0.08]:
				part(r, sph(0.035 * k), Vector3(sx * k, 1.52 * k, 0.19 * k), INK, Vector3.ONE, Vector3.ZERO, false)
			part(r, cyl(0.16 * k, 0.16 * k, 0.22 * k, 12), Vector3(0, 1.7 * k, 0), Color("2b2233"))
			part(r, cyl(0.26 * k, 0.26 * k, 0.04 * k, 12), Vector3(0, 1.6 * k, 0), Color("2b2233"))
			part(r, cyl(0.24 * k, 0.24 * k, 0.08 * k, 12), Vector3(0, 1.25 * k, 0), Color("e8413b"))
		"snowpile":
			for c in [[-0.2, 0.14, 0.22], [0.18, 0.12, 0.2], [0.0, 0.2, 0.25]]:
				part(r, sph(c[2]), Vector3(c[0], c[1], 0), Color("f4f8ff"), Vector3(1.3, 0.8, 1))
		"cactus_a", "cactus_b":
			var k := size / (4.0 if kind == "cactus_a" else 1.6)
			var g := Color("4fa85a")
			part(r, cap(0.22 * k, 2.2 * k), Vector3(0, 1.1 * k, 0), g)
			if kind == "cactus_a":
				for sx in [-1, 1]:
					part(r, cap(0.13 * k, 0.6 * k), Vector3(sx * 0.42 * k, 1.0 * k + (0.2 * k if sx > 0 else 0.0), 0), g, Vector3.ONE, Vector3(0, 0, sx * PI / 2))
					part(r, cap(0.13 * k, 0.7 * k), Vector3(sx * 0.62 * k, 1.35 * k + (0.2 * k if sx > 0 else 0.0), 0), g)
				part(r, sph(0.12 * k), Vector3(0, 2.25 * k, 0), Color("ff6fa8"))
		"palm":
			var k := size / 4.0
			for i in 5:
				part(r, cyl(0.13 * k, 0.16 * k, 0.65 * k, 8), Vector3(i * 0.06 * k, (0.32 + i * 0.6) * k, 0), Color("a8743f"), Vector3.ONE, Vector3(0, 0, -0.06 * i))
			for i in 6:
				var a := i * TAU / 6
				part(r, sph(0.55 * k), Vector3(0.3 * k + cos(a) * 0.55 * k, 3.05 * k - 0.15 * k, sin(a) * 0.55 * k), Color("3fae4a"), Vector3(1.4, 0.18, 0.5), Vector3(0, -a, -0.35))
			for i in 3:
				part(r, sph(0.12 * k), Vector3(0.3 * k + cos(i * 2.1) * 0.15 * k, 2.85 * k, sin(i * 2.1) * 0.15 * k), Color("8a5a35"))
		"desert_rock":
			part(r, sph(0.3), Vector3(0, 0.18, 0), Color("c4925a"), Vector3(1.3, 0.75, 1))
			part(r, sph(0.18), Vector3(0.25, 0.12, 0.1), Color("b07a48"), Vector3(1.2, 0.8, 1))
		"rocket":
			var k := size / 3.0
			var body := piv(r, Vector3.ZERO)
			body.scale = Vector3.ONE * k
			r.set_meta("body", body)
			part(body, cyl(0.42, 0.48, 1.4, 20), Vector3(0, 1.0, 0), Color("f4f4f8"))
			part(body, cyl(0.0, 0.42, 0.8, 20), Vector3(0, 2.1, 0), Color("e8413b"))
			part(body, cyl(0.48, 0.36, 0.3, 20), Vector3(0, 0.2, 0), Color("e8413b"))
			part(body, cyl(0.2, 0.2, 0.06, 16), Vector3(0, 1.25, 0.44), Color("5ab4ff"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.4)
			star_badge(body, Vector3(0, 0.75, 0.47), 0.12)
			for i in 3:
				var a := i * TAU / 3
				var fin := part(body, box(Vector3(0.06, 0.6, 0.5)), Vector3(sin(a) * 0.5, 0.35, cos(a) * 0.5), Color("e8413b"))
				fin.rotation.y = a
			var flame := piv(body, Vector3(0, -0.05, 0))
			_flame(flame, Vector3(0, -0.55, 0), 0.5)
			flame.rotation.x = PI
			r.set_meta("flame", flame)
		"hill_snow", "hill_sand":
			part(r, hemi(size * 0.6), Vector3.ZERO, Color("eef4fc") if kind == "hill_snow" else Color("e8c47e"), Vector3(1.4, 1.2, 0.6), Vector3.ZERO, false)
		"hill_a", "hill_b", "hill_c":
			var cols := {"hill_a": Color("7cc96a"), "hill_b": Color("5fb46a"), "hill_c": Color("a4d36f")}
			part(r, hemi(size * 0.6), Vector3.ZERO, cols[kind], Vector3(1.4, 1.2, 0.6), Vector3.ZERO, false)
		"coin":
			var c := piv(r, Vector3(0, 0.35, 0))
			part(c, cyl(0.28, 0.28, 0.07, 20), Vector3.ZERO, Color("ffcf33"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.25)
			star_badge(c, Vector3(0, 0, 0.04), 0.13)
		"heart":
			for s in [-1, 1]:
				part(r, sph(0.18), Vector3(s * 0.14, 0.45, 0), Color("ff4f6d"))
			part(r, cyl(0.0, 0.3, 0.38, 4), Vector3(0, 0.27, 0), Color("ff4f6d"), Vector3(1, 1, 0.6), Vector3(PI, PI / 4, 0))
		"flag":
			var k := size / 4.0
			part(r, cyl(0.05 * k, 0.05 * k, 3.8 * k, 8), Vector3(0, 1.9 * k, 0), Color("e6e6ee"))
			part(r, sph(0.13 * k), Vector3(0, 3.85 * k, 0), Color("ffcf33"))
			var pm := PrismMesh.new()
			pm.size = Vector3(1.0 * k, 0.8 * k, 0.05)
			part(r, pm, Vector3(0.52 * k, 3.3 * k, 0), Color("3fc06a"), Vector3.ONE, Vector3(0, 0, -PI / 2))
		"sign":
			part(r, box(Vector3(0.12, 1.0, 0.12)), Vector3(0, 0.5, 0), Color("8a5a35"))
			part(r, box(Vector3(2.0, 1.0, 0.1)), Vector3(0, 1.35, 0), Color("c98d55"))
		"shot_water":
			part(r, sph(0.16), Vector3(0, 0.25, 0), Color("5ab4ff"), Vector3(1, 1, 1.3), Vector3.ZERO, false, 1.0)
			part(r, sph(0.07), Vector3(0.04, 0.29, 0.1), Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 1.0)
		"shot_fire":
			part(r, sph(0.2), Vector3(0, 0.27, 0), Color("ff7a2a"), Vector3.ONE, Vector3.ZERO, false, 1.6)
			part(r, sph(0.12), Vector3(0, 0.27, 0.1), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"shot_boomer":   # a BOOMERANG FLOWER boomerang: a green V with yellow tips
			for s9 in [-1.0, 1.0]:
				part(r, box(Vector3(0.34, 0.07, 0.12)), Vector3(s9 * 0.12, 0.25, -0.02), Color("3fbf5f"), Vector3.ONE, Vector3(0, s9 * 0.6, 0))
				part(r, box(Vector3(0.1, 0.075, 0.125)), Vector3(s9 * 0.23, 0.25, -0.1), Color("ffe36a"), Vector3.ONE, Vector3(0, s9 * 0.6, 0), false)
		"shot_gold":   # a GOLD FLOWER ball: shiny gold with a twinkle
			part(r, sph(0.2), Vector3(0, 0.27, 0), Color("ffc21a"), Vector3.ONE, Vector3.ZERO, false, 1.2)
			part(r, sph(0.08), Vector3(-0.06, 0.34, 0.12), Color("fffbe0"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"shot_bomb":   # a BOOM FLOWER bomb: blue-black ball, cap, fuse and a spark
			part(r, sph(0.2), Vector3(0, 0.25, 0), Color("2e3f8a"))
			part(r, sph(0.07), Vector3(-0.07, 0.33, 0.12), Color("9fc4ff"), Vector3.ONE, Vector3.ZERO, false)
			part(r, cyl(0.06, 0.07, 0.06, 8), Vector3(0, 0.46, 0), Color("8a8e96"), Vector3.ONE, Vector3.ZERO, false)
			part(r, cyl(0.015, 0.015, 0.1, 5), Vector3(0, 0.53, 0), Color("c49a6a"), Vector3.ONE, Vector3.ZERO, false)
			part(r, sph(0.05), Vector3(0, 0.6, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 1.5)
		"shot_rock":
			part(r, sph(0.2), Vector3(0, 0.25, 0), Color("8a7a6a"), Vector3(1, 0.85, 1))
			part(r, sph(0.08), Vector3(0.08, 0.32, 0.12), Color("b0a090"), Vector3.ONE, Vector3.ZERO, false)
		"shot_shadow":
			part(r, sph(0.2), Vector3(0, 0.25, 0), Color("5a3f9e"), Vector3.ONE, Vector3.ZERO, false, 1.2)
			part(r, sph(0.12), Vector3(0, 0.25, 0.1), Color("2b1f50"), Vector3.ONE, Vector3.ZERO, false)
		"shot_orb":
			part(r, sph(0.19), Vector3(0, 0.25, 0), Color("e05fb0"), Vector3.ONE, Vector3.ZERO, false, 1.6)
			part(r, sph(0.1), Vector3(0, 0.25, 0.1), Color("ffc0e8"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"shot_snow":   # SNOWY's snowball
			part(r, sph(0.2), Vector3(0, 0.25, 0), Color("f4faff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
			part(r, sph(0.08), Vector3(-0.07, 0.32, 0.12), Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 0.8)
		"shot_ice":
			part(r, cyl(0.0, 0.12, 0.22, 4), Vector3(0, 0.36, 0), Color("9ae6fa"), Vector3.ONE, Vector3.ZERO, false, 1.0)
			part(r, cyl(0.12, 0.0, 0.22, 4), Vector3(0, 0.14, 0), Color("9ae6fa"), Vector3.ONE, Vector3.ZERO, false, 1.0)
		"shot_sparkle":
			for k in 5:
				var a := k * TAU / 5
				part(r, sph(0.07), Vector3(cos(a) * 0.12, 0.25 + sin(a) * 0.12, 0), Color("ff8fc8"), Vector3.ONE, Vector3.ZERO, false, 1.8)
			part(r, sph(0.08), Vector3(0, 0.25, 0), Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 2.0)
		"shot_goo":
			part(r, sph(0.19), Vector3(0, 0.24, 0), Color("a45bd6"), Vector3(1, 0.85, 1), Vector3.ZERO, false, 1.0)
			part(r, sph(0.09), Vector3(0.05, 0.3, 0.1), Color("9cff4a"), Vector3.ONE, Vector3.ZERO, false, 1.4)
			part(r, sph(0.05), Vector3(-0.08, 0.2, 0.12), Color("9cff4a"), Vector3.ONE, Vector3.ZERO, false, 1.4)
		"shot_spike":
			part(r, cyl(0.0, 0.07, 0.42, 6), Vector3(0, 0.25, 0), Color("dfe8ff"), Vector3.ONE, Vector3(0, 0, -PI / 2), false, 0.6)
			part(r, sph(0.07), Vector3(-0.18, 0.25, 0), Color("8f9bb0"), Vector3.ONE, Vector3.ZERO, false)
		"shot_punch":
			part(r, sph(0.2), Vector3(0, 0.25, 0), Color("e8413b"), Vector3(1.1, 1, 1), Vector3.ZERO, false, 0.4)
			part(r, cyl(0.12, 0.12, 0.08, 10), Vector3(-0.2, 0.25, 0), Color.WHITE, Vector3.ONE, Vector3(0, 0, PI / 2), false)
			part(r, sph(0.09), Vector3(0.05, 0.36, 0.1), Color("ff7a70"), Vector3.ONE, Vector3.ZERO, false, 0.4)
		"shot_note":
			part(r, sph(0.1), Vector3(-0.04, 0.16, 0), Color("8a5bc4"), Vector3(1.3, 0.9, 0.7), Vector3.ZERO, false, 1.2)
			part(r, box(Vector3(0.035, 0.3, 0.035)), Vector3(0.07, 0.3, 0), Color("8a5bc4"), Vector3.ONE, Vector3.ZERO, false, 1.2)
			part(r, box(Vector3(0.12, 0.05, 0.035)), Vector3(0.12, 0.43, 0), Color("8a5bc4"), Vector3.ONE, Vector3(0, 0, -0.4), false, 1.2)
		"spark":
			part(r, sph(0.17), Vector3(0, 0.25, 0), Color("54c8ff"), Vector3.ONE, Vector3.ZERO, false, 2.0)
			part(r, sph(0.09), Vector3(0, 0.25, 0.1), Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 2.0)
		"arrow":
			var a := piv(r, Vector3(0, 0.15, 0))
			part(a, cyl(0.02, 0.02, 0.6, 6), Vector3.ZERO, Color("7a4a22"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			part(a, cyl(0.0, 0.05, 0.12, 6), Vector3(0, 0, 0.35), Color("b8c4cf"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
			r.set_meta("aim", a)
		"spikeball":
			var c := piv(r, Vector3(0, 0.4, 0))
			part(c, sph(0.28), Vector3.ZERO, Color("4b4f63"))
			for d in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var sp := part(c, cyl(0.0, 0.09, 0.22, 6), d * 0.33, Color("e8e8ee"))
				if d != Vector3.UP and d != Vector3.DOWN:
					sp.look_at_from_position(d * 0.33, d * 2.0, Vector3.UP if absf(d.y) < 0.5 else Vector3.RIGHT)
					sp.rotate_object_local(Vector3.RIGHT, -PI / 2)
				elif d == Vector3.DOWN:
					sp.rotation.x = PI
		"dennis":
			var TAN := Color("d9a05b")
			part(r, cap(0.17, 0.7), Vector3(0, 0.45, 0), TAN, Vector3.ONE, Vector3(0, 0, PI / 2))
			for x in [-0.22, 0.22]:
				for z in [-0.09, 0.09]:
					part(r, cap(0.05, 0.3), Vector3(x, 0.17, z), Color("c48a4a"))
			part(r, sph(0.2), Vector3(0.4, 0.68, 0), TAN)
			part(r, sph(0.09), Vector3(0.58, 0.64, 0), TAN)
			part(r, sph(0.04), Vector3(0.66, 0.66, 0), INK, Vector3.ONE, Vector3.ZERO, false)
			for z in [-0.14, 0.14]:
				part(r, sph(0.09), Vector3(0.36, 0.72, z), Color("8a5a35"), Vector3(0.6, 1.6, 0.5))
			part(r, cyl(0.03, 0.03, 0.3, 6), Vector3(-0.42, 0.62, 0), Color("c48a4a"), Vector3.ONE, Vector3(0, 0, 0.8))
	bake(r, "%s|%.2f" % [kind, size])
	r.set_meta("kind", kind)
	# little things aren't drawn from far away (they'd be a few dots in the mist)
	var far := 0.0
	if kind.begins_with("flower") or kind in ["bush", "snowpile", "desert_rock"]:
		far = 55.0
	elif kind in ["coin", "heart"]:
		far = 75.0
	if far > 0:
		for mi in _all_meshes(r):
			mi.visibility_range_end = far
			mi.visibility_range_end_margin = 4.0
	for mi in _all_meshes(r):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind.begins_with("tree") or kind.begins_with("pine") or kind.begins_with("cactus") or kind in ["flag", "sign", "snowman", "palm", "rocket"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind in ["tree_a", "tree_b", "tree_c", "palm", "cactus_a", "pine_a", "pine_b"] and lod_on:
		# far-away trees: a simple shape with no outline (a home has 200 trees: that was most of what a phone drew)
		for mi in _all_meshes(r):
			mi.visibility_range_end = TREE_FAR
			mi.visibility_range_end_margin = 4.0
		var far_n := _tree_far(kind, size)
		r.add_child(far_n)
		for mi in _all_meshes(far_n):
			mi.visibility_range_begin = TREE_FAR
			mi.visibility_range_begin_margin = 4.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scenery = false
	return r


const TREE_FAR := 40.0
static var lod_on := true


static func _lo_sph(r: float) -> Mesh:
	var k := "L%.3f" % r
	if not _meshes.has(k):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2
		m.radial_segments = 7
		m.rings = 3
		_meshes[k] = m
	return _meshes[k]


static func _tree_far(kind: String, size: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Far"
	var k := size / 4.0
	if kind == "palm":   # a bent trunk and three flat crossed leaves
		part(n, cyl(0.13 * k, 0.16 * k, 3.0 * k, 5), Vector3(0.13 * k, 1.5 * k, 0), Color("a8743f"), Vector3.ONE, Vector3(0, 0, -0.1), false)
		for i in 3:
			part(n, _lo_sph(1.0 * k), Vector3(0.3 * k, 2.92 * k, 0), Color("3fae4a"), Vector3(1.45, 0.14, 0.42), Vector3(0, i * TAU / 6.0, 0), false)
		bake(n, "far|%s|%.2f" % [kind, size])
		return n
	if kind == "cactus_a":   # a trunk and two bent arms, as plain 5-sided sticks
		var cg := Color("4fa85a")
		part(n, cyl(0.2 * k, 0.22 * k, 2.2 * k, 5), Vector3(0, 1.1 * k, 0), cg, Vector3.ONE, Vector3.ZERO, false)
		for sx in [-1, 1]:
			var up: float = 0.2 * k if sx > 0 else 0.0
			part(n, cyl(0.12 * k, 0.12 * k, 0.6 * k, 4), Vector3(sx * 0.42 * k, 1.0 * k + up, 0), cg, Vector3.ONE, Vector3(0, 0, PI / 2), false)
			part(n, cyl(0.12 * k, 0.12 * k, 0.7 * k, 4), Vector3(sx * 0.62 * k, 1.35 * k + up, 0), cg, Vector3.ONE, Vector3.ZERO, false)
		bake(n, "far|%s|%.2f" % [kind, size])
		return n
	if kind in ["pine_a", "pine_b"]:   # a trunk and three plain cones with snowy tips
		var pg := Color("2f7a52") if kind == "pine_a" else Color("3a8a5a")
		part(n, cyl(0.12 * k, 0.16 * k, 1.0 * k, 4), Vector3(0, 0.5 * k, 0), Color("6b4226"), Vector3.ONE, Vector3.ZERO, false)
		for i in 3:
			var w := (1.1 - i * 0.3) * k
			part(n, cyl(0.0, w, 1.2 * k, 6), Vector3(0, (1.3 + i * 0.75) * k, 0), pg, Vector3.ONE, Vector3.ZERO, false)
		part(n, cyl(0.0, 0.42 * k, 0.35 * k, 6), Vector3(0, 3.05 * k, 0), Color("f4f8ff"), Vector3.ONE, Vector3.ZERO, false)
		bake(n, "far|%s|%.2f" % [kind, size])
		return n
	var g: Color = {"tree_a": Color("4fb35a"), "tree_b": Color("3b9d52"), "tree_c": Color("7fbf3f")}[kind]
	part(n, cyl(0.13 * k, 0.2 * k, 2.0 * k, 5), Vector3(0, 1.0 * k, 0), Color("8a5a35"), Vector3.ONE, Vector3.ZERO, false)
	part(n, _lo_sph(0.95 * k), Vector3(0, 2.55 * k, 0), g, Vector3.ONE, Vector3.ZERO, false)
	part(n, _lo_sph(0.7 * k), Vector3(-0.65 * k, 2.15 * k, 0.2 * k), g, Vector3.ONE, Vector3.ZERO, false)
	part(n, _lo_sph(0.7 * k), Vector3(0.65 * k, 2.2 * k, -0.1 * k), g, Vector3.ONE, Vector3.ZERO, false)
	part(n, _lo_sph(0.5 * k), Vector3(0.1 * k, 3.2 * k, 0.1 * k), g.lightened(0.2), Vector3.ONE, Vector3.ZERO, false)
	bake(n, "far|%s|%.2f" % [kind, size])
	return n


# ------------------------------------------------------------------ partner creatures
## A four-legged partner (water turtle, grass dino, fire lizard), stage 0-2.
## Built facing +Z; each stage is bigger and adds features.
## The partners' bodies live in partner_looks.gd (every line has its own shape).
static func _critter(b: Node3D, p: Dictionary, line: String, stage: int, mega := false) -> void:
	PartnerLooks.build(b, p, line, stage, mega)


static func _flame_col(parent: Node3D, pos: Vector3, h: float, c: Color) -> void:
	part(parent, cyl(0.0, h * 0.45, h, 8), pos + Vector3(0, h * 0.5, 0), c, Vector3.ONE, Vector3.ZERO, true, 0.9)


static func _flame(parent: Node3D, pos: Vector3, h: float) -> void:
	part(parent, cyl(0.0, h * 0.45, h, 8), pos + Vector3(0, h * 0.5, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, true, 0.9)
	part(parent, cyl(0.0, h * 0.25, h * 0.6, 6), pos + Vector3(0, h * 0.4, 0.02), Color("ffe36a"), Vector3.ONE, Vector3.ZERO, false, 1.2)


static func _leaf(parent: Node3D, pos: Vector3, size: float, tilt: float) -> void:
	part(parent, sph(size), pos + Vector3(sin(tilt) * size * 0.6, size * 0.8, 0), Color("4fb35a"), Vector3(0.25, 1.0, 0.55), Vector3(0, 0, -tilt))


static func _pose_critter(p: Dictionary, anim: String, t: float) -> void:
	var b: Node3D = p.body
	var vy: float = p.get("vy", 0.0)
	if p.has("wingL"):   # wings flap: fast in the air, a little on the ground
		var air: bool = anim in ["jump", "fall"]
		var fl := sin(t * (22.0 if air else 6.0)) * (0.8 if air else 0.15)
		if anim == "run":
			fl = sin(t * 16.0) * 0.45
		p.wingL.rotation.z = fl
		p.wingR.rotation.z = -fl
	if p.has("floaty"):   # ghosts bob and sway in the air
		p.core.position.y = 0.5 + sin(t * 3.0) * 0.08
		p.core.rotation.z = sin(t * 1.7) * 0.08
	for k in ["backL", "backR"]:
		p[k].rotation = Vector3.ZERO
	p.tail.rotation = Vector3.ZERO
	p.head.rotation = Vector3.ZERO
	var hz: float = p.get("head_z", 0.34)
	p.head.position.z = hz
	p.core.rotation.x = 0.0
	p.core.scale = Vector3.ONE
	match anim:
		"run":   # a bouncy gallop: front and back legs out of step, body hops and squashes
			var s := sin(t * 14)
			var hop := absf(cos(t * 14))
			p.legL.rotation.x = s * 0.8
			p.backR.rotation.x = s * 0.8
			p.legR.rotation.x = -s * 0.8
			p.backL.rotation.x = -s * 0.8
			b.position.y = hop * 0.09
			b.scale.y *= 0.94 + hop * 0.1
			p.core.rotation.x = s * 0.06
			p.head.rotation.x = -s * 0.1
			p.tail.rotation.y = sin(t * 14) * 0.45
			p.tail.rotation.x = 0.2 * hop
		"jump", "fall":
			var up := vy > 0
			p.legL.rotation.x = -0.9 if up else -0.4
			p.legR.rotation.x = -0.9 if up else -0.4
			p.backL.rotation.x = 0.9 if up else 0.4
			p.backR.rotation.x = 0.9 if up else 0.4
			p.core.rotation.x = -0.2 if up else 0.15
			p.head.rotation.x = -0.25 if up else 0.15
			p.tail.rotation.x = 0.5 if up else -0.3
		"zap", "hurt":
			p.head.position.z = hz + absf(sin(t * 18)) * 0.08
			p.core.scale = Vector3.ONE * (1.0 + sin(t * 30) * 0.04)
			p.tail.rotation.y = sin(t * 30) * 0.4
		"win":   # happy hops and spins
			b.position.y = absf(sin(t * 7)) * 0.35
			b.rotation.y = t * 4.0
			p.tail.rotation.y = sin(t * 18) * 0.6
			p.head.rotation.x = -0.25
		_:   # idle: breathing, tail wagging, looking around, a little hop now and then
			var br := sin(t * 2.8)
			b.position.y = br * 0.012
			b.scale.y *= 1.0 + br * 0.02
			p.tail.rotation.y = sin(t * 5) * 0.4
			var look := fmod(t, 5.0)
			p.head.rotation.y = 0.4 if look > 1.5 and look < 2.6 else (-0.35 if look > 3.2 and look < 4.0 else 0.0)
			p.head.rotation.z = sin(t * 1.3) * 0.08
			var hop := fmod(t, 7.0)
			if hop > 6.4:   # a happy little hop
				b.position.y = sin((hop - 6.4) / 0.6 * PI) * 0.18


static func _penguin(b: Node3D, p: Dictionary) -> void:
	var BLK := Color("2b3550")
	for s in [-1, 1]:
		var foot := piv(b, Vector3(s * 0.14, 0.04, 0.1))
		part(foot, sph(0.09), Vector3.ZERO, Color("ff9a2a"), Vector3(1, 0.5, 1.6))
		p["legL" if s < 0 else "legR"] = foot
	var core := piv(b, Vector3(0, 0.0, 0))
	p["core"] = core
	part(core, sph(0.36), Vector3(0, 0.45, 0), BLK, Vector3(1, 1.15, 0.95))
	part(core, sph(0.27), Vector3(0, 0.42, 0.14), Color("f4f8ff"), Vector3(1, 1.2, 0.8), Vector3.ZERO, false)
	for s in [-1, 1]:
		part(core, sph(0.12), Vector3(s * 0.36, 0.48, 0), BLK, Vector3(0.45, 1.3, 0.8), Vector3(0, 0, s * 0.3))
	part(core, sph(0.24), Vector3(0, 0.92, 0.02), BLK)
	part(core, sph(0.15), Vector3(0, 0.9, 0.14), Color("f4f8ff"), Vector3(1.1, 0.9, 0.7), Vector3.ZERO, false)
	eyes(core, 0.96, 0.2, 0.08, 0.055)
	part(core, cyl(0.0, 0.06, 0.16, 6), Vector3(0, 0.88, 0.28), Color("ff9a2a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	part(core, hemi(0.2), Vector3(0, 1.08, 0), Color("e8413b"), Vector3(1, 0.9, 1))
	part(core, sph(0.06), Vector3(0, 1.26, 0), Color("f4f8ff"))


static func _scorpion(b: Node3D, p: Dictionary) -> void:
	var BODY := Color("d88a3a")
	var core := piv(b, Vector3(0, 0.2, 0))
	p["core"] = core
	part(core, sph(0.32), Vector3.ZERO, BODY, Vector3(0.9, 0.5, 1.3))
	for i in 3:
		part(core, box(Vector3(0.5, 0.03, 0.04)), Vector3(0, 0.14, -0.2 + i * 0.16), Color("a8602a"), Vector3.ONE, Vector3.ZERO, false)
	eyes(core, 0.12, 0.38, 0.07, 0.05)
	for s in [-1, 1]:   # claws
		part(core, sph(0.1), Vector3(s * 0.2, 0.0, 0.52), BODY, Vector3(0.9, 0.6, 1.4))
		part(core, cyl(0.0, 0.05, 0.14, 5), Vector3(s * 0.2, 0.0, 0.66), Color("a8602a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	var legs := []
	for s in [-1, 1]:
		var lp := piv(core, Vector3.ZERO)
		for i in 3:
			part(lp, cap(0.03, 0.34), Vector3(s * 0.3, -0.1, -0.15 + i * 0.15), Color("a8602a"), Vector3.ONE, Vector3(0, 0, s * 1.0))
		legs.append(lp)
	p["legL"] = legs[0]
	p["legR"] = legs[1]
	var tail := piv(core, Vector3(0, 0.05, -0.38))
	p["tail"] = tail
	for i in 4:
		var a := i * 0.5
		part(tail, sph(0.09 - i * 0.01), Vector3(0, sin(a) * 0.32 + i * 0.05, -cos(a) * 0.1 * i), BODY)
	part(tail, cyl(0.0, 0.06, 0.18, 6), Vector3(0, 0.5, 0.12), Color("5a2a14"), Vector3.ONE, Vector3(1.6, 0, 0))


# ------------------------------------------------------------------ more bad guys (foes.gd FOES2)
const FOES2 := ["buzzer", "hopper", "boohoo", "bomber", "chompy", "spiky", "bat", "mummy", "roller", "cactusman", "biggrumbler", "slabby", "bumpo", "snoozy", "thumper", "peeper"]


static func _foe2(b: Node3D, p: Dictionary, kind: String) -> void:
	var core := piv(b, Vector3.ZERO)
	p["core"] = core
	match kind:
		"bumpo":   # a round purple ball with gold bull horns, a grumpy face and little red boots
			var B := Color("6a4fc0")
			part(core, sph(0.5), Vector3(0, 0.56, 0), B)
			part(core, sph(0.16), Vector3(-0.16, 0.86, 0.3), Color("9a84e0"), Vector3(1, 0.6, 1), Vector3.ZERO, false)   # a shine
			part(core, sph(0.13), Vector3(0, 0.46, 0.47), Color("ffb8a0"), Vector3(1.3, 0.9, 0.8))   # snout
			for s in [-1, 1]:
				part(core, cyl(0.0, 0.1, 0.4, 8), Vector3(s * 0.34, 1.02, 0.06), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -s * 0.7))
				part(core, sph(0.025), Vector3(s * 0.05, 0.47, 0.57), Color("2a2030"), Vector3.ONE, Vector3.ZERO, false)
				var leg := piv(core, Vector3(s * 0.22, 0.1, 0.04))
				part(leg, sph(0.14), Vector3.ZERO, Color("e8413b"), Vector3(1, 0.7, 1.5))
				p["legL" if s < 0 else "legR"] = leg
			eyes(core, 0.68, 0.45, 0.15, 0.09, true)
			_cross_brows(core, 0.68, 0.45, 0.15, 0.09)
		"snoozy":   # a fat red flower head with white spots on a green stalk, two leaves
			var G := Color("3fae4a")
			part(core, cyl(0.09, 0.11, 0.8, 8), Vector3(0, 0.4, 0), G)
			for sd in [-1, 1]:
				part(core, sph(0.2), Vector3(sd * 0.26, 0.14, 0), Color("4cc85a"), Vector3(1.3, 0.3, 0.8), Vector3(0, 0, sd * 0.4))
			var head := piv(core, Vector3(0, 0.8, 0))
			p["head"] = head
			part(head, sph(0.42), Vector3(0, 0.34, 0), Color("e8413b"))
			for sp in [[-0.25, 0.55, 0.2], [0.22, 0.6, 0.18], [0.0, 0.72, -0.1], [-0.3, 0.3, -0.2], [0.3, 0.28, -0.18]]:
				part(head, sph(0.1), Vector3(sp[0], sp[1], sp[2]), Color.WHITE, Vector3(1, 1, 1), Vector3.ZERO, false)
			var jaw := piv(head, Vector3(0, 0.26, 0.2))
			p["jaw"] = jaw
			part(jaw, sph(0.26), Vector3(0, 0, 0.12), Color("fff3dc"), Vector3(1.25, 0.34, 0.9))   # the lips
			for tx in [-0.18, 0.0, 0.18]:
				part(jaw, cyl(0.0, 0.05, 0.12, 4), Vector3(tx, 0.1, 0.24), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
			var lids := piv(head, Vector3.ZERO)
			p["lids"] = lids
			for sd in [-1, 1]:   # closed eyes (asleep)
				part(lids, box(Vector3(0.14, 0.03, 0.03)), Vector3(sd * 0.16, 0.48, 0.37), Color("2a2030"), Vector3.ONE, Vector3.ZERO, false)
			var open := piv(head, Vector3.ZERO)
			p["open"] = open
			eyes(open, 0.48, 0.33, 0.16, 0.08, true)
		"peeper":   # a big eyeball on a short purple stalk: white, blue iris, black pupil
			part(core, cyl(0.16, 0.3, 0.3, 10), Vector3(0, 0.15, 0), Color("7a4fc0"))
			var ball := piv(core, Vector3(0, 0.82, 0))
			p["ball"] = ball
			part(ball, sph(0.56), Vector3.ZERO, Color("fdfdff"))
			part(ball, sph(0.3), Vector3(0, 0, 0.36), Color("3f8fff"), Vector3(1, 1, 0.6), Vector3.ZERO, false)
			part(ball, sph(0.15), Vector3(0, 0, 0.5), Color("14142a"), Vector3(1, 1, 0.6), Vector3.ZERO, false)
			part(ball, sph(0.06), Vector3(0.1, 0.1, 0.57), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
			part(ball, sph(0.57), Vector3(0, 0.06, -0.14), Color("9a6fe0"), Vector3(1.0, 1.0, 0.85))   # the lid behind
		"thumper":   # a big stone block with a grumpy face, spikes round the edge
			var S := Color("8f97a3")
			var D := Color("6a7280")
			var blk := piv(core, Vector3(0, 0.75, 0))
			p["blk"] = blk
			part(blk, box(Vector3(1.4, 1.5, 1.1)), Vector3.ZERO, S)
			part(blk, box(Vector3(1.5, 0.16, 1.2)), Vector3(0, 0.75, 0), D)
			part(blk, box(Vector3(1.5, 0.16, 1.2)), Vector3(0, -0.75, 0), D)
			for sx in [-0.5, 0.0, 0.5]:
				part(blk, cyl(0.0, 0.12, 0.22, 4), Vector3(sx, -0.92, 0), D, Vector3.ONE, Vector3(PI, 0, 0))
			eyes(blk, 0.2, 0.55, 0.3, 0.15, true)
			_cross_brows(blk, 0.2, 0.55, 0.3, 0.15)
			part(blk, box(Vector3(0.7, 0.14, 0.03)), Vector3(0, -0.32, 0.555), Color("2a2030"), Vector3.ONE, Vector3.ZERO, false)
			for sx in [-0.24, 0.0, 0.24]:
				part(blk, box(Vector3(0.14, 0.12, 0.035)), Vector3(sx, -0.27, 0.562), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
		"slabby":   # a thick stone slab on two stubby feet; it hinges forward at its front bottom edge
			var S := Color("a3a8b0")
			var D := Color("7c828b")
			for s in [-1, 1]:
				part(core, box(Vector3(0.3, 0.16, 0.44)), Vector3(s * 0.24, 0.08, 0.0), D)
			var slab := piv(core, Vector3(0, 0.16, 0.2))
			p["slab"] = slab
			part(slab, box(Vector3(1.0, 1.5, 0.4)), Vector3(0, 0.75, -0.2), S)
			part(slab, box(Vector3(1.06, 0.14, 0.46)), Vector3(0, 1.5, -0.2), D)   # a darker cap
			for c in [[-0.3, 0.25], [0.32, 0.5], [-0.34, 1.2], [0.28, 1.15]]:   # chips and cracks
				part(slab, box(Vector3(0.16, 0.1, 0.02)), Vector3(c[0], c[1], 0.005), D, Vector3.ONE, Vector3(0, 0, 0.4), false)
			eyes(slab, 1.02, 0.0, 0.2, 0.11, true)
			_cross_brows(slab, 1.02, 0.0, 0.2, 0.11)
			part(slab, box(Vector3(0.44, 0.1, 0.03)), Vector3(0, 0.62, 0.005), Color("2a2030"), Vector3.ONE, Vector3.ZERO, false)
			for s in [-1, 1]:
				part(slab, box(Vector3(0.1, 0.1, 0.035)), Vector3(s * 0.12, 0.66, 0.012), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
				var arm := piv(slab, Vector3(s * 0.5, 0.85, -0.2))
				part(arm, box(Vector3(0.3, 0.16, 0.16)), Vector3(s * 0.15, 0, 0), D)
				part(arm, sph(0.13), Vector3(s * 0.34, 0, 0), S)
				p["armL" if s < 0 else "armR"] = arm
		"buzzer":
			core.position.y = 0.55
			part(core, sph(0.34), Vector3.ZERO, Color("ffd23a"), Vector3(0.95, 0.9, 1.15))
			for i in 3:
				part(core, cyl(0.335, 0.335, 0.07, 18), Vector3(0, 0, -0.2 + i * 0.17), Color("3a2a20"), Vector3(0.96, 1, 0.92), Vector3(PI / 2, 0, 0), false)
			part(core, cyl(0.0, 0.07, 0.22, 6), Vector3(0, 0, -0.45), Color("3a2a20"), Vector3.ONE, Vector3(-PI / 2, 0, 0))
			eyes(core, 0.08, 0.32, 0.12, 0.08)
			for s in [-1, 1]:
				var w := piv(core, Vector3(s * 0.12, 0.28, 0))
				part(w, sph(0.2), Vector3(s * 0.12, 0.08, 0), Color(0.88, 0.96, 1.0), Vector3(1.0, 0.25, 0.65), Vector3.ZERO, false, 0.3)
				p["wL" if s < 0 else "wR"] = w
				part(core, cyl(0.012, 0.012, 0.2, 5), Vector3(s * 0.08, 0.36, 0.2), INK, Vector3.ONE, Vector3(0.6, 0, 0), false)
		"hopper":
			part(core, sph(0.42), Vector3(0, 0.38, 0), Color("4cb048"), Vector3(1.15, 0.8, 1.05))
			part(core, sph(0.3), Vector3(0, 0.32, 0.2), Color("9be07a"), Vector3(1.1, 0.7, 0.7), Vector3.ZERO, false)
			for s in [-1, 1]:
				part(core, sph(0.15), Vector3(s * 0.2, 0.72, 0.12), Color("4cb048"))
				part(core, sph(0.1), Vector3(s * 0.2, 0.75, 0.22), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
				part(core, sph(0.055), Vector3(s * 0.2, 0.75, 0.3), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
				var leg := piv(core, Vector3(s * 0.32, 0.18, -0.1))
				part(leg, sph(0.16), Vector3(0, 0, 0), Color("4cb048"), Vector3(0.8, 0.6, 1.5))
				p["legL" if s < 0 else "legR"] = leg
			part(core, box(Vector3(0.42, 0.03, 0.03)), Vector3(0, 0.42, 0.45), Color("2a5a2a"), Vector3.ONE, Vector3.ZERO, false)
		"boohoo":
			core.position.y = 0.75
			part(core, sph(0.45), Vector3.ZERO, Color("f4f6ff"), Vector3(1, 1, 1), Vector3.ZERO, true, 0.25)
			for i in 5:
				var a := TAU * i / 5.0
				part(core, cyl(0.0, 0.1, 0.22, 6), Vector3(sin(a) * 0.3, -0.42, cos(a) * 0.3), Color("f4f6ff"), Vector3.ONE, Vector3(PI, 0, 0))
			var face := piv(core, Vector3.ZERO)
			p["face"] = face
			eyes(face, 0.1, 0.38, 0.14, 0.09)
			part(face, sph(0.12), Vector3(0, -0.12, 0.38), Color("7a1f2b"), Vector3(1, 0.9, 0.5), Vector3.ZERO, false)
			for s in [-1, 1]:
				var arm := piv(core, Vector3(s * 0.4, -0.05, 0.1))
				part(arm, sph(0.13), Vector3.ZERO, Color("f4f6ff"))
				p["armL" if s < 0 else "armR"] = arm
		"bomber", "bluebomb":
			var blue := kind == "bluebomb"
			part(core, sph(0.42), Vector3(0, 0.55, 0), Color("2457c8") if blue else Color("2b2f3c"))
			part(core, sph(0.12), Vector3(-0.15, 0.75, 0.3), Color("8fb4ff") if blue else Color("6a7080"), Vector3(1, 0.6, 0.5), Vector3.ZERO, false)
			eyes(core, 0.6, 0.38, 0.12, 0.08)
			part(core, cyl(0.08, 0.08, 0.12), Vector3(0, 0.98, 0), Color("9aa0aa"))
			part(core, cyl(0.015, 0.015, 0.16, 5), Vector3(0.03, 1.1, 0), Color("c49a6a"), Vector3.ONE, Vector3(0, 0, -0.4), false)
			p["spark"] = part(core, sph(0.07), Vector3(0.07, 1.2, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 2.0)
			var key := piv(core, Vector3(0, 0.55, -0.45))
			part(key, cyl(0.03, 0.03, 0.16, 6), Vector3(0, 0, 0), Color("c4c8d0"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			part(key, box(Vector3(0.3, 0.14, 0.04)), Vector3(0, 0, -0.1), Color("c4c8d0"))
			p["key"] = key
			for s in [-1, 1]:
				var leg := piv(core, Vector3(s * 0.18, 0.08, 0.05))
				part(leg, sph(0.12), Vector3.ZERO, Color("ff9a2a"), Vector3(1, 0.6, 1.5))
				p["legL" if s < 0 else "legR"] = leg
		"chompy":
			core.position.y = 0.6
			part(core, sph(0.6), Vector3.ZERO, Color("2b2f3c"))
			part(core, sph(0.16), Vector3(-0.2, 0.28, 0.4), Color("6a7080"), Vector3(1, 0.6, 0.5), Vector3.ZERO, false)
			eyes(core, 0.18, 0.5, 0.18, 0.13)
			var jaw := piv(core, Vector3(0, -0.05, 0.3))
			part(jaw, box(Vector3(0.7, 0.05, 0.3)), Vector3(0, -0.02, 0.12), Color("a8243a"), Vector3.ONE, Vector3.ZERO, false)
			for i in 5:
				part(core, cyl(0.0, 0.045, 0.1, 4), Vector3(-0.24 + i * 0.12, -0.02, 0.52), Color.WHITE, Vector3.ONE, Vector3(PI, 0, 0), false)
			p["jaw"] = jaw
		"spiky":
			part(core, hemi(0.42), Vector3(0, 0.2, 0), Color("e8413b"), Vector3(1, 0.9, 1.05))
			part(core, cyl(0.44, 0.44, 0.08, 18), Vector3(0, 0.2, 0), Color("ffe8c8"))
			for i in 7:
				var a := TAU * i / 7.0
				var up := 0.55 if i % 2 == 0 else 0.4
				part(core, cyl(0.0, 0.08, 0.22, 6), Vector3(sin(a) * 0.26, up, cos(a) * 0.26), Color.WHITE, Vector3.ONE, Vector3(cos(a) * 0.5, 0, -sin(a) * 0.5))
			part(core, cyl(0.0, 0.09, 0.26, 6), Vector3(0, 0.66, 0), Color.WHITE)
			part(core, sph(0.15), Vector3(0, 0.2, 0.44), Color("ffcf8a"))
			eyes(core, 0.24, 0.55, 0.06, 0.045)
			for s in [-1, 1]:
				var leg := piv(core, Vector3(s * 0.22, 0.07, 0.05))
				part(leg, sph(0.09), Vector3.ZERO, Color("ffcf8a"), Vector3(1, 0.7, 1.4))
				p["legL" if s < 0 else "legR"] = leg
		"bat":
			core.position.y = 0.5
			part(core, sph(0.22), Vector3.ZERO, Color("7a52b0"))
			for s in [-1, 1]:
				part(core, cyl(0.0, 0.07, 0.16, 4), Vector3(s * 0.1, 0.24, 0), Color("7a52b0"))
				var w := piv(core, Vector3(s * 0.18, 0.02, 0))
				part(w, box(Vector3(0.42, 0.03, 0.3)), Vector3(s * 0.2, 0, 0), Color("5b3a8a"))
				part(w, box(Vector3(0.24, 0.03, 0.18)), Vector3(s * 0.46, -0.04, -0.02), Color("5b3a8a"), Vector3.ONE, Vector3(0, 0, s * 0.4))
				p["wL" if s < 0 else "wR"] = w
			eyes(core, 0.04, 0.17, 0.08, 0.055)
			for s in [-1, 1]:
				part(core, cyl(0.0, 0.025, 0.06, 4), Vector3(s * 0.04, -0.09, 0.19), Color.WHITE, Vector3.ONE, Vector3(PI, 0, 0), false)
		"mummy":
			var BAND := Color("ece2c6")
			for s in [-1, 1]:
				var leg := piv(core, Vector3(s * 0.12, 0.52, 0))
				part(leg, box(Vector3(0.18, 0.5, 0.2)), Vector3(0, -0.25, 0), BAND)
				p["legL" if s < 0 else "legR"] = leg
			part(core, box(Vector3(0.48, 0.6, 0.3)), Vector3(0, 0.82, 0), BAND)
			for i in 4:
				part(core, box(Vector3(0.5, 0.03, 0.32)), Vector3(0, 0.6 + i * 0.15, 0), Color("bfb08a"), Vector3.ONE, Vector3(0, 0, 0.12 * (1 if i % 2 else -1)), false)
			for s in [-1, 1]:
				var arm := piv(core, Vector3(s * 0.32, 1.05, 0))
				part(arm, box(Vector3(0.14, 0.14, 0.5)), Vector3(0, 0, 0.22), BAND)
				p["armL" if s < 0 else "armR"] = arm
			var head := piv(core, Vector3(0, 1.12, 0))
			p["head"] = head
			part(head, box(Vector3(0.42, 0.4, 0.4)), Vector3(0, 0.2, 0), BAND)
			part(head, box(Vector3(0.44, 0.03, 0.42)), Vector3(0, 0.12, 0), Color("bfb08a"), Vector3.ONE, Vector3(0, 0, 0.15), false)
			for s in [-1, 1]:
				part(head, sph(0.06), Vector3(s * 0.1, 0.22, 0.2), Color("1e1a14"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
				part(head, sph(0.025), Vector3(s * 0.1, 0.23, 0.23), Color("ffe14a"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		"roller":
			core.position.y = 0.55
			var ball := piv(core, Vector3.ZERO)
			p["ball"] = ball
			part(ball, sph(0.55), Vector3.ZERO, Color("f4f8ff"))
			for i in 6:
				var a := TAU * i / 6.0
				part(ball, sph(0.1), Vector3(sin(a) * 0.48, cos(a) * 0.48, 0.2), Color("d4e2f2"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
			var face := piv(core, Vector3.ZERO)
			eyes(face, 0.12, 0.5, 0.15, 0.1)
			_cross_brows(face, 0.12, 0.5, 0.15, 0.1)
			part(face, box(Vector3(0.22, 0.04, 0.04)), Vector3(0, -0.12, 0.53), INK, Vector3.ONE, Vector3.ZERO, false)
		"cactusman":
			var G := Color("4caa5c")
			part(core, cap(0.26, 1.3), Vector3(0, 0.65, 0), G)
			for i in 6:
				var a := i * 1.1
				part(core, cyl(0.0, 0.02, 0.1, 4), Vector3(sin(a) * 0.26, 0.4 + i * 0.13, cos(a) * 0.26), Color("fff6c0"), Vector3.ONE, Vector3(cos(a) * 1.3, 0, -sin(a) * 1.3), false)
			for s in [-1, 1]:
				var arm := piv(core, Vector3(s * 0.26, 0.75, 0))
				part(arm, cap(0.1, 0.24), Vector3(s * 0.14, 0, 0), G, Vector3.ONE, Vector3(0, 0, PI / 2))
				part(arm, cap(0.1, 0.34), Vector3(s * 0.26, 0.15, 0), G)
				p["armL" if s < 0 else "armR"] = arm
			eyes(core, 1.0, 0.24, 0.08, 0.06)
			_cross_brows(core, 1.0, 0.24, 0.08, 0.06)
			for i in 5:
				var a := TAU * i / 5.0
				part(core, sph(0.07), Vector3(sin(a) * 0.08, 1.32, cos(a) * 0.08), Color("ff7aa8"), Vector3.ONE, Vector3.ZERO, false)
			part(core, sph(0.05), Vector3(0, 1.34, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		"biggrumbler":
			var inner := piv(core, Vector3.ZERO)
			inner.scale = Vector3.ONE * 2.2
			var sub := {}
			_grumbler(inner, sub)
			p["legL"] = sub.legL
			p["legR"] = sub.legR
			p["inner"] = sub.core
			part(inner, cyl(0.12, 0.2, 0.18, 6), Vector3(0, 0.98, 0), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, true, 0.4)   # a little crown


## Grumpy eyebrows (inner ends down).
static func _cross_brows(head: Node3D, y: float, z: float, gap: float, r: float) -> void:
	for s in [-1, 1]:
		part(head, box(Vector3(r * 2.2, r * 0.45, r * 0.4)), Vector3(s * gap, y + r * 1.45, z + r * 0.2), INK, Vector3.ONE, Vector3(0, 0, s * 0.45), false)


static func _pose_foe2(p: Dictionary, kind: String, anim: String, t: float) -> void:
	var c: Node3D = p.core
	match kind:
		"bumpo":
			var quick := 20.0 if anim == "charge" else 9.0
			var s := sin(t * quick)
			p.legL.position.z = 0.04 + s * 0.1
			p.legR.position.z = 0.04 - s * 0.1
			var lean := 0.0
			if anim == "charge":
				lean = 0.32
			elif anim == "ready":
				lean = -0.12 + sin(t * 40.0) * 0.06
			elif anim == "shoved":
				lean = -0.45
			c.rotation.x = lerpf(c.rotation.x, lean, 0.3)
		"snoozy":
			var asleep := anim == "sleep"
			p.lids.visible = asleep
			p.open.visible = not asleep
			if asleep:
				p.head.rotation.x = 0.5 + sin(t * 1.6) * 0.08   # nodding
				p.head.scale = Vector3.ONE * (1.0 + sin(t * 1.6) * 0.03)
				p.jaw.rotation.x = 0.0
			elif anim == "bite":
				p.head.rotation.x = 0.25 + absf(sin(t * 7.0)) * 0.5
				p.head.scale = Vector3.ONE * 1.1
				p.jaw.rotation.x = absf(sin(t * 7.0)) * 0.7
			else:
				p.head.rotation.x = -0.2
				p.head.scale = Vector3.ONE * 1.1
				p.jaw.rotation.x = 0.4
		"peeper":
			var dz := anim == "dizzy"
			p.ball.rotation.y = fmod(t * 16.0, TAU) if dz else 0.0
			p.ball.rotation.z = sin(t * 9.0) * 0.3 if dz else 0.0
			p.ball.scale = Vector3.ONE * (1.0 + sin(t * 3.0) * 0.03)
		"thumper":
			p.blk.rotation.z = sin(t * 50.0) * 0.05 if anim == "shake" else 0.0
			p.blk.scale = Vector3(1.08, 0.9, 1.08) if anim == "down" else Vector3.ONE
		"slabby":
			var want := 0.0
			var quick := 0.2
			match anim:
				"tip":
					want = 0.22 + sin(t * 34.0) * 0.07
					quick = 0.5
				"fall":
					want = PI * 0.5
					quick = 0.45
				"down":
					want = PI * 0.5
					quick = 1.0
				"rise":
					want = 0.0
					quick = 0.12
				_:
					want = sin(t * 1.6) * 0.03
			var tilt: float = lerpf(p.get("tilt", 0.0), want, quick)
			p["tilt"] = tilt
			p.slab.rotation.x = tilt
			# lying down, the foe itself sits in the middle of the slab: slide the toy back so it doesn't jump
			c.position.z = -0.75 if anim == "down" else 0.0
			var wave := sin(t * 9.0) * 0.5 if anim == "tip" else sin(t * 2.0) * 0.12
			p.armL.rotation.z = wave
			p.armR.rotation.z = -wave
		"buzzer":
			var f := sin(t * 60) * 0.6
			p.wL.rotation.z = f
			p.wR.rotation.z = -f
			c.rotation.x = 0.6 if anim == "dive" else sin(t * 4) * 0.1
		"hopper":
			var air := anim == "jump"
			p.legL.rotation.x = -0.9 if air else 0.0
			p.legR.rotation.x = -0.9 if air else 0.0
			c.scale = Vector3(0.9, 1.15, 0.9) if air else Vector3(1.0 + sin(t * 3) * 0.03, 1.0 - sin(t * 3) * 0.03, 1.0)
		"boohoo":
			c.position.y = 0.75 + sin(t * 3) * 0.08
			var shy := anim == "shy"
			p.armL.position = Vector3(-0.14, 0.1, 0.36) if shy else Vector3(-0.4, -0.05 + sin(t * 4) * 0.05, 0.1)
			p.armR.position = Vector3(0.14, 0.1, 0.36) if shy else Vector3(0.4, -0.05 - sin(t * 4) * 0.05, 0.1)
		"bomber":
			var s := 0.0 if anim == "stand" else sin(t * (16 if anim == "lit" else 9))
			p.legL.position.z = 0.05 + s * 0.1
			p.legR.position.z = 0.05 - s * 0.1
			p.key.rotation.z = t * 4
			p.spark.visible = anim == "lit" and int(t * 12) % 2 == 0
			c.scale = Vector3.ONE * (1.0 + (sin(t * 30) * 0.05 if anim == "lit" else 0.0))
		"chompy":
			p.jaw.rotation.x = 0.7 if anim == "bite" else absf(sin(t * 6)) * 0.25
			c.position.y = 0.6 + absf(sin(t * 5)) * 0.25
		"spiky":
			var s := sin(t * 10)
			p.legL.position.z = 0.05 + s * 0.08
			p.legR.position.z = 0.05 - s * 0.08
		"bat":
			if anim == "hang":
				c.rotation.x = PI
				p.wL.rotation.z = 1.2
				p.wR.rotation.z = -1.2
			else:
				c.rotation.x = 0.0
				var f := sin(t * 22) * 0.7
				p.wL.rotation.z = f
				p.wR.rotation.z = -f
		"mummy":
			var s := sin(t * 5)
			p.legL.rotation.x = s * 0.4
			p.legR.rotation.x = -s * 0.4
			p.armL.rotation.x = -0.1 + s * 0.1
			p.armR.rotation.x = -0.1 - s * 0.1
			p.head.rotation.z = sin(t * 2) * 0.15
		"roller":
			p.ball.rotation.x += 0.2
		"cactusman":
			var throw := anim == "throw"
			p.armR.rotation.z = -1.0 if throw else sin(t * 2) * 0.1
			p.armL.rotation.z = sin(t * 2 + 1) * 0.1
			c.rotation.z = sin(t * 1.5) * 0.04
		"biggrumbler":
			var s := sin(t * (14 if anim == "charge" else 8))
			p.legL.position.z = 0.05 + s * 0.1
			p.legR.position.z = 0.05 - s * 0.1
			p.inner.rotation.z = s * 0.12


# ------------------------------------------------------------------ bosses: King Krag, the Kraglings, Dry Krag (Jr.)
## Looks for every walking boss: skin, shell, belly, hair style + colour, size, extras.
const BOSS_LOOK := {
	"zippo": {"skin": "f2c95a", "shell": "3fae4a", "hair": "mohawk", "hc": "3fa0ff", "size": 1.0, "extra": ["bandana"]},
	"rocko": {"skin": "e9b850", "shell": "2f8a3c", "hair": "none", "hc": "", "size": 1.15, "extra": ["spikes", "brows"]},
	"maestro": {"skin": "f2c95a", "shell": "3fae4a", "hair": "wild", "hc": "a9e2ff", "size": 1.0, "extra": ["wand"]},
	"glamma": {"skin": "f6cf6a", "shell": "ff6fb0", "hair": "bow", "hc": "ff3d8f", "size": 0.95, "extra": ["rings", "lashes"]},
	"bruto": {"skin": "e0a84a", "shell": "4f7f3a", "hair": "none", "hc": "", "size": 1.25, "extra": ["brows", "jaw"]},
	"specs": {"skin": "f2c95a", "shell": "3fae4a", "hair": "rainbow", "hc": "", "size": 1.0, "extra": ["glasses", "wand"]},
	"tiny": {"skin": "f6d26c", "shell": "3fae4a", "hair": "tuft", "hc": "ff8c2a", "size": 0.8, "extra": ["tooth"]},
	"kingkrag": {"skin": "efb24a", "shell": "2f8a3c", "hair": "mane", "hc": "e8413b", "size": 1.6, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"drykrag": {"skin": "ece6d2", "shell": "8a8e96", "hair": "mane", "hc": "9aa3ad", "size": 1.6, "extra": ["spikes", "horns", "bone"]},
	"wonderkrag": {"skin": "efb24a", "shell": "8a5bc4", "hair": "rainbow", "hc": "", "size": 1.6, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"toykrag": {"skin": "ffcf6a", "shell": "e8413b", "hair": "tuft", "hc": "3f8fff", "size": 1.1, "extra": ["key", "brows"]},
	"crystalkrag": {"skin": "b8c8ff", "shell": "3fc8e8", "hair": "mane", "hc": "9ff2ff", "size": 1.5, "extra": ["crystals", "horns", "brows"]},
	"stonekrag": {"skin": "c9c2b0", "shell": "7a8088", "hair": "mane", "hc": "4fae5a", "size": 1.45, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"bullkrag": {"skin": "c9603a", "shell": "3a2c3a", "hair": "mane", "hc": "ffb02e", "size": 1.55, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"titankrag": {"skin": "7fc86a", "shell": "8a5a2a", "hair": "mane", "hc": "ff7a2a", "size": 1.5, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"shadowkrag": {"skin": "5a4a9a", "shell": "1c1a3a", "hair": "mane", "hc": "b9a8ff", "size": 1.4, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"bouncekrag": {"skin": "efb24a", "shell": "3ab0ff", "hair": "none", "hc": "", "size": 1.6, "extra": ["bouncecrown", "spikes", "brows", "cuffs"]},
	"popcornkrag": {"skin": "efb24a", "shell": "7a3ac8", "hair": "none", "hc": "", "size": 1.6, "extra": ["popcornhat", "spikes", "brows", "cuffs"]},
	"tacokrag": {"skin": "efb24a", "shell": "e8642e", "hair": "none", "hc": "", "size": 1.6, "extra": ["tacohat", "spikes", "brows", "cuffs"]},
	"foghornkrag": {"skin": "6ab04a", "shell": "2f5f8a", "hair": "none", "hc": "", "size": 1.6, "extra": ["lighthousehat", "spikes", "brows", "cuffs"]},
	"plungerkrag": {"skin": "efb24a", "shell": "4ac0e8", "hair": "none", "hc": "", "size": 1.6, "extra": ["plungerhat", "spikes", "brows", "cuffs"]},
	"noodlekrag": {"skin": "efb24a", "shell": "d8502a", "hair": "none", "hc": "", "size": 1.6, "extra": ["noodlehat", "spikes", "brows", "cuffs"]},
	"burgerkrag": {"skin": "efb24a", "shell": "2fb8b0", "hair": "none", "hc": "", "size": 1.6, "extra": ["burgerhat", "spikes", "brows", "cuffs"]},
	"tikikrag": {"skin": "efb24a", "shell": "26b0a0", "hair": "none", "hc": "", "size": 1.6, "extra": ["tikimask", "spikes", "brows", "cuffs"]},
	"blossomkrag": {"skin": "8ad04a", "shell": "ff6aa8", "hair": "none", "hc": "", "size": 1.6, "extra": ["petalhat", "spikes", "brows", "cuffs"]},
	"snowballkrag": {"skin": "efb24a", "shell": "4ab0e0", "hair": "none", "hc": "", "size": 1.6, "extra": ["bobblehat", "spikes", "brows", "cuffs"]},
	"golferkrag": {"skin": "efb24a", "shell": "f2f2ea", "hair": "none", "hc": "", "size": 1.6, "extra": ["golfcap", "spikes", "brows", "cuffs"]},
	"stormkrag": {"skin": "efb24a", "shell": "3a6ab8", "hair": "none", "hc": "", "size": 1.6, "extra": ["umbrellahat", "spikes", "brows", "cuffs"]},
	"sockkrag": {"skin": "efb24a", "shell": "2aa8c8", "hair": "none", "hc": "", "size": 1.6, "extra": ["sockhat", "spikes", "brows", "cuffs"]},
	"chomperkrag": {"skin": "efb24a", "shell": "2fa84a", "hair": "none", "hc": "", "size": 1.6, "extra": ["chomphat", "spikes", "brows", "cuffs"]},
	"megabombkrag": {"skin": "6ab04a", "shell": "2a3a8a", "hair": "none", "hc": "", "size": 1.6, "extra": ["bombhelmet", "spikes", "brows", "cuffs"]},
	"teacherkrag": {"skin": "6ab04a", "shell": "e8413b", "hair": "none", "hc": "", "size": 1.6, "extra": ["pencilhat", "spikes", "brows", "cuffs"]},
	"shopkrag": {"skin": "6ab04a", "shell": "3a8ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["shophat", "spikes", "brows", "cuffs"]},
	"wafflekrag": {"skin": "6ab04a", "shell": "d89a4a", "hair": "none", "hc": "", "size": 1.6, "extra": ["wafflehat", "spikes", "brows", "cuffs"]},
	"frogkrag": {"skin": "6ab04a", "shell": "4aa83a", "hair": "none", "hc": "", "size": 1.6, "extra": ["froghat", "spikes", "brows", "cuffs"]},
	"gumballkrag": {"skin": "6ab04a", "shell": "ff6ab4", "hair": "none", "hc": "", "size": 1.6, "extra": ["gumcap", "spikes", "brows", "cuffs"]},
	"pilotkrag": {"skin": "6ab04a", "shell": "3a6ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["pilotcap", "spikes", "brows", "cuffs"]},
	"kittykrag": {"skin": "6ab04a", "shell": "f48ab8", "hair": "none", "hc": "", "size": 1.6, "extra": ["catears", "spikes", "brows", "cuffs"]},
	"owlkrag": {"skin": "6ab04a", "shell": "3a4a8a", "hair": "none", "hc": "", "size": 1.6, "extra": ["owlhood", "spikes", "brows", "cuffs"]},
	"rainbowkrag": {"skin": "6ab04a", "shell": "c88aff", "hair": "none", "hc": "", "size": 1.6, "extra": ["beaniecap", "spikes", "brows", "cuffs"]},
	"chocokrag": {"skin": "6ab04a", "shell": "8a5a3a", "hair": "none", "hc": "", "size": 1.6, "extra": ["chocohat", "spikes", "brows", "cuffs"]},
	"pixelkrag": {"skin": "6ab04a", "shell": "e8413b", "hair": "none", "hc": "", "size": 1.6, "extra": ["gamerheadset", "spikes", "brows", "cuffs"]},
	"astrokrag": {"skin": "6ab04a", "shell": "8a5aff", "hair": "none", "hc": "", "size": 1.6, "extra": ["spacehelmet", "spikes", "brows", "cuffs"]},
	"subkrag": {"skin": "6ab04a", "shell": "3ab8e8", "hair": "none", "hc": "", "size": 1.6, "extra": ["divehelmet", "spikes", "brows", "cuffs"]},
	"coasterkrag": {"skin": "efb24a", "shell": "ff8ac0", "hair": "none", "hc": "", "size": 1.6, "extra": ["ridehelmet", "spikes", "brows", "cuffs"]},
	"magickrag": {"skin": "6ab04a", "shell": "a85ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["magictop", "spikes", "brows", "cuffs"]},
	"bookkrag": {"skin": "efb24a", "shell": "3a6ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["bookcap", "spikes", "brows", "cuffs"]},
	"elfkrag": {"skin": "efb24a", "shell": "4a9a3a", "hair": "none", "hc": "", "size": 1.6, "extra": ["elfhat", "spikes", "brows", "cuffs"]},
	"bearkrag": {"skin": "efb24a", "shell": "8a5a2a", "hair": "none", "hc": "", "size": 1.6, "extra": ["bearhat", "spikes", "brows", "cuffs"]},
	"speedkrag": {"skin": "efb24a", "shell": "e8413b", "hair": "none", "hc": "", "size": 1.6, "extra": ["racehelmet", "spikes", "brows", "cuffs"]},
	"robberkrag": {"skin": "efb24a", "shell": "3a3f4f", "hair": "none", "hc": "", "size": 1.6, "extra": ["robberhat", "spikes", "brows", "cuffs"]},
	"puppykrag": {"skin": "efb24a", "shell": "c99a5a", "hair": "none", "hc": "", "size": 1.6, "extra": ["puppyhat", "spikes", "brows", "cuffs"]},
	"unicornkrag": {"skin": "efb24a", "shell": "c88aff", "hair": "none", "hc": "", "size": 1.6, "extra": ["unicornhat", "spikes", "brows", "cuffs"]},
	"bakerkrag": {"skin": "efb24a", "shell": "d89a50", "hair": "none", "hc": "", "size": 1.6, "extra": ["bakerhat", "spikes", "brows", "cuffs"]},
	"squirrelkrag": {"skin": "efb24a", "shell": "a8692e", "hair": "none", "hc": "", "size": 1.6, "extra": ["squirrelhat", "spikes", "brows", "cuffs"]},
	"diggerkrag": {"skin": "efb24a", "shell": "ffb02e", "hair": "none", "hc": "", "size": 1.6, "extra": ["diggerhat", "spikes", "brows", "cuffs"]},
	"smokykrag": {"skin": "c9c2b0", "shell": "5a5f6a", "hair": "mane", "hc": "8a90a8", "size": 1.6, "extra": ["smokyhat", "spikes", "brows", "cuffs"]},
	"moviekrag": {"skin": "efb24a", "shell": "e8413b", "hair": "mane", "hc": "ffd23a", "size": 1.6, "extra": ["moviehat", "spikes", "brows", "cuffs"]},
	"goopkrag": {"skin": "8ad84a", "shell": "3ac85a", "hair": "none", "hc": "", "size": 1.6, "extra": ["goophat", "spikes", "brows", "cuffs"]},
	"truckkrag": {"skin": "6abf4b", "shell": "3a6ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["truckhat", "spikes", "brows", "cuffs"]},
	"skaterkrag": {"skin": "6abf4b", "shell": "ff5ab4", "hair": "none", "hc": "", "size": 1.6, "extra": ["skatecap", "spikes", "brows", "cuffs"]},
	"boltkrag": {"skin": "6abf4b", "shell": "8a90a8", "hair": "none", "hc": "", "size": 1.6, "extra": ["robohelm", "spikes", "brows", "cuffs"]},
	"capekrag": {"skin": "6abf4b", "shell": "3a6ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["herocape", "spikes", "brows", "cuffs"]},
	"dragonkrag": {"skin": "4ac070", "shell": "a83aa8", "hair": "none", "hc": "", "size": 1.6, "extra": ["dragonwings", "spikes", "brows", "cuffs"]},
	"pharaohkrag": {"skin": "6abf4b", "shell": "3a6ae8", "hair": "none", "hc": "", "size": 1.6, "extra": ["pharaohhat", "spikes", "brows", "cuffs"]},
	"pizzakrag": {"skin": "6abf4b", "shell": "e8413b", "hair": "none", "hc": "", "size": 1.6, "extra": ["pizzahat", "spikes", "brows", "cuffs"]},
	"zorpkrag": {"skin": "8aff8a", "shell": "b48cff", "hair": "none", "hc": "", "size": 1.6, "extra": ["zorpears", "spikes", "brows", "cuffs"]},
	"paintkrag": {"skin": "ffb070", "shell": "5ab8ff", "hair": "none", "hc": "", "size": 1.6, "extra": ["beret", "spikes", "brows", "cuffs"]},
	"scoopkrag": {"skin": "c88a50", "shell": "ff9fc0", "hair": "none", "hc": "", "size": 1.6, "extra": ["scoophat", "spikes", "brows", "cuffs"]},
	"shroomkrag": {"skin": "9acd5a", "shell": "e8413b", "hair": "none", "hc": "", "size": 1.6, "extra": ["mushcap", "spikes", "brows", "cuffs"]},
	"partykrag": {"skin": "ff9a3a", "shell": "ff5aa8", "hair": "none", "hc": "", "size": 1.5, "extra": ["partyhat", "spikes", "brows", "cuffs"]},
	"pajamakrag": {"skin": "6ab04a", "shell": "4a5ac8", "hair": "none", "hc": "", "size": 1.5, "extra": ["nightcap", "spikes", "brows", "cuffs"]},
	"octokrag": {"skin": "e86a9a", "shell": "7a3a9a", "hair": "none", "hc": "e86a9a", "size": 1.5, "extra": ["bandana", "brows", "cuffs"]},
	"lionkrag": {"skin": "e8c060", "shell": "a06a2a", "hair": "mane", "hc": "e8862a", "size": 1.5, "extra": ["spikes", "brows", "cuffs"]},
	"wizkrag": {"skin": "6ab04a", "shell": "5a3aa0", "hair": "mane", "hc": "fdfdf4", "size": 1.5, "extra": ["wizhat", "spikes", "brows", "cuffs"]},
	"farmkrag": {"skin": "c89a5a", "shell": "6e4527", "hair": "none", "hc": "", "size": 1.5, "extra": ["strawhat", "spikes", "brows", "cuffs"]},
	"junkkrag": {"skin": "b8733a", "shell": "8a90a0", "hair": "none", "hc": "", "size": 1.5, "extra": ["pothat", "spikes", "brows", "cuffs"]},
	"balloonkrag": {"skin": "6ad0c0", "shell": "ff7ab0", "hair": "none", "hc": "", "size": 1.5, "extra": ["balloon", "spikes", "brows", "cuffs"]},
	"ninjakrag": {"skin": "3a3f5a", "shell": "23233a", "hair": "none", "hc": "", "size": 1.45, "extra": ["headband", "spikes", "brows", "cuffs"]},
	"gigglekrag": {"skin": "c86ad0", "shell": "ffd23a", "hair": "none", "hc": "", "size": 1.5, "extra": ["jesterhat", "spikes", "brows", "cuffs"]},
	"muckykrag": {"skin": "8a6a42", "shell": "5a4226", "hair": "none", "hc": "", "size": 1.5, "extra": ["mudsplat", "spikes", "brows", "cuffs"]},
	"teeterkrag": {"skin": "ff9a3a", "shell": "3f6fd8", "hair": "none", "hc": "", "size": 1.5, "extra": ["beanie", "spikes", "brows", "cuffs"]},
	"dominokrag": {"skin": "f4f0e0", "shell": "23233a", "hair": "none", "hc": "", "size": 1.45, "extra": ["dominohat", "spikes", "brows", "cuffs"]},
	"hockeykrag": {"skin": "5ab8ff", "shell": "e8413b", "hair": "none", "hc": "", "size": 1.45, "extra": ["hockeymask", "spikes", "brows", "cuffs"]},
	"pinballkrag": {"skin": "ff5aa8", "shell": "3f5fe0", "hair": "none", "hc": "", "size": 1.45, "extra": ["bumpercap", "spikes", "brows", "cuffs"]},
	"knightkrag": {"skin": "c4cede", "shell": "b02a2a", "hair": "none", "hc": "", "size": 1.45, "extra": ["helmet", "spikes", "brows", "cuffs"]},
	"steamkrag": {"skin": "7a8494", "shell": "2e7fd8", "hair": "none", "hc": "", "size": 1.45, "extra": ["chimney", "spikes", "brows", "cuffs"]},
	"blazekrag": {"skin": "ff6a2a", "shell": "8a1f1f", "hair": "none", "hc": "", "size": 1.45, "extra": ["flames", "spikes", "brows", "cuffs"]},
	"rocketkrag": {"skin": "ff8a4a", "shell": "3f5fd0", "hair": "none", "hc": "", "size": 1.45, "extra": ["rockethat", "spikes", "brows", "cuffs"]},
	"clockkrag": {"skin": "8f7bd8", "shell": "d9a520", "hair": "none", "hc": "", "size": 1.45, "extra": ["alarm", "spikes", "brows", "cuffs"]},
	"buzzkrag": {"skin": "ffd23e", "shell": "2b2b3a", "hair": "none", "hc": "", "size": 1.45, "extra": ["bee", "spikes", "brows", "cuffs"]},
	"robokrag": {"skin": "b9c2d0", "shell": "5a6478", "hair": "none", "hc": "", "size": 1.5, "extra": ["robot", "spikes", "brows", "cuffs"]},
	"banditkrag": {"skin": "efb24a", "shell": "8a5a2e", "hair": "none", "hc": "", "size": 1.45, "extra": ["cowboy", "spikes", "brows", "cuffs"]},
	"champkrag": {"skin": "efb24a", "shell": "2f6fe0", "hair": "mohawk", "hc": "fdfdff", "size": 1.5, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"stiltkrag": {"skin": "efb24a", "shell": "e8413b", "hair": "tuft", "hc": "3f8fff", "size": 1.3, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"discokrag": {"skin": "efb24a", "shell": "ff4fb0", "hair": "rainbow", "hc": "", "size": 1.45, "extra": ["glasses", "rings", "spikes", "cuffs"]},
	"spookkrag": {"skin": "eef0ff", "shell": "8a6fd0", "hair": "mane", "hc": "c9b8ff", "size": 1.45, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"rexkrag": {"skin": "6fbf4a", "shell": "c9772e", "hair": "mohawk", "hc": "e8413b", "size": 1.5, "extra": ["spikes", "horns", "brows", "cuffs"]},
	"captainkrag": {"skin": "efb24a", "shell": "7a2a2a", "hair": "mane", "hc": "23252e", "size": 1.4, "extra": ["pirate", "spikes", "brows", "cuffs"]},
	"boomkrag": {"skin": "efb24a", "shell": "2f5fae", "hair": "mane", "hc": "3f8fff", "size": 1.4, "extra": ["fuse", "spikes", "brows", "cuffs"]},
}


## A Kragling / King Krag / Dry Krag: a turtle-dragon standing up, with a shell on the back.
static func _turtle_boss(b: Node3D, p: Dictionary, kind: String) -> void:
	var L: Dictionary = BOSS_LOOK[kind]
	var bone: bool = "bone" in L.extra
	var SK := Color(L.skin)
	var SH := Color(L.shell)
	var BELLY := Color("f7ecc8") if not bone else Color("d8d2bd")
	var DARK := SK.darkened(0.25)
	var root := piv(b, Vector3.ZERO)
	root.scale = Vector3.ONE * float(L.size)
	p["boss"] = true
	p["core"] = root
	# legs and big feet
	for s in [-1, 1]:
		var leg := piv(root, Vector3(s * 0.22, 0.46, 0))
		part(leg, cap(0.13, 0.42), Vector3(0, -0.2, 0), SK)
		part(leg, sph(0.17), Vector3(0, -0.4, 0.08), DARK, Vector3(1, 0.6, 1.4))
		for c in [-1, 0, 1]:
			part(leg, sph(0.045), Vector3(c * 0.07, -0.42, 0.29), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
		p["legL" if s < 0 else "legR"] = leg
	# body, belly and the shell on the back
	part(root, sph(0.5), Vector3(0, 0.92, 0), SK, Vector3(1, 1.1, 0.95))
	part(root, sph(0.4), Vector3(0, 0.88, 0.22), BELLY, Vector3(0.95, 1.1, 0.55))
	if bone:   # ribs
		for i in 3:
			part(root, box(Vector3(0.5, 0.05, 0.05)), Vector3(0, 0.75 + i * 0.16, 0.44), Color("8a8170"), Vector3.ONE, Vector3.ZERO, false)
	else:
		for i in 3:
			part(root, box(Vector3(0.48, 0.03, 0.04)), Vector3(0, 0.72 + i * 0.17, 0.43), BELLY.darkened(0.2), Vector3.ONE, Vector3.ZERO, false)
	part(root, hemi(0.56), Vector3(0, 0.95, -0.24), SH, Vector3(1, 1.15, 0.9), Vector3(-PI / 2, 0, 0))
	part(root, cyl(0.58, 0.58, 0.07, 24), Vector3(0, 0.95, -0.24), Color("f7ecc8") if not bone else Color("c9c3b0"), Vector3(1, 1, 1.1), Vector3(PI / 2, 0, 0))
	if "spikes" in L.extra:
		for i in 6:
			var a := TAU * i / 6.0
			var pos := Vector3(cos(a) * 0.3, 0.95 + sin(a) * 0.36, -0.62)
			part(root, cyl(0.0, 0.1, 0.24, 8), pos, Color.WHITE if not bone else Color("ece6d2"), Vector3.ONE, Vector3(-PI / 2, 0, 0))
		part(root, cyl(0.0, 0.12, 0.28, 8), Vector3(0, 0.95, -0.72), Color.WHITE, Vector3.ONE, Vector3(-PI / 2, 0, 0))
	if "fuse" in L.extra:   # BOOM KRAG: a bomb fuse with a glowing spark on top of his shell
		var fuse := piv(root, Vector3(0, 1.05, -0.6))
		part(fuse, cyl(0.12, 0.14, 0.14), Vector3.ZERO, Color("9aa0aa"), Vector3.ONE, Vector3.ZERO, true, 0.3)
		part(fuse, cyl(0.03, 0.03, 0.3, 6), Vector3(0.03, 0.2, 0), Color("c49a6a"), Vector3.ONE, Vector3(0, 0, -0.35), false)
		part(fuse, sph(0.09), Vector3(0.1, 0.36, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 2.0)
	if "key" in L.extra:   # TOY KRAG: a big gold wind-up key in his shell
		var key := piv(root, Vector3(0, 0.95, -0.72))
		part(key, cyl(0.05, 0.05, 0.3, 8), Vector3(0, 0, -0.1), Color("ffcf33"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.3)
		for s in [-1, 1]:
			part(key, sph(0.17), Vector3(s * 0.17, 0, -0.28), Color("ffcf33"), Vector3(1, 0.75, 0.3), Vector3.ZERO, true, 0.3)
		p["key"] = key
	if "crystals" in L.extra:   # CRYSTAL KRAG: glowing crystal shards all over his shell
		for i in 7:
			var a := TAU * i / 7.0
			var r := 0.32 if i > 0 else 0.0
			var pos := Vector3(cos(a) * r, 0.95 + sin(a) * r * 1.15, -0.66)
			part(root, cyl(0.0, 0.09, 0.42 if i == 0 else 0.3, 6), pos, Color("9ff2ff"), Vector3.ONE, Vector3(-PI / 2 + sin(a) * 0.3, 0, cos(a) * 0.3), true, 0.7)
	# a little tail
	part(root, cyl(0.0, 0.12, 0.35, 8), Vector3(0, 0.45, -0.45), SK, Vector3.ONE, Vector3(-2.2, 0, 0))
	# arms
	for s in [-1, 1]:
		var arm := piv(root, Vector3(s * 0.5, 1.2, 0.05))
		part(arm, cap(0.1, 0.46), Vector3(0, -0.2, 0), SK)
		part(arm, sph(0.12), Vector3(0, -0.44, 0.02), SK)
		if "cuffs" in L.extra or "bone" in L.extra:
			part(arm, cyl(0.15, 0.15, 0.12, 10), Vector3(0, -0.3, 0), Color("2b2b33"))
			for k in 4:
				var a2 := TAU * k / 4.0
				part(arm, cyl(0.0, 0.04, 0.1, 6), Vector3(cos(a2) * 0.16, -0.3, sin(a2) * 0.16), Color.WHITE, Vector3.ONE, Vector3(0, a2, -PI / 2), false)
		if "rings" in L.extra:
			part(arm, cyl(0.13, 0.13, 0.06, 12), Vector3(0, -0.34, 0), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, true, 0.4)
		p["armL" if s < 0 else "armR"] = arm
	if "wand" in L.extra:
		var w := piv(p.armR, Vector3(0, -0.44, 0.06))
		part(w, cyl(0.025, 0.025, 0.7, 8), Vector3(0, 0.0, 0.3), Color("ffcf33"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		part(w, sph(0.09), Vector3(0, 0, 0.66), Color("ff6fd0"), Vector3.ONE, Vector3.ZERO, false, 1.2)
	# head
	var head := piv(root, Vector3(0, 1.48, 0.06))
	p["head"] = head
	part(head, sph(0.38), Vector3.ZERO, SK)
	part(head, sph(0.26), Vector3(0, -0.08, 0.3), SK.lightened(0.15), Vector3(1.25, 0.85, 1))
	if bone:   # skull: dark eye holes with blue glowing eyes
		for s in [-1, 1]:
			part(head, sph(0.1), Vector3(s * 0.15, 0.1, 0.28), Color("1b1b24"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
			part(head, sph(0.045), Vector3(s * 0.15, 0.1, 0.33), Color("7fd8ff"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		for i in 5:
			part(head, box(Vector3(0.05, 0.07, 0.03)), Vector3(-0.12 + i * 0.06, -0.24, 0.47), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
	else:
		eyes(head, 0.12, 0.27, 0.14, 0.095)
		part(head, box(Vector3(0.26, 0.035, 0.03)), Vector3(0, -0.24, 0.5), INK, Vector3.ONE, Vector3.ZERO, false)
		part(head, box(Vector3(0.05, 0.06, 0.03)), Vector3(0.07, -0.27, 0.5), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		part(head, sph(0.03), Vector3(s * 0.08, -0.04, 0.56), INK, Vector3.ONE, Vector3.ZERO, false)
	if "brows" in L.extra:
		for s in [-1, 1]:
			part(head, box(Vector3(0.2, 0.06, 0.05)), Vector3(s * 0.15, 0.26, 0.3), INK if kind != "kingkrag" else Color(L.hc), Vector3.ONE, Vector3(0, 0, -s * 0.4), false)
	if "lashes" in L.extra:
		for s in [-1, 1]:
			part(head, box(Vector3(0.12, 0.03, 0.03)), Vector3(s * 0.16, 0.25, 0.33), INK, Vector3.ONE, Vector3(0, 0, s * 0.3), false)
	if "glasses" in L.extra:
		for s in [-1, 1]:
			part(head, cyl(0.1, 0.1, 0.03, 16), Vector3(s * 0.14, 0.12, 0.36), Color("1b1b24"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		part(head, box(Vector3(0.1, 0.025, 0.02)), Vector3(0, 0.14, 0.38), Color("1b1b24"), Vector3.ONE, Vector3.ZERO, false)
	if "tooth" in L.extra:
		part(head, box(Vector3(0.08, 0.1, 0.04)), Vector3(0, -0.3, 0.52), Color.WHITE)
	if "jaw" in L.extra:
		part(head, sph(0.2), Vector3(0, -0.28, 0.25), SK.darkened(0.1), Vector3(1.3, 0.7, 1))
	if "bandana" in L.extra:
		part(head, cyl(0.39, 0.39, 0.08, 18), Vector3(0, 0.12, 0), Color("e8413b"), Vector3(1, 1, 1))
	if "bouncecrown" in L.extra:   # BOUNCE KRAG: a big puffy blow-up crown: a fat stripy band, five puffy points with balls on top, shiny spots and an air valve (his eyes stay clear)
		var bcc := [Color("e8413b"), Color("ffd23a"), Color("3a8ae8"), Color("4ac05a"), Color("ff6aa8")]
		for k in 5:
			var bpa := -PI / 2.0 + k * TAU / 5.0 + PI
			var bpp := Vector3(cos(bpa) * 0.27, 0.0, -0.02 + sin(bpa) * 0.27)
			part(head, sph(0.115), bpp + Vector3(0, 0.47, 0), bcc[k], Vector3(1, 1.45, 1))
			part(head, sph(0.07), bpp * 1.05 + Vector3(0, 0.67, 0), bcc[(k + 2) % 5])
			part(head, sph(0.028), bpp * 1.3 + Vector3(0, 0.52, 0), Color("ffffff"), Vector3(0.7, 1.8, 0.5), Vector3.ZERO, false)
		for k in 14:
			var bba := k * TAU / 14.0
			part(head, sph(0.095), Vector3(cos(bba) * 0.3, 0.35, -0.02 + sin(bba) * 0.3), Color("e8413b") if k % 2 == 0 else Color("ffd23a"), Vector3(1.15, 0.95, 1.15), Vector3(0, -bba, 0))
		part(head, cyl(0.03, 0.03, 0.08, 8), Vector3(0, 0.36, -0.42), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		part(head, sph(0.04), Vector3(0, 0.36, -0.46), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	if "popcornhat" in L.extra:   # POPCORN KRAG: a giant red and white striped popcorn tub on his head, overflowing with fluffy buttery popcorn
		part(head, cyl(0.36, 0.28, 0.42, 20), Vector3(0, 0.52, -0.04), Color("fdfdf4"))
		for k in 8:
			var pta := k * TAU / 8.0 + TAU / 16.0
			part(head, box(Vector3(0.14, 0.43, 0.03)), Vector3(cos(pta) * 0.335, 0.52, -0.04 + sin(pta) * 0.335), Color("e8413b"), Vector3.ONE, Vector3(0.19, PI / 2 - pta, 0), false)
		part(head, cyl(0.38, 0.38, 0.05, 20), Vector3(0, 0.74, -0.04), Color("e8413b"))
		for k in 22:
			var ppa := k * 2.4
			var ppr := 0.04 + (k % 5) * 0.07
			var ppy := 0.76 + (0.36 - ppr) * 0.5 + (k % 2) * 0.03
			part(head, sph(0.085 + (k % 3) * 0.012), Vector3(cos(ppa) * ppr, ppy, -0.04 + sin(ppa) * ppr), Color("ffe27a" if k % 5 == 2 else "fff0c0"), Vector3.ONE, Vector3.ZERO, true, 0.25)
		for q in [[0.3, 0.58, 0.22], [-0.32, 0.5, 0.18], [0.36, 0.42, -0.1]]:   # a few bits spilled down the side
			part(head, sph(0.06), Vector3(q[0], q[1], -0.04 + q[2]), Color("fff0c0"))
	if "tacohat" in L.extra:   # TACO KRAG: a giant crunchy taco on his head like a hat (a golden shell, round side down, with lettuce, tomato and cheese poking out the top)
		part(head, hemi(0.46), Vector3(0, 0.62, -0.04), Color("f2c14e"), Vector3(1.05, 0.85, 0.45), Vector3(PI, 0, 0))
		part(head, cyl(0.43, 0.43, 0.03, 20), Vector3(0, 0.62, -0.04), Color("8a4a26"), Vector3(1.05, 1, 0.42), Vector3.ZERO, false)
		for q in [[-0.24, 0.53, 0.17], [0.17, 0.46, 0.165], [0.04, 0.56, 0.2], [-0.08, 0.4, 0.15], [0.3, 0.55, 0.15], [-0.33, 0.57, 0.14]]:
			part(head, sph(0.028), Vector3(q[0], q[1], -0.04 + q[2]), Color("d8962e"), Vector3(1.3, 1, 0.5), Vector3.ZERO, false)
		for k in 8:
			part(head, sph(0.085), Vector3(-0.385 + k * 0.11, 0.65 + (k % 2) * 0.02, -0.04), Color("5ec04a"), Vector3(1, 0.7, 1.6))
		for k in 4:
			part(head, box(Vector3(0.1, 0.08, 0.1)), Vector3(-0.25 + k * 0.17, 0.72, -0.04 + (k % 2) * 0.05), Color("e8413b"), Vector3.ONE, Vector3(0, 0.4 * k, 0.3))
		for k in 7:
			part(head, box(Vector3(0.028, 0.15, 0.028)), Vector3(-0.33 + k * 0.11, 0.74, -0.07 + (k % 3) * 0.05), Color("ffb02e"), Vector3.ONE, Vector3(0, 0, -0.5 + (k % 3) * 0.5), false)
	if "lighthousehat" in L.extra:   # FOGHORN KRAG: a red and white striped lighthouse for a tall hat (grey rocks, a black gallery, a glowing lamp, a red roof)
		part(head, cyl(0.34, 0.37, 0.08, 20), Vector3(0, 0.43, -0.04), Color("8a8e96"))
		for k in 4:
			part(head, cyl(0.25 - (k + 1) * 0.025, 0.25 - k * 0.025, 0.13, 18), Vector3(0, 0.535 + k * 0.13, -0.04), Color("e8413b" if k % 2 == 0 else "fdfdf4"))
		part(head, cyl(0.2, 0.2, 0.035, 18), Vector3(0, 0.99, -0.04), Color("2a2f3a"))
		part(head, cyl(0.1, 0.1, 0.13, 14), Vector3(0, 1.07, -0.04), Color("fff07a"), Vector3.ONE, Vector3.ZERO, true, 1.2)
		part(head, cyl(0.02, 0.15, 0.13, 16), Vector3(0, 1.2, -0.04), Color("e8413b"))
		part(head, sph(0.035), Vector3(0, 1.28, -0.04), Color("ffd23a"))
		for sx9 in [-1, 1]:
			part(head, cyl(0.03, 0.09, 0.3, 10), Vector3(sx9 * 0.24, 1.07, -0.04), Color("fff4b0"), Vector3.ONE, Vector3(0, 0, sx9 * PI / 2), false, 0.8)
	if "plungerhat" in L.extra:   # PLUNGER KRAG: a giant red plunger stuck on his head like a hat (red rubber cup, tall wooden handle, red knob), a bit tipped over
		part(head, cyl(0.33, 0.35, 0.06, 22), Vector3(0, 0.37, -0.05), Color("b8282b"), Vector3.ONE, Vector3(0, 0, 0.14))
		part(head, hemi(0.32), Vector3(-0.005, 0.39, -0.05), Color("e8413b"), Vector3(1, 0.8, 1), Vector3(0, 0, 0.14))
		part(head, sph(0.06), Vector3(-0.14, 0.58, 0.12), Color("ffa0a0"), Vector3(1, 0.6, 0.5), Vector3.ZERO, false)
		part(head, cyl(0.05, 0.05, 0.7, 12), Vector3(-0.08, 0.96, -0.05), Color("e0a868"), Vector3.ONE, Vector3(0, 0, 0.14))
		part(head, cyl(0.06, 0.06, 0.09, 12), Vector3(-0.123, 1.26, -0.05), Color("c88a4a"), Vector3.ONE, Vector3(0, 0, 0.14))
		part(head, sph(0.09), Vector3(-0.14, 1.36, -0.05), Color("e8413b"))
	if "noodlehat" in L.extra:   # NOODLE KRAG: a plate heaped with spaghetti, tomato sauce and a meatball on his head, noodles hanging down like hair (his eyes stay clear)
		part(head, cyl(0.485, 0.485, 0.03, 24), Vector3(0, 0.345, -0.04), Color("3a8ae8"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.47, 0.4, 0.06, 24), Vector3(0, 0.37, -0.04), Color("fdfdf4"))
		for k in 16:
			var nka := -PI + 0.2 + k * 0.4
			if sin(nka) > 0.35:
				continue
			var nkl := 0.34 + (k % 3) * 0.1
			var nkp := Vector3(cos(nka) * 0.45, 0.0, -0.04 + sin(nka) * 0.45)
			part(head, cap(0.032, nkl * 0.55), nkp + Vector3(0, 0.34 - nkl * 0.25, 0), Color("ffe08a"), Vector3.ONE, Vector3(0, -nka, 0.16))
			part(head, cap(0.032, nkl * 0.55), nkp * 1.03 + Vector3(0, 0.34 - nkl * 0.72, 0), Color("ffe08a"), Vector3.ONE, Vector3(0, -nka, -0.16))
		part(head, sph(0.36), Vector3(0, 0.45, -0.04), Color("f2d27a"), Vector3(1, 0.42, 1))
		part(head, sph(0.25), Vector3(0, 0.53, -0.04), Color("f2d27a"), Vector3(1, 0.55, 1))
		for k in 12:
			var nsa := k * 2.4
			var nsr := 0.12 + (k % 3) * 0.07
			part(head, cap(0.02, 0.22), Vector3(cos(nsa) * nsr, 0.6 - nsr * 0.42, -0.04 + sin(nsa) * nsr), Color("dcae46"), Vector3.ONE, Vector3(0, -nsa - PI / 2, PI / 2 - 0.3), false)
		part(head, sph(0.17), Vector3(0, 0.62, -0.04), Color("e8413b"), Vector3(1, 0.38, 1))
		part(head, sph(0.13), Vector3(0, 0.72, -0.04), Color("8a4a2a"))
		for k in 5:
			part(head, sph(0.022), Vector3(cos(k * 1.3) * 0.08, 0.72 + sin(k * 2.1) * 0.06, -0.04 + 0.11), Color("6a3a20"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
		part(head, sph(0.06), Vector3(0.03, 0.85, -0.04), Color("4aa83a"), Vector3(1.4, 0.35, 0.7), Vector3(0, 0.6, 0.2))
	if "burgerhat" in L.extra:   # BURGER KRAG: a giant burger on his head (sesame bun, patty, cheese, lettuce)
		part(head, cyl(0.4, 0.37, 0.09, 20), Vector3(0, 0.42, -0.04), Color("e8a850"))
		for k in 8:
			var bla := k * TAU / 8.0
			part(head, sph(0.1), Vector3(cos(bla) * 0.37, 0.475, -0.04 + sin(bla) * 0.37), Color("5ec04a"), Vector3(1.2, 0.4, 1.2), Vector3.ZERO, false)
		part(head, cyl(0.42, 0.42, 0.1, 20), Vector3(0, 0.51, -0.04), Color("7a4426"))
		part(head, box(Vector3(0.66, 0.035, 0.66)), Vector3(0, 0.575, -0.04), Color("ffc82a"), Vector3.ONE, Vector3(0, 0.785, 0))
		part(head, hemi(0.42), Vector3(0, 0.59, -0.04), Color("f0b058"), Vector3(1, 0.85, 1))
		for k in 9:
			var bsa := k * 2.4
			var bsr := 0.12 + (k % 3) * 0.09
			part(head, sph(0.03), Vector3(cos(bsa) * bsr, 0.59 + sqrt(maxf(0.0, 0.1764 - bsr * bsr)) * 0.85, -0.04 + sin(bsa) * bsr), Color("fffbe8"), Vector3(1.4, 0.6, 0.8), Vector3(0, bsa, 0), false)
	if "tikimask" in L.extra:   # TIKI KRAG: a big smiling carved wooden tiki mask headdress on top of his head (his own eyes stay free), green leaves on top and a pink flower
		part(head, cyl(0.3, 0.33, 0.08, 18), Vector3(0, 0.33, -0.03), Color("8a5a2e"))
		part(head, box(Vector3(0.58, 0.56, 0.4)), Vector3(0, 0.66, -0.05), Color("c08040"))
		part(head, box(Vector3(0.6, 0.06, 0.42)), Vector3(0, 0.4, -0.05), Color("26b0a0"), Vector3.ONE, Vector3.ZERO, false)
		part(head, box(Vector3(0.6, 0.06, 0.42)), Vector3(0, 0.93, -0.05), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		part(head, box(Vector3(0.5, 0.06, 0.06)), Vector3(0, 0.83, 0.16), Color("7a4a22"), Vector3.ONE, Vector3.ZERO, false)
		for sx in [-1.0, 1.0]:
			part(head, sph(0.085), Vector3(sx * 0.13, 0.73, 0.15), Color("fdfdf4"), Vector3(1.1, 0.9, 0.5), Vector3.ZERO, false)
			part(head, sph(0.045), Vector3(sx * 0.13, 0.72, 0.19), Color("2b2233"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			part(head, sph(0.05), Vector3(sx * 0.21, 0.57, 0.16), Color("ff8a6a"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		part(head, box(Vector3(0.08, 0.12, 0.06)), Vector3(0, 0.64, 0.17), Color("9a6230"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.13), Vector3(0, 0.51, 0.15), Color("5a2a18"), Vector3(1.5, 0.55, 0.4), Vector3.ZERO, false)
		part(head, box(Vector3(0.26, 0.035, 0.03)), Vector3(0, 0.535, 0.2), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.05), Vector3(0, 0.485, 0.19), Color("ff7a9a"), Vector3(1.4, 0.6, 0.5), Vector3.ZERO, false)
		for k in 7:
			var la := -1.2 + k * 0.4
			part(head, cap(0.07, 0.5), Vector3(-sin(la) * 0.24, 0.96 + cos(la) * 0.24, -0.06), Color("4ec04a") if k % 2 == 0 else Color("2f9a3a"), Vector3(1, 1, 0.35), Vector3(0, 0, la))
		for k in 5:
			var pa := k * TAU / 5.0
			part(head, sph(0.06), Vector3(0.31, 0.46 + cos(pa) * 0.06, 0.12 + sin(pa) * 0.06), Color("ff6ab4"), Vector3(0.5, 1, 1), Vector3.ZERO, false)
		part(head, sph(0.035), Vector3(0.33, 0.46, 0.12), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	if "petalhat" in L.extra:   # BLOSSOM KRAG: a giant sunflower round his face: a brown seed ring, yellow and orange petals all round (none under his chin) and two leaves at his neck
		part(head, cyl(0.47, 0.47, 0.06, 24), Vector3(0, 0.02, -0.12), Color("8a5a2a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		for k in 16:
			var pa := k * TAU / 16.0
			if cos(pa) < -0.72:
				continue
			part(head, sph(0.15), Vector3(sin(pa) * 0.6, 0.02 + cos(pa) * 0.6, -0.1), Color("ffd23a"), Vector3(0.6, 1.4, 0.25), Vector3(0, 0, -pa))
		for k in 16:
			var pb := (k + 0.5) * TAU / 16.0
			if cos(pb) < -0.72:
				continue
			part(head, sph(0.12), Vector3(sin(pb) * 0.5, 0.02 + cos(pb) * 0.5, -0.06), Color("ff9a2a"), Vector3(0.6, 1.3, 0.25), Vector3(0, 0, -pb), false)
		for s in [-1, 1]:
			part(head, sph(0.17), Vector3(s * 0.36, -0.36, 0.0), Color("3aa83a"), Vector3(1.4, 0.3, 0.7), Vector3(0, 0, s * 0.5))
	if "bobblehat" in L.extra:   # SNOWBALL KRAG: a big knitted red bobble hat with white stripes, a ribbed white cuff, a giant fluffy pompom and earflaps with tassels
		part(head, hemi(0.4), Vector3(0, 0.42, -0.04), Color("e8413b"), Vector3(1, 0.88, 1))
		for k in 2:
			var bh := 0.1 + k * 0.1
			var br := 0.4 * sqrt(1.0 - pow(bh / 0.352, 2.0)) + 0.008
			part(head, cyl(br - 0.012, br, 0.05, 24), Vector3(0, 0.42 + bh, -0.04), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.41, 0.42, 0.15, 24), Vector3(0, 0.4, -0.04), Color("fdfdf4"))
		for k in 18:
			var ra := k * TAU / 18.0
			part(head, box(Vector3(0.03, 0.13, 0.02)), Vector3(cos(ra) * 0.418, 0.4, -0.04 + sin(ra) * 0.418), Color("d4d8e4"), Vector3.ONE, Vector3(0, -ra, 0), false)
		part(head, sph(0.17), Vector3(0, 0.9, -0.04), Color("fdfdf4"))
		for k in 7:
			var pa := k * TAU / 7.0
			part(head, sph(0.075), Vector3(cos(pa) * 0.14, 0.9 + sin(pa * 2.0) * 0.05, -0.04 + sin(pa) * 0.14), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		for s in [-1.0, 1.0]:
			part(head, sph(0.15), Vector3(s * 0.34, 0.22, -0.06), Color("e8413b"), Vector3(0.4, 1.0, 0.85))
			part(head, cyl(0.014, 0.014, 0.22, 6), Vector3(s * 0.36, 0.02, -0.06), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
			part(head, sph(0.06), Vector3(s * 0.36, -0.11, -0.06), Color("fdfdf4"))
	if "golfcap" in L.extra:   # GOLFER KRAG: a puffy blue and white chequered golf cap with a short brim, a red pompom and a tiny golf flag
		part(head, cyl(0.47, 0.42, 0.2, 20), Vector3(0, 0.46, -0.04), Color("3a6ae8"))
		for gi in 9:
			for gj in 9:
				var qx := -0.4 + gi * 0.1
				var qz := -0.44 + gj * 0.1
				if (gi + gj) % 2 == 0 and qx * qx + (qz + 0.04) * (qz + 0.04) < 0.15:
					part(head, box(Vector3(0.1, 0.012, 0.1)), Vector3(qx, 0.565, qz), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		for k in 18:
			if k % 2 == 0:
				var ca := k * TAU / 18.0
				part(head, box(Vector3(0.15, 0.1, 0.02)), Vector3(sin(ca) * 0.462, 0.5, cos(ca) * 0.462 - 0.04), Color("fdfdf4"), Vector3.ONE, Vector3(0, ca, 0), false)
		part(head, cyl(0.435, 0.435, 0.07, 20), Vector3(0, 0.37, -0.04), Color("23336a"))
		part(head, box(Vector3(0.46, 0.04, 0.22)), Vector3(0, 0.36, 0.44), Color("23336a"), Vector3.ONE, Vector3(-0.15, 0, 0))
		part(head, sph(0.14), Vector3(0, 0.68, -0.04), Color("e8413b"))
		part(head, cyl(0.018, 0.018, 0.34, 6), Vector3(-0.3, 0.68, -0.24), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, 0.25))
		part(head, box(Vector3(0.2, 0.13, 0.02)), Vector3(-0.42, 0.76, -0.24), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, 0.25))
	if "umbrellahat" in L.extra:   # STORM KRAG: a big red and white striped umbrella on his head as a hat (wavy edge, yellow knob, two raindrops)
		part(head, cyl(0.045, 0.045, 0.34, 8), Vector3(0, 0.44, -0.02), Color("8a5a2a"))
		var uc := ["e8413b", "fdfdf4", "e8413b", "fdfdf4"]
		for k in 4:
			part(head, cyl(0.74 - (k + 1) * 0.17, 0.74 - k * 0.17, 0.1, 24), Vector3(0, 0.62 + k * 0.1, -0.02), Color(uc[k]))
		for k in 12:
			var ua := k * TAU / 12.0
			part(head, sph(0.075), Vector3(cos(ua) * 0.7, 0.565, -0.02 + sin(ua) * 0.7), Color(uc[k % 2]), Vector3(1, 0.55, 1), Vector3.ZERO, false)
		part(head, sph(0.075), Vector3(0, 1.0, -0.02), Color("ffd23a"))
		for s in [-1.0, 1.0]:
			part(head, sph(0.045), Vector3(s * 0.78, 0.38 + s * 0.05, 0.1), Color("6ac8ff"), Vector3(0.7, 1.4, 0.7), Vector3.ZERO, false)
	if "sockhat" in L.extra:   # SOCK KRAG: a giant floppy white sock with purple stripes on his head (purple cuff, yellow heel and toe) and green stink lines
		part(head, cyl(0.34, 0.37, 0.14, 18), Vector3(0, 0.36, -0.04), Color("8a5bc4"), Vector3.ONE, Vector3(-0.2, 0, 0))
		part(head, cyl(0.27, 0.31, 0.36, 16), Vector3(0.02, 0.6, -0.06), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -0.15))
		for k in 2:
			part(head, cyl(0.305 - k * 0.015, 0.305 - k * 0.015, 0.055, 16), Vector3(0.012 + k * 0.02, 0.55 + k * 0.13, -0.06), Color("8a5bc4"), Vector3.ONE, Vector3(0, 0, -0.15), false)
		part(head, sph(0.27), Vector3(0.08, 0.82, -0.06), Color("fdfdf4"))
		part(head, sph(0.17), Vector3(0.0, 0.924, -0.06), Color("ffd23a"))
		part(head, cyl(0.24, 0.26, 0.42, 16), Vector3(0.259, 0.709, -0.06), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -2.13))
		for k in 2:
			part(head, cyl(0.265, 0.265, 0.055, 16), Vector3(0.187 + k * 0.107, 0.753 - k * 0.067, -0.06), Color("8a5bc4"), Vector3.ONE, Vector3(0, 0, -2.13), false)
		part(head, sph(0.24), Vector3(0.47, 0.56, -0.06), Color("ffd23a"), Vector3(1.05, 1, 1))
		for s in 2:
			for k in 3:
				part(head, cap(0.028, 0.12), Vector3(0.5 + s * 0.14 + (k % 2) * 0.04, 0.86 + s * 0.06 + k * 0.09, -0.06), Color("7ad04a"), Vector3.ONE, Vector3(0, 0, 0.5 if k % 2 == 0 else -0.5), false, 0.4)
	if "chomphat" in L.extra:   # CHOMPER KRAG: a big red biting plant head with white spots, a friendly toothy grin and leaves
		for k in 4:   # green leaves round its stalk (at the sides and the back: his eyes stay clear)
			var a: float = [0.2, PI - 0.2, -PI / 2 - 0.75, -PI / 2 + 0.75][k]
			part(head, sph(0.23), Vector3(cos(a) * 0.276, 0.427, sin(a) * 0.276 - 0.04), Color("3aa83a"), Vector3(1, 0.2, 0.48), Vector3(0, -a, 0.35))
		part(head, cyl(0.092, 0.115, 0.23, 10), Vector3(0, 0.474, -0.04), Color("2f9a3a"))
		part(head, sph(0.31), Vector3(0, 0.807, -0.04), Color("8a2232"), Vector3(0.85, 0.6, 0.85), Vector3.ZERO, false)
		part(head, sph(0.414), Vector3(0, 0.979, -0.052), Color("e8413b"), Vector3(1, 0.62, 0.95), Vector3(-0.5, 0, 0))
		part(head, sph(0.368), Vector3(0, 0.634, -0.017), Color("e8413b"), Vector3(0.95, 0.42, 0.9), Vector3(0.38, 0, 0))
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(-0.198, 0.922, 0.227), Color("fdfdf4"), Vector3.ONE, Vector3(PI, 0, 0), false)
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(-0.074, 0.951, 0.28), Color("fdfdf4"), Vector3.ONE, Vector3(PI, 0, 0), false)
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(0.074, 0.951, 0.28), Color("fdfdf4"), Vector3.ONE, Vector3(PI, 0, 0), false)
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(0.198, 0.922, 0.227), Color("fdfdf4"), Vector3.ONE, Vector3(PI, 0, 0), false)
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(-0.128, 0.644, 0.238), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(0, 0.633, 0.266), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.014, 0.039, 0.075, 6), Vector3(0.128, 0.644, 0.238), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.086), Vector3(0, 1.269, 0.134), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(0.161, 0, 0), false)
		part(head, sph(0.081), Vector3(0.348, 1.125, 0.086), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(0.418, 0, -0.918), false)
		part(head, sph(0.081), Vector3(-0.348, 1.125, 0.086), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(0.418, 0, 0.918), false)
		part(head, sph(0.075), Vector3(0.206, 1.136, -0.218), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-0.639, 0, -0.346), false)
		part(head, sph(0.075), Vector3(-0.206, 1.136, -0.218), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-0.639, 0, 0.346), false)
		part(head, sph(0.069), Vector3(0.22, 0.921, -0.36), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-1.424, 0, -0.488), false)
		part(head, sph(0.069), Vector3(-0.22, 0.921, -0.36), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-1.424, 0, 0.488), false)
		part(head, sph(0.069), Vector3(0, 1.161, -0.244), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-0.638, 0, 0), false)
		part(head, sph(0.057), Vector3(0.331, 0.584, 0.073), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(2.496, 0, -1.189), false)
		part(head, sph(0.057), Vector3(-0.331, 0.584, 0.073), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(2.496, 0, 1.189), false)
	if "bombhelmet" in L.extra:   # MEGA BOMB KRAG: a giant blue bomb on his head with a lit fuse and a white shine
		part(head, sph(0.5), Vector3(0, 0.55, -0.05), Color("2a4ac8"), Vector3(1.05, 0.75, 1.05))
		part(head, sph(0.12), Vector3(0.18, 0.75, 0.25), Color("8ab8ff"))
		part(head, cyl(0.12, 0.12, 0.12, 10), Vector3(0, 0.92, -0.05), Color("6a6a7a"))
		part(head, cyl(0.03, 0.03, 0.2, 6), Vector3(0.05, 1.06, -0.05), Color("a86a3a"), Vector3.ONE, Vector3(0, 0, -0.4))
		part(head, sph(0.08), Vector3(0.1, 1.17, -0.05), Color("ffd23a"))
	if "pencilhat" in L.extra:   # TEACHER KRAG: a giant yellow pencil lying on his head, with a pink eraser
		part(head, cyl(0.12, 0.12, 1.0, 6), Vector3(0, 0.62, -0.05), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2))
		part(head, cyl(0.125, 0.125, 0.18, 10), Vector3(-0.58, 0.62, -0.05), Color("b8bcc8"), Vector3.ONE, Vector3(0, 0, PI / 2))
		part(head, cyl(0.12, 0.12, 0.16, 10), Vector3(-0.74, 0.62, -0.05), Color("ff8ac8"), Vector3.ONE, Vector3(0, 0, PI / 2))
		part(head, cyl(0.0, 0.12, 0.25, 6), Vector3(0.62, 0.62, -0.05), Color("f8d89a"), Vector3.ONE, Vector3(0, 0, -PI / 2))
		part(head, cyl(0.0, 0.04, 0.08, 6), Vector3(0.74, 0.62, -0.05), Color("23233a"), Vector3.ONE, Vector3(0, 0, -PI / 2))
	if "shophat" in L.extra:   # SHOPPER KRAG: a red shopping basket upside down on his head, with a handle
		part(head, box(Vector3(0.8, 0.3, 0.7)), Vector3(0, 0.6, -0.05), Color("e8413b"))
		for k in 3:
			part(head, box(Vector3(0.82, 0.03, 0.72)), Vector3(0, 0.5 + k * 0.1, -0.05), Color("c8281e"))
		part(head, cyl(0.03, 0.03, 0.6, 6), Vector3(0, 0.82, -0.05), Color("6a6a7a"), Vector3.ONE, Vector3(0, 0, PI / 2))
	if "wafflehat" in L.extra:   # WAFFLE KRAG: a stack of 3 waffles on his head with a pat of butter and syrup
		for k in 3:
			part(head, cyl(0.42, 0.42, 0.1, 16), Vector3(0, 0.5 + k * 0.11, -0.05), Color("d89a4a" if k % 2 == 0 else "e8b060"))
		for gx in [-0.2, 0.0, 0.2]:
			part(head, box(Vector3(0.04, 0.02, 0.7)), Vector3(gx, 0.78, -0.05), Color("a86a2a"))
		part(head, box(Vector3(0.2, 0.08, 0.2)), Vector3(0, 0.82, -0.05), Color("ffe680"))
		part(head, cyl(0.1, 0.1, 0.25, 8), Vector3(0.38, 0.55, 0.1), Color("c8641a"))
	if "froghat" in L.extra:   # FROG KRAG: a green frog hat with big round eyes on top
		part(head, sph(0.5), Vector3(0, 0.32, -0.05), Color("5ec04a"), Vector3(1.05, 0.5, 1.05))
		for sx in [-1.0, 1.0]:
			part(head, sph(0.17), Vector3(sx * 0.24, 0.62, 0.15), Color("5ec04a"))
			part(head, sph(0.11), Vector3(sx * 0.24, 0.65, 0.26), Color("fdfdf4"))
			part(head, sph(0.06), Vector3(sx * 0.24, 0.66, 0.34), Color("23233a"))
	if "gumcap" in L.extra:   # GUMBALL KRAG: a pink cap with a big gum bubble on top and gumball spots
		part(head, sph(0.5), Vector3(0, 0.3, -0.05), Color("ff6ab4"), Vector3(1.05, 0.5, 1.05))
		part(head, box(Vector3(0.6, 0.06, 0.35)), Vector3(0, 0.3, 0.5), Color("ff6ab4"))
		part(head, sph(0.3), Vector3(0, 0.75, -0.05), Color("ff8ac8"))
		part(head, sph(0.08), Vector3(0.1, 0.86, 0.15), Color("ffd8ec"))
		var gc := ["ffd23a", "3a8ae8", "5ec04a"]
		for k in 3:
			part(head, sph(0.07), Vector3(-0.3 + k * 0.3, 0.42, 0.35), Color(gc[k]))
	if "pilotcap" in L.extra:   # PILOT KRAG: a brown leather pilot cap with big goggles and a white scarf
		part(head, sph(0.5), Vector3(0, 0.3, -0.05), Color("8a5a3a"), Vector3(1.05, 0.55, 1.05))
		part(head, box(Vector3(1.0, 0.07, 0.1)), Vector3(0, 0.42, 0.4), Color("3a3a4a"))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.14, 0.14, 0.08, 14), Vector3(sx * 0.2, 0.46, 0.46), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			part(head, cyl(0.1, 0.1, 0.09, 14), Vector3(sx * 0.2, 0.46, 0.47), Color("8ad8ff"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		part(head, cyl(0.42, 0.42, 0.1, 16), Vector3(0, -0.42, 0.05), Color("fdfdf4"))
	if "catears" in L.extra:   # KITTY KRAG: a pink headband with pointy cat ears and a little bell
		part(head, box(Vector3(1.0, 0.08, 0.14)), Vector3(0, 0.52, 0.0), Color("f48ab8"))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.0, 0.2, 0.36, 4), Vector3(sx * 0.32, 0.74, 0.0), Color("f48ab8"), Vector3(1, 1, 0.5), Vector3(0, PI / 4, sx * -0.25))
			part(head, cyl(0.0, 0.11, 0.24, 4), Vector3(sx * 0.32, 0.72, 0.06), Color("fdfdf4"), Vector3(1, 1, 0.4), Vector3(0, PI / 4, sx * -0.25))
		part(head, sph(0.08), Vector3(0, -0.42, 0.45), Color("ffd23a"))
	if "owlhood" in L.extra:   # OWL KRAG: a feathery brown owl hood with pointy ear tufts and big yellow owl eyes
		part(head, sph(0.56), Vector3(0, 0.25, -0.05), Color("8a5a3a"), Vector3(1, 0.8, 1))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.0, 0.14, 0.3, 4), Vector3(sx * 0.32, 0.72, 0.0), Color("6a4a2a"), Vector3.ONE, Vector3(0, 0, sx * -0.35))
			part(head, cyl(0.15, 0.15, 0.04, 16), Vector3(sx * 0.2, 0.5, 0.42), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
			part(head, cyl(0.07, 0.07, 0.05, 12), Vector3(sx * 0.2, 0.5, 0.43), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		part(head, cyl(0.0, 0.07, 0.14, 4), Vector3(0, 0.38, 0.5), Color("ff9a2e"), Vector3.ONE, Vector3(PI / 2 + 0.4, 0, 0))
	if "beaniecap" in L.extra:   # RAINBOW KRAG: a rainbow striped propeller cap
		var bands := ["e8413b", "ffd23a", "5ec04a", "3a8ae8"]
		for k in 4:
			var r0 := 0.5 - k * 0.11
			part(head, cyl(r0 - 0.1, r0, 0.08, 20), Vector3(0, 0.44 + k * 0.08, 0.05), Color(bands[k]))
		part(head, cyl(0.02, 0.02, 0.18, 6), Vector3(0, 0.84, 0.05), Color("b8bcc8"))
		part(head, box(Vector3(0.6, 0.02, 0.1)), Vector3(0, 0.93, 0.05), Color("e8413b"), Vector3.ONE, Vector3(0, 0.5, 0))
		part(head, box(Vector3(0.6, 0.02, 0.1)), Vector3(0, 0.93, 0.05), Color("3a8ae8"), Vector3.ONE, Vector3(0, -1.07, 0))
		part(head, box(Vector3(0.4, 0.04, 0.3)), Vector3(0, 0.44, 0.5), Color("e8413b"))
	if "chocohat" in L.extra:   # CHOCO KRAG: a tall chocolate top hat with a pink band and a candy on top
		part(head, cyl(0.62, 0.62, 0.06, 20), Vector3(0, 0.5, 0.05), Color("4a2a10"))
		part(head, cyl(0.4, 0.42, 0.6, 20), Vector3(0, 0.82, 0.05), Color("6a3a1a"))
		part(head, cyl(0.43, 0.43, 0.12, 20), Vector3(0, 0.6, 0.05), Color("f48ab8"))
		part(head, sph(0.1), Vector3(0, 1.17, 0.05), Color("e8413b"))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.0, 0.06, 0.1, 6), Vector3(sx * 0.13, 1.17, 0.05), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, sx * PI / 2))
	if "gamerheadset" in L.extra:   # PIXEL KRAG: a big black gamer headset with red ear cups, green lights and a mic
		part(head, box(Vector3(1.12, 0.1, 0.22)), Vector3(0, 0.56, 0.05), Color("23233a"))
		for sx in [-1.0, 1.0]:
			part(head, box(Vector3(0.1, 0.4, 0.2)), Vector3(sx * 0.56, 0.38, 0.05), Color("23233a"))
			part(head, cyl(0.2, 0.2, 0.14, 16), Vector3(sx * 0.6, 0.1, 0.05), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
			part(head, sph(0.05), Vector3(sx * 0.68, 0.1, 0.05), Color("3ae86a"))
		part(head, box(Vector3(0.05, 0.05, 0.45)), Vector3(0.55, -0.08, 0.3), Color("23233a"), Vector3.ONE, Vector3(0, 0.4, 0))
		part(head, sph(0.07), Vector3(0.45, -0.08, 0.52), Color("4a4a5a"))
	if "spacehelmet" in L.extra:   # ASTRO KRAG: a round glass space helmet with a white rim and an antenna
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.8, 0.9, 1.0, 0.3)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var gb := MeshInstance3D.new()
		gb.mesh = sph(0.62)
		gb.material_override = glass
		gb.position = Vector3(0, 0.06, 0.1)
		head.add_child(gb)
		part(head, cyl(0.6, 0.64, 0.14, 20), Vector3(0, -0.46, 0.1), Color("fdfdf4"))
		part(head, cyl(0.02, 0.02, 0.4, 6), Vector3(0.2, 0.78, 0.1), Color("b8bcc8"))
		part(head, sph(0.06), Vector3(0.2, 0.98, 0.1), Color("e8413b"))
	if "divehelmet" in L.extra:   # SUB KRAG: a brass diving helmet: a round glass bubble with a brass rim and bolts
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.7, 0.9, 1.0, 0.3)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var gb := MeshInstance3D.new()
		gb.mesh = sph(0.62)
		gb.material_override = glass
		gb.position = Vector3(0, 0.06, 0.1)
		head.add_child(gb)
		part(head, cyl(0.6, 0.64, 0.14, 20), Vector3(0, -0.46, 0.1), Color("c8963a"))
		part(head, cyl(0.12, 0.12, 0.16, 12), Vector3(0, 0.66, 0.1), Color("c8963a"))
		for k in 4:
			var a := TAU * k / 4.0 + PI / 4
			part(head, sph(0.06), Vector3(cos(a) * 0.62, -0.42, 0.1 + sin(a) * 0.62), Color("ffd23a"))
	if "ridehelmet" in L.extra:   # COASTER KRAG: a round red and yellow ride helmet with big goggles
		part(head, sph(0.44), Vector3(0, 0.12, -0.04), Color("e8413b"), Vector3(1, 0.8, 1))
		part(head, box(Vector3(0.12, 0.3, 0.8)), Vector3(0, 0.32, -0.04), Color("ffd23a"))
		part(head, box(Vector3(0.7, 0.08, 0.08)), Vector3(0, 0.1, 0.36), Color("23233a"))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.1, 0.1, 0.05, 14), Vector3(sx * 0.15, 0.1, 0.4), Color("8ad8ff"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	if "magictop" in L.extra:   # MAGICIAN KRAG: a tall black top hat with a red band and a white-tipped wand
		part(head, cyl(0.5, 0.5, 0.05, 20), Vector3(0, 0.34, -0.02), Color("23233a"))
		part(head, cyl(0.32, 0.32, 0.5, 20), Vector3(0, 0.6, -0.02), Color("23233a"))
		part(head, cyl(0.325, 0.325, 0.09, 20), Vector3(0, 0.42, -0.02), Color("e8413b"))
		part(head, cyl(0.03, 0.03, 0.5, 8), Vector3(0.5, 0.0, 0.25), Color("23233a"), Vector3.ONE, Vector3(0, 0, -0.5))
		part(head, cyl(0.032, 0.032, 0.1, 8), Vector3(0.63, 0.22, 0.25), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -0.5))
	if "bookcap" in L.extra:   # BOOKWORM KRAG: a square black graduation cap with a gold tassel and round glasses
		part(head, cyl(0.36, 0.38, 0.16, 18), Vector3(0, 0.34, -0.02), Color("23233a"))
		part(head, box(Vector3(0.9, 0.06, 0.9)), Vector3(0, 0.45, -0.02), Color("23233a"), Vector3.ONE, Vector3(0, PI / 4, 0))
		part(head, sph(0.05), Vector3(0, 0.5, -0.02), Color("ffd23a"))
		part(head, box(Vector3(0.03, 0.24, 0.03)), Vector3(0.3, 0.34, 0.25), Color("ffd23a"))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.1, 0.1, 0.03, 14), Vector3(sx * 0.13, 0.04, 0.42), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	if "elfhat" in L.extra:   # ELF KRAG: a tall floppy green elf hat with a red band and a white pompom
		part(head, cyl(0.42, 0.42, 0.1, 18), Vector3(0, 0.3, -0.02), Color("e8413b"))
		part(head, cyl(0.02, 0.38, 0.7, 14), Vector3(0, 0.7, -0.1), Color("4a9a3a"), Vector3.ONE, Vector3(-0.35, 0, 0))
		part(head, sph(0.1), Vector3(0, 1.0, -0.32), Color("fdfdf4"))
	if "bearhat" in L.extra:   # BEAR KRAG: a furry brown bear hood with two round ears
		part(head, sph(0.44), Vector3(0, 0.22, -0.06), Color("8a5a2a"), Vector3(1, 0.8, 1))
		for sx in [-1.0, 1.0]:
			part(head, sph(0.14), Vector3(sx * 0.32, 0.52, -0.04), Color("8a5a2a"))
			part(head, sph(0.07), Vector3(sx * 0.32, 0.53, 0.06), Color("e8b080"))
	if "racehelmet" in L.extra:   # SPEEDY KRAG: a red racing helmet with a white stripe and a dark visor
		part(head, sph(0.46), Vector3(0, 0.2, -0.02), Color("e8413b"), Vector3(1, 0.85, 1))
		part(head, box(Vector3(0.12, 0.2, 0.9)), Vector3(0, 0.5, -0.02), Color("fdfdf4"))
		part(head, box(Vector3(0.56, 0.16, 0.1)), Vector3(0, 0.12, 0.38), Color("23233a"))
	if "robberhat" in L.extra:   # ROBBER KRAG: a black and white striped beanie and a black eye mask
		part(head, sph(0.42), Vector3(0, 0.3, 0), Color("23233a"), Vector3(1, 0.6, 1))
		part(head, cyl(0.42, 0.42, 0.06, 18), Vector3(0, 0.24, 0), Color("fdfdf4"))
		part(head, cyl(0.3, 0.3, 0.05, 16), Vector3(0, 0.42, 0), Color("fdfdf4"))
		part(head, box(Vector3(0.62, 0.12, 0.08)), Vector3(0, 0.08, 0.36), Color("23233a"))
	if "puppyhat" in L.extra:   # PUPPY KRAG: two big floppy brown puppy ears and a red collar tag on his head
		for sx in [-1.0, 1.0]:
			part(head, sph(0.18), Vector3(sx * 0.42, 0.15, -0.02), Color("8a5a2a"), Vector3(0.6, 1.6, 0.9), Vector3(0, 0, sx * 0.3))
		part(head, sph(0.1), Vector3(0, 0.5, 0.2), Color("8a5a2a"), Vector3(1.4, 0.6, 1.0))
	if "unicornhat" in L.extra:   # UNICORN KRAG: a golden unicorn horn and a rainbow mane
		part(head, cyl(0.0, 0.13, 0.55, 12), Vector3(0, 0.6, 0.12), Color("ffd23a"), Vector3.ONE, Vector3(0.35, 0, 0), true, 0.7)
		for k in 4:
			part(head, sph(0.12), Vector3(0, 0.42 - k * 0.12, -0.32 - k * 0.04), Color(["ff4a4a", "ffd23a", "5ec04a", "3a8ae8"][k]))
	if "bakerhat" in L.extra:   # BAKER KRAG: a tall puffy white chef's hat
		part(head, cyl(0.3, 0.3, 0.3, 16), Vector3(0, 0.5, 0), Color("fdfdf4"))
		part(head, sph(0.36), Vector3(0, 0.72, 0), Color("fdfdf4"), Vector3(1, 0.6, 1))
		part(head, cyl(0.31, 0.31, 0.06, 16), Vector3(0, 0.37, 0), Color("e8413b"))
	if "squirrelhat" in L.extra:   # SQUIRREL KRAG: two fluffy squirrel ears and a little acorn cap
		for sx in [-1.0, 1.0]:
			part(head, sph(0.14), Vector3(sx * 0.3, 0.42, -0.02), Color("a8692e"), Vector3(0.8, 1.4, 0.6))
			part(head, sph(0.08), Vector3(sx * 0.3, 0.43, 0.06), Color("f0c8a0"), Vector3(0.8, 1.3, 0.4))
		part(head, sph(0.2), Vector3(0, 0.44, 0), Color("6a4a2a"), Vector3(1, 0.5, 1))
		part(head, cyl(0.03, 0.03, 0.14, 6), Vector3(0, 0.56, 0), Color("4a321a"))
	if "diggerhat" in L.extra:   # DIGGER KRAG: a big yellow hard hat with a lamp, and an orange safety vest stripe
		part(head, sph(0.44), Vector3(0, 0.3, 0), Color("ffd23a"), Vector3(1, 0.6, 1), Vector3.ZERO, true, 0.5)
		part(head, cyl(0.5, 0.5, 0.05, 18), Vector3(0, 0.27, 0.04), Color("ffd23a"))
		part(head, box(Vector3(0.06, 0.1, 0.5)), Vector3(0, 0.52, 0), Color("ffb02e"))
		part(head, cyl(0.08, 0.08, 0.08, 10), Vector3(0, 0.42, 0.38), Color("fff4a8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.9)
	if "smokyhat" in L.extra:   # SMOKY KRAG: a puffy grey smoke cloud round his head
		for k in 5:
			var a := k * TAU / 5.0
			part(head, sph(0.2), Vector3(cos(a) * 0.38, 0.38 + 0.06 * (k % 2), sin(a) * 0.3 - 0.05), Color("9aa3ad"), Vector3.ONE, Vector3.ZERO, true, 0.4)
	if "moviehat" in L.extra:   # MOVIE KRAG: big movie star sunglasses and a black beret
		part(head, box(Vector3(0.7, 0.05, 0.06)), Vector3(0, 0.14, 0.36), Color("23233a"))
		for sx in [-1.0, 1.0]:
			part(head, box(Vector3(0.24, 0.16, 0.06)), Vector3(sx * 0.17, 0.1, 0.38), Color("23233a"), Vector3.ONE, Vector3.ZERO, true, 0.7)
		part(head, cyl(0.34, 0.36, 0.1, 18), Vector3(0.04, 0.42, -0.02), Color("23233a"), Vector3.ONE, Vector3(0, 0, -0.25))
		part(head, sph(0.05), Vector3(0.12, 0.49, -0.02), Color("23233a"))
	if "goophat" in L.extra:   # GOOP KRAG: a big blob of green goop on his head, dripping down
		part(head, sph(0.36), Vector3(0, 0.36, 0.02), Color("7ef04a"), Vector3(1.2, 0.6, 1.1), Vector3.ZERO, true, 0.5)
		for k in 4:
			var a := -0.9 + k * 0.6
			part(head, sph(0.09), Vector3(sin(a) * 0.36, 0.12 - 0.05 * (k % 2), cos(a) * 0.3), Color("7ef04a"), Vector3(1, 1.6, 1), Vector3.ZERO, false, 0.5)
	if "truckhat" in L.extra:   # TRUCK KRAG: racing goggles and two giant monster truck tyres on his sides
		part(head, box(Vector3(0.66, 0.14, 0.12)), Vector3(0, 0.12, 0.33), Color("23233a"))
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.1, 0.1, 0.06, 12), Vector3(sx * 0.15, 0.12, 0.4), Color("6ad8ff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 0.6)
			part(root, cyl(0.45, 0.45, 0.3, 16), Vector3(sx * 1.0, 0.45, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
			part(root, cyl(0.2, 0.2, 0.32, 12), Vector3(sx * 1.0, 0.45, 0), Color("8a90a8"), Vector3.ONE, Vector3(0, 0, PI / 2))
	if "skatecap" in L.extra:   # SKATER KRAG: a backwards cap and a big skateboard under his feet
		part(head, cyl(0.36, 0.38, 0.18, 14), Vector3(0, 0.34, 0), Color("6ad8ff"))
		part(head, box(Vector3(0.34, 0.04, 0.3)), Vector3(0, 0.27, -0.38), Color("6ad8ff"))
		part(root, box(Vector3(0.9, 0.08, 1.9)), Vector3(0, 0.05, 0), Color("5ef08a"))
		for sz in [-1.0, 1.0]:
			for sx in [-1.0, 1.0]:
				part(root, sph(0.12), Vector3(sx * 0.32, -0.04, sz * 0.7), Color("ffd23a"))
	if "robohelm" in L.extra:   # BOLT KRAG: a steel robot helmet with an antenna and a blinking light
		part(head, box(Vector3(0.7, 0.22, 0.66)), Vector3(0, 0.3, 0), Color("8a90a8"))
		part(head, cyl(0.03, 0.03, 0.4, 6), Vector3(0, 0.6, 0), Color("6a6f80"))
		part(head, sph(0.09), Vector3(0, 0.82, 0), Color("6ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	if "herocape" in L.extra:   # CAPE KRAG: a big red hero cape and a black mask
		part(root, box(Vector3(1.3, 1.5, 0.05)), Vector3(0, 0.85, -0.78), Color("e8413b"), Vector3.ONE, Vector3(0.15, 0, 0))
		part(head, box(Vector3(0.62, 0.12, 0.1)), Vector3(0, 0.12, 0.36), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	if "dragonwings" in L.extra:   # DRAGON KRAG: two big bat wings on his back and two little horns
		for sx in [-1.0, 1.0]:
			part(root, sph(0.5), Vector3(sx * 0.7, 1.25, -0.6), Color("a83aa8"), Vector3(1.3, 0.8, 0.08), Vector3(0, sx * 0.5, sx * 0.4))
			part(head, cyl(0.0, 0.07, 0.26, 6), Vector3(sx * 0.2, 0.55, -0.05), Color("ffd23a"), Vector3.ONE, Vector3(-0.3, 0, -sx * 0.3))
	if "pharaohhat" in L.extra:   # PHARAOH KRAG: a striped gold and blue pharaoh's headdress
		part(head, sph(0.42), Vector3(0, 0.36, -0.06), Color("ffd23a"), Vector3(1.05, 0.7, 1.0))
		for sx in [-1.0, 1.0]:
			part(head, box(Vector3(0.16, 0.5, 0.22)), Vector3(sx * 0.38, 0.0, 0.02), Color("ffd23a"))
			for k in 3:
				part(head, box(Vector3(0.17, 0.05, 0.23)), Vector3(sx * 0.38, 0.17 - k * 0.15, 0.02), Color("3a6ae8"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.07), Vector3(0, 0.6, 0.3), Color("3a6ae8"), Vector3.ONE, Vector3.ZERO, false)
	if "pizzahat" in L.extra:   # PIZZA KRAG: a tall puffy white chef's hat
		part(head, cyl(0.24, 0.24, 0.3, 14), Vector3(0, 0.58, -0.04), Color("fdfdf4"))
		part(head, sph(0.3), Vector3(0, 0.82, -0.04), Color("fdfdf4"), Vector3(1.1, 0.75, 1.1))
	if "zorpears" in L.extra:   # ZORP KRAG: two wobbly alien antennae with glowing balls on top
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.03, 0.03, 0.5, 6), Vector3(sx * 0.18, 0.6, -0.04), Color("8aff8a"), Vector3.ONE, Vector3(0, 0, -sx * 0.35), false)
			part(head, sph(0.09), Vector3(sx * 0.27, 0.86, -0.04), Color("fff4a8"), Vector3.ONE, Vector3.ZERO, true, 0.9)
	if "beret" in L.extra:   # PAINT KRAG: a floppy red artist's beret with a little stalk on top
		part(head, cyl(0.42, 0.36, 0.14, 16), Vector3(0.08, 0.5, -0.04), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -0.25))
		part(head, cyl(0.03, 0.03, 0.1, 6), Vector3(0.1, 0.6, -0.04), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -0.25), false)
		for k in 3:
			part(head, sph(0.06), Vector3(-0.3 + k * 0.12, 0.42 - k * 0.02, 0.3), Color(["5ab8ff", "ffd23a", "5ef08a"][k]), Vector3(1, 0.6, 0.6), Vector3.ZERO, false)
	if "scoophat" in L.extra:   # SCOOP KRAG: a big scoop of ice cream on his head, with fudge and a cherry
		part(head, sph(0.42), Vector3(0, 0.5, -0.04), Color("fff0e0"), Vector3(1, 0.75, 1))
		for k in 5:
			var a := k * TAU / 5.0
			part(head, sph(0.1), Vector3(cos(a) * 0.36, 0.38, sin(a) * 0.36 - 0.04), Color("6a3a1a"), Vector3(1, 1.4, 1), Vector3.ZERO, false)
		part(head, sph(0.32), Vector3(0, 0.66, -0.04), Color("6a3a1a"), Vector3(1, 0.4, 1), Vector3.ZERO, false)
		part(head, sph(0.1), Vector3(0, 0.84, -0.04), Color("e8413b"))
	if "mushcap" in L.extra:   # SHROOM KRAG: a big red mushroom cap with white spots for a hat
		part(head, sph(0.5), Vector3(0, 0.52, -0.04), Color("e8413b"), Vector3(1, 0.5, 1))
		for k in 5:
			var a := k * TAU / 5.0
			part(head, sph(0.08), Vector3(cos(a) * 0.3, 0.64, sin(a) * 0.3 - 0.04), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
		part(head, sph(0.09), Vector3(0, 0.76, -0.04), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	if "partyhat" in L.extra:   # PARTY KRAG: a pointy striped party hat with a fluffy pompom
		part(head, cyl(0.02, 0.3, 0.7, 14), Vector3(0.05, 0.68, -0.04), Color("5ab8ff"), Vector3.ONE, Vector3(0, 0, -0.15))
		for k in 2:
			part(head, cyl(0.14 + k * 0.1, 0.18 + k * 0.1, 0.07, 14), Vector3(0.05 + 0.03 * (1 - k), 0.78 - k * 0.2, -0.04), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -0.15), false)
		part(head, sph(0.11), Vector3(0.11, 1.05, -0.04), Color("ff5aa8"))
	if "nightcap" in L.extra:   # PAJAMA KRAG: a floppy striped nightcap with a white pompom
		part(head, cyl(0.38, 0.38, 0.12, 14), Vector3(0, 0.34, -0.04), Color("fdfdf4"))
		part(head, cyl(0.06, 0.34, 0.6, 14), Vector3(0, 0.62, -0.18), Color("4a5ac8"), Vector3.ONE, Vector3(-0.7, 0, 0))
		part(head, cyl(0.2, 0.24, 0.08, 12), Vector3(0, 0.56, -0.12), Color("ffd23a"), Vector3.ONE, Vector3(-0.7, 0, 0), false)
		part(head, sph(0.13), Vector3(0, 0.78, -0.48), Color("fdfdf4"))
	if "wizhat" in L.extra:   # WIZARD KRAG: a tall pointy purple hat with gold stars
		part(head, cyl(0.5, 0.5, 0.05, 16), Vector3(0, 0.3, -0.02), Color("5a3aa0"))
		part(head, cyl(0.02, 0.36, 0.8, 14), Vector3(0, 0.72, -0.06), Color("5a3aa0"), Vector3.ONE, Vector3(-0.15, 0, 0))
		for k in 3:
			part(head, sph(0.05), Vector3(0.16 * cos(k * 2.1), 0.5 + k * 0.14, 0.2 - k * 0.07), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	if "strawhat" in L.extra:   # FARMER KRAG: a big floppy straw hat with a red band
		part(head, cyl(0.62, 0.62, 0.05, 18), Vector3(0, 0.3, -0.02), Color("e8c860"))
		part(head, cyl(0.3, 0.34, 0.26, 14), Vector3(0, 0.44, -0.02), Color("e8c860"))
		part(head, cyl(0.345, 0.345, 0.07, 14), Vector3(0, 0.36, -0.02), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	if "pothat" in L.extra:   # JUNK KRAG: an old tin pot for a helmet, with a bent spring on top
		part(head, cyl(0.36, 0.32, 0.3, 14), Vector3(0, 0.38, -0.02), Color("8a90a0"))
		part(head, box(Vector3(0.3, 0.05, 0.06)), Vector3(0.38, 0.42, -0.02), Color("6a7080"), Vector3.ONE, Vector3.ZERO, false)
		for k in 3:
			part(head, cyl(0.07, 0.07, 0.03, 8), Vector3(0.02 * k, 0.6 + k * 0.07, -0.02), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
	if "balloon" in L.extra:   # BALLOON KRAG: a big red party balloon on a string, tied to his shell
		part(head, box(Vector3(0.02, 0.8, 0.02)), Vector3(0, 0.7, -0.35), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.36), Vector3(0, 1.4, -0.35), Color("e8413b"), Vector3(1, 1.2, 1))
		part(head, cyl(0.07, 0.0, 0.1, 6), Vector3(0, 0.98, -0.35), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.08), Vector3(-0.12, 1.55, -0.1), Color("ffd0d0"), Vector3(1, 1.4, 0.5), Vector3.ZERO, false)
	if "headband" in L.extra:   # NINJA KRAG: a red headband with two tails flying behind
		part(head, cyl(0.335, 0.335, 0.12, 16), Vector3(0, 0.3, -0.02), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		for sx in [-1.0, 1.0]:
			part(head, box(Vector3(0.09, 0.07, 0.42)), Vector3(sx * 0.08, 0.3 + sx * 0.05, -0.5), Color("e8413b"), Vector3.ONE, Vector3(sx * 0.25, sx * 0.2, 0), false)
	if "jesterhat" in L.extra:   # GIGGLE KRAG: a two-pointed jester hat with a bell on each point
		for sx in [-1.0, 1.0]:
			part(head, cyl(0.03, 0.17, 0.5, 8), Vector3(sx * 0.2, 0.62, -0.02), Color("e8413b") if sx < 0 else Color("3f6fd8"), Vector3.ONE, Vector3(0, 0, -sx * 0.7))
			part(head, sph(0.07), Vector3(sx * 0.38, 0.8, -0.02), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.3, 0.3, 0.08, 14), Vector3(0, 0.44, -0.02), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	if "mudsplat" in L.extra:   # MUCKY KRAG: a blob of mud on his head, and a rubber duck stuck in it
		part(head, sph(0.26), Vector3(0, 0.5, -0.02), Color("5a4226"), Vector3(1.2, 0.5, 1.1))
		part(head, sph(0.1), Vector3(0.24, 0.36, 0.1), Color("5a4226"), Vector3(1, 1.5, 1), Vector3.ZERO, false)
		part(head, sph(0.08), Vector3(-0.26, 0.4, 0.06), Color("5a4226"), Vector3(1, 1.6, 1), Vector3.ZERO, false)
		part(head, sph(0.11), Vector3(0.02, 0.68, 0), Color("ffd23a"), Vector3(1.2, 0.9, 1), Vector3.ZERO, false)
		part(head, sph(0.075), Vector3(0.02, 0.8, 0.07), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		part(head, box(Vector3(0.07, 0.03, 0.07)), Vector3(0.02, 0.79, 0.16), Color("ff7a2e"), Vector3.ONE, Vector3.ZERO, false)
	if "beanie" in L.extra:   # TEETER KRAG: a striped beanie with a little propeller
		part(head, sph(0.3), Vector3(0, 0.5, -0.02), Color("ff5a4a"), Vector3(1, 0.55, 1))
		part(head, cyl(0.305, 0.305, 0.07, 14), Vector3(0, 0.5, -0.02), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.025, 0.025, 0.16, 6), Vector3(0, 0.72, -0.02), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		part(head, box(Vector3(0.5, 0.03, 0.09)), Vector3(0, 0.8, -0.02), Color("3f6fd8"), Vector3.ONE, Vector3(0, 0.5, 0), false)
	if "dominohat" in L.extra:   # DOMINO KRAG: a domino standing on his head
		part(head, box(Vector3(0.44, 0.7, 0.14)), Vector3(0, 0.78, -0.04), Color("fdfdf4"))
		part(head, box(Vector3(0.38, 0.035, 0.15)), Vector3(0, 0.78, -0.04), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		for d: Vector2 in [Vector2(-0.1, 0.98), Vector2(0.1, 0.86), Vector2(0, 0.6)]:
			part(head, sph(0.045), Vector3(d.x, d.y, 0.035), Color("23233a"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
	if "hockeymask" in L.extra:   # HOCKEY KRAG: a white goalie helmet with a red stripe and a cage over his face
		part(head, sph(0.36), Vector3(0, 0.3, -0.04), Color("fdfdff"), Vector3(1.05, 0.8, 1.0))
		part(head, box(Vector3(0.12, 0.3, 0.6)), Vector3(0, 0.46, -0.04), Color("e8413b"))
		for k in 3:
			part(head, box(Vector3(0.5, 0.035, 0.035)), Vector3(0, 0.02 + k * 0.1, 0.34), Color("9aa3b0"), Vector3.ONE, Vector3.ZERO, false)
		for k in [-1, 0, 1]:
			part(head, box(Vector3(0.035, 0.3, 0.035)), Vector3(k * 0.17, 0.12, 0.34), Color("9aa3b0"), Vector3.ONE, Vector3.ZERO, false)
	if "bumpercap" in L.extra:   # PINBALL KRAG: a red pinball bumper for a hat, with a gold band and a white star
		part(head, cyl(0.26, 0.3, 0.16, 14), Vector3(0, 0.44, -0.02), Color("f4f6ff"))
		part(head, cyl(0.4, 0.4, 0.14, 16), Vector3(0, 0.58, -0.02), Color("e8413b"))
		part(head, cyl(0.41, 0.41, 0.05, 16), Vector3(0, 0.55, -0.02), Color("ffd23a"))
		part(head, cyl(0.2, 0.32, 0.1, 14), Vector3(0, 0.7, -0.02), Color("ff6a5a"))
		part(head, sph(0.09), Vector3(0, 0.77, -0.02), Color("fdfdff"))
	if "helmet" in L.extra:   # KNIGHT KRAG: a steel helmet with a gold band, a dark visor slit and a red plume
		part(head, sph(0.44), Vector3(0, 0.16, -0.02), Color("9aa3b0"), Vector3(1, 0.8, 1))
		part(head, cyl(0.45, 0.45, 0.08, 14), Vector3(0, 0.16, -0.02), Color("ffd23a"))
		part(head, box(Vector3(0.5, 0.07, 0.1)), Vector3(0, 0.26, 0.36), Color("23233a"))
		for k7 in 4:
			part(head, sph(0.13 - k7 * 0.015), Vector3(0, 0.56 + k7 * 0.08, -0.08 - k7 * 0.12), Color("e8413b"))
	if "chimney" in L.extra:   # STEAM KRAG: a train driver's cap and a black chimney with a gold rim
		part(head, cyl(0.36, 0.38, 0.14, 12), Vector3(0, 0.36, 0), Color("2e7fd8"))
		part(head, box(Vector3(0.5, 0.05, 0.26)), Vector3(0, 0.3, 0.3), Color("23233a"))
		part(head, cyl(0.14, 0.12, 0.5, 8), Vector3(0, 0.66, -0.05), Color("23233a"))
		part(head, cyl(0.2, 0.15, 0.12, 8), Vector3(0, 0.94, -0.05), Color("ffd23a"))
	if "flames" in L.extra:   # BLAZE KRAG: a crown of flames (yellow inside orange)
		for k6 in 5:
			var a6 := (k6 - 2) * 0.42
			var hh6: float = [0.3, 0.42, 0.56, 0.42, 0.3][k6]
			part(head, cyl(0.0, 0.11, hh6, 6), Vector3(sin(a6) * 0.3, 0.3 + hh6 * 0.5 + cos(a6) * 0.08, 0), Color("ff8a2a"), Vector3.ONE, Vector3(0, 0, -a6 * 0.6), true, 1.2)
			part(head, cyl(0.0, 0.06, hh6 * 0.6, 6), Vector3(sin(a6) * 0.3, 0.3 + hh6 * 0.3 + cos(a6) * 0.08, 0.06), Color("ffe14a"), Vector3.ONE, Vector3(0, 0, -a6 * 0.6), false, 1.5)
	if "rockethat" in L.extra:   # ROCKET KRAG: a firework rocket for a hat (red and white, gold tip, two fins)
		part(head, cyl(0.2, 0.22, 0.34, 12), Vector3(0, 0.5, 0), Color("e8413b"))
		part(head, cyl(0.21, 0.215, 0.09, 12), Vector3(0, 0.5, 0), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		part(head, cyl(0.0, 0.22, 0.3, 12), Vector3(0, 0.82, 0), Color("ffd23a"))
		for sx5 in [-1, 1]:
			part(head, box(Vector3(0.14, 0.2, 0.04)), Vector3(sx5 * 0.26, 0.42, 0), Color("3f5fd0"), Vector3.ONE, Vector3(0, 0, sx5 * 0.4))
	if "alarm" in L.extra:   # CLOCK KRAG: two gold alarm bells and a little hammer on his head
		for sx4 in [-1, 1]:
			part(head, sph(0.2), Vector3(sx4 * 0.24, 0.46, 0), Color("ffc21e"), Vector3(1, 0.8, 1))
			part(head, cyl(0.03, 0.03, 0.12, 6), Vector3(sx4 * 0.24, 0.33, 0), Color("6e4526"))
		part(head, cyl(0.025, 0.025, 0.3, 6), Vector3(0, 0.5, 0), Color("2b2b3a"))
		part(head, sph(0.08), Vector3(0, 0.68, 0), Color("ff4a3d"), Vector3.ONE, Vector3.ZERO, false)
	if "bee" in L.extra:   # BUZZ KRAG: two feelers with round tips and a black stripe over his head
		for sx3 in [-1, 1]:
			part(head, cyl(0.025, 0.025, 0.4, 6), Vector3(sx3 * 0.16, 0.5, 0.05), Color("2b2b3a"), Vector3.ONE, Vector3(0, 0, -sx3 * 0.3))
			part(head, sph(0.08), Vector3(sx3 * 0.23, 0.7, 0.05), Color("2b2b3a"))
		part(head, cyl(0.35, 0.35, 0.1, 14), Vector3(0, 0.2, 0), Color("2b2b3a"), Vector3.ONE, Vector3.ZERO, false)
	if "robot" in L.extra:   # ROBO KRAG: an antenna with a red light, a steel jaw, bolts on his head
		part(head, cyl(0.03, 0.03, 0.42, 6), Vector3(0, 0.5, 0), Color("5a6478"))
		part(head, sph(0.09), Vector3(0, 0.74, 0), Color("ff4a3d"), Vector3.ONE, Vector3.ZERO, false, 2.0)
		part(head, box(Vector3(0.5, 0.2, 0.3)), Vector3(0, -0.2, 0.26), Color("5a6478"))
		for sx2 in [-1, 1]:
			part(head, cyl(0.08, 0.08, 0.12, 8), Vector3(sx2 * 0.36, 0.05, 0), Color("ffd23e"), Vector3.ONE, Vector3(0, 0, PI / 2))
	if "cowboy" in L.extra:   # BANDIT KRAG: a brown cowboy hat and a red mask over his nose
		part(head, cyl(0.62, 0.62, 0.05, 18), Vector3(0, 0.34, 0), Color("6e4526"))
		part(head, cyl(0.26, 0.34, 0.3, 14), Vector3(0, 0.5, 0), Color("6e4526"))
		part(head, cyl(0.345, 0.345, 0.07, 14), Vector3(0, 0.4, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.3), Vector3(0, -0.14, 0.24), Color("e8413b"), Vector3(1.25, 0.6, 0.9))
	if "pirate" in L.extra:   # CAPTAIN KRAG: a black pirate hat with a white skull dot, and an eye patch
		part(head, sph(0.5), Vector3(0, 0.36, 0), Color("23252e"), Vector3(1.25, 0.22, 0.9))
		part(head, sph(0.34), Vector3(0, 0.5, 0), Color("23252e"), Vector3(1.0, 0.75, 0.8))
		part(head, sph(0.1), Vector3(0, 0.52, 0.26), Color.WHITE, Vector3(1, 1, 0.5), Vector3.ZERO, false)
		part(head, sph(0.1), Vector3(0.16, 0.1, 0.36), Color("23252e"), Vector3(1.1, 1.1, 0.4), Vector3.ZERO, false)
	if "horns" in L.extra:
		for s in [-1, 1]:
			part(head, cyl(0.0, 0.09, 0.35, 8), Vector3(s * 0.28, 0.32, -0.05), Color("f7ecc8"), Vector3.ONE, Vector3(0, 0, -s * 0.5))
	# hair
	var HC := Color(L.hc) if L.hc != "" else SK
	match L.hair:
		"mohawk":
			for i in 5:
				part(head, cyl(0.0, 0.09, 0.32, 8), Vector3(0, 0.38, 0.2 - i * 0.12), HC, Vector3.ONE, Vector3(-0.3 + i * 0.15, 0, 0))
		"wild":
			for i in 7:
				var a := TAU * i / 7.0
				part(head, sph(0.17), Vector3(cos(a) * 0.24, 0.36 + sin(a * 2) * 0.05, sin(a) * 0.2 - 0.06), HC)
		"bow":
			part(head, sph(0.13), Vector3(0, 0.4, 0.02), HC)
			for s in [-1, 1]:
				part(head, sph(0.16), Vector3(s * 0.17, 0.42, 0.0), HC, Vector3(1.3, 0.9, 0.5))
			part(head, sph(0.33), Vector3(0, 0.12, -0.12), Color("ffcf33"), Vector3(1, 0.8, 1))   # blonde hair at the back
		"rainbow":
			var cols := ["e8413b", "ff8c2a", "ffd23a", "3fbf5a", "3f7fd9", "8a5bc4"]
			for i in 6:
				part(head, cyl(0.0, 0.08, 0.34, 8), Vector3(0, 0.38, 0.2 - i * 0.1), Color(cols[i]), Vector3.ONE, Vector3(-0.3 + i * 0.12, 0, 0))
		"tuft":
			for i in 3:
				part(head, cyl(0.0, 0.06, 0.22, 8), Vector3(-0.06 + i * 0.06, 0.4, 0.05), HC, Vector3.ONE, Vector3(0, 0, -0.3 + i * 0.3))
		"mane":
			for i in 8:
				var a := -0.9 + i * 0.26
				part(head, cyl(0.0, 0.11, 0.42, 8), Vector3(sin(a) * 0.3, 0.32, -0.12 - cos(a) * 0.08), HC, Vector3.ONE, Vector3(-0.6, 0, -a * 0.6))
			for i in 4:
				part(head, cyl(0.0, 0.1, 0.36, 8), Vector3(-0.15 + i * 0.1, 0.38, 0.1), HC, Vector3.ONE, Vector3(0.3, 0, -0.3 + i * 0.2))


## Dry Krag Jr.: Krag Jr.'s skeleton twin in a dark bony copter-cup with blue glowing eyes.
static func _drykragjr(b: Node3D, p: Dictionary) -> void:
	var BONE := Color("ece6d2")
	var POT := Color("4f535e")
	part(b, hemi(0.82), Vector3(0, 0.85, 0), POT, Vector3(1, 0.85, 1), Vector3(PI, 0, 0))
	part(b, cyl(0.84, 0.84, 0.14, 24), Vector3(0, 0.84, 0), Color("7fd8ff"), Vector3.ONE, Vector3.ZERO, true, 0.6)
	for i in 6:
		var a := i * TAU / 6
		part(b, cyl(0.0, 0.08, 0.2, 6), Vector3(sin(a) * 0.82, 0.84, cos(a) * 0.82), BONE, Vector3.ONE, Vector3(0, a, PI / 2))
	part(b, cyl(0.05, 0.05, 0.2, 8), Vector3(0, 0.1, 0), Color("7c8794"))
	var prop := piv(b, Vector3(0, 0.02, 0))
	for s in [-1, 1]:
		part(prop, box(Vector3(0.75, 0.04, 0.14)), Vector3(s * 0.38, 0, 0), BONE, Vector3.ONE, Vector3(0.25 * s, 0, 0))
	p["prop"] = prop
	var kid := piv(b, Vector3(0, 0.95, 0))
	p["core"] = kid
	part(kid, sph(0.3), Vector3(0, 0.2, 0), BONE)
	for i in 3:
		part(kid, box(Vector3(0.36, 0.035, 0.04)), Vector3(0, 0.1 + i * 0.09, 0.27), Color("8a8170"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		var arm := piv(kid, Vector3(s * 0.3, 0.32, 0.05))
		part(arm, cap(0.05, 0.3), Vector3(0, -0.1, 0.06), BONE, Vector3.ONE, Vector3(0.6, 0, 0))
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(kid, Vector3(0, 0.62, 0))
	p["head"] = head
	part(head, sph(0.36), Vector3.ZERO, BONE)
	part(head, sph(0.2), Vector3(0, -0.08, 0.3), BONE.darkened(0.08), Vector3(1.2, 0.8, 1))
	for s in [-1, 1]:
		part(head, sph(0.1), Vector3(s * 0.13, 0.1, 0.26), Color("1b1b24"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
		part(head, sph(0.045), Vector3(s * 0.13, 0.1, 0.31), Color("7fd8ff"), Vector3.ONE, Vector3.ZERO, false, 2.0)
	for i in 4:
		part(head, box(Vector3(0.05, 0.06, 0.03)), Vector3(-0.09 + i * 0.06, -0.2, 0.44), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
	for i in 4:
		var a := -0.5 + i * 0.4
		part(head, cyl(0.0, 0.09, 0.26, 8), Vector3(0, 0.3 + cos(a) * 0.05, -0.05 + sin(a) * 0.3), Color("9aa3ad"), Vector3.ONE, Vector3(-a * 1.2 - 0.3, 0, 0))


## Walking bosses: stomping walk, arms up to attack, hide in the shell to spin, puffing when
## tired, a heap of bones (Dry Krag).
static func _pose_boss(p: Dictionary, anim: String, t: float) -> void:
	if p.has("key"):   # TOY KRAG's wind-up key keeps turning
		p.key.rotation.z = t * 4.0
	var core: Node3D = p.core
	core.rotation = Vector3.ZERO
	core.position = Vector3.ZERO
	p.head.visible = true
	p.head.position.y = 1.48
	match anim:
		"walk":
			var s := sin(t * 7)
			p.legL.rotation.x = s * 0.6
			p.legR.rotation.x = -s * 0.6
			p.armL.rotation.x = -s * 0.5
			p.armR.rotation.x = s * 0.5
			core.position.y = absf(s) * 0.05
			core.rotation.z = s * 0.06
		"attack", "angry":
			p.armL.rotation.x = -2.4 + sin(t * 20) * 0.2
			p.armR.rotation.x = -2.4 - sin(t * 20) * 0.2
			p.armL.rotation.z = -0.4
			p.armR.rotation.z = 0.4
			p.head.rotation.x = -0.25
			if anim == "angry":
				core.position.x = sin(t * 50) * 0.04
		"spin":   # tucked into the shell (shell on top), spinning like a top
			p.head.visible = false
			for k in ["legL", "legR", "armL", "armR"]:
				p[k].rotation.x = 1.4
			core.rotation = Vector3(PI / 2, t * 25.0, 0)
			core.position = Vector3(0, 0.55, 0) - core.basis * Vector3(0, 0.9, 0)
		"tired", "hurt":
			p.head.rotation.x = 0.35 + sin(t * 3) * 0.1
			p.head.rotation.z = sin(t * 2.4) * 0.25
			p.armL.rotation.z = -0.2
			p.armR.rotation.z = 0.2
			core.rotation.x = 0.12
			if anim == "hurt":
				core.rotation.x = -0.3
				p.armL.rotation.x = -1.4
				p.armR.rotation.x = -1.4
		"bones":   # in a heap on the floor
			core.position.y = -0.55
			p.head.position.y = 0.7
			p.head.rotation.z = 0.9
			p.legL.rotation.z = 1.4
			p.legR.rotation.z = -1.4
			p.armL.rotation.z = -1.6
			p.armR.rotation.z = 1.6
			core.rotation.x = 0.3


# ------------------------------------------------------------------ friends you unlock (team.gd)
const FRIENDS := ["lucky", "alix", "petal", "spotty", "brawlo", "kiko", "bolt"]


## LUCKY, ALIX, PETAL, SPOTTY and BRAWLO: built like Rocco (legs, arms, head pieces), so
## `_pose_person` animates them the same way.
static func _friend(b0: Node3D, p: Dictionary, kind: String) -> void:
	var b := piv(b0, Vector3.ZERO)   # an inner piece for each hero's own size
	b.scale = {"lucky": Vector3(0.95, 1.15, 0.95), "spotty": Vector3(0.9, 0.82, 0.9), "brawlo": Vector3(1.28, 1.0, 1.15), "bolt": Vector3(1.05, 0.95, 1.05)}.get(kind, Vector3.ONE)
	var SKIN := Color("f7c69c") if kind != "alix" else Color("f0c49a")
	var shirt: Color = {"lucky": Color("3cb85a"), "alix": Color("5bbf6a"), "petal": Color("ff8fc0"), "spotty": Color("3f7fd9"), "brawlo": Color("ffd23a"), "kiko": Color("2a2e45"), "bolt": Color("c4ccd8")}[kind]
	var pants: Color = {"lucky": Color("2c4fa8"), "alix": Color("8a5a35"), "petal": Color("ff8fc0"), "spotty": Color("ffffff"), "brawlo": Color("8a4fc4"), "kiko": Color("2a2e45"), "bolt": Color("6a7486")}[kind]
	var shoe: Color = {"lucky": Color("7a4a2a"), "alix": Color("6e4527"), "petal": Color("ff5c9a"), "spotty": Color("6e4527"), "brawlo": Color("4a3424"), "kiko": Color("1b1e30"), "bolt": Color("3f8fff")}[kind]
	var square := kind == "alix"
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.12, 0.5, 0))
		if square:
			part(leg, box(Vector3(0.18, 0.42, 0.2)), Vector3(0, -0.2, 0), pants)
			part(leg, box(Vector3(0.21, 0.13, 0.3)), Vector3(0, -0.44, 0.04), shoe)
		else:
			part(leg, cap(0.085, 0.4), Vector3(0, -0.2, 0), pants if kind != "petal" else SKIN)
			part(leg, sph(0.12), Vector3(0, -0.44, 0.05), shoe, Vector3(1, 0.6, 1.45))
		p["legL" if s < 0 else "legR"] = leg
	if kind == "petal":   # a big bell-shaped dress
		part(b, cyl(0.16, 0.42, 0.62), Vector3(0, 0.62, 0), shirt)
		part(b, cyl(0.43, 0.43, 0.06), Vector3(0, 0.33, 0), Color("e2669f"))
		part(b, sph(0.06), Vector3(0, 0.95, 0.15), Color("5ae6e6"), Vector3.ONE, Vector3.ZERO, true, 0.4)
	elif square:
		part(b, box(Vector3(0.5, 0.55, 0.3)), Vector3(0, 0.82, 0), shirt)
		part(b, box(Vector3(0.51, 0.06, 0.31)), Vector3(0, 0.57, 0), Color("6a4a2e"), Vector3.ONE, Vector3.ZERO, false)
	else:
		part(b, cyl(0.2, 0.21, 0.16), Vector3(0, 0.56, 0), pants)
		part(b, cap(0.22, 0.5), Vector3(0, 0.8, 0), shirt, Vector3(1, 1, 0.85))
		if kind in ["lucky", "brawlo"]:   # overall straps
			for s in [-1, 1]:
				part(b, box(Vector3(0.06, 0.3, 0.04)), Vector3(s * 0.1, 0.78, 0.18), pants, Vector3.ONE, Vector3.ZERO, false)
		elif kind == "kiko":   # a red belt
			part(b, cyl(0.225, 0.225, 0.07), Vector3(0, 0.66, 0), Color("e8413b"), Vector3(1, 1, 0.87), Vector3.ZERO, false)
		elif kind == "bolt":   # a rocket pack and a glowing chest light
			part(b, box(Vector3(0.22, 0.38, 0.14)), Vector3(0, 0.82, -0.25), Color("e8413b"))
			part(b, cyl(0.06, 0.08, 0.1, 8), Vector3(0, 0.58, -0.25), Color("525b6b"))
			part(b, sph(0.06), Vector3(0, 0.92, 0.2), Color("54c8ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * (0.33 if square else 0.27), 1.0, 0))
		if square:
			part(arm, box(Vector3(0.14, 0.42, 0.16)), Vector3(0, -0.17, 0), shirt)
			part(arm, box(Vector3(0.14, 0.12, 0.16)), Vector3(0, -0.42, 0), SKIN)
		elif kind == "petal":
			part(arm, cap(0.07, 0.36), Vector3(0, -0.15, 0), SKIN)
			part(arm, sph(0.085), Vector3(0, -0.35, 0), Color.WHITE)
		else:
			part(arm, cap(0.07, 0.36), Vector3(0, -0.15, 0), shirt)
			part(arm, sph(0.085), Vector3(0, -0.35, 0), SKIN if kind != "lucky" else Color.WHITE)
		p["armL" if s < 0 else "armR"] = arm
	if kind == "alix":   # a pickaxe like Blocky's
		var pick := piv(p.armR, Vector3(0, -0.42, 0.02))
		part(pick, cyl(0.028, 0.028, 0.75, 8), Vector3(0, 0, 0.22), Color("a8743f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		part(pick, box(Vector3(0.06, 0.5, 0.07)), Vector3(0, 0, 0.58), Color("8fe0e6"), Vector3.ONE, Vector3(0, 0, 0))
		p["pick"] = pick
	var head := piv(b, Vector3(0, 1.1, 0))
	p["head"] = head
	if kind == "alix":   # square head, long orange hair
		var HAIR := Color("ff8a2a")
		part(head, box(Vector3(0.44, 0.42, 0.42)), Vector3(0, 0.21, 0), SKIN)
		part(head, box(Vector3(0.47, 0.12, 0.46)), Vector3(0, 0.46, -0.01), HAIR)
		part(head, box(Vector3(0.47, 0.62, 0.1)), Vector3(0, 0.18, -0.2), HAIR, Vector3.ONE, Vector3.ZERO, false)
		for s in [-1, 1]:
			part(head, box(Vector3(0.06, 0.5, 0.3)), Vector3(s * 0.235, 0.18, -0.08), HAIR, Vector3.ONE, Vector3.ZERO, false)
			var e := piv(head, Vector3(s * 0.1, 0.24, 0.215))
			part(e, box(Vector3(0.09, 0.08, 0.02)), Vector3.ZERO, Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
			part(e, box(Vector3(0.05, 0.07, 0.02)), Vector3(0.02, -0.005, 0.01), Color("2e7d3a"), Vector3.ONE, Vector3.ZERO, false)
			if _eye_sink != null:
				_eye_sink.append(e)
		part(head, box(Vector3(0.47, 0.06, 0.06)), Vector3(0, 0.39, 0.2), HAIR, Vector3.ONE, Vector3.ZERO, false)
		part(head, box(Vector3(0.12, 0.03, 0.02)), Vector3(0, 0.1, 0.215), Color("c46a5a"), Vector3.ONE, Vector3.ZERO, false)
		return
	if kind == "bolt":   # a square metal head, a blue visor with glowing eyes, an antenna
		part(head, box(Vector3(0.5, 0.46, 0.46)), Vector3(0, 0.22, 0), Color("c4ccd8"))
		part(head, box(Vector3(0.4, 0.15, 0.04)), Vector3(0, 0.26, 0.23), Color("2a4a8a"), Vector3.ONE, Vector3.ZERO, false)
		for s in [-1, 1]:
			part(head, sph(0.045), Vector3(s * 0.09, 0.26, 0.25), Color("9ff2ff"), Vector3(1, 1, 0.4), Vector3.ZERO, false, 0.8)
			part(head, cyl(0.07, 0.07, 0.06, 10), Vector3(s * 0.27, 0.22, 0), Color("8e98a8"), Vector3.ONE, Vector3(0, 0, PI / 2))
		part(head, cyl(0.015, 0.015, 0.2, 6), Vector3(0, 0.54, 0), Color("525b6b"), Vector3.ONE, Vector3.ZERO, false)
		part(head, sph(0.05), Vector3(0, 0.66, 0), Color("ff4f6d"), Vector3.ONE, Vector3.ZERO, false, 0.6)
		return
	if kind == "kiko":   # a dark hood, a skin strip for the eyes, a red headband with tails
		part(head, sph(0.32), Vector3(0, 0.2, -0.01), Color("2a2e45"))
		part(head, box(Vector3(0.36, 0.11, 0.06)), Vector3(0, 0.25, 0.28), SKIN, Vector3.ONE, Vector3.ZERO, false)
		eyes(head, 0.25, 0.31, 0.09, 0.06)
		part(head, cyl(0.325, 0.325, 0.07, 16), Vector3(0, 0.36, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
		for s in [-1, 1]:
			part(head, box(Vector3(0.05, 0.28, 0.03)), Vector3(s * 0.06, 0.24, -0.34), Color("e8413b"), Vector3.ONE, Vector3(0.5, 0, s * 0.3), false)
		return
	part(head, sph(0.3), Vector3(0, 0.2, 0), SKIN)
	eyes(head, 0.24, 0.27, 0.1, 0.08)
	part(head, sph(0.055 if kind != "brawlo" else 0.08), Vector3(0, 0.15, 0.31), Color("e09d74"))
	if kind == "lucky":
		part(head, box(Vector3(0.18, 0.04, 0.03)), Vector3(0, 0.08, 0.29), Color("3b2a20"), Vector3.ONE, Vector3.ZERO, false)
	if kind == "brawlo":   # a zig-zag moustache
		for s in [-1, 1]:
			part(head, box(Vector3(0.14, 0.05, 0.03)), Vector3(s * 0.08, 0.08, 0.29), Color("3b2a20"), Vector3.ONE, Vector3(0, 0, s * 0.35), false)
	if kind in ["lucky", "brawlo"]:   # a cap with a white badge
		var hc := Color("3cb85a") if kind == "lucky" else Color("ffd23a")
		var hd := Color("26874a") if kind == "lucky" else Color("d9a91e")
		part(head, sph(0.25), Vector3(0, 0.24, -0.13), Color("5a3a22") if kind == "lucky" else Color("3b2a20"), Vector3(1.12, 0.92, 0.8))
		part(head, hemi(0.315), Vector3(0, 0.27, 0), hc, Vector3(1, 0.85, 1))
		part(head, cyl(0.2, 0.2, 0.035), Vector3(0, 0.29, 0.25), hd, Vector3(1, 1, 1.25))
		part(head, sph(0.075), Vector3(0, 0.42, 0.24), Color.WHITE, Vector3(1, 1, 0.4))
	elif kind == "petal":   # long blonde hair and a gold crown
		var HAIR := Color("ffd23a")
		part(head, sph(0.32), Vector3(0, 0.28, -0.06), HAIR, Vector3(1.05, 0.9, 1.0))
		part(head, cap(0.18, 0.55), Vector3(0, 0.02, -0.18), HAIR, Vector3(1.6, 1, 0.8))
		part(head, cyl(0.15, 0.13, 0.12, 8), Vector3(0, 0.56, 0), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, true, 0.3)
		part(head, sph(0.035), Vector3(0, 0.57, 0.14), Color("e8413b"))
	elif kind == "spotty":   # a big white mushroom cap with red spots
		part(head, hemi(0.48), Vector3(0, 0.3, 0), Color.WHITE, Vector3(1, 0.85, 1))
		for sp in [Vector3(0, 0.62, 0.18), Vector3(-0.3, 0.45, 0.2), Vector3(0.3, 0.45, 0.2), Vector3(0.0, 0.5, -0.32), Vector3(-0.36, 0.4, -0.12), Vector3(0.36, 0.4, -0.12)]:
			part(head, sph(0.1), sp, Color("e8413b"), Vector3(1, 0.5, 1), Vector3.ZERO, false)


# ------------------------------------------------------------------ TWINKLE, ROBO POOPY, BOOMER, REXY
## The 4 friends who aren't people (team.gd CRITTERS). Each still has legs, arms and a head on
## pivots, so `_pose_person` walks, jumps and waves them like everyone else.
static func _critter_hero(b0: Node3D, p: Dictionary, kind: String) -> void:
	var b := piv(b0, Vector3.ZERO)
	match kind:
		"twinkle":
			_twinkle(b, p)
		"poopy":
			_robo_poopy(b, p)
		"boomer":
			_boomer(b, p)
		"rexy":
			_rexy(b, p)
		"snowy":
			_snowy(b, p)
		"ginger":
			_ginger(b, p)
		"rudy":
			_rudy(b, p)


## A smile: a thin dark curve made of 3 little tilted boxes.
static func _smile(head: Node3D, y: float, z: float, w: float) -> void:
	part(head, box(Vector3(w * 0.5, 0.035, 0.03)), Vector3(0, y - 0.015, z), INK, Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		part(head, box(Vector3(w * 0.35, 0.035, 0.03)), Vector3(s * w * 0.36, y + 0.01, z - 0.01), INK, Vector3.ONE, Vector3(0, -s * 0.25, s * 0.45), false)


## TWINKLE: a happy Christmas tree. Three green tiers, shiny ornaments and lights, a gold star
## on top, a little trunk, branch arms with green mittens and red boots.
static func _twinkle(b: Node3D, p: Dictionary) -> void:
	var GREEN := Color("2fa84f")
	var DARK := Color("1f7f3a")
	var TRUNK := Color("8a5a35")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.13, 0.36, 0))
		part(leg, cap(0.075, 0.34), Vector3(0, -0.16, 0), TRUNK)
		part(leg, sph(0.11), Vector3(0, -0.34, 0.05), Color("e8413b"), Vector3(1, 0.6, 1.4))
		p["legL" if s < 0 else "legR"] = leg
	part(b, cyl(0.2, 0.22, 0.16), Vector3(0, 0.38, 0), TRUNK)
	part(b, cyl(0.2, 0.58, 0.42), Vector3(0, 0.62, 0), GREEN)          # the bottom tier
	part(b, cyl(0.58, 0.58, 0.05), Vector3(0, 0.42, 0), DARK, Vector3.ONE, Vector3.ZERO, false)
	for k in 7:   # ornaments round the bottom tier
		var a := TAU * k / 7.0 + 0.3
		var c: Color = [Color("ff4f6d"), Color("ffcf33"), Color("4fa0ff"), Color("c06aff")][k % 4]
		part(b, sph(0.07), Vector3(sin(a) * 0.46, 0.52, cos(a) * 0.46), c, Vector3.ONE, Vector3.ZERO, false, 0.35)
	for s in [-1, 1]:   # branch arms with green mittens
		var arm := piv(b, Vector3(s * 0.42, 0.78, 0))
		part(arm, cap(0.05, 0.32), Vector3(0, -0.13, 0), TRUNK)
		part(arm, sph(0.09), Vector3(0, -0.3, 0), GREEN)
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 0.82, 0))
	p["head"] = head
	part(head, cyl(0.14, 0.48, 0.42), Vector3(0, 0.18, 0), GREEN)      # the middle tier: her face
	eyes(head, 0.2, 0.33, 0.1, 0.075)
	_smile(head, 0.07, 0.4, 0.14)
	for s in [-1, 1]:
		part(head, sph(0.045), Vector3(s * 0.2, 0.08, 0.37), Color("ff8fa8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
	part(head, cyl(0.0, 0.36, 0.5), Vector3(0, 0.56, 0), GREEN)        # the top tier
	for k in 9:   # a string of twinkly lights round the middle and top tiers
		var a := TAU * k / 9.0
		var c: Color = [Color("ff4f6d"), Color("ffe14a"), Color("4fa0ff")][k % 3]
		var r := 0.36 if k % 2 == 0 else 0.22
		var y := 0.0 if k % 2 == 0 else 0.48
		if absf(sin(a)) < 0.45 and cos(a) > 0 and k % 2 == 0:
			continue   # keep her face clear
		part(head, sph(0.045), Vector3(sin(a) * r, y + 0.02, cos(a) * r), c, Vector3.ONE, Vector3.ZERO, false, 0.8)
	part(head, sph(0.06), Vector3(0.1, 0.5, 0.17), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, false, 0.4)
	part(head, sph(0.06), Vector3(-0.12, 0.38, 0.22), Color("4fa0ff"), Vector3.ONE, Vector3.ZERO, false, 0.4)
	var star := piv(head, Vector3(0, 0.88, 0))   # the gold star on top
	part(star, cyl(0.15, 0.15, 0.06, 5), Vector3.ZERO, Color("ffcf33"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.7)
	part(star, cyl(0.15, 0.15, 0.06, 5), Vector3.ZERO, Color("ffcf33"), Vector3.ONE, Vector3(PI / 2, 0, PI / 5), false, 0.7)
	p["star"] = star


## ROBO POOPY: a silly swirly poop with robot arms and legs, a blue visor with glowing eyes, a
## big grin and an antenna with a red light.
static func _robo_poopy(b: Node3D, p: Dictionary) -> void:
	var BROWN := Color("8a5a35")
	var LIGHT := Color("a8723f")
	var METAL := Color("b8c0cc")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.15, 0.32, 0))
		part(leg, cyl(0.05, 0.05, 0.26, 8), Vector3(0, -0.12, 0), METAL)
		part(leg, box(Vector3(0.16, 0.09, 0.26)), Vector3(0, -0.29, 0.04), Color("3f8fff"))
		p["legL" if s < 0 else "legR"] = leg
	part(b, sph(0.46), Vector3(0, 0.5, 0), BROWN, Vector3(1, 0.5, 1))   # the bottom swirl
	part(b, cyl(0.47, 0.47, 0.04), Vector3(0, 0.5, 0), LIGHT, Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:   # robot arms with grabber hands
		var arm := piv(b, Vector3(s * 0.44, 0.62, 0))
		part(arm, cyl(0.04, 0.04, 0.28, 8), Vector3(0, -0.12, 0), METAL)
		part(arm, sph(0.06), Vector3(0, 0.0, 0), Color("6a7486"))
		part(arm, box(Vector3(0.05, 0.1, 0.03)), Vector3(-0.04, -0.3, 0), Color("6a7486"), Vector3.ONE, Vector3(0, 0, 0.3))
		part(arm, box(Vector3(0.05, 0.1, 0.03)), Vector3(0.04, -0.3, 0), Color("6a7486"), Vector3.ONE, Vector3(0, 0, -0.3))
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 0.66, 0))
	p["head"] = head
	part(head, sph(0.36), Vector3(0, 0.12, 0), BROWN, Vector3(1, 0.6, 1))   # the middle swirl: his face
	part(head, cyl(0.37, 0.37, 0.04), Vector3(0, 0.12, 0), LIGHT, Vector3(1, 1, 1), Vector3.ZERO, false)
	part(head, box(Vector3(0.42, 0.13, 0.06)), Vector3(0, 0.17, 0.32), Color("2a4a8a"), Vector3.ONE, Vector3(-0.25, 0, 0))
	for s in [-1, 1]:
		part(head, sph(0.045), Vector3(s * 0.1, 0.18, 0.35), Color("9ff2ff"), Vector3(1, 1, 0.4), Vector3.ZERO, false, 0.9)
	_smile(head, 0.02, 0.34, 0.16)
	part(head, sph(0.25), Vector3(0, 0.36, -0.02), BROWN, Vector3(1, 0.65, 1))   # the top swirl
	part(head, cyl(0.0, 0.13, 0.22), Vector3(0.03, 0.55, 0), LIGHT, Vector3.ONE, Vector3(0, 0, -0.35))   # the curly tip
	part(head, cyl(0.012, 0.012, 0.22, 6), Vector3(-0.1, 0.62, 0), Color("525b6b"), Vector3.ONE, Vector3(0, 0, 0.25), false)
	part(head, sph(0.045), Vector3(-0.14, 0.74, 0), Color("ff4f6d"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	for s in [-1, 1]:   # little bolts on the sides
		part(head, cyl(0.05, 0.05, 0.05, 6), Vector3(s * 0.36, 0.12, 0), METAL, Vector3.ONE, Vector3(0, 0, PI / 2))


## BOOMER: a friendly round blue bomb with big eyes, a lit fuse, little arms and orange shoes.
static func _boomer(b: Node3D, p: Dictionary) -> void:
	var BLUE := Color("2a6ae8")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.17, 0.24, 0))
		part(leg, cyl(0.045, 0.045, 0.18, 8), Vector3(0, -0.08, 0), Color("2b2f3c"))
		part(leg, sph(0.13), Vector3(0, -0.2, 0.06), Color("ffa21f"), Vector3(1, 0.6, 1.45))
		p["legL" if s < 0 else "legR"] = leg
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * 0.46, 0.66, 0))
		part(arm, cyl(0.03, 0.03, 0.2, 6), Vector3(0, -0.08, 0), Color("2b2f3c"))
		part(arm, sph(0.08), Vector3(0, -0.22, 0), Color.WHITE)
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 0.66, 0))   # the whole bomb is his head (so he nods all over)
	p["head"] = head
	part(head, sph(0.46), Vector3.ZERO, BLUE)
	part(head, sph(0.1), Vector3(-0.2, 0.24, 0.3), Color("9cc4ff"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false, 0.3)   # shine
	eyes(head, 0.08, 0.39, 0.12, 0.09)
	_smile(head, -0.1, 0.44, 0.16)
	star_badge(head, Vector3(0, -0.1, -0.46), 0.1)
	part(head, cyl(0.12, 0.12, 0.12), Vector3(0, 0.48, 0), Color("8e98a8"))   # the fuse cap
	part(head, cyl(0.025, 0.025, 0.2, 6), Vector3(0.04, 0.62, 0), Color("6e4527"), Vector3.ONE, Vector3(0, 0, -0.4), false)
	var spark := piv(head, Vector3(0.1, 0.74, 0))
	part(spark, sph(0.07), Vector3.ZERO, Color("ffe14a"), Vector3.ONE, Vector3.ZERO, false, 1.0)
	part(spark, sph(0.04), Vector3.ZERO, Color.WHITE, Vector3.ONE, Vector3.ZERO, false, 1.0)
	p["spark"] = spark


## REXY: a little green dino with a big head, a yellow belly, orange back spikes and a tail.
static func _rexy(b: Node3D, p: Dictionary) -> void:
	var GREEN := Color("4fc05a")
	var BELLY := Color("f4e39a")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.16, 0.4, 0))
		part(leg, cap(0.11, 0.36), Vector3(0, -0.18, 0), GREEN)
		part(leg, sph(0.12), Vector3(0, -0.36, 0.06), GREEN, Vector3(1, 0.55, 1.35))
		for t in [-1, 0, 1]:
			part(leg, sph(0.03), Vector3(t * 0.05, -0.37, 0.21), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
		p["legL" if s < 0 else "legR"] = leg
	part(b, cap(0.3, 0.72), Vector3(0, 0.72, 0), GREEN, Vector3(1, 1, 0.9))
	part(b, cap(0.22, 0.5), Vector3(0, 0.7, 0.13), BELLY, Vector3(1, 1, 0.6), Vector3.ZERO, false)
	var tail := piv(b, Vector3(0, 0.55, -0.25))
	part(tail, cyl(0.04, 0.2, 0.6), Vector3(0, 0, -0.26), GREEN, Vector3.ONE, Vector3(-1.2, 0, 0))
	p["tail"] = tail
	for k in 4:   # spikes down the back
		part(b, cyl(0.0, 0.07, 0.14, 4), Vector3(0, 1.02 - k * 0.17, -0.27 + k * 0.01), Color("ff8a2a"), Vector3.ONE, Vector3(-0.5, 0, 0))
	for s in [-1, 1]:   # tiny arms
		var arm := piv(b, Vector3(s * 0.27, 0.86, 0.12))
		part(arm, cap(0.05, 0.2), Vector3(0, -0.07, 0.04), GREEN, Vector3.ONE, Vector3(-0.5, 0, 0))
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 1.05, 0.05))
	p["head"] = head
	part(head, sph(0.3), Vector3(0, 0.18, 0), GREEN)
	part(head, sph(0.22), Vector3(0, 0.1, 0.24), GREEN, Vector3(1.1, 0.8, 1))   # the snout
	part(head, box(Vector3(0.3, 0.03, 0.02)), Vector3(0, 0.03, 0.44), INK, Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		part(head, cyl(0.0, 0.03, 0.06, 4), Vector3(s * 0.08, 0.0, 0.43), Color.WHITE, Vector3.ONE, Vector3(PI, 0, 0), false)   # teeth
		part(head, sph(0.025), Vector3(s * 0.06, 0.16, 0.46), Color("2a6a30"), Vector3.ONE, Vector3.ZERO, false)   # nostrils
		part(head, sph(0.05), Vector3(s * 0.2, 0.06, 0.28), Color("ff8fa8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
	eyes(head, 0.3, 0.2, 0.13, 0.085)


## SNOWY: a jolly snowman. Three snowballs, a black top hat with a red band, a carrot nose, coal
## eyes and buttons, a red scarf and stick arms. (No legs: he glides; the leg pivots are empty.)
static func _snowy(b: Node3D, p: Dictionary) -> void:
	var SNOW := Color("f4faff")
	var STICK := Color("6e4527")
	for s in [-1, 1]:
		p["legL" if s < 0 else "legR"] = piv(b, Vector3(s * 0.15, 0.3, 0))
	part(b, sph(0.46), Vector3(0, 0.44, 0), SNOW, Vector3(1, 0.92, 1))   # the big bottom ball
	part(b, sph(0.34), Vector3(0, 0.98, 0), SNOW)                         # the middle ball
	for k in 3:
		part(b, sph(0.045), Vector3(0, 0.86 + k * 0.13, 0.32 - absf(k - 1) * 0.02), INK, Vector3.ONE, Vector3.ZERO, false)
	part(b, cyl(0.27, 0.3, 0.1), Vector3(0, 1.26, 0), Color("e8413b"))   # the scarf
	part(b, box(Vector3(0.1, 0.32, 0.06)), Vector3(-0.16, 1.1, 0.26), Color("e8413b"), Vector3.ONE, Vector3(0.2, 0, 0.15))
	for s in [-1, 1]:   # stick arms with little twig fingers
		var arm := piv(b, Vector3(s * 0.3, 1.08, 0))
		part(arm, cyl(0.025, 0.025, 0.5, 6), Vector3(s * 0.12, -0.18, 0), STICK, Vector3.ONE, Vector3(0, 0, s * 0.5))
		part(arm, cyl(0.018, 0.018, 0.16, 6), Vector3(s * 0.25, -0.42, 0), STICK, Vector3.ONE, Vector3(0, 0, -s * 0.4))
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 1.3, 0))
	p["head"] = head
	part(head, sph(0.26), Vector3(0, 0.2, 0), SNOW)
	eyes(head, 0.27, 0.23, 0.09, 0.06)
	part(head, cyl(0.0, 0.05, 0.28), Vector3(0, 0.18, 0.36), Color("ff8a2a"), Vector3.ONE, Vector3(PI / 2, 0, 0))   # carrot
	_smile(head, 0.08, 0.24, 0.12)
	part(head, cyl(0.3, 0.3, 0.04), Vector3(0, 0.42, 0), INK)            # the top hat
	part(head, cyl(0.19, 0.19, 0.34), Vector3(0, 0.6, 0), Color("2b2f3c"))
	part(head, cyl(0.2, 0.2, 0.07), Vector3(0, 0.48, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)


## GINGER: a gingerbread kid with white icing, candy buttons and rosy cheeks.
static func _ginger(b: Node3D, p: Dictionary) -> void:
	var COOKIE := Color("c8803f")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.15, 0.42, 0))
		part(leg, cap(0.12, 0.42), Vector3(0, -0.2, 0), COOKIE, Vector3(1, 1, 0.7))
		part(leg, box(Vector3(0.18, 0.03, 0.03)), Vector3(0, -0.32, 0.09), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)
		p["legL" if s < 0 else "legR"] = leg
	part(b, cap(0.27, 0.6), Vector3(0, 0.7, 0), COOKIE, Vector3(1, 1, 0.65))
	for k in 2:
		part(b, sph(0.06), Vector3(0, 0.78 - k * 0.17, 0.17), [Color("e8413b"), Color("3fbf5f")][k], Vector3(1, 1, 0.6), Vector3.ZERO, false, 0.3)
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * 0.28, 0.86, 0))
		part(arm, cap(0.1, 0.4), Vector3(s * 0.04, -0.16, 0), COOKIE, Vector3(1, 1, 0.7), Vector3(0, 0, s * 0.2))
		part(arm, box(Vector3(0.16, 0.03, 0.03)), Vector3(s * 0.07, -0.3, 0.07), Color.WHITE, Vector3.ONE, Vector3(0, 0, s * 0.2), false)
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 1.0, 0))
	p["head"] = head
	part(head, sph(0.3), Vector3(0, 0.2, 0), COOKIE, Vector3(1, 1, 0.7))
	eyes(head, 0.24, 0.2, 0.1, 0.065)
	_smile(head, 0.1, 0.21, 0.14)
	part(head, box(Vector3(0.36, 0.03, 0.03)), Vector3(0, 0.4, 0.15), Color.WHITE, Vector3.ONE, Vector3.ZERO, false)   # icing
	for s in [-1, 1]:
		part(head, sph(0.05), Vector3(s * 0.19, 0.14, 0.17), Color("ff8fa8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)


## RUDY: a little reindeer with antlers, a fluffy tail, a jingle bell and a glowing red nose.
static func _rudy(b: Node3D, p: Dictionary) -> void:
	var FUR := Color("9a6236")
	var LIGHT := Color("e8c89a")
	var ANTLER := Color("6e4527")
	for s in [-1, 1]:
		var leg := piv(b, Vector3(s * 0.15, 0.42, 0))
		part(leg, cap(0.09, 0.42), Vector3(0, -0.2, 0), FUR)
		part(leg, cyl(0.09, 0.1, 0.08), Vector3(0, -0.38, 0.02), Color("3a2618"))   # hooves
		p["legL" if s < 0 else "legR"] = leg
	part(b, cap(0.28, 0.62), Vector3(0, 0.7, 0), FUR)
	part(b, cap(0.18, 0.4), Vector3(0, 0.68, 0.14), LIGHT, Vector3(1, 1, 0.6), Vector3.ZERO, false)
	part(b, sph(0.1), Vector3(0, 0.6, -0.27), LIGHT)   # a fluffy tail
	part(b, sph(0.07), Vector3(0, 0.95, 0.24), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, true, 0.3)   # the jingle bell
	part(b, cyl(0.2, 0.22, 0.05), Vector3(0, 0.99, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)   # its collar
	for s in [-1, 1]:
		var arm := piv(b, Vector3(s * 0.27, 0.86, 0))
		part(arm, cap(0.07, 0.34), Vector3(0, -0.14, 0), FUR)
		part(arm, sph(0.075), Vector3(0, -0.3, 0), Color("3a2618"))
		p["armL" if s < 0 else "armR"] = arm
	var head := piv(b, Vector3(0, 1.05, 0.02))
	p["head"] = head
	part(head, sph(0.28), Vector3(0, 0.18, 0), FUR)
	part(head, sph(0.17), Vector3(0, 0.1, 0.24), LIGHT, Vector3(1.1, 0.85, 1))   # the muzzle
	eyes(head, 0.26, 0.24, 0.1, 0.065)
	_smile(head, 0.02, 0.38, 0.1)
	for s in [-1, 1]:
		part(head, sph(0.08), Vector3(s * 0.27, 0.3, -0.02), FUR, Vector3(1.5, 0.6, 0.8), Vector3(0, 0, s * 0.5))   # ears
		var ant := piv(head, Vector3(s * 0.12, 0.42, -0.02))   # antlers
		part(ant, cyl(0.025, 0.035, 0.32, 6), Vector3(s * 0.06, 0.14, 0), ANTLER, Vector3.ONE, Vector3(0, 0, -s * 0.35))
		part(ant, cyl(0.02, 0.025, 0.18, 6), Vector3(s * 0.15, 0.24, 0), ANTLER, Vector3.ONE, Vector3(0, 0, -s * 1.1))
		part(ant, cyl(0.02, 0.025, 0.14, 6), Vector3(s * 0.02, 0.3, 0), ANTLER, Vector3.ONE, Vector3(0, 0, s * 0.3))
	var nose := piv(head, Vector3(0, 0.15, 0.42))
	part(nose, sph(0.075), Vector3.ZERO, Color("ff2a2a"), Vector3.ONE, Vector3.ZERO, false, 1.6)
	part(nose, sph(0.025), Vector3(-0.02, 0.03, 0.06), Color("ffd0d0"), Vector3.ONE, Vector3.ZERO, false, 1.0)
	p["nose"] = nose


# ------------------------------------------------------------------ KING BOMBO + grab poses
## KING BOMBO: a big black bomb with a gold crown, a white moustache, little arms and a
## lit fuse. Built on the BOMBER, scaled up on an extra pivot (the pose code sets the
## body/core scale for squash, so the size lives in between).
static func _king_bombo(b: Node3D, p: Dictionary) -> void:
	var big := piv(b, Vector3.ZERO)
	big.scale = Vector3.ONE * 2.3
	_foe2(big, p, "bomber")
	var core: Node3D = p.core
	# crown
	var crown := piv(core, Vector3(0, 0.98, 0))
	part(crown, cyl(0.17, 0.15, 0.1, 12), Vector3(0, 0.02, 0), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, true, 0.5)
	for i in 5:
		var a := TAU * i / 5.0
		part(crown, cyl(0.0, 0.05, 0.12, 5), Vector3(sin(a) * 0.14, 0.12, cos(a) * 0.14), Color("ffcf33"), Vector3.ONE, Vector3.ZERO, false, 0.5)
		part(crown, sph(0.025), Vector3(sin(a) * 0.14, 0.19, cos(a) * 0.14), Color("ff4f6d"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	# moustache
	for s in [-1, 1]:
		part(core, sph(0.1), Vector3(s * 0.11, 0.48, 0.38), Color("f4f4f4"), Vector3(1.4, 0.55, 0.6), Vector3(0, 0, s * 0.35))
		var arm := piv(core, Vector3(s * 0.42, 0.55, 0))
		part(arm, cyl(0.03, 0.03, 0.22, 6), Vector3(s * 0.1, 0, 0), Color("2b2f3c"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		part(arm, sph(0.07), Vector3(s * 0.22, 0, 0), Color("f4f4f4"))
		p["armL" if s < 0 else "armR"] = arm


## Heroes holding something over their head (both arms up) or swinging a boss by the
## tail (arms out in front, leaning back).
static func _pose_grab(a, p: Dictionary, t: float) -> void:
	if not ("carry" in a) or not p.has("armL"):
		return
	if a.carry:
		p.armL.rotation = Vector3(PI * 0.95, 0, 0.25)
		p.armR.rotation = Vector3(PI * 0.95, 0, -0.25)
	elif a.swing:
		p.armL.rotation = Vector3(PI * 0.5, 0, 0.15)
		p.armR.rotation = Vector3(PI * 0.5, 0, -0.15)
		var b: Node3D = p.body
		b.rotation.x = -0.25 + sin(t * 20) * 0.04
