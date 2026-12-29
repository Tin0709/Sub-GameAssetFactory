shader_type spatial;
render_mode specular_disabled;
uniform sampler2D contact : filter_linear, repeat_disable;
uniform sampler2D contacts : filter_linear, repeat_disable;
varying vec2 plot;
void vertex(){plot=VERTEX.xz;}
float tone(vec2 cell){
	vec3 v=fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z)-.5;
}
void fragment(){
	vec2 px=floor(plot*16.)/16.;
	float fine=1.-smoothstep(.045,.21,length(fwidth(plot)));
	float t=tone(floor(px*3.1))+tone(floor(px*6.))*fine*.55+tone(floor(px*16.))*fine*.22;
	float lush=sin(px.x*.93+sin(px.y*.61))*.12+cos(px.y*.89)*.085;
	float stripe=mod(floor(px.x*.53+.2),2.)*.037;
	float shade=max(texture(contact,plot/32.+.5).r,texture(contacts,plot/224.+.5).r);
	vec2 edge=abs(px-vec2(.0,.6))-vec2(11.9,14.);
	float lawn=1.-smoothstep(-.2,.5,max(edge.x,edge.y)+t*.34);
	vec3 grass=mix(vec3(.105,.216,.042),vec3(.319,.402,.075),clamp(.47+lush+t*.21,0.,1.));
	ALBEDO=mix(vec3(.147,.212,.091)*(1.+.07*t),grass*(1.+stripe+.09*t),lawn)*(1.-.65*shade);
	ROUGHNESS=1.;
}
