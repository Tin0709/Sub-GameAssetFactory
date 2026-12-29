extends RefCounted
## Two small forest-floor meshes, one 64 px sheet. The same survey controls
## both the litter and mature trunk locations, including adjacent cells.
const BARK=0
const LICHEN=1
const WHITE=2
const face=["5a3726","68452c","46301e","87593a"]
var mat=ShaderMaterial.new()
var block=BoxMesh.new().get_mesh_arrays()
var st=SurfaceTool.new()
var rooted="bare_bark" not in OS.get_cmdline_user_args()
var litter=rooted and "clean_bark" not in OS.get_cmdline_user_args()

func _init():
	var sheet=Image.create(64,64,false,Image.FORMAT_RGB8)
	var rng=RandomNumberGenerator.new()
	rng.seed=129609
	for z in 32:
		var tone=rng.randi_range(0,3)
		for x in 64:
			if rng.randf()<.16:tone=rng.randi_range(0,3)
			var c=Color(face[tone])*(.93+.14*rng.randf())
			if z%6==3 and x%9<6:c*=.77
			sheet.set_pixel(x,z,c)
	for z in 32:
		for x in 32:
			var u=clampi(x-12,-4,3)
			var v=clampi(z-12,-4,3)
			var r=maxi(absi(2*u+1),absi(2*v+1))/2
			var rings=["704c31","bd884d","a06f40","cfa369"]
			var c=Color(rings[int(r)])
			if v==-2 and u<0 or v==-1 and u==0:c*=.68
			sheet.set_pixel(x,32+z,c*(.94+.12*rng.randf()))
			var green=["51672d","647639","86923d","738635"]
			sheet.set_pixel(32+x,32+z,Color(green[rng.randi()&3]) if x<21 else Color.WHITE)
	sheet.generate_mipmaps()
	# Same opaque wood as in flight. The orthographic lens can also
	# bind this shader to the shared atmospheric volume.
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
#include "res://materials/harvest_light.gdshaderinc"
uniform sampler2D bark:source_color,filter_nearest_mipmap,repeat_enable;
void fragment(){
	ALBEDO=texture(bark,UV).rgb*COLOR.rgb;
	if(!IN_SHADOW_PASS && clouds_enabled && field_sun.w>0.){
		vec3 world_pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		ALBEDO*=harvest_light(world_pos,mat3(INV_VIEW_MATRIX)*NORMAL);
	}
	ROUGHNESS=1.;
}"""
	mat.set_shader_parameter("bark",ImageTexture.create_from_image(sheet))

func piece(x,y,z,w,h,d,kind=BARK,tint="ffffff",upright=false):
	var center=Vector3(x,y,z)
	var dims=Vector3(w,h,d)
	var tone=Color(tint).srgb_to_linear()
	for i in block[Mesh.ARRAY_INDEX]:
		var normal=block[Mesh.ARRAY_NORMAL][i]
		var point=block[Mesh.ARRAY_VERTEX][i]
		var p=point*dims
		# The box normals have been octahedrally compressed. A component
		# near zero is not a reliable test for facing along this axis.
		var front=absf(normal.z)>.5
		var longitudinal=Vector2(p.y,p.x if front else p.z) if upright else Vector2(p.x,p.y if front else p.z)
		var cut=absf(normal.y)>.5 if upright else absf(normal.x)>.5
		var uv=Vector2(32,16)+longitudinal*16.
		if cut:
			var q=Vector2(point.x,point.z) if upright else Vector2(point.y,point.z)
			uv=Vector2(12,44)+q*8.
		if kind==LICHEN:uv=Vector2(42,44)+longitudinal*16.
		if kind==WHITE:uv=Vector2(58,48)
		if rooted:
			# Damp bark at the foot, pale sun-cured splinters on top.
			var depth=smoothstep(-.025,.29,center.y+p.y)
			var foot=Color(.43,.49,.37).lerp(Color.WHITE,depth)
			if cut and kind==BARK:foot*=Color(.93,.94,.88)
			st.set_color(tone*foot)
		else:st.set_color(tone)
		st.set_uv(uv/64.)
		st.set_normal(normal)
		st.add_vertex(center+p)

# Root buttresses slope into the turf. Keep every point inside a .5 m
# radius so even a diagonal stump cannot hang over a terrace edge.
func spur(side:int,shift:float,height:float,reach:float,width:float):
	var basis=Basis(Vector3.UP,side*PI*.5)
	for i in block[Mesh.ARRAY_INDEX]:
		var n=block[Mesh.ARRAY_NORMAL][i]
		if n.y<-.5 or n.x<-.5:continue
		var q=block[Mesh.ARRAY_VERTEX][i]
		var end=q.x>0.
		var h=.048 if end else height
		var pos=Vector3(reach if end else .189,h if q.y>0. else -.048,shift+q.z*width*(.74 if end else 1.))
		if n.y>.5:n=Vector3(height-.048,reach-.189,0.).normalized()
		var uv=Vector2(pos.x,pos.z if n.y>.5 else pos.y)
		var tint=Color("e4cb92") if end else Color("af987d")
		if q.y<0.:tint=Color("716448")
		st.set_color(tint.srgb_to_linear())
		st.set_normal(basis*n)
		st.set_uv((Vector2(26.+side*5.,13.)+uv*16.)/64.)
		st.add_vertex(basis*pos)

# Bracket fungi grow from the bark. Use the white swatch in the
# existing sheet with flat rings of ochre and a pale, scalloped rim.
var graft_depth=0.
func fan_face(a,b,c,colour):
	var normal=(c-a).cross(b-a).normalized()
	st.set_normal(normal)
	var pigment=Color(colour).srgb_to_linear()
	st.set_uv(Vector2(58,48)/64.)
	for point in [a,b,c]:
		var stain=smoothstep(.014,.092,point.z-graft_depth)
		st.set_color(pigment*Color(.36,.245,.18).lerp(Color.WHITE,stain))
		st.add_vertex(point)

func bracket(u,y,d,r,warm):
	var outline=[Vector2(-1.,0.),Vector2(-.87,.65),Vector2(-.46,.93),Vector2(.46,1.),Vector2(.96,.56),Vector2(1.,.0)]
	graft_depth=d
	var root=Vector3(u,y,d)
	var crown=root+Vector3.UP*r*.23
	var gill=root-Vector3.UP*r*.28
	for i in outline.size()-1:
		var p=root+Vector3(outline[i].x,0.,outline[i].y)*r
		var q=root+Vector3(outline[i+1].x,0.,outline[i+1].y)*r
		var a=crown.lerp(p,.68)
		var b=crown.lerp(q,.68)
		var h=p-Vector3.UP*r*.119
		var k=q-Vector3.UP*r*.119
		fan_face(crown,b,a,"a84823" if warm else "875039")
		var coat="d9823d" if warm else "c1824b"
		fan_face(a,b,q,coat)
		fan_face(a,q,p,coat)
		fan_face(p,q,k,"ffe2a0")
		fan_face(p,k,h,"ffe2a0")
		fan_face(gill,h,k,"937044")

func build(id,patch=-1):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if id==13:
		piece(0,.166,0,2.414,.448,.454,BARK,"dfd3c3")
		piece(-.28,.421,-.01,.956,.107,.409,LICHEN)
		piece(.472,.426,-.022,.172,.271,.162,BARK,"d8c7ad",true)
		# Broken bark, low shadow under a lip of damp moss, one old branch.
		piece(-.888,.391,.057,.267,.053,.304,LICHEN,"cecbb8")
		piece(-.409,.322,.229,.51,.158,.053,LICHEN,"d8d3bf")
		piece(.838,.353,.214,.576,.086,.065,BARK,"bb9978")
		piece(.509,.545,-.032,.106,.122,.139,BARK,"ffedcf",true)
		if patch<0:
			for i in 2:
				var u=-.85+i*.119
				piece(u,.147+i*.076,.267,.193,.071,.139,WHITE,"d2af83")
				piece(u,.173+i*.076,.273,.2,.054,.145,WHITE,"a5552d")
		elif patch==1:
			bracket(-.988,.156,.195,.102,false)
			bracket(-.812,.226,.205,.149,true)
			bracket(-.646,.302,.223,.089,true)
		elif patch==2:
			bracket(.436,.164,.211,.158,false)
			bracket(.317,.246,.197,.089,false)
	else:
		piece(0,.126,0,.49,.538,.487,BARK,"ffffff",true)
		piece(-.16,.293,.14,.196,.275,.214,BARK,"efe6cd",true)
		piece(.198,.196,-.082,.116,.418,.294,BARK,"cbb89d",true)
		for i in 3:
			piece(.065*i-.104,.395+.027*(i%2),-.216,.066,.079+.053*(i%2),.063,BARK,"f5e5d4",true)
		for s in [-1,1]:
			piece(.229*s,.068,.125*s,.191,.227,.171,BARK,"ccbeb1",true)
		piece(-.227,.092,-.166,.163,.252,.181,LICHEN)
		piece(-.214,.244,-.144,.131,.065,.141,LICHEN)
		if rooted:
			spur(0,-.091,.181,.362,.164)
			spur(2,-.115,.265,.438,.159)
			spur(3,.122,.102,.427,.117)
		if patch==1:
			bracket(.114,.215,.224,.136,false)
			bracket(.039,.291,.225,.074,true)
	if litter:
		# Decayed material is a few centimetres thick and enters the
		# soil. Break up the straight line where the trunk meets turf.
		if id==16:
			piece(.048,.017,.241,.214,.081,.172,LICHEN,"bfc284")
			piece(-.204,.005,-.212,.248,.049,.167,LICHEN,"8e8047")
			piece(.262,.018,-.165,.132,.073,.239,LICHEN,"d8cc85")
		else:
			piece(-.64,.02,.197,.608,.129,.232,LICHEN,"867453")
			piece(.30,.037,-.203,.707,.167,.185,LICHEN,"adac79")
			piece(.82,.018,.242,.437,.12,.132,BARK,"b79f83")
	st.index()
	var arr=st.commit_to_arrays()
	var mesh=ArrayMesh.new()
	# Only the first three shapes need to survive past the herb layer.
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.039:arr[Mesh.ARRAY_INDEX].slice(0,108)})
	mesh.surface_set_material(0,mat)
	return mesh

static func clear_span(v,x,z,y,dx,dz):
	# Resolve collisions inside a single reproducible stream packet.
	# Never depend on which neighbouring 50 m cell became visible first.
	if dx and posmod(x,50) in [0,49]:return false
	if dz and posmod(z,50) in [0,49]:return false
	for s in [-1,1]:
		var j=v.index(x+s*dx,z+s*dz)
		if v.land[3*j]!=1 or v.land[3*j+2]==255 or v.top[j]!=y:return false
	return true

static func drop(v,x,z,y,groups):
	var bits=hash(Vector2i(x,z))
	var along_z=(bits&1)!=0
	if not clear_span(v,x,z,y,0 if along_z else 1,1 if along_z else 0):
		along_z=not along_z
		if not clear_span(v,x,z,y,0 if along_z else 1,1 if along_z else 0):return
	var spin=1 if along_z else 0
	var skew=((bits>>2)&15)*.014-.105
	var length=.838+float((bits>>7)&15)*.012
	var radius=.79+float((bits>>12)&15)*.018
	var tr=Basis(Vector3.UP,spin*.5*PI+(bits&2)*.5*PI+skew).scaled_local(Vector3(length,radius,radius))
	if not groups.has(13):groups[13]=[]
	groups[13].append(Transform3D(tr,Vector3(x+.5,y,z+.5)))

static func space(groups,plants=null):
	if not groups.has(13):return
	var slots={}
	var logs=[]
	for tr in groups[13]:
		var a=Vector3i((tr*Vector3.LEFT).floor())
		var b=Vector3i(tr.origin.floor())
		var c=Vector3i((tr*Vector3.RIGHT).floor())
		if slots.has(a) or slots.has(b) or slots.has(c):continue
		slots[a]=true
		slots[b]=true
		slots[c]=true
		logs.append(tr)
	groups[13]=logs
	if groups.has(16):
		groups[16]=groups[16].filter(func(t):return not slots.has(Vector3i(t.origin.floor())))
		if groups[16].is_empty():groups.erase(16)
	if plants==null:return
	# Flatten grass rooted under either end of a fallen trunk. The middle
	# cell is already free. Per-batch lookup only, no change to RNG or count.
	for kind in plants:
		var records:PackedFloat32Array=plants[kind]
		for i in range(0,records.size(),16):
			var root=Vector3i(floori(records[i+3]),floori(roundf(records[i+7]*2.)*.5),floori(records[i+11]))
			if slots.has(root):
				records[i+5]*=.11
				for lane in [0,2,8,10]:records[i+lane]*=.67
