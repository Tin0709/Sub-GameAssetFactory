extends SceneTree
## Run headless or pass -- --review with ART_V3_REVIEW set to a private output directory.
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
	var dir := OS.get_environment("ART_V3_REVIEW")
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
	lab=load("res://scenes/dev/art_direction_v3/ArtDirectionLabV3.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await frames(24)
	if not lab.jade or not lab.jade.visible:
		push_error("Missing Jade")
		quit(1)
		return
	var p=lab.player
	var capsule:CapsuleShape3D
	for collider in p.find_children("*","CollisionShape3D",true,false):
		if collider.shape is CapsuleShape3D:capsule=collider.shape
	check(capsule!=null and is_equal_approx(capsule.height,2.),"Jade scale")
	check(lab.jade.meshes.size()==4,"Visible Jade rig")
	check(not lab.turf.totals.has(0) and lab.turf.get_child_count()==4,"Forest cover variants and bushy WorldMap grass")
	if review:check(lab.turf._lighting.active,"MD2 Forest lighting profile")
	check(lab.turf._field.initialized and lab.turf._clock>0.,"Grass contact field")
	for batch in lab.turf.get_children():
		var mm:MultiMesh=batch.multimesh
		for index in mm.instance_count:
			var root:=mm.get_instance_transform(index).origin
			if (root.x> -6.85 and root.x<4.85 and root.z> -14.85 and root.z< -6.15) or (root.x>10.15 and root.x<23.85 and root.z> -7.85 and root.z< -.15):
				check(false,"Grass inside building "+str(root))
				break
	p.scripted_input=true
	await shot("main")
	await key(KEY_H)
	for i in 3:
		await key(KEY_1+i)
		await frames(68 if review else 26)
		check(p.is_on_floor() and p.position.distance_to(lab.POINTS[i])<.3,"Spawn "+str(i))
		await shot(["tree","home","shop"][i])
		if i==0:
			var tree=lab.district.groves[0]
			check(alpha(tree.leaves)==1.,"Tree must be visible")
			var orbit:=InputEventMouseMotion.new()
			orbit.button_mask=MOUSE_BUTTON_MASK_RIGHT
			orbit.relative=Vector2(-77,24)
			lab._unhandled_input(orbit)
			await frames(18)
			check(lab.heading>.65 and lab.overview==1.,"Orbit holds the tree")
			await shot("orbit")
			lab.overview=0.
			lab.zoom=6.
			lab.tilt=.42
			await frames(44)
			await shot("grass")
			await key(KEY_R)
			p._reset_map_actor_at(Vector3(-22.8,.08,-3.6),0.)
			await frames(25)
			check(alpha(tree.leaves)==0. and alpha(tree.wood)==0.,"Whole-tree occlusion")
			await key(KEY_R)
			check(alpha(tree.leaves)==1. and alpha(tree.wood)==1.,"Tree restored")
			continue
		var roof=lab.district.rooms[i-1].roof
		check(alpha(roof)==(0. if i==1 else 1.),"Roof "+str(i))
		if i==1:
			var windows=lab.district.world.find_children("SashGlass*","Node3D",true,false)
			check(windows.size()==3,"Windows")
			for pane in windows:check(alpha(pane)==0.,"Window glass fades with wall")
			await key(KEY_L)
			await frames(14)
			check(lab.bounce[0].light_energy>0. and not lab.practicals[2].visible,"Window lighting independent of lamps")
			await shot("daylight")
			await key(KEY_L)
			await walk(Vector2.UP,27)
			check(p.position.z< -11.,"Home passage")
			await shot("kitchen")
			p._reset_map_actor_at(Vector3(-1,.08,-11.26),.2)
			await frames(18)
			await walk(Vector2.RIGHT,33)
			check(p.position.x>1.4,"Bedroom doorway")
			continue
		await walk(Vector2.UP,47)
		check(lab.door>.9,"Sliding doors")
		await walk(Vector2.UP,22)
		check(lab.inside and alpha(roof)==0.,"Shop entry")
		await shot("inside")
		await walk(Vector2.DOWN,65)
		check(p.position.z>4 and alpha(roof)==1. and lab.door<.02,"Shop exit")
	await key(KEY_R)
	await key(KEY_G)
	await frames(15)
	await shot("cloud")
	var cloud_power:float=lab.practicals[0].light_energy
	await key(KEY_G)
	check(lab.practicals[0].light_energy>cloud_power,"Night porch lighting")
	await frames(24)
	await shot("dusk")
	await key(KEY_L)
	check(not lab.illuminated and not lab.practicals[0].visible,"Lights off")
	await key(KEY_TAB)
	check(lab.stage==0,"Cycle to tree")
	p.scripted_input=false
	await frames(10)
	var start_pos:Vector3=p.position
	Input.action_press("move_right")
	await frames(22)
	Input.action_release("move_right")
	check((p.position-start_pos).dot(lab.camera.global_basis.x)>.56,"Playable camera-relative movement")
	print("V3_CHECK ",not failed)
	quit(int(failed))

func alpha(group:Node3D) -> float:
	return group.get_child(0).material_override.get_shader_parameter("fade")
