extends SceneTree
## Run headless or pass -- --review with ART_V2_REVIEW set to a private output directory.
var lab
var failed := false
var review := OS.get_cmdline_user_args().has("--review")

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, why: String) -> void:
	if not value:
		failed=true
		push_error(why)

func frames(n: int) -> void:
	for i in n:await physics_frame

func shot(name: String) -> void:
	if not review:return
	for i in 5:await RenderingServer.frame_post_draw
	var dir := OS.get_environment("ART_V2_REVIEW")
	check(not dir.is_empty() and root.get_texture().get_image().save_jpg(dir.path_join(name+".jpg"),.92)==OK,"Could not capture "+name)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
	await process_frame
	event.pressed=false
	root.push_input(event,true)

func walk(d: Vector2,n: int) -> void:
	lab.player.requested_run=true
	lab.player.requested_direction=d
	await frames(n)
	lab.player.requested_direction=Vector2.ZERO
	await frames(20)

func run() -> void:
	lab=load("res://scenes/dev/art_direction_v2/ArtDirectionLabV2.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await frames(24)
	if not lab.jade or not lab.jade.visible:
		push_error("Missing Jade")
		quit(1)
		return
	var p=lab.player
	p.scripted_input=true
	await shot("main")
	await key(KEY_H)
	for i in 3:
		await key(KEY_1+i)
		await frames(68 if review else 26)
		check(p.is_on_floor() and p.position.distance_to(lab.POINTS[i])<.3,"Spawn "+str(i))
		await shot(["oak","home","garage"][i])
		var roof=lab.district.roof if i==0 else lab.district.rooms[2 if i==1 else 0].roof
		var surface=roof.get_child(0).material_override
		check(surface.get_shader_parameter("fade")==(1. if i==0 else 0.),"Roof "+str(i))
		if i==2:
			p._reset_map_actor_at(Vector3(15.3,.08,7.))
			await frames(25)
		var d=Vector2.DOWN if i==1 else Vector2.UP
		var ticks=[64,43,65][i]
		await walk(d,ticks)
		print("Crossing ",i," ",p.position)
		check(surface.get_shader_parameter("fade")==(1. if i==1 else 0.),"Door "+str(i))
		check(p.is_on_floor(),"Ground "+str(i))
		if i==0:await shot("inside")
		await walk(-d,ticks)
		print("Returning ",i," ",p.position)
		check(surface.get_shader_parameter("fade")==(0. if i==1 else 1.),"Return "+str(i))
	await key(KEY_TAB)
	check(lab.stage==0,"Cycle")
	await key(KEY_L)
	await key(KEY_G)
	await frames(18)
	check(not lab.practicals[0].visible and lab.fog_mode==1,"Lights and fog")
	await shot("mist")
	await key(KEY_R)
	check(lab.stage==0 and lab.illuminated==false,"Preserve switches")
	await key(KEY_L)
	check(lab.practicals[0].visible,"Restored lights")
	print("ART DIRECTION V2 ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
