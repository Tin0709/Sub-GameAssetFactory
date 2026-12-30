extends SceneTree
## Short continuous camera samples in actual play, never a substitute for
## human review. The bench does not measure timing while reading pixels.
const Display=preload("res://scenes/dev/world/review_color.gd")
var w
func _initialize():run.call_deferred()
func wait(n):
	for i in n:await process_frame
func run():
	var a=OS.get_cmdline_user_args()
	var base=OS.get_environment("CP16_OUT")
	if base.is_empty() or a.is_empty():
		quit(1)
		return
	if "undefined" in a or "null" in a:
		push_error("Missing camera list")
		quit(5)
		return
	var data=JSON.parse_string(FileAccess.get_file_as_string(base.path_join("vantage20.json")))
	var folder=base.path_join(a[0])
	DirAccess.make_dir_recursive_absolute(folder)
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	w.get_node("Interface").hide()
	await wait(35)
	w.set_fixed_jade(true)
	if "aged" in a and not w.street.plan.market.aged:w.cycle_state()
	var player=w.street.player
	player.scripted_input=true
	var vp=w.get_viewport()
	var cam=w.camera
	var count=0
	var path=0.
	var positions=0
	for row in data.cells:
		var key=row.key
		if not key in a or row.walk_candidates<1:continue
		if "resume" in a and FileAccess.file_exists(folder.path_join(key+"_72.jpg")):continue
		var minute=int(row.t)
		if "dusk" in a:minute=1140
		if "night" in a:minute=1320
		w.teleport(row.x,row.z)
		w.set_hour(minute)
		await wait(24)
		var start=player.global_position
		var last=start
		var length=0.
		var pending=0
		var in_air=0
		var turn=(int(row.id)*7)%8
		var center=Vector2(-575+50*(int(row.id)%24),-425+50*(int(row.id)/24))
		var walk=center-Vector2(start.x,start.z)
		if walk.length()<4.:walk=Vector2.RIGHT.rotated(turn*PI/4.)
		player.requested_direction=walk.normalized()
		player.requested_run=true
		for i in 73:
			await process_frame
			var p=player.global_position
			var step=Vector2(p.x-last.x,p.z-last.z).length()
			length+=step
			last=p
			if i==33 and length<.58:player.requested_direction=player.requested_direction.rotated(PI*.5)
			if not player.is_on_floor():in_air+=1
			var page=Vector2i(floori(p.x/50.),floori(p.z/50.))*50
			if w.valley.pending.has(page):pending+=1
			if i%(6 if "dense" in a else 24)==0:
				await RenderingServer.frame_post_draw
				var frame=Display.display(vp.get_texture().get_image(),vp.use_hdr_2d)
				var file=folder.path_join("%s_%02d.jpg"%[key,i])
				if frame.save_jpg(file,.923)!=OK:
					quit(3)
					return
				positions+=1
		player.requested_direction=Vector2.ZERO
		player.requested_run=false
		path+=length
		print("WALK ",JSON.stringify([key,minute,start,last,length,pending,in_air,w.daylight.review.active,w.lens_id]))
		count+=1
	print("DONE ",count," ",path," m · ",positions," images")
	unload_current_scene()
	await wait(7)
	if count==0 and not "resume" in a:
		push_error("No requested cells were captured")
		quit(5)
		return
	quit()
