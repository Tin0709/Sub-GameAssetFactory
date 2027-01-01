extends "res://scenes/dev/architecture/creek/living.gd"
## One hand-authored lot. Per-level masks keep all collision and shadow geometry live.
const SunMap=preload("res://scenes/dev/architecture/creek/daylight.gd")
const Fade=preload("res://scenes/dev/architecture/creek/cover.gd")
const H:=3.2
const NAMES:=["Miller","Laurel","Hawkins"]
var plants:=preload("res://scenes/dev/architecture/creek/foliage.gd").new()
var style:=0
var width:=5.7
var depth:=4.9
var paint:="ac5943"
var trim:="ffeccc"
var accent:="30544e"
var paper:="dfd4b4"
var cover:=Fade.new()
var storey:=Fade.new()
var upper:ShaderMaterial
var field:Image
var high_field:Image
var aged:=false
var window_exposed:=false
var glazed_return:=Rect2()
var street_hinge_right:=false
var dusk:=0.
var cut:=false
# Optional street-side threshold. The original footprint controls all
# other approaches, including the porch in standalone building reviews.
var porch_sill:=INF
var low:=false
var floor_index:=0
var lamps_at:=[[],[]]
var rooms:=[]
var stops:=[]
var shots:=[]
var entrance:=0.
var glass_above:=Node3D.new()
var floor_y:=0.
var interior_shown:=true
var bevel_batches:Array[MultiMesh]=[]
var allow_lod:bool=not "--full-bevel" in OS.get_cmdline_user_args()

func build(index:int)->void:
	style=index
	name=NAMES[index]
	width=[5.7,5.15,5.5][style]
	depth=[4.9,4.5,5.6][style]
	paint=["ae5d46","eddaad","75949d"][style]
	accent=["2e564c","476953","723c36"][style]
	paper=["e2d4b5","f1ddb5","cad7c9"][style]
	entrance=[-.68,.12,0.][style]
	cover.footprint=Rect2(-width,-depth,width*2,depth*2+.24)
	joint_span=24
	joint_origin=Vector3(12,1,12)
	begin()
	add_child(glass_above)
	if style==0:ranch()
	if style==1:porch_home()
	if style==2:colonial()
	garden()
	if "--cp04-shell" not in OS.get_cmdline_user_args():
		furnish()
		mementos()
	decay()
	yards()
	for panes in [layers.glass,glass_above]:batch_glass(panes)
	finish()
	# Private batches, shared meshes. Switch only at the interior range boundary.
	for group in layers.values():
		for child in group.get_children():
			if child is MultiMeshInstance3D and child.multimesh.mesh==chamfer:
				bevel_batches.append(child.multimesh)
	var wild:Node3D=layers.greenery
	plants.planting=planting
	plants.setup(self)
	wild.reparent(layers.greenery)
	condition(false)
	field=SunMap.bake(illumination.bind(0))
	use_light(mat,field)
	cover.setup(mat,[layers.roof])
	if style==2:
		upper=mat.duplicate()
		high_field=SunMap.bake(illumination.bind(1))
		use_light(upper,high_field)
		upper.set_shader_parameter("loft",true)
		for key in ["up","decor_up"]:
			if not layers.has(key):continue
			for part in layers[key].get_children():part.material_override=upper
		storey.channel="upper_fade"
		storey.setup(upper,[layers.up,layers.decor_up] if layers.has("decor_up") else [layers.up])
	mat.set_shader_parameter("residence",true)
	print("HOME ",name," parts=",count," batches=",shared_batches.size()-1," hit=",solid.get_child_count())

func batch_glass(parent:Node3D,bulbs:=PackedColorArray())->void:
	var panes:=parent.get_children()
	if panes.is_empty():return
	var batch:=MultiMesh.new()
	batch.mesh=BoxMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=not bulbs.is_empty()
	assert(bulbs.is_empty() or bulbs.size()==panes.size())
	batch.instance_count=panes.size()
	for i in panes.size():
		var pane_node:MeshInstance3D=panes[i]
		batch.set_instance_transform(i,pane_node.transform.scaled_local(pane_node.mesh.size))
		if not bulbs.is_empty():batch.set_instance_custom_data(i,bulbs[i])
		pane_node.free()
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.material_override=glass_mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)

func use_light(material,img)->void:
	material.set_shader_parameter("irradiance",ImageTexture.create_from_image(img))
	material.set_shader_parameter("use_zones",true)
	material.set_shader_parameter("use_spill",true)
	material.set_shader_parameter("spill_start",depth-.1)
	material.set_shader_parameter("envelope",Vector2(width,depth))
	material.set_shader_parameter("residence",true)

func illumination(x:float,z:float,level:int)->Color:
	var edge:=minf(width-absf(x),depth-absf(z))
	if edge<-.6 and z<depth:return Color(1,0,0,0)
	var sky:=.18+.47*exp(-maxf(0,edge)*.76)
	var fill:=.136
	for p:Vector2 in lamps_at[level]:fill+=.659/(1.+.685*p.distance_squared_to(Vector2(x,z)))
	var spill:=exp(-.44*(z-depth)*(z-depth)-.48*(x-entrance)*(x-entrance))
	return Color(sky,minf(.89,fill),spill,smoothstep(-.12,.25,edge))

func window_visibility()->float:
	return float(window_exposed)

func light_windows()->void:
	glass_mat.set_shader_parameter("room_glow",dusk*window_visibility() if not aged and mat.get_shader_parameter("circuit") in [null,0,1] else 0.)

func param(key:String,value)->void:
	if key=="night":
		dusk=value
		light_windows()
	mat.set_shader_parameter(key,value)
	if upper:upper.set_shader_parameter(key,value)

func condition(value:bool)->void:
	aged=value
	for key in ["wear","greenery","story"]:layers[key].visible=value
	param("power",not aged)
	light_windows()

func _process(dt:float)->void:
	cover.advance(cut,dt)
	if upper:
		storey.advance(low,dt)
		glass_above.visible=storey.amount<.45
		if layers.has("decor_up"):layers.decor_up.visible=interior_shown
	if not transitioning():set_process(false)

func transitioning()->bool:
	return cover.amount!=float(cut) or (upper!=null and storey.amount!=float(low))

func under_roof(f:Vector3)->bool:
	var inside:=cover.crosses(f)
	if style==2 and absf(f.x)<1.932 and f.z>depth and f.z<8.1:inside=true
	if style==0 and Rect2(5.5,-2.6,4.56,7.5).has_point(Vector2(f.x,f.z)):inside=true
	if style==1 and (Rect2(-5.5,4.,11.,3.21).has_point(Vector2(f.x,f.z)) or Rect2(-4.92,-7.85,3.22,3.622).has_point(Vector2(f.x,f.z))):inside=true
	return inside

