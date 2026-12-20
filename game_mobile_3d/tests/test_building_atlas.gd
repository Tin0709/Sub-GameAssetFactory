extends SceneTree
## MSAA can shade a pixel centre beyond a covered face. A green strip in
## a magenta atlas makes a neighbouring texel unambiguous, even mid-fade.
const Atlas = preload("res://scripts/building_atlas.gd")
const SIZE := Vector2i(2048, 32)
const TILE := Rect2i(2000, 8, 16, 16)
var failures: Array[String] = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func strips() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	check(Atlas.begin_surface(tool, SIZE), "atlas size")
	var corners := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]
	for i in 7:
		var lo := Vector2(TILE.position) / Vector2(SIZE)
		var hi := Vector2(TILE.end) / Vector2(SIZE)
		Atlas.set_face(tool, lo, hi, Vector2(lo.x, hi.y), SIZE)
		for p: Vector2 in corners:
			tool.set_uv(lo + p * (hi - lo))
			tool.set_color(Color(.6, .8, 1.))
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(-.82 + i * .25 + p.x * .14, -.6 + p.y * 1.2, -2.))
	tool.index()
	return tool.commit()


func run() -> void:
	var lo := Vector2(1391.99, 0.) / Vector2(SIZE)
	var hi := Vector2(1407.99, 15.969) / Vector2(SIZE)
	check(Atlas.face_texels(lo, hi, lo, SIZE) == Color(1393, 1, 1408, 16), "quantized UV")
	var dot_uv := Vector2(.9999, .49)
	check(Atlas.face_texels(dot_uv, dot_uv, dot_uv, SIZE) == Color(2048, 16, 2048, 16), "single texel")
	check(Atlas.face_texels(Vector2.ZERO, Vector2.ONE, Vector2.ZERO, Vector2i(4096, 256)) == Color(1, 1, 4096, 256), "large atlas")
	check(Atlas.face_texels(Vector2.INF, hi, lo, SIZE).a == 0., "invalid UV")
	var mesh := strips()
	check(mesh.surface_get_array_len(0) == 28, "shared quad corners")
	if RenderingServer.get_rendering_device() != null:
		await render(mesh)
	else:
		print("Headless geometry checks only")
	print("SHELL_ATLAS failures=", failures)
	quit(int(not failures.is_empty()))


func render(mesh: ArrayMesh) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(129, 129)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color.BLACK
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	camera.environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	vp.add_child(camera)
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	panel.rotation.z = .19
	vp.add_child(panel)
	var pixels := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	pixels.fill(Color.MAGENTA)
	pixels.fill_rect(TILE, Color.GREEN)
	var atlas := ImageTexture.create_from_image(pixels)
	for shader in [preload("res://materials/world_map_shell_fade.gdshader"),
			preload("res://materials/world_map_shell_atlas.gdshader"),
			preload("res://materials/world_map_shell_glass.gdshader")]:
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("source_atlas", atlas)
		material.set_shader_parameter("glow", Color.WHITE)
		panel.material_override = material
		for aa in [Viewport.MSAA_2X, Viewport.MSAA_4X]:
			vp.msaa_3d = aa
			for opening: float in [0., .45, 1.]:
				panel.set_instance_shader_parameter("building_opening", opening)
				for guard in [false, true]:
					material.set_shader_parameter("guard_atlas", guard)
					for i in 3:
						await RenderingServer.frame_post_draw
					var img := vp.get_texture().get_image()
					var leak := 0
					var lit := 0
					for y in img.get_height():
						for x in img.get_width():
							var c := img.get_pixel(x, y)
							if c.r > .08:
								leak += 1
							if c.g > .05:
								lit += 1
					var label := "%s aa=%d opening=%s guarded=%s" % [shader.resource_path.get_file(), aa, opening, guard]
					print(label, " leak=", leak, " lit=", lit)
					if guard:
						check(leak == 0, label + " bleed")
						check(lit == 0 if opening == 1. else lit > 600, label + " coverage")
