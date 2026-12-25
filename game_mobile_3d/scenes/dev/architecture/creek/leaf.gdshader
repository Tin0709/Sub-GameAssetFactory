shader_type spatial;
render_mode cull_disabled,specular_disabled;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform sampler2D silhouettes : filter_nearest_mipmap,repeat_disable;
uniform bool following=false;
uniform float edge_gain=0.;
varying float height;
void vertex(){
	height=UV.y;
}
void fragment(){
	if(!IN_SHADOW_PASS && following && obstructs(VERTEX,FRAGCOORD.xy))discard;
	float mask=UV.x<0.?1.:texture(silhouettes,UV).r;
	if(mask<.48)discard;
	vec3 up=(VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz;
	NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)*.51+up*.77);
	ALBEDO=COLOR.rgb*(.65+.44*height+.19*mask+edge_gain*smoothstep(.79,1.,height));
	ROUGHNESS=1.;
}
