extends SceneTree
var failures=[]
var checks:=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:failures.append(label)
func _initialize():call_deferred("run")
func settle():
 for i in 24:await process_frame

func check_manual_hours(w: Node) -> void:
 var s = w.showcase
 var finish = s.phase_finish
 var env: Environment = w.get_node("WorldEnvironment").environment
 var noon_curve := env.tonemap_mode
 var key := InputEventKey.new()
 key.physical_keycode = KEY_T
 key.pressed = true
 for target: float in [16.5, 7., 19.5, 22.]:
  if target == 16.5:
   s.handle_key(key)
  else:
   s._choose_hour(target)
  var switched := false
  var coherent := true
  for frame in 12:
   await RenderingServer.frame_post_draw
   if s.hour == target:
    switched = true
    coherent = coherent and finish.active and env.tonemap_mode == Environment.TONE_MAPPER_LINEAR
   else:
    coherent = coherent and not switched and s.hour == 12. and env.tonemap_mode == noon_curve
  check(switched and coherent, "First visible frame at %.1f uses the complete grade" % target)
  s.set_hour(12.)
  await settle()
 s.handle_key(key)
 s.handle_key(key)
 check(s.next_shortcut_hour() == 7., "Fast shortcuts advance from the latest selection")
 s._settings._undo_last()
 await settle()
 check(s.hour == 16.5 and finish.active, "Undo during preparation restores the previous selection")
 s._settings._undo_last()
 await settle()
 check(s.hour == 12. and not finish.active, "A second undo returns to the unchanged noon")
 s._choose_hour(7.)
 s._settings._undo_last()
 await settle()
 check(s.hour == 12. and finish._native == null, "Cancelling a queued hour releases its resources")
 s._choose_hour(22.)
 s.set_hour(10.)
 await settle()
 check(s.hour == 10., "Direct time changes supersede pending shortcuts")
 s.set_hour(12.)
 await settle()
 s._choose_hour(7.)
 finish.set_requested(false)
 await settle()
 check(s.hour == 7. and not finish.active, "Loss of optional finishing never stalls the clock")
 s.set_hour(12.)
 finish.set_requested(true)
 await settle()

