extends "res://scripts/mechanic_lab_zombies.gd"

var on_map := false
var _headroom := PhysicsShapeQueryParameters3D.new()
var _bar_focus := Vector3.ZERO


func present_player_cover(center: Vector3) -> void:
	super.present_player_cover(center)
	if health_bars == null:
		return
	var protect: bool = on_map and player_cover_enabled and get_parent().combat_focus
	var focus := center if protect else Vector3.ZERO
	if focus.distance_squared_to(_bar_focus) > .000001:
		_bar_focus = focus
		health_bars._crowd_material.set_shader_parameter(&"protected_player", focus)


func _find_spawn_point(player_position: Vector3, facing: Basis, search: SpawnSearch) -> Vector3:
	if not on_map:
		return super._find_spawn_point(player_position, facing, search)
	if _headroom.shape == null:
		var box := BoxShape3D.new()
		box.size = Vector3(0.8, 1.96, 0.8)
		_headroom.shape = box
		_headroom.collision_mask = 1
	var space := get_world_3d().direct_space_state
	var origin: Vector3 = $"../Actors/Player".global_position
	var preferred := origin + facing * Vector3(0.42, 0, 1.78)
	var ray := PhysicsRayQueryParameters3D.create(origin, origin, 1)
	ray.hit_from_inside = true
	for ring in range(search.ring, 15):
		var count := maxi(1, 8 * ring)
		for slot in range(search.slot, count):
			var angle := TAU * slot / count
			var point := preferred + facing * Vector3(cos(angle), 0, sin(angle)) * SPACING * ring
			ray.from = point + Vector3.UP * 1.35
			ray.to = point - Vector3.UP * 4.0
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or hit.normal.y < 0.8:
				continue
			point.y = hit.position.y + 0.03
			if not _spawn_point_clear(point, origin, search):
				continue
			_headroom.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP)
			if not space.intersect_shape(_headroom, 1).is_empty():
				continue
			search.ring = ring
			search.slot = slot + 1
			return point
		search.slot = 0
	return Vector3.INF


func _spawn_at(point: Vector3, floor_position: Vector3, player: CharacterBody3D,
		effects: Node3D, base_zombie: bool, baby := false, mossy := false) -> void:
	if on_map:
		floor_position.y = point.y
	var original := actor_script
	if on_map:
		actor_script = preload("res://scenes/dev/evergreen/evergreen_walker.gd")
	super._spawn_at(point, floor_position, player, effects, base_zombie, baby, mossy)
	actor_script = original
