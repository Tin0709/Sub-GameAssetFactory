extends SceneTree
## Export actual world-space sun directions with the selected biome and layout.

const INTERVALS_PER_DAY := 96
const MAX_SAMPLES := 32 # TerrainSunlitMist atlas limit.
const MIN_GAIN := .00001

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or FileAccess.file_exists(args[1]):
		printerr("Pass the portable map scene path and a new output JSON path.")
		quit(1)
		return
	var scene := load(args[0]) as PackedScene
	var world := scene.instantiate() if scene != null else null
	if world == null or not world.has_method("_uses_portable_biome") or not world._uses_portable_biome():
		if world != null:
			world.free()
		quit(2)
		return
	world.terrain_sunlit_mist_path = ""
	root.add_child(world)
	if not world.map_ready:
		world.free()
		quit(3)
		return
	world.biome_controller._cycle = false
	world.showcase.set_weather(0., 0.)
	var sun := world.get_node("Sun") as DirectionalLight3D
	var curve: Curve = world.biome_controller._profile.sunlit_mist_by_hour
	var rows := _sample_daylight(world, sun, curve)
	if rows.size() < 2:
		printerr("Sunlit Mist By Hour needs at least two bakeable directions within the 32-sample atlas budget.")
		world.free()
		quit(5)
		return
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if output == null:
		world.free()
		quit(4)
		return
	output.store_string(JSON.stringify({"layout_sha256": FileAccess.get_sha256(world.map_layout_path), "samples": rows}))
	output.close()
	world.free()
	quit()

func _sample_daylight(world: Node3D, sun: DirectionalLight3D, curve: Curve) -> Array[Dictionary]:
	if curve == null or curve.point_count == 0:
		return []
	var active := PackedByteArray()
	active.resize(INTERVALS_PER_DAY)
	# Check between grid points as well as at authored knots, including narrow peaks.
	for slot in INTERVALS_PER_DAY:
		for probe in range(1, 8):
			if curve.sample((slot + probe / 8.) / INTERVALS_PER_DAY) > MIN_GAIN:
				active[slot] = 1
				break
	for index in curve.point_count:
		var point := curve.get_point_position(index)
		if point.y > MIN_GAIN:
			active[clampi(floori(point.x * INTERVALS_PER_DAY), 0, INTERVALS_PER_DAY - 1)] = 1

	# Retain the quarter-hour grid where it fits. The widest spacing is the
	# interpolation limit for the runtime field (45 minutes).
	for stride: int in [1, 2, 3]:
		var requested := PackedByteArray()
		requested.resize(INTERVALS_PER_DAY + 1)
		for slot in range(0, INTERVALS_PER_DAY, stride):
			for offset in stride:
				if active[slot + offset] != 0:
					requested[slot] = 1
					requested[slot + stride] = 1
					break
		var rows: Array[Dictionary] = []
		for slot in requested.size():
			if requested[slot] == 0:
				continue
			var hour := minf(slot / 4., 23.999)
			world.showcase.set_hour(hour)
			var incoming := sun.global_basis.z.normalized()
			if incoming.y > 0.:
				rows.append({"hour": hour, "incoming": [incoming.x, incoming.y, incoming.z]})
		if rows.size() <= MAX_SAMPLES:
			return rows
	return []
