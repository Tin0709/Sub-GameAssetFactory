shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_enable;
uniform bool raw = false;
varying flat vec4 limits;
varying float fill;
void vertex(){
	limits=CUSTOM0;
	vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	fill=mix(.56,.85,max(n.y,0.));
}
void fragment(){
	vec2 inset=min((limits.zw-limits.xy)*.25,vec2(.2/128.));
	vec2 coord=clamp(UV,limits.xy+inset,limits.zw-inset);
	vec3 rgb=texture(atlas,coord).rgb;
	ALBEDO=raw ? vec3(0.) : rgb*fill;
	EMISSION=raw ? rgb : vec3(0.);
	ROUGHNESS=1.;
}
