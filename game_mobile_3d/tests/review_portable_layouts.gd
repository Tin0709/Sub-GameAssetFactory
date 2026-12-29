extends SceneTree
## Mobile visual review. Pass an empty output directory after --.
## Columns: World layout, Testing layout, Testing with local fields, Meadow.
## Rows: morning, noon, afternoon, dusk, night. One sheet per weather state.
const ColorReview=preload("res://scenes/dev/world/review_color.gd")
func _initialize():run.call_deferred()
func run():
	var boards=[Image.create(1280,900,false,Image.FORMAT_RGB8),Image.create(1280,900,false,Image.FORMAT_RGB8)]
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].is_absolute_path() or RenderingServer.get_rendering_device()==null:
		push_error("Use a graphics device and pass an absolute output directory after --")
		quit(1)
		return
	var path=args[0]
	if DirAccess.make_dir_recursive_absolute(path)!=OK or FileAccess.file_exists(path.path_join("layouts0.jpg")) or FileAccess.file_exists(path.path_join("layouts1.jpg")):
		push_error("Cannot create the review directory or a previous sheet already exists")
		quit(1)
		return
	var col=0
	for variant in ["large","plain","baked","meadow"]:
		var m=load("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn").instantiate()
		if variant in ["large","plain"]:
			m.terrain_irradiance_path=""
			m.terrain_penumbra_path=""
			m.terrain_mist_visibility_path=""
			m.local_mist_region=null
			m.additional_mist_region=null
			m.local_diffuse_region=null
		if variant=="large":m.map_layout_path="res://assets/maps/world_map/runtime.json"
		if variant=="meadow":m.biome_graphics=load("res://assets/graphics/biomes/meadow.tres")
		root.add_child(m)
		current_scene=m
		for i in 15:await process_frame
		if not m.map_ready or not m.biome_controller:
			push_error("Portable layout failed to load "+variant)
			quit(1)
			return
		for layer in m.find_children("*","CanvasLayer",true,false):layer.hide()
		print("REVIEW ",variant," ",m.map_ready," ",m.biome_graphics.resource_path," ",m.player.position)
		for weather in [0.,1.]:
			m.showcase.set_weather(weather,0.)
			var j=0
			for h in [7.,12.,16.5,19.5,22.]:
				m.showcase.set_hour(h)
				for i in 12:await process_frame
				await RenderingServer.frame_post_draw
				var img=ColorReview.capture(root)
				img.convert(Image.FORMAT_RGB8)
				img.resize(320,180,Image.INTERPOLATE_LANCZOS)
				boards[int(weather)].blit_rect(img,Rect2i(0,0,320,180),Vector2i(320*col,j*180))
				j+=1

		m.queue_free()
		await process_frame
		col+=1
	for index in boards.size():
		if boards[index].save_jpg(path.path_join("layouts%d.jpg"%index),.94)!=OK:
			push_error("Failed to save layout comparison")
			quit(1)
			return
	print("REVIEW done")
	quit()
