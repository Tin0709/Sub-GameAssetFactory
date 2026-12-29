shader_type spatial;
uniform float shell_fade=0.;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool following=false;
uniform float room_glow=0.;
uniform vec4 tint : source_color=vec4(.5451,.7647,.7922,.306);
void fragment(){
	ALBEDO=tint.rgb;
	// Only occupied homes seen from outside. No extra per-window lights.
	EMISSION=vec3(.78,.385,.117)*room_glow*(.79+.21*UV.y);
	// Thin glass transmits room lighting. Avoid a solid teal reflection at night.
	ROUGHNESS=.24;
	SPECULAR=.07;
	float gap=length(vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.12,1.13)));
	float fade=following?smoothstep(.05,.32,VERTEX.z+eye_distance)*(1.-smoothstep(.55,1.28,gap)):0.;
	ALPHA=(1.-shell_fade)*tint.a*mix(.56,1.,room_glow)*(1.-fade);
}
