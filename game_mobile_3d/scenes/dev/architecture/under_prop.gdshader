shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform bool foot=false;
void fragment(){
	vec2 d = abs(UV - .5) * 2.;
	ALBEDO = vec3(.026, .012, .007);
	ALPHA = foot ? .51*(1.-smoothstep(.14,1.,length(d))) : .38*(1.-smoothstep(.56,1.,max(d.x,d.y)));
}
