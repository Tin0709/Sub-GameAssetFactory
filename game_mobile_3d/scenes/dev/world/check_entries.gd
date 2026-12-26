extends SceneTree
## Walk the approach and return via the same front door using real physics.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var player=w.street.player
	var failures=0
	var runs=0
	for phase in 2:
		if phase:w.cycle_state()
		for row in w.street.plan.yards:
			var b=row[2]
			var start=b.to_global(Vector3(b.entrance,0,11.5))
			w.teleport(start.x,start.z)
			for i in 16:await physics_frame
			var forward=b.global_basis.z
			var positions=[]
			player.scripted_input=true
			player.requested_run=true
			for direction in [-1,1]:
				player.requested_direction=Vector2(forward.x,forward.z)*direction
				for i in 145:
					await physics_frame
					var z=b.to_local(player.position).z
					if (direction<0 and z<b.depth-1.) or (direction>0 and z>11.):break
				player.requested_direction=Vector2.ZERO
				for i in 6:await physics_frame
				positions.append(b.to_local(player.position))
			player.scripted_input=false
			runs+=1
			if positions[0].z>b.depth-.76 or positions[1].z<10.8 or not player.is_on_floor():
				print("BLOCKED ",phase," ",b.address," depth ",b.depth," ",positions)
				failures+=1
	print("ENTRY CHECK ",runs," failures ",failures)
	quit(1 if failures else 0)
