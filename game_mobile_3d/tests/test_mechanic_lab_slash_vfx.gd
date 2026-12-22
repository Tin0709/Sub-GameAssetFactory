extends SceneTree

const BladeEffects := preload("res://scenes/dev/actions_stuff_research/md2_sabre_prototype_v001/effects.gd")

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)

func attack(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = pressed
	root.push_input(event, true)

func run() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	var effects = lab.player.effects
	var material := effects.ribbon.material_override as ShaderMaterial
	var source := material.get_shader_parameter(&"source_slash") as Texture2D
	check(source != null and source.get_size() == Vector2(128, 128)
		and material.get_shader_parameter(&"use_source_slash") == true,
		"MechanicLab loads the verified native slash texture into the ribbon material")
	var selector := lab.get_node("HUD/Weapon") as OptionButton
	if "--grass-shockwave" in OS.get_cmdline_user_args():
		await check_grass_shockwave(lab)
		lab.free()
		print("SHOCKWAVE_GRASS failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--grass-stencil" in OS.get_cmdline_user_args():
		for weapon in [lab.Weapon.AXE, lab.Weapon.SABRE]:
			await check_grass_stencil(lab, selector, weapon)
		lab.free()
		print("SLASH_GRASS_STENCIL failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--historical-ribbon-cover" in OS.get_cmdline_user_args():
		await check_historical_ribbon_cover(lab, selector)
		lab.free()
		print("HISTORICAL_RIBBON_COVER failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	if "--compound-ribbon-head" in OS.get_cmdline_user_args():
		await check_clipped_ribbon_head(lab, selector, true)
		lab.free()
		print("COMPOUND_RIBBON_HEAD failures=", failures)
		quit(0 if failures.is_empty() else 1)
		return
	for slot in [0, 1, 2, 5, 8, 9, 10]:
		lab.reset_player()
		for i in 8:
			await physics_frame
		selector.select(slot)
		selector.item_selected.emit(slot)
		var weapon := selector.get_item_text(slot)
		check(selector.selected == slot, "The ground fixture equips %s" % weapon)
		check((material.get_shader_parameter(&"sword_ribbon_head") == true) == (slot == lab.Weapon.SWORD),
			"%s uses the Sword ribbon head only when Sword is equipped" % weapon)
		for i in 20:
			await physics_frame
		attack(true)
		var found := false
		var age_span := 0.0
		for i in 75:
			await process_frame
			if effects.ribbon.mesh.get_surface_count() == 0:
				continue
			found = true
			var arrays: Array = effects.ribbon.mesh.surface_get_arrays(0)
			if arrays.size() > Mesh.ARRAY_TEX_UV and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
				for uv: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
					age_span = maxf(age_span, uv.y)
			if age_span > 0.03:
				break
		attack(false)
		check(found and age_span > 0.03, "A real %s swing carries temporal UVs in its ribbon" % weapon)
		check(not lab.get_node("CombatImpactLight").visible, "A missed %s swing has no hit light" % weapon)
		var sparks := lab.get_node_or_null("ContactSparks/Streaks") as MultiMeshInstance3D
		check(sparks != null and sparks.multimesh.visible_instance_count == 0,
			"A missed %s swing has no contact streaks" % weapon)
	for slot in [3, 4, 7]:
		lab.reset_player()
		for i in 12:
			await physics_frame
		selector.select(slot)
		selector.item_selected.emit(slot)
		var weapon := selector.get_item_text(slot)
		check(selector.selected == slot, "The non-blade fixture equips %s" % weapon)
		var accepted: int = lab.player.accepted_count
		var bursts: int = effects.bursts
		attack(true)
		for i in 45:
			await physics_frame
		attack(false)
		check(lab.player.accepted_count > accepted, "%s accepted real attack input" % weapon)
		check(effects.bursts == bursts and effects.samples.is_empty(),
			"%s does not emit legacy blade sparks at the start of an attack" % weapon)
	lab.reset_player()
	await physics_frame
	check(effects.ribbon.mesh.get_surface_count() == 0, "Reset clears the textured slash geometry")
	check_ribbon_opacity(lab.player.effects.smooth_ribbon_opacity)
	await check_ground_ribbon_edges(lab, selector)
	await check_sabre_spin_head(lab, selector)
	await check_sword_thrust_glint(lab, selector)
	await check_tool_slash_cues(lab, selector)
	await check_axe_sweep_windows(lab, selector)
	await check_aerial_tool_effects(lab, selector)
	await check_curved_finisher_ribbon(lab, selector)
	await check_sabre_dive(lab, selector)
	await check_wall_ribbons(lab, selector)
	await check_extended_blade_cover(lab, selector)
	await check_round_blade_cover(lab, selector)
	await check_jump_tail_cover(lab, selector)
	await check_shovel_ribbon_history(lab, selector)
	await check_ribbon_head_tracking(lab, selector)
	await check_clipped_ribbon_head(lab, selector)
	await check_clipped_ribbon_head(lab, selector, true)
	lab.free()
	await check_cluttered_blade_cover()
	await check_world_map_slash()
	var historical_lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(historical_lab)
	current_scene = historical_lab
	await check_historical_ribbon_cover(historical_lab, historical_lab.get_node("HUD/Weapon"))
	historical_lab.free()
	print("SABRE_SLASH_VFX failures=", failures)
	quit(0 if failures.is_empty() else 1)

# Run on Mobile/Vulkan at --fixed-fps 60. A headless viewport has no stencil buffer.
func check_grass_stencil(lab, selector: OptionButton, weapon: int) -> void:
	var grass := lab.get_node_or_null("MD2Grass") as Node3D
	if grass == null or DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		check(false, "The grass test requires real Lab grass and a stencil-capable renderer")
		return
	root.size = Vector2i(960, 540)
	root.content_scale_size = root.size
	lab._set_combat_audio(false)
	lab._set_camera_shake_intensity(0.0)
	lab.get_node("HUD").hide()
	lab.get_node("CombatHUD").hide()
	lab.showcase.set_hour(12.0)
	lab.reset_player()
	for i in 8:
		await physics_frame
	selector.select(weapon)
	selector.item_selected.emit(selector.selected)
	var picker := lab.get_node("HUD/ImpactFxPanel/Rows/CombatStyle") as OptionButton
	picker.select(picker.get_item_index(1))
	picker.item_selected.emit(picker.selected)
	# Catch the violet tail over grass once the Sabre arc has filled out.
	var check_tail: bool = weapon == lab.Weapon.SABRE
	var sample_frame := 7 if check_tail else 5
	lab.camera.size = 8.5 if check_tail else 6.5
	root.scaling_3d_scale = 0.75
	root.msaa_3d = Viewport.MSAA_2X
	for i in 22:
		await physics_frame
	var ribbon := lab.player.effects.ribbon as MeshInstance3D
	attack(true)
	await physics_frame
	attack(false)
	var frames := 0
	for i in 60:
		await RenderingServer.frame_post_draw
		if ribbon.mesh.get_surface_count() > 0:
			frames += 1
		if frames == sample_frame:
			break
	if frames < sample_frame or ribbon.material_overlay == null or grass._active_slash_markers.is_empty():
		check(false, "Expected a visible %s arc with grass under it" % selector.get_item_text(weapon))
		return
	paused = true
	var center: Vector2 = lab.camera.unproject_position((ribbon.global_transform * ribbon.get_aabb()).get_center())
	var half := Vector2i(255, 170) if check_tail else Vector2i(175, 120)
	var crop := Rect2i(Vector2i(center) - half, half * 2)
	var full := await grass_pixels(crop)
	ribbon.hide()
	var marked := await grass_pixels(crop)
	# Hiding the ribbon alone leaves the marker pass active on the grass.
	for batch: MultiMeshInstance3D in grass._active_slash_markers:
		batch.material_overlay = null
	var clean := await grass_pixels(crop)
	ribbon.material_overlay = null
	ribbon.show()
	var depth_only := await grass_pixels(crop)
	paused = false
	var changed := 0
	var recovered := 0
	var dimmed := 0
	var bright := 0
	for i in range(0, clean.size(), 4):
		for c in 3:
			if absi(clean[i+c] - marked[i+c]) >= 8:
				changed += 1
				break
		# Approximate Rec.709 luma in the viewport's own 8-bit output.
		# Compare against an unmarked scene so a tinted fringe counts too.
		var gain := (54 * (int(full[i]) - clean[i])
			+ 183 * (int(full[i+1]) - clean[i+1]) + 19 * (int(full[i+2]) - clean[i+2]))
		if gain <= -4 * 256:
			dimmed += 1
		elif gain >= 65 * 256:
			bright += 1
		if full[i+1] - depth_only[i+1] >= 24:
			recovered += 1
	print("GRASS_PIXELS dimmed=", dimmed, " bright=", bright, " changed=", changed, " recovered=", recovered, " weapon=", selector.get_item_text(weapon))
	if check_tail:
		check(bright > 750, "The Sabre sweep retains a readable bright core")
		check(dimmed * 5 < bright, "The Sabre glow must not cast a dark sleeve on grass")
	check(changed == 0, "The invisible marker must not darken grass around the slash")
	check(recovered > 100, "The slash must recover bright pixels hidden by the grass")

	# Let the ordinary update rebuild the overlays after the depth-only probe,
	# then check cleanup before another swing can reuse these batches.
	var restored := false
	for i in 90:
		await RenderingServer.frame_post_draw
		if ribbon.material_overlay != null:
			restored = true
		elif restored and grass._active_slash_markers.is_empty():
			break
	check(restored and ribbon.material_overlay == null and grass._active_slash_markers.is_empty(),
		"The slash must release all grass markers after the swing")

# Compare a single paused impact with the same frame on bare ground. Keep
# grass processing frozen during the four renders, then exercise the real toggle.
func check_grass_shockwave(lab) -> void:
	var grass := lab.get_node_or_null("MD2Grass") as Node3D
	if grass == null or DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		check(false, "The shockwave test needs Lab grass and a stencil-capable renderer")
		return
	root.size = Vector2i(960, 540)
	root.content_scale_size = root.size
	lab._set_combat_audio(false)
	lab._set_camera_shake_intensity(0.0)
	lab.get_node("HUD").hide()
	lab.get_node("CombatHUD").hide()
	lab.showcase.set_hour(12.0)
	var ring: MeshInstance3D = lab._tool_slam_ring
	var picker := lab.get_node("HUD/ImpactFxPanel/Rows/CombatStyle") as OptionButton
	var weapons := [lab.Weapon.SHOVEL, lab.Weapon.SABRE, lab.Weapon.SWORD,
		lab.Weapon.CURVED_GREATSWORD, lab.Weapon.CLEAVER, lab.Weapon.PICKAXE,
		lab.Weapon.AXE, lab.Weapon.GAUNTLETS, lab.Weapon.BASIC_GAUNTLETS]
	# Add --scale-sweep to --grass-shockwave for every Lab render scale.
	var scales := [75, 85, 100] if "--scale-sweep" in OS.get_cmdline_user_args() else [75]
	# Isolate the grass pass from the player's legitimate depth occlusion.
	var isolate := "--isolate-wave" in OS.get_cmdline_user_args()
	for case_index in weapons.size() * 2 * scales.size():
		var percent: int = scales[floori(float(case_index) / (weapons.size() * 2))]
		root.scaling_3d_scale = percent * 0.01
		var style := case_index % 2
		var weapon: int = weapons[(case_index >> 1) % weapons.size()]
		lab.reset_player()
		# Weapon switches require a grounded actor, including the first spawn.
		for tick in 12:
			await physics_frame
			if lab.player.has_ground_support():
				break
		lab._select_weapon(weapon)
		if lab._equipped_weapon != weapon:
			check(false, "Shockwave fixture could not equip slot %d" % weapon)
			return
		picker.select(picker.get_item_index(style))
		picker.item_selected.emit(picker.selected)
		lab.camera.size = 30.0
		check(lab._neon_combat_fx == bool(style), "Shockwave fixture applies style %d" % style)
		for i in 18:
			await physics_frame
		Input.action_press("jump")
		for i in 5:
			await physics_frame
		Input.action_release("jump")
		attack(true)
		await physics_frame
		attack(false)
		var material := ring.material_override as ShaderMaterial
		for i in 100:
			await RenderingServer.frame_post_draw
			material = ring.material_override as ShaderMaterial
			if ring.visible and material.get_shader_parameter(&"progress") >= 0.35:
				break
		if not ring.visible:
			check(false, "The jumping attack must produce a visible wave")
			return
		paused = true
		var projected: Vector2 = lab.camera.unproject_position(ring.global_position)
		var center := Vector2i(projected)
		# Undo orthographic foreshortening before dividing the wave into 32 arcs.
		var plane := Transform2D(lab.camera.unproject_position(ring.to_global(Vector3.RIGHT)) - projected,
			lab.camera.unproject_position(ring.to_global(Vector3.BACK)) - projected, projected)
		var to_ground := plane.affine_inverse()
		var crop := Rect2i(center - Vector2i(80, 80), Vector2i(160, 160))
		var player_visible: bool = lab.player.visible
		if isolate:
			lab.player.hide()
		var full := await grass_pixels(crop)
		ring.hide()
		var leaves := await grass_pixels(crop)
		grass.hide()
		var floor_only := await grass_pixels(crop)
		ring.show()
		var bare := await grass_pixels(crop)
		grass.show()
		if isolate:
			lab.player.visible = player_visible
		paused = false
		var reference := 0
		var recovered := 0
		var sectors := 0
		var visible_sectors := 0
		for i in range(0, bare.size(), 4):
			if not changed_pixel(bare, floor_only, i):
				continue
			reference += 1
			var pixel := i >> 2
			var point := Vector2(crop.position) + Vector2(pixel % crop.size.x, floorf(float(pixel) / crop.size.x))
			var angle := (to_ground * (point + Vector2(0.5, 0.5))).angle()
			var bit := 1 << (floori(angle * 32.0 / TAU) & 31)
			sectors |= bit
			if changed_pixel(full, leaves, i):
				visible_sectors |= bit
				recovered += 1
		# Exclude arcs already occluded on bare ground. Include the 31/0 seam.
		var missing := sectors & ~visible_sectors
		var adjacent := missing & ((missing >> 1) | ((missing & 1) << 31))
		print("GRASS_IMPACT style=", style, " recovered=", recovered, " reference=", reference,
			" weapon=", weapon, " scale=", percent, " sectors=", sectors, " missing=", missing)
		check(adjacent == 0, "Grass hides adjacent arcs for slot %d style %d scale %d" % [weapon, style, percent])
		if isolate:
			check(visible_sectors == 0xffffffff,
				"Isolated wave misses an arc for slot %d style %d scale %d" % [weapon, style, percent])
		check(reference > 60 and recovered * 3 >= reference * 2,
			"Grass must preserve most of the aerial rim for slot %d style %d" % [weapon, style])
		grass.set_grass_visible(false)
		check(ring.material_overlay == null and grass._active_slash_markers.is_empty(), "Grass off releases the stencil")
		grass.set_grass_visible(true)
		await RenderingServer.frame_post_draw
		check(ring.visible and ring.material_overlay != null, "Re-enabling grass must restore the current wave")
		for i in 60:
			await RenderingServer.frame_post_draw
			if not ring.visible and grass._active_slash_markers.is_empty():
				break
		check(not ring.visible and ring.material_overlay == null and grass._active_slash_markers.is_empty()
			and material.shader == lab.GROUND_SLAM_SHADER, "The impact must release both stencil passes")

func changed_pixel(a: PackedByteArray, b: PackedByteArray, i: int) -> bool:
	for channel in 3:
		if absi(a[i + channel] - b[i + channel]) >= 8:
			return true
	return false

func grass_pixels(crop: Rect2i) -> PackedByteArray:
	for i in 2:
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image().get_region(crop)
	image.convert(Image.FORMAT_RGBA8)
	return image.get_data()

func check_ribbon_head_tracking(lab, selector: OptionButton) -> void:
	lab.reset_player()
	selector.select(lab.Weapon.SABRE)
	selector.item_selected.emit(selector.selected)
	for i in 15:
		await physics_frame
	var actor = lab.player
	var effects = actor.effects
	var presenter = actor.render_presenter
	var bone: int = actor._weapon_attachment.bone_idx
	var base_offset: Transform3D = presenter.marker_offset(actor.marker_base)
	var tip_offset: Transform3D = presenter.marker_offset(actor.marker_tip)
	var found := false
	attack(true)
	for i in 140:
		await physics_frame
		for j in range(1, effects.samples.size() - 1):
			var sample: Dictionary = effects.samples[j]
			var next: Dictionary = effects.samples[j + 1]
			var at: float = sample.time
			if at <= float(presenter.previous.clock) + 0.001 or at >= float(presenter.current.clock) - 0.001 \
					or sample.tip_u != 1.0 or next.tip_u != 1.0 or sample.section != next.section \
					or float(next.time) <= at + 0.000001:
				continue
			var pose: Transform3D = presenter.attachment_pose_at(bone, at)
			var base := (pose * base_offset).origin
			var tip := (pose * tip_offset).origin
			if tip.distance_to(sample.tip) < 0.04:
				continue
			found = true
			var saved_tip: Vector3 = sample.tip
			var exact: Array = effects.samples_at(at, base, tip)
			var after: Array = effects.samples_at(at + 0.000001, base, tip)
			check(exact.size() >= 2 and tip.distance_to(exact.back().tip) < 0.00001,
				"The live ribbon head follows the rendered Sabre on an exact substep")
			check(after.size() >= 3 and tip.distance_to(after[-2].tip) < 0.001,
				"The preceding ribbon segment grows continuously from the head")
			check(sample.tip == saved_tip, "Drawing the ribbon leaves simulated sweep history intact")
			break
		if found:
			break
	attack(false)
	check(found, "A real Sabre strike exercises a rendered pose between physics snapshots")
	lab.reset_player()

func check_clipped_ribbon_head(lab, selector: OptionButton, compound := false) -> void:
	lab.reset_player()
	selector.select(lab.Weapon.SABRE)
	selector.item_selected.emit(selector.selected)
	for i in 12:
		await physics_frame

	var actor = lab.player
	var wall := StaticBody3D.new()
	var forward: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
	wall.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(32.0)) *
		Basis.looking_at(forward, Vector3.UP, true), forward * 1.2 + Vector3.UP * 2.5)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 5.0, 0.2)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	lab.add_child(wall)
	var post: StaticBody3D
	if compound:
		post = wall.duplicate() as StaticBody3D
		var side := Basis.looking_at(forward, Vector3.UP, true).x
		post.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-23.0)) * wall.basis,
			forward * 0.70 + side * 0.58 + Vector3.UP * 2.5)
		lab.add_child(post)
	await physics_frame

	var presenter = actor.render_presenter
	var effects = actor.effects
	var bone: int = actor._weapon_attachment.bone_idx
	var base_offset: Transform3D = presenter.marker_offset(actor.marker_base)
	var tip_offset: Transform3D = presenter.marker_offset(actor.marker_tip)
	var checked := 0
	var max_error := 0.0
	var clipped_by := {}
	attack(true)
	for i in 110:
		await physics_frame
		for j in range(1, effects.samples.size()):
			var before: Dictionary = effects.samples[j - 1]
			var after: Dictionary = effects.samples[j]
			if before.section != after.section or minf(before.tip_u, after.tip_u) <= 0.0 \
					or minf(before.tip_u, after.tip_u) >= 1.0:
				continue
			var at := lerpf(before.time, after.time, 0.5)
			if at <= float(presenter.previous.clock) or at >= float(presenter.current.clock):
				continue
			var pose: Transform3D = presenter.attachment_pose_at(bone, at)
			var base := (pose * base_offset).origin
			var tip := (pose * tip_offset).origin
			var fraction: float = actor._blade_trail_end_fraction(base, tip)
			if fraction <= 0.01:
				continue
			var shown: Array = effects.samples_at(at, base, tip)
			if shown.size() < 2 or absf(float(shown.back().time) - at) > 0.000001:
				continue
			checked += 1
			max_error = maxf(max_error, base.lerp(tip, fraction).distance_to(shown.back().tip))
			if compound and fraction < 1.0:
				var ray := PhysicsRayQueryParameters3D.create(base, tip, 1, [actor.get_rid()])
				var hit: Dictionary = actor.get_world_3d().direct_space_state.intersect_ray(ray)
				if not hit.is_empty():
					clipped_by[hit.collider] = true
	attack(false)
	check(checked >= 4, "The Sabre fixture interpolates partly covered strikes at the post")
	if post != null:
		check(clipped_by.has(wall) and clipped_by.has(post), "Both posts block the displayed blade during the combo")
	check(max_error < 0.002, "The head follows the visible blade, compound=%s, error %.4f m" % [compound, max_error])
	print("CLIPPED_RIBBON_HEAD compound=", compound, " checked=", checked,
		" blockers=", clipped_by.size(), " error_m=", max_error)
	if post != null:
		post.free()
	wall.free()
	lab.reset_player()

