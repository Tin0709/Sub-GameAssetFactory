extends "res://scripts/world_map_bloom_source.gd"
## World-only alternate canopy silhouette in the native display-edge pass.
## Negative band.w identifies a projected spine instead of a vertical trunk.
## The gameplay clock, metering, transfer and fog remain owned by WorldMap.
const ANCHOR=" result = vec4(linear_display("
const FEATHER="""
 if (band.w < 0.) {
  vec2 q = (uv-band.xy)*band.z;
  q.x *= pixel.y/pixel.x;
  q.y -= clamp(q.y,band.w*.97,band.w*.06);
  bool narrow=base[5].w<0.;
  float code=abs(base[5].w);
  bool dusk=code>=4194304.;
  if(dusk)code-=4194304.;
  vec2 arm=(vec2(mod(code,2048.),floor(code/2048.))-1024.)/900.;
  q-=arm*clamp(dot(q,arm)/max(.001,dot(arm,arm)),0.,1.);
  float r=length(q*vec2(.92,1.));
  // Keep the face clear. Resolve the extra coverage on the inner
  // sides of the walking aperture as the dusk display pass fades in.
  float phase_blend=smoothstep(0.,.75,base[1].z);
  if(r>(dusk?.54:narrow?1.05-.37*phase_blend:.74) && r<(dusk?2.18:narrow?1.95+.45*phase_blend:2.5)){
   vec2 d=.57*pixel;
   vec2 e=vec2(d.x,-d.y);
   vec3 a=read_scene(uv+d).rgb,b=read_scene(uv-d).rgb;
   vec3 c=read_scene(uv+e).rgb,f=read_scene(uv-e).rgb;
   vec3 tent=.25*(a+b+c+f);
   vec3 contrast=abs(original-tent)-.24*(abs(a-b)+abs(c-f));
   float checkered=smoothstep(.004,.042,max(max(contrast.r,contrast.g),contrast.b));
   float amount=smoothstep(1.05,1.22,r)*(1.-smoothstep(1.78,1.95,r));
   float band_filter=narrow?smoothstep(.68,.92,r)*(1.-smoothstep(2.04,2.4,r)):smoothstep(.74,1.,r)*(1.-smoothstep(2.14,2.5,r));
   amount=mix(amount,dusk?smoothstep(.54,.78,r)*(1.-smoothstep(1.94,2.18,r)):band_filter,phase_blend);
   vec3 display=mix(original,filtered,base[1].z*base[5].z);
   result=vec4(linear_display(mix(display,tent,.96*amount*checkered)),1.);
   return;
  }
 }
"""

# Convert Jade's eye-space depth to the vertical span used by both canopy passes.
static func walk_span(camera:Camera3D,pos:Vector3)->float:
	if camera.projection==Camera3D.PROJECTION_ORTHOGONAL:return camera.size
	var depth:=camera.global_basis.z.dot(camera.global_position-pos)
	return 2.*depth*tan(deg_to_rad(camera.fov)*.5)

func follow(camera:Camera3D,pos:Vector3,lead:Vector3,enabled_here:bool,stronger:=true):
	if not enabled_here and window==Vector4.ZERO:return
	var band=Vector4.ZERO
	var code=0.
	if enabled_here:
		var size=camera.get_viewport().get_visible_rect().size
		if size.x>0. and size.y>0.:
			var uv=camera.unproject_position(pos)/size
			var axes=camera.global_basis.transposed()
			var spine=axes*Vector3.UP*1.72
			band=Vector4(uv.x,uv.y,walk_span(camera,pos),-spine.y)
			# Two eleven-bit signed offsets share the unused top field.
			var arm=axes*lead.limit_length(1.06)
			code=roundf(arm.x*900.)+1024.+2048.*(roundf(-arm.y*900.)+1024.)
	window=band
	# The sign selects the ordinary walking rim without changing fog or aperture.
	extension=code if stronger else -code
	_guard.lock()
	if band!=_rim_state or absf(code)!=_rim_arm:
		_rim_state=band
		_rim_arm=absf(code)
		_pending=_pack_rim(band,_rim_arm)
	_guard.unlock()

# Phase.refresh publishes the gameplay edge weight after camera motion.
# The county has a moving aperture in place of the lab's single trunk.
var window=Vector4.ZERO
var extension=0.
var lantern=false
func set_display_edges(value:float,_opening:=Vector4.ZERO,_top:=0.)->void:
	# Both arm components occupy 11 bits each. Bit 22 is exact in float32.
	var tag=4194304. if lantern and extension<0. else 0.
	super.set_display_edges(value,window,extension-tag)

