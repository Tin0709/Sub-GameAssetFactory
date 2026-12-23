shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform float fade=1.;
uniform float breeze=1.;
varying float seed;
float noise_cell(vec2 v){
	vec3 q=fract(v.xyx*vec3(.1031,.103,.13787));
	q+=dot(q,q.yzx+31.31);
	return fract((q.x+q.y)*q.z);
}
void vertex(){
	seed=UV2.x;
	float gust=TIME*1.65+VERTEX.x*.94+VERTEX.z*.55;
	VERTEX+=breeze*UV.y*UV.y*vec3(.035*sin(gust),.052*cos(gust)+.024*sin(gust*2.3),.023*cos(gust*.8));
}
void fragment(){
	if(!IN_SHADOW_PASS && fade<1. && fract(52.9829*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))))>=fade) discard;
	// Local card grid stays locked to the branch in wind and camera motion.
	vec2 pix=floor(UV*vec2(16.,13.));
	vec2 p=(pix+.5)/vec2(16.,13.);
	vec2 id=pix+vec2(seed,23.);
	float tuft=noise_cell(floor(id*.5));
	float bit=noise_cell(id);
	float margin=abs(p.x*2.-1.)+1.54*pow(abs(p.y-.46),2.);
	if(margin>.46+.42*tuft+.29*bit || (bit<.19 && p.y>.22) || (p.y>.86 && tuft<.52)) discard;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	vec3 base=pow(COLOR.rgb,vec3(2.1))*(.68+.38*tuft+.29*bit+.18*p.y);
	ALBEDO=base;
	EMISSION=base*vec3(.075,.11,.07)+vec3(.002,.005,.003);
	ROUGHNESS=1.;
}
