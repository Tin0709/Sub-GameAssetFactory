extends SceneTree
## Exercise the bundled rig on the same map as Device Review, without private files.
const Map = preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func settle() -> void:
	for i in 8:
		await process_frame
		await RenderingServer.frame_post_draw


func run() -> void:
	var w = Map.instantiate()
	w.preview_overworld_player = false
	root.add_child(w)
	current_scene = w
	var review = w.showcase
	review.set_hour(22.)
	await settle()
	var contact = review.player_contact
	check(contact != null and contact.available(), "Portable rig provides sole positions")
	if contact != null and contact.available():
		var control = w.biome_controller._foot_slider
		check(control != null and control.editable, "Contact control")
		var scale: float = review._lighting_scale(&"foot_contact")
		var state: Dictionary = review._mix_snapshot(true)
		for h in [7., 12., 16.5, 19.5, 22.]:
			review.set_hour(h)
			await settle()
			var a: Vector4 = contact.feet[0]
			var b: Vector4 = contact.feet[1]
			print("SOLE ", h, " ", a, " ", b, " feet ", w.player.position)
			if h == 12.:
				check(a.w == 0. and b.w == 0., "Noon unchanged")
			else:
				check(maxf(a.w, b.w) > 0., "Visible sole at %.1f" % h)
				for foot in [a, b]:
					check(foot.w == 0. or absf(foot.y - w.player.position.y) < .1, "Correct floor")
		if control != null:
			w.process_mode = Node.PROCESS_MODE_DISABLED
			w.get_node("HUD").hide()
			await settle()
			var cam: Camera3D = w.get_node("Camera3D")
			var crop := func() -> Image:
				var img := root.get_texture().get_image()
				var px := cam.unproject_position(w.player.position) * Vector2(img.get_size()) / root.get_visible_rect().size
				return img.get_region(Rect2i(Vector2i(px) - Vector2i(42, 32), Vector2i(84, 64)))
			var enabled: Image = crop.call()
			control.value = 0.
			await settle()
			var disabled: Image = crop.call()
			check(enabled.compute_image_metrics(disabled, false).mean > .01, "Visible on bundled terrain")
			check(contact.feet == [Vector4.ZERO, Vector4.ZERO], "Off clears both soles")
			review._restore_mix_snapshot(state)
			await settle()
			check(is_equal_approx(control.value, scale) and not contact.feet[0].is_zero_approx(), "Reset slider")
			check(review._mix_snapshot(true) == state, "Restored preset")
			var restored: Image = crop.call()
			check(enabled.compute_image_metrics(restored, false).mean < .01, "Restored image")
			w.process_mode = Node.PROCESS_MODE_INHERIT
		var cell := Vector2i(500, 500)
		var offset: Array = w.runtime.offset
		var point := Vector2(500.5 + offset[0], 500.5 + offset[2])
		w.solid_intervals[cell] = [Vector2(0., .5), Vector2(4., 5.)]
		var floor_y := float(offset[1]) + .5
		check(contact._support(point, floor_y, 1.).y == floor_y, "Under a bridge")
		check(contact._support(point, floor_y + .5, 1.).w == 0., "Above a lower step")
		check(contact._support(point, floor_y - .5, 1.).w == 0., "Below an upper step")
		check(contact._support(point, floor_y + 4.5, 1.).w == 1., "On bridge")
		w.solid_intervals.erase(cell)
		check(contact._support(point, floor_y, 1.).w == 0., "Beyond edge")
		w.biome_controller.set_quality(0)
		await settle()
		check(contact.feet == [Vector4.ZERO, Vector4.ZERO], "Essential clears contact")
		w.biome_controller.set_quality(2)
		await settle()
		w.player.set_physics_process(false)
		w.player.position.y += 1.
		w.player.reset_physics_interpolation()
		await settle()
		check(contact.feet == [Vector4.ZERO, Vector4.ZERO], "No contact in air")
	w.free()
	print("SOLE cases=", checks, " failures=", failures)
	quit(int(not failures.is_empty()))
