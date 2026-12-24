shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 sunlight;
uniform float strength;
uniform vec3 glow_color : source_color;
varying float fade;
void vertex(){
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec3 view=CAMERA_POSITION_WORLD-origin;
	vec3 side=cross(sunlight,normalize(view));
	float length_side=length(side);
	side/=max(.001,length_side);
	float t=UV.y;
	float width=2.11-t*.84;
	vec3 world=origin+side*VERTEX.x*width+sunlight*t*22.;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(world,1.)).xyz;
	fade=length_side*smoothstep(2.,10.,length(view))*(1.-smoothstep(34.,68.,length(view)));
}
void fragment(){
	float across=UV.x+.009*sin(TIME*.38+UV.y*3.);
	float beams=.29*exp(-pow(abs(across-.5)*5.2,2.))+.6*exp(-pow(abs(across-.47)*15.,2.))+.39*exp(-pow(abs(across-.70)*33.,2.))+.16*exp(-pow(abs(across-.235)*39.,2.));
	ALBEDO=mix(glow_color,vec3(1.),.34);
	ALPHA=fade*.139*strength*beams*smoothstep(0.,.27,UV.y)*(1.-smoothstep(.56,1.,UV.y))*smoothstep(1.,4.,length(VERTEX));
}
