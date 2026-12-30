extends SceneTree
## Optional review of the real ArchitectureLab world. Use --audio-driver Dummy
## --fixed-fps 60 --rendering-method mobile --resolution 960x540 and pass
## an external output directory after -- , then optionally blocks or doors.
## Default is the seven times at twelve sites. Outputs are A/... and B/...
## The host owns the original WorldMap cache. Never write or refresh it here.
const SPOTS = {
	"main":[-142,-1], "square":[-118,-115], "oak":[-135,11], "finch":[-10,-12],
	"wood":[-309,-346], "bank":[46,-236], "farm":[366,-96], "lake":[-289,355],
	"ridge":[-317,-320], "meadow":[131,284], "house":[-144,21], "pier":[428,283]
}
const BLOCKS = {
	"A1":[-275,-105],"A2":[-144,-83],"A3":[-11,-91],
	"B1":[-220,-30],"B2":[-141,-5],"B3":[-9,-17],
	"C1":[-225,34],"C2":[-131,21],"C3":[15,34],
	"D1":[-254,84],"D2":[-145,94],"D3":[35,102]
}
const TIMES = [390,480,720,930,1050,1260,0]
var w
var folder: String
var failed := false
var frames := 0
var delta_max := 0.
func _initialize():
	run.call_deferred()

func wait_ticks(n):
	for i in n:await process_frame

func snap(nameplate: String):
	await RenderingServer.frame_post_draw
	var vp = w.get_viewport()
	var image = preload("res://scenes/dev/world/review_color.gd").display(vp.get_texture().get_image(),vp.use_hdr_2d)
	if image.save_jpg(folder.path_join(nameplate+".jpg"),.95) != OK:failed=true
	frames+=1

func pair(mark: String, minute: int):
	w.set_hour(minute)
	var pose: Transform3D = w.camera.global_transform
	var camera_state = [w.camera.fov,w.camera.projection,w.camera.size,w.camera.near,w.camera.far,w.get_viewport().use_hdr_2d]
	for flag in [false,true]:
		if w.daylight.enabled!=flag:w.command(KEY_F9)
		await wait_ticks(16)
		if w.daylight.bound!=flag:failed=true
		if [w.camera.fov,w.camera.projection,w.camera.size,w.camera.near,w.camera.far,w.get_viewport().use_hdr_2d]!=camera_state:failed=true
		delta_max=maxf(delta_max,w.camera.global_position.distance_to(pose.origin))
		if not pose.basis.is_equal_approx(w.camera.global_basis):failed=true
		await snap(("B" if flag else "A")+"/"+mark+"_%04d"%minute)
	print("PAIR ",mark," ",minute," ",w.street.player.position," ",w.lighting.sun.directional_shadow_max_distance," m ",w.daylight._room)

func series(places,times):
	for id in places:
		var point=places[id]
		w.teleport(point[0],point[1])
		await wait_ticks(36)
		for t in times:await pair(id,t)

func doors(tag):
	var sites=w.street.plan.settlement
	var actor=w.street.player
	actor.scripted_input=true
	var depths={"SF-06":5.3,"SF-07":5.5,"SF-15":2.8,"Elm-1":3.7}
	for id in depths:
		var building=sites.at[id]
		var entry=sites.entry(id)
		w.teleport(entry.x,entry.z)
		w.set_hour(1260)
		await wait_ticks(32)
		var start=building.to_local(entry)
		for z in [depths[id],start.z]:
			var end=building.to_global(Vector3(start.x,0,z))
			var inside=z!=start.z
			for i in 400:
				var diff=Vector2(end.x-actor.position.x,end.z-actor.position.z)
				if diff.length()<.22:break
				actor.requested_direction=diff.normalized()
				await physics_frame
			actor.requested_direction=Vector2.ZERO
			await wait_ticks(39)
			var stop=building.to_local(actor.position)
			var error=Vector2(stop.x-start.x,stop.z-z).length()
			print("THRESHOLD ",id," ",tag," ",inside," ",error)
			if error>.5:failed=true
			var nameplate=id+tag+("_in" if inside else "_out")
			for t in [720,1260]:await pair(nameplate,t)

func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or args[0].begins_with("res://") or DisplayServer.get_name()=="headless":
		quit(2)
		return
	folder=args[0]
	for section in ["A","B"]:DirAccess.make_dir_recursive_absolute(folder.path_join(section))
	set_meta("cp14",true)
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	w=current_scene
	w.get_node("Interface").hide()
	await wait_ticks(36)
	if not w.street.player.primary_ready or w.valley.layout.buildings.size()!=92:
		quit(3)
		return
	w.set_fixed_jade(true)
	print("LAB ",w.valley.layout.buildings.size()," ",w.get_viewport().size," ",w.get_viewport().use_hdr_2d)
	if "doors" in args:
		await doors("_96")
		w.cycle_state()
		await doors("_after")
	elif "blocks" in args:
		await series(BLOCKS,[720,1260])
		w.cycle_state()
		await series({"mill_after":SPOTS.main,"home_after":SPOTS.house,"creek_after":SPOTS.bank},TIMES)
	else:
		await series(SPOTS,TIMES)
	print("MATCH ",frames," frames, max drift ",delta_max," failed ",failed)
	unload_current_scene()
	await wait_ticks(7)
	quit(int(failed or delta_max>.015))
