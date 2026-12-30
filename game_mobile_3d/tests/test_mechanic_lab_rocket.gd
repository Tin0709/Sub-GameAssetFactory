extends SceneTree

var failures := []

func _initialize():
	run.call_deferred()

func check(condition: bool, message: String):
	if not condition:
		failures.append(message)

func run():
	var lab = load("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	lab._set_combat_audio(false)
	var p = lab.player
	p.scripted_input = true
	var menu := lab.get_node("HUD/Weapon") as OptionButton
	var group = lab.get_node("Zombies")
	group._load_baby_assets()
	check(group.prepare_mossy_wave(), "mossy assets")
	for i in 15: await physics_frame
	var slot = lab.Weapon.ROCKET_JUMPER
	check(menu.get_item_text(slot) == "Rocket Jumper" and menu.get_item_icon(slot) != null, "selector")
	var rows := lab.get_node("HUD/ImpactFxPanel/Rows") as Control
	rows.get_node("RibbonOpacity/Slider").value = 0
	menu.select(slot)
	menu.item_selected.emit(slot)
	if lab._equipped_weapon != slot:
		quit(2)
		return
	var rifle = lab._rifle
	check(rifle.rocket._trail_gain == 0.0, "pre-equip trail preference")
	rows.get_node("RibbonOpacity/Slider").value = 100
	for mode in ["idle", "walk", "run", "aim"]:
		p.requested_run = mode == "run"
		p.requested_direction = Vector2.DOWN if mode in ["walk", "run"] else Vector2.ZERO
		p._q = mode == "aim"
		p._c = p._q
		var low := INF
		var high := -INF
		var worst := 0.0
		var step := 0.0
		var last := Vector3.ZERO
		for i in 55:
			await physics_frame
			var pose: Transform3D = p.visual.global_transform.affine_inverse() * rifle.mount.global_transform
			if i > 0: step = maxf(step, last.distance_to(pose * rifle.profile.tip))
			last = pose * rifle.profile.tip
			if i < 20: continue
			low = minf(low, pose.basis.y.y)
			high = maxf(high, pose.basis.y.y)
			for right in [true, false]:
				var grip: Vector3 = rifle.Rocket.REAR_GRIP if right else rifle.Rocket.FORE_GRIP
				var bone = p.skeleton.find_bone("J_R_Hand" if right else "J_L_Hand")
				var palm: Vector3 = p.skeleton.get_bone_global_pose(bone).origin
				worst = maxf(worst, palm.distance_to(pose * grip))
		print("POSE ", mode, " pitch ", low, " ", high, " grip ", worst, " tip_step ", step)
		check(rifle.motion._mode.begins_with("idle/aim" if mode == "aim" else mode + "/"),mode)
		check(worst < 0.065 and step < 0.21, "grip or transition " + mode)
		if mode in ["walk", "run"]: check(high-low > 0.015, "frozen " + mode)
		if mode == "aim": check(absf(high) < 0.01, "aim elevation")
	var grass = lab._lab_grass
	var digits = lab._zombie_damage_numbers.material_override
	check(digits.render_priority > maxi(rifle.rocket.glow.render_priority, rifle.rocket.mat.render_priority)
		and lab.PLAYER_DAMAGE_DRAW_PRIORITY > digits.render_priority, "damage above rocket light")
	var actors := []
	for i in 5:
		var position: Vector3 = p.global_position + Vector3([0.,1.,-1.,3.5,1.85][i],0,5)
		group._spawn_at(position, p.global_position, p, lab.get_node("CombatEffects"), true, i==1, i==2)
		var a = group.get_child(-1)
		a._play_loop(a.IDLE)
		a.set_physics_process(false)
		if i == 0:
			a.max_health = 105
			a.health = 105
		if i == 4:
			a.max_health = 100
			a.health = 100
		actors.append(a)
	for i in 4: await physics_frame
	check(group.open_blast_floor_top() < 0.035, "open floor permits clear blast paths")
	p.attack(true)
	for i in 4: await physics_frame
	check(rifle.rocket._flashing and rifle.rocket.fx.visible and not rifle.rocket.ring.visible
		and rifle.rocket.mm.visible_instance_count>0 and rifle.rocket.stream.visible_instance_count>0, "launch flash")
	check(rifle.shots == 1 and rifle.ammo == 0 and actors[0]._hit_index == 0, "flight time")
	p.attack(false)
	# At 30 m/s this close target is hit by tick eight. Observe the
	# exhaust immediately after the 72 ms muzzle flash instead.
	for i in 2: await physics_frame
	check(not rifle.rocket._flashing and not rifle.rocket.fx.visible
		and rifle.rocket.stream.visible_instance_count>0, "trail after flash")
	for i in 18: await physics_frame
	check(rifle.rocket._dust_enabled and rifle.rocket.ring.visible
		and rifle.rocket.mm.visible_instance_count<=84, "grounded shockwave")
	check(rifle.rocket.detonated and rifle.rocket.fx.visible, "blast")
	check(actors[0].health == 0, "direct hit kills a 105 HP target")
	var core_labels := 0
	for number in lab._zombie_damage_numbers._numbers:
		core_labels += int(number.ascii_digits.get_string_from_ascii() == "105")
	check(core_labels == 1, "one 105 popup at the centre")
	check(grass._blast.w > 0.0, "ground blast bends grass")
	for i in 4:
		var a = actors[i]
		print("CONTACT ",i," ",a.health," ",a._hit_index," ",a.blast_velocity)
		check(a._hit_index == (0 if i==3 else 1), "hit count " + str(i))
		if i<3:
			check(a.blast_velocity.x > 0 and a.blast_velocity.y > 0, "impulse " + str(i))
			a.set_physics_process(true)
	# A direct torso hit should outrun the old 8 m/s kick without the
	# upward launch of a ground hit. A peripheral hit stays weaker.
	var direct: Vector2 = actors[0].blast_velocity
	check(direct.x > 9.5 and direct.x <= 11.05 and direct.y > 4.3 and direct.y <= 5.14,
		"direct rocket knockback and lift")
	check(actors[2].blast_velocity.x < direct.x and actors[3].blast_velocity == Vector2.ZERO,
		"rocket falloff and outside target")
	var survivor = actors[4]
	check(survivor._knockback.x > 0.0 and survivor.health > 0 and survivor.health < 100, "live push")
	for i in 18: await physics_frame
	for i in 3:
		check(actors[i].ragdoll.running, "ragdoll " + str(i))
	var right_hand: int = p.skeleton.find_bone("J_R_Hand")
	var left_hand: int = p.skeleton.find_bone("J_L_Hand")
	var closest := INF
	var reload_samples := 0
	for i in 110:
		await physics_frame
		if rifle.reload_time >= 0.0:
			var rear: Vector3 = p.skeleton.get_bone_global_pose(right_hand).origin
			var support: Vector3 = p.skeleton.get_bone_global_pose(left_hand).origin
			closest = minf(closest, rear.distance_to(support))
			reload_samples += 1
	print("RELOAD_HANDS ", reload_samples, " nearest=", closest)
	check(reload_samples > 30 and closest > 0.23, "support hand clears rear hand during reload")
	check(rifle.ammo == 1 and rifle.reload_time < 0 and not rifle.rocket.fx.visible, "reload and cleanup")
	check(grass._blast == Vector4.ZERO, "grass recovered")
	grass.start_blast(Vector3.ZERO)
	grass.set_grass_visible(false)
	grass.set_grass_visible(true)
	check(grass._blast == Vector4.ZERO, "toggle clears grass wake")
	# A blast originating inside the floor still needs native inside hits.
	var feet: Vector3 = survivor.global_position
	var old_hp: int = survivor.health
	rifle.rocket.burst(Vector3(feet.x, -0.05, feet.z), [survivor], Vector3.RIGHT, {survivor: feet})
	check(survivor.health == old_hp, "floor blocks buried blast")
	# A wall closer than the muzzle must intercept the shot and all blast rays.
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = Vector3(5,4,0.12)
	wall.add_child(col)
	lab.add_child(wall)
	check(group.open_blast_floor_top() == INF, "unregistered wall invalidates blast shortcut")
	wall.global_position = p.global_position + Vector3(0,2,0.9)
	survivor.global_position = p.global_position + Vector3(0,0,1.7)
	var hp_before = survivor.health
	for i in 3: await physics_frame
	p.attack(true)
	for i in 2: await physics_frame
	p.attack(false)
	check(rifle.rocket.wall_mode and rifle.rocket.detonated and survivor.health == hp_before, "wall shielding")
	check(not rifle.rocket._flashing and not rifle.rocket._dust_enabled
		and rifle.rocket.stream.visible_instance_count==0 and not rifle.rocket.ring.visible, "no flash through wall")
	check(grass._blast == Vector4.ZERO, "no grass wake behind wall")
	# At the midpoint, block the low sample but leave the other two exposed.
	feet = survivor.global_position
	var height: float = survivor._body_height
	col.shape.size = Vector3(5, height * 0.44, 0.12)
	wall.global_position = feet + Vector3(0, height * 0.22, -0.5)
	await physics_frame
	var blast_point := feet + Vector3(0, height * 0.5, -1.0)
	rifle.rocket.burst(blast_point, [survivor], Vector3.BACK, {survivor: feet})
	var partial := roundi(32.0 * (1.0 - smoothstep(0.0, rifle.Rocket.R, 1.0)) * 2.0 / 3.0)
	check(hp_before - survivor.health == partial, "partial wall shields lower sample")
	lab.reset_player()
	check(not rifle.rocket.is_physics_processing() and not rifle.rocket.fx.visible, "reset")
	for i in 15: await physics_frame
	for index in [lab.Weapon.COPPER, slot, lab.Weapon.SABRE]:
		menu.select(index)
		menu.item_selected.emit(index)
		check(lab._equipped_weapon == index and rifle.motion.launcher == (index == slot), "switch " + str(index))
		for i in 10: await physics_frame
	menu.select(slot)
	menu.item_selected.emit(slot)
	var rocket = rifle.rocket
	var picker := rows.get_node("ContactSparkQuality") as OptionButton
	rows.get_node("RibbonOpacity/Slider").value = 0
	rows.get_node("SlamDuration/Slider").value = 200
	rows.get_node("Duration/Slider").value = 50
	rocket.launch(Vector3(8,1,8), Vector3(8,1,9), Vector3.BACK, 989)
	for i in 3: await physics_frame
	check(rocket.stream.visible_instance_count == 1 and not rocket.detonated, "projectile without trail")
	var previous: Vector3 = rocket.cursor
	await physics_frame
	check(is_equal_approx(previous.distance_to(rocket.cursor) * Engine.physics_ticks_per_second, 30.0),
		"launcher flight speed")
	# Headless Dummy returns identity for MultiMesh readback. Check the
	# transform builder there and require actual instance data on Mobile.
	var nose: Transform3D = rocket.nose_pose(Basis.looking_at(rocket.heading),
		rocket.to_local(rocket.cursor), rocket.NOSE_LENGTH)
	if DisplayServer.get_name() != "headless":
		nose = rocket.stream.get_instance_transform(0)
		check(absf(rocket.stream.get_instance_color(0).a - 0.5) < 0.01, "pointed nose shader tag")
	var tip_error: float = rocket.to_global(nose * Vector3(0, 0, -0.5)).distance_to(rocket.cursor)
	print("NOSE ", nose, " error ", tip_error)
	check(tip_error < 0.001 and nose.basis.z.length() > 1.7 * nose.basis.x.length(),
		"projectile point tracks swept contact")
	rocket.explode({"position":Vector3(8,0.2,11),"normal":Vector3.UP}, [])
	for i in 4:
		picker.select(i)
		picker.item_selected.emit(i)
		rocket.draw_blast(0, 7)
		check(rocket.mm.visible_instance_count == [84,71,58,20][i], "budget " + str(i))
	picker.select(0)
	picker.item_selected.emit(0)
	rows.get_node("Opacity/Slider").value = 0
	rows.get_node("SlamOpacity/Slider").value = 0
	rocket.draw_blast(0, 7)
	check(rocket.mm.visible_instance_count == 20 and not rocket.ring.visible, "core only")
	rows.get_node("Opacity/Slider").value = 100
	rows.get_node("SlamOpacity/Slider").value = 50
	for i in 12: await physics_frame
	var prior: float = rocket._spark_age
	rows.get_node("Duration/Slider").value = 200
	for i in 12: await physics_frame
	check(is_equal_approx(rocket._spark_age - prior, 0.1) and rocket.ring.visible
		and rocket.mat.get_shader_parameter("wave_gain") == 0.5, "live clocks")
	for i in 30: await physics_frame
	check(not rocket.fx.visible and not rocket.is_physics_processing(), "scaled cleanup")
	# The grass outlives the previous 0.6 s flash. Wait for its natural recovery.
	for i in 52: await physics_frame
	check(grass._blast == Vector4.ZERO, "previous blast settled")
	# A single pooled rocket must replace its wall mask with a cap mask,
	# then remove both on open ground, even with walls elsewhere in the Lab.
	var center := Vector3(8,0,8)
	for fixture in ["wall", "ledge", "open"]:
		var size := Vector3(0.22,1.8,6) if fixture == "wall" else Vector3(2.6,0.896,6)
		col.shape.size = size
		wall.global_position = center + Vector3({"wall":0.84, "ledge":-0.55, "open":8.0}[fixture], size.y*0.5, 0)
		for i in 3: await physics_frame
		var at := center + Vector3.UP * (0.94 if fixture == "ledge" else 0.05)
		rocket.launch(at+Vector3.UP*0.1, at, Vector3(0.01,-1,0).normalized(), 999)
		for i in 5: await physics_frame
		check(rocket.detonated and rocket.ring.visible, fixture+" ground contact")
		var walls: int = rocket.mat.get_shader_parameter("blocker_count")
		var planes: int = rocket.mat.get_shader_parameter("clip_count")
		check((walls > 0) == (fixture == "wall") and (planes > 0) == (fixture == "ledge"), fixture+" wave cover")
		check(rocket.debris_material.get_shader_parameter("clipped") == (fixture != "open"), fixture+" debris cover")
		check(grass._blast.w > 0.0, fixture+" local grass")
		var foliage: ShaderMaterial = grass.materials[0]
		check(foliage.get_shader_parameter("blast_blocker_count") == walls
			and foliage.get_shader_parameter("blast_clip_count") == planes, fixture+" independent grass cover")
		rocket.clear()
	print("ROCKET ", failures)
	lab.free()
	quit(int(not failures.is_empty()))
