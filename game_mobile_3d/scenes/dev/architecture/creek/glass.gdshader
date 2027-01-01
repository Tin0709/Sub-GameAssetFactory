shader_type spatial;
uniform float shell_fade=0.;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool following=false;
uniform float room_glow=0.;
uniform vec4 tint : source_color=vec4(.5451,.7647,.7922,.306);
uniform bool hall=false;
uniform vec2 industrial_floor=vec2(0.); // world Y, enabled
uniform float cp16_outer=0.;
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
	// Match the process hall's disappearing steelwork in follow mode.
	// Keep glass below the sill and the far wall visible behind the player.
	if(following && industrial_floor.y>.5){
		float height=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).y-industrial_floor.x;
		float aisle=1.-smoothstep(6.,9.,length(VERTEX.xy));
		float front=smoothstep(-.58,.55,VERTEX.z+eye_distance);
		if(cp16_outer<0.){
			// A rear camera can sit inside the hall. Release just this
			// foreground elevation, using the same sill as the steelwork.
			float outside=clamp(-cp16_outer,0.,1.);
			aisle=mix(aisle,1.,outside);
			front=mix(front,smoothstep(-.61,.18,VERTEX.z+eye_distance),outside);
		}
		fade=max(fade,aisle*front*smoothstep(1.73,2.39,height)*(1.-max(0.,cp16_outer)));
	}
	ALPHA=(1.-shell_fade)*tint.a*mix(.56,1.,room_glow)*(1.-fade);
}
