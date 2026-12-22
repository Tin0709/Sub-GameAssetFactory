extends SceneTree
## Uses the imported Meadow review map. Synthetic floors are outside the
## terrain so these probes cannot alter the source map or spawn.
const Map = preload("res://scenes/maps/m2_v1/MeadowBiomeReview.tscn")
const Region = preload("res://scripts/roof_reveal_region.gd")
const Meadow = preload("res://assets/graphics/biomes/meadow.tres")
const Woodland = preload("res://assets/graphics/biomes/humid_woodland.tres")
const Graphics = preload("res://scripts/biome_graphics.gd")
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures.append(label)


func run() -> void:
	var sky := Vector3(.1, .17, .29)
	var night := Meadow.interior_actor_return(22., sky, 1.)
	check(night.z > night.x and night.x > 0., "retain sky colour")
	check(Meadow.interior_actor_return(0., sky, 1.) == Meadow.interior_actor_return(24., sky, 1.), "midnight")
	check(Meadow.interior_actor_return(22., Vector3.ZERO, 1.) == Vector3.ZERO, "no sky")
	check(Meadow.interior_actor_return(22., Vector3.INF, 1.) == Vector3.ZERO, "invalid sky")
	check(Woodland.interior_actor_return(22., sky, 1.) == Vector3.ZERO, "preserve lamp biome")
	for hour in [0., 5.5, 9.75, 12., 14.25, 18.75, 19.5, 24.]:
		check(Woodland.interior_actor_return(hour, sky, 1.).is_zero_approx(), "daylight off %s" % hour)
	for hour in [7., 16.5]:
		var day := Woodland.interior_actor_return(hour, sky, 1.)
		check(day.z > day.x and day.x > 0. and day.z <= .073, "daylight %s" % hour)
		check(Woodland.interior_actor_return(hour, sky, 0.) == Vector3.ZERO, "daylight slider %s" % hour)
	var prev := Meadow.interior_actor_return(0., sky, 1.)
	var peak := 0.
	var previous_day := Woodland.interior_actor_return(0., sky, 1.)
	for minute in range(1, 1441):
		var value := Meadow.interior_actor_return(minute / 60., sky, 1.)
		peak = maxf(peak, prev.distance_to(value))
		prev = value
		var day := Woodland.interior_actor_return(minute / 60., sky, 1.)
		peak = maxf(peak, previous_day.distance_to(day))
		previous_day = day
	check(peak < .005, "curve continuity")
	var room := Region.new()
	room.interior = AABB(Vector3(700, 0, 800), Vector3(4, 3, 4))
	room.cover = AABB(Vector3(699, 3, 799), Vector3(6, 5, 6))
	room.reveal_whole_section = true
	check(not room.reflects_interior(), "isolated roof")
	room.exterior_wall_width = 1.
	room.interior_reflectance = Color.BLACK
	check(not room.reflects_interior(), "disable per room")
	room.interior_reflectance = Color(1., .8, .6)
	if DisplayServer.get_name() != "headless":
		await exercise(room)
	print("INTERIOR_RETURN checks=", checks, " failures=", failures)
	quit(int(not failures.is_empty()))


func exercise(room: Region) -> void:
	var w = Map.instantiate()
	w.biome_graphics = Meadow
	room.building_id = 1
	var upstairs := room.duplicate() as Region
	upstairs.building_id = 1
	upstairs.interior_sky_cover = .35
	upstairs.interior.position.y = 4.
	upstairs.cover.position.y = 7.
	upstairs.interior_reflectance = Color(.6, .8, 1.)
	w.roof_reveal_regions.assign([room, upstairs])
	root.add_child(w)
	current_scene = w
	for i in 16:
		await RenderingServer.frame_post_draw
	var g = w.geometry
	var c = w.biome_controller
	var s = w.showcase
	c._cycle = false
	c.set_profile(Meadow)
	var foot := room.interior.get_center() - Vector3.UP * 1.5
	var eye := foot + Vector3(12, 15, 16)
	var outside := foot - Vector3.RIGHT * 4.
	s.set_hour(22.)
	for q in [Graphics.Quality.FULL, Graphics.Quality.BALANCED, Graphics.Quality.ESSENTIAL]:
		c.set_quality(q)
		g.update_cutaway(outside, eye, false)
		check(w.look._night_return == Vector3.ZERO, "yard %d" % q)
		g.update_cutaway(foot, eye, true, 1., room.exterior_fade_seconds * .5)
		var half: Vector3 = w.look._night_return
		check(is_equal_approx(g.interior_sky_cover, .5), "half cover %d" % q)
		check(half.x > half.z and half.z > 0., "floor colour %d" % q)
		g.update_cutaway(foot, eye)
		var full: Vector3 = w.look._night_return
		check(g.interior_sky_cover == 1., "room cover %d" % q)
		check(full.is_equal_approx(half * 2.), "entry %d" % q)
		g.update_cutaway(foot + Vector3.UP * 4., eye)
		var loft: Vector3 = w.look._night_return
		check(is_equal_approx(g.interior_sky_cover, .35), "loft cover %d" % q)
		check(loft.z > loft.x and loft.y == full.y, "floor change %d" % q)
		g.update_cutaway(foot, eye)
		check(c._actor_ground_slider.editable, "actor slider %d" % q)
		c._actor_ground_slider.value = 0.
		check(w.look._night_return == Vector3.ZERO, "disable %d" % q)
		c._actor_ground_slider.value = 1.
		check(w.look._night_return == full, "restore %d" % q)
		for h in [7., 12., 16.5, 19.5, 22.]:
			s.set_hour(h)
			check((w.look._night_return != Vector3.ZERO) == (h > 16.5), "hour %s quality %d" % [h, q])
		g.update_cutaway(outside, eye, false)
		check(w.look._night_return == Vector3.ZERO, "exit %d" % q)
		check(g.interior_sky_cover == 0., "exit sky %d" % q)
	c.set_quality(Graphics.Quality.FULL)
	g.update_cutaway(foot, eye)
	c.set_profile(Woodland)
	check(w.look._night_return == Vector3.ZERO, "release on biome switch")
	for h in [7., 12., 16.5, 19.5, 22.]:
		s.set_hour(h)
		check((w.look._night_return != Vector3.ZERO) == (h == 7. or h == 16.5), "woodland hour %s" % h)
	# Dark surfaces can absorb reflected light without opening the sky.
	room.interior_reflectance = Color.BLACK
	s.set_hour(7.)
	g.update_cutaway(outside, eye, false)
	g.update_cutaway(foot, eye)
	check(g.interior_reflection == Vector3.ZERO, "absorbing floor")
	check(g.interior_sky_cover == 1., "opaque roof over absorbing floor")
	room.interior_sky_cover = 0.
	g.update_cutaway(outside, eye, false)
	g.update_cutaway(foot, eye)
	check(g.interior_sky_cover == 0., "open roof over absorbing floor")
	room.interior_reflectance = Color(1., .8, .6)
	room.interior_sky_cover = 1.
	g.update_cutaway(outside, eye, false)
	g.update_cutaway(foot, eye)
	s.set_hour(22.)
	c.set_profile(Meadow)
	check(w.look._night_return != Vector3.ZERO, "restore in place")
	w.set_review_view("overview")
	check(w.look._night_return == Vector3.ZERO, "no overview fill")
	w.free()
