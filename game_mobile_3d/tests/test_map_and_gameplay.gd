extends SceneTree
## Local Godot check. Requires the private research bundle used by the scene.
## Run with --headless --fixed-fps 60 --script res://tests/test_map_and_gameplay.gd
const Layout = preload("res://scenes/dev/map_and_gameplay/layout.gd")
var app
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok, msg):
	if not ok:
		push_error(msg)
		failures+=1

func key(k):
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func run():
	app=load("res://scenes/dev/map_and_gameplay/MapAndGameplay.tscn").instantiate()
	root.add_child(app)
	current_scene=app
	for i in 6:await physics_frame
	if not app.loaded:quit(1);return
	var land=app.land
	var b:float=land.B
	var total:=0
	var transitions:=0
	var low:=100.
	var off_grid:=0
	var terraces:Dictionary={}
	for z in range(-land.HALF,land.HALF):
		for x in range(-land.HALF,land.east):
			var p:=Vector2(x+.5,z+.5)*b
			var d:float=land.outside(p)
			var h:float=land.height(x,z)
			var half_steps:=roundi(h/(b*.5))
			if not is_equal_approx(h,half_steps*b*.5):off_grid+=1
			if d>0. and d<land.CLIFF:terraces[half_steps]=true
			if d==0:
				check(is_zero_approx(h),"Uneven floor")
				total+=1
			if d<land.CLIFF:
				for n in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					if land.outside(p+n*b)>=land.CLIFF:
						low=minf(low,land.height(x+n.x,z+n.y)-h)
						transitions+=1
	print("Terrain columns ",land.width*land.N," off grid ",off_grid," terraces ",terraces.keys())
	check(off_grid==0,"Every terrain column must use half or whole blocks")
	check(terraces.size()==3 and terraces.has_all([1,2,3]),"Missing half-block terraces")
	print("Flat area ",total*b*b," m2, cliff edges ",transitions," min step ",low)
	check(total*b*b>13500 and total*b*b<14000,"Unexpected forest area")
	check(app.town==null and app.town_button==null and land.width==land.N,"Forest only by default")
	for pass_point in [Vector2(98,-5),Vector2(90,37)]:
		check(land.outside(pass_point)>=land.CLIFF,"Open town pass")
	key(KEY_P)
	check(app.player.position.length()<.1,"Town shortcut should be inactive")
	check(low>2.43 and transitions>450,"Ridge too low for the MechanicLab jump")
	var dist:=100.
	var min_floor:=100.
	var paths:=0
	var blocked:=0
	var space=app.player.get_world_3d().direct_space_state
	var exclude:Array[RID]=[app.player.get_rid()]
	for route in Layout.trails():
		for j in range(1,route.size()):
			var a:Vector2=route[j-1]
			var c:Vector2=route[j]
			var nsteps=ceili(a.distance_to(c)/.45)
			for k in nsteps:
				var p:=a.lerp(c,float(k)/nsteps)
				for q in app.forest.planted:
					dist=minf(dist,p.distance_to(q))
				var at:=Vector3(p.x,0.,p.y)
				var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.5,at+Vector3.DOWN,1,exclude))
				if hit.is_empty() or absf(hit.position.y)>.01:blocked+=1
				paths+=1
	for p in app.forest.planted:min_floor=minf(min_floor,p.length())
	print("Trail probes ",paths," failed ",blocked," shortest trunk distance ",dist," center ",min_floor)
	check(blocked==0 and dist>2. and min_floor>=16.,"Footpath or clearing blocked")
	check(app.forest.groups_used.size()==6 and app.forest.meshes.size()==5,"Missing trees")
	var cover=app.cover
	check(cover._meshes.size()==13 and cover._meshes.count(null)==0,"Missing grass fans or flowers")
	var spawn_tile=cover.live[Vector2i.ZERO]
	var tree:Vector2=app.forest.planted[0]
	var trunk:=Vector3(tree.x,1.,tree.y)
	var probe:=PhysicsRayQueryParameters3D.create(trunk+Vector3.LEFT*1.8,trunk,1,exclude)
	check(cover.visible and app.forest.visible and app.grass_button.is_visible_in_tree(),"Vegetation on by default")
	check(not space.intersect_ray(probe).is_empty(),"Tree trunk is solid")
	app.grass_button.pressed.emit()
	await physics_frame
	check(not cover.visible and not app.forest.visible,"Button hides all vegetation")
	check(space.intersect_ray(probe).is_empty(),"No invisible trunk collision")
	check(land.surface.get_shader_parameter("trees_visible")==false,"No residual tree shading")
	check(app.player.run_speed==7. and app.player.walk_speed==2.,"MechanicLab speeds")
	check(app.player.visual.scale.is_equal_approx(Vector3.ONE),"MechanicLab full-size Jade")
	check(is_equal_approx(app.camera.size,14.5),"MechanicLab starting zoom")
	var distance:float=app.ARM.length()+app.CANOPY_BACKOFF
	check(is_equal_approx(app.camera.near,-8.) and is_equal_approx(app.camera.far,72.),"WorldMap camera depth with ridge headroom")
	check(app.clock.visible and app.clock.slider.value==720,"Start at noon")
	key(KEY_T)
	check(not app.clock.visible and app.get_node("HUD").visible,"Hide clock only")
	key(KEY_T)
	key(KEY_H)
	check(not app.clock.visible and not app.get_node("HUD").visible,"Hide HUD")
	key(KEY_H)
	check(app.clock.visible,"Restore clock")
	for minute in [0,315,435,720,1020,1160,1320,1440]:
		app.clock.slider.value=minute
		check(is_equal_approx(app.showcase.hour,(minute%1440)/60.),"Clock sync %s"%minute)
		if not app.daylight.samples.is_empty():
			var row=app.daylight.samples[minute%1440]
			check(app.sun.basis.is_equal_approx(row[0][0]),"Sun direction %s"%minute)
			check(is_equal_approx(app.sun.shadow_opacity,row[0][3]) and is_equal_approx(app.sun.shadow_blur,row[0][4]),"Shadow profile %s"%minute)
			check(is_equal_approx(app.sun.directional_shadow_max_distance-distance,4.),"WorldMap shadow reach %s"%minute)
			check(is_equal_approx(app.env.ambient_light_energy,row[1][1]),"Sky %s"%minute)
	key(KEY_RIGHT)
	check(app.clock.slider.value==1,"Wrap midnight")
	app.clock.select(1)
	var start:Vector3=app.player.position
	Input.action_press("move_forward")
	var cycles:=0.
	for i in 40:
		await physics_frame
		if i>=10:cycles+=app.player._gait_cycles_this_tick
	Input.action_release("move_forward")
	var p0=app.player.position
	var travelled:=Vector2(p0.x-start.x,p0.z-start.z).length()
	check(absf(travelled-7.*40./60.)<.01,"Run distance at 60 Hz")
	check(absf(cycles-1.)<.04,"MechanicLab steady run cadence")
	print("Run ",travelled," m in 40 ticks, steady cadence ",cycles*2.," cycles/s")
	print("Move ",p0)
	check(p0.length()>1.8 and p0.x<0 and p0.z<0,"Forward")
	check(cover.center==Vector2i(-1,-1) and cover.live.size()==25,"Grass streaming boundary")
	check(cover.live[Vector2i.ZERO]==spawn_tile,"Overlapping grass tiles must be retained")
	var fans:=0
	var flowers:=0
	for tile in cover.live.values():
		for batch in tile.get_children():
			var i=cover._meshes.find(batch.multimesh.mesh)
			check(not batch.is_visible_in_tree(),"Hide grass and flowers on streamed tiles")
			if i>=cover.FIRST_FLOWER:flowers+=batch.multimesh.instance_count
			elif i>=3:fans+=batch.multimesh.instance_count
	print("Streamed carpet ",fans," flower clusters ",flowers)
	check(fans>5000 and flowers>100,"Sparse carpet near spawn")
	Input.action_press("jump")
	var peak=0.
	var apex_tick:=0
	var contact_tick:=0
	for i in 52:
		await physics_frame
		if i==4:Input.action_release("jump")
		if app.player.position.y>peak:
			peak=app.player.position.y
			apex_tick=i+1
		if contact_tick==0 and app.player.active_clip=="JumpLanding":contact_tick=i+1
	print("Jump ",peak," apex ",apex_tick," contact ",contact_tick," return ",app.player.position)
	check(absf(peak-2.428)<.02 and app.player.position.y<.06,"MechanicLab jump")
	check(apex_tick==14 and contact_tick==32,"MechanicLab flight at 60 Hz")
	key(KEY_B)
	await process_frame
	check(app.overview and not cover.visible and not app.forest.visible,"Overview keeps vegetation hidden")
	check(is_zero_approx(app.camera.position.x),"Overview centered on forest")
	check(app.camera.far>=380. and app.sun.directional_shadow_max_distance>=380.,"Wide shadow coverage")
	key(KEY_G)
	check(app.forest.visible and not cover.visible,"Overview shows trees without local cover tiles")
	key(KEY_G)
	key(KEY_TAB)
	await process_frame
	check(app.plan.visible and root.disable_3d and not app.clock.visible,"Tab")
	key(KEY_3)
	check(app.plan.tabs.size()==2 and app.plan.level==0,"Town tab absent")
	key(KEY_2)
	await process_frame
	check(app.plan.level==1,"Plan 2")
	key(KEY_TAB)
	key(KEY_R)
	for i in 3:await physics_frame
	check(not app.plan.visible and not root.disable_3d and not app.overview and app.player.position.length()<.1,"Reset")
	check(is_equal_approx(app.camera.far-app.camera.near,80.) and is_equal_approx(app.sun.directional_shadow_max_distance-distance,4.),"Restore Gameplay shadows")
	check(not cover.visible and not app.forest.visible and app.grass_button.is_visible_in_tree(),"Keep vegetation off after reset")
	key(KEY_G)
	await physics_frame
	check(cover.visible and app.forest.visible and land.surface.get_shader_parameter("trees_visible"),"G restores vegetation and shade")
	check(not space.intersect_ray(probe).is_empty(),"Tree collision restored")
	for tile in cover.live.values():
		for batch in tile.get_children():
			check(batch.is_visible_in_tree(),"Restore all streamed batches")
	# Push directly against the southern rim with a running jump.
	app._set_combat_audio(false)
	app.yaw=-atan2(12.,16.)
	var rim_spawn:=Vector3(0.,land.RIM_HEIGHT+.003,64.7)
	app.player._reset_map_actor_at(rim_spawn,0.)
	for i in 5:await physics_frame
	Input.action_press("move_backward")
	Input.action_press("jump")
	for i in 70:
		await physics_frame
		if i==5:Input.action_release("jump")
		var v=app.player.position
		check(land.outside(Vector2(v.x,v.z))<land.CLIFF,"Escaped the mountain barrier")
	Input.action_release("move_backward")
	print("Ridge stop ",app.player.position)
	check(cover.live.size()==25 and not cover.live.has(Vector2i.ZERO),"Remote tiles must unload")
	check(app.player.position.z>64.9 and absf(app.player.position.y-land.RIM_HEIGHT)<.01,"Did not reach foot of cliff")
	# The closed pass restores the original forest transect across all three terraces.
	app.player._reset_map_actor_at(Vector3(78.,.003,-10.4),0.)
	for i in 6:await physics_frame
	var false_falls:=0
	for action in ["move_right","move_left"]:
		Input.action_press(action)
		for i in 72:
			await physics_frame
			if app.player.active_clip.begins_with("Jump"):false_falls+=1
		Input.action_release(action)
		var expected:float=land.RIM_HEIGHT if action=="move_right" else 0.
		check(absf(app.player.position.y-expected)<.01,"Cross three half blocks "+action)
	check(false_falls==0,"Keep running across the terraces without a fall animation")
	app.queue_free()
	for i in 8:await physics_frame
	print("Checks failed ",failures)
	quit(1 if failures else 0)
