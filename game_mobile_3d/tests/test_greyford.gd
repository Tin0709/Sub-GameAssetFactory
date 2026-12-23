extends SceneTree
## Run headless or pass -- --review with GREYFORD_REVIEW set to a private output directory.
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
	var dir := OS.get_environment("GREYFORD_REVIEW")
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
	lab=load("res://scenes/dev/greyford/GreyfordLab.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await frames(24)
	if not lab.jade or not lab.jade.visible:
		push_error("Missing Jade")
		quit(1)
		return
	var p=lab.player
	p.scripted_input=true
	p.requested_run=true
	await shot("main")
	await key(KEY_H)
	for i in 4:
		await key(KEY_1+i)
		await frames(22)
		check(p.is_on_floor() and p.position.distance_to(lab.STARTS[i])<.3,"Spawn "+str(i))
		await shot(["store","garage","station","shop"][i])
		if i==3:
			check(lab.inside,"Shop shortcut")
			break
		await walk(Vector2.UP,[70,65,59][i])
		var roof=lab.district.roof if i==0 else lab.district.rooms[0 if i==1 else -1].roof
		print("Entering ",i," ",p.position)
		check(p.position.z<lab.STARTS[i].z-5.6 and p.is_on_floor(),"Entry "+str(i))
		check(roof.get_child(0).material_override.get_shader_parameter("fade")==0.,"Roof "+str(i))
		if i==1:await shot("lift")
		await walk(Vector2.DOWN,[70,65,59][i])
		check(p.position.z>lab.STARTS[i].z-.6,"Exit "+str(i))
		check(roof.get_child(0).material_override.get_shader_parameter("fade")==1.,"Roof restore "+str(i))
	await key(KEY_R)
	await key(KEY_G)
	await frames(20)
	check(lab.fog_mode==1,"Fog control")
	await shot("mist")
	await key(KEY_G)
	await key(KEY_G)
	check(lab.fog_mode==0,"Fog restore")
	await walk(Vector2.DOWN,88)
	print("Across ",p.position)
	check(p.position.z>18.3 and p.is_on_floor(),"Crossing")
	await walk(Vector2.UP,88)
	check(p.position.z<9.5 and p.is_on_floor(),"Return across curb")
	p._reset_map_actor_at(Vector3(-10.,.1,-5.))
	await frames(20)
	await walk(Vector2.LEFT,90)
	print("West ",p.position)
	check(p.position.x< -19.4 and p.is_on_floor(),"Side street")
	p._reset_map_actor_at(Vector3(7.,.1,12.))
	await frames(22)
	lab.zoom=30.
	lab.heading=.28
	await frames(44)
	await shot("street")
	print("GREYFORD ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
