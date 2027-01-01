extends SceneTree
## Run after cp16_survey_plan.py, with CP16_OUT set outside the project.
## Runtime captures only. Keep the metrology separate from the art review.
const Display=preload("res://scenes/dev/world/review_color.gd")
var w
func _initialize():run.call_deferred()
func wait(n):
	for i in n:await process_frame
func run():
	var a=OS.get_cmdline_user_args()
	var base=OS.get_environment("CP16_OUT")
	if base.is_empty() or a.size()<2:
		quit(1)
		return
	if "undefined" in a or "null" in a:
		push_error("Missing camera list")
		quit(5)
		return
	var data=JSON.parse_string(FileAccess.get_file_as_string(base.path_join("vantage20.json")))
	var folder=base.path_join(a[0])
	DirAccess.make_dir_recursive_absolute(folder)
	# Isolated offline proof. Only this survey process mounts the new
	# set of terrain pages. The game and its source files stay intact.
	for trial in ["fold","shelf","seam","ledge","scarp","spur","crag","arable","swale","chalk","vale","till","crofts","facing","landing","track","camber","wash"]:
		if ("cp16-"+trial) in a:
			if not ProjectSettings.load_resource_pack(base.path_join("strata_"+trial+".zip")):
				quit(4)
				return
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	w.get_node("Interface").hide()
	await wait(35)
	w.set_fixed_jade(true)
	if "aged" in a and not w.street.plan.market.aged:w.cycle_state()
	var player=w.street.player
	var vp=w.get_viewport()
	var cam=w.camera
	print("MODEL ",w.valley.layout.buildings.size()," ",w.daylight.review.quality," ",vp.size)
	for trial in ["saddle","copse"]:
		if "cp16-"+trial in a:
			var track=w.valley.get("trail_finish")
			var normal=w.valley.mat.get_shader_parameter("cp16_tread")
			print("SURFACE ",w.valley.file.get_path()," ",track._pages.size() if track else 0," ",normal)
			if not track or not normal or w.valley.file.get_path().get_file()!=trial+"16.bin":
				push_error("Survey requires the matched terrain and lane surfaces")
				quit(6)
				return
	var list=data[a[1]]
	var count=0
	var original_size=cam.size
	for i in list.size():
		var k=i
		if a[1]=="cells" and (i/24)%2==1:k=i+23-2*(i%24)
		var row=list[k]
		var key=row.key
		if "only" in a and not key in a:continue
		var file=folder.path_join(key+".jpg")
		if "resume" in a and FileAccess.file_exists(file):continue
		var water=row.get("walk_candidates",1)==0
		var slot=int(row.get("t",930))
		if "night" in a:slot=1260
		if "noon" in a:slot=720
		cam.size=original_size
		w.teleport(row.x,row.z)
		w.set_hour(slot)
		if water:
			w.set_camera(3)
			w.fly=Vector3(-575+(k%24)*50,0.,-425+(k/24)*50)
		await wait(21 if a[1]=="cells" else 30)
		var page=Vector2i(floori(row.x/50.),floori(row.z/50.))*50
		for j in 36:
			if not w.valley.pending.has(page) and (water or player.is_on_floor()):break
			await process_frame
		await RenderingServer.frame_post_draw
		var frame=Display.display(vp.get_texture().get_image(),vp.use_hdr_2d)
		if frame.save_jpg(file,.927)!=OK:
			quit(3)
			return
		var p=player.global_position
		var actual=floori((p.z+450.)/50.)*24+floori((p.x+600.)/50.)
		print("CELL ",JSON.stringify([key,k,slot,p.x,p.y,p.z,actual,player.is_on_floor(),w.valley.pending.has(page),w.lens_id,cam.size,str(cam.global_transform),w.daylight.review.active,cam.fov,cam.projection]))
		count+=1
	print("DONE ",count)
	unload_current_scene()
	await wait(7)
	if count==0 and not "resume" in a:
		push_error("No requested cells were captured")
		quit(5)
		return
	quit()
