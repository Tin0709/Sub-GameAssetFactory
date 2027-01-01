extends "../cp14/garden.gd"
## Oak-1 and Oak-2. Keep the original yard, floor heights and paths intact.
## The shared CP14 garden materials are already resident in the street.
var footprints := PackedVector4Array()
var _body: StaticBody3D
var _layer: Node3D
var _foot: Batch
var _green: Batch

func build(w) -> void:
	if is_instance_valid(_layer) or not w.compact or w.mode != "World":
		return
	var plan = w.street.plan
	if not plan.settlement.garden_enabled("Oak-1") or not plan.garden_surfaces.has_all(["beds","bark","canopy","crown_tips"]):
		return
	_layer = Node3D.new()
	_layer.name = "CP16OakBeds"
	_layer.position = Vector3(-145,0,21)
	_layer.hide()
	w.valley.flora.add_child(_layer)
	rng.seed = 71373
	_foot = Batch.new()
	_green = Batch.new()
	cards = Batch.new()
	_paving()
	_bowen()
	_hale()
	_privet(-148.3,20.34,8.,1.18)
	_privet(-148.33,29.28,10.84,1.36)
	_privet(-152.64,23.255,3.89,.71)
	_drive()
	var shared: Dictionary = plan.garden_surfaces
	_trees(shared)
	_mount("OakVerge", [_foot], [shared.beds], false)
	_mount("OakShrubs", [_green,cards], [shared.beds,shared.crown_tips], true)
	batch = null
	cards = null
	_foot = null
	_green = null

func set_enabled(enabled: bool) -> void:
	if is_instance_valid(_layer) and _layer.visible != enabled:
		_layer.visible = enabled
		_body.collision_layer = 1 if enabled else 0

func _mount(label: String, groups: Array, materials: Array, shadows: bool) -> void:
	var mesh := ArrayMesh.new()
	for i in groups.size():
		_surface(mesh,groups[i],materials[i],.038)
	var patch := MeshInstance3D.new()
	patch.name = label
	patch.mesh = mesh
	patch.visibility_range_end = 70.
	patch.visibility_range_end_margin = 2.
	if not shadows:
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_layer.add_child(patch)

# Garden's leaf templates and material coordinates are in 56 mm pixels.
func _at(x:float, z:float, group:Batch, y:=0.) -> void:
	base = Transform3D(Basis.IDENTITY,Vector3(x,y,z)-_layer.position)
	batch = group
	offset = Vector2(rng.randi()%64,rng.randi()%64)

func _pad(x:float,z:float,w:float,d:float) -> void:
	footprints.append(Vector4(x,z,w*.5,d*.5))

func _tuft(root:Vector3, outward:Vector3, seedling:bool) -> void:
	var lean := Y.cross(outward)
	_card(root,outward,rng.randf_range(.46,.98),7 if seedling else 5,"759038")
	_card(root,lean,rng.randf_range(.35,.71),7 if seedling else 2,"88a739")
	if not seedling:
		_card(root,-lean,.37,6,"587b31")

# Short broken runs of warm soil immediately outside poured concrete,
# board fences and the foundation. Use the sign of the width to choose
# the grassy side. The soil stays lower than the existing paving.
func _edge(x:float,z:float,len_m:float,reach:int,across:=false) -> void:
	_at(x,z,_foot,.007 if across else .006)
	var along := X if across else Z
	var out := (Z if across else X)*signi(reach)
	var side := -1 if out.cross(along).y<0. else 1
	var count := floori(len_m/PX)
	var pos := 0
	while pos<count:
		var span := mini(count-pos,rng.randi_range(4,10))
		var depth := rng.randi_range(2,absi(reach)+1)
		var a := along*(pos+(span if side<0 else 0))
		var dry: String = ["867748","87714c","756240","796a49"][rng.randi()%4]
		_face(a,along*span*side,out*depth,_color(dry),_color("697936"),true)
		var stem := along*(pos+span*.5)
		if rng.randf()<.6:
			_face(stem+out*(depth-.2)+Y*.053,along*side*2.,out*1.25,_color("72823a"),_color("738c42"),false)
		if rng.randf()<.37:
			_tuft(stem+out*depth,out,rng.randf()<.71)
		pos += span

