extends Node3D
## The Creek • composition masses only. Local façades look down +Z. Units = metres.
## Group by 32 m sectors so the player camera can reject off-screen geometry.
const PAVING="bbb6ab"
const ROAD="807f7d"
const LOT="9d9c97"
const TIMBER="785136"
const GLASS="596568"
const TRIM="eee0c2"
const TEAL="386367"
const RUST="984c37"
const SLATE="444549"
const INK="272834"
const BRICK="905744"
var rng:=RandomNumberGenerator.new()
var sectors:Dictionary={}
var exclusions:Array[Rect2]=[]
var solid:=StaticBody3D.new()
var buildings:=0
var roofs:Array[MultiMeshInstance3D]=[]
var roof:=false
var frame:=Transform3D.IDENTITY
var pole_positions:Dictionary={}
var arm_axes:Dictionary={}
var streets:Array[PackedVector2Array]=[]
var clay:=ShaderMaterial.new()
var contacts:=Image.create_empty(896,896,false,Image.FORMAT_R8)

func shade(x,z,w,d,fade:float,strength:float)->void:
	var p:=frame*Vector3(x,0,z)
	var c:=(Vector2(p.x,p.z)+Vector2.ONE*112)*4.
	var angle:=frame.basis.get_euler().y
	var half_size:=Vector2(w,d)*2.
	var r:=ceili(half_size.length()+fade*4)
	for j in range(maxi(0,int(c.y)-r),mini(896,int(c.y)+r+1)):
		for i in range(maxi(0,int(c.x)-r),mini(896,int(c.x)+r+1)):
			var delta:=((Vector2(i+.5,j+.5)-c).rotated(angle).abs()-half_size).max(Vector2.ZERO)
			var amount:=strength*(1.-smoothstep(0.,fade*4,delta.length()))
			if amount>contacts.get_pixel(i,j).r:contacts.set_pixel(i,j,Color(amount,0,0))

var country
var rural_exit:=false
var east_exit:=false
var campus_pad:=false
func start(seed_id:int,west_exit:=false,wide_review:=false)->void:
	rng.seed=seed_id
	add_child(solid)
	box(0,-.62,0,440,1,440,"76854f")
	wall(0,-.5,0,200,1,200)
	for s in [-1,1]:
		if s<0 and west_exit:
			# Follow Mill Road to its actual end at -114, retaining the town edge elsewhere.
			wall(-100,3,-41.25,1,8,118.5)
			if wide_review:
				# Carry the road's floor around the corner. A wall through
				# the review lot here used to split the larger buildings.
				wall(-107,-.5,41.,14,1,46)
				wall(-114,3,41.,1,8,47)
				wall(-100,3,82.,1,8,37.)
				for z in [18.,64.]:wall(-107,3,z,14,8,1)
			else:
				wall(-100,3,65.25,1,8,70.5)
				wall(-107,-.5,24,14,1,12)
				wall(-114,3,24,1,8,13)
				for z in [18.,30.]:wall(-107,3,z,14,8,1)
		elif s>0 and east_exit:
			wall(100,3,-59,1,8,82)
			wall(100,3,70.5,1,8,60)
			wall(159,-.5,-2,118,1,120)
			if rural_exit:
				for edge in [-139.,128.]:wall(262.,8.,edge,324.,34.,1.)
				wall(418,8.,-5.,1.,34.,280.)
				wall(100,5.,-121.,1.,24.,42.)
				wall(100,5.,115.,1.,24.,30.)
			else:
				for edge in [-62.,58.]:wall(159,3,edge,119,8,1)
				wall(218,3,-2,1,8,121)
		else:wall(s*100,3,0,1,8,201)
		wall(0,3,s*100,201,8,1)

func wall(x,y,z,w,h,d)->void:
	var part:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(w,h,d)
	part.shape=shape
	part.transform=frame.translated_local(Vector3(x,y,z))
	solid.add_child(part)

func box(x,y,z,w,h,d,color,angle:=0.)->void:
	var t:=frame*Transform3D(Basis(Vector3.UP,angle).scaled_local(Vector3(w,h,d)),Vector3(x,y,z))
	batch(t,Color(color))

var crown:=false
func batch(t:Transform3D,c:Color)->void:
	var cell:=Vector3i(floori(t.origin.x/32.),int(roof),floori(t.origin.z/32.))
	if not sectors.has(cell):sectors[cell]=[]
	sectors[cell].append(t)
	if crown:c.a=.5
	sectors[cell].append(c.srgb_to_linear())

