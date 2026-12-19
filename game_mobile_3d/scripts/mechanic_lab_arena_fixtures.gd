extends Node3D

const STONE_SHADER := preload("res://materials/world_map_exterior_ground.gdshader")
const STEP_LAYOUT := 3
const JUMP_LAYOUT := 4
const BOUNDS: Array[AABB] = [
	AABB(Vector3(-4.5, 0, -5.25), Vector3(9, 2.5, 0.75)),
	AABB(Vector3(-4.5, 0, -4.5), Vector3(0.75, 2.5, 5)),
	AABB(Vector3(-3.3, 0, -4), Vector3(3, 1, 2)),
	# Separate runway across +Z. The original rear and side walls are 2.5 m tall.
	AABB(Vector3(-3, 0, 3), Vector3(6, 2, 1)),
]
const FIXTURE_NAMES := [&"RearWall", &"SideWall", &"StepPlatform", &"JumpWall"]
# Give each cap a separate decal receiver bit in addition to normal visibility.
const FIRST_CAP_DECAL_BIT := 13
const CAP_DECAL_MASK := ((1 << BOUNDS.size()) - 1) << FIRST_CAP_DECAL_BIT

var _stone: ShaderMaterial

func apply_layout(count: int, tiles: Texture2DArray, actor_layers: int) -> bool:
	var current := get_child_count()
	if count > current:
		if tiles == null or not _has_room(current, count, actor_layers):
			return false
		if _stone == null:
			_stone = ShaderMaterial.new()
			_stone.shader = STONE_SHADER
			_stone.set_shader_parameter(&"source_terrain_tiles", tiles)
	for index in range(current - 1, count - 1, -1):
		get_child(index).free()
	for index in range(current, count):
		_add_fixture(index)
	return true

func active_bounds() -> Array[AABB]:
	var bounds: Array[AABB] = []
	for index in get_child_count():
		bounds.append(BOUNDS[index])
	return bounds

func _has_room(first: int, count: int, actor_layers: int) -> bool:
	var shape := BoxShape3D.new()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = actor_layers
	query.margin = 0.01
	var space := get_world_3d().direct_space_state
	for index in range(first, count):
		var bounds := BOUNDS[index]
		shape.size = bounds.size
		query.transform = global_transform * Transform3D(Basis.IDENTITY, bounds.get_center())
		if not space.intersect_shape(query, 1).is_empty():
			return false
	return true

func _add_fixture(index: int) -> void:
	var bounds := BOUNDS[index]
	var wall := StaticBody3D.new()
	wall.name = FIXTURE_NAMES[index]
	wall.position = bounds.get_center()
	wall.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	var collision := CollisionShape3D.new()
	collision.name = &"Collision"
	collision.shape = shape
	wall.add_child(collision)
	var mesh := BoxMesh.new()
	mesh.size = bounds.size
	var visual := MeshInstance3D.new()
	visual.name = "Mesh"
	visual.mesh = mesh
	visual.material_override = _stone
	visual.layers |= 1 << (FIRST_CAP_DECAL_BIT + index)
	wall.add_child(visual)
	add_child(wall)