func check_shovel_ribbon_history(lab, selector: OptionButton) -> void:
	var original_rate := Engine.physics_ticks_per_second
	var combo = lab.player.combo
	var effects = lab.player.effects
	for rate in [30, 90]:
		Engine.physics_ticks_per_second = rate
		lab.reset_player()
		selector.select(lab.Weapon.SHOVEL)
		selector.item_selected.emit(selector.selected)
		for i in 12:
			await physics_frame
		var starts: Dictionary[int, float] = {}
		var retained := PackedInt32Array()
		attack(true)
		for i in rate * 5:
			await physics_frame
			if combo.phase != &"attack" or combo.index > 1 or effects.serial != combo.serial \
					or effects.samples.is_empty():
				continue
			var first: Dictionary = effects.samples.front()
			if not starts.has(combo.serial):
				starts[combo.serial] = first.time
			if effects._was_active or combo.index in retained:
				continue
			check(is_equal_approx(float(first.lifetime), 0.30)
				and is_equal_approx(float(first.time), starts[combo.serial]),
				"Shovel swing %d retains its opening sample through the sweep at %d Hz" % [combo.index + 1, rate])
			retained.append(combo.index)
			if retained.size() == 2:
				break
		attack(false)
		check(retained.size() == 2, "Both Shovel spins reach their authored tail at %d Hz" % rate)
	lab.reset_player()
	Engine.physics_ticks_per_second = original_rate
	await physics_frame

