extends Node
## Owns an original phase bridge, never light/materials or source assets.
const REFERENCE_PATH := "res://scenes/dev/actions_stuff_research/overworld_fidelity_v001/graphics_review_v001/local_exposure_v001/local_exposure_effect.gd"
const SOURCE_REFERENCE_PATH := "res://scripts/world_map_source_reference.gd"
const DepthDiffusion := preload("res://scripts/world_map_depth_diffusion.gd")
const PROFILE="godot_lab/world_map_unified_showcase_v001/native_exposure_transfer_v001/parameters_v002.private.json"
const SHA="c82d5489028813cdd1a2061d845fabca43789112e2a96e67dfe8eba80f8c71a3"
var showcase:Node
var REFERENCE: Script
var _source_reference: Script
var requested:=true
var active:=false
# The normal exposure setup spans three rendered frames. A suspended viewport
# or a detached compositor must never hold a manual time selection indefinitely.
const HOUR_PREPARE_LIMIT := 8
var _preparation_deadline := -1
var edge_softening: bool:
 get: return showcase != null and showcase._lighting_scale(&"display_edge_strength") > 0.
var source_order:=false
var source_order_toggle:CheckButton
func set_source_order(value:bool)->void:
 source_order=value;refresh()
func set_edge_softening(value: bool) -> void:
 if showcase != null:
  showcase.set_lighting_scale(&"display_edge_strength", 1. if value else 0.)
var last_error:=""
var toggle:CheckButton
var source_toggle:CheckButton
var _profile_path:=""
var _profile_sha:=""
var _verified:=false
var _native:CompositorEffect
var _reference_programs: RefCounted
var _reference_programs_unclaimed := false
var _effect:CompositorEffect
var _compositor:Compositor
var _environment:Environment
var _saved:Dictionary={}
var _saved_strength:=.12
var _grade_owned:=false
var _saved_grade:=false
static func phase_weight(time:float)->float:
 if not is_finite(time):return 0.
 var h:=fposmod(time,24.)
 return 1.-smoothstep(7.,12.,h)if h<=12. else smoothstep(12.,16.5,h)
func setup(value:Node)->void:
 showcase=value;process_priority=25;_saved_strength=showcase.LOCAL_EXPOSURE_STRENGTH
 if not OS.has_feature("editor"):return
 var root:=OS.get_environment("MD2_RESEARCH_ROOT")
 if root.is_empty():root="C:/Users/ADMIN/Desktop/MD2 Research"
 var profile=showcase.level.get("biome_graphics")
 var relative_path: String=PROFILE
 _profile_sha=SHA
 if profile!=null and profile.use_forest_reference:
  relative_path=profile.finish_reference_path
  _profile_sha=profile.finish_reference_sha256
 _profile_path=root.path_join(relative_path)
 _verified=not _profile_sha.is_empty()and FileAccess.file_exists(_profile_path)and FileAccess.get_sha256(_profile_path)==_profile_sha
 if _verified and ResourceLoader.exists(REFERENCE_PATH):
  REFERENCE = load(REFERENCE_PATH)
  _source_reference = load(SOURCE_REFERENCE_PATH)
func prepare_lantern_shader() -> void:
 if _reference_programs != null or not requested or not available() or not showcase.forest_active() \
   or showcase.atmosphere_review != "combined" or not showcase.coupled_bloom \
   or not showcase.lantern_exposure_configured() or not DepthDiffusion.supported(showcase.level.get_viewport()):
  return
 var preparer: CompositorEffect = _source_reference.new()
 if not preparer.configure_external(_profile_path):
  return
 # Warm the cached shader during map setup. Active frames still bind their own depth.
 _reference_programs = preparer.share_reference_programs(null)
 _reference_programs_unclaimed = true
 RenderingServer.call_on_render_thread(func(): preparer.prepare_lantern_shader_on_render_thread())

func available()->bool:
 if not _verified or REFERENCE == null or _source_reference == null or showcase==null or showcase.level==null or not showcase.unavailable_reason.is_empty():return false
 var effect=showcase.level.look._exposure_effect
 var compositor:Compositor=showcase.level.look._exposure_compositor
 if compositor!=null:
  for item in compositor.compositor_effects:
   if is_instance_of(item, REFERENCE) and item!=_native:return false
 return effect!=null and effect.has_method("configure_finish")and effect.get("reference_available")==true and effect.failure().is_empty()and str(effect.snapshot().get("reference_failure","")).is_empty()and RenderingServer.get_current_rendering_method()=="mobile"and RenderingServer.get_rendering_device()!=null
