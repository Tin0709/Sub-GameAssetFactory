extends Node3D
## Samples nearby terrain to light only the portable character with native diffuse lighting.

const RECEIVER_LAYER := 1 << 19
const OFFSETS := [Vector3(1.1, 0., 1.45), Vector3(-1.1, 0., -1.45)]
# Fractions of a lateral diagonal, in descending order.
const NEAR_RADIUS := .72
const SHORT_RADIUS := .43
const MIN_RADIUS := .29
const ATTENUATION := 1.2
const CLOSE_ATTENUATION := .85
const STEP_DROP := .43
const MAX_FIXTURE_RETURN := .38
const RETURN_PIVOT_M := 1.85
const LUMA := Vector3(.2126, .7152, .0722)
const SURFACE_TINT := {
	"grass": Vector3(.97, 1.14, .84),
	"dirt": Vector3(1.20, 1.03, .84),
	"stone": Vector3(.93, 1.02, 1.10),
}

var supported := false
var _world: Node3D
var _world_environment: WorldEnvironment
var _sun: DirectionalLight3D
var _sun_gain := 0.
var sun_return_lift := 0.
var _sun_return := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _sun_hour := 0.
var _sampled_hour := INF
var _sun_sample_position := Vector3.INF
var _shade := 0.
var _receivers: Array[MeshInstance3D]
var _spots: Array[OmniLight3D]
var _side_lights: Array[OmniLight3D]
var _side_tints := PackedColorArray([Color.BLACK, Color.BLACK])
var _side_heights := PackedFloat32Array([0., 0.])
var side_near_gain := 0.
var side_near_pivot := 0.
var _side_scales := PackedFloat32Array([1., 1.])
var _side_gain := 0.
var _side_daylight := 0.
var _targets: Array[Dictionary] = [{}, {}]
var _sample_origin := Vector3.ZERO
var _sample_next := true
var _power := 0.
var pool_chroma := 0.
var _last := Vector3.INF
var _fixture: OmniLight3D
var _fixture_gain := 0.
var _player_pool: OmniLight3D
var _player_pool_gain := 0.
var _lamp_spread := 0.
var _skin_pool := Vector3.ZERO
var _skin_gain := 0.
var _skin_slot := -1
var _skin_materials: Array[ShaderMaterial] = []
var _skin_bound := Vector3.INF
var _skin_base := INF
var _face_sky := Vector4.ZERO
var _face_bound := Vector4.ZERO
var _sky_tint := Vector3.ZERO
var _hair_bound := Vector3.ZERO
var _cover_strength := 0.
var _use_interior_cover := false
var _cover_origin := Vector3.INF
var _cover_target := 0.
var _cover := 0.
var _pool_return := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _fixture_return := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])


static func available() -> bool:
	return RenderingServer.get_current_rendering_method() == "mobile" \
		and RenderingServer.get_rendering_device() != null


func setup(world: Node3D) -> void:
	_world = world
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_world_environment = world.get_node("WorldEnvironment")
	_sun = world.get_node("Sun")
	process_physics_priority = 12
	set_physics_process(false)
	set_process(false)
	for node in world.find_children("*", "GeometryInstance3D", true, false):
		if (node.layers & RECEIVER_LAYER) != 0:
			return
	for row: Array in world.look.actor_materials:
		var mesh: MeshInstance3D = row[0]
		if mesh is MeshInstance3D and (mesh.layers & 1) != 0 and not _receivers.has(mesh):
			_receivers.append(mesh)
	if _receivers.is_empty():
		return
	for i in OFFSETS.size():
		_spots.append(_new_diffuse_light(ATTENUATION))
	supported = true


