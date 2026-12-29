extends SceneTree
## Recreate five strips per 50 m cell without instantiating near geometry.
func _initialize():
	run.call_deferred()

func run():
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var v=current_scene.valley
	var flora=v.flora
	if flora.damp_wood and v.cover_profile:
		var batch=Node3D.new()
		var expected=v.cover_profile.deadfall_shadows or "timber_shadow" in OS.get_cmdline_user_args()
		var errors=0
		for id in [13,16,17]:
			flora.plant(batch,{id:[Transform3D.IDENTITY]})
			var casts=batch.get_child(-1).cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if casts!=(expected and id in [13,16]):errors+=1
		batch.free()
		if errors:
			push_error("Deadfall shadow mismatch")
			quit(1)
			return
	var count=0
	var stumps=0
	var clipped=0
	var tilted=0
	var z_runs=0
	var occupied={}
	var shared=0
	var foot_vertices=0
	var touched=0
	var soles={}
	var used={}
	var shapes={}
	var spots={}
	for kind in [13,16]:
		# These are the actual vertex positions, not the bounding box.
		var floor_points=PackedVector3Array()
		for p in flora.herbs[kind].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y<=.075:floor_points.append(p)
		assert(not floor_points.is_empty())
		soles[kind]=floor_points
		for mesh in flora.fallen.get(kind,[]):
			var geo=mesh.surface_get_arrays(0)
			var feet=PackedVector3Array()
			for pt in geo[Mesh.ARRAY_VERTEX]:
				if pt.y<=.075:feet.append(pt)
			if feet!=floor_points:clipped+=1
			if mesh.surface_get_material(0)!=flora.herbs[kind].surface_get_material(0):clipped+=1
			if geo[Mesh.ARRAY_INDEX].size()>900:clipped+=1
	for cell in flora.stands:
		if v.mode!="World":continue
		var seeds=[{},0,0]
		for i in 5:flora.seed_strip(cell,seeds)
		for id in [13,16]:
			for t in seeds[0].get(id,[]):
				if id==13:
					count+=1
					if absf(t.basis.x.z)>.7:z_runs+=1
				else:stumps+=1
				var p=t.origin
				var patch=flora.fruiting(id,p)
				var name=Vector2i(id,patch)
				used[name]=used.get(name,0)+1
				if not spots.has(name) or (p.distance_squared_to(Vector3(-211,34,-420))<spots[name].distance_squared_to(Vector3(-211,34,-420))):spots[name]=p
				var batch=Vector3i(cell.x,id,cell.y)
				if shapes.get(batch,patch)!=patch:clipped+=1
				shapes[batch]=patch
				for q in ([-1.,0.,1.] if id==13 else [0.]):
					var loc=t*Vector3(q,0.,0.)
					var address=v.index(loc.x,loc.z)
					if occupied.has(address):shared+=1
					occupied[address]=true
				var clash=false
				var high=false
				for q in ([.0,.63,1.22,-.63,-1.22] if id==13 else [0.]):
					for r in [-.225,.225]:
						var pt=t*Vector3(q,0.,r)
						var idx=v.index(pt.x,pt.z)
						if v.land[3*idx+2]==255 or v.land[3*idx]!=1:clash=true
						if not is_equal_approx(v.top[idx],p.y):high=true
				for local in soles[id]:
					var q=t*local
					foot_vertices+=1
					var ix=v.index(q.x,q.z)
					if v.land[3*ix+2]==255 or v.land[3*ix]!=1 or not is_equal_approx(v.top[ix],p.y):touched+=1
				if clash:clipped+=1
				if high:tilted+=1
	print("Bracket count ",used," nearest ",spots)
	if not flora.fallen.is_empty() and used.size()!=5:clipped+=1
	print("DEADFALL logs ",count," north-south ",z_runs," stumps ",stumps," off-shelf ",tilted," occupied ",clipped," shared wood slots ",shared)
	print("Foot geometry ",foot_vertices," off support ",touched)
	quit(1 if tilted+clipped+shared+touched or z_runs==0 or stumps==0 else 0)
