extends "res://scripts/mechanic_lab_zombies.gd"
## Adult encounter only. Keep the inherited group's children exclusively
## zombies, as required by the Lab strike and crowd queries.
const Infected := preload("res://scenes/dev/greyford_v2/infected.gd")
const Audio := preload("res://scripts/mechanic_lab_combat_audio.gd")
const Mix := preload("res://scripts/mechanic_lab_audio_mix.gd")
const Bundle := preload("res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/private_bundle.gd")
var mix: Mix
var movement: Mix.MovementAudio
var slam_serial := -1
var slam_frame := -1
var slam_point := Vector3.ZERO
var debris_frame := -1
const Sparks := preload("res://scripts/mechanic_lab_contact_sparks.gd")
const STARTS := [Vector3(13.35,.04,6.3),Vector3(21.42,.04,4.78),Vector3(17.93,.04,11.54)]
var host
var fx: Node3D
var audio: Audio
var sparks: Sparks
var pulse: OmniLight3D
var vitals: Label
var hp := 100
var enabled := true
var hunting := false
var hurt := 0.
var hurt_amount := 0
var red := ShaderMaterial.new()
var red_meshes := {}
var red_numbers: Node3D
var kills := 0
var _flash_serial := -1
var _contact_clock := -1.
var _screen := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.UP,1)

func setup(lab) -> void:
	host = lab
	_attacker = host.player
	_attacker_visual = _attacker.get("visual")
	actor_script = Infected
	set_lab_camera(host.camera)
	# Do not claim the Lab's single-flat-floor optimization in town.
	# Only adult assets are needed, no baby prewarm or arena skin preview.
	_load_assets()
	if not _visual or _ragdoll_layout.is_empty():
		push_warning("Greyford needs the local MechanicLab combat library.")
		return
	fx = Node3D.new()
	audio = Audio.new()
	mix = Mix.new()
	pulse = OmniLight3D.new()
	vitals = Label.new()
	red_numbers = Node3D.new()
	host.add_child(fx)
	health_bars = HealthBars.new()
	health_bars.crowd_anchor = _attacker
	fx.add_child(health_bars)
	health_bars.set_focus_only(true)
	damage_numbers = DamageNumbers.new()
	damage_numbers.setup(damage_digits())
	damage_numbers.health_bars = health_bars
	fx.add_child(damage_numbers)
	fx.add_child(red_numbers)
	red.shader = preload("res://materials/mechanic_lab_player_hit_flash.gdshader")
	sparks = Sparks.new()
	if sparks.setup(func() -> float: return host.player.render_presenter.display_clock):
		fx.add_child(sparks)
	else:
		sparks.free()
		sparks = null
	pulse.light_color = Color("ffbf69")
	pulse.omni_range = 2.35
	pulse.light_energy = 0.
	fx.add_child(pulse)
	var listener := AudioListener3D.new()
	_attacker.add_child(listener)
	listener.position.y = 1.2
	listener.make_current()
	fx.add_child(mix)
	audio.lab_mix = mix
	audio.zombie_listener = listener
	fx.add_child(audio)
	audio.queue_base_samples()
	# No preview hit when opening the lab.
	audio.set_enabled(true,_attacker.global_position,&"",&"silent")
	_setup_surfaces()
	var ref = host.player.reference_audio
	if ref:
		for voice in ref.voices: voice.bus = mix.bus_name(Mix.Layer.WEAPON)
		host.player.attack_accepted_timed.disconnect(ref.trigger_attack)
		host.player.attack_accepted_timed.connect(_swing)
	corpse_impact_audio_enabled = true
	zombie_telegraph_audio.connect(audio.zombie_telegraph)
	zombie_attack_audio.connect(audio.zombie_attack)
	zombie_idle_audio.connect(audio.queue_zombie_idle)
	corpse_impact.connect(func(p,_receiver,impulse): audio.queue_corpse_impact(p,surface(p),impulse))
	sabre_contact.connect(_contact)
	melee_contact_visual.connect(_feedback_hit)
	player_hit.connect(_hurt)
	host.player.grounded_sabre_impact.connect(_strike)
	host.player.heavy_jump_landed.connect(_slam)
	host.player.presentation_reset.connect(cancel_pending_landings)
	vitals.position = Vector2(18,96)
	vitals.add_theme_stylebox_override("normal",host.plate("171e27dc",8))
	vitals.add_theme_font_size_override("font_size",15)
	host.get_node("HUD").add_child(vitals)
	_screen.hit_from_inside = true

