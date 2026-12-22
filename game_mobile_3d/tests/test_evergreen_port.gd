extends "res://tests/test_evergreen_sections.gd"
## Requires the private Evergreen archive, including docks.evr.
## Run with the Mobile renderer, fixed 60 Hz. Also works headlessly.

func _run() -> void:
	lab = load("res://scenes/dev/evergreen/EvergreenLab.tscn").instantiate()
	root.add_child(lab)
	current_scene = lab
	await _ticks(45)
	var v = lab.map_view
	if v._port.size() != 105 or not v.tidy_rooms or v._section_columns == null:
		push_error("Missing EVR4 port atlas")
		quit(1)
		return
	var unchanged: Array[Plan.Region] = []
	var rejected: Array[Plan.Region] = []
	_check(Plan.new().load_halls(v._root.path_join("halls.evr"), v._district,
			v._section_columns, unchanged, rejected, true) == v._section_columns and
			unchanged.is_empty() and rejected.is_empty(), "EVR3 accepted as profiled archive")
	var atlas: Image = v._section_columns.get_image()
	var field: Vector4 = v._materials[0].get_shader_parameter("port_field")
	var rows: Vector2i = v._materials[0].get_shader_parameter("field_rows")
	var counts := [0,0,0,0,0,0]
	var used := {}
	var matches := true
	var interiors := 0
	for room in v._port:
		counts[room.profile] += 1
		var indoor: bool = room.profile < Plan.Profile.CANOPY
		_check((room in v._openings.roof_regions) == indoor, "Wrong contact group")
		for z in int(room.cover.size.z):
			for x in int(room.cover.size.x):
				var uv: Vector2i = room._offset + Vector2i(x,z)
				var mask := roundi(atlas.get_pixelv(uv).r * 255.)
				var p: Vector3 = room.cover.position + Vector3(x+.5,0,z+.5)
				p.y = 10.01
				if used.has(uv) or mask == 0 or (mask >= 128) != room.contains_feet(p):
					matches = false
				used[uv] = true
				# The wide dock mask wraps into three vertical strips.
				var dx := floori(p.x - field.x)
				var dz := floori(p.z - field.y)
				var sheet := floori(float(dx) / atlas.get_width())
				var limits := atlas.get_pixel(dx % atlas.get_width(), rows.y + dz + sheet * int(field.w))
				var first := 10 if room.profile == Plan.Profile.FREESTANDING else 9 + (mask & 63)
				if roundi(limits.r * 255.) > first or roundi(limits.g * 255.) < room.cover.end.y:
					matches = false
		if not indoor:
			continue
		var at: Vector3 = room.cover.get_center().floor()
		at.y = 10.
		match room.profile:
			Plan.Profile.BOOTH:
				at.x -= 1.
				at.z = 1514.
			Plan.Profile.GABLE:
				at.x -= 1.
				at.z = room.cover.end.z - 7.
			Plan.Profile.FREIGHT:
				at.x -= 16.
				at.z = 1565.
		await _settle(at)
		_check(v._openings._roof == room and v.indoor_weight() == 1. and
				v._drawn_caps.size() == 1, "Wrong cut at " + str(at) + " landed " + str(lab.player.position))
		interiors += 1
	print("Port profiles ", counts, " atlas cells ", used.size(), " interiors ", interiors)
	_check(matches and counts == [0,12,2,2,1,88], "Invalid atlas or wrong footprint")
	await _settle(Vector3(1235,10,1560))
	var visible := []
	for part in v.facade.buildings:
		if part._surface and part._surface.visible:
			visible.append(part._shell.position.x)
	_check(visible == [1241.] and v._drawn_caps.is_empty() and v.indoor_weight() == 0.,
			"Wrong depot in alley " + str(visible))
	await _settle(Vector3(1435,10,1511))
	var gate := false
	for part in v.facade.buildings:
		if part._shell.position.x == 1410. and part._caps and part._caps.visible:
			gate = part.weight == 1.
	_check(gate and v.indoor_weight() == 0., "Gate lane entered cabin")
	for code: Key in [KEY_T,KEY_C]:
		await _key(KEY_M)
		await _key(code)
		var stop: int = v.SHORTCUTS.find(String.chr(code))
		_check(not paused and stop >= 0 and lab.player.position.distance_to(v.LANDINGS[stop]) < 2., "Port shortcut")
		await _ticks(45)
	await _settle(Vector3(1136,10,1621))
	_check(v.facade.weight == 1. and v.indoor_weight() == 0., "No cargo fade")
	var space: PhysicsDirectSpaceState3D = lab.player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(1136.5,11.25,1621.5),Vector3(1142,11.25,1621.5),1)
	var hit := space.intersect_ray(ray)
	var render := DisplayServer.get_name() != "headless"
	var after: Image
	if render:
		await RenderingServer.frame_post_draw
		after = root.get_texture().get_image()
	v.tidy_rooms = false
	await _ticks(38)
	_check(v.facade._count == 0 and v._materials[0].get_shader_parameter("roof_columns") == v._original_columns,
			"Stale port on original view")
	for part in v.facade.buildings:
		_check(not part._caps or not part._caps.visible, "Stale cover surface")
	var control := space.intersect_ray(ray)
	_check(not hit.is_empty() and not control.is_empty() and hit.position.is_equal_approx(control.position),
			"Physics changed in cargo aisle")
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
		_check(changes > 1000, "Only changed near actor")
	v.tidy_rooms = true
	await _settle(Vector3(1276,10,611))
	_check(v.facade.market.weight == 1. and v.facade._count == 1, "Market not restored")
	await _settle(Vector3(1573,10,19))
	_check(v.facade._count == 0, "Lingering port parts")
	print("EVERGREEN_PORT ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
