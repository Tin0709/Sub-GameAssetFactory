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
const CHINA:=13
const PLASTIC:=14
const GLAZE:=15
# Wood, metal, mineral, brick, ceramic, plastic, glass, cloth and leaf.
var edge_gain:=PackedFloat32Array([.39,.43,.083,.064,.096,.15,0.,.033,0.])
var finish_mode:=2
var foliage_material:ShaderMaterial
func tune_edge(group:int,gain:float)->void:
	edge_gain[group]=clampf(gain,0.,2.)
	if group==8 and foliage_material:foliage_material.set_shader_parameter("edge_gain",edge_gain[8])
	mat.set_shader_parameter("edge_gain",edge_gain)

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
var joint_span:=48
var joint_origin:=Vector3(24,1,20)
var rng:=RandomNumberGenerator.new()
var solid:=StaticBody3D.new()
var layer:="shell"
var layers:Dictionary={}
var batches:Dictionary={}
var frame:=Transform3D.IDENTITY
var mat:=ShaderMaterial.new()
var slices:Array[Image]=[]
# Explicit instance family, only for identical local-space geometry and seed.
var shared_batches:Dictionary={}
func reuse_static_geometry(template)->void:
	assert(not is_inside_tree() or layers.is_empty())
	assert(template.get_script()==get_script() and template.shared_batches.has("contacts"))
	shared_batches=template.shared_batches
var stamp:=true
# Optional sparse box stamps for county lots fitted after their shell.
var record_contacts:=false
var contact_runs:=PackedVector3Array()

# Review metadata only. A slot describes an authored location, never scene order.
var furniture_rows:Array=[]
var batch_nodes:Dictionary={}
var tagged:Dictionary={}
var furnishing_slot:="main"
var part_name:=""

func tag_item(id,title,category,slot,variation,source,room_name:=""):
	assert(tagged.is_empty())
	tagged={"id":"creek."+id,"title":title,"category":category,"slot":str(slot),
		"variant":str(variation),"source":"res://scenes/dev/architecture/creek/"+source,
		"room":room_name,"frame":frame,"bins":{},"glass":[],"first":solid.get_child_count()}

func end_item():
	tagged.last=solid.get_child_count()
	if not tagged.bins.is_empty():furniture_rows.append(tagged)
	tagged={}
	part_name=""

var count:=0
var lamps:Array[OmniLight3D]=[]
var emitters:Array=[]
func emitter(x,y,z,r,energy,group:int)->void:
	emitters.append([frame*Vector3(x,y,z),r,energy,group,frame.origin.y])
static var cube:ArrayMesh
static var chamfer:ArrayMesh
static var atlas:Texture2D
static var prints:Texture2D
static var card:QuadMesh
const Loom=preload("loom.gd")
static var stitch:Texture2D
static var porcelain:ArrayMesh
static var through:ArrayMesh
const INFILL=30*32+WOOD
const FACEPLATE=23*32+GLAZE
const BASIN=26*32+CHINA
func shape(index:int)->Mesh:
	if index>=6:return Form.mesh(index)
	return [cube,chamfer,card,porcelain,through][index]
const SCENERY:=32+11
const SKY_MAP:=64+11
const TERMINAL:=96+15
const LABEL:=128+10
const THROW:=160+11
const CARPET:=192+11
const SPINE:=224+11
const PATCHWORK:=256+11

# Project a cube corner onto each adjacent plane. UV.x records the axis
# that stays fixed while the other two move inwards by a metric bevel.
static func unit(edge:bool,open_ends:=false)->ArrayMesh:
	var verts:=PackedVector3Array()
	var norms:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var ids:=PackedInt32Array()
	for i in range(-1,2):
		for j in range(-1,2):
			for k in range(-1,2):
				if open_ends and j!=0:continue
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
	if not card:card=QuadMesh.new()
	if not through:through=unit(false,true)
	if not porcelain:porcelain=preload("porcelain.gd").new().build()
	if not stitch:stitch=Loom.new().bake(TYPE)
	if not prints:prints=preload("res://scenes/dev/architecture/creek/prints.gd").atlas()
	mat.shader=preload("res://scenes/dev/architecture/creek/creek_finish.gdshader")
	mat.set_shader_parameter("patterns",atlas)
	mat.set_shader_parameter("plates",prints)
	mat.set_shader_parameter("stitch",stitch)
	mat.set_shader_parameter("panel_sizes",PackedVector2Array(Loom.SIZES))
	mat.set_shader_parameter("edge_gain",edge_gain)
	mat.set_shader_parameter("to_store",global_transform.affine_inverse())
	if record_contacts or shared_batches.has("contacts"):return
	for i in joint_span*STEP:slices.append(Image.create_empty(joint_span*STEP,12*STEP,false,Image.FORMAT_R8))

