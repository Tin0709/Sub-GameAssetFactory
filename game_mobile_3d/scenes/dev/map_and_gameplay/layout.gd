extends RefCounted
## Single source of the metre-scale footprint, groves and worn paths for both views.
const RIDGE := 24.0
const CLEARING := 16.0
const FOREST := [Vector2(-40,-26), Vector2(2,-29), Vector2(47,-16),
	Vector2(35,19), Vector2(-6,30), Vector2(-39,15)]
const FOOT := [
	Vector2(-80,-11),Vector2(-74,-23),Vector2(-60,-36),Vector2(-51,-41),
	Vector2(-35,-53),Vector2(-23,-52),Vector2(-8,-55),Vector2(5,-59),
	Vector2(23,-60),Vector2(31,-51),Vector2(35,-32),Vector2(48,-32),
	Vector2(64,-36),Vector2(77,-24),Vector2(80,-8),Vector2(77,5),
	Vector2(65,16),Vector2(64,30),Vector2(60,40),Vector2(48,48),
	Vector2(33,52),Vector2(11,53),Vector2(0,60),Vector2(-13,58),
	Vector2(-29,43),Vector2(-38,41),Vector2(-58,51),Vector2(-72,36),
	Vector2(-69,21),Vector2(-62,12),Vector2(-77,1)]

static func perimeter() -> PackedVector2Array:
	return _smooth(FOOT,true)

static func _smooth(points: Array, loop: bool) -> PackedVector2Array:
	var line := PackedVector2Array()
	var n := points.size()
	for i in (n if loop else n-1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i+1)%n]
		var before: Vector2 = points[(i+n-1)%n] if loop or i>0 else a
		var after: Vector2 = points[(i+2)%n] if loop or i+2<n else b
		for step in 6:
			line.append(a.cubic_interpolate(b,before,after,step/6.))
	if not loop:
		line.append(points[-1])
	return line

static func trails() -> Array[PackedVector2Array]:
	# Offset loops are movement possibilities. Only these worn paths are marked.
	var paths: Array[PackedVector2Array] = []
	for points in [
		[Vector2(-54,-27),Vector2(-63,-16),Vector2(-60,-10),Vector2(-52,-7),Vector2(-31,-10),Vector2(-18,-5),Vector2.ZERO,
			Vector2(19,3),Vector2(36,0),Vector2(50,4),Vector2(62,-1),Vector2(68,-12),Vector2(60,-24)],
		[Vector2(-52,-7),Vector2(-57,12),Vector2(-58,27),Vector2(-49,34),Vector2(-33,31),
			Vector2(-20,18),Vector2.ZERO,Vector2(16,-13),Vector2(24,-29),Vector2(20,-43),Vector2(10,-46),Vector2(2,-44)],
		[Vector2(-18,-5),Vector2(-24,-22),Vector2(-17,-35),Vector2(-5,-42),Vector2(2,-44)],
		[Vector2(19,3),Vector2(15,17),Vector2(24,30),Vector2(43,39),Vector2(54,29),Vector2(50,4)],
		[Vector2(15,17),Vector2(9,34),Vector2(-2,47),Vector2(-20,39),Vector2(-33,31)]
	]:
		paths.append(_smooth(points,false))
	return paths
