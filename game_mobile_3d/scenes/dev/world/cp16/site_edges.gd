extends "../cp14/garden.gd"
## Independent yards and the school flagpole, measured in existing lot frames.
## All top faces are merged into one indexed surface per site. Nothing
## changes the resident survey, doorways or the farm vehicle's transforms.
const Kit=preload("../../architecture/creek/kit.gd")
const PITCH:=PX*2.
var _yards:Node3D
var _site:Node3D
var _objects:Array[Kit]=[]
var _pixels:={}
var _sun_source:ShaderMaterial
var _sun:=Vector4.ZERO

# Reuse the original camp's table profile and its matching blocker.
class Picnic:
	var frame:=Transform3D.IDENTITY
	var model:Kit
	func box(x,y,z,w,h,d,tint):
		model.frame=frame
		model.box(x,y,z,w,h,d,tint,Kit.END if w<.02 else Kit.WOOD,.008)
	func wall(x,y,z,w,h,d):
		model.frame=frame
		model.hit(x,y,z,w,h,d)

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World":return
	var p=w.street.plan
	_yards=Node3D.new()
	_yards.name="CP16SiteEdges"
	_yards.hide()
	p.add_child(_yards)
	for id in ["Mill-Y","Camp-W","Camp-H","SF-12"]:
		var home=p.settlement.at.get(id)
		if not home:continue
		_site=Node3D.new()
		_site.name=id
		_site.transform=home.transform
		_site.position.y=w.valley.ground(home.position.x,home.position.z)
		_yards.add_child(_site)
		_sun_source=home.mat
		rng.seed=hash(id)
		base=Transform3D.IDENTITY
		offset=Vector2.ZERO
		batch=Batch.new()
		cards=Batch.new()
		match id:
			"Mill-Y":_briar()
			"Camp-W":_willow()
			"Camp-H":_hickory()
			"SF-12":_holloway()
		_bake(p)
	_school_mast(w,p)
	_site=null
	batch=null
	cards=null

# The compact district builds its own school parking lot, bypassing the
# mast in school_grounds.gd. Washday places the hoist 60 mm off its axis.
func _school_mast(w,plan) -> void:
	var banner:MeshInstance3D=w.wash.banner
	var school:Node3D=plan.settlement.at.get("Park-S")
	if not is_instance_valid(banner) or not school:return
	var axis:=banner.global_position-banner.global_basis.x*.060
	var grade:float=w.valley.ground(axis.x,axis.z)
	var level:=grade+.012 # cp14/urban.gd school asphalt
	if plan.paving_contact:
		level=plan.paving_contact.height(Vector2(axis.x,axis.z),grade,level)
	_site=Node3D.new()
	_site.name="Park-S"
	_yards.add_child(_site)
	_site.global_transform=Transform3D(school.global_basis,Vector3(axis.x,level,axis.z))
	var k:=_new_stock(0.,0.)
	var hoist:=axis.y-level
	var top:=hoist+.108
	# One shared bevel batch, with the foot and shaft on the yard switch.
	# Keep the mast at the same viewing range as the fabric.
	k.base(0,.132,0,.704,.264,.704,"a59479",Kit.STONE,.018)
	k.box(0,.315,0,.261,.102,.261,"706e65",Kit.METAL,.008)
	k.base(0,(top+.264)*.5,0,.120,top-.264,.120,"aca89b",Kit.METAL,.006)
	for h in [hoist,hoist-1.22]:
		k.box(0,h,0,.153,.048,.153,"d2c9af",Kit.METAL,.005)
	k.box(0,top+.089,0,.196,.178,.196,"dfa843",Kit.METAL,.012)
	k.finish()

func set_enabled(on:bool) -> void:
	if not is_instance_valid(_yards) or _yards.visible==on:return
	_yards.visible=on
	for obj in _objects:obj.solid.collision_layer=int(on)

func frame(_w) -> void:
	if not is_instance_valid(_yards) or not _yards.visible or not _sun_source:return
	var sky:Variant=_sun_source.get_shader_parameter("exterior_sun")
	if not sky is Vector4 or sky==_sun:return
	_sun=sky
	for obj in _objects:obj.mat.set_shader_parameter("exterior_sun",_sun)