# At noon there is no final display pass. Resolve the same thin annulus
# in the existing local exposure fragment before metering the source pixel.
const NOON_RIM="""
layout(set=0,binding=3,std140) uniform Canopy { vec4 foot; vec4 motion; };
vec3 canopy_source(vec3 original){
 if(foot.w>=0.)return original;
 ivec2 size=textureSize(source_color,0);
 vec2 q=(gl_FragCoord.xy-foot.xy*vec2(size))*(foot.z/float(size.y));
 q.y-=clamp(q.y,foot.w*.97,foot.w*.06);
 q-=motion.xy*clamp(dot(q,motion.xy)/max(.001,dot(motion.xy,motion.xy)),0.,1.);
 float r=length(q*vec2(.92,1.));
 if(r<=1.05 || r>=1.95)return original;
 vec2 uv=gl_FragCoord.xy/vec2(size);
 vec2 d1=.57/vec2(size), d2=vec2(d1.x,-d1.y);
 vec3 a=textureLod(source_color,uv+d1,0.).rgb;
 vec3 b=textureLod(source_color,uv-d1,0.).rgb;
 vec3 c=textureLod(source_color,uv+d2,0.).rgb;
 vec3 d=textureLod(source_color,uv-d2,0.).rgb;
 vec3 avg=.25*(a+b+c+d);
 vec3 peak=abs(original-avg)-.24*(abs(a-b)+abs(c-d));
 float dots=smoothstep(.004,.039,max(max(peak.r,peak.g),peak.b));
 return mix(original,avg,.96*dots*smoothstep(1.05,1.22,r)*(1.-smoothstep(1.78,1.95,r)));
}
"""
var _rim_buffer:=RID()
var _rim_state:=Vector4.ZERO
var _rim_arm:=0.
var _uploaded:=PackedByteArray()
var _pending:=PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.]).to_byte_array()

func _rim_bytes()->PackedByteArray:
	_guard.lock()
	var state:=_pending
	_guard.unlock()
	return state

func _pack_rim(band:Vector4,arm:float)->PackedByteArray:
	return PackedFloat32Array([band.x,band.y,band.z,band.w,(fmod(arm,2048.)-1024.)/900.,(floorf(arm/2048.)-1024.)/900.,0.,0.]).to_byte_array()

func _render_callback(kind:int,data:RenderData)->void:
	if kind==effect_callback_type and _rim_buffer.is_valid():
		var next:=_rim_bytes()
		if next!=_uploaded:
			RenderingServer.get_rendering_device().buffer_update(_rim_buffer,0,32,next)
			_uploaded=next
	super._render_callback(kind,data)

func _release(rd:RenderingDevice)->void:
	_rim_buffer=RID()
	super._release(rd)

# The upstream finish binds its display pass directly on its parent.
# Only specialize that pass here. Reuse scratch and the same 112 bytes.
func _prepare_output(rd:RenderingDevice,fb:RID,scratch:RID,uniforms:Array[RDUniform],encoded:bool)->bool:
	if not encoded and not _reference_requested and not _render_finish:
		_uploaded=_rim_bytes()
		_rim_buffer=_keep(rd.uniform_buffer_create(32,_uploaded))
		if _rim_buffer.is_valid():
			var region=RDUniform.new()
			region.binding=3
			region.uniform_type=RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
			region.add_id(_rim_buffer)
			var bindings=uniforms.duplicate()
			# The scene centre still uses texelFetch. Reuse the meter's linear
			# sampler only for the four diagonal taps on the walking rim.
			bindings[0]=_sample(0,uniforms[1].get_ids()[0],uniforms[0].get_ids()[1])
			bindings.append(region)
			var code=APPLY.replace("void main() {",NOON_RIM+"void main() {").replace(
				"float log_area = sample_meter_area(gl_FragCoord.xy);",
				"color.rgb=canopy_source(color.rgb);\n	float log_area = sample_meter_area(gl_FragCoord.xy);")
			return _prepare_pass(rd,code,_scene_framebuffer,bindings)
	if not encoded or not EDGES.FRAGMENT.contains(ANCHOR):
		return super._prepare_output(rd,fb,scratch,uniforms,encoded)
	if not _prepare_pass(rd,APPLY,fb,uniforms) or not _baseline_buffer.is_valid():return false
	var params=RDUniform.new()
	params.uniform_type=RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	params.binding=1
	params.add_id(_baseline_buffer)
	var linear=_sampler(rd,RenderingDevice.SAMPLER_FILTER_LINEAR)
	if not linear.is_valid():return false
	var code=EDGES.FRAGMENT.replace(ANCHOR,FEATHER+ANCHOR)
	if not _prepare_pass(rd,code,_scene_framebuffer,[_sample(0,linear,scratch),params]):return false
	var format=rd.texture_get_format(scratch)
	_report("edge_active",true)
	_report("edge_bytes",0)
	_report("edge_size",[format.width,format.height])
	_report("edge_error","")
	_report("forest_rim",true)
	return true
