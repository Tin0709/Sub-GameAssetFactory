shader_type spatial;
render_mode cull_disabled;
uniform sampler2D paving:source_color,filter_nearest_mipmap_anisotropic;
uniform sampler2D pools:filter_linear,repeat_disable;
uniform vec2 finish;
uniform float strength;
varying vec2 chart;
void vertex(){
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	chart=(at.xz+vec2(186.,51.))/vec2(72.,70.);
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=texture(paving,UV).rgb;
	ROUGHNESS=finish.x;
	SPECULAR=finish.y;
	if(strength>0.){
		vec2 light=texture(pools,chart).rg;
		vec3 glow=light.r*vec3(1.,.504,.157)+light.g*vec3(.87,.818,.637);
		EMISSION=strength*glow*(.037+.86*ALBEDO);
	}
}
