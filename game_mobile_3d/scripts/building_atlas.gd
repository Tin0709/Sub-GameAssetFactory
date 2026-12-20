extends RefCounted
## Import helper for block faces with nearest-filtered, tightly packed UVs.
## Call begin_surface after SurfaceTool.begin(), then set_face before adding
## the three corners. SurfaceTool.index() can still merge matching vertices.

static func begin_surface(tool: SurfaceTool, size: Vector2i) -> bool:
	if size.x < 1 or size.y < 1:
		return false
	# One-based integer texels are exact through 2048 in binary16.
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF if maxi(size.x, size.y) <= 2048 else SurfaceTool.CUSTOM_RGBA_FLOAT)
	return true


static func face_texels(a: Vector2, b: Vector2, c: Vector2, size: Vector2i) -> Color:
	if not a.is_finite() or not b.is_finite() or not c.is_finite() or size.x < 1 or size.y < 1:
		return Color(0, 0, 0, 0)
	var extent := Vector2(size)
	# The importer can quantize UVs just below an integer boundary. Select
	# texel centres inside the face, even when an edge is a fraction off.
	var low := a.min(b).min(c) * extent
	var high := a.max(b).max(c) * extent
	# A sub-texel strip or a UV collapsed to one point must still address
	# the texel it lies in. Clamping to the midpoint keeps the range valid.
	var mid := ((low + high) * .5).floor().clamp(Vector2.ZERO, extent - Vector2.ONE)
	var first := low.round().clamp(Vector2.ZERO, mid)
	var last := (high.round() - Vector2.ONE).clamp(mid, extent - Vector2.ONE)
	return Color(first.x + 1., first.y + 1., last.x + 1., last.y + 1.)


static func set_face(tool: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, size: Vector2i) -> void:
	tool.set_custom(0, face_texels(a, b, c, size))
