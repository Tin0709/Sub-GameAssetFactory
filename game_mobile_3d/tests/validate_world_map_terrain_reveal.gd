extends SceneTree

const GATE_CASES := [
	[Vector2(42.5, 33.5), 0.0],
	[Vector2(44.5, -10.5), 0.0],
	[Vector2(44.5, 34.5), 1.0],
	[Vector2(45.5, -16.5), 1.0],
	[Vector2(-7.5, 45.5), 1.0],
	[Vector2(-21.5, 13.5), 0.0],
]

func _initialize() -> void:
	call_deferred("run")

class CoverMap extends Node3D:
	var geometry := preload("res://scripts/world_map_geometry.gd").new()

func check_overhang(failures: Array[String]) -> void:
	var layout := CoverMap.new()
	root.add_child(layout)
	var grid := layout.geometry
	layout.add_child(grid)
	var view := Camera3D.new()
	layout.add_child(view)
	view.projection = Camera3D.PROJECTION_ORTHOGONAL
	var feet := Vector3(.5, 0., .5)
	view.position = feet + Vector3(0., 10., 10.)
	view.look_at(feet)
	# The half slab covers the eyes but the three shoulder rays pass below.
	grid._occupied_halves[Vector3i(0, 6, 1)] = true
	grid._terrain_ceiling = 7.
	var roof_top := Vector3(.5, 3.5, 1.5)
	if grid.terrain_blocks_segment(roof_top, roof_top + Vector3.UP) \
			or not grid.terrain_blocks_segment(roof_top, roof_top - Vector3.UP) \
			or not grid.terrain_blocks_segment(roof_top - Vector3.UP, roof_top + Vector3.UP):
		failures.append("Top slab lost an intersection or blocked the sky above it")
	if grid.cutaway_visibility(feet, view) != 1.:
		failures.append("Overhang hides eyes while shoulders remain clear")
	var approach := feet + Vector3.BACK * .65
	if grid.cutaway_visibility(approach, view) != 0. \
			or grid.cutaway_visibility(approach, view, Vector3.FORWARD * .65) != 1. \
			or grid.cutaway_visibility(approach, view, Vector3.BACK * .65) != 0.:
		failures.append("Only motion towards the slab should anticipate occlusion")
	if grid.cutaway_visibility(feet, view, Vector3.BACK * .65) != 1.:
		failures.append("Movement towards the exit obscured the current face")
	grid._occupied_halves.clear()
	if grid.cutaway_visibility(feet, view) != 0.:
		failures.append("Empty passage remained faded")

	# A high ledge across the legs, below the eye and shoulder rays.
	grid._occupied_halves[Vector3i(0, 4, 2)] = true
	if grid.cutaway_visibility(feet, view) != 0.:
		failures.append("Extra leg ray ran outside authored rooms")
	var arbor := preload("res://scripts/roof_reveal_region.gd").new()
	arbor.interior = AABB(Vector3.ZERO, Vector3(3., 3., 3.))
	arbor.cover = AABB(Vector3(0., 3., 0.), Vector3(3., 2., 3.))
	grid.roof_regions.append(arbor)
	if grid.cutaway_visibility(feet, view) != 1.:
		failures.append("Sill under a leaf roof hides the lower body")
	# The same sill, now just inside the door with the player outside.
	arbor.interior.position.z = 2.
	arbor.cover.position.z = 2.
	arbor.reveal_whole_section = true
	arbor.exterior_wall_width = 1.
	if grid.cutaway_visibility(feet, view) != 1. or grid._roof_at(feet) != null:
		failures.append("Jamb must clear the legs without opening the entire house")
	arbor.exterior_sightline = 0.
	if grid.cutaway_visibility(feet, view) != 0.:
		failures.append("Disabled exterior opening cleared a jamb")
	arbor.exterior_sightline = 1.
	arbor.interior.position.z = 3.
	arbor.cover.position.z = 3.
	if grid.cutaway_visibility(feet, view) != 0.:
		failures.append("House opened an unrelated ledge in the street")
	# A blade projects onto the jamb one column away from the body.
	grid._occupied_halves.clear()
	grid._occupied_halves[Vector3i(1, 4, 2)] = true
	var tip := Vector3(1.5, .75, .5)
	if grid.cutaway_visibility(feet, view, Vector3.ZERO, tip) != 0.:
		failures.append("Gear probe escaped the declared shell")
	arbor.interior.position.z = 2.
	arbor.cover.position.z = 2.
	if grid.cutaway_visibility(feet, view) != 0. or grid.cutaway_visibility(feet, view, Vector3.ZERO, tip) != 1.:
		failures.append("Jamb should fade only while obstructing held gear")
	var clear_tip := tip + Vector3.RIGHT
	if grid.cutaway_visibility(feet, view, Vector3.ZERO, clear_tip) != 0. \
			or grid.cutaway_visibility(feet, view, Vector3.ZERO, clear_tip, tip) != 1.:
		failures.append("Jamb reappeared across the middle of a blade with both ends clear")
	if grid.cutaway_visibility(feet, view, Vector3.ZERO, tip + Vector3.BACK * 2.) != 0.:
		failures.append("Gear probe faded a wall behind the blade")
	arbor.exterior_sightline = 0.
	if grid.cutaway_visibility(feet, view, Vector3.ZERO, tip) != 0.:
		failures.append("Gear probe ignored disabled exterior sightlines")
	grid._occupied_halves.clear()
	grid.roof_regions.clear()
	var bounce := preload("res://scripts/world_map_actor_ground_light.gd").new()
	bounce._world = layout
	bounce._face_sky = Vector4(0., 1., 0., .1)
	bounce._cover_strength = .8
	bounce._skin_materials.append(ShaderMaterial.new())
	for z in range(-2, 3):
		for x in range(-2, 3):
			grid._occupied_halves[Vector3i(x, 6, z)] = true
	bounce._update_face_cover(feet, 0.)
	if bounce._cover != 1.:
		failures.append("Roof leaked sky")
	bounce._update_face_cover(feet + Vector3.RIGHT * 2., 1. / 60.)
	if not (bounce._cover_target < bounce._cover and bounce._cover < 1.):
		failures.append("Sky coverage did not ease near the edge")
	bounce._update_face_cover(feet + Vector3.RIGHT * 10., 1. / 60.)
	if bounce._cover != 0.:
		failures.append("Old roof persisted after teleport")
	bounce.free()
	layout.free()

