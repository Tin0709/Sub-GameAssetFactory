extends "res://tests/creek_105.gd"
## CP10.6. Use an external directory, private review store and native ArchitectureLab.
## Sample command: --script res://tests/creek_106.gd -- DIR before survey --creek --rural --baseline
var sites={}
var unit_shapes={}
var meta={}
var table={}
var files=[]
var installed:=false
var story:=false
var previous_set=""
var last_time=-1
var last_state=-1

func run():
	if DisplayServer.get_name()=="headless":
		push_error("The mesh survey and capture require a rendering driver.")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	base_dir=args[0]
	mode=args[1]
	out=base_dir.path_join(mode)
	DirAccess.make_dir_recursive_absolute(out)
	if "--baseline" in args and not ProjectSettings.load_resource_pack(base_dir.path_join("CP105-before.zip")):
		quit(1)
		return
	process_frame.connect(keep_budget)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out.path_join("isolated"))
	root.add_child(lab)
	current_scene=lab
	lab.foreground=true
	lab.active_fps=120
	Engine.max_fps=120
	OS.low_processor_usage_mode=false
	u=lab.workbench
	u.sticky=false
	u.nav.go("house2")
	s=lab.street
	lab.set_process(false)
	lab.get_node("Interface").hide()
	if not s.plan.country or not s.player:
		push_error("Expected Sycamore Fork with Jade and the rural extension")
		quit(2)
		return
	s.set_lens(1)
	s.command("fresh")
	lab.lighting.set_minutes(720)
	s.lighting()
	var catalog=load("res://scenes/dev/architecture/furniture_catalog.gd").new()
	catalog.setup(u.nav,s)
	sites=catalog.buildings.duplicate()
	sites["gear"]=s.plan.country.gear
	sites["street"]=s.plan
	sites["valley"]=s.plan.country
	await wait_frames(10)
	if args[2]=="survey":
		installed="--installed" in args
		story="--outbreak" in args
		if installed:
			s.command("aged" if story else "fresh")
			await wait_frames(8)
		if not survey106(catalog):
			quit(1)
			return
	else:
		var path=base_dir.path_join(args[2]+".json")
		var jobs=JSON.parse_string(FileAccess.get_file_as_string(path))
		var log=FileAccess.open(out.path_join(args[2]+".jsonl"),FileAccess.WRITE)
		for job in jobs:
			if "--resume" in args and FileAccess.file_exists(out.path_join(job.key+".webp")):continue
			await expose(job)
			log.store_line(JSON.stringify([job.key,array_of(s.view.global_transform),s.view.projection,s.view.size,s.view.fov,s.covered,lab.lighting.minutes,s.plan.market.aged]))
			if files.size()%20==0:
				log.flush()
				print("FRAME ",files.size()," ",job.key)
		log.close()
	print("CP106 ",mode," ",args[2]," ",files.size()," failures=",fail)
	quit(int(fail))

func vec(v):
	return [v.x,v.y,v.z]
func array_of(t):
	return vec(t.origin)+vec(t.basis.x)+vec(t.basis.y)+vec(t.basis.z)

func remember(id,mesh):
	if unit_shapes.has(id):return
	var arrays=mesh.surface_get_arrays(0)
	var data=[]
	var tex=arrays[Mesh.ARRAY_TEX_UV]
	for j in arrays[Mesh.ARRAY_VERTEX].size():
		var uv=tex[j] if tex!=null else Vector2.ZERO
		data.append(vec(arrays[Mesh.ARRAY_VERTEX][j])+[uv.x,uv.y])
	unit_shapes[id]=[data,Array(arrays[Mesh.ARRAY_INDEX]) if arrays[Mesh.ARRAY_INDEX]!=null else range(data.size())]

func collision_data(node):
	var result=[]
	for c in node.get_children():
		if not c is CollisionShape3D:continue
		var t=c.transform
		if c.shape is BoxShape3D:
			t.basis=t.basis.scaled_local(c.shape.size)
			result.append([c.disabled,array_of(t)])
		else:result.append([c.disabled,array_of(t),c.shape.get_class()])
	return result

