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
	for node in v.backdrop.get_children():
		assert(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if not node is MeshInstance3D:continue
		for vertex in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p=Vector2i(roundi(vertex.x),roundi(vertex.z))
			if not border.has(p):continue
			var err=absf(vertex.y-border[p])
			if err>.002:print("Backdrop seam ",p," ",vertex.y," expected ",border[p])
			worst=maxf(worst,err)
			found[p]=1
	print("Backdrop anchors ",found.size()," gap ",worst)
	return found.size()==1400 and worst<.002

func audit():
	var v=preload("valley.gd").new()
	root.add_child(v)
	v.setup("World")
	if v.backdrop:
		if not check_backdrop(v):
			quit(1)
			return
		v.backdrop.show()
	var poses=[Vector3(-899,0,-749),Vector3(1099,0,-749),Vector3(1099,0,749),Vector3(-899,0,749),
		Vector3(-201,0,-97),Vector3(-155,0,-105),Vector3(-105,0,-82),Vector3(-70,0,-122),Vector3(500,0,650),Vector3(614,16,405)]
	for i in range(-340,372,19):poses.append(Vector3(i,0,sin(i*.023)*96.))
	var checks=0
	for point in poses:
		v.refresh(point,true)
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
			if point.x==614:
				assert(v.near.has(Vector2i(550,400)) and v.near.has(Vector2i(600,400)))
				for vertex in v.rim_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					assert(vertex.x!=600. or vertex.z<425. or vertex.z>430.)
		await process_frame
	print("PASS ",checks," unique terrain covers including park, partial page, corners and moving origin")
	quit()