# 20..47 on the shared page. Keep the physical surface in the low five bits.
func ink(tile:int,material:int)->int:
	return (tile+44)*32+material

func box(x,y,z,w,h,d,c,kind:=0,edge:=.0,glow:=.0,vertical:=false,profile:=0)->void:
	var size:=Vector3(w,h,d)
	var pos:=frame*Vector3(x,y,z)
	# Preserve comparison recipes, soften load-bearing silhouettes only.
	if not tagged.is_empty() and not tagged.has("recipe") and edge>0.:
		var soft:=kind%32 in [CLOTH,CHINA] and edge>=.025
		if (not soft and edge<.028) or size[size.min_axis_index()]<.074:edge=0.
	if layer=="ceiling" and kind==METAL and not tagged.is_empty():edge=0.
	var lettering:=kind>=4096 and kind<9216
	var beveled:=edge>.0001
	var key:=Vector3i(floori(pos.x/12.),4 if kind==INFILL else 3 if kind==BASIN else 2 if lettering or kind in [SCENERY,SKY_MAP,TERMINAL,FACEPLATE] else int(beveled),floori(pos.z/12.))
	if layer=="wheels":key.y=5
	if profile:key.y=profile
	# The whole envelope and scattered details share one draw per mesh type.
	# Keep fixture / stock bins local for moving through the store.
	if layer in ["shell","roof","crown","ceiling","sign","staff","fresh"]:
		key.x=0
		key.z=int(pos.z>2.8)
	elif layer not in ["goods","reserve","fit","yard"]:
		key.x=0
		key.z=0
	elif layer=="yard":
		key.x=int(pos.x>=0)
		key.z=int(pos.z>9.)
	else:
		key.x=floori((pos.x+5.)/11.)
		key.z=int(pos.z>3.08)
	# A house is one room-scale footprint. Keep independent visibility layers.
	# Limit extra card draws to one per visibility group in each shop.
	if layer=="ceiling" or layer=="staff" or joint_span<=24 or key.y==2:
		key.x=0
		key.z=0
	if not batches.has(layer):batches[layer]={}
	if not batches[layer].has(key):batches[layer][key]=[]
	var parts:Array=batches[layer][key]
	parts.append(Transform3D(frame.basis.scaled_local(size),pos))
	parts.append(Color(c).srgb_to_linear())
	parts.append(Color(minf(edge,size[size.min_axis_index()]*.34),WOOD if kind==INFILL else kind,glow,float(vertical)+(8. if layer in ["walls","up"] and kind in [WOOD,BRICK,CLOTH] else 0.)+(6. if layer=="canopy" else 4. if layer=="sign" else 2. if layer in ["roof","crown","ceiling"] else 0.)))
	count+=1
	if not tagged.is_empty():
		# Opt-in wall attachments follow the owner's reveal, not loose furniture.
		if tagged.get("shell_attachment",false):parts[-1].a+=16.
		var bucket=str(layer,"/",key)
		var span=bucket+part_name
		var idx=parts.size()/3
		if not tagged.bins.has(span):tagged.bins[span]=[idx-1,idx,key.y,layer,bucket,part_name]
		else:tagged.bins[span][1]=idx
	if (not record_contacts and slices.is_empty()) or layer in ["reserve","fresh","story","ceiling"] or not stamp or absf(frame.basis.x[frame.basis.x.abs().max_axis_index()])<.999:return
	var rad:=(frame.basis*size).abs()*.5
	var center:=pos+joint_origin
	var lo:=Vector3i(((center-rad)*STEP).round()).clamp(Vector3i.ZERO,Vector3i(joint_span,12,joint_span)*STEP)
	var hi:=Vector3i(((center+rad)*STEP).round()).clamp(Vector3i.ZERO,Vector3i(joint_span,12,joint_span)*STEP)
	if hi.x>lo.x and hi.y>lo.y:
		if record_contacts:
			if hi.z>lo.z:
				contact_runs.append(Vector3(lo))
				contact_runs.append(Vector3(hi))
			return
		var r:=Rect2i(lo.x,lo.y,hi.x-lo.x,hi.y-lo.y)
		for iz in range(lo.z,hi.z):slices[iz].fill_rect(r,Color.WHITE)

