extends Node3D
## A removable, visual practice target. No physics bodies are added to town.
var pivot := Node3D.new()
var neck := Node3D.new()
var burst := MeshInstance3D.new()
var pause := 0.
var impulse := Vector3.ZERO
var flash := StandardMaterial3D.new()
var dart: Array[MeshInstance3D] = []
var last_serial := -1
var hits := 0
var age := 1.
var heavy := false
var direction := 1.
var contact := Vector3.ZERO

func setup(builder) -> void:
	top_level = true
	add_child(pivot)
	for angle in [-.72,.72]:
		builder.block(self,Vector3(0,.05,0),Vector3(.84,.10,.10),"583630").rotation.y = angle
	builder.block(self,Vector3(0,.14,0),Vector3(.21,.2,.21),"906041")
	pivot.position.y = .22
	builder.block(pivot,Vector3(0,.51,0),Vector3(.125,1.1,.12),"633d2d")
	builder.block(pivot,Vector3(0,.84,0),Vector3(.9,.13,.13),"986140")
	builder.block(pivot,Vector3(0,.69,0),Vector3(.52,.63,.29),"a3653c")
	builder.block(pivot,Vector3(0,.69,0),Vector3(.46,.66,.325),"e2b16a")
	for y in [.45,.94]:
		builder.block(pivot,Vector3(0,y,0),Vector3(.54,.059,.34),"64392d")
	for i in 3:
		var tile=builder.block(pivot,Vector3(0,.7,.171+i*.01),Vector3(.29-i*.093,.29-i*.093,.018),["b22d22","fff1cb","c03b27"][i])
		tile.rotation.z=PI*.25
	builder.block(pivot,Vector3(0,1.21,0),Vector3(.32,.30,.32),"db9d54")
	builder.block(pivot,Vector3(0,1.16,0),Vector3(.33,.041,.331),"64392d")
	builder.block(pivot,Vector3(0,1.33,0),Vector3(.346,.074,.335),"aa3323")
	for x in [-.07,.07]:
		builder.block(pivot,Vector3(x,1.232,.162),Vector3(.034,.044,.018),"30272b")
		builder.block(pivot,Vector3(x*5.35,.84,0),Vector3(.084,.149,.149),"62443b")
	flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.albedo_color = Color("fff8cf")
	for i in 12:
		var spark: MeshInstance3D = builder.block(self,Vector3.ZERO,Vector3(.028,.135,.028),"ffaf45")
		if i%2 == 0: spark.material_override = flash
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.hide()
		dart.append(spark)

func _flash(on: bool) -> void:
	for part in pivot.get_children():
		part.material_overlay = flash if on else null

func check_hit(origin: Vector3, tip: Vector3, serial: int, which: int) -> void:
	if serial == last_serial: return
	var near := Geometry3D.get_closest_points_between_segments(origin,tip,
		global_position+Vector3.UP*.78,global_position+Vector3.UP*1.39)
	var point := near[0]
	if point.distance_squared_to(near[1]) > .26*.26: return
	last_serial = serial
	hits += 1
	heavy = which >= 2
	direction = -1. if which == 1 else 1.
	age = 0.
	contact = to_local(point)
	contact.z = maxf(contact.z,.18)
	_flash(true)

func _process(dt: float) -> void:
	if age >= .56:return
	age += dt
	if age >= .053 and age-dt < .053: _flash(false)
	var kick := sin(age*24.)*exp(-age*8.)*(.58 if heavy else .35)
	pivot.rotation = Vector3(-kick,0.,direction*kick*.65) if age < .56 else Vector3.ZERO
	var t := minf(age/.24,1.)
	for i in dart.size():
		var ray := dart[i]
		ray.visible = t<1.
		if not ray.visible: continue
		var a := i*TAU/dart.size()+.22
		var axis := Vector3(cos(a),sin(a),.22+.16*(i%3)).normalized()
		ray.position = contact+axis*(.11+t*(.36+(i%4)*.092)) - Vector3.UP*t*t*.24
		ray.quaternion = Quaternion(Vector3.UP,axis)
		ray.scale = Vector3.ONE * (1.3 if heavy else .95)*(1.-t*t)