var street_lights:=false
var street_daylight:=false
var paving_contact
func road_lighting()->void:
	# Bake the pool once after all contact marks. Anchored to existing utility poles.
	contacts.convert(Image.FORMAT_RG8)
	for pole:Vector2 in pole_positions:
		if pole.x< -40. or pole.x>63. or pole.y< -22.:continue
		var along:=Vector2(0,-1) if pole.y>25. else Vector2(.52,.854)
		place(pole.x,pole.y,rad_to_deg(atan2(along.x,along.y)))
		box(0.,6.19,1.27,.114,.119,2.54,"667274")
		box(0.,6.102,2.51,.647,.241,1.09,"49595a")
		box(0.,5.951,2.51,.561,.139,.912,Color(1.,.904,.676,.79))
		box(0.,6.13,0.,.293,.44,.296,"465152")
		var center:=(pole+along*2.51+Vector2.ONE*112.)*4.
		for j in range(int(center.y)-41,int(center.y)+42):
			for i in range(int(center.x)-41,int(center.x)+42):
				var c:=contacts.get_pixel(i,j)
				var d:=Vector2(i+.5,j+.5).distance_to(center)*.25
				c.g=maxf(c.g,(1.-smoothstep(1.2,10.,d))/(1.+d*d*.035))
				contacts.set_pixel(i,j,c)
	frame=Transform3D.IDENTITY

func finish()->void:
	if street_lights:road_lighting()
	var mesh:=BoxMesh.new()
	var base=preload("res://scenes/dev/architecture/street_massing.gdshader")
	if street_daylight:
		var lit=Shader.new()
		lit.code=base.code.replace("shader_type spatial;", "shader_type spatial;\n#define GAF_STREET_DAYLIGHT")
		clay.shader=lit
	else:
		clay.shader=base
	clay.set_shader_parameter("contacts",ImageTexture.create_from_image(contacts))
	mesh.material=clay
	contacts=null
	for cell:Vector3i in sectors:
		var data:Array=sectors[cell]
		var mm:=MultiMesh.new()
		mm.mesh=mesh
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.instance_count=data.size()/2
		var node:=MultiMeshInstance3D.new()
		for i in mm.instance_count:
			mm.set_instance_transform(i,data[2*i])
			mm.set_instance_color(i,data[2*i+1])
		node.multimesh=mm
		add_child(node)
		if cell.y==1:roofs.append(node)
	sectors.clear()

func reserve(x,z,w,d,margin:=1.2)->void:
	var pos:=frame*Vector3(x,0,z)
	var span:Vector3=frame.basis.x.abs()*w+frame.basis.z.abs()*d
	var size:=Vector2(span.x,span.z)
	exclusions.append(Rect2(Vector2(pos.x,pos.z)-size*.5,size).grow(margin))

func place(x,z,degrees)->void:
	frame=Transform3D(Basis(Vector3.UP,deg_to_rad(degrees)),Vector3(x,0,z))

func patch(x,z,w,d,color,level:float)->void:
	# Carry dirt, wheel tracks and crumbling verges through the opaque batch.
	# Reserve the gap above the wire tag. These are material IDs, not opacity.
	if color is String and color in ["ac9268","a38458","937a54","998657"]:
		var soil:=Color(color)
		soil.a=.986 if color=="937a54" else .968 if color=="998657" else .977
		color=soil
	elif street_daylight and color is String and minf(w,d)>.36:
		# Opaque street IDs. Asphalt (231/255) sits just below the
		# concrete tag (232/255), both above the luminaire range.
		# Keep line paint, grass, wooden platforms and walls unprinted.
		var tint:=Color(color)
		if color=="c6aa79" or (tint.s<.27 and tint.v<.87):
			if not paving_contact:paving_contact=preload("res://scripts/paving_contact.gd").new()
			paving_contact.add(frame,Vector2(x,z),Vector2(w,d),level)
			tint.a=235./255. if color=="c6aa79" else 232./255.
			if color in [ROAD,"696867"]:tint.a=231./255.
			color=tint
	box(x,level-.10,z,w,.2,d,color)

func lot(x,z,w,d,angle:=0.)->void:
	place(x,z,angle)
	patch(0,0,w,d,LOT,-.065)
	reserve(0,0,w,d,.3)
	frame=Transform3D.IDENTITY

func parking(x,z,n:int,angle:=0.)->void:
	place(x,z,angle)
	for i in n+1:
		box((i-n*.5)*2.85,-.049,0,.115,.014,5.25,"ebc165")
	frame=Transform3D.IDENTITY