func clear() -> void:
	if is_instance_valid(_yards):_yards.free()
	_yards=null
	_objects.clear()
	_sun_source=null
	_sun=Vector4.ZERO
	_pixels.clear()

func _new_stock(x:float,z:float,y:=0.,span:=5) -> Kit:
	var k:=Kit.new()
	k.name="Stock"
	k.position=Vector3(x,y,z)
	k.joint_span=span
	k.joint_origin=Vector3(2.5,1.,2.5)
	k.solid.collision_layer=0
	k.solid.collision_mask=0
	_site.add_child(k)
	k.begin()
	k.mat.set_shader_parameter("contact_origin",k.joint_origin)
	k.mat.set_shader_parameter("contact_scale",Vector3(1./span,1./12.,1./span))
	k.mat.set_shader_parameter("envelope",Vector2(-1.,-1.))
	k.layer="stock"
	_objects.append(k)
	return k

# Paint each ground pixel once, even where a tread crosses the gravel.
# Group horizontal runs and keep their native 112 mm pitch at every yaw.
func _mark(x:float,z:float,w:float,d:float,tint:String) -> void:
	var a:=Vector2i(floori((x-w*.5)/PITCH+.5),floori((z-d*.5)/PITCH+.5))
	var b:=Vector2i(floori((x+w*.5)/PITCH+.5),floori((z+d*.5)/PITCH+.5))
	for j in range(a.y,maxi(b.y,a.y+1)):
		for i in range(a.x,maxi(b.x,a.x+1)):_pixels[Vector2i(i,j)]=tint

func _level(cell:Vector2i) -> float:
	if _site.name=="Mill-Y":return .020
	if _site.name=="SF-12":
		# Settle the outer tufts on the lawn rather than on the slab.
		var pos:=(Vector2(cell)+Vector2(.5,.5))*PITCH
		if absf(pos.x)<=8.07 and pos.y<=13.25:return .023
		if absf(pos.x)<=3.87 and pos.y<=23.96:return .020
	return .007

func _bake(plan) -> void:
	if _site.get_child_count():
		var k:=_objects.back() as Kit
		k.finish()
		for node in k.batch_nodes.values():
			node.visibility_range_end=112.
			node.visibility_range_end_margin=4.
	for cell:Vector2i in _pixels:
		var tone:String=_pixels[cell]
		var y:=_level(cell)
		if _pixels.get(cell-Vector2i.RIGHT)==tone and _level(cell-Vector2i.RIGHT)==y:continue
		var length:=1
		while _pixels.get(cell+Vector2i.RIGHT*length)==tone and _level(cell+Vector2i.RIGHT*length)==y:length+=1
		var col:Color=_color(tone).srgb_to_linear()
		_face(Vector3(cell.x*2.,y/PX,cell.y*2.),X*(length*2.),Z*2.,col,col,length>1)
	_pixels.clear()
	var mesh:=ArrayMesh.new()
	_surface(mesh,batch,plan.clay,.022)
	if not cards.points.is_empty() and plan.garden_surfaces.has("tips"):
		_surface(mesh,cards,plan.garden_surfaces.tips,.03)
	var patch:=MeshInstance3D.new()
	patch.name="Verge"
	patch.mesh=mesh
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end=74.
	patch.visibility_range_end_margin=4.
	_site.add_child(patch)

func _grass(x:float,z:float,y:=.002) -> void:
	var at:=Vector3(x,y,z)/PX
	_card(at,X,rng.randf_range(.5,1.),5,"8b993f")
	_card(at,-Z,rng.randf_range(.62,1.07),2,"748737")

