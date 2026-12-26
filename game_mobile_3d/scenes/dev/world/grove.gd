extends Node3D
var map
var mat=ShaderMaterial.new()
var variants=[]
var rng=RandomNumberGenerator.new()
var base=BoxMesh.new()
var stands={}
var catalog={}
var active={}
var waiting=[]
var cursor=Vector2.INF
var overview=Node3D.new()
var plate=BoxMesh.new()
var herbs=[]
var batch=SurfaceTool.new()
func setup(m,t):
	map=m
	add_child(overview)
	overview.hide()
	plate.material=mat
	mat.shader=preload("leaves.gdshader")
	mat.set_shader_parameter("fleck",t)
	rng.seed=907
	for i in 7:
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		timber(0,3.,0,.56,7.4,.56,Color("634428"))
		if i<2:
			for j in 7:
				var r=2.73-j*.34
				for s in 3:
					var a=s*TAU/3.+j*1.8
					timber(cos(a)*r*.39,3.35+j*1.13,sin(a)*r*.39,r*1.37,1.38,r*1.4,Color("285340").lerp(Color("779343"),j*.094+rand()*.15))
			timber(0,11.,0,.68,1.19,.68,Color("719448"))
		elif i<6:
			var col=Color(["769537","496824","87a441","c18c3a"][i-2])
			for j in 15:
				var a=j*2.42
				var r=2.66*(1.-j*.048)
				var side=2.+rand()*1.5
				var u=cos(a)*r
				var v=sin(a)*r
				if j<4:timber(u*.42,4+j*.4,v*.42,abs(u)+.38,.41,abs(v)*.45+.34,Color("51351d"))
				timber(u,5+j*.33,v,side,side*.86,side*.96,col.darkened(.39-j*.024))
			timber(0,9.8,0,3.,2.,3.,col)
		else:
			for j in 4:timber(-.5+j%2,2.+j,0,1.2,.29,.32,Color("594631"))
		if i!=6:
			for j in 13:
				var a=j*2.4
				var r=(2.4-j*.131 if i<2 else 3.43-.088*j)
				var v=3.38+j*.51 if i<2 else 4.84+j*.35
				timber(r*cos(a),v,r*sin(a),1.22,.72+rand()*.76,1.06,Color(["315838","466b31","648330","485f1d","8fa448","ba8234"][i]).lightened(.07*rand()))
		var mesh=batch.commit()
		mesh.surface_set_material(0,mat)
		variants.append(mesh)
	for k in 15:
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		var color=Color(["88ad32","608537","b5b648","96a840","6b832f","a79543","e5b957","87a127","d4be6b","ab8e4c","7d9834","718f36","82826b","573923","7b9543"][k])
		if k==11:
			for j in 4:timber(rand()-.5,.22+rand()*.18,rand()-.5,.72,.58,.72,color.darkened(.27*rand()))
		if k==12:
			timber(0,.11,0,.64,.37,.53,color)
			timber(.32,.09,.23,.43,.21,.48,color.darkened(.16))
			timber(-.144,.306,.088,.334,.06,.31,Color("707b39"))
		if k==13:
			timber(0,.17,0,2.48,.45,.46,color)
			timber(1.218,.17,0,.089,.347,.37,Color("ae8450"))
			timber(-.6,.38,0,.2,.22,.22,color)
		for l in (0 if k in [11,12,13] else 10 if k in [6,7] else 8):
			var a=rand()*TAU
			var u=Vector3(cos(a),0,sin(a))
			var p=u*rand()*.395
			var h=(.49+rand()*.51)*[.44,.39,.58,.97,.29,.36,.91,1.87,.28,.44,.28,.4,.4,.4,.74][k]
			sprig(p,u*(.095 if k!=7 else .2),h,color.darkened(rand()*.16).srgb_to_linear())
			if k==6 and l<4:sprig(p+Vector3.UP*h,u*.056,.19,Color("ffe182").srgb_to_linear())
		if k==0 or k==2:
			sprig(Vector3.ZERO,Vector3(.02,0,.02),.55,Color("637a2b").srgb_to_linear())
			for a in [0.,1.57]:sprig(Vector3.UP*.525,Vector3(.072,0,0).rotated(Vector3.UP,a),.09,Color("fff4cf" if k==0 else "b690f2").srgb_to_linear())
		var mesh=batch.commit()
		mesh.surface_set_material(0,mat)
		herbs.append(mesh)
func rand():return rng.randf()
func timber(x,y,z,w,h,d,col):
	var arr=base.get_mesh_arrays()
	var c=col.srgb_to_linear()
	for i in arr[Mesh.ARRAY_INDEX]:
		batch.set_normal(arr[Mesh.ARRAY_NORMAL][i])
		batch.set_color(c)
		batch.set_uv(Vector2.ZERO)
		batch.add_vertex(Vector3(x,y,z)+arr[Mesh.ARRAY_VERTEX][i]*Vector3(w,h,d))
func height_at(x,z):
	if map.mode!="C" or map.kind(x,z) in [3,4,5,13,15]:return map.ground(x,z)
	var u=floorf(x-.5)
	var v=floorf(z-.5)
	var t=x-.5-u
	return lerpf(lerpf(map.ground(u,v),map.ground(u+1,v),t),lerpf(map.ground(u,v+1),map.ground(u+1,v+1),t),z-.5-v)
