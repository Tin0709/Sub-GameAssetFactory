extends RefCounted
## A single scene-linear metering path. Retain the camera's existing filmic
## curve and valley fog. Only the optional halo replaces the stock glow.
const Meter=preload("res://scripts/world_map_local_exposure.gd")
const Profile=preload("res://scripts/world_map_showcase.gd")
var effect:CompositorEffect
var stack:Compositor
var lens:Camera3D
var halo=false
var fallback=false
var normal_glow=false
const Woods=preload("res://assets/graphics/biomes/forest_reference.tres")
var edge_weight=0.

func install(camera:Camera3D,args:PackedStringArray):
	if "stock_meter" in args:return
	# Keep the portable path on device pending capture on target hardware.
	var soft="soft_meter" in args or (OS.has_feature("editor") and OS.has_feature("pc") and "meter" not in args and "halo" not in args)
	if not soft and not ("meter" in args or "halo" in args):return
	if "raw" in args or "albedo" in args or camera.compositor!=null:return
	if RenderingServer.get_current_rendering_method()!="mobile":return
	var device=RenderingServer.get_rendering_device()
	if device==null:return
	var flags=RenderingDevice.TEXTURE_USAGE_COLOR_ATTACHMENT_BIT|RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	if not device.texture_is_format_supported_for_usage(RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,flags):return
	lens=camera
	halo="halo" in args or soft
	effect=Meter.new()
	# Match WorldMap's scene-linear edge search, inside the same
	# compositor. The 2D HUD and navigation layers stay pixel sharp.
	if camera.get_viewport().screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED:
		var edge=Woods.display_edge_strength
		if "forest_edges" in args:edge_weight=edge
		elif "light_edges" in args or (soft and "crisp_edges" not in args):edge_weight=edge*.57
	effect.set_review_strength(Profile.LOCAL_EXPOSURE_STRENGTH)
	if halo:
		if soft:
			effect.set_air_bloom_response(.33)
			effect.set_bloom_prefilter(.72)
			effect.set_air_bloom_spread(.82)
			effect.set_review_strength(.103)
		effect.set_coherent_bloom_source(true)
		effect.set_bloom_local_response(Profile.DEFAULT_BLOOM_LOCAL_RESPONSE)
		effect.set_air_bloom(true)
	stack=Compositor.new()
	stack.compositor_effects=[effect]
	lens.compositor=stack

func apply(enabled:bool):
	if not effect:return
	effect.enabled=enabled and not fallback
	if effect.enabled:effect.set_scene_edges(edge_weight,lens.environment.tonemap_exposure)
	normal_glow=lens.environment.glow_enabled
	if effect.enabled and halo:lens.environment.glow_enabled=false

func inspect():
	if effect==null or fallback or effect.failure().is_empty():return
	fallback=true
	effect.enabled=false
	if halo:lens.environment.glow_enabled=normal_glow
	push_warning("Creek exposure fallback: "+effect.failure())

func close():
	if effect==null:return
	var old=effect
	old.enabled=false
	if is_instance_valid(lens) and lens.compositor==stack:lens.compositor=null
	stack=null
	effect=null
	if OS.is_debug_build():print("METER ",old.snapshot())
	RenderingServer.call_on_render_thread(func():old.release_on_render_thread())
