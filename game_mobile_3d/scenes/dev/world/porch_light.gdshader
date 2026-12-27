shader_type spatial;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool following=false;
uniform float room_glow=0.;
uniform vec4 tint : source_color=vec4(.5451,.7647,.7922,.306);
varying flat vec3 house_lamp;
void vertex(){
	// Keep both faces of a pane and their footprint on the lawn in sync.
	vec3 pane=MODEL_MATRIX[3].xyz;
	float choice=mod(dot(floor(pane.xz*2.+.5),vec2(7.,13.)),17.);
	vec3 bulb=choice<8.?vec3(1.,.298,.031):choice<14.?vec3(1.,.421,.046):vec3(1.,.573,.178);
	float output_w=choice<3.?.055:choice<6.?.51:choice<10.?1.72:choice<14.?1.22:1.99;
	float distance_gain=smoothstep(10.,86.,distance(CAMERA_POSITION_WORLD,pane));
	house_lamp=bulb*output_w*(2.12+9.4*distance_gain);
}
void fragment(){
	ALBEDO=tint.rgb;
	float interior=.74+.26*(1.-UV.y);
	float edge=abs(UV.x-.5);
	float voile=1.-.24*smoothstep(.22,.45,edge);
	EMISSION=house_lamp*room_glow*interior*voile;
	ROUGHNESS=.24;
	SPECULAR=.07;
	float gap=length(vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.12,1.13)));
	float fade=following?smoothstep(.05,.32,VERTEX.z+eye_distance)*(1.-smoothstep(.55,1.28,gap)):0.;
	ALPHA=tint.a*mix(.56,1.,room_glow)*(1.-fade);
}
