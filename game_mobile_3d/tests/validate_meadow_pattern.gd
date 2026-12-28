extends SceneTree
## Pixel-level repeat and anchoring checks for both meadow renderers.
## Run with the Mobile renderer, not Godot's headless dummy rasterizer.
const EDGE := 512
const TILE := 128
const CODE := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D page_ink : filter_nearest_mipmap, repeat_enable;
uniform vec2 origin;
#include "res://materials/meadow_paint.gdshaderinc"
void fragment(){
    vec2 xz=(UV-.5)*32.+origin;
    COLOR=vec4(turf_ink(page_ink,xz,0.).rgb,1.);
}"""
var view := SubViewport.new()
var ink := ShaderMaterial.new()

func _initialize() -> void:
	run.call_deferred()

func sample_print(varied: bool, origin: Vector2) -> Image:
	ink.set_shader_parameter("varied_turf", varied)
	ink.set_shader_parameter("origin", origin)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func mean_change(a: Image, b: Image, offset: Vector2i) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	# The odd stride varies the sample phase relative to the texel grid.
	for y in range(maxi(0, -offset.y), mini(EDGE, EDGE - offset.y), 3):
		for x in range(maxi(0, -offset.x), mini(EDGE, EDGE - offset.x), 3):
			var delta := a.get_pixel(x, y) - b.get_pixel(x + offset.x, y + offset.y)
			sum += Vector3(delta.r, delta.g, delta.b).abs()
			count += 1
	return sum / count

func run() -> void:
	if RenderingServer.get_rendering_device() == null:
		push_error("Requires a rendering device")
		quit(1)
		return
	view.size = Vector2i(EDGE, EDGE)
	view.disable_3d = true
	root.add_child(view)
	var rect := ColorRect.new()
	rect.size = Vector2(view.size)
	ink.shader = Shader.new()
	ink.shader.code = CODE
	var motifs := preload("res://scripts/meadow_motifs.gd").new()
	var fine := motifs.bake().get_image().get_data()
	var grouped := motifs.bake(true)
	var broad := grouped.get_image().get_data()
	var changed := 0
	for i in fine.size():
		if fine[i] != broad[i]:
			if i%4 != 2:
				push_error("Grass style changed the patch, wear or gravel channel")
				quit(1)
				return
			changed += 1
	print("Shoot bytes incl. mips ", changed)
	ink.set_shader_parameter("page_ink", grouped)
	rect.material = ink
	view.add_child(rect)
	await process_frame
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var initial := view.get_texture().get_image()
	var old := await sample_print(false, Vector2.ZERO)
	var varied := await sample_print(true, Vector2.ZERO)
	var moved := await sample_print(true, Vector2(3., 2.))
	var stable := mean_change(moved, varied, Vector2i(48, 32))
	var defaults := mean_change(initial, varied, Vector2i.ZERO)
	var ok := changed > 0 and broad == motifs.bake(true).get_image().get_data()
	ok = ok and stable.length() < .001 and defaults.length() < .001
	print("Camera overlap ", stable, " default vs enabled ", defaults)
	for tile in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, -1), Vector2i(2, 1)]:
		var offset: Vector2i = tile * TILE
		var before := mean_change(old, old, offset)
		var after := mean_change(varied, varied, offset)
		print("Print offset ", offset, " original ", before, " varied ", after)
		ok = ok and before.length() < .001 and after.x > .08 and after.y > .04 and after.z > .004
	quit(0 if ok else 1)
