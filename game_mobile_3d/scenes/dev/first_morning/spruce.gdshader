shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec3 overlook;
varying float lightness;
varying float sway;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	if (overlook.y < -1.) {
		// In the survey view, remove only crowns between the eye and the campsite.
		vec3 target=CAMERA_POSITION_WORLD+overlook;
		float amt=clamp((base.y+8.-target.y)/(-overlook.y),0.,1.);
		if(distance(base.xz,target.xz-overlook.xz*amt)<10.) VERTEX=vec3(0.);
	}
	float h=clamp(VERTEX.y*.062,0.,1.);
	sway=sin(base.x*.39+base.z*1.71);
	lightness=(.72+h*.48)*(.97+.14*sway);
	VERTEX.x+=sin(TIME*1.47+sway*3.+VERTEX.y*.2)*.105*h*h;
}
void fragment(){
	vec4 t=texture(atlas,UV);
	bool leaf=UV.x<.5;
	if(t.a<.345 || (leaf && length(VERTEX)<1.35))discard;
	vec3 c=leaf?t.rgb*vec3(.90,1.97,1.85):t.rgb*vec3(1.2,.94,.77);
	ALBEDO=c*lightness;
	ROUGHNESS=1.;
}