func strip(a:Vector2,b:Vector2,width:float,kind:="main",lines:=true)->void:
	streets.append(PackedVector2Array([a,b]))
	var mid:=(a+b)*.5
	var run:=a.distance_to(b)
	place(mid.x,mid.y,-rad_to_deg((b-a).angle()))
	var main:=kind=="main"
	var gutter:=1.95 if main else .68 if kind=="side" else .0
	if gutter>0:patch(0,0,run+.25,width+2*gutter,PAVING,-.043)
	patch(0,0,run+.18,width,ROAD if kind!="lane" else LOT,-.022 if main else -.03)
	for j in ceili(run/5.):
		reserve(2.5+5*j-run*.5,0,5,width+2*gutter,.45)
	if main and lines:
		for off in [-.145,.145]:
			box(0,-.014,off,run,.012,.105,"d6aa54")
	frame=Transform3D.IDENTITY

func driveway(local_x:float,front:float,width:float)->void:
	var p:=frame*Vector3(local_x,0,front)
	var origin:=Vector2(p.x,p.z)
	var ray:=origin+Vector2(frame.basis.z.x,frame.basis.z.z)*30.
	var length:=INF
	for seg in streets:
		var hit=Geometry2D.segment_intersects_segment(origin,ray,seg[0],seg[1])
		if hit!=null:length=minf(length,origin.distance_to(hit))
	if is_inf(length) or length<1.:return
	patch(local_x,front+length*.5,width,length,"a09a90",-.073)
	reserve(local_x,front+length*.5,width,length,.1)

func crossing_paint(x,z,angle:=0.)->void:
	place(x,z,angle)
	for i in range(-4,5):box(0,-.004,i*.88,2.4,.014,.37,"d7d1b9")
	frame=Transform3D.IDENTITY

func road(x,z,u,v,width:=8.5,kind:="main",lines:=true)->void:
	strip(Vector2(x,z),Vector2(u,v),width,kind,lines)

func poles(points:Array)->void:
	var last:Vector2
	for i in points.size():
		var p:Vector2=points[i]
		if not pole_positions.has(p):
			box(p.x,4.25,p.y,.23,8.5,.23,TIMBER)
			wall(p.x,3,p.y,.24,6,.24)
			pole_positions[p]=true
		var dir:Vector2=(p-last if i else points[1]-p).normalized().orthogonal()
		# A continuation of the same line shares a crossarm. At a junction keep both.
		var key=Vector3(p.x,p.y,roundf(fposmod(dir.angle(),PI)*10000.))
		if not arm_axes.has(key):
			arm_axes[key]=true
			box(p.x,7.99,p.y,2.3,.17,.18,"996e42",-dir.angle())
		reserve(p.x,p.y,1,1)
		if i:
			for offset in [-.98,.98]:
				var prev:=Vector3.ZERO
				for j in 7:
					var t:=j/6.
					var s:Vector2=last.lerp(p,t)+dir*offset
					var q:=Vector3(s.x,8.096-3.2*t*(1-t),s.y)
					if j>0:
						var axis:=Basis.looking_at(q-prev).scaled_local(Vector3(.047,.047,q.distance_to(prev)+.01))
						batch(Transform3D(axis,(prev+q)*.5),Color("302f2b"))
					prev=q
		last=p

func gable(x,z,w,d,base,rise,color,along:=false)->void:
	roof=true
	var steps:=maxi(2,roundi(rise*2))
	for i in steps:
		var scale_width:=1.-float(i)/steps
		box(x,base+.25+i*.5,z,(w+1.1)*(scale_width if along else 1.),.5,(d+1.1)*(1. if along else scale_width),color)
	roof=false

