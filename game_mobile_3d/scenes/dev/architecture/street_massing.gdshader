shader_type spatial;
render_mode specular_disabled;
uniform sampler2D contacts : filter_linear, repeat_disable;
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