func _setup_surfaces() -> void:
	var bundle := Bundle.new()
	bundle.rebase_extracted_audio = true
	var path := OS.get_environment("MD2_OVERWORLD_BUNDLE")
	if path.is_empty(): path = _private_research_root().path_join("godot_lab/overworld_fidelity_v001/bundle.private.json")
	if not bundle.read_audio(path):
		push_warning(bundle.error)
		return
	# Share the verified Overworld banks without loading ambience loops.
	for key in bundle.data.audio.keys():
		if key not in ["grass","stone","dirt"]: bundle.data.audio.erase(key)
	movement = Mix.MovementAudio.new()
	movement.setup(_attacker,null,bundle,_sole)
	movement.protect_landing_voice = true
	movement.allow_footstep_as_landing = false
	for voice in movement.step_voices:
		voice.bus = mix.bus_name(Mix.Layer.SURFACE)
		voice.attenuation_filter_db = -20.
	fx.add_child(movement)
	for key in ["stone","dirt"]:
		audio.queue_landing_surface(_private_research_root(),key)
		var samples: Array = movement.groups.get(key,[])
		audio.register_zombie_step_surface(key,samples.map(func(row): return row.stream))

func surface(point: Vector3) -> String:
	var p := Vector2(point.x,point.z)
	if Rect2(7,-9,20,24).has_point(p): return "stone"
	for road: Rect2 in host.town.highways:
		if road.grow(1.).has_point(p): return "stone"
	for trail in host.town.trails:
		for i in range(1,trail.size()):
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,trail[i-1],trail[i]))<1.65:
				return "dirt"
	return "stone" if host.inside else "grass"

func _sole(point: Vector3) -> Dictionary:
	return {"surface":surface(point),"position":point}

func _swing(index: int,clip: String,serial: int,at: float) -> void:
	if clip != "AirAttack": host.player.reference_audio.trigger_attack(index,clip,serial,at)

func stop_audio() -> void:
	if not is_instance_valid(audio): return
	audio.reset()
	if movement: movement.reset_contacts()
	slam_serial = -1
	debris_frame = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: stop_audio()

func restart() -> void:
	if not is_instance_valid(health_bars): return
	stop_audio()
	pulse.light_energy = 0.
	# Flush both pending and already displayed damage digits on a new take.
	damage_numbers.present(0.)
	damage_numbers.present(10.)
	for mob in get_children():
		remove_child(mob)
		mob.queue_free()
	cancel_pending_landings()
	if sparks: sparks.clear()
	_attack_serial = -1
	_landing_serial = -1
	_aim_serial = -1
	_flash_serial = -1
	_aim_target = null
	_spawn_serial = 0
	hp = 100
	hurt = 0.
	hurt_amount = 0
	_player_flash(0.)
	for number in red_numbers.get_children(): number.queue_free()
	kills = 0
	host.player.is_dead = false
	hunting = false
	_attacker.set_collision_mask_value(3,false)
	if not enabled: return
	set_lab_sight_percent(0)
	for point in STARTS:
		_spawn_at(point,Vector3(17,point.y,6),_attacker,fx,true)
		get_child(-1).set_collision_mask_value(2,false)
	refresh()

func refresh() -> void:
	if not is_instance_valid(health_bars): return
	var active: bool = enabled and host.mira and host.mira.visible and not host.atlas.visible and not host.mira.sword.target
	if active == hunting: return
	hunting = active
	set_lab_sight_percent(100 if active else 0)
	_attacker.set_collision_mask_value(3,active)
	if not active: cancel_pending_landings()
	for mob in get_children():
		if mob.health > 0:
			mob.set_collision_mask_value(2,active)
			if not active:
				mob._target_visible = false
				mob._target_aggressive = false
				mob._reset_roam()
				mob._play_loop(Zombie.IDLE)

func _strike(index: int,clip: String,serial: int,sample_time: float) -> void:
	if not hunting or not host._armed() or hp<=0: return
	_contact_clock = sample_time
	strike_sabre(index,clip,serial,host.sword_aim_mouse)
	_contact_clock = -1.

func _slam(point: Vector3,forward: Vector3,serial: int,height: float) -> void:
	if host._armed():
		slam_serial = serial
		slam_point = point
		slam_frame = Engine.get_physics_frames()+ceili(.033083633*Engine.physics_ticks_per_second)
		debris_frame = Engine.get_physics_frames()+ceili(.045126423*Engine.physics_ticks_per_second)
	if hunting and host._armed() and hp>0:
		land_sabre(point,forward,serial,height)

func _contact(point: Vector3,direction: Vector3,clip: String,index: int,serial: int,lethal: bool) -> void:
	if lethal: kills += 1
	audio.weapon_contact(point,serial,clip)
	audio.zombie_reaction(point,lethal)
	if _flash_serial == serial: return
	_flash_serial = serial
	pulse.global_position = point-direction*.38
	pulse.light_energy = 2.25
	host.mira.sword.confirm_hit(serial,3 if clip=="AirAttack" else index,direction)

