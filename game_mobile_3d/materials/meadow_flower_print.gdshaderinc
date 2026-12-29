// The packed pivot selects an assembly, not a single circular spot.
// Sample only inside that metre, with a soft exit at the terrain step.
uniform float flower_contact : hint_range(0.,1.) = 0.;
uniform float flower_cast : hint_range(0.,1.) = 0.;
float flower_bed(vec2 tag,vec2 local,vec3 axis,float sun){
	float turn=mod(tag.y,16.)*(TAU/16.);
	float height=.48+.14*mod(floor(tag.y/16.),4.);
	float page=49.+floor(tag.y/64.);
	vec2 pivot=(vec2(mod(tag.x,16.),floor(tag.x/16.))+.5)/16.;
	mat2 inv_yaw=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
	vec2 uv=.5+.5*inv_yaw*(local-pivot)/height;
	vec2 imprint=textureLod(roots,vec3(uv,page),0.).rg;
	vec2 drift=inv_yaw*axis.xz*(.083/max(.48,axis.y));
	// Keep the projection inside its owning block at low sun.
	vec2 shift=drift*mix(1.,1.66,flower_cast);
	vec2 petal_print=textureLod(roots,vec3(clamp(uv+shift,vec2(.01),vec2(.99)),page),0.).gb;
	float cast=mix(petal_print.x,.75*petal_print.x+1.65*petal_print.y,flower_cast);
	return imprint.r*.65+imprint.g*.25+.4*cast*sun;
}
