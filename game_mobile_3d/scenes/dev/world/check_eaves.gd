extends SceneTree
## Project Jade's rendered skin, including the hair meshes selected by the gait.
var meshes={}
func _initialize():
	run.call_deferred()

func vertices(node,anchor):
	var rig=node.get_node(node.skeleton)
	var skin=node.skin
	var positions=PackedVector3Array()
	if not meshes.has(node.mesh):
		var streams=[]
		for surface in node.mesh.get_surface_count():
			var a=node.mesh.surface_get_arrays(surface)
			streams.append([a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_BONES],a[Mesh.ARRAY_WEIGHTS]])
		meshes[node.mesh]=streams
	var transforms=[]
	for b in skin.get_bind_count():
		var bone=skin.get_bind_bone(b)
		if bone<0:bone=rig.find_bone(skin.get_bind_name(b))
		assert(bone>=0)
		var pose=rig.global_transform*rig.get_bone_global_pose(bone)*skin.get_bind_pose(b)
		pose.origin-=anchor
		transforms.append(pose)
	for stream in meshes[node.mesh]:
		var coords=stream[0]
		var indices=stream[1]
		var weights=stream[2]
		var count=weights.size()/coords.size()
		for i in coords.size():
			var point=Vector3.ZERO
			for j in count:
				var k=i*count+j
				if weights[k]>.00001:point+=(transforms[indices[k]]*coords[i])*weights[k]
			positions.append(point)
	return positions

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w=current_scene
	var p=w.street.player
	w.set_camera(0)
	if "traverse" in OS.get_cmdline_user_args():
		await traverse(w,p)
		return
	w.teleport(-27.5,62.)
	for i in 22:await process_frame
	p.scripted_input=true
	var dense="dense" in OS.get_cmdline_user_args()
	var counts=0
	var peak_height=0.
	var missed=0
	var worst=0.
	for kind in ["idle","walk","run","jump"]:
		p.requested_direction=Vector2.ZERO if kind=="idle" else Vector2.RIGHT
		p.requested_run=kind in ["run","jump"]
		var report={}
		var lost=0
		for i in 55:
			p.requested_jump=kind=="jump" and i<3
			await process_frame
			peak_height=maxf(peak_height,p.position.y)
			if not dense and i%5!=1:continue
			for node in w.street.actor.meshes:
				var positions=vertices(node,w.street.target)
				var key=str(node.name)
				var peak=report.get(key,Vector3.ZERO)
				for slope in [.23,.46,.66,.92,1.28,1.54]:
					var top=.11+1.65*cos(slope)
					for dir in 12:
						var angle=TAU*dir/12.
						var eye=(Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,-slope)).inverse()
						for v in Transform3D(eye,Vector3.ZERO)*positions:
							var q=Vector2(v.x,v.y-clampf(v.y,.0,top))
							q.y*=lerpf(1.067,1.18,smoothstep(.04,.6,cos(slope))) if q.y<0. else 1.14
							if q.length()>.822:
								missed+=1
								lost+=1
								if q.length()>worst:
									worst=q.length()
									if "detail" in OS.get_cmdline_user_args():print("SLIP ",kind," ",i," ",key," pitch ",slope," yaw ",angle," tip ",v," ",q)
							peak.x=maxf(peak.x,q.length())
							peak.y=maxf(peak.y,absf(v.x))
							peak.z=maxf(peak.z,v.y-top)
						counts+=positions.size()
				report[key]=peak
		print("SIGHT ",kind," ",lost," ",report)
	print("SIGHT samples ",counts," outside core ",missed," worst ",worst," jump ",peak_height)
	quit(int(counts==0 or missed>0 or peak_height<.68))

# Use a separate Mobile run at --fixed-fps 60 for actual roof transitions.
func traverse(w,p):
	var root_dir=OS.get_cmdline_user_args()[0]
	w.set_hour(1180)
	w.teleport(-27.5,62.)
	w.street.zoom=.56
	w.street.orbit=.43
	w.street.pitch=.66
	for i in 30:await RenderingServer.frame_post_draw
	p.scripted_input=true
	p.requested_run=true
	p.requested_direction=Vector2.RIGHT
	var first=p.position
	var peak=0.
	var saved=0
	for i in 181:
		p.requested_jump=i>=55 and i<59
		w.street.orbit=.43-i*.0048
		w.street.pitch=.66-.326*sin(PI*i/181.)
		await RenderingServer.frame_post_draw
		peak=maxf(p.position.y,peak)
		if i in [0,19,42,54,62,73,82,90,95,105,137,174]:
			var file=root_dir.path_join("cross-%04d.jpg"%i)
			var shot=preload("review_color.gd").capture(root)
			if shot.save_jpg(file,.97)==OK:saved+=1
	var travel=p.position-first
	print("SIGHT samples ",saved," travel ",travel," peak ",peak)
	quit(int(saved!=12 or travel.x<7. or peak<.78))
