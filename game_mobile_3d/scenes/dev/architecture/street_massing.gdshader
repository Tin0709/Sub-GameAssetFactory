shader_type spatial;
render_mode specular_disabled;
uniform sampler2D contacts : filter_linear, repeat_disable;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
#include "res://scenes/dev/architecture/creek/lamplight.gdshaderinc"
#ifdef RURAL_CONTACTS
uniform sampler2D rural_atlas : filter_linear, repeat_disable;
float rural_contact(vec3 pos){
	vec2 tile=pos.xz/16.;
	ivec2 cell=ivec2(floor(tile))+ivec2(64,48);
	if(any(lessThan(cell,ivec2(0))) || any(greaterThanEqual(cell,ivec2(128,96))))return 0.;
	int code=int(round(texelFetch(rural_atlas,cell,0).r*255.));
	if(code==0 || abs(pos.y-(code>127?1.5:0.))>.12)return 0.;
	int slot=(code&127)-1;
	vec2 origin=vec2(float(slot%4),floor(float(slot)*.25))*66.+vec2(1.,97.);
	return textureLod(rural_atlas,(origin+fract(tile)*64.)/vec2(textureSize(rural_atlas,0)),0.).r;
}
#endif
uniform float lamp_power=0.;
#include "res://scenes/dev/architecture/creek/paving_light.gdshaderinc"
uniform bool following=false;
uniform bool rural_finish=false;
#ifdef WORLD_TILES
uniform sampler2DArray soil_tiles : source_color, filter_nearest_mipmap, repeat_enable;
#endif
uniform float walk_height=0.;
#ifdef CLOSE_STREET_CUT
uniform float stride_room=0.;
#endif
uniform sampler2D ground_motifs : filter_nearest_mipmap, repeat_enable;
uniform float painted_ground=0.;
// Only the county line builder tags spans. The Lab and countryside retain
// their own alpha channels and the original sightline.
uniform float wire_open=-1.;
uniform bool cp16_anchor=false;
uniform int cp16_span_view=0;
#ifdef TAPER_WIRE
uniform vec3 cp16_walker=vec3(0.);
#endif
uniform bool preserve_shadows=false;
#ifdef GAF_STREET_DAYLIGHT
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_player_contact.gdshaderinc"
#include "res://materials/street_paving.gdshaderinc"
#include "res://scripts/landscape_light/porch.gdshaderinc"
#include "res://scripts/landscape_light/street_wear.gdshaderinc"
#endif
#include "res://scenes/dev/world/cp16/farm_track.gdshaderinc"
varying vec3 world;
varying vec3 n;
varying vec3 local;
varying vec3 extent;
varying flat float cluster;
#ifdef TAPER_WIRE
varying vec2 wire_offset;
uniform bool fine_wire=false;
#endif
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	local=VERTEX;
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	cluster=0.;
	// The overhead rig uses the same cut height as its shaft. Project
	// the axis before trimming so insulators never float above the cut.
	if(wire_open>=0. && COLOR.a>.625 && COLOR.a<.665 && following && preserve_shadows && !IN_SHADOW_PASS){
		float tag=round(COLOR.a*255.)-160.;
		vec3 axis=MODEL_MATRIX[3].xyz;
		if(tag>=5.){
			axis.x-=tag==5. ? .205 : .51;
			if(tag>=7.)axis.z-=tag==9. ? -.28 : (tag==7. ? -.174 : .174);
		}else if(tag>0.){
			float offset=mod(tag,2.)>.5 ? -.98 : .98;
			axis.xz-=tag<3. ? vec2(offset,0.) : vec2(0.,offset);
		}
		vec3 centre=(VIEW_MATRIX*vec4(axis,1.)).xyz;
		float dx=abs(centre.x);
		if(dx<1.65 && VIEW_MATRIX[1].y>.05){
			float cut=.12-sqrt(max(0.,.9604-dx*dx));
			float rise=(cut-centre.y)/VIEW_MATRIX[1].y;
			// Test the shaft at shoe height on screen. The lower edge of
			// the opening can be underground when the player hugs the pole.
			float shoe_depth=centre.z+(.12-centre.y)*VIEW_MATRIX[1].z/VIEW_MATRIX[1].y+eye_distance;
			if(shoe_depth>.035){
				// Upright box instances already have a lid. Lower it in the
				// camera pass only. Collapse fully hidden fittings to a point.
				float ceiling=mix(max(.18,axis.y+rise),8.6,max(smoothstep(.86,1.65,dx),1.-smoothstep(.035,.26,shoe_depth)));
				if(ceiling<=axis.y-.5*extent.y){
					VERTEX=vec3(0.);
				}else if(world.y>ceiling){
					VERTEX.y=(ceiling-axis.y)/extent.y;
					world.y=ceiling;
					local.y=VERTEX.y;
				}
			}
		}
	}
