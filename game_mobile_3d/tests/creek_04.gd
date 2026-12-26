extends "res://tests/creek_03.gd"
func run():
	await setup()
	await wait_frames(6)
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
