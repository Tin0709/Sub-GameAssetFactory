shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float dusk=0.;
uniform float flight=0.;
uniform vec3 eye;
varying float pulse;
varying float tint;

void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	vec3 foot=MODEL_MATRIX[3].xyz;
	float d=distance(eye,foot);
	float beat=fract(flight/(4.45+1.31*seed.z)+seed.x);
	float glint=smoothstep(.04,.116,beat)*(1.-smoothstep(.137,.265,beat));
	float swing=flight*(.38+.21*seed.z)+seed.y*6.283185;
	float climb=smoothstep(.08,.26,beat)*(1.-smoothstep(.27,.86,beat));
	vec3 p=foot+vec3(.64*sin(swing),.17*cos(swing*1.53)+.46*climb,.45*cos(swing));
	pulse=dusk*glint*(.6+.5*seed.w)*smoothstep(.7,2.3,d)*(1.-smoothstep(14.,26.,d));
	// The orthographic canopy window spans much more ground than
	// a low riverbank view. Lift the core only, never the halo.
	tint=seed.y;
	vec3 view=(VIEW_MATRIX*vec4(p,1.)).xyz;
	// Keep the glint at least a pixel across, with natural falloff.
	float pixel=2.*abs((PROJECTION_MATRIX*vec4(view,1.)).w)/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	float size=clamp(9.*pixel,.069,.32)*(.86+.31*seed.w);
	POSITION=PROJECTION_MATRIX*vec4(view+VERTEX*size*step(.001,pulse),1.);
}

void fragment(){
	vec2 p=abs(2.*UV-1.);
	float r2=dot(p,p);
	float core=1.-smoothstep(.08,.19+.045*PROJECTION_MATRIX[3][3],max(p.x,p.y));
	float veil=max(1.-r2,0.);
	float light=core*mix(1.18,2.05,PROJECTION_MATRIX[3][3])+.16*exp(-r2*12.)+.025*veil*veil;
	ALBEDO=mix(vec3(.92,1.,.19),vec3(1.,.66,.106),tint)*light;
	ALPHA=pulse;
}