func survey106(cat):
	var hit=[]
	for c in s.player.find_children("*","CollisionShape3D",true,false):
		var form=c.shape
		hit.append([str(c.get_path()),c.disabled,array_of(c.transform),form.get_class(),form.get("radius"),form.get("height"),str(form.get("size"))])
	var ids={}
	var glass={}
	var props={}
	for uid in cat.ordered:
		var r=cat.items[uid]
		for span in r.bins.values():
			for j in range(span[0],span[1]):ids[str(r.place,span[4],":",j)]=uid
		for g in r.glass:glass[g]=uid
		props[uid]=[r.title,r.variant,r.room,r.floor,array_of(r.frame),vec(r.center),r.first,r.last,r.source,r.parts]
	for k in sites:
		var b=sites[k]
		var entries=[]
		var site={"name":str(b.name),"world":array_of(b.global_transform),"parts":entries,"rooms":[],"shots":[]}
		meta[k]=site
		if k in ["street","valley"]:
			var sector_list=[s.plan] if k=="street" else [b.props,b.wear]
			for sector in sector_list:
				if installed and k=="valley" and sector==b.wear and not story:continue
				for n in sector.get_children():
					if n is MultiMeshInstance3D:
						var mm=n.multimesh
						var group="street" if k=="street" else ("valley" if sector==b.props else "overgrown")
						if n in sector.roofs:group="roofs"
						for j in mm.instance_count:entries.append([group,0,"",0,0,0]+array_of(n.transform*mm.get_instance_transform(j))+[mm.get_instance_color(j).to_html(false)])
				site[str("hits",sector_list.find(sector))]=collision_data(sector.solid)
			continue
		site.hits0=collision_data(b.solid)
		site.emitters=[]
		for e in b.emitters:site.emitters.append([vec(e[0]),e[1],e[2],e[3],e[4]])
		if k.begins_with("house"):
			site.shots=b.shots
			site.stops=b.stops
			site.size=[b.width,b.depth]
			for r in b.rooms:
				site.rooms.append([r[2],r[1]+1,r[0].position.x,r[0].position.y,r[0].size.x,r[0].size.y])
		for bucket in b.batch_nodes:
			var mm=b.batch_nodes[bucket].multimesh
			var layer=bucket.get_slice("/",0)
			if installed:
				if story and (layer in ["fresh","reserve","ready"] or (k=="house10" and layer=="crown")):continue
				if not story and layer in ["story","wear","greenery"]:continue
			var shape_id=int(bucket.get_slice(",",1))
			remember(shape_id,b.chamfer if shape_id==1 else mm.mesh)
			for j in mm.instance_count:
				var t=mm.get_instance_transform(j)
				if installed and b.layers.has(layer):t=b.layers[layer].transform*t
				var ink=mm.get_instance_custom_data(j)
				var uid=ids.get(str(k,bucket,":",j),"")
				entries.append([layer,shape_id,uid,ink.r,ink.g,ink.a]+array_of(t)+[mm.get_instance_color(j).to_html(false)])
		for node in b.find_children("*","MeshInstance3D",true,false):
			if node.mesh is BoxMesh:
				var t=b.global_transform.affine_inverse()*node.global_transform
				t.basis=t.basis.scaled_local(node.mesh.size)
				entries.append(["glass",0,glass.get(node,""),0,-1,0]+array_of(t)+["glass"])
		if installed:
			# Residential panes are grouped after construction. The front/back
			# transforms in these groups already include the original mesh size.
			for group in b.find_children("*","MultiMeshInstance3D",true,false):
				if group in b.batch_nodes.values() or group.material_override!=b.glass_mat or not b.glass_mat:continue
				var local=b.global_transform.affine_inverse()*group.global_transform
				for j in group.multimesh.instance_count:
					var t=local*group.multimesh.get_instance_transform(j)
					entries.append(["glass",0,"",0,-1,0]+array_of(t)+["glass"])
		print("SURVEY ",k," ",entries.size()," shapes ",site.hits0.size())
	write_data("world",{"buildings":s.plan.buildings,"sites":meta,"meshes":unit_shapes,"items":props,"jade":hit,"speeds":[s.player.walk_speed,s.player.run_speed]})

	return true

func expose(job):
	var b=sites[job.site]
	var p=job.p
	var t=Vector3(p[0],p[1],p[2])
	var kind=job.kind
	var state=int(job.state)
	var hour=int(job.time)
	var stamp=str(job.site,"/",job.floor,"/",kind,"/",state,"/",hour)
	if last_state!=state:
		s.command("aged" if state else "fresh")
		last_state=state
	if last_time!=hour:
		lab.lighting.set_minutes(hour)
		last_time=hour
	var game=kind=="play" or kind=="walkeye"
	s.residential=int(job.site.substr(5)) if job.site.begins_with("house") else -1
	s.at_finch=job.site=="finch"
	s.review.pair=false
	s.wide_area=false
	s.inspect_lower=job.floor==1
	s.covered=kind not in ["plan","cut"]
	for roof in s.plan.roofs:roof.visible=s.covered
	s.lens=3 if game else (2 if kind=="eye" else 1)
	s.eyes=kind=="walkeye"
	s.view.h_offset=0.
	s.target=b.to_global(t)
	s.orbit=b.global_rotation.y+deg_to_rad(job.yaw)
	s.pitch=deg_to_rad(job.pitch)
	s.zoom=job.span/(68. if s.eyes else 57. if kind=="eye" else 14.5 if game else 28.)
	s.actor.visible=kind=="play"
	if game:
		s.player._reset_map_actor_at(s.target+Vector3.UP*.012,PI+s.orbit)
		s.cam_y=s.target.y
		if not s.eyes:s.target.y+=.85
	s.frame_view()
	s.lighting()
	s.update_cover()
	if stamp!=previous_set or game:
		await wait_frames(36)
		previous_set=stamp
	else:await wait_frames(3)
	s.update_cover()
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	if kind not in ["plan","joint"]:im.resize(960,540,Image.INTERPOLATE_LANCZOS)
	check(im.save_webp(out.path_join(job.key+".webp"),false,.93)==OK,job.key)
	files.append(job.key)