func check_sabre_spin_head(lab, selector: OptionButton) -> void:
	lab.reset_player()
	for i in 12:
		await physics_frame
	selector.select(lab.Weapon.SABRE)
	selector.item_selected.emit(lab.Weapon.SABRE)
	var combo = lab.player.combo
	var effects = lab.player.effects
	var material := effects.ribbon.material_override as ShaderMaterial
	var styles := {}
	attack(true)
	for i in 160:
		await physics_frame
		if combo.phase != &"attack" or effects.serial != combo.serial or not effects._was_active:
			continue
		styles[combo.index] = material.get_shader_parameter(&"sabre_spin_head") == true
		if styles.size() == 3:
			break
	attack(false)
	check(styles == {0: false, 1: false, 2: true}, "Only the grounded Sabre finisher uses the spinning ribbon head")
	lab.reset_player()
	check(material.get_shader_parameter(&"sabre_spin_head") != true, "Reset clears the spinning ribbon head")

func check_ribbon_opacity(lab_uses_smooth_opacity: bool) -> void:
	check(lab_uses_smooth_opacity, "MechanicLab uses continuous ribbon opacity")
	var effect := BladeEffects.new()
	root.add_child(effect)
	for i in 3:
		var base := Vector3(i * 0.25, 0, 0)
		effect.sample(1.0 / 60.0, true, base, base + Vector3.FORWARD, 1)
	effect.present(effect.clock)
	var colors: PackedColorArray = effect.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	check(colors[0].a == colors[2].a, "Shared ribbon keeps its default opacity outside MechanicLab")
	effect.smooth_ribbon_opacity = lab_uses_smooth_opacity
	effect.present(effect.clock)
	colors = effect.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	# The first quad's young tip is shared with the second quad's old tip.
	check(colors[2].a == colors[13].a and colors[8].a == colors[19].a,
		"The ribbon body and rim have matching opacity at their shared edge")
	check(colors[0].a < colors[2].a and colors[13].a < colors[14].a,
		"Each part of the ribbon fades toward the older end")
	effect.free()

func check_ground_ribbon_edges(lab, selector: OptionButton) -> void:
	for slot in [0, 1, 2, 5, 8, 9, 10]:
		lab.reset_player()
		for i in 12:
			await physics_frame
		selector.select(slot)
		selector.item_selected.emit(slot)
		var actor = lab.player
		var effects = actor.effects
		var weapon := selector.get_item_text(slot)
		var step := 1.0 / Engine.physics_ticks_per_second
		var seen := false
		var ended := false
		var start_delay := 0.0
		var end_shortfall := 0.0
		attack(true)
		for i in 80:
			await physics_frame
			if actor.combo.phase != &"attack":
				continue
			var window: Array = actor.combo.native_windows[actor.combo.index].trail_window
			var clip_time: float = actor.combo.time
			var rate: float = actor.combo.playback_rate()
			if not seen and effects._was_active:
				seen = true
				attack(false)
				var start: float = effects.clock - (clip_time - float(window[0])) / rate
				start_delay = float(effects.samples[0].time) - start
				check(absf(start_delay) < 0.00001, "%s begins the ribbon at the cue inside the physics tick" % weapon)
				check(effects.samples_at(start - 0.00001).is_empty(), "%s has no ribbon before the cue" % weapon)
				if effects.clock - start > 0.00002:
					effects.present((start + effects.clock) * 0.5)
					check(effects.ribbon.mesh.get_surface_count() == 1,
						"%s already draws a ribbon between the cue and first physics sample" % weapon)
			elif seen and not effects._was_active:
				ended = true
				var end_age := (clip_time - float(window[1])) / rate
				if end_age < step:
					var end: float = effects.clock - end_age
					end_shortfall = end - float(effects.samples[-1].time)
					check(absf(end_shortfall) < 0.00001, "%s stops sampling at the end of the trail window" % weapon)
				break
		attack(false)
		check(seen and ended, "%s passes both edges of its real ground trail" % weapon)
		print("GROUND_RIBBON_EDGES weapon=", weapon, " start_delay_ms=", start_delay * 1000.0,
			" end_shortfall_ms=", end_shortfall * 1000.0)
	lab.reset_player()