func owns_grade()->bool:return _grade_owned
func set_requested(value:bool)->void:
 if value:last_error=""
 requested=value;refresh()
func restore_environment()->void:
 if _environment!=null:
  for key in _saved:
   _environment.set(key,_saved[key])
   if showcase._forest_expected.has(key):showcase._forest_expected[key]=_saved[key]
 _environment=null;_saved.clear();active=false
func release(keep_programs := false)->void:
 restore_environment()
 if _effect!=null:
  _effect.set_humid_light(0.)
  _effect.set_twilight_shadow_color(0.)
  _effect.set_daylight_shadow_grade(0.)
  _effect.set_daylight_green_grade(0.)
  _effect.set_daylight_shadow_luminance(0.)
  _effect.set_daylight_shadow_edge_contrast(0.)
  _effect.set_bloom_diffusion(0.)
  if _effect.has_method("set_bloom_source_reference"):_effect.set_bloom_source_reference(null,false,0.)
  _effect.set_reference_grade(false);_effect.prepare_reference_grade(false);_effect.configure_finish(false);_effect.set_display_edges(0.)
  _effect.set_review_strength(_saved_strength*showcase.local_exposure_mix_scale())
 if _compositor!=null and _native!=null:
  var keep:Array[CompositorEffect]=[]
  for effect in _compositor.compositor_effects:
   if effect!=_native:keep.append(effect)
  _compositor.compositor_effects=keep
 if _native!=null:
  var previous=_native;previous.enabled=false;RenderingServer.call_on_render_thread(previous.release_on_render_thread)
 _native=null;_effect=null;_compositor=null
 if not keep_programs:
  _release_reference_programs()
 if _grade_owned:
  _grade_owned=false;showcase.grade_review.set_requested(_saved_grade)
  if source_toggle!=null:source_toggle.set_pressed_no_signal(_saved_grade)
func _release_reference_programs() -> void:
 _reference_programs_unclaimed = false
 if _reference_programs != null:
  var programs := _reference_programs
  RenderingServer.call_on_render_thread(func(): programs.release_on_render_thread())
  _reference_programs = null
func _fail(message:String)->void:
 cancel_hour_change()
 last_error=message;requested=false;release()
 if toggle!=null:toggle.set_pressed_no_signal(false)

# A manual jump can need the full grade immediately. Let the existing
# staggered exposure setup run at zero strength while noon is still visible.
func prepare_hour_change(target: float) -> bool:
 if phase_weight(showcase.hour) > 0. or phase_weight(target) <= 0. or not requested:
  return false
 if _preparation_deadline >= 0:
  return true
 if _native != null or not is_processing():
  return false
 _preparation_deadline = Engine.get_process_frames() + HOUR_PREPARE_LIMIT
 refresh()
 return _preparation_deadline >= 0

func cancel_hour_change() -> void:
 _preparation_deadline = -1

func waiting_for_hour() -> bool:
 if Engine.get_process_frames() >= _preparation_deadline or _native == null or _effect == null:
  return false
 var state: Dictionary = _effect.snapshot()
 var exposure: Dictionary = _native.snapshot()
 return not _ready_for_grade(state, exposure)

func _ready_for_grade(state: Dictionary, exposure: Dictionary) -> bool:
 return state.get("finish_ready", false) and state.get("reference_ready", false) and exposure.frames > 0

