extends SceneTree

const CONTROL := &"ambient_tint_by_hour"
const FOREST := preload("res://assets/graphics/biomes/forest_reference.tres")
const MEADOW := preload("res://assets/graphics/biomes/meadow.tres")
const MEADOW_SCENE := preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
const LUMA := Vector3(.2126, .7152, .0722)
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)

func linear_rgb(color: Color) -> Vector3:
	var linear := color.srgb_to_linear()
	return Vector3(linear.r, linear.g, linear.b)

func check_tint(before: Color, after: Color, label: String, warm := false) -> void:
	var source := linear_rgb(before)
	var target := linear_rgb(after)
	var direction := 1. if warm else -1.
	check((target.x - source.x) * direction > 0. and (target.z - source.z) * direction < 0.,
		label + " shifts the existing sky in the expected direction")
	check(absf(target.dot(LUMA) - source.dot(LUMA)) < 1e-6, label + " preserves linear luminance")

func check_twilight_profile() -> void:
	var env := Environment.new()
	var original := Color(.6, .72, .83, .8)
	var profile := MEADOW.duplicate()
	var ratio := Vector3(1.42, 1., 1.9)
	env.ambient_light_color = original
	env.ambient_light_energy = .34
	profile.apply_twilight_sky(env, 19.5, .5)
	check(env.ambient_light_color == original, "Unconfigured twilight leaves the map unchanged")
	profile.twilight_sky_ratio = ratio
	for invalid in [Vector3(19., 19., 20.), Vector3(20., 19., 21.), Vector3(18., 20., 25.), Vector3(0., NAN, 21.)]:
		profile.twilight_sky_hours = invalid
		check(not profile.has_twilight_sky(), "Reject invalid twilight interval %s" % invalid)
	profile.twilight_sky_hours = FOREST.twilight_sky_hours
	check(profile.has_twilight_sky() and not profile.has_twilight_sky(Vector3(-1., 1., 1.)),
		"Twilight accepts a valid local source and rejects negative channels")
	for hour: float in [0., 7., 12., 16.5, 18.25, 20., 22., NAN]:
		profile.apply_twilight_sky(env, hour, .5)
		check(env.ambient_light_color == original, "Exact color outside twilight at %s" % hour)
	var last := 0.
	for minute in range(1095, 1201):
		env.ambient_light_color = original
		env.ambient_light_energy = .34
		profile.apply_twilight_sky(env, minute / 60., .5)
		var rgb := linear_rgb(env.ambient_light_color)
		var shift := rgb.x - linear_rgb(original).x
		check(absf(rgb.dot(LUMA) * env.ambient_light_energy - linear_rgb(original).dot(LUMA) * .34) < .000001,
			"Twilight retains energy at minute %d" % minute)
		check((shift >= last if minute <= 1170 else shift <= last) and absf(shift - last) < .01,
			"Twilight enters and leaves the selected peak smoothly at minute %d" % minute)
		if minute == 1140:
			check(shift > .01, "Color starts changing before the previous 19:00 onset")
		last = shift
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = .4
	profile.apply_twilight_sky(env, 19.5, 1.)
	check(env.ambient_light_energy > .4 and absf(linear_rgb(env.ambient_light_color).dot(LUMA) * env.ambient_light_energy - .4) < .000001,
		"HDR normalization compensates through ambient energy")

