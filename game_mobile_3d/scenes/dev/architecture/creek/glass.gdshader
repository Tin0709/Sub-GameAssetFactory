shader_type spatial;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool following=false;
uniform vec4 tint : source_color=vec4(.5451,.7647,.7922,.306);
void fragment(){
	ALBEDO=tint.rgb;
	ROUGHNESS=.18;
	float gap=length(vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.12,1.13)));
	float fade=following?smoothstep(.05,.32,VERTEX.z+eye_distance)*(1.-smoothstep(.55,1.28,gap)):0.;
	ALPHA=tint.a*(1.-fade);
}
