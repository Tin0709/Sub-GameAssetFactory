shader_type canvas_item;
render_mode unshaded;
// Same one-metre land classes as earth.gdshader, no extra 3D viewport.
uniform sampler2D survey : filter_nearest, repeat_disable;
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
	if(any(lessThan(coord,vec2(0.))) || any(greaterThanEqual(coord,vec2(1.)))) dye=vec3(.09,.17,.17);
	COLOR=vec4(dye*(1.-.29*dot(UV-.5,UV-.5)),1.);
}
