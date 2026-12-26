shader_type spatial;
render_mode specular_disabled;
uniform sampler2D contact:filter_linear,repeat_disable;
varying vec2 plot;
void vertex(){
	plot=VERTEX.xz;
}
float tone(vec2 cell){
	vec3 v=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z)-.5;
}
void fragment(){
	float footprint=length(fwidth(plot));
	float base=tone(floor(plot*2.));
	float tuft=tone(floor(plot*8.))*(1.-smoothstep(.055,.23,footprint));
	float shade=texture(contact,plot/32.+.5).r;
	vec3 c=mix(vec3(.184,.282,.066),vec3(.22,.305,.07),.5+tone(floor(plot*.77)));
	ALBEDO=c*(1.+base*.097+tuft*.16)*(1.-.53*shade);
	ROUGHNESS=1.;
}