func observe(loc:Vector3,follow:bool,force:bool,inspect_lower:bool,dist:float,close:bool,eye:Vector3)->void:
	var f:=to_local(loc)
	if f.y>2.35:floor_index=1
	if f.y<1.95:floor_index=0
	var inside:=under_roof(f)
	if follow and inside and f.z>porch_sill and f.y<1.1:inside=false
	cut=force or (follow and inside)
	low=upper!=null and ((follow and inside and floor_index==0) or (force and inspect_lower and not follow))
	if transitioning():set_process(true)
	plants.mat.set_shader_parameter("following",follow)
	plants.mat.set_shader_parameter("eye_distance",dist)
	param("cutaway",follow)
	param("eye_distance",dist)
	if glass_mat:
		var local_eye:=to_local(eye)
		var exposed:=not cut and (absf(local_eye.x)>width or absf(local_eye.z)>depth)
		if exposed and glazed_return.has_point(Vector2(local_eye.x,local_eye.z)) and local_eye.y<3.:
			exposed=false
		if exposed!=window_exposed:
			window_exposed=exposed
			light_windows()
		glass_mat.set_shader_parameter("following",follow)
		glass_mat.set_shader_parameter("eye_distance",dist)
	var show_inside:=cut or close or cover.amount>0.
	if interior_shown!=show_inside:
		interior_shown=show_inside
		if allow_lod:
			param("flat_lod",not show_inside)
			for batch in bevel_batches:batch.mesh=chamfer if show_inside else cube
		if layers.has("decor"):layers.decor.visible=show_inside
		if upper and layers.has("decor_up"):layers.decor_up.visible=show_inside

func room(p:Vector3)->String:
	if style==1 and p.z< -5.83 and p.z> -8.55 and absf(p.x+3.34)<1.6:return "Nhà giặt"
	if style==1 and p.z>4.53 and p.z<7.:return "Hiên"
	if style==0 and p.x>5.7 and p.x<10.1 and p.z<4.7 and p.z> -2.49:return "Hiên xe"
	if style==2 and absf(p.x)<.95 and absf(p.z)<2.69:return "Cầu thang"
	for entry in rooms:
		if entry[1]==floor_index and entry[0].has_point(Vector2(p.x,p.z)):return entry[2]
	if absf(p.x)<width and absf(p.z)<depth:return "Hành lang"
	return "Sân"

func zone(x,z,w,d,title,l:=0)->void:
	rooms.append([Rect2(x-w*.5,z-d*.5,w,d),l,title])
	lamps_at[l].append(Vector2(x,z))
	var prev:=layer
	layer="roof" if style!=2 or l==1 else "up"
	at(x,l*H,z)
	tag_item("ceiling","Đèn trần","light",str(title,l,"a" if z>0 else "b"),"base","residential.gd::zone")
	# Hanger terminates at the room-side slab, including the inter-storey slab.
	var soffit:float=H-.224 if style==2 and l==0 else 3. if style in [3,4] else 2.9655
	box(0,soffit-.045,0,.528,.09,.525,CORD,WOOD,.012)
	emitter(0,2.369,0,4.89,1.38,1)
	box(0,soffit-.1565,0,.414,.133,.415,BULB,CHINA,.034,1.45)
	end_item()
	layer=prev

func cladding(x:float,lo:float,hi:float,w:float)->void:
	if w<.001:return
	var h:=hi-lo
	var y:=(lo+hi)*.5
	box(x,y,0,w,h,.274,paint,BRICK if style==0 else WOOD)
	box(x,y,-.15125,w,h,.0285,paper,CLOTH)
	if lo==0.:box(x,.103,-.18975,w,.206,.0485,CEDAR,WOOD,.009)
	if style>0:
		for j in range(1,13):
			var yy:=j*.231
			if yy>lo and yy<hi:box(x,yy,.154,w,.039,.034,Color(paint).darkened(.121),WOOD,.008)

func facade(x,z,yaw:float,half:float,holes:Array)->void:
	at(x,floor_y,z,yaw)
	half-=.188 # clear between two 376 mm corner posts
	var last:=-half
	for opening in holes:
		var cx:float=opening[0]
		var w:float=opening[1]
		var door:bool=opening.size()==2
		var a:=cx-w*.5
		var b:=cx+w*.5
		var lo:float=0. if door else opening[2]
		assert(a>=last and b<=half)
		cladding((a+last)*.5,0,3.05,a-last)
		hit((a+last)*.5,1.5,0,a-last,3.,.29)
		cladding(cx,2.364,3.05,w)
		for s in [-1,1]:
			box(cx+s*(w*.5+.083),(lo+2.36)*.5,0,.191,2.36-lo,.463,trim,WOOD,.018,0.,true)
		box(cx,2.465,0,w+.488,.216,.486,trim,WOOD,.019)
		if door:
			var old:=frame
			# Hang service leaves on the jamb towards the blind wall.
			if yaw==90. or (yaw==0. and street_hinge_right):
				frame=old.translated_local(Vector3(b-.082,0.,0.)).rotated_local(Vector3.UP,-PI*.5)
			else:frame=old.translated_local(Vector3(a+.082,0.,0.)).rotated_local(Vector3.UP,-PI*.5)
			var dw:=w-.151
			base(dw/2.,1.162,0,dw,2.315,.107,accent,WOOD)
			for s in [-1,1]:
				for j in 2:box(dw*(.5+.208*s),.567+j*1.09,0,dw*.364,.922,.142,Color(accent).lightened(.061),WOOD,.014)
			box(dw-.111,1.,0,.099,.11,.239,"d7a865",METAL,.024)
			frame=old
		else:
			hit(cx,1.5,0,w,3.,.29)
			cladding(cx,0,lo,w)
			box(cx,lo,0,w+.48,.139,.581,trim,WOOD,.017)
			pane(cx,(lo+2.36)*.5,0,w,2.36-lo)
			if floor_y>0:layers.glass.get_child(-1).reparent(glass_above)
			box(cx,lo+(2.36-lo)*.5,0,w,.065,.123,trim,WOOD,.009)
			var n:=3 if w>2.2 else 2
			for j in range(1,n):box(a+w*j/n,(lo+2.36)*.5,0,.074,2.36-lo,.134,trim,WOOD,.008)
			if yaw==0. and w<2.3:
				for s in [-1,1]:
					var tx:float=cx+s*(w*.5+.396)
					box(tx,(lo+2.36)*.5,.207,.376,2.36-lo,.139,accent,WOOD,.016)
					for k in 6:box(tx,lo+.16+k*(2.06-lo)/5.,.289,.291,.076,.048,Color(accent).lightened(.094),WOOD,.008)
			if yaw==0.:
				box(cx,2.446,-.272,w+.59,.066,.071,WALNUT,WOOD,.01)
				for s in [-1,1]:
					for i in 3:box(cx+s*(.5*w-.123+i*.118),1.617,-.281-i%2*.061,.139,1.629,.107,[MOSS,"bc7351","66798a"][style] if i==1 else LINEN,CLOTH,.028)
		last=b
	cladding((last+half)*.5,0,3.05,half-last)
	hit((last+half)*.5,1.5,0,half-last,3.,.29)