func _new_diffuse_light(attenuation: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_cull_mask = RECEIVER_LAYER
	light.light_specular = 0.
	light.omni_range = 4.2
	light.omni_attenuation = attenuation
	light.light_energy = 0.
	light.hide()
	add_child(light)
	return light


func set_power(power: float) -> void:
	_power = clampf(power, 0., .85) if supported else 0.
	var receives := _power > 0.
	if receives == is_physics_processing():
		return
	_set_receiver_layers(receives)
	if receives:
		RenderingServer.frame_pre_draw.connect(_follow_pose)
	else:
		RenderingServer.frame_pre_draw.disconnect(_follow_pose)
		_skin_pool = Vector3.ZERO
		if _skin_slot >= 0:
			_sync_skin_return()
		_clear_side_lights()
		for light in _spots:
			light.hide()
			light.light_energy = 0.
		_last = Vector3.INF
	set_physics_process(receives)


func _follow_pose() -> void:
	# Horizontal motion belongs to the rendered character. Heights are world
	# coordinates so the diffuse sources stay on their surfaces during jumps.
	var pose: Vector3 = _world.presentation.player_position()
	global_position = Vector3(pose.x, 0., pose.z)
	if _skin_gain > 0. or _face_sky.w > 0.:
		_sync_skin_return()


func set_skin_gain(value: float) -> void:
	_skin_gain = clampf(value, 0., 1.) if is_finite(value) else 0.
	_sync_skin_return()


# Share the biome's daylight window, quality gate and sun return slider.
# Use sky luminance for a broad neutral return on backlit face planes.
func set_face_sky(weight: float, cover_strength := 0., use_interior_cover := false, sky_gain := 0.) -> void:
	_use_interior_cover = use_interior_cover
	# The biome fades from ground-driven to independent sky response.
	# Their complementary ramps must overlap without dimming at the crossover.
	var gain := _sun_gain
	if supported and is_finite(sky_gain):
		gain = minf(1.5, gain + maxf(0., sky_gain))
	_face_sky = _sample_face_sky(weight, gain)
	set_process(_power == 0. and _face_sky.w > 0.)
	_cover_strength = clampf(cover_strength, 0., 1.) if is_finite(cover_strength) else 0.
	if not _skin_materials.is_empty():
		_sync_skin_return()


# A five-direction estimate of nearby solid cover at eye level. Reuse the
# terrain grid, independent of visual cutaways and movement-only colliders.
const SKY_RAYS := [Vector3(0,5,0), Vector3(5,5,0), Vector3(-5,5,0), Vector3(0,5,5), Vector3(0,5,-5)]

func _update_face_cover(sole: Vector3, delta: float) -> void:
	if _face_sky.w <= 0. or _cover_strength <= 0. or _skin_materials.is_empty():
		_cover_origin = Vector3.INF
		return
	var travel := sole.distance_squared_to(_cover_origin)
	if travel >= .04:
		_cover_origin = sole
		var eye := sole + Vector3.UP * 1.65
		var blocked := 0
		for ray: Vector3 in SKY_RAYS:
			if _world.geometry.terrain_blocks_segment(eye, eye + ray):
				blocked += 1
		_cover_target = float(blocked) / SKY_RAYS.size()
	if travel > 8. or absf(_cover_target - _cover) < .001:
		_cover = _cover_target
	elif delta > 0.:
		_cover = lerpf(_cover, _cover_target, 1. - exp(-delta / .105))


# No ground receiver layers, fixture taps or extra lights during sky-only hours.
func _process(delta: float) -> void:
	_update_face_cover(_world.player.global_position, delta)
	_sync_skin_return()


func _sample_face_sky(weight: float, sky_gain: float) -> Vector4:
	if sky_gain <= 0. or not is_finite(weight) or weight <= 0. or not _sun.is_visible_in_tree():
		return Vector4.ZERO
	var env := _world_environment.environment
	var sky := env.ambient_light_color.srgb_to_linear()
	var rgb := Vector3(sky.r, sky.g, sky.b)
	var luminance := rgb.dot(LUMA)
	_sky_tint = (rgb / maxf(.001, luminance)).clampf(.55, 1.55)
	var energy := luminance * env.ambient_light_energy
	var axis := _sun.global_basis.z
	var gain := minf(.11, energy * sky_gain * clampf(weight, 0., 1.))
	gain *= smoothstep(0., .3, axis.y) * smoothstep(0., .25, _sun.light_energy)
	return Vector4(axis.x, axis.y, axis.z, gain) if gain > 0. else Vector4.ZERO


func _sync_skin_return() -> void:
	var slot: int = _world.showcase._active_skin
	var changed := slot != _skin_slot
	if changed:
		_skin_slot = slot
		_skin_materials.clear()
		# A/B can temporarily replace the active material with the native one.
		# Keep the underlying adapter current even while it is off the mesh.
		for mat: ShaderMaterial in _world.look._direct_actor_materials:
			if mat != null and mat.has_meta("survivor_lamp_wrap") and mat.get_meta("survivor_index") == slot:
				_skin_materials.append(mat)
	if _skin_materials.is_empty():
		_cover_origin = Vector3.INF
		return
	var face := _face_sky
	if face.w > 0. and _cover_strength > 0.:
		if not _cover_origin.is_finite():
			_update_face_cover(_world.player.global_position, 0.)
		# A ceiling represented by both blocks and a mesh counts only once.
		var cover := maxf(_cover, _world.geometry.interior_sky_cover) if _use_interior_cover else _cover
		face.w *= 1. - cover * _cover_strength
	var amount := Vector3.ZERO
	if _skin_gain > 0. and _player_pool_gain > 0. and is_instance_valid(_player_pool) and _player_pool.visible:
		var lamp := _player_pool.light_color.srgb_to_linear()
		var tint := Vector3(lamp.r, lamp.g, lamp.b)
		var y := tint.dot(LUMA)
		if y > .0001 and is_finite(y) and _skin_pool.is_finite():
			amount = tint * (minf(.085, .32 * _skin_pool.dot(LUMA)) * _skin_gain / y)
	var base: float = _world.presentation.player_position().y if amount != Vector3.ZERO else 0.
	var send_lamp := changed or not amount.is_equal_approx(_skin_bound) or not is_equal_approx(base, _skin_base)
	var hair := _sky_tint * face.w
	var send_sky := changed or face != _face_bound or hair != _hair_bound
	if not send_lamp and not send_sky:
		return
	_face_bound = face
	_hair_bound = hair
	if send_lamp:
		_skin_bound = amount
		_skin_base = base
	for mat in _skin_materials:
		if send_lamp:
			mat.set_shader_parameter("survivor_lamp_return", amount * float(mat.get_meta("survivor_lamp_wrap")))
			mat.set_shader_parameter("player_probe_base", base)
		if send_sky:
			var sky := face
			sky.w *= float(mat.get_meta("survivor_sky_wrap", 0.))
			mat.set_shader_parameter("survivor_face_sky", sky)
			mat.set_shader_parameter("survivor_hair_sky", hair)


func set_sun_gain(gain: float, hour: float, lateral := 0.) -> void:
	_sun_hour = hour
	_sun_gain = clampf(gain, 0., 1.5) if supported and is_finite(gain) else 0.
	var previous := _side_daylight
	_side_daylight = _sun_gain * clampf(lateral, 0., 1.) if is_finite(lateral) else 0.
	if previous > 0. and _side_daylight == 0. and _side_gain == 0.:
		_clear_side_lights()
	if _sun_gain == 0.:
		_sampled_hour = INF
		_sun_return.fill(Vector3.ZERO)


func set_fixture_source(source: OmniLight3D, gain: float) -> void:
	_fixture = source
	_fixture_gain = maxf(0., gain)


func set_player_pool(source: OmniLight3D, gain: float, spread := 0., side_return := 0.) -> void:
	_player_pool = source
	var previous := _player_pool_gain
	_player_pool_gain = clampf(gain, 0., 1.) if source != null and is_finite(gain) else 0.
	if previous > 0. and _player_pool_gain == 0.:
		# The lamp can switch off between alternating probe updates. Release
		# its cached contribution without dropping a nearby fixed light.
		for i in _pool_return.size():
			_fixture_return[i] -= _pool_return[i]
			_pool_return[i] = Vector3.ZERO
		_skin_pool = Vector3.ZERO
		_sample_next = true
	_lamp_spread = clampf(spread, 0., 1.) if is_finite(spread) and _player_pool_gain > 0. else 0.
	_side_gain = _lamp_spread * clampf(side_return, 0., 1.) if is_finite(side_return) else 0.
	if _side_gain == 0. and _side_daylight == 0.:
		_clear_side_lights()


func _clear_side_lights() -> void:
	for i in _side_lights.size():
		_side_lights[i].hide()
		_side_lights[i].light_energy = 0.
		_side_tints[i] = Color.TRANSPARENT


# Local grid coordinates keep the pattern stable on translated layouts.
func _near_radius(foot: Vector2, step: Vector2) -> float:
	var blocked := (foot + step).floor()
	if (foot + step * NEAR_RADIUS).floor() != blocked:
		return NEAR_RADIUS
	if side_near_pivot <= 0.:
		return SHORT_RADIUS
	# Both diagonal components are nonzero. Stop on the visible side of the
	# missing column, allowing the last strip to fade as the actor approaches.
	var edge := blocked + Vector2(float(step.x < 0.), float(step.y < 0.))
	var crossing := (edge - foot) / step
	return clampf(maxf(crossing.x, crossing.y) - .02, 0., SHORT_RADIUS)


# The two original floor samples are almost tangent to some vertical faces.
# Reuse the lateral lamp receivers, with separate sky and key visibility.
func _daylight_patch(patch: Vector3, surface: String) -> Vector3:
	var terrain = _world.geometry
	var light := Vector3.ZERO
	if not terrain.terrain_blocks_segment(patch, patch + Vector3.UP * 5.):
		var env := _world_environment.environment
		var sky := env.ambient_light_color.srgb_to_linear()
		light = Vector3(sky.r, sky.g, sky.b) * env.ambient_light_energy
		light = light.lerp(Vector3.ONE * light.dot(LUMA), .36) * 1.5
	var direction := _sun.global_basis.z.normalized()
	if direction.y > 0. and _sun.light_energy > 0. and _sun.shadow_enabled and _sun.is_visible_in_tree() \
			and not terrain.terrain_blocks_segment(patch, patch + direction * 24.):
		var key := _sun.light_color.srgb_to_linear()
		light += Vector3(key.r, key.g, key.b) * minf(.25, direction.y * _sun.light_energy * .55)
	var reflected: Vector3 = light * SURFACE_TINT.get(surface, Vector3.ONE)
	return reflected * (_side_daylight / maxf(1., reflected[reflected.max_axis_index()] / .48))


func _floor_patch(point: Vector3) -> Dictionary:
	return _world.terrain_contact_at(point, 2.55, .14, _player_pool_gain > 0.)


func _sample_side_return(sole: Vector3, pool_origin: Vector3) -> void:
	# The main pair is collinear. Sample the perpendicular axis so a turning
	# character can still receive diffuse light from the rest of the lit floor.
	if _side_lights.is_empty():
		for i in OFFSETS.size():
			_side_lights.append(_new_diffuse_light(.48))
	for i in _side_lights.size():
		var axis: Vector3 = OFFSETS[i]
		_side_tints[i] = Color.TRANSPARENT
		var offset := Vector3(axis.z, 0., -axis.x)
		var target := _floor_patch(sole + offset)
		# A raised step may hide the far patch. Sample the remaining strip
		# of floor before the step, retaining both occlusion checks below.
		var near_patch := target.is_empty() and side_near_gain > 0.
		var scale := 1.
		if near_patch:
			var origin: Array = _world.runtime.offset
			var foot := Vector2(sole.x - float(origin[0]), sole.z - float(origin[2]))
			scale = _near_radius(foot, Vector2(offset.x, offset.z))
			if scale <= MIN_RADIUS:
				continue
			target = _floor_patch(sole + offset * scale)
		if target.is_empty():
			continue
		var bounce := _sample_light_return(target, _player_pool, _player_pool_gain, pool_origin) * _side_gain
		if _side_daylight > 0. and not target.has("lamp_tint"):
			bounce += _daylight_patch(target.position + Vector3.UP * .09, target.surface)
		if near_patch:
			bounce *= side_near_gain * (scale / NEAR_RADIUS)
			if scale < SHORT_RADIUS:
				bounce *= smoothstep(MIN_RADIUS, SHORT_RADIUS, scale)
		if bounce.is_zero_approx():
			continue
		var patch: Vector3 = target.position + Vector3.UP * .09
		# Both segments must be clear, including the path back past a low step.
		if not target.has("lamp_tint") and _world.geometry.terrain_blocks_segment(patch, sole + Vector3.UP):
			continue
		_side_scales[i] = scale
		_side_heights[i] = patch.y
		var peak := bounce[bounce.max_axis_index()]
		_side_tints[i] = Color(bounce.x / peak, bounce.y / peak, bounce.z / peak, peak).linear_to_srgb()


func _follow_side_return(sole: Vector3, reset: bool, blend: float) -> void:
	# Follow movement every tick. Only the sampled height and radiance need smoothing.
	for i in _side_lights.size():
		var light := _side_lights[i]
		var axis: Vector3 = OFFSETS[i]
		var tint := _side_tints[i]
		var energy := 0.
		var height := light.position.y
		if tint.a > 0. and not _world.player.is_dead:
			energy = tint.a * (1. - smoothstep(.55, 2.2, sole.y - _side_heights[i]))
			tint.a = 1.
			var t := 1. if reset or not light.visible else blend
			height = _side_heights[i]
			if side_near_pivot > 0. and _side_scales[i] < 1.:
				# A shortened tap points almost straight up at the chin. Match
				# the open patch angle at torso height without moving the real
				# terrain sample, its visibility rays or the player pool.
				var scale := _side_scales[i]
				height += side_near_pivot * (1. - scale)
				# Lose less projected area on the shortest tap. Never exceed
				# the energy of the normal near patch, even on a narrow ledge.
				energy *= lerpf(1., sqrt(NEAR_RADIUS / scale), minf(side_near_pivot / 1.25, 1.))
			light.light_color = light.light_color.lerp(tint, t)
		var offset := Vector3(axis.z, 0., -axis.x) * _side_scales[i]
		offset.y = height
		light.position = offset if reset or not light.visible else light.position.lerp(offset, blend)
		light.light_energy = energy if reset else lerpf(light.light_energy, energy, blend)
		light.visible = light.light_energy >= .001


func register_meshes(meshes: Array[MeshInstance3D]) -> void:
	if not supported:
		return
	for mesh in meshes:
		if (mesh.layers & 1) != 0 and not _receivers.has(mesh):
			_receivers.append(mesh)
			mesh.set_layer_mask_value(20, is_physics_processing())


func _set_receiver_layers(enabled: bool) -> void:
	for mesh in _receivers:
		if is_instance_valid(mesh):
			mesh.set_layer_mask_value(20, enabled)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow_pose):
		RenderingServer.frame_pre_draw.disconnect(_follow_pose)
	if supported and is_physics_processing():
		_set_receiver_layers(false)


