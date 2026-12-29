shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://scenes/dev/architecture/yard_window.gdshaderinc"
uniform sampler2D leaves : filter_nearest_mipmap, repeat_disable;
varying vec3 facing;
void vertex(){
	facing=normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	yard_delta=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-yard_walker.xyz;
}
void fragment(){
	vec4 leaf=texture(leaves,UV);
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=.46;
	ALBEDO=COLOR.rgb*leaf.rgb;
	NORMAL=normalize(facing);
	ROUGHNESS=1.;
	if(!IN_SHADOW_PASS && yard_walker.w>0. && behind_plant(yard_delta,mat3(VIEW_MATRIX),FRAGCOORD.xy,1.,.65)) discard;
}