# Short volunteer leaf fans spread from the existing woodland onto the
# clipped lawn. Vary the size of each clump, keep the footways open.
func _fronds(x:float,z:float,r:float) -> void:
	for i in ceili(7.*r):
		var dist:=rng.randf_range(.18,1.)
		var phase:=i*2.4
		var u:=x+r*dist*cos(phase)
		var v:=z+.8*r*dist*sin(phase)
		var size:=rng.randf_range(1.16,1.59)*(1.69-.76*dist)
		_mark(u,v,.27*size,.18*size,"6e803b" if i%2 else "5a7738")
		if i%3==0:_mark(u+.18,v+.196,.23,.14,"7b873f")
		base=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),Vector3(u,.004,v))
		for j in 4:
			var dir:=X.rotated(Y,phase+j*1.58)
			var dye:String=["70963e","5e8b52","537747","8a9f46"][(i+j)%4]
			_card(Vector3.ZERO,dir,rng.randf_range(.4,.96),4 if j%2 else 0,dye)
	base=Transform3D.IDENTITY

func _wear(x:float,z:float,w:float,d:float,green:bool) -> void:
	var palette:=["777638","897c48","92824d"] if green else ["87765e","83715d","927f64"]
	var rows:=ceili(d/PITCH)
	for i in rows:
		var size:=sqrt(maxf(0.,1.-pow((i+.5)/rows*2.-1.,2.)))
		var spread:=w*size*rng.randf_range(.74,1.04)
		var at:=z+(i-.5*(rows-1))*PITCH
		_mark(x+rng.randf_range(-.09,.09),at,spread,PITCH,palette[rng.randi_range(1,2)])
		if rng.randf()<.65:
			_mark(x+spread*.52*(1 if i%2==0 else -1),at,.28,.115,palette[0])

# The pickup faces local +X. Trace only the pair of wheel tracks leading
# away from its front axle, with a clear gap across the office walk.
func _briar() -> void:
	for side:float in [-1.,1.]:
		var line:=17.26+side*.761
		for axle in [-1.39,1.39]:
			_mark(-15.+axle,line,.52,.34,"5b5146")
		for j in 29:
			if j in [6,17,18,19,25] or rng.randf()<.2:continue
			var u:=-13.49+j*.34
			_mark(u,line+.068*sin(.45*j),rng.randf_range(.18,.48),.221,"796f5e" if j<11 else "857864")
			if j%4==0:_mark(u+.12,line+side*.19,.15,.11,"9a896d")
	_wear(-11.34,11.31,3.48,2.38,false)
	for i in 32:
		_mark(rng.randf_range(-12.81,-9.45),rng.randf_range(10.36,12.83),.14 if i%3 else .26,.09,"b99a68" if i%4 else "74583a")
	# A low return skid of end cuts, paired with an empty steel dolly.
	# Keep the 3 m office pavement and both truck approaches free.
	var k:=_new_stock(-10.86,11.17,.012)
	k.hit(0,.322,0,1.81,.644,1.09)
	for x in [-.73,0.,.73]:
		k.box(x,.066,0,.124,.132,1.086,"68472f",Kit.WOOD)
	for j in 5:k.box(0,.167,(j-2)*.223,1.862,.07,.178,"bf8751",Kit.WOOD,.006)
	for row in 3:
		for index in (2 if row==2 else 3):
			var u:=rng.randf_range(-.075,.06)
			var len_m:=rng.randf_range(1.19,1.69)
			var y:=.278+.154*row
			var z:=(index-1)*.297
			k.box(u,y,z,len_m,.149,.285,["ac7144","d19a5d","c0844c"][(index+row)%3],Kit.WOOD,.008)
			for s:float in [-1.,1.]:k.box(u+s*len_m*.5,y,z,.014,.139,.276,"e3b97a",Kit.END)
	k.at(-1.39,0,.12)
	k.hit(0,.592,-.036,.59,1.184,.627)
	k.box(0,.069,0,.59,.073,.503,"697875",Kit.METAL,.012)
	for s:float in [-1.,1.]:
		k.box(s*.266,.115,-.244,.118,.229,.232,"34312a",Kit.TAR,.052)
		k.box(s*.324,.115,-.244,.018,.107,.119,"aaa18b",Kit.METAL,.01)
		k.box(s*.204,.619,-.212,.072,1.147,.073,"be4e2c",Kit.METAL,.007)
		k.box(s*.204,1.154,-.279,.077,.081,.196,"343939",Kit.TAR,.013)
	for y in [.243,.66,1.03]:k.box(0,y,-.211,.361,.078,.051,"a73f20",Kit.METAL)

