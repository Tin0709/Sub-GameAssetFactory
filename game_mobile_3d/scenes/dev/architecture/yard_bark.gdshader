shader_type spatial;
#include "res://scenes/dev/architecture/yard_window.gdshaderinc"
uniform sampler2D grain : source_color, filter_nearest_mipmap, repeat_enable;
varying vec3 tint;
void vertex(){
	tint=pow(COLOR.rgb,vec3(2.2));
	yard_delta=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-yard_walker.xyz;
}
void fragment(){
	ALBEDO=texture(grain,UV).rgb*tint;
	ROUGHNESS=.93;
	SPECULAR=.14;
	if(!IN_SHADOW_PASS && yard_walker.w>0. && behind_plant(yard_delta,mat3(VIEW_MATRIX),FRAGCOORD.xy,1.,.65)) discard;
}
