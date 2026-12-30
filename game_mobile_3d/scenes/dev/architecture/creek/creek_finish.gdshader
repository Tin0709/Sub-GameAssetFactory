shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://materials/world_map_clouds.gdshaderinc"
global uniform float gaf_district_cloud_time;
uniform vec4 exterior_sun=vec4(0.);
uniform sampler2D ground_motifs : filter_nearest_mipmap,repeat_enable;
uniform float painted_ground=0.;
#include "res://materials/paving_paint.gdshaderinc"
uniform sampler2D patterns : filter_nearest_mipmap, repeat_enable;
uniform sampler3D joints : filter_linear, repeat_disable;
uniform mat4 to_store;
uniform float night;
uniform bool station_one=false;
uniform int tenant=0;
uniform bool farmstead=false;
uniform vec3 parish_sun=vec3(0.,1.,0.);
uniform float glass_gain=1.;
uniform bool mercer=false;
uniform bool residence=false;
uniform vec3 contact_origin=vec3(0.);
uniform vec3 contact_scale=vec3(0.);
uniform bool flat_lod=false;
uniform bool loft=false;
uniform float upper_fade=0.;
uniform float industrial_height=0.;
uniform float walk_height=0.;
uniform bool cutaway;
// World-only shoulder clearance. Project a standing figure onto the
// orthographic view instead of moving a fixed circle over every eave.
uniform float player_edge=0.;
uniform float low_prop_radius=.822;
// Optional open trestle sightline. xyz is the displayed foot in world space,
// w the clearance radius in metres. Zero preserves the normal building cut.
uniform vec4 cp16_stair_sight=vec4(0.);
// Start.xyz is the foot in view space, w the front wall depth (zero
// keeps normal cutaway). End.xz is the foot on the floor plan, y the
// overhead coverage and w the front approach weight.
uniform vec4 cp16_entry_start=vec4(0.);
uniform vec4 cp16_entry_end=vec4(0.);
// xy points out of the eave. Negative z marks the far side of a
// process hall, positive z is the opening length. w retains the porch.
uniform vec4 cp16_entry_eave=vec4(0.);
uniform int cp16_bay=0;
uniform vec4 cp16_drip=vec4(0.);
uniform vec4 cp16_canopy=vec4(0.);
uniform float cp16_outer=0.;
// SV-T rear windows only. Zero keeps the original industrial cutaway.
// 3 and 4 retain the steel outside the figure or open by panes.
uniform int cp16_hall_pane=0;
uniform int cp16_focus=0;
// Optional half-extents inside the workshop cladding, in store space.
uniform vec2 bay_inner=vec2(0.);
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform sampler2D irradiance : filter_linear, repeat_disable;
uniform bool use_zones=false;
uniform bool use_spill=false;
uniform int finish_mode=2;
uniform float edge_gain[9];
#include "res://scenes/dev/architecture/creek/paving_light.gdshaderinc"
uniform bool fuel_apron=false;
uniform float spill_start=9.7;
#include "res://scripts/landscape_light/porch.gdshaderinc"
uniform float canopy_reveal=0.;
uniform bool power = true;
uniform sampler2D plates : source_color, filter_nearest, repeat_disable;
uniform int circuit=0;
uniform vec2 envelope=vec2(16.8,9.73);
uniform sampler2D stitch : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 panel_sizes[84];

