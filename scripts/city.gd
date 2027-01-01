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

	# Leave a broad southern opening for the main city entrance.
	# The opening aligns with the existing north-south road at X = 23.
	var entrance_x := BLOCK_SIZE * 0.5
	var opening_half_width := 18.0
	var left_length := entrance_x - opening_half_width + half
	var right_length := half - (entrance_x + opening_half_width)
	_add_box(
		Vector3(-half + left_length * 0.5, wall_height * 0.5, half),
		Vector3(left_length, wall_height, thickness), mat)
	_add_box(
		Vector3(entrance_x + opening_half_width + right_length * 0.5, wall_height * 0.5, half),
		Vector3(right_length, wall_height, thickness), mat)

	# Other three edges remain closed as before.
	_add_box(Vector3(0.0, wall_height * 0.5, -half),
		Vector3(extent + thickness * 2.0, wall_height, thickness), mat)
	_add_box(Vector3(-half, wall_height * 0.5, 0.0),
		Vector3(thickness, wall_height, extent + thickness * 2.0), mat)
	_add_box(Vector3(half, wall_height * 0.5, 0.0),
		Vector3(thickness, wall_height, extent + thickness * 2.0), mat)

	_build_main_entrance(entrance_x, half)


func _build_main_entrance(centre_x: float, boundary_z: float) -> void:
	# Widen the approach into a forecourt that joins the two existing side streets.
	# The two lanes pass on either side of the central welcome-sign island.
	var apron_mat := _plain_material(Color(0.19, 0.19, 0.18), 0.96)
	_add_box(Vector3(centre_x, 0.025, boundary_z - 18.0),
		Vector3(BLOCK_SIZE, 0.05, 36.0), apron_mat)

	# Raised central island leaves two generous vehicle lanes around the welcome sign.
	var island_mat := _plain_material(Color(0.78, 0.74, 0.66), 0.94)
	var base_z := boundary_z - 13.0
	_add_box(Vector3(centre_x, 0.24, base_z),
		Vector3(10.5, 0.48, 18.0), island_mat)

	# White masonry pedestal and the large rectangular welcome board.
	var pedestal_mat := _plain_material(Color(0.86, 0.84, 0.78), 0.88)
	var board_mat := _plain_material(Color(0.91, 0.90, 0.84), 0.9)
	var rust_mat := _plain_material(Color(0.30, 0.20, 0.14), 0.92)
	var sign_z := base_z - 0.5
	_add_box(Vector3(centre_x, 1.15, sign_z),
		Vector3(9.8, 1.8, 1.8), pedestal_mat)
	_add_box(Vector3(centre_x, 3.65, sign_z),
		Vector3(9.2, 3.2, 0.42), board_mat)
	# A weathered, shallow metal canopy above the sign.
	_add_box(Vector3(centre_x, 5.42, sign_z),
		Vector3(10.0, 0.22, 1.35), rust_mat)
	_add_box(Vector3(centre_x - 4.65, 5.27, sign_z),
		Vector3(0.16, 0.34, 1.0), rust_mat)
	_add_box(Vector3(centre_x + 4.65, 5.27, sign_z),
		Vector3(0.16, 0.34, 1.0), rust_mat)

	# Text is separated into lines to preserve the hierarchy of the real sign.
	_add_entrance_label("مدينة الله أكبر", Vector3(centre_x, 4.82, sign_z + 0.25),
		Color(0.08, 0.30, 0.13), 34)
	_add_entrance_label("البوكمال", Vector3(centre_x, 3.55, sign_z + 0.25),
		Color(0.72, 0.08, 0.07), 58)
	_add_box(Vector3(centre_x, 2.42, sign_z + 0.24),
		Vector3(8.7, 0.58, 0.08),
		_plain_material(Color(0.18, 0.48, 0.24), 0.85))
	_add_entrance_label("ترحب بكم", Vector3(centre_x, 2.43, sign_z + 0.34),
		Color(1.0, 1.0, 1.0), 30)

	# Palm silhouette on the left and a slim mosque minaret in the centre motif.
	_build_entrance_palm(centre_x - 3.2, sign_z + 0.5)
	_add_box(Vector3(centre_x, 4.08, sign_z + 0.52),
		Vector3(0.20, 0.92, 0.12),
		_plain_material(Color(0.77, 0.75, 0.67), 0.8))
	_add_box(Vector3(centre_x, 4.58, sign_z + 0.52),
		Vector3(0.48, 0.12, 0.18),
		_plain_material(Color(0.77, 0.75, 0.67), 0.8))

	# Small Syrian tricolour flags on poles flanking the approach.
	_build_entrance_flag(centre_x - 17.0, boundary_z - 5.0)
	_build_entrance_flag(centre_x + 17.0, boundary_z - 5.0)
	_build_entrance_flag(centre_x - 13.0, boundary_z - 28.0)
	_build_entrance_flag(centre_x + 13.0, boundary_z - 28.0)

	# Utility poles and overhead cables frame the dusty roadside approach.
	_build_entrance_utilities(boundary_z)

	# Small roadside service buildings echo the simple beige structures in the reference.
	_build_entrance_side_shops(centre_x, boundary_z)

	# A tiny flag emblem completes the sign's three-part illustration.
	_build_entrance_emblem_flag(centre_x + 3.2, sign_z + 0.52)

	# Short dashed lane guides lead vehicles around the central island.
	_build_entrance_lane_marks(centre_x, boundary_z)


