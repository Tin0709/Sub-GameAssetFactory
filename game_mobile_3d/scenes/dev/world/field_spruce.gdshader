shader_type spatial;
render_mode world_vertex_coords,cull_disabled,specular_disabled;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
#define WALK_TREE
#include "walk_window.gdshaderinc"
#include "res://scenes/dev/world/cp16/crown_light.gdshaderinc"
uniform sampler2D atlas : source_color,filter_nearest_mipmap,repeat_disable;
#include "res://materials/world_map_clouds.gdshaderinc"
uniform float cloud_daylight=1.;
varying float cloud_visibility;
#define GAF_WORLD_FOLIAGE_LOBE_ONLY
#include "res://materials/world_map_foliage_light.gdshaderinc"
#include "res://scenes/dev/world/night_return.gdshaderinc"
uniform float low_return=0.;
uniform vec3 return_sky=vec3(0.);
uniform vec2 needles=vec2(0.);
uniform float shadow_gate=0.;
uniform float leaf_pass=.2652;
uniform float crown_depth=0.;
varying float shell;
varying vec3 raw_facing;
varying float through;
uniform vec3 walker;
uniform vec3 sky_gain=vec3(1.);
uniform float wind=1.;
instance uniform float core_ratio=0.;
uniform bool sunlit_needles=false;
uniform bool broadleaf=false;
uniform float oak_lift=0.;
uniform bool has_tips=false;
uniform sampler2D oak_tips : source_color,filter_nearest_mipmap,repeat_disable;
uniform bool follow;
uniform bool eye_level=false;
varying float height;
varying float family;
varying vec3 site;
varying vec2 crown_plane;
varying flat vec4 cp16_origin;
uniform bool soft_bole=true;

