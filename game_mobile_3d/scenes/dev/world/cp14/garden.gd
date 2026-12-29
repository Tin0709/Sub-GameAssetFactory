extends RefCounted
## Trimmed privet, porch evergreens and planted borders, in mill-block texels.
## One indexed, opaque surface per street cell. Only the large silhouettes
## and flowers survive the distance LOD. No per-leaf nodes or colliders.
const PX := 0.896 / 16.0
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IVORY := "fff9df"
const CORAL := "ff9371"
const VIOLET := "c5a0f8"
const TIPS := ["accb39","b9d53a","94b62f","9ec62f"]
const MID := ["618e2a","548127","749a29","668d27"]
const DEEP := ["385f26","3e6e28","517928","466c22"]

class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var distant := PackedInt32Array()

var cells := {}
var ink := {}
var batch:Batch
var base:Transform3D
var offset:Vector2
var rng := RandomNumberGenerator.new()

# Seamless pattern of stepped leaf whorls. Sharing a four-block repeat
# avoids a visible one-block stamp. Nearest texels, mip-filtered at range.
func _leaf_print():
	var im=Image.create(64,64,false,Image.FORMAT_RGB8)
	im.fill(Color8(166,178,157))
	rng.seed=65291
	for j in 16:
		for i in 13:
			var u=i*5+(j%2)*3+rng.randi_range(-1,1)
			var v=j*4+rng.randi_range(-1,1)
			var tone=rng.randi_range(175,246)
			for dy in 5:
				for dx in 5:
					if (dy==0 and dx not in [1,2,3]) or (dy>=3 and dx!=2):continue
					var t=tone if dy<3 else tone-14
					if dy==4:t=139
					im.set_pixel((u+dx)&63,(v+dy)&63,Color8(t,mini(t+9,255),t-5))
	im.generate_mipmaps()
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(im)
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=1.
	mat.metallic_specular=0.
	return mat

func finish(plan):
	var material=_leaf_print()
	for cell in cells:
		var b:Batch=cells[cell]
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=b.points
		arrays[Mesh.ARRAY_NORMAL]=b.normals
		arrays[Mesh.ARRAY_TEX_UV]=b.uv
		arrays[Mesh.ARRAY_COLOR]=b.colors
		arrays[Mesh.ARRAY_INDEX]=b.indices
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.115:b.distant})
		mesh.surface_set_material(0,material)
		var node=MeshInstance3D.new()
		node.name="Garden_%d_%d"%[cell.x,cell.y]
		node.mesh=mesh
		node.visibility_range_end=172.
		plan.add_child(node)
	cells.clear()

func _root(p,x,z,y,across=false):
	base=p.frame.translated_local(Vector3(x,y,z))
	if across:base=base.rotated_local(Y,-PI*.5)
	var pos=base.origin
	var cell=Vector2i(floori(pos.x/32.),floori(pos.z/32.))
	if not cells.has(cell):cells[cell]=Batch.new()
	batch=cells[cell]
	rng.seed=roundi(pos.x/PX)*9176+roundi(pos.z/PX)*193
	offset=Vector2(rng.randi_range(0,63),rng.randi_range(0,63))

func _color(hex):
	if not ink.has(hex):ink[hex]=Color(hex)
	return ink[hex]

# Quads are clockwise. The vertical texture coordinate runs towards the
# root on each side. Width and height in the UV chart are never normalised.
func _face(o:Vector3,u:Vector3,v:Vector3,c0:Color,c1:Color,keep:bool):
	var first=batch.points.size()
	var n=base.basis*(v.cross(u)).normalized()
	var corner=base*(o*PX)
	var a=base.basis*(u*PX)
	var b=base.basis*(v*PX)
	var uv=offset+Vector2(o.dot(u.normalized()),o.dot(v.normalized()))
	var du=Vector2(u.length(),0)
	var dv=Vector2(0,v.length())
	for pt in [corner,corner+a,corner+a+b,corner+b]:batch.points.append(pt)
	for i in 4:batch.normals.append(n)
	for point in [uv,uv+du,uv+du+dv,uv+dv]:batch.uv.append(point/64.)
	for color in [c0,c0,c1,c1]:batch.colors.append(color)
	for i in [0,1,2,0,2,3]:
		batch.indices.append(first+i)
		if keep:batch.distant.append(first+i)

# Solid top with darker skirt. Omit buried undersides.
func _mass(x,y,z,w,h,d,tint,foot,keep=true):
	var top=_color(tint)
	var low=_color(foot)
	var high=top.darkened(.13)
	var a=Vector3(x-w*.5,y+h,z-d*.5)
	_face(a,X*w,Z*d,top,top,keep)
	_face(a+Z*d,X*w,-Y*h,high,low,keep)
	_face(a+X*w,-X*w,-Y*h,high,low,keep)
	_face(a,Z*d,-Y*h,high,low,keep)
	_face(a+X*w+Z*d,-Z*d,-Y*h,high,low,keep)

# A projecting shelf with a stepped, drooping centre leaflet.
func _leaf(o:Vector3,out:Vector3,w:int,tint,hang:int):
	var t=Y.cross(out)
	var left=o-t*floorf(w*.5)
	var c=_color(tint)
	var s=c.darkened(.18)
	var edge=left+out*3.
	_face(left,t*w,out*3.,c,c,false)
	_face(edge,t*w,-Y,s,s,false)
	_face(left,out*3.,-Y,s,s,false)
	_face(edge+t*w,-out*3.,-Y,s,s,false)
	var tip=edge+t*floorf((w-2)*.5)
	_face(tip,t*2.,out,c,c,false)
	_face(tip+out,t*2.,-Y*hang,s,c.darkened(.27),false)
	_face(tip,out,-Y*hang,s,s,false)
	_face(tip+t*2.+out,-out,-Y*hang,s,s,false)