func _sample_reflectors(sole: Vector3) -> void:
	_sample_origin = Vector3(sole.x, 0., sole.z)
	var support: Dictionary = {}
	var checked_support := false
	for i in OFFSETS.size():
		var direction: Vector3 = OFFSETS[i]
		var ground := _floor_patch(sole + direction)
		_targets[i] = ground
		if not ground.is_empty() and sole.y - ground.position.y <= STEP_DROP - .14:
			continue
		if not checked_support:
			support = _floor_patch(sole)
			checked_support = true
		if support.is_empty() or (not ground.is_empty() and support.position.y - ground.position.y <= STEP_DROP):
			continue
		if ground.is_empty() and sole.y - support.position.y < .65:
			var chest := sole + Vector3.UP * .92
			var wall: Dictionary = _world.terrain_wall_contact_at(chest, direction)
			if not wall.is_empty():
				var reflected: Vector3 = wall.position + wall.normal * .19
				wall.position = reflected - Vector3.UP * .09
				# Limit the concentration of a broad wall reflection near the character.
				wall.gain = .56 * lerpf(.54, 1., smoothstep(.40, 1.15, chest.distance_to(reflected)))
				_targets[i] = wall
				continue
		var near := _floor_patch(sole + direction * .34)
		if not near.is_empty() and (ground.is_empty() or near.position.y - ground.position.y > .16):
			near.attenuation = CLOSE_ATTENUATION
			_targets[i] = near


