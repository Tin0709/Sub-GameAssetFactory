shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform float age;
uniform vec4 wall_plane = vec4(0.,0.,0.,1.);
void fragment(){
 vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
 float clip_wall=smoothstep(0.,0.23,dot(world,wall_plane.xyz)+wall_plane.w);
 float d=length(UV-vec2(0.5));
 float blink=1.-smoothstep(0.015,0.18,age);
 ALBEDO=vec3(3.,1.15,0.13)*exp(-24.*d*d)+vec3(5.,4.,2.)*exp(-115.*d*d)*blink;
 ALPHA=clip_wall*(1.-smoothstep(0.,0.27,age))*(1.-smoothstep(0.31,0.49,d));
}
