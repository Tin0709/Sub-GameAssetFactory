extends "res://tests/creek_03.gd"
func run():
	await setup()
	await wait_frames(6)
	if mode=="walk":
		await journey()
		lab.command("back")
		quit(int(fail))
		return
	for h in s.plan.homes:
		if mode=="C" and h.style!=2:continue
		m=h
		lab.lighting.set_minutes(930)
		wide(211,26,16.8,Vector3(0,1.31,1.4))
		await capture(m.name+"-day")
		if mode=="block":continue
		s.command("roof")
		await wait_frames(33)
		wide(177,80,15.2,Vector3(.48,0,0))
		await capture(m.name+"-plan")
		if h.style==2:
			s.inspect_lower=true
			s.update_cover()
			h.set_process(true)
			await wait_frames(35)
			print("LEVEL ",h.low,h.storey.hidden,h.storey.amount,s.covered,h.layers.up.get_child(0).cast_shadow,s.inspect_lower,h.upper.get_shader_parameter("upper_fade"))
			await capture(m.name+"-ground")
			s.inspect_lower=false
		s.command("roof")
		await wait_frames(33)
		for i in m.shots.size():
			var a=m.shots[i]
			await street_eye(m.name+str(i),Vector3(a[1],a[2],a[3]),Vector3(a[4],a[5],a[6]),69.)
		board(m.name+"-sheet")
	lab.command("back")
	quit(int(fail))

func capture(label:String):
	s.update_cover()
	await capture_viewport(label)

func journey():
	lab.get_node("Interface").show()
	await click_ui("block")
	await capture("district")
	for i in 3:
		await click_ui("house"+str(i))
		m=s.home()
		await click_ui("tab1")
		for j in 8:
			await click_ui("visit"+str(j))
			await wait_frames(34)
			var v=m.to_local(s.player.position)
			var p=m.stops[j]
			print("GO ",m.name,j," ",v," ",s.location)
			check(Vector2(v.x-p[1],v.z-p[2]).length()<.107 and abs(v.y-(p[3] if p.size()>3 else 0.))<.109,"spawn "+m.name+str(j))
			await capture(m.name+"go"+str(j))
		board(m.name+"walk")
	await click_ui("visit4")
	await wait_frames(36)
	await capture("before")
	Input.action_press("move_forward")
	for i in 122:
		await physics_frame
		if i%12==0:print("CLIMB ",i," ",m.to_local(s.player.position)," ",s.location)
	Input.action_release("move_forward")
	await wait_frames(33)
	await capture("after")
	check(s.player.position.y>3.1,"stairs")
	Input.action_press("move_backward")
	for i in 131:await physics_frame
	Input.action_release("move_backward")
	await wait_frames(33)
	print("DESCEND ",m.to_local(s.player.position))
	check(s.player.position.y<.15,"descend")
	await capture("down")
	board("stairs")
