extends "res://scripts/mechanic_lab_zombies.gd"
## Retain the lab spawn pipeline, including skin, sight, voice and ragdoll setup.
## Only the placement search changes. The basin extends beyond the test arena.
var basin: Node
var trunks: Array[Vector2]

func _find_spawn_point(origin: Vector3, _facing: Basis, search: SpawnSearch) -> Vector3:
	for attempt in 84:
		var index := _spawn_serial + attempt
		var angle := float(index) * 2.39996323
		var radius := 7.0 + float((index * 7) % 11) * 0.25 + floorf(attempt / 28.) * 2.
		var point := origin + Vector3(cos(angle), 0, sin(angle)) * radius
		var p := Vector2(point.x, point.z)
		if basin.outside(p) > 0. or not _spawn_point_clear(point, origin, search):
			continue
		var clear := true
		for trunk in trunks:
			if p.distance_squared_to(trunk) < 2.25:
				clear = false
				break
		if clear:
			return point
	return Vector3.INF

func living() -> int:
	return _living_count
