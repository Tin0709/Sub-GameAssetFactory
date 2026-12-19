extends "res://scripts/world_map_reference_grade.gd"
## Original bridge between the approved GAF finish and a private reference transfer.
## The Filmic/BCS order follows Godot's public mathematical operations; verified on GPU.
const DepthDiffusion := preload("res://scripts/world_map_depth_diffusion.gd")
const BASELINE_BYTES := 112
const TRUNK_TOP_OFFSET := 92
const TRUNK_OPENING_OFFSET := 96
var _trunk_opening := Vector4.ZERO
var _trunk_top := 0.
const DAYLIGHT_SHADOW_GRADE_OFFSET := 64
const DAYLIGHT_GREEN_GRADE_OFFSET := 68
const DAYLIGHT_SHADOW_LUMINANCE_OFFSET := 72
const DAYLIGHT_SHADE_RETENTION_OFFSET := 76
const DAYLIGHT_AIR_CHROMA_OFFSET := 80
const DAYLIGHT_SHADOW_EDGE_CONTRAST_OFFSET := 84
const DISPLAY_EDGE_STRENGTH_OFFSET := 88
var _edge_weight := 0.
var _render_edge:=false
var _reported_size:=Vector2i.ZERO
func set_display_edges(value: float, opening := Vector4.ZERO, top := 0.) -> void:
 _guard.lock()
 _trunk_opening = opening
 _trunk_top = top
 _edge_weight = clampf(value, 0., 1.) if is_finite(value) else 0.
 _guard.unlock()
var _finish_wanted:=false
var _render_finish:=false
var _baseline:=PackedByteArray()
var _baseline_slices:Array[Image]=[]
var _baseline_buffer:=RID()
var _baseline_texture:Texture3D
var _palette_generation:=0
var _render_palette_generation:=-1
var _last_baseline:=PackedByteArray()
var _frame_baseline := PackedByteArray()
var _humid_weight := 0.
var _daylight_haze_weight := 0.
var _daylight_haze_spill := 0.
var _daylight_shade_retention := 0.
var _daylight_air_chroma := 0.
var _humid_actor := Vector4.ZERO
var _twilight_shadow_weight := 0.
var _daylight_shadow_grade := 0.
var _daylight_green_grade := 0.
var _daylight_shadow_luminance := 0.
var _daylight_shadow_edge_contrast := 0.
var _bloom_diffusion_mix := 0.
var _depth_diffusion := DepthDiffusion.new()
var _humid_depth := PackedByteArray()
var _humid_mist: CompositorEffect
var _render_humid_spread := false

func set_humid_light(weight: float, actor: Vector4 = Vector4.ZERO, depth := PackedByteArray(), mist: CompositorEffect = null, daylight_weight := 0., daylight_spill := 0., shade_retention := 0., air_chroma := 0.) -> void:
 var amount := clampf(weight, 0., 1.) if is_finite(weight) and actor.is_finite() else 0.
 _guard.lock()
 _humid_weight = amount
 _daylight_haze_weight = clampf(daylight_weight, 0., 1.) if is_finite(daylight_weight) and actor.is_finite() else 0.
 _daylight_haze_spill = clampf(daylight_spill, 0., 1.) if is_finite(daylight_spill) else 0.
 _daylight_shade_retention = clampf(shade_retention, 0., 1.) if is_finite(shade_retention) else 0.
 _daylight_air_chroma = clampf(air_chroma, 0., .64) if is_finite(air_chroma) and actor.is_finite() else 0.
 _humid_actor = actor if maxf(maxf(amount, _daylight_haze_weight), _daylight_air_chroma) > 0. else Vector4.ZERO
 _humid_depth = depth
 _humid_mist = mist
 _guard.unlock()

func set_twilight_shadow_color(weight: float) -> void:
 _guard.lock()
 _twilight_shadow_weight = clampf(weight, 0., 1.) if is_finite(weight) else 0.
 _guard.unlock()

func set_daylight_shadow_grade(weight: float) -> void:
 _guard.lock()
 _daylight_shadow_grade = clampf(weight, 0., 1.) if is_finite(weight) else 0.
 _guard.unlock()