func check_tool_slash_cues(lab, selector: OptionButton) -> void:
	# Sound and melee notifies have separate clocks. Compare the first sample
	# to the resolved slash notify of each montage segment, not the hit frame.
	var cues := {
		lab.Weapon.CLEAVER: [0.099451, 0.143989, 0.268076],
		lab.Weapon.PICKAXE: [0.121726, 0.175193, 0.243789],
		lab.Weapon.SHOVEL: [0.143855, 0.395919, 0.265945],
	}
	var finisher_strength := {
		lab.Weapon.CLEAVER: Vector2(0.75, 0.90),
		lab.Weapon.PICKAXE: Vector2(1.12, 1.28),
		lab.Weapon.SHOVEL: Vector2(1.25, 1.36),
	}
	# Source notify RGB ratios, tested after vertex color quantization.
	var source_tints := {
		lab.Weapon.CLEAVER: Vector3(0.561880, 0.868534, 1.0),
		lab.Weapon.PICKAXE: Vector3(1.0, 0.0, 0.316387),
		lab.Weapon.SHOVEL: Vector3(0.664293, 1.0, 0.129164),
	}
	var source_spin_links := {
		lab.Weapon.CLEAVER: [false, false, true],
		lab.Weapon.PICKAXE: [false, false, false],
		lab.Weapon.SHOVEL: [true, true, false],
	}
	for slot: int in cues:
		lab.reset_player()
		for i in 12:
			await physics_frame
		selector.select(slot)
		selector.item_selected.emit(slot)
		var actor = lab.player
		var effects = actor.effects
		var material := effects.ribbon.material_override as ShaderMaterial
		var weapon := selector.get_item_text(slot)
		var recorded: Array[float] = []
		var strengths: Array[float] = []
		attack(true)
		for i in Engine.physics_ticks_per_second * 5:
			await physics_frame
			if actor.combo.phase != &"attack" or effects.serial != actor.combo.serial:
				continue
			var index: int = actor.combo.index
			if index != recorded.size() or effects.samples.size() < 2:
				continue
			var first: float = effects.samples[0].time
			var cue: float = actor.combo.time - (effects.clock - first) * actor.combo.playback_rate()
			recorded.append(cue)
			check(absf(cue - float(cues[slot][index])) < 0.00001,
				"%s combo %d emits at the source slash cue (%.6f)" % [weapon, index + 1, cue])
			check((material.get_shader_parameter(&"tool_spin_head") == true) == source_spin_links[slot][index]
				and material.get_shader_parameter(&"sabre_spin_head") != true,
				"%s combo %d selects the spinning profile only for a source spin slash" % [weapon, index + 1])
			# Read the mesh submitted to the ribbon shader. Divide out the
			# known linear age decay and global Lab intensity.
			effects.present()
			var mesh: Mesh = effects.ribbon.mesh
			if mesh.get_surface_count() > 0:
				var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
				var tint := Vector3(colors[0].r, colors[0].g, colors[0].b)
				check(tint.distance_to(source_tints[slot]) < 0.008,
					"%s combo %d submits the source slash RGB ratios" % [weapon, index + 1])
				var age: float = (effects.clock - first) / effects.samples[0].lifetime
				strengths.append(colors[0].a / ((1.0 - age) * effects.intensity * 0.58))
			if recorded.size() == 3:
				break
		attack(false)
		check(recorded.size() == 3, "%s reaches all three slash cues during held attack input" % weapon)
		check(strengths.size() == 3, "%s submits one ribbon for each combo link" % weapon)
		if strengths.size() == 3:
			check(absf(strengths[0] - 1.0) < 0.025 and absf(strengths[1] - 1.0) < 0.025,
				"%s retains the regular strength for its two opening links" % weapon)
			var allowed: Vector2 = finisher_strength[slot]
			check(strengths[2] >= allowed.x and strengths[2] <= allowed.y,
				"%s finisher renders its authored relative strength" % weapon)
		print("TOOL_SLASH_STRENGTH weapon=", weapon, " submitted=", strengths)
		print("TOOL_SLASH_CUES weapon=", weapon, " source_seconds=", recorded)
	lab.reset_player()

func check_axe_sweep_windows(lab, selector: OptionButton) -> void:
	var actor = lab.player
	var effects = actor.effects
	var expected := [Vector2(0.083333, 0.175), Vector2(0.141667, 0.266667),
		Vector2(0.150, 0.333333), Vector2(0.622641, 0.675)]
	for aerial in [false, true]:
		lab.reset_player()
		for i in 12:
			await physics_frame
		selector.select(lab.Weapon.AXE)
		selector.item_selected.emit(lab.Weapon.AXE)
		if aerial:
			lab._drop_player(5.0)
			for i in 2:
				await physics_frame
		attack(true)
		var recorded := {}
		for i in Engine.physics_ticks_per_second * 4:
			await physics_frame
			if aerial:
				attack(false)
				if actor.combo.phase != &"air_attack" or not actor.combo.air_landing_started:
					continue
			elif actor.combo.phase != &"attack":
				continue
			var index: int = 3 if aerial else actor.combo.index
			if effects.serial == actor.combo.serial:
				var range_seen: Vector2 = recorded.get(index, Vector2(INF, -INF))
				for point: Dictionary in effects.samples:
					var time: float = actor.combo.time - (effects.clock - float(point.time)) * actor.combo.playback_rate()
					range_seen.x = minf(range_seen.x, time)
					range_seen.y = maxf(range_seen.y, time)
				recorded[index] = range_seen
			if index == (3 if aerial else 2) and actor.combo.time > float(expected[index].y) + 0.08:
				break
		attack(false)
		var indices := [3] if aerial else [0, 1, 2]
		for index: int in indices:
			var range_seen: Vector2 = recorded.get(index, Vector2.ZERO)
			check(range_seen.distance_to(expected[index]) < 0.00002,
				"Axe swing %d samples its full measured sweep and stops before recovery" % (index + 1))
		print("AXE_SWEEP_WINDOWS aerial=", aerial, " ranges=", recorded)
	lab.reset_player()

func check_aerial_tool_effects(lab, selector: OptionButton) -> void:
	var actor = lab.player
	var effects = actor.effects
	var cue_times: Array[float] = []
	var early_ground_cue: Array[bool] = []
	var record := func(_cue: Dictionary, _serial: int, at: float):
		cue_times.append(actor.combo.time - (effects.clock - at) * actor.combo.playback_rate())
		early_ground_cue.append(not actor.combo.air_landing_started)
	actor.tool_ground_cue.connect(record)
	var expected := {
		lab.Weapon.CLEAVER: [0.258916, 0.262468, 0.262824, 0.264515, 0.271219],
		lab.Weapon.PICKAXE: [0.619433, 0.623386, 0.626369, 0.633079],
		lab.Weapon.SHOVEL: [0.454490, 0.460621, 0.463408, 0.467310],
	}
	for fixture: Vector3i in [Vector3i(lab.Weapon.CLEAVER, 5, 0), Vector3i(lab.Weapon.PICKAXE, 5, 0),
			Vector3i(lab.Weapon.PICKAXE, 70, 0), Vector3i(lab.Weapon.SHOVEL, 5, 0), Vector3i(lab.Weapon.PICKAXE, 5, 1)]:
		lab.reset_player()
		for i in 8:
			await physics_frame
		var slot := fixture.x
		var wall: StaticBody3D
		if fixture.z == 1:
			wall = StaticBody3D.new()
			var collision := CollisionShape3D.new()
			var wall_shape := BoxShape3D.new()
			wall_shape.size = Vector3(2.0, 3.0, 0.2)
			collision.shape = wall_shape
			wall.add_child(collision)
			var facing: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
			wall.transform = Transform3D(Basis.looking_at(facing, Vector3.UP, true), facing + Vector3.UP)
			lab.add_child(wall)
		selector.select(slot)
		selector.item_selected.emit(slot)
		cue_times.clear()
		early_ground_cue.clear()
		lab._drop_player(fixture.y)
		for i in 2:
			await physics_frame
		attack(true)
		await physics_frame
		attack(false)
		var sections := {}
		var flight_count := 0
		var landing_count := 0
		var ring_was_visible := false
		var ring_starts := 0
		var mixed_palette_seen := false
		for i in Engine.physics_ticks_per_second * 3:
			await physics_frame
			for point: Dictionary in effects.samples:
				if sections.has(point.section):
					continue
				var start_time: float = actor.combo.time - (effects.clock - float(point.time)) * actor.combo.playback_rate()
				sections[point.section] = start_time
				if actor.combo.air_landing_started:
					landing_count += 1
					var start := 0.257850 if slot == lab.Weapon.CLEAVER else 0.622641
					check(absf(start_time - start) < 0.00001, "The landing trail starts at the montage cue")
					check(is_equal_approx(point.lifetime, 0.15), "The landing trail keeps its own shorter fade")
					var landing_opacity := 1.313846 if slot == lab.Weapon.CLEAVER else 1.287692
					check(absf(point.opacity_scale - landing_opacity) < 0.00001,
						"The landing trail uses the SDR contrast derived from its emissive notify")
					var landing_tint := Color(0.0, 0.540785, 1.0) if slot == lab.Weapon.CLEAVER else Color(1.0, 0.0, 0.036710)
					check(Color(point.tint).is_equal_approx(landing_tint),
						"The landing trail keeps the authored RGB proportions")
				else:
					flight_count += 1
					check(slot == lab.Weapon.PICKAXE and absf(start_time - 0.091948) < 0.00001,
						"Only Pickaxe draws a falling trail, at its own montage cue")
					check(is_equal_approx(point.lifetime, 0.30), "The falling trail keeps its longer fade")
					check(absf(point.opacity_scale - 0.886667) < 0.00001,
						"Pickaxe preserves the lower emissive strength on its falling trail")
					check(Color(point.tint).is_equal_approx(Color(0.107990, 0.366171, 1.0)),
						"Pickaxe keeps the authored blue RGB proportions while falling")
			if not mixed_palette_seen and slot == lab.Weapon.PICKAXE and actor.combo.air_landing_started:
				effects.present(effects.clock)
				var mesh: Mesh = effects.ribbon.mesh
				if mesh.get_surface_count() > 0:
					var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
					var blue := false
					var red := false
					for color in colors:
						blue = blue or color.b > color.r
						red = red or color.r > 4.0 * color.b and color.r > 4.0 * color.g
					mixed_palette_seen = blue and red
			var ring: MeshInstance3D = lab._tool_slam_ring
			if ring.visible and not ring_was_visible:
				ring_starts += 1
				if wall != null:
					var local := wall.to_local(ring.global_position)
					check(local.z < -0.10, "The aerial wave starts before the wall's near face")
			ring_was_visible = ring.visible
			if actor.combo.air_landing_started and actor.combo.phase != &"air_attack":
				break
		var context := "%s from %.0f m" % [selector.get_item_text(slot), fixture.y]
		if wall != null:
			context += " in front of a wall"
		check(cue_times.size() == expected[slot].size() and not early_ground_cue.has(true),
			"%s plays each ground layer once after landing" % context)
		for index in mini(cue_times.size(), expected[slot].size()):
			check(absf(cue_times[index] - float(expected[slot][index])) < 0.00001,
				"%s layer %d uses the authored source timestamp" % [context, index + 1])
		check(ring_starts == 1, "%s shows exactly one shockwave on its supporting ground" % context)
		check(landing_count == (0 if slot == lab.Weapon.SHOVEL else 1),
			"%s has the correct number of landing strips" % context)
		check(flight_count >= (2 if fixture.y > 5 else 1) if slot == lab.Weapon.PICKAXE else flight_count == 0,
			"%s uses the appropriate falling slash on each loop" % context)
		if slot == lab.Weapon.PICKAXE and fixture.y == 5 and wall == null:
			check(mixed_palette_seen, "The blue falling strip and red landing strip stay distinct when they overlap")
		print("TOOL_AERIAL_FX ", context, " ground=", cue_times, " flight=", flight_count, " landing=", landing_count)
		if wall != null:
			wall.free()
	actor.tool_ground_cue.disconnect(record)
	lab.reset_player()

