extends Node3D
## A removable, visual practice target. No physics bodies are added to town.
var pivot := Node3D.new()
var neck := Node3D.new()
var burst: MeshInstance3D
var rays: Array[MeshInstance3D] = []
var pause := 0.
var impulse := Vector3.ZERO
var flash := StandardMaterial3D.new()
var highlight := StandardMaterial3D.new()
var dart: Array[MeshInstance3D] = []
var last_serial := -1
var hits := 0
var age := 1.
var heavy := false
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
	pivot.add_child(neck)
	neck.position.y = 1.06
	builder.block(neck,Vector3(0,.15,0),Vector3(.32,.30,.32),"db9d54")
	builder.block(neck,Vector3(0,.10,0),Vector3(.33,.041,.331),"64392d")
	builder.block(neck,Vector3(0,.27,0),Vector3(.346,.074,.335),"aa3323")
	for x in [-.07,.07]:
		builder.block(neck,Vector3(x,.172,.162),Vector3(.034,.044,.018),"30272b")
		builder.block(pivot,Vector3(x*5.35,.84,0),Vector3(.084,.149,.149),"62443b")
	flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.albedo_color = Color(1.7,1.35,.67)
	highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	highlight.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight.albedo_color = Color(1.36,.95,.44,.54)
	burst = builder.block(self,Vector3.ZERO,Vector3(.125,.125,.075),"ffd470")
	burst.material_override = flash
	burst.rotation.z = PI*.25
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.hide()
	for i in 2:
		var ray: MeshInstance3D = builder.block(self,Vector3.ZERO,Vector3(.025,.44,.023),"ffe880")
		ray.material_override = flash
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ray.hide()
		rays.append(ray)
	for i in 12:
		var spark: MeshInstance3D = builder.block(self,Vector3.ZERO,Vector3(.028,.135,.028),"ffaf45")
		if i%2 == 0: spark.material_override = flash
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spark.hide()
		dart.append(spark)

func _flash(on: bool) -> void:
	for joint in [pivot,neck]:
		for part in joint.get_children():
			if part is MeshInstance3D: part.material_overlay = highlight if on else null

func check_hit(origin: Vector3, tip: Vector3, serial: int, which: int, velocity: Vector3, hold: float) -> bool:
	if serial == last_serial: return false
	var near := Geometry3D.get_closest_points_between_segments(origin,tip,
		global_position+Vector3.UP*.78,global_position+Vector3.UP*1.39)
	var point := near[0]
	if point.distance_squared_to(near[1]) > .26*.26: return false
	last_serial = serial
	hits += 1
	heavy = which >= 2
	impulse = global_basis.inverse()*velocity
	pause = hold
	age = 0.
	contact = to_local(point)
	contact.z = maxf(contact.z,.205)
	burst.position = contact
	burst.show()
	for i in rays.size():
		var ray := rays[i]
		ray.position = contact+Vector3.BACK*.021
		ray.rotation.z = atan2(impulse.y,impulse.x)+.32+i*PI*.5
		ray.show()
	pivot.rotation = Vector3(-.055,0.,-.054*impulse.x)
	neck.rotation = Vector3.ZERO
	_flash(true)
	return true

func _process(dt: float) -> void:
	if age >= .56:return
	age += dt
	if age >= .033 and age-dt < .033: _flash(false)
	var travel := maxf(0.,age-pause)
	var kick := sin(travel*27.)*exp(-travel*9.)*(.68 if heavy else .39)
	var snap := .055*exp(-travel*29.)
	var whip := sin(travel*34.)*exp(-travel*13.)*(.44 if heavy else .29)
	pivot.rotation = Vector3(-snap-kick*(.73-.26*impulse.y),kick*impulse.x*.25,-impulse.x*(snap+kick*.79))
	neck.rotation = Vector3(whip,.0,whip*impulse.x)
	if age >= .56:
		pivot.rotation = Vector3.ZERO
		neck.rotation = Vector3.ZERO
	burst.visible = age < .078
	burst.scale = Vector3.ONE*maxf(.01,(1.-age/.078)*(1.8 if heavy else 1.25))
	for i in rays.size():
		rays[i].visible = age < .095
		var size := (1.55 if heavy else 1.02)*(1.-smoothstep(.023,.095,age))
		rays[i].scale = Vector3(1.,maxf(.01,size*(.67 if i else 1.)),1.)
	var t := minf(age/.24,1.)
	for i in dart.size():
		var ray := dart[i]
		ray.visible = t<1.
		if not ray.visible: continue
		var a := i*TAU/dart.size()+.22
		var axis := (Vector3(cos(a),sin(a),.33+.16*(i%3))+impulse*.56).normalized()
		ray.position = contact+axis*(.11+t*(.36+(i%4)*.092)) - Vector3.UP*t*t*.24
		ray.quaternion = Quaternion(Vector3.UP,axis)
		ray.scale = Vector3.ONE * (1.3 if heavy else .95)*(1.-t*t)
