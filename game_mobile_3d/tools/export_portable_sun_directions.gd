extends SceneTree
## Export actual world-space sun directions with the selected biome and layout.

const HOURS := [6.5, 6.75, 7., 7.25, 7.5, 7.75, 8.,
	15.5, 15.75, 16., 16.25, 16.5, 16.75, 17., 17.25, 17.5]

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
	var rows: Array[Dictionary] = []
	for hour: float in HOURS:
		world.showcase.set_hour(hour)
		var incoming := sun.global_basis.z.normalized()
		rows.append({"hour": hour, "incoming": [incoming.x, incoming.y, incoming.z]})
	var output := FileAccess.open(args[1], FileAccess.WRITE)
	if output == null:
		world.free()
		quit(4)
		return
	output.store_string(JSON.stringify({"layout_sha256": FileAccess.get_sha256(world.map_layout_path), "samples": rows}))
	output.close()
	world.free()
	quit()
