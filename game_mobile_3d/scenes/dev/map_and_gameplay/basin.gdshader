shader_type spatial;
render_mode specular_disabled;
#include "res://materials/world_map_mist.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_spruce_sky.gdshaderinc"
// Use the same phase-aware tiles as WorldMap. Path edges use the continuous
// coverage field below because this map has no baked 8-neighbour trail masks.
const int ground_grade=1;
const bool path_blending=false;
const float path_verge=0.;
const vec2 path_map_origin=vec2(0.);
const vec2 path_map_size=vec2(1.);
uniform sampler2D path_surface_map : filter_nearest, repeat_disable;
#include "res://materials/world_map_source_terrain.gdshaderinc"
uniform bool atlas_enabled=true;
uniform bool corner_response=true;
uniform bool surface_response=true;
// Runtime material response for the valley instead of WorldMap's static cell indices.
uniform vec3 phase; // daylight, twilight, moonlight
uniform vec2 low_sun;
uniform vec4 replay;
uniform float forest_replay_surface_bounce;
uniform float stone_sunset_beam;
uniform float night_stone_blue_softness;
uniform float dawn_stone_sky_color;
uniform float stone_wall_sky_balance;
uniform float stone_top_sky_color;
uniform float mist_canopy_ambient;
uniform float distant_terrain;
uniform float cliff_vista;
uniform float cliff_vista_feather;
uniform float regional_sky=0.;
uniform float daylight_bounce=0.;
uniform float day_stone_bounce_focus=0.;
uniform float stone_diffuse_contrast=0.;
uniform float stone_day_face_fill=0.;
uniform float shadow_diffuse_return=0.;
uniform float projected_shadow_fill=0.;
uniform float turf_cast_shade_fill=0.;
uniform float ground_shadow_fill_reduction=0.;
uniform float stone_foot_fill=0.;
uniform float stone_top_shadow_fill=0.;
uniform float path_sun_response=0.;
uniform float path_sun_core=0.;
uniform float path_projector_lift=0.;
uniform float path_shade_sky=0.;
uniform float path_sky_chroma=0.;
uniform float stone_projector_lift=0.;
uniform float stone_twilight_sky=0.;
uniform float stone_dusk_sky_chroma=0.;
uniform float night_spatial_sky=0.;
uniform float stone_day_sky=0.;
uniform float stone_wall_sky=0.;
uniform float night_stone_fill_balance=0.;
uniform float night_stone_top_cool=0.;
uniform float grass_terrace_shadow_fill=0.;
uniform float canopy_ground_fill=0.;
uniform float near_wall_fill=0.;
uniform float stone_wall_shadow_fill=0.;
uniform float sunlit_mist=0.;
uniform float sunlit_mist_response=0.;
uniform float basin_sunlit_mist=0.;
uniform float east_sunlit_mist=0.;
uniform float mist_rear_ambient=0.;
uniform float mist_sky_scatter=0.;
uniform float mist_dusk_sky_scatter=0.;
varying vec4 surface_light; // path, stone, horizontal face, cloud transmission
varying vec3 indirect; // sky, near-wall contact, canopy

uniform float direct_gain=1.;
uniform float moss=1.;
uniform float vines=1.;
uniform float legacy_sky=0.;
uniform bool ridge_enabled=true;
uniform bool exterior_enabled=true;
uniform sampler2D data_map : filter_linear, repeat_disable;
uniform sampler2D tree_cover : filter_linear, repeat_disable;
uniform bool trees_visible = true;
uniform sampler2D turf : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 grid;
uniform vec3 walker;
uniform float cutaway;
uniform float rim_height;
varying vec3 p;
varying vec3 face;

