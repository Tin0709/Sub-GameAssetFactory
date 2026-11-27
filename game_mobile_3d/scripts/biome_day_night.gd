extends Resource
## Optional absolute colors over one day. An empty track keeps the shared palette.
## Gradient offsets are hours divided by 24. Match 0 and 1 for a seamless midnight.

@export var sun_color: Gradient
@export var ambient_color: Gradient
@export var sky_color: Gradient
@export var fog_color: Gradient
## Absolute degrees. Author yaw on a continuous interval, e.g. 170 to 190.
@export var sun_pitch_degrees: Curve
@export var sun_yaw_degrees: Curve
## Signed offsets in degrees. Set the curve to zero where the underlying direction should be preserved.
@export var sun_pitch_offset_degrees: Curve
@export var sun_yaw_offset_degrees: Curve
@export var exposure: Curve

func has_sun_course_offsets() -> bool:
	return sun_pitch_offset_degrees != null or sun_yaw_offset_degrees != null

func sample_sun_rotation(base_rotation: Vector3, time: float, offset_scale: float) -> Vector3:
	var pitch := sample_curve(sun_pitch_degrees, time, base_rotation.x)
	var yaw := sample_curve(sun_yaw_degrees, time, base_rotation.y)
	pitch += sample_curve(sun_pitch_offset_degrees, time, 0.) * offset_scale
	yaw += sample_curve(sun_yaw_offset_degrees, time, 0.) * offset_scale
	return Vector3(pitch, yaw, base_rotation.z)

static func advance(hour: float, delta: float, cycle_seconds: float) -> float:
	return fposmod(hour + delta * 24. / maxf(cycle_seconds, 1.), 24.)

static func next_hour(hour: float, phases: Array) -> float:
	for phase: float in phases:
		if phase > hour + .01:
			return phase
	return phases[0]

static func sample_color(track: Gradient, time: float, fallback: Color) -> Color:
	return track.sample(time) if track != null and track.get_point_count() > 0 else fallback

static func sample_curve(track: Curve, time: float, fallback: float) -> float:
	return track.sample(time) if track != null and track.point_count > 0 else fallback
