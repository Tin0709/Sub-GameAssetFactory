extends Node3D
# Generate one padded cutout sheet. Each instance carries the hue of its clump.
var material=ShaderMaterial.new()
var technique=2
var quality=2
var gust=1.
var mats=[]
var volume=0
var runs={}
var rng=RandomNumberGenerator.new()
var tiles=[]
var last_eye=Vector3.INF
var overview=false
var pressed=0
var active=true

func card(atlas,t,x,y,w,h,c):
	atlas.fill_rect(Rect2i(x+t*32,y,w,h).intersection(Rect2i(t*32,0,32,48)),Color(c))

func sheet():
	var img=Image.create_empty(128,48,false,Image.FORMAT_RGBA8)
	for j in 6:
		var x=2+5*j
		var y=30+(j*7)%17
		var side=1 if j%2 else -1
		for k in y:
			var a=x+roundi(side*k*k/448.)
			card(img,0,a,k,2 if k<12 else 1,1,"c8c792" if j%3==1 else "ffffff")
			if k>y-11:card(img,0,a,k,3,1,"ffe097" if k%4==1 else "ffffff")
			card(img,2,x+int((k/float(y))**2*side*5.),k,4-int(3*k/float(y)),1,"faffdf" if j%2 else "b7cc8b")
	card(img,1,15,0,3,43,"c9dc68")
	for i in 8:
		for j in 13:
			var k=5+j+4*i-roundi(j*j*.069)
			card(img,1,15+(1 if i%2 else -1)*(j+1),k,2,6-j/3,"ffffff" if i%3 else "8ea344")
	for j in 3:
		card(img,1,11+4*j,39,2,5+int(j==1)*4,"ffda68")
		var x=4+11*j
		var y=29+(7*j)%14
		card(img,3,x,0,2,y,"4d8521")
		card(img,3,x-2,y-4,6,9,"fff9fc")
		card(img,3,x-4,y-2,10,5,"fffafa")
		card(img,3,x-1,y-1,4,4,"ffb139")
	return ImageTexture.create_from_image(img)

func blade(mode):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if mode==1:
		for i in 3:
			var a=Vector3(cos(i*TAU/3),0,sin(i*TAU/3))*.029
			var b=a.rotated(Vector3.UP,TAU/3)
			for pt in [a,b,b*.4+Vector3.UP*.83,a,b*.4+Vector3.UP*.83,a*.4+Vector3.UP*.83]:
				st.set_uv(Vector2(.5,pt.y))
				st.set_normal(Vector3.UP)
				st.add_vertex(pt)
	for i in 2:
		var a=i*PI*.5
		var span=Vector3(cos(a),0,sin(a))
		var bow=Vector3(-span.z,0,span.x)*.19
		for j in (2 if mode==2 else 1):
			for p in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var u=(p.x+j)*.5 if mode==2 else p.x
				st.set_uv(Vector2(u,p.y))
				st.set_normal(Vector3.UP)
				st.add_vertex(span*(u-.5)+Vector3.UP*p.y+(bow if mode==2 and u==.5 else Vector3.ZERO))
	return st.commit()

func _init():
	material.shader=preload("field_blade.gdshader")
	material.set_shader_parameter("leaf",sheet())
	for j in 3:mats.append(blade(j))
func put(x,y,z,scale,wide,shade,id,turn,scar):
	var tile=Vector2i(floori(x/20),floori(z/20))
	if not runs.has(tile):runs[tile]=[]
	var set=runs[tile]
	var t=Transform3D(Basis(Vector3.UP,turn).scaled_local(Vector3(wide,scale,wide)),Vector3(x,y-.047,z))
	set.append(t)
	set.append(shade)
	set.append(Color(scar,id,0,1))

