extends Node3D
## The Creek modular builder. Metres, centre pivot, local +Z storefront.
const BRICK:=1
const BLOCK:=2
const WOOD:=3
const METAL:=4
const TAR:=5
const TILE:=6
const ROAD:=7
const STONE:=8
const RIB:=9
const PACK:=10
const CLOTH:=11
const END:=12
const DARK:="263532"
const GREEN:="236355"
const RED:="b74630"
const SUN:="f5b544"
const CREAM:="f6e6bb"
const SILVER:="abb7b5"
const OAK:="ac7447"
const IRON:="495459"
const INK:="23282a"
const BULB:="fff2bd"
const C_POST:=.31
const C_LINTEL:=.305
const C_JAMB:=.265
const B_TOP:=.104
const STEP:=6
var rng:=RandomNumberGenerator.new()
var solid:=StaticBody3D.new()
var layer:="shell"
var layers:Dictionary={}
var batches:Dictionary={}
var frame:=Transform3D.IDENTITY
var mat:=ShaderMaterial.new()
var slices:Array[Image]=[]
var stamp:=true
var count:=0
var lamps:Array[OmniLight3D]=[]
var tint:=Color.WHITE
static var cube:ArrayMesh
static var chamfer:ArrayMesh
static var atlas:Texture2D

# Project a cube corner onto each adjacent plane. UV.x records the axis
# that stays fixed while the other two move inwards by a metric bevel.
static func unit(edge:bool)->ArrayMesh:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	for i in range(-1,2):
		for j in range(-1,2):
			for k in range(-1,2):
				var axes:=Vector3(i,j,k)
				if axes==Vector3.ZERO or (not edge and axes.length_squared()>1):continue
				var n:=axes.normalized()
				var u:=n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
				var v:=n.cross(u)
				var pts:=[]
				for a in 8:
					var signs:=Vector3(1 if a&1 else -1,1 if a&2 else -1,1 if a&4 else -1)
					if signs.dot(axes)!=axes.length_squared():continue
					for side in 3:
						if axes[side]==0:continue
						var pos:=signs*.38
						pos[side]=signs[side]*.5
						pts.append([atan2(v.dot(pos),u.dot(pos)),signs*.5,side])
				pts.sort_custom(func(a,b):return a[0]>b[0])
				var start:=verts.size()
				for pt in pts:
					verts.append(pt[1])
					norms.append(n)
					uv.append(Vector2(pt[2],0))
				for a in range(1,pts.size()-1):ids.append_array([start,start+a,start+a+1])
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_NORMAL]=norms
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=ids
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

