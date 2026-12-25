extends SceneTree
## Re-sample after changing the WorldMap forest settings. Use the Mobile renderer.
## --rendering-method mobile --fixed-fps 60 --audio-driver Dummy --script res://scenes/dev/map_and_gameplay/sample_day.gd
const Track=preload("forest_track.gd")

func _initialize()->void:
	_sample.call_deferred()

func _sample()->void:
	if not OS.has_feature("editor") or not RenderingServer.get_rendering_device() or RenderingServer.get_current_rendering_method()!="mobile":
		push_error("Requires editor and Mobile renderer")
		quit(1)
		return
	var world=load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene=world
	for i in 20:await process_frame
	var sc=world.showcase
	if not sc.forest_active() or sc._biome_profile!=preload("res://assets/graphics/biomes/forest_reference.tres"):
		push_error("Forest profile unavailable")
		quit(1)
		return
	sc.cycle_enabled=false
	var samples:=[]
	for minute in Track.SAMPLE_COUNT:
		sc.set_hour(minute/60.)
		await process_frame
		if not is_equal_approx(sc.hour,minute/60.):
			push_error("Gameplay time override")
			quit(1)
			return
		var row:=Track.measure(world)
		samples.append(row)
		if minute%60==0:print("sample ",minute," sun ",row[0][2]," ambient ",row[1][1]," direction ",row[0][0].z)
	var file:=FileAccess.open_compressed(Track.FILE,FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if not file:
		quit(1)
		return
	file.store_var(samples)
	file.close()
	print("Saved ",samples.size()," samples to ",ProjectSettings.globalize_path(Track.FILE))
	quit()