func hit(x,y,z,w,h,d)->void:
	var body:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,d)
	body.shape=shape
	body.transform=frame.translated_local(Vector3(x,y,z))
	# Keep room-specific fitting in BoxShape dimensions, never in a non-uniform physics basis.
	var scale_fit:=frame.basis.get_scale()
	if not scale_fit.is_equal_approx(Vector3.ONE):
		shape.size*=scale_fit.abs()
		body.transform=body.transform.orthonormalized()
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
	if not shared_batches.has("contacts"):
		var field:=ImageTexture3D.new()
		field.create(Image.FORMAT_R8,joint_span*STEP,12*STEP,joint_span*STEP,false,slices)
		shared_batches.contacts=field
	mat.set_shader_parameter("joints",shared_batches.contacts)
	slices.clear()
	for group in batches:
		var holder:=Node3D.new()
		holder.name=group
		add_child(holder)
		layers[group]=holder
		var cells={}
		for key in batches[group]:
			if key.y>=6:
				var cell=Vector2i(key.x,key.z)
				if not cells.has(cell):cells[cell]=[]
				cells[cell].append(str(group,"/",key))
		for key in batches[group]:
			var raw:Array=batches[group][key]
			var id:=str(group,"/",key)
			if shared_batches.has(id):
				assert(shared_batches[id].instance_count==raw.size()/3)
			else:
				var mm:=MultiMesh.new()
				mm.mesh=shape(key.y)
				mm.transform_format=MultiMesh.TRANSFORM_3D
				mm.use_custom_data=true
				mm.use_colors=true
				mm.instance_count=raw.size()/3
				for i in mm.instance_count:
					mm.set_instance_transform(i,raw[i*3])
					mm.set_instance_color(i,raw[i*3+1])
					mm.set_instance_custom_data(i,raw[i*3+2])
				shared_batches[id]=mm
			var cell_id:=Vector2i(key.x,key.z)
			if key.y>=6 and cells[cell_id].size()>1:continue
			var node:=MultiMeshInstance3D.new()
			node.multimesh=shared_batches[id]
			node.material_override=mat
			holder.add_child(node)
			batch_nodes[id]=node
			if key.y==2 or group in ["goods","reserve","text","story","wear"]:
				node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if group in ["goods","reserve"]:node.visibility_range_end=68.
		for cell in cells:
			var ids=cells[cell]
			if ids.size()<2:continue
			var cache_key=str("profiles/",group,"/",cell)
			if not shared_batches.has(cache_key):
				var sources=[]
				for id in ids:sources.append(shared_batches[id])
				shared_batches[cache_key]=Form.join(sources)
			var joined=MeshInstance3D.new()
			joined.mesh=shared_batches[cache_key]
			joined.material_override=mat
			if group in ["goods","reserve","text","story","wear"]:
				joined.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if group in ["goods","reserve"]:joined.visibility_range_end=68.
			holder.add_child(joined)
			for id in ids:batch_nodes[id]=Form.Slice.new(shared_batches[id],joined)
	batches.clear()

