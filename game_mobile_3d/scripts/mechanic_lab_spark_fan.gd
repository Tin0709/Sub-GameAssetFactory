extends RefCounted
## Shared presentation of fast contact streaks. All lengths are in world units.

# Interleave the long leaders, split tips and shorter counter-spray so that
# reducing the particle budget still gives the burst a readable direction.
const ANGLES := [0.02, -0.19, 0.13, 0.28, -0.08, -0.34, -0.22]
const REACH := [2.82, 2.27, -1.38, 1.62, 1.91, 1.40, -0.88]
const MAX_REACH := 2.82

static func ray(axis: Vector3, view: Basis, index: int, variation: float) -> Vector3:
	var forward := axis.slide(view.z).normalized()
	if forward.is_zero_approx():
		forward = view.y
	var angle: float = ANGLES[index] + variation * 0.055
	return forward.rotated(view.z, angle) * REACH[index] * (0.93 + 0.07 * variation)

# The tip takes off immediately. The tail holds for a frame, catches up,
# then leaves a short ember moving outwards. Reuse the hit's scaled clock.
static func span(age: float, lifetime: float, reach: float, ember: float) -> Vector2:
	var t := minf(1.0, age / minf(lifetime, 0.165))
	var remaining := 1.0 - t
	var tip := reach * (1.0 - 0.83 * remaining * remaining * remaining)
	var length := lerpf(tip, minf(ember, tip), smoothstep(0.10, 0.86, t))
	return Vector2(tip - 0.5 * length, length)