func envelope(front:Array,rear:Array,left:Array,right:Array)->void:
	layer="up" if floor_y>0 else "walls"
	facade(0,depth,0.,width,front)
	facade(0,-depth,180.,width,rear)
	facade(-width,0,-90.,depth,left)
	facade(width,0,90.,depth,right)
	at(0,floor_y,0)
	for s in [-1,1]:
		for j in [-1,1]:box(width*s,1.538,depth*j,.376,3.079,.376,trim,WOOD,.016,0.,true)
		box(0,2.932,s*depth,width*2-.376,.225,.419,trim,WOOD,.015)
	if floor_y==0:
		box(0,-.177,0,width*2+.42,.29,depth*2+.42,"837769",BLOCK,.017)
		box(0,-.041,0,width*2-.12,.086,depth*2-.12,"bf8d61",WOOD,.003)
	else:
		for j in [-1,1]:
			base(j*3.175,-.112,0,4.65,.224,depth*2,"bc966f",WOOD,.004)
			base(0,-.112,j*4.1,1.7,.224,3.,"bc966f",WOOD,.004)
		for j in [-1,1]:box(0,-.113,j*depth,11.41,.241,.283,trim,WOOD,.01)

# A continuous run with any number of door openings. One panel between
# consecutive jambs. All spans and skirting use the same signed endpoints.
func wall_run(x:float,z:float,yaw:float,w:float,doors:Array,outside_end:=0,return_leg:=0)->void:
	at(x,floor_y,z,yaw)
	var top:=H-.224 if style==2 and floor_y==0 else 3.014-.097*.5
	var start:float=-w*.5
	for slot in doors.size()+1:
		var end:float=doors[slot]-.745 if slot<doors.size() else w*.5
		assert(end>start)
		base((start+end)*.5,top*.5,0,end-start,top,.162,paper,CLOTH,0.)
		var a:float=start+.1065 if slot>0 else start
		var b:float=end-.1065 if slot<doors.size() else end
		for side in [-1,1]:
			var lo:=a
			var hi:=b
			if doors.is_empty():
				lo+=-.162 if return_leg==side else .028
				hi-=.028
			if outside_end!=0 and slot==doors.size():
				hi+=.028 if outside_end==side else -.19
			if hi>lo:box((lo+hi)*.5,.095,side*.095,hi-lo,.182,.028,CEDAR,WOOD)
		if slot==doors.size():break
		var door:float=doors[slot]
		for k in [-1,1]:
			box(door+k*.745,1.133,0,.213,2.266,.28,CEDAR,WOOD,.014,0.,true)
		box(door,(2.496+top)*.5,0,1.49,top-2.496,.162,paper,CLOTH)
		box(door,2.381,0,1.821,.23,.322,HONEY,WOOD,.013)
		start=door+.745

func partition(x,z,yaw,w,door:=100.)->void:
	wall_run(x,z,yaw,w,[] if door>=90 else [door])

# A perpendicular wall stops at the rear face of its continuous cross piece.
func wet_corner(left:float,right:float,z:float)->void:
	var back:float=-depth+.1655
	var end:=z-.081
	wall_run(right,(end+back)*.5,90,end-back,[],0,1)
	wall_run((left+right+.081)*.5,z,0,right+.081-left,[0.],1)

func gable(x,z,half,span,base_y,rise,c,steps:int,hip:=0.,yaw:=0.)->void:
	layer="roof"
	at(x,base_y,z,yaw)
	var run:float=span/steps
	var dy:float=rise/steps
	for i in steps:
		var a:float=half-hip*i/steps
		for k in [-1,1]:
			var f:float=k*(span-run*(i+.5))
			box(0,dy*i,f,2*a,dy+.085,run,c,TAR,.014)
			box(0,dy*i+.017,f+k*(run*.5+.0395),2*a+.022,.076,.079,Color(c).lightened(.076),TAR,.011)
		# Project solid stepped infill directly onto the ceiling edge.
		# Small portico gables close to their own eave instead.
		var sill:float=(floor_y+3.0625-base_y) if yaw==0. else -.19
		var underside:float=dy*i-(dy+.085)*.5
		var wall_x:float=width if yaw==0. else half-.162
		if hip>0.:wall_x=minf(wall_x,a-.094)
		if underside>sill:
			for s in [-1,1]:
				for k in [-1,1]:
					box(s*wall_x,(sill+underside)*.5,k*(span-run*(i+.5)),.184,underside-sill,run,paint,WOOD)
	for k in [-1,1]:box(0,-.181,k*(span-.094),half*2+.04,.199,.213,trim,WOOD,.016)
	box(0,rise-dy*.54,0,(half-hip)*2+.134,.196,.319,Color(c).darkened(.142),TAR,.022)

func cap()->void:
	layer="roof"
	at(0,floor_y,0)
	box(0,3.014,0,width*2+.421,.097,depth*2+.421,trim,WOOD)

func ranch()->void:
	envelope([[-3.764,1.78,.95],[entrance,1.48],[2.934,3.28,.689]],[[-3.87,.829,1.31],[.917,.867,1.7],[3.75,1.761,.894]],[[-2.35,1.447,1.13],[2.49,1.474,1.13]],[[-2.4,1.804,.91],[1.51,1.41]])
	wall_run(-1.96,0,90,2.*(depth-.1655),[-1.232,1.215])
	partition(-3.78775,0,0,3.4935)
	wet_corner(-1.879,1.26,-1.923)
	cap()
	gable(0,0,6.29,5.51,3.223,1.861,"514c49",10,1.04)
	# Open carport tied into the eaves, shallow mono-pitch roof and masonry piers.
	at(0,0,0)
	for i in 5:box(6.247+.825*i,2.938-i*.07,1.05,.825,.197,7.434,"526568",RIB,.014)
	layer="outside"
	at(7.86,0,-.5)
	box(0,2.634,0,.96,.157,.273,IRON,METAL,.014)
	box(0,2.52,0,.88,.082,.211,BULB,GLAZE,.011,1.1)
	emitter(0,2.288,0,4.1,2.26,3)
	at(0,0,0)
	box(7.89,-.075,.982,4.021,.144,7.57,"aea398",STONE)
	for z in [-2.39,1.05,4.52]:
		base(9.679,.442,z,.476,.88,.476,paint,BRICK)
		box(9.679,.904,z,.532,.101,.53,trim,STONE,.011)
		base(9.679,1.756,z,.307,1.693,.307,trim,WOOD)
		box(7.82,2.51,z,4.04,.231,.28,trim,WOOD,.013)
	box(9.81,2.592,1.065,.23,.28,7.445,trim,WOOD,.015)
	base(7.63925,.447,-2.399,3.6035,.894,.213,paint,BRICK,0.)
	base(7.6815,1.669,-2.399,3.688,1.55,.213,paint,BRICK,0.)
	zone(2.21,2.586,7.912,4.58,"Phòng khách")
	zone(3.57,-2.77,4.43,4.313,"Bếp")
	zone(-.35,-3.411,3.212,2.97,"Phòng tắm")
	zone(-3.8,-2.45,3.84,4.83,"Phòng ngủ")
	zone(-3.8,2.45,3.84,4.83,"Phòng nhỏ")
	stops=[["Lối vào",-.68,6.2],["Phòng khách",.445,1.46],["Bếp",2.32,-2.87],["Phòng ngủ",-3.11,-1.27],["Phòng nhỏ",-3.07,1.384],["Phòng tắm",-.26,-2.588],["Hiên xe",7.88,1.52],["Vườn sau",-.7,-6.5]]
	shots=[["Mặt tiền",9,3,16,0,1.69,2],["Phòng khách",2.389,1.65,.158,3.237,.913,3.18],["Bếp",1.48,1.635,-.55,3.68,1.14,-4.53],["Phòng ngủ",-2.461,1.67,-.81,-3.997,.881,-3.647],["Phòng nhỏ",-2.45,1.58,.88,-4.22,1.12,3.77],["Phòng tắm",.53,1.598,-2.184,-.361,1.09,-4.2],["Xưởng",8.44,1.58,2.21,7.6,1.28,-2.25],["Cúp cá",8.01,1.513,-.168,7.96,1.32,-1.78]]