varying flat vec2 panel_face;
varying vec3 unit_pos;
varying vec3 p;
varying flat vec3 n;
varying flat vec3 tangent_u;
varying flat vec3 tangent_v;
varying vec2 plane;
varying flat vec4 spec;
varying flat float bevel;
varying vec3 local;
void vertex(){
	vec3 sides=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 keep=vec3(UV.x==0.?1.:0.,UV.x==1.?1.:0.,UV.x==2.?1.:0.);
	if(!flat_lod && (INSTANCE_CUSTOM.y<4096. || INSTANCE_CUSTOM.y>=9216.))VERTEX-=sign(VERTEX)*(1.-keep)*INSTANCE_CUSTOM.x/sides;
	// Profile batches carry the unit projection and face frame explicitly.
	bool joined=UV.x>8.;
	vec3 point=joined?CUSTOM0.xyz:VERTEX;
	vec3 axis=joined?CUSTOM1.xyz:NORMAL;
	vec4 part=joined?vec4(0.,CUSTOM0.w,0.,CUSTOM1.w):INSTANCE_CUSTOM;
	local=point*sides;
	unit_pos=point;
	vec3 face=abs(axis);
	bool top=face.y>.75;
	plane=joined?UV-vec2(16.,0.):top?local.xz:face.x>.75?local.zy:local.xy;
	if(mod(part.w,2.)>.5)plane=plane.yx;
	float print_id=floor(part.y/32.);
	panel_face=vec2(-1.,0.);
	if(print_id>=10.){
		float orientation=top?(axis.y>0.?1.:-1.):face.x>.75?2.:axis.z>.75?3.:0.;
		int tile=print_id>=288.?int(print_id)-204:print_id>=64.?int(print_id)-44:int(mod(print_id,32.))-10;
		bool up=orientation==1., front=orientation==3., side=orientation==2.;
		vec2 coord=(up?point.xz:side?vec2(point.z,-point.y):vec2(point.x,-point.y))+.5;
		bool paint=true;
		bool coarse=print_id>=32. && print_id<64.;
		if(print_id>=372.){
			int key=int(print_id)-372;
			int route=key/112;
			if((route==8 || (route==5 && (key%112==89 || key%112==80))) && axis.z<-.75)coord.x=1.-coord.x;
			tile=168+key%112;
			bool vertical=face.y<.75;
			bool both=face.z>.75;
			if(route==0)paint=front;
			if(route==1)paint=up;
			if(route==2)paint=vertical;
			if(route==3 || route==4){
				paint=vertical || up;
				if(up)tile+=route==3?1:2;
				else if(route==4 && !front)tile++;
			}
			if(route==5)paint=both;
			if(route==7)paint=top;
			if(route==9 || route==10){
				tile+=112;
				paint=route==9?front:up;
			}
			if(route==8){
				paint=both || up;
				if(up)tile++;
				else if(!front)tile+=2;
			}
			// Project one label over the oblique side facets of the sack.
			if(route<9 && (key%112==96 || key%112==77 || key%112==90) && axis.z>.36){
				paint=true;
				coord=vec2(point.x,-point.y)+.5;
			}
			if(route<9 && key%112==80 && both)coord=vec2(.5-(coord.y-.5)*2.8,coord.x);
			if(route<9 && key%112==21 && axis.x>.28){
				paint=true;
				tile=268;
				coord=vec2(point.z,-point.y)+.5;
			}
		}else if(tile>=20){
			paint=(tile==28 || tile==29 || tile==35 || tile==36 || tile==39 || tile==47 || tile==53 || tile==57)?up:front;
			if(tile==156 || tile==166)paint=true;
			if(tile==24 || tile==27 || tile==45)paint=front || side;
			if(tile>=25 && tile<=27 && front)coord.x*=max(1.,round(sides.x/.224));
		}else if(tile==0){
			if(!up)tile=1;
			coarse=false;
		}else if(tile==2){
			paint=up;
			coarse=false;
		}else if(tile==3 || tile==4 || tile==8 || tile==14){
			paint=front;
		}else if(tile==5 || tile==10 || tile==11 || tile==12 || tile==15){
			paint=up;
			if(tile==5)coarse=false;
		}else if(tile==6){
			paint=side;
			if(side){coord=coord.yx;tile=19;}
		}else if(tile==7){
			paint=!up && !side && orientation!=-1.;
			coarse=false;
		}else if(tile==9){
			paint=side || up || orientation==0.;
		}else if(tile==16){
			paint=UV.y==2.;
			panel_face.y=UV.y;
		}
		if(paint){
			panel_face=vec2(float(tile),float(coarse));
			UV=coord;
		}
	}
	spec=part;
	if(print_id>=128. && print_id<288.)spec.x=round(7.*sides.x/sides.y);
	spec.w=mod(spec.w,8.);
	vec3 dir=normalize(MODEL_MATRIX[0].xyz*NORMAL.x/sides.x+MODEL_MATRIX[1].xyz*NORMAL.y/sides.y+MODEL_MATRIX[2].xyz*NORMAL.z/sides.z);
	NORMAL=normalize(NORMAL*sides);
	n=normalize(mat3(to_store)*dir);
	tangent_u=normalize(cross(n,abs(n.y)>.92?vec3(1,0,0):vec3(0,1,0)));
	tangent_v=cross(n,tangent_u);
	p=(to_store*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Shared elevation origin through doors, returns and multi-part headers.
	if(part.w>=8. && abs(n.y)<.75){
		plane=vec2(abs(n.z)>.5?p.x:p.z,p.y);
		if(mod(spec.w,2.)>.5)plane=plane.yx;
	}
	bevel=float(max(face.x,max(face.y,face.z))<.98);
}
// Match station_hall._elevation and _grid. Test the farther adjacent
// pane at a shared rail, so the perimeter survives and the opening ends
// at the next real crossbar. Only the internal steel spans are removed.
float cp16_open_panes(vec2 point,vec2 aim){
	float module_width=56./9.;
	float clear_span=module_width-.83;
	float middle=round(point.x/module_width)*module_width;
	bool doorway=abs(middle)<.01;
	float bottom=doorway?6.68:2.69;
	vec2 corner=vec2(middle-.5*clear_span,bottom);
	vec2 spacing=vec2(clear_span/5.,(17.276-bottom)/(doorway?6.:8.));
	vec2 beyond=point+sign(point-aim)*.101;
	vec2 centre=corner+(floor((beyond-corner)/spacing)+.5)*spacing;
	vec2 pane_margin=abs(centre-aim)-vec2(1.50,2.04);
	float gap=max(pane_margin.x,pane_margin.y);
	if(cp16_focus==1)return 1.-smoothstep(-.04,.08,gap);
	if(cp16_focus==2)return 1.-smoothstep(.51,.69,gap);
	return 1.-smoothstep(-.15,.25,gap);
}
float occ(vec3 a){
	vec3 uv=(a+vec3(24.,1.,20.))/vec3(48.,12.,48.);
	if(tenant>=5){
		uv=(a+vec3(12.,1.,12.))/vec3(24.,12.,24.);
	}else if(tenant==4){
		uv=(a+vec3(15.,1.,11.))/vec3(24.,12.,24.);
	}else if(tenant>0){
		uv=(a+vec3(9.,1.,9.))/vec3(18.,12.,18.);
	}else if(contact_scale.x>0.){
		// Standalone outdoor kits also bake a compact local joint volume.
		uv=(a+contact_origin)*contact_scale;
	}else if(residence){
		uv=textureSize(joints,0).x==144 ? (a+vec3(12.,1.,12.))/vec3(24.,12.,24.) : (a+vec3(18.,1.,10.))/vec3(36.,12.,36.);
	}
	return texture(joints,uv).r;
}
void fragment(){
	// Fabric diffusers transmit the bulb. The stem, body and room still occlude it.
	if(IN_SHADOW_PASS && mod(spec.y,32.)==11. && spec.z>.5)discard;
	if(!IN_SHADOW_PASS){
		// Open flights have no facade to lift. Only clear timber that actually
		// crosses the actor in projection. Preserve the enclosed cabin reveal.
		bool trestle=cp16_stair_sight.w>0. && cutaway;
		bool turbine_wall=cp16_hall_pane>0 && cp16_entry_eave.z<0. &&
			cp16_entry_end.z < -cp16_entry_start.w && spec.w<2. && abs(p.z+cp16_entry_start.w)<1.17;
		float rail_clearance=0.;
		// Tall process halls have an entire second facade between the
		// operator and Jade. Retain distant walls and the real shadow caster.
		if(cp16_focus>=9 && turbine_wall && cutaway && p.y>walk_height+.41 && p.y<walk_height+2.74){
			float gap=-cp16_entry_end.z-cp16_entry_start.w;
			float gate=(1.-smoothstep(.67,2.86,gap))*smoothstep(.04,.52,-cp16_entry_eave.z);
			if(cp16_focus==9){
				float span=56./9.;
				float bay=floor((cp16_entry_end.x+28.)/span)*span-28.;
				float off=abs(p.x-bay-.5*span);
				gate*=1.-smoothstep(.48*span,.504*span,off);
			}
			if(cp16_focus>=11){
				// Let the rear wall fall to the top of its cast base. Keep
				// the frame of each bay, including its steel stanchions.
				float pitch=56./9.;
				float axis=floor(p.x/pitch+.5)*pitch;
				float bay=abs(p.x-axis);
				if(cp16_focus!=13){
					float dist=abs(cp16_entry_end.x-axis);
					if(bay<.5*pitch-(cp16_focus>=14?.388:.416) && abs(axis)<26.){
						if(cp16_focus>=14){
							gate=(1.-smoothstep(1.49,3.11,gap))*smoothstep(.04,.52,-cp16_entry_eave.z);
							gate*=1.-smoothstep(3.09,3.82,dist);
						}else gate*=1.-smoothstep(cp16_focus==11?3.06:3.48,cp16_focus==11?3.53:7.97,dist);
					}else gate=0.;
				}else gate*=1.-smoothstep(2.,9.,abs(p.x-cp16_entry_end.x));
				if(p.y-walk_height>mix(2.74,cp16_focus==15?.66:.952,gate))discard;
			}else if(p.y-walk_height>mix(2.74,.55,gate))discard;
		}
		if(!trestle && industrial_height>0. && (cutaway || reveal>.0) && p.y>walk_height+1.73){
			float band=smoothstep(1.73,2.39,p.y-walk_height);
			float near_wall=cutaway?smoothstep(-.58,.55,VERTEX.z+eye_distance):1.;
			float aisle=cutaway?1.-smoothstep(6.,9.,length(VERTEX.xy)):0.;
			// Above a rear yard the eye can be inside a 24 m hall.
			// Leave the masonry sill in place but clear the high cranes,
			// opaque sheeting and roof that would fill the whole screen.
			float overhead=max(0.,-cp16_entry_eave.z)*smoothstep(2.72,3.12,p.y-walk_height);
			near_wall*=1.-cp16_outer*(1.-overhead);
			if(turbine_wall && p.y<17.27){
				// Keep the jambs on the rear elevation. The roof, cranes
				// and beamwork above the glazing retain their full aisle.
				float panel=1.-smoothstep(2.86,3.99,length(VERTEX.xy*vec2(.94,1.11)));
				aisle=mix(panel,aisle,smoothstep(11.64,17.27,p.y));
				if(cp16_hall_pane>=3 && cutaway){
					// From the yard, reserve the industrial aisle for cranes
					// and the roof. The ordinary body clearance below still
					// applies to every jamb, brick pier and passing shoulder.
					float yard_gap=-cp16_entry_end.z-cp16_entry_start.w;
					float close_view=smoothstep(.19,.91,-cp16_entry_eave.z)*
						(1.-smoothstep(8.,12.,yard_gap))*(1.-smoothstep(15.66,17.27,p.y));
					float clear_rails=0.;
					if(cp16_hall_pane>=4 && close_view>0. && mod(spec.y,32.)==4. &&
							p.y>2.59 && abs(p.z+cp16_entry_start.w)<.15){
						// Intersect the actual chest-to-eye ray with the plane
						// of the steel grid, independent of thickness and yaw.
						vec3 eye_ray=PROJECTION_MATRIX[3][3]==0.?
							-cp16_entry_start.xyz-.84*VIEW_MATRIX[1].xyz:vec3(0.,0.,1.);
						vec3 local_ray=mat3(to_store)*(mat3(INV_VIEW_MATRIX)*eye_ray);
						vec2 aim=vec2(cp16_entry_end.x,walk_height+.84)+local_ray.xy*yard_gap/max(.01,local_ray.z);
						rail_clearance=close_view*smoothstep(.15,.41,normalize(local_ray).z);
						clear_rails=cp16_open_panes(p.xy,aim)*rail_clearance;
					}
					aisle=aisle*(1.-close_view)+clear_rails;
				}
			}else if(cp16_entry_eave.z<0. && p.y<12.){
				float pane=1.-smoothstep(3.56,5.22,length(VERTEX.xy));
				aisle=mix(pane,aisle,smoothstep(7.,12.,p.y));
			}
			if(cp16_focus>0 && cp16_entry_eave.z<0. && cp16_entry_end.z < -cp16_entry_start.w){
				if(cp16_focus==1)aisle=smoothstep(.32,.68,aisle);
				else if(cp16_focus==2)aisle=smoothstep(.06,.29,aisle);
				else{
					// Rear walk. For a camera inside a full-height turbine hall
					// clear the high girders and the complete run of steel lights.
					float outside=-cp16_entry_end.z-cp16_entry_start.w;
					float gate=smoothstep(.16,.94,-cp16_entry_eave.z)*smoothstep(.02,.91,outside);
					float visible=1.-smoothstep(7.9,9.3,abs(VERTEX.x));
					if(cp16_focus>=4)visible=1.;
					float sill=smoothstep(2.37,2.52,p.y-walk_height);
					if(cp16_focus==4)sill=smoothstep(1.26,1.45,p.y-walk_height);
					if(cp16_focus>=5){
						float level=cp16_focus==5?2.41:1.85;
						if(cp16_focus>=7){
							// Finish at a real masonry course. Preserve the light
							// stone coping at 2.55 m and the concrete column bases.
							gate=smoothstep(.04,.52,-cp16_entry_eave.z)*smoothstep(.0,.19,outside);
							level=cp16_hall_pane>0?2.71:1.73;
							if(cp16_focus==8 && cp16_hall_pane>0){
								float course=mod(spec.y,32.);
								if(course==4. || course==2.)level=2.38;
							}
						}
						sill=step(level,p.y-walk_height);
						band=mix(band,sill,gate);
						near_wall=mix(near_wall,smoothstep(-.61,.18,VERTEX.z+eye_distance),gate);
					}
					aisle=max(smoothstep(.06,.31,aisle),visible*gate*sill);
					near_wall=max(near_wall,visible*gate*sill*smoothstep(-.61,.18,VERTEX.z+eye_distance));
				}
			}
			if(threshold(FRAGCOORD.xy)<band*near_wall*max(aisle,smoothstep(.1,.69,reveal)))discard;
		}
		if(loft && upper_fade>0. && (upper_fade>=1. || length(VERTEX.xy)<mix(-.5,27.,upper_fade)+.28*threshold(FRAGCOORD.xy)))discard;
		if(spec.w>=6. && threshold(FRAGCOORD.xy)<canopy_reveal)discard;
		if(spec.w>=4. && spec.w<6. && threshold(FRAGCOORD.xy)<smoothstep(.02,.69,min(reveal,1.-cp16_entry_eave.w)))discard;
		bool marquee=cp16_bay==18 && cp16_entry_eave.w>0.;
		if(!trestle && spec.w>=2. && spec.w<4. && (marquee || uncover(VERTEX,FRAGCOORD.xy))){
			if((cp16_bay>=8 || (cp16_bay==5 && cp16_canopy.x>0.)) && cp16_entry_eave.w>0.){
				// Sweep the return from back to porch in local coordinates.
				// The whole projection keeps casting throughout the reveal.
				float tail=cp16_entry_start.w;
				float axis=p.z-.24*abs(p.x-cp16_entry_end.x);
				float fraction=smoothstep(-tail-4.1,tail+3.4,axis);
				if(marquee)fraction=clamp((axis+tail+.55)/(2.*tail+cp16_canopy.y+.81),.012,.988);
				float hold=cp16_entry_eave.w;
				float rank=threshold(FRAGCOORD.xy);
				if(cp16_bay!=9){
					if(hold<fraction+.025*(rank-.5))discard;
				}else if(rank>smoothstep(fraction*.32,fraction*.32+.68,hold))discard;
			}else if(cp16_entry_eave.w<=0. || length(VERTEX.xy*vec2(.76,1.))<mix(26.,-.4,cp16_entry_eave.w))discard;
		}
		if(cutaway && p.y>walk_height+.14){
			if(cp16_canopy.w>0. && abs(p.x)<cp16_canopy.x && p.y>cp16_canopy.z && p.y<4.02){
				float offset=p.z-cp16_entry_start.w;
				// Lift the entire front plaque and its lettering as one.
				// Leave the soffit, posts and edge trim away from Jade.
				float apron=cp16_bay==4?.095:cp16_canopy.y-.42;
				if((cp16_bay==5 || cp16_bay==18) && cp16_canopy.x<3.5)apron=cp16_canopy.y-.287;
				if(offset>apron && offset<cp16_canopy.y+.35 && threshold(FRAGCOORD.xy)<cp16_canopy.w)discard;
			}
			if(trestle){
				vec3 feet=(VIEW_MATRIX*vec4(cp16_stair_sight.xyz,1.)).xyz;
				vec3 rel=VERTEX-feet;
				if(PROJECTION_MATRIX[3][3]==0.)rel.xy=VERTEX.xy*feet.z/min(VERTEX.z,-.01)-feet.xy;
				float rise=clamp(rel.y/max(VIEW_MATRIX[1].y,.08),.0,1.68);
				rel-=VIEW_MATRIX[1].xyz*rise;
				// Leave clearance to read the next step behind a high landing.
				// A nearby guardrail needs only a small notch at shoulder height.
				float width=cp16_stair_sight.w+.39*smoothstep(1.25,4.,rel.z);
				float fringe=.114*threshold(FRAGCOORD.xy);
				if(length(rel.xy)<(width-fringe)*smoothstep(.07,.43,rel.z))discard;
			}else if(cp16_entry_start.w>0.){
				// Intersect the sightline with Jade's standing axis. In
				// perspective both the point and the vertical need the
				// same correction before testing the nearest body depth.
				vec3 feet=cp16_entry_start.xyz;
				vec3 delta=VERTEX-feet;
				vec3 up=VIEW_MATRIX[1].xyz;
				if(PROJECTION_MATRIX[3][3]==0.){
					vec2 ray=VERTEX.xy/min(VERTEX.z,-.01);
					delta.xy=ray*feet.z-feet.xy;
					up.xy-=ray*up.z;
				}
				float rise=clamp(dot(delta.xy,up.xy)/max(dot(up.xy,up.xy),.01),.16,1.51);
				vec3 rel=delta-up*rise;
				// When the player approaches the far facade, set the
				// roof back along the fascia, rather than tracing the
				// shape of the actor into the tiles.
				if(cp16_drip.w>0. && p.y>2.56 && rel.z>.05){
					vec2 face=cp16_drip.xy;
					float width=abs(dot(delta.xy,vec2(face.y,-face.x)));
					float margin=dot(delta.xy,face);
					float flap=smoothstep(.05,.61,rel.z);
					float awning=spec.w>=2. ? 1. : smoothstep(2.54,3.14,p.y);
					float slope=max(width-2.02,0.);
					float lip=cp16_drip.z<0. ? .55*slope : 1.62*max(width-1.63,0.);
					float fade=1.-smoothstep(-.25,.17,lip-margin-1.29);
					if(threshold(FRAGCOORD.xy)<fade*flap*awning*cp16_drip.w)discard;
				}
				if(max(abs(rel.x),abs(rel.y))<3.8 && rel.z>-.14){
					float rank=threshold(FRAGCOORD.xy);
					float high=smoothstep(1.1,3.43,rel.z);
					float covered=cp16_entry_end.y;
					// Open out to the overhang when it crosses the sightline.
					// Do not extend down the intact slope under the feet.
					float opening=0.;
					if(cp16_entry_eave.z>0. && p.y>2.18){
						vec2 outward=cp16_entry_eave.xy;
						float run=clamp(dot(rel.xy,outward),0.,cp16_entry_eave.z);
						if(cp16_bay>0){
							// Keep the notch continuous from the nearest projection
							// of the torso to the fascia. Depth decreases along this
							// ray, so a second depth ramp would pinch the opening.
							opening=smoothstep(2.18,2.52,p.y);
							run=clamp(dot(rel.xy,outward),0.,cp16_entry_eave.z*1.48);
							rel.xy-=outward*run*max(opening,high);
							high=max(high,opening*.92);
						}else rel.xy-=outward*run*high;
					}
					// At a masonry sill continue up to the open sightline.
					if(cp16_entry_eave.z<0. && rel.y>0.)rel.y=max(0.,rel.y-1.4*covered);
					if(cp16_focus<14 && cp16_hall_pane>=5 && turbine_wall && rise<.42 && rel.z>.02){
						// Reveal the walking surface below the boot. Work in
						// screen axes so that the sill never hugs a single foot.
						vec2 vertical=normalize(up.xy+vec2(0.,.00001));
						float down=-dot(delta.xy,vertical);
						float span=abs(dot(delta.xy,vec2(vertical.y,-vertical.x)));
						float drop=smoothstep(.06,1.38,rel.z);
						float verge=max(span-1.09,down-.66);
						if(cp16_hall_pane==6){
							// Continue the narrow strip along the projected street edge.
							vec3 line=mat3(VIEW_MATRIX)*transpose(mat3(to_store))*vec3(1.,0.,0.);
							float ramp=line.y*delta.x*sign(line.x)/max(.65,abs(line.x));
							verge=max(span-1.43,down+.48*clamp(ramp,-1.,1.)-.84);
						}
						float open_sill=1.-smoothstep(-.13,.42,verge);
						if(rank<drop*open_sill*smoothstep(-.64,-.08,down))discard;
					}
					// Keep a narrow safety cut across the figure even when a
					// surviving rail grazes a swinging arm or a running foot.
					rel.xy*=1.+.53*rail_clearance;
					float width=mix(.58,1.03,high)+.17*covered-mix(.12,.19,high)*rank;
					width*=mix(.50+.35*covered,1.,smoothstep(.14,1.16,rise));
					if(rel.y<0.)rel.y*=mix(1.48,1.1,covered);
					float mask=width*smoothstep(.035,.39,rel.z);
					if(cp16_focus<14 && cp16_hall_pane>=2 && turbine_wall && p.y<3.12){
						// Widen the notch as the sill moves over the feet.
						// Keep the masonry below the projected step intact.
						float gap=-cp16_entry_end.z-cp16_entry_start.w;
						float close=(1.-smoothstep(1.34,3.28,gap))*(-cp16_entry_eave.z);
						float rim=mix(1.49,2.02,smoothstep(.14,1.51,rise))-.22*rank;
						if(cp16_hall_pane>=3)rim=mix(.97,1.29,smoothstep(.14,1.51,rise))-.16*rank;
						float span=close*rim*smoothstep(.035,.39,rel.z);
						if(length(rel.xy*vec2(1.,1.74))<span)discard;
					}
					// Sliding door planks stand proud of the collision wall.
					// At contact the nearest plank can intersect the torso.
					if(cp16_entry_end.w>0. && abs(p.z-cp16_entry_end.z)<.16 && abs(p.x-cp16_entry_end.x)<.51){
						mask=max(mask,(.40-.10*rank)*smoothstep(-.13,.015,rel.z));
					}
					if(cp16_bay>=3){
						// Feather a clean view of the actor into an opaque roof.
						float clearance=smoothstep(.035,.41,rel.z);
						float halo=mix(.48,.80,high)*clearance;
						float fade=mix(.39,(cp16_bay==5 || cp16_bay==18)?.68:1.12,high);
						float d=length(rel.xy);
						if(opening>0.){
							float edge=abs(dot(rel.xy,vec2(cp16_entry_eave.y,-cp16_entry_eave.x)));
							d=mix(d,max(edge,abs(dot(rel.xy,cp16_entry_eave.xy))),opening*.82);
						}
						if(cp16_bay>=6 && cp16_bay!=18 && cp16_entry_end.y>0. && p.y>1.81){
							// A view through the street-facing eave should include
							// a patch of the approach, not just a body outline.
							float room=high*cp16_entry_end.y*smoothstep(1.81,2.55,p.y);
							if(cp16_bay>=10){
								// Keep the wall below a roof cut whenever it does
								// not stand directly between the eye and the actor.
								room*=spec.w>=2.?1.:smoothstep(2.66,3.37,p.y);
								if(cp16_bay==11)room*=.645;
							}
							halo+=room*(cp16_bay==6?.83:cp16_bay>=8?1.20:1.34);
							fade=mix(fade,.60,room);
						}
						float cut=1.-smoothstep(halo,halo+fade,d);
						if(rank<cut*clearance || length(rel.xy)<min(mask,.48))discard;
					}else if(cp16_bay==2 && opening>0.){
						vec2 across=vec2(cp16_entry_eave.y,-cp16_entry_eave.x);
						float border=max(abs(dot(rel.xy,across)),abs(dot(rel.xy,cp16_entry_eave.xy)));
						if(mix(length(rel.xy),border,opening)<mask*1.03)discard;
					}else if(dot(rel.xy,rel.xy)<mask*mask)discard;
				}
			}else if(player_edge<.01){
				if(obstructs(VERTEX,FRAGCOORD.xy))discard;
			}else if(VERTEX.z+eye_distance>.18 && abs(VERTEX.x)<2.6 && abs(VERTEX.y-.81)<3.1){
				float depth=smoothstep(.18,.89,VERTEX.z+eye_distance);
				float up=length(VIEW_MATRIX[1].xy);
				float top=.11+1.65*up;
				vec2 q=vec2(VERTEX.x,VERTEX.y-clamp(VERTEX.y,.0,top));
				q.y*=q.y<0.?mix(1.067,1.18,smoothstep(.04,.6,up)):1.14;
				float gap=length(q);
				float span=mix(.67,1.,smoothstep(-.83,.0,q.y));
				float radius=p.y<walk_height+1.55?low_prop_radius:.822;
				if(bay_inner.x>0. && p.z<0.){
					// Keep a narrow shoulder cut on tools between Jade and the wall.
					float back=smoothstep(.0,1.25,-p.z);
					float wall=any(greaterThan(abs(p.xz),bay_inner))?1.:0.;
					radius=mix(radius,mix(.36,1.79,wall),back);
					span*=mix(1.,mix(.47,1.,wall),back);
				}
				float fade=1.-smoothstep(radius,radius+player_edge*span,gap/max(.001,depth));
				float rank=threshold(FRAGCOORD.xy);
				if(rank<fade)discard;
			}
		}
	}
	float id=mod(spec.y,32.);
	float print_id=floor(spec.y/32.);
	vec2 cell=plane*.25;
	if(id==3.)cell/=1.22;
	vec2 grid=id==16.?vec2(0.):vec2(mod(id,4.),floor(id/4.));
	vec2 dx=dFdx(cell)*64.,dy=dFdy(cell)*64.;
	float lod=clamp(.5*log2(max(1.,max(dot(dx,dx),dot(dy,dy)))),0.,5.);
	float inset=.501*exp2(ceil(lod))/64.;
	vec2 uv=(grid+clamp(fract(cell),vec2(inset),vec2(1.-inset)))*.25;
	float pat=mix(textureLod(patterns,uv,floor(lod)).r,textureLod(patterns,uv,ceil(lod)).r,fract(lod));
	vec3 col=COLOR.rgb*mix(.5,1.5,pat);
	vec3 normal=n,u=tangent_u,v=tangent_v;
	if(!IN_SHADOW_PASS && panel_face.x>=0.){
		int tile=int(panel_face.x);
		bool coarse=panel_face.y>0.;
		bool lettering=print_id>=128. && print_id<288.;
		vec2 dim=lettering?vec2(spec.x,7.):tile>=84?vec2(32.,24.):panel_sizes[clamp(tile,0,83)];
		int label=int(print_id)-128;
		vec2 origin=lettering?vec2(float(label%6)*84.,200.+float(label/6)*20.):vec2(float(tile%12),float(tile/12))*40.;
		if(lettering && label>=142)origin.y+=320.;
		else if(lettering && label>=108)origin.y+=240.;
		else if(lettering && label>=96)origin.y+=88.;
		if(!lettering && tile>=168)origin.y+=568.;
		else if(!lettering && tile>=156)origin.y+=568.;
		else if(!lettering && tile>=144)origin.y+=576.;
		else if(!lettering && tile>=132)origin.y+=488.;
		else if(!lettering && tile>=84)origin.y+=360.;
		else if(!lettering && tile>=60)origin.y+=320.;
		vec2 px=UV*dim;
		vec2 footprint=max(fwidth(px),vec2(.045));
		float level=clamp(log2(max(1.,max(length(dFdx(px)),length(dFdy(px))))),coarse?1.:0.,2.);
		if(tile==10 || tile==13)footprint=max(footprint,vec2(.40));
		if(tile>=25 && tile<=27)px.x=fract(UV.x)*dim.x;
		// Pixel centres stay sharp. Blend only across the projected edge of a texel.
		vec2 pixel=floor(px+.5)+clamp((fract(px+.5)-.5)/min(footprint,vec2(1.)),-.5,.5);
		vec2 loc=(origin+4.+clamp(pixel,vec2(.5),dim-.5))/vec2(textureSize(stitch,0));
		vec4 sample_art=textureLod(stitch,loc,level);
		if(lettering){
			if(sample_art.a<.42)discard;
			col=COLOR.rgb;
		}else{
			vec3 pigment=sample_art.rgb;
			if(tile<2)col= pigment.r>pigment.b+.09?pigment:COLOR.rgb*(pigment*1.51);
			else if(tile>=20)col=mix(COLOR.rgb*mix(.44,1.42,pigment.r),pigment,sample_art.a);
			else col=pigment;
			if(tile==10)col=mix(col,vec3(.79,.69,.54),.06);
		}
	}else if(print_id>=10.){
		if(panel_face.y==1.)col=vec3(.78,.80,.74)*mix(.61,1.,smoothstep(.364,.42,unit_pos.y));
		if(panel_face.y==3.)col=vec3(.57,.64,.61);
		if(panel_face.y==4.)col=vec3(.16,.32,.36);
	}else if(print_id>0. && print_id<=4. && unit_pos.z>=-.001){
		float idx=print_id-1.;
		vec2 plate=vec2(mod(idx,2.),floor(idx*.5));
		vec2 texel=clamp(vec2(unit_pos.x,-unit_pos.y)+.5,vec2(.008),vec2(.992));
		vec4 ink=texture(plates,(plate+texel)*.5);
		if(print_id==4.){
			if(COLOR.g>COLOR.r)ink.rgb=ink.bgr;
			else if(COLOR.r>.53)ink.rgb=mix(ink.rgb,vec3(.09,.18,.17),.69);
		}
		col=mix(col,ink.rgb,ink.a*(print_id<4.?1.:smoothstep(.47,.49,unit_pos.z)));
	}else if(print_id==5.){
		float stripe=1.-smoothstep(.034,.04,abs(local.y+.123));
		float patch=mod(floor(local.x*3.5)+floor(local.z*3.5),2.);
		col=mix(col*(1.+.085*patch),vec3(.88,.785,.61)*(.62+.75*pat),stripe);
	}else if(print_id==6.){
		vec2 st=abs(unit_pos.xz);
		float border=max(st.x,st.y);
		float medallion=abs(fract(1.5+unit_pos.x*4.)-.5)+st.y*5.;
		if(abs(border-.46)<.012 || (medallion<.33 && st.x<.34))col=vec3(.81,.71,.54);
	}else if(print_id==8.){
		vec2 xy=(unit_pos.xz+.5)*vec2(6.,4.);
		float tone=mod(dot(abs(floor(xy)-vec2(2.,1.)),vec2(1.)),4.);
		if(max(abs(fract(xy.x)-.5),abs(fract(xy.y)-.5))>.198 && tone>.5)
			col=(tone<1.5?vec3(.083,.235,.213):tone<2.5?vec3(.367,.069,.044):vec3(.72,.46,.21))*(pat+.5);
	}else if(print_id==7.){
		if((unit_pos.z>.475 && abs(unit_pos.y-.172)<.068) || unit_pos.y>.48)col=vec3(.85,.756,.59);
	}
	if(print_id==0. && residence && abs(normal.y)<.6 && id==11. && abs(normal.z)+abs(normal.x)>.999){
		// Woven wallpaper, viewed at room distance. Ease out before aliasing.
		vec2 pattern=mod(floor(plane*16.),vec2(8.,12.));
		float flower=step(abs(pattern.x-4.)+abs(pattern.y-6.),1.1);
		col*=1.+(.036*step(pattern.x,1.)-.09*flower)*(1.-smoothstep(.22,1.54,lod));
	}
	vec3 q=p+normal*.158;
	float ao=1.-clamp(.246*(occ(q+u*.19)+occ(q-u*.19)+occ(q+v*.19)+occ(q-v*.19)),0.,.58);
	// Extra contact spread only at the foot of a fixture.
	if(id==6. && ao<.999)ao*=1.-.113*(occ(q+u*.315)+occ(q-u*.315)+occ(q+v*.315)+occ(q-v*.315));
	float grain=fract(dot(floor(p*16.),vec3(.319,.713,.434)));
	float rim=mix(.038,.24,step(.74,grain))*(id==4.?1.3:id==3.?.8:.53);
	if(bevel>.5 && finish_mode!=3){
		int family=id==3.||id==12.?0:id==4.||id==9.?1:id==2.||id==6.||id==8.||id==7.?2:id==1.?3:id==13.?4:id==15.?6:id==11.?7:id==16.?8:5;
		float gain=edge_gain[family];
		if(finish_mode<2)col+=(sqrt(col)+.095)*vec3(1.,.95,.85)*rim*(finish_mode==0?1.:.5);
		else {
			// Continuous sunward edge, attenuated on undersides and in joints.
			float facing=smoothstep(-.55,.8,dot(normal,vec3(-.36,.84,.39)));
			vec3 glint=family==1?vec3(.045,.052,.054):vec3(.004);
			// Small paired chips on exposed end grain, longer reflections on metal.
			vec3 grid3=floor(p*vec3(8.,9.,8.));
			float accent=step(.73,fract(dot(grid3,vec3(.219,.685,.348))));
			float exposed=smoothstep(.66,.98,ao)*(1.-smoothstep(.2,1.6,lod));
			float strength=family==1?.39:family==0?.29:family==5?.105:.045;
			vec3 tint=family==1?vec3(.92,.976,1.):family==0?vec3(1.,.89,.73):vec3(1.,.965,.91);
			col+=(col*tint+glint)*gain*(.17+.83*facing)*ao*(1.+strength*exposed*(accent-.23));
		}
	}
	if(id==7.){
		vec2 t=abs(fract((p.xz+vec2(.46,.17))/vec2(2.86,8.))-.5);
		col*=.89+.13*pat+.10*mix(grain,.5,smoothstep(.1,1.5,lod))-.13*(1.-smoothstep(.04,.16,abs(t.x-.31)))*smoothstep(17.,21.,p.z);
	}
	if(fuel_apron && id==8. && p.y<.08 && p.z>11.7 && p.z<22.3){
		float lane=abs(mod(p.x,6.6)-3.3);
		float tire=abs(lane-.88+.06*sin(p.z*1.43));
		col*=1.-.14*(1.-smoothstep(.04,.253,tire))*smoothstep(11.8,14.,p.z)*(1.-smoothstep(19.8,22.23,p.z))*(.5+pat);
	}
	if(tenant==4 && id==3. && spec.w<2. && abs(n.y)<.1 && COLOR.g>.58){
		float course=fract(p.y*4.);
		col*=1.-(.14+.09*(1.-course))*(1.-smoothstep(.04,.12+min(fwidth(p.y)*2.,.2),course));
	}
	if(tenant==5 && id==3. && COLOR.r>COLOR.g*2.8 && abs(n.y)<.1){
		float q=abs(n.z)>.65?p.x:p.z;
		float seam=fract(q*3.3);
		col*=1.-.34*(1.-smoothstep(.03,.18,seam))*(1.-smoothstep(.04,.2,fwidth(q)));
		col*=.84+.22*fract(sin(floor(q*3.3)*17.)*315.8);
	}
	if(farmstead && id==3. && COLOR.g>.54 && abs(n.y)<.1 && (abs(p.x)>5.48 || abs(p.z)>5.58)){
		float lip=fract(p.y*4.);
		col*=1.-.27*(1.-smoothstep(.02,.19,lip))*(1.-smoothstep(.04,.2,fwidth(p.y)));
	}
	if(tenant==6 && id==14. && abs(unit_pos.y)<.499){
		float grip=atan(unit_pos.z,unit_pos.x)*3.81972+abs(unit_pos.y)*1.2;
		col*=1.+.47*step(.62,fract(grip))*(1.-smoothstep(.1,.5,fwidth(grip)));
	}
	ALBEDO=col*ao;
	ROUGHNESS=id==4.?.46:.91;
	SPECULAR=id==4.?.34:.11;
	// Local irradiance on the building only. Exterior sky and exposure stay untouched.
	vec4 field=vec4(0.);
	if(use_zones || (use_spill && night>.0))field=texture(irradiance,industrial_height==24.?(p.xz+vec2(30.,20.))/vec2(60.,46.):(p.xz+vec2(24.,20.))/vec2(48.,46.));
	// Irradiance is a plan, not an infinite prism. Test physical inner envelope
	// before the filtered field so a roof or the outside face never inherits it.
	vec2 margin=envelope-abs(p.xz);
	float h=p.y-(industrial_height>0.?0.:(loft?3.2:0.));
	float ceiling=industrial_height>0.?industrial_height:tenant==5?9.:tenant==4?(p.x< -5.4?3.34:5.32):tenant>0?3.36:station_one && p.x<1.8?5.6:residence?3.01:(fuel_apron?3.29:4.6);
	bool interior=min(margin.x,margin.y)>0. && h<=ceiling && h>=-.05;
	if(farmstead && !loft && abs(p.x)<2.27 && p.z< -5.46 && p.z> -9.086 && h<2.92)interior=true;
	vec3 exterior_pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	// Local height selects the yard, world XZ keeps the print continuous
	// across rotated lots. Reject paint strips, trim and the shop floor.
	if(!IN_SHADOW_PASS && !interior && painted_ground>0. && p.y<.12 && p.y>-.18 && normal.y>.94 && (id==7. || id==8.) && print_id==0.){
		// Trade some of the original fine grain for larger colour groups.
		float fine=.5+pat;
		vec3 paving=col*mix(1.,1./fine,.71*painted_ground*paving_print);
		ALBEDO=ao*paving_pigment(paving,exterior_pos.xz,1.,false);
	}
	float inside=(use_zones && interior)?field.a:0.;
	AO=mix(1.,.13+.69*field.r,inside);
	AO_LIGHT_AFFECT=0.;
	float upward=clamp(normal.y*.45+.85,.45,1.27);
	vec3 lamp=mix(vec3(1.,.947,.82),vec3(1.,.71,.41),night);
	if(tenant==2)lamp=mix(vec3(.92,1.,.96),vec3(.71,.97,1.),night);
	if(tenant==3)lamp=mix(vec3(1.,.90,.96),vec3(.92,.54,1.),night);
	vec3 bounce=inside*field.r*(1.-night)*vec3(.21,.226,.245);
	if(power && circuit!=4){
		bool overhead=circuit==0 || circuit==1;
		bool yard=circuit==0 || circuit==3;
		bool source=circuit==0 || (id==11.?circuit==2:(interior?overhead:yard));
		if(source)bounce+=lamp*spec.z*(.53+night*1.82);
		if(overhead)bounce+=lamp*inside*field.g*upward*(residence?.118+.076*night:.208+night*.177);
		if(yard && use_spill && night>.0 && p.z>spill_start){
			float projection=field.b*night*(1.-smoothstep(1.1,3.8,p.y));
			if(cp16_fascia>0)projection=creek_fascia(p,normal,projection/night)*night;
			bounce+=(tenant==3?vec3(.68,.31,1.):tenant==2?vec3(.56,.89,.87):vec3(1.,.58,.24))*projection*(1.24+.65*max(0.,-normal.z));
		}
	}
	EMISSION=col*ao*bounce;
	// Daylight reflected from the apron onto dark wooden entrance panels.
	// Keep the gradient on the boards, clear of signs and white crossbars.
	if(cp16_entry_end.w>0. && !IN_SHADOW_PASS && id==3. && print_id==0. && n.z>.8 && spec.w<2.){
		float lip=p.z-cp16_entry_start.w;
		if(lip>.17 && lip<.7){
			float dark=1.-smoothstep(.07,.26,dot(col,vec3(.21,.72,.07)));
			float apron=smoothstep(.0,.37,p.y)*(1.-smoothstep(1.25,3.68,p.y));
			EMISSION+=vec3(.043,.037,.031)*dark*apron*ao*(1.-night)*cp16_entry_end.w;
		}
	}
	if(stone_sky>0. && !interior && p.y<.12 && normal.y>.5 && (id==7. || id==8.)){
		EMISSION+=reflected_paving(ALBEDO);
	}
	if(tenant==4){
		#include "res://scenes/dev/architecture/creek/parish_light.gdshaderinc"
	}else if(mercer && glass_gain>0. && night<1. && abs(p.x)<5.42 && abs(p.z)<6.97 && p.y<3.47){
		// Intersect the eastern roof pitch, excluding the intact sheets above both bents.
		vec3 sun=parish_sun;
		float t=(6.38-p.y-.447*p.x)/max(.01,sun.y+.447*sun.x);
		vec2 uv=p.xz+t*sun.xz;
		vec2 edge=min(uv-vec2(1.53,.06),vec2(5.51,5.46)-uv);
		float pool=smoothstep(-.13,.19,min(edge.x,edge.y))*smoothstep(.08,.32,sun.y);
		float gain=(.065+pool*max(0.,dot(n,sun)))*(1.-night)*glass_gain;
		EMISSION+=col*ao*gain*vec3(1.73,1.24,.74);
	}else if(tenant==5 && glass_gain>0. && night<1. && inside>.02 && p.y<4.7){
		vec3 sun=parish_sun;
		float k=(7.35-sign(sun.x)*p.x)/max(.14,abs(sun.x));
		vec2 hole=p.zy+k*sun.zy;
		float slot=abs(mod(hole.x,5.)-2.5);
		float bars=1.-smoothstep(.063,.18,abs(fract(slot/.337)-.5));
		float beam=(1.-smoothstep(1.19,1.36,slot))*smoothstep(1.42,1.63,hole.y)*(1.-smoothstep(3.5,3.78,hole.y))*(.31+.69*bars);
		float t=(10.-sign(sun.z)*p.z)/max(.15,abs(sun.z));
		vec2 door=p.xy+t*sun.xy;
		beam*=smoothstep(.08,.28,abs(sun.x))*(1.-smoothstep(9.8,10.,abs(hole.x)));
		beam+=smoothstep(.1,.34,abs(sun.z))*(1.-smoothstep(2.16,2.58,abs(door.x)))*(1.-smoothstep(3.7,4.3,door.y));
		EMISSION+=col*ao*beam*(1.-night)*max(0.,dot(sun,n))*vec3(2.65,1.72,.86)*glass_gain;
	}
	if(cp16_contact_area.z>0. && !IN_SHADOW_PASS && !interior && p.y<.079 && p.y>-.18 && normal.y>.94){
		// Extend the same contact field across flat shop walks and driveways.
		// Preserve baked joints where they are darker than the field.
		float ratio=min(1.,(1.-.50*creek_porch_contact(exterior_pos))/max(.42,ao));
		ALBEDO*=ratio;
		EMISSION*=ratio;
	}
	// Estimate the sunlit fraction as on the terrain. Preserve GGX, the
	// indoor light grid, lit fixtures and all additive light returns above.
	if(!IN_SHADOW_PASS && clouds_enabled && exterior_sun.w>0. && !interior && spec.z<=0.){
		vec3 axis=mat3(INV_VIEW_MATRIX)*NORMAL;
		float share=exterior_sun.w*smoothstep(.0,.56,dot(axis,exterior_sun.xyz));
		ALBEDO*=mix(1.,world_cloud_shade_at(exterior_pos,gaf_district_cloud_time),share);
	}
}
