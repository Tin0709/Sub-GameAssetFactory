extends Node3D
## Shared camera-scoped medium. No scene-color/depth copy or fullscreen overlay.
const FIELD=preload("res://scripts/world_map_mist_field.gd")
const MistSkyField = preload("res://scripts/mist_sky_field.gd")
const LocalMistRegion=preload("res://scripts/local_mist_region.gd")
# The rear fade spans 5.8 m. A combined shift of at most 2.1 m keeps sampled depths increasing.
const MAX_FRONT_TRANSFER_M := 2.1
static var _owner:WeakRef
var effect:CompositorEffect
var noise:ImageTexture
var _camera:Camera3D
var _profile:Dictionary={}
var _actor:=Vector3.ZERO
var _base:=0.
var _clock:=0.
var _radius:=8.
var _bound_generation:=-1
var _gate:=false
var _sky_field: MistSkyField
var _sky_current: Callable
var noise_strength:=1.
var screen_tile_pixels := 16
var recovered_point_kernel:=false
var material_provider:Callable
var compositor_owned:Callable
var medium_state:Callable
var light_provider:Callable
var path_light_provider: Callable
var lantern_blockers: Callable
var lantern_light: OmniLight3D

func _lantern_grid() -> PackedByteArray:
 if not is_instance_valid(lantern_light) or not lantern_light.shadow_enabled or not lantern_light.visible \
   or not lantern_blockers.is_valid() or _profile.get("player_light_weight",0.)<=0.:
  return PackedByteArray()
 return lantern_blockers.call(_actor+Vector3.UP*1.4,lantern_light.shadow_opacity)

var _variants:Dictionary={}
var _bound_materials:Dictionary={}
var _owned_compositor:Compositor
var _previous_compositor:Compositor
var _local_region:LocalMistRegion
var _other_local_region: LocalMistRegion
var _other_local_gain := 0.
var _local_gain:=0.
var _additional_region:LocalMistRegion
var _additional_gain:=0.
func setup()->void:
 name="SpatialAtmosphereVolume";process_mode=Node.PROCESS_MODE_ALWAYS;process_priority=100
 _camera=get_parent() as Camera3D
 effect=FIELD.new();effect.enabled=false
 _owner=weakref(self)
 RenderingServer.global_shader_parameter_set("gaf_mist_enabled",false)
 RenderingServer.global_shader_parameter_set("gaf_mist_front_transfer",0.)
 RenderingServer.global_shader_parameter_set("gaf_mist_front_scatter_advance",0.)
 RenderingServer.global_shader_parameter_set("gaf_local_mist_center",Vector4.ZERO)
 RenderingServer.global_shader_parameter_set("gaf_additional_mist_center",Vector4.ZERO)
 RenderingServer.global_shader_parameter_set("gaf_overlap_mist_center",Vector4.ZERO)
 var image:=Image.create(64,64,false,Image.FORMAT_RF)
 var source:=FastNoiseLite.new();source.seed=318;source.frequency=.04;source.fractal_octaves=3
 for y in 64:
  for x in 64:
   image.set_pixel(x,y,Color(clampf(source.get_noise_2d((x-32)*4.,(y-32)*4.)*.5+.5,0.,1.),0,0))
 noise=ImageTexture.create_from_image(image);hide()
func set_sky_field(field: MistSkyField, current := Callable()) -> void:
 # A volume keeps one field for the lifetime of its compositor.
 if effect == null or effect.enabled or _sky_field != null or field == null or not field.is_valid():
  return
 _sky_field = field
 _sky_current = current
 effect.sky_grid = field.texture

func has_sky_field() -> bool:
 return _sky_field != null

func _sky_parameters() -> PackedFloat32Array:
 if not has_sky_field():
  return PackedFloat32Array()
 var source: Vector4 = _profile.get("sky_scatter_source", Vector4.ZERO)
 var ambient: Vector2 = _profile.get("canopy_scatter_occlusion", Vector2.ZERO)
 if not ambient.is_finite() or ambient.x <= 0. or ambient.y <= 0.:
  ambient = Vector2.ZERO
 ambient.x = clampf(ambient.x, 0., .8)
 if (source.w > 0. or ambient.x > 0.) and _sky_current.is_valid() and not _sky_current.call():
  source = Vector4.ZERO
  ambient = Vector2.ZERO
 return _sky_field.parameters(source, ambient)