func garden()->void:
	layer="outside"
	at(0,0,0)
	var rear:=9.23
	var left:float=-7.79 if style==0 else -7.61
	var right:float=10.15 if style==0 else 7.65
	# Path follows the door rather than the lot centre.
	var end:=11.09
	for i in 6:
		var d:float=(end-depth)/6
		box(entrance,-.063,depth+(i+.5)*d,1.91,.132,d-.028,"c7b89f",STONE,.015)
	if style==0:
		for i in 4:box(7.865,-.058,5.536+i*1.583,4.153,.12,1.559,"b2aba0",STONE,.016)
	for i in 3:
		var w:float=right-left+.107 if i==0 else 12.2115
		at((right+left)/2 if i==0 else (left if i==1 else right),0,-rear if i==0 else -3.07075,0. if i==0 else 90.)
		hit(0,.488,0,w,1.,.14)
		for k in 2:box(0,.31+.45*k,0,w,.119,.107,CEDAR,WOOD,.009)
		var n:=ceili(w/.29)
		for j in n:
			if i==0 and j==0:continue
			var h:=.97+.026*sin(j*12.)
			box(-w/2+(j+.5)*w/n,.5*h,.083,.189,h,.083,trim if style==2 else HONEY,WOOD,.011,0.,true)
	at(entrance+1.84,0,10.527)
	base(0,.472,0,.16,1.11,.161,WALNUT,WOOD)
	box(0,1.09,0,.417,.316,.609,accent,METAL,.045)
	box(0,1.254,0,.287,.077,.596,accent,METAL,.021)
	box(0,1.087,.312,.384,.288,.036,IRON,METAL,.012)
	box(.226,1.279,.012,.038,.352,.043,RED,METAL)
	box(.226,1.422,.096,.046,.087,.189,RED,METAL,.008)
	at(0,0,0)
	for s in [-1,1]:
		for j in 4:
			var x:float=entrance+s*(1.824+j*.736)
			if absf(x)>width-.28:continue
			var z:=depth+(2.83 if style==1 else .812)
			for k in 3:
				box(x+cos(k*2.)*.236,.27+.05*sin(k*4),z+sin(k*2.)*.233,.497,.426+.246*cos(j+k),.452,["546535","6f8537","455e36","81923f","607639"][k],CLOTH,.043)

	# Gutter, bent shoe, wall lamp and address plate.
	for k in [-1,1]:
		var x:float=k*(width-.165)
		var ht:=3. if style!=2 else 6.2
		box(x,ht/2,depth+.23,.135,ht,.143,trim,METAL,.019)
		box(x,.118,depth+.403,.158,.149,.392,trim,METAL,.012)
		for j in 3:box(x,.341+j*ht*.403,depth+.231,.165,.046,.161,IRON,METAL)
	at(entrance+1.183,0,depth+.217)
	box(0,1.949,0,.218,.409,.238,IRON,METAL,.02)
	emitter(0,1.88,.357,3.85,1.31,3)
	box(0,1.938,.145,.193,.268,.182,BULB,GLAZE,.023,1.98)
	box(0,2.105,.103,.303,.079,.327,INK,METAL,.015)
	box(0,1.444,-.019,.432,.262,.126,accent,ink(50+style,WOOD))

func decay()->void:
	at(0,0,0)
	layer="wear"
	var litter:Array[Rect2]=[]
	for j in 32:
		var x:=rng.randf_range(-1.111,1.135)+entrance
		var z:=depth+rng.randf_range(.49,5.25)
		var w:=rng.randf_range(.064,.196)
		var mark:=Rect2(x-w*.5,z-.0575,w,.115)
		if litter.any(func(rect):return rect.intersects(mark)):continue
		litter.append(mark)
		var deck:=.003 if absf(x-entrance)<.95 else 0.
		if style==1 and z<7.:deck=.007
		deck=porch_surface(z,deck)
		box(x,deck+.0085,z,w,.017,.115,["966337","bf9446","6d5731"][j%3],CLOTH)
	layer="greenery"
	for k in 18:
		var x:=width-.62+.429*sin(k*.432)
		box(x,k*.139,depth+.289+.007*(k%2),.26,.252,.166,[MOSS,"476436","718742"][k%3],CLOTH,.029)
	layer="story"
	at(entrance-1.667,0,depth+1.21)
	if style==1:at(-3.73,0,6.03)
	if style==2:at(supply_x(),0,7.015)
	box(0,.302,0,.811,.59,.529,"966239",WOOD,.019)
	for j in 3:box(0,.149+j*.174,.273,.829,.114,.036,HONEY,WOOD,.006)
	for j in 3:
		box(-.26+j*.247,.731,0,.177,.268,.176,[WINE,MOSS,DENIM][j],METAL,.027)
		box(-.26+j*.247,.871,0,.179,.028,.179,SILVER,METAL,.009)
	box(.173,.6085,.175,.397,.023,.179,PAPERWHITE,CLOTH,.005)

func porch_surface(_z:float,y:float)->float:return y
func supply_x()->float:return 2.198

