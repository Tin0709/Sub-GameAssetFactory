extends SceneTree
## Render The Creek on Mobile with a fixed orthographic arm. Zoom alone
## must bring in the grass over distant steps. Use 960 x 540 or above.
const Review = preload("review_color.gd")
var issues: Array[String] = []

func _initialize():
	run.call_deferred()

func settle(frames: int):
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw

func capture(w, strength: float) -> Image:
	for mat in [w.valley.mat, w.valley.park]:
		mat.set_shader_parameter("mantle", strength)
	await settle(8)
	var image: Image = Review.capture(root)
	image.convert(Image.FORMAT_RGB8)
	var size := image.get_size()
	# Exclude the player. Watch the terraces behind the path.
	return image.get_region(Rect2i(size.x / 4, size.y / 10, size.x / 2, size.y / 3))

func compare(w, strength: float, expected: bool, label: String):
	# Estimate residual noise on this view before toggling the effect.
	var base := await capture(w, 0.)
	var ref_image := await capture(w, 0.)
	var test := await capture(w, strength)
	var noise: float = base.compute_image_metrics(ref_image, false).mean
	var response: float = test.compute_image_metrics(ref_image, false).mean
	print("STEP ", label, " noise=", noise, " delta=", response)
	if expected and response < noise * 2. + .06:
		issues.append("Missing zoom response at " + label)
	if not expected and response > noise * 2. + .03:
		issues.append("Unexpected recolouring at " + label)

func run():
	if RenderingServer.get_rendering_device() == null:
		push_error("Run with a graphics device")
		quit(1)
		return
	change_scene_to_file("res://scenes/dev/world/World.tscn")
	await scene_changed
	var w = current_scene
	await settle(18)
	w.get_node("Interface").hide()
	w.grass_panel.action("Mặc định")
	w.set_hour(720)
	w.teleport(-379., 170.)
	w.street.zoom = 1.52
	await settle(42)
	w.process_mode = Node.PROCESS_MODE_DISABLED
	var strength: float = w.valley.mat.get_shader_parameter("mantle")
	var span: float = w.camera.size
	if w.camera.projection != Camera3D.PROJECTION_ORTHOGONAL or strength <= 0.:
		issues.append("Expected gameplay lens and active banks")
	await compare(w, strength, true, "wide")
	w.camera.size = span * .36
	await compare(w, strength, false, "close")
	w.camera.size = span
	w.grass_panel.paint.value = 0.
	await compare(w, strength, false, "print off")
	w.grass_panel.paint.value = 1.
	await compare(w, strength, true, "restored")
	print("STEP faults ", issues)
	quit(int(not issues.is_empty()))
