extends Node3D
## Original one-handed sword, in metres. The palm is at zero, +Z is the point.
const TIP := .866
const RISE := .092
const EDGE_START := .133
const CONTACT_EDGE := [Vector2(.453,-.028),Vector2(.611,-.018),Vector2(.731,0.),
	Vector2(.798,.0315),Vector2(TIP,RISE)]
var edge_mesh := Node3D.new()
var last_sample := {}
const HISTORY := [.093,.084,.132,.106]
const STOP := [.033,.025,.058,.071]
var sound := preload("res://scenes/dev/greyford_v2/kestrel_audio.gd").new()
var recoil := Vector3.ZERO
var recoil_time := 1.
var recoil_span := .15
const Target := preload("res://scenes/dev/greyford_v2/mira_target.gd")
var target: Target
var steel := Node3D.new()
var trail := ImmediateMesh.new()
var ribbon := MeshInstance3D.new()
var history: Array[Dictionary] = []
var elapsed := 0.0
var materials := {}
var shock := MeshInstance3D.new()
var shock_age := 0.
const Dust := preload("res://scripts/mechanic_lab_movement_dust.gd")
const Slam := preload("res://materials/mechanic_lab_ground_slam.gdshader")
var dust: Dust
var surface_at: Callable
var receiver := {}
var impact_token := -1
var wave := ShaderMaterial.new()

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

# Eight facets across the section. Keep a dark spine and a broad bright bevel
# so the cutting edge stays legible on the small silhouette at gameplay zoom.
func _blade() -> MeshInstance3D:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var finish := ["56687b","859bb0","c8deea","f7fbff","f7fbff","c8deea","859bb0","56687b"]
	var previous: Array[Vector3] = []
	# Distance from grip, centreline rise, blade width and half thickness.
	for station in [[EDGE_START,0.,.073,.016],[.224,.0,.068,.015],
			[.453,.004,.064,.013],[.611,.016,.068,.012],
			[.731,.036,.072,.011],[.798,.058,.053,.008],[TIP,RISE,0.,0.]]:
		var ring: Array[Vector3] = []
		for uv: Vector2 in [Vector2(0,.5),Vector2(.92,.38),Vector2(1,.13),Vector2(.90,-.24),
				Vector2(0,-.5),Vector2(-.90,-.24),Vector2(-1,.13),Vector2(-.92,.38)]:
			ring.append(Vector3(uv.x*station[3],station[1]+uv.y*station[2],station[0]-EDGE_START))
		if not previous.is_empty():
			for i in 8:
				var j := (i+1)%8
				mesh.set_color(Color(finish[i]))
				mesh.add_vertex(previous[i])
				mesh.add_vertex(previous[j])
				mesh.add_vertex(ring[j])
				if station[0] < TIP:
					mesh.add_vertex(previous[i])
					mesh.add_vertex(ring[j])
					mesh.add_vertex(ring[i])
		previous = ring
	mesh.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh = mesh.commit()
	var steel_finish := StandardMaterial3D.new()
	steel_finish.vertex_color_use_as_albedo = true
	steel_finish.vertex_color_is_srgb = true
	steel_finish.roughness = .37
	steel_finish.metallic = .23
	blade.material_override = steel_finish
	blade.set_layer_mask_value(2,true)
	return blade

func _ready() -> void:
	add_child(sound)
	steel.name = "Kestrel"
	add_child(steel)
	block(steel,Vector3(0,0,-.007),Vector3(.049,.052,.204),"382833")
	for i in 5:
		block(steel,Vector3(0,0,-.078+i*.034),Vector3(.053,.055,.022),"80412e").rotation.x = .16
	block(steel,Vector3(0,0,-.112),Vector3(.067,.074,.036),"b56a35")
	block(steel,Vector3(0,0,-.135),Vector3(.056,.057,.018),"f2bf72")
	# A short turned quillon and a brass bow around the knuckles.
	block(steel,Vector3(0,0,.091),Vector3(.063,.165,.034),"bc7135")
	block(steel,Vector3(0,.083,.10),Vector3(.052,.046,.028),"ffce7d").rotation.x = .46
	block(steel,Vector3(0,-.094,.062),Vector3(.036,.023,.080),"e5a14f").rotation.x = -.54
	block(steel,Vector3(0,-.114,-.02),Vector3(.032,.022,.104),"e9ab5c")
	block(steel,Vector3(0,-.066,-.091),Vector3(.034,.023,.110),"b66a37").rotation.x = 1.16
	block(steel,Vector3(0,.0,.12),Vector3(.065,.084,.044),"354454")
	block(steel,Vector3(0,.0,.139),Vector3(.051,.08,.012),"eab268")
	block(steel,Vector3(0,.0,.102),Vector3(.071,.036,.036),"6fddd0").rotation.x = PI*.25
	steel.add_child(edge_mesh)
	edge_mesh.position.z = EDGE_START
	edge_mesh.add_child(_blade())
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
	var ring := PlaneMesh.new()
	ring.size = Vector2.ONE*1.88
	shock.mesh = ring
	wave.shader = Slam
	wave.set_shader_parameter(&"aerial",true)
	wave.set_shader_parameter(&"original_aerial_radius_range",Vector2(.68/.94,1.))
	shock.material_override = wave
	shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shock.hide()
	add_child(shock)
	shock.top_level = true