# A short wood rack under the boarded gable of Willow. Keep clear of
# the washhouse manifold on the rear wall and its two rain outlets.
func _willow() -> void:
	_wear(-5.47,-1.19,2.08,3.69,true)
	for s:float in [-1.,1.]:
		_wear(s*4.,-4.32,.71,1.06,true)
		for i in 6:
			_mark(s*4.+rng.randf_range(-.23,.23),-4.11-i*.121,.17,.12,"67634d")
	for i in 8:
		_grass(-4.87-rng.randf_range(.1,.67),.57+i*.32)
	# A few worn flagstones turn from the drain to the shower service panel.
	for i in 4:
		var x:=-3.13+i*.79
		var z:=-4.78+.083*sin(i*1.6)
		_mark(x,z,.76,.63,"837146")
		_mark(x,z,.61,.49,"928672" if i%2 else "968f7c")
		_mark(x-.083,z-.211,.36,.114,"a29b85")
		if i%2==0:_grass(x+.36,z-.26)
	# The survey clips the entire rear verge at −13 m and the sides
	# at ±12 m. Let low ferns cross those seams at different depths.
	for pt in [Vector3(-11.73,-8.8,.92),Vector3(-10.8,-11.83,1.57),Vector3(-8.32,-12.84,.69),
			Vector3(-5.15,-12.34,1.23),Vector3(-4.17,-11.17,.62),Vector3(-1.06,-12.56,.72),
			Vector3(3.29,-12.34,.89),Vector3(6.61,-12.73,1.08),Vector3(9.13,-11.76,1.41),
			Vector3(10.76,-10.88,1.72),Vector3(11.63,-8.26,.91),Vector3(11.13,-5.62,1.32),
			Vector3(-5.21,-3.23,.58),Vector3(-5.32,1.48,.65)]:
		_fronds(pt.x,pt.y,pt.z)
	var k:=_new_stock(-5.14,-1.14)
	k.hit(0,.468,0,.971,.936,2.547)
	for side:float in [-1.,1.]:
		k.box(0,.076,side*.991,.927,.162,.175,"625142",Kit.WOOD,.016)
		k.box(side*.293,.188,0,.134,.108,2.562,"917049",Kit.WOOD,.008)
		k.box(.087,.506,side*1.222,.15,.833,.117,"765038",Kit.WOOD,.013)
		k.box(.087,.935,side*1.222,.157,.035,.122,"bc9364",Kit.END)
	for row in 4:
		var n:=11-row
		for j in n:
			if row==3 and j in [0,1,7]:continue
			var z:=(j-.5*(n-1))*.205
			var y:=.346+row*.179
			var span:=rng.randf_range(.764,.962)
			var dx:=rng.randf_range(-.052,.043)
			k.box(dx,y,z,span,.213,.202,["633b27","895132","79492b"][(j+row*2)%3],Kit.WOOD,.05)
			k.box(dx-span*.5,y,z,.025,.153,.146,"c58f52" if j%3 else "dba363",Kit.END)
	for j in 16:
		_mark(-5.64-rng.randf_range(.04,.68),rng.randf_range(-2.56,.45),.116,.17,"b08654" if j%2 else "7b613c")

