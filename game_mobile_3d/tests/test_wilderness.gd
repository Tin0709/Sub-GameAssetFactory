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
	for j in 4:
		lab.reset_view(j)
		await wait_frames(17)
		check(p.is_on_floor() and lab.distance>3.5,"View "+str(j))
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
	for i in 98:
		p.requested_direction=Vector2(1,.235)
		await physics_frame
	p.requested_direction=Vector2.ZERO
	await wait_frames(22)
	print("RETURN ",p.position)
	check(p.position.x>11.6 and p.is_on_floor(),"Leave porch")
	print("COTTAGE_TEST ",not bad)
	quit(int(bad))