func setup_impact(actor: CharacterBody3D, stride: Node3D) -> void:
	actor.heavy_jump_landed.connect(_impact_floor.bind(actor))
	# Share the existing pool with unarmed movement. The attack owns slam FX.
	dust = Dust.new()
	if dust.setup(actor, null, stride.step_surface, Callable(), _skip_landing, stride.step_size):
		stride.add_child(dust)
		dust.use_gauntlet_debris(Callable())
	else:
		dust.free()
		dust = null

func _skip_landing(_point: Vector3) -> Dictionary:
	return {}

func _impact_floor(p: Vector3, forward: Vector3, token: int, _height: float, actor: CharacterBody3D) -> void:
	if not visible: return
	# Sample the receiver on the physics thread. Shorten the reach at walls,
	# and never put a floating wave over an unsupported ledge.
	var space := actor.get_world_3d().direct_space_state
	var start := p+Vector3.UP*.33
	var ray := PhysicsRayQueryParameters3D.create(start,start+forward.normalized()*1.35,1,[actor.get_rid()])
	var barrier := space.intersect_ray(ray)
	ray.from = ray.to if barrier.is_empty() else barrier.position-forward.normalized()*.12
	ray.to = ray.from-Vector3.UP*.67
	receiver = space.intersect_ray(ray)
	impact_token = token
	if not receiver.is_empty(): receiver["blocked"] = not barrier.is_empty()

func ground_pulse(tip: Vector3, token: int) -> void:
	if token != impact_token or receiver.is_empty(): return
	var point: Vector3 = receiver.position
	var normal: Vector3 = receiver.normal
	if normal.y < .65: return
	if not receiver.blocked:
		point += (tip-point).slide(normal).limit_length(.22)
	var surface: String = surface_at.call(point) if surface_at.is_valid() else "stone"
	wave.set_shader_parameter(&"stone_receiver",surface=="stone")
	wave.set_shader_parameter(&"tint",Dust.SURFACE_DUST[surface].lightened(.36))
	wave.set_shader_parameter(&"progress",0.)
	shock.global_transform = Transform3D(Basis(Quaternion(Vector3.UP,normal)),point+normal*.033)
	shock_age = 0.
	shock.show()
	if dust:
		var tick := Engine.get_physics_frames()
		# Kick up the large puff at the trailing foot; only small chips
		# at the steel, so the actual contact stays readable from the side.
		dust.emit_combat_puff(global_position,surface,tick)
		dust.emit_combat_debris(point,surface,tick,false,shock.global_basis)

func _process(dt: float) -> void:
	recoil_time += dt
	if not shock.visible: return
	shock_age += dt
	var t := minf(1.,shock_age/.23)
	wave.set_shader_parameter(&"progress",t)
	if t >= 1.: shock.hide()

func reset_feedback() -> void:
	recoil_time = 1.
	sound.reset()

func camera_kick() -> Vector3:
	if recoil_time >= recoil_span: return Vector3.ZERO
	var t := recoil_time/recoil_span
	return recoil * sin(t*TAU*1.29)*pow(1.-t,2.3)

func clear() -> void:
	last_sample = {}
	edge_mesh.scale.z = 1.
	history.clear()
	trail.clear_surfaces()
	shock.hide()

func remove_target() -> void:
	if target:
		target.queue_free()
		target = null

func toggle_target(actor: CharacterBody3D) -> void:
	if target:
		remove_target()
		return
	var forward: Vector3 = actor.visual.global_basis.z.normalized()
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
	target.global_rotation.y = actor.visual.global_rotation.y + PI