#ifdef WORLD_TILES
	// Foliage (alpha < .62) uses nonnegative coverage. Opaque farm
	// slabs alone reuse the spare negative range of this flat channel.
	if(cp16_track>0 && COLOR.a>.999){
		vec3 yard=cp16_track_vertex(COLOR.rgb,VERTEX,extent);
		local.xz=yard.xy;
		cluster=-yard.z;
	}
#endif
#ifdef TAPER_WIRE
	wire_offset=vec2(0.);
	if(following && preserve_shadows && !IN_SHADOW_PASS && COLOR.a>.928 && COLOR.a<.959){
		// PoleLine and the switchyard both use local Z along the span.
		// Project its square cross-section onto the screen normal of the wire.
		vec2 axis=MODELVIEW_MATRIX[2].xy;
		vec2 perp=vec2(-axis.y,axis.x);
		vec2 radius=vec2(dot(perp,MODELVIEW_MATRIX[0].xy),dot(perp,MODELVIEW_MATRIX[1].xy));
		// Normalized centre distance and projected one-pixel width.
		float span=max(.000001,abs(radius.x)+abs(radius.y));
		wire_offset=2.*vec2(dot(radius,VERTEX.xy),length(axis)/(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1])))/span;
	}
#endif
	if(COLOR.a<.62 && following && preserve_shadows && !IN_SHADOW_PASS){
		vec3 c=MODELVIEW_MATRIX[3].xyz;
		float r=.48*length(extent);
		float near_axis=length(c.xy-vec2(0.,.62));
		cluster=(1.-smoothstep(.84*r,r+2.19,near_axis))*smoothstep(.12,1.54,c.z+eye_distance);
	}
}
void fragment(){
	// Clear only an obstruction between the gameplay camera and Jade.
	if(following && preserve_shadows && !IN_SHADOW_PASS && world.y>.18){
		if(COLOR.a<.62){
			// Fade whole foreground leaf clumps together. Correlated coverage
			// prevents overlapping leaves from filling the opening back in.
			vec2 q=VERTEX.xy-vec2(0.,.61);
			float d=length(q*vec2(1.,.79));
			float fade=max(smoothstep(.24,.79,cluster),1.-smoothstep(1.1,2.39,d));
			if(threshold(FRAGCOORD.xy)<fade*smoothstep(.07,.88,VERTEX.z+eye_distance))discard;
		}else if(wire_open>=0. && COLOR.a>.928 && COLOR.a<.959){
			// A wire crossing a furnished room can be wider than Jade's eyes.
			// Match both sides of the wire, taper outwards, retain the shadow.
			vec2 delta=(VERTEX.xy-vec2(0.,.55))*vec2(.82,1.);
			float nearby=1.-smoothstep(1.06+1.47*wire_open,3.24+2.24*wire_open,length(delta));
#ifdef TAPER_WIRE
			float opening=nearby*smoothstep(.16,1.25,VERTEX.z+eye_distance);
			if(cp16_span_view>0 && wire_open<=0.){
				// Outside, keep a continuous thin span. Soften its ink instead
				// of punching a hole in it when passing over a dark road.
				opening=0.;
			}else if(fine_wire){
				// Hold the room opening. On the road protect only the walking silhouette.
#ifdef TIGHT_SPAN
				float up=length(VIEW_MATRIX[1].xy);
				float dy=VERTEX.y-clamp(VERTEX.y,.08*up,1.54*up);
				float reach=length(vec2(VERTEX.x,dy));
				float clearance=.38;
#ifdef CLOSE_STREET_CUT
				clearance+=.12*stride_room;
#endif
				float outside=1.-smoothstep(clearance,clearance+.57,reach);
				nearby=mix(outside,nearby,wire_open);
#else
				float d=length(vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.12,1.13)));
				float pixel=2./(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
				float close_view=1.-smoothstep(.009,.019,pixel);
				nearby=mix(1.-smoothstep(.54,1.68,d),nearby,max(close_view,wire_open));
#endif
				opening=nearby*smoothstep(.16,1.25,VERTEX.z+eye_distance);
				#ifdef TIGHT_SPAN
				if(opening>0.){
					// Dissolve the narrow tip on the road, blend back to the room taper indoors.
					float tip=1.-smoothstep(.0,.65,wire_open);
					if(threshold(FRAGCOORD.xy)<tip*smoothstep(.20,.91,opening))discard;
					opening*=1.-.48*tip;
				}
#endif
				if(opening>0. && 1.-opening<min(.69,wire_offset.y))discard;
			}
			if(opening>0. && abs(wire_offset.x)>=1.-opening)discard;
#else
			if(threshold(FRAGCOORD.xy)<nearby*smoothstep(.16,1.25,VERTEX.z+eye_distance))discard;
#endif
		}else if(world.y>walk_height+.18 && (wire_open<0. || COLOR.a<=.625 || COLOR.a>=.665)){
#ifdef CLOSE_STREET_CUT
			// Orthographic county camera targets the boots. Project the height
			// into the image plane instead of cutting a fixed hole at all pitches.
			float ahead=VERTEX.z+eye_distance;
			if(ahead>.18 && abs(VERTEX.x)<1. && abs(VERTEX.y-.8)<1.65){
				float up=length(VIEW_MATRIX[1].xy);
				float mid=.78*up;
				float off=VERTEX.y-mid;
				float leg=1.-smoothstep(-.32,.4,off);
				// Let the lower arc expand with a running stride. Curve the
				// sides inside the capsule too, so white panels have no long slot.
				float dy=off-clamp(off,-.81*up,.86*up);
				float scale=mix(1.14,1.52-.34*stride_room,leg);
				vec2 q=vec2(VERTEX.x,dy*scale);
				float rim=.798-.241*threshold(FRAGCOORD.xy);
				float radius=smoothstep(.18,.89,ahead)*(rim+stride_room*(.06+.122*leg));
				q.y+=.248*off;
				if(dot(q,q)<radius*radius)discard;
			}
#else
			if(obstructs(VERTEX,FRAGCOORD.xy))discard;
#endif
		}
	}
	if(following && !preserve_shadows && VERTEX.z > -23.45 && min(extent.x,min(extent.y,extent.z))>.06 && length((VERTEX.xy-vec2(0.,.68))*vec2(1.,.74)) < 1.2){
		discard;
	}
	// Single clay material, no production surface maps. Keep the foot of a mass grounded.
	float visibility=1.;
