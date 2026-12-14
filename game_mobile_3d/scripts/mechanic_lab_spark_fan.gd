extends RefCounted
## Shared presentation of fast contact streaks. All lengths are in world units.

# Interleave the long leaders, split tips and shorter counter-spray so that
# reducing the particle budget still gives the burst a readable direction.
const ANGLES := [0.02, -0.14, 0.10, 0.21, -0.06, -0.26, -0.17]
const REACH := [2.82, 2.27, -1.38, 1.62, 1.91, 1.40, -0.88]
const MAX_REACH := 2.82

static func ray(axis: Vector3, view: Basis, index: int, variation: float) -> Vector3:
	var forward := axis.slide(view.z).normalized()
	if forward.is_zero_approx():
		forward = view.y
	# Retain depth travel when a strike is nearly parallel to the camera.
	# A purely screen-aligned fan would skate along nearby walls.
	forward = forward.lerp(axis.normalized(), 0.47).normalized()
	var angle: float = ANGLES[index] + variation * 0.055
	return forward.rotated(view.z, angle) * REACH[index] * (0.93 + 0.07 * variation)

# The tip takes off immediately. The tail holds for a frame, catches up,
# then leaves a short ember moving outwards. Reuse the hit's scaled clock.
static func span(age: float, lifetime: float, reach: float, ember: float) -> Vector2:
	var t := minf(1.0, age / minf(lifetime, 0.125 + reach * 0.018))
	var remaining := 1.0 - t
	var drift := clampf(age / lifetime, 0.0, 1.0)
	var tip := reach * (0.91 - 0.74 * remaining * remaining * remaining + 0.09 * drift)
	var length := lerpf(tip, minf(ember, tip), smoothstep(0.10, 0.86, t))
	return Vector2(tip - 0.5 * length, length)
