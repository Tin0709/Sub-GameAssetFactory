extends RefCounted
## Trimmed privet, porch evergreens and planted borders, in mill-block texels.
## An opaque core and two-sided pixel cutouts per 16 m street cell.
## Reduce leaf coverage with distance. No per-leaf nodes or colliders.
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
# A compact residential plot has front and rear strips. Other gardens use
# world cells. The district supplies a shared cache for these immutable maps.
var by_parcel=false
var surfaces={}
var cards:Batch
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

func _surface(mesh,b,mat,threshold):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=b.points
	arrays[Mesh.ARRAY_NORMAL]=b.normals
	arrays[Mesh.ARRAY_TEX_UV]=b.uv
	arrays[Mesh.ARRAY_COLOR]=b.colors
	arrays[Mesh.ARRAY_INDEX]=b.indices
	var lods={}
	if b.distant.size()<b.indices.size() and not b.distant.is_empty():
		lods[threshold]=b.distant
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	mesh.surface_set_material(mesh.get_surface_count()-1,mat)

func finish(plan):
	if not surfaces.has("beds"):surfaces.beds=_leaf_print()
	if not surfaces.has("tips"):surfaces.tips=_cutouts()
	var material=surfaces.beds
	var foliage=surfaces.tips
	for cell in cells:
		var mesh=ArrayMesh.new()
		_surface(mesh,cells[cell][0],material,.032)
		_surface(mesh,cells[cell][1],foliage,.034)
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
	var cell=Vector2i(0,int(pos.z>0.)) if by_parcel else Vector2i(floori(pos.x/16.),floori(pos.z/16.))
	if not cells.has(cell):cells[cell]=[Batch.new(),Batch.new()]
	batch=cells[cell][0]
	cards=cells[cell][1]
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

# Each string is one row of square pixels, from the outer tip to the stem.
# Small stamps are packed into padded 16x16 slots. Crop each quad to its
# occupied rectangle, so unused padding costs no fragment work.
const LEAVES=[
	["..22..",".2221.",".22311","122311","11231.",".1121.","..11.."],
	["...2...","..221..","..221..","2223111","1223111","..231..","..11..."],
	[".22..","2221.","22311",".2311","..11."],
	["..222..",".22221.","1223111","1123111",".12311.","..121..","...1..."],
	["...22...","..2211..","..2311..","22231111","11231111","..2311..",".223111.","11231111",".113111.","...11..."],
	["..2....","2.2...2","2.21.21",".121.21",".12111.","..111.."],
	["..2..","22211","12311",".131.","..1.."],
	[".22.",".221","1231",".11."]
]