func publish(p:Dictionary,actor:Vector3,base:float,time:float,_ortho:bool,radius:float)->void:
 _profile=p;_actor=actor;_base=base;_clock=time;_radius=radius
func set_local_region(region:LocalMistRegion,gain:float)->void:
 _local_region=region;_local_gain=gain;_other_local_region=null;_other_local_gain=0.
func set_local_region_for_phase(region:LocalMistRegion,gain:float,alternate:LocalMistRegion,alternate_gain:float)->void:
 if alternate!=null and alternate_gain>0. and (region==null or gain<=0.):
  set_local_region(alternate,alternate_gain)
  _other_local_region=region
 else:
  set_local_region(region,gain)
  _other_local_region=alternate
  _other_local_gain=alternate_gain
func set_additional_local_region(region:LocalMistRegion,gain:float)->void:
 _additional_region=region;_additional_gain=gain
func set_warm_emitter(point:Vector3)->void:
 if point.is_finite():_actor=point-Vector3.UP*1.4
func _append(v:Vector3,values:PackedFloat32Array,w:float=0.)->void:values.append_array(PackedFloat32Array([v.x,v.y,v.z,w]))
func _depth_schedule(origin: Vector3, ray: Vector3, overcast_weight: float) -> Vector3:
 var weight: float = _profile.get("depth_sampling_weight", 0.)
 var start: float = _profile.fog_begin
 if weight <= 0. or not is_finite(weight) or _camera.projection != Camera3D.PROJECTION_ORTHOGONAL \
   or not is_finite(start) or start <= 1. or start >= _camera.far - 1.:
  return Vector3.ZERO
 var layer: Vector3 = _profile.get("near_layer", Vector3.ZERO)
 var first := minf(layer.x, start)
 # Include inactive pockets so their fade doesn't move the grid's origin.
 for region: LocalMistRegion in [_local_region, _other_local_region, _additional_region]:
  if region == null:
   continue
  var shape := region.render_parameters(1., overcast_weight)
  if shape.size() != 12:
   continue
  var center := Vector3(shape[0], shape[1], shape[2])
  var radii := Vector3(shape[4], shape[5], shape[6])
  # Closest depth of the ellipsoid across the orthographic image plane.
  first = minf(first, ray.dot(center - origin) - (ray * radii).length())
 first = clampf(first - .005, 0., start - .5)
 # A pocket near the camera leaves too little empty depth to redistribute.
 weight *= smoothstep(.23, .34, first / start)
 return Vector3(first, start, clampf(weight, 0., 1.)) if weight > 0. else Vector3.ZERO

