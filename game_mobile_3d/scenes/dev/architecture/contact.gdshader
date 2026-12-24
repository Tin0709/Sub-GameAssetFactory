shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
varying vec2 ground;
void vertex(){ground=VERTEX.xz;}
float soft_box(vec2 center,vec2 half_size,float falloff){
	float d=length(max(abs(ground-center)-half_size,vec2(0.)));
	return 1.-smoothstep(0.,falloff,d);
}
void fragment(){
	float contact=soft_box(vec2(0.),vec2(1.97),.95)*.48;
	contact=max(contact,soft_box(vec2(2.65,1.6),vec2(.46),.56)*.42);
	contact=max(contact,soft_box(vec2(1.55,5.35),vec2(.46),.56)*.42);
	contact=max(contact,soft_box(vec2(-2.86,2.),vec2(.56,.52),.51)*.46);
	ALBEDO=vec3(.022,.014,.012);
	ALPHA=contact;
}