static func swatches()->ImageTexture:
	var img:=Image.create_empty(256,256,false,Image.FORMAT_R8)
	var random:=RandomNumberGenerator.new()
	random.seed=50921
	var values:=PackedFloat32Array()
	for i in 4096:values.append(random.randf()-.5)
	for id in 16:
		for y in 64:
			for x in 64:
				var grain:=values[x+y*64]
				var broad:=values[(x/4)+(y/3)*64]
				var a:=.50+broad*.1+grain*.04
				match id:
					BRICK,BLOCK:
						var w:=6 if id==BRICK else 12
						var h:=2 if id==BRICK else 6
						var tx:=x+w/2*(y/h%2)
						a=.49+values[tx/w+64*(y/h)]*.29+grain*.09
						if tx%w==0 or y%h==0:a+=.12 if id==BRICK else -.145
					WOOD:
						a=.52+values[x/8+y*64]*.26+grain*.05
						if y%7==0:a-=.18
					METAL:a=.50+broad*.05+grain*.02
					TAR,ROAD,STONE:a=.49+broad*.12+grain*(.21 if id==ROAD else .14)
					TILE:a=.54+values[x/8+y/8*64]*.075+grain*.05-(.19 if x%8==0 or y%8==0 else 0.)
					RIB:a=.56+grain*.05-(.22 if x%4==0 else 0.)
					PACK:a=.50+grain*.1
					CLOTH:a=.50+broad*.24+grain*.06
					END:a=.52+.16*sin(Vector2(x%6-3,y%6-3).length()*3.)
				img.set_pixel((id%4)*64+x,(id/4)*64+y,Color(a,0,0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func begin()->void:
	rng.seed=197910
	add_child(solid)
	if not cube:cube=unit(false)
	if not chamfer:chamfer=unit(true)
	if not atlas:atlas=swatches()
	mat.shader=preload("res://scenes/dev/architecture/creek/creek_finish.gdshader")
	mat.set_shader_parameter("patterns",atlas)
	mat.set_shader_parameter("to_store",global_transform.affine_inverse())
	for i in 48*STEP:slices.append(Image.create_empty(48*STEP,12*STEP,false,Image.FORMAT_R8))

func box(x,y,z,w,h,d,c,kind:=0,edge:=.0,glow:=.0,vertical:=false)->void:
	var size:=Vector3(w,h,d)
	var pos:=frame*Vector3(x,y,z)
	var beveled:=edge>.0001
	var key:=Vector3i(floori(pos.x/12.),int(beveled),floori(pos.z/12.))
	if not batches.has(layer):batches[layer]={}
	if not batches[layer].has(key):batches[layer][key]=[]
	var parts:Array=batches[layer][key]
	parts.append(Transform3D(frame.basis.scaled_local(size),pos))
	parts.append(Color(c).srgb_to_linear())
	parts.append(Color(minf(edge,size[size.min_axis_index()]*.34),kind,glow,1. if vertical else 0.))
	count+=1
	if not stamp or absf(frame.basis.x[frame.basis.x.abs().max_axis_index()])<.999:return
	var rad:=(frame.basis*size).abs()*.5
	var center:=pos+Vector3(24,1,20)
	var lo:=Vector3i(((center-rad)*STEP).round()).clamp(Vector3i.ZERO,Vector3i(48,12,48)*STEP)
	var hi:=Vector3i(((center+rad)*STEP).round()).clamp(Vector3i.ZERO,Vector3i(48,12,48)*STEP)
	if hi.x>lo.x and hi.y>lo.y:
		var r:=Rect2i(lo.x,lo.y,hi.x-lo.x,hi.y-lo.y)
		for iz in range(lo.z,hi.z):slices[iz].fill_rect(r,Color.WHITE)

func hit(x,y,z,w,h,d)->void:
	var body:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,d)
	body.shape=shape
	body.transform=frame.translated_local(Vector3(x,y,z))
	solid.add_child(body)

func base(x,y,z,w,h,d,c,kind:=0,edge:=.018)->void:
	box(x,y,z,w,h,d,c,kind,edge)
	hit(x,y,z,w,h,d)

func at(x,y,z,angle:=0.)->void:
	frame=Transform3D(Basis(Vector3.UP,deg_to_rad(angle)),Vector3(x,y,z))

func light(x,y,z,r,watts:float)->void:
	var lamp:=OmniLight3D.new()
	add_child(lamp)
	lamp.position=frame*Vector3(x,y,z)
	lamp.light_color=Color("ffdda2")
	lamp.light_energy=watts
	lamp.omni_range=r
	lamp.omni_attenuation=1.22
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=42.
	lamp.distance_fade_length=18.
	lamps.append(lamp)

func finish()->void:
	var field:=ImageTexture3D.new()
	field.create(Image.FORMAT_R8,48*STEP,12*STEP,48*STEP,false,slices)
	mat.set_shader_parameter("joints",field)
	slices.clear()
	for group in batches:
		var holder:=Node3D.new()
		holder.name=group
		add_child(holder)
		layers[group]=holder
		for key in batches[group]:
			var raw:Array=batches[group][key]
			var mm:=MultiMesh.new()
			mm.mesh=chamfer if key.y==1 else cube
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_custom_data=true
			mm.use_colors=true
			mm.instance_count=raw.size()/3
			for i in mm.instance_count:
				mm.set_instance_transform(i,raw[i*3])
				mm.set_instance_color(i,raw[i*3+1])
				mm.set_instance_custom_data(i,raw[i*3+2])
			var node:=MultiMeshInstance3D.new()
			node.multimesh=mm
			node.material_override=mat
			holder.add_child(node)
			if group in ["goods","text","story","wear"]:
				node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if group=="goods":node.visibility_range_end=68.
	batches.clear()