func _build_entrance_utilities(boundary_z: float) -> void:
	var pole_mat := _plain_material(Color(0.31, 0.29, 0.25), 0.92)
	var wire_mat := _plain_material(Color(0.12, 0.12, 0.11), 0.75)
	var pole_xs := [-8.0, BLOCK_SIZE + 8.0]
	var pole_zs := [boundary_z - 7.0, boundary_z - 34.0]
	for x in pole_xs:
		for z in pole_zs:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.10
			pole_mesh.bottom_radius = 0.16
			pole_mesh.height = 8.5
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(x, 4.25, z)
			add_child(pole)

			var crossarm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(1.7, 0.12, 0.16)
			crossarm.mesh = arm_mesh
			crossarm.material_override = pole_mat
			crossarm.position = Vector3(x, 8.35, z)
			add_child(crossarm)

		# One simple overhead cable between the two poles on this side.
		var cable := MeshInstance3D.new()
		var cable_mesh := BoxMesh.new()
		cable_mesh.size = Vector3(0.045, 0.045, absf(pole_zs[0] - pole_zs[1]))
		cable.mesh = cable_mesh
		cable.material_override = wire_mat
		cable.position = Vector3(x, 8.42, (pole_zs[0] + pole_zs[1]) * 0.5)
		add_child(cable)


func _build_entrance_lane_marks(centre_x: float, boundary_z: float) -> void:
	var paint := _plain_material(Color(0.78, 0.76, 0.68), 0.82)
	for lane_x in [centre_x - 11.0, centre_x + 11.0]:
		for i in 5:
			var mark := MeshInstance3D.new()
			var mark_mesh := BoxMesh.new()
			mark_mesh.size = Vector3(0.16, 0.025, 2.2)
			mark.mesh = mark_mesh
			mark.material_override = paint
			mark.position = Vector3(lane_x, 0.066, boundary_z - 4.0 - i * 6.0)
			add_child(mark)


func _build_entrance_emblem_flag(x: float, z: float) -> void:
	var colours: Array[Color] = [
		Color(0.08, 0.42, 0.18), Color(0.92, 0.91, 0.84), Color(0.10, 0.10, 0.10)]
	for i in 3:
		var band := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.82, 0.16, 0.035)
		band.mesh = mesh
		band.position = Vector3(x, 4.55 - i * 0.16, z)
		band.material_override = _plain_material(colours[i], 0.9)
		add_child(band)
	for star_x in [x - 0.16, x + 0.16]:
		var star := MeshInstance3D.new()
		var star_mesh := SphereMesh.new()
		star_mesh.radius = 0.035
		star_mesh.height = 0.045
		star_mesh.radial_segments = 5
		star_mesh.rings = 2
		star.mesh = star_mesh
		star.position = Vector3(star_x, 4.39, z - 0.025)
		star.material_override = _plain_material(Color(0.82, 0.08, 0.07), 0.8)
		add_child(star)


