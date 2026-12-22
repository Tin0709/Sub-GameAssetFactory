## Diffuse light for moving subjects. The static map has a baked EVL2 field,
## so these lights must never illuminate the atlas a second time.
extends Node3D

const SUBJECT := 1 << 17
const LIMIT := 4
const RANGES := [0., 4., 7., 8.]
const POWER := [0., .58, 1.25, 1.8]
const PALETTE := [Color.WHITE, Color("ffb567"), Color("ffcf92"), Color("fff0d8")]
var _pool: Array[OmniLight3D] = []
var _active: Dictionary[Vector4, OmniLight3D] = {}
var _wanted: Dictionary[Vector4, float] = {}
var _sectors: Dictionary[Vector2i, Array] = {}
var _next := 0.
var _known := 0
var _entry := 0.
var _entry_point := Vector3.ZERO
var _bounce := OmniLight3D.new()
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.UP, 1)


func setup(lab: Node) -> void:
	_bounce.light_cull_mask = SUBJECT
	_bounce.light_specular = 0.
	_bounce.omni_range = 5.5
	_bounce.omni_attenuation = .65
	_bounce.visible = false
	add_child(_bounce)
	for i in LIMIT:
		var light := OmniLight3D.new()
		light.light_cull_mask = SUBJECT
		light.light_specular = .22
		light.omni_attenuation = 1.1
		light.light_energy = 0.
		light.visible = false
		add_child(light)
		_pool.append(light)
	lab.get_node("Zombies").child_entered_tree.connect(_tag_zombie)


func _tag_zombie(node: Node) -> void:
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mesh.layers & 1:
			mesh.layers |= SUBJECT


func register(key: Vector2i, fixtures: Array[Vector4]) -> void:
	if fixtures.is_empty():
		return
	var origin := Vector4(key.x * 32, 0., key.y * 32, 0.)
	for i in fixtures.size():
		fixtures[i] += origin
	_sectors[key] = fixtures


func retire(key: Vector2i) -> void:
	_sectors.erase(key)


func _select(center: Vector3, energy: Vector2) -> void:
	_wanted.clear()
	var candidates: Array[Vector4] = []
	var scores: Dictionary[Vector4, float] = {}
	var lo := Vector2i(((Vector2(center.x, center.z) - Vector2(8, 8)) / 32.).floor())
	var hi := Vector2i(((Vector2(center.x, center.z) + Vector2(8, 8)) / 32.).floor())
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var key := Vector2i(x, z)
			if not _sectors.has(key):
				continue
			for a: Vector4 in _sectors[key]:
				var kind := int(a.w) & 3
				var dist := center.distance_squared_to(Vector3(a.x, a.y, a.z))
				var fraction: float = dist / (RANGES[kind] * RANGES[kind])
				if fraction >= 1.:
					continue
				var gain: float = POWER[kind] * (energy.x if a.w >= 4. else energy.y)
				if gain <= .001:
					continue
				candidates.append(a)
				scores[a] = gain * (1. - fraction) * (1.08 if _active.has(a) else 1.)
	candidates.sort_custom(func(a: Vector4, b: Vector4) -> bool: return scores[a] > scores[b])
	var space := get_world_3d().direct_space_state
	_ray.from = center
	# Test from the torso to just outside the fixture's owning voxel.
	for i in mini(12, candidates.size()):
		var a := candidates[i]
		var delta := Vector3(a.x, a.y, a.z) - center
		var span := delta.abs()[delta.abs().max_axis_index()]
		if span > .55:
			_ray.to = center + delta * (1. - .54 / span)
			if not space.intersect_ray(_ray).is_empty():
				continue
		_wanted[a] = POWER[int(a.w) & 3] * (energy.x if a.w >= 4. else energy.y)
		if _wanted.size() >= LIMIT:
			break


func follow(lab: Node, enabled: bool, energy: Vector2, delta: float) -> void:
	_reflected_sky(lab, enabled, delta)
	while _known < lab._player_flash_meshes.size():
		var mesh: MeshInstance3D = lab._player_flash_meshes[_known]
		if is_instance_valid(mesh):
			mesh.layers |= SUBJECT
		_known += 1
	if not enabled:
		_wanted.clear()
		_next = 0.
	else:
		_next -= delta
		if _next <= 0.:
			_select(lab.player.global_position + Vector3.UP * 1.2, energy)
			_next = .075
	for a: Vector4 in _active.keys():
		var light := _active[a]
		light.light_energy = move_toward(light.light_energy, _wanted.get(a, 0.), delta * 12.) if enabled else 0.
		if light.light_energy == 0.:
			light.visible = false
			_active.erase(a)
			_pool.append(light)
	for a in _wanted:
		if _pool.is_empty():
			break
		if not _active.has(a):
			var light: OmniLight3D = _pool.pop_back()
			var kind := int(a.w) & 3
			light.position = Vector3(a.x, a.y, a.z)
			light.omni_range = RANGES[kind]
			light.light_color = PALETTE[kind]
			light.visible = true
			_active[a] = light


# Local diffuse return, limited to nearby moving actors on the active floor.
# Colour and transition come from the same sky curve and opening as WorldMap.
func _reflected_sky(lab: Node, enabled: bool, delta: float) -> void:
	var view = lab.map_view
	var reflection: Vector3 = view._openings.interior_reflection
	# Reuse the room light for the covered end of a clear doorway. A
	# previously lit target must not follow a teleport, a closing door
	# or a switch back to the arena.
	var lane: Vector4 = view.doors.sight
	var weight := 0.
	var feet: Vector3 = lab.player.global_position
	if enabled and view.indoor_focus and view.room_light and lane.w > 0.:
		var point := feet + Vector3(lane.x, lane.y, lane.z)
		_ray.from = point + Vector3.UP * 1.25
		_ray.to = _ray.from + Vector3.UP * 8.
		if not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty():
			_entry_point = point
			weight = lane.w * (1. - view.indoor_weight())
		_entry = move_toward(_entry, weight, delta * 7.)
	else:
		_entry = 0.
	if _entry > 0.:
		reflection += Vector3(.95, .83, .71) * _entry
	if enabled and view.room_light and view.facade.weight > 0.:
		reflection += Vector3(.68, .77, .83) * view.facade.weight * (1. - view.indoor_weight())
	if not enabled or not lab.climate or reflection == Vector3.ZERO:
		_bounce.visible = false
		return
	var env: Environment = lab.get_node("WorldEnvironment").environment
	var color := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	var sky := Vector3(color.r, color.g, color.b)
	var fill: Vector3 = lab.climate.interior_actor_return(lab.showcase.hour, sky, 1.) * reflection
	var peak := fill[fill.max_axis_index()]
	_bounce.visible = peak > .0001
	if _bounce.visible:
		_bounce.position = lab.player.global_position + Vector3.UP * .5 + lab.camera.global_basis.z * 2.6
		if _entry > 0.:
			var focus: Vector3 = _entry_point + Vector3.UP * .7 + lab.camera.global_basis.z * 2.2
			_bounce.position = _bounce.position.lerp(focus, _entry / maxf(.001, _entry + view.indoor_weight()))
		_bounce.light_color = Color(fill.x / peak, fill.y / peak, fill.z / peak).linear_to_srgb()
		_bounce.light_energy = peak * 9.