func _process(_delta:float)->void:
 if effect==null:return
 if _owner==null or _owner.get_ref()!=self:effect.enabled=false;_gate=false;_sync_materials(false);return
 var active:=visible and is_visible_in_tree() and not _profile.is_empty() and _camera!=null
 effect.enabled=active
 if not active:
  if _gate:
   RenderingServer.global_shader_parameter_set("gaf_local_mist_center",Vector4.ZERO)
   RenderingServer.global_shader_parameter_set("gaf_additional_mist_center",Vector4.ZERO)
   RenderingServer.global_shader_parameter_set("gaf_overlap_mist_center",Vector4.ZERO)
  _set_gate(false);_sync_materials(false);return
 var compositor:=_camera.compositor
 if compositor==null or not effect in compositor.compositor_effects:
  # The showcase exposure owner explicitly grants its single-camera resource.
  # All other resources are borrowed: clone the list, including environment fallback.
  if compositor==null or not compositor_owned.is_valid() or not compositor_owned.call(compositor):
   _previous_compositor=compositor
   var source:=compositor
   if source==null:
    var world_environment:=_camera.get_tree().current_scene.get_node_or_null("WorldEnvironment") if _camera.get_tree().current_scene!=null else null
    if world_environment is WorldEnvironment:source=world_environment.compositor
   compositor=Compositor.new()
   if source!=null:compositor.compositor_effects=source.compositor_effects.duplicate()
   _owned_compositor=compositor;_camera.compositor=compositor
  var effects=compositor.compositor_effects.duplicate();effects.append(effect);compositor.compositor_effects=effects
 var viewport_size:=_camera.get_viewport().get_visible_rect().size
 var tile := float(screen_tile_pixels)
 var size:=Vector2i(clampi(ceili(viewport_size.x/tile),16,128),clampi(ceili(viewport_size.y/tile),16,96))
 var is_ortho:=_camera.projection==Camera3D.PROJECTION_ORTHOGONAL
 var origin:=_camera.global_position
 var tl:=_camera.project_position(Vector2.ZERO,1.)
 var tr:=_camera.project_position(Vector2(viewport_size.x,0),1.)
 var bl:=_camera.project_position(Vector2(0,viewport_size.y),1.)
 var ray:Vector3
 var dx:=Vector3.ZERO;var dy:=Vector3.ZERO;var ray_dx:=Vector3.ZERO;var ray_dy:=Vector3.ZERO
 if is_ortho:
  ray=-_camera.global_basis.z;origin=tl-ray;dx=tr-tl;dy=bl-tl
 else:
  ray=tl-origin;ray_dx=tr-tl;ray_dy=bl-tl
 var data:=PackedFloat32Array()
 var near_layer:Vector3=_profile.get("near_layer",Vector3.ZERO)
 if not is_ortho or near_layer.y<=0. or near_layer.x<=0. or near_layer.x>=float(_profile.fog_begin):
  near_layer=Vector3.ZERO
 _append(origin,data,near_layer.x)
 _append(dx,data,near_layer.y)
 _append(dy,data,near_layer.z)
 var near_scatter:Vector3=_profile.get("near_scatter",Vector3.ZERO) if near_layer.y>0. else Vector3.ZERO
 _append(ray,data,near_scatter.z)
 _append(ray_dx,data,near_scatter.x)
 _append(ray_dy,data,near_scatter.y)
 data.append_array(PackedFloat32Array([_profile.volume_density,_profile.height_falloff,_base,_clock]))
 var rgb:Vector3=_profile.fog_color;var color:=Color(rgb.x,rgb.y,rgb.z).srgb_to_linear()
 var linear:Vector3=_profile.get("linear_scatter_rgb",Vector3(color.r,color.g,color.b))
 _append(linear,data,float(_profile.get("scatter_energy",.25)))
 _append(_actor,data,_profile.player_light_weight)
 var warm:Vector3=_profile.player_light_color;var warm_linear:=Color(warm.x,warm.y,warm.z).srgb_to_linear()
 _append(Vector3(warm_linear.r,warm_linear.g,warm_linear.b),data,_radius)
 data.append_array(PackedFloat32Array([_profile.fog_begin,_camera.far,noise_strength,1. if recovered_point_kernel else 0.]))
 var light:Dictionary=light_provider.call()if light_provider.is_valid()else {"valid":false}
 var light_rid:=RID()
 if light.get("texture")!=null:light_rid=light.texture.get_rid()
 var near_fade_start := float(_profile.get("near_fade_start", 0.)) if near_layer.y > 0. else 0.
 if light.get("valid",false):
  var ambient_floor := clampf(float(light.get("ambient_floor", .2)), 0., 1.)
  _append(light.origin,data,1.);_append(light.step,data,ambient_floor);_append(light.dimensions,data,near_fade_start)
 else:
  for i in 2:_append(Vector3.ZERO,data)
  _append(Vector3.ZERO,data,near_fade_start)
 var schedule := Vector3.ZERO
 var local:=PackedFloat32Array()
 var additional:=PackedFloat32Array()
 var overlap := PackedFloat32Array()
 var overcast_weight: float = _profile.get("region_overcast_weight", 0.)
 if effect.has_method("configure_with_local_mist"):
  if near_layer.y>0. and _local_region!=null and _local_gain>0.:
   local=_local_region.render_parameters(_local_gain, overcast_weight)
  var path:PackedFloat32Array=path_light_provider.call() if path_light_provider.is_valid() else PackedFloat32Array()
  if effect.has_method("configure_with_mist_regions"):
   if near_layer.y>0. and _additional_region!=null and _additional_gain>0.:
    additional=_additional_region.render_parameters(_additional_gain, overcast_weight)
   if effect.has_method("configure_with_depth_scatter"):
    if near_layer.y > 0. and _other_local_region != null and _other_local_gain > 0.:
     overlap = _other_local_region.render_parameters(_other_local_gain, overcast_weight)
    schedule = _depth_schedule(origin, ray, overcast_weight)
    var depth_scatter := float(_profile.get("depth_scatter",0.)) if near_layer.y>0. else 0.
    var depth_color: Vector3 = _profile.get("depth_scatter_color",Vector3.ZERO)
    var depth_optical := float(_profile.get("depth_optical",0.)) if near_layer.y>0. else 0.
    var depth_offset := float(_profile.get("depth_scatter_offset", effect.DEPTH_SCATTER_START_M)) if near_layer.y>0. else float(effect.DEPTH_SCATTER_START_M)
    var morning_optical := float(_profile.get("morning_optical",0.)) if near_layer.y>0. else 0.
    var depth_ramp := float(_profile.get("depth_scatter_ramp", effect.DEPTH_SCATTER_RAMP_M))
    effect.configure_with_depth_scatter(data.to_byte_array(),size,noise.get_rid(),light_rid,path,local,additional,depth_scatter,depth_color,depth_optical,depth_offset,morning_optical,depth_ramp,
     _profile.get("ground_haze", PackedFloat32Array()) if near_layer.y > 0. else PackedFloat32Array(),
     _profile.get("entry_scatter_gain", 0.) if near_layer.y > 0. else 0.,
     _sky_parameters(), _profile.get("entry_depth_balance", 0.), _profile.get("rear_ambient", PackedFloat32Array()),
     _profile.get("near_clearance", 0.), schedule, overlap, _lantern_grid())
   else:
    effect.configure_with_mist_regions(data.to_byte_array(),size,noise.get_rid(),light_rid,path,local,additional)
  else:
   effect.configure_with_local_mist(data.to_byte_array(),size,noise.get_rid(),light_rid,path,local)
 elif path_light_provider.is_valid() and effect.has_method("configure_path_light"):
  effect.configure_path_light(data.to_byte_array(),size,noise.get_rid(),light_rid,path_light_provider.call())
 else:
  effect.configure(data.to_byte_array(),size,noise.get_rid(),light_rid)
 var state:Dictionary=effect.snapshot()
 # An active receiver can use the replacement texture once it has storage.
 # The pre-opaque pass writes it before the material samples it.
 var ready: bool = (state.ready or (_gate and state.bytes > 0)) and state.error.is_empty()
 if medium_state.is_valid():medium_state.call(ready,str(state.error))
 if ready:
  if _bound_generation!=int(state.rebuilds):
   RenderingServer.global_shader_parameter_set("gaf_mist_volume",effect.texture);_bound_generation=state.rebuilds
  RenderingServer.global_shader_parameter_set("gaf_mist_far",_camera.far)
  RenderingServer.global_shader_parameter_set("gaf_mist_near_entry",near_layer.x)
  RenderingServer.global_shader_parameter_set("gaf_mist_depth_schedule",schedule)
  var shift: float = _profile.get("front_transfer_m", 0.)
  shift = clampf(shift, 0., MAX_FRONT_TRANSFER_M) if near_layer.y > 0. and is_finite(shift) else 0.
  RenderingServer.global_shader_parameter_set("gaf_mist_front_transfer",shift)
  var scatter_advance: float = _profile.get("front_scatter_advance_m", 0.)
  scatter_advance = clampf(scatter_advance, 0., MAX_FRONT_TRANSFER_M - shift) if near_layer.y > 0. and is_finite(scatter_advance) else 0.
  RenderingServer.global_shader_parameter_set("gaf_mist_front_scatter_advance",scatter_advance)
  RenderingServer.global_shader_parameter_set("gaf_mist_camera_position",_camera.global_position)
  RenderingServer.global_shader_parameter_set("gaf_mist_camera_direction",-_camera.global_basis.z)
  var projection:=_camera.get_camera_projection()
  RenderingServer.global_shader_parameter_set("gaf_mist_projection_scale",Vector2(projection.x.x,projection.y.y))
  if local.size()==12 or additional.size()==12 or overlap.size()==12:
   RenderingServer.global_shader_parameter_set("gaf_local_mist_origin",origin)
   RenderingServer.global_shader_parameter_set("gaf_local_mist_dx",dx)
   RenderingServer.global_shader_parameter_set("gaf_local_mist_dy",dy)
  _publish_region(&"gaf_local_mist_center",&"gaf_local_mist_radii",local)
  _publish_region(&"gaf_additional_mist_center",&"gaf_additional_mist_radii",additional)
  _publish_region(&"gaf_overlap_mist_center",&"gaf_overlap_mist_radii",overlap)
 _set_gate(ready);_sync_materials(ready)