#ifdef RURAL_CONTACTS
	if(max(abs(world.x),abs(world.z))>=112.){
		if(n.y>.52 && (abs(world.y)<.12 || abs(world.y-1.5)<.12))visibility-=rural_contact(world);
	}else
#endif
	if(world.y<0.12){
		visibility-=texture(contacts,world.xz/224.+.5).r*.53;
	}
	float side=1.-abs(n.y);
	visibility*=1.-side*.33*(1.-smoothstep(0.,1.45,world.y));
	float edge=extent.y*(.5-local.y);
	visibility+=side*.105*(1.-smoothstep(.01,.062,edge));
#ifdef WORLD_TILES
	int tag=int(round(COLOR.a*255.));
	bool paving=n.y>.52 && (tag==231 || tag==232 || tag==235 || tag==254 || (tag>=246 && tag<=252));
	vec2 dx=dFdx(world.xz);
	vec2 dy=dFdy(world.xz);
	if(rural_finish && !paving){
#else
	if(rural_finish){
#endif
		// Match leaf plates and exposed sawn timber to the field's grouped pixel scale.
		vec3 grain=floor(world*(COLOR.a<.62?vec3(3.5):vec3(8.,4.,8.)));
		float key=fract(dot(grain,vec3(.31821,.75478,.51947)));
		float tint=fract(key*(key+25.31));
		float amount=1.-smoothstep(.13,.43,length(fwidth(world)));
		visibility*=1.+amount*(tint-.47)*(COLOR.a<.62?.218:.157);
		visibility*=1.-.21*side*smoothstep(.23,.5,-local.y);
	}
	ALBEDO=COLOR.rgb*visibility;
#ifdef WORLD_TILES
	if(cp16_drive>0 && (tag==230 || tag==233 || tag==234) && n.y>-.5){
		if(cp16_house_drive(tag,COLOR.rg,local.xz,extent.xz,world.xz,dx,dy,visibility,IN_SHADOW_PASS,ALBEDO))discard;
	}
	if(cluster<0. && n.y>-.5){
		if(cp16_farm_track(int(-cluster),local.xz,extent.xz,world.xz,dx,dy,visibility,IN_SHADOW_PASS,ALBEDO))discard;
	}
	// Modulate the builder's own pigments. Keep district boundaries, slab
	// joints, road markings, contact shadows and lit windows independent.
	if(paving){
		bool road=tag==231 || tag==254;
		bool concrete=tag==232;
		bool lawn=tag==247 || tag==246;
		float layer=road?8.:(concrete?9.:(lawn?0.:5.));
		vec3 mean=road?vec3(.0802,.0931,.1095):(concrete?vec3(.4072,.3968,.3467):
			(lawn?vec3(.0685,.159,.0212):vec3(.3916,.2122,.0823)));
		vec3 chip=textureGrad(soil_tiles,vec3(world.xz,layer),dx,dy).rgb;
		ALBEDO*=mix(vec3(1.),chip/mean,.74);
#ifdef GAF_STREET_DAYLIGHT
		if(cp16_paving>0 && (road || concrete) && !IN_SHADOW_PASS){
			vec2 edge_m=(.5-abs(local.xz))*extent.xz;
			ALBEDO=cp16_road(ALBEDO,world.xz,max(length(dx),length(dy)),0.,concrete,min(edge_m.x,edge_m.y));
		}
#endif
		if(concrete && max(extent.x,extent.z)>3.6){
			float along=extent.x>extent.z?local.x*extent.x:local.z*extent.z;
			float width=max(length(dx),length(dy));
			float seam=abs(fract(along/2.25+.5)-.5)*2.25;
			ALBEDO*=1.-.136*(1.-smoothstep(.014,.027+width*.41,seam))*(1.-smoothstep(.045,.13,width));
		}
	}
#else
	if(painted_ground>0. && COLOR.a>.963 && COLOR.a<.991 && n.y>.52){
		// One continuous print across rotated sections, tracks and footpaths.
		float footprint=length(fwidth(world.xz));
		vec4 ink=texture(ground_motifs,world.xz*.125);
		float strength=painted_ground*(1.-smoothstep(.085,.32,footprint));
		float rut=step(.982,COLOR.a);
		float verge=1.-step(.973,COLOR.a);
		float rim=smoothstep(.35,.5,abs(local.z));
		// Keep the lane ends clear where several paths overlap. Let small
		// pixel islands reach a little farther onto broad dirt shoulders.
		float border=(.5-abs(local.z))*extent.z;
		float shoulder=(1.-rut)*(1.-verge)*smoothstep(2.,4.,extent.z);
		shoulder*=1.-smoothstep(.32,.47,abs(local.x));
		shoulder*=1.-smoothstep(.02,.39,border);
		vec3 clay=mix(vec3(.351,.223,.132),vec3(.262,.164,.108),rut);
		clay=mix(clay,vec3(.219,.196,.078),verge);
		clay*=1.+(ink.r-.502)*.49+(ink.a-.502)*.71+.14*ink.g;
		clay+=vec3(.049,.034,.018)*step(.64,ink.a);
		float wear=smoothstep(.37,.64,ink.r+.42*ink.g+.21*rim);
		clay=mix(clay,vec3(.307,.212,.137),rut*wear);
		float moss=smoothstep(.41,.72,ink.r+.52*ink.g+.38*(ink.b-.502)+.27*shoulder);
		vec3 turf=vec3(.221,.277,.068)*(1.+.57*(ink.b-.502)+.47*(ink.r-.502));
		clay=mix(clay,turf,verge*wear+shoulder*moss);
		ALBEDO=mix(ALBEDO,clay*visibility,strength);
	}
#endif
	float support=1.;
#ifdef GAF_STREET_DAYLIGHT
	street_sun=1.;
	if(!IN_SHADOW_PASS){
		if(clouds_enabled && street_day*paving_clouds>0.)
			street_sun=mix(1.,world_cloud_shade(world),street_day*paving_clouds);
		if(n.y>.98){
#ifndef WORLD_TILES
			if(painted_ground>0.)
				ALBEDO=print_paving(ALBEDO,world.xz,local.xz,extent.xz,COLOR.a);
#endif
			float heel=gaf_player_contact(world,CAMERA_POSITION_WORLD);
			if(cp16_anchor && heel<1.){
				// Compress only the inner penumbra of each posed sole.
				vec2 a=world.xz-gaf_player_sole_left.xz;
				vec2 b=world.xz-gaf_player_sole_right.xz;
				float r=min(gaf_player_sole_left.w>0.?dot(a,a):1.,gaf_player_sole_right.w>0.?dot(b,b):1.);
				heel=1.-min(.77,(1.-heel)*(.83+1.25*(1.-smoothstep(.006,.119,r))));
			}
			support=heel;
		}
	}
#endif
	if(lamp_power>0.){
		if(world.y<.12){
			float pool=texture(contacts,world.xz/224.+.5).g;
			// The baked pool has no animated occluders. Restore boot contact
			// only under a lit arm, using the same lift fade as daylight.
			support=max(0.,support-(1.-support)*pool*lamp_power*1.35);
			EMISSION=COLOR.rgb*vec3(.96,.533,.203)*visibility*pool*lamp_power*support;
		}else if(COLOR.a>.68 && COLOR.a<.90)EMISSION=vec3(2.7,1.68,.64)*lamp_power;
	}
	ALBEDO*=support;
	if(grid_energy>0. && world.y<.12)EMISSION+=road_spill(world,CAMERA_POSITION_WORLD,ALBEDO);
	// Return indirect warmth on neutral paving. Preserve green yards,
	// painted markings and the direct pools from windows and lamp arms.
	if(stone_sky>0. && world.y<.12 && n.y>.5){
		EMISSION+=reflected_paving(ALBEDO);
	}
#ifdef GAF_STREET_DAYLIGHT
	// Recess pavement at posts, sign feet and hydrants. Sample after the
	// spill so the diffuse night contribution also respects the footing.
	if(cp16_anchor && cp16_contact_area.z>0. && !IN_SHADOW_PASS && n.y>.98 && abs(world.y)<.18){
		float shade=creek_porch_contact(world);
		ALBEDO*=1.-shade*.53;
		EMISSION*=1.-shade*.38;
	}
#endif
	if(cp16_span_view>0 && following && wire_open==0. && !IN_SHADOW_PASS &&
		COLOR.a>.928 && COLOR.a<.959 && VERTEX.z+eye_distance>.08){
		vec2 line=vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.04,1.67*length(VIEW_MATRIX[1].xy)));
		float stroke=1.-smoothstep(.09,1.59,length(line));
		ALBEDO=mix(ALBEDO,vec3(.106,.099,.093),stroke);
		if(cp16_span_view==2 && stroke>.94 && length(line)<.34)discard;
#ifdef TAPER_WIRE
		// Only CP16 fixed perspective, exterior spans. Reproject at the
		// walker's depth so wire height and follow lag cannot widen the gap.
		if(cp16_span_view==3){
			vec3 foot=(VIEW_MATRIX*vec4(cp16_walker,1.)).xyz;
			vec2 xy=VERTEX.xy*foot.z/min(-.01,VERTEX.z)-foot.xy;
			float up=length(VIEW_MATRIX[1].xy);
			xy.y-=clamp(xy.y,.21*up,1.57*up);
			if(dot(xy,xy)<.34*.34)discard;
		}
#endif
	}
	ROUGHNESS=1.;
}