# A single table follows the existing Hickory Hall porch, outside the
# entrance and bell sightline. Indicate worn turf beneath the bench seats.
func _hickory() -> void:
	const SEAT:=Vector2(4.78,10.67)
	for s:float in [-1.,1.]:
		_wear(SEAT.x,SEAT.y+s*.74,3.14,1.11,true)
		for j in 4:
			_grass(SEAT.x+s*1.6,SEAT.y+.488*j-.7)
		for j in 7:
			var x:=(2.12+j*.72)*s
			_mark(x,7.829,.727,rng.randf_range(.24,.44),"6c7435")
			if j%2==0:_grass(x,8.025)
	# Irregular bare soil at the corners where the path meets the porch.
	for i in 10:
		var x:=1.04+rng.randf_range(-.14,.21)
		_mark(x*(1 if i%2 else -1),7.87+(i>>1)*.284,.32,.28,"928457" if i%3 else "917442")
	for hx in [-.846,.846]:
		for hz in [-.66,.66]:
			_mark(SEAT.x+hx,SEAT.y+hz,.31,.37,"665639")
	for pt in [Vector3(11.48,6.45,1.16),Vector3(10.51,8.71,.95),Vector3(11.86,11.1,1.24),
			Vector3(11.28,14.8,1.28),Vector3(8.65,16.32,.74),Vector3(7.,7.98,.48),
			Vector3(-7.12,8.3,.65),Vector3(-4.18,8.05,.45)]:
		_fronds(pt.x,pt.y,pt.z)
	var k:=_new_stock(SEAT.x,SEAT.y)
	var table:=Picnic.new()
	table.model=k
	preload("../hemlock_camp.gd").picnic(table)
	k.at(.686,.779,.047)
	k.box(0,.19,0,.327,.376,.329,"21645e",Kit.PLASTIC,.048)
	k.box(0,.394,0,.338,.056,.34,"eddfb8",Kit.PLASTIC,.017)
	k.box(0,.271,0,.331,.036,.334,"e0b861",Kit.PLASTIC)
	k.box(0,.441,0,.188,.046,.191,"a3462b",Kit.PLASTIC,.01)
	k.box(-.17,.092,0,.057,.06,.064,"e3dcc3",Kit.PLASTIC)
	for cup in [Vector2(-.367,.166),Vector2(-.534,-.084)]:
		k.box(cup.x,.062,cup.y,.119,.125,.121,"f3e7c5",Kit.CHINA,.011)
		k.box(cup.x,.126,cup.y,.131,.018,.134,"24555f",Kit.METAL)
		k.box(cup.x-.073,.07,cup.y,.046,.061,.037,"e9dcba",Kit.CHINA)

# Keep the three working bays and gate unobstructed. Indent the shoulders
# of the T in irregular blocks, following urban.gd's two apron elevations.
func _holloway() -> void:
	for s:float in [-1.,1.]:
		for extent:Vector3 in [Vector3(8.,4.23,13.18),Vector3(3.8,13.18,23.82)]:
			var z:=extent.y
			while z<extent.z:
				var length:=rng.randf_range(.27,.87)
				var depth:=rng.randf_range(.12,.42)
				var x:=extent.x*s
				if rng.randf()<.83:
					_mark(x+s*.063,z+length*.5,depth+.17,length,"908049" if rng.randf()<.56 else "9c8559")
				if rng.randf()<.53:
					_mark(x-s*(depth*.54),z+.17,.192,.174,"937957")
					_grass(x+s*(depth*.55+.12),z+.05)
				z+=length+rng.randf_range(-.016,.12)
		for j in 15:
			var u:=s*(3.88+j*.27)
			_mark(u,13.25,.288,rng.randf_range(.17,.53),"877542" if j%3 else "998458")
			if j%4==1:_grass(u,13.58)
		# Follow the existing tractor's wheel separation. The leading
		# axle turns away from the bays, then straightens in the lane.
		for j in 55:
			var z:=6.52+j*.309
			var x:=s*.921+.29*smoothstep(6.52,11.,z)+.151
			x-=.33*smoothstep(13.8,21.7,z)
			if rng.randf()>.19:_mark(x,z,rng.randf_range(.24,.41),.33,"967a54" if j<20 else "9a805b")
			if rng.randf()>.39:_mark(x+s*.164,z+.02,.15,.12,"896f4b" if j%3 else "b2996c")
		for j in 28:
			var x:=s*rng.randf_range(1.41,6.77)
			var z:=rng.randf_range(5.1,12.73)
			_mark(x,z,.18,.096,"8f7752" if j%3 else "bea26a")
	for pt in [Vector3(8.36,10.2,.63),Vector3(7.16,13.74,.57),Vector3(4.46,14.84,.69),
			Vector3(-8.32,11.79,.77),Vector3(-5.63,13.57,.58),Vector3(-4.12,19.9,.42)]:
		_fronds(pt.x,pt.y,pt.z)