func suspend() -> void:
 hide()
 _process(0.)

func _publish_region(center: StringName, radii: StringName, parameters: PackedFloat32Array) -> void:
 if parameters.size()!=12:
  RenderingServer.global_shader_parameter_set(center,Vector4.ZERO)
  return
 RenderingServer.global_shader_parameter_set(radii,Vector3(parameters[4],parameters[5],parameters[6]))
 RenderingServer.global_shader_parameter_set(center,Vector4(parameters[0],parameters[1],parameters[2],parameters[3]))
func _sync_materials(active:bool):
 var current: Dictionary = {}
 if active and material_provider.is_valid():
  for m:ShaderMaterial in material_provider.call():
   if m==null:continue
   var key := m.get_instance_id()
   current[key] = true
   if not _bound_materials.has(key):_bound_materials[key]=weakref(m)
 for key in _bound_materials.keys():
  var m:ShaderMaterial=_bound_materials[key].get_ref()
  if m==null:_bound_materials.erase(key);continue
  var base:Shader=base_shader(m.shader)
  if base==null or not base.code.contains("GAF_SHARED_MIST"):
   _bound_materials.erase(key)
   continue
  var target:=base
  if current.has(key):
   target=material_variant(base)
  else:_bound_materials.erase(key)
  if m.shader!=target:m.shader=target