func check_dusk_key() -> void:
	var profile := MEADOW.duplicate()
	check(not profile.has_portable_dusk_fade(), "Meadow keeps its authored key curve by default")
	profile.dusk_key_fade_hours = Vector2(18., 19.5)
	profile.dusk_key_departure_shape = .18
	for h in [Vector3(17., 18., 19.), Vector3(18., 18., 19.), Vector3(18., 19., 18.5),
			Vector3(18., 19., 19.5), Vector3(18., NAN, 19.)]:
		profile.dusk_shadow_handoff_hours = h
		check(not profile.has_portable_dusk_fade() and profile.portable_dusk_scale(18.5, 1.) == 1.,
			"Invalid dusk interval leaves the sun intact at %s" % h)
	profile.dusk_shadow_handoff_hours = Vector3(18., 18.75, 18.85)
	for hour: float in [0., 7., 12., 16.5, 18., 19.5, 22., NAN]:
		check(profile.portable_dusk_scale(hour, 1.) == 1., "Unchanged sun outside dusk at %s" % hour)
	check(is_equal_approx(profile.portable_dusk_scale(18.375, 1.), .91)
		and is_equal_approx(profile.portable_dusk_scale(18.8, 1.), .82)
		and is_equal_approx(profile.portable_dusk_scale(19.175, 1.), .91),
		"Sun eases down, holds and returns to the authored curve")
	check(profile.portable_dusk_scale(18.8, 0.) == 1. and profile.portable_dusk_scale(18.8, NAN) == 1.,
		"Disabled and invalid strengths leave the sun intact")

func check_twilight_ambient() -> void:
	var sky := Color(.7, .61, .81, .7)
	var h := FOREST.twilight_ambient_hours
	check(FOREST.has_twilight_ambient(), "Forest sets a twilight sky window")
	for hour: float in [7., 12., 16.5, h.x, h.z, 22., NAN]:
		check(FOREST.twilight_ambient_color(hour, sky, 1.) == sky, "No sky change at %s" % hour)
	check(FOREST.twilight_ambient_color(h.y, sky, 0.) == sky, "Zero strength skips transmission")
	for time: float in [12., 19.5, h.y, h.z, 22.]:
		check(FOREST.twilight_ambient_color(time, sky, 1., 1.) == FOREST.twilight_ambient_color(time, sky, 1.),
			"Cloud release only affects recovery at %s" % time)
	var clear := FOREST.twilight_ambient_color(19.9, sky, 1.)
	var cloudy := FOREST.twilight_ambient_color(19.9, sky, 1., .75)
	check(clear.g < cloudy.g and cloudy.g < sky.g, "Clouds shorten the twilight recovery")
	check(FOREST.twilight_ambient_color(19.9, sky, 1., NAN) == clear, "Ignore non-finite cloud weights")
	check(FOREST.twilight_ambient_color(19.9, sky, 0., .75) == sky, "Slider still bypasses cloudy transmission")
	var half := FOREST.twilight_ambient_color(h.y, sky, .5)
	var expected := linear_rgb(sky) * Vector3.ONE.lerp(FOREST.twilight_ambient_transmission, .5)
	check(half.a == sky.a and linear_rgb(half).is_equal_approx(expected), "Half strength blends in linear RGB")
	var profile := MEADOW.duplicate()
	check(profile.twilight_ambient_color(h.y, sky, 1.) == sky, "Unconfigured sky stays neutral")
	profile.twilight_ambient_hours = h
	profile.twilight_ambient_transmission = Vector3(1., -1., .5)
	check(not profile.has_twilight_ambient(), "Invalid transmission is ignored")
	profile.twilight_ambient_transmission = Vector3(.9, .8, .9)
	profile.twilight_ambient_hours = Vector3(19., 19., 20.)
	check(not profile.has_twilight_ambient(), "Invalid time window is ignored")

