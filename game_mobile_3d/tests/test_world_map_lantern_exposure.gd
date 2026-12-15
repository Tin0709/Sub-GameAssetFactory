extends SceneTree

const CONTROL := &"lantern_exposure"
const FOREST := preload("res://assets/graphics/biomes/forest_reference.tres")
const MEADOW := preload("res://assets/graphics/biomes/meadow.tres")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)

func settle(frames := 24) -> void:
	for frame in frames:
		await process_frame

func active(finish: Node) -> bool:
	var effect = finish.get("_native")
	return effect != null and effect.has_method("lantern_exposure_status") and effect.lantern_exposure_status().active

func check_dawn(showcase) -> void:
	var light: OmniLight3D = showcase._player_light
	var end: float = showcase.point_response.dawn_profile.latest_source_hour
	var previous := INF
	var previous_glass := INF
	for hour in [5.5, 6.25, end - .00001, end, end + .00001, 6.75, 7., 12.]:
		showcase.set_hour(hour)
		check(light.light_energy <= previous, "Dawn power stays monotone at %s" % hour)
		previous = light.light_energy
		var glass: float = showcase._lantern_glass_scale()
		check(glass <= previous_glass and (hour < end or glass == 0.), "Glass fades with the dawn at %s" % hour)
		if hour == 6.25:
			check(glass > 0. and glass < previous_glass, "Glass dims before the light switches off")
		previous_glass = glass
		if hour >= end:
			check(not light.visible and light.light_energy == 0. and not light.shadow_enabled
				and showcase._mist_sample.player_light_weight == 0., "No lamp, shadow or warm mist after dawn at %s" % hour)
		else:
			check(light.visible and light.light_energy > 0., "Measured dawn still lights the world at %s" % hour)
	showcase.set_hour(6.75)
	showcase.set_captured_lantern_dawn(false)
	check(is_equal_approx(light.light_energy, showcase.forest.sample(6.75).player_light_weight)
		and light.visible, "Disabling the capture restores the authored morning")
	showcase.set_captured_lantern_dawn(true)
	check(not light.visible, "Returning to the measured fade while parked leaves the lamp off")
	if showcase.point_response.evening_available():
		showcase.set_hour(18.5 + 1e-13)
		check(not light.visible and not light.shadow_enabled, "Clock drift cannot switch on shadows at dusk")
		showcase.set_hour(18.55)
		var rising: float = showcase._lantern_glass_scale()
		showcase.set_hour(18.75)
		check(rising > 0. and rising < showcase._lantern_glass_scale(), "Dusk glass rises with the first light")
	showcase.set_hour(12.)

func check_lantern_rise(showcase) -> void:
	const KEY := &"lantern_rise"
	var slider := showcase._lighting_sliders.get(KEY) as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Forest softens the onset by default")
	if slider == null:
		return
	var lamp: OmniLight3D = showcase._player_light
	var last := 0.
	var monotone := true
	for minute in range(1110, 1141):
		showcase.set_hour(minute / 60.)
		monotone = monotone and lamp.light_energy >= last and is_equal_approx(
			lamp.light_energy, showcase._mist_sample.player_light_weight)
		last = lamp.light_energy
	check(monotone and is_equal_approx(last, .41298727), "Direct and mist rise together to the first measured key")
	showcase.set_hour(18.75)
	var soft := lamp.light_energy
	slider.value = 0.
	check(is_equal_approx(lamp.light_energy, .41298727 * .5) and soft > 0. and soft < lamp.light_energy,
		"Zero returns to linear onset")
	slider.value = 1.
	check(is_equal_approx(lamp.light_energy, soft), "Restore without accumulating the curve")
	for hour in [6., 7., 12., 16.5, 18.5, 19., 19.5, 20., 20.5, 22.]:
		showcase.set_hour(hour)
		var power := lamp.light_energy
		slider.value = 0.
		check(power == lamp.light_energy, "The slider respects the original anchor at %s" % hour)
		slider.value = 1.