func _build_entrance_side_shops(centre_x: float, boundary_z: float) -> void:
	var wall := _plain_material(Color(0.73, 0.64, 0.51), 0.96)
	var roof := _plain_material(Color(0.52, 0.43, 0.34), 0.96)
	var glass := _plain_material(Color(0.12, 0.17, 0.19), 0.42)
	for side in [-1.0, 1.0]:
		var x: float = centre_x + float(side) * 29.0
		var z := boundary_z - 15.0
		_add_box(Vector3(x, 2.2, z), Vector3(10.0, 4.4, 9.0), wall)
		_add_box(Vector3(x, 4.48, z), Vector3(10.3, 0.18, 9.3), roof)
		_add_box(Vector3(x, 1.35, z - 4.58), Vector3(5.2, 1.7, 0.10), glass)
		_add_box(Vector3(x, 2.55, z - 4.68), Vector3(5.6, 0.16, 0.38),
			_plain_material(Color(0.60, 0.27, 0.13), 0.86))

	# A modest roadside board with the visible shop name from the reference description.
	_add_box(Vector3(centre_x + 35.0, 3.8, boundary_z - 5.0),
		Vector3(3.8, 1.6, 0.22), _plain_material(Color(0.84, 0.82, 0.74), 0.9))
	_add_entrance_label("Olin", Vector3(centre_x + 35.0, 3.95, boundary_z - 4.86),
		Color(0.12, 0.22, 0.30), 26)
	_add_entrance_label("09", Vector3(centre_x + 35.0, 3.45, boundary_z - 4.86),
		Color(0.22, 0.22, 0.20), 14)


func _add_entrance_label(value: String, pos: Vector3, colour: Color, size: int) -> void:
	var label := Label3D.new()
	label.text = value
	label.text_direction = TextServer.DIRECTION_RTL
	label.position = pos
	label.font_size = size
	label.pixel_size = 0.012
	label.modulate = colour
	label.outline_size = 6
	label.outline_modulate = Color(0.16, 0.14, 0.12, 0.9)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Label3D's front face already points toward the road; PI mirrors the Arabic text.
	add_child(label)


func _build_entrance_palm(x: float, z: float) -> void:
	# Small flat emblem sized to sit inside the sign artwork, not a full-size tree.
	var trunk_mat := _plain_material(Color(0.34, 0.23, 0.13), 0.95)
	var leaf_mat := _plain_material(Color(0.20, 0.36, 0.16), 0.92)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.035
	trunk_mesh.bottom_radius = 0.055
	trunk_mesh.height = 0.72
	trunk.mesh = trunk_mesh
	trunk.material_override = trunk_mat
	trunk.position = Vector3(x, 4.40, z)
	add_child(trunk)
	for i in 6:
		var leaf := MeshInstance3D.new()
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(0.07, 0.035, 0.58)
		leaf.mesh = leaf_mesh
		leaf.material_override = leaf_mat
		leaf.position = Vector3(x, 4.78, z)
		leaf.rotation = Vector3(-0.25, TAU * float(i) / 6.0, 0.0)
		add_child(leaf)


func _build_entrance_flag(x: float, z: float) -> void:
	var pole_mat := _plain_material(Color(0.28, 0.28, 0.26), 0.72)
	var pole := MeshInstance3D.new()
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.045
	pole_mesh.bottom_radius = 0.065
	pole_mesh.height = 7.0
	pole.mesh = pole_mesh
	pole.material_override = pole_mat
	pole.position = Vector3(x, 3.5, z)
	add_child(pole)

	# Three horizontal cloth bands: green, white, black, with two red stars.
	var stripe_colours: Array[Color] = [
		Color(0.08, 0.42, 0.18), Color(0.92, 0.91, 0.84), Color(0.10, 0.10, 0.10)]
	for i in 3:
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(2.0, 1.15 / 3.0, 0.04)
		stripe.mesh = stripe_mesh
		stripe.position = Vector3(x + 1.0, 5.65 + (1 - i) * 1.15 / 3.0 - 0.19, z)
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = stripe_colours[i]
		stripe_mat.roughness = 0.95
		stripe.material_override = stripe_mat
		add_child(stripe)
	for star_x in [x + 0.65, x + 1.35]:
		var star := MeshInstance3D.new()
		var star_mesh := SphereMesh.new()
		star_mesh.radius = 0.095
		star_mesh.height = 0.12
		star_mesh.radial_segments = 5
		star_mesh.rings = 2
		star.mesh = star_mesh
		star.position = Vector3(star_x, 5.65, z - 0.035)
		var star_mat := StandardMaterial3D.new()
		star_mat.albedo_color = Color(0.82, 0.08, 0.07)
		star.material_override = star_mat
		add_child(star)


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
	# Keep the block immediately inside the southern gate clear for the entrance forecourt.
	if gx == 3 and gz == GRID - 1:
		return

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

			# Roof equipment and balconies give the low-rise blocks a lived-in local silhouette.
			var roof_y := SIDEWALK_HEIGHT + height + parapet_height
			if _rng.randf() < 0.38:
				_add_roof_water_tank(Vector3(px, roof_y, pz))
			if _rng.randf() < 0.26:
				_add_balcony(Vector3(px, SIDEWALK_HEIGHT, pz), w, d, height)
			if _rng.randf() < 0.18:
				_add_wall_ac_unit(Vector3(px, SIDEWALK_HEIGHT, pz), w, d, height)


