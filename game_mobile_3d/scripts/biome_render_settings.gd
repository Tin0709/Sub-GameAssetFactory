extends RefCounted
## Shared Environment and directional-light setters. The caller owns the scene and phase inputs.

const NOON_BOUNCE_FULL_ANGLE := .04
const NOON_BOUNCE_END_ANGLE := .75

## In YXZ order a local roll rotates the shadow texel grid around the
## light direction. An oblique grid spreads long voxel edges across rows.
static func supports_shadow_grid(sun: DirectionalLight3D, track: Curve) -> bool:
	return track != null and track.point_count > 0 and sun.rotation_order == EULER_ORDER_YXZ \
		and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL

static func shadow_roll_degrees(track: Curve, time: float, strength: float) -> float:
	var angle := track.sample(time) * strength
	return angle if is_finite(angle) else 0.

## Permanent stone participates in the existing shadow map. A legacy
## dissolving prop must never project a solid shadow while fading in.
static func set_fixture_shadow(body: MeshInstance3D, permanent: bool) -> void:
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if permanent else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if body.cast_shadow != mode:
		body.cast_shadow = mode

## Compress only the emissive material before bloom. Keep hue, zero and
## the slope at switch-on. The actual light, bounce and mist use raw power.
static func lamp_emission(linear_gain: float, compression: float) -> float:
	if compression <= 0. or not is_finite(compression) or linear_gain <= 0.:
		return linear_gain
	return linear_gain / (1. + linear_gain * compression)

static func noon_bounce_weight(direction: Vector3, baked_direction: Vector3) -> float:
	# Chord length is stable at near-identical directions.
	var chord := direction.distance_to(baked_direction.normalized())
	return 1. - smoothstep(2. * sin(deg_to_rad(NOON_BOUNCE_FULL_ANGLE) * .5),
		2. * sin(deg_to_rad(NOON_BOUNCE_END_ANGLE) * .5), chord)

static func apply_lighting(sun: DirectionalLight3D, env: Environment, phase: Dictionary, noon: Dictionary,
		sun_rotation: Vector3, key_color: Color, key_energy: float, ambient_color: Color, ambient_energy: float) -> void:
	sun.rotation_degrees = sun_rotation + Vector3(phase.pitch - noon.pitch, phase.yaw - noon.yaw, 0.)
	sun.light_color = key_color * Color(phase.key) / Color(noon.key)
	sun.light_energy = key_energy * float(phase.energy) / float(noon.energy)
	env.ambient_light_color = ambient_color * Color(phase.ambient) / Color(noon.ambient)
	env.ambient_light_energy = ambient_energy * float(phase.ambient_energy) / float(noon.ambient_energy)

static func apply_depth_fog(env: Environment, tint: Color, density: float, begin: float, end: float) -> void:
	env.fog_light_color = tint
	env.fog_depth_begin = begin
	env.fog_depth_end = end
	env.fog_density = density

static func apply_grade(env: Environment, contrast: float, saturation: float) -> void:
	env.adjustment_contrast = contrast
	env.adjustment_saturation = saturation

static func apply_bloom(env: Environment, glow: bool, intensity: float, bloom: float, threshold: float) -> void:
	env.glow_enabled = glow
	env.glow_intensity = intensity
	env.glow_bloom = bloom
	env.glow_hdr_threshold = threshold