func tip_position() -> Vector3:
	return edge_mesh.to_global(Vector3(0,RISE,TIP-EDGE_START))

func sweep(dt: float, cutting: bool, serial: int, strike: int) -> void:
	elapsed += dt
	var origin := steel.global_position
	var offset := tip_position()-origin
	var edge := offset.normalized()
	var current := {"at":elapsed,"origin":origin,"axis":edge,"radius":offset.length(),"center":global_position}
	var prev := last_sample if not last_sample.is_empty() else current
	last_sample = current
	if not cutting and history.is_empty(): return
	var life: float = HISTORY[strike]
	while not history.is_empty() and elapsed-history[0].at > life:
		history.pop_front()
	if cutting:
		if history.is_empty(): history.append(prev)
		# Keep the streak rounded around the moving actor instead of letting
		# the straight chord between successive grip positions flatten it.
		var before: Vector3 = prev.origin + prev.axis*prev.radius - prev.center
		var after := origin+offset-global_position
		var start_radius := Vector2(before.x,before.z).length()
		var end_radius := Vector2(after.x,after.z).length()
		# Interpolate the horizontal sweep and lift independently. A spherical
		# shortcut over a large frame gap can lift a return cut over the head.
		var start := Vector2(atan2(prev.axis.x,prev.axis.z),asin(clampf(prev.axis.y,-1.,1.)))
		var turn := Vector2(angle_difference(start.x,atan2(edge.x,edge.z)),asin(clampf(edge.y,-1.,1.))-start.y)
		var velocity := (origin+offset-Vector3(prev.origin)-Vector3(prev.axis)*float(prev.radius))/maxf(dt,.001)
		var energy := smoothstep(3.,56.,velocity.length())
		var count := clampi(ceili((prev.axis.angle_to(edge) if strike==3 else turn.length())/.085),1,48)
		for i in range(1,count+1):
			var u := float(i)/count
			var pivot: Vector3 = prev.origin.lerp(origin,u)
			var angles := start+turn*u
			var axis := Vector3(sin(angles.x)*cos(angles.y),sin(angles.y),cos(angles.x)*cos(angles.y))
			if strike == 3: axis = prev.axis.slerp(edge,u)
			var length := lerpf(prev.radius,current.radius,u)
			var tip := pivot + axis*length
			var streak := tip
			if strike < 3:
				var center: Vector3 = prev.center.lerp(global_position,u)
				var radial := Vector2(tip.x-center.x,tip.z-center.z).normalized()
				var distance := lerpf(start_radius,end_radius,u)
				streak.x = center.x+radial.x*distance
				streak.z = center.z+radial.y*distance
			history.append({"at":lerpf(prev.at,elapsed,u),"origin":streak-axis*length,"axis":axis,"radius":length,"power":energy})
			if target and target.last_serial != serial:
				var impulse := velocity.normalized()
				if target.check_hit(pivot+axis*EDGE_START,tip,serial,strike,impulse,STOP[strike]):
					sound.impact(strike)
					recoil_time = .008
					recoil_span = .145 if strike < 2 else .21
					recoil = impulse * float([.057,.048,.105,.135][strike])
	trail.clear_surfaces()
	if history.size()<2: return
	# A cool, narrow crescent with a tapered tail. Keep the distance to
	# the pivot smooth even when the arm straightens across a frame.
	var start_time: float = history.front().at
	var span: float = maxf(.001,history.back().at-start_time)
	var decay := 1. - smoothstep(0.,life,elapsed-history.back().at)
	var breadth: float = [.91,.81,1.29,1.16][strike]
	for band in 4:
		trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for frame in history:
			var progress: float = (frame.at-start_time)/span
			var power: float = frame.get("power",0.)
			var fade := smoothstep(0.,.37,progress)*decay*(.14+.86*power)
			var width := (.06+.94*sqrt(progress))*(.54+.46*smoothstep(.0,.09,1.-progress))*breadth*(.31+.69*power)
			for k in [band,band+1]:
				var ink := Color("49c6ff") if k!=2 else Color(1.8,2.2,2.5)
				if strike >= 2 and k!=2: ink = Color("68edff")
				ink.a = fade * [0.,.69,1.,.61,0.][k]
				trail.surface_set_color(ink)
				var radius: float = frame.radius+.055+width*[-.145,-.052,.0,.043,.13][k]
				trail.surface_add_vertex(frame.origin + frame.axis * radius)
		trail.surface_end()