func _add_roof_water_tank(roof_centre: Vector3) -> void:
	var tank_mat := _plain_material(Color(0.27, 0.34, 0.36), 0.78)
	var stand_mat := _plain_material(Color(0.43, 0.39, 0.33), 0.92)
	var stand := MeshInstance3D.new()
	var stand_mesh := BoxMesh.new()
	stand_mesh.size = Vector3(1.25, 0.18, 1.25)
	stand.mesh = stand_mesh
	stand.material_override = stand_mat
	stand.position = Vector3(roof_centre.x + 2.0, roof_centre.y + 0.10, roof_centre.z + 1.5)
	add_child(stand)

	var tank := MeshInstance3D.new()
	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.52
	tank_mesh.bottom_radius = 0.52
	tank_mesh.height = 1.25
	tank_mesh.radial_segments = 12
	tank.mesh = tank_mesh
	tank.material_override = tank_mat
	tank.position = Vector3(roof_centre.x + 2.0, roof_centre.y + 0.82, roof_centre.z + 1.5)
	add_child(tank)

	# A small satellite dish on the opposite roof corner.
	var dish := MeshInstance3D.new()
	var dish_mesh := SphereMesh.new()
	dish_mesh.radius = 0.58
	dish_mesh.height = 0.18
	dish_mesh.radial_segments = 12
	dish_mesh.rings = 4
	dish.mesh = dish_mesh
	dish.scale = Vector3(1.0, 0.24, 1.0)
	dish.material_override = _plain_material(Color(0.66, 0.65, 0.59), 0.72)
	dish.position = Vector3(roof_centre.x - 2.0, roof_centre.y + 0.24, roof_centre.z - 1.5)
	dish.rotation.x = -0.28
	add_child(dish)


func _add_balcony(base: Vector3, width: float, depth: float, height: float) -> void:
	var concrete := _plain_material(Color(0.70, 0.65, 0.56), 0.92)
	var rail := _plain_material(Color(0.32, 0.31, 0.28), 0.76)
	var front_z := base.z - depth * 0.5 - 0.48
	var balcony_y := base.y + height * 0.62
	var balcony_width := minf(width * 0.56, 4.8)
	_add_visual_box(Vector3(base.x, balcony_y, front_z),
		Vector3(balcony_width, 0.14, 0.92), concrete)
	_add_visual_box(Vector3(base.x, balcony_y + 0.48, front_z - 0.40),
		Vector3(balcony_width, 0.08, 0.08), rail)
	for side in [-1.0, 1.0]:
		_add_visual_box(Vector3(base.x + side * balcony_width * 0.5, balcony_y + 0.25, front_z),
			Vector3(0.08, 0.50, 0.90), rail)


func _add_wall_ac_unit(base: Vector3, width: float, depth: float, height: float) -> void:
	var ac_mat := _plain_material(Color(0.78, 0.78, 0.72), 0.72)
	_add_visual_box(
		Vector3(base.x + width * 0.5 + 0.18, base.y + height * 0.58, base.z + depth * 0.12),
		Vector3(0.42, 0.38, 0.62), ac_mat)


func _add_visual_box(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = pos
	add_child(mesh)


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
		Vector3(base.x - width * 0.02, base.y + 1.45, front_z - 0.03),
		Vector3(width * 0.56, 1.45, 0.12),
		window_mat)
	# Timber-coloured entry door and a small shop fascia above the awning.
	_add_visual_box(
		Vector3(base.x + width * 0.36, base.y + 1.05, front_z - 0.08),
		Vector3(width * 0.18, 2.05, 0.14),
		_plain_material(Color(0.34, 0.23, 0.15), 0.9))
	_add_visual_box(
		Vector3(base.x, base.y + 3.12, front_z - 0.05),
		Vector3(width * 0.72, 0.54, 0.16),
		_plain_material(Color(0.16, 0.34, 0.25), 0.88))
	var shop_label := Label3D.new()
	shop_label.text = "بقالة"
	shop_label.text_direction = TextServer.DIRECTION_RTL
	shop_label.position = Vector3(base.x, base.y + 3.12, front_z - 0.15)
	shop_label.font_size = 24
	shop_label.pixel_size = 0.010
	shop_label.modulate = Color(1.0, 0.94, 0.78)
	shop_label.outline_size = 4
	add_child(shop_label)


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
