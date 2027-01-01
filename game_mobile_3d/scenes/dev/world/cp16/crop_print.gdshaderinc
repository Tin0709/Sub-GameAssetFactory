// Survey metres, one filtered channel. Only the crops with a harvested or
// mulched bed write here. Neighbouring field paths keep their own surface.
uniform sampler2D cp16_drills : hint_default_black, filter_linear, repeat_disable;

vec3 cp16_crop_print(vec3 base, vec2 at, int kind, float footprint) {
	if ((kind!=8 && kind!=16 && kind!=17 && kind!=18) || footprint>=.35) return base;
	vec2 px=floor(at*16.);
	vec2 center=(px+.5)/16.;
	float drill=textureLod(cp16_drills,(center-domain.xy)/domain.zw,0.).r;
	if ((kind==16 || kind==18) && drill<.005) return base;
	// Keep small chips in 2-5 pixel groups. Ease fine marks out before
	// the colour under a row disappears at the overview handoff.
	float close_grain=1.-smoothstep(.047,.155,footprint);
	float chip=creek_chip(floor(px/vec2(2.,3.)))-.5;
	float crumbs=creek_chip(floor((px+chip*2.)/vec2(5.,4.)))-.5;
	float clay=creek_chip(floor((px+crumbs*3.)/vec2(17.,14.)))-.5;
	float bed=0.;
#ifdef BRUSH
	bed=textureLod(wash_plate,(center+vec2(7.25,13.5))/178.,0.).r-.5;
#endif
	float grain=(chip*.42+crumbs*.61)*close_grain;
	float dry=clamp(.5+1.27*bed+.31*clay+.39*grain,0.,1.);
	float contact=smoothstep(.045,.82,drill+.24*grain);
	vec3 out_ink=base;
	if (kind==8) {
		// Mown grass is cooler than dry stems. Keep the warmest straw
		// on the broken edges of the baler's pass, above the dark root.
		vec3 cut=mix(vec3(.122,.148,.042),vec3(.316,.263,.091),dry);
		out_ink=mix(base,cut,.65);
		out_ink=mix(out_ink,vec3(.163,.112,.042),.53*contact);
		float skirt=smoothstep(.035,.20,drill)*(1.-smoothstep(.34,.69,drill));
		float litter=smoothstep(.265-.14*skirt,.442-.13*skirt,grain+.19*bed+.12*clay);
		out_ink=mix(out_ink,vec3(.465,.344,.122),litter*(.26+.38*drill+.29*skirt));
	} else if (kind==17) {
		// A turned field still has clods and broken old leaves between
		// the volunteers. Keep its lighter exposed top distinct from turf.
		vec3 soil=mix(vec3(.165,.084,.047),vec3(.361,.184,.074),dry);
		out_ink=mix(base,soil,.54);
		out_ink=mix(out_ink,vec3(.132,.103,.038),.54*contact);
		float husk=smoothstep(.296,.444,grain-.12*clay+.23*bed);
		out_ink=mix(out_ink,vec3(.404,.283,.108),husk*.46);
	} else {
		// Only the actual cane and flower roots receive broken mulch.
		// Orchard lanes and unplanted meadow share these terrain IDs.
		vec3 mulch=mix(vec3(.081,.063,.031),vec3(.192,.139,.051),dry);
		float edge=smoothstep(.065,.86,drill+.29*grain+.14*bed);
		out_ink=mix(base,mulch,.78*edge*smoothstep(.0,.21,drill));
	}
	return mix(base,out_ink,1.-smoothstep(.105,.35,footprint));
}
