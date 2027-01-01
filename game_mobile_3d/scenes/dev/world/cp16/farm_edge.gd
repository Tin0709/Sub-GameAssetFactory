extends RefCounted
## Exterior of the SF-12 tool shed. The signed barn lane, existing
## zinc tank in the pen, crop rows and the grass path all stay in place.
const Kit = preload("../../architecture/creek/kit.gd")
const SITE := Vector2(368.82,-112.04)
var footprints := PackedVector4Array()
var _kit: Kit

func build(w) -> void:
	if is_instance_valid(_kit) or not w.compact or w.mode != "World":
		return
	var shed = w.street.plan.settlement.at.get("SF-12")
	if not shed:
		return
	_kit = Kit.new()
	_kit.name = "CP16Holloway"
	_kit.position = Vector3(SITE.x,w.valley.visible_ground(SITE.x,SITE.y),SITE.y)
	_kit.hide()
	_kit.solid.collision_layer = 0
	_kit.solid.collision_mask = 0
	w.valley.flora.add_child(_kit)
	_kit.joint_span = 6
	_kit.joint_origin = Vector3(3,1,3)
	_kit.begin()
	_kit.mat.set_shader_parameter("contact_origin",_kit.joint_origin)
	_kit.mat.set_shader_parameter("contact_scale",Vector3(1./6.,1./12.,1./6.))
	_kit.mat.set_shader_parameter("envelope",Vector2(-1,-1))
	_kit.layer = "stock"
	_tank()
	_pump()
	_kit.stamp = false
	_tread()
	_shed_bed(shed)
	_kit.finish()
	for draw in _kit.batch_nodes.values():
		draw.visibility_range_end = 120.
		draw.visibility_range_end_margin = 4.

func set_enabled(enabled: bool) -> void:
	if not is_instance_valid(_kit) or _kit.visible == enabled:
		return
	_kit.visible = enabled
	_kit.solid.collision_layer = 1 if enabled else 0

func _pad(x:float,z:float,w:float,d:float) -> void:
	var p:Vector3 = _kit.transform*Vector3(x,0,z)
	var size := (_kit.basis*Vector3(w,0,d)).abs()
	footprints.append(Vector4(p.x,p.z,size.x*.5,size.z*.5))

func _tank() -> void:
	var k := _kit
	k.hit(0,.413,0,3.18,.826,1.23)
	k.box(0,.16,0,3.06,.136,1.13,"534333",Kit.WOOD)
	var tone := ["855532","aa6f39","c58f58"]
	for side in [-1,1]:
		k.box(1.08*side,.066,0,.411,.155,1.29,"80785f",Kit.STONE,.017)
		_pad(1.08*side,0,.51,1.36)
		for row in 3:
			var y := .309+row*.181
			k.box(0,y,.526*side,3.14,.174,.115,tone[row],Kit.WOOD,.008)
			k.box(1.505*side,y,0,.125,.174,.948,tone[row],Kit.WOOD,.007)
		k.box(0,.79,.529*side,3.19,.093,.151,"d09f63",Kit.WOOD,.014)
		k.box(1.52*side,.79,0,.151,.093,.906,"c08e59",Kit.WOOD,.014)
		# Recessed dark seam beneath each pair of boards.
		k.box(0,.485,.508*side,3.09,.48,.072,"57432e",Kit.WOOD)
		k.box(1.492*side,.485,0,.075,.48,.93,"59432b",Kit.WOOD)
		for u in [-1.08,0.,1.08]:
			k.box(u,.477,.6*side,.116,.697,.057,"444c47",Kit.METAL,.007)
			for y in [.295,.686]:
				k.box(u,y,.631*side,.052,.051,.018,"b7a480",Kit.METAL)
	# Steel ties fold over the plank ends. Keep the middle of the
	# water open and below the lip, with a muted stain at the waterline.
	for u in [-1.08,0.,1.08]:
		for side in [-1,1]:
			k.box(u,.838,.532*side,.121,.032,.195,"7f877c",Kit.METAL)
	k.box(0,.623,0,2.897,.116,.945,"304844",Kit.WOOD)
	k.box(0,.677,0,2.859,.016,.901,"407977",Kit.GLAZE)
	for glint in [Vector3(-1.21,.08,.22),Vector3(-1.18,-.05,.14),Vector3(-.21,-.2,.54),Vector3(.48,.13,.21),Vector3(.81,.19,.42)]:
		k.box(glint.x,.688,glint.y,glint.z,.009,.033,"96bfaf",Kit.GLAZE)

