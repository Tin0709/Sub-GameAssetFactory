extends "res://tests/test_evergreen_sections.gd"
## Mobile renderer at 60 Hz, with the private Oakwood survey (yards.evy).
const Yard := preload("res://scenes/dev/evergreen/evergreen_yard.gd")


func _marker_pixels() -> int:
	var marker := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(.70,.86,.70)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.MAGENTA
	marker.mesh = box
	marker.material_override = mat
	lab.add_child(marker)
	marker.global_position = lab.player.global_position + Vector3.UP * 1.45
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	# The camera projects into logical viewport units. The frame readback
	# uses render pixels and excludes the window letterbox bars.
	var projected: Vector2 = lab.camera.unproject_position(marker.global_position)
	var viewport_rect := root.get_visible_rect()
	var center := Vector2i((projected - viewport_rect.position) / viewport_rect.size * Vector2(img.get_size()))
	marker.queue_free()
	var count := 0
	var sample := Rect2i(center - Vector2i(48, 48), Vector2i(96, 96)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y in range(sample.position.y, sample.end.y):
		for x in range(sample.position.x, sample.end.x):
			var c := img.get_pixel(x,y)
			if c.r > .72 and c.b > .72 and c.g < .35:
				count += 1
	return count


func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(50)
	var v = lab.map_view
	var map: Texture2D = v._materials[0].get_shader_parameter("yard_levels")
	if not map or not v.tidy_rooms or not v.trees.enabled:
		push_error("Missing Oakwood survey or wrong defaults")
		quit(1)
		return
	var field: Vector4 = v._materials[0].get_shader_parameter("yard_field")
	var atlas := map.get_image()
	var rejected := []
	Yard.new().read_survey(v._root.path_join("roofs.evr"),v._district,v,v._materials,
			v._materials[0].get_shader_parameter("atlas"),rejected)
	_check(rejected.is_empty(), "Accepted unrelated data")
	var houses := 0
	var columns := 0
	var covered := 0
	var doors := 0
	var seen := {}
	var matches := true
	for part in v.facade.buildings:
		if not part is Yard:
			continue
		houses += 1
		var at := Vector2i(part._shell.position.x-field.x,part._shell.position.z-field.y)
		for z in part._depth:
			for x in part._width:
				var uv := at + Vector2i(x,z)
				var px := atlas.get_pixelv(uv)
				var i: int = 2*(z * part._width + x)
				var low := roundi(px.r*255.)
				var high := roundi(px.g*255.)
				if low != part.levels[i] or high != part.levels[i+1]:
					matches = false
				if high == 0:
					continue
				if seen.has(uv) or (low & 63) >= (high & 127):
					matches = false
				seen[uv] = true
				columns += 1
				covered += int(high >= 128)
				doors += int((low & 64) != 0)
	print("Oakwood survey ", houses, " columns ",columns," covered ",covered," door cells ",doors)
	_check(matches and houses == 60 and columns == 39524 and covered == 32528 and doors > 0,
			"Survey disagrees with GPU map")
	await _settle(Vector3(1454,10,4))
	_check(v.facade._count == 1 and atlas.get_pixel(1446-int(field.x),12-int(field.y)).g == 0.,
			"Detached shed included")
	await _settle(Vector3(1570,10,372))
	_check(v.facade._count == 0,"Near miss hid a house")
	await _key(KEY_M)
	await _key(KEY_Z)
	await _ticks(55)
	var player = lab.player
	_check(player.position.distance_to(Vector3(1499.5,10.,6.5)) < .2 and v.facade._count == 1 and
			v.trees.fades.size() == 1 and v.indoor_weight() == 0., "Yard stop lacks simultaneous hits")
	lab.camera.size = 26.
	await _ticks(8)
	var render := DisplayServer.get_name() != "headless"
	var after: Image
	if render:
		await RenderingServer.frame_post_draw
		after = root.get_texture().get_image()
	v.tidy_rooms = false
	await _ticks(38)
	_check(v.facade._count == 0 and v.trees.fades.size() == 1, "Stale yard or tree lost")
	if render:
		await RenderingServer.frame_post_draw
		var before := root.get_texture().get_image()
		var changes := 0
		for y in range(0,before.get_height(),4):
			for x in range(0,before.get_width(),4):
				if absf(x / float(before.get_width()) - .5) < .18:
					continue
				if absf(before.get_pixel(x,y).get_luminance() - after.get_pixel(x,y).get_luminance()) > .05:
					changes += 1
		print("Off-centre differences ", changes)
		_check(changes > 1000,"Only changed near actor")
	v.tidy_rooms = true
	await _settle(Vector3(1432,11,79))
	lab.camera.size = 12.
	_check(v.doors._nearby and v.facade.weight == 1., "Door not in reach")
	# A creature behind the closed leaf and its batched bar must stay
	# hidden, even if the AI still remembers the player as visible.
	lab._spawn_zombie()
	await _ticks(7)
	var mobs = lab.get_node("Zombies")
	if mobs.get_child_count() != 1:
		push_error("Missing test zombie")
		quit(1)
		return
	var mob = mobs.get_child(0)
	mob.process_mode = Node.PROCESS_MODE_DISABLED
	mob.position = Vector3(1433.5,10.5,78.5)
	await _ticks(3)
	_check(not mob.screened, "Outdoor zombie hidden with the house")
	mob.position = Vector3(1432.5,11.06294,82.28)
	mob._target_visible = true
	var bars = mobs.health_bars
	var slot: int = mob._feedback.bar_slot
	var shadow: int = mob._mesh.cast_shadow
	await _ticks(5)
	bars.set_bar_health(slot, .5, .8)
	_check(mob.screened and mob._mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			and bars._fills[slot].b == 1. and mob._target_visible, "Leak through shut door")
	v.doors.request()
	await _ticks(25)
	print("Screen test ",mob.screened," shadow ",mob._mesh.cast_shadow," expected ",shadow," bar ",bars._fills[slot])
	_check(not mob.screened and mob._mesh.cast_shadow == shadow and bars._fills[slot].is_equal_approx(
			Color(.5,.8,0.,1.)), "Open door did not restore occupant and bar")
	mob.queue_free()
	await _ticks(3)
	player.scripted_input = true
	player.requested_run = true
	var synced := true
	var transition := 0
	for j in 151:
		player.requested_direction = Vector2.DOWN if j < 44 else (Vector2.ZERO if j < 77 else (
				Vector2.UP if j < 121 else Vector2.ZERO))
		await physics_frame
		var indoor: float = v.indoor_weight()
		if indoor > .001 and indoor < .999:
			transition += 1
			if absf(indoor + v.facade.weight - 1.) > .01:
				synced = false
		if j == 24 and render:
			var pixels := await _marker_pixels()
			print("Torso pixels ", pixels)
			_check(pixels > 100, "Player covered by threshold")
		if j == 72:
			_check(player.position.z > 82. and indoor == 1. and v.facade.weight == 0.,
					"Failed to enter living room")
	_check(synced and transition > 30, "Door fades out of step")
	_check(player.position.z < 78. and v.indoor_weight() == 0. and v.facade.weight == 1.,
			"Failed to exit living room")
	print("EVERGREEN_YARDS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