func _sample_light_return(target: Dictionary, lamp: OmniLight3D, gain: float, origin := Vector3.INF) -> Vector3:
	if gain <= 0. or target.is_empty() or not is_instance_valid(lamp):
		return Vector3.ZERO
	if target.has("lamp_tint") and lamp != _player_pool:
		return Vector3.ZERO
	if not lamp.is_visible_in_tree() or lamp.light_energy <= 0.:
		return Vector3.ZERO
	var normal: Vector3 = target.get("normal", Vector3.UP)
	var point: Vector3 = target.position + normal * .02
	if not origin.is_finite():
		origin = lamp.global_position
	var path := origin - point
	var distance := path.length()
	if distance < .03 or distance >= lamp.omni_range:
		return Vector3.ZERO
	var incidence := normal.dot(path / distance)
	if incidence <= 0.:
		return Vector3.ZERO
	var ray := PhysicsRayQueryParameters3D.create(point, origin, 1)
	var space := _world.get_world_3d().direct_space_state
	if not space.intersect_ray(ray).is_empty():
		return Vector3.ZERO
	# The voxel visibility grid cannot see imported partitions or doors.
	# Test both legs using physical occluders even when the shell is hidden.
	var tint: Vector3 = SURFACE_TINT.get(target.surface, Vector3.ONE)
	if target.has("lamp_tint"):
		ray.to = _world.player.global_position + Vector3.UP
		if not space.intersect_ray(ray).is_empty():
			return Vector3.ZERO
		tint = target.lamp_tint
	# Match the native light's range falloff, with a lower bound for the
	# distance to the sampled patch and a cap on the reconstructed return.
	var edge := 1. - pow(distance / lamp.omni_range, 4.)
	var weight := gain * lamp.light_energy * incidence * edge * edge
	weight /= pow(maxf(.7, distance), lamp.omni_attenuation)
	var source := lamp.light_color.srgb_to_linear()
	return Vector3(source.r, source.g, source.b) * tint \
		* minf(weight, MAX_FIXTURE_RETURN)