func check_evening_balance() -> void:
	var profile := MEADOW.duplicate()
	check(not profile.has_evening_balance(), "Unconfigured maps skip moonrise balance")
	profile.evening_balance_reduction = Vector2(.2, .1)
	for hours in [Vector4(19., 19., 20., 21.), Vector4(19., 20., 19., 21.),
			Vector4(19., 20., 21., 21.), Vector4(19., NAN, 20., 21.)]:
		profile.evening_balance_hours = hours
		check(profile.evening_light_scale(19.5, 1.) == Vector2.ONE, "Invalid window %s is neutral" % hours)
	profile.evening_balance_hours = Vector4(18., 19., 20., 22.)
	var sky := Color(.64, .72, .84, .63)
	check(profile.evening_sky_color(19., sky, 1.) == sky, "Energy-only biome keeps the sky color")
	for invalid in [Vector3(NAN, 1., 1.), Vector3(1., -.2, 1.), Vector3(1., 1., 1.01)]:
		profile.evening_sky_transmission = invalid
		check(profile.evening_sky_color(19., sky, 1.) == sky, "Invalid sky transmission is neutral")
	profile.evening_sky_transmission = Vector3(1., .4, .8)
	check(profile.evening_sky_color(19., sky, 0.) == sky, "Moonrise color can be disabled")
	for h: float in [18.5, 21.]:
		check(profile.evening_light_scale(h, 1.).is_equal_approx(Vector2(.9, .95)), "Smooth ramps on both sides")
		var tinted: Color = profile.evening_sky_color(h, sky, 1.)
		check(tinted.a == sky.a and linear_rgb(tinted).is_equal_approx(linear_rgb(sky) * Vector3(1., .7, .9)),
			"Sky transmission follows the energy ramps in linear RGB")
	profile.evening_balance_reduction = Vector2(1.1, .2)
	check(not profile.has_evening_balance(), "Out of range reduction cannot invert the light")
	for h: float in [0., 7., 12., 16.5, 19.5, 21., 22., NAN]:
		check(FOREST.evening_light_scale(h, 1.) == Vector2.ONE, "Moonrise leaves anchor %s unchanged" % h)
		check(FOREST.evening_sky_color(h, sky, 1.) == sky, "No color conversion outside moonrise at %s" % h)
	check(FOREST.evening_light_scale(20., .5).is_equal_approx(Vector2(.6, .805)),
		"Half strength scales the remaining sun and sky independently")

func check_surface_key(showcase, sun: DirectionalLight3D) -> void:
	var lamp: OmniLight3D = showcase._player_light
	check(lamp.omni_shadow_mode == OmniLight3D.SHADOW_DUAL_PARABOLOID
		and lamp.global_basis.z.is_equal_approx(Vector3.RIGHT), "Forest orients its lantern shadow split along X")
	var slider := showcase._lighting_sliders.get(&"surface_sun") as HSlider
	check(slider != null and slider.editable and slider.value == 1., "Forest enables the shared surface key")
	if slider == null:
		return
	for phase: Vector2 in [Vector2(7., 1.15), Vector2(12., 1.), Vector2(16.5, 1.15),
			Vector2(19.5, 1.), Vector2(19. + 50. / 60., .735), Vector2(20.5, .47),
			Vector2(21. + 17. / 60., .735), Vector2(21.9, 1.), Vector2(22., 1.)]:
		showcase.set_hour(phase.x)
		slider.value = 0.
		var source := sun.light_energy
		var pose := [sun.rotation, showcase._player_light.light_energy]
		for weight: float in [1., .5, 0., 1.]:
			slider.value = weight
			check(is_equal_approx(sun.light_energy, source * lerpf(1., phase.y, weight)),
				"Surface gain does not compound at %s, weight %s" % [phase.x, weight])
			check(showcase.mist_key_energy(sun.light_energy) == source, "Unmodified light feeds mist")
			check(pose == [sun.rotation, showcase._player_light.light_energy], "Lamp and shadow direction stay fixed")


