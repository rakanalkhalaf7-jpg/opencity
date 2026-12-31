extends Node3D
## Street furniture for the Al-Bukamal-inspired town.
## Grid constants mirror city.gd; keep these aligned with the road layout.

const BLOCK_SIZE := 46.0
const ROAD_WIDTH := 14.0
const GRID := 7
const SIDEWALK_HEIGHT := 0.16

var _pole_mat: StandardMaterial3D
var _head_mat: StandardMaterial3D
var _palm_mat: StandardMaterial3D
var _frond_mat: StandardMaterial3D
var _bench_mat: StandardMaterial3D


func _ready() -> void:
	_pole_mat = _material(Color(0.20, 0.20, 0.19), 0.65, 0.35)
	_head_mat = _material(Color(1.0, 0.88, 0.66), 0.4)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.72, 0.38)
	_head_mat.emission_energy_multiplier = 1.1
	_palm_mat = _material(Color(0.39, 0.27, 0.16), 0.95)
	_frond_mat = _material(Color(0.20, 0.34, 0.18), 0.9)
	_bench_mat = _material(Color(0.38, 0.25, 0.15), 0.9)

	var extent := GRID * BLOCK_SIZE
	var inner := BLOCK_SIZE - ROAD_WIDTH
	var offset := inner * 0.5 - 0.35

	for gx in GRID:
		for gz in GRID:
			var centre := Vector3(
				-extent * 0.5 + gx * BLOCK_SIZE + BLOCK_SIZE * 0.5,
				0.0,
				-extent * 0.5 + gz * BLOCK_SIZE + BLOCK_SIZE * 0.5)
			# Two lamps per block keep the town readable while limiting draw/physics nodes on phones.
			for corner: Vector3 in [
					Vector3(-offset, 0, -offset), Vector3(offset, 0, offset)]:
				_lamp(centre + corner)

	# A modest planted public square in the centre of town.
	_build_central_square()
	_build_ramps()


func _build_central_square() -> void:
	var extent := GRID * BLOCK_SIZE
	var centre := Vector3(0.0, SIDEWALK_HEIGHT, 0.0)
	var palm_offsets := [
		Vector3(-11.0, 0.0, -11.0), Vector3(11.0, 0.0, -11.0),
		Vector3(-11.0, 0.0, 11.0), Vector3(11.0, 0.0, 11.0)]
	for offset: Vector3 in palm_offsets:
		_palm(centre + offset)

	_bench(centre + Vector3(-6.0, 0.0, -2.0), 0.0)
	_bench(centre + Vector3(6.0, 0.0, 2.0), PI)
	_bench(centre + Vector3(-2.0, 0.0, 6.0), PI * 0.5)
	_bench(centre + Vector3(2.0, 0.0, -6.0), -PI * 0.5)


func _palm(base: Vector3) -> void:
	var tree := StaticBody3D.new()
	tree.position = base

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 5.2
	trunk_mesh.radial_segments = 8
	trunk.mesh = trunk_mesh
	trunk.material_override = _palm_mat
	trunk.position.y = 2.6
	tree.add_child(trunk)

	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.32
	trunk_shape.height = 5.2
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = 2.6
	tree.add_child(trunk_collision)

	# Six simple leaf blades make a readable palm silhouette without heavy assets.
	for i in 6:
		var leaf := MeshInstance3D.new()
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(0.42, 0.12, 3.2)
		leaf.mesh = leaf_mesh
		leaf.material_override = _frond_mat
		leaf.position = Vector3(0.0, 5.05, 0.0)
		leaf.rotation = Vector3(-0.30, TAU * float(i) / 6.0, 0.0)
		tree.add_child(leaf)

	add_child(tree)


func _bench(base: Vector3, yaw: float) -> void:
	var bench := Node3D.new()
	bench.position = base
	bench.rotation.y = yaw

	_add_part(bench, Vector3(0.0, 0.55, 0.0), Vector3(2.6, 0.16, 0.62), _bench_mat)
	_add_part(bench, Vector3(0.0, 1.05, -0.25), Vector3(2.6, 0.9, 0.14), _bench_mat)
	for x in [-0.95, 0.95]:
		_add_part(bench, Vector3(x, 0.27, 0.0), Vector3(0.14, 0.55, 0.48), _pole_mat)
	add_child(bench)


func _add_part(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)


func _material(colour: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


## Stunt ramps retained from the original prototype.
func _build_ramps() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.45, 0.10)
	mat.roughness = 0.6

	for spec: Array in [
			[Vector3(157.5, 0.0, 30.0), 0.0],
			[Vector3(157.5, 0.0, -30.0), PI],
			[Vector3(23.0, 0.0, -100.0), 0.0]]:
		var body := StaticBody3D.new()
		body.add_to_group("ramp")
		body.position = spec[0] + Vector3(0.0, 0.85, 0.0)
		body.rotation = Vector3(0.2, spec[1], 0.0)

		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(7.0, 0.4, 11.0)
		mesh.mesh = box
		mesh.material_override = mat
		body.add_child(mesh)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(7.0, 0.4, 11.0)
		col.shape = shape
		body.add_child(col)
		add_child(body)


func _lamp(base: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = base + Vector3(0.0, SIDEWALK_HEIGHT, 0.0)

	var pole := MeshInstance3D.new()
	var pole_mesh := BoxMesh.new()
	pole_mesh.size = Vector3(0.14, 4.4, 0.14)
	pole.mesh = pole_mesh
	pole.material_override = _pole_mat
	pole.position = Vector3(0.0, 2.2, 0.0)
	body.add_child(pole)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head_mesh.radial_segments = 10
	head_mesh.rings = 5
	head.mesh = head_mesh
	head.material_override = _head_mat
	head.position = Vector3(0.0, 4.5, 0.0)
	body.add_child(head)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.2, 4.4, 0.2)
	col.shape = shape
	col.position = Vector3(0.0, 2.2, 0.0)
	body.add_child(col)
	add_child(body)
