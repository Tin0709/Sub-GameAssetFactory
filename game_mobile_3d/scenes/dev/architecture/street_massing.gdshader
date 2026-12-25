shader_type spatial;
render_mode specular_disabled;
uniform sampler2D contacts : filter_linear, repeat_disable;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform bool following=false;
uniform bool preserve_shadows=false;
varying vec3 world;
varying vec3 n;
varying vec3 local;
varying vec3 extent;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	local=VERTEX;
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	// Clear only an obstruction between the gameplay camera and Jade.
	if(following && preserve_shadows && !IN_SHADOW_PASS && world.y>.18 && obstructs(VERTEX,FRAGCOORD.xy))discard;
	if(following && !preserve_shadows && VERTEX.z > -23.45 && min(extent.x,min(extent.y,extent.z))>.06 && length((VERTEX.xy-vec2(0.,.68))*vec2(1.,.74)) < 1.2){
		discard;
	}
	// Single clay material, no production surface maps. Keep the foot of a mass grounded.
	float visibility=1.;
	if(world.y<0.12){
		visibility-=texture(contacts,world.xz/224.+.5).r*.53;
	}
	float side=1.-abs(n.y);
	visibility*=1.-side*.33*(1.-smoothstep(0.,1.45,world.y));
	float edge=extent.y*(.5-local.y);
	visibility+=side*.105*(1.-smoothstep(.01,.062,edge));
	ALBEDO=COLOR.rgb*visibility;
	ROUGHNESS=1.;
}
