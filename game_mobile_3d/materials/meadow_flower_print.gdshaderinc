// The packed pivot selects an assembly, not a single circular spot.
// Sample only inside that metre, with a soft exit at the terrain step.
uniform float flower_contact : hint_range(0.,1.) = 0.;
float flower_bed(vec2 tag,vec2 local,vec3 axis,float sun){
	float turn=mod(tag.y,16.)*(TAU/16.);
	float height=.48+.14*mod(floor(tag.y/16.),4.);
	float page=49.+floor(tag.y/64.);
	vec2 pivot=(vec2(mod(tag.x,16.),floor(tag.x/16.))+.5)/16.;
	mat2 inv_yaw=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
	vec2 uv=.5+.5*inv_yaw*(local-pivot)/height;
	vec2 imprint=textureLod(roots,vec3(uv,page),0.).rg;
	vec2 drift=inv_yaw*axis.xz*(.083/max(.48,axis.y));
	float cast=textureLod(roots,vec3(uv+drift,page),0.).g;
	return imprint.r*.65+imprint.g*.25+.4*cast*sun;
}
