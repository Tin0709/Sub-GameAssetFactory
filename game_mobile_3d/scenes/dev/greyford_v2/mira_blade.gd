extends Node3D
## Original one-handed sword, in metres. The palm is at zero, +Z is the point.
const TIP := 0.98
const HISTORY := 0.095
const Target := preload("res://scenes/dev/greyford_v2/mira_target.gd")
var target: Target
var steel := Node3D.new()
var trail := ImmediateMesh.new()
var ribbon := MeshInstance3D.new()
var history: Array[Dictionary] = []
var elapsed := 0.0
var materials := {}

func block(parent: Node3D, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	part.mesh = box
	part.position = at
	if not materials.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(color)
		paint.roughness = 0.49
		materials[color] = paint
	part.material_override = materials[color]
	part.set_layer_mask_value(2, true)
	parent.add_child(part)
	return part

func _ready() -> void:
	steel.name = "Kestrel"
	add_child(steel)
	block(steel, Vector3.ZERO, Vector3(.054,.057,.30), "442934")
	for i in 6:
		block(steel, Vector3(0,0,-.109+i*.041), Vector3(.06,.062,.018), "905439")
	block(steel, Vector3(0,0,-.151), Vector3(.087,.087,.052), "ce8041")
	block(steel, Vector3(0,0,-.184), Vector3(.06,.061,.024), "5b393a")
	block(steel, Vector3(0,0,.14), Vector3(.08,.31,.054), "8d462a")
	block(steel, Vector3(0,0,.157), Vector3(.088,.306,.026), "ffc366")
	for sign_y in [-1.0,1.0]:
		block(steel, Vector3(0,sign_y*.144,.185),Vector3(.073,.056,.063),"ef9b3d")
		block(steel, Vector3(0,sign_y*.166,.215),Vector3(.058,.039,.043),"ffdb8a")
	block(steel, Vector3(0,0,.17), Vector3(.104,.119,.116), "784331").rotation.x = PI*.25
	block(steel, Vector3(0,0,.17), Vector3(.111,.073,.073), "4aead6").rotation.x = PI*.25
	# Stepped edge, pale cutting face and an indigo fuller.
	for step in [[.206,.84,.068],[.84,.901,.049],[.901,.948,.031],[.948,TIP,.014]]:
		var z: float = (step[0]+step[1])*.5
		var length: float = step[1]-step[0]
		var half: float = step[2]
		block(steel,Vector3(0,0,z),Vector3(.038,half*2,length),"8fb8d2")
		for y in [-1.,1.]:
			block(steel,Vector3(0,y*(half-.009),z),Vector3(.042,.018,length),"efffff")
	block(steel,Vector3(0,0,.506),Vector3(.045,.049,.558),"304d70")
	block(steel,Vector3(0,0,.526),Vector3(.048,.019,.482),"62c4ce")
	for i in 3:
		block(steel,Vector3(0,0,.286+.06*i),Vector3(.051,.028,.028),"d5ffff").rotation.x=PI*.25
	ribbon.mesh = trail
	add_child(ribbon)
	ribbon.top_level = true
	ribbon.global_transform = Transform3D.IDENTITY
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	ribbon.material_override = paint

func clear() -> void:
	history.clear()
	trail.clear_surfaces()

func remove_target() -> void:
	if target:
		target.queue_free()
		target = null

func toggle_target(actor: CharacterBody3D) -> void:
	if target:
		remove_target()
		return
	var forward := global_basis.z.normalized()
	var from := actor.global_position + Vector3.UP*.95
	var to := from + forward*1.27
	var space := actor.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(from,to,actor.collision_mask,[actor.get_rid()])
	if not space.intersect_ray(ray).is_empty(): return
	ray.from = to
	ray.to = to - Vector3.UP*1.33
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or absf(hit.position.y - actor.global_position.y) > .32: return
	target = Target.new()
	add_child(target)
	target.setup(self)
	target.global_position = hit.position
	target.global_rotation.y = global_rotation.y + PI

func sweep(dt: float, cutting: bool, serial: int, heavy: bool) -> void:
	elapsed += dt
	if not cutting and history.is_empty(): return
	while not history.is_empty() and elapsed-history[0].at > HISTORY:
		history.pop_front()
	if cutting:
		var edge := steel.global_basis.z
		var origin := steel.global_position
		var prev: Dictionary = history.back() if not history.is_empty() else {"at":elapsed,"origin":origin,"axis":edge}
		var count := clampi(ceili(edge.angle_to(prev.axis)/.11),1,18)
		for i in range(1,count+1):
			var u := float(i)/count
			var pivot: Vector3 = prev.origin.lerp(origin,u)
			var axis: Vector3 = prev.axis.slerp(edge,u)
			history.append({"at":lerpf(prev.at,elapsed,u), "origin":pivot, "axis":axis})
			if target and target.last_serial != serial:
				target.check_hit(pivot+axis*.19,pivot+axis*TIP,serial,heavy,edge.x)
	trail.clear_surfaces()
	if history.size()<2: return
	var tint := Color("ffaa43") if heavy else Color("48dcea")
	# Thin bright edge and broad translucent falloff. Anchor every strip to
	# measured blade poses in world space so movement leaves a curved wake.
	for band in 3:
		trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for frame in history:
			var fade := pow(1.0 - (elapsed - frame.at)/HISTORY, 1.25)
			for k in [band,band+1]:
				var ink := Color.WHITE if k >= 2 else tint
				ink.a = fade * [0.,.38,.94,0.][k]
				trail.surface_set_color(ink)
				trail.surface_add_vertex(frame.origin + frame.axis * [.25,.81,.955,1.015][k])
		trail.surface_end()
