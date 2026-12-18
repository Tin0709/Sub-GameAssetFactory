extends SceneTree
## Render the solid background alone. A fog A/B must not change its brightness
## when fog_sky_affect is zero. Run with the Mobile renderer, not headless.
const FOREST := preload("res://scenes/WorldMap.tscn")
const PORTABLE := preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
const MEADOW := preload("res://assets/graphics/biomes/meadow.tres")
const HOURS := [0., 5.5, 7., 12., 16.5, 19.5, 22.]
var failures: Array[String] = []
var samples := 0

func _initialize() -> void:
	run.call_deferred()

func draw(frames: int) -> void:
	for i in frames:
		await process_frame
		await RenderingServer.frame_post_draw

func pixel() -> Vector3:
	var c := root.get_texture().get_image().get_pixel(8, 8)
	if root.use_hdr_2d:
		c = c.linear_to_srgb()
	return Vector3(c.r, c.g, c.b)

func toggle(world: Node) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_H
	event.pressed = true
	if world.biome_controller != null:
		world._input(event)
	else:
		world._unhandled_input(event)

func verify(world: Node, label: String) -> void:
	var env: Environment = world.get_node("WorldEnvironment").environment
	var camera := world.get_node("Camera3D") as Camera3D
	var s = world.showcase
	if not world.map_ready or env.background_mode != Environment.BG_COLOR or not is_zero_approx(env.fog_sky_affect):
		failures.append(label + " needs the gameplay solid sky")
		return
	camera.cull_mask = 0
	var span := 0.
	for weather in [0., .75]:
		s.set_weather(weather, 0.)
		var midnight := Vector3.ZERO
		for hour in HOURS:
			s.set_hour(hour)
			await draw(8)
			var before := pixel()
			if hour == 0.:
				midnight = before
			elif hour == 12.:
				span = maxf(span, before.distance_to(midnight))
			for enabled in [false, true]:
				toggle(world)
				await draw(1)
				var first := pixel()
				await draw(4)
				var settled := pixel()
				samples += 1
				if env.fog_enabled != enabled or first.distance_to(before) > .012 or settled.distance_to(before) > .012:
					failures.append("%s h=%s cloud=%s fog=%s %s -> %s -> %s" % [
						label, hour, weather, enabled, before, first, settled])
	if span < .1:
		failures.append(label + " sky did not respond to time")

func run() -> void:
	if RenderingServer.get_current_rendering_method() != &"mobile" or RenderingServer.get_rendering_device() == null:
		push_error("Requires Forward Mobile and an active rendering device")
		quit(1)
		return
	root.size = Vector2i(640, 360)
	for scene in [PORTABLE, FOREST]:
		var world = scene.instantiate()
		root.add_child(world)
		current_scene = world
		# Ignore live keyboard input during the automated comparison.
		world.set_process_input(false)
		world.set_process_unhandled_input(false)
		world.get_node("HUD").hide()
		await draw(24)
		if scene == FOREST:
			if not world.showcase.forest_active():
				failures.append("Requires the private Forest preset")
			else:
				await verify(world, "Forest")
		else:
			await verify(world, "Woodland")
			world.biome_controller.set_profile(MEADOW)
			await verify(world, "Meadow")
		world.free()
		await process_frame
	print("FOG_ISOLATION samples=", samples, " failures=", failures)
	quit(int(not failures.is_empty()))
