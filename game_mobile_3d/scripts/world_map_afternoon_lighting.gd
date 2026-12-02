extends RefCounted
## Optional matched afternoon lighting for an authored layout.

const ActorBounce := preload("res://scripts/world_map_actor_bounce.gd")
const LUMA := Vector3(.2126, .7152, .0722)
const LAST_HOUR := 19.5

var ready := false
var active := false
var stock_sky_weight := 1.
var terrain_texture: ImageTexture3D
var _review: Node
var _casters_current: Callable
var _knots: Array
var _air_hours: Array[float] = []
var _air_directions: Array[Vector3] = []
var _air_slots: Array[int] = []
var _terrain_hours: Array[float] = []
var _terrain_directions: Array[Vector3] = []
var _terrain_layers: Array[int] = []
var _actor_fields: Array[ActorBounce] = []
var _east_actor_field: ActorBounce
var _noon_axis: Vector3
var _right: Vector3
var _sunset: Vector3


func setup(level: Node3D, sky: Node) -> void:
	var relative: String = level.afternoon_lighting_profile
	if relative.is_empty() or level.regional_sky_region == null:
		return
	var review: Node = level.showcase
	var air = review.directional_air
	if review.mist == null or not air.east_available() or not sky.east_casters_current():
		return
	var path := _under_root(air.research_root, relative)
	if path.is_empty() or not FileAccess.file_exists(path) \
			or FileAccess.get_sha256(path) != level.afternoon_lighting_sha256:
		return
	var proof: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not proof is Dictionary or proof.get("schema") != "gaf_afternoon_lighting/1" \
			or proof.map != FileAccess.get_sha256(level.map_layout_path) \
			or proof.canopy_layout != level.forest_canopy_extension_sha256 \
			or not level.regional_sky_region.supports_matched_sun_bounce(proof.bounce_layout):
		return
	var noon := Basis.from_euler(review._day.sun_rotation * (PI / 180.), level.get_node("Sun").rotation_order).z
	if not noon.is_equal_approx(_vector(proof.noon)):
		return
	var west: ImageTexture3D
	if not level.afternoon_west_air_payload.is_empty():
		var calibrated: Dictionary = proof.west.duplicate()
		calibrated.path = level.afternoon_west_air_payload
		calibrated.sha256 = level.afternoon_west_air_sha256
		west = _air_atlas(air, air.texture, calibrated)
	if west == null:
		west = _air_atlas(air, air.texture, proof.west)
	var east := _air_atlas(air, air.east_texture, proof.east)
	var terrain: ImageTexture3D = level.regional_sky_region._load_volume(proof.terrain.path, proof.terrain.sha256,
		int(proof.terrain.depth))
	if west == null or east == null or terrain == null:
		return
	var actor_fields: Array[ActorBounce] = []
	for row: Dictionary in proof.actor:
		var folder := _under_root(air.research_root, row.folder)
		if folder.is_empty():
			return
		var field := ActorBounce.new()
		field._configure(row, folder, true)
		if not field.available():
			return
		actor_fields.append(field)
	if actor_fields.size() != 2:
		return

	_noon_axis = Vector3(noon.x, 0., noon.z).normalized()
	_right = Vector3.UP.cross(_noon_axis).normalized()
	_sunset = _vector(proof.sunset)
	_knots = proof.knots
	for row: Dictionary in proof.air:
		_air_hours.append(row.hour)
		_air_directions.append(_vector(row.dir))
		_air_slots.append(row.slot)
	for row: Dictionary in proof.terrain.samples:
		_terrain_hours.append(row.hour)
		_terrain_directions.append(_vector(row.dir))
		_terrain_layers.append(row.layer)
	_actor_fields = actor_fields
	terrain_texture = terrain
	_review = review
	_casters_current = Callable(sky, "east_casters_current")
	_east_actor_field = _load_east_actor(level, air.research_root, proof)
	air.texture = west
	air.east_texture = east
	review.mist.effect.directional_grid = west
	review.mist.effect.east_directional_grid = east
	ready = true


func _load_east_actor(level: Node3D, root: String, proof: Dictionary) -> ActorBounce:
	var path := _under_root(root, level.afternoon_east_actor_profile)
	if path.is_empty() or not FileAccess.file_exists(path) \
			or FileAccess.get_sha256(path) != level.afternoon_east_actor_sha256:
		return null
	var descriptor: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not descriptor is Dictionary or descriptor.get("schema") != "gaf_afternoon_actor_field/1" \
			or descriptor.get("map") != proof.map or descriptor.get("canopy_layout") != proof.canopy_layout \
			or descriptor.get("directions") != _air_slots.size() \
			or PackedInt32Array(descriptor.get("slots", [])) != PackedInt32Array(_air_slots):
		return null
	var candidate := ActorBounce.new()
	candidate._configure(descriptor, path.get_base_dir(), true)
	return candidate if candidate.available() else null