func furnish()->void:
	layer="decor"
	at(0,0,0)
	var wet:Vector4=[Vector4(-.35,-3.389,3.08,2.781),Vector4(.21,-2.958,2.427,2.673),Vector4(-3.342,-2.739,3.986,5.341)][style]
	box(wet.x,.005,wet.y,wet.z,.018,wet.w,"bfb9a5",TILE)
	if style==1:
		quilting()
		return
	if style==2:
		stargazing()
		return
	furnishing_slot="hall"
	at(-1.8415,1.748,2.939,90)
	landscape()
	furnishing_slot="lounge"
	at(-2.99,1.816,-.1185,180)
	landscape()
	at(1.604,0,.906,90)
	chest(.822,2)
	lamp(.691)
	at(3.113,0,2.53)
	quilt(0,0,3.951,2.808,WINE,LINEN)
	at(1.604,0,2.63,90)
	sofa(MOSS)
	at(3.055,0,2.602,90)
	table(1.313,.666,.455)
	mug(-.251,.456,0,LINEN)
	tag_item("journal","Sổ tay","decor",furnishing_slot,"base","residential.gd::furnish")
	box(.273,.478,.046,.353,.046,.239,DENIM,print_face(49,CLOTH,Faces.COVER))
	end_item()
	at(5.07,0,2.69,-90)
	crt()
	furnishing_slot="kitchen"
	at(3.829,0,-4.276)
	kitchen(MOSS,1.,.4585)
	at(3.518,0,-1.264)
	dining()
	furnishing_slot="master"
	at(-4.034,0,-3.43)
	bed(DENIM)
	at(-2.623,0,-4.187)
	chest(.81,2)
	lamp(.691)
	at(-4.698,0,-.562,180)
	wardrobe()
	furnishing_slot="child"
	at(-4.631,0,3.342,180)
	bed("b75d44",1.201)
	at(-3.146,0,4.052,180)
	chest()
	books(-.451,.934,0,5)
	at(-5.146,0,.919,90)
	table(1.15,.661,.791)
	computer(0,.791,0,true)
	at(-4.408,0,.919,90)
	chair(0,0)
	at(.022,0,-3.571)
	washroom(true)
	at(-1.423,0,-3.058,90)
	tub()
	furnishing_slot="garage"
	at(9.047,0,-.584,-90)
	laundry()
	at(8.45,0,-1.879)
	table(1.89,.756,.924)

func mementos()->void:
	if style!=0:return
	layer="decor"
	at(8.302,0,-1.993)
	furnishing_slot="workbench"
	tag_item("tools","Bảng dụng cụ","utility",furnishing_slot,"base","residential.gd::mementos")
	box(0,1.725,-.25,2.278,1.246,.109,WALNUT,WOOD,.012)
	for i in 5:
		var x:=.16+i*.2
		box(x,1.817,-.163,.064,.536-i*.042,.074,SILVER,METAL,.012)
		if i==0:box(x,2.062,-.135,.245,.112,.114,IRON,METAL,.014)
		elif i<3:
			for k in [-1,1]:box(x+.051*k,2.06-i*.021,-.135,.045,.099,.069,SILVER,METAL,.009)
		else:box(x,2.045-i*.021,-.135,.029,.143,.036,SILVER,METAL,.006)
		box(x,1.606+i*.021,-.135,.082,.214,.081,RED,METAL,.011)
	end_item()
	tag_item("toolbox","Hộp dụng cụ","utility",furnishing_slot,"base","residential.gd::mementos")
	box(.574,1.092,.294,.682,.336,.391,WINE,print_face(51,METAL,Faces.TILL))
	sculpt(Form.HANDLE,.574,1.327,.294,.338,.134,.067,IRON,METAL)
	end_item()
	# Half-repaired red radio, screws and open back on the workbench.
	at(8.287,.928,-1.654)
	tag_item("radio","Radio","utility",furnishing_slot,"base","residential.gd::mementos")
	box(0,.122,0,.383,.252,.189,IRON,print_face(54,METAL,Faces.TILL))
	box(-.322,.005,.013,.192,.018,.174,RED,print_face(57,METAL,Faces.TOP))
	var body=frame
	frame=frame.translated_local(Vector3(.144,.245,-.065)).rotated_local(Vector3.BACK,.41)
	box(0,.17,0,.014,.343,.014,SILVER,METAL)
	frame=body
	end_item()
	# Brass fish on a walnut plinth. Paired rods belong to two generations.
	at(7.84,.924,-1.898)
	tag_item("trophy","Cúp cá","decor",furnishing_slot,"base","residential.gd::mementos")
	box(0,.053,0,.509,.106,.224,CORD,print_face(58,WOOD))
	box(0,.187,0,.068,.168,.069,SUN,METAL)
	sculpt(Form.FISH,0,.352,0,.513,.271,.087,SUN,print_face(59,METAL,Faces.PAIR))
	end_item()
	for i in 2:
		at(9.185+i*.164,0,-1.35)
		tag_item("rod","Cần câu","utility",i,i,"residential.gd::mementos")
		sculpt(Form.ROD,0,1.2+i*.168,0,.053,1.6+i*.336,.053,IRON,print_face(60,METAL,Faces.WRAP))
		box(0,.296,0,.064,.592,.066,HONEY,print_face(61,WOOD,Faces.WRAP))
		box(0,.461,.051,.048,.043,.046,IRON,METAL)
		box(0,.475,.102,.119,.132,.079,RED,print_face(62,METAL))
		box(.061,.446,.149,.051,.033,.043,IRON,METAL)
		end_item()



