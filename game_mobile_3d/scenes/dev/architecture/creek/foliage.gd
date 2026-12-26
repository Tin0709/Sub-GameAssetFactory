extends RefCounted
## A cross-card, B botanical stem and cards, C faceted leaf fans.
## All geometry is generated locally, batched by seasonal visibility.
var mat:=ShaderMaterial.new()
var meshes:=[]
var planting:Callable
var variant:=1
var generator:=RandomNumberGenerator.new()
var st:=SurfaceTool.new()
const COLORS:=["436635","73903d","809d47","526d39","94a743","497342"]
const FLOWERS:=["eed598","e4a44a","e0d4ea","ffefc0"]
static var masks:ImageTexture

static func silhouette()->ImageTexture:
	var img:=Image.create_empty(64,32,false,Image.FORMAT_R8)
	for j in 32:
		for i in 32:
			var u:float=(i/2*2.-15.)/15.
			var v:float=j/2*2./31.
			var a:=absf(u+.14*sin(v*6.))
			if a<.116+.725*pow(sin(v*PI),.82)*(1.-.34*v):
				img.set_pixel(i,j,Color(.98 if a<.086 else .71,0,0))
			# Cross card includes its own arching stalks, with daylight between fronds.
			for k in range(-3,4):
				var h:=.94-absf(k)*.103+.04*cos(k*27.)
				var f:=v/h
				if f>1.:continue
				var dist:=absf(u-k*.289*pow(f,1.31))
				if dist<.076+.045*sin(PI*f*f):
					img.set_pixel(i+32,j,Color(.71+.08*float(k%2),0,0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func setup(root)->void:
	if not masks:masks=silhouette()
	mat.shader=preload("res://scenes/dev/architecture/creek/leaf.gdshader")
	root.foliage_material=mat
	mat.set_shader_parameter("silhouettes",masks)
	var wild:=Node3D.new()
	wild.name="greenery"
	root.layers.greenery=wild
	root.add_child(wild)
	for parent in [root.layers.yard,wild]:
		var mesh:=MeshInstance3D.new()
		parent.add_child(mesh)
		mesh.material_override=mat
		meshes.append(mesh)
	grow(1)

func grow(style:int)->void:
	variant=style
	generator.seed=24607
	for stage in 2:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if planting.is_valid():
			planting.call(self,stage)
		elif stage==0:
			for x in [-17.64,16.96]:
				var z:=22.5 if x<0. else 23.59
				for i in (15 if x<0. else 8):
					var p:=Vector3(x+((i%3)-1)*.042+float(i/3-2)*.741,.202,z+(i%3-1)*.52) if x<0. else Vector3(x+(i%3-1)*.53,.202,z+(i/3-1)*.52)
					if p.distance_to(Vector3(x,.2,z))<.26:continue
					shrub(p,generator.randf_range(.49,.81),i%3==0)
					if i%3==1 or i%4==2:shrub(p+Vector3(.192,0,.157),.32,i%2==0)
			shrub(Vector3(14.67,1.472,7.04),.399,true)
		else:
			for x in [-15.65,-9.65,9.62,15.55]:
				vine(x,3.13 if x<0 else 2.37)
				for i in 5:
					var a:=i*1.32
					shrub(Vector3(x+.43*cos(a),.028,12.55+.418*sin(a)),generator.randf_range(.32,.59),i%4==0)
			for p in [Vector3(-14.,-.025,-10.49),Vector3(11.,.027,10.49),Vector3(-16.9,.029,11.87)]:
				for i in 6:shrub(p+Vector3(.276*i,0,.153*cos(i*4.)),generator.randf_range(.25,.6),false)
		meshes[stage].mesh=st.commit()
		st.clear()

func tri(a:Vector3,b:Vector3,c:Vector3,col:Color,uv1:=Vector2(-1,.4),uv2:=Vector2(-1,.61),uv3:=Vector2(-1,.93))->void:
	var normal:=(c-a).cross(b-a).normalized()
	st.set_normal(normal)
	st.set_color(col)
	st.set_uv(uv1)
	st.add_vertex(a)
	st.set_uv(uv2)
	st.add_vertex(b)
	st.set_uv(uv3)
	st.add_vertex(c)

func stem(a:Vector3,b:Vector3,r:float)->void:
	var v:=(b-a).normalized()
	var u:=v.cross(Vector3.FORWARD if absf(v.z)<.96 else Vector3.RIGHT).normalized()*r
	var c:=Color("516030").srgb_to_linear()
	for i in 3:
		var t:=u.rotated(v,TAU/3.)
		tri(a+u,b+u,b+t,c)
		tri(b+t,a+t,a+u,c)
		u=t

func card(a:Vector3,b:Vector3,w:Vector3,col:Color,crossed:=false)->void:
	var u:=.509 if crossed else .009
	tri(a-w,a+w,b+w,col,Vector2(u,0),Vector2(u+.481,0),Vector2(u+.481,1))
	tri(b+w,b-w,a-w,col,Vector2(u+.481,1),Vector2(u,1),Vector2(u,0))

func leaf(a:Vector3,dir:Vector3,col:Color,ratio:=.336)->void:
	var u:=dir.cross(Vector3.UP).normalized().rotated(dir.normalized(),.52*sin(dir.x*79.))*dir.length()*ratio
	if variant==1:
		card(a,a+dir,u,col)
	else:
		var mid:=a+dir*.517
		var ridge:=mid+Vector3.UP*u.length()*.44
		for s in [-1,1]:
			var tip:Vector3=mid+u*s*.71
			tri(a,tip,ridge,col)
			tri(ridge,tip,a+dir,col.lightened(.031))

func shrub(p:Vector3,h:float,flower:bool)->void:
	var yaw:=generator.randf()*TAU
	var col:=Color(COLORS[generator.randi()%6]).srgb_to_linear()
	if variant==0:
		for j in 2:card(p,p+Vector3.UP*h,Vector3.RIGHT.rotated(Vector3.UP,yaw+PI*.5*j)*h*.64,col,true)
	else:
		var root:=p+Vector3(.081*cos(yaw),.66,.104*sin(yaw))*h
		stem(p,root,.013*h)
		for i in 11:
			var a:=yaw+i*2.397
			var f:=i*.062
			var dir:=Vector3(cos(a)*(.64-f*.61),.19+f*.294+.13*sin(a*4.),sin(a)*(.64-f*.61))*h
			var junction:=p.lerp(root,f*1.39)
			var hue:=Color(COLORS[(i+int(yaw))%6]).srgb_to_linear()
			if variant==1 and i%3==1:
				stem(junction,junction+dir*.69,h*.008)
				leaf(junction+dir*.34,dir.rotated(Vector3.UP,1.12)*.56,hue,.44)
			leaf(junction,dir,hue,.397)
	if flower:
		var tip:=p+Vector3(.177*cos(yaw),1.07,.127*sin(yaw))*h
		if variant>0:stem(p,tip,h*.019)
		else:card(p,tip,Vector3.RIGHT*h*.026,col)
		for i in 5:
			var a:=i*TAU*.2
			var dir:=Vector3(cos(a),.47,sin(a))*h*.158
			var c:=Color(FLOWERS[int(yaw)%4]).srgb_to_linear()
			if variant==0:card(tip,tip+dir,dir.cross(Vector3.UP)*.58,c)
			else:leaf(tip,dir,c,.58)

func vine(x:float,h:float)->void:
	# Trace the brick base and step in over its cap before climbing the iron.
	var last:=Vector3(x,.029,12.895)
	for i in 28:
		var y:=.04+h*i/27.
		var a:=i*.39
		var p:=Vector3(x+sin(a)*(.208 if y<1.07 else .116),y,12.55+(.361 if y<1.07 else .191))
		if variant!=0:stem(last,p,.021)
		if variant==0:
			if i%2==0:card(p-Vector3.UP*.137,p+Vector3.UP*.291,Vector3.RIGHT*.31,Color(COLORS[i%6]).srgb_to_linear(),true)
		else:
			var dir:=Vector3((1. if i%2 else -1.)*(.306+.148*sin(a*2.)),.157*cos(a*4.)-.11,.14+.082*sin(a))
			leaf(p,dir,Color(COLORS[(i*5)%6]).srgb_to_linear(),.56)
			if i%3==0 and variant==1:
				stem(p,p+dir*.78,.009)
				leaf(p+dir*.44,dir.rotated(Vector3.FORWARD,.93)*.69,col_for_tip(i),.55)
		last=p

func col_for_tip(index:int)->Color:
	return Color(COLORS[(index+4)%6]).srgb_to_linear()