# Stone flags are set out at the existing Bowen pitch. Narrow contact
# footprints keep the joints open between the individual stone surfaces.
func _paving() -> void:
	var pitch := 17.8/23.
	for i in 23:
		var z := 16.7+pitch*(i+.5)
		_pad(-151.53,z,1.,pitch-.135)
		_flag(z,i)
		_at(-151.53,z,_foot,.007)
		for j in [-1,1]:
			var p:Vector3 = X*j*8.64+Z*4.95
			var clay:Color = _color("7a7649")
			_face(p-X*2.,X*4.,Z*2.7,clay,_color("686637"),false)
			if rng.randf()<.52:
				_card(p+X*j*.66+Y*.15,X*j,.22,7,"719632")
			if rng.randf()<.18:
				_card(p,X*j,.63,2,"789437")
	for i in 8:
		_pad(-158.29+(i+.5)*.785,17.17,.66,1.)
	_edge(-153.02,22.37,11.27,4)
	_edge(-152.13,27.51,1.,3)
	_edge(-141.79,6.,10.92,-6)
	_edge(-141.7,16.92,6.24,-5)
	_edge(-138.03,6.,4.22,3)
	_edge(-137.99,10.295,5.68,-2,true)
	_edge(-132.31,10.29,7.56,2)
	_edge(-141.67,23.22,6.35,-3)
	_pad(-141.62,14.49,.33,16.75)
	_pad(-138.14,8.17,.25,4.23)
	_pad(-132.42,14.07,.24,7.53)

# A worn side and a few chips at the edge of each flag. These stay
# inside the narrowest stone in the row, below a single garden texel.
func _flag(z:float,tile:int) -> void:
	_at(-151.53,z,_foot,.022)
	var rim:Color = _color("f5ebce")
	var shadow:Color = _color("ad9f88")
	var stone:Color = _color("daccb3")
	_face(Vector3(-8.76,0,5.01),X*17.52,Z*.676,stone,shadow,true)
	_face(Vector3(8.76,0,-5.68),Z*10.68,-X*.75,shadow,stone,true)
	if tile%4!=2:
		var a := float(tile%8)
		_face(Vector3(-8.73+a,0,-5.68),X*(15.-a),Z*.64,rim,stone,false)
	if tile%3:
		var edge := Z*(1.+tile%3)+X*(3.-tile%9)
		_face(edge,X*1.54,Z*.8,stone,shadow,false)

# A flower is only a few pixels across in Jade view. Four stepped,
# flat petals and an ochre centre take the place of five stacked boxes.
func _petals(pt:Vector3,dir:Vector3,tone:String) -> void:
	var save := base
	base = base.translated_local(pt*PX).rotated_local(Y.cross(dir),.55)
	var petal:Color = _color(tone)
	var cream:Color = _color(IVORY)
	var edge := petal.darkened(.14)
	_face(Vector3(-2,0,-1),X*4.,Z*2.,petal,edge,false)
	_face(Vector3(-1,0,-2),X*2.,Z,cream,petal,false)
	_face(Vector3(-1,0,1),X*2.,Z,edge,petal,false)
	_face(Vector3(-.57,.24,-.57),X*1.14,Z*1.14,_color("ffce47"),_color("ffac3a"),false)
	base = save