func mass(x,z,w,d,h,angle,kind:String,paint,accent,style:=0)->void:
	place(x,z,angle)
	buildings+=1
	shade(0,0,w,d,2.,1.)
	reserve(0,0,w,d,2.5)
	wall(0,h*.5,0,w,h,d)
	var front:float=d*.5
	box(0,h*.5,0,w,h,d,paint)
	box(0,.23,0,w+.08,.48,d+.08,"847569")
	var home:=kind=="house"
	var chapel:=kind=="chapel"
	var diner:=kind=="diner"
	if home or chapel:
		gable(0,0,w,d,h,3.5 if chapel else 2.5 if style!=2 else 2.,accent,chapel or style==1)
		if chapel:
			box(0,5.,front,3.7,10,3.4,TRIM)
			box(0,11.,front,2.65,2.3,2.6,"e1cead")
			for i in 6:box(0,12.35+i*.65,front,3.1-i*.51,.67,3.1-i*.51,SLATE)
			box(0,1.55,front+1.72,1.94,3.15,.12,TIMBER)
		else:
			var px:float=0 if style==0 else -w*.19
			var pw:float=w*.9 if style==0 else w*.56
			box(px,.25,front+1,pw,.53,2.25,"a59277")
			box(px,3.01,front+.98,pw+.46,.36,2.65,accent)
			for side in [-1,1]:
				box(px+side*(pw*.5-.18),1.67,front+1.89,.21,2.55,.21,TRIM)
			box(px,1.52,front+.04,1.06,2.25,.13,TIMBER)
			box(w*.3,h*.5+1.,-d*.2,1.,h+3.1,1.13,BRICK)
			if style==2:
				box(-w*.205,h*.5,front-.4,w*.49,h,2.7,paint)
				gable(-w*.205,front-.48,w*.49,3.,h,2.,accent,true)
		for i in (2 if h>5 and not chapel else 1):
			for s in [-1,1]:
				box(w*.326*s,1.94+i*2.96,front+.04,1.29,1.58,.13,GLASS)
				for k in [-1,1]:
					box((w*.5+.035)*s,1.89+i*2.96,d*.27*k,.1,1.6,1.34,GLASS)
	else:
		roof=true
		box(0,h+.09,0,w+.4,.3,d+.4,"85827c" if kind=="market" else "645f57")
		for side in [-1,1]:
			box(0,h+.31,side*front,w+.45,.54,.4,paint)
			box(w*.5*side,h+.31,0,.4,.54,d,paint)
		if w>15:
			box(-w*.23,h+.7,-d*.17,2.52,1.1,2.36,"aba89a")
			if w>25:
				box(w*.37,h+.57,d*.19,1.43,.8,2.01,"cac4b2")
		elif buildings%3==0:box(w*.31,h+.73,-d*.27,1.,1.28,.84,BRICK)
		roof=false
		var height:=minf(4.0,h-.52)
		if kind=="shop":
			# Service volume leaves a usable rear lane and breaks up the back elevation.
			box(-w*.16,1.48,-front-.78,w*.54,3.,1.62,TIMBER)
			wall(-w*.16,1.48,-front-.78,w*.54,3.,1.62)
			box(-w*.16,3.,-front-.8,w*.58,.26,1.95,SLATE)
			if h>6.8:
				for i in [-1,1]:
					box(i*w*.265,5.13,-front-.04,1.15,1.4,.13,GLASS)
		if kind=="garage":
			gable(0,0,w,d,h+.23,1.5,"53635b")
			for i in 3:
				var k:float=(i-1)*w*.266
				box(k,1.9,front+.02,w*.221,3.85,.1,"393738")
				box(k,1.82,front+.105,w*.207,3.64,.09,"aea999")
				box(k,2.37,front+.156,w*.19,.58,.04,GLASS)
			box(0,h-.38,front+.36,w+.5,.81,1.1,accent)
		else:
			var entry:float=-w*.17 if style==1 else 0.
			box(0,1.66,front+.05,w*.86,2.25,.16,GLASS)
			for k in [-1,1]:
				box(entry+k*1.14,1.42,front+.16,.18,2.84,.28,TRIM)
			box(entry,1.28,front+.15,2.1,2.62,.2,"303d42")
			if diner or kind=="gas":
				if diner:gable(0,0,w+.4,d+.4,h+.24,1.5,"864d3f")
				for k in [-1,1]:box(k*w*.5,1.62,0,.19,1.9,d*.84,GLASS)
				box(0,height,0,w+1.55,.71,d+1.55,accent)
			else:
				box(0,height-.63,front+.8,w*.94,.35,2.22,accent)
				box(0,height-.35,front+1.85,w*.94,.57,.23,accent)
			if h>6.8:
				for k in 3:box(w*.28*(k-1),5.56,front+.055,1.37,1.93,.17,GLASS)
				box(0,h-.19,front+.1,w+.22,.43,.66,"d9ba92")
			if kind=="market":
				for i in range(-3,4):
					box(i*w*.104,1.61,front+.14,.27,2.65,.26,paint)
				box(w*.5+.03,2.4,0,.14,.48,d,accent)
				driveway(-w*.418,front+1.,5.)
				driveway(w*.418,front+1.,5.)
				box(0,h-.5,front+.14,w,1.25,.45,accent)
				box(entry,h-.38,front+.5,w*.42,1.98,.5,TRIM)
				for k in [-1,1]:box(k*w*.42,1.8,front+1.52,.36,3.6,.36,TRIM)
	frame=Transform3D.IDENTITY