func run():
 var w=load("res://scenes/WorldMap.tscn").instantiate();root.add_child(w);current_scene=w
 await create_timer(.8).timeout
 check(w.showcase.get("phase_finish")!=null,"Existing main scene owns coherent phase finishing")
 if w.showcase.get("phase_finish")==null:
  print("PHASE_FINISH checks=",checks," failures=",JSON.stringify(failures));w.free();await process_frame;quit(1);return
 var f=w.showcase.phase_finish
 check(f.requested,"Improved phase finish is selected by default")
 check(is_equal_approx(f.phase_weight(12.),0.),"Noon anchor is preserved")
 for time in [0.,7.,16.5,18.5,22.]:check(is_equal_approx(f.phase_weight(time),1.),"Full atmospheric finishing outside Noon: "+str(time))
 check(f.phase_weight(10.)>0. and f.phase_weight(10.)<1.,"Smooth morning blend")
 check(f.phase_weight(14.)>0. and f.phase_weight(14.)<1.,"Smooth afternoon blend")
 var native:bool=RenderingServer.get_current_rendering_method()=="mobile"and RenderingServer.get_rendering_device()!=null
 check(f.available()==native,"Private finishing only available on supported renderer with verified data")
 check(not f.active,"Noon uses the unchanged original finish")
 if native:
  var sun:float=w.get_node("Sun").light_energy
  w.showcase.set_hour(22.);await settle()
  check(f.active,"Night uses coupled exposure and grade")
  check(f.last_error.is_empty(),"No GPU or ownership failure")
  w.showcase.grade_review.refresh()
  check(w.look._exposure_effect._reference_requested,"Inactive grade comparison never disables a leased transfer")
  f.refresh()
  check(w.get_node("WorldEnvironment").environment.tonemap_mode==Environment.TONE_MAPPER_LINEAR,"Final grade replaces engine curve without stacking")
  check(w.look._exposure_effect._review_strength==0.,"No duplicate bounded exposure at full reference weight")
  check(w.terrain_light.is_active()and w.player_light.is_active(),"Existing spatial light survives neutral final tone")
  w.showcase.set_source_grade(true);await settle()
  check(not f.requested and w.showcase.grade_review.active(),"Selecting standalone grade releases the coupled owner")
  w.showcase.set_source_grade(false);f.set_requested(true);await settle()
  w.showcase.set_coupled_bloom(false);await settle()
  check(not f.active and f.requested,"Legacy engine glow never stacks after the owned finish")
  w.showcase.set_coupled_bloom(true);await settle();check(f.active,"Coupled bloom resumes finishing")
  w.showcase.set_atmosphere_review("lighting");await settle()
  check(not f.active,"Lighting-only comparison excludes final Forest processing")
  w.showcase.set_atmosphere_review("combined");await settle();check(f.active,"Combined atmosphere resumes finishing")
  root.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA;await settle()
  check(not f.active,"Unvalidated FXAA ordering keeps the previous engine path")
  root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED;await settle();check(f.active,"Supported AA path resumes finishing")
  var external=f.REFERENCE.new();check(external.configure_external(f._profile_path),"Existing reference preview configures")
  external.set_strength(0.)
  var chain:Array[CompositorEffect]=w.look._exposure_compositor.compositor_effects.duplicate();chain.append(external);w.look._exposure_compositor.compositor_effects=chain
  await settle();check(not f.active and f.requested,"Foreign native preview owns exposure exclusively")
  chain=w.look._exposure_compositor.compositor_effects.duplicate();chain.erase(external);w.look._exposure_compositor.compositor_effects=chain;external.enabled=false;RenderingServer.call_on_render_thread(external.release_on_render_thread)
  await settle();check(f.active,"Closing foreign preview resumes the selected finish")
  w.showcase.set_hour(12.);await settle()
  check(not f.active,"Returning to Noon releases reference resources")
  check(is_equal_approx(w.get_node("Sun").light_energy,sun),"Gentler Noon sunlight unchanged")
  check(is_equal_approx(w.look._exposure_effect._review_strength,.12),"Noon bounded exposure restored")
  await check_manual_hours(w)
  var control := w.showcase._lighting_sliders.get(&"daylight_shadow_luminance") as HSlider
  check(control != null and is_equal_approx(control.value, .70), "Default daylight shade adjustment has a live slider at 70%")
  var effect: CompositorEffect = w.look._exposure_effect
  for hour in [7., 16.5]:
   w.showcase.set_hour(hour)
   await settle()
   check(is_equal_approx(effect.snapshot().get("daylight_shadow_luminance", -1.), .21),
    "Daylight shade reaches the existing finish pass at %.1f" % hour)
  w.showcase.set_lighting_scale(&"daylight_shadow_luminance", 0.)
  await settle()
  check(is_zero_approx(effect.snapshot().get("daylight_shadow_luminance", -1.)), "Slider zero restores unlifted shadows")
  w.showcase.set_lighting_scale(&"daylight_shadow_luminance", 1.)
  await settle()
  check(is_equal_approx(effect.snapshot().get("daylight_shadow_luminance", -1.), .30), "100% restores the previous daylight shade lift")
  w.showcase.set_lighting_scale(&"grade", 0.)
  await settle()
  check(is_zero_approx(effect.snapshot().get("daylight_shadow_luminance", -1.)), "Turning off reference color excludes shade correction")
  w.showcase.set_lighting_scale(&"grade", 1.)
  for hour in [19.5, 22.]:
   w.showcase.set_hour(hour)
   await settle()
   check(is_zero_approx(effect.snapshot().get("daylight_shadow_luminance", -1.)),
    "The daylight shade adjustment is absent at %.1f" % hour)
  w.showcase.set_hour(7.);await settle();check(f.active,"Morning resumes")
  w.showcase.set_lighting_scale(&"bloom",0.)
  w.showcase.set_lighting_scale(&"humid_light",.4)
  await settle()
  var air:Dictionary=w.look._exposure_effect.snapshot()
  check(air.air_bloom_weight==0. and is_equal_approx(air.humid_light_weight,.4),"Humid diffusion works without Bloom")
  if f.DepthDiffusion.supported(root):
   check(is_equal_approx(air.daylight_haze_weight,.65),"Daylight haze works without Bloom")
   check(is_equal_approx(air.daylight_air_chroma,.36),"Forest submits its authored air color without Bloom")
   var mist: Node = w.showcase.mist
   var original_tile: int = mist.screen_tile_pixels
   var previous_volume: RID = mist.effect.texture.texture_rd_rid
   mist.screen_tile_pixels = original_tile * 2
   for frame in 8:
    await RenderingServer.frame_post_draw
    if mist.effect.texture.texture_rd_rid != previous_volume:
     break
   air = effect.snapshot()
   check(mist.effect.texture.texture_rd_rid != previous_volume, "Mist grid replacement exercises a finish rebuild")
   check(is_equal_approx(air.humid_light_weight,.4) and is_equal_approx(air.daylight_air_chroma,.36)
    and is_equal_approx(air.daylight_haze_weight,.65) and is_equal_approx(air.daylight_shadow_luminance,.30),
    "The first rendered frame with the new mist grid uses the full finish payload")
   mist.screen_tile_pixels = original_tile
   root.msaa_3d=Viewport.MSAA_4X;await settle()
   air=w.look._exposure_effect.snapshot()
   check(f.DepthDiffusion.supported(root) and is_equal_approx(air.daylight_haze_weight,.65),"4× MSAA preserves daylight haze")
   check(is_equal_approx(air.daylight_air_chroma,.36),"4× MSAA preserves air color")
   check(f.active and f.last_error.is_empty(),"4× MSAA retains the Forest finish")
   root.msaa_3d=Viewport.MSAA_2X;await settle()
   air=w.look._exposure_effect.snapshot()
   check(is_equal_approx(air.daylight_haze_weight,.65),"Returning to 2× MSAA restores sampleable haze depth")
   w.showcase.set_lighting_scale(&"humid_light",0.)
   w.showcase.set_lighting_scale(&"daylight_haze",0.)
   await settle()
   check(is_equal_approx(effect.snapshot().daylight_air_chroma,.36),"Air color works when both softness controls are zero")
   w.showcase.set_lighting_scale(&"daylight_air_chroma",0.)
   await settle()
   check(is_zero_approx(effect.snapshot().daylight_air_chroma),"Air color slider zero disables the submitted blend")
   w.showcase.set_lighting_scale(&"daylight_air_chroma",1.)
   w.showcase.set_lighting_scale(&"daylight_haze",.65)
   w.showcase.set_hour(19.4);await settle()
   var before_dusk: Dictionary = effect.snapshot()
   w.showcase.set_hour(19.6);await settle()
   var after_dusk: Dictionary = effect.snapshot()
   check(before_dusk.daylight_haze_weight > 0. and after_dusk.daylight_haze_weight == 0.,
    "Daylight haze fades at the evening boundary")
   check(before_dusk.rebuilds == after_dusk.rebuilds and after_dusk.finish_ready,
    "The evening depth fade preserves the existing finish passes")
   w.showcase.set_hour(7.);await settle()
  w.showcase.set_lighting_scale(&"bloom",1.)
  w.showcase.set_lighting_scale(&"humid_light",0.)
  await settle()
  var zoom_control := w.showcase._lighting_sliders.get(&"zoom_exposure_blur") as HSlider
  check(zoom_control != null and is_equal_approx(zoom_control.value, 1.), "World exposure blur has a default comparison slider")
  var saved_size: float = w._camera_size_target
  w._camera_size_target = 26.
  w.set_review_view("gameplay")
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale), 14.5 / 26.),
   "Morning retains the tested world footprint at the wider zoom")
  w.showcase.set_lighting_scale(&"zoom_exposure_blur",0.)
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),1.),
   "Zero restores the authored blur offsets in the same pass")
  w.showcase.set_lighting_scale(&"zoom_exposure_blur",1.)
  w._camera_size_target = 18.
  w.set_review_view("gameplay")
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),1.),
   "Morning leaves the ordinary gameplay zoom footprint unchanged")
  w._camera_size_target = 26.
  w.set_review_view("gameplay")
  w.showcase.set_hour(16.5)
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),18. / 26.),
   "Afternoon keeps its submitted exposure blur scale")
  w.showcase.set_hour(22.)
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),lerpf(1.,18. / 26.,.5)),
   "Night stabilizes the lamp's exposure image using a gentler footprint")
  w.showcase.set_hour(19.5)
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),lerpf(1.,18. / 26.,.5)),
   "Twilight reaches the night zoom response without changing the lamp")
  w._camera_size_target = 29.
  w.set_review_view("gameplay")
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),1.),
   "The night correction fades out before the wide canopy overview")
  w._camera_size_target = 26.
  w.set_review_view("gameplay")
  w.showcase.set_lighting_scale(&"zoom_exposure_blur",0.)
  await settle()
  check(f.active and is_equal_approx(float(f._native.rendered_source().blur_scale),1.),
   "The existing comparison setting also disables the night zoom correction")
  w.showcase.set_lighting_scale(&"zoom_exposure_blur",1.)
  w._camera_size_target = saved_size
  w.set_review_view("gameplay")
  w.showcase.set_hour(7.)
  await settle()
  w.look.set_local_exposure(false);await settle();check(not f.active,"F7 OFF suspends finishing")
  w.look.set_local_exposure(true);await settle();check(f.active,"F7 ON resumes finishing")
  w.showcase.set_hdr_air(false);await settle();check(not f.active,"Packed fallback suspends finishing")
  w.showcase.set_hdr_air(true);await settle();check(f.active,"HDR resumes finishing")
  w.showcase.compare_baseline();await settle();check(not f.active,"B baseline suspends finishing")
  w.showcase.compare_baseline();await settle();check(f.active,"B Combined resumes finishing")
  w.showcase.set_hour(10.);await settle()
  var rebuilds:int=w.look._exposure_effect.snapshot().rebuilds
  w.showcase.begin_environment_edit();w.look.set_day_palette(true,false);w.showcase.end_environment_edit();await settle()
  check(f.active and w.look._exposure_effect.snapshot().rebuilds>rebuilds,"Partial phase rebuilds GPU palette after P changes it")
  w.showcase.begin_environment_edit();w.look.set_day_palette(false);w.showcase.end_environment_edit();await settle()
  check(not f.active and f.requested,"Unsupported comparison palette temporarily falls back without losing selection")
  w.showcase.begin_environment_edit();w.look.set_day_palette(true,true);w.showcase.end_environment_edit();await settle()
  check(f.active,"Returning to the approved palette automatically resumes")
  f.set_requested(true);await settle()
  f.set_requested(false);await settle();check(not f.active,"OFF restores existing phase treatment")
  check(is_equal_approx(w.look._exposure_effect._review_strength,.12),"OFF restores bounded exposure")
 check(w.player.run_speed==7. and AudioServer.is_bus_mute(0),"Movement and muted audio unchanged")
 print("PHASE_FINISH checks=",checks," failures=",JSON.stringify(failures));w.free();await process_frame;quit(0 if failures.is_empty()else 1)