func check_curved_finisher_ribbon(lab, selector: OptionButton) -> void:
	lab.reset_player()
	for i in 12:
		await physics_frame
	selector.select(lab.Weapon.CURVED_GREATSWORD)
	selector.item_selected.emit(lab.Weapon.CURVED_GREATSWORD)
	var actor = lab.player
	var effects = actor.effects
	var sample_frames: Dictionary = {}
	var bridged := false
	var interpolated_in_gap := false
	var observed_changeover := false
	var burst_count := -1
	attack(true)
	for i in Engine.physics_ticks_per_second * 5:
		await physics_frame
		if actor.combo.phase != &"attack" or actor.combo.index != 2:
			continue
		var frame: float = actor.combo.time * 30.0
		if frame < 4.0:
			burst_count = effects.bursts
		if effects.serial != actor.combo.serial:
			continue
		var rate: float = actor.combo.playback_rate()
		var start: float = effects.clock - actor.combo.time / rate
		for sample in effects.samples:
			var source_frame: float = (float(sample.time) - start) * rate * 30.0
			sample_frames[snappedf(source_frame, 0.0001)] = true
		var shown: Array = effects.samples_at(effects.clock)
		var gap_start := start + 10.001 / (rate * 30.0)
		var gap_end := start + 14.001 / (rate * 30.0)
		if shown.size() > 2 and shown[0].time < gap_start and shown[-1].time > gap_end:
			observed_changeover = true
			var during_gap: Array = effects.samples_at(start + 13.99 / (rate * 30.0))
			interpolated_in_gap = interpolated_in_gap or during_gap.any(func(sample): return sample.time > gap_start)
			var mesh: Mesh = effects.ribbon.mesh
			effects.present(effects.clock)
			var combined: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			# A two-arc mesh must contain exactly the vertices produced by
			# drawing each arc on its own, including both sets of rounded ends.
			var saved: Array[Dictionary] = effects.samples.duplicate()
			var separate := PackedVector3Array()
			for section in [shown[0].section, shown[-1].section]:
				effects.samples.assign(saved.filter(func(sample): return sample.section == section))
				effects.present(effects.clock)
				if mesh.get_surface_count() > 0:
					separate.append_array(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
			effects.samples.assign(saved)
			bridged = bridged or combined != separate
		if frame >= 23.0:
			break
	attack(false)
	var frames := sample_frames.keys()
	frames.sort()
	check(frames.has(5.0) and frames.has(10.0) and frames.has(14.0) and frames.has(21.0),
		"The two Curved Greatsword arcs sample their four authored edges")
	check(not frames.any(func(frame: float): return frame > 10.001 and frame < 13.999),
		"The blade does not paint a ribbon during the rear turn")
	check(observed_changeover and not bridged, "Visible pieces of the two arcs have no connecting triangle strip")
	check(not interpolated_in_gap, "Interpolation cannot draw a bridge before the second arc")
	check(burst_count >= 0 and effects.bursts - burst_count == 1,
		"The dual arc keeps one legacy blade burst per swing")
	print("CURVED_FINISHER_TRAIL gap_samples=", frames.filter(func(frame: float): return frame > 10.001 and frame < 13.999).size(),
		" overlap=", observed_changeover, " bridge=", bridged)
	lab.reset_player()

func check_sabre_dive(lab, selector: OptionButton) -> void:
	for i in 8:
		await physics_frame
	selector.select(0)
	selector.item_selected.emit(0)
	check(selector.selected == 0, "The aerial fixture equips Sabre")
	var actor: CharacterBody3D = lab.player
	var landings: Array[int] = []
	actor.heavy_jump_landed.connect(func(_point, _facing, _serial, _height):
		landings.append(Engine.get_physics_frames()))
	for height in [5, 7, 16]:
		lab.reset_player()
		for i in 8:
			await physics_frame
		landings.clear()
		if height == 16:
			check(actor.drop_for_lab(height), "The extended drop starts on the flat floor")
		else:
			lab.get_node("HUD/DropMedium" if height == 5 else "HUD/DropHigh").pressed.emit()
		for i in 2:
			await physics_frame
		attack(true)
		await physics_frame
		attack(false)
		var slash_frame := -1
		var slash_source_time := -1.0
		var last_air_time := 0.0
		var air_loops := 0
		var ribbon_rendered := false
		var landing_pose_time := -1.0
		for i in Engine.physics_ticks_per_second:
			await physics_frame
			if landings.is_empty() and actor.combo.phase == &"air_attack":
				if actor.combo.time < last_air_time:
					air_loops += 1
				last_air_time = actor.combo.time
			if landings.size() == 1 and landing_pose_time < 0.0:
				landing_pose_time = actor.animation_player.current_animation_position
			if not actor.effects.samples.is_empty() and slash_frame < 0:
				slash_frame = Engine.get_physics_frames() - 1
				var first: float = actor.effects.samples[0].time
				slash_source_time = actor.combo.time - (actor.effects.clock - first) * actor.combo.playback_rate()
			if slash_frame >= 0 and actor.effects.ribbon.mesh.get_surface_count() > 0:
				ribbon_rendered = true
		check(landings.size() == 1 and air_loops >= 1,
			"%d m drop remains in the authored airborne loop until real floor contact" % height)
		check(landing_pose_time >= 0.233467355 and landing_pose_time <= 0.233467355 + 1.0 / Engine.physics_ticks_per_second + 0.0001,
			"%d m drop enters the landing section on touchdown" % height)
		check(not landings.is_empty() and slash_frame == landings[0] + ceili(0.055629984 * Engine.physics_ticks_per_second),
			"%d m drop creates the first blade ribbon sample at the montage slash cue" % height)
		check(absf(slash_source_time - 0.289097339) < 0.00001,
			"%d m drop interpolates the blade ribbon to the exact slash cue inside the tick" % height)
		check(ribbon_rendered, "The samples produce blade ribbon geometry during the landing slash")
		print("SABRE_DIVE_SLASH height=", height, " loops=", air_loops,
			" landing=", landings, " pose=", landing_pose_time, " slash=", slash_frame, " source=", slash_source_time)


func check_sword_thrust_glint(lab, selector: OptionButton) -> void:
	for wall_face: float in [INF, 1.65, 0.75]:
		lab.reset_player()
		for i in 12:
			await physics_frame
		selector.select(lab.Weapon.SWORD)
		selector.item_selected.emit(lab.Weapon.SWORD)
		var actor = lab.player
		var material := actor.effects.ribbon.material_override as ShaderMaterial
		var stab := material.get_shader_parameter(&"source_stab") as Texture2D
		check(stab != null and stab.get_size() == Vector2(128, 128)
			and material.get_shader_parameter(&"use_source_stab") == true,
			"Sword loads the verified MD2 stab mask into the ribbon material")
		var forward: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
		var wall: StaticBody3D
		var low_wall := wall_face < 1.0
		if is_finite(wall_face):
			var height := 1.19 if low_wall else 5.0
			wall = StaticBody3D.new()
			wall.transform = Transform3D(Basis.looking_at(forward, Vector3.UP, true),
				forward * (wall_face + 0.1) + Vector3.UP * (height * 0.5))
			var shape := BoxShape3D.new()
			shape.size = Vector3(4.0, height, 0.2)
			var collider := CollisionShape3D.new()
			collider.shape = shape
			wall.add_child(collider)
			lab.add_child(wall)
		attack(true)
		var seen := false
		var checked_exposed_sample := false
		var scope_correct := true
		var furthest := -INF
		var first_time := INF
		var last_time := -INF
		var ribbon_styles := {}
		var mesh: Mesh = actor.effects.ribbon.mesh
		for i in int(5.0 * Engine.physics_ticks_per_second):
			await physics_frame
			if actor.combo.phase == &"attack" and actor.combo.index == 2 and actor.combo.time > 0.65:
				break
			if wall == null and actor.combo.phase == &"attack" and actor.effects._was_active \
					and actor.effects.serial == actor.combo.serial and not actor.effects.samples.is_empty():
				var sample: Dictionary = actor.effects.samples.back()
				ribbon_styles[actor.combo.index] = [
					material.get_shader_parameter(&"sword_amber_tail") == true, sample.lifetime,
				]
			if low_wall and not checked_exposed_sample and actor.combo.phase == &"attack" and actor.combo.index == 2:
				checked_exposed_sample = check_isolated_thrust_glint(actor.effects)
				if checked_exposed_sample:
					var presenter = actor.render_presenter
					actor.effects.present(presenter.display_clock,
						presenter.display_marker(actor.marker_base).origin, presenter.display_marker(actor.marker_tip).origin)
			if mesh.get_surface_count() == 0:
				continue
			var arrays := mesh.surface_get_arrays(0)
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for j in uvs.size():
				if uvs[j].y >= 0.0:
					continue
				seen = true
				scope_correct = scope_correct and actor.combo.phase == &"attack" and actor.combo.index == 2
				# These vertices belong to the presented pose, not the latest physics pose.
				var displayed_time: float = actor.combo.time - (actor.effects.clock
					- actor.render_presenter.display_clock) * actor.combo.playback_rate()
				first_time = minf(first_time, displayed_time)
				last_time = maxf(last_time, displayed_time)
				furthest = maxf(furthest, vertices[j].dot(forward))
		attack(false)
		check(scope_correct, "The directional glint belongs to the Sword thrust")
		if wall == null:
			check(ribbon_styles == {0: [true, 0.11], 1: [true, 0.11], 2: [false, 0.14]},
				"Only the first two Sword swings use the shorter amber ribbon tail")
			check(seen and first_time >= 11.0 / 30.0 and first_time < 0.45 and furthest > 2.2,
				"A real Sword finisher shows its directional glint just before and during full extension")
			check(last_time < 0.58, "The Sword glint fades before the thrust recovers")
		elif low_wall:
			check(checked_exposed_sample, "The Sword thrust reaches an isolated exposed sample above the low wall")
		else:
			check(furthest <= wall_face + 0.0001, "The Sword glint cannot extend through the wall")
		if wall != null:
			wall.free()
		check(not lab.get_node("CombatImpactLight").visible and lab._contact_sparks._streaks.visible_instance_count == 0,
			"The whiffed Sword thrust does not display enemy contact feedback")
		print("SWORD_THRUST wall=", wall_face, " seen=", seen, " first=", first_time, " last=", last_time, " furthest=", furthest)

func check_isolated_thrust_glint(effects: BladeEffects) -> bool:
	for sample in effects.samples:
		var age: float = sample.time - sample.thrust_glint_started
		if sample.tip_u < 0.92 or age < 0.008 or age > 0.080:
			continue
		var at_contact := effects.samples_at(sample.time)
		if at_contact.filter(func(point): return point.tip_u > 0.0).size() != 1:
			continue
		# Use the exact sampled instant so this check is independent of render rate.
		effects.present(sample.time)
		var mesh: Mesh = effects.ribbon.mesh
		var uv := PackedVector2Array()
		if mesh.get_surface_count() == 1:
			uv = mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		check(uv.size() == 6 and Array(uv).all(func(point): return point.y < 0.0),
			"The exposed sample shows the thrust glint before the ribbon has a visible span")
		return true
	return false


func check_wall_ribbons(lab, selector: OptionButton) -> void:
	for slot in [0, 1, 2, 5, 8, 9, 10]:
		for airborne in ([false, true] if slot in [0, 10] else [false]):
			var wall_cases := [Vector2(INF, 0.0), Vector2(0.9, 0.0)]
			if not airborne and slot in [0, 2]:
				wall_cases.append(Vector2(0.6, 0.0))
			if airborne and slot == 10:
				wall_cases.append_array([Vector2(0.52, 0.0), Vector2(1.35, 0.0), Vector2(0.9, -12.0)])
			for wall_case: Vector2 in wall_cases:
				var wall_face := wall_case.x
				var tilt := wall_case.y
				lab.reset_player()
				for i in 8:
					await physics_frame
				selector.select(slot)
				selector.item_selected.emit(slot)
				var held_blade: MeshInstance3D = lab._weapon_mesh
				var equipped_override := held_blade.material_override
				if slot in [1, 2]:
					check(equipped_override == held_blade.mesh.surface_get_material(0),
						"The sword keeps its own material on the shared Sabre mount")
				var actor: CharacterBody3D = lab.player
				var forward: Vector3 = actor.visual.global_basis.z.slide(Vector3.UP).normalized()
				var wall: StaticBody3D
				if is_finite(wall_face):
					wall = StaticBody3D.new()
					var basis := Basis(Vector3.RIGHT, deg_to_rad(tilt)) * Basis.looking_at(forward, Vector3.UP, true)
					wall.transform = Transform3D(basis,
						forward * (wall_face + 0.1) + Vector3.UP * 2.5)
					var shape := BoxShape3D.new()
					# The plane assertion below needs a wall wider than the swing.
					# Narrow posts and their visible sides are checked separately.
					shape.size = Vector3(8.0, 5.0, 0.2)
					var collider := CollisionShape3D.new()
					collider.shape = shape
					wall.add_child(collider)
					lab.add_child(wall)
					await physics_frame
				if airborne:
					check(actor.drop_for_lab(5.0), "The wall ribbon fixture starts a drop")
					for i in 2:
						await physics_frame
				attack(true)
				await physics_frame
				attack(false)
				var mesh: Mesh = actor.effects.ribbon.mesh
				var ribbon_material := actor.effects.ribbon.material_override as ShaderMaterial
				var blade_wall_material: ShaderMaterial = lab._blade_wall_material
				var boxes_seen := 0
				var ribbon_boxes_seen := 0
				var used_during_swing := false
				check(blade_wall_material != null, "The blade draw supports a terrain mask")
				var frames := 0
				var furthest := -INF
				var nearest := INF
				var check_cover_edge: bool = slot in [0, 2] and not airborne and is_equal_approx(wall_face, 0.6)
				var expect_reveal: bool = slot == 0
				var saw_cover_edge := false
				var until := Engine.get_physics_frames() + Engine.physics_ticks_per_second
				while Engine.get_physics_frames() < until:
					await process_frame
					if check_cover_edge and not saw_cover_edge:
						var points: Array = actor.effects.samples
						# The actor samples its swing in steps of at most 1/120 s.
						var tick := minf(1.0 / Engine.physics_ticks_per_second, 1.0 / 120.0)
						for index in range(2, points.size()):
							var before: Dictionary = points[index - 2]
							var edge: Dictionary = points[index - 1]
							var after: Dictionary = points[index]
							var same_section: bool = before.section == edge.section and edge.section == after.section
							var begins_visible: bool = before.tip_u > 0.0
							var ends_visible: bool = after.tip_u > 0.0
							var has_edge: bool = edge.tip_u > 0.0 and begins_visible != ends_visible
							var within_tick := absf(after.time - before.time - tick) < 0.000001
							if same_section and has_edge and within_tick and ends_visible == expect_reveal:
								saw_cover_edge = true
								break
					if blade_wall_material != null:
						var count := int(blade_wall_material.get_shader_parameter("blade_blocker_count"))
						boxes_seen = maxi(boxes_seen, count)
						ribbon_boxes_seen = maxi(ribbon_boxes_seen, int(ribbon_material.get_shader_parameter("blade_blocker_count")))
						used_during_swing = used_during_swing or (count > 0 and lab._weapon_mesh.material_override == blade_wall_material)
					if mesh.get_surface_count() == 0:
						continue
					frames += 1
					for point: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						furthest = maxf(furthest, point.dot(forward))
						nearest = minf(nearest, point.dot(forward))
				var context := "%s air=%s wall=%s tilt=%s" % [selector.get_item_text(slot), airborne, wall_face, tilt]
				check(boxes_seen == int(wall != null) and used_during_swing == (wall != null),
					"The weapon mesh uses the mask when a wall overlaps its swing in %s" % context)
				check(ribbon_boxes_seen == boxes_seen,
					"The ribbon masks fragments with the same cover as the weapon mesh in %s" % context)
				if slot == 10 and airborne and is_equal_approx(wall_face, 0.52):
					check(frames == 0, "A wall entirely in front of the Axe dive's ribbon hides it")
				elif (slot in [0, 10] or wall == null) and is_zero_approx(tilt):
					check(frames > 0, "The unobstructed portion of the ribbon still draws for %s" % context)
				if check_cover_edge:
					check(saw_cover_edge, "%s samples a visible ribbon edge when the blade %s the wall" % [
						selector.get_item_text(slot), "clears" if expect_reveal else "passes behind"])
				if wall != null:
					if is_zero_approx(tilt):
						check(furthest <= wall_face + 0.0001, "The ribbon ends on the player's side of the wall for %s" % context)
					if slot == lab.Weapon.SABRE and not airborne and is_equal_approx(wall_face, 0.6):
						lab.reset_player()
						await check_wall_ribbon_interpolation(actor, forward, wall_face)
					wall.free()
				elif airborne and slot == 10:
					check(nearest > 0.52 and nearest < 0.9 and furthest > 1.35,
						"The Axe dive is beyond the closest wall and straddles the middle and distant walls")
				print("RIBBON_WALL ", context, " frames=", frames, " nearest=", nearest, " furthest=", furthest)
				if blade_wall_material != null:
					lab.reset_player()
					check(blade_wall_material.get_shader_parameter("blade_blocker_count") == 0,
						"Reset immediately removes any stale wall mask from the displayed blade")
					check(int(ribbon_material.get_shader_parameter("blade_blocker_count")) == 0,
						"Reset immediately removes any stale wall mask from the ribbon")
					check(held_blade.material_override == equipped_override,
						"Ending the wall mask restores the equipped material")

func check_wall_ribbon_interpolation(actor: CharacterBody3D, forward: Vector3, wall_face: float) -> void:
	var effects = actor.effects
	var presenter = actor.render_presenter
	var bone: int = actor._weapon_attachment.bone_idx
	var base_offset: Transform3D = presenter.marker_offset(actor.marker_base)
	var tip_offset: Transform3D = presenter.marker_offset(actor.marker_tip)
	var sampled := 0
	var furthest := -INF
	for i in 8:
		await physics_frame
	attack(true)
	await physics_frame
	attack(false)
	for i in Engine.physics_ticks_per_second:
		await physics_frame
		if effects.samples.is_empty():
			continue
		var start: float = presenter.previous.clock
		var end: float = presenter.current.clock
		for step in range(1, 32):
			var at := lerpf(start, end, step / 32.0)
			var pose: Transform3D = presenter.attachment_pose_at(bone, at)
			effects.present(at, (pose * base_offset).origin, (pose * tip_offset).origin)
			var mesh: Mesh = effects.ribbon.mesh
			if mesh.get_surface_count() == 0:
				continue
			sampled += 1
			for point: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				furthest = maxf(furthest, point.dot(forward))
	check(sampled > 100 and furthest <= wall_face + 0.0001,
		"Sabre display interpolation keeps the ribbon in front of the wall (furthest %f m)" % furthest)

func check_extended_blade_cover(lab, selector: OptionButton) -> void:
	var fixtures := {lab.Weapon.SWORD: 2.47, lab.Weapon.CURVED_GREATSWORD: 2.57}
	for slot: int in fixtures:
		lab.reset_player()
		for i in 12:
			await physics_frame
		selector.select(slot)
		selector.item_selected.emit(slot)
		var player: CharacterBody3D = lab.player
		var forward: Vector3 = player.visual.global_basis.z.normalized()
		var face: float = fixtures[slot]
		var wall := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.60, 1.54, 0.06)
		collider.shape = shape
		wall.add_child(collider)
		wall.transform = Transform3D(Basis.looking_at(forward, Vector3.UP, true),
			player.global_position + forward * (face + shape.size.z * 0.5) + Vector3.UP * (shape.size.y * 0.5))
		lab.add_child(wall)
		var to_wall := wall.global_transform.affine_inverse()
		var blade: MeshInstance3D = lab._weapon_mesh
		var source: PackedVector3Array = blade.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var ribbon: MeshInstance3D = player.effects.ribbon
		var ribbon_material := ribbon.material_override as ShaderMaterial
		for i in 12:
			await physics_frame
		var reached := 0
		var covered := 0
		attack(true)
		for i in 160:
			await physics_frame
			if player.combo.index == 2:
				attack(false)
			if player.combo.phase != &"attack":
				continue
			var pose := to_wall * blade.global_transform
			for vertex in source:
				var point := pose * vertex
				if point.z <= shape.size.z * 0.5 or absf(point.x) > 1.15 or absf(point.y) > 0.76:
					continue
				reached += 1
				if blade.material_override == lab._blade_wall_material \
						and ribbon_material.get_shader_parameter(&"blade_blocker_count") == 1:
					covered += 1
				break
		attack(false)
		wall.free()
		check(reached > 0 and covered == reached,
			"%s masks blade and ribbon when the blade reaches a wall beyond the normal cover probe" % selector.get_item_text(slot))
		print("OUTER_BLADE_COVER weapon=", slot, " poses=", reached, " covered=", covered)
	lab.reset_player()