func pumps(x,z,angle:=0.)->void:
	place(x,z,angle)
	reserve(0,0,18,9)
	box(0,4.86,0,17.6,1.0,7.7,"34567b")
	box(0,5.34,0,17.8,.24,7.9,TRIM)
	box(0,4.4,0,17.8,.22,7.9,TRIM)
	for i in [-1,0,1]:
		shade(i*6,0,1.8,4.6,1.8,.84)
		box(i*6,2.25,0,.51,4.5,.61,TRIM)
		box(i*6,.16,0,1.85,.34,4.6,PAVING)
		box(i*6,1.18,.78,1.12,1.8,.89,"395472")
		wall(i*6,2,0,1.6,4.,3.)
	frame=Transform3D.IDENTITY

# Optional streamed street canopy. Keep the collision and the layout RNG here
# so World and the original architecture preview retain identical positions.
var street_canopy:Callable
func tree(x:float,z:float,h:float,y:=0.,street:=true)->void:
	if street:shade(x,z,1.,1.,h*.42,.76)
	var v:=rng.randf_range(.85,1.15)
	var leaf:=Color(["475d38","5c733c","3b5539","63773f","546739","375744"][rng.randi()%6])
	var r:=h*.64*v
	if street and street_canopy.is_valid():
		wall(x,2.,z,.52,4,.52)
		street_canopy.call(frame*Vector3(x,y,z),h,v)
		for j in 11:rng.randf_range(.48,.81)
		return
	crown=true
	box(x,y+h*.28,z,.48,h*.57,.54,"584231")
	if street:wall(x,2.,z,.52,4,.52)
	box(x,y+h*.58,z,r*.85,h*.34,r*.83,leaf.darkened(.11))
	box(x+h*.038,y+h*.805,z,r*.63,h*.28,r*.61,leaf)
	for j in (11 if street else 3):
		var pos:=Vector2.from_angle(j*2.4+v)*r*.396
		var offset:=rng.randf_range(.48,.81)
		box(x+pos.x,y+h*offset,z+pos.y,r*.4,h*.27,r*.43,leaf.lightened(.014*(j%4)))
		if street:
			box(x+pos.x*1.27,y+h*(offset+.07),z+pos.y*1.27,r*.24,h*.22,r*.23,leaf.lightened(.019*(j%5)))
	crown=false

func woodland(west_pad:=false)->void:
	# Ridgelines continue beyond the 200 m playable survey.
	for iz in range(-186,187,12):
		for ix in range(-186,187,12):
			var edge:=maxi(absi(ix),absi(iz))
			if edge<102:continue
			var slope:=.69+.27*sin(ix*.044+iz*.057)+.146*cos(iz*.083-ix*.03)
			var y:=maxf(0.,roundf((edge-102)*slope+rng.randf_range(-1,2)))
			if edge<113 and (absi(ix)<95 or absi(iz)<95):y=0
			if campus_pad and ix<=-114:
				# Consume the original canopy draws, preserving the entire
				# eastern forest and the regular CP12 address previews.
				if iz>=-90 and iz<=186:
					for j in (5 if edge<151 else 3):
						for k in 4:rng.randf()
						rng.randi()
						for k in 3:rng.randf()
					continue
				y*=smoothstep(78.,151.,absf(iz-60.))
			if east_exit and ix>=102 and (rural_exit or abs(iz)<=150):
				if rural_exit or abs(iz)<=54:
					# Consume the original woodland sequence even on cleared lots.
					for j in (5 if edge<151 else 3):
						for k in 4:rng.randf()
						rng.randi()
						for k in 3:rng.randf()
					continue
				y=minf(y,roundf(.38*(absi(iz)-65)))
			# The nominally flat fringe has its top at zero. On the
			# CP12 extension it would cover the Mill Road floor and lawn.
			if west_pad and ix==-102 and iz>=18 and iz<=54:y=-.137
			box(ix,y*.5-1.,iz,12,y+2,12,"617144")
			for j in (5 if edge<151 else 3):
				tree(ix+rng.randf_range(-6,6),iz+rng.randf_range(-6,6),rng.randf_range(7,15),y,false)
	for i in 2150:
		var p:=Vector2(rng.randf_range(-99,99),rng.randf_range(-99,99))
		var edge:=p.abs().max_axis_index()
		var fringe:=maxf(absf(p[edge]),-p.y*1.25+cos(.092*p.x)*14.)
		if fringe<87 and rng.randf()>.24+.23*cos(p.x*.092+p.y*.15):continue
		var safe:=true
		for r in exclusions:
			if r.has_point(p):
				safe=false
				break
		if safe:tree(p.x,p.y,rng.randf_range(7.,15.) if fringe>80 else rng.randf_range(5.,9.))
	finish()