void vertex(){
 vec3 root=INSTANCE_CUSTOM.xyz;
 stand_opening=vec2(0.);
 if(follow && cp16_window==0 && !IN_SHADOW_PASS && crown_clearance>0.)
    stand_opening=crown_window_at(root,walker,.54*INSTANCE_CUSTOM.w,mat3(VIEW_MATRIX));
 height=clamp((VERTEX.y-root.y)/max(1.,INSTANCE_CUSTOM.w),0.,1.);
 family=fract(dot(root.xz,vec2(.1761,.5339)));
 if(oak_lift>0.){
     // Stretch the clear bole only. A walker should fit beneath a mature
     // crown even where the viewer's small trees carried leaves at knee level.
     float high=height+oak_lift*(1.-height)*smoothstep(.0,.081,height);
     VERTEX.y+=(high-height)*INSTANCE_CUSTOM.w;
 }
 if(core_ratio>0.){
     // Keep the central shaft near the 0.5 m collision footprint. Apply the
     // same mapping to every joined branch, tapering the correction to zero
     // at the outside of the crown. No modification to the source geometry.
     vec2 offset=VERTEX.xz-root.xz;
     float half_core=.5*core_ratio*INSTANCE_CUSTOM.w;
     float radius=INSTANCE_CUSTOM.w*(.0225+.0025*family);
     vec2 core=clamp(offset/half_core,vec2(-1.),vec2(1.));
     vec2 taper=1.-smoothstep(vec2(half_core),vec2(INSTANCE_CUSTOM.w*.185),abs(offset));
     VERTEX.xz+=core*(radius-half_core)*taper;
 }
 // Interpolate the open boundary across each voxel face. Scale by the
 // planted height, so a sapling keeps a readable dark centre.
 vec2 lateral=abs(VERTEX.xz-root.xz)/max(INSTANCE_CUSTOM.w,1.);
 float boundary=broadleaf?.29:mix(.185,.073,smoothstep(.44,.95,height));
 shell=smoothstep(.03,boundary,max(lateral.x,lateral.y));
 float phase=root.x*.45+root.z*.82;
 float sway=sin(2.2*TIME-phase+height*.25);
 VERTEX.xz+=vec2(.092,.04)*wind*sway*height*height;
 site=VERTEX;
 // Align overlapping leaf faces along light rays, anchored to this tree.
 crown_plane=vec2(0.);
 if(IN_SHADOW_PASS && shadow_gate>0.){
    vec3 pivot=root+vec3(0.,.7*INSTANCE_CUSTOM.w,0.);
    crown_plane=(mat3(VIEW_MATRIX)*(site-pivot)).xy*3.7+family*37.;
 }
 cp16_origin=INSTANCE_CUSTOM;
}
void fragment(){
 float cut_grain=-1.;
 vec4 surface=texture(atlas,UV);
 bool leaf=UV.x<.5;
 raw_facing=NORMAL;
 through=leaf?leaf_pass:0.;
 if(has_tips && leaf)surface=texture(oak_tips,UV*vec2(2.,1.));
 float gate=.353;
 if(oak_lift>0. && leaf){
    vec2 size=vec2(textureSize(oak_tips,0));
    float footprint=max(length(dFdx(UV)*vec2(2.,1.)*size),length(dFdy(UV)*vec2(2.,1.)*size));
    gate+=.182*smoothstep(.84,1.9,footprint);
 }
 if(IN_SHADOW_PASS && leaf && shadow_gate>0.){
    vec3 h=fract(floor(crown_plane).xyx*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    // Grow openings within each cell so clock changes do not switch whole cells.
    vec2 q=abs(fract(crown_plane)-.5);
    float rank=fract((h.x+h.y)*h.z);
    if(rank+.075*max(q.x,q.y)<shadow_gate)discard;
 }
 if(surface.a<gate)discard;
 if(IN_SHADOW_PASS && cp16_sun>0. && leaf && PROJECTION_MATRIX[3][3]>.5){
    if(cp16_light_gap(site,MODEL_MATRIX[3].xyz,mat3(VIEW_MATRIX)))discard;
 }
 if(!IN_SHADOW_PASS){
   if(skip_stand(FRAGCOORD.xy) || crown_hidden(site.y,site-walker,mat3(VIEW_MATRIX),.5*VIEWPORT_SIZE,.5*VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1].y)))discard;
   if(!follow){
       // A walker can approach the bark but never fly through it. Distance
       // to the eye stays fixed during a pan, unlike camera-space depth.
       bool flying=clear_lens && leaf && !eye_level;
       float cover=eye_level?(leaf?smoothstep(.84,1.68,length(VERTEX)):smoothstep(.085,.215,length(VERTEX))):
                             smoothstep(flying?2.11:.98,leaf?3.15:1.45,-VERTEX.z);
       if(cover<=0.)discard;
       if(cover<1.){
           float gate_lens=flying?leaf_screen(FRAGCOORD.xy):threshold(FRAGCOORD.xy);
           if(gate_lens>cover)discard;
       }
   }
   if(follow){
       // The top of the retained bark must not track each half-block step.
       // Fade from the tree's own root. Clear the far wall first so it
       // cannot read as a second stump through the front wall. Use the
       // same fade on both sides of the leaf/bark atlas seam.
       float dy=site.y-walker.y;
       float fade_weight=dy>.54?1.:0.;
       if(soft_bole){
           fade_weight=FRONT_FACING?smoothstep(.035,.76,site.y-cp16_origin.y)*smoothstep(-.45,.05,dy)
                            :smoothstep(-1.25,-.75,dy);
       }
       if(cp16_window>=28)fade_weight=site.y>cp16_origin.y+.43?1.:0.;
       if(fade_weight>0. && behind_crown(site,walker,mat3(VIEW_MATRIX),FRAGCOORD.xy,fade_weight,cp16_origin.xyz,cp16_origin.w,!leaf)){
           if(cp16_window>=28 && !leaf && FRONT_FACING){
               vec2 arm=abs(site.xz-cp16_origin.xz);
               cut_grain=cp16_end_grain(site,cp16_origin.xyz,INV_VIEW_MATRIX[2].xyz,.43,max(arm.x,arm.y));
           }
           if(cut_grain<0.)discard;
       }
   }
 }
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 float rise=smoothstep(.22,.89,height);
 if(leaf){
   vec3 cast=mix(vec3(.58,1.34,1.63),vec3(1.6,2.36,1.32),rise);
   vec3 sunward=mix(vec3(.82,.98,1.13),vec3(1.19,1.02,.83),family);
   float distance_mix=smoothstep(23.,76.,length(site.xz-CAMERA_POSITION_WORLD.xz));
   vec3 distant=mix(vec3(1.),vec3(1.16,1.24,1.19),distance_mix);
   ALBEDO=(surface.rgb+.007)*cast*sky_gain*sunward*(.88+.28*max(0.,n.y))*distant;
   if(broadleaf){
     vec3 tint=mix(vec3(.77,1.1,.69),vec3(1.65,1.57,.93),rise);
     if(!sunlit_needles)tint=vec3(1.);
     ALBEDO=(surface.rgb+.005)*tint*sky_gain*sunward;
     if(oak_lift>0.){
       float sky=smoothstep(.11,.93,height);
       vec3 green=mix(vec3(.36,.63,.84),vec3(1.55,1.51,.95),sky);
       float canopy=.93+.17*max(0.,n.y)+.084*abs(n.x);
       ALBEDO=(surface.rgb+.006)*green*sky_gain*sunward*canopy;
     }
   }else if(sunlit_needles){
     float sky=smoothstep(.28,1.,height);
     vec3 rim=mix(vec3(.83,1.12,1.28),vec3(1.76,1.41,1.09),sky);
     ALBEDO=ALBEDO*rim+sky_gain*vec3(.005,.014,.009)*(.42+.86*sky);
   }
   if(crown_depth>0.){
      // Branch sockets stay cool. Sunlit tips catch a warmer green.
      float fringe=clamp(.79*shell+.21*rise,0.,1.);
      vec3 edge=mix(vec3(.51,.63,.82),vec3(1.69,1.35,1.06),fringe);
      ALBEDO*=mix(vec3(1.),edge,crown_depth);
      through*=.38+.94*fringe;
   }
   if(needles.x>0.){
      // Blue-green foot of the crown, with warmer, less saturated shoots
      // in direct light. Keep the value texture of the original leaf.
      float value=dot(ALBEDO,vec3(.2126,.7152,.0722));
      float outer=clamp(.32*shell+.68*rise,0.,1.);
      vec3 tone=mix(vec3(.52,1.05,.91),vec3(.94,.91,.44),outer);
      ALBEDO=mix(ALBEDO,value*tone,needles.x);
      ALBEDO*=1.-needles.y*smoothstep(.14,.54,value);
   }
   if(sunlit_needles)n=FRONT_FACING?n:-n;
   NORMAL=normalize(mat3(VIEW_MATRIX)*(n+vec3(0.,sunlit_needles?.49:.32,0.)));
 }else{
   ALBEDO=surface.rgb*vec3(1.23,1.08,.94)*(.65+.72*smoothstep(0.,.22,height));
   if(sunlit_needles)ALBEDO*=mix(vec3(.55,.63,.78),vec3(.84,.84,.87),family);
   ALBEDO*=mix(vec3(1.),vec3(.63,.79,.96),crown_depth);
 }
 if(cut_grain>=0.){
    NORMAL=VIEW_MATRIX[1].xyz;
    ALBEDO=vec3(.36,.168,.065)*cut_grain;
 }
 // Match the daylight fade on the surrounding soil as the key switches to moonlight.
 cloud_visibility=1.;
 if(!IN_SHADOW_PASS && clouds_enabled && cloud_daylight>0.)
    cloud_visibility=mix(1.,world_cloud_shade(site),cloud_daylight);
 EMISSION=sky_return(ALBEDO);
 if(!leaf && low_return>0.){
    // The occluded foot remains seated in the earth. The broad exposed
    // lower trunk catches a dull yellow-green reflection from the clearing.
    float trunk=smoothstep(.01,.13,height)*(1.-smoothstep(.16,.52,height));
    EMISSION+=ALBEDO*vec3(.78,1.17,.92)*low_return*trunk;
 }
 ROUGHNESS=1.;
}

void light(){
 float direct=clamp(dot(NORMAL,LIGHT),0.,1.);
 vec3 weight=vec3(direct);
 if(LIGHT_IS_DIRECTIONAL && through>0.){
    weight+=world_foliage_lobe(raw_facing,LIGHT,VIEW,direct,through,1.);
 }
 if(LIGHT_IS_DIRECTIONAL){
    weight*=cloud_visibility;
    // Broad sky return in geometric shade, not a glow in passing clouds.
    float blocked=1.-smoothstep(.03,.87,ATTENUATION);
    DIFFUSE_LIGHT+=return_sky*blocked;
 }
 DIFFUSE_LIGHT+=weight*LIGHT_COLOR*(ATTENUATION/PI);
}