func check_moon_sky(showcase, env: Environment, sun: DirectionalLight3D) -> void:
	var control := showcase._lighting_sliders.get(&"moon_sky_tint") as HSlider
	check(control != null and control.editable and control.value == 1., "Moonlit sky is enabled by default")
	if control == null:
		return
	check(FOREST.moon_balance_weight(0., 1.) == 1. and FOREST.moon_balance_weight(24., 1.) == 1.,
		"Full sky balance through midnight")
	# Keep a cool base through the moon/sun handoff. Avoid a second color
	# reversal as the sky fades back to its normal morning track.
	var previous := 1.
	for minute in range(150, 421):
		var weight := FOREST.moon_balance_weight(minute / 60., 1.)
		check(weight <= previous + .000001 and previous - weight < .01,
			"Moon tint stays continuous and never rises before sunrise at minute %d" % minute)
		previous = weight
	var samples := {
		2.5: 1., 3.25: .81, 4.: .62, 4.5: .62, 5.: .62, 5.8: .31, 6.6: 0.,
		7.: 0., 12.: 0., 16.5: 0., 19.5: 0., 20.75: 0., 21.375: .5, 0.: 1., 22.: 1.,
	}
	for cloud: float in [0., .75]:
		showcase.set_weather(cloud, 0.)
		for hour: float in samples:
			showcase.set_hour(hour)
			control.value = 0.
			var original := env.ambient_light_color
			var powers := [env.ambient_light_energy, sun.light_energy, showcase._player_light.light_energy]
			control.value = 1.
			var target := FOREST.moon_light_color(original, FOREST.moon_sky_rgb, samples[hour])
			check(env.ambient_light_color.is_equal_approx(target), "Moonlit sky at %s, clouds %s" % [hour, cloud])
			check(powers == [env.ambient_light_energy, sun.light_energy, showcase._player_light.light_energy],
				"Sky tint preserves source power at %s" % hour)
	control.drag_started.emit()
	control.value = 0.
	control.drag_ended.emit(true)
	var before := env.ambient_light_color
	showcase._settings._undo_last()
	check(control.value == 1. and env.ambient_light_color.r > before.r and env.ambient_light_color.g < before.g,
		"Undo restores the night palette in the viewport")
	var path := "user://test-moon-sky-%d.cfg" % OS.get_process_id()
	control.value = .5
	check(showcase.save_lighting_mix(path) == OK, "Save moonlit sky")
	control.value = 1.
	check(showcase.load_lighting_mix(path) == OK and control.value == .5, "Restore moonlit sky")
	var old := ConfigFile.new()
	if old.load(path) == OK:
		old.set_value("recipe", "version", 279)
		old.erase_section_key("strengths", "moon_sky_tint")
		check(old.save(path) == OK and showcase.load_lighting_mix(path) == OK and control.value == 0.,
			"Pre-v280 preset retains its original night colors")
	DirAccess.remove_absolute(path)
	control.value = 1.
	showcase.set_weather(0., 0.)