func _air_atlas(air, stock: ImageTexture3D, descriptor: Dictionary) -> ImageTexture3D:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	for layer: Image in stock.get_data():
		digest.update(layer.get_data())
	if digest.finish().hex_encode() != descriptor.stock_sha:
		return null
	var path := _under_root(air.research_root, descriptor.path)
	if path.is_empty() or not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != descriptor.sha256:
		return null
	var shape := Vector3i(_vector(descriptor.shape))
	var payload := FileAccess.get_file_as_bytes(path)
	if payload.size() != shape.x * shape.y * shape.z:
		return null
	return air._make_texture(payload, shape)


func _under_root(root: String, relative: String) -> String:
	var path := relative.simplify_path()
	if path.is_empty() or path.is_absolute_path() or path == ".." or path.begins_with("../"):
		return ""
	return root.path_join(path)


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _direction_hour(hour: float) -> float:
	var profile: Resource = _review._biome_profile
	if profile == null:
		return hour
	return profile.afternoon_direction_hour(hour, _review._lighting_scale(&"sun_course_adjustment"))


func apply(sun: DirectionalLight3D) -> void:
	active = ready and _review.captured_key_direction and not _review._balanced_preview \
		and _review.atmosphere_review == "combined" and _review.hour > 12. and _review.hour < LAST_HOUR
	stock_sky_weight = 1.
	if not active:
		return
	var hour: float = _review.hour
	var tilt := _tilt(_direction_hour(hour))
	var stock := sun.global_basis.z.normalized()
	var direction := sin(tilt) * _noon_axis + cos(tilt) * Vector3.UP
	var frame := Basis(_right, direction.cross(_right).normalized(), direction)
	var handoff := sunset_handoff_hours()
	if hour > handoff.x:
		var restart := _sunlight_recovery(sun, hour, handoff.z)
		sun.light_energy *= _sunlight_fade(sun, hour, Vector2(handoff.x, handoff.y)) + restart
	if hour > handoff.y:
		var blend := smoothstep(handoff.y, handoff.z, hour)
		var yaw := lerp_angle(atan2(direction.x, direction.z), atan2(stock.x, stock.z), blend)
		var height := lerpf(asin(direction.y), asin(stock.y), blend)
		direction = Vector3(sin(yaw) * cos(height), sin(height), cos(yaw) * cos(height))
		frame = Basis(direction, PI * (1. - blend)) * Basis.looking_at(-direction)
	stock_sky_weight = 1. - smoothstep(deg_to_rad(1.), deg_to_rad(12.), stock.angle_to(direction))
	sun.global_basis = frame


func sunset_handoff_hours() -> Vector3:
	var profile: Resource = _review._biome_profile if _review != null else null
	if profile == null:
		return _sunset
	var hours: Vector3 = profile.dusk_shadow_handoff_hours
	if not hours.is_finite() or hours.x <= 12. or hours.x >= hours.y or hours.y >= hours.z or hours.z >= LAST_HOUR:
		return _sunset
	return _sunset.lerp(hours, clampf(_review._lighting_scale(&"dusk_key_fade"), 0., 1.))


func _sunlight_recovery(sun: DirectionalLight3D, hour: float, start: float) -> float:
	var restart := smoothstep(start, LAST_HOUR, hour)
	var profile: Resource = _review._biome_profile
	if restart <= 0. or not _review.key_response_active or profile == null:
		return restart
	var strength: float = profile.dusk_key_recovery_strength * _review._lighting_scale(&"dusk_key_fade")
	if not is_finite(strength) or strength <= 0.:
		return restart
	var tint := sun.light_color.srgb_to_linear()
	var incoming := Vector3(tint.r, tint.g, tint.b).dot(LUMA) * sun.light_energy
	var endpoint: Vector3 = _review._captured_key_rgb(LAST_HOUR)
	var limit: float = endpoint.dot(LUMA) * _review._lighting_scale(&"sun")
	if _review.gentle_noon:
		limit *= _review.noon_direct_scale(LAST_HOUR)
	# Recover into the dusk key's level instead of letting the brighter
	# preceding hours overshoot it after the shadow has finished turning.
	if is_finite(limit) and limit >= 0. and incoming > limit:
		restart *= lerpf(1., limit / incoming, minf(strength, 1.))
	return restart


