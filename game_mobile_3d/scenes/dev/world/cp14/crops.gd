extends Node3D
## CP14 crops. The guide polylines define the drills, the baked one-metre
## plot ID vetoes roots on paths, pad edges, ditches and neighbouring plots.
const Rows=preload("../corn_rows.gd")
const Kit=preload("crops_kit.gd")
const STEP={"corn":.72,"sun":.84,"soy":.72,"berry":.93,"clover":.91,
	"veg":.84,"violet":.70,"red":.74,"melon":1.63,"pumpkin":1.55,
	"hay":.87,"straw":.71,"pasture":.82,"fallow":1.13}
const CELL=32.
var terrain
var plots=[]
var meshes={}
var orchards=PackedVector3Array()
var counts={}
var last=Vector2.INF
var previous=-1
var waiting=[]
var active_style=""
var active_date=false

func build(_plan,land):
	terrain=land
	var g=land.flora
	var kit=Kit.new()
	# Keep the lab wind, canopy occlusion, night fill, mist, cloud receiver
	# and post-outbreak uniforms in the existing leaf_materials() path.
	if not g.corn_mat:
		# Keep the optional 'corn=old' control and F7 comparisons usable.
		g.corn_models["old"]=g.herbs[7]
		g.corn_mat=ShaderMaterial.new()
		g.corn_mat.shader=preload("../corn.gdshader")
		g.corn_mat.set_shader_parameter("corn_sheet",preload("../corn_kit.gd").new().paint())
	g.wheat_mat=g.corn_mat.duplicate()
	g.wheat_mat.set_shader_parameter("wheat",true)
	g.wheat_mat.set_shader_parameter("corn_sheet",kit.paint())
	for key in STEP:
		meshes[key]=kit.crop(key,g.wheat_mat,false)
		meshes[key+"_far"]=kit.crop(key,g.wheat_mat,true)
	meshes.hay=g.harvest.windrow(g.mat)
	var layout=land.layout
	for i in layout.fieldsOrder.size():
		var id=layout.fieldsOrder[i]
		var key=layout.plots[id].crop
		counts[id]=0
		var groups={}
		var j=0
		for row in layout.rowGuides[i]:
			var points=PackedVector2Array()
			for pair in row.coordinates:points.append(Vector2(pair[0],pair[1])+Vector2(land.offset))
			sow(points,i+1,key,id,j,groups)
			j+=1
		for cell in groups:
			var rows=groups[cell]
			var far=batch(pack(rows,key,true,false),key,true)
			far.name=id+"_%d_%d"%[cell.x,cell.y]
			add_child(far)
			# The packed CPU records cost 64 B/plant. Upload one buffer
			# when a stand enters range instead of resowing in the frame.
			var drill=pack(rows,key,false,false)
			var lodged=pack(rows,key,false,true) if key=="corn" else drill
			plots.append({"center":Vector2(cell)*CELL+Vector2.ONE*CELL*.5,
				"drill":drill,"lodged":lodged,"key":key,"far":far,"near":null})

func sow(points:PackedVector2Array,number:int,key:String,id:String,row:int,groups:Dictionary):
	var wood=key=="apple" or key=="pear"
	var step_m:float=5.5 if wood else STEP[key]
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(id)*127+row
	var along=rng.randf_range(.15,.85)*step_m
	var bale=rng.randf_range(8.,19.)
	var paired=key in ["corn","soy","sun","veg","violet","red","berry","straw","clover"]
	var wild=key in ["pasture","fallow","clover"]
	for i in range(1,points.size()):
		var length:=points[i-1].distance_to(points[i])
		var axis:=points[i-1].direction_to(points[i])
		var normal=axis.orthogonal()
		var angle=-axis.angle()
		while along<length:
			var p=points[i-1]+axis*along
			along+=step_m
			if wood:
				if plant_tree(p,number,key=="pear",rng):counts[id]+=1
				continue
			if key=="hay" and bale<=0.:
				terrain.flora.harvest.store(terrain,floorf(p.x)+.5,floorf(p.y)+.5,angle+PI*.5)
				bale=rng.randf_range(27.,44.)
				continue
			bale-=step_m
			var lanes=4 if key=="pasture" else 3 if key=="clover" else 2 if paired else 1
			for n in lanes:
				var side=(float(n)-.5)*.87 if paired else 0.
				if wild:side=(float(n)-.5*(lanes-1))*1.1+rng.randf_range(-.55,.55)
				if key=="fallow":side*=2.36
				var q:Vector2=p+normal*(side+rng.randf_range(-.076,.076))+axis*(n*.14+rng.randf_range(-.08,.08))
				var idx:int=terrain.index(q.x,q.y)
				if terrain.plot_index[idx]!=number:continue
				var cell=Vector2i((q/CELL).floor())
				if not groups.has(cell):groups[cell]=PackedVector4Array()
				var yaw:float=rng.randf_range(-.24,.24) if key=="sun" else angle+rng.randf_range(-.12,.12)
				if wild:yaw=rng.randf_range(-PI,PI)
				if key in ["melon","pumpkin"]:yaw+=rng.randf_range(-.48,.48)+PI*(rng.randi()&1)
				groups[cell].append(Vector4(q.x,terrain.top[idx],q.y,yaw))
				counts[id]+=1
		along-=length