# Original five-column sign alphabet. Each continuous horizontal stroke shares one prism.
const TYPE:={
"A":[14,17,17,31,17,17,17],"B":[30,17,17,30,17,17,30],"C":[15,16,16,16,16,16,15],
"D":[30,17,17,17,17,17,30],"E":[31,16,16,30,16,16,31],"F":[31,16,16,30,16,16,16],
"G":[15,16,16,23,17,17,15],"H":[17,17,17,31,17,17,17],"I":[31,4,4,4,4,4,31],
"J":[7,2,2,2,2,18,12],"K":[17,18,20,24,20,18,17],"L":[16,16,16,16,16,16,31],
"M":[17,27,21,21,17,17,17],"N":[17,25,25,21,19,19,17],"O":[14,17,17,17,17,17,14],
"P":[30,17,17,30,16,16,16],"Q":[14,17,17,17,21,18,13],"R":[30,17,17,30,20,18,17],
"S":[15,16,16,14,1,1,30],"T":[31,4,4,4,4,4,4],"U":[17,17,17,17,17,17,14],
"V":[17,17,17,17,17,10,4],"W":[17,17,17,21,21,27,17],"X":[17,17,10,4,10,17,17],
"Y":[17,17,10,4,4,4,4],"Z":[31,1,2,4,8,16,31],
"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],"2":[14,17,1,2,4,8,31],
"3":[30,1,1,14,1,1,30],"4":[2,6,10,18,31,2,2],"5":[31,16,16,30,1,1,30],
"6":[14,16,16,30,17,17,14],"7":[31,1,2,4,8,8,8],"8":[14,17,17,14,17,17,14],
"&":[12,18,20,8,21,18,13],"9":[14,17,17,15,1,1,14],"-":[0,0,0,31,0,0,0],".":[0,0,0,0,0,6,6]}
func word(text:String,x,y,z,pixel:float,c=CREAM,glow:=.18)->void:
	var old:=stamp
	stamp=false
	var slot:=Loom.LABELS.find(text)
	if slot>=0 and pixel<=.099:
		box(x,y,z,pixel*(6*text.length()-1),7.*pixel,.002,c,(128+slot)*32,0.,glow)
		stamp=old
		return
	var start:float=x-(text.length()*6-1)*pixel*.5
	for i in text.length():
		if not TYPE.has(text[i]):continue
		for j in 7:
			var bits:int=TYPE[text[i]][j]
			var run:=0
			for k in 6:
				if k<5 and (bits & (16>>k)):
					run+=1
				elif run:
					box(start+(i*6+k-run*.5)*pixel,y+(3-j)*pixel,z,pixel*run,pixel,maxf(.012,pixel*.61),c,0,0.,glow)
					run=0
	stamp=old

func pane(x,y,z,w,h)->void:
	var glass:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w,h,.025)
	glass.mesh=mesh
	if not layers.has("glass"):
		var windows:=Node3D.new()
		add_child(windows)
		layers.glass=windows
	glass.transform=frame.translated_local(Vector3(x,y,z))
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.material_override=glazing()
	layers.glass.add_child(glass)
	if not tagged.is_empty():tagged.glass.append(glass)

var glass_mat:ShaderMaterial
func glazing()->ShaderMaterial:
	if glass_mat:return glass_mat
	glass_mat=ShaderMaterial.new()
	glass_mat.shader=preload("res://scenes/dev/architecture/creek/glass.gdshader")
	return glass_mat

# Shared endpoints in metres. The two broad faces own the corners, returns
# meet the inside face exactly. Draw a bevel only on isolated profiles.
func trim_loop(hx:float,hz:float,y:float,h:float,t:float,color,kind:int,glow:=0.)->void:
	assert(minf(hx,hz)>t)
	for side in [-1,1]:
		box(0,y,side*(hz-t*.5),2.*hx,h,t,color,kind,0.,glow)
		box(side*(hx-t*.5),y,0,t,h,2.*(hz-t),color,kind,0.,glow)

# CP10.5 • New drawings occupy the last nine rows on Loom. A print can address
# different faces without decal geometry or a new material.
const Form=preload("profiles.gd")
enum Faces {FRONT, TOP, WRAP, COVER, STACK, PAIR, ALL, ENDS, TILL}
func print_face(tile:int,material:int,faces:=Faces.FRONT)->int:
	return (372+tile+112*faces)*32+material

func sculpt(id:int,x,y,z,w,h,d,c,material:int):
	box(x,y,z,w,h,d,c,material,0.,0.,false,id)

# All four runs stop at the clear opening. Also used for the lower cabinet
# surround, so no solid cabinet top can plug the well.
func surround(x,y,z,w,h,d,c,material:int,cx,cz,iw,id):
	var x0=x-w*.5
	var x1=x+w*.5
	var z0=z-d*.5
	var z1=z+d*.5
	var a=cx-iw*.5
	var b=cx+iw*.5
	var e=cz-id*.5
	var f=cz+id*.5
	assert(a>x0 and b<x1 and e>z0 and f<z1)
	box((x0+a)*.5,y,z,a-x0,h,d,c,material)
	box((x1+b)*.5,y,z,x1-b,h,d,c,material)
	box(cx,y,(z0+e)*.5,iw,h,e-z0,c,material)
	box(cx,y,(z1+f)*.5,iw,h,z1-f,c,material)