func _sunlight_fade(sun: DirectionalLight3D, hour: float, window: Vector2) -> float:
	if hour >= window.y:
		return 0.
	var phase := smoothstep(window.x, window.y, hour)
	if not _review.key_response_active or not _review._dusk_key_fade_available():
		return 1. - phase
	var h: Vector2 = _review._biome_profile.dusk_key_fade_hours
	var fade_scale: float = _review._lighting_scale(&"dusk_key_fade")
	var amount: float = _review._biome_profile.dusk_key_fade_strength * fade_scale
	var key: Vector3 = _review.key_response.smooth_dusk_energy(_review._captured_key_rgb(window.y),
		_review._captured_key_rgb(h.x), _review._captured_key_rgb(h.y), inverse_lerp(h.x, h.y, window.y), amount)
	var color := sun.light_color.srgb_to_linear()
	var incoming := sun.light_energy * Vector3(color.r, color.g, color.b).dot(LUMA)
	var cutoff: float = key.dot(LUMA) * _review._lighting_scale(&"sun") * _review.noon_direct_scale(window.y)
	var remaining := clampf(1. - cutoff * phase / maxf(incoming, .000001), 0., 1.)
	var shape: float = _review._biome_profile.dusk_key_departure_shape
	if is_finite(shape) and shape > 0.:
		# Take more out of the last visible beam before turning its shadow.
		remaining *= 1. - clampf(shape * fade_scale, 0., 1.) * phase
	return remaining


func _tilt(hour: float) -> float:
	var i := 1
	while i < _knots.size() - 1 and hour > float(_knots[i][0]):
		i += 1
	var a: Array = _knots[i - 1]
	var b: Array = _knots[i]
	var width: float = b[0] - a[0]
	var t := clampf((hour - float(a[0])) / width, 0., 1.)
	var p := t * t
	var q := p * t
	return deg_to_rad((2. * q - 3. * p + 1.) * float(a[1]) + (q - 2. * p + t) * width * float(a[2])
		+ (-2. * q + 3. * p) * float(b[1]) + (q - p) * width * float(b[2]))


func air_slots(hour: float, direction: Vector3, gain: float) -> Vector4:
	gain *= smoothstep(13., 15.1, hour) * (1. - smoothstep(19.05, 19.38, hour))
	if gain <= 0.:
		return Vector4.ZERO
	var high := clampi(_air_hours.bsearch(_direction_hour(hour)), 1, _air_hours.size() - 1)
	var low := high - 1
	var a := _air_directions[low]
	var b := _air_directions[high]
	var weight := _direction_weight(a, b, direction)
	gain *= 1. - smoothstep(deg_to_rad(.45), deg_to_rad(1.35), a.slerp(b, weight).angle_to(direction))
	return Vector4(_air_slots[low], _air_slots[high], weight, gain)


func terrain_sample(hour: float, direction: Vector3) -> Vector2:
	var gain := smoothstep(12.5, 13.25, hour) * (1. - smoothstep(19.05, 19.38, hour))
	if gain <= 0. or not _review.level.grove.spruce_shadows or not _casters_current.call():
		return Vector2.ZERO
	var high := clampi(_terrain_hours.bsearch(_direction_hour(hour)), 1, _terrain_hours.size() - 1)
	var low := high - 1
	var a := _terrain_directions[low]
	var b := _terrain_directions[high]
	var weight := _direction_weight(a, b, direction)
	gain *= 1. - smoothstep(deg_to_rad(1.), deg_to_rad(4.), a.slerp(b, weight).angle_to(direction))
	var layer := lerpf(_terrain_layers[low], _terrain_layers[high], weight)
	return Vector2((layer + .5) / terrain_texture.get_depth(), gain)


func _direction_weight(a: Vector3, b: Vector3, direction: Vector3) -> float:
	return clampf(a.angle_to(direction) / a.angle_to(b), 0., 1.)


func actor_field(point: Vector3) -> ActorBounce:
	if _actor_fields[1].fade(point) > 0.:
		return _actor_fields[1]
	if _actor_fields[0].fade(point) > 0.:
		return _actor_fields[0]
	if _east_actor_field != null and _east_actor_field.fade(point) > 0. and _casters_current.call():
		return _east_actor_field
	return _actor_fields[0]


func actor_slots(slots: Vector4) -> Vector4:
	if slots.w > 0.:
		slots.x -= _air_slots[0]
		slots.y -= _air_slots[0]
	return slots