func plant_tree(p:Vector2,number:int,pear:bool,rng)->bool:
	var pt=p.floor()+Vector2(.5,.5)
	for v in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		if terrain.plot_index[terrain.index(pt.x+v.x,pt.y+v.y)]!=number:return false
	var base=Vector3(pt.x,terrain.ground(pt.x,pt.y),pt.y)
	for other in orchards:
		if base.distance_squared_to(other)<19.:return false
	var g=terrain.flora
	var tile=Vector2i((pt/50.).floor())*50
	var stand=g.catalog[tile]
	var species=9 if pear else 8
	if not stand.has(species):stand[species]=[]
	var spread=rng.randf_range(.74,.89) if pear else rng.randf_range(.87,1.01)
	var height=rng.randf_range(.98,1.16) if pear else rng.randf_range(.78,1.)
	var transform_tree=Transform3D(Basis(Vector3.UP,rng.randi_range(0,3)*PI*.5).scaled(Vector3(spread,height,spread)),base)
	stand[species].append(transform_tree)
	g.stands[tile].append(transform_tree)
	orchards.append(base)
	return true

func pack(rows:PackedVector4Array,key:String,far:bool,aged:bool)->PackedFloat32Array:
	var corn=key=="corn" and not far
	var stride=3 if far and rows.size()>5 else 1
	var transforms=[]
	for i in range(0,rows.size(),stride):
		var row=rows[i]
		var p=Vector3(row.x,row.y,row.z)
		var dice=hash(Vector2i(roundi(row.x*7),roundi(row.z*7)))&65535
		var h=.82+.30*float(dice&255)/255.
		var w=.91+.17*float(dice>>8)/255.
		if key=="hay" and not far:h=1.16
		if key in ["pumpkin","melon"]:
			w*=.86+float((dice>>4)&15)*.023
			h*=w
		if key in ["clover","pasture","fallow"]:
			var patch=sin(p.x*.72+p.z*.29)*.5+.5*cos(p.z*1.21)
			h*=.95+.59*patch
			w*=1.09+.24*patch
		if far:w*=1.55
		if key=="fallow" and not far and dice%4==0:continue
		var tr=Transform3D(Basis(Vector3.UP,row.w).scaled_local(Vector3(w,h,w)),p)
		transforms.append(tr)
	if corn:transforms=Rows.arrange(transforms,aged)
	var data=PackedFloat32Array()
	data.resize(16*transforms.size())
	for i in transforms.size():
		var tr:Transform3D=transforms[i]
		var p=16*i
		var axes=tr.basis.transposed()
		for j in 3:
			var r=p+4*j
			data[r]=axes[j].x
			data[r+1]=axes[j].y
			data[r+2]=axes[j].z
			data[r+3]=tr.origin[j]
		var dye=Rows.pigment(tr.origin,aged)
		if not corn:
			dye.b=clampf(.45*dye.r+.43+.16*sin(tr.origin.x*.27+tr.origin.z*.16),.12,1.)
			dye.g*=.6
		data[p+12]=dye.r
		data[p+13]=dye.g
		data[p+14]=dye.b
		data[p+15]=dye.a
	return data

func batch(data:PackedFloat32Array,key:String,far:bool):
	var group=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=terrain.flora.herbs[7] if key=="corn" and not far else meshes[key+("_far" if far else "")]
	mm.instance_count=data.size()/16
	if mm.instance_count>0:mm.buffer=data
	group.multimesh=mm
	group.extra_cull_margin=.6
	if far or key in ["fallow","straw","pasture","clover","hay"]:
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return group

func refresh(at:Vector3,aged:bool,overview:bool):
	if not visible:return
	var point=Vector2(at.x,at.z)
	var g=terrain.flora
	var changed=active_style!=g.corn_style or active_date!=aged
	if changed or previous!=int(overview) or last.distance_squared_to(point)>16.:
		# These strips own their near/far handoff. Distance to a high
		# orthographic lens must never suppress the map's far layer.
		if g.corn_mat:g.corn_mat.set_shader_parameter("ranged",false)
		g.wheat_mat.set_shader_parameter("ranged",false)
		last=point
		active_style=g.corn_style
		active_date=aged
		previous=int(overview)
		waiting.clear()
		for plot in plots:
			var d=point.distance_squared_to(plot.center)
			var near=not overview and d<(88.*88. if plot.near else 72.*72.)
			if plot.near and (not near or (changed and plot.key=="corn")):
				plot.near.free()
				plot.near=null
			if near and not plot.near:waiting.append([d,plot])
			plot.far.visible=not plot.near and (overview or d<305.*305.)
		waiting.sort_custom(func(a,b):return a[0]<b[0])
	var start=Time.get_ticks_usec()
	while not waiting.is_empty():
		var plot=waiting.pop_front()[1]
		plot.near=batch(plot.lodged if aged else plot.drill,plot.key,false)
		add_child(plot.near)
		plot.far.hide()
		if Time.get_ticks_usec()-start>1150:break