func porch_home()->void:
	envelope([[-2.78,1.715,1.],[entrance,1.475],[3.14,1.576,1.]],[[-3.474,1.294,1.05],[.652,.633,1.71],[2.354,.883,1.32]],[[-2.34,1.32,.933]],[[-2.51,1.481,1.014],[2.39,1.441,1.]])
	wall_run(1.497,0,90,2.*(depth-.1655),[-1.627,.711])
	partition(3.28125,.358,0,3.4065)
	wall_run(-1.077,-3.01625,90,2.6365,[],0,-1)
	wall_run(.129,-1.617,180,2.574,[0.],-1)
	cap()
	gable(0,0,5.68,4.946,3.241,3.36,"456462",13)
	at(0,0,0)
	for i in 5:box(0,3.12-.1*i,4.89+i*.486,11.328,.151,.486,"41615d",RIB,.014)
	box(0,2.633,7.014,11.37,.179,.179,trim,WOOD,.009)
	layer="outside"
	base(-5.288,3.123,1.711,.819,6.31,1.25,"8f5844",BRICK)
	box(-5.288,6.297,1.711,.981,.229,1.394,"c6b39d",STONE,.021)
	box(-5.288,6.502,1.711,.679,.227,.809,"774739",BRICK,.019)
	for i in 10:box(0,-.044,4.78+i*.232,10.993,.102,.226,HONEY,WOOD,.006)
	for k in [-1,1]:
		for i in [1.283,3.304,5.317]:
			base(k*i,1.352,6.722,.239,2.702,.252,trim,WOOD)
			box(k*i,.356,6.722,.346,.718,.344,accent,WOOD,.01)
			box(k*i,2.412,6.722,.425,.153,.348,trim,WOOD,.013)
		hit(k*3.28,.516,6.722,4.17,1.,.16)
		for j in 15:box(k*(1.561+.249*j),.471,6.722,.077,.847,.083,trim,WOOD,.01,0.,true)
		for j in [.175,.938]:box(k*3.287,j,6.722,4.103,.101,.146,accent,WOOD,.012)
		furnishing_slot=str("entry",k)
		planter(k*1.521,0.,7.375)
	box(0,2.573,6.722,11.139,.203,.279,accent,WOOD,.017)
	# Split porch with a bench, hand rail and two pots.
	at(-3.369,0,5.355)
	tag_item("bench","Ghế hiên","living","porch","back","residential.gd::porch_home")
	legs(2.115,.651,.461)
	hit(0,.45,0,2.13,.91,.709)
	for i in 3:
		box(0,.461,-.188+.227*i,2.28,.092,.211,CEDAR,WOOD,.01)
		box(0,.649+i*.177,-.301,2.263,.15,.083,HONEY,WOOD,.009)
	for k in [-1,1]:
		box(.963*k,.74,-.341,.106,.632,.098,CORD,WOOD,.009)
		box(.963*k,.379,.03,.121,.087,.653,CORD,WOOD)
	end_item()
	at(3.971,0,5.452)
	furnishing_slot="porch"
	planter(0,0,0)
	# Separate wash house, approached from the backyard.
	at(-3.34,0,-7.193)
	box(0,-.077,0,3.043,.144,2.604,"988c7b",STONE)
	for k in [-1,1]:base(k*1.413,1.176,0,.174,2.43,2.577,paint,WOOD)
	base(0,1.17,-1.139,2.704,2.463,.181,paint,WOOD)
	base(-.817,1.161,1.112,1.111,2.479,.17,paint,WOOD)
	layer="roof"
	box(0,2.452,0,3.268,.171,2.79,"4a6561",RIB,.021)
	layer="outside"
	tag_item("detergent","Kệ nước giặt","utility","shed","base","residential.gd::porch_home")
	box(.599,1.361,-.823,1.078,.114,.451,CEDAR,WOOD,.011)
	for i in 3:box(.363+i*.233,1.568,-.775,.189,.304,.213,[MOSS,WINE,LINEN][i],ink(40,PLASTIC))
	end_item()
	zone(-2.,2.316,6.954,4.286,"Phòng khách")
	zone(-3.161,-2.329,4.19,4.911,"Bếp")
	zone(.209,-3.,2.55,2.943,"Phòng tắm")
	zone(3.316,-2.08,3.64,4.836,"Phòng ngủ")
	zone(3.32,2.411,3.642,4.025,"Phòng may")
	stops=[["Hiên",.16,5.65],["Lò sưởi",-2.53,3.591],["Bếp",-1.784,-2.48],["Phòng ngủ",2.62,-.853],["Phòng may",2.447,1.7],["Phòng tắm",.139,-2.29],["Sân trước",1.,8.642],["Nhà giặt",-2.647,-6.993]]
	shots=[["Hiên",-6.36,1.686,11.78,-.67,1.51,5.49],["Lò sưởi",-2.847,1.631,-.048,-3.258,1.068,2.567],["Bếp",-1.673,1.617,.116,-3.127,1.241,-4.188],["Phòng ngủ",1.94,1.449,-.235,3.862,.939,-3.792],["Phòng may",1.91,1.723,1.224,3.98,1.,3.717],["Phòng tắm",.287,1.515,-1.711,.18,.953,-3.874],["Chăn ghép",4.371,1.751,1.688,3.16,.752,2.965],["Ghế hiên",-1.222,1.46,6.079,-3.707,.966,5.386]]

func quilting()->void:
	furnishing_slot="lounge"
	at(-4.501,0,1.867,90)
	hearth()
	at(-1.592,0,2.131,-90)
	sofa(WINE,2)
	at(-2.819,0,2.121)
	quilt(0,0,2.32,2.828,"487879",BIRCH)
	table(.745,.78,.503)
	mug(0,.505,0,LINEN)
	furnishing_slot="kitchen"
	at(-2.656,0,-3.879)
	kitchen("829580",.94,.456)
	at(-3.105,0,-1.377,90)
	dining()
	at(.031,0,-3.181)
	washroom(true)
	# Wet-room rail, hand spray and inset grate.
	furnishing_slot="bath"
	at(1.3265,0,-2.407,-90)
	tag_item("shower","Vòi sen","bath",furnishing_slot,"base","residential.gd::quilting")
	box(0,1.437,0,.046,1.199,.05,SILVER,METAL,.008)
	for y in [.903,1.971]:box(0,y,-.043,.085,.079,.093,IRON,METAL,.011)
	box(0,1.977,.121,.064,.065,.228,SILVER,METAL,.01)
	box(0,1.921,.232,.233,.065,.193,IRON,METAL,.014)
	box(0,1.894,.232,.183,.023,.148,MILK,CHINA,.005)
	box(.071,1.,.072,.215,.079,.123,SILVER,METAL,.012)
	box(0,.015,.43,.169,.016,.193,IRON,METAL)
	for i in 4:box(0,.026,.372+i*.04,.142,.01,.017,SILVER,METAL)
	end_item()
	furnishing_slot="master"
	at(3.16,0,-2.923)
	bed("538581")
	at(4.566,0,-3.781)
	chest(.782,2)
	lamp(.691)
	at(4.057,0,-.119,180)
	wardrobe()
	furnishing_slot="shed"
	at(-3.879,0,-7.628)
	laundry()
	# A quilt from the same three fabrics as the bed, armchair and apron.
	furnishing_slot="sewing"
	at(3.341,0,3.433,180)
	table(2.41,1.028,.793)
	tag_item("sewing","Máy may","utility",furnishing_slot,"base","residential.gd::quilting")
	box(.509,.806,.008,1.008,.022,.696,LINEN,PATCHWORK,.004)
	box(-.566,.833,0,.893,.113,.481,INK,METAL,.02)
	box(-.877,1.093,0,.206,.51,.354,TEA_COLOR,METAL,.034)
	box(-.566,1.269,0,.817,.198,.308,TEA_COLOR,print_face(70,METAL))
	box(-.263,1.12,0,.144,.21,.253,TEA_COLOR,METAL,.025)
	box(-.26,.965,0,.025,.163,.04,SILVER,METAL)
	box(-.983,1.191,0,.081,.368,.357,CORD,METAL,.021)
	box(-.776,1.468,0,.096,.203,.1,WINE,print_face(63,CLOTH,Faces.COVER))
	end_item()
	chair(-.441,1.026)
	at(3.447,0,.936)
	chest(1.9)
	tag_item("fabric","Vải và chỉ","decor",furnishing_slot,"base","residential.gd::quilting")
	for j in 4:box(.273,.979+j*.087,0,.781,.087,.454,[WINE,BIRCH,MOSS,LINEN][j],print_face(43,CLOTH,Faces.COVER))
	for j in 5:box(-.68+.111*j,1.021,0,.093,.171,.107,[WINE,MOSS,BIRCH,LINEN,DENIM][j],print_face(63,CLOTH,Faces.COVER))
	end_item()
	at(3.471,1.96,.4765)
	landscape()
const TEA_COLOR:="2a615e"

