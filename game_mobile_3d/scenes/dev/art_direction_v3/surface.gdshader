shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float fade=1.;
uniform float power=1.;
varying vec3 p;
varying vec3 axis;

float patch(vec2 xy){
	vec3 a=fract(xy.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	p=VERTEX;
	axis=abs(NORMAL);
}
void fragment(){
	if(!IN_SHADOW_PASS && fade<1. && fract(52.9829*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))))>=fade) discard;
	vec2 uv=axis.y>.65?p.xz:(axis.x>axis.z?p.zy:p.xy);
	vec3 c=COLOR.rgb;
	bool timber=c.r>1.25*c.g && c.g>c.b*1.2;
	bool turf=c.g>c.r && c.g>c.b && p.y<=.012;
	vec2 id=floor(uv*(turf?5.:14.));
	float grain=patch(id);
	float mass=patch(floor(id/(timber?vec2(4,1):vec2(2.))));
	float tint=(mass-.5)*.19+(grain-.5)*.115;
	if(turf)tint+=.22*(patch(floor(id/5.))-.5);
	vec3 base=pow(c,vec3(2.16))*(1.+tint);
	ALBEDO=base;
	ROUGHNESS=.89;
	EMISSION=base*vec3(.09,.096,.12)+vec3(.003,.002,.004);
	if(c.r>.993 && c.g>.81 && c.b<.48) EMISSION+=vec3(2.8,1.36,.34)*power;
}
