extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	for j in 6:await physics_frame
	var plan=current_scene.street.plan
	var poles=plan.pole_positions
	var spans=plan.utility.spans
	var seen={poles.keys()[0]:true}
	var fault=0
	var clearance=INF
	for u in poles:
		var y=current_scene.valley.ground(u.x,u.y)
		if absf(y)>.2:
			print("BASE ",u,y)
			fault+=1
	var probe=PhysicsRayQueryParameters3D.new()
	probe.collision_mask=1
	var space=plan.get_world_3d().direct_space_state
	for pair in spans:
		var a=pair[0]
		var b=pair[1]
		var across=Vector2.DOWN if absf(a.x-b.x)>absf(a.y-b.y) else Vector2.RIGHT
		var sag=minf(.96,a.distance_to(b)*.024)
		for k in [-1,0,1]:
			var prev=Vector3.ZERO
			for j in 7:
				var t=j/6.
				var u=a.lerp(b,t)+across*k*.98
				var y=5.72 if k==0 else 8.32-.36*across.x
				y-=sag*4*t*(1.-t)*(.69 if k==0 else 1.)
				clearance=minf(clearance,y-current_scene.valley.ground(u.x,u.y))
				var v=Vector3(u.x,y,u.y)
				if j:
					var n=(v-prev).normalized()
					probe.from=prev+n*.3 if j==1 else prev
					probe.to=v-n*.3 if j==6 else v
					var result=space.intersect_ray(probe)
					if result:
						print("HIT ",a,b,k,result.position,result.collider.get_parent().name)
						fault+=1
				prev=v
	for _step in poles.size():
		var old=seen.size()
		for pair in spans:
			if seen.has(pair[0]) or seen.has(pair[1]):
				seen[pair[0]]=true
				seen[pair[1]]=true
		if seen.size()==old:break
	print("WIRES ",seen.size(),"/",poles.size()," spans ",spans.size()," min clearance ",clearance," conflicts ",fault)
	quit(0 if fault==0 and seen.size()==poles.size() and clearance>4.4 else 1)
