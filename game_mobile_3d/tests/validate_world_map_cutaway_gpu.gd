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
			]:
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
		["outside volume", 1.6, 18., 1., 0.],
		["restored", 1.6, 6., 0., 0.],
	]:
		var target := feet + Vector3.UP * .9 + offset * float(probe[1])
		camera.position = target + roof_axis * 30.
		camera.look_at(target)
		panel.basis = camera.basis
		panel.position = target + roof_axis * float(probe[2])
		material.set_shader_parameter("roof_min", Vector4(feet.x - 10., feet.y + 3., feet.z - 10., probe[3]))
		for i in 3:
			await RenderingServer.frame_post_draw
		var light := vp.get_texture().get_image().get_pixel(64, 64).r
		cases += 1
		if not is_finite(light) or absf(light - float(probe[4])) > .02:
			failures.append("Roof %s transmitted %.4f" % [probe[0], light])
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
		# At half-time the sweep crosses the centre of this patch. A plain
		# alpha cutoff would remove the whole patch in one frame.
		var centre := feet + Vector3.UP * .9 + offset * 1.4
		camera.position = centre + axis * 15.
		panel.position = centre + axis * 6.
		grid.update_cutaway(feet, camera.position, false)
		grid.update_cutaway(feet, camera.position, true, 0., .1)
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
		grid.reset_cutaway_materials()
		if leaf.get_shader_parameter("roof_min") != Vector4.ZERO:
			failures.append("Stale roof after material reset")
		grid.free()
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
		var cue := ShaderMaterial.new()
		cue.shader = preload("res://materials/world_map_canopy_player_cue.gdshader")
		cue.set_shader_parameter("cue_tint", Vector3.ONE * 6.)
		cue.render_priority = 21
		body.material_override = cue
		for probe: Array in [["opening", 3., 0., 0., 1.], ["branch", 3., 1., 0., 0.],
				["covered", 3., 1., 1., .03 * 6. * .52], ["behind", -3., 1., 1., 0.], ["restore", 3., 0., 0., 1.]]:
			panel.position = body.position + axis * float(probe[1])
			tree.set_shader_parameter("tree_cue", probe[2])
			cue.set_shader_parameter("cue_weight", probe[3])
			for i in 3:
				await RenderingServer.frame_post_draw
			var light := vp.get_texture().get_image().get_pixel(64, 64).r
			cases += 1
			if not is_finite(light) or absf(light - float(probe[4])) > .01:
				failures.append("Tree stencil %s returned %.4f" % [probe[0], light])
	print("CUTAWAY_GPU cases=", cases, " failures=", failures)
	vp.free()
	quit(int(not failures.is_empty()))