func _sample_sun_return(sole: Vector3) -> void:
	_sun_return.fill(Vector3.ZERO)
	if not _sun.shadow_enabled or not _sun.is_visible_in_tree() or _sun.light_energy <= 0.:
		_sampled_hour = INF
		return
	# Probe the local terrain along the actual key direction. Avoid the invisible
	# physics border and avoid counting the character itself as a caster.
	var direction := _sun.global_basis.z.normalized()
	if direction.y <= 0.:
		_sampled_hour = INF
		return
	var ray := direction * 24.
	var terrain = _world.geometry
	var chest := sole + Vector3.UP * 1.1
	var head := sole + Vector3.UP * 1.65
	var shade := .5 if terrain.terrain_blocks_segment(chest, chest + ray) else 0.
	if terrain.terrain_blocks_segment(head, head + ray):
		shade += .5
	# Both rays can cross the same column in one tick while a soft shadow
	# takes minutes of game time to cross the body. Ease only this coverage.
	# Physics can sample the same render frame twice on a slow device.
	# Keep a small real-time floor so pausing the clock still settles.
	var minutes := (_sun_hour - _sampled_hour) * 60.
	if minutes >= 0. and minutes < 1. and sole.distance_squared_to(_sun_sample_position) < .00001:
		_shade = lerpf(_shade, shade, 1. - exp(-maxf(minutes, .02) / 2.4))
	else:
		_shade = shade
	_sampled_hour = _sun_hour
	_sun_sample_position = sole
	if _shade < .001:
		return
	var key := _sun.light_color.srgb_to_linear()
	var strength := minf(.48, _sun_gain * direction.y * _sun.light_energy) * _shade
	for i in _targets.size():
		var target := _targets[i]
		if target.is_empty() or target.has("normal") or target.has("lamp_tint"):
			continue
		var patch: Vector3 = target.position + Vector3.UP * .04
		if terrain.terrain_blocks_segment(patch, patch + ray) or terrain.terrain_blocks_segment(patch, chest):
			continue
		var tint: Vector3 = SURFACE_TINT.get(target.surface, Vector3.ONE)
		_sun_return[i] = Vector3(key.r, key.g, key.b) * tint * strength


