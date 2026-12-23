shader_type spatial;
render_mode cull_back, depth_draw_never;
uniform float fade=1.;
void fragment(){
	ALBEDO=vec3(.41,.69,.72);
	ROUGHNESS=.24;
	ALPHA=fade*(.13+.16*pow(1.-abs(dot(NORMAL,VIEW)),3.));
}
