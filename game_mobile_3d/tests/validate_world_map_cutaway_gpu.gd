extends SceneTree
## Render the production cutaway against a white background. The unlit black
## quad measures transmission without needing private maps, skins or textures.

const CUTAWAY := preload("res://materials/world_map_cutaway_v5.gdshader")
var failures: Array[String] = []
var cases := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if RenderingServer.get_rendering_device() == null:
		push_error("Run with a GPU and --rendering-method mobile")
		quit(2)
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(129, 129)
	vp.own_world_3d = true
	vp.use_hdr_2d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 80.
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.WHITE
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	camera.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	vp.add_child(camera)
	var panel := MeshInstance3D.new()
	panel.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = CUTAWAY
	material.set_shader_parameter("albedo_tint", Color.BLACK)
	material.set_shader_parameter("cutaway_enabled", true)
	panel.material_override = material
	vp.add_child(panel)
	var feet := Vector3(-7., 3., 11.)
	material.set_shader_parameter("cutaway_start", feet + Vector3.UP * .9)
	for axis: Vector3 in [Vector3(12, 15, 16).normalized(), Vector3(-.5, .3, -.6).normalized()]:
		for distance: float in [12., 40.]:
			camera.size = 7. if distance < 20. else 18.
			material.set_shader_parameter("cutaway_end", feet + axis * distance)
			for probe: Array in [
				["close face", 1.72, .55, 0., 1., .90, 1.],
				["half blend", 1.72, .55, 0., .5, .42, .55],
				["restored", 1.72, .55, 0., 0., 0., .02],
				["behind", 1.72, -.55, 0., 1., 0., .02],
				["ground", 0., .1, 0., 1., 0., .02],
				["overhead", 1.2, 6., 0., 1., .90, 1.],
				["rim", 1.2, 6., 1.25, 1., 0., .02],
				["eave", .9, 6., 1.25, 1., .80, .97, 1.],
				["edge", .9, 6., 2.05, 1., .38, .62, 1.],
				["approach", .9, 6., 1.25, 1., .35, .55, .5],
				["far wall", .9, 10., 1.25, 1., 0., .02, 1.],
				["third wall", .9, 10., 1.25, 1., .80, .97, 1., 1., 3],
				["last wall", .9, 10., 1.25, 1., .80, .97, 1., 1., 8],
				["second wall", .9, 10., 1.25, 1., .80, .97, 1., 1.],
				["overlap", .9, 6., 1.25, 1., .80, .97, .5, 1.],
				["street", 0., .1, 1.25, 1., 0., .02, 1.],
				["rear wall", .9, -3., 1.25, 1., 0., .02, 1.],
			]:
				var amount: float = probe[7] if probe.size() > 7 else 0.
				var reach := 4. if probe[0] in ["far wall", "second wall", "third wall", "last wall"] else 8.
				var second: float = probe[8] if probe.size() > 8 else 0.
				var boxes := PackedVector4Array()
				boxes.resize(16)
				boxes[0] = Vector4(feet.x - reach, feet.y, feet.z - reach, amount)
				boxes[1] = Vector4(feet.x + reach, feet.y + reach, feet.z + reach, 0.)
				var far_min := Vector4(feet.x - 12., feet.y, feet.z - 12., second)
				var far_max := Vector4(feet.x + 12., feet.y + 12., feet.z + 12., 0.)
				var far_slot: int = (probe[9] - 1) * 2 if probe.size() > 9 else 2
				for i in range(2, far_slot, 2):
					boxes[i] = boxes[0]
					boxes[i + 1] = boxes[1]
				boxes[far_slot] = far_min
				boxes[far_slot + 1] = far_max
				material.set_shader_parameter("sightline_boxes", boxes)
				var target := feet + Vector3.UP * float(probe[1]) + Vector3.UP.cross(axis).normalized() * float(probe[3])
				camera.position = target + axis * distance
				camera.look_at(target)
				panel.basis = camera.basis
				panel.position = target + axis * float(probe[2])
				material.set_shader_parameter("cutaway_weight", probe[4])
				for i in 3:
					await RenderingServer.frame_post_draw
				var light := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(light) or light < probe[5] or light > probe[6]:
					failures.append("%s at %sm along %s transmitted %.4f" % [probe[0], distance, axis, light])
	material.set_shader_parameter("sightline_boxes", null)
	# One shoulder-width beyond the body window, only the authored
	# ceiling should fade. Protect the lower floor and the next building.
	var roof_axis := Vector3(12, 15, 16).normalized()
	var offset := Vector3.UP.cross(roof_axis).normalized()
	material.set_shader_parameter("cutaway_weight", 0.)
	material.set_shader_parameter("roof_max", Vector4(feet.x + 10., feet.y + 11., feet.z + 10., feet.y))
	for probe: Array in [
		["ceiling", 1.6, 6., 1., 1.],
		["second storey", 1.6, 12., 1., 1.],
		["partial", 1.6, 6., .5, .5],
		["floor", 1.6, .1, 1., 0.],
		["neighbor", 4., 6., 1., 0.],
		["whole span", 4., 6., 1., 1., true],
		["half span", 4., 6., .5, .5, true],
		["adjacent span", 14., 6., 1., 0., true],
		["span below", 4., .1, 1., 0., true],
		["span above", 4., 18., 1., 0., true],
		["outside volume", 1.6, 18., 1., 0.],
		["restored", 1.6, 6., 0., 0.],
	]:
		var target := feet + Vector3.UP * .9 + offset * float(probe[1])
		camera.position = target + roof_axis * 30.
		camera.look_at(target)
		panel.basis = camera.basis
		panel.position = target + roof_axis * float(probe[2])
		material.set_shader_parameter("whole_roof_sections", Vector4(1,0,0,0) if probe.size() > 5 else Vector4.ZERO)
		material.set_shader_parameter("roof_min", Vector4(feet.x - 10., feet.y + 3., feet.z - 10., probe[3]))
		for i in 3:
			await RenderingServer.frame_post_draw
		var light := vp.get_texture().get_image().get_pixel(64, 64).r
		cases += 1
		if not is_finite(light) or absf(light - float(probe[4])) > .02:
			failures.append("Roof %s transmitted %.4f" % [probe[0], light])
	# An authored house keeps the objects inside the perimeter and the
	# stairs cut through its floor slab. Sample away from the player window.
	material.set_shader_parameter("whole_roof_sections", Vector4(1,0,0,0))
	material.set_shader_parameter("roof_wall_widths", Vector4(1,0,0,0))
	material.set_shader_parameter("roof_wall_floors", Vector4(feet.y,0,0,0))
	var pieces := PackedVector4Array()
	pieces.resize(16)
	pieces[0] = Vector4(feet.x - 10., feet.z + 2., feet.x - 9., feet.z + 3.)
	material.set_shader_parameter("roof_pieces", pieces)
	material.set_shader_parameter("roof_piece_counts", Vector4(1,0,0,0))
	material.set_shader_parameter("roof_piece_floors", Vector4(feet.y - 2.,0,0,0))
	material.set_shader_parameter("roof_stairs", PackedVector4Array([
		Vector4(feet.x - 2., feet.z - 1., feet.x + 2., feet.z + 1.), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
	for probe: Array in [
		["isolated post", Vector3(-9.5,1.,2.5), 1., 1., true],
		["post in transition", Vector3(-9.5,1.,2.5), .5, .5, true],
		["lower part of post", Vector3(-9.5,-1.,2.5), 1., 1., true],
		["ground below post", Vector3(-9.5,-2.5,2.5), 1., 0., true],
		["rear wall", Vector3(-9.5,1.,0.), 1., 1.],
		["partial wall", Vector3(0.,1.,9.5), .5, .5],
		["adjacent house", Vector3(10.5,1.,0.), 1., 0.],
		["inside", Vector3(8.5,1.,0.), 1., 0.],
		["foundation", Vector3(9.5,-.5,0.), 1., 0.],
		["landing", Vector3(1.,3.5,0.), 1., 0.],
		["floor beside landing", Vector3(3.,3.5,0.), 1., 1.],
		["ceiling above landing", Vector3(1.,7.,0.), 1., 1.],
		["inset wall", Vector3(-7.5,1.,0.), 1., 1., true],
		["asymmetric wall", Vector3(0.,1.,5.5), .5, .5, true],
		["bench under eaves", Vector3(-9.5,.5,0.), 1., 0., true],
		["eaves", Vector3(-9.5,4.,0.), 1., 1., true],
		["interior furniture", Vector3(0.,1.,4.5), 1., 0., true],
	]:
		var walls := Vector4(feet.x - 8., feet.z - 7., feet.x + 9., feet.z + 6.) if probe.size() > 4 else Vector4.ZERO
		material.set_shader_parameter("roof_walls", PackedVector4Array([walls, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]))
		panel.position = feet + Vector3(probe[1])
		camera.position = panel.position + roof_axis * 30.
		material.set_shader_parameter("roof_min", Vector4(feet.x - 10., feet.y + 3., feet.z - 10., probe[2]))
		for i in 3:
			await RenderingServer.frame_post_draw
		var value := vp.get_texture().get_image().get_pixel(64, 64).r
		cases += 1
		if not is_finite(value) or absf(value - float(probe[3])) > .02:
			failures.append("House %s transmitted %.4f" % [probe[0], value])
	material.set_shader_parameter("roof_piece_counts", Vector4.ZERO)
	material.set_shader_parameter("roof_wall_widths", Vector4.ZERO)
	material.set_shader_parameter("whole_roof_sections", Vector4.ZERO)
	# A solid ceiling is one optical layer, even if its underside was
	# submitted before the sunlit face. Keep both triangle orders covered.
	var surface := PlaneMesh.new()
	surface.size = Vector2(4., 4.)
	var roof_target := feet + Vector3.UP * .9 + offset * 1.6
	camera.position = roof_target + roof_axis * 30.
	camera.look_at(roof_target)
	panel.basis = Basis.IDENTITY
	panel.position = roof_target + roof_axis * 6.
	for underside_first in [true, false]:
		var shell := SurfaceTool.new()
		shell.begin(Mesh.PRIMITIVE_TRIANGLES)
		for bottom in [underside_first, not underside_first]:
			var rotation := Basis(Vector3.RIGHT, PI) if bottom else Basis.IDENTITY
			shell.append_from(surface, 0, Transform3D(rotation, Vector3.UP * (-.5 if bottom else .5)))
		panel.mesh = shell.commit()
		for weight: float in [0., .25, .5, .75, 1.]:
			material.set_shader_parameter("roof_min", Vector4(feet.x - 10., feet.y + 3., feet.z - 10., weight))
			for i in 3:
				await RenderingServer.frame_post_draw
			var light := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(light) or absf(light - weight) > .02:
				failures.append("Roof underside first %s transmitted %.4f at %.2f" % [underside_first, light, weight])
	panel.mesh = QuadMesh.new()
	# At a shared ceiling the two rooms must add before feathering.
	var doorway := feet + Vector3.UP * .9 + offset * 1.6
	camera.position = doorway + roof_axis * 30.
	camera.look_at(doorway)
	panel.basis = camera.basis
	panel.position = doorway + roof_axis * 6.
	for probe: Array in [
		["shared", -10., -10., 1.],
		["retiring only", 9., -10., .75],
		["entering only", -10., 9., .25],
		["neither", 9., 9., 0.],
	]:
		material.set_shader_parameter("roof_min", Vector4(feet.x + probe[1], feet.y + 3., feet.z - 10., .25))
		material.set_shader_parameter("outgoing_roof_min", Vector4(feet.x + probe[2], feet.y + 3., feet.z - 10., .75))
		material.set_shader_parameter("outgoing_roof_max", material.get_shader_parameter("roof_max"))
		for i in 3:
			await RenderingServer.frame_post_draw
		var light := vp.get_texture().get_image().get_pixel(64, 64).r
		cases += 1
		if not is_finite(light) or absf(light - float(probe[3])) > .02:
			failures.append("Doorway %s transmitted %.4f" % [probe[0], light])
	# A turn through a four-way junction must preserve the shared portion
	# while a section unique to one room still obeys that room's fade.
	var keys := ["roof", "outgoing_roof", "third_roof", "fourth_roof"]
	for count in [4, 3, 1, 0]:
		for i in 4:
			var x := feet.x + (-10. if i < count else 9.)
			material.set_shader_parameter(keys[i] + "_min", Vector4(x, feet.y + 3., feet.z - 10., .25))
			material.set_shader_parameter(keys[i] + "_max", material.get_shader_parameter("roof_max"))
		for i in 3:
			await RenderingServer.frame_post_draw
		var light := vp.get_texture().get_image().get_pixel(64, 64).r
		cases += 1
		if not is_finite(light) or absf(light - count * .25) > .02:
			failures.append("Junction with %d shared covers transmitted %.4f" % [count, light])
	for key in ["third_roof_min", "fourth_roof_min"]:
		material.set_shader_parameter(key, Vector4.ZERO)
	# At y=4.5 only the lower floor may cut the panel. At y=7.5 both may.
	for rising: bool in [true, false]:
		for distance: float in [6., 11.]:
			panel.position = doorway + roof_axis * distance
			for incoming: bool in [true, false]:
				var prefix := "" if incoming else "outgoing_"
				var base := feet.y + (4. if incoming == rising else 0.)
				material.set_shader_parameter(prefix + "roof_min", Vector4(feet.x - 10., feet.y + 3., feet.z - 10., .25 if incoming else .75))
				material.set_shader_parameter(prefix + "roof_max", Vector4(feet.x + 10., feet.y + 11., feet.z + 10., base))
			for i in 3:
				await RenderingServer.frame_post_draw
			var light := vp.get_texture().get_image().get_pixel(64, 64).r
			var expected := 1. if distance > 10. else (.75 if rising else .25)
			cases += 1
			if not is_finite(light) or absf(light - expected) > .02:
				failures.append("Storey blend transmitted %.4f instead of %.2f" % [light, expected])
	material.set_shader_parameter("outgoing_roof_min", Vector4.ZERO)
	material.set_shader_parameter("roof_min", Vector4.ZERO)
	# Front triangles submitted before a rear face of the same material used
	# to leave the clear color in the opening even when solid ground existed.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z: float in [.8, -.8]:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1),
				Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			mesh.set_normal(Vector3.BACK)
			mesh.add_vertex(Vector3(corner.x, corner.y, z))
	panel.mesh = mesh.commit()
	panel.position = feet + Vector3.UP
	camera.position = panel.position + camera.basis.z * 15.
	material.set_shader_parameter("cutaway_weight", 1.)
	var backing := material.duplicate() as ShaderMaterial
	backing.set_shader_parameter("cutaway_backing", true)
	backing.render_priority = material.render_priority - 1
	material.next_pass = backing
	for i in 4:
		await RenderingServer.frame_post_draw
	var leak := vp.get_texture().get_image().get_pixel(64, 64).r
	cases += 1
	if not is_finite(leak) or leak > .02:
		failures.append("Rear surface leaked %.4f of the background" % leak)
	panel.mesh = QuadMesh.new()
	# The opaque alpha-tested batches share the body projection, but keep
	# foreground discard separate from translucent terrain and shadow passes.
	var atlas := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	atlas.fill(Color.BLACK)
	var moss := Shader.new()
	moss.code = preload("res://materials/world_map_stone_prop.gdshader").code.replace(
		"shader_type spatial;", "shader_type spatial;\n#define GAF_PROP_CUTOUT")
	var axis := Vector3(12, 15, 16).normalized()
	for shader: Shader in [preload("res://materials/world_map_forest_understory.gdshader"), moss]:
		var plant := ShaderMaterial.new()
		plant.shader = shader
		plant.set_shader_parameter("source_atlas", ImageTexture.create_from_image(atlas))
		panel.material_override = plant
		for probe: Array in [
			["face", 1.72, .65, 0., 1., true],
			["restored", 1.72, .65, 0., 0., false],
			["behind", 1.72, -.65, 0., 1., false],
			["floor", 0., .1, 0., 1., false],
			["edge", 1.2, 3., 1.25, 1., false],
		]:
			var target := feet + Vector3.UP * float(probe[1]) + Vector3.UP.cross(axis).normalized() * float(probe[3])
			camera.position = target + axis * 15.
			camera.look_at(target)
			panel.basis = camera.basis
			panel.position = target + axis * float(probe[2])
			plant.set_shader_parameter("cliff_opening", Vector4(feet.x, feet.y + .9, feet.z, probe[4]))
			for i in 3:
				await RenderingServer.frame_post_draw
			var light := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(light) or absf(light - float(probe[5])) > .02:
				failures.append("Foliage %s %s transmitted %.4f" % [shader, probe[0], light])
	# A solid leaf texel in front of the actor, outside the ordinary
	# brush opening. The room must only remove its own roof layers.
	camera.size = 4.
	# Keep the full scanline clear of the quad's own MSAA edge.
	panel.mesh = QuadMesh.new()
	panel.mesh.size = Vector2(2., 2.)
	for mode in 3:
		var variant := "\n#define GAF_WORLD_LEAF_SAMPLING" if mode == 2 else ""
		vp.msaa_3d = Viewport.MSAA_DISABLED if mode == 0 else Viewport.MSAA_2X
		var shader := Shader.new()
		shader.code = preload("res://materials/world_map_leaves.gdshader").code.replace(
			"shader_type spatial;", "shader_type spatial;\n#define GAF_PORTABLE_LEAF_LAMP\n#define GAF_LEAF_ROOF" + variant)
		var leaf := ShaderMaterial.new()
		leaf.shader = shader
		leaf.set_shader_parameter("atlas", ImageTexture.create_from_image(atlas))
		leaf.set_shader_parameter("wind_strength", 0.)
		panel.material_override = leaf
		var grid := preload("res://scripts/world_map_geometry.gd").new()
		var room := preload("res://scripts/roof_reveal_region.gd").new()
		room.interior = AABB(feet - Vector3(1., 0., 1.), Vector3(2., 3., 2.))
		room.cover = AABB(feet + Vector3(-10., 3., -10.), Vector3(20., 4., 20.))
		root.add_child(grid)
		grid.roof_regions.append(room)
		grid.register_roof_leaves(leaf)
		for probe: Array in [
			["roof", 6., 1.6, .48, true, true],
			["slider off", 6., 1.6, 0., true, false],
			["understory", 2., 1.6, .48, true, false],
			["neighbor", 6., 3.8, .48, true, false],
			["above cover", 12., 1.6, .48, true, false],
			["closed", 6., 1.6, .48, false, false],
			["brush", 2., 0., .48, false, true],
			["behind", -2., 0., .48, true, false],
		]:
			var target := feet + Vector3.UP * .9 + offset * float(probe[2])
			camera.position = target + axis * 15.
			camera.look_at(target)
			panel.basis = camera.basis
			panel.position = target + axis * float(probe[1])
			leaf.set_shader_parameter("leaf_opening", Vector4(feet.x, feet.y + .92, feet.z, probe[3]))
			grid.update_cutaway(feet, camera.position, probe[4], 0.)
			for i in 3:
				await RenderingServer.frame_post_draw
			var light := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(light) or absf(light - float(probe[5])) > .02:
				failures.append("Leaf roof %s %s transmitted %.4f" % [variant, probe[0], light])
		# A card may protrude beyond a small section. Only the marked block
		# centre should own it. Its unmarked neighbour must remain visible.
		var target := feet + Vector3.UP * .9 + offset * 4.
		camera.position = target + axis * 15.
		camera.look_at(target)
		var tuft := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = panel.mesh
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(camera.basis, target + axis * 6.))
		tuft.multimesh = mm
		tuft.material_override = leaf
		vp.add_child(tuft)
		panel.hide()
		leaf.set_shader_parameter("leaf_opening", Vector4(feet.x, feet.y + .92, feet.z, .48))
		var saved := room.cover
		room.cover = AABB(target + axis * 6. + Vector3.UP * .4 - Vector3(.1, 0., .1), Vector3(.2, .2, .2))
		for marked in [false, true]:
			mm.set_instance_custom_data(0, Color(0., float(marked), .5, 0.))
			for grouped in [false, true]:
				room.reveal_whole_section = grouped
				grid.update_cutaway(feet, camera.position, true, 0.)
				for i in 3:
					await RenderingServer.frame_post_draw
				var value := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(value) or absf(value - float(marked and grouped)) > .02:
					failures.append("Leaf section mode=%d marked=%s grouped=%s transmitted %.4f" % [mode, marked, grouped, value])
		tuft.free()
		panel.show()
		room.cover = saved
		room.reveal_whole_section = false
		# A map may specify roofs even when its biome has no brush radius.
		var focus := feet + Vector3.UP * .9
		camera.position = focus + axis * 15.
		leaf.set_shader_parameter("leaf_opening", Vector4.ZERO)
		leaf.set_shader_parameter("roof_focus", Vector4(feet.x, feet.y + .92, feet.z, 1.))
		grid.update_cutaway(feet, camera.position, true, 0.)
		for distance: float in [2., 6.]:
			panel.position = focus + axis * distance
			for i in 3:
				await RenderingServer.frame_post_draw
			var value := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(value) or absf(value - (1. if distance > 3. else 0.)) > .02:
				failures.append("Roof-only focus changed brush or failed to open the roof")
		leaf.set_shader_parameter("roof_focus", Vector4.ZERO)
		leaf.set_shader_parameter("leaf_opening", Vector4(feet.x, feet.y + .92, feet.z, .48))
		# At half-time the sweep crosses the centre of this patch. A plain
		# alpha cutoff would remove the whole patch in one frame.
		var centre := feet + Vector3.UP * .9 + offset * 1.4
		camera.position = centre + axis * 15.
		panel.position = centre + axis * 6.
		grid.update_cutaway(feet, camera.position, false)
		grid.update_cutaway(feet, camera.position, true, 0., room.exterior_fade_seconds * .5)
		for i in 3:
			await RenderingServer.frame_post_draw
		var partial := vp.get_texture().get_image()
		var mean := 0.
		for x in range(54, 75):
			for y in range(54, 75):
				mean += partial.get_pixel(x, y).r / 441.
		cases += 1
		if not is_finite(mean) or mean < .25 or mean > .75:
			failures.append("Leaf roof mode %d failed to sweep, mean %.4f" % [mode, mean])
		# An opaque roof texel should blend continuously, without a binary
		# screen-door pattern or any backtracking across the moving rim.
		var intermediate := 0
		var reversals := 0
		for y in range(60, 69):
			var last := 1.
			for x in range(48, 81):
				var value := partial.get_pixel(x, y).r
				if value > .04 and value < .96:
					intermediate += 1
				if value > last + .025:
					reversals += 1
				last = value
		cases += 1
		if reversals > 0 or intermediate < 54:
			failures.append("Leaf rim mode %d had %d reversals, %d blended samples" % [mode, reversals, intermediate])
		# Use a lit receiver and an actual shadow map. The camera opening must
		# leave the shadow on the floor, but a texture hole must pass sunlight.
		var sun := DirectionalLight3D.new()
		vp.add_child(sun)
		sun.basis = camera.basis
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 30.
		var floor_tile := MeshInstance3D.new()
		floor_tile.mesh = panel.mesh
		floor_tile.material_override = StandardMaterial3D.new()
		floor_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vp.add_child(floor_tile)
		floor_tile.basis = camera.basis
		floor_tile.position = centre
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		grid.update_cutaway(feet, camera.position, true, 0.)
		var clear_tile := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		clear_tile.fill(Color.TRANSPARENT)
		for test in ["open", "closed", "cutout"]:
			if test == "closed":
				grid.update_cutaway(feet, camera.position, false)
			if test == "cutout":
				leaf.set_shader_parameter("atlas", ImageTexture.create_from_image(clear_tile))
			for i in 5:
				await RenderingServer.frame_post_draw
			var value := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(value) or (value < .1 if test == "cutout" else value > .025):
				failures.append("Leaf shadow mode %d %s received %.4f" % [mode, test, value])
		panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# An animated attachment can swing outside the wall. Its visual
		# coverage follows the room, but its shadow follows the actual mesh.
		if mode == 2:
			vp.msaa_3d = Viewport.MSAA_4X
		var door := ShaderMaterial.new()
		door.shader = preload("res://materials/world_map_shell_mesh.gdshader")
		panel.material_override = door
		room.reveal_whole_section = true
		panel.reparent(grid, true)
		# Keep the probe in this SubViewport's world.
		grid.reparent(vp, true)
		room.exterior_mesh_paths = [grid.get_path_to(panel), grid.get_path_to(panel)]
		grid.shell_meshes.bind(grid, grid.roof_regions)
		grid.update_cutaway(feet, camera.position, false)
		var sightline := Vector4(centre.x, centre.y, centre.z, 1.)
		for test in ["closed", "approach", "open", "cutout"]:
			if test == "approach":
				grid.shell_meshes.follow_sightlines({room: 1.}, centre)
			if test == "open":
				grid.shell_meshes.follow_sightlines({}, Vector3.ZERO)
				grid.update_cutaway(feet, camera.position, true, 0.)
			if test == "cutout":
				door.set_shader_parameter("source_atlas", ImageTexture.create_from_image(clear_tile))
				door.set_shader_parameter("cutout", .5)
			for i in 5:
				await RenderingServer.frame_post_draw
			var value := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(value) or (value > .025 if test in ["open", "approach"] else value < .1):
				failures.append("Door shadow mode %d %s received %.4f" % [mode, test, value])
		# Every atlas variant must retain a sun shadow
		# when a whole building disappears. Cutout texels still admit light.
		var shell_atlas := ShaderMaterial.new()
		shell_atlas.shader = preload("res://materials/world_map_shell_atlas.gdshader")
		var glass := ShaderMaterial.new()
		glass.shader = preload("res://materials/world_map_shell_glass.gdshader")
		var fade_atlas := ShaderMaterial.new()
		fade_atlas.shader = preload("res://materials/world_map_shell_fade.gdshader")
		for shell_surface: ShaderMaterial in [shell_atlas, glass, fade_atlas]:
			panel.material_override = shell_surface
			grid.shell_meshes.bind(grid, grid.roof_regions)
			grid.update_cutaway(feet, camera.position, false)
			grid.update_cutaway(feet, camera.position, true, 0.)
			for hole in [false, true]:
				if hole:
					shell_surface.set_shader_parameter("source_atlas", ImageTexture.create_from_image(clear_tile))
					shell_surface.set_shader_parameter("cutout", .5)
				for i in 5:
					await RenderingServer.frame_post_draw
				var shadow_sample := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(shadow_sample) or (shadow_sample < .1 if hole else shadow_sample > .025):
					failures.append("Shell shadow %s mode %d hole=%s got %.4f" % [shell_surface.shader.resource_path, mode, hole, shadow_sample])
			shell_surface.set_shader_parameter("source_atlas", null)
			shell_surface.set_shader_parameter("cutout", 0.)
		# With the house fade cleared, hide only the top of an interior
		# ladder. Its shadow must still land on the same white floor.
		grid.update_cutaway(feet, camera.position, false)
		fade_atlas.set_shader_parameter("interior_trim_y", Vector2(-2., -1.))
		panel.set_instance_shader_parameter(&"interior_sightline", Vector4(centre.x, centre.y, centre.z, 1.))
		for i in 5:
			await RenderingServer.frame_post_draw
		var rung_shadow := vp.get_texture().get_image().get_pixel(64, 64).r
		cases += 1
		if not is_finite(rung_shadow) or rung_shadow > .025:
			failures.append("Trim lost shadow in mode %d, got %.4f" % [mode, rung_shadow])
		panel.set_instance_shader_parameter(&"interior_sightline", Vector4.ZERO)
		fade_atlas.set_shader_parameter("interior_trim_y", Vector2.ZERO)
		sun.free()
		floor_tile.free()
		# Facing the white background, an unlit black cap must replace exactly
		# the samples removed from the wall at both endpoints and halfway.
		panel.material_override = shell_atlas
		grid.update_cutaway(feet, camera.position, false)
		for reveal in [0., .5, 1.]:
			if reveal > 0.:
				grid.update_cutaway(feet, camera.position, true, 0., room.exterior_fade_seconds * .5)
			var wall_image: Image
			for is_cap in [false, true]:
				shell_atlas.set_shader_parameter("interior_cap", is_cap)
				for i in 4:
					await RenderingServer.frame_post_draw
				var pic := vp.get_texture().get_image()
				if not is_cap:
					wall_image = pic
					continue
				var peak := 0.
				var mean_wall := 0.
				for y in range(54, 75):
					for x in range(54, 75):
						mean_wall += wall_image.get_pixel(x, y).r / 441.
						peak = maxf(peak, absf(pic.get_pixel(x, y).r + wall_image.get_pixel(x, y).r - 1.))
				cases += 1
				if not is_finite(mean_wall) or absf(mean_wall - reveal) > .06 or peak > .025:
					failures.append("Shell cap mode %d at %.2f mean %.4f error %.4f" % [mode, reveal, mean_wall, peak])
		# A continuously blended exterior needs a full floor under the
		# wall as soon as the first sample opens. Check each pixel, including
		# reversal and the optional correction for overlapping roof surfaces.
		shell_atlas.set_shader_parameter("solid_backing", true)
		var loft_cap := fade_atlas.duplicate() as ShaderMaterial
		loft_cap.set_shader_parameter("interior_cap", true)
		for relief in [0., .66]:
			fade_atlas.set_shader_parameter("overlap_relief", relief)
			loft_cap.set_shader_parameter("overlap_relief", relief)
			for amount: float in [0., .25, .5, 1., .75, 0.]:
				for receiver: ShaderMaterial in [fade_atlas, shell_atlas, loft_cap]:
					panel.material_override = receiver
					panel.set_instance_shader_parameter(&"building_opening", amount)
					for i in 4:
						await RenderingServer.frame_post_draw
					var patch := vp.get_texture().get_image()
					var expected := 1. - (1. - amount) * (1. - float(relief) * amount)
					if receiver == shell_atlas:
						expected = float(amount == 0.)
					elif receiver == loft_cap:
						expected = 1. - amount * (1. - float(relief) * (1. - amount))
					var error_max := 0.
					for y in range(54, 75):
						for x in range(54, 75):
							var value := patch.get_pixel(x, y).r
							error_max = maxf(error_max, absf(value - expected)) if is_finite(value) else INF
					cases += 1
					if error_max > .025:
						failures.append("Shell fade %s mode %d at %.2f error %.4f" % [receiver.shader.resource_path, mode, amount, error_max])
		panel.material_override = door
		door.set_shader_parameter("cutout", 0.)
		door.set_shader_parameter("tint", Color.BLACK)
		# Upstairs the same door can divide two rooms. Clear only the
		# projected player, even if the door also vanishes from downstairs.
		grid.update_cutaway(feet, camera.position, false)
		var upstairs := preload("res://scripts/roof_reveal_region.gd").new()
		upstairs.reveal_whole_section = true
		upstairs.interior_mesh_paths = [grid.get_path_to(panel)]
		fade_atlas.set_shader_parameter("overlap_relief", 0.)
		for partition: ShaderMaterial in [fade_atlas, door]:
			panel.material_override = partition
			grid.shell_meshes.bind(grid, [room, upstairs])
			for trial in [[centre, .5, .45], [centre, 1., .9], [centre + offset * 2., 1., 0.],
					[centre + axis * 7., 1., 0.], [centre, 1., .9]]:
				grid.shell_meshes.sync([upstairs], [float(trial[1])])
				grid.shell_meshes.follow_sightlines({}, trial[0])
				for i in 4:
					await RenderingServer.frame_post_draw
				var sample_r := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(sample_r) or absf(sample_r - trial[2]) > .025:
					failures.append("Interior mode %d %s expected %.2f got %.4f" % [mode, partition.shader.resource_path, trial[2], sample_r])
			if partition == fade_atlas:
				# Move the authored local Y range past the same sample. A closed
				# panel should leave a stronger top rail than its centre.
				for probe in [[Vector2(-1., 1.), .8064], [Vector2(-2., -.04), .432],
						[Vector2(1., -1.), .9]]:
					partition.set_shader_parameter("interior_panel_y", probe[0])
					for i in 4:
						await RenderingServer.frame_post_draw
					var panel_r := vp.get_texture().get_image().get_pixel(64, 64).r
					cases += 1
					if not is_finite(panel_r) or absf(panel_r - probe[1]) > .025:
						failures.append("Door trace mode %d at %s got %.4f" % [mode, probe[0], panel_r])
				partition.set_shader_parameter("interior_panel_y", Vector2(-2., -.04))
				grid.shell_meshes.follow_sightlines({}, centre - Vector3.UP * .69)
				for i in 4:
					await RenderingServer.frame_post_draw
				var eye_r := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(eye_r) or absf(eye_r - .9) > .025:
					failures.append("Door rail covered the face in mode %d" % mode)
				grid.shell_meshes.sync([room, upstairs], [.8, .2])
				grid.shell_meshes.follow_sightlines({}, centre)
				for i in 4:
					await RenderingServer.frame_post_draw
				var floor_r := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(floor_r) or absf(floor_r - .8) > .025:
					failures.append("Panel trace obstructed the storey handoff in mode %d" % mode)
				partition.set_shader_parameter("interior_panel_y", Vector2.ZERO)
				# A ladder shared with the loft keeps its foot but loses the top
				# when the supporting wall opens. No bright rung at handoff.
				for rung in [[Vector2(1., 2.), 0., 1., 0.], [Vector2(-2., -1.), 0., 1., 1.],
						[Vector2(-2., -1.), 0., .4, .4], [Vector2(-2., -1.), .6, .4, 1.],
						[Vector2(-2., -1.), 0., 0., 0.], [Vector2(-2., 2.), 0., 1., .5],
						[Vector2(1., -1.), 0., 1., 0.]]:
					partition.set_shader_parameter("interior_trim_y", rung[0])
					grid.shell_meshes.sync([room, upstairs], [float(rung[1]), float(rung[2])])
					grid.shell_meshes.follow_sightlines({}, centre + offset * 2.)
					for i in 4:
						await RenderingServer.frame_post_draw
					var rung_r := vp.get_texture().get_image().get_pixel(64, 64).r
					cases += 1
					if not is_finite(rung_r) or absf(rung_r - rung[3]) > .025:
						failures.append("Interior trim mode %d at %s got %.4f" % [mode, rung, rung_r])
				partition.set_shader_parameter("interior_trim_y", Vector2.ZERO)
			grid.shell_meshes.sync([room], [1.])
			cases += 1
			if panel.get_instance_shader_parameter(&"interior_sightline") != Vector4.ZERO or panel.get_instance_shader_parameter(&"building_opening") != 1.:
				failures.append("Interior state leaked across a floor change")
		grid.shell_meshes.bind(grid, grid.roof_regions)
		var sibling := MeshInstance3D.new()
		sibling.mesh = panel.mesh
		sibling.material_override = door
		grid.add_child(sibling)
		grid.update_cutaway(feet, camera.position, false)
		for hidden in [true, false]:
			var origin := centre if hidden else centre + axis * 7.
			grid.shell_meshes.follow_sightlines({room: 1.}, origin)
			for i in 3:
				await RenderingServer.frame_post_draw
			var transmission := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if absf(transmission - float(hidden)) > .02 or sibling.get("instance_shader_parameters/building_sightline") != Vector4.ZERO:
				failures.append("Door sightline mode %d hidden=%s got %.4f" % [mode, hidden, transmission])
		var east := preload("res://scripts/roof_reveal_region.gd").new()
		east.exterior_mesh_paths = [grid.get_path_to(sibling)]
		grid.shell_meshes.bind(grid, [room, east])
		grid.shell_meshes.follow_sightlines({room: 1., east: 1.}, centre)
		cases += 1
		if panel.get_instance_shader_parameter(&"building_sightline") != sightline or sibling.get_instance_shader_parameter(&"building_sightline") != sightline:
			failures.append("The two doors did not clear together at the midpoint")
		grid.shell_meshes.follow_sightlines({east: 1.}, centre)
		cases += 1
		if panel.get_instance_shader_parameter(&"building_sightline") != Vector4.ZERO or sibling.get_instance_shader_parameter(&"building_sightline") != sightline:
			failures.append("Wrong door restored on leaving the alley")
		var third := preload("res://scripts/roof_reveal_region.gd").new()
		third.exterior_mesh_paths = [grid.get_path_to(panel), grid.get_path_to(sibling)]
		grid.shell_meshes.bind(grid, [room, east, third])
		grid.shell_meshes.follow_sightlines({room: .3, third: .75, east: 1.}, centre)
		cases += 1
		if panel.get_instance_shader_parameter(&"building_sightline").w != .75 or sibling.get_instance_shader_parameter(&"building_sightline").w != 1.:
			failures.append("Shared junction doors lost the stronger of the active sightlines")
		grid.shell_meshes.follow_sightlines({}, Vector3.ZERO)
		for state: Array in [[true, .5, .5], [false, .25, .25], [true, .75, 1.], [false, 1., 0.]]:
			var pos := feet + Vector3.RIGHT * (.95 if state[0] else 1.2)
			grid.update_cutaway(pos, camera.position, true, 0., room.exterior_fade_seconds * float(state[1]))
			for i in 4:
				await RenderingServer.frame_post_draw
			var pic := vp.get_texture().get_image()
			# A stippled door can pass a mean-only check while leaving black
			# and white dots. Require uniform transmission across the patch.
			var peak := 0.
			for y in range(54, 75):
				for x in range(54, 75):
					var value := pic.get_pixel(x,y).r
					peak = maxf(peak, absf(value - float(state[2]))) if is_finite(value) else INF
			cases += 1
			if peak > .025 or sibling.get("instance_shader_parameters/building_opening") != 0.:
				failures.append("Door mode %d maximum pixel error %.4f at %.2f opening" % [mode, peak, state[2]])
		# Draw a late translucent receiver behind the door, then in front.
		# Only the open core should let the rear layer show through.
		var late := StandardMaterial3D.new()
		late.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		late.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		late.albedo_color = Color(0., 1., 0., .75)
		late.render_priority = 1
		sibling.material_override = late
		sibling.basis = panel.basis
		for probe: Array in [[-1., false, Vector2.ZERO], [-1., true, Vector2(.25, 1.)], [1., false, Vector2(0., .75)]]:
			sibling.position = panel.position + axis * float(probe[0])
			grid.update_cutaway(feet, camera.position, probe[1], 0.)
			for i in 4:
				await RenderingServer.frame_post_draw
			var pixel := vp.get_texture().get_image().get_pixel(64, 64)
			var rg := Vector2(pixel.r, pixel.g)
			cases += 1
			if not rg.is_finite() or rg.distance_to(probe[2]) > .035:
				failures.append("Door depth mode %d probe %s got %s" % [mode, probe, rg])
		sibling.hide()
		grid.update_cutaway(feet, camera.position, true, 0.)
		grid.reset_cutaway_materials()
		cases += 1
		if mode == 2:
			vp.msaa_3d = Viewport.MSAA_2X
		if panel.get("instance_shader_parameters/building_opening") != 0.:
			failures.append("Door remained hidden after material reset")
		panel.reparent(vp, true)
		if leaf.get_shader_parameter("roof_min") != Vector4.ZERO:
			failures.append("Stale roof after material reset")
		grid.free()
	# Even without stencil, only a marked crown should clear both shoulders.
	# At 4 m across, the full aperture ends before a neighbouring leaf at .78 m.
	panel.mesh.size = Vector2(3., 3.)
	var crown_focus := feet + Vector3.UP * .92
	camera.position = crown_focus + axis * 15.
	camera.look_at(crown_focus)
	panel.basis = camera.basis
	for marked in [false, true]:
		var crown := ShaderMaterial.new()
		crown.shader = Shader.new()
		var flag := "\n#define GAF_PORTABLE_CROWN" if marked else ""
		crown.shader.code = preload("res://materials/world_map_leaves.gdshader").code.replace(
			"shader_type spatial;", "shader_type spatial;\n#define GAF_PORTABLE_LEAF_LAMP" + flag)
		crown.set_shader_parameter("atlas", ImageTexture.create_from_image(atlas))
		crown.set_shader_parameter("wind_strength", 0.)
		panel.material_override = crown
		for probe: Array in [["front", 3., .48], ["behind", -3., .48], ["off", 3., 0.]]:
			panel.position = crown_focus + axis * float(probe[1])
			crown.set_shader_parameter("leaf_opening", Vector4(feet.x, feet.y + .92, feet.z, probe[2]))
			for i in 3:
				await RenderingServer.frame_post_draw
			var image := vp.get_texture().get_image()
			for dx: int in [-25, -16, 0, 16, 25]:
				var clear: bool = probe[0] == "front" and (dx == 0 or (marked and absi(dx) == 16))
				var light := image.get_pixel(64 + dx, 64).r
				cases += 1
				if not is_finite(light) or absf(light - float(clear)) > .02:
					failures.append("Crown %s %s at %d returned %.4f" % [marked, probe[0], dx, light])
			# Sample the projected top corners of a block head, a boot and
			# the intact leaves beyond both. The viewport spans 4 m / 129 px.
			for point: Vector2i in [Vector2i(-9, -32), Vector2i(9, -32), Vector2i(6, 28),
					Vector2i(0, -43), Vector2i(0, 39)]:
				var open_body: bool = marked and probe[0] == "front" and absi(point.y) <= 32
				var value := image.get_pixelv(Vector2i(64, 64) + point).r
				cases += 1
				if not is_finite(value) or absf(value - float(open_body)) > .02:
					failures.append("Crown %s %s body %s returned %.4f" % [marked, probe[0], point, value])
	panel.mesh.size = Vector2(2., 2.)
	# A marked branch keeps its leaf coverage. Only the part of the proxy
	# that is deeper than this branch may change the rendered colour.
	if preload("res://scripts/world_map_canopy_player_cue.gd").supported():
		var tree := ShaderMaterial.new()
		tree.shader = Shader.new()
		tree.shader.code = preload("res://materials/world_map_leaves.gdshader").code.replace(
			"shader_type spatial;", "shader_type spatial;\n#define GAF_PORTABLE_LEAF_LAMP\n#define GAF_GROVE_PLAYER_CUE")
		tree.set_shader_parameter("atlas", ImageTexture.create_from_image(atlas))
		tree.set_shader_parameter("wind_strength", 0.)
		tree.set_shader_parameter("leaf_opening", Vector4(feet.x, feet.y + .92, feet.z, .48))
		panel.material_override = tree
		var body := MeshInstance3D.new()
		body.mesh = QuadMesh.new()
		vp.add_child(body)
		body.basis = camera.basis
		body.position = feet + Vector3.UP * .9
		camera.position = body.position + axis * 15.
		# Use the actual two-pass actor. White is exposed skin, black is
		# foliage or masonry. Only a branch in front can tint the actor.
		var skin := StandardMaterial3D.new()
		skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		body.material_override = skin
		var outline := preload("res://scripts/world_map_canopy_player_cue.gd").new()
		vp.add_child(outline)
		outline.weight = 1.
		outline.cue_tint = Vector3.ONE * 6.
		outline._build([[body, 0, null, skin]], [body])
		var cue := outline._cue_materials[0]
		const BLUE_RED := .03 * 6. * .52
		for probe: Array in [["opening", 3., 0., 0., 1.], ["branch", 3., 1., 0., 0.],
				["covered", 3., 1., 1., BLUE_RED], ["behind", -3., 1., 1., 1.], ["restore", 3., 0., 0., 1.]]:
			panel.position = body.position + axis * float(probe[1])
			tree.set_shader_parameter("tree_cue", probe[2])
			cue.set_shader_parameter("cue_weight", probe[3])
			for i in 3:
				await RenderingServer.frame_post_draw
			var light := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(light) or absf(light - float(probe[4])) > .01:
				failures.append("Tree stencil %s returned %.4f" % [probe[0], light])
		# A transparent source pixel may be backed by a dense neighborhood.
		# Closing it must never mark exposed skin in front of the branch.
		var hole := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		hole.fill(Color.TRANSPARENT)
		var clear := ImageTexture.create_from_image(hole)
		var dense := ImageTexture.create_from_image(atlas)
		tree.set_shader_parameter("atlas", clear)
		tree.set_shader_parameter("tree_cue", 1.)
		cue.set_shader_parameter("cue_weight", 1.)
		for probe: Array in [["off", 3., 0., dense, 1.], ["front", 3., 1., dense, BLUE_RED],
				["rear", -3., 1., dense, 1.], ["sparse", 3., 1., clear, 1.]]:
			panel.position = body.position + axis * float(probe[1])
			tree.set_shader_parameter("cue_leaf_fill", probe[2])
			tree.set_shader_parameter("cue_leaf_mips", probe[3])
			for i in 3:
				await RenderingServer.frame_post_draw
			var red := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(red) or absf(red - float(probe[4])) > .01:
				failures.append("Crown gap %s returned %.4f" % [probe[0], red])
		tree.set_shader_parameter("cue_leaf_fill", 0.)
		tree.set_shader_parameter("atlas", dense)
		var wall := MeshInstance3D.new()
		wall.mesh = QuadMesh.new()
		wall.basis = camera.basis
		vp.add_child(wall)
		var stone := ShaderMaterial.new()
		stone.shader = CUTAWAY
		wall.material_override = stone
		tree.set_shader_parameter("tree_cue", 1.)
		cue.set_shader_parameter("cue_weight", 1.)
		for msaa in [Viewport.MSAA_DISABLED, Viewport.MSAA_2X]:
			vp.msaa_3d = msaa
			for probe: Array in [
				["tree behind player", -3., 2., 1., 0.],
				["tree nearest", 3., 2., 1., BLUE_RED],
				["solid wall", 3., 5., 1., 0.],
				["opening", 3., 5., .75, .25 * BLUE_RED],
				["half", 3., 5., .5, .5 * BLUE_RED],
				["clearing", 3., 5., .25, .75 * BLUE_RED],
				["open", 3., 5., 0., BLUE_RED],
				["close", 3., 5., 1., 0.],
			]:
				panel.position = body.position + axis * float(probe[1])
				wall.position = body.position + axis * float(probe[2])
				stone.set_shader_parameter("albedo_tint", Color(0., 0., 0., probe[3]))
				for i in 3:
					await RenderingServer.frame_post_draw
				var light := vp.get_texture().get_image().get_pixel(64, 64).r
				cases += 1
				if not is_finite(light) or absf(light - float(probe[4])) > .005:
					failures.append("Layered branch %s MSAA %d returned %.4f" % [probe[0], msaa, light])
	print("CUTAWAY_GPU cases=", cases, " failures=", failures)
	vp.free()
	quit(int(not failures.is_empty()))
