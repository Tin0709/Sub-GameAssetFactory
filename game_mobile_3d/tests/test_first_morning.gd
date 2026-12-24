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
	var actor=lab.player
	var terrain=lab.land
	actor.scripted_input=true
	actor.requested_run=true
	var t:=0.
	var max_error:=0.
	for i in 4200:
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
	var ok:bool=t>195. and max_error<.52 and lab.cover.live.size()<=25
	print("First Morning | reached ",t," | maximum height deviation ",max_error," | cover cells ",lab.cover.live.size())
	quit(0 if ok else 1)
