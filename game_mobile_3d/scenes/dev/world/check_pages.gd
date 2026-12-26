extends SceneTree
func _initialize():
	audit.call_deferred()

func audit():
	var v=preload("valley.gd").new()
	root.add_child(v)
	v.setup("World")
	var poses=[Vector3(-899,0,-749),Vector3(1099,0,-749),Vector3(1099,0,749),Vector3(-899,0,749),
		Vector3(-201,0,-97),Vector3(-155,0,-105),Vector3(-105,0,-82),Vector3(-70,0,-122),Vector3(500,0,650)]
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
		await process_frame
	print("PASS ",checks," unique terrain covers including park, partial page, corners and moving origin")
	quit()
