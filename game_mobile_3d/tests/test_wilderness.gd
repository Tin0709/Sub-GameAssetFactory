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
	check(lab.red!=null and lab.red.scale==Vector3.ONE and lab.doors.assemblies.size()==4,"Native Red Summer House")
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
	lab.toggle_doors()
	await wait_frames(22)
	Input.action_press("move_forward")
	await wait_frames(40)
	Input.action_release("move_forward")
	check(p.position.z<-.65 and p.is_on_floor(),"Walk inside through the original doors")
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
