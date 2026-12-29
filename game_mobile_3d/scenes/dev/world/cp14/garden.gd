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
const TIPS := ["a3bf3e","b5cc43","83a539","92b337"]
const MID := ["5d8929","56832e","779936","668c2c"]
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
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.032:b.distant})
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
	var cell=Vector2i(floori(pos.x/16.),floori(pos.z/16.))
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
	var s=c.darkened(.06)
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
		var n=maxi(1,roundi(length/5.7))
		for i in n:
			var at=roundf((i+.5)*length/n-length*.5)
			var pos=Vector3(x,y,z)+Y.cross(dir)*at+dir*(depth*.5-rng.randi_range(1,2))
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
	_mass(0,0,0,w,h-2,d,"517a25","122f1d")
	_mass(0,h-2,0,w,2,d,"88a937","406721")
	_fringe(0,h+1,0,w,d,TIPS,4)
	# Offset the lower layers so rows do not register like brickwork.
	for s in [-1,1]:
		for j in range(5,h-2,6):
			var i=rng.randi_range(2,6)
			while i<w-1:
				var colors=DEEP if j<h*.49 else MID
				var y=clampi(j+rng.randi_range(-2,2),4,h-3)
				var pos=Vector3(i-w*.5,y,s*(d*.5-rng.randi_range(1,2)))
				_leaf(pos,Z*s,rng.randi_range(4,6),colors[rng.randi_range(0,3)],rng.randi_range(2,4))
				i+=rng.randi_range(6,11)
		for k in range(3,w-2,29):
			var root=Vector3(k-w*.5,0,s*(d*.5+1.))
			for j in [-1,0,1]:
				var sz=rng.randi_range(2,4)
				_mass(root.x+j,0,root.z,1,sz,1,"92b132","435d1c",false)
	for i in range(3,w-1,6):
		var u=i-w*.5
		var v=rng.randi_range(-2,2)
		_mass(u,h,v,4,1,3,TIPS[rng.randi_range(0,3)],"72902c",false)
		if flower!="" and rng.randf()<.41:
			_bloom(u,h+1,v,flower)
			if i%4==1:_sprig(u+1,h+1,v-2,1)

func _blossom(pt:Vector3,dir:Vector3,tone):
	# Tip the face towards the outside of the shrub. The base of the
	# bloom remains buried in the leaves on the lower tier.
	var saved=base
	base=base.translated_local(pt*PX).rotated_local(Y.cross(dir),.79)
	_bloom(0,0,0,tone)
	base=saved

func _shoot(pt:Vector3,side):
	var saved=base
	base=base.translated_local(pt*PX).rotated_local(Z,side*.37)
	_mass(0,0,0,1,6,1,"875839","593f29",false)
	_sprig(0,4,0,side)
	_leaf(Vector3(0,3,0),X*side,3,"77a72b",2)
	base=saved

func shrub(p,x,z,width,height,tone="",soil=0.,cone=false):
	_root(p,x,z,soil)
	var w=maxi(6,roundi(width/PX))
	var h=maxi(5,roundi(height/PX))
	p.shade(x,z,width*.87,width*.81,.49,.89)
	if cone:
		var bottom=0
		for i in 5:
			var span=roundi(w*(1.-i*.195))
			var top=roundi(float(h)*(i+1)/5.)
			_mass(0,bottom,0,span,top-bottom,span,"547928" if i<3 else "7c9c2d","183920")
			_fringe(0,top+1,0,span,span,MID if i<2 else TIPS,4)
			bottom=top
		_sprig(0,h,0,-1)
		return
	var side=-1 if rng.randi()%2 else 1
	# Broad, irregular lobes. Leave the corners open and offset the crown.
	var low=roundi(h*.53)
	var shoulder=roundi(h*.78)
	var inner=roundi(w*.69)
	var crown=roundi(w*.58)
	_mass(0,0,0,w-2,low,w-2,"537728","183920")
	_mass(0,low,0,inner,shoulder-low,inner,"688f2d","335e22")
	for dir in [Z,X,-Z,-X]:
		var drift=rng.randi_range(-2,2)
		var pt=dir*floorf(w*.35)+Y.cross(dir)*drift
		var rise=rng.randi_range(-1,1)
		var edge=shoulder+rise
		var span=maxi(4,roundi(w*.48))
		_mass(pt.x,2,pt.z,span,edge-2,span-1,"688932" if rise>0 else "517829","1b4021")
		var front=pt+dir*floorf(span*.5)
		for j in [-1,1]:
			var leaf=front+dir*(j-1)+Y.cross(dir)*j*2.
			_leaf(leaf+Y*(edge+1),dir,5,MID[rng.randi()%4],3)
		if w>10:
			_leaf(front+Y*low-dir*2.,dir,5,DEEP[rng.randi()%4],3)
		if tone!="" and h>=10 and not (dir==X*side and rise<1):
			_blossom(front-dir+Y*(edge+.44),dir,tone if dir!=X else IVORY)
	var top_x=roundf(.13*w)*side
	_mass(top_x,shoulder-1,0,crown,h-shoulder+1,crown,"829e31","416329")
	_fringe(top_x,h+1,0,crown,crown,TIPS,3)
	if tone!="":_bloom(top_x,h+.26,0,tone)
	if h>=10:
		_shoot(Vector3(-side*2,h-4,-2),side)
		if h>14:_sprig(top_x+side*2,h,2,-side)
	elif tone=="":_sprig(top_x,h,0,-1)

# Low radiating sprays with a russet fork visible below the leaves.
func fern(p,x,z,soil=0.):
	_root(p,x,z,soil)
	p.shade(x,z,1.31,.91,.44,.81)
	_mass(0,0,0,8,5,7,"52772d","1d4326")
	for i in 8:
		var saved=base
		base=base.rotated_local(Y,i*PI*.25)
		var rise=6+i%3
		base=base.translated_local(Y*(rise-1)*PX).rotated_local(X,.22+.08*(i%3))
		_mass(0,-1,4,1,2,9,"64892b","564528")
		for j in 3:
			for s in [-1,1]:
				_mass(s*(1.5 if j<2 else 1),0,2+j*3+(1 if s>0 else 0),3 if j<2 else 2,1,2,MID[(i+j)%4] if j<2 else TIPS[i%4],"416627",false)
		base=saved
	_shoot(Vector3(1,1,-2),1)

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
