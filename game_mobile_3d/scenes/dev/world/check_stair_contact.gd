extends SceneTree
## Run with --fixed-fps 60 on Mobile. Sample published sole uniforms after draw.
func _initialize():run.call_deferred()

func run():
	var w=preload("World.tscn").instantiate()
	root.add_child(w)
	current_scene=w
	for i in 20:await process_frame
	w.set_camera(0)
	w.set_hour(720)
	var visited={}
	var errors=0
	for row in w.street.plan.yards:
		var b=row[2]
		if b.address not in ["Oak-4","Six-4","Ridge-7"]:continue
		visited[b.address]=true
		var home=b.to_global(Vector3(0.,0.,3.91))
		w.teleport(home.x,home.z)
		for i in 52:await process_frame
		var p=w.street.player
		p.scripted_input=true
		p.requested_run=true
		for direction in [-1.,1.]:
			p.requested_direction=Vector2(b.global_basis.z.x,b.global_basis.z.z)*direction
			var samples=0
			var missed=0
			var reached=false
			for i in 200:
				await RenderingServer.frame_post_draw
				var q=b.to_local(p.global_position)
				if q.z*direction>3.5:
					reached=absf(q.y-(3.2 if direction<0. else 0.))<.08
					break
				if absf(q.z)>2.6 or not p.is_on_floor():continue
				var f=w.look.soles.feet
				samples+=1
				if maxf(f[0].w,f[1].w)<.025:missed+=1
			p.requested_direction=Vector2.ZERO
			if samples<40 or missed>0 or not reached:errors+=1
			print("STAIR ",b.address," ",direction," grounded ",samples," missed ",missed," reached ",reached)
			if direction>0.:continue
			for i in 30:await process_frame
			var airborne=0
			for i in 75:
				p.requested_jump=i>=6 and i<10
				await RenderingServer.frame_post_draw
				var f=w.look.soles.feet
				if b.to_local(p.showcase_display_position()).y>3.7:
					airborne+=1
					if maxf(f[0].w,f[1].w)>0.:errors+=1
				if i==74 and minf(f[0].w,f[1].w)<.025:errors+=1
			if airborne==0:errors+=1
	if visited.size()!=3:errors+=1
	print("STAIR errors ",errors)
	quit(int(errors>0))