func _shrub(x:float,z:float,w:int,h:int,hue:int,bloom:="") -> void:
	_at(x,z,_green)
	_pad(x,z,w*PX,w*.84*PX)
	var deep: String = ["224729","365421","315543"][hue]
	var mid: String = ["54792e","79912c","427557"][hue]
	var light: String = ["83a437","a5b948","77a64f"][hue]
	var shoulder := roundi(h*.61)
	var shift := -1. if rng.randi()%2 else 1.
	_mass(0,0,0,w,shoulder,w-2,mid,deep)
	_mass(shift,shoulder,0,w-4,h-shoulder,w-4,light,mid)
	for i in 10:
		var dir := Z.rotated(Y,TAU*i/10.)
		var at := dir*(w*.46-1.)+Y*(shoulder-.5)
		_card(at,dir,rng.randf_range(-.5,.26),i%4,mid)
		_card(at-Y*2.,dir,-.51,7,deep)
		_card(at+Y*(h-shoulder)-dir*1.6+X*shift,dir,rng.randf_range(-.08,.68),i%4,light)
	for i in 3:
		var dir := X.rotated(Y,TAU*i/3.)
		_card(Y*(h-.37)+X*shift,dir,.73,1,light)
		if bloom!="":
			_petals(dir*(w*.35-1.)+Y*(h+.14)+X*shift,dir,bloom if i!=1 else IVORY)

func _bowen() -> void:
	_edge(-147.64,15.04,7.21,4)
	_edge(-147.64,22.73,15.29,4)
	_edge(-157.69,14.85,9.84,-4,true)
	_pad(-148.3,24.34,.79,7.98)
	_pad(-148.33,34.7,.8,10.81)
	_pad(-152.64,25.2,.78,3.86)
	_pad(-150.12,15.63,4.32,.78)
	_shrub(-152.55,29.77,11,9,2)
	_shrub(-152.59,30.41,10,6,0,IVORY)
	_shrub(-152.55,32.98,12,11,0)
	_shrub(-152.63,32.26,9,7,1)
	_shrub(-148.69,28.38,14,13,0,IVORY)
	_shrub(-148.79,27.59,11,9,2)
	_shrub(-147.08,23.24,14,12,0)
	_shrub(-147.02,22.41,12,9,0,IVORY)
	_shrub(-147.09,25.59,15,11,2,IVORY)
	_shrub(-147.03,26.33,12,10,0)
	_shrub(-146.95,27.08,10,8,2,IVORY)
	_shrub(-147.08,17.91,14,12,0,IVORY)
	_shrub(-146.96,15.72,16,16,1)
	_shrub(-147.13,14.91,14,12,0,CORAL)
	_shrub(-147.08,30.32,14,10,2)
	_shrub(-146.71,30.64,10,7,1)
	_shrub(-147.06,31.97,14,11,0,IVORY)
	_shrub(-147.92,14.19,15,11,1)
	_shrub(-149.15,14.26,18,15,0,IVORY)
	_shrub(-150.06,14.18,13,10,2)
	_shrub(-149.02,9.16,15,13,0)
	_shrub(-148.37,9.05,11,9,0,IVORY)

# New tips break only the two sun-facing edges of the older clipped privet.
# Preserve the main straight planes and the opening beside the bird box.
func _privet(x:float,z:float,length_m:float,height_m:float) -> void:
	_at(x,z,_green)
	var top := roundf(height_m/PX)
	var count := floori(length_m/PX)
	for i in range(3,count-3,9):
		if rng.randf()<.38:
			continue
		var pos := Vector3(4,top-.54,i)
		_card(pos,X,.38,2,"b6c347")
		_card(pos+X*2.4,X,-.62,1,"91a339")
		_card(pos,-Z,.54,7,"bfd04c")
		if rng.randf()<.39:
			_card(pos-X*5.,-X,.32,1,"9dbc40")

func _hale() -> void:
	_shrub(-142.48,8.85,14,10,1)
	_shrub(-142.57,8.06,17,14,2,IVORY)
	_shrub(-142.39,7.33,12,9,0,CORAL)
	_shrub(-142.4,16.41,13,9,0)
	_shrub(-142.33,17.29,16,15,2,IVORY)
	_shrub(-142.52,17.99,12,11,1,IVORY)
	_shrub(-142.32,18.73,12,9,0)
	_shrub(-142.45,23.46,17,14,0,IVORY)
	_shrub(-142.39,24.36,14,12,2)
	_shrub(-137.17,8.37,12,9,2)
	_shrub(-136.39,8.29,14,12,0,IVORY)

