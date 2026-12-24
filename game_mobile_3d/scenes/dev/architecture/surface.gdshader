shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_enable;
uniform int mode=0;
uniform bool highlight=false;
uniform bool indexed_reference=false;
uniform bool lit_shade=false;
uniform bool has_joinery=false;
uniform sampler2D joinery_map : filter_linear, repeat_disable;
uniform vec2 tile_index;
varying flat vec4 limits;
varying float facing;
varying float height;
void vertex(){
	limits=CUSTOM0;
	facing=normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	height=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment(){
	vec2 margin=min((limits.zw-limits.xy)*.25,vec2(.20/128.));
	vec2 coord=indexed_reference?UV:clamp(UV,limits.xy+margin,limits.zw-margin);
	vec4 texel=texture(atlas,coord);
	if(indexed_reference && texel.a<.5)discard;
	vec3 color=texel.rgb;
	float contact=mix(.60,1.,smoothstep(0.,.65,height));
	if(mode==2)color=vec3(.63,.58,.51);
	if(mode==3){
		vec2 px=floor(fract(coord)*128.);
		color=mix(vec3(.05,.16,.21),vec3(.22,.52,.48),mod(floor(px.x/4.)+floor(px.y/4.),2.));
		if(mod(px.x,16.)==0.)color=vec3(.99,.49,.08);
		if(mod(px.y,16.)==0.)color=vec3(.22,.84,.97);
	}
	ALBEDO=mode==1?vec3(0.):color*contact*mix(.65,.97,max(0.,facing));
	EMISSION=mode==1?color:vec3(0.);
	// UV0 is the original 128px pixel atlas. UV2 is unique to each face.
	// Use the additional layer only for finished, locally authored props.
	if (has_joinery && mode == 0) {
		vec3 finish = texture(joinery_map, UV2).rgb;
		float cavity = finish.r;
		float nap = finish.b;
		float roll = 1.0 - clamp(dot(NORMAL, VIEW), 0., 1.);
		float edge = finish.g * (0.66 + 0.62 * roll);
		vec3 fiber = vec3(1., .88, .72) * nap * (.016 + .04 * roll * roll);
		vec3 accent = (sqrt(color) + vec3(.15)) * vec3(.54,.46,.39) * edge;
		float fill = mix(.94, 1., max(0., facing));
		vec3 bounce = vec3(1., .74, .46) * sqrt(color) * .086 * (1. - max(0., facing));
		ALBEDO = (color + fiber + accent + bounce) * cavity * fill * mix(.82, 1., smoothstep(0.,.34,height));
	}
	if(lit_shade && mode==0 && coord.x>=80./128. && coord.x<90./128. && coord.y>=37./128. && coord.y<54./128.){
		EMISSION=color*.72;
	}
	if(highlight){
		bool match_tile=floor(fract(coord)*8.)==tile_index;
		if(match_tile){
			EMISSION+=vec3(.52,.21,.04);
		}else{
			ALBEDO=vec3(dot(color,vec3(.18,.6,.22))*.12);
			EMISSION=vec3(.018,.028,.032);
		}
	}
	ROUGHNESS=1.;
}