func set_daylight_green_grade(weight: float) -> void:
 _guard.lock()
 _daylight_green_grade = clampf(weight, 0., 1.) if is_finite(weight) else 0.
 _guard.unlock()

func set_daylight_shadow_luminance(gain: float) -> void:
 _guard.lock()
 _daylight_shadow_luminance = clampf(gain, 0., .52) if is_finite(gain) else 0.
 _guard.unlock()

func set_daylight_shadow_edge_contrast(weight: float) -> void:
 _guard.lock()
 _daylight_shadow_edge_contrast = clampf(weight, 0., 1.) if is_finite(weight) else 0.
 _guard.unlock()

func set_bloom_diffusion(weight: float) -> void:
 _guard.lock()
 _bloom_diffusion_mix = clampf(weight, 0., 1.) if is_finite(weight) else 0.
 _guard.unlock()

func configure_finish(value:bool,env:Environment=null,weight:float=0.)->bool:
 if value:
  if env==null or env.tonemap_mode!=Environment.TONE_MAPPER_FILMIC or not env.adjustment_color_correction is Texture3D:return false
  var texture:Texture3D=env.adjustment_color_correction
  if texture.get_width()!=32 or texture.get_height()!=32 or texture.get_depth()!=32:return false
  var slices:Array[Image]=_baseline_slices
  var changed:=texture!=_baseline_texture
  if changed:
   slices=texture.get_data()
   if slices.size()!=32:return false
   for image in slices:
    if image.is_compressed()or image.get_format()not in [Image.FORMAT_RGB8,Image.FORMAT_RGBA8]:return false
    image.convert(Image.FORMAT_RGBA8)
   _baseline_texture=texture
  var data:=PackedFloat32Array([env.tonemap_exposure,env.tonemap_white,env.adjustment_brightness,env.adjustment_contrast,env.adjustment_saturation,1. if env.adjustment_enabled else 0.,clampf(weight,0.,1.),0.,0.,0.,0.,0.,0.,0.,0.,0.]).to_byte_array()
  data.resize(BASELINE_BYTES)
  _guard.lock();_baseline=data;_baseline_slices=slices;_finish_wanted=true
  if changed:_palette_generation+=1
  _guard.unlock()
 else:
  _guard.lock();_finish_wanted=false;_guard.unlock()
 return true
func set_finish_weight(value:float)->void:
 _guard.lock()
 if not _baseline.is_empty():_baseline.encode_float(24,clampf(value,0.,1.)if is_finite(value)else 0.)
 _guard.unlock()
func _finish_needs_soft_light() -> bool:
 return _render_humid_spread

