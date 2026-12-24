shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment(){
	vec2 d = abs(UV - .5) * 2.;
	ALBEDO = vec3(.026, .012, .007);
	ALPHA = .32 * (1.-smoothstep(.56,1.,max(d.x,d.y)));
}