func check_cutaway_floor(failures: Array[String]) -> void:
	# A translated, half-height floor and a roof share a chunk. Move the
	# character across the floor height without leaving that chunk.
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	grid.position = Vector3(3., 1., -5.)
	grid.build({
		"offset": [-10, -4, 6],
		"palette": [
			{"category": "terrain", "kind": "stone_slab", "height": .5},
			{"category": "terrain", "kind": "stone_block", "height": 1.},
		],
		"cells": [[11, -1, -5, 0], [11, 2, -4, 1]],
	})
	if not grid.build_errors.is_empty() or grid._cutaway_chunks.size() != 1:
		failures.append("Cannot assemble slab and roof in one chunk")
		grid.free()
		return
	var item: Dictionary = grid._cutaway_chunks[0]
	var mesh: MeshInstance3D = item.visual
	for y: float in [-4.5, -5., -4.5]:
		var feet := grid.to_global(Vector3(1.5, y, 1.5))
		grid.update_cutaway(feet, feet + Vector3(0., 10., 10.))
		var floor_seen := false
		var roof_seen := false
		for surface in mesh.mesh.get_surface_count():
			var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var top := -INF
			for point in vertices:
				top = maxf(top, mesh.to_global(point).y)
			var faded := mesh.get_surface_override_material(surface) != null
			if faded != (top > feet.y + .03):
				failures.append("Incorrect pass for top %s at feet %s" % [top, feet.y])
			floor_seen = floor_seen or top < grid.global_position.y - 4.
			roof_seen = roof_seen or top > grid.global_position.y - 3.
		if not floor_seen or not roof_seen or not item.caster.visible:
			failures.append("Missing slab, roof or shadow during floor transition")
	grid.free()