func run() -> void:
	check(FOREST.lantern_sample_hour(18.75, 1.) < 18.75 and MEADOW.lantern_sample_hour(18.75, 1.) == 18.75,
		"Only presets with an onset interval opt in")
	var temp = MEADOW.duplicate()
	for span in [Vector2(19., 18.), Vector2(-1., 19.), Vector2(18., 25.), Vector2(18., NAN)]:
		temp.lantern_rise_hours = span
		check(temp.lantern_sample_hour(18.75, 1.) == 18.75, "Invalid intervals keep the authored time")
	check(FOREST.get(String(CONTROL)) == .32, "Forest sets the validated 0.32 EV maximum")
	check(MEADOW.get(String(CONTROL)) == 0., "Other biomes opt into the feature explicitly")
	check(MEADOW.lantern_glass_scale(0.) == 1., "Presets without a fade preserve the original glass")
	check(FOREST.lantern_glass_scale(0.) == 0. and is_equal_approx(FOREST.lantern_glass_scale(.05), .5)
		and FOREST.lantern_glass_scale(.1) == 1., "Forest fades below ten percent of phase energy")
	check(FOREST.lantern_glass_scale(NAN) == 1., "Invalid phase cannot poison emission")
	var world = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await settle(42)
	var showcase = world.showcase
	var finish = showcase.phase_finish
	var native := RenderingServer.get_current_rendering_method() == &"mobile" and RenderingServer.get_rendering_device() != null
	var slider := showcase._lighting_sliders.get(CONTROL) as HSlider
	check(not active(finish), "Noon skips lantern exposure")
	if native and showcase.point_response.dawn_available() and not showcase.phase_air.anchors.is_empty():
		check_dawn(showcase)
	if native and showcase.point_response.evening_available():
		check_lantern_rise(showcase)
	showcase.set_hour(22.)
	await settle(42)
	if native:
		check(slider != null and slider.editable and slider.value == 1., "Forest exposes a live default-on control")
		check(active(finish), "Depth-aware lantern exposure renders by default at 22:00")
		if active(finish) and slider != null:
			var before: float = finish._native.lantern_exposure_status().amount
			slider.value = .5
			await settle()
			check(is_equal_approx(finish._native.lantern_exposure_status().amount, before * .5), "Half-strength uploads half the trim")
			var preset_path := "user://test-lantern-exposure-%d.cfg" % OS.get_process_id()
			showcase.set_lighting_scale(&"lantern_rise", .65)
			showcase.set_lighting_scale(&"lamp_highlights", .4)
			showcase.set_lighting_scale(&"path_fixture_shadow", .7)
			showcase.set_lighting_scale(&"portable_pool_softness", .55)
			check(showcase.save_lighting_mix(preset_path) == OK, "The new control is saved with the lighting preset")
			showcase.set_lighting_scale(&"lantern_rise", 1.)
			showcase.set_lighting_scale(&"lamp_highlights", 1.)
			showcase.set_lighting_scale(&"path_fixture_shadow", 1.)
			showcase.set_lighting_scale(&"portable_pool_softness", 1.)
			slider.value = 1.
			check(showcase.load_lighting_mix(preset_path) == OK and is_equal_approx(slider.value, .5),
				"Loading restores the saved strength")
			var cfg := ConfigFile.new()
			check(is_equal_approx(showcase._lighting_scale(&"lantern_rise"), .65), "Restored onset strength")
			check(cfg.load(preset_path) == OK, "Read the full saved preset for the migration fixture")
			check(is_equal_approx(showcase._lighting_scale(&"lamp_highlights"), .4), "Restored lamp compression")
			check(is_equal_approx(showcase._lighting_scale(&"path_fixture_shadow"), .7), "Restored fixture shadow")
			check(is_equal_approx(showcase._lighting_scale(&"portable_pool_softness"), .55), "Restored portable falloff")
			cfg.set_value("recipe", "version", 275)
			cfg.erase_section_key("strengths", "portable_pool_softness")
			check(cfg.save(preset_path) == OK and showcase.load_lighting_mix(preset_path) == OK
				and showcase._lighting_scale(&"portable_pool_softness") == 0., "Pre-276 presets preserve inverse distance")
			cfg.set_value("recipe", "version", 274)
			cfg.erase_section_key("strengths", "path_fixture_shadow")
			check(cfg.save(preset_path) == OK and showcase.load_lighting_mix(preset_path) == OK
				and showcase._lighting_scale(&"path_fixture_shadow") == 0., "Older presets preserve unshadowed fixtures")
			check(showcase._lighting_scale(&"fixed_fixture_body") == 1., "Current recipe keeps the solid pedestal")
			cfg.set_value("recipe", "version", 272)
			cfg.erase_section_key("strengths", "fixed_fixture_body")
			check(cfg.save(preset_path) == OK and showcase.load_lighting_mix(preset_path) == OK
				and showcase._lighting_scale(&"fixed_fixture_body") == 0., "Version 272 retains phase-based prop visibility")
			cfg.set_value("recipe", "version", 271)
			cfg.erase_section_key("strengths", "lamp_highlights")
			check(cfg.save(preset_path) == OK and showcase.load_lighting_mix(preset_path) == OK
				and showcase._lighting_scale(&"lamp_highlights") == 0., "Old recipes retain their original emission")
			cfg.set_value("recipe", "version", 268)
			cfg.erase_section_key("strengths", "lantern_rise")
			check(cfg.save(preset_path) == OK and showcase.load_lighting_mix(preset_path) == OK
				and showcase._lighting_scale(&"lantern_rise") == 0., "Version 268 preserves the linear rise")
			cfg.set_value("recipe", "version", 204)
			cfg.erase_section_key("strengths", String(CONTROL))
			check(cfg.save(preset_path) == OK and showcase.load_lighting_mix(preset_path) == OK and slider.value == 0.,
				"Presets from before the change retain their previous look")
			DirAccess.remove_absolute(preset_path)
			slider.value = 0.
			await settle()
			check(finish.active and not active(finish), "Zero leaves the stock exposure pass in use")
			slider.value = 1.
			await settle()
			check(active(finish), "Restoring the slider resumes the variant")
			finish.set_source_order(true)
			await settle()
			check(finish.active and not active(finish), "The raw bloom experiment retains its matching exposure")
			finish.set_source_order(false)
			await settle()
			check(active(finish), "Leaving the bloom experiment restores the lantern variant")
			var msaa := root.msaa_3d
			root.msaa_3d = Viewport.MSAA_DISABLED
			await settle()
			check(finish.active and not active(finish), "Without sampleable MSAA depth the stock graph remains available")
			root.msaa_3d = msaa
			await settle(36)
			check(active(finish), "MSAA restoration rebinds depth")
			root.size += Vector2i(32, 18)
			await settle(36)
			check(active(finish), "Viewport resize rebinds the renderer-owned attachment")
			world.set_review_view("overview")
			await settle()
			check(not active(finish), "Overview has no localized lantern trim")
			world.set_review_view("gameplay")
			await settle()
			showcase.set_hour(19.5)
			await settle()
			check(active(finish) and finish._native.lantern_exposure_status().amount < before,
				"Twilight trim rises smoothly with actual lamp energy")
			showcase.set_lighting_scale(&"lantern", 0.)
			await settle()
			check(finish.active and not active(finish), "An extinguished lantern has no trim")
	else:
		check(not active(finish) and (slider == null or not slider.editable), "Unsupported renderer has the original finish")
	showcase.set_hour(12.)
	await settle()
	check(not active(finish), "Returning to Noon releases the variant")
	world.free()
	await process_frame
	print("LANTERN_EXPOSURE checks=",checks," failures=",JSON.stringify(failures))
	quit(0 if failures.is_empty() else 1)