func prepare_visible_receivers() -> void:
 # Prepare shader variants without binding them before the mist field is ready.
 if not visible or not material_provider.is_valid():
  return
 for material: ShaderMaterial in material_provider.call():
  if material == null:
   continue
  var base := base_shader(material.shader)
  if base != null and base.code.contains("GAF_SHARED_MIST"):
   material_variant(base).get_rid()

func material_variant(base:Shader)->Shader:
 if not _variants.has(base):
  var wrapped:=Shader.new()
  wrapped.code=base.code.replace("shader_type spatial;","shader_type spatial;\n#define GAF_SHARED_MIST")
  wrapped.set_meta("gaf_mist_base",base)
  _variants[base]=wrapped
 return _variants[base]
static func base_shader(shader:Shader)->Shader:
 return shader.get_meta("gaf_mist_base",shader) if shader!=null else null
func _set_gate(value:bool):
 if value==_gate:return
 _gate=value;RenderingServer.global_shader_parameter_set("gaf_mist_enabled",value)
 if not value:
  RenderingServer.global_shader_parameter_set("gaf_mist_front_transfer",0.)
  RenderingServer.global_shader_parameter_set("gaf_mist_front_scatter_advance",0.)
func failure()->String:return "" if effect==null else str(effect.snapshot().error)
func _exit_tree():
 if effect==null:return
 effect.enabled=false;_sync_materials(false)
 if _camera!=null and is_instance_valid(_camera) and _camera.compositor!=null:
  var effects=_camera.compositor.compositor_effects.duplicate();effects.erase(effect);_camera.compositor.compositor_effects=effects
  if _camera.compositor==_owned_compositor:_camera.compositor=_previous_compositor
 if _owner!=null and _owner.get_ref()==self:
  RenderingServer.global_shader_parameter_set("gaf_mist_enabled",false)
  RenderingServer.global_shader_parameter_set("gaf_mist_front_transfer",0.)
  RenderingServer.global_shader_parameter_set("gaf_mist_front_scatter_advance",0.)
  RenderingServer.global_shader_parameter_set("gaf_local_mist_center",Vector4.ZERO)
  RenderingServer.global_shader_parameter_set("gaf_additional_mist_center",Vector4.ZERO)
  RenderingServer.global_shader_parameter_set("gaf_overlap_mist_center",Vector4.ZERO)
  RenderingServer.global_shader_parameter_set("gaf_mist_volume",null);_owner=null
 RenderingServer.call_on_render_thread(effect.release_on_render_thread)

static func integral(origin:Vector3,end:Vector3,density:float,falloff:float,base:float,begin:float,count:int)->float:
 var distance:=origin.distance_to(end)
 if distance<=begin:return 0.
 var ds:float=(distance-begin)/count;var sum:=0.
 for i in count:
  var p:=origin.lerp(end,(begin+(i+.5)*ds)/distance)
  sum+=density*exp(clampf(-(p.y-base)*falloff,-16.,2.))*ds
 return sum
