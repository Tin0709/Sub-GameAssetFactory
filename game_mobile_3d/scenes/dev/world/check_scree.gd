extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var v=current_scene.valley
	var large=0
	var chips=0
	var errors=0
	var fans=0
	for key in v.flora.outcrops:
		for ledge in v.flora.outcrops[key]:
			var p=ledge.origin
			if v.kind(p.x,p.z)!=15 or absf(v.ground(p.x,p.z)-p.y-.15)>.002:errors+=1
			for side in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
				var edge=p+side*2.
				if v.kind(edge.x,edge.z) not in [0,1,2,15]:errors+=1
			large+=1
		var state=[{},0,0]
		for step in 5:v.flora.seed_strip(key,state)
		for id in [12,15]:
			for t in state[0].get(id,[]):
				var p=t.origin
				if absf(p.y-v.ground(p.x,p.z))>.001:errors+=1
				if v.kind(p.x,p.z)<=2:fans+=1
				# Both intersecting chips share the same supporting column.
				var ext=.456*t.basis.get_scale().x
				for coord in [p.x,p.z]:
					if absf(fposmod(coord,1.)-.5)+ext>.5001:errors+=1
				chips+=1
	print("BEDS ",large," chips ",chips," talus ",fans," errors ",errors)
	quit(int(errors>0 or fans==0 or large==0))
