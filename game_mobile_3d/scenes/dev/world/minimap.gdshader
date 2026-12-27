shader_type canvas_item;
render_mode unshaded;
// Same one-metre land classes as earth.gdshader, no extra 3D viewport.
uniform sampler2D survey : filter_nearest, repeat_disable;
// RGB is the world canopy survey. A is ground height, trees excluded.
uniform sampler2D grove : filter_linear,repeat_disable;
uniform bool hillshade=false;
uniform vec4 domain;
uniform vec2 center_m;
uniform vec2 span_m;
const vec3 palette[20]=vec3[20](
	vec3(.42,.56,.375), vec3(.165,.342,.285), vec3(.572,.623,.378), vec3(.665,.609,.427),
	vec3(.226,.594,.688), vec3(.817,.768,.549), vec3(.775,.631,.357), vec3(.539,.604,.295),
	vec3(.805,.725,.412), vec3(.885,.726,.472), vec3(.79,.674,.419), vec3(.527,.516,.414),
	vec3(.97,.897,.729), vec3(.698,.616,.475), vec3(.492,.509,.472), vec3(.39,.445,.386),
	vec3(.453,.584,.284),vec3(.64,.573,.419),vec3(.52,.567,.286),vec3(.602,.653,.39));
void fragment(){
	vec2 p = center_m + (UV-.5)*span_m;
	vec2 coord=(p-domain.xy)/domain.zw;
	vec3 sample_data=texture(survey,coord).rgb;
	int soil=int(round(sample_data.r*255.));
	// The render survey packs yard shade (20..27), path corners (28)
	// and the river's four ternary corner weights (30..109) in red.
	if(soil==28)soil=9;
	else if(soil>=30 && soil<=109)soil=4;
	else if(soil>=20)soil=13;
	vec3 dye=palette[soil];
	if(hillshade && (soil==1 || soil==15 || soil==0 || soil==2)){
		vec4 mass=textureLod(grove,coord,0.);
		float height=(mass.a*255.-32.)*.5;
		vec2 light=vec2(4.,3.)/domain.zw;
		float slope=(textureLod(grove,coord+light,0.).a-textureLod(grove,coord-light,0.).a)*127.5;
		float tone=clamp(slope*.096,-.32,.32);
		float lift=.059*smoothstep(6.,54.,height);
		float wood=soil==1?.32:.14;
		dye=dye*(1.+tone+wood*(.35-mass.r)-.14*mass.b)+lift*vec3(1.,1.,.6);
		if(height>2.){
			vec2 across=vec2(-3.,4.)/domain.zw;
			float cross_slope=(textureLod(grove,coord+across,0.).a-textureLod(grove,coord-across,0.).a)*127.5;
			float width=clamp(.065+.108*length(vec2(slope,cross_slope))*span_m.x/216.,.11,.66);
			// Place contour crossings between the flat half-metre terraces.
			float gap=abs(mod(height+2.25,5.)-2.5);
			float contour=1.-smoothstep(.0,width,gap);
			dye*=1.-.38*contour;
		}
	}
	if(any(lessThan(coord,vec2(0.))) || any(greaterThanEqual(coord,vec2(1.)))) dye=vec3(.09,.17,.17);
	COLOR=vec4(dye*(1.-.29*dot(UV-.5,UV-.5)),1.);
}