func refresh()->void:
 if showcase==null or showcase.level==null:return
 var level=showcase.level;var effect=level.look._exposure_effect
 var weight:=phase_weight(showcase.hour)
 var env:Environment=level.get_node("WorldEnvironment").environment
 var palette=env.adjustment_color_correction
 var compatible:bool=palette is Texture3D and palette.get_width()==32 and palette.get_height()==32 and palette.get_depth()==32
 var eligible:bool=requested and compatible and available()and showcase.forest_active()and showcase.atmosphere_review=="combined"and showcase.coupled_bloom and not env.glow_enabled and level.look.day_finish_active()and level.look.local_exposure_active()and level.get_viewport().use_hdr_2d and level.get_viewport().screen_space_aa==Viewport.SCREEN_SPACE_AA_DISABLED
 var compositor:Compositor=level.look._exposure_compositor
 if not eligible or weight > 0.:
  cancel_hour_change()
 var preparing_hour := _preparation_deadline >= 0
 var wanted := eligible and (weight > 0. or preparing_hour)
 if _effect!=null and(not wanted or effect!=_effect or compositor!=_compositor):
  release(eligible and weight == 0. and effect == _effect and compositor == _compositor)
 elif not eligible and not _reference_programs_unclaimed:
  # On first load the base compositor may need a frame before claiming the prepared program.
  _release_reference_programs()
 if source_toggle!=null:source_toggle.disabled=_grade_owned or not showcase.grade_review.available()
 if not wanted:return
 if _native==null:
  if FileAccess.get_sha256(_profile_path)!=_profile_sha:_fail("Private phase-finishing profile changed");return
  _native=_source_reference.new()
  if not _native.configure_external(_profile_path):_fail(_native.snapshot().error);return
  _reference_programs = _native.share_reference_programs(_reference_programs)
  _reference_programs_unclaimed = false
  _native.set_strength(0.)
  _effect=effect;_compositor=compositor
  _saved_grade=showcase.grade_review.requested;showcase.grade_review.set_requested(false);_grade_owned=true
  var chain:Array[CompositorEffect]=[]
  for item in compositor.compositor_effects:
   if item==effect:chain.append(_native)
   chain.append(item)
  if not _native in chain:_fail("Main exposure compositor ownership changed");return
  compositor.compositor_effects=chain
 if _environment==null:
  if not effect.configure_finish(true,env,weight):_fail("Unsupported original finish; previous appearance restored");return
 var camera: Camera3D = level.get_viewport().get_camera_3d()
 var strength: float = showcase._lighting_scale(&"display_edge_strength")
 var opening := Vector4.ZERO
 var top := 0.
 if strength > 0. and level.grove != null and level.view_mode == "gameplay":
  opening = level.grove.trunk_filter(camera)
  if opening.w > 0.:
   top = level.grove.trunk_filter_top
 effect.set_display_edges(strength, opening, top)
 effect.set_reference_hour(showcase.reference_hour());effect.prepare_reference_grade(true)
 if effect.has_method("set_bloom_source_reference"):
  var chain:=compositor.compositor_effects
  var adjacent:=chain.find(effect)>0 and chain[chain.find(effect)-1]==_native
  effect.set_bloom_source_reference(_native,source_order and adjacent,weight)
 var state:Dictionary=effect.snapshot();var native_state:Dictionary=_native.snapshot()
 var error:String=str(state.get("error",""))+str(state.get("reference_failure",""))+str(native_state.get("error",""))
 if not error.is_empty():_fail(error);return
 if preparing_hour or not _ready_for_grade(state, native_state):return
 if _environment==null:
  _environment=env
  for key in ["tonemap_mode","tonemap_exposure","adjustment_enabled"]:_saved[key]=env.get(key)
 var gain_scale:float=showcase.local_exposure_mix_scale()
 var finish_scale:float=showcase.reference_finish_mix_scale()
 _native.set_strength(weight * gain_scale, showcase.local_exposure_shadow_lift(),
  showcase.green_shadow_exposure_trim())
 var zoom_weight := 0.
 if not showcase._balanced_preview and camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
  zoom_weight = smoothstep(29., 40., camera.size)
 _native.set_guide_scale(lerpf(1., .30, zoom_weight * showcase._lighting_scale(&"zoom_exposure_guide")))
 var blur_scale := 1.
 if camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
  blur_scale = showcase.zoom_exposure_blur_scale(camera.size)
 _native.set_blur_scale(blur_scale)
 _apply_exposure_neighborhood(camera)
 # The optional raw-bloom comparison needs the same exposure math on both inputs.
 var lantern_amount: float = 0. if source_order else showcase.lantern_exposure_amount()
 var feet: Vector3 = level.presentation.player_position() if lantern_amount > 0. else Vector3.ZERO
 _native.set_lantern_exposure(camera, feet, showcase._player_light, lantern_amount)
 effect.set_review_strength(_saved_strength*(1.-weight)*gain_scale)
 effect.set_finish_weight(weight*finish_scale);effect.set_reference_grade(true)
 var shadow_color: float = showcase.shadow_color_detail_weight() if finish_scale > 0. else 0.
 effect.set_twilight_shadow_color(shadow_color)
 effect.set_daylight_shadow_grade(showcase.daylight_shadow_grade_weight() if finish_scale > 0. else 0.)
 effect.set_daylight_green_grade(showcase.daylight_green_grade_weight() if finish_scale > 0. else 0.)
 effect.set_daylight_shadow_luminance(showcase.daylight_shadow_luminance() if finish_scale > 0. else 0.)
 effect.set_daylight_shadow_edge_contrast(showcase.daylight_shadow_edge_contrast() if finish_scale > 0. else 0.)
 var soft_light := maxf(showcase.night_soft_bloom_weight(), showcase.twilight_soft_bloom_weight())
 var manual: float = showcase._lighting_scale(&"bloom_diffusion")
 var daylight: float = showcase.daylight_bloom_diffusion_weight()
 var bloom_diffusion := maxf(maxf(manual, daylight), .35 * soft_light)
 effect.set_bloom_diffusion(.85 * bloom_diffusion * weight)
 _publish_humid_light(effect)
 env.tonemap_mode=Environment.TONE_MAPPER_LINEAR;env.tonemap_exposure=1.;env.adjustment_enabled=false
 for key in ["tonemap_exposure","adjustment_enabled"]:
  if showcase._forest_expected.has(key):showcase._forest_expected[key]=env.get(key)
 active=true

