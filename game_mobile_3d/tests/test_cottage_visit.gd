extends SceneTree
## Run with --headless --fixed-fps 60 on the private Architecture Lab workstation.
var lab
var home
var failures:=0

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	if not ok:
		push_error(msg)
		failures+=1

func drive(action:String,axis:int,goal:float)->void:
	var player:CharacterBody3D=home.player
	var sign_move:=signf(goal-player.position[axis])
	Input.action_press(action)
	for i in 360:
		await physics_frame
		if i==10 and player.current_speed>.01:check(lab.frame_budget()==lab.active_fps,"Moving Jade")
		if (goal-player.position[axis])*sign_move<.08:break
	Input.action_release(action)
	for i in 12:await physics_frame
	print(action," ",goal," reached ",player.position)
	check(absf(player.position[axis]-goal)<.29 and player.is_on_floor(),"Blocked at "+str(player.position))

func run()->void:
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	for i in 5:await process_frame
	var interp:=physics_interpolation
	var jitter:=Engine.physics_jitter_fix
	lab.command("home")
	home=lab.home
	if not home:quit(1);return
	check(home.studies.keys()==[3] and home.model_sets.keys()==[1],"Load only the default home")
	check(home.installs.size()==29 and home.models.size()==22,"Furnishing count")
	check(home.house.mat.get_shader_parameter("occlude")==true,"Joinery volume")
	lab.command("plan")
	check(not home.house.roof.visible,"Plan")
	lab.command("walk")
	for i in 20:await physics_frame
	if not home.walking:quit(1);return
	check(home.house.roof.visible and home.jade.visible,"Spawn at path")
	check(lab.frame_budget()==30,"Resting Jade keeps animated budget")
	check(home.profile==3 and home.house.profile==2,"Chunky Plus framing by default")
	check(is_equal_approx(home.house.mat.get_shader_parameter("grain_size"),1.22),"C grain scale")
	var default_models:Dictionary=home.models
	for index in [0,1,2,3]:
		if index==2:lab.toggle_fps()
		check(lab.frame_budget()==30,"Resting Jade stays capped across modes")
		lab.command("stop0")
		var pinned:Vector3=home.player.position
		var key:=InputEventKey.new()
		key.keycode=KEY_F1+index
		key.pressed=true
		lab._unhandled_input(key)
		check(home.profile==index and home.player.position==pinned,"In-place style switch")
		check(home.house.profile==mini(index,2),"Frame variant")
		for id in default_models:
			check((home.models[id].mesh==default_models[id].mesh)==(index in [1,3]),"Default uses B furniture "+id)
		check(home.installs.size()==29 and home.models.size()==22,"All pieces")
		for model in home.models.values():
			check(model.material_override.get_shader_parameter("has_joinery")==true,"Detail bake")
		for cached in home.studies:
			var shell=home.studies[cached][0]
			check(shell.world.visible==(cached==index) and shell.world.get_node("Solids").collision_layer==int(cached==index),"Only one solid shell")
		for i in 10:await physics_frame
		await drive("move_forward",2,-2.55)
		await drive("move_backward",2,.49)
		await drive("move_left",0,-2.98)
		await drive("move_forward",2,-2.10)
		await drive("move_backward",2,.49)
		await drive("move_right",0,4.48)
		await drive("move_forward",2,-2.3)
		await drive("move_backward",2,.49)
		await drive("move_left",0,0.)
		await drive("move_backward",2,11.)
		await drive("move_forward",2,3.38)
		await drive("move_right",0,1.75)
		await drive("move_forward",2,1.02)
		for i in 8:
			lab.command("stop"+str(i))
			for j in 18:await physics_frame
			check(home.player.is_on_floor() and home.jade.visible and home.distance>1.7,"Stop "+str(i))
	lab.command("eyes")
	await process_frame
	await process_frame
	check(not home.jade.visible,"First person")
	lab.panel.clock.value=1320
	lab.command("lamps")
	lab.command("finish")
	lab.command("scale0")
	check(home.first_person and not home.lamps_on and not home.show_finish,"Retain viewing settings")
	check(home.minutes==1320 and not home.house.lights[0].visible and not home.house.mat.get_shader_parameter("finish_on"),"Night switches")
	lab.command("back")
	check(lab.camera.current and lab.mill.visible and physics_interpolation==interp and is_equal_approx(jitter,Engine.physics_jitter_fix),"Restore viewer")
	lab.show_set(lab.furniture.HEARTH)
	lab.isolate(4)
	lab.command("home")
	check(lab.home.profile==3,"Return to approved preset on entry")
	lab.command("stop4")
	for i in 8:await physics_frame
	check(lab.home.walking and lab.home.stop==4,"Spawn straight into study")
	lab.command("back")
	check(lab.furniture.solo==4 and lab.furniture.pieces[4].visible and lab.camera.current,"Restore furniture")
	print("ORCHARD failures=",failures)
	quit(1 if failures else 0)
