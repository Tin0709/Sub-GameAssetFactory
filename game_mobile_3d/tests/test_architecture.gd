extends SceneTree
var lab
var errors:=0

func _initialize()->void:
	call_deferred("test")

func check(ok:bool,note:String)->void:
	if not ok:
		push_error(note)
		errors+=1

func press(key:Key)->void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	lab._unhandled_input(event)

func mouse(at:Vector2,down:bool)->void:
	var event:=InputEventMouseButton.new()
	event.position=at
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	root.push_input(event,true)

func scrub_test()->void:
	var slider:HSlider=lab.panel.clock
	var light=lab.lighting
	check(slider.value==720 and light.minutes==720,"Opens at noon")
	lab.pick(lab.camera.unproject_position(lab.mill.to_global(Vector3(0,6.5,3.3))))
	var bar:=slider.get_global_rect()
	var point:=bar.get_center()
	# The slider measures drag deltas from the initial grab point.
	var start:=point-Vector2(lab.panel.TRACK.size.x*.5*lab.panel.ratio,0.)
	var end:=point+Vector2(bar.size.x*.5-1.,0.)
	mouse(start,true)
	check(light.minutes==0,"Slider left edge")
	var midnight:Basis=light.sun.basis
	var night:float=light.sun.light_energy
	var drag:=InputEventMouseMotion.new()
	drag.button_mask=MOUSE_BUTTON_MASK_LEFT
	drag.position=end
	drag.relative=end-start
	root.push_input(drag,true)
	check(light.minutes==1440 and light.sun.basis.is_equal_approx(midnight) and is_equal_approx(light.sun.light_energy,night),"Wrap midnight")
	drag.position=point
	drag.relative=point-end
	root.push_input(drag,true)
	mouse(point,false)
	check(absi(light.minutes-720)<10 and not lab.sample.is_empty(),"Drag back without disturbing UV pick")
	slider.value=593
	check(light.minutes==593 and light.phase==-1 and lab.panel.timestamp(light.minutes)=="09:53","Custom time")
	var key:=InputEventKey.new()
	key.keycode=KEY_RIGHT
	key.pressed=true
	root.push_input(key,true)
	check(light.minutes==594,"Fine adjustment with arrow key")
	key.pressed=false
	root.push_input(key,true)
	press(KEY_T)
	slider.value=597
	check(light.env.tonemap_exposure==1.,"Raw view stays neutral")
	press(KEY_L)
	check(light.minutes==720 and light.phase==1,"Next preset from custom time")
	for minute in range(0,1441,5):
		slider.value=minute
		check(light.sun.basis.is_finite() and light.sun.basis.z.y>0. and is_finite(light.sun.light_energy),"Lighting at "+str(minute))
	press(KEY_R)

func test()->void:
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	for i in 10:await process_frame
	if not is_instance_valid(lab.mill):
		check(OS.get_cmdline_user_args().has("missing"),"Expected private references")
		check(not lab.is_processing_unhandled_input(),"No controls without a source")
		print("MISSING SOURCE errors=",errors)
		quit(errors)
		return
	check(lab.grass_ready and lab.counts==[1103,240,531,332],"Verified mill and turf")
	check(lab.ground.mesh is PlaneMesh and lab.ground.position==lab.mill.position,"Flat ground")
	check(not lab.mill.has_node("Yard/Bank") and lab.mill.has_node("Yard/GrainBins"),"Level yard")
	var floor_mat:StandardMaterial3D=lab.ground.material_override
	check(floor_mat.albedo_texture.get_size()==Vector2.ONE*16*lab.PATCH and floor_mat.texture_repeat,"Grass patch")
	check(is_equal_approx(lab.ground.mesh.size.x/floor_mat.uv1_scale.x/lab.PATCH,lab.mill.scale.x),"Grass block scale")
	check(lab.atlas.get_size()==Vector2(128,128),"Private atlas")
	check(lab.lighting.key.available() and lab.lighting.fill.available() and lab.lighting.direction.available(),"Capture tracks")
	if DisplayServer.get_name()!="headless":check(lab.lighting.active,"Mobile profile")
	scrub_test()
	await process_frame
	var initial:Transform3D=lab.camera.global_transform
	var positions:=[Vector3(0,6.5,3.3),Vector3(0,1.,1.6),Vector3(0,6.,1.7),Vector3(0,6.5,3.3)]
	for i in 4:
		lab.command("part"+str(i))
		for j in 3:check(lab.mill.parts[j].visible==(i==0 or i==j+1),"Isolated mesh")
		var target:Vector2=lab.camera.unproject_position(lab.mill.to_global(positions[i]))
		lab.pick(target)
		check(not lab.sample.is_empty() and lab.sample.index==(2 if i==0 else i-1),"Pick part "+str(i))
		if lab.sample.is_empty():continue
		var uv:Vector2=lab.sample.pixel
		check(Rect2(0,0,128,128).has_point(uv) and lab.sample.density>0.,"UV address")
		press(KEY_A)
		check(lab.material.get_shader_parameter("highlight"),"Highlight related texels")
		press(KEY_ESCAPE)
		check(not lab.match_tile and lab.sample.is_empty(),"Clear pick")
	press(KEY_R)
	var keys:=[]
	for j in 4:
		press(KEY_T)
		press(KEY_L)
		check(lab.mode==(j+1)%4 and lab.lighting.phase==(j+2)%4,"Phase and display mode")
		keys.append(lab.lighting.sun.light_energy)
		check(initial.is_equal_approx(lab.camera.global_transform),"Stable comparison framing")
		await process_frame
	check(keys.max()>keys.min(),"Sun response")
	press(KEY_G)
	check(not lab.ground.visible and not lab.mill.get_node("Yard").visible,"Studio background")
	press(KEY_P)
	for i in 10:await process_frame
	check(not is_equal_approx(lab.mill.fan.rotation.z,lab.Mill.PHOTO_ANGLE),"Rotor movement")
	lab.pick(lab.camera.unproject_position(lab.mill.fan.to_global(Vector3(.25,2.1,.27))))
	check(lab.mill.paused and lab.sample.index==2,"Moving rotor inspection")
	press(KEY_R)
	check(lab.part==0 and lab.outdoors and lab.mill.paused and lab.sample.is_empty(),"Restore scene")
	print("ARCHITECTURE TEST errors=",errors," energy=",keys)
	quit(errors)