func canopy(key):
	rng.seed=hash(key)+1971
	var groups={}
	var trunks=[]
	for j in 10:
		for i in 10:
			var x=key.x+i*5+rand()*4+.5
			var z=key.y+j*5+rand()*4+.5
			var k=map.kind(x,z)
			if k not in [0,1,2,3]:continue
			if rand()>(.69 if k==1 else .065 if k==3 else .012):continue
			var valid=true
			for side in [Vector2(3,0),Vector2(-3,0),Vector2(0,3),Vector2(0,-3)]:
				if map.kind(x+side.x,z+side.y) in [9,10,11,12,13,14]:valid=false
			if not valid:continue
			if x>226 and x<300 and z> -95 and z< -42:continue
			var r=rand()
			var id=(0 if z< -214 else 1) if r<(.71 if z< -214 else .25) else 2 if r<.52 else 3 if r<.78 else 4 if r<.94 else 5 if r<.985 else 6
			if k==3:id=4
			var s=.47+rand()*.9
			if not groups.has(id):groups[id]=[]
			var tr=Transform3D(Basis(Vector3.UP,round(rand()*4)*PI*.5).scaled(Vector3.ONE*s),Vector3(x,height_at(x,z)-.08,z))
			groups[id].append(tr)
			trunks.append(tr)
	stands[key]=trunks
	if trunks.size():
		var crowns=MultiMesh.new()
		crowns.transform_format=MultiMesh.TRANSFORM_3D
		crowns.use_colors=true
		crowns.mesh=plate
		crowns.instance_count=trunks.size()
		for i in trunks.size():
			var t=trunks[i]
			var size=t.basis.get_scale().x
			crowns.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(5,5,5)*size),t.origin+Vector3.UP*6.7*size))
			crowns.set_instance_color(i,Color("375937").lerp(Color("7e963d"),rand()).srgb_to_linear())
		var layer=MultiMeshInstance3D.new()
		layer.multimesh=crowns
		overview.add_child(layer)
	catalog[key]=groups

# Keep only the seed placements resident. Full crowns come in ahead of
# the far clip and are released outside a second radius on the return trip.
func stream(here:Vector2,force):
	if force or cursor.distance_squared_to(here)>1024:
		cursor=here
		waiting.clear()
		for key in active.keys():
			if here.distance_squared_to(Vector2(key)+Vector2(25,25))>500.*500.:
				active[key].free()
				active.erase(key)
		for key in catalog:
			if active.has(key) or catalog[key].is_empty():continue
			var d=here.distance_to(Vector2(key)+Vector2(25,25))
			if d<458.:waiting.append([d,key])
		waiting.sort_custom(func(a,b):return a[0]<b[0])
	var start=Time.get_ticks_usec()
	while not waiting.is_empty():
		var key=waiting.pop_front()[1]
		detail(key,catalog[key])
		if not force and Time.get_ticks_usec()-start>300:break

func detail(key,groups):
	var cluster=Node3D.new()
	add_child(cluster)
	active[key]=cluster
	for id in groups:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=variants[id]
		mm.instance_count=groups[id].size()
		for i in mm.instance_count:mm.set_instance_transform(i,groups[id][i])
		var n=MultiMeshInstance3D.new()
		n.multimesh=mm
		cluster.add_child(n)
		n.visibility_range_end=366.
		n.visibility_range_end_margin=20
func sprig(p,axis,h,c):
	var top=Vector3.UP*h
	var shade=c*.4
	for j in [0,1,2,2,3,0]:
		var t=j>=2
		batch.set_color(c if t else shade)
		batch.set_normal(Vector3.UP)
		batch.set_uv(Vector2(1.,float(t)))
		batch.add_vertex(p+axis*(1. if j in [1,2] else -1.)*(.47 if t else 1.)+(top if t else Vector3.DOWN*.053))
func trunks_for(key):
	for t in stands[key]:
		var shape=BoxShape3D.new()
		var scale=t.basis.get_scale().x
		shape.size=Vector3(.5*scale,4.,.5*scale)
		var hit=CollisionShape3D.new()
		hit.shape=shape
		hit.position=t.origin+Vector3.UP*2.
		map.hits[key].add_child(hit)

func seed_strip(key,state):
	var groups=state[0]
	var start=state[1]
	if start==0:rng.seed=hash(key)+710
	else:rng.state=state[2]
	for j in range(start,start+10):
		for i in 50:
			var x=key.x+i
			var z=key.y+j
			var idx=map.index(x,z)
			var k=map.land[3*idx]
			if k in [4,9,11,12,13,14,15]:continue
			var row=k in [6,7,8]
			if not row and rand()>.68+.27*sin(x*.24+cos(z*.315)):continue
			var y=map.top[idx]
			var p=Vector3(x+(.45 if row else .23+rand()*.54),y,z+.24+rand()*.52)
			if map.mode=="C":p.y=height_at(p.x,p.z)-.04
			var choice=rand()
			if k in [0,2] and choice>.092:k=4
			if k in [3,5] and choice>.56:k=12
			elif k==1 and choice<.04:k=11
			elif k==1 and choice>.996 and map.ground(x+1,z)==y and map.ground(x-1,z)==y:k=13
			elif k==4 and choice>.95:k=14
			var s=.66+rand()*.62 if k!=13 else 1.
			if not groups.has(k):groups[k]=[]
			groups[k].append(Transform3D(Basis(Vector3.UP,rand()*PI if k!=13 else 0.).scaled(Vector3(1.,s,1.)),p))
	state[1]+=10
	state[2]=rng.state

func plant(n,groups):
	for id in groups:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=herbs[id]
		mm.instance_count=groups[id].size()
		for i in mm.instance_count:mm.set_instance_transform(i,groups[id][i])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=95.
		node.visibility_range_end_margin=10.
		n.add_child(node)
