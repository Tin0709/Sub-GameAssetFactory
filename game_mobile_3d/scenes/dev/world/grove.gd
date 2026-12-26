extends Node3D
var map
var mat=ShaderMaterial.new()
var variants=[]
var rng=RandomNumberGenerator.new()
var base=BoxMesh.new()
var stands={}
var batch=SurfaceTool.new()
func setup(m,t):
	map=m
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
		var mesh=batch.commit()
		mesh.surface_set_material(0,mat)
		variants.append(mesh)
func rand():return rng.randf()
func timber(x,y,z,w,h,d,col):
	var arr=base.get_mesh_arrays()
	var c=col.srgb_to_linear()
	for i in arr[Mesh.ARRAY_INDEX]:
		batch.set_normal(arr[Mesh.ARRAY_NORMAL][i])
		batch.set_color(c)
		batch.set_uv(Vector2.ZERO)
		batch.add_vertex(Vector3(x,y,z)+arr[Mesh.ARRAY_VERTEX][i]*Vector3(w,h,d))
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
			var r=rand()
			var id=(0 if z< -214 else 1) if r<(.71 if z< -214 else .25) else 2 if r<.52 else 3 if r<.78 else 4 if r<.94 else 5 if r<.985 else 6
			if k==3:id=4
			var s=.47+rand()*.9
			if not groups.has(id):groups[id]=[]
			var tr=Transform3D(Basis(Vector3.UP,round(rand()*4)*PI*.5).scaled(Vector3.ONE*s),Vector3(x,map.ground(x,z)-.08,z))
			groups[id].append(tr)
			trunks.append(tr)
	stands[key]=trunks
	for id in groups:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=variants[id]
		mm.instance_count=groups[id].size()
		for i in mm.instance_count:mm.set_instance_transform(i,groups[id][i])
		var n=MultiMeshInstance3D.new()
		n.multimesh=mm
		add_child(n)
		n.visibility_range_end=465.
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
func nearby(key,n):
	rng.seed=hash(key)+710
	for t in stands[key]:
		var shape=BoxShape3D.new()
		var scale=t.basis.get_scale().x
		shape.size=Vector3(.5*scale,4.,.5*scale)
		var hit=CollisionShape3D.new()
		hit.shape=shape
		hit.position=t.origin+Vector3.UP*2.
		map.hits[key].add_child(hit)
	batch=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	for j in 50:
		for i in 50:
			var x=key.x+i
			var z=key.y+j
			var k=map.kind(x,z)
			if k in [4,9,11,12,13,14,15]:continue
			var row=k in [6,7,8]
			if not row and rand()>.52+.27*sin(x*.24+cos(z*.315)):continue
			var y=map.ground(x,z)
			var p=Vector3(x+(.45 if row else rand()),y,z+rand())
			var h=.17+rand()*.3
			var c=Color("93b333").lerp(Color("d9cb62"),rand()*.62)
			if k==1:c=Color("53762b")
			if k==3:h*=2.2
			if k==6 or k==8:
				c=Color("dcb058").lerp(Color("f6da83"),rand())
				h=.77+rand()*.26 if k==6 else .19
			if k==7:
				c=Color("8f9e27")
				h=1.68+rand()*.37
			for l in (5 if row else 3):
				var a=rand()*TAU
				var u=Vector3(cos(a),0,sin(a))
				var origin=p+u*rand()*.32
				var stalk=h*(.59+rand()*.53)
				sprig(origin,u*(.12 if k!=7 else .25),stalk,c.srgb_to_linear())
				if (k==6 and l<2) or (k<3 and rand()<.034):
					sprig(origin+Vector3.UP*stalk,u*.084,.092,Color("f6df89" if row else ["fff3dc","b79af2","ffbe39"][rng.randi()%3]).srgb_to_linear())
			if rand()<.018 and k in [0,1,3,5]:
				timber(p.x,y+.13,p.z,.7+rand(),.49,.76,Color("868270" if k!=1 else "476b24"))
			count+=1
	if count:
		var node=MeshInstance3D.new()
		node.mesh=batch.commit()
		node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=87
		node.visibility_range_end_margin=10
		n.add_child(node)
