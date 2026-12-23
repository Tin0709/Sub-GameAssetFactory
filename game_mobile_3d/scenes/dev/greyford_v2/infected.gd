extends "res://scripts/mechanic_lab_zombie.gd"
## Same controller, attack notifies and six physical bodies as the arena.
## Only the local segmented resident is visible.
const Resident := preload("res://scenes/dev/greyford_v2/quick_mart_walker.gd")
var skin := Resident.new()
var binding := {}
var prior_flash := 0.
var screened := false
var reaction := 0.
var last_hit := 0
var material := ShaderMaterial.new()
var pack_paint: ShaderMaterial

func _ready() -> void:
	var kind := _crowd_slot % 3
	skin.setup(kind)
	skin.lead = kind % 2
	add_child(skin)
	_mesh.hide()
	_body_height = 1.65*skin.size_factor
	_live_capsule = _live_capsule.duplicate()
	_live_capsule.height = _body_height
	_live_capsule.radius = .325*skin.size_factor
	_live_collision.shape = _live_capsule
	_live_collision.position.y = _body_height*.5
	_live_collision.original_shape = _live_capsule
	_live_collision.original_height = _body_height
	_live_collision.original_radius = _live_capsule.radius
	_live_collision.original_pose = _live_collision.transform
	_feedback.position.y = _body_height-HEIGHT
	_roam_speed = [1.07,.92,1.32][kind]
	max_health = [BASE_HEALTH,TRAINING_HEALTH,24][kind]
	super._ready()
	var sk: Skeleton3D = ragdoll.skeleton
	for key in ragdoll.bodies:
		var body: PhysicalBone3D = ragdoll.bodies[key]
		var bind := sk.get_bone_global_rest(sk.find_bone(body.bone_name))
		binding[key] = (global_basis.inverse()*sk.global_basis*bind.basis).orthonormalized().inverse()
	material.shader = preload("res://scenes/dev/greyford_v2/infected.gdshader")
	for piece in skin.pieces: piece.material_override = material
	if kind == 2:
		pack_paint = material.duplicate()
		skin.chest.material_override = pack_paint
	_pose(0.)

# Greyford's terrain is a trimesh, not the flat arena's box. Retain the
# Lab's capsule clearance test and require walkable ground at the endpoint.
func _pick_roam_destination() -> Vector3:
	var space := get_world_3d().direct_space_state
	_prepare_lab_path_sweep(true)
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.DOWN,LEVEL_COLLISION_MASK)
	for i in LAB_ROAM_ATTEMPTS:
		var offset := Vector3.BACK.rotated(Vector3.UP,_roam_rng.randf()*TAU)*_roam_rng.randf_range(1.5,3.85)
		var goal := _roam_origin+offset
		var travel := (goal-global_position).slide(Vector3.UP)
		if travel.length_squared() < 1. or _lab_path_fraction(space,travel)<1.: continue
		ray.from = goal+Vector3.UP*.75
		ray.to = goal-Vector3.UP*.75
		var hit := space.intersect_ray(ray)
		if hit and hit.normal.y > .84 and absf(hit.position.y-global_position.y)<.15 and _lab_path_end_clear(space,travel):
			return hit.position
	return Vector3.INF

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if health > 0: _pose(delta)
	elif ragdoll.running and not _corpse_parked: _collapse(delta)

func _pose(dt: float) -> void:
	var clip := _living_state(animation.current_animation)
	var time := animation.current_animation_position if animation.is_playing() else 0.
	var progress := time/maxf(animation.current_animation_length,.001) if animation.is_playing() else 1.
	if last_hit != _hit_index:
		reaction = .66
		last_hit = _hit_index
	reaction = move_toward(reaction,0.,dt*4.)
	var stagger := sin(PI*sqrt(progress)) if clip == STAGGER else reaction
	var prev := skin.phase
	skin.animate(dt,get_real_velocity(),_target_aggressive,is_on_floor(),
		time if clip == ATTACK else -1.,stagger,1.-progress if clip == SPAWN else 0.)
	# Contact follows the visible boot, not the hidden arena animation.
	if floori(prev*2.) != floori(skin.phase*2.) and is_on_floor():
		var foot: Node3D = skin.legs[0 if skin.phase<.5 else 1][2]
		var point := foot.global_position-Vector3.UP*.131*skin.size_factor
		get_parent().audio.queue_zombie_step(point,get_parent().surface(point))