func check_storeys(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	var layout := {
		"offset": [0, 0, 0],
		"palette": [{"category": "terrain", "kind": "stone_block", "height": 1.}],
		"cells": [[0,-1,0,0], [0,3,0,0], [0,7,0,0], [1,2,1,0], [1,3,1,0], [1,6,1,0], [1,7,1,0]]
	}
	grid.build(layout)
	var triangles := grid.terrain_triangles
	var collision := grid.terrain_chunks[0].get_node("WorldCollision").get_child(0) as CollisionShape3D
	var faces := collision.shape.get_faces() as PackedVector3Array
	for floor_y: float in [0., 4.]:
		var zone := preload("res://scripts/roof_reveal_region.gd").new()
		zone.interior = AABB(Vector3(0., floor_y, 0.), Vector3(2., 3., 2.))
		zone.cover = AABB(Vector3(0., floor_y + 3., 0.), Vector3(2., 5., 2.))
		grid.roof_regions.append(zone)
	grid.build(layout)
	collision = grid.terrain_chunks[0].get_node("WorldCollision").get_child(0)
	if grid.terrain_triangles != triangles or collision.shape.get_faces() != faces or grid.roof_caps.size() != 2:
		failures.append("Storey caps must preserve collision and exposed terrain")
	var first := Vector3(.5, .001, .5)
	var view := Vector3(12, 15, 16)
	for i in 21:
		grid.update_cutaway(first, first + view, true, 1., 1. / 60.)
		if not is_equal_approx(grid._roof_weight, (i + 1.) / 21.):
			failures.append("Storey transition out of step")
			break
	for at: Vector3 in [first, first + Vector3.UP * 4., first]:
		grid.update_cutaway(at, at + view)
		for region in grid.roof_caps:
			var cap: MeshInstance3D = grid.roof_caps[region]
			if cap.visible != region.contains_feet(at) or cap.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				failures.append("Wrong support cap or extra shadow")
		if not grid._cutaway_chunks[0].caster.visible:
			failures.append("Hidden roof lost its shadow")
	# Half-block steps can land or reverse inside the one-block floor slab.
	for hz: int in [30, 60, 120]:
		grid.update_cutaway(first, first + view)
		for y: float in [1., 2., 2.9, 3.1, 2.9, 3.1, 3.5, 4.1, 4.6, 4., 3.5, 2.9, 2.4]:
			var at := Vector3(.5, y, .5)
			grid.update_cutaway(at, at + view, true, 1., 1. / hz)
			if grid._roof == null or not is_equal_approx(grid._roof_min.w + grid._outgoing_min.w, 1.):
				failures.append("Shared ceiling closed on stairs at %.1f m, %d Hz" % [y, hz])
				break
			if grid._roof_max.w + 1.8 < y + .5 or (grid._outgoing_roof != null and grid._outgoing_max.w + 1.8 < y + .5):
				failures.append("Unprotected half-step while changing storeys")
			if y >= 3.1 and grid._roof != grid.roof_regions[1]:
				failures.append("Wrong stair landing at %.1f m" % y)
				break
		# Jump off a 2.5 m stair. The apex crosses both trigger boxes
		# but the body only changes rooms when it lands a metre higher.
		var launch := Vector3(.5, 2.5, .5)
		grid.update_cutaway(launch, launch + view)
		for y: float in [2.9, 3.4, 3.9, 4.2, 3.9, 3.6]:
			var body := Vector3(.5, y, .5)
			grid.update_cutaway(body, body + view, true, 1., 1. / hz, true)
			if grid._roof != grid.roof_regions[0] or grid._roof_weight != 1.:
				failures.append("Jump apex advanced the storey at %d Hz" % hz)
		var step := Vector3(.5, 3.5, .5)
		grid.update_cutaway(step, step + view, true, 1., 1. / hz)
		if grid._roof != grid.roof_regions[1] or not is_equal_approx(grid._roof_weight + grid._outgoing_weight, 1.):
			failures.append("Landing flashed the shared roof at %d Hz" % hz)
		for i in roundi(hz * .25):
			grid.update_cutaway(step, step + view, true, 1., 1. / hz)
		if grid._roof != grid.roof_regions[1] or grid._outgoing_roof != null or grid._roof_weight != 1.:
			failures.append("Standing in a slab gap lost the upper roof")
		grid.update_cutaway(first, first + view, true, 1., 1. / hz)
		if grid._outgoing_roof != null:
			failures.append("Teleported with a stale storey mask")
		var top := Vector3(.5, 4., .5)
		grid.update_cutaway(top, top + view)
		for y: float in [3.9, 3.5, 3.3, 3.1, 2.8, 2.3, 1.7, 1., .3]:
			var falling := Vector3(.5, y, .5)
			grid.update_cutaway(falling, falling + view, true, 1., 1. / hz, true)
			if grid.descending_storey != (y < 3.5) or grid._roof != grid.roof_regions[int(y >= 3.5)]:
				failures.append("Wrong floor mid-drop at %.1f m, %d Hz" % [y, hz])
			if not is_equal_approx(grid._roof_weight + grid._outgoing_weight, 1.):
				failures.append("Shared roof flashed on descent at %d Hz" % hz)
		grid.update_cutaway(first, first + view, true, 1., 1. / hz)
		if grid.descending_storey or grid._roof != grid.roof_regions[0]:
			failures.append("Drop did not settle on landing")
		# Two independent buildings can occupy the same footprint.
		grid.roof_regions[1].building_id = 22
		grid.update_cutaway(top, top + view)
		for y: float in [3.5, 3.2, 2.9]:
			var falling := Vector3(.5, y, .5)
			grid.update_cutaway(falling, falling + view, true, 1., 1. / hz, true)
			if grid.descending_storey or grid._roof != grid.roof_regions[1]:
				failures.append("A neighbouring house captured a falling player")
		grid.roof_regions[1].building_id = 0
	var upper := grid.roof_regions[1]
	var gap := Vector3(.5, 3.5, .5)
	for shift: Vector3 in [Vector3.RIGHT * 3., Vector3.UP * 2., Vector3.ZERO]:
		var saved := upper.interior
		var cover := upper.cover
		upper.interior.position += shift
		if shift == Vector3.ZERO:
			upper.cover.position.y += 3.
		grid.update_cutaway(gap, gap + view)
		if grid._roof != null:
			failures.append("Bridged unrelated storeys")
		upper.interior = saved
		upper.cover = cover
	grid.update_cutaway(first, first)
	if grid._roof != null or grid.roof_caps.values().any(func(cap): return cap.visible):
		failures.append("Overview retained storey mask")
	grid.free()

func check_doorway(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	for x: float in [-4., 0.]:
		var room := preload("res://scripts/roof_reveal_region.gd").new()
		room.interior = AABB(Vector3(x, 0., 0.), Vector3(4., 3., 3.))
		room.cover = AABB(Vector3(x - 1., 3., 0.), Vector3(6., 1., 3.))
		grid.roof_regions.append(room)
	var left := Vector3(-.3, .001, .5)
	var right := Vector3(.3, .001, .5)
	var view := Vector3(12., 15., 16.)
	for hz: int in [30, 60, 120]:
		grid.update_cutaway(left, left + view)
		for at: Vector3 in [right, left, right]:
			var frames := roundi(hz * .1)
			for i in frames:
				grid.update_cutaway(at, at + view, true, 1., 1. / hz)
				if grid._roof == null or not grid._roof.contains_feet(at) \
						or not is_equal_approx(grid._roof_min.w + grid._outgoing_min.w, 1.):
					failures.append("Doorway closed during crossing at %d Hz" % hz)
					break
		for i in roundi(hz * .2):
			grid.update_cutaway(right, right + view, true, 1., 1. / hz)
		if grid._outgoing_roof != null or not is_equal_approx(grid._roof_weight, 1.):
			failures.append("Doorway failed to settle at %d Hz" % hz)
		grid.update_cutaway(left, left + view, true, 1., .05)
		grid.update_cutaway(left, left)
		if grid._roof != null or grid._outgoing_roof != null or grid._outgoing_min != Vector4.ZERO:
			failures.append("Overview retained outgoing mask")
	grid.free()


func check_recessed_entry(failures: Array[String]) -> void:
	const Region = preload("res://scripts/roof_reveal_region.gd")
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	var main := Region.new()
	main.interior = AABB(Vector3.ZERO, Vector3(6., 3., 10.))
	main.cover = AABB(Vector3(-5., 3., -1.), Vector3(16., 7., 12.))
	main.reveal_whole_section = true
	main.exterior_wall_width = 1.
	main.interior_extensions_xz = [Rect2(-4., 2., 4., 6.), Rect2(6., 5., 4., 4.),
		Rect2(7., 1., -1., 2.), Rect2(7., 1., 6., 2.), Rect2(NAN, 0., 1., 2.)]
	var upper := main.duplicate() as Region
	upper.interior.position.y = 4.
	upper.cover.position.y = 7.
	grid.roof_regions.assign([main, upper])
	grid._pair_wings()
	var yard := Vector3(9., 0., 2.)
	if main.contains_feet(yard) or main.near_interior(yard, 2.) or not is_equal_approx(main.approach_distance(yard), 3.):
		failures.append("A recessed yard or invalid extension opened the house")
	if not main.contains_feet(Vector3(-3., -.03, 4.)) or main.contains_feet(Vector3(-3., -.05, 4.)) \
			or main.holds_exit(Vector3(9., 4., 5.)):
		failures.append("Extensions lost the active floor's height limits")
	for hz: int in [30, 60, 120]:
		var dt := 1. / hz
		grid._follow_roof(Vector3(9., 0., 4.96), true, 0.)
		if grid._contact_room != null:
			failures.append("The exit tolerance admitted a visitor before entry")
		for i in hz:
			var p := Vector3(9., 0., 5.02 if i % 2 == 0 else 4.96)
			grid._follow_roof(p, true, dt)
			if grid._contact_room != main or grid._sections.size() != 1 \
					or not is_equal_approx(grid._roof_weight, minf(1., (i + 1) * dt / .35)):
				failures.append("Unstable entrance through the side hall at %d Hz" % hz)
				break
		for y in [1., 2., 3., 3.5, 4., 3.5, 3., 2., 1., 0.]:
			grid._follow_roof(Vector3(9., y, 5.1), true, dt)
			if not is_equal_approx(grid._roof_weight + grid._outgoing_weight, 1.) \
					or (y == 4. and grid._contact_room != upper):
				failures.append("Stair transfer dropped the shared shell in the side hall")
		for i in hz:
			grid._follow_roof(Vector3(9., 0., 4.85), true, dt)
		if grid._contact_room != null or not grid._sections.is_empty():
			failures.append("The recessed yard retained the house after exit")
	grid.free()


func check_wing_pair(failures: Array[String]) -> void:
	const Region = preload("res://scripts/roof_reveal_region.gd")
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	for y in [0., 4.]:
		for side in 2:
			var part := Region.new()
			part.wing_pair = &"court"
			part.reveal_whole_section = true
			part.exterior_wall_width = 1.
			part.interior = AABB(Vector3(-6. if side == 0 else 0., y, 0.), Vector3(6., 3., 8. if side == 0 else 4.))
			part.cover = AABB(part.interior.position + Vector3.UP * 3., Vector3(6., 7. - y, part.interior.size.z))
			grid.roof_regions.append(part)
	grid._pair_wings()
	var west := grid.roof_regions[0]
	var east := grid.roof_regions[1]
	var unrelated := east.duplicate() as Region
	for shift in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK * 8.]:
		unrelated.cover = AABB(east.cover.position + shift, east.cover.size)
		if grid._can_pair(west, unrelated):
			failures.append("Rejected gap, overlap or corner joined separate buildings")
	for hz: int in [30, 60, 120]:
		var dt := 1. / hz
		grid._follow_roof(Vector3.ZERO, false, 0.)
		var p := Vector3(-.1, .001, 2.)
		for i in hz:
			p.x = .1 if i % 2 else -.1
			grid._follow_roof(p, true, dt)
			var expected := minf(1., (i + 1) * dt / .35)
			if grid._contact_room != (east if p.x > 0. else west) or grid._sections.size() != 2 \
					or not is_equal_approx(grid._roof_weight, expected) or grid._lows[1].w != grid._roof_weight:
				failures.append("Crossing the seam restarted a wing at %d Hz" % hz)
				break
		# Ascend through the second wing, then reverse during the handoff.
		for y in [1., 2., 3., 3.5, 4., 3.5, 3., 2.5]:
			p.y = y
			grid._follow_roof(p, true, dt)
			if not is_equal_approx(grid._roof_weight + grid._outgoing_weight, 1.) \
					or grid._lows[0].w != grid._lows[1].w or grid._lows[2].w != grid._lows[3].w:
				failures.append("Both wings must transfer together on stairs")
		p.y = .001
		p.z = 3.9
		grid._follow_roof(p, true, 0.)
		p.z = 4.16
		for i in hz:
			grid._follow_roof(p, true, dt)
			if not is_equal_approx(grid._roof_weight, maxf(0., 1. - (i + 1) * dt / .35)) \
					or grid._lows[1].w != grid._roof_weight:
				failures.append("Both wings must restore together in the courtyard")
				break
		if grid._sections.size() != 0 or grid._whole_sections != Vector4.ZERO:
			failures.append("Courtyard retained a wing after exit")
	grid.free()


func check_roof_threshold(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	const RoofRegion = preload("res://scripts/roof_reveal_region.gd")
	var room := RoofRegion.new()
	room.interior = AABB(Vector3(-4., 0., -2.), Vector3(4., 3., 4.))
	room.cover = AABB(Vector3(-5., 3., -3.), Vector3(6., 1., 6.))
	grid.roof_regions.append(room)
	var view := Vector3(12., 15., 16.)
	var inside := Vector3(-.06, .001, 0.)
	var edge := Vector3(.057, .001, 0.)
	if room.holds_exit(Vector3(.06, .001, 2.06)) or room.holds_exit(edge + Vector3.UP * 3.):
		failures.append("Exit tolerance crossed a diagonal corner or another floor")
	room.exit_margin = 0.
	if room.holds_exit(edge):
		failures.append("Disabled exit tolerance still retained the room")
	room.exit_margin = .08
	for hz: int in [30, 60, 120]:
		var dt := 1. / hz
		grid.update_cutaway(edge, edge + view)
		grid.update_cutaway(edge, edge + view, true, 1., dt)
		if grid._roof != null:
			failures.append("Passing outside the door opened a room")
		grid.update_cutaway(inside, inside + view)
		for i in hz:
			var p := inside if i % 6 == 0 else edge
			grid.update_cutaway(p, p + view, true, 1., dt)
			if not is_equal_approx(grid._roof_weight, 1.):
				failures.append("Roof pulsed on a small turn at %d Hz" % hz)
				break
		# Once actually outside, drifting back to the margin must not
		# re-open the retiring roof before crossing the authored trigger.
		var away := Vector3(.18, .001, 0.)
		grid.update_cutaway(away, away + view, true, 1., dt)
		for i in ceili(.35 * hz):
			grid.update_cutaway(edge, edge + view, true, 1., dt)
		if grid._roof != null:
			failures.append("Roof stayed open after walking out at %d Hz" % hz)
		# A normal sprint crosses the old 1.5 m retirement limit mid-fade.
		grid.update_cutaway(inside, inside + view)
		for i in ceili(.35 * hz) + 1:
			var runner := away + Vector3.RIGHT * (7. * i * dt)
			grid.update_cutaway(runner, runner + view, true, 1., dt)
			if not is_equal_approx(grid._roof_weight, maxf(0., 1. - (i + 1) * dt / .35)):
				failures.append("Roof snapped during exterior sprint at %d Hz" % hz)
				break
		grid.update_cutaway(inside, inside + view)
		var far := inside + Vector3.RIGHT * 2.5
		grid.update_cutaway(far, far + view, true, 1., dt)
		if grid._roof != null:
			failures.append("Exterior teleport carried an old roof")
	grid.update_cutaway(inside, inside + view)
	grid.update_cutaway(edge, edge + view)
	if grid._roof != null:
		failures.append("A direct camera placement inherited old doorway state")
	grid.update_cutaway(inside, inside + view)
	var neighbor := room.duplicate() as RoofRegion
	neighbor.interior.position.x = 0.
	neighbor.cover.position.x = -1.
	grid.roof_regions.append(neighbor)
	grid.update_cutaway(edge, edge + view, true, 1., 1. / 60.)
	if grid._roof != neighbor or not is_equal_approx(grid._roof_weight + grid._outgoing_weight, 1.):
		failures.append("Threshold held back a real room crossing")
	grid.free()


func check_split_level(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	var view := Vector3(12., 15., 16.)
	for x: float in [-4., 0.]:
		var room := preload("res://scripts/roof_reveal_region.gd").new()
		room.interior = AABB(Vector3(x, 0., 0.), Vector3(4., 3., 3.))
		room.cover = AABB(Vector3(x - 1., 3., 0.), Vector3(6., 2., 3.))
		grid.roof_regions.append(room)
	var upper := grid.roof_regions[1]
	var lower_edge := Vector3(-.06, .001, .5)
	for rise: float in [.5, 1.]:
		upper.interior.position.y = rise
		upper.interior.size.y = 3. - rise
		var high := Vector3(.06, rise + .001, .5)
		var low := Vector3(-.06, rise - .01, .5)
		for hz: int in [30, 60, 120]:
			grid.update_cutaway(high, high + view)
			for at: Vector3 in [low, high, low]:
				grid.update_cutaway(at, at + view, true, 1., 1. / hz)
				if not is_equal_approx(grid._roof_weight + grid._outgoing_weight, 1.) \
						or grid._roof != (upper if at == high else grid.roof_regions[0]):
					failures.append("Shared roof closed at %.1f m step, %d Hz" % [rise, hz])
					break
			for frame in roundi(.25 * hz):
				grid.update_cutaway(lower_edge, lower_edge + view, true, 1., 1. / hz)
			if grid._roof != grid.roof_regions[0] or grid._outgoing_roof != null:
				failures.append("Raised room did not retire")
	# Close-by feet alone do not imply that two rooms share a doorway.
	for shift: Vector3 in [Vector3.RIGHT * .25, Vector3.UP * 3., Vector3.ZERO]:
		var saved := upper.interior
		var cover := upper.cover
		upper.interior.position.x += shift.x
		upper.cover.position.y += shift.y
		var high := Vector3(.31, 1.001, .5)
		grid.update_cutaway(high, high + view)
		var low := lower_edge if shift == Vector3.ZERO else Vector3(-.06, .99, .5)
		grid.update_cutaway(low, low + view, true, 1., 1. / 60.)
		if grid._outgoing_roof != null:
			failures.append("Unrelated rooms or teleport retained an old roof")
		upper.interior = saved
		upper.cover = cover
	grid.free()


func check_roof_section(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	var room := preload("res://scripts/roof_reveal_region.gd").new()
	room.interior = AABB(Vector3(-1., 0., 0.), Vector3(3., 3., 2.))
	room.cover = AABB(Vector3(-11., 3., 0.), Vector3(13., 1., 2.))
	grid.roof_regions.append(room)
	grid.build({
		"offset": [0, 0, 0],
		"palette": [{"category": "terrain", "kind": "stone_block", "height": 1.}],
		"cells": [[0,3,0,0], [-11,3,0,0], [-21,3,0,0]]
	})
	var feet := Vector3(.5, .001, .5)
	for grouped in [false, true, false]:
		room.reveal_whole_section = grouped
		grid.update_cutaway(feet, feet + Vector3(12.,15.,16.), true, 0.)
		if grid._active_cutaway_chunks.size() != (2 if grouped else 1):
			failures.append("Section missed its far end or activated an unrelated chunk")
		for item in grid._active_cutaway_chunks:
			if not item.caster.visible or item.visual.position.x < -20.:
				failures.append("Section changed shadow ownership or reached past its boundary")
			var flags: Vector4 = item.materials[0].get_shader_parameter("whole_roof_sections")
			if flags.x != float(grouped):
				failures.append("Section mode change did not reach active material")
	grid.free()


func check_house(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	var room := preload("res://scripts/roof_reveal_region.gd").new()
	room.interior = AABB(Vector3.ZERO, Vector3(6., 3., 6.))
	room.cover = AABB(Vector3(0., 3., 0.), Vector3(6., 5., 6.))
	room.reveal_whole_section = true
	room.exterior_wall_width = 1.
	room.stair_opening_xz = Rect2(2.,2.,1.,1.)
	var layout := {
		"offset": [0,0,0],
		"palette": [{"category":"terrain", "kind":"stone_block", "height":1.}],
		"cells": [[0,-1,1,0], [0,0,1,0], [0,2,1,0], [0,3,1,0], [2,2,2,0], [2,3,2,0], [3,3,2,0]]
	}
	grid.build(layout)
	var triangles := grid.terrain_triangles
	grid.roof_regions.append(room)
	grid.build(layout)
	if not grid.roof_caps.has(room) or grid.terrain_triangles != triangles:
		failures.append("House lost its floor or changed the collision surface")
	else:
		var cap: MeshInstance3D = grid.roof_caps[room]
		var faces := cap.mesh.get_faces()
		# Only the floor below the wall and one side of the stair.
		if faces.size() != 12 or cap.mesh.get_aabb().position.y != 0. or cap.mesh.get_aabb().end.y != 4.:
			failures.append("House cut faces include a phantom ceiling or miss a stair side")
	if not grid._in_leaf_roof(Vector3(.5,1.,1.5)):
		failures.append("House missed its lower wall leaves")
	room.exterior_wall_width = 3.
	if room.wall_width() != 0. or room.stair_mask() != Vector4.ZERO:
		failures.append("Oversized band would hide interior")
	grid.free()


func check_eaves(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	for y: float in [0., 4.]:
		var room := preload("res://scripts/roof_reveal_region.gd").new()
		room.interior = AABB(Vector3(0., y, 0.), Vector3(6., 3., 6.))
		room.cover = AABB(Vector3(-1., y + 3., -1.), Vector3(11., 5. - y, 9.))
		room.exterior_wall_width = 1.
		room.exterior_wall_xz = Rect2(0., 0., 6., 6.)
		room.exterior_pieces_xz = [Rect2(2., 2., 1., 1.), Rect2(9., 2., 2., 1.), Rect2(-1., 4., 1., 1.)]
		room.exterior_piece_drop = y
		room.reveal_whole_section = true
		grid.roof_regions.append(room)
	var lower := grid.roof_regions[0]
	var upper := grid.roof_regions[1]
	grid.build({
		"offset": [0,0,0],
		"palette": [{"category":"terrain", "kind":"stone_block", "height":1.},
			{"category":"terrain", "kind":"stone_slab", "height":.5}],
		"cells": [[0,-1,1,0], [0,0,1,0], [-1,0,1,1], [-1,-1,4,0], [-1,0,4,0], [9,7,1,0], [10,7,1,0]]
	})
	if not grid.roof_caps.has(lower) or not grid.roof_caps.has(upper):
		failures.append("Missing side of the adjacent building under the eaves")
		grid.free()
		return
	# The adjacent building starts in another chunk at x=10. Below we
	# need one floor, a half-height bench side and the adjoining wall.
	# Both floors must also uncover the ground under the detached post.
	var faces := grid.roof_caps[lower].mesh.get_faces()
	var bench_vertices := 0
	for point in faces:
		if point.x == 0. and point.y == .5:
			bench_vertices += 1
	if faces.size() != 24 or bench_vertices == 0 or grid.roof_caps[upper].mesh.get_faces().size() != 12:
		failures.append("Unexpected eave cap faces")
	if upper.cap_height(Vector3(-.5,0.,4.5)) != 0. or upper.cap_height(Vector3(2.5,0.,2.5)) != 7.:
		failures.append("The drop must reach the foot of the post without cutting into the interior")
	var fixture := ShaderMaterial.new()
	fixture.shader = preload("res://materials/world_map_forest_path_fixture.gdshader")
	grid.register_shell_fixture(fixture, Vector3(-.5, 0., 4.5))
	var view := Vector3(12., 15., 16.)
	for sample: Vector2 in [Vector2(-5., 0.), Vector2(-3.75, .5), Vector2(-2., 1.)]:
		var outside := Vector3(sample.x, 0., 2.)
		grid.update_cutaway(outside, outside + view)
		if grid._roof != null or not is_equal_approx(grid._sightlines[0].w, sample.y):
			failures.append("Approach incorrectly selected an interior or coverage at %s" % outside)
	lower.exterior_sightline = 0.
	grid.update_cutaway(Vector3.LEFT, view)
	if grid._sightlines[0] != Vector4.ZERO:
		failures.append("Disabled approach selected an upper floor")
	lower.exterior_sightline = 1.
	var p := Vector3(2., 2.99, 2.)
	grid.update_cutaway(p, p + view)
	for i in 15:
		p.y = 3.01 if i < 5 or i >= 8 else 2.99
		grid.update_cutaway(p, p + view, true, 0., 1. / 60.)
		if grid._sightlines[0] != Vector4.ZERO:
			failures.append("Approach widening leaked onto a stair handoff")
			break
		if grid._piece_counts != Vector4(1,1,0,0) or not is_equal_approx(fixture.get_shader_parameter("shell_opening"), 1.):
			failures.append("Invalid footprint or gap in the attached fixture during stair handoff")
			break
		var a: Vector2 = grid.roof_caps[lower].get_instance_shader_parameter(&"shell_cap_range")
		var b: Vector2 = grid.roof_caps[upper].get_instance_shader_parameter(&"shell_cap_range")
		if not (a.x == 0. and a.y == b.x and b.y == 1. or b.x == 0. and b.y == a.x and a.y == 1.):
			failures.append("Shared wall coverage has a hole after reversing on stairs")
			break
	grid.register_shell_fixture(fixture, Vector3(2.5, 0., 2.5))
	if fixture.get_shader_parameter("shell_opening") != 0.:
		failures.append("Interior fixture lost its mesh")
	grid.register_shell_fixture(fixture, Vector3(-.5, 0., 4.5))
	grid.update_cutaway(p, p + view, false)
	if grid._piece_counts != Vector4.ZERO or fixture.get_shader_parameter("shell_opening") != 0.:
		failures.append("Exterior pieces did not restore on exit")
	grid.update_cutaway(p, p + view)
	grid.reset_cutaway_materials()
	if grid._sightlines[0] != Vector4.ZERO:
		failures.append("Stale exterior focus after reset")
	if fixture.get_shader_parameter("shell_opening") != 0.:
		failures.append("A material reset left the lamp hidden")
	grid.position = Vector3(-30., 5., 20.)
	if grid._chunk_roofs(Vector3(40., 0., -20.)).size() != 2 or not grid._chunk_roofs(Vector3.ZERO).is_empty():
		failures.append("Translated chunk lost its touching roofs or included distant rooms")
	lower.exterior_wall_xz = Rect2(-2., 0., 5., 5.)
	if lower.wall_width() != 0.:
		failures.append("Out-of-bounds footprint could remove an adjacent wall")
	grid.free()


func check_alley(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	for x: float in [0., 7.]:
		var room := preload("res://scripts/roof_reveal_region.gd").new()
		room.interior = AABB(Vector3(x, 0., 0.), Vector3(6., 3., 6.))
		room.cover = AABB(Vector3(x, 3., 0.), Vector3(6., 1., 6.))
		room.reveal_whole_section = true
		room.exterior_wall_width = 1.
		grid.roof_regions.append(room)
	var view := Vector3(12., 15., 16.)
	for x: float in [6.49, 6.51, 6.49]:
		var p := Vector3(x, 0., 2.)
		grid.update_cutaway(p, p + view)
		if grid._roof != null or grid._sightlines[0].w != 1. or grid._sightlines[2].w != 1. \
				or grid._sightlines[0].x != 0. or grid._sightlines[2].x != 7.:
			failures.append("Alley midpoint lost a sightline or opened an entire house")
	var inside := Vector3(5., 0., 2.)
	grid.update_cutaway(inside, inside + view)
	if grid._roof != grid.roof_regions[0] or grid._sightlines[0] != Vector4(7.,0.,0.,1.) or grid._sightlines[2] != Vector4.ZERO:
		failures.append("A fully open house suppressed the intervening facade")
	var outside := Vector3(6.5, 0., 2.)
	grid.update_cutaway(outside, outside + view)
	grid.update_cutaway(outside, outside, true)
	if grid._sightlines[0] != Vector4.ZERO or grid._sightlines[2] != Vector4.ZERO:
		failures.append("Overview did not release both sightlines")
	# Third door ahead of the alley. Crossing the two-nearest tie must
	# leave the full corridor active without selecting an interior.
	var third := preload("res://scripts/roof_reveal_region.gd").new()
	third.interior = AABB(Vector3(4., 0., 7.), Vector3(5., 3., 5.))
	third.cover = AABB(Vector3(4., 3., 7.), Vector3(5., 1., 5.))
	third.reveal_whole_section = true
	third.exterior_wall_width = 1.
	grid.roof_regions.append(third)
	for z: float in [6.365, 6.385, 6.365]:
		var p := Vector3(6.5, 0., z)
		grid.update_cutaway(p, p + view)
		if grid._roof != null or grid._sightlines[4] != Vector4(4., 0., 7., 1.) or grid._sightlines[6] != Vector4.ZERO:
			failures.append("Third facade popped at the junction")
	grid.roof_regions.pop_back()
	grid.update_cutaway(outside, outside + view)
	if grid._sightlines[4] != Vector4.ZERO:
		failures.append("Dropped facade did not reset")
	# Fill the voxel budget with peripheral boxes. Even a weaker facade
	# directly on the view ray must displace one, without opening a room.
	grid.roof_regions.clear()
	for i in grid.MAX_SIGHTLINES:
		var side := third.duplicate()
		side.interior = AABB(Vector3(3., 0., 1.5 + i * .5), Vector3(1., 3., .5))
		side.cover = AABB(side.interior.position + Vector3.UP * 3., Vector3(1., 1., .5))
		side.exterior_wall_width = .2
		grid.roof_regions.append(side)
	third.exterior_sightline = .25
	grid.roof_regions.append(third)
	var street := Vector3(6.5, 0., 4.5)
	grid.update_cutaway(street, street + Vector3(0., 5., 12.))
	if grid._sightlines[-2] != Vector4(4., 0., 7., .25) or grid._sightlines[0].w <= .25:
		failures.append("A peripheral facade displaced a direct blocker at capacity")
	grid.update_cutaway(street, street, false)
	if grid._sightlines.count(Vector4.ZERO) != grid.MAX_SIGHTLINES * 2:
		failures.append("Stale sightlines after a full junction reset")
	grid.free()


func check_junction(failures: Array[String]) -> void:
	var grid := preload("res://scripts/world_map_geometry.gd").new()
	root.add_child(grid)
	var leaf := ShaderMaterial.new()
	grid.register_roof_leaves(leaf)
	var stops: Array[Vector3] = []
	for corner: Vector3 in [Vector3(-1,0,-1), Vector3(1,0,-1), Vector3(1,0,1), Vector3(-1,0,1)]:
		var room := preload("res://scripts/roof_reveal_region.gd").new()
		room.interior = AABB(corner * 2. - Vector3(2,0,2), Vector3(4,3,4))
		room.cover = AABB(room.interior.position + Vector3(-1,3,-1), Vector3(6,1,6))
		room.reveal_whole_section = corner.x > 0.
		grid.roof_regions.append(room)
		var cap := MeshInstance3D.new()
		grid.add_child(cap)
		cap.visible = false
		grid.roof_caps[room] = cap
		stops.append(corner * .05 + Vector3.UP * .001)
	var view := Vector3(12., 15., 16.)
	for hz: int in [30, 60, 120]:
		grid.update_cutaway(stops[0], stops[0] + view)
		var previous := [1., 0., 0., 0.]
		for k in [1, 2, 3, 2, 0, 3]:
			for frame in roundi(hz * (.1 if k == 1 else .04)):
				grid.update_cutaway(stops[k], stops[k] + view, true, 1., 1. / hz)
				var modes: Vector4 = leaf.get_shader_parameter("whole_roof_sections")
				for index in 4:
					var grouped := index < grid._rooms.size() and grid._rooms[index].reveal_whole_section
					if modes[index] != float(grouped):
						failures.append("Section flag did not follow the room during a turn")
				var weights := [0., 0., 0., 0.]
				var total := 0.
				for key in ["roof_min", "outgoing_roof_min", "third_roof_min", "fourth_roof_min"]:
					var mask = leaf.get_shader_parameter(key)
					if mask == null or mask.w <= 0.:
						continue
					total += mask.w
					for j in 4:
						if grid.roof_regions[j].mask_min(mask.w) == mask:
							weights[j] += mask.w
				if not is_equal_approx(total, 1.):
					failures.append("Shared roof fell to %.3f in room %d at %d Hz" % [total,k,hz])
					grid.free()
					return
				for j in 4:
					if absf(weights[j] - previous[j]) > 5. / hz + .0001 or grid.roof_caps[grid.roof_regions[j]].visible != (weights[j] > 0.):
						failures.append("Roof or cap popped during turn at %d Hz" % hz)
						grid.free()
						return
				previous = weights
		grid.update_cutaway(stops[3], stops[3], false)
		if leaf.get_shader_parameter("whole_roof_sections") != Vector4.ZERO:
			failures.append("Stale section flags after leaving the last room")
		if grid.roof_caps.values().any(func(cap): return cap.visible):
			failures.append("Stale cap after leaving junction")
	grid.free()


# The dummy renderer returns identity transforms for every MultiMesh
# instance. Record the batch inputs there. Real drivers still read the
# actual transforms and custom data back from the rendered MultiMesh.
class CanopyGrid extends "res://scripts/world_map_geometry.gd":
	func _build_multimeshes(chunk: Vector2i, origin: Vector3, kind: String, placements: Array,
			mask: int, data: Array, batches: Array[MultiMeshInstance3D], tree := false, only_part := -1) -> void:
		var first := batches.size()
		super._build_multimeshes(chunk, origin, kind, placements, mask, data, batches, tree, only_part)
		if DisplayServer.get_name() == "headless":
			for i in range(first, batches.size()):
				batches[i].set_meta("test_placements", placements.duplicate())
				batches[i].set_meta("test_leaf_data", data.duplicate())

	func sample_transform(batch: MultiMeshInstance3D, index: int) -> Transform3D:
		if not batch.has_meta("test_placements"):
			return batch.global_transform * batch.multimesh.get_instance_transform(index)
		var part: Dictionary = _parts[batch.get_meta("kind")][batch.get_meta("source_part")]
		var point: Vector3 = batch.get_meta("test_placements")[index]
		return batch.global_transform * Transform3D(Basis.IDENTITY, point) * part.transform

	func sample_leaf(batch: MultiMeshInstance3D, index: int) -> Color:
		if batch.has_meta("test_leaf_data"):
			return batch.get_meta("test_leaf_data")[index]
		return batch.multimesh.get_instance_custom_data(index)


func check_imported_canopy(failures: Array[String]) -> void:
	var grid := CanopyGrid.new()
	root.add_child(grid)
	grid.position = Vector3(-10., 2., 4.)
	# Two isolated blocks have the same contact mask and share a sparse tile.
	# The upper slab touches a third block but has a separate tree marker.
	var layout := {
		"offset": [1, 1, -2],
		"palette": [{"category": "leaf", "kind": "leaf", "height": 1., "base_y_offset": 0.},
				{"category": "leaf", "kind": "leaf_slab", "height": .5, "base_y_offset": .5}],
		"cells": [[8,1,0,0], [11,1,0,0], [15,1,0,0], [16,1,0,1]]
	}
	grid.build(layout)
	var roots := grid._leaf_cluster_roots.duplicate()
	var source := grid.baked_canopy_source_identity()
	if roots.size() != 4 or grid.vegetation_batches.any(func(b): return b.has_meta("tree_canopy")):
		failures.append("Unmarked leaves should keep their original batches")
	var roof := preload("res://scripts/roof_reveal_region.gd").new()
	roof.interior = AABB(Vector3(-1., 1., 2.), Vector3(4., 3., 1.))
	roof.cover = AABB(Vector3(-1., 4., 2.), Vector3(4., 1., 1.))
	grid.roof_regions.append(roof)
	grid.tree_canopy_regions.append(AABB(Vector3(2., 4., 2.), Vector3.ONE))
	grid.tree_canopy_regions.append(AABB(Vector3(7., 4.6, 2.), Vector3(1., .4, 1.)))
	for sparse in [false, true]:
		grid.build(layout, sparse)
		if not grid.build_errors.is_empty() or grid._leaf_cluster_roots != roots or grid.baked_canopy_source_identity() != source:
			failures.append("Tree tags changed wind roots or canopy bake inputs")
		var found := {}
		for batch: MultiMeshInstance3D in grid.vegetation_batches:
			if batch.get_meta("source_part") != 0:
				continue
			for i in batch.multimesh.instance_count:
				var point := grid.sample_transform(batch, i).origin
				found[floori(point.x)] = batch.has_meta("tree_canopy")
				var marked := grid.sample_leaf(batch, i).g > .5
				if marked != (floori(point.x) == -1):
					failures.append("Roof opening affected a tree or bush in the same tile")
		if found != {-1: false, 2: true, 6: false, 7: true}:
			failures.append("Mixed tree and roof batches (sparse=%s) %s" % [sparse, found])
	# Rebatching can combine uncut parts but must preserve the exact
	# mesh and wind root at every position, including across chunk seams.
	grid.tree_canopy_regions.append(AABB(Vector3(-2., 4., 2.), Vector3(12., 1., 1.)))
	layout.cells.append([12,1,0,0])
	var reference: Dictionary
	var original_count := 0
	for sparse in [false, true]:
		grid.build(layout, sparse)
		var samples := {}
		for batch: MultiMeshInstance3D in grid.vegetation_batches:
			var mm := batch.multimesh
			for index in mm.instance_count:
				var transform := grid.sample_transform(batch, index)
				var key := [transform, batch.get_meta("source_part")]
				samples[key] = [mm.mesh.get_faces().size(), grid.sample_leaf(batch, index).r, batch.has_meta("tree_canopy")]
		if not sparse:
			reference = samples
			original_count = grid.vegetation_batches.size()
		elif samples.is_empty() or samples != reference or grid.vegetation_batches.size() >= original_count:
			failures.append("Sparse crowns must coalesce matching parts and preserve clipped faces")
	grid.free()


class LeafMap extends Node3D:
	var look := preload("res://scripts/world_map_look.gd").new()
	var view_mode := "gameplay"


func check_canopy_profile(camera: Camera3D, failures: Array[String]) -> void:
	var level := LeafMap.new()
	var ctrl := preload("res://scripts/biome_graphics.gd").new()
	ctrl._world = level
	ctrl._profile = ctrl.MEADOW
	var native := StandardMaterial3D.new()
	var tree := level.look.make_material(native, "leaf_tree")
	var brush := level.look.make_material(native, "leaf")
	var roof := level.look.make_material(native, "leaf_roof")
	var feet := Vector3(3., 4., 5.)
	if ctrl.MEADOW.leaf_opening_radius != 0. or ctrl.tree_cue_strength() <= 0.:
		failures.append("Meadow needs a tree cue without global brush removal")
	for quality in [ctrl.Quality.FULL, ctrl.Quality.ESSENTIAL, ctrl.Quality.BALANCED]:
		ctrl.set("quality", quality)
		ctrl.follow_leaf_opening(feet, camera)
		var state: Variant = tree.get_shader_parameter("leaf_opening")
		if not (state is Vector4) or state.w < .45 or state.w > 1. or not is_equal_approx(state.y, feet.y + .92):
			failures.append("Marked crown lost its body opening at quality %d" % quality)
		if (ctrl.tree_cue_strength() == 0.) != (quality == ctrl.Quality.ESSENTIAL):
			failures.append("Incorrect tree silhouette quality gate")
		if level.look._leaf_opening != Vector4.ZERO or brush.get_shader_parameter("leaf_opening") not in [null, Vector4.ZERO]:
			failures.append("Meadow tree opening reached unmarked brush")
		if roof.get_shader_parameter("roof_focus") != Vector4(feet.x, feet.y + .92, feet.z, 1.):
			failures.append("Tree opening displaced the marked roof focus")
		feet.x += 1.
	ctrl._profile = ctrl.HUMID_WOODLAND
	# Simulate lowering the enabled brush control to zero.
	for radius: float in [.48, 0., .48]:
		ctrl._leaf_radius = radius
		ctrl.follow_leaf_opening(feet, camera)
		if tree.get_shader_parameter("leaf_opening") != level.look._leaf_opening or not is_equal_approx(level.look._leaf_opening.w, radius):
			failures.append("Woodland tree opening must follow the brush control")
	ctrl._profile = ctrl.MEADOW
	ctrl._leaf_radius = 0.
	ctrl.follow_leaf_opening(feet, camera)
	level.view_mode = "overview"
	ctrl.follow_leaf_opening(feet, camera)
	if tree.get_shader_parameter("leaf_opening") != Vector4.ZERO or roof.get_shader_parameter("roof_focus") != Vector4.ZERO:
		failures.append("Overview kept an opening in a marked crown or roof")
	ctrl.free()
	level.look.free()
	level.free()


func run() -> void:
	var world: Node = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await process_frame
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var camera: Camera3D = world.get_node("Camera3D")
	var geometry: Node = world.geometry
	var failures: Array[String] = []
	check_overhang(failures)
	check_storeys(failures)
	check_house(failures)
	check_eaves(failures)
	check_alley(failures)
	check_doorway(failures)
	check_roof_threshold(failures)
	check_recessed_entry(failures)
	check_wing_pair(failures)
	check_split_level(failures)
	check_roof_section(failures)
	check_junction(failures)
	check_imported_canopy(failures)
	check_canopy_profile(camera, failures)
	check_cutaway_floor(failures)
	var highest := -INF
	for cell: Vector3i in geometry._occupied_halves:
		highest = maxf(highest, cell.y + 1)
	if not is_finite(highest) or geometry._terrain_ceiling != highest:
		failures.append("Reveal ceiling must match the top of the highest occupied half-block")
	if geometry.has_method("cutaway_visibility"):
		for item: Array in GATE_CASES:
			var at: Vector2 = item[0]
			var feet := Vector3(at.x, world.surface_height(at.x, at.y) + .02, at.y)
			camera.position = feet + world.CAMERA_OFFSET
			var actual: float = geometry.cutaway_visibility(feet, camera)
			if not is_equal_approx(actual, item[1]):
				failures.append("%s uses weight %s, expected %s" % [at, actual, item[1]])
	else:
		failures.append("The cutaway does not evaluate upper-body occlusion.")
	var wall := Vector3(44.5, world.surface_height(44.5, 34.5) + .02, 34.5)
	var view := wall + Vector3(12., 15., 16.)
	for weight: float in [.75, 0., 0., .35]:
		geometry.update_cutaway(wall, view, true, weight)
		geometry.update_cloud_time(weight)
		var revealed := 0
		var receivers := 0
		for item: Dictionary in geometry._cutaway_chunks:
			var expected_cast := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if item.active \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if item.caster.visible != item.active or item.visual.cast_shadow != expected_cast:
				failures.append("The terrain and its shadow caster disagree at weight %s" % weight)
				break
			if not item.active:
				continue
			revealed += 1
			if item.materials.size() != item.surface_tops.size() + item.backings.size():
				failures.append("Duplicate receiver after re-entering a wall")
			for surface in item.surface_tops.size():
				var front: ShaderMaterial = item.visual.get_surface_override_material(surface)
				if front == null or front.next_pass == null:
					continue
				receivers += 1
				var rear := front.next_pass as ShaderMaterial
				if not rear.get_shader_parameter("cutaway_backing") or rear.render_priority >= front.render_priority:
					failures.append("Rear surfaces must resolve before the foreground")
			for material: ShaderMaterial in item.materials:
				var cloud: float = material.get_shader_parameter("cloud_time")
				var blend: float = material.get_shader_parameter("cutaway_weight")
				if not is_equal_approx(cloud, weight) or not is_equal_approx(blend, weight):
					failures.append("Cloud time or cutaway weight was stale after revealing terrain")
		if (receivers > 0) != (weight > 0.):
			failures.append("Missing local receiver or stale backing after fade")
		if (revealed > 0) != (weight > 0.):
			failures.append("The cutaway did not enter or leave the revealed state at weight %s" % weight)
	# Overview sets the focus to zero, which is inside many imported houses.
	var origin_room := preload("res://scripts/roof_reveal_region.gd").new()
	origin_room.interior = AABB(-Vector3.ONE, Vector3.ONE * 2.)
	origin_room.cover = AABB(Vector3.UP * 2., Vector3.ONE * 5.)
	geometry.roof_regions.append(origin_room)
	world.refresh_terrain_cutaway(Vector3.ZERO)
	if geometry._roof != origin_room:
		failures.append("Origin room did not activate")
	world.set_review_view("overview")
	if geometry._roof != null or not geometry._active_cutaway_chunks.is_empty():
		failures.append("Overview activated the origin room")
	geometry.roof_regions.erase(origin_room)
	geometry.reset_cutaway_materials()
	geometry.update_cloud_time(5.)
	for item: Dictionary in geometry._cutaway_chunks:
		if item.active or item.caster.visible or not item.materials.is_empty() or not item.backings.is_empty():
			failures.append("Reset kept an active cutaway material or caster")
			break
	print("TERRAIN_REVEAL cases=", GATE_CASES.size(), " failures=", failures)
	world.free()
	quit(0 if failures.is_empty() else 1)
