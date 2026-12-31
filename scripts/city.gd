extends Node3D
## Procedural low-rise town inspired by the architecture and colours of
## eastern Syria. Roads, block dimensions and world bounds stay compatible
## with the original vehicle, traffic and pedestrian systems.

const BUILDING_SHADER := preload("res://shaders/building.gdshader")
const GROUND_SHADER := preload("res://shaders/ground.gdshader")

const BLOCK_SIZE := 46.0
const ROAD_WIDTH := 14.0
const GRID := 7
const SIDEWALK_HEIGHT := 0.16

## Sun-baked plaster, limestone, muted brick and occasional painted facades.
const FACADE_TONES: Array[Color] = [
	Color(0.72, 0.62, 0.48),
	Color(0.80, 0.72, 0.58),
	Color(0.64, 0.54, 0.43),
	Color(0.73, 0.68, 0.59),
	Color(0.58, 0.49, 0.40),
	Color(0.78, 0.66, 0.52),
	Color(0.60, 0.61, 0.56),
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# Keep a fixed layout so driving and collision testing remain repeatable.
	_rng.seed = 20261231
	_build_ground()
	_build_boundary()
	for gx in GRID:
		for gz in GRID:
			_build_block(gx, gz)


func _build_boundary() -> void:
	var extent := float(GRID) * BLOCK_SIZE
	var half := extent * 0.5
	var wall_height := 4.0
	var thickness := 2.0
	var mat := _plain_material(Color(0.48, 0.39, 0.30), 0.95)

	for i in 4:
		var sign := 1.0 if i % 2 == 0 else -1.0
		var pos := Vector3(0.0, wall_height * 0.5, sign * half)
		var size := Vector3(extent + thickness * 2.0, wall_height, thickness)
		if i >= 2:
			pos = Vector3(sign * half, wall_height * 0.5, 0.0)
			size = Vector3(thickness, wall_height, extent + thickness * 2.0)
		_add_box(pos, size, mat)


func _build_ground() -> void:
	var extent := float(GRID) * BLOCK_SIZE
	var body := StaticBody3D.new()
	body.name = "Ground"

	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	mat.set_shader_parameter("block_size", BLOCK_SIZE)
	mat.set_shader_parameter("world_extent", extent)

	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(extent, extent)
	plane.subdivide_width = 8
	plane.subdivide_depth = 8
	mesh.mesh = plane
	mesh.material_override = mat
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(extent, 1.0, extent)
	col.shape = shape
	col.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(col)
	add_child(body)


func _build_block(gx: int, gz: int) -> void:
	var extent := float(GRID) * BLOCK_SIZE
	var centre := Vector3(
		-extent * 0.5 + gx * BLOCK_SIZE + BLOCK_SIZE * 0.5,
		0.0,
		-extent * 0.5 + gz * BLOCK_SIZE + BLOCK_SIZE * 0.5)
	var inner := BLOCK_SIZE - ROAD_WIDTH

	# Broad, pale concrete sidewalks frame every street block.
	_add_box(
		centre + Vector3(0.0, SIDEWALK_HEIGHT * 0.5, 0.0),
		Vector3(inner, SIDEWALK_HEIGHT, inner),
		_plain_material(Color(0.59, 0.55, 0.48), 0.96))

	# A small open civic square gives the otherwise residential town a centre.
	if gx == 3 and gz == 3:
		_build_square(centre, inner)
		return

	var pad := 2.2
	var cell := (inner - pad * 3.0) * 0.5
	for bx in 2:
		for bz in 2:
			if _rng.randf() < 0.10:
				continue

			# Mostly one- and two-storey homes, with a few taller corner shops.
			var is_shop := _rng.randf() < 0.22
			var height := _rng.randf_range(5.2, 9.5)
			if is_shop:
				height = _rng.randf_range(6.5, 11.5)
			var w := cell * _rng.randf_range(0.78, 0.96)
			var d := cell * _rng.randf_range(0.78, 0.96)
			var px := centre.x - inner * 0.5 + pad + cell * 0.5 + bx * (cell + pad)
			var pz := centre.z - inner * 0.5 + pad + cell * 0.5 + bz * (cell + pad)
			var building_pos := Vector3(px, SIDEWALK_HEIGHT + height * 0.5, pz)

			_add_box(building_pos, Vector3(w, height, d), _facade_material(height))

			# Flat roof edge/parapet: a characteristic simple roof silhouette.
			var parapet_height := 0.48
			var parapet_mat := _plain_material(Color(0.67, 0.58, 0.46), 0.92)
			_add_box(
				Vector3(px, SIDEWALK_HEIGHT + height + parapet_height * 0.5, pz),
				Vector3(w + 0.18, parapet_height, d + 0.18),
				parapet_mat)

			if is_shop:
				_add_shop_details(Vector3(px, SIDEWALK_HEIGHT, pz), w, d, height)


func _build_square(centre: Vector3, inner: float) -> void:
	_add_box(
		centre + Vector3(0.0, SIDEWALK_HEIGHT + 0.06, 0.0),
		Vector3(inner * 0.78, 0.12, inner * 0.78),
		_plain_material(Color(0.66, 0.60, 0.50), 0.9))

	# Low central fountain/plinth, kept well away from the surrounding roads.
	_add_box(
		centre + Vector3(0.0, SIDEWALK_HEIGHT + 0.48, 0.0),
		Vector3(3.2, 0.8, 3.2),
		_plain_material(Color(0.48, 0.55, 0.54), 0.55))

	# Four shaded seating/pergola-like corner structures.
	for offset: Vector3 in [
			Vector3(-8.0, 0.0, -8.0), Vector3(8.0, 0.0, -8.0),
			Vector3(-8.0, 0.0, 8.0), Vector3(8.0, 0.0, 8.0)]:
		_add_box(
			centre + offset + Vector3(0.0, SIDEWALK_HEIGHT + 1.35, 0.0),
			Vector3(2.4, 0.18, 2.4),
			_plain_material(Color(0.55, 0.40, 0.27), 0.9))


func _add_shop_details(base: Vector3, width: float, depth: float, height: float) -> void:
	# A simple shaded shop awning and dark display window on the street-facing side.
	var awning_mat := _plain_material(Color(0.57, 0.25, 0.16) if _rng.randf() < 0.5 else Color(0.25, 0.39, 0.43), 0.82)
	var window_mat := _plain_material(Color(0.16, 0.21, 0.23), 0.35)
	var front_z := base.z - depth * 0.5 - 0.12
	_add_box(
		Vector3(base.x, base.y + 2.5, front_z),
		Vector3(width * 0.72, 0.22, 0.75),
		awning_mat)
	_add_box(
		Vector3(base.x, base.y + 1.45, front_z - 0.03),
		Vector3(width * 0.62, 1.45, 0.12),
		window_mat)


func _facade_material(height: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = BUILDING_SHADER
	mat.set_shader_parameter("wall_colour", FACADE_TONES[_rng.randi() % FACADE_TONES.size()])
	mat.set_shader_parameter("building_height", height)
	mat.set_shader_parameter("floor_height", _rng.randf_range(3.0, 3.5))
	mat.set_shader_parameter("window_span", _rng.randf_range(2.4, 3.4))
	mat.set_shader_parameter("lit_ratio", _rng.randf_range(0.02, 0.12))
	mat.set_shader_parameter("seed", _rng.randf() * 200.0)
	return mat


func _add_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _plain_material(colour: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = roughness
	return mat
