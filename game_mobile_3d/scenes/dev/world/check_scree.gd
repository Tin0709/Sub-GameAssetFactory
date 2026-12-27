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
	var pixels:PackedByteArray=v.land.duplicate()
	var count=v.paint_shelves(pixels)
	var shelves:=0
	var edges:=0
	for idx in v.top.size():
		var at=3*idx
		if v.land[at]!=15:
			if v.land[at+1]!=pixels[at+1] or v.land[at+2]!=pixels[at+2]:errors+=1
			continue
		var x=idx%v.span.x+v.offset.x
		var z=idx/v.span.x+v.offset.y
		var y=v.ground(x,z)
		if absf(.5*(pixels[at+2]-128)-y)>.001:errors+=1
		var code=int(pixels[at+1])
		for dir in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var diff=v.ground(x+dir.x,z+dir.y)-y
			var digit=1 if diff>.31 else 2 if diff<-.31 else 0
			if digit>0:edges+=1
			if code%3!=digit:errors+=1
			code/=3
		if absf(code*.1-float(v.land[at+1])*.23/255.)>.06:errors+=1
		shelves+=1
	if count!=shelves or edges==0:errors+=1
	print("STONE ",shelves," seams ",edges," errors ",errors)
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
	if v.flora.fit_ledge:
		var mesh=v.flora.variants[v.flora.OUTCROP].get_faces()
		var base:=PackedVector3Array()
		# All bottom triangles are a fan, sample rim and spokes separately.
		for i in range(0,mesh.size(),3):
			if maxf(mesh[i].y,maxf(mesh[i+1].y,mesh[i+2].y))>=-1.:continue
			for j in 2:
				var a=mesh[i]
				var b=mesh[i+j+1]
				for step in 32:base.append(a.lerp(b,float(step)/32.))
		var worst=0.
		var count_bad=0
		for key in v.flora.outcrops:
			for tr in v.flora.outcrops[key]:
				var gap=0.
				for point in base:
					var p=tr*point
					gap=maxf(gap,p.y-v.ground(p.x,p.z))
				if gap>.001:
					count_bad+=1
					if count_bad<=5:print("BED issue ",tr.origin," gap ",gap)
				worst=maxf(worst,gap)
		print("BED support probes ",base.size()*large," worst ",worst," lifted ",count_bad)
		if base.is_empty() or count_bad>0:errors+=1
	print("BEDS ",large," chips ",chips," talus ",fans," errors ",errors)
	quit(int(errors>0 or fans==0 or large==0))
