extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/test_wilderness.gd
var lab
var bad:=false
func _initialize()->void:
	call_deferred("run")

func check(ok:bool,msg:String)->void:
	if not ok:
		bad=true
		push_error(msg+" at "+str(lab.player.position))

func wait_frames(frames:int)->void:
	for i in frames:await physics_frame

func check_joinery()->void:
	var house=lab.cottage
	check(house.finish==1 and house.surfaces.size()==8,"Atlas default on all cottage batches")
	check(house.atlas_material.get_shader_parameter("atlas")==lab.mill.surface.get_shader_parameter("atlas"),"Shared texture")
	var regions:Dictionary={}
	var mapped:=0.
	var regular:=0.
	var invalid:=0
	var diagonal:=0
	for batch in house.surfaces:
		var arrays:Array=batch.mesh.surface_get_arrays(0)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
		var tile:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		for i in range(0,v.size(),3):
			if tile[i]==house.PLAIN:continue
			var ab:=v[i+1]-v[i]
			var ac:=v[i+2]-v[i]
			var size:=ab.cross(ac).length()*.5
			if size<.000001:continue
			var area:=absf((uv[i+1]-uv[i]).cross(uv[i+2]-uv[i]))*.5
			if area<=0. or tile[i]!=tile[i+1] or tile[i]!=tile[i+2]:invalid+=1
			regions[tile[i]]=true
			mapped+=size
			if absf(area*house.BLOCK*house.BLOCK/size-1.)<.01:regular+=size
			if tile[i]==house.TIMBER:
				for j in 3:
					var start:=i+j
					var end:=i+(j+1)%3
					var edge:Vector3=(v[start]-v[end]).abs()
					if edge.y>.25 and edge.x>.25 and absf(uv[start].x-uv[end].x)<.001:diagonal+=1
	print("COTTAGE UV regions=",regions.size()," m2=",mapped," regular=",regular," degenerate=",invalid," diagonal=",diagonal)
	check(invalid==0 and regions.size()==6 and regular>mapped*.93 and diagonal>0,"Local UV coverage and scale")
	var event:=InputEventKey.new()
	event.pressed=true
	event.keycode=KEY_C
	lab._unhandled_input(event)
	var pos:Vector3=lab.camera.position
	for mode in [0,1,2,3,1]:
		event.keycode=KEY_U if mode==0 or house.finish==0 else KEY_I
		lab._unhandled_input(event)
		check(house.finish==mode and lab.camera.position==pos,"Stable comparison camera")
		check(lab.sample_panel.visible==(mode>1),"UV inspector visibility")
		for batch in house.surfaces:check(batch.material_override==(house.mat if mode==0 else house.atlas_material),"Cottage material toggle")

