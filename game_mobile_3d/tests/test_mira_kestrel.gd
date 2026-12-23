extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/test_mira_kestrel.gd
## Drive the lab's real action bindings and sample the rendered sword layer.
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func tap(code: Key) -> void:
	key(code,true)
	for frame in 8: await physics_frame
	key(code,false)

func check_plunge(lab, delay: int) -> void:
	var p = lab.player
	var blade = lab.mira.sword
	var foot: int = blade.rig.find_bone("Foot.L")
	var anchor := Vector3.INF
	var previous := -1.
	var pulses := 0
	var planted_edge := false
	var settled := Vector3.INF
	var live := false
	for i in 95:
		p.requested_jump = i == 8
		if i == 8+delay: p.attack(true)
		if i == 11+delay: p.attack(false)
		await physics_frame
		if not blade.plunge: continue
		check(blade.age >= previous-.001,"Dive rewound with the air loop")
		previous = blade.age
		var tip: Vector3 = blade.tip_position()
		check(tip.y >= lab.mira.global_position.y-.005,"Sword passed below the soles")
		var time: float = blade.age-blade.contact
		if time >= .04 and time <= .195:
			# Measure the visible weapon, not just the requested IK angles.
			var grip: Vector3 = blade.steel.global_position
			var glove: Transform3D = blade.rig.global_transform*blade.rig.get_bone_global_pose(blade.hand)
			var slope := rad_to_deg(asin((tip-grip).normalized().y))
			var edge_y := INF
			for station: Vector2 in blade.CONTACT_EDGE:
				var vertex: Vector3 = blade.steel.to_global(Vector3(0.,station.y,station.x))
				edge_y = minf(edge_y,vertex.y-lab.mira.global_position.y)
			check(edge_y >= -.002 and edge_y < .025,"Curved cutting edge missed floor")
			check(slope > -12. and slope < -3.,"Blade not laid low on impact")
			check(grip.distance_to(glove*Vector3(-.012,-.003,-.079))<.003,"Hilt left the glove")
			check(absf(grip.y-lab.mira.global_position.y-.18)<.05,"Raised hand during plant")
			if not planted_edge: settled = grip
			check(grip.distance_to(settled)<.045,"Hilt dragged across floor")
			planted_edge = true
		var boot: Vector3 = blade.rig.to_global(blade.rig.get_bone_global_pose(foot).origin)
		if blade.shock.visible and not live:
			pulses += 1
			check(p.combo.air_landing_started,"Mid-air shock")
			check(tip.distance_to(blade.shock.global_position)<.14,"Effect separated from the tip")
			anchor = boot
		live = blade.shock.visible
		if live and blade.age-blade.contact < .15:
			check(boot.distance_to(anchor)<.035,"Front boot slid during compression")
	check(pulses == 1 and not blade.shock.visible,"Expected one finite floor pulse per dive")
	check(planted_edge,"Missing grounded follow-through")

func run() -> void:
	var lab = load("res://scenes/dev/greyford_v2/GreyfordV2.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for frame in 24: await physics_frame
	var p = lab.player
	var buffer = p.combo.native_tap_buffer_seconds
	var audio = p.reference_audio.enabled
	p.scripted_input = true
	p._reset_map_actor_at(Vector3(19.6,.03,195.35),0.)
	await tap(KEY_B)
	await tap(KEY_T)
	var blade = lab.mira.sword
	if not lab._armed() or not blade.target:
		push_error("Mira or training target unavailable")
		quit(1)
		return
	var hits := []
	var landing := false
	for i in 221:
		p.requested_jump = i == 123
		if i in [0,131]: key(KEY_E,true)
		if i in [51,135]: key(KEY_E,false)
		await physics_frame
		landing = landing or blade.shock.visible
		if blade.target.hits != hits.size():
			hits.append(blade.strike)
			check(blade.held_at >= 0. and absf(blade.held_at-blade.contact)<.043,"Off-beat impact")
			check(blade.camera_kick().length() > 0.,"Missing impact kick")
	check(hits == [0,1,2,3] and landing,"Expected three cuts and one slam, got %s" % [hits])
	# Leave the target active but out of reach. A miss still draws the blade arc.
	blade.target.global_position += Vector3.RIGHT*5.
	var swung := false
	var false_hit := false
	key(KEY_E,true)
	for i in 72:
		if i == 5: key(KEY_E,false)
		await physics_frame
		if blade.strike == 0:
			swung = swung or blade.cutting
			false_hit = false_hit or blade.held_at >= 0. or blade.camera_kick() != Vector3.ZERO
	check(swung and not false_hit and blade.target.hits == 4,"Incorrect miss feedback")
	# Early press exercises the airborne loop, late press the short wind-up.
	for delay in [2,8,22]:
		await check_plunge(lab,delay)
	check(blade.target.hits == 4,"Dive miss registered as contact")
	# Measure travel relative to Mira, excluding forward speed and camera motion.
	p.requested_run = true
	p.requested_direction = Vector2.RIGHT
	var grip_range := Vector2(INF,-INF)
	var pitch_range := Vector2(INF,-INF)
	for i in 126:
		await physics_frame
		if i < 54: continue
		var grip: Vector3 = blade.steel.global_position
		var forward: float = p.visual.global_basis.z.normalized().dot(grip-lab.mira.global_position)
		var pitch := rad_to_deg(asin((blade.tip_position()-grip).normalized().y))
		grip_range = Vector2(minf(grip_range.x,forward),maxf(grip_range.y,forward))
		pitch_range = Vector2(minf(pitch_range.x,pitch),maxf(pitch_range.y,pitch))
	var travel := grip_range.y-grip_range.x
	var swing := pitch_range.y-pitch_range.x
	check(travel > .14 and travel < .34,"Run grip travel in metres: %f" % travel)
	check(swing > 9. and swing < 23.,"Run blade pitch range in degrees: %f" % swing)
	p.requested_run = false
	p.requested_direction = Vector2.ZERO
	await tap(KEY_X)
	check(not lab._armed() and not blade.target and blade.history.is_empty(),"Stale sword state")
	check(p.reference_audio.enabled == audio and p.combo.native_tap_buffer_seconds == buffer,"Equip state leaked")
	print("MIRA_KESTREL ", "FAIL" if failed else "PASS", "  hits=", hits)
	quit(int(failed))
