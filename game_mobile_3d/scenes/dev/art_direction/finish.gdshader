shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float density = 22.;
uniform float grain = .09;
uniform float fade = 1.;
varying vec3 pos;
varying vec3 axis;
float hash(vec3 p){
	p = fract(p * vec3(.1031, .11369, .13787));
	p += dot(p,p.yzx + 19.19);
	return fract((p.x+p.y)*p.z);
}
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	axis = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment(){
	if (!IN_SHADOW_PASS && fade < 1. && fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715)))) >= fade) { discard; }
	vec3 p = (pos-axis*.001)*density;
	vec3 cell = floor(p);
	float detail = 1. - smoothstep(.6,2.1,length(fwidth(p)));
	float v = (hash(cell)-.5)*detail + .85*(hash(floor(cell*.25))-.5) + .55*(hash(floor(cell*.08333))-.5);
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	float occlusion = 1. - .23 * (1.-smoothstep(.0,.45,pos.y))* (1.-max(axis.y,0.));
	ALBEDO = base * (1.+grain*v) * occlusion;
	ROUGHNESS = .93;
	if (COLOR.r > .985 && COLOR.g > .79 && COLOR.b < .77) { EMISSION = base * .55; }
}