# Painted cast-iron pump. Its handle parks outward and the brass
# outlet returns inside the open basin.
func _pump() -> void:
	var k := _kit
	k.at(-1.86,0,0)
	k.hit(0,.783,0,.431,1.566,.46)
	k.box(0,.059,0,.543,.145,.56,"81755d",Kit.STONE,.026)
	k.box(0,.183,0,.36,.12,.36,"49544f",Kit.METAL,.021)
	k.box(0,.676,0,.19,.983,.19,"873c2c",Kit.METAL,.017)
	k.box(0,1.218,0,.285,.413,.276,"c44929",Kit.METAL,.026)
	for h in [.295,.98,1.413]:
		k.box(0,h,0,.317,.092,.303,"543f32",Kit.METAL,.011)
	k.box(.394,1.222,0,.64,.15,.15,"b44723",Kit.METAL,.016)
	k.box(.664,1.129,0,.162,.249,.163,"a93d22",Kit.METAL,.013)
	k.box(.664,.996,0,.181,.065,.184,"c89951",Kit.METAL)
	k.box(0,1.555,0,.11,.213,.145,"4f504b",Kit.METAL)
	k.box(-.23,1.638,0,.79,.092,.116,"b94727",Kit.METAL,.012)
	k.box(0,1.588,0,.106,.107,.199,"d0b076",Kit.METAL)
	k.box(-.61,1.551,0,.096,.224,.098,"4e4136",Kit.METAL,.01)
	k.at(0,0,0)
	_pad(-1.86,0,.69,.71)

func _tread() -> void:
	var k := _kit
	for stone in [Vector3(-2.31,.31,.39),Vector3(-2.16,.58,.27),Vector3(-2.48,.77,.18),Vector3(1.72,.51,.38),Vector3(1.85,.19,.26),Vector3(2.08,.3,.17)]:
		var span:float = stone.z
		k.box(stone.x,.025,stone.y,span,span*.51,span*.79,"857560",Kit.STONE,.035)
		_pad(stone.x,stone.y,span,span*.79)
	k.layer = "wear"
	k.box(0,-.022,-.22,3.3,.057,.66,"706040",Kit.STONE)
	for j in 14:
		var x := -2.31+.31*j
		var depth := 1.03+.26*cos(j*1.14)+.14*cos(j*.46)
		k.box(x,-.02,.043+depth*.5,.31,.057,depth,"876f4b" if j<4 else "8d8150",Kit.STONE)
	for i in 42:
		var depth := k.rng.randf_range(.82,1.46)
		var x := k.rng.randf_range(-2.47,1.96)
		k.box(x,-.012,depth,k.rng.randf_range(.064,.27),.055+.00021*i,.099,["95794c","826943","a68d5e","777937"][i%4],Kit.STONE)

func _shed_bed(shed) -> void:
	# The four existing south-wall shrubs start at the raised shed
	# datum. Earth runs back to the wall and seats the stems by 12 mm.
	var k := _kit
	var p:Vector3 = shed.to_global(Vector3(shed.width+.511,0.,-shed.depth+2.849))
	var root := k.to_local(p)
	k.frame = Transform3D(Basis.IDENTITY,root)
	k.box(0,-.046,-.136,4.18,.116,.824,"917a51",Kit.STONE)
	k.box(.018,-.056,.292,4.38,.094,.181,"7a7041",Kit.STONE)
	for i in 13:
		var u := (i-6)*.31
		k.box(u,-.059,.397,.31,.068,.143+.087*cos(i*1.97),"76753f" if i%3 else "737f41",Kit.STONE)
	for i in 26:
		var x := k.rng.randf_range(-2.,2.)
		var z := k.rng.randf_range(-.41,.248)
		k.box(x,.009,z,k.rng.randf_range(.073,.23),.021+.00078*i,.082,"a08b5f" if i%3 else "756339",Kit.STONE)
	footprints.append(Vector4(p.x,p.z,2.12,.46))