func colonial()->void:
	for j in 2:
		floor_y=j*H
		envelope([[-3.26,1.96,.925],[0.,1.47] if j==0 else [0.,1.222,1.1],[3.68,1.76,.925] if j else [3.26,1.96,.925]],[[-3.88,.824,1.305],[0.,1.16,.991],[3.912,.841,1.682]],[[-2.753,1.337,1.039],[2.617,1.545,.996]],[[-2.614,1.57,.983],[2.502,1.427,1.063]])
		for k in [-1,1]:
			wall_run(2.394 if j and k==1 else k*1.235,0,90,2.*(depth-.1655),[-3.68,3.68])
		partition(-3.32525,0,0,4.0185)
		if j==1:
			partition(3.90475,0,0,2.8595)
			at(.918,H,0)
			hit(0,.53,0,.14,1.06,5.188)
			for n in 18:box(0,.513,(n-8.5)*.294,.099,1.07,.099,HONEY,WOOD,.013,0.,true)
			box(0,1.022,0,.172,.133,5.293,CEDAR,WOOD,.013)
			rooms.append([Rect2(1.,-4.67,1.436,9.33),1,"Hành lang"])
	cap()
	gable(0,0,6.062,6.146,6.446,3.51,"3f474f",14)
	at(0,0,0)
	layer="up"
	for k in [-1,1]:
		box(k*5.559,3.05425,0,.351,.2915,11.49,trim,WOOD,.012)
		box(0,3.05275,k*5.619,11.445,.2945,.343,trim,WOOD,.012)
		box(k*5.453,3.069,5.671,.361,.263,.36,trim,WOOD)
	front_porch()
	stairs()
	zone(0,4.126,2.536,2.894,"Sảnh")
	zone(0,-4.059,2.536,2.94,"Hành lang")
	zone(-3.421,2.77,4.173,5.42,"Phòng khách")
	zone(-3.421,-2.77,4.173,5.42,"Tắm và giặt")
	zone(3.421,-2.77,4.173,5.42,"Bếp")
	zone(3.421,2.77,4.173,5.42,"Phòng ăn")
	for s in [-1,1]:
		zone(0,4.057*s,2.536,2.94,"Chiếu nghỉ",1)
		zone(-3.421,2.77*s,4.173,5.42,"Phòng ngủ" if s>0 else "Phòng trẻ",1)
		zone(3.421,2.77*s,4.173,5.42,"Thiên văn" if s>0 else "Thư phòng",1)
	stops=[["Lối vào",0.,7.085],["Phòng khách",-2.383,3.846],["Bếp",1.959,-3.531],["Tắm và giặt",-2.307,-3.85],["Cầu thang",0.,3.74],["Phòng trẻ",-2.425,-3.894,H],["Phòng ngủ",-2.477,3.85,H],["Thiên văn",3.016,2.731,H]]
	shots=[["Cổng",8.,2.23,16.9,0.,3.542,4.87],["Cầu thang",0.,1.598,4.981,0.,2.24,-2.23],["Phòng khách",-1.809,1.57,4.559,-3.709,.94,1.721],["Bếp",2.054,1.613,.407,3.28,1.23,-5.12],["Phòng trẻ",-1.732,4.8,-4.404,-3.555,4.394,-1.513],["Phòng ngủ",-1.953,4.79,4.472,-3.825,4.213,.591],["Góc đọc",2.694,4.752,-4.919,3.78,4.14,-1.373],["Thiên văn",2.67,4.875,2.409,3.919,4.492,3.864]]

func front_porch()->void:
	gable(0,6.977,1.281,1.946,2.821,1.299,"4f5353",7,0.,90.)
	at(0,0,0)
	layer="outside"
	for k in [-1,1]:
		base(k*1.378,1.288,7.597,.296,2.58,.296,trim,WOOD)
		box(k*1.378,.203,7.597,.431,.399,.418,"918576",STONE,.021)
		box(k*1.378,2.497,7.597,.482,.17,.476,trim,WOOD,.017)
		box(k*1.39,2.651,6.639,.228,.222,2.172,trim,WOOD,.014)
	box(0,2.64,7.603,3.154,.234,.271,trim,WOOD,.021)

func stairs(offset_x:=0.)->void:
	layer="walls"
	at(offset_x,0,0)
	const N:=18
	const RUN:=5.2
	const STEP_D:=RUN/N
	for i in N:
		var z:=2.6-(i+.5)*STEP_D
		var y:=(i+1)*H/N
		box(0,y-.056,z,1.7,.112,STEP_D+.031,HONEY,WOOD,.012)
		box(0,y-.141,z+STEP_D*.44,1.657,.112,.041,WALNUT,WOOD,.004)
		for k in [-1,1]:
			box(.836*k,y+.417,z,.094,.868,.097,CEDAR,WOOD,.01)
	var theta:=atan2(H,RUN)
	var span:=Vector2(H,RUN).length()
	frame=Transform3D(Basis(Vector3.RIGHT,theta),Vector3(offset_x,H*.5,0))
	hit(0,-.096,0,1.704,.186,span)
	for k in [-1,1]:
		hit(.911*k,.421,0,.113,.989,span)
		box(.836*k,.828,-.486,.128,.132,span+.19,WALNUT,WOOD,.017)
		box(.782*k,-.147,0,.146,.213,span,CEDAR,WOOD,.013)

func stargazing()->void:
	furnishing_slot="lounge"
	var axis:=lounge_axis()
	at(axis,0,1.022)
	sofa("507578")
	at(minf(axis,-3.326),0,2.67)
	quilt(0,0,2.75,2.227,"665a67",LINEN)
	table(1.452,.764,.43)
	books(-.49,.43,.117,3)
	at(axis,1.954,.1185)
	landscape()
	at(axis,0,4.808,180)
	crt()
	at(-3.373,0,-4.264)
	washroom(true,0.,.017)
	at(-4.859,0,-1.817,90)
	tub()
	at(-2.089,0,-.715,180)
	laundry()
	furnishing_slot="kitchen"
	at(3.743,0,-4.956)
	kitchen("778ca0",.98,.479)
	at(4.782,0,-1.42,-90)
	chest(1.391)
	books(-.5,.935,.04,5)
	at(3.748,0,2.736)
	dining()
	furnishing_slot="dining"
	at(4.816,0,4.917)
	planter(0,0,0)
	layer="decor_up"
	furnishing_slot="master"
	at(-3.352,H,1.52)
	bed("b78553")
	at(-4.792,H,.792)
	chest(.817,2)
	lamp(.691,LINEN,true)
	at(-4.813,H,4.465,90)
	wardrobe()
	at(-3.524,H+1.71,.1185)
	landscape()
	furnishing_slot="child"
	at(-4.39,H,-1.574,180)
	bed(DENIM,1.22)
	at(-2.613,H,-.704,180)
	chest(1.363,2)
	books(-.56,.691,0,5)
	lamp(.691)
	at(-3.616,H,-3.826)
	quilt(0,0,1.814,1.251,MOSS,LINEN)
	tag_item("toys","Đồ chơi","decor",furnishing_slot,"base","residential.gd::stargazing")
	for i in 5:box(-.521+i*.163,.108,.231*sin(i*2.),.161,.168,.159,[WINE,MOSS,BIRCH,LINEN,DENIM][i],print_face(65+i,WOOD,Faces.WRAP))
	end_item()
	upper_east()