func run() -> void:
	check_twilight_ambient()
	check_evening_balance()
	check_dusk_key()
	check_twilight_profile()
	check(FOREST.has_method("tint_ambient"), "Biome resources can tint the existing ambient source")
	if FOREST.has_method("tint_ambient"):
		var base := Color(.68, .73, .81, .6)
		var at_peak: Color = FOREST.call("tint_ambient", 7., base)
		check_tint(base, at_peak, "Forest at 07:00")
		check_tint(base, FOREST.call("tint_ambient", 9., base), "Forest at 09:00", true)
		check(is_equal_approx(at_peak.a, base.a), "Ambient tint preserves alpha")
		var legacy := FOREST.duplicate()
		legacy.set("ambient_tint_negative_ratio", Vector3.ZERO)
		var legacy_rgb := linear_rgb(legacy.call("tint_ambient", 9., base))
		var forest_rgb := linear_rgb(FOREST.call("tint_ambient", 9., base))
		check(forest_rgb.x / forest_rgb.y > legacy_rgb.x / legacy_rgb.y * 1.10,
			"Forest raises red relative to green during the late morning")
		check(absf(log((forest_rgb.z / forest_rgb.y) / (legacy_rgb.z / legacy_rgb.y)) / log(2.)) < .02,
			"The late-morning correction preserves the approved blue-to-green ratio")
		check(legacy.call("tint_ambient", 7., base) == at_peak,
			"The negative curve endpoint keeps the existing dawn color")
		check_tint(base, FOREST.tint_ambient(19. + 5. / 60., base), "Forest during sunset", true)
		for hour in [0., 5.1, 10., 12., 16.5, 18.5, 19.5, 22.]:
			check(FOREST.call("tint_ambient", hour, base) == base, "Forest outside the tint windows is exact at %s" % hour)
		check(FOREST.call("tint_ambient", 7., base, 0.) == base, "A disabled strength is exact")
		check(MEADOW.call("tint_ambient", 7., base) == base, "An unconfigured biome is exact")
	var world = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	var showcase = world.showcase
	if showcase.forest_active() and showcase.atmosphere_review == "combined":
		var env: Environment = world.get_node("WorldEnvironment").environment
		var sun: DirectionalLight3D = world.get_node("Sun")
		# The scene starts at noon, when the captured night sky is not being rendered.
		# Jump directly to dawn without touching another slider first.
		showcase.set_hour(5.25)
		var sky_control := showcase._lighting_sliders.get(&"moon_sky_tint") as HSlider
		if sky_control != null:
			check(sky_control.editable, "Moon tint is editable on the first jump from noon")
			showcase.set_moonlight_enabled(false)
			check(not sky_control.editable, "Moon tint follows the moonlight switch")
			showcase.set_moonlight_enabled(true)
			check(sky_control.editable, "Re-enabling moonlight unlocks the tint immediately")
			showcase.set_captured_sky_response(false)
			check(not sky_control.editable, "Moon tint requires a captured sky")
			showcase.set_captured_sky_response(true)
			showcase.set_atmosphere_review("lighting")
			check(not sky_control.editable, "Moon tint stays out of lighting isolation")
			showcase.set_atmosphere_review("combined")
			check(sky_control.editable, "Combined mode restores the control")
		check_surface_key(showcase, sun)
		check_moon_sky(showcase, env, sun)
		showcase.set_hour(19.5)
		var falloff := showcase._lighting_sliders.get(&"twilight_ambient") as HSlider
		check(falloff != null and falloff.editable and falloff.value == 1., "Forest enables the twilight slider")
		if falloff != null:
			var colored := env.ambient_light_color
			var lamps := [sun.light_energy, sun.rotation, showcase._player_light.light_energy]
			falloff.drag_started.emit()
			falloff.value = 0.
			falloff.drag_ended.emit(true)
			check(env.ambient_light_color.g > colored.g and lamps == [sun.light_energy, sun.rotation, showcase._player_light.light_energy],
				"Twilight reduces sky fill and preserves the sun and lamp")
			showcase._settings._undo_last()
			check(falloff.value == 1. and env.ambient_light_color == colored, "Undo restores the twilight sky")
		var slider := showcase._lighting_sliders.get(CONTROL) as HSlider
		var evening := showcase._lighting_sliders.get(&"evening_balance") as HSlider
		check(evening != null and evening.editable and evening.value == 1., "Forest enables evening balance")
		if evening != null:
			showcase.set_hour(20.)
			evening.value = 0.
			var base := [sun.light_energy, env.ambient_light_energy]
			var sky := env.ambient_light_color
			var pose := [sun.rotation, showcase._player_light.light_energy]
			evening.value = 1.
			check(sun.light_energy < base[0] and is_equal_approx(env.ambient_light_energy, base[1] * .61),
				"Live evening balance lowers the residual key and sky")
			check(pose == [sun.rotation, showcase._player_light.light_energy], "Moon direction and lamp stay fixed")
			check(env.ambient_light_color == FOREST.evening_sky_color(20., sky, 1.) and env.ambient_light_color.g < sky.g,
				"Forest reduces green sky fill when the lamp comes on")
			showcase.set_lighting_scale(&"sun", 0.)
			var moon := sun.light_energy
			evening.value = 0.
			check(moon > 0. and moon == sun.light_energy, "Isolated moonlight is unchanged")
			showcase.set_lighting_scale(&"sun", 1.)
			evening.value = 1.
		check(slider != null and slider.value == 1., "WorldMap has a default-on live slider")
		if slider != null:
			for hour: float in [7., 9., 19. + 5. / 60.]:
				for cloud: float in [0., 1.]:
					showcase.set_weather(cloud, 0.)
					showcase.set_hour(hour)
					slider.value = 0.
					var base := env.ambient_light_color
					var energy := env.ambient_light_energy
					var key := [sun.light_color, sun.light_energy, sun.rotation]
					slider.value = 1.
					check_tint(base, env.ambient_light_color, "Live Forest at %s, cloud %s" % [hour, cloud], hour > 7.)
					check(env.ambient_light_energy == energy and key == [sun.light_color, sun.light_energy, sun.rotation],
						"Live tint preserves source strength and direct key")
			for hour: float in [12., 16.5, 18.5, 19.5, 22.]:
				showcase.set_hour(hour)
				slider.value = 0.
				var original := env.ambient_light_color
				slider.value = 1.
				check(env.ambient_light_color == original, "Live tint preserves the approved phase at %s" % hour)
			var path := "user://test-ambient-tint-%d.cfg" % OS.get_process_id()
			slider.value = .5
			check(showcase.save_lighting_mix(path) == OK, "Preset saves the live strength")
			slider.value = 1.
			check(showcase.load_lighting_mix(path) == OK and slider.value == .5, "Preset restores the saved strength")
			var old := ConfigFile.new()
			if old.load(path) == OK:
				old.set_value("recipe", "version", 205)
				old.erase_section_key("strengths", String(CONTROL))
				check(old.save(path) == OK and showcase.load_lighting_mix(path) == OK and slider.value == 0.,
					"Old presets retain their previous sky palette")
			DirAccess.remove_absolute(path)
	world.free()
	await process_frame
	var meadow = MEADOW_SCENE.instantiate()
	var custom = meadow.biome_graphics.duplicate()
	# Woodland also tints the sky at 20:00. Isolate evening transmission here
	# so the reference color does not already include the next transform.
	custom.moon_balance_by_hour = null
	custom.twilight_sky_hours = FOREST.twilight_sky_hours
	custom.twilight_sky_ratio = Vector3(1.42, 1., 1.9)
	custom.twilight_ambient_hours = Vector3(18.75, 19.5, 20.)
	custom.twilight_ambient_transmission = Vector3(.8, .7, .9)
	custom.dusk_key_fade_hours = Vector2(18., 19.5)
	custom.dusk_shadow_handoff_hours = Vector3(18., 18.75, 18.85)
	custom.dusk_key_departure_shape = .18
	custom.evening_balance_hours = Vector4(19.5, 20., 20.3, 21.)
	custom.evening_balance_reduction = Vector2(.13, .09)
	custom.evening_sky_transmission = Vector3(1., .69, .85)
	meadow.biome_graphics = custom
	root.add_child(meadow)
	current_scene = meadow
	await process_frame
	if FOREST.has_method("tint_ambient"):
		var env: Environment = meadow.get_node("WorldEnvironment").environment
		var twilight := meadow.showcase._settings._widgets.get("twilight_sky_chroma") as HSlider
		var fade := meadow.showcase._settings._widgets.get("dusk_key_fade") as HSlider
		var evening := meadow.showcase._settings._widgets.get("evening_balance") as HSlider
		check(evening != null and evening.editable and evening.value == 1., "Map offers its own moonrise settings")
		if evening != null:
			meadow.showcase.set_hour(20.)
			evening.value = 0.
			var sun: DirectionalLight3D = meadow.get_node("Sun")
			var original_key := sun.light_energy
			var original_sky := env.ambient_light_energy
			var original_color := env.ambient_light_color
			evening.value = .5
			check(is_equal_approx(sun.light_energy, original_key * .935)
				and is_equal_approx(env.ambient_light_energy, original_sky * .955), "Portable reductions at half strength")
			var path := "user://test-evening-%d.cfg" % OS.get_process_id()
			check(meadow.showcase.save_lighting_mix(path) == OK, "Save moonrise setting")
			evening.value = 1.
			check(meadow.showcase.load_lighting_mix(path) == OK and evening.value == .5, "Reload moonrise setting")
			check(env.ambient_light_color == custom.evening_sky_color(20., original_color, .5),
				"Loading the slider restores this biome's sky color")
			var old := ConfigFile.new()
			if old.load(path) == OK:
				old.set_value("recipe", "version", 263)
				old.erase_section_key("strengths", "evening_balance")
				check(old.save(path) == OK and meadow.showcase.load_lighting_mix(path) == OK
					and evening.value == 0. and sun.light_energy == original_key and env.ambient_light_energy == original_sky
					and env.ambient_light_color == original_color,
					"Older recipes keep the previous beam and sky")
			DirAccess.remove_absolute(path)
		check(fade != null and fade.editable and fade.value == 1., "Portable dusk slider follows the configured biome")
		if fade != null:
			meadow.showcase.set_hour(18.8)
			var sun: DirectionalLight3D = meadow.get_node("Sun")
			var before := sun.light_energy
			var sky := [sun.rotation, env.ambient_light_color, env.ambient_light_energy]
			var path := "user://test-dusk-key-%d.cfg" % OS.get_process_id()
			check(meadow.showcase.save_lighting_mix(path) == OK, "Dusk strength saves in a preset")
			fade.value = 0.
			check(before > 0. and is_equal_approx(before, sun.light_energy * .82)
				and sky == [sun.rotation, env.ambient_light_color, env.ambient_light_energy],
				"Portable dusk changes only key strength without turning the sun")
			check(meadow.showcase.load_lighting_mix(path) == OK and fade.value == 1. and sun.light_energy == before,
				"Loading restores the dusk slider and sun immediately")
			DirAccess.remove_absolute(path)
		check(twilight != null and twilight.editable and twilight.value == .5, "New map offers a 50% twilight comparison")
		if twilight != null:
			meadow.showcase.set_hour(19.)
			var colored := env.ambient_light_color
			var path := "user://test-twilight-%d.cfg" % OS.get_process_id()
			check(meadow.showcase.save_lighting_mix(path) == OK, "Twilight saves in the map recipe")
			twilight.value = 0.
			check(colored != env.ambient_light_color, "Portable twilight slider changes the live sky")
			check(meadow.showcase.load_lighting_mix(path) == OK and twilight.value == .5 and env.ambient_light_color == colored,
				"Loading restores the sky color immediately")
			DirAccess.remove_absolute(path)
		var fill := meadow.showcase._settings._widgets.get("twilight_ambient") as HSlider
		check(fill != null and fill.editable, "Portable profile enables twilight transmission")
		if fill != null:
			meadow.showcase.set_hour(19.5)
			fill.value = .5
			var colored := env.ambient_light_color
			var path := "user://test-twilight-fill-%d.cfg" % OS.get_process_id()
			check(meadow.showcase.save_lighting_mix(path) == OK, "Save twilight fill")
			fill.value = 0.
			check(env.ambient_light_color.g > colored.g, "Portable map responds to live strength")
			check(meadow.showcase.load_lighting_mix(path) == OK and fill.value == .5 and env.ambient_light_color == colored,
				"Reload restores the twilight color")
			DirAccess.remove_absolute(path)
		meadow.biome_controller.set_profile(MEADOW)
		check(fill != null and not fill.editable, "Unconfigured biome disables the twilight fill slider")
		check(twilight != null and not twilight.editable, "An unconfigured biome disables the control")
		check(fade != null and not fade.editable, "A biome without a fade disables the dusk slider")
		check(evening != null and not evening.editable, "Map switching disables unused evening control")
		meadow.showcase.set_hour(7.)
		var original := env.ambient_light_color
		var profile := MEADOW.duplicate()
		profile.set("ambient_tint_by_hour", FOREST.get("ambient_tint_by_hour"))
		profile.set("ambient_tint_ratio", FOREST.get("ambient_tint_ratio"))
		meadow.biome_controller.set_profile(profile)
		check_tint(original, env.ambient_light_color, "Portable Meadow route with a custom preset")
		meadow.biome_controller.set_profile(MEADOW)
		meadow.showcase.set_hour(9.)
		original = env.ambient_light_color
		meadow.biome_controller.set_profile(profile)
		check_tint(original, env.ambient_light_color, "Portable Meadow route at 09:00", true)
		meadow.biome_controller.set_profile(MEADOW)
		meadow.showcase.set_hour(19. + 5. / 60.)
		original = env.ambient_light_color
		profile.ambient_tint_negative_ratio = FOREST.ambient_tint_negative_ratio
		meadow.biome_controller.set_profile(profile)
		check_tint(original, env.ambient_light_color, "Portable Meadow route during sunset", true)
	meadow.free()
	await process_frame
	print("AMBIENT_TINT checks=", checks, " failures=", JSON.stringify(failures))
	quit(0 if failures.is_empty() else 1)