func check_round_blade_cover(lab, selector: OptionButton) -> void:
	lab.reset_player()
	selector.select(lab.Weapon.SABRE)
	selector.item_selected.emit(lab.Weapon.SABRE)
	for tick in 20:
		await physics_frame
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.12, 1.50, 0.12)
	collider.shape = box
	wall.add_child(collider)
	wall.position = Vector3(0.2, 0.75, 1.14)
	wall.rotation.x = deg_to_rad(8.0)
	lab.add_child(wall)
	var player = lab.player
	var ribbon := player.effects.ribbon as MeshInstance3D
	var ribbon_material := ribbon.material_override as ShaderMaterial
	var blade_material := lab._blade_wall_material as ShaderMaterial
	var round_post := CylinderShape3D.new()
	round_post.radius = box.size.x * 0.5
	round_post.height = box.size.y
	var saw_box := false
	var saw_post := false
	var visible_frames := 0
	attack(true)
	for tick in 145:
		await physics_frame
		if ribbon.mesh.get_surface_count() == 0 or player.combo.phase != &"attack":
			continue
		visible_frames += 1
		var count: int = ribbon_material.get_shader_parameter(&"blade_blocker_count")
		if collider.shape == box:
			saw_box = saw_box or (count == 1
				and ribbon_material.get_shader_parameter(&"blade_blocker_cylinders") in [null, 0])
			collider.shape = round_post
			continue
		saw_post = saw_post or (count == 1 and lab._weapon_mesh.material_override == blade_material
			and ribbon_material.get_shader_parameter(&"blade_blocker_cylinders") == 1
			and blade_material.get_shader_parameter(&"blade_blocker_cylinders") == 1)
	attack(false)
	lab.reset_player()
	check(visible_frames > 0 and saw_box and saw_post,
		"The Sabre blade and live ribbon switch to the same cylindrical mask during swings")
	check(ribbon_material.get_shader_parameter(&"blade_blocker_cylinders") in [null, 0]
		and blade_material.get_shader_parameter(&"blade_blocker_cylinders") in [null, 0],
		"Reset clears cylindrical cover from blade and ribbon")
	wall.free()


