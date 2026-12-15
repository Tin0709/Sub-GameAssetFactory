#[compute]
#version 450
// GAF_MIST_DEPTH_MAPPING
#ifndef GAF_RUNTIME_MIST_DEPTH
float gaf_mist_depth_at_slice(float index, float far_m, vec3 schedule) {
 return far_m * pow(index / 31.0, 2.0);
}
#endif
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform writeonly image3D volume;
layout(set=0,binding=1) uniform sampler2D noise_field;
layout(set=0,binding=3) uniform sampler3D light_field;
#ifdef GAF_SKY_AIR
layout(set=0,binding=5) uniform sampler3D sky_air_field;
#endif
#ifdef GAF_DIRECTIONAL_AIR
layout(set=0,binding=4) uniform sampler3D directional_field;
#endif
#ifdef GAF_EAST_DIRECTIONAL_AIR
layout(set=0,binding=6) uniform sampler3D east_directional_field;
#endif
layout(std140,set=0,binding=2) uniform Parameters{
 vec4 origin;    // World ray origin; near entry distance in w.
 vec4 origin_dx; // Horizontal origin delta; near extinction in w.
 vec4 origin_dy; // Vertical origin delta; near reference height in w.
 vec4 ray;       // World ray direction, near scatter gain
 vec4 ray_dx;    // Ray delta, near scatter world X
 vec4 ray_dy;    // Ray delta, near scatter world Z
 vec4 medium; // density, height falloff, base height, time
 vec4 scatter; // linear RGB, energy
 vec4 subject; // world XYZ, warm strength
 vec4 warm; // linear RGB, range
 vec4 integration; // start distance, far view-depth, noise strength, recovered radial warm source
 vec4 light_origin; // world lattice origin, enabled
 vec4 light_step; // world lattice spacing, occlusion floor
 vec4 light_size; // world lattice dimensions, near-layer fade start
 vec4 path_position_range;
 vec4 path_rgb_gain;
 vec4 path_scatter_axis_weight;
#ifdef GAF_DIRECTIONAL_AIR
 vec4 directional_rgb_gain;
 vec4 directional_slots;
 vec4 directional_origin_step;
 vec4 directional_tile; // tile XYZ, region strength or ambient-relative source limit
#ifdef GAF_DIRECTIONAL_REGION
 vec4 region_origin_offset; // region world origin XYZ, Z offset in atlas
 vec4 region_tile_columns; // tile dimensions XYZ, atlas columns
#endif
#ifdef GAF_EAST_DIRECTIONAL_AIR
 vec4 east_origin_step;
 vec4 east_tile_columns;
 vec4 east_gain;
#endif
#ifdef GAF_DIRECTIONAL_RESPONSE
 vec4 directional_response; // ambient-relative limit, blend, padding
#endif
#endif
 vec4 local_center_strength; // authored world XYZ and peak extinction per meter
 vec4 local_radii;
 vec4 local_scatter_multiplier;
 vec4 additional_center_strength;
 vec4 additional_radii;
 vec4 additional_scatter_multiplier;
 vec4 depth_scatter; // World metres along the ray: start, full effect, source gain, extinction gain (negative selects the bounded morning band).
 vec4 depth_scatter_color; // Linear change to ambient source RGB, entry balance in w.
 vec4 ground_haze_band; // view-depth start/end and lower/upper world Y
 vec4 ground_haze; // low ground source gain, rear chroma mix, focus depth, near-entry source gain
 vec4 rear_ambient_region; // world XZ centre, inner and outer radii squared
 vec4 rear_ambient_depth; // amount, player depth, relative ramp start and end
#ifdef GAF_SKY_AIR
 vec4 sky_air_source;
 vec4 sky_air_origin; // XYZ lattice origin, W blocked diffuse sky strength
 vec4 sky_air_spacing; // XYZ lattice spacing, W focus depth
#endif
 vec4 near_clearance; // Base-layer extinction reduction in x, depth schedule in yzw.
 vec4 overlap_center_strength;
 vec4 overlap_radii;
 vec4 overlap_scatter_multiplier;
#ifdef GAF_PATH_TERRAIN
 vec4 path_grid;
 uvec4 path_columns[36];
#endif
 vec4 lamp_grid; // world minimum XYZ, terrain shadow opacity
 uvec4 lamp_columns[36]; // 12 x 12 columns of 24 half-blocks, X fastest
} p;
const float FOREST_SCATTER_FULL_RADIUS_M = 6.0;
const float FOREST_SCATTER_END_RADIUS_M = 15.0;
float scatter_visibility(vec3 point){
 if(p.light_origin.w<.5)return 1.;
 vec3 cell=(point-p.light_origin.xyz)/p.light_step.xyz;
 if(any(lessThan(cell,vec3(0)))||any(greaterThan(cell,p.light_size.xyz-1.)))return 1.;
 float v=textureLod(light_field,(cell+.5)/p.light_size.xyz,0.).r;
 // Recovered finish core; producer here is our static world field, not the
 // original radial screen-space blur. Never modify optical extinction.
 return p.light_step.w+(1.-p.light_step.w)*v*v;
}
#ifdef GAF_SKY_AIR
vec4 sky_air(vec3 point, float view_depth) {
 if(p.sky_air_source.w<=0.&&p.sky_air_origin.w<=0.)return vec4(0.,0.,0.,1.);
 vec3 cell=(point-p.sky_air_origin.xyz)/p.sky_air_spacing.xyz;
 vec3 dims=vec3(textureSize(sky_air_field,0));
 if(any(lessThanEqual(cell,vec3(0.)))||any(greaterThanEqual(cell,dims-1.)))return vec4(0.,0.,0.,1.);
 float cover=textureLod(sky_air_field,(cell+.5)/dims,0.).r;
 float canopy_edge=smoothstep(.035,.14,cover)*(1.-smoothstep(.48,.75,cover));
 vec3 rim=min(cell,dims-1.-cell)*p.sky_air_spacing.xyz;
 float feather=smoothstep(0.,1.,min(rim.x,min(rim.y,rim.z)));
 float height=1.-smoothstep(p.origin_dy.w+2.,p.origin_dy.w+7.,point.y);
 float ambient_visibility=1.;
 if(p.sky_air_origin.w>0.){
  float front_weight=mix(.25,1.,smoothstep(0.,6.,view_depth-p.sky_air_spacing.w));
  ambient_visibility-=p.sky_air_origin.w*cover*feather*front_weight;
 }
 return vec4(p.sky_air_source.rgb*(p.sky_air_source.w*canopy_edge*feather*height),ambient_visibility);
}
#endif
// Independently authored radial source. Source proof establishes exponent2;
// using it in this original participating medium is a reconstruction.
float local_point_weight(vec3 offset,float radius,bool recovered){
 float remaining=recovered?max(0.,1.-dot(offset,offset)/(radius*radius)):max(0.,1.-length(offset)/radius);
 return remaining*remaining;
}
float terrain_visibility(vec3 pos,vec3 offset,float strength,bool path){
 // Restrict the blocker search to the common interior of adjacent snapped
 // grids. The falloff and ray direction still follow the continuous source.
 float reach=min(length(offset),5.4);
 vec3 step_world=offset*(reach*inversesqrt(max(dot(offset,offset),1e-8))/12.);
 float covered=0.;
 for(int i=0;i<12;i++){
  vec3 sample_pos=pos+(float(i)+.5)*step_world;
  ivec3 cell=clamp(ivec3(floor(sample_pos*vec3(1.,2.,1.))),ivec3(0),ivec3(11,23,11));
  int column=cell.z*12+cell.x;
#ifdef GAF_PATH_TERRAIN
  uint mask=path?p.path_columns[column>>2][column&3]:p.lamp_columns[column>>2][column&3];
#else
  uint mask=p.lamp_columns[column>>2][column&3];
#endif
  covered+=float((mask>>uint(cell.y))&1u);
 }
 return 1.-strength*smoothstep(.0,.48,covered*reach/12.);
}
float lantern_weight(vec3 point){
 vec3 source=p.subject.xyz+vec3(0.,1.4,0.);
 vec3 offset=point-source;
 float weight=p.subject.w*local_point_weight(offset,p.warm.w,p.integration.w>.5);
 if(weight<=0. || p.lamp_grid.w<=0.)return weight;
 return weight*terrain_visibility(source-p.lamp_grid.xyz,offset,p.lamp_grid.w,false);
}
vec3 path_light(vec3 point){
 if(p.path_rgb_gain.w<=0.)return vec3(0.);
 vec3 offset=point-p.path_position_range.xyz;
 float response=p.path_rgb_gain.w*local_point_weight(offset,p.path_position_range.w,true);
#ifdef GAF_PATH_TERRAIN
 if(response>0. && p.path_grid.w>0.)
  response*=terrain_visibility(p.path_position_range.xyz-p.path_grid.xyz,offset,p.path_grid.w,true);
#endif
 if(response>0. && p.path_scatter_axis_weight.w>0.){
  // Match the angular response of the existing surface light. The medium
  // still computes its own optical depth and has no separate point shadow map.
  float axis_response=dot(-offset,p.path_scatter_axis_weight.xyz)*inversesqrt(max(dot(offset,offset),1e-8));
  float angle=clamp((axis_response-0.0164524354)*1.016727686,0.,1.);
  response*=mix(1.,angle*angle,p.path_scatter_axis_weight.w);
 }
 return p.path_rgb_gain.rgb*response;
}
#ifdef GAF_DIRECTIONAL_AIR
float directional_visibility(sampler3D field, vec3 cell, int slot, int columns, vec2 tile, float z_offset){
 vec2 offset=vec2(slot%columns,slot/columns)*tile;
 vec3 dimensions=vec3(textureSize(field,0));
 return textureLod(field,(cell+vec3(offset,z_offset)+.5)/dimensions,0.).r;
}
float phased_directional_visibility(sampler3D field, vec3 cell, int columns, vec2 tile, float offset){
 int a=int(p.directional_slots.x), b=int(p.directional_slots.y);
 float weight=p.directional_slots.z;
 if(a==b||weight<=0.)return directional_visibility(field,cell,a,columns,tile,offset);
 if(weight>=1.)return directional_visibility(field,cell,b,columns,tile,offset);
 return mix(directional_visibility(field,cell,a,columns,tile,offset),
            directional_visibility(field,cell,b,columns,tile,offset),weight);
}
vec3 directional_air(vec3 point){
 if(p.directional_rgb_gain.w<=0.)return vec3(0.);
#ifdef GAF_EAST_DIRECTIONAL_AIR
 if(p.east_gain.x>0. && point.x>=p.east_origin_step.x){
  vec3 east_cell=(point-p.east_origin_step.xyz)/p.east_origin_step.w;
  vec3 east_tile=p.east_tile_columns.xyz;
  if(any(lessThan(east_cell,vec3(0)))||any(greaterThan(east_cell,east_tile-1.)))return vec3(0.);
  float lit=phased_directional_visibility(east_directional_field,east_cell,int(p.east_tile_columns.w),east_tile.xy,0.);
  return p.directional_rgb_gain.rgb*((p.directional_rgb_gain.w*p.east_gain.x)*lit);
 }
#endif
 vec3 cell=(point-p.directional_origin_step.xyz)/p.directional_origin_step.w;
 vec3 tile=p.directional_tile.xyz;
 int columns=int(p.directional_slots.w);
 float offset=0., gain=p.directional_rgb_gain.w;
#ifdef GAF_DIRECTIONAL_REGION
 if(cell.z<0. && p.directional_tile.w>0.){
  cell=(point-p.region_origin_offset.xyz)/p.directional_origin_step.w;
  tile=p.region_tile_columns.xyz;
  columns=int(p.region_tile_columns.w);
  offset=p.region_origin_offset.w;
  gain*=p.directional_tile.w;
 }
#endif
 if(any(lessThan(cell,vec3(0)))||any(greaterThan(cell,tile-1.)))return vec3(0.);
 float visibility=phased_directional_visibility(directional_field,cell,columns,tile.xy,offset);
 return p.directional_rgb_gain.rgb*(gain*visibility);
}
vec3 directional_incoming(vec3 point, vec3 existing_air){
 vec3 sunlight=directional_air(point);
#ifdef GAF_DIRECTIONAL_RESPONSE
 if(p.directional_response.y>0.){
  const vec3 luma=vec3(.2126,.7152,.0722);
  float limit=max(0.,dot(existing_air,luma))*p.directional_response.x;
  vec3 limited=sunlight*(limit/max(limit+dot(sunlight,luma),.00001));
  sunlight=mix(sunlight,limited,p.directional_response.y);
 }
#elif defined(GAF_DIRECTIONAL_AMBIENT_LIMIT)
 if(p.directional_tile.w>0.){
  const vec3 luma=vec3(.2126,.7152,.0722);
  float limit=max(0.,dot(existing_air,luma))*p.directional_tile.w;
  sunlight*=limit/max(limit+dot(sunlight,luma),.00001);
 }
#endif
 return sunlight;
}
#endif
float distant_optical_gain(float depth_m) {
 if (p.depth_scatter.w == 0.0) return 1.0;
 if (p.depth_scatter.w < 0.0) {
  float after_entry = depth_m - p.origin.w;
  float band = smoothstep(0.0, 6.0, after_entry) * (1.0 - smoothstep(8.0, 15.0, after_entry));
  return 1.0 - p.depth_scatter.w * band;
 }
 return 1.0 + p.depth_scatter.w * smoothstep(p.depth_scatter.x, p.depth_scatter.y, depth_m);
}
float near_optical(vec3 origin,vec3 ray,float ray_length,float start,float end){
 float strength=p.origin_dx.w;
 if(strength<=0.)return 0.;
 float entry=p.origin.w/ray_length;
 float exit=p.integration.x/ray_length;
 float a=max(start,entry);
 float b=min(end,exit);
 if(b<=a)return 0.;
 float h0=clamp(-(origin.y+ray.y*a-p.origin_dy.w)*p.medium.y,-16.,2.);
 float h1=clamp(-(origin.y+ray.y*b-p.origin_dy.w)*p.medium.y,-16.,2.);
 float height=abs(h1-h0)>.0001?(exp(h1)-exp(h0))/(h1-h0):exp(h0);
 float fraction=((a+b)*.5-entry)/max(exit-entry,.0001);
 // Preserve the entry fit and extend the middle of the layer before the far bank.
 float fade=1.-smoothstep(clamp(p.light_size.w,.4,.95),1.,fraction);
 return strength*height*fade*(b-a)*ray_length;
}
// The normalized ray intersects an ellipsoid with density 1 - dot(point, point).
vec4 local_intersection(vec3 origin,vec3 ray,vec4 center_strength,vec3 radii){
 if(center_strength.w<=0. || p.origin_dx.w<=0.)return vec4(0.);
 vec3 start=(origin-center_strength.xyz)/radii;
 vec3 direction=ray/radii;
 float curvature=dot(direction,direction);
 float midpoint=-dot(start,direction)/curvature;
 vec3 nearest=start+direction*midpoint;
 float ceiling=max(1.-dot(nearest,nearest),0.);
 return vec4(midpoint,curvature,ceiling,sqrt(ceiling/curvature));
}
vec3 ambient_depth_source(float depth_m, float view_depth, vec3 point){
 float amount=0.;
 if(p.depth_scatter.z>0.)amount=smoothstep(p.depth_scatter.x,p.depth_scatter.y,depth_m);
 vec3 source=p.scatter.rgb;
 source+=p.depth_scatter_color.rgb*amount;
 if (p.ground_haze.y > 0.0 && view_depth > p.ground_haze.z + 1.5) {
  float rear = smoothstep(1.5, 7.5, view_depth - p.ground_haze.z);
  const vec3 luma = vec3(.2126, .7152, .0722);
  vec3 tinted = source * vec3(1.24, 1.0, .59);
  tinted *= dot(source, luma) / max(dot(tinted, luma), .000001);
  source = mix(source, tinted, rear * p.ground_haze.y);
 }
 float low_air = 0.0;
 if (p.ground_haze.x > 0.0) {
  float behind = smoothstep(p.ground_haze_band.x, p.ground_haze_band.y, view_depth);
  float height = 1.0 - smoothstep(p.ground_haze_band.z, p.ground_haze_band.w, point.y);
  low_air = p.ground_haze.x * behind * height;
 }
 float entry_air = 0.0;
 if (p.ground_haze.w > 0.0) {
  float after_entry = depth_m - p.origin.w;
  float front = smoothstep(0.0, 1.5, after_entry);
  float back = 1.0 - smoothstep(6.0, 11.0, after_entry);
  float entry_balance = p.depth_scatter_color.w;
  if (entry_balance > 0.0) {
   // Bring some of the entry light farther into the medium. Extinction is evaluated separately.
   float rear = smoothstep(5.8, 8.25, after_entry) * (1.0 - smoothstep(9.25, 13.0, after_entry));
   front = mix(front * back, rear * 1.25, entry_balance);
   back = 1.0;
  }
  entry_air = p.ground_haze.w * front * back;
 }
 float ambient_scale = 1.;
 float rear_depth = view_depth - p.rear_ambient_depth.y;
 if (p.rear_ambient_depth.x > 0. && rear_depth > p.rear_ambient_depth.z) {
  vec2 delta = point.xz - p.rear_ambient_region.xy;
  float region = 1. - smoothstep(p.rear_ambient_region.z, p.rear_ambient_region.w, dot(delta,delta));
  float rear = smoothstep(p.rear_ambient_depth.z, p.rear_ambient_depth.w, rear_depth);
  ambient_scale -= p.rear_ambient_depth.x * region * rear;
 }
 return source*p.scatter.w*(1.+p.depth_scatter.z*amount+low_air+entry_air)*ambient_scale;
}
float local_optical(vec4 chord,float start,float end,float ray_length,float extinction){
 if(chord.z<=0.)return 0.;
 float a=max(start-chord.x,-chord.w);
 float b=min(end-chord.x,chord.w);
 float width=b-a;
 if(width<=0.)return 0.;
 float middle=(a+b)*.5;
 float density=chord.z-chord.y*(middle*middle+width*width/12.);
 return extinction*ray_length*width*max(density,0.);
}
void include_local_medium(float extra_tau,vec3 extra_light,inout float tau,inout vec3 light){
 if(extra_tau>0.){
  light=(light*tau+extra_light*extra_tau)/(tau+extra_tau);
  tau+=extra_tau;
 }
}
void main(){
 ivec3 size=imageSize(volume);ivec2 pixel=ivec2(gl_GlobalInvocationID.xy);
 if(any(greaterThanEqual(pixel,size.xy)))return;
 vec2 uv=(vec2(pixel)+0.5)/vec2(size.xy);
 vec3 origin=p.origin.xyz+p.origin_dx.xyz*uv.x+p.origin_dy.xyz*uv.y;
 vec3 ray=p.ray.xyz+p.ray_dx.xyz*uv.x+p.ray_dy.xyz*uv.y;
 float ray_length=length(ray);float near_z=p.integration.x/ray_length;
 float entry=p.origin.w/ray_length;
 vec4 local_chord=local_intersection(origin,ray,p.local_center_strength,p.local_radii.xyz);
 vec4 additional_chord=local_intersection(origin,ray,p.additional_center_strength,p.additional_radii.xyz);
 vec4 overlap_chord=local_intersection(origin,ray,p.overlap_center_strength,p.overlap_radii.xyz);
 bool local_in_far=local_chord.z>0. && local_chord.x+local_chord.w>near_z;
 bool additional_in_far=additional_chord.z>0. && additional_chord.x+additional_chord.w>near_z;
 vec3 local_light=p.scatter.rgb*p.scatter.w*p.local_scatter_multiplier.xyz;
 vec3 additional_light=p.scatter.rgb*p.scatter.w*p.additional_scatter_multiplier.xyz;
 vec3 overlap_light=p.scatter.rgb*p.scatter.w*p.overlap_scatter_multiplier.xyz;
 vec3 scattered=vec3(0.0);float optical=0.0;
 vec3 schedule=p.near_clearance.yzw;
 float previous=schedule.x*schedule.z;
 float near_base_optical=0.0;
 // Nothing contributes before the earliest possible medium interval.
 float empty_until=min(entry,near_z);
 if(local_chord.z>0.)empty_until=min(empty_until,local_chord.x-local_chord.w);
 if(additional_chord.z>0.)empty_until=min(empty_until,additional_chord.x-additional_chord.w);
 if(overlap_chord.z>0.)empty_until=min(empty_until,overlap_chord.x-overlap_chord.w);
 imageStore(volume,ivec3(pixel,0),vec4(0.0,0.0,0.0,1.0));
 for(int i=1;i<32;i++){
  float d=gaf_mist_depth_at_slice(float(i),p.integration.y,schedule);
  if(d<empty_until){
   imageStore(volume,ivec3(pixel,i),vec4(0.0,0.0,0.0,1.0));
   previous=d;
   continue;
  }
  float early=local_optical(local_chord,previous,min(d,entry),ray_length,p.local_center_strength.w);
  float additional_early=local_optical(additional_chord,previous,min(d,entry),ray_length,p.additional_center_strength.w);
  vec3 early_light=local_light;
  if(additional_early>0.){
   early_light=early>0.?(local_light*early+additional_light*additional_early)/(early+additional_early):additional_light;
   early+=additional_early;
  }
  if(overlap_chord.z>0.){
   float overlap_early=local_optical(overlap_chord,previous,min(d,entry),ray_length,p.overlap_center_strength.w);
   include_local_medium(overlap_early,overlap_light,early,early_light);
  }
  if(early>0.){
   scattered+=exp(-optical)*(1.-exp(-early))*early_light;
   optical+=early;
  }
  float nearby=near_optical(origin,ray,ray_length,previous,d);
  if(nearby>0.){
   float middle=(max(previous,entry)+min(d,near_z))*.5;
   nearby*=distant_optical_gain(middle*ray_length);
   if(p.near_clearance.x>0.0)near_base_optical+=nearby;
   vec3 point=origin+ray*middle;
   float warmth=lantern_weight(point);
   vec3 light=ambient_depth_source(middle*ray_length,middle,point);
#ifdef GAF_SKY_AIR
   vec4 canopy=sky_air(point,middle);
   light*=canopy.w;
#endif
   light+=p.warm.rgb*(warmth*.25);
   if(p.ray.w>0.0){
    vec2 delta=point.xz-vec2(p.ray_dx.w,p.ray_dy.w);
    float region=1.0-smoothstep(FOREST_SCATTER_FULL_RADIUS_M*FOREST_SCATTER_FULL_RADIUS_M,
      FOREST_SCATTER_END_RADIUS_M*FOREST_SCATTER_END_RADIUS_M,dot(delta,delta));
    light+=p.scatter.rgb*p.scatter.w*(p.ray.w*region);
   }
   light=light*scatter_visibility(point)+path_light(point);
#ifdef GAF_SKY_AIR
   light+=canopy.rgb;
#endif
#ifdef GAF_DIRECTIONAL_AIR
   light+=directional_incoming(point,light);
#endif
   float local_depth=local_optical(local_chord,max(previous,entry),min(d,near_z),ray_length,p.local_center_strength.w);
   include_local_medium(local_depth,local_light,nearby,light);
   float additional_depth=local_optical(additional_chord,max(previous,entry),min(d,near_z),ray_length,p.additional_center_strength.w);
   include_local_medium(additional_depth,additional_light,nearby,light);
   if(overlap_chord.z>0.){
    float overlap_depth=local_optical(overlap_chord,max(previous,entry),min(d,near_z),ray_length,p.overlap_center_strength.w);
    include_local_medium(overlap_depth,overlap_light,nearby,light);
   }
   scattered+=exp(-optical)*(1.0-exp(-nearby))*light;optical+=nearby;
  }
  float start=max(previous,near_z);
  if(d>start){
   vec3 a=origin+ray*start;vec3 b=origin+ray*d;vec3 point=(a+b)*0.5;
   float h0=clamp(-(a.y-p.medium.z)*p.medium.y,-16.0,2.0);
   float h1=clamp(-(b.y-p.medium.z)*p.medium.y,-16.0,2.0);
   float height=abs(h1-h0)>.0001?(exp(h1)-exp(h0))/(h1-h0):exp(h0);
   float n=textureLod(noise_field,(point.xz+vec2(p.medium.w*.045,-p.medium.w*.025))/256.0+.5,0.0).r;
   float bank=smoothstep(.30,.68,n);float variation=mix(1.0,bank*bank*1.8,p.integration.z);
   float tau=p.medium.x*height*variation*(d-start)*ray_length*distant_optical_gain((start+d)*.5*ray_length);
   float warmth=lantern_weight(point);
   float middle=(start+d)*.5;
   vec3 light=ambient_depth_source(middle*ray_length,middle,point);
#ifdef GAF_SKY_AIR
   vec4 canopy=sky_air(point,middle);
   light*=canopy.w;
#endif
   light+=p.warm.rgb*(warmth*.25);
   light=light*scatter_visibility(point)+path_light(point);
#ifdef GAF_SKY_AIR
   light+=canopy.rgb;
#endif
#ifdef GAF_DIRECTIONAL_AIR
   light+=directional_incoming(point,light);
#endif
   // A world-space pocket may cross the camera-relative start of the far bank.
   if(local_in_far){
    include_local_medium(local_optical(local_chord,start,d,ray_length,p.local_center_strength.w),local_light,tau,light);
   }
   if(additional_in_far){
    include_local_medium(local_optical(additional_chord,start,d,ray_length,p.additional_center_strength.w),additional_light,tau,light);
   }
   if(overlap_chord.z>0. && overlap_chord.x+overlap_chord.w>near_z){
    include_local_medium(local_optical(overlap_chord,start,d,ray_length,p.overlap_center_strength.w),overlap_light,tau,light);
   }
   scattered+=exp(-optical)*(1.0-exp(-tau))*light;optical+=tau;
  }
  float stored_optical=optical;
  if(near_base_optical>0.0){
   // Restore the existing rear layer gradually and keep the integrated light.
   float range_weight=1.0-smoothstep(3.0,9.0,(d-entry)*ray_length);
   stored_optical-=p.near_clearance.x*range_weight*near_base_optical;
  }
  imageStore(volume,ivec3(pixel,i),vec4(scattered,exp(-stored_optical)));previous=d;
 }
}
