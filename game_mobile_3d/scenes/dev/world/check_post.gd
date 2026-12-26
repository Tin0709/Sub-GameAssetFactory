extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var b=w.street.plan.yards.back()[2]
	var player=w.street.player
	w.set_hour(1260)
	var route=[Vector2(0,10.5),Vector2(0,3.25),Vector2(2.5,2.88),Vector2(-3.8,2.91),Vector2(-.32,2.86),Vector2(-.32,-1.58),Vector2(-3.45,-1.58),Vector2(-3.45,-7.82)]
	for phase in 2:
		if phase:w.cycle_state()
		var start=b.to_global(Vector3(route[0].x,0.,route[0].y))
		w.teleport(start.x,start.z)
		for i in 12:await physics_frame
		player.scripted_input=true
		player.requested_run=true
		for v in route:
			var dest=b.to_global(Vector3(v.x,0,v.y))
			var arrived=false
			for step in 205:
				var diff=dest-player.position
				var d=Vector2(diff.x,diff.z)
				if d.length()<.16:
					arrived=true
					break
				player.requested_direction=d.normalized()
				await physics_frame
			if not arrived:
				print("POST BLOCKED ",phase," ",v," from ",b.to_local(player.position))
				quit(1)
				return
			player.requested_direction=Vector2.ZERO
			for i in 6:await physics_frame
			if absf(v.y)<4. and (b.cut==false or b.aged!=(phase==1)):
				print("POST visibility mismatch ",phase," at ",v)
				quit(1)
				return
		player.scripted_input=false
		print("POST WALK ",phase," ",route.size()," points")
		route.reverse()
	quit()
