extends "res://tests/creek_105.gd"

# Tests projections of display meshes, not deliberately coarse physics boxes.
func run():
	var args=OS.get_cmdline_user_args()
	base_dir=args[0]
	mode=args[1]
	out=base_dir+"/"+mode
	DirAccess.make_dir_recursive_absolute(out)
	process_frame.connect(keep_budget)
	lab=load("res://scenes/dev/architecture/ArchitectureLab.tscn").instantiate()
	lab.set_meta("review_dir",out+"/local")
	root.add_child(lab)
	current_scene=lab
	u=lab.workbench
	u.sticky=false
	u.nav.go("house2")
	s=lab.street
	await wait_frames(20)
	lab.set_process(false)
	Engine.max_fps=120
	if not u.inspector:await press(KEY_I)
	panel=u.inspector
	panel.hide()
	var cat=panel.catalog
	var notes=cat.data.reviews.duplicate(true)
	var results={}
	for r in cat.items.values():
		var probes=[]
		match r.id:
			"creek.bowl":probes=[[-.18,1.39,.997,.14]]
			"creek.sink":probes=[[-4.4,-8.758,1.055,.244]]
			"creek.kitchen":probes=[[.226,.047,.944,.2]]
			"creek.tub":probes=[[0.,0.,.61,.5]]
			"creek.vanity":probes=[[0.,.06,.92,.13]]
			"creek.squeegee":probes=[[-.144,.0,.968,.29]]
			"creek.bin":probes=[[-.64,.03,1.356,1.2]]
			"creek.trough":probes=[[.05,.066,.514,.10]]
			"creek.stocktank":probes=[[0.,0.,.732,.165]]
			"creek.waterbutt":probes=[[0.,0.,1.014,.13]]
			"creek.plate","creek.mug":
				for bin in r.bins.values():
					if bin[2] not in [7,21]:continue
					var local=r.frame.affine_inverse()*r.b.batch_nodes[bin[4]].multimesh.get_instance_transform(bin[0])
					var tip=local*Vector3(0,.5,0)
					probes.append([tip.x,tip.z,tip.y,local.basis.y.length()*.48])
				check(probes.size()==1,r.uid+" dish")
			"creek.folders":check(cat.stats(r).triangles==12,"stack")
			"creek.rug":check(cat.stats(r).triangles==2,"flat rug")
		for row in probes:
			var y=height_at(r,Vector3(row[0]+.003,row[2]+.015,row[1]-.002))
			var depth=row[2]-y
			check(depth>=row[3] and depth<2.,r.uid+" depth "+str(depth))
			results[r.uid]=depth
	write_data("wells",results)
	print("WELLS ",results.size())
	var v=panel.view
	var reports={}
	for uid in ["house0/creek.rug/lounge","house6/creek.aid_kits/front","alder/creek.microwave/staff","house1/creek.line/yard","house0/creek.radio/workbench","finch/creek.checkout/store","alder/creek.sink/staff","house10/creek.feed/0"]:
		var r=cat.items[uid]
		v.solo=true
		v.mode=0
		v.select(r)
		v.tilt=.22 if r.id=="creek.rug" else .44
		v.factor=.76
		v.orbit()
		v.cam.h_offset=0.
		await wait_frames(5)
		var pivot=v.cam.global_transform
		var previous
		var delta_l=[]
		for j in 25:
			v.cam.global_transform=pivot.translated_local(Vector3((j-12)*.25*v.cam.size/root.size.y,0,0))
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			if j in [0,12,24]:im.save_webp(out+"/"+r.id+str(j)+".webp",true,.94)
			im.resize(192,108,Image.INTERPOLATE_LANCZOS)
			if previous:
				var score=0.
				for y in 108:
					for x in 192:
						score+=absf(previous.get_pixel(x,y).get_luminance()-im.get_pixel(x,y).get_luminance())
				delta_l.append(score*255./(192*108))
			previous=im
		reports[r.id]=delta_l
	write_data("pan",reports)
	check(notes==cat.data.reviews,"reviews")
	panel.leave()
	await wait_frames(3)
	print("VERIFY ",fail)
	quit(int(fail))

func height_at(r,origin):
	var top=-INF
	var inv=r.frame.affine_inverse()
	for span in r.bins.values():
		var mm=r.b.batch_nodes[span[4]].multimesh
		var faces=mm.mesh.get_faces()
		for i in range(span[0],span[1]):
			var tr=inv*mm.get_instance_transform(i)
			for k in range(0,faces.size(),3):
				var hit=Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,tr*faces[k],tr*faces[k+1],tr*faces[k+2])
				if hit!=null:top=maxf(top,hit.y)
	return top
