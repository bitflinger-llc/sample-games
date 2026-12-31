extends RefCounted
## Real miniature meshes authored in Blender, imported as ordinary Godot
## assets. The authoring script in tools/art generates the GLBs, including
## baked local ambient occlusion and hand-shaped profiles. Nothing is
## built from per-part nodes during gameplay; the pieces form one skin.
static var _sources := {}
static var _contact: ShaderMaterial
static var _contact_quad: PlaneMesh
const PART_BONES := {"base": 0, "torso": 1, "band": 1, "head": 2, "arm_a": 3, "arm_b": 4}
static var _meshes := {}
static var _stones: Array = []
static var _student: Dictionary = {}
static var _groups: Dictionary = {}
static var _crate: Array = []
static var _vik: Array = []
static var _mat: ShaderMaterial

const MINIATURE := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D clay_grain : repeat_enable, filter_linear_mipmap;
varying vec3 clay_uv;
varying vec3 clay_normal;
void vertex() {
	clay_uv = VERTEX;
	clay_normal = NORMAL;
}
void fragment() {
	vec3 n = abs(clay_normal);
	vec2 laid = n.y > 0.65 ? clay_uv.xz : (n.x > n.z ? clay_uv.zy : clay_uv.xy);
	float pigment = mix(0.87, 1.12, texture(clay_grain, laid * 2.2).r);
	float metal = COLOR.a;
	// glTF vertex pigment is linear. Compatibility outputs in sRGB;
	// explicitly convert there, while retaining linear values in Mobile/Forward+.
	vec3 paint = OUTPUT_IS_SRGB ? pow(max(COLOR.rgb, vec3(0.0)), vec3(1.0 / 2.2)) : COLOR.rgb;
	ALBEDO = paint * pigment;
	ROUGHNESS = mix(0.87, 0.53, metal);
	METALLIC = metal * 0.34;
	SPECULAR = mix(0.23, 0.50, metal);
	EMISSION = paint * 0.09;
}
"""

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = MINIATURE
		_mat.shader = shader
		var noise := FastNoiseLite.new()
		noise.seed = 672
		noise.frequency = 0.15
		noise.fractal_octaves = 4
		var image := noise.get_seamless_image(128, 128)
		image.generate_mipmaps()
		_mat.set_shader_parameter("clay_grain", ImageTexture.create_from_image(image))
	return _mat

static func _collect(node: Node, at: Transform3D, out: Array) -> void:
	if node is Node3D:
		at = at * (node as Node3D).transform
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		for surface in instance.mesh.get_surface_count():
			out.append([str(node.name), instance.mesh.surface_get_arrays(surface), at])
	for child in node.get_children():
		_collect(child, at, out)

## Lazy imports: other rooms and style variants never load these assets.
static func _source(kind: String) -> PackedScene:
	if not _sources.has(kind):
		match kind:
			"small":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/chaser.glb")
			"medium":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/warden.glb")
			"large":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hauler.glb")
			"small_low":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/chaser_low.glb")
			"medium_low":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/warden_low.glb")
			"large_low":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hauler_low.glb")
			"stones":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/stones.glb")
			"student":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/student_tall.glb")
			"crate":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/crate.glb")
			"student_angular":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/student_angular.glb")
			"vik_outfit":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/vik_outfit.glb")
			"vik_hair":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/vik_hair.glb")
			"student_components":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/student_components.glb")
			"hair_crop":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_crop.glb")
			"hair_puffs":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_puffs.glb")
			"hair_braid":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_braid.glb")
			"hair_tail":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_tail.glb")
			"hair_flop":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_flop.glb")
			"hair_part":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_part.glb")
			"hair_long":
				_sources[kind] = load("res://layers/kinesis-kit/storybook_assets/hair_long.glb")
	return _sources[kind]


## A two-triangle soft contact shadow beneath a grounded machine; no
## real-time light or extra physics. The shadow softens into the floor.
static func contact(parent: Node3D, radius: float) -> void:
	if _contact == null:
		_contact = ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
	float d = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.08, 0.055, 0.07);
	ALPHA = 0.42 * (1.0 - smoothstep(0.14, 1.0, d));
}"""
		_contact.shader = shader
		_contact_quad = PlaneMesh.new()
		_contact_quad.size = Vector2.ONE
		_contact_quad.subdivide_depth = 0
		_contact_quad.subdivide_width = 0
	var shadow := MeshInstance3D.new()
	shadow.mesh = _contact_quad
	shadow.material_override = _contact
	shadow.scale = Vector3(radius * 2.6, 1.0, radius * 2.3)
	shadow.position.y = 0.026
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)


static func _parts(source: PackedScene) -> Array:
	if source == null:
		return []
	var root := source.instantiate()
	var out := []
	_collect(root, Transform3D.IDENTITY, out)
	root.free()
	return out

