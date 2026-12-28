extends RefCounted
## The collision plane may sit above the survey, and a painted walk may
## cover both. Index only the matte slabs exported by the street builder.
## Foot queries are independent of camera, map bounds and collision.
const CELL := 8.
var cells := {}

func add(frame: Transform3D, center: Vector2, size: Vector2, height: float) -> void:
	var top := frame * Vector3(center.x, height, center.y)
	var u := Vector2(frame.basis.x.x, frame.basis.x.z)
	var v := Vector2(frame.basis.z.x, frame.basis.z.z)
	var half_size := size * .5
	var radius := u.abs() * half_size.x + v.abs() * half_size.y
	var origin := Vector2(top.x, top.z)
	var first := Vector2i(((origin - radius) / CELL).floor())
	var last := Vector2i(((origin + radius) / CELL).floor())
	# Street kit frames are rigid yaw transforms. Store one record per
	# patch and reference it from all cells overlapped by its bounds.
	var slab := [origin, u, v, half_size, top.y]
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			cells.get_or_add(Vector2i(x,z), []).append(slab)

func height(point: Vector2, sole_y: float, ground: float) -> float:
	var cell := Vector2i((point / CELL).floor())
	if not cells.has(cell): return ground
	for slab: Array in cells[cell]:
		var y: float = slab[4]
		if y <= ground or y > sole_y + .21: continue
		var delta: Vector2 = point - slab[0]
		var half_size: Vector2 = slab[3]
		if absf(delta.dot(slab[1])) <= half_size.x and absf(delta.dot(slab[2])) <= half_size.y:
			ground = y
	return ground
