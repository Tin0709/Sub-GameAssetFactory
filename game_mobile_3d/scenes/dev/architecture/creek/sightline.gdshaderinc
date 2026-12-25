// Use opaque depth and one shadow caster. Never discard from the light's view.
uniform float eye_distance = 25.;
uniform int reveal_mode = 2;
uniform float reveal = 0.;
float threshold(vec2 pixel) {
	vec2 v=mod(floor(pixel),4.);
	vec2 a=mod(v,2.);
	vec2 b=floor(v*.5);
	return (.5+4.*(2.*abs(a.x-a.y)+a.y)+2.*abs(b.x-b.y)+b.y)/16.;
}
bool obstructs(vec3 v,vec2 pixel) {
	float depth=v.z+eye_distance;
	if(depth<.18) return false;
	float r=length((v.xy-vec2(0.,.69))*vec2(1.,.76));
	float outer=1.35*smoothstep(.18,.91,depth);
	return r<outer-.15*threshold(pixel);
}
bool uncover(vec3 v,vec2 pixel){
	if(reveal>=1.)return true;
	if(reveal<=0.)return false;
	if(reveal_mode==0)return threshold(pixel)<reveal;
	float radius=length(v.xy*vec2(.76,1.));
	float front=mix(-.4,26.,reveal);
	return radius<front+(reveal_mode==1?0.:.38*(threshold(pixel)-.5));
}
