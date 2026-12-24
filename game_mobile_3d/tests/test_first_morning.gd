extends SceneTree
## Local integration check. Requires the same private research files as the lab.
## Run with --headless --audio-driver Dummy --fixed-fps 60 --script res://tests/test_first_morning.gd

func _initialize()->void:
	verify.call_deferred()

func verify()->void:
	var lab:=preload("res://scenes/dev/first_morning/FirstMorning.tscn").instantiate()
	root.add_child(lab)
	current_scene=lab
	await physics_frame
	if not lab.ready_to_walk or lab.cover._meshes.size()<14 or lab.forest.count<3000:
		push_error("Missing player, grove or ground cover")
		quit(1)
		return
	if not _check_clock(lab):
		push_error("Daylight / time control regression")
		quit(1)
		return
	var actor=lab.player
	var terrain=lab.land
	actor.scripted_input=true
	if not await _steps(lab):
		push_error("Stride, unsupported fall or jump regression")
		quit(1)
		return
	lab.travel(0)
	actor.requested_direction=Vector2.ZERO
	actor.requested_run=true
	for i in 24:await physics_frame
	var airborne:=0
	var t:=0.
	var max_error:=0.
	for i in 4200:
		if actor._jump_stage in ["JumpTakeoff","JumpAirborne","JumpLanding"]:airborne+=1
		var p:Vector3=actor.position
		# Walk around the fire first. Advance targets using the live capsule,
		# never by writing its position, teleporting over risers or jumping.
		var goal:Vector3=terrain.point(terrain.trail(t),-t) if t>0. else Vector3(1.62,0.,1.55)
		var heading:=Vector2(goal.x-p.x,goal.z-p.z)
		if heading.length()<.42:t+=.5
		actor.requested_direction=heading.normalized()
		max_error=maxf(max_error,absf(p.y-terrain.height(p.x/terrain.B,p.z/terrain.B)))
		if t>195.:break
		await physics_frame
	var ok:bool=airborne==0 and t>195. and max_error<.52 and lab.cover.live.size()<=25
	# Return from the flower field. Near 234.5 the capsule meets two
	# different risers at a corner. Near 221.5 the descents are contiguous.
	lab.travel(3)
	actor.requested_direction=Vector2.ZERO
	actor.requested_run=true
	for i in 24:await physics_frame
	var back:float=lab.STOPS[3]
	for i in 4600:
		var next:Vector3=terrain.point(terrain.trail(back),-back)
		var delta:Vector3=next-actor.position
		var dir:=Vector2(delta.x,delta.z)
		if dir.length()<.42:back-=.5
		if back<3.:break
		actor.requested_direction=dir.normalized()
		await physics_frame
		if actor._jump_stage in ["JumpTakeoff","JumpAirborne","JumpLanding"]:airborne+=1
	ok=ok and back<3. and airborne==0 and lab.cover.live.size()<=25
	print("First Morning | reached ",t," | back to ",back," | unwanted jump frames ",airborne," | maximum height deviation ",max_error," | cover cells ",lab.cover.live.size())
	quit(0 if ok else 1)

func _check_clock(lab)->bool:
	var clock=lab.clock
	if lab.cycle.minutes!=435 or not clock.visible:return false
	var start:Vector3=lab.player.position
	var trees:int=lab.forest.get_child_count()
	clock.slider.value=0
	var midnight:Basis=lab.sun.basis
	var midnight_color:Color=lab.env.fog_light_color
	for minute in range(0,1441,15):
		clock.slider.value=minute
		if lab.cycle.minutes!=minute or not lab.sun.basis.is_finite():return false
		if lab.sun.basis.z.y<=0. or not is_finite(lab.sun.light_energy):return false
		if not lab.camp.shafts.get_shader_parameter("sunlight").is_equal_approx(lab.sun.basis.z):return false
	if not midnight.is_equal_approx(lab.sun.basis) or not midnight_color.is_equal_approx(lab.env.fog_light_color):return false
	clock.select(1)
	var noon:float=lab.sun.light_energy
	clock.select(3)
	if lab.camp.beams.visible or lab.sun.light_energy>=noon:return false
	clock.select(0)
	return lab.camp.beams.visible and lab.player.position==start and trees==lab.forest.get_child_count()

func _steps(lab)->bool:
	var actor=lab.player
	var deck:=StaticBody3D.new()
	lab.add_child(deck)
	deck.add_to_group(&"morning_ground")
	var levels:=[0.,.224,.448,.896,1.35]
	for i in levels.size():
		var h:float=levels[i]
		var slab:=CollisionShape3D.new()
		slab.shape=BoxShape3D.new()
		slab.shape.size=Vector3(120.,2.,14.) if i==0 else Vector3(10.,2.+h,6.)
		slab.position=Vector3(12.*i,24.+h*.5,0. if i==0 else -3.)
		deck.add_child(slab)
	for run in [false,true]:
		for i in levels.size():
			for down in [false,true]:
				if (i==0 and down) or (i==4 and not down):continue
				var h:float=levels[i]
				var z:=1.65 if run else .91
				actor._reset_map_actor_at(Vector3(i*12.,25.03+(h if down else 0.),-z if down else z),PI)
				actor.requested_direction=Vector2.ZERO
				for j in 25:await physics_frame
				actor.requested_run=run
				actor.requested_direction=Vector2(0.,1. if down else -1.)
				var flight:=false
				var landed:=false
				var peak:=0.
				var last:float=actor.position.y
				for tick in 76:
					actor.requested_jump=i==0 and tick==12
					await physics_frame
					flight=flight or actor._jump_stage=="JumpAirborne"
					landed=landed or actor._jump_stage=="JumpLanding"
					peak=maxf(peak,actor.position.y-25.)
					if i in [1,2,3] and absf(last-actor.position.y)>.116:return false
					last=actor.position.y
				if i==0 and absf(peak-1.015)>.045:return false
				if flight!=(i==0 or i==4) or landed!=flight:return false
				if absf(last-25.-(0. if down else h))>.025 or actor.position.z*z*(1. if down else -1.)<=0.:return false
	deck.queue_free()
	return true