func basin_top(x,z,w,d,top,depth,cx,cz,iw,id,stone=false):
	var china="eee9d8" if not stone else "c0cac8"
	var deck=STONE if stone else CHINA
	var bottom=top-depth
	surround(x,(bottom+top)*.5,z,w,depth,d,CREAM if stone else china,deck,cx,cz,iw,id)
	box(cx,bottom+.014,cz,iw,.028,id,china,print_face(0 if stone else 1,deck,Faces.TOP))
	if stone:
		surround(cx,top+.006,cz,iw+.084,.012,id+.084,SILVER,METAL,cx,cz,iw-.044,id-.044)
		surround(cx,(bottom+top+.028)*.5,cz,iw,depth-.028,id,"899fa4",METAL,cx,cz,iw-.042,id-.042)

func tap(x,y,z):
	box(x,y+.1455,z,.07,.291,.068,SILVER,METAL)
	box(x,y+.317,z+.119,.077,.052,.306,"c3ceca",METAL)
	box(x,y+.263,z+.237,.061,.056,.064,IRON,METAL)
	for side in [-1,1]:
		box(x+side*.144,y+.034,z,.084,.068,.083,SILVER,print_face(2 if side<0 else 3,METAL,Faces.TOP))

func land_set(width,c,receiver,duty=false):
	var saved=frame
	frame=frame.scaled_local(Vector3.ONE*(width/.42))
	box(0,.061,0,.403,.122,.292,c,print_face(4 if not duty else 5,PLASTIC,Faces.TOP))
	box(0,.137,-.094,.34,.032,.098,c,PLASTIC)
	sculpt(Form.HANDLE,0,.19,-.093,.456,.136,.119,receiver,print_face(6,PLASTIC,Faces.PAIR))
	frame=saved

func point_of_sale(x,y,z,width,reverse=false):
	var saved=frame
	frame=frame.translated_local(Vector3(x,y,z)).rotated_local(Vector3.UP,PI if reverse else 0.).scaled_local(Vector3.ONE*(width/.7))
	box(0,.109,0,.7,.218,.618,"cfbfa3",print_face(7,PLASTIC,Faces.TILL))
	box(.028,.427,-.126,.511,.418,.352,"eee2c5",print_face(10,PLASTIC,Faces.TILL))
	frame=saved

func icebox(w,h,d,c):
	base(0,h*.5,0,w,h,d,"f4ead5",print_face(13,METAL),0.)
	box(0,h+.071,0,w+.094,.142,d+.074,c,METAL)

func bin_body(w,h,d,opened):
	var skin="23564d"
	var bottom=.12
	box(0,.06,0,w-.12,bottom,d-.1,IRON,METAL)
	var thick=.086
	for sign_z in [-1,1]:
		box(0,h*.5+.06,(d-thick)*sign_z*.5,w,h-bottom,thick,skin,print_face(16 if sign_z<0 else (14 if opened else 15),METAL))
		box((w-thick)*sign_z*.5,h*.5+.06,0,thick,h-bottom,d-2*thick,skin,print_face(16,METAL,Faces.WRAP))
		var saved=frame
		frame=frame.translated_local(Vector3(w*.25*sign_z,h+.05,-d*.5))
		if sign_z<0 and opened:frame=frame.rotated_local(Vector3.RIGHT,-1.41)
		box(0,0,d*.51,w*.49,.1,d*1.06,INK,print_face(17,PLASTIC,Faces.ALL))
		frame=saved
	box(0,h*.754,d*.5+.046,w*.946,.092,.092,SILVER,print_face(18,METAL))
	box(0,h,-d*.5,w+.036,.093,.091,IRON,print_face(18,METAL))

func earthen(x,y,z,w,h,soil=true):
	sculpt(Form.POT,x,y+h*.5,z,w,h,w,"af5237",print_face(19,CHINA,Faces.WRAP))
	if soil:sculpt(Form.ROLL,x,y+h*.765,z,w*.744,h*.088,w*.744,"4d3325",print_face(20,TAR,Faces.TOP))

func boot(x,y,z,w,h,d,c):
	var saved=frame
	frame=frame.translated_local(Vector3(x,y+h*.5,z)).rotated_local(Vector3.UP,-PI*.5)
	sculpt(Form.BOOT,0,0,0,d,h,w,c,print_face(21,PLASTIC,Faces.PAIR))
	frame=saved