func plant(v):
	rng.seed=v.seed_value+77
	for j in range(v.Z0+7,v.Z0+v.D-5):
		for i in range(v.X0+7,v.X0+v.W-5):
			var p=Vector2(i,j)
			if v.old(i,j):
				# Reserve the entire approved yard. Feather the two spare pasture strips.
				if j> -42 and j<37:continue
				if j<0 and i>=-34 and i<=-28:continue
				if j>0 and absf(j-v.stream(i))<6.:continue
			if absf(i-56.)<2. and j>=55 and j<77:continue
			if i>=29 and i<=32 and j>=62 and j<67:continue
			if p.distance_squared_to(v.MERCER)<100.:continue
			var x=i+rng.randf()
			var z=j+rng.randf()
			var id=v.code(x,z)
			if v.old(i,j):id=0
			if id in [4,5,6,9]:continue
			var patch=.51+.24*sin(x*.47+z*.32)+.21*sin(z*.97-x*.231)
			var scar=smoothstep(.59,.91,patch)*(.61+.38*rng.randf())
			var h=.19+.42*patch
			var w=.91
			var sprite=2
			var c=Color("a2bb47").lerp(Color("769639"),patch)
			if id==1:
				if rng.randf()<.06 or patch>.936:continue
				x=i+.49+.23*sin(z*.085)+.124*rng.randf()
				h=.857+patch*.305
				w=1.39
				sprite=0
				c=Color("d89228").lerp(Color("ffe385"),.19+patch*.78)
			elif id==2:
				x=roundf(i/1.44)*1.44+.19*sin(z*.137)
				if roundi((i-1)/1.44)==roundi(i/1.44) or rng.randf()<.04:continue
				sprite=1
				w=1.495
				h=1.85+patch*.636
				c=Color("52832b").lerp(Color("acc940"),patch)
			elif id in [3,10]:
				sprite=0
				c=Color("be984e")
				h=.236
			elif id==7:
				if rng.randf()<.42:continue
				h=.141+patch*.113
				w=.43
				scar=0.
			elif id==8:
				h=.48+patch*.672
				c=Color("7b9e49")
			else:
				if patch>.71 and rng.randf()<.423:
					sprite=3
					c=[Color("fff2c4"),Color("ffbf44"),Color("c8a5f5")][abs(int(x*.074+z*.18))%3]
				elif patch<rng.randf()*(.483 if z>70 else .683):continue
				if z>79.:h*=1.38
				w=1.218
			put(x,v.elevation(x,z),z,h*rng.randf_range(.884,1.138),w,c.darkened(.173*rng.randf()).srgb_to_linear(),sprite,rng.randf_range(-.46,.46),scar)
			if id==1:put(x-.28,v.elevation(x-.28,z),z,h*.96,w,c.srgb_to_linear(),sprite,.78,scar)
	for tile in runs:
		var data=runs[tile]
		var node=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=mats[technique]
		mm.instance_count=data.size()/3
		volume+=mm.instance_count
		# Randomize order once so quality tiers do not leave a bald stripe.
		for i in mm.instance_count:
			var pick=rng.randi_range(i,mm.instance_count-1)*3
			mm.set_instance_transform(i,data[pick])
			mm.set_instance_color(i,data[pick+1])
			mm.set_instance_custom_data(i,data[pick+2])
			for j in 3:data[pick+j]=data[3*i+j]
		node.multimesh=mm
		node.material_override=material
		node.extra_cull_margin=1.2
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		tiles.append([node,Vector3(tile.x*20+10,5.,tile.y*20+10)])
	runs.clear()
	apply()
func apply():
	var reach=[0.,40.,65.,88.][quality]
	material.set_shader_parameter("reach",maxf(1.,reach))
	material.set_shader_parameter("breeze",gust)
	last_eye=Vector3.INF
	pressed=0
	for child in get_children():
		child.visibility_range_end=reach+18.
		child.multimesh.mesh=mats[technique]
		child.multimesh.visible_instance_count=roundi(child.multimesh.instance_count*[0.,.48,.846,1.][quality])
		pressed+=child.multimesh.visible_instance_count
	visible=active and quality!=0

func look(cam,target,follow,who):
	var show_it=cam.projection==Camera3D.PROJECTION_PERSPECTIVE or cam.size<56.
	if active!=show_it:
		active=show_it
		visible=active and quality!=0
	if active and quality:
		material.set_shader_parameter("follow",follow)
		material.set_shader_parameter("jade",who)
		var high=cam.projection==Camera3D.PROJECTION_ORTHOGONAL and cam.global_position.distance_to(target)>90.
		var eye=to_local(target if high else cam.global_position)
		material.set_shader_parameter("aerial",high)
		material.set_shader_parameter("focus",target)
		if overview!=high or last_eye.distance_squared_to(eye)>36.:
			overview=high
			last_eye=eye
			for entry in tiles:
				var mm=entry[0].multimesh
				entry[0].visibility_range_end=0. if high else [0.,40.,65.,88.][quality]+18.
				entry[0].visible=not high or entry[1].distance_squared_to(eye)<12000.
				var desired=mats[0 if entry[1].distance_squared_to(eye)>2500. else technique]
				if mm.mesh!=desired:mm.mesh=desired