## A single immutable ArrayMesh for each size/role pigment. The existing
## skeleton and collision are created afresh; its rest bones use the same
## indices as the pre-existing models, and two dynamic eye lenses remain
## separate so the existing gameplay status changes their colour.
static func _model_mesh(size: String, band: Color) -> ArrayMesh:
	var asset := _source(size)
	var key := [size, band.to_html()]
	if not _meshes.has(key):
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for part: Array in _parts(asset):
			var group := str(part[0]).split(".")[0]
			if not PART_BONES.has(group):
				continue
			var data: Array = part[1]
			var at: Transform3D = part[2]
			var rot := at.basis.inverse().transposed()
			var v: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
			var c: PackedColorArray = data[Mesh.ARRAY_COLOR]
			var face: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var start := verts.size()
			for i in v.size():
				verts.append(at * v[i])
				norms.append((rot * n[i]).normalized())
				var tone: Color = c[i] if i < c.size() else Color(0.5, 0.5, 0.5, 0.0)
				if group == "band":
					# White sculpted stripes are neutral AO at import. The
					# game supplies their real role colour, not the artist.
					var shade := clampf(tone.r * 1.4, 0.38, 1.0)
					var pigment := band.srgb_to_linear()
					tone = Color(pigment.r * shade, pigment.g * shade, pigment.b * shade, 0.04)
				colors.append(tone)
				bones.append_array(PackedInt32Array([int(PART_BONES[group]), 0, 0, 0]))
				weights.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
			if face.is_empty():
				for i in v.size():
					indices.append(start + i)
			else:
				for i: int in face:
					indices.append(start + i)
		if verts.is_empty():
			return null
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_meshes[key] = mesh
	return _meshes[key]


static func skinned(skeleton: Skeleton3D, size: String, band: Color) -> MeshInstance3D:
	var high := _model_mesh(size, band)
	if high == null:
		return null
	var low := _model_mesh(size + "_low", band)
	var instance := ModelDetail.new()
	instance.high_mesh = high
	instance.low_mesh = low if low != null else high
	instance.mesh = high
	instance.material_override = material()
	instance.layers = 3
	instance.extra_cull_margin = 0.6
	instance.set_meta("storybook_sculpted", size)
	skeleton.add_child(instance)
	instance.skeleton = NodePath("..")
	instance.skin = skeleton.create_skin_from_rest_transforms()
	return instance


## Switch the one skin's mesh, not the animation rig. High detail is retained
## around the player; at a distance an offline decimated, baked copy keeps
## aluminium/brass/silhouette cues without drawing every small fastener.
class ModelDetail extends MeshInstance3D:
	var high_mesh: ArrayMesh
	var low_mesh: ArrayMesh
	var distant := false

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			select_detail(camera.global_position.distance_to(global_position))

	func select_detail(distance: float) -> void:
		if distant and distance < 8.4:
			distant = false
			mesh = high_mesh
		elif not distant and distance > 10.0:
			distant = true
			mesh = low_mesh

## Authored, contact-shaded stone archetypes: geometry kept in arrays for
## the batch builder, never a separate Node per wall stone.
static func stone_shapes() -> Array:
	if _stones.is_empty():
		for part: Array in _parts(_source("stones")):
			_stones.append(part[1])
	return _stones


## The sculpted swept/tall exemplar shares the student's existing rig.
static func student_part(group: String) -> Array:
	if group == "skin":
		var face := _group("student_angular", "skin")
		if not face.is_empty():
			return face
	if _student.is_empty():
		for part: Array in _parts(_source("student")):
			_student[str(part[0]).split(".")[0]] = part[1]
	return _student.get(group, [])

## Neutral pigments and transformed mesh parts shared by all students.
static func component(group: String) -> Array:
	if group == "hand":
		var hand := _group("student_angular", "hand")
		if not hand.is_empty():
			return hand
	return _group("student_components", group)

static func hair_part(cut: String, group: String) -> Array:
	if cut == "tall":
		return student_part("hair") if group == "hair" else []
	return _group("hair_" + cut, group)

static func _group(kind: String, group: String) -> Array:
	if not _groups.has(kind):
		var groups := {}
		for part: Array in _parts(_source(kind)):
			groups[str(part[0]).split(".")[0]] = part[1]
		_groups[kind] = groups
	return _groups[kind].get(group, [])

static func crate_parts() -> Array:
	if _crate.is_empty():
		_crate = _parts(_source("crate"))
	return _crate


static func vik_parts() -> Array:
	if _vik.is_empty():
		_vik = _parts(_source("vik_outfit"))
	return _vik


static func vik_hair() -> Array:
	return _group("vik_hair", "hair")