func present_skin(hide_body: bool) -> void:
	if screened != hide_body:
		screened = hide_body
		skin.visible = not screened
		if _feedback.bar_slot >= 0:
			_feedback.health_bars.set_bar_obscured(_feedback.bar_slot,screened)
	var flash := float(_mesh.get_instance_shader_parameter(&"hit_flash")) if _flash_left>0. else 0.
	if flash != prior_flash:
		prior_flash = flash
		material.set_shader_parameter("flash",flash)
		if pack_paint: pack_paint.set_shader_parameter("flash",flash)
	if health <= 0:
		material.set_shader_parameter("fade",smoothstep(0.,.44,corpse_lifetime-_corpse_age))
		material.set_shader_parameter("grey",smoothstep(.1,.8,_corpse_age))
		if pack_paint:
			pack_paint.set_shader_parameter("fade",material.get_shader_parameter("fade"))
			pack_paint.set_shader_parameter("grey",material.get_shader_parameter("grey"))

func _axis(key: String) -> Basis:
	return ragdoll.bodies[key].global_basis.orthonormalized()*binding[key]

func _collapse(dt: float) -> void:
	skin.mode = "ragdoll"
	var body: PhysicalBone3D = ragdoll.bodies.Chest
	var axes := _axis("Chest")
	var u := smoothstep(.0,.135,_corpse_age)
	var grounded := smoothstep(.24,.52,_corpse_age) if _corpse_landed else 0.
	if pack_paint: pack_paint.set_shader_parameter("pack_pressure",.69*grounded*smoothstep(.42,.96,axes.z.y))
	var pelvis := body.global_position-axes.y*.235*skin.size_factor
	skin.hips.global_position = skin.hips.global_position.lerp(pelvis,u)
	skin.chest.global_basis = skin.chest.global_basis.orthonormalized().slerp(axes,u).scaled(Vector3.ONE*skin.size_factor)
	skin.head.global_basis = skin.head.global_basis.orthonormalized().slerp(_axis("Head"),u).scaled(Vector3.ONE*skin.size_factor)
	# Keep all child joint origins attached. The Lab rig has no elbows or
	# knees, so relax those gradually as the six parent bodies tumble.
	var settle := 1.-exp(-dt*13.)
	for i in 2:
		var suffix := ".R" if i==0 else ".L"
		var arm: Array = skin.arms[i]
		var leg: Array = skin.legs[i]
		for entry in [[arm[0],"Arm"],[leg[0],"Leg"]]:
			var joint: Node3D = entry[0]
			var direction := _axis(entry[1]+suffix)
			# Lab upper limbs have a larger cross section. Let the narrower
			# hands drop to the floor once the chest has finished rolling.
			if joint==arm[0] and absf(axes.y.y)<.32 and absf(axes.z.y)>.78:
				var down := -direction.y
				var lowered := (down+Vector3.DOWN*.28*grounded).normalized()
				direction = Basis(Quaternion(down,lowered))*direction
			joint.global_basis = joint.global_basis.orthonormalized().slerp(direction,u).scaled(Vector3.ONE*skin.size_factor)
		arm[1].rotation = arm[1].rotation.lerp(Vector3(-.17,0,0),settle)
		arm[2].rotation = arm[2].rotation.lerp(Vector3(.09,0,0),settle)
		leg[1].rotation = leg[1].rotation.lerp(Vector3(.105,0,0),settle)
		leg[2].rotation = leg[2].rotation.lerp(Vector3.ZERO,settle)
