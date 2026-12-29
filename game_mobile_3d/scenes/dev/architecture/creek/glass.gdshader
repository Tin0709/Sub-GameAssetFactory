shader_type spatial;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool following=false;
uniform float room_glow=0.;
uniform vec4 tint : source_color=vec4(.5451,.7647,.7922,.306);
uniform bool hall=false;
varying flat float shift;
void vertex(){
	shift=1.;
	if(hall){
		vec3 pane=MODEL_MATRIX[3].xyz;
		float bay=fract(dot(floor(pane.xz*.31),vec2(.371,.612)));
		shift=pane.y>17. ? .046+.14*bay : mix(.17,.79,smoothstep(.39,.81,bay));
	}
}
void fragment(){
	ALBEDO=tint.rgb;
	// Only occupied homes seen from outside. No extra per-window lights.
	EMISSION=vec3(.78,.385,.117)*room_glow*(.79+.21*UV.y);
	// Thin glass transmits room lighting. Avoid a solid teal reflection at night.
	if(hall){
		float spill=1.-smoothstep(.11,.96,UV.y);
		EMISSION*=shift*(.24+.76*spill);
	}
	ROUGHNESS=.24;
	SPECULAR=.07;
	float gap=length(vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.12,1.13)));
	float fade=following?smoothstep(.05,.32,VERTEX.z+eye_distance)*(1.-smoothstep(.55,1.28,gap)):0.;
	ALPHA=tint.a*mix(.56,1.,room_glow)*(1.-fade);
}