float grain(vec2 q) {
	vec3 r=fract(q.xyx*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}

void vertex(){
	p=VERTEX/grid.w;
	face=NORMAL;
	if(!IN_SHADOW_PASS) VERTEX.y-=max(0.,VERTEX.y-rim_height)*cutaway;
}

void fragment(){
	if (p.y < -4.) discard;
	vec2 uv=(p.xz-grid.xy)/grid.z;
	vec4 cell=texture(data_map,uv);
	float cover=trees_visible ? texture(tree_cover,uv).r : 0.;
	vec2 tex=face.y>.5?p.xz:vec2(p.x+p.z,p.y);
	float px=grain(floor(tex*14.));
	float group=grain(floor(tex*4.));
	float fine=.80+.19*group+.16*px;
	float scatter=grain(floor(tex*2.))-.5;
	float edge=source_path_edge_filter*.09;
	float path=smoothstep(.14-edge,.85+edge,cell.g+.37*group+.23*px-.33+.23*scatter);
	path*=.85+.14*group;
	vec3 earth=mix(vec3(.22,.112,.04),vec3(.35,.184,.07),cell.g)*fine;
	vec3 grass=texture(turf,p.xz).rgb*mix(vec3(.57,.86,.83),vec3(1.20,1.04,.87),cell.b)*(.72+.55*cell.a);
	float height=p.y*grid.w;
	if(!ridge_enabled && height>3.0 && p.z<0.)discard;
	if(!exterior_enabled && height>3.0 && p.z>=0.)discard;
	float fold=(cell.r*255.-80.)*.25-p.y;
	if(!atlas_enabled) grass=vec3(.19,.38,.072)*fine;
	float contact=corner_response ? 1.-.37*smoothstep(.0,.18,fold) : 1.;
	float rim=smoothstep(.04,.18,-fold)*(.06+.14*step(.67,px));
	float highland=smoothstep(3.2,12.,height+6.*(cell.a-.6));
	vec3 stone=mix(vec3(.119,.153,.167),vec3(.33,.36,.351),.53*cell.a+.27*grain(floor(tex))+.2*group)*fine;
	vec3 side_color=vec3(.22,.113,.044)*fine;
	if(atlas_enabled && use_source_terrain){
		vec2 tile_uv=vec2(p.x,-p.z);
		float side_edge;
		grass=source_terrain_color(p,vec3(0.,1.,0.),side_edge)*(.88+.20*cell.a);
		earth=grade_source_path(source_terrain_sample(tile_uv,3.))*(.91+.11*cell.a);
		vec2 mineral_uv=face.y>.5?tile_uv:vec2(abs(face.x)>.9?-p.z*sign(face.x):p.x*sign(face.z),p.y);
		stone=source_terrain_sample(mineral_uv,4.);
		stone=mix(stone,vec3(dot(stone,vec3(.2126,.7152,.0722))),stone_twilight_color);
		if(face.y<.5)side_color=source_terrain_color(p,face,side_edge);
	}
	stone*=1.+stone_diffuse_contrast*.23*(cell.a-.5);
	vec3 surface=mix(grass,stone,highland);
	float growth=smoothstep(.42,.74,cell.b+.25*group)*smoothstep(1.,4.,height)*(1.-smoothstep(8.,12.,height));
	surface=mix(surface,grass*.64,growth*moss*.85);
	if(face.y<.5){
		float top=(texelFetch(data_map,ivec2(floor(p.xz-grid.xy-face.xz*.48)),0).r*255.-80.)*.25;
		float lip=1.-smoothstep(.09,.18,top-p.y-.1*group);
		vec3 bank=mix(side_color,stone,smoothstep(.8,3.7,top));
		surface=mix(bank,surface*.84,lip);
		surface=mix(surface,grass*.54,growth*vines*step(.36,grain(floor(tex*vec2(4.,.65)))));
	}
	surface=mix(surface,vec3(.78,.84,.88)*fine,smoothstep(17.,19.,height+cell.a*2.7+px*.5));
	vec3 delta=p*grid.w-walker;
	float foot=1.-smoothstep(.04,.52,length(delta*vec3(1.,.84,1.15)));
	vec3 world=p*grid.w;
	float cloud=world_cloud_shade(world);
	float sky=gaf_ground_canopy_sky(gaf_spruce_sky(world,CAMERA_POSITION_WORLD));
	float top=step(.5,face.y);
	float wall=1.-top;
	float foot_zone=smoothstep(.01,.23,fold);
	float day=phase.x;
	float dusk=phase.y;
	float night=phase.z;
	// Ground contact is spatial. Cloud cover modulates direct sunlight only.
	surface_light=vec4(path,highland,top,mix(1.,cloud,direct_gain));
	indirect=vec3(sky,foot_zone,cover);
	ALBEDO=mix(surface,earth,path)*(contact+rim)*(1.-.43*cover)*(1.-.48*foot);
	AO=sky*mix(1.,.6+.4*cell.a,legacy_sky);
	AO*=1.-.22*cover*canopy_ground_fill-.19*foot_zone*near_wall_fill;
	AO*=1.-.26*stone_foot_fill*highland*foot_zone;
	AO*=1.-.12*grass_terrace_shadow_fill*foot_zone*(1.-highland);
	vec3 bounce=vec3(surface_response ? .015 : 0.);
	bounce+=vec3(.049,.039,.024)*day*daylight_bounce*(.25+wall*day_stone_bounce_focus);
	bounce+=night*night_spatial_sky*vec3(.006,.009,.021)*cell.a;
	vec3 sky_tint=vec3(.012,.025,.044);
	vec3 rock=sky_tint*(regional_sky*cell.a+stone_day_sky*day+stone_wall_sky*wall);
	rock+=day*wall*.039*stone_day_face_fill;
	rock+=dusk*wall*(.035*stone_twilight_sky+sky_tint*stone_dusk_sky_chroma);
	rock+=night*(vec3(.011,.014,.018)*night_stone_fill_balance+sky_tint*top*night_stone_top_cool);
	rock+=low_sun.x*vec3(.042,.018,.008)*dawn_stone_sky_color;
	rock.b*=1.-.36*night*night_stone_blue_softness;
	rock*=1.+wall*vec3(.18,.04,-.12)*stone_wall_sky_balance+top*vec3(-.06,.06,.19)*stone_top_sky_color;
	EMISSION=ALBEDO*sky*(bounce+highland*rock);
	vec3 source=replay.xyz-world;
	float source_dist=dot(source,source);
	EMISSION+=replay.w*forest_replay_surface_bounce*vec3(.17,.36,.51)*max(dot(source,face),0.)/(1.+source_dist);
	ROUGHNESS=1.;
	vec4 air=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
	// Sample the local openings and foothills instead of a fixed reference-map fog atlas.
	float haze=day*sunlit_mist*mix(1.,sky,sunlit_mist_response)*cloud;
	haze*=1.+.36*basin_sunlit_mist*highland+.32*east_sunlit_mist*smoothstep(50.,111.,world.x);
	air.rgb+=haze*vec3(.041,.032,.016)+sky_tint*sky*(day*mist_sky_scatter+dusk*mist_dusk_sky_scatter);
	air.a*=1.-mist_rear_ambient*.18*smoothstep(26.,39.,-VERTEX.z);
	air.rgb*=1.-mist_canopy_ambient*.32*cover;
	float far_band=smoothstep(3.,7.+6.*cliff_vista_feather,height);
	air.rgb+=vec3(.025,.051,.083)*far_band*(dusk*distant_terrain+.47*cliff_vista*day);
	air.a=mix(air.a,1.,far_band*(1.-cliff_vista)*.32);
	FOG=air;
}

void light(){
	float lambert=max(dot(NORMAL,LIGHT),0.);
	vec3 irradiance=LIGHT_COLOR*(lambert*ATTENUATION/PI);
	if(LIGHT_IS_DIRECTIONAL){
		float path=surface_light.x;
		float stone=surface_light.y;
		float top=surface_light.z;
		float sky=indirect.x;
		float transmission=surface_light.w;
		float beam=transmission*ATTENUATION;
		float shade=1.-beam;
		float turf_weight=(1.-stone)*(1.-path);
		float patch=transmission*(1.-transmission);
		float day=phase.x;
		vec3 tone=vec3(1.);
		tone+=path*day*(path_sun_response*(beam-.68)*.35+path_projector_lift*patch*.60);
		tone+=day*path*(vec3(.076,.027,-.072)*path_sun_core*beam+vec3(-.04,.015,.074)*path_sky_chroma);
		tone+=day*stone*stone_projector_lift*patch*.6;
		tone*=1.-.26*stone*low_sun.y*stone_sunset_beam;
		tone+=turf_weight*day*projected_shadow_fill*(beam-.75)*.24;
		irradiance*=transmission*tone;
		float soft=shadow_diffuse_return*(1.-.36*ground_shadow_fill_reduction);
		soft*=1.-.28*turf_cast_shade_fill*turf_weight-.28*stone*mix(stone_wall_shadow_fill,stone_top_shadow_fill,top);
		irradiance+=day*shade*sky*(vec3(.028,.040,.059)*soft+vec3(.029,.043,.079)*path*path_shade_sky);
	}
	DIFFUSE_LIGHT+=irradiance;
}