func _physics_process(delta: float) -> void:
	var sole: Vector3 = _world.player.global_position
	var reset := not _last.is_finite() or sole.distance_squared_to(_last) > 8.
	_last = sole
	_update_face_cover(sole, delta)
	# The drawn lamp may still be at the previous interpolated pose. Calculate
	# the same overhead clearance at the physics pose used by both floor taps.
	var pool_origin := Vector3.ZERO
	if _player_pool_gain > 0. and (_sample_next or reset or _side_gain > 0.):
		pool_origin = _world.showcase.overhead_light_origin_at(sole)
	# Interleave the two probe pairs on alternating physics ticks.
	var lateral := _side_gain > 0. or _side_daylight > 0.
	if lateral and (not _sample_next or reset):
		_sample_side_return(sole, pool_origin)
	if _sample_next or reset:
		_sample_reflectors(sole)
		if _sun_gain > 0.:
			_sample_sun_return(sole)
		for i in _targets.size():
			var reflected := _sample_light_return(_targets[i], _fixture, _fixture_gain)
			# The incoming ray only tells us whether the fixture lights this patch.
			# A pillar may hide it from the actor. Keep partial light above steps.
			if not reflected.is_zero_approx():
				var patch: Vector3 = _targets[i].position + Vector3.UP * .09
				var visibility: Vector3 = _world.geometry.actor_light_visibility(patch, sole)
				reflected *= visibility.dot(Vector3(.25, .5, .25))
			_pool_return[i] = Vector3.ZERO
			if _player_pool_gain > 0.:
				var pool := _sample_light_return(_targets[i], _player_pool, _player_pool_gain, pool_origin)
				reflected += pool
				# Share the existing energy ceiling when both lamps hit the same patch.
				var ceiling := MAX_FIXTURE_RETURN * 1.20
				var divisor := maxf(1., reflected[reflected.max_axis_index()] / ceiling)
				reflected /= divisor
				_pool_return[i] = pool / divisor
			_fixture_return[i] = reflected
	_sample_next = not _sample_next
	var sky := _world_environment.environment.ambient_light_color.srgb_to_linear()
	var sky_tint := Vector3(sky.r, sky.g, sky.b)
	sky_tint /= maxf(.01, sky_tint.dot(LUMA))
	var blend := 1. - exp(-delta / .105)
	var skin_pool := Vector3.ZERO
	if lateral:
		_follow_side_return(sole, reset, blend)
	for i in _spots.size():
		var light := _spots[i]
		var target := _targets[i]
		var power := 0.
		if not _world.player.is_dead and not target.is_empty():
			var ground: Vector3 = target.position + Vector3.UP * .09
			var color: Vector3 = sky_tint.lerp(SURFACE_TINT.get(target.surface, Vector3.ONE), .62)
			color /= maxf(maxf(color.x, color.y), color.z)
			var receiver_weight: float = (1. - smoothstep(.55, 2.20, sole.y - ground.y)) * target.get("gain", 1.)
			power = 0. if target.has("lamp_tint") else _power * receiver_weight
			if _skin_slot >= 0 and _player_pool_gain > 0.:
				skin_pool += _pool_return[i] * (.5 * receiver_weight)
			var local_return := _fixture_return[i] if _fixture_gain > 0. or _player_pool_gain > 0. else Vector3.ZERO
			var bounced := (local_return + _sun_return[i]) * receiver_weight
			var attenuation: float = target.get("attenuation", ATTENUATION)
			if bounced.length_squared() > .00000001:
				color = color * power + bounced
				# A broad lit patch falls off more slowly than a point at the feet.
				# Preserve sky, sun and fixture energy at the pivot. Keep the close
				# step and wall models, and only widen a visible lamp reflection.
				if _lamp_spread > 0. and not target.has("normal") and not target.has("attenuation"):
					var pool := _pool_return[i] * receiver_weight
					var spread := _lamp_spread * smoothstep(0., .31, pool.dot(LUMA))
					if spread > 0.:
						attenuation -= spread
						color = (color - pool) * pow(RETURN_PIVOT_M, -spread) + pool
						if pool_chroma > 0.:
							# Preserve the luminance of the combined return while the lit
							# patch takes on the hue of the reflected pool.
							var tint := pool * (color.dot(LUMA) / maxf(.0001, pool.dot(LUMA)))
							color = color.lerp(tint, spread * pool_chroma)
				power = maxf(color.x, maxf(color.y, color.z))
				color /= power
			var rgb := Color(color.x, color.y, color.z).linear_to_srgb()
			if not is_equal_approx(light.omni_attenuation, attenuation):
				light.omni_attenuation = attenuation if reset else lerpf(light.omni_attenuation, attenuation, blend)
			# Smooth changes of support, never the actor's own displacement.
			# Keep wall contacts relative to the current sole, floor taps relative
			# to the position where the alternating physics probe was taken.
			var origin := Vector3(sole.x, 0., sole.z) if target.has("normal") else _sample_origin
			var offset := ground - origin
			# Approximate a broad patch with the existing diffuse receiver. Keep
			# the terrain tests on the actual floor, including the ray to the chest.
			if sun_return_lift > 0. and not target.has("normal") and not target.has("attenuation"):
				var sun_luma := _sun_return[i].dot(LUMA)
				var share := sun_luma / maxf(.001, sun_luma + local_return.dot(LUMA))
				offset.y += sun_return_lift * share * smoothstep(0., .30, sun_luma * receiver_weight)
			light.position = offset if reset else light.position.lerp(offset, blend)
			light.light_color = rgb if reset else light.light_color.lerp(rgb, blend)
		light.light_energy = power if reset else lerpf(light.light_energy, power, blend)
		if light.light_energy < .001:
			light.light_energy = 0.
		light.visible = light.light_energy > 0.
	if _skin_slot >= 0:
		_skin_pool = skin_pool if reset else _skin_pool.lerp(skin_pool, blend)
