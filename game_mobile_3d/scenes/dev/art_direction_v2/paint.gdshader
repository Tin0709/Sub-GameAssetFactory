shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float fade = 1.;
uniform float power = 1.;
varying vec3 pos;
varying vec3 axis;

float code(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	if(!IN_SHADOW_PASS && fade<1. && fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))))>=fade) discard;
	vec3 face=abs(axis);
	vec2 uv=face.y>.66 ? pos.xz : (face.x>face.z ? pos.zy : pos.xy);
	vec3 c=COLOR.rgb;
	bool wood=c.r>c.b*1.48 && c.r>c.g*1.14 && c.r<c.g*2.3;
	bool green=c.g>c.r*1.07 && c.g>c.b*1.13;
	float size=pos.y<.03 || pos.y>4.1 ? 5.0 : 9.;
	vec2 px=floor(uv*size+.002);
	vec2 span=wood?vec2(5,1):vec2(2,2);
	float block=code(floor(px/span));
	float patch=code(floor((px+1.)/(2.2*span)));
	float value=block*.6+patch*.4;
	float mark=value<.21 ? .76 : (value<.36 ? .89 : (value>.76 ? 1.19 : (value>.63 ? 1.07 : 1.)));
	float lum=dot(c,vec3(.27,.59,.14));
	c=mix(vec3(lum),c,1.21);
	if(green)c*=vec3(1.03,1.13,.91);
	if(pos.y<-.15 && c.b>c.r){
		c=vec3(.235,.261,.327);
		mark=.96+.07*floor(value*3.);
	}
	if(pos.y<.003 && pos.y>-.02 && abs(pos.x-8.)<19. && pos.z<10. && pos.z> -8.){
		c*=vec3(.96,.877,.95);
	}
	if(pos.y>4. && face.y<.4 && c.r>.6 && c.g<.36 && abs(pos.x)<7.32){
		if(value<.18)c=vec3(.77,.51,.37);
	}
	float skirt=mix(.64,1.,smoothstep(.0,.58,pos.y))*(1.-face.y)+face.y;
	if(green && pos.y>1.8 && (abs(pos.x)>7.6 || abs(pos.z)>7.6)){ c*=vec3(.54,.75,.85); c.b+=.078; }
	vec3 albedo=pow(max(c,vec3(.01)),vec3(2.12))*mark*skirt;
	ALBEDO=albedo;
	ROUGHNESS=.94;
	// Cool bounce keeps readable blue and plum tones under the canopy.
	EMISSION=albedo*vec3(.060,.052,.108)+vec3(.003,.002,.008);
	if (c.r>=.99 && COLOR.g>.79 && COLOR.b<.765 && COLOR.b>.28 && COLOR.r>.998) {
		EMISSION=vec3(5.4,2.14,.26)*power;
	}
	if(COLOR.g>.86 && COLOR.b>.95 && COLOR.r<.55) EMISSION=vec3(.1,1.4,2.)*power;
}