func check_jump_tail_cover(lab, selector: OptionButton) -> void:
	lab.reset_player()
	for tick in 6:
		await physics_frame
	selector.select(lab.Weapon.SHOVEL)
	selector.item_selected.emit(lab.Weapon.SHOVEL)
	check(lab._equipped_weapon == lab.Weapon.SHOVEL, "The jump cancel fixture equips Shovel")
	var column := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.10
	shape.height = 3.0
	collider.shape = shape
	column.add_child(collider)
	column.position = Vector3(0.2, 1.5, 1.14)
	lab.add_child(column)
	var player = lab.player
	var ribbon := player.effects.ribbon as MeshInstance3D
	var ribbon_material := ribbon.material_override as ShaderMaterial
	var equipped_override: Material = lab._weapon_mesh.material_override
	for tick in 26:
		await physics_frame
	attack(true)
	for tick in 2:
		await physics_frame
	attack(false)
	for tick in 28:
		await physics_frame
		if player.effects.samples.size() >= 8:
			break
	check(ribbon_material.get_shader_parameter(&"blade_blocker_count") == 1,
		"The Shovel swing sees the test column before the jump")
	Input.action_press("jump")
	for tick in 2:
		await physics_frame
	Input.action_release("jump")
	var crossing_frames := 0
	var covered_frames := 0
	var mask_on_restored_blade := false
	var inverse := column.global_transform.affine_inverse()
	var half := Vector3(shape.radius * 0.7, shape.height * 0.5, shape.radius * 0.7)
	var column_core := AABB(-half, half * 2.0)
	for frame in 70:
		await process_frame
		await create_timer(0.0).timeout
		if player.is_on_floor() or player.combo.active() or ribbon.mesh.get_surface_count() == 0:
			continue
		mask_on_restored_blade = mask_on_restored_blade or lab._weapon_mesh.material_override != equipped_override
		if ribbon_crosses_post(ribbon, player.render_presenter.display_actor, inverse, column_core):
			crossing_frames += 1
			covered_frames += int(ribbon_material.get_shader_parameter(&"blade_blocker_count") == 1
				and ribbon_material.get_shader_parameter(&"blade_blocker_cylinders") == 1)
	print("JUMP_TAIL_COVER crossings=", crossing_frames, " covered=", covered_frames)
	check(crossing_frames > 0 and covered_frames == crossing_frames,
		"The Shovel ribbon retains cylindrical cover while its interrupted sweep fades")
	check(not mask_on_restored_blade, "Jump cancellation restores the held Shovel material immediately")
	check(ribbon.mesh.get_surface_count() == 0 and ribbon_material.get_shader_parameter(&"blade_blocker_count") == 0,
		"Expired ribbon samples release the tail's cover")
	column.free()


