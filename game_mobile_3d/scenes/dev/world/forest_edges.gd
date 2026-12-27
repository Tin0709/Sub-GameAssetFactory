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
  float code=base[5].w;
  vec2 arm=(vec2(mod(code,2048.),floor(code/2048.))-1024.)/900.;
  q-=arm*clamp(dot(q,arm)/max(.001,dot(arm,arm)),0.,1.);
  float r=length(q*vec2(.92,1.));
  if(r>.74 && r<2.5){
   vec2 d=.57*pixel;
   vec2 e=vec2(d.x,-d.y);
   vec3 a=read_scene(uv+d).rgb,b=read_scene(uv-d).rgb;
   vec3 c=read_scene(uv+e).rgb,f=read_scene(uv-e).rgb;
   vec3 tent=.25*(a+b+c+f);
   vec3 contrast=abs(original-tent)-.24*(abs(a-b)+abs(c-f));
   float checkered=smoothstep(.004,.042,max(max(contrast.r,contrast.g),contrast.b));
   float amount=smoothstep(.74,1.,r)*(1.-smoothstep(2.14,2.5,r));
   vec3 display=mix(original,filtered,base[1].z*base[5].z);
   result=vec4(linear_display(mix(display,tent,.96*amount*checkered*smoothstep(0.,.75,base[1].z))),1.);
   return;
  }
 }
"""

func follow(camera:Camera3D,pos:Vector3,lead:Vector3,enabled_here:bool):
	if not enabled_here and window==Vector4.ZERO:return
	var band=Vector4.ZERO
	var code=0.
	if enabled_here and camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
		var size=camera.get_viewport().get_visible_rect().size
		if size.x>0. and size.y>0.:
			var uv=camera.unproject_position(pos)/size
			var axes=camera.global_basis.transposed()
			var spine=axes*Vector3.UP*1.72
			band=Vector4(uv.x,uv.y,camera.size,-spine.y)
			# Two eleven-bit signed offsets share the unused top field.
			var arm=axes*lead.limit_length(1.06)
			code=roundf(arm.x*900.)+1024.+2048.*(roundf(-arm.y*900.)+1024.)
	window=band
	extension=code

# Phase.refresh publishes the gameplay edge weight after camera motion.
# The county has a moving aperture in place of the lab's single trunk.
var window=Vector4.ZERO
var extension=0.
func set_display_edges(value:float,_opening:=Vector4.ZERO,_top:=0.)->void:
	super.set_display_edges(value,window,extension)

# The upstream finish binds its display pass directly on its parent.
# Only specialize that pass here. Reuse scratch and the same 112 bytes.
func _prepare_output(rd:RenderingDevice,fb:RID,scratch:RID,uniforms:Array[RDUniform],encoded:bool)->bool:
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