func _apply_exposure_neighborhood(camera: Camera3D) -> void:
 var weight: float = showcase.daylight_exposure_neighborhood_weight()
 var level: Node = showcase.level
 if weight <= 0. or level.view_mode != "gameplay" or camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
  _native.set_neighborhood_limit(Vector4.ZERO)
  return
 var limit: float = showcase._biome_profile.exposure_neighborhood_limit * weight
 var retention: float = showcase._biome_profile.exposure_sun_shadow_retention * weight
 if maxf(limit, retention) <= 0.:
  _native.set_neighborhood_limit(Vector4.ZERO)
  return
 var extent := camera.get_viewport().get_visible_rect().size
 var actor: Vector3 = level.presentation.player_position() + Vector3.UP
 if extent.x <= 0. or extent.y <= 0. or camera.is_position_behind(actor):
  _native.set_neighborhood_limit(Vector4.ZERO)
  return
 var position := camera.unproject_position(actor) / extent
 _native.set_neighborhood_limit(Vector4(position.x, position.y, limit, camera.size), retention)

func _publish_humid_light(effect: CompositorEffect) -> void:
 var level: Node = showcase.level
 var hour: float = fposmod(showcase.hour, 24.)
 var away_from_noon := smoothstep(.25, 2.5, absf(hour - 12.))
 var amount: float = showcase._lighting_scale(&"humid_light") * away_from_noon
 var daylight := smoothstep(5.5, 7., hour) * (1. - smoothstep(18., 19.5, hour))
 var supports_depth := DepthDiffusion.supported(level.get_viewport())
 var depth_strength: float = showcase._lighting_scale(&"humid_depth")
 var haze_strength: float = showcase._lighting_scale(&"daylight_haze")
 var chroma_strength: float = showcase.daylight_air_chroma()
 # Depth and mist are borrowed from the active viewport. Keep their binding
 # through the time curve so fading to zero does not rebuild the finish.
 var bind_depth := supports_depth and maxf(maxf(depth_strength, haze_strength), chroma_strength) > 0.
 if (amount <= 0. and not bind_depth) or level.view_mode != "gameplay" or showcase.mist == null or not showcase.mist.visible:
  effect.set_humid_light(0.)
  return
 var camera: Camera3D = level.get_viewport().get_camera_3d()
 var actor: Vector3 = level.presentation.player_position() + Vector3.UP * 1.02
 var extent := level.get_viewport().get_visible_rect().size
 if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL or camera.is_position_behind(actor) or extent.x <= 0. or extent.y <= 0.:
  effect.set_humid_light(0.)
  return
 var center := camera.unproject_position(actor) / extent
 var inverse_radius := camera.size / .69
 var protection := Vector4(center.x, center.y, extent.aspect() * inverse_radius, .67 * inverse_radius)
 if bind_depth:
  var placement := depth_strength * daylight if amount > 0. else 0.
  var daylight_amount := haze_strength * daylight * away_from_noon
  var air_chroma := chroma_strength * daylight * away_from_noon
  var mist: CompositorEffect = showcase.mist.effect
  var settings := DepthDiffusion.parameters(camera, actor, mist.near_entry_m(), placement)
  effect.set_humid_light(amount, protection, settings, mist, daylight_amount,
   showcase._lighting_scale(&"daylight_haze_spill"), showcase.daylight_shade_retention(), air_chroma)
 else:
  effect.set_humid_light(amount, protection)
func _process(_delta:float)->void:
 refresh()
 if toggle!=null:toggle.set_pressed_no_signal(requested)
 if source_order_toggle!=null:
  source_order_toggle.set_pressed_no_signal(source_order)
  source_order_toggle.disabled=not available()or not showcase.coherent_bloom or showcase.source_bloom_shape
func _exit_tree()->void:release()
