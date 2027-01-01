extends "res://scripts/world_map_local_exposure.gd"
## Resolve only the moving canopy rim in the existing HDR pass. No scene capture or added draw.
## Like WorldMap's display-space trunk tent, but confined to the projected
## brush rim, in linear light. The untouched centre includes Jade.
const RIM="""
layout(set=0,binding=1,std140) uniform Walk { vec4 feet; vec4 lead; };
void main() {
 resolve_scene();
 if(feet.z<=0.)return;
 vec2 screen=vec2(textureSize(scene_color,0));
 vec2 pixel=1./screen;
 vec2 uv=gl_FragCoord.xy*pixel;
 vec2 v=(uv-feet.xy)*feet.z;
 v.x*=screen.x/screen.y;
 v.y+=clamp(-v.y,.06*feet.w,.97*feet.w);
 v-=lead.xy*clamp(dot(v,lead.xy)/max(.001,dot(lead.xy,lead.xy)),0.,1.);
 float r=length(v*vec2(.92,1.));
 bool wide=lead.w>1.;
 if(r<=1.03 || r>=1.98)return;
 float amount=wide?smoothstep(1.03,1.195,r)*(1.-smoothstep(1.8,1.98,r)):
                   smoothstep(1.08,1.26,r)*(1.-smoothstep(1.73,1.92,r));
 vec2 d=.56*pixel;
 vec2 q=vec2(d.x,-d.y);
 vec3 a=read_scene(uv+d).rgb,b=read_scene(uv-d).rgb;
 vec3 c=read_scene(uv+q).rgb,e=read_scene(uv-q).rgb;
 vec3 tent=.25*(a+b+c+e);
 if(lead.w>0.){
    // Four shifted bilinear footprints overlap on a screen-door pattern.
    // A real leaf silhouette or a line marking has opposing gradients.
    float spread=abs(guide(a)-guide(b))+abs(guide(c)-guide(e));
    float point=abs(guide(read_scene(uv).rgb)-guide(tent));
    amount*=smoothstep(.003,wide?.032:.039,point-.25*spread);
 }
 result.rgb=mix(result.rgb,tent,amount*lead.z);
}
"""
var band:=RID()
var pending:=PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.]).to_byte_array()
var current:=PackedByteArray()
var power=.78
var adaptive=0.

func frame(camera:Camera3D,pos:Vector3,lead:Vector3,active:bool):
	var state=PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.])
	if active:
		var size=camera.get_viewport().get_visible_rect().size
		if size.x>0. and size.y>0.:
			var pivot=camera.unproject_position(pos)/size
			var view=camera.global_basis.transposed()
			var delta=view*lead
			var spine=view*Vector3.UP*1.72
			var span=preload("forest_edges.gd").walk_span(camera,pos)
			state=PackedFloat32Array([pivot.x,pivot.y,span,spine.y,delta.x,-delta.y,power,adaptive])
	_guard.lock()
	pending=state.to_byte_array()
	_guard.unlock()

func _prepare_pass(rd:RenderingDevice,fragment:String,framebuffer:RID,uniforms:Array[RDUniform])->bool:
	if fragment==EDGES.SCENE_HDR:
		_guard.lock()
		current=pending
		_guard.unlock()
		band=_keep(rd.uniform_buffer_create(32,current))
		if not band.is_valid():return false
		var bounds=RDUniform.new()
		bounds.uniform_type=RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
		bounds.binding=1
		bounds.add_id(band)
		uniforms.append(bounds)
		fragment=fragment.replace("void main()", "void resolve_scene()")+RIM
		_report("rim_bytes",32)
	return super._prepare_pass(rd,fragment,framebuffer,uniforms)

func _render_callback(kind:int,data:RenderData)->void:
	if band.is_valid() and kind==effect_callback_type:
		_guard.lock()
		var next=pending
		_guard.unlock()
		if current!=next:
			current=next
			RenderingServer.get_rendering_device().buffer_update(band,0,32,current)
	super._render_callback(kind,data)

func _release(rd:RenderingDevice)->void:
	band=RID()
	_report("rim_bytes",0)
	super._release(rd)
