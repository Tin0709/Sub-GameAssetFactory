shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float fade=1.;
uniform float power=1.;
uniform sampler2D contact : filter_linear,repeat_disable;
uniform vec3 contact_field;
varying vec3 p;
varying vec3 axis;

float patch(vec2 xy){
	vec3 a=fract(xy.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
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
	if(turf)tint+=.25*(patch(floor(id/5.))-.5);
	if(timber){
		tint+=.11*(patch(floor(id/vec2(6.,1.)))-.5);
		if(c.r<.53) tint+=.36*(patch(floor(id/vec2(1.45,4.)))-.5);
	}
	if(axis.y>.98 && p.y>=0. && p.y<.04){
		float root=length(p.xz-vec2(-21.,0.));
		tint-=.27*(1.-smoothstep(.67,2.66,root));
	}
	vec3 base=pow(c,vec3(2.16))*(1.+tint);
	if(p.y<.51){
		vec2 uv_foot=(p.xz-contact_field.xy)*contact_field.z+.5;
		float mask=texture(contact,uv_foot).r*(1.-smoothstep(.035,.51,p.y));
		base*=1.-mask*mix(.44,1.,axis.y);
	}
	ALBEDO=base;
	float metal=(1.-smoothstep(.58,.76,c.r))*(1.0-smoothstep(.025,.118,abs(c.r-c.b)+abs(c.g-c.b)));
	ROUGHNESS=turf?.97:mix(timber?.64:.81,.43,metal);
	SPECULAR=turf?.08:mix(.23,.51,metal);
	// Small warm return on vertical faces. Keep indirect light below the sun.
	EMISSION=base*vec3(.077,.053,.038)*(1.-axis.y);
	if(c.r>.993 && c.g>.81 && c.b<.48) EMISSION+=vec3(2.8,1.36,.34)*power;
}