func _feedback_hit(mob: Zombie,point: Vector3,_serial: int,data: Dictionary) -> void:
	mob.show_deferred_hit(data)
	if not sparks: return
	var forward := _attacker_visual.global_basis.z.normalized()
	var center := mob.combat_center()
	var capsule := mob.contact_capsule_dimensions()
	var blade = host.mira.sword
	var edge := PackedVector3Array([blade.global_position,blade.tip_position()])
	var surface := Sparks.contact_surface_point(center,capsule,edge,forward)
	sparks.queue_contact(surface,forward,point.distance_squared_to(_attacker.global_position),
		_contact_clock,Vector3.ZERO,false,data.splash,Vector3.ZERO,.3,-1,Vector3.ZERO,false,center,capsule)

func _hurt(amount: float) -> void:
	if not hunting or hp<=0: return
	var lost := mini(hp,roundi(amount))
	hp -= lost
	hurt_amount += lost
	hurt = .35
	audio.player_hurt()
	if hp == 0:
		host._release_sword()
		host.player.enter_lab_defeat()
		audio.player_defeated()

func _player_flash(weight: float) -> void:
	if weight>0. and red_meshes.is_empty():
		for mesh in host.mira.find_children("*","MeshInstance3D",true,false):
			if host.mira.sword.is_ancestor_of(mesh): continue
			red_meshes[mesh] = mesh.material_overlay
			mesh.material_overlay = red
	for mesh in red_meshes:
		mesh.set_instance_shader_parameter(&"player_hit_flash",weight)
		if weight<=0.: mesh.material_overlay = red_meshes[mesh]
	if weight<=0.: red_meshes.clear()

func present(dt: float) -> void:
	if not is_instance_valid(health_bars): return
	refresh()
	audio.prepare_queued_samples()
	if debris_frame>=0 and Engine.get_physics_frames()>=debris_frame:
		audio.slam_landed(slam_point,surface(slam_point))
		debris_frame = -1
	if slam_serial>=0 and Engine.get_physics_frames()>=slam_frame:
		if host._armed() and host.player.reference_audio:
			host.player.reference_audio.trigger_attack_at_notify("AirAttack",slam_serial)
		slam_serial = -1
	present_lab_zombie_poses()
	# Evergreen's eye-to-chest test keeps an opened facade from revealing
	# a living enemy through an intact wall. Greyford has actual trimesh terrain.
	_screen.from = _attacker.global_position+Vector3.UP*1.15
	for mob in get_children():
		_screen.to = mob.combat_center()
		var obscure := _screen.from.distance_squared_to(_screen.to)>90.*90.
		if not obscure and mob.health>0 and hunting:
			obscure = not get_world_3d().direct_space_state.intersect_ray(_screen).is_empty()
		mob.present_skin(obscure)
	health_bars.advance_focus(dt)
	if hurt_amount>0:
		var pixel := DamageNumbers.NUMBER_PIXEL_SIZE*DamageNumbers.direct_glyph_scale(host.camera)
		var side: Vector3 = host.camera.global_basis.x*(1. if red_numbers.get_child_count()%2 == 0 else -1.)
		Feedback.spawn_number(hurt_amount,damage_digits(),red_numbers,
			_attacker.global_position+Vector3.UP*1.98+side*.16,side,Color(1.,.18,.22),2,pixel)
		hurt_amount = 0
	if hurt>.25 or not red_meshes.is_empty(): _player_flash(smoothstep(.25,.315,hurt))
	damage_numbers.present(dt,red_numbers)
	audio.flush_zombie_combat_cues()
	audio.flush_zombie_steps()
	audio.flush_zombie_idle()
	pulse.light_energy = maxf(0.,pulse.light_energy-dt*23.)
	hurt = maxf(0.,hurt-dt)
	vitals.visible = not host.atlas.visible and (host.stage == 0 or hp<=0 or _attacker.global_position.distance_squared_to(STARTS[0])<400.)
	vitals.position.y = 96. if host.mira and host.mira.visible else 60.
	vitals.modulate = Color("edfaf0").lerp(Color("ff6654"),hurt/.35)
	if not enabled: vitals.text = "  Z   Bật zombie  "
	elif hp<=0: vitals.text = "  Đã gục   ·   R   Chơi lại  "
	elif hunting: vitals.text = "  HP   %d / 100    ·    Đã hạ   %d / 3    ·    R   Chơi lại    ·    Z   Tắt zombie  " % [hp,kills]
	else: vitals.text = "  Quick Mart    ·    B   Chiến đấu với Mira    ·    Z   Tắt zombie  " if not host._armed() else "  Bia tập    ·    T   Trở lại chiến đấu  "
