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
var cutting=false
var tracking=false

# A conservative clearance test for the moving brush. The orthographic eye
# is 25 m away with an 8 m near extension. Test the 16 m neighbourhood
# along that segment, including lateral branch reach and the entire rim.
var tops:=PackedFloat32Array()
var first:=Vector2i.ZERO
var shape:=Vector2i.ZERO

func index_trees(valley):
	if not cutting:return
	first=Vector2i((Vector2(valley.offset)/16.).floor())-Vector2i.ONE
	shape=Vector2i((Vector2(valley.offset+valley.span)/16.).ceil())+Vector2i.ONE-first
	tops.resize(shape.x*shape.y)
	tops.fill(-INF)
	for stand:Dictionary in valley.flora.catalog.values():
		for kind:int in stand:
			if kind==preload("grove.gd").OUTCROP:continue
			for tree:Transform3D in stand[kind]:
				var cell:=Vector2i(floori(tree.origin.x/16.),floori(tree.origin.z/16.))-first
				var height:=tree.origin.y+tree.basis.y.y*14.+1.
				var idx:=cell.y*shape.x+cell.x
				tops[idx]=maxf(height,tops[idx])

func has_cover(pos:Vector3,arm:Vector3)->bool:
	if tops.is_empty():return true
	for step in 4:
		var point:=pos+arm*(step*9.+3.)
		var cell:=Vector2i(floori(point.x/16.),floori(point.z/16.))-first
		for z in range(maxi(0,cell.y-1),mini(shape.y,cell.y+2)):
			for x in range(maxi(0,cell.x-1),mini(shape.x,cell.x+2)):
				if tops[z*shape.x+x]>point.y-9.:return true
	return false

func track(pos:Vector3,lead:Vector3,active:bool):
	if not cutting or not effect or not effect.enabled:return
	if active:active=has_cover(pos,lens.global_basis.z)
	if tracking or active:effect.frame(lens,pos,lead,active)
	tracking=active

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
	# Match WorldMap's scene-linear edge search, inside the same
	# compositor. The 2D HUD and navigation layers stay pixel sharp.
	if camera.get_viewport().screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED:
		var edge=Woods.display_edge_strength
		if "forest_edges" in args:edge_weight=edge
		elif "light_edges" in args or (soft and "crisp_edges" not in args):edge_weight=edge*.57
	cutting=edge_weight>0. and "tight_walk" not in args and "sharp_rim" not in args and (
		soft or "veil" in args or "weave" in args or "wide_rim" in args)
	effect=preload("crown_meter.gd").new() if cutting else Meter.new()
	if cutting and "veil" not in args:
		effect.adaptive=1. if "weave" in args else 2.
		effect.power=.93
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
