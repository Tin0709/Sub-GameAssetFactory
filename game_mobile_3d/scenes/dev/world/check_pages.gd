extends SceneTree
func _initialize():
	audit.call_deferred()

func check_backdrop(v):
	var border={}
	var lo=v.offset
	var hi=lo+v.span
	for key in v.offsets:
		if key.x!=lo.x and key.y!=lo.y and key.x!=hi.x-50 and key.y!=hi.y-50:continue
		v.file.seek(v.offsets[key])
		for vertex in v.read().to_vector3_array():
			var p=Vector2i(roundi(vertex.x),roundi(vertex.z))
			if p.x in [lo.x,hi.x] or p.y in [lo.y,hi.y]:border[p]=vertex.y
	var found={}
	var worst=0.
	var sections=0
	for node in v.backdrop.get_children():
		if node==v.backdrop.border or node==v.backdrop.grasses:continue
		assert(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if not node is MeshInstance3D:continue
		var arrays=node.mesh.surface_get_arrays(0)
		var points=arrays[Mesh.ARRAY_VERTEX]
		var uv=arrays[Mesh.ARRAY_TEX_UV]
		var bank=arrays[Mesh.ARRAY_TEX_UV2]
		var indices=arrays[Mesh.ARRAY_INDEX]
		if v.backdrop.ground_material.get_shader_parameter("printed") and "sloped_banks" not in OS.get_cmdline_user_args():
			for i in range(0,indices.size(),3):
				var id=indices[i]
				var west=fposmod(uv[id].y,4.)<1.5
				var width=6.5 if west else 6.
				var wet=false
				var dry=false
				for j in 3:
					var edge=absf(bank[indices[i+j]].x)
					if edge<width-.004:wet=true
					if edge>width+.004:dry=true
				if not wet:continue
				assert(not dry)
				sections+=1
				for j in 3:
					var water=points[indices[i+j]]
					assert(absf(water.y-(-1.55 if west else -4.05))<.051)
		for i in points.size():
			var vertex=points[i]
			if uv[i].y>3.5:
				assert(v.backdrop.lip)
				assert(int(round(uv[i].y))/4<=v.backdrop.lip.slots.size())
				vertex.y=arrays[Mesh.ARRAY_CUSTOM0][i]
			var p=Vector2i(roundi(vertex.x),roundi(vertex.z))
			if not border.has(p):continue
			var err=absf(vertex.y-border[p])
			if err>.002:print("Backdrop seam ",p," ",vertex.y," expected ",border[p])
			worst=maxf(worst,err)
			found[p]=1
	print("Backdrop anchors ",found.size()," gap ",worst," wet faces ",sections)
	return found.size()==1400 and worst<.002

func check_outflow(strip):
	var roots=0
	for node in strip.grasses.get_children():
		var mm=node.multimesh
		# The dummy renderer keeps counts, but returns identity matrices.
		roots+=mm.instance_count
		if DisplayServer.get_name()=="headless":continue
		for i in mm.instance_count:
			var p=mm.get_instance_transform(i).origin
			var west=p.x< -900.
			var d=-900.-p.x if west else p.z-750.
			assert(d>.2 and d<24.)
			var b=0 if d<6. else 1 if d<18. else 2
			var u=inverse_lerp(strip.BANDS[b],strip.BANDS[b+1],d)
			var bend=lerpf(strip.brook_turn(strip.BANDS[b]),strip.brook_turn(strip.BANDS[b+1]),u)
			var reach=(6.5 if west else 6.)-absf((p.z+258.5 if west else p.x-828.)-bend)
			assert(reach>.1 and reach<1.4)
			var pool=-1.55 if west else -4.05
			assert(p.y<pool and p.y>pool-.46)
			if mm.use_custom_data:
				assert(absf(mm.get_instance_custom_data(i).r+p.y-pool)<.002)
	print("Outflow counts " if DisplayServer.get_name()=="headless" else "Outflow roots ",roots)
	assert(roots>50 and strip.grasses.get_child_count()==4)

func check_fringe(v):
	var strip=v.backdrop
	# Thin clearings diminish away from the plot, wide fields stay open.
	var stripe=PackedFloat32Array()
	stripe.resize(27)
	stripe[13]=1.
	var prev=1.
	for d in [0.,6.,18.,39.,72.,112.]:
		var value=strip.clearing_ink(stripe,13,d)
		assert(value>0. and value<=prev)
		if d==0.:assert(value==1.)
		prev=value
	assert(prev<.11)
	stripe.fill(1.)
	for i in [0,13,26]:
		assert(is_equal_approx(strip.clearing_ink(stripe,i,23.),1.))
	if strip.grasses and "plain_banks" not in OS.get_cmdline_user_args():check_outflow(strip)
	if strip.lip:
		print("Treads merged ",strip.lip.saved)
		print("Lip trees ",strip.lip.rooted," unmatched ",strip.lip.unmatched," deepest adjustment ",strip.lip.worst)
		assert(strip.lip.unmatched==0)
	var limits=Rect2(Vector2(v.offset),Vector2(v.span))
	var roots={}
	for key in strip.fringe:
		assert(not v.sizes.has(key))
		for kind in strip.fringe[key]:
			for transform in strip.fringe[key][kind]:
				var p=Vector2(transform.origin.x,transform.origin.z)
				assert(not limits.has_point(p))
				assert(Vector2i((p/50.).floor())*50==key)
				assert(not roots.has(p))
				roots[p]=kind<2
	print("Border tiles ",strip.fringe.size()," detailed roots ",roots.size())
	if "paper_edge" in OS.get_cmdline_user_args():assert(roots.is_empty())
	elif "empty_folds" not in OS.get_cmdline_user_args():assert(roots.size()>1000)
	if DisplayServer.get_name()=="headless":return
	for node in strip.get_children():
		if not node is MultiMeshInstance3D:continue
		var data=node.multimesh.buffer
		assert(data.size()==node.multimesh.instance_count*16)
		for j in range(0,data.size(),16):
			var marker=roundi(data[j+15]*10.)
			if marker not in [0,2]:continue
			var p=Vector2(data[j+3],data[j+11])
			assert(roots.has(p) and roots[p]==(marker==0))
			roots.erase(p)
	assert(roots.is_empty())

func audit():
	var v=preload("valley.gd").new()
	root.add_child(v)
	v.setup("World")
	if v.backdrop:
		if not check_backdrop(v):
			quit(1)
			return
		check_fringe(v)
		v.backdrop.show()
	var poses=[Vector3(-899,0,-749),Vector3(1099,0,-749),Vector3(1099,0,749),Vector3(-899,0,749),
		Vector3(-201,0,-97),Vector3(-155,0,-105),Vector3(-105,0,-82),Vector3(-70,0,-122),Vector3(500,0,650),Vector3(614,16,405)]
	for i in range(-340,372,19):poses.append(Vector3(i,0,sin(i*.023)*96.))
	var fitted={}
	poses.append_array([Vector3(-894,0,-258),Vector3(828,0,744)])
	var checks=0
	for point in poses:
		v.refresh(point,true)
		if v.backdrop:
			var strip=v.backdrop
			if strip.lip:
				assert(strip.lip.slots.size()==136 and not strip.lip.dirty)
				for key in strip.lip.slots:
					assert((strip.lip.raster.get_pixel(strip.lip.slots[key],0).r>.5)==v.near.has(key))
			assert(strip.border.get_child_count()==strip.loaded.size())
			for key in strip.fringe:
				var d=Vector2(point.x,point.z).distance_to(Vector2(key)+Vector2(25,25))
				if d<346.:assert(strip.loaded.has(key))
				if d>380.:assert(not strip.loaded.has(key))
				assert(not v.hits.has(key))
		for key in v.sizes:
			var detailed=v.near.has(key)
			var small=v.far.has(key) and v.far[key].visible
			var wide=v.owners.has(key) and v.pages[v.owners[key]].visible
			assert(int(detailed)+int(small)+int(wide)==1)
			assert(detailed==v.hits.has(key))
			if detailed:assert(v.far.has(key) and not v.far[key].visible)
			checks+=1
		if not v.old_rims:
			var joins=0
			assert(v.near.size()==v.rim_data.size())
			for key in v.near:
				for direction in v.ACROSS:
					if (v.sizes.has(key+direction) or v.backdrop) and not v.near.has(key+direction):joins+=1
			assert(v.rim_node.mesh.surface_get_array_len(0)==joins*v.SIDE_VERTS)
			if v.backdrop and (point.x==-894 or point.x==828):
				for key in v.rim_data:
					for side in v.ACROSS.size():
						if v.sizes.has(key+v.ACROSS[side]):continue
						var edge=v.rim_data[key][side]
						for i in range(0,edge.size(),4):
							var site=Vector2i(roundi(edge[i].x),roundi(edge[i].z))
							if not v.backdrop.shore.has(site):continue
							var height=v.ground(site.x,site.y)
							for j in 2:
								var y=v.backdrop.shore[site][j]
								if v.backdrop.lip and v.kind(site.x,site.y)!=4:
									var p=edge[i+j]
									if (roundi(p.z) if edge[i].x==edge[i+1].x else roundi(p.x))%50:y=height
								if v.kind(site.x,site.y)==4:
									assert(absf(y-(-1.55 if point.x==-894 else -4.05))<.002)
								assert(absf(edge[i+j].y-maxf(y,height))<.002)
								assert(absf(edge[i+3-j].y-minf(y,height)+.018)<.002)
							fitted[site]=true
			if point.x==614:
				assert(v.near.has(Vector2i(550,400)) and v.near.has(Vector2i(600,400)))
				for vertex in v.rim_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					assert(vertex.x!=600. or vertex.z<425. or vertex.z>430.)
		await process_frame
	if v.backdrop and not v.old_rims:
		assert(fitted.size()==v.backdrop.shore.size())
		print("Waterline joins ",fitted.size())
	print("PASS ",checks," unique terrain covers including park, partial page, corners and moving origin")
	quit()