func lounge_axis()->float:return -3.491

func upper_east()->void:
	furnishing_slot="study"
	at(3.929,H,-.641,180)
	table(2.648,.811,.79)
	computer(.538,.79,0)
	books(-.991,.79,0,6)
	chair(.391,.869)
	at(4.669,H,-3.599,-90)
	sofa(WINE,1)
	furnishing_slot="observatory"
	at(4.723,H,1.063,-90)
	chest()
	books(-.434,.934,0,5)
	at(3.96,H,2.467)
	quilt(0,0,2.447,2.327,DENIM,BIRCH)
	at(3.846,H+.0232,4.002)
	# A brass telescope aimed out of the front bedroom over the gas station.
	tag_item("telescope","Kính thiên văn","decor",furnishing_slot,"base","residential.gd::stargazing")
	hit(0,.707,0,.888,1.562,.912)
	var tripod:=frame
	for k in 3:
		frame=tripod.rotated_local(Vector3.UP,k*TAU/3.).translated_local(Vector3(0,.618,.239)).rotated_local(Vector3.RIGHT,-.373)
		box(0,0,0,.095,1.34,.095,HONEY,WOOD,.014,0.,true)
		box(0,-.563,0,.121,.112,.121,IRON,METAL,.014)
	frame=tripod.translated_local(Vector3(0,1.273,0))
	box(0,0,0,.301,.271,.27,IRON,METAL,.027)
	frame=frame.translated_local(Vector3(0,.24,0)).rotated_local(Vector3.UP,.48).rotated_local(Vector3.RIGHT,-.373)
	box(0,0,0,.244,.234,1.046,"d69847",METAL,.053)
	for k in [-1,1]:box(0,0,k*.467,.283,.277,.091,IRON,METAL,.024)
	box(0,0,.523,.204,.204,.043,SKY,GLAZE,.012)
	box(0,0,-.62,.11,.11,.24,INK,METAL,.019)
	end_item()
	at(3.863,H+1.994,.138)
	tag_item("stars","Bản đồ sao","decor",furnishing_slot,"base","residential.gd::stargazing")
	box(0,0,0,2.27,1.479,.114,CEDAR,WOOD,.02)
	box(0,0,.059,2.105,1.324,.002,"ffffff",SKY_MAP)
	end_item()

func planting(f,stage:int)->void:
	for i in 22:
		var s:float=-1. if i%2 else 1.
		var x:float=entrance+s*(1.475+.336*(i/2))
		if absf(x)>width-.28:continue
		var z:=depth+(2.83 if style==1 else .812)
		if style==1 and absf(x)>3.36:continue
		if stage==0:
			f.shrub(Vector3(x,.012,z+.323*sin(1.37*i)),.544+.252*sin(4.49*i),i%3==0)
		else:f.shrub(Vector3(x*.78,0,z+.734*cos(i*1.8)),.414,i%4==0)
	for i in 12:
		var rear_x:float=-5.67+.491*i
		if style==1 and rear_x> -5.25 and rear_x< -1.42:continue
		f.shrub(Vector3(rear_x,0,-8.619+stage*.644),.56+.1*sin(i),i%2==1)

func yards()->void:
	layer="yard"
	at(0,0,0)
	# Narrow porch approach, varied foundation planting, masonry bed edging.
	for s in [-1,1]:
		var z:=depth+(2.83 if style==1 else .812)
		for j in 6:
			var x:float=entrance+s*(1.642+j*.569)
			if absf(x)>width-.182:continue
			box(x,.038,z+.511,.548,.237,.169,"9c8064",STONE,.023)
	# Small domestic plots beside the creek.
	for j in 2:
		at(2.181+2.128*j,0,-7.726)
		box(0,.031,0,1.665,.159,1.743,"714834",STONE,.009)
		for s in [-1,1]:
			box(s*.817,.114,0,.108,.211,1.854,CEDAR,WOOD,.012)
			box(0,.114,s*.871,1.526,.211,.094,CEDAR,WOOD)
		for i in 9:
			var x:=.485*(i%3-1)
			var z:=.487*(i/3-1)
			box(x,.225,z,.314,.231,.305,"47672d",CLOTH,.061)
			box(x-.046,.348,z,.251,.15,.248,"769139",CLOTH,.041)
			if (i+j)%3==0:box(x+.105,.357,z+.132,.146,.134,.138,WINE,CLOTH,.034)
	if style==1:
		at(2.72,0,-5.928)
		tag_item("line","Dây phơi đồ","utility","yard","base","residential.gd::yards")
		for s in [-1,1]:
			base(2.146*s,.974,0,.119,2.154,.113,CEDAR,WOOD)
		box(0,1.934,0,4.278,.029,.033,PAPERWHITE)
		for i in 5:
			var x:float=(i-2)*.753
			var ht:float=.762+.177*(i%3)
			sculpt(Form.CLOTHES,x,1.94-ht*.5,0,.653,ht,.034,[WINE,LINEN,DENIM,BIRCH,MOSS][i],print_face(44,CLOTH,Faces.PAIR))
			for k in [-1,1]:box(x+k*.235,1.916,0,.057,.171,.104,HONEY,WOOD,.009)
		end_item()
	if style==0:
		at(-3.623,0,-6.651)
		furnishing_slot="picnic"
		table(2.552,.892,.779)
		for k in [-1,1]:
			tag_item("bench","Ghế băng","living",k,"base","residential.gd::yards")
			box(0,.448,k*.849,2.513,.117,.332,CEDAR,WOOD,.015)
			for j in [-1,1]:box(.921*j,.224,k*.849,.107,.447,.233,HONEY,WOOD,.01)
			end_item()
		mug(-.62,.78,.16,CREAM)
		planter(.218,.784,0)
	if style==2:
		at(-3.961,0,-7.11)
		tag_item("swing","Xích đu","living","yard","base","residential.gd::yards")
		for k in [-1,1]:
			base(k*1.326,1.224,0,.14,2.471,.15,"597a74",METAL)
			box(k*.613,1.716,0,.033,1.583,.041,CORD)
		box(0,2.529,0,2.951,.169,.168,"415c57",METAL,.012)
		box(0,.923,0,1.389,.11,.418,WINE,WOOD,.021)
		end_item()
	layer="story"
	at([2.934,3.14,-3.26][style],0,depth+(.2735 if style==0 else .3185))
	for i in 2:
		var old:=frame
		frame=old.translated_local(Vector3(0.,1.24+i*.555,0.)).rotated_local(Vector3.BACK,(-.079 if i==0 else .091) if style==0 else (-.125 if i==0 else .196))
		box(0,0,0,[3.76,2.1,2.436][style],.179,.084,CEDAR,WOOD,.011)
		for k in [-1,1]:box(k*[1.72,.919,1.088][style],0,.046,.048,.053,.027,IRON,METAL)
		frame=old