func _fringe(x,y,z,w,d,colors,hang):
	for dir in [Z,X,-Z,-X]:
		var length=w if dir.z!=0 else d
		var depth=d if dir.z!=0 else w
		var n=maxi(1,roundi(length/5.5))
		for i in n:
			var at=roundf((i+.5)*length/n-length*.5)
			var pos=Vector3(x,y,z)+Y.cross(dir)*at+dir*(depth*.5-2.)
			_leaf(pos,dir,rng.randi_range(4,5),colors[rng.randi_range(0,3)],rng.randi_range(2,hang))

func _bloom(x,y,z,tone):
	# Four cream or coral petals around a raised ochre centre.
	_mass(x,y,z,4,1,2,tone,"c18c4b")
	for side in [-1,1]:_mass(x,y,z+side*1.5,2,1,1,tone,"ce9146")
	_mass(x,y+1,z,1,.55,1,"ffcc39","ed942d")

func _sprig(x,y,z,sign_x):
	_mass(x,y,z,1,5,1,"6e912c","365629",false)
	_mass(x+sign_x,y+4,z,3,1,2,"b4d63c","80a12a",false)
	_mass(x-sign_x,y+2,z,3,1,2,"9ac12e","57751d",false)

func hedge(p,x,z,width,depth,height,across=false,flower="",soil=0.):
	_root(p,x,z,soil,across)
	var w=roundi(width/PX)
	var h=roundi(height/PX)
	var d=roundi(depth/PX)
	p.shade(x,z,depth if across else width,width if across else depth,.56,.85)
	_mass(0,0,0,w,h-2,d,"7ca52c","16381e")
	_mass(0,h-2,0,w,2,d,"a2c430","548121")
	_fringe(0,h+1,0,w,d,TIPS,4)
	# Offset the lower layers so rows do not register like brickwork.
	for s in [-1,1]:
		for j in range(5,h-2,5):
			for i in range(3+rng.randi_range(0,4),w-1,6):
				var colors=DEEP if j<h*.49 else MID
				_leaf(Vector3(i-w*.5,j+rng.randi_range(0,1),s*(d*.5-2.)),Z*s,5,colors[rng.randi_range(0,3)],3)
	for i in range(3,w-1,5):
		var u=i-w*.5
		var v=rng.randi_range(-2,2)
		_mass(u,h,v,4,1,4,TIPS[rng.randi_range(0,3)],"72902c",false)
		if flower!="" and i%3==0:
			_bloom(u,h+1,v,flower)
			if i%2==0:_sprig(u+1,h+1,v-2,1)

func shrub(p,x,z,width,height,tone="",soil=0.,cone=false):
	_root(p,x,z,soil)
	var w=maxi(6,roundi(width/PX))
	var h=maxi(5,roundi(height/PX))
	p.shade(x,z,width*.87,width*.81,.49,.89)
	var levels=4 if cone else (3 if h>=12 else 2)
	var bottom=0
	for i in levels:
		var t=float(i)/(levels-1)
		var radius=roundi(w*(1.-(.75 if cone else .48)*t))
		var top=roundi(float(h)*(i+1)/levels)
		var u=0 if cone or i==0 else rng.randi_range(-1,1)
		var depth=maxi(4,radius-1)
		_mass(u,bottom,0,radius,top-bottom,depth,["547c24","799e29","97b92f"][roundi(t*2.)],"183920" if not i else "355821")
		_fringe(u,top+1,0,radius,depth,TIPS if i==levels-1 else MID,3)
		bottom=top
	if cone:
		_sprig(0,h,0,-1)
	elif tone!="":
		_bloom(0,h,0,tone)
		if h>=10:
			_sprig(1,h,-2,1)
			for dir in [Z,-X,-Z,X]:
				var pt=dir*(roundi(w*.52)*.5+1.)+Y.cross(dir)*rng.randi_range(-2,2)
				_bloom(pt.x,h+1,pt.z,tone if dir!=X else IVORY)
	else:
		_sprig(-1,h,0,-1)

# Ground cover and flower boxes share a much lower, broken canopy.
func bed(p,x,z,width,depth,soil,tone):
	_root(p,x,z,soil)
	var w=roundi(width/PX)
	var d=maxi(4,roundi(depth/PX)-3)
	var count=maxi(1,roundi(w/8.))
	for i in count:
		var u=roundf((i+.5)*w/count-w*.5)
		var v=rng.randi_range(-1,1)
		var h=rng.randi_range(4,7)
		var length=roundi(float(w)/count)
		_mass(u,0,v,length-1,h,d-1,"74992f","25472a")
		for dir in [Z,X,-Z,-X]:
			var dist=(d-1 if dir.z!=0 else length-1)*.5
			_leaf(Vector3(u,h+1,v)+dir*(dist-2.),dir,4,TIPS[rng.randi_range(0,3)],3)
		if i%4==2:
			_sprig(u,h,v,1)
		else:
			_bloom(u,h,v,IVORY if i%3==1 else tone)