func run()->void:
	lab=load("res://scenes/dev/wilderness/WildernessLab.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await wait_frames(34)
	var p=lab.player
	check(lab.jade and lab.jade.visible,"Jade")
	check(lab.cover.live.size()==25 and lab.cover._field!=null,"Grass")
	var cards:=0
	for cell in lab.cover.live.values():
		for patch in cell.get_children():cards+=patch.multimesh.instance_count
	check(cards>2000,"Forest patches")
	print("FOREST patches=",cards)
	check(lab.cover.shrubs.size()==3,"PlainsA1 cluster")
	for shrub in lab.cover.shrubs:
		var mm:MultiMesh=shrub.multimesh
		var mat:ShaderMaterial=mm.mesh.surface_get_material(0)
		check(mat.get_meta("plains_shrub",false) and mat in lab.cover._plants,"Plains shader shares the wind and contact field")
		check(mat.get_shader_parameter("interaction_field")==lab.cover._field.texture,"Live vegetation texture")
		if DisplayServer.get_name()!="headless":
			var bounds:AABB=mm.get_instance_transform(0)*mm.mesh.get_aabb()
			check(absf(bounds.size.y-2.*lab.Pasture.BLOCK)<.001 and absf(bounds.position.y)<.035,"Bush root and two-block canopy")
	lab.reset_view(10)
	await wait_frames(16)
	check(lab.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"Bush comparison")
	var bush_start:Vector3=p.position
	Input.action_press("move_forward")
	await wait_frames(78)
	Input.action_release("move_forward")
	await wait_frames(8)
	check(p.position.distance_to(bush_start)>5. and p.is_on_floor(),"Walk through the foliage")
	check(lab.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"Return to third person")
	print("BUSH PASS ",bush_start," -> ",p.position)
	check(lab.mill!=null,"Local PlainsA1 windmill")
	if lab.mill:
		check_joinery()
		var mill=lab.mill
		lab.reset_view(11)
		await wait_frames(16)
		check(lab.mill_view and lab.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"Mill photo orbit")
		check(mill.paused and is_equal_approx(mill.fan.rotation.z,mill.PHOTO_ANGLE),"Stable reference angle")
		check(mill.parts.size()==3 and mill.surface.get_shader_parameter("atlas").get_size()==Vector2(128,128),"Three pieces and Plains building atlas")
		var tower:AABB=mill.get_node("Top").global_transform*mill.get_node("Top").get_aabb()
		check(absf(tower.end.y-8.5*lab.Pasture.BLOCK)<.001,"Mill ridge height")
		var ray:=PhysicsRayQueryParameters3D.create(mill.to_global(Vector3(-1.8,1.,3.)),mill.to_global(Vector3(-1.8,1.,0.)))
		check(not lab.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(),"Solid windmill post")
		var event:=InputEventKey.new()
		event.pressed=true
		event.keycode=KEY_T
		for j in [1,2,0]:
			lab._unhandled_input(event)
			check(mill.mode==j and mill.surface.get_shader_parameter("raw")== (j==1),"Texture inspection")
			for part in mill.parts:check(part.material_override==(mill.clay if j==2 else mill.surface),"Material on "+part.name)
		event.keycode=KEY_P
		lab._unhandled_input(event)
		await wait_frames(18)
		check(not mill.paused and mill.fan.rotation.z<mill.PHOTO_ANGLE,"Rotor turning")
		lab.reset_view(12)
		await wait_frames(14)
		check(lab.camera.projection==Camera3D.PROJECTION_PERSPECTIVE and lab.distance>5.,"Mill yard")
		print("MILL ridge=",tower.end.y," arm=",lab.distance)
	check(lab.red!=null and lab.doors.assemblies.size()==4,"Red Summer House")
	var table:=lab.red.find_child("*crafting_table*",true,false) as MeshInstance3D
	var block:Vector3=(table.global_transform*table.get_aabb()).size
	print("Crafting table ",block," JadeBody in blocks ",1.68/block.y)
	check(block.is_equal_approx(Vector3.ONE*(1.68/1.875)),"Standing visual scale on all axes")
	check(lab.red.to_global(Vector3(-5.5,0.,3.)).is_equal_approx(Vector3(30.,0.,0.)),"Fixed ridge centre")
	var gate:Vector3=lab.red.to_global(Vector3(11.5,0.,13.5))
	check(lab.town.track(gate.x,gate.z+.5)<.05,"Path reaches the native gate")
	var first_arm:=Vector3.ZERO
	for j in lab.VIEWS.size():
		lab.reset_view(j)
		await wait_frames(17)
		check(p.is_on_floor() and lab.distance>2.9,"View "+str(j))
		check(Vector2(p.position.x,p.position.z).distance_to(Vector2(lab.VIEWS[j][0].x,lab.VIEWS[j][0].z))<.05,"Clear spawn "+str(j))
		if j==4:first_arm=lab.camera.position-p.position
		if j==5:check(first_arm.distance_to(lab.camera.position-p.position)<.005,"Matched comparison cameras")
	lab.reset_view(6)
	await wait_frames(16)
	var closed:=PhysicsRayQueryParameters3D.create(lab.red.to_global(Vector3(1.,1.,4.)),lab.red.to_global(Vector3(1.,1.,2.)),1,[p.get_rid()])
	check(not lab.get_world_3d().direct_space_state.intersect_ray(closed).is_empty(),"Scaled closed door blocks entry")
	lab.toggle_doors()
	await wait_frames(22)
	check(lab.get_world_3d().direct_space_state.intersect_ray(closed).is_empty(),"Open door clears the scaled entrance")
	Input.action_press("move_forward")
	await wait_frames(40)
	Input.action_release("move_forward")
	check(lab.red.to_local(p.position).z<2.35 and p.is_on_floor(),"Walk inside through the original doors")
	for slow in [false,true]:
		lab.reset_view(4)
		await wait_frames(15)
		if slow:Input.action_press("sprint")
		Input.action_press("move_forward")
		await wait_frames(24)
		var mark:Vector3=p.position
		var phase:=0.
		for tick in 60:
			await physics_frame
			# Sum both 120 Hz animation samples in each physics tick.
			phase+=p._gait_cycles_this_tick
		Input.action_release("move_forward")
		Input.action_release("sprint")
		var travel:=mark.distance_to(p.position)
		print("GAIT slow=",slow," m/s=",travel," cycles=",phase)
		check(absf(travel-(1.55 if slow else 4.8))<.04,"Wilderness speed")
		check(absf(phase*p.hybrid_motion.period(1.,float(not slow))-travel)<.04,"Stride clock")
	lab.reset_view(0)
	await wait_frames(20)
	var start:Vector3=p.position
	Input.action_press("move_forward")
	await wait_frames(37)
	Input.action_release("move_forward")
	await wait_frames(22)
	print("RUN ",start," -> ",p.position)
	check(p.position.x>start.x+.75 and p.position.z<start.z-1.3,"Camera relative movement")
	var eye:float=lab.camera.position.y
	var apex:float=p.position.y
	var swing:=0.
	Input.action_press("jump")
	for j in 64:
		if j==3:Input.action_release("jump")
		await physics_frame
		apex=maxf(apex,p.position.y)
		swing=maxf(swing,absf(lab.camera.position.y-eye))
	print("JUMP ",apex," camera ",swing)
	check(apex>.54 and swing<.32,"Level horizon")
	p.scripted_input=true
	p._reset_map_actor_at(Vector3(14,.15,1.36),-PI*.5)
	lab.yaw=PI*.5
	lab.pitch=.05
	await wait_frames(18)
	for i in 145:
		p.requested_direction=Vector2(-1,-.33) if p.position.z>.07 else Vector2.LEFT
		p.requested_run=true
		await physics_frame
	p.requested_direction=Vector2.ZERO
	await wait_frames(22)
	print("PORCH ",p.position," camera ",lab.camera.position)
	check(p.is_on_floor() and p.position.y>1.55 and p.position.x<6.9 and p.position.x>5.5,"Walk up steps")
	lab.yaw=-PI*.5
	await wait_frames(6)
	print("ARM ",lab.distance)
	check(lab.camera.position.x>5.57 and lab.distance<1.32,"Camera obstruction")
	lab.yaw=PI*.5
	for i in 112:
		p.requested_direction=Vector2.RIGHT
		await physics_frame
	p.requested_direction=Vector2.ZERO
	await wait_frames(22)
	print("RETURN ",p.position)
	check(p.position.x>11.6 and p.is_on_floor(),"Leave porch")
	print("COTTAGE_TEST ",not bad)
	quit(int(bad))
