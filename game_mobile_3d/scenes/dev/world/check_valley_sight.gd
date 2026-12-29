extends SceneTree
## Validate cluster upper corners from the whole reuse box, independently
## of the fast interval calculation. Also exercise the map and lens reset.
func _initialize():
	run.call_deferred()

func blocked(v,eye,goal):
	var path=goal-eye
	for axis in [0,2]:
		if absf(path[axis])<.01:continue
		var step=25*signi(int(path[axis]))
		if step==0:continue
		var start=floori(eye[axis]/25.)*25
		if step>0:start+=25
		for line in range(start,int(goal[axis]),step):
			var rate=(line-eye[axis])/path[axis]
			if rate<=0. or rate>=1.:continue
			var p=eye+path*rate
			var side=2-axis
			var low=INF
			var cell=floori(p[side]/5.)*5
			for j in range(cell-1,cell+6):
				for k in [line-1,line]:
					low=minf(low,v.ground(k,j) if axis==0 else v.ground(j,k))
			if low-.3>p.y:return true
	return false

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	w.manual=true
	var v=w.valley
	var test=w.terrain_sight
	if not test:
		print("SIGHT requires a rendering driver for MultiMesh bounds, run with --audio-driver Dummy and no --headless")
		quit(1)
		return
	var cam=w.camera
	var probes=0
	var checked=0
	var peak=0
	var costs=[]
	for eye in [Vector3(558.5,-.65,-106.),Vector3(551.,1.95,-86.),Vector3(553.6,9.86,437.8),Vector3(792.,9.,562.),Vector3(-46.,2.,-189.),Vector3(-640.,2.,-215.)]:
		cam.set_perspective(59.,.065,710.)
		cam.global_position=eye
		for i in 40:
			var start=Time.get_ticks_usec()
			test.update(cam)
			costs.append(Time.get_ticks_usec()-start)
			if test.cursor==test.groups.size():break
		for group in test.hidden:
			checked+=1
			for node in group.nodes:
				if node.layers!=0:
					quit(1)
					return
			# Sample the upper corners of every fifth hidden cluster.
			if checked%5!=1:continue
			for dx in [-1,1]:
				for dz in [-1,1]:
					var origin=eye+Vector3(dx*test.BUFFER,.35,dz*test.BUFFER)
					for x in [group.box.position.x,group.box.end.x]:
						for z in [group.box.position.z,group.box.end.z]:
							var goal=Vector3(x,group.box.end.y,z)
							probes+=1
							if not blocked(v,origin,goal):
								print("SIGHT leak ",origin," to ",goal)
								quit(1)
								return
		peak=maxi(peak,test.hidden.size())
		cam.set_orthogonal(1600.,.2,1200.)
		test.update(cam)
		for group in test.groups:
			for node in group.nodes:
				if node.layers!=1:
					print("SIGHT stale mask ",node)
					quit(1)
					return
	costs.sort()
	# Hold a view, pan without translation, then cross a tile at Ctrl
	# speed and jump to the atlas. No stale masks or partial rechecks.
	cam.set_perspective(59.,.065,710.)
	cam.global_position=Vector3(558.5,-.65,-106.)
	for j in 24:test.update(cam)
	var masked=test.hidden.size()
	cam.rotate_y(PI)
	test.update(cam)
	if masked==0 or test.hidden.size()!=masked:
		quit(1)
		return
	for j in 160:
		cam.global_position.x+=.467
		test.update(cam)
		if j>3 and not test.hidden.is_empty():
			print("SIGHT fast camera mask ",j)
			quit(1)
			return
	cam.set_orthogonal(1600.,.2,1200.)
	test.update(cam)
	print("SIGHT groups ",test.groups.size()," culled ",checked," peak ",peak," rays ",probes," p95/max us ",costs[int(.95*costs.size())]," ",costs.back())
	quit(0 if probes>=16 else 1)