func _cutouts():
	var im=Image.create(64,32,false,Image.FORMAT_RGBA8)
	im.fill(Color(1,1,1,0))
	for i in LEAVES.size():
		var stamp=LEAVES[i]
		for y in stamp.size():
			for x in stamp[y].length():
				var v=int(stamp[y][x])
				if v:
					var t=[0.,.69,1.,.84][v]
					im.set_pixel((i%4)*16+3+x,floori(i/4.)*16+3+y,Color(t,t,t,1.))
	im.generate_mipmaps()
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D leaves : filter_nearest_mipmap, repeat_disable;
varying vec3 facing;
void vertex(){
	facing=normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec4 leaf=texture(leaves,UV);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=0.46;
	ALBEDO=COLOR.rgb*leaf.rgb;
	NORMAL=normalize(facing);
	ROUGHNESS=1.0;
}
"""
	mat.set_shader_parameter("leaves",ImageTexture.create_from_image(im))
	return mat

# A real, fixed two-sided leaf, one quad. The tilt and roll change its
# silhouette without changing its pixel scale. Both sides sample the same
# gently upward canopy normal, avoiding black backs under low-angle sun.
func _card(o:Vector3,dir:Vector3,angle:float,id:int,tint,lean=.36):
	var forward=dir.rotated(Y,rng.randf_range(-lean,lean))
	var axis=forward*cos(angle)+Y*sin(angle)
	var side=Y.cross(forward).rotated(axis,rng.randf_range(-.43,.43))
	var w=LEAVES[id][0].length()
	var h=LEAVES[id].size()
	var a=base*((o-side*w*.5)*PX)
	var b=base.basis*side*w*PX
	var c=base.basis*axis*h*PX
	var normal=base.basis*(Y+forward*.43).normalized()
	var uv=Vector2(3+16*(id%4),3+16*floori(id/4.)+h)
	var du=Vector2(w,0)
	var dv=Vector2(0,-h)
	var col=_color(tint).srgb_to_linear()
	var dark=col.darkened(.35)
	var start=cards.points.size()
	for v in [a,a+b,a+b+c,a+c]:cards.points.append(v)
	for j in 4:cards.normals.append(normal)
	for t in [uv,uv+du,uv+du+dv,uv+dv]:cards.uv.append(t/Vector2(64,32))
	for color in [dark,dark,col,col]:cards.colors.append(color)
	var keep=(start%12)==0
	for k in [0,1,2,0,2,3]:
		cards.indices.append(start+k)
		if keep:cards.distant.append(start+k)

func _fringe(x,y,z,w,d,colors):
	for dir in [Z,X,-Z,-X]:
		var length=w if dir.z!=0 else d
		var depth=d if dir.z!=0 else w
		var n=maxi(1,roundi(length/4.6))
		for i in n:
			var at=(i+.5)*length/n-length*.5
			var pos=Vector3(x,y-.38,z)+Y.cross(dir)*at+dir*(depth*.5-2.)
			_card(pos,dir,rng.randf_range(-.36,.48),rng.randi_range(0,3),colors[rng.randi()%4])
			if i%2==0:
				_card(pos+dir*1.5-Y*2.,dir,rng.randf_range(-.92,-.47),2,MID[rng.randi()%4])

func _skirt(radius,height):
	# Drooping lower leaves break up the four square corners at soil level.
	for corner in [X+Z,-X+Z,X-Z,-X-Z]:
		var dir=corner.normalized()
		var root=corner*(radius-1.)+Y*height
		_card(root,dir,-.22,2,DEEP[rng.randi()%4])
		_card(root,dir.rotated(Y,.83),.59,7,MID[rng.randi()%4])
		if rng.randf()<.42:
			_card(corner*(radius+.65),dir,1.3,5,"82a735")

func _bloom(x,y,z,tone):
	# Four cream or coral petals around a raised ochre centre.
	_mass(x,y-2.,z,1,2.,1,"68862c","3d6328",false)
	_mass(x,y,z,4,1,2,tone,"c18c4b")
	for side in [-1,1]:_mass(x,y,z+side*1.5,2,1,1,tone,"ce9146")
	_mass(x,y+1,z,1,.55,1,"ffcc39","ed942d")

func _sprig(x,y,z,sign_x):
	_card(Vector3(x,y-1,z),X*sign_x,1.03,2,"a2c43d")
	_card(Vector3(x,y-1,z),-X*sign_x,.72,7,"94b53e")

func hedge(p,x,z,width,depth,height,across=false,flower="",soil=0.):
	_root(p,x,z,soil,across)
	var w=roundi(width/PX)
	var h=roundi(height/PX)
	var d=roundi(depth/PX)
	p.shade(x,z,depth if across else width,width if across else depth,.56,.85)
	_mass(0,0,0,w,h-2,d,"4d7227","132f1c")
	_mass(0,h-2,0,w,2,d,"7b9f32","355b20")
	_fringe(0,h+.15,0,w,d,TIPS)
	for s in [-1,1]:
		for j in range(3,h-1,5):
			var i=rng.randi_range(1,5)
			while i<w:
				var colors=DEEP if j<h*.48 else MID
				var y=clampf(j+rng.randf_range(-1.6,1.6),3.,h-1.)
				var pos=Vector3(i-w*.5,y,s*(d*.5-1.))
				_card(pos,Z*s,rng.randf_range(-.65,.5),rng.randi_range(0,3),colors[rng.randi_range(0,3)])
				i+=rng.randi_range(4,7)
		for k in range(3,w-2,23):
			var root=Vector3(k-w*.5,0,s*(d*.5+1.))
			_card(root,Z*s,1.29,5,"90b035")
			_card(root,X*s,1.1,5,"71912f")
	for i in range(2,w-1,4):
		var u=i-w*.5
		var v=rng.randi_range(-2,2)
		_card(Vector3(u,h-.6,v),Z if i%8==2 else -Z,rng.randf_range(.24,.64),rng.randi_range(0,3),TIPS[rng.randi()%4],.91)
		if flower!="" and rng.randf()<.33:
			_bloom(u,h+.6,v,flower)
			if i%8==2:_sprig(u+1,h,v-2,1)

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
	_sprig(0,5,0,side)
	_card(Vector3(0,3,0),X*side,.35,7,"77a72b")
	base=saved

func shrub(p,x,z,width,height,tone="",soil=0.,cone=false):
	_root(p,x,z,soil)
	var w=maxi(6,roundi(width/PX)-3)
	var h=maxi(5,roundi(height/PX)-1)
	p.shade(x,z,width*.87,width*.81,.49,.89)
	if cone:
		_skirt(w*.5,2.3)
		var bottom=0
		for i in 5:
			var span=roundi(w*(1.-i*.194))
			var top=roundi(float(h)*(i+1)/5.)
			_mass(0,bottom,0,span,top-bottom,span,"507428" if i<3 else "7c9c2d","183920")
			var count=maxi(6,16-i*2)
			for j in count:
				var dir=Z.rotated(Y,TAU*j/count+i*.88)
				var pos=Y*(top-.63)+dir*(span*.5-.91)
				_card(pos,dir,rng.randf_range(-.42,.32)+i*.056,1 if i<3 else 2,(MID if i<2 else TIPS)[rng.randi()%4])
				if j%2==1:
					_card(pos-Y*2.1,dir,rng.randf_range(-.56,-.23),2,DEEP[rng.randi()%4] if i<2 else MID[rng.randi()%4])
			bottom=top
		_sprig(0,h,0,-1)
		return
	var side=-1 if rng.randi()%2 else 1
	var low=roundi(h*.61)
	var crown=roundi(w*.66)
	_mass(0,0,0,w,low,w-1,"496d26","1b3e25")
	_skirt(w*.5,minf(3.,low*.6))
	var top_x=roundf(.11*w)*side
	_mass(top_x,low,0,crown,h-low,crown,"739132","2c5625")
	for ring in 3:
		var count=maxi(6,roundi(float(w)*.92)-ring)
		for i in count:
			var dir=Z.rotated(Y,TAU*i/count+ring*1.17)
			var pos=Y*[low*.58,low-.5,h-.61][ring]+dir*[(w*.5-1.),w*.4,crown*.31][ring]
			if ring==2:pos.x+=top_x
			var tint=[DEEP,MID,TIPS][ring][rng.randi()%4]
			var tile=7 if w<=7 else rng.randi()%4
			_card(pos,dir,rng.randf_range(-.39,.48)+ring*.113,tile,tint)
			if ring==1 and i%2==1:_card(pos,dir,.93,tile,MID[rng.randi()%4])
	if tone!="":
		_bloom(top_x,h+.68,0,tone)
		if h>=9:
			for i in 4:
				var dir=Z.rotated(Y,i*PI*.5+.46*side)
				_blossom(dir*(w*.47+.94)+Y*(low+2.52),dir,tone if i!=2 else IVORY)
	if h>=12:_shoot(Vector3(-side,h-3,-1),side)
	elif tone=="":_sprig(top_x,h,0,-1)

func fern(p,x,z,soil=0.):
	_root(p,x,z,soil)
	p.shade(x,z,1.31,.91,.44,.81)
	_mass(0,0,0,8,5,7,"52772d","1d4326")
	for i in 10:
		var dir=Z.rotated(Y,i*PI/5.)
		_card(Y*4.+dir*2.,dir,rng.randf_range(-.18,.26),4,MID[i%4])
		_card(Y*4.,dir,rng.randf_range(.26,.78),4,TIPS[(i+1)%4])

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
			_card(Vector3(u,h-.52,v)+dir*(dist-1.5),dir,rng.randf_range(.17,.74),7,TIPS[rng.randi_range(0,3)])
		for s in [-1,1]:
			_card(Vector3(u,h*.53,v+s*(d*.5-1.)),s*Z,-.22,7,MID[rng.randi()%4])
		if i%4==2:
			_sprig(u,h,v,1)
		else:
			_bloom(u,h+.75,v,IVORY if i%3==1 else tone)
