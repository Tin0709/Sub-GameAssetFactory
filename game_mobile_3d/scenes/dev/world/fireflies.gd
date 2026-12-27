extends RefCounted
## A short window after sundown. Reuse the night mist's stable hollows
## without changing the number of fog volumes, lamps or shadow casters.
var quality=0
var nearby=false
var group:MultiMeshInstance3D
var mat:ShaderMaterial
var site=Vector2.INF
var loaded=-1
var flight=0.
var freeze=false

func create(parent):
	mat=ShaderMaterial.new()
	mat.shader=preload("fireflies.gdshader")
	var card=QuadMesh.new()
	card.size=Vector2(2.,2.)
	card.material=mat
	var swarm=MultiMesh.new()
	swarm.transform_format=MultiMesh.TRANSFORM_3D
	swarm.use_custom_data=true
	swarm.mesh=card
	group=MultiMeshInstance3D.new()
	group.multimesh=swarm
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.extra_cull_margin=1.65
	group.hide()
	parent.add_child(group)

# A hollow has its own seed, independent of streaming order. Rebuilding
# after a camera move keeps position, phase and colour of every survivor.
func scatter(pockets,center:Vector2,level:int)->PackedFloat32Array:
	var key=Vector2i((center/32.).floor())
	var valley=pockets.valley
	var rng=RandomNumberGenerator.new()
	var data=PackedFloat32Array()
	for z in range(key.y-2,key.y+3):
		for x in range(key.x-2,key.x+3):
			var cell=Vector2i(x,z)
			if not pockets.bins.has(cell):continue
			for id in pockets.bins[cell]:
				var place=pockets.main[id]
				var root=Vector2(place.x,place.z)
				# 26 m reach, 10 m spread, 6 m travel to refresh.
				if center.distance_squared_to(root)>43.*43.:continue
				rng.seed=hash(Vector2i(root))^37151
				var count=rng.randi_range(13,24)+7
				for i in (count if level==0 else count>>1):
					var p=root+Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*10.
					if valley.kind(p.x,p.y) not in [1,3,4,15]:continue
					var y=valley.ground(p.x,p.y)
					if absf(y-place.y+1.42)>2.:continue
					y+=rng.randf_range(.58,1.69)
					data.append_array(PackedFloat32Array([
						1.,0.,0.,p.x,0.,1.,0.,y,0.,0.,1.,p.y,
						rng.randf(),rng.randf(),rng.randf(),rng.randf()]))
	return data

func update(w,dt):
	nearby=false
	var m=w.lighting.minutes
	var show=w.lens_id<3 and w.valley.nature_layer==0 and w.look and w.look.active and w.look.pockets.stronger
	if not show or m<=1140 or m>=1340 or w.focus.y>w.valley.ground(w.focus.x,w.focus.z)+31.:
		if group and group.visible:group.hide()
		return
	if quality==2:
		nearby=true
		if group and group.visible:group.hide()
		return
	if not freeze:flight+=dt
	var here=Vector2(w.focus.x,w.focus.z)
	if loaded!=quality or here.distance_squared_to(site)>=36.:
		site=here
		loaded=quality
		var data=scatter(w.look.pockets,here,quality)
		if not group:create(w)
		var mm=group.multimesh
		mm.instance_count=data.size()/16
		if not data.is_empty():mm.buffer=data
	nearby=group.multimesh.instance_count>0
	group.visible=nearby
	if not group.visible:return
	mat.set_shader_parameter("dusk",smoothstep(1140.,1195.,m)*(1.-smoothstep(1255.,1340.,m)))
	mat.set_shader_parameter("eye",w.focus)
	mat.set_shader_parameter("flight",flight)
