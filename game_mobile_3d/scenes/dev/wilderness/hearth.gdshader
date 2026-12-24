shader_type spatial;
render_mode diffuse_burley,specular_disabled;
varying vec3 world;
varying flat vec3 axis;
uniform float glow=1.;
float tile(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.0973,.11369));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 uv=axis.y>.7?world.xz:(axis.x>.7?world.zy:world.xy);
	vec2 px=floor(uv*16.);
	vec3 srgb=COLOR.rgb;
	float grain=tile(px)-.5;
	float spot=tile(floor(px/vec2(3.,2.)))-.5;
	float timber=float(srgb.r>srgb.g*1.26 && srgb.g>srgb.b*1.17);
	float line=tile(floor(px/vec2(9.,1.)))-.5;
	float wear=grain*.16+spot*.24+timber*line*.23;
	float at_base=smoothstep(-.1,.82,world.y);
	float near_eave=1.-smoothstep(3.32,4.39,world.y);
	vec3 c=pow(srgb,vec3(2.18))*(1.+wear);
	c*=mix(.56,1.,at_base);
	if(world.y<4.34 && abs(world.z)<4.23 && abs(world.x)<5.91)c*=.54+.46*near_eave;
	ALBEDO=c;
	ROUGHNESS=.94;
	EMISSION=c*vec3(.07,.045,.026)*(1.-axis.y);
	if(srgb.r>.98 && srgb.g>.7 && srgb.b<.49)EMISSION+=vec3(3.5,1.6,.38)*glow;
}