func check_historical_ribbon_cover(lab, selector: OptionButton) -> void:
	lab.reset_player()
	for tick in 8:
		await physics_frame
	selector.select(lab.Weapon.SABRE)
	selector.item_selected.emit(lab.Weapon.SABRE)
	var post := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.10
	shape.height = 3.0
	collider.shape = shape
	post.add_child(collider)
	post.position = Vector3(0.11, 1.5, 0.95)
	lab.add_child(post)
	for tick in 8:
		await physics_frame
	var player = lab.player
	var ribbon := player.effects.ribbon as MeshInstance3D
	var material := ribbon.material_override as ShaderMaterial
	var warmup: MeshInstance3D = player.effects.make_ribbon_pipeline_sample()
	var warmup_origins: Variant = warmup.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	warmup.free()
	check(warmup_origins is PackedVector2Array and warmup_origins.size() == 3,
		"The Lab prewarms the ribbon with its sampled cover origin attribute")
	attack(true)
	for tick in 2:
		await physics_frame
	attack(false)
	for tick in 10:
		await physics_frame
		if player.effects.samples.size() >= 3:
			break
	check(player.effects.samples.size() >= 3 and player.combo.active(),
		"The Sabre creates a visible ground sweep before the lateral jump")
	var origin: Vector3 = player.global_position
	var before_jump := Vector2(origin.x, origin.z)
	Input.action_press("jump")
	Input.action_press("move_left")
	for tick in 2:
		await physics_frame
	Input.action_release("jump")
	var exposed_frames := 0
	var historical_frames := 0
	var timeout := Engine.get_physics_frames() + 9
	while Engine.get_physics_frames() < timeout:
		await process_frame
		await create_timer(0.0).timeout
		if player.is_on_floor() or player.combo.active() or ribbon.mesh.get_surface_count() == 0:
			continue
		var display_actor: Vector3 = player.render_presenter.display_actor
		if Vector2(display_actor.x, display_actor.z).distance_to(before_jump) < 0.08:
			continue
		if material.get_shader_parameter(&"blade_blocker_count") != 1:
			continue
		exposed_frames += 1
		var arrays: Array = ribbon.mesh.surface_get_arrays(0)
		if arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
			for anchor: Vector2 in arrays[Mesh.ARRAY_TEX_UV2]:
				if anchor.distance_to(before_jump) < 0.035:
					historical_frames += 1
					break
	Input.action_release("move_left")
	check(exposed_frames > 0, "The lateral jump moves the player while earlier Sabre geometry is still visible near the post")
	check(historical_frames > 0 and material.get_shader_parameter(&"use_historical_cover_origin") == true,
		"The Sabre tail keeps its sampled cover origin after the player moves")
	print("RIBBON_HISTORICAL_ORIGIN displaced_frames=", exposed_frames, " anchored_frames=", historical_frames)
	lab.reset_player()
	post.free()


func check_cluttered_blade_cover() -> void:
	var lab = preload("res://scenes/dev/MechanicLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	for tick in 20:
		await physics_frame
	lab._select_weapon(lab.Weapon.SABRE)
	var cover: Array[StaticBody3D] = []
	for point: Vector3 in [Vector3(-1.8, 0.09, -1.4), Vector3(1.5, 0.12, -1.7),
			Vector3(-1.95, 0.15, 0.45), Vector3(1.9, 0.10, 0.47),
			Vector3(1.65, 0.09, -0.5), Vector3(-1.45, 0.1, -0.72), Vector3(0.2, 0.75, 1.14)]:
		var post := cover.size() == 6
		var obstacle := StaticBody3D.new()
		obstacle.position = point
		obstacle.rotation.x = deg_to_rad(8.0) if post else 0.0
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.12, 1.50, 0.12) if post else Vector3(0.36, point.y * 2.0, 0.40)
		collider.shape = shape
		obstacle.add_child(collider)
		lab.add_child(obstacle)
		cover.append(obstacle)
	var blocker: Dictionary = lab._box_blocker({"collider": cover.back(), "shape": 0})
	var post_axes: PackedVector4Array = lab._unit_box_axes(blocker)
	var inverse: Transform3D = blocker.transform.affine_inverse()
	var half: Vector3 = blocker.size * 0.5
	var box := AABB(-half, blocker.size)
	for tick in 20:
		await physics_frame
	var player = lab.player
	var ribbon: MeshInstance3D = player.effects.ribbon
	var material := ribbon.material_override as ShaderMaterial
	var crossings := 0
	var missed := 0
	var timeout := Engine.get_physics_frames() + 150
	attack(true)
	while Engine.get_physics_frames() < timeout:
		await process_frame
		if player.combo.index != 2 or ribbon.mesh.get_surface_count() == 0:
			continue
		if not ribbon_crosses_post(ribbon, player.render_presenter.display_actor, inverse, box):
			continue
		crossings += 1
		var count: int = material.get_shader_parameter(&"blade_blocker_count")
		var axes: PackedVector4Array = material.get_shader_parameter(&"blocker_axes")
		var post_in_mask := false
		for shape_index in count:
			post_in_mask = post_in_mask or axes.slice(3 * shape_index, 3 * shape_index + 3) == post_axes
		missed += int(not post_in_mask)
	attack(false)
	print("CLUTTERED_BLADE_COVER crossings=", crossings, " missed=", missed)
	check(crossings > 0 and missed == 0, "Nearby low obstacles cannot displace a post that covers the Sabre ribbon")
	lab.free()
	await process_frame


func ribbon_crosses_post(ribbon: MeshInstance3D, actor: Vector3, inverse: Transform3D, box: AABB) -> bool:
	var vertices: PackedVector3Array = ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for index in range(0, vertices.size(), 3):
		for u in range(1, 12):
			for v in range(1, 12 - u):
				var x := u / 12.0
				var y := v / 12.0
				var fragment := ribbon.to_global(
					x * vertices[index] + y * vertices[index + 1] + (1.0 - x - y) * vertices[index + 2])
				var origin := Vector3(actor.x, fragment.y, actor.z)
				if box.intersects_segment(inverse * origin, inverse * fragment) != null:
					return true
	return false


func check_world_map_slash() -> void:
	var world := (load("res://scenes/WorldMap.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene = world
	check(world.player.effects.ribbon_sample_capacity == BladeEffects.MAX_SAMPLES,
		"WorldMap keeps its original ribbon history capacity")
	var ribbon: MeshInstance3D = world.player.effects.ribbon
	var material := ribbon.material_override as ShaderMaterial
	check(material != null and not material.get_shader_parameter(&"sword_ribbon_head"),
		"WorldMap leaves the MechanicLab Sword ribbon head disabled")
	check(material != null and not material.get_shader_parameter(&"use_historical_cover_origin"),
		"WorldMap leaves the MechanicLab historical ribbon cover origin disabled")
	check(material != null and not material.get_shader_parameter(&"use_source_stab"),
		"WorldMap leaves the MechanicLab Sword stab mask disabled")
	var source: Texture2D
	if material != null:
		source = material.get_shader_parameter(&"source_slash") as Texture2D
	check(source != null and source.get_size() == Vector2(128, 128)
		and material.get_shader_parameter(&"use_source_slash") == true,
		"WorldMap equips the verified MD2 mask on the live Sabre ribbon")
	for i in 20:
		await physics_frame
	attack(true)
	var animated_uv := false
	for i in 90:
		await process_frame
		if ribbon.mesh.get_surface_count() > 0:
			var uvs: PackedVector2Array = ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			for uv in uvs:
				animated_uv = animated_uv or uv.y > 0.03
		if animated_uv:
			break
	attack(false)
	check(animated_uv, "WorldMap E input animates the mask on the live blade ribbon")
	world.reset_player()
	await physics_frame
	check(ribbon.mesh.get_surface_count() == 0, "WorldMap reset clears the blade ribbon")
	world.free()