func _render_callback(kind:int,data:RenderData)->void:
 if kind!=effect_callback_type:return
 var rd:=RenderingServer.get_rendering_device()
 if rd==null:return
 var buffers:=data.get_render_scene_buffers()as RenderSceneBuffersRD
 if buffers!=null and buffers.get_internal_size()!=_reported_size:
  _reported_size=buffers.get_internal_size();_report("render_size",[_reported_size.x,_reported_size.y])
 _guard.lock()
 var wanted := _finish_wanted
 var baseline := _baseline.duplicate()
 var generation := _palette_generation
 var opening := _trunk_opening
 var top := _trunk_top
 var edge_weight := _edge_weight
 var edge := edge_weight > 0. and wanted and _reference_enabled and _reference_requested and not _reference_blocked
 var diffusion_active := wanted and _reference_requested and not _reference_blocked
 var humid_weight := _humid_weight if diffusion_active else 0.
 var daylight_haze := _daylight_haze_weight if diffusion_active else 0.
 var daylight_spill := _daylight_haze_spill if daylight_haze > 0. else 0.
 var shade_retention := _daylight_shade_retention if daylight_haze > 0. else 0.
 var air_chroma := _daylight_air_chroma if diffusion_active else 0.
 var use_diffusion := maxf(maxf(humid_weight, daylight_haze), air_chroma) > 0.
 var humid_actor := _humid_actor if use_diffusion else Vector4.ZERO
 var depth_data := _humid_depth
 var depth_mist := _humid_mist if diffusion_active else null
 var twilight_shadow_weight := _twilight_shadow_weight if wanted and _reference_enabled else 0.
 var daylight_shadow_grade := _daylight_shadow_grade if wanted and _reference_enabled else 0.
 var daylight_green_grade := _daylight_green_grade if wanted and _reference_enabled else 0.
 var daylight_shadow_luminance := _daylight_shadow_luminance if wanted and _reference_enabled else 0.
 var shadow_edge_contrast := _daylight_shadow_edge_contrast if diffusion_active else 0.
 var bloom_diffusion_mix := _bloom_diffusion_mix if diffusion_active else 0.
 _guard.unlock()
 if not baseline.is_empty():
  baseline.encode_float(28, humid_weight)
  baseline.encode_float(32, humid_actor.x)
  baseline.encode_float(36, humid_actor.y)
  baseline.encode_float(40, humid_actor.z)
  baseline.encode_float(44, humid_actor.w)
  baseline.encode_float(48, twilight_shadow_weight)
  baseline.encode_float(52, daylight_haze)
  baseline.encode_float(56, daylight_spill)
  baseline.encode_float(60, bloom_diffusion_mix)
  baseline.encode_float(DAYLIGHT_SHADOW_GRADE_OFFSET, daylight_shadow_grade)
  baseline.encode_float(DAYLIGHT_GREEN_GRADE_OFFSET, daylight_green_grade)
  baseline.encode_float(DAYLIGHT_SHADOW_LUMINANCE_OFFSET, daylight_shadow_luminance)
  baseline.encode_float(DAYLIGHT_SHADE_RETENTION_OFFSET, shade_retention)
  baseline.encode_float(DAYLIGHT_AIR_CHROMA_OFFSET, air_chroma)
  baseline.encode_float(DAYLIGHT_SHADOW_EDGE_CONTRAST_OFFSET, shadow_edge_contrast)
  baseline.encode_float(DISPLAY_EDGE_STRENGTH_OFFSET, edge_weight if edge else 0.)
  baseline.encode_float(TRUNK_TOP_OFFSET, top)
  for axis in 4:
   baseline.encode_float(TRUNK_OPENING_OFFSET + axis * 4, opening[axis])
 var depth_changed := _depth_diffusion.refresh_sources(rd, buffers, depth_mist)
 if depth_changed or wanted!=_render_finish or edge!=_render_edge or(wanted and generation!=_render_palette_generation):
  _release(rd);_render_finish=wanted;_render_palette_generation=generation;_render_edge=edge
 _render_humid_spread = humid_weight > 0.0 or (maxf(daylight_haze, air_chroma) > 0.0 and _depth_diffusion.depth.is_valid()
  and _depth_diffusion.volume.is_valid() and depth_data.size() == DepthDiffusion.SETTINGS_SIZE)
 # The parent can rebuild its passes below. Seed any new buffer with this frame's controls.
 _frame_baseline = baseline
 _depth_diffusion.write(rd, depth_data)
 if _baseline_buffer.is_valid()and baseline!=_last_baseline:
  if rd.buffer_update(_baseline_buffer, 0, baseline.size(), baseline) == OK:
   _last_baseline = baseline
 super(kind,data)
 _report("humid_light_weight", _last_baseline.decode_float(28) if _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 var depth_applied := _depth_diffusion.applied
 _report("daylight_air_chroma", _last_baseline.decode_float(DAYLIGHT_AIR_CHROMA_OFFSET)
  if depth_applied.size() == DepthDiffusion.SETTINGS_SIZE and _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 _report("daylight_haze_weight", _last_baseline.decode_float(52) if not depth_applied.is_empty() and _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 _report("daylight_haze_spill", _last_baseline.decode_float(56) if not depth_applied.is_empty() and _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 _report("humid_depth_weight", depth_applied.decode_float(28) if depth_applied.size() == DepthDiffusion.SETTINGS_SIZE and failure().is_empty() else 0.)
 _report("twilight_shadow_weight", _last_baseline.decode_float(48) if _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 _report("daylight_shadow_grade", _last_baseline.decode_float(DAYLIGHT_SHADOW_GRADE_OFFSET)
  if _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 _report("daylight_green_grade", _last_baseline.decode_float(DAYLIGHT_GREEN_GRADE_OFFSET)
  if _baseline_buffer.is_valid() and failure().is_empty() else 0.)
 _report("daylight_shadow_luminance", _last_baseline.decode_float(DAYLIGHT_SHADOW_LUMINANCE_OFFSET)
  if _baseline_buffer.is_valid() and failure().is_empty() else 0.)
func _release(rd:RenderingDevice)->void:
 _depth_diffusion.release(rd, _resources)
 _baseline_buffer=RID();_last_baseline=PackedByteArray();_report("finish_ready",false);_report("finish_bytes",0);_report("edge_active",false);_report("edge_bytes",0);_report("edge_size",[0,0])
 _report("twilight_shadow_weight",0.)
 _report("daylight_shadow_grade",0.)
 _report("daylight_green_grade",0.)
 _report("daylight_shadow_luminance",0.)
 _report("daylight_haze_weight",0.)
 _report("daylight_haze_spill",0.)
 _report("daylight_air_chroma",0.)
 super(rd)
func _finish_fragment(fragment:String,rd:RenderingDevice,uniforms:Array[RDUniform])->String:
 if not _render_finish or not fragment.contains("inverse_display(clamp(display,0.,1.))"):return fragment
 _guard.lock();var slices:=_baseline_slices.duplicate();_guard.unlock()
 var baseline := _frame_baseline
 if slices.size()!=32 or baseline.size()!=BASELINE_BYTES:return fragment
 var format:=RDTextureFormat.new();format.texture_type=RenderingDevice.TEXTURE_TYPE_3D;format.width=32;format.height=32;format.depth=32;format.format=RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB;format.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
 if not rd.texture_is_format_supported_for_usage(format.format,format.usage_bits):
  _report("error","Owned finish requires sampled 3D sRGB texture support");return fragment
 var bytes:=PackedByteArray()
 for image in slices:bytes.append_array(image.get_data())
 var palette:=_keep(rd.texture_create(format,RDTextureView.new(),[bytes]));var sampler:=_sampler(rd,RenderingDevice.SAMPLER_FILTER_LINEAR)
 if not palette.is_valid()or not sampler.is_valid():_report("error","Owned finish palette allocation failed");return fragment
 uniforms.append(_sample(5,sampler,palette))
 _baseline_buffer=_keep(rd.storage_buffer_create(baseline.size(),baseline));_last_baseline=baseline
 if not _baseline_buffer.is_valid():_report("error","Owned finish parameter allocation failed");return fragment
 var uniform:=RDUniform.new();uniform.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER;uniform.binding=6;uniform.add_id(_baseline_buffer);uniforms.append(uniform)
 var depth_shader := _append_diffusion_depth(rd, uniforms)
 var helpers:="""layout(set=0,binding=5)uniform sampler3D gaf_palette;
layout(set=0,binding=6,std430)readonly buffer Baseline{vec4 base[];};
vec3 gaf_display(vec3 c){return mix(12.92*c,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,greaterThan(c,vec3(.0031308)));}
vec3 gaf_filmic(vec3 c){return ((c*(.88*c+.06)+.002)/(c*(.88*c+.6)+.06))-(.01/.3);}
vec3 diffuse_humid_light(vec3 source, vec3 surrounding, vec2 uv, inout float shadow_depth, inout vec3 incident_air, inout float subject_depth_delta){
 float y = dot(source, luma);
 float nearby = dot(surrounding, luma);
 float separation = length((uv - base[2].xy) * base[2].zw);
 float outside_actor = smoothstep(1., 1.65, separation);
 float lit = smoothstep(.025, .23, max(y, nearby));
 float dark_detail = smoothstep(.005, .038, y);
 float weight = .58 * base[1].w * lit * dark_detail * outside_actor;
 float limit = .58 * max(y, .022);
 return max(source + weight * clamp(surrounding - source, vec3(-limit), vec3(limit)), vec3(0.));
}
vec3 gaf_finish(vec3 c){
 c=vec3(unpackHalf2x16(packHalf2x16(c.rg)),unpackHalf2x16(packHalf2x16(vec2(c.b,0.))).x);
 c=gaf_filmic(max(c*base[0].x,vec3(0.)))/gaf_filmic(vec3(base[0].y));
 if(base[1].y>.5){c=gaf_display(c*base[0].z);c=mix(vec3(.5),c,base[0].w);c=mix(vec3(dot(c,vec3(1./3.))),c,base[1].x);c=textureLod(gaf_palette,clamp(c,0.,1.),0.).rgb;}
 return c;
}
vec3 recover_twilight_shadow_color(vec3 graded, vec3 original) {
 float y = dot(graded, luma);
 float blue = max(graded.b - graded.g, 0.);
 if (base[3].x <= 0. || blue <= 0. || y <= .004 || y >= .17) return graded;
 float lost_red = original.r / max(original.g, .001) - graded.r / max(graded.g, .001);
 float mask = smoothstep(.14,.64,blue / max(y,.008)) * smoothstep(.12,.44,lost_red);
 mask *= smoothstep(.004,.017,y) * (1. - smoothstep(.075,.17,y));
 // Restore part of the red chroma from the original finish at fixed luminance.
 // Keep green and enough blue to retain the cool shadow hue.
 float missing = max(original.r * y / max(dot(original,luma),.00001) - graded.r, 0.);
 float shift = min(missing, .85 * blue * luma.b / luma.r) * mask * base[3].x;
 return graded + vec3(shift, 0., -shift * luma.r / luma.b);
}
vec3 recover_daylight_shadow_color(vec3 graded, vec3 original, vec3 previous) {
 if (base[4].x <= 0.) return previous;
 float y = dot(graded, luma);
 float original_y = dot(original, luma);
 if (y <= .003 || y >= .21 || original_y <= .001) return previous;
 float original_chroma = (max(max(original.r, original.g), original.b) - min(min(original.r, original.g), original.b)) / original_y;
 float neutral_source = 1.0 - smoothstep(.25, .65, original_chroma);
 if (neutral_source <= 0.) return previous;
 float introduced_blue = (graded.b - graded.g) / y - (original.b - original.g) / original_y;
 float lost_red = original.r / original_y - graded.r / y;
 float cool_mask = smoothstep(.13, .50, introduced_blue) * smoothstep(.07, .25, lost_red);
 float shade_mask = smoothstep(.003, .010, y) * (1. - smoothstep(.095, .21, y));
 vec3 target = original * (y / original_y);
 return mix(previous, target, base[4].x * cool_mask * neutral_source * shade_mask);
}
vec3 recover_green_shade(vec3 graded, vec3 original, float preserve_contrast) {
 if (base[4].y <= 0.0) return graded;
 float y = dot(graded, luma);
 float original_y = dot(original, luma);
 if (y <= .014 || y >= .162 || original_y <= .001) return graded;
 float green = smoothstep(.09, .30, (original.g - original.r) / original_y);
 green *= smoothstep(.19, .49, (original.g - original.b) / original_y);
 if (green <= 0.0) return graded;
 float shade = smoothstep(.014, .055, y) * (1.0 - smoothstep(.080, .162, y));
 float weight = base[4].y * green * shade;
 // Recover part of the red lost to the reference grade while keeping the cool hue.
 float restore_red = clamp(original.r * y / original_y - graded.r, 0.0, y * .21);
 float removed_green = restore_red * luma.r / luma.g;
 vec3 chroma = graded + weight * vec3(restore_red, -removed_green, 0.);
 float y_restore = clamp((original_y - y) * .50, 0.0, .022);
 // Keep the color recovery and reduce only the extra brightness at bloom-filled edges.
 float luma_retention = 1.0 - preserve_contrast * (0.40 / 0.70);
 return chroma * (1.0 + weight * y_restore * luma_retention / y);
}
// Bring distant shaded colors towards the integrated fog source at fixed luminance.
vec3 match_air_chroma(vec3 color, vec3 incident_air, float depth_weight, vec2 uv) {
 if (base[5].x <= 0.0 || depth_weight <= 0.0) return color;
 float air_y = dot(incident_air, luma);
 float y = dot(color, luma);
 if (air_y < 0.00001 || y < 0.003 || y > 0.24) return color;
 float actor = smoothstep(1.0, 1.85, length((uv - base[2].xy) * base[2].zw));
 float shade = smoothstep(0.003, 0.024, y) * (1.0 - smoothstep(0.075, 0.240, y));
 vec3 target = clamp(incident_air / air_y, vec3(0.54), vec3(1.68));
 target *= y / max(dot(target, luma), 0.00001);
 float mix_weight = clamp(base[5].x * depth_weight * actor * shade, 0.0, 0.72);
 // Preserve the color already present in the fogged source. Large shifts in
 // a single channel can make the same shaded surface change hue as the view moves.
 vec3 relative_shift = abs(target - color) / max(color, vec3(0.012));
 float strongest_shift = max(relative_shift.r, max(relative_shift.g, relative_shift.b));
 mix_weight = min(mix_weight, 0.12 / max(strongest_shift, 0.001));
 return mix(color, target, mix_weight);
}
vec3 lift_shaded_detail(vec3 color, float shadow_depth, float preserve_contrast) {
 // Keep the foreground's detail lift. Reduce it smoothly where the existing mist builds up.
 float gain = base[4].z * (1.0 - base[4].w * shadow_depth) * (1.0 - preserve_contrast);
 if (gain <= 0.0) return color;
 float luminance = dot(color, luma);
 // Preserve the darkest contacts and sunlit faces. A shared RGB gain retains the shadow hue.
 float mask = smoothstep(.004, .026, luminance) * (1.0 - smoothstep(.066, .180, luminance));
 return color * (1.0 + gain * mask);
}
"""
 var diffusion_condition := "base[1].w > 0."
 if not depth_shader.is_empty():
  helpers = depth_shader + helpers.replace("float limit = .58 * max(y, .022);", """float day_mix = 0.0;
 if (diffusion_depth.layer.w > 0.0 || base[3].y > 0.0 || base[5].x > 0.0) {
  vec2 depth_sample = gaf_diffusion_depth_sample(uv, incident_air, subject_depth_delta);
  shadow_depth = depth_sample.y;
  weight *= mix(1.0, depth_sample.x, diffusion_depth.layer.w);
  day_mix = .58 * (1.0 - base[1].w) * base[3].y * depth_sample.x * lit * dark_detail * outside_actor;
 }
 float limit = .58 * max(y, .022);
 if (base[3].z > 0.0 && day_mix > 0.0) {
  vec3 symmetric = clamp(surrounding - source, vec3(-limit), vec3(limit));
  // Spread light from a brighter neighborhood without flattening lit details.
  float spill = min(max(nearby - y, 0.0), limit);
  vec3 incident = surrounding * (spill / max(nearby, 0.00001));
  return max(source + weight * symmetric + day_mix * mix(symmetric, incident, base[3].z), vec3(0.0));
 }
 weight += day_mix;""")
  diffusion_condition += " || base[3].y > 0. || base[5].x > 0."
 fragment=fragment.replace("void main() {",helpers+"void main() {")
 fragment=fragment.replace("if (air.x > 0.0) {", "vec2 shade_uv = vec2(0.0); vec3 incident_air = vec3(0.0); float shadow_depth = 0.0; float subject_depth_delta = 1e4; float preserve_contrast = 0.0; if (air.x > 0.0 || air.y >= 2.0) {")
 fragment=fragment.replace("adjusted += spread * (air.x * bloom_gain);","if (" + diffusion_condition + ") { shade_uv = uv_air; adjusted = diffuse_humid_light(adjusted, spread, uv_air, shadow_depth, incident_air, subject_depth_delta); }" + """
  // Use the existing bloom samples to soften bright-to-dark transitions before tonemapping.
  if (base[3].w > 0.0 && air.x > 0.0) {
   adjusted += (spread - adjusted) * min(air.x * base[3].w, 0.48);
  }
  vec3 bloom_light = spread * (air.x * bloom_gain);
  if (base[5].y > 0.0 && subject_depth_delta < 5.5) {
   // Keep the late detail lift from filling a shadow already brightened by bloom.
   float bloom_ratio = dot(bloom_light, luma) / max(dot(adjusted, luma), .018);
   float outside_actor = smoothstep(1.0, 1.65, length((shade_uv - base[2].xy) * base[2].zw));
   float near_subject = 1.0 - smoothstep(1.2, 5.5, subject_depth_delta);
   preserve_contrast = base[5].y * smoothstep(.035, .15, bloom_ratio) * outside_actor * near_subject;
  }
  adjusted += bloom_light;
 """)
 fragment=fragment.replace("if (settings.x <= 0.0 && air.x <= 0.0)","if (settings.x < 0.0)")
 fragment=fragment.replace("result=vec4(inverse_display(clamp(display,0.,1.)),color.a);", """
  vec3 original_finish = gaf_finish(adjusted);
  vec3 mixed_finish = mix(original_finish, inverse_display(clamp(display,0.,1.)), base[1].z);
  vec3 previous_finish = recover_twilight_shadow_color(mixed_finish, original_finish);
  vec3 neutral_finish = recover_daylight_shadow_color(mixed_finish, original_finish, previous_finish);
  vec3 finish = recover_green_shade(neutral_finish, original_finish, preserve_contrast);
  vec3 shaded = lift_shaded_detail(finish, shadow_depth, preserve_contrast);
  result = vec4(match_air_chroma(shaded, incident_air, shadow_depth, shade_uv), color.a);
 """)
 if _render_edge:
  fragment=fragment.replace("color.a);", "color.a);result.rgb=clamp(gaf_display(result.rgb),0.,1.);")
 _report("finish_ready",true);_report("finish_bytes",131072+baseline.size())
 return fragment

func _append_diffusion_depth(rd: RenderingDevice, uniforms: Array[RDUniform]) -> String:
 if not _depth_diffusion.depth.is_valid() or not _depth_diffusion.volume.is_valid():
  return ""
 _guard.lock()
 var data := _humid_depth
 _guard.unlock()
 if data.size() != DepthDiffusion.SETTINGS_SIZE:
  return ""
 var storage := _keep(rd.storage_buffer_create(DepthDiffusion.GPU_SETTINGS_SIZE, _depth_diffusion.gpu_parameters(data)))
 var depth_sampler := _sampler(rd, RenderingDevice.SAMPLER_FILTER_NEAREST)
 var mist_sampler := _sampler(rd, RenderingDevice.SAMPLER_FILTER_LINEAR)
 if not storage.is_valid() or not depth_sampler.is_valid() or not mist_sampler.is_valid():
  return ""
 _depth_diffusion.settings_buffer = storage
 _depth_diffusion.applied = data
 uniforms.append(_sample(7, depth_sampler, _depth_diffusion.depth))
 uniforms.append(_sample(8, mist_sampler, _depth_diffusion.volume))
 var settings := RDUniform.new()
 settings.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
 settings.binding = 9
 settings.add_id(storage)
 uniforms.append(settings)
 return DepthDiffusion.shader_source()

func _prepare_pass(rd: RenderingDevice, fragment: String, framebuffer: RID, uniforms: Array[RDUniform]) -> bool:
 var first := _passes.size()
 var ready := super._prepare_pass(rd, fragment, framebuffer, uniforms)
 if fragment == APPLY and ready and _depth_diffusion.settings_buffer.is_valid():
  _depth_diffusion.uniform_set = _passes[first][2]
 return ready


func _use_finish_scratch() -> bool:
 return _render_edge and not _reference_blocked

func _finish_scratch_format(_format: int) -> int:
 return COLOR_FORMAT

func _prepare_output(rd: RenderingDevice, scratch_fb: RID, scratch: RID, uniforms: Array[RDUniform], encoded: bool) -> bool:
 if not encoded:
  return super._prepare_output(rd, scratch_fb, scratch, uniforms, false)
 if not _prepare_pass(rd, APPLY, scratch_fb, uniforms):
  return false
 if not _baseline_buffer.is_valid():
  _report("error", "Display edges require owned final color transfer")
  return false
 var parameters := RDUniform.new()
 parameters.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
 parameters.binding = 1
 parameters.add_id(_baseline_buffer)
 var linear := _sampler(rd, RenderingDevice.SAMPLER_FILTER_LINEAR)
 if not linear.is_valid() or not super._prepare_pass(rd, EDGES.FRAGMENT, _scene_framebuffer,
   [_sample(0, linear, scratch), parameters]):
  return false
 var format := rd.texture_get_format(scratch)
 _report("edge_active", true)
 _report("edge_bytes", 0) # Alias of the existing scene-color scratch target.
 _report("edge_size", [format.width, format.height])
 _report("edge_error", "")
 return true
