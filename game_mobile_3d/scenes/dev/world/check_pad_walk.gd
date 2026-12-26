extends SceneTree
## Entry from the Lab's own Jade preset, and runs across the former side wall.
const H=preload("homestead.gd")
func _initialize():
	check.call_deferred()

func check():
	change_scene_to_file("res://scenes/dev/architecture/ArchitectureLab.tscn")
	await scene_changed
	for i in 4:await process_frame
	var bench=current_scene.workbench
	bench.nav.directory="user://cp12_isolated_test/lot_inspector"
	bench.toggle("stage")
	bench.browse_homes()
	var failed=[]
	var walks=0
	for id in H.LOTS.keys()+H.CIVIC.keys():
		bench.navigate("cp12:"+id)
		await process_frame
		var street=current_scene.street
		var b=street.home()
		var jade=street.player
		street.set_lens(3)
		jade.scripted_input=true
		jade.requested_run=true
		for i in 5:await physics_frame
		var spawn=b.to_local(jade.position)
		var goal=Vector3(b.entrance,0,b.depth-1.)
		if abs(spawn.x-b.entrance)>.15 or not await reach(jade,b.to_global(goal)):
			failed.append([id,spawn,b.to_local(jade.position)])
		walks+=1
		if id in ["Park-S","Mill-Y","Six-W","Mill-G"]:
			var left=b.to_global(Vector3(14.,0,-1.))
			var back=b.to_global(Vector3(14.,0,-15.))
			jade._reset_map_actor_at(left+Vector3.UP*.04,0.)
			for i in 5:await physics_frame
			if not await reach(jade,back) or not await reach(jade,back+Vector3.RIGHT*18.):
				failed.append([id,"outside",jade.position])
			walks+=2
		jade.scripted_input=false
	print("LAB JADE ",walks," failures ",failed.size()," ",failed.slice(0,10))
	quit(int(not failed.is_empty()))

func reach(jade,where):
	jade.scripted_input=true
	jade.requested_run=true
	for i in 760:
		var delta=where-jade.position
		if Vector2(delta.x,delta.z).length()<.2:break
		jade.requested_direction=Vector2(delta.x,delta.z).normalized()
		await physics_frame
	jade.requested_direction=Vector2.ZERO
	for i in 6:await physics_frame
	return jade.is_on_floor() and where.distance_to(jade.position)<.5
