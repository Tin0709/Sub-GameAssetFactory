extends "res://scripts/mechanic_lab_zombies.gd"

const Walker := preload("res://scenes/dev/evergreen/evergreen_walker.gd")
var on_map := false
var _screening := false
var _screen_ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.UP, 1)
var _headroom := PhysicsShapeQueryParameters3D.new()


func present_player_cover(center: Vector3) -> void:
	super.present_player_cover(center)
	if health_bars == null:
		return
	var protect: bool = on_map and player_cover_enabled and get_parent().combat_focus
	health_bars.protected_player = center if protect else Vector3.ZERO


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
		actor_script = Walker
	super._spawn_at(point, floor_position, player, effects, base_zombie, baby, mossy)
	actor_script = original


# A cut exterior must not reveal an enemy through a closed wall. Test
# only occupants of the fading house. Leave AI, targeting and physics alone.
func screen_interiors(facade: RefCounted, feet: Vector3) -> void:
	if get_child_count() == 0 or (not _screening and facade._count == 0):
		return
	_screening = false
	_screen_ray.from = feet + Vector3.UP * 1.15
	_screen_ray.hit_from_inside = true
	for mob in get_children():
		if not mob is Walker or not is_instance_valid(mob._mesh):
			continue
		var center: Vector3 = mob.global_position + Vector3.UP * (.55 if mob.is_baby else 1.)
		var hide_body := false
		if facade._count > 0 and facade.behind_yard(center):
			_screen_ray.to = center
			hide_body = not get_world_3d().direct_space_state.intersect_ray(_screen_ray).is_empty()
		if hide_body or mob.screened:
			mob.set_screened(hide_body)
			if health_bars and is_instance_valid(mob._feedback):
				health_bars.set_bar_obscured(mob._feedback.bar_slot, hide_body)
		_screening = _screening or hide_body