# Young dogwoods. A straight leader and stepped horizontal elbows meet
# deep, broad plates of leaves. A second tier overhangs one shoulder.
# Existing CP14 bark, canopy and leaf sheets all share Jade's cutaway.
func _trees(shared: Dictionary) -> void:
	_body = StaticBody3D.new()
	_body.name = "OakLeaders"
	_body.collision_mask = 0
	_body.collision_layer = 0
	_layer.add_child(_body)
	var bark := Batch.new()
	var crown := Batch.new()
	_dogwood(-147.09,16.97,1,bark,crown)
	_dogwood(-147.09,31.12,-1,bark,crown)
	_mount("OakDogwoods",[bark,crown],[shared.bark,shared.canopy],true)

func _dogwood(x:float,z:float,side:int,bark:Batch,crown:Batch) -> void:
	_at(x,z,bark)
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(7*PX,2.8,7*PX)
	hit.shape = shape
	hit.position = base.origin+Y*1.4
	_body.add_child(hit)
	_pad(x,z,.91,.91)
	_mass(0,0,0,9,5,9,"91603a","533d2c")
	_mass(0,5,0,7,35,7,"b38656","805336")
	_mass(0,40,0,5,23,5,"9a6a46","764c32")
	for j in 4:
		var direction:Vector3 = [X*side,Z,-X*side,-Z][j]
		var reach := rng.randi_range(13,19)
		var branch := 40 + 2*j
		batch = bark
		_mass(direction.x*reach*.5,branch,direction.z*reach*.5,
			reach+3 if direction.x else 3,3,reach+3 if direction.z else 3,"ab744c","7a4c34")
		_mass(direction.x*reach,branch+3,direction.z*reach,3,5,3,"a66e40","794733")
		batch = crown
		_plate(direction*reach+Y*(branch+5.),rng.randi_range(18,25),12,j,false)
	batch = crown
	_plate(Vector3(5*side,54,-7),24,14,1,true)
	_plate(Vector3(-8*side,52,6),18,12,3,true)
	_plate(Vector3(2*side,64,0),20,12 if side>0 else 8,0,true)

func _plate(point:Vector3,width:int,height:int,j:int,high:bool) -> void:
	var saved := base
	base = base.translated_local(point*PX)
	var tone:String = (["a9ce62","c0d754","95b93a","bbd258"] if high else ["76923b","739345","5f8736","739540"])[j]
	var mid := height*.67
	var cap := width*.71
	_mass(0,0,0,width,mid,width-3,tone,"29482b")
	_mass(1,mid,0,cap,height-mid,cap,tone,"55732b")
	for i in 13:
		var dir := X.rotated(Y,TAU*i/13.)
		var p := dir*(width*.39)+Y*(mid-.85)
		_card(p,dir,rng.randf_range(-.65,.44),i%4,tone)
		_card(p*.76+Y*(height-mid*.83),dir,rng.randf_range(-.35,.58),i%4,tone)
		if i%3==1:
			_card(p-Y*3.,dir,-.72,4,"698e33")
	base = saved

# Light gravel rests just inside the concrete, dark soil to the outside.
# Keep the slabs' existing walking plane and the wheels clear.
func _drive() -> void:
	_at(-141.79,6.,_foot,.025)
	for j in 2:
		var u := j*3.76/PX
		var side := 1-j*2
		for i in 37:
			var origin := X*(u+side*rng.randf_range(.2,2.86))+Z*rng.randf_range(0.,189.)
			# A stepped height keeps nearby grit and the saw cuts from sharing depth.
			origin += Y*(i*.001)
			var tint:Color = _color(["968875","aea190","d7cdb9"][rng.randi()%3])
			var span := rng.randf_range(.7,1.9)
			_face(origin-X*(span if j==1 else 0.),X*span,Z*rng.randf_range(1.,3.1),tint,tint,false)
	for seam in [8.92,12.92,16.88]:
		var p:Vector3 = Z*(seam-6.)/PX+Y*.065
		_face(p,X*3.76/PX,Z*.78,_color("706857"),_color("a89c8e"),true)
		_face(p+Z*.78,X*3.76/PX,Z*.57,_color("dbd1c6"),_color("bab1a6"),true)
