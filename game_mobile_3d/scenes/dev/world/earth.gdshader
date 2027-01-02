shader_type spatial;
render_mode cull_disabled;
#include "res://scenes/dev/architecture/creek/lamplight.gdshaderinc"
#ifdef QUIET_SOIL
#ifdef SOIL_MIPS
uniform sampler2DArray soil_tiles : source_color, filter_nearest_mipmap, repeat_enable;
#else
uniform sampler2DArray soil_tiles : source_color, filter_nearest, repeat_enable;
#endif
uniform float soil_scale=1.;
uniform bool soil_alt=false;
uniform bool cp16_cropland=false;
uniform int cp16_bank_cast=0;
uniform vec4 cp16_bank_lamp=vec4(0.);
#endif
uniform sampler2D survey : filter_nearest, repeat_disable;
uniform sampler2D fleck : filter_nearest_mipmap, repeat_enable;
uniform sampler2D plot_contact : filter_linear, repeat_disable;
uniform vec4 domain;
#include "res://scenes/dev/world/night_return.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
#ifdef HOMESTEAD
#include "res://materials/world_map_player_contact.gdshaderinc"
uniform float casting_boots=0.;
// The soft cascade loses the short shadow before the ankle. Hold the
// planted end in place and widen the penumbra away from the sole.
float ankle_contact(vec3 point,vec3 sun,vec4 shoe){
    vec3 d=point-shoe.xyz;
    if(shoe.w<=0. || abs(d.y)>.38 || dot(d.xz,d.xz)>1.44)return 0.;
    vec2 stride=-sun.xz*min(1.05,.55/max(.28,sun.y));
    float along=clamp(dot(d.xz,stride)/max(.001,dot(stride,stride)),0.,1.);
    vec2 perp=d.xz-stride*along;
    float edge=.266+.16*along;
    float coverage=(1.-smoothstep(.009,edge*edge,dot(perp,perp)))*(1.-.64*along);
    return shoe.w*coverage*(1.-smoothstep(.07,.38,abs(d.y)));
}
#endif
uniform bool planted=true;
#ifdef ROOT_CHANNEL
uniform float lawn_roots : hint_range(0.,1.) = 1.;
uniform vec4 lawn_pairs[9];
uniform vec4 post_pairs[10];
#endif
uniform bool aged=false;
uniform bool banks=false;
uniform bool aggregate=false;
uniform bool yard_shading=true;
uniform float house_power=0.;
// Origin, first chart page, and meadow boundary behind Park Street.
uniform vec4 park_back=vec4(0.,0.,-1.,0.);
uniform bool sky_sheen=false;
uniform float floor_return=0.;
uniform float soil_bounce=0.;
uniform sampler2D bank_rise : filter_linear, repeat_disable;
uniform vec3 zenith:source_color;
uniform vec3 haze:source_color;
uniform vec3 sun_axis;
uniform float day;
uniform float low_sun;
varying vec3 p;
const vec3 pigments[20]=vec3[20](
 vec3(.51,.63,.24),vec3(.305,.457,.205),vec3(.63,.659,.297),vec3(.57,.52,.363),
 vec3(.145,.379,.397),vec3(.758,.68,.48),vec3(.688,.552,.271),vec3(.418,.519,.158),
 vec3(.706,.656,.313),vec3(.629,.474,.295),vec3(.473,.493,.245),vec3(.535,.50,.415),
 vec3(.397,.401,.394),vec3(.471,.55,.274),vec3(.553,.535,.502),vec3(.492,.47,.433),
 vec3(.426,.546,.248),vec3(.607,.514,.317),vec3(.52,.555,.271),vec3(.565,.622,.337));
float tex(vec2 q){return texture(fleck,q/128.).r-.5;}
#ifdef PRINTED_EARTH
// A deliberately cooler toe and a warm cut edge. The plate changes hue
// along with value, unlike the scalar grain used by the earlier material.
uniform sampler2DArray relief : filter_nearest_mipmap, repeat_enable;
uniform float plate_scale=.125;
#ifdef BRUSH
uniform bool filter_crest=false;
uniform sampler2D wash_plate : filter_linear_mipmap, repeat_enable;
float wash_ink(vec2 plane,float scale){
 return texture(wash_plate,plane*scale/128.).r-.5;
}
#endif
uniform float cut_print=0.;
uniform vec3 lawn;
uniform vec3 shade;
uniform vec3 seed_head;
uniform vec3 dry_turf=vec3(.78,.636,.248);
uniform vec3 loam;
uniform vec3 bedrock;
uniform float ink_strength=1.;
vec3 turf_color(int k){
 return k==1?shade:(k==2?seed_head:lawn);
}
#include "res://scenes/dev/world/meadow_ink.gdshaderinc"
#endif
#ifdef HOMESTEAD
uniform sampler2D thicket : filter_linear_mipmap,repeat_disable;
uniform float woodline=0.;
uniform float shelves=0.;
uniform float foot_tone=0.;
uniform float slate_run=0.;
// The old cut exposes a tilted bed, split by a small fault on the east
// bank. A continuous world datum carries across vertical and flat blocks.
vec3 slate_exposure(vec3 base,vec3 pos,float fine,float cap){
 vec3 q=pos-vec3(749.,0.,-284.);
 float extent=max(max(abs(q.x)*.96,abs(q.z)*1.06),dot(abs(q.xz),vec2(.69,.72)));
 float mask=(1.-smoothstep(85.,106.,extent))*slate_run;
 vec3 face=floor(q*8.)*.125;
 float shift=smoothstep(2.,5.,face.z-.28*face.x);
 float fracture=abs(face.z-.28*face.x-3.5);
 float grain=clamp((base.g-.235)*3.,-.31,.31)*fine;
 float level=face.y-.091*face.x+.063*face.z+3.35*shift+grain;
 // Pinch out a pale bed where the two fractures cross. Taller
 // benches keep the darker seam but lose the small bright one.
 float fold=abs(face.x*.064+face.z*.128-.8);
 float lobe=clamp(.37*fold-.24,.0,1.)*smoothstep(.72,4.8,fracture);
 float slip=clamp(abs(face.x*.042-face.z*.073)-.37,0.,1.);
 float vein=abs(level+1.45+.23*min(fold,4.));
 float seam=abs(level-6.5);
 float coal=1.-smoothstep(.62,1.13,abs(level-2.8));
 float warm=1.-smoothstep(1.,2.03,abs(level-12.2));
 vec3 tint=mix(vec3(.78,.91,.98),vec3(1.12,1.,.87),smoothstep(3.,15.,level));
 tint=mix(tint,vec3(.51,.61,.72),coal);
 tint=mix(tint,vec3(1.6,1.12,.69),warm*(.27+.46*slip));
 tint=mix(tint,vec3(1.67,1.32,.91),(.26+.74*lobe)*(1.-smoothstep(.06+.28*lobe,.29+.53*lobe,vein)));
 tint+=vec3(.32,.29,.21)*slip*(1.-smoothstep(.08,.34,seam));
 tint*=1.-.26*(1.-smoothstep(.21,.83,fracture));
 // A wet toe below a pale mark at the spring water level.
 float toe=face.y+1.5+grain*.72;
 tint*=mix(vec3(.44,.63,.62),vec3(1.),smoothstep(.39,.91,toe));
 tint+=vec3(.31,.26,.14)*(1.-smoothstep(.06,.265,abs(toe-.95)));
 return base*mix(vec3(1.),tint,mask*(1.-.4*cap));
}
varying float across_panel;
uniform float mantle=0.;
uniform float tuft_edge=0.;
uniform sampler2D sod_ink : filter_nearest,repeat_enable;
uniform bool hanging=false;
uniform sampler2DArray roots:filter_nearest,repeat_disable;
#include "res://materials/meadow_flower_print.gdshaderinc"
uniform float leaf_bed=0.;
// x = leaf block width in metres, y = contact strength. Both shapes
// receive soft sky occlusion even at night. Only the sun shifts the skirt.
uniform vec2 shrub_bed=vec2(0.);
float shrub_foot(vec2 pos, float shape, vec3 axis, float daylight){
    vec2 q=pos+axis.xz*(daylight*.29)*shrub_bed.x;
    // The five bottom blocks form a cross. The smaller assembly has
    // three solid feet (+X, centre, +Z) and only cards on its back.
    if(shape<.5)q=abs(q);
    else{
        if(shape>2.5)q=-q;
        if(mod(shape,2.)<.5)q=vec2(-q.y,q.x);
    }
    vec2 arm=vec2(max(q.x,q.y),min(q.x,q.y))/max(.001,shrub_bed.x);
    float d=max(abs(arm.x-.5)-1.,abs(arm.y)-.5);
    float pad=1.-smoothstep(-.17,.41,d);
    float skirt=1.-smoothstep(.39,1.74,length(q)/max(.001,shrub_bed.x));
    vec2 rim=abs(pos);
    return (.66*pad+.34*skirt)*(1.-smoothstep(1.22,1.5,max(rim.x,rim.y)));
}
uniform float grass_bed_shade=0.;
uniform vec3 grass_cast_offset=vec3(0.);
#include "res://materials/meadow_cover.gdshaderinc"
#include "res://scenes/dev/world/cp16/sward.gdshaderinc"
uniform sampler2D ground_motifs : filter_nearest_mipmap,repeat_enable;
#include "res://materials/meadow_paint.gdshaderinc"
#include "res://materials/meadow_bank.gdshaderinc"
#include "res://materials/field_paint.gdshaderinc"
#include "res://materials/shore_paint.gdshaderinc"
#define GAF_ROAD_PRINT
#include "res://materials/asphalt_paint.gdshaderinc"
#include "res://materials/ground_stone.gdshaderinc"
uniform float painted_ground=0.;
uniform float track_relief=0.;
#include "res://materials/trail_paint.gdshaderinc"
#ifdef PRINTED_LANES
#include "res://materials/ground_lane.gdshaderinc"
#endif
uniform float footpath=0.;
uniform float path_face=0.;
uniform vec4 jetty_axis=vec4(0.);
uniform vec4 jetty_rows=vec4(0.);
uniform vec2 jetty_width=vec2(0.);
uniform bool mirror_dock=false;
uniform vec3 mooring=vec3(0.);
// West Pond. Intersect reflected rays with the underside of the T and
// eight short uprights in dock space. Only the first few metres resolve.
float dock_return(vec2 rel,vec3 ray,float chop){
   vec2 axis=jetty_axis.zw;
   vec2 side=vec2(axis.y,-axis.x);
   vec2 at=vec2(dot(rel,side),dot(rel,axis));
   vec2 step_uv=vec2(dot(ray.xz,side),dot(ray.xz,axis));
   float rise=max(.105,ray.y);
   vec2 hit=at+step_uv*(.47/rise);
   float neck=max(abs(hit.x)-1.08,abs(hit.y-12.168)-2.376);
   float crossbar=max(abs(hit.x)-2.79,abs(hit.y-15.948)-1.404);
   float occlusion=.54*(1.-smoothstep(-.09,.11,min(neck,crossbar)+.08*chop));
   float inv=1./max(.012,dot(step_uv,step_uv));
   vec4 dz=jetty_rows-at.y;
   for(int j=0;j<2;j++){
      vec4 dx=(j==0?jetty_width.xxyy:-jetty_width.xxyy)-at.x;
      vec4 t=clamp((dx*step_uv.x+dz*step_uv.y)*inv,0.,.98/rise);
      vec4 gap=max(abs(dx-t*step_uv.x),abs(dz-t*step_uv.y));
      // Break up and fade the reflected tips before they hit the cap.
      gap+=.108*smoothstep(vec4(.36),vec4(1.),t*rise)+.032*chop;
      float near_post=min(min(gap.x,gap.y),min(gap.z,gap.w));
      occlusion=max(occlusion,1.-smoothstep(.049,.166,near_post));
   }
   return occlusion;
}
uniform bool rested_pasture=false;
uniform vec4 watering=vec4(0.);
uniform sampler2D depth_wash : filter_linear,repeat_disable;
#include "res://scenes/dev/world/cp16/quarry.gdshaderinc"
uniform sampler2D needle_map:filter_linear,repeat_disable;
uniform float duff=0.;
uniform float brook=0.;
uniform float breakwater=0.;
uniform float sky_block=0.;
uniform float water_clock=-1.;
uniform float ford_glaze=0.;
uniform vec4 boots=vec4(0.,-990.,0.,0.);
uniform bool wading=false;
uniform vec4 footfalls[3];
float step_ripple(vec4 step_at,vec3 point,vec2 drift,float jitter){
    if(abs(point.y-step_at.y)>.075 || step_at.w>=1.)return 0.;
    float t=max(step_at.w,0.);
    vec2 delta=point.xz-step_at.xz-drift*(.26*t);
    float d=length(delta)+jitter;
    float radius=.152+t*(1.35-.46*t);
    float crest=1.-smoothstep(.018,.063,abs(d-radius));
    float echo=1.-smoothstep(.021,.055,abs(d-radius+.165));
    return (crest+.41*echo*smoothstep(.24,.51,t))*(1.-t*t);
}
uniform bool lawn_edge=false;
uniform float seam_loam=-1.;
uniform float catchment=0.;
float root_distance(vec2 local,float byte_code){
 float q=byte_code-240.;
 vec2 origin=(vec2(mod(q,4.),floor(q*.25))+.5)*.25;
#ifdef ROOT_CHANNEL
 // place_roots floors each coordinate to quarters. Block-centred
 // trunks encode as (2,2), exactly on the low edge of that bin.
 if(q==10.)origin=vec2(.5);
#endif
 vec2 gap=abs(local-origin);
 float radius=mix(length(gap),max(gap.x,gap.y),.54);
#ifdef ROOT_CHANNEL
 // Only one neighbour is sampled. At a tie between two edges the
 // distance in x + z to either centred neighbour is exactly one.
 // Taper both sides of that seam without another survey fetch.
 if(q==10.)radius+=.31*smoothstep(.84,1.,gap.x+gap.y);
#endif
 return radius;
}
#endif
#ifdef HOMESTEAD
// Look across each shared edge independently. A change in flow or foam
// code inside the stream is never a dry boundary.
float shore_distance(vec2 cell,vec2 dir,float dist){
   if(dist>.31)return 1.;
   float id=round(textureLod(survey,(cell+dir-domain.xy)/domain.zw,0.).r*255.);
   return id==4. || id>=30. ? 1. : dist;
}
// Sample water on either side of a real drop. Reach 1 is the high
// lip, reach 2 the plunge pool. check_shore verifies all four sides.
int fall_band(vec2 cell,vec2 dir){
   vec2 other=round(textureLod(survey,(cell+dir-domain.xy)/domain.zw,0.).rg*255.);
   bool channel=other.x==4. || other.x>=30.;
   return channel ? int(other.y)>>6 : 0;
}
float lip_distance(vec2 cell,vec2 dir,float dist){
   return fall_band(cell,dir)==1 ? dist : 1.;
}
// A lower cell may face one fall and also touch the next at a corner.
// Reuse the four edge reads. Only probe a diagonal if its quarter-circle
// can extend the existing foam toward a neighbouring plunge cell.
#ifdef FOAM_MAP
float baked_plunge(int mask,vec2 uv){
   if(mask==0)return 1.;
   float d=min(min((mask&1)!=0?uv.x:1.,(mask&2)!=0?1.-uv.x:1.),
               min((mask&4)!=0?uv.y:1.,(mask&8)!=0?1.-uv.y:1.));
   if(mask>=16){
      float rr=d*d;
      for(int j=0;j<4;j++){
         vec2 delta=uv-vec2(float(j&1),float(j>>1));
         if((mask&(16<<j))!=0)rr=min(rr,dot(delta,delta));
      }
      d=sqrt(rr);
   }
   return d;
}
#else
float plunge_distance(vec2 cell,vec2 uv,int reach){
   ivec4 band=ivec4(fall_band(cell,vec2(-1.,0.)),fall_band(cell,vec2(1.,0.)),
                    fall_band(cell,vec2(0.,-1.)),fall_band(cell,vec2(0.,1.)));
   int opposite=reach==1?2:(reach==2?1:-1);
   float d=min(min(band.x==opposite?uv.x:1.,band.y==opposite?1.-uv.x:1.),
               min(band.z==opposite?uv.y:1.,band.w==opposite?1.-uv.y:1.));
   if(reach==1)return d;
   for(int j=0;j<4;j++){
      vec2 tip=vec2(float(j&1),float(j>>1));
      float r=length(tip-uv);
      if(r<min(d,.76) && (band[j&1]==2 || band[2+(j>>1)]==2)
         && fall_band(cell,tip*2.-1.)==1)d=r;
   }
   return d;
}
#endif
#endif

// Vertical faces can straddle an exact integer by a few ulps. Choose
// the same side as the survey before snapping to the pixel under the lip.
vec2 bank_texel(vec3 pos,vec3 surface_normal){
 return (floor((pos.xz-surface_normal.xz*.012)*16.)+.5)/16.;
}
#include "res://scenes/dev/world/county_paving.gdshaderinc"
#include "res://scenes/dev/world/creek_surface.gdshaderinc"
#include "res://scenes/dev/world/cp16/water_response.gdshaderinc"
#ifdef QUIET_SOIL
#include "res://scripts/landscape_light/ground_light.gdshaderinc"
#include "res://scripts/landscape_light/street_wear.gdshaderinc"
#include "res://scenes/dev/world/cp16/crop_print.gdshaderinc"
#include "res://scenes/dev/world/cp16/verge_study.gdshaderinc"
#ifdef REFINED_SOIL
#include "res://scenes/dev/world/cp16/bank_soil.gdshaderinc"
#include "res://scenes/dev/world/cp16/silt_bank.gdshaderinc"
#include "res://scenes/dev/world/cp16/field_border.gdshaderinc"
#include "res://scenes/dev/world/cp16/lawn.gdshaderinc"
#include "res://scenes/dev/world/cp16/contours.gdshaderinc"
#include "res://scenes/dev/world/cp16/slope.gdshaderinc"
#endif
#endif
#ifdef FORK_FIELD
bool inside_diamond(vec2 position){
#ifdef CREEK_YOUTH_FIELD
	return position.x > -273. && position.x < -197. && position.y < -79. && position.y > -135.;
#else
	return position.x < -110. && position.x > -209. && position.y < -67. && position.y > -144.;
#endif
}
#endif
void fragment(){
 vec3 n=normalize(cross(dFdx(p),dFdy(p)));
 vec3 eye=PROJECTION_MATRIX[3].w>.5?INV_VIEW_MATRIX[2].xyz:CAMERA_POSITION_WORLD-p;
 if(dot(n,eye)<0.)n=-n;
 NORMAL=mat3(VIEW_MATRIX)*n;
#ifdef SOD_FIT
 // The survey stores one integer mask per metre. Match fract(p.xz)
 // exactly, even on distant faces at a half-texel rounding boundary.
 vec2 chart_cell=floor(p.xz-n.xz*.012);
 vec4 stamped=texture(survey,(chart_cell-domain.xy+.5)/domain.zw);
#else
 vec4 stamped=texture(survey,(p.xz-domain.xy-n.xz*.012)/domain.zw);
#endif
#ifdef SOIL_CARD
 // Gallery only. Top plane at a multiple of 4 m, no survey relief or roots.
 stamped=vec4(0.,243./255.,0.,1.);
#endif
 vec3 loc=stamped.rgb;
 int stored=int(round(loc.r*255.));
#ifdef HOMESTEAD
 float rapids=float(max(0,stored-29));
 if(rapids>0.)stored=4;
 bool footstep=stored==28;
 float step_code=round(loc.g*255.);
 if(footstep){stored=9;loc.g=0.;}
#endif
 int k=stored>=20 ? 13 : clamp(stored,0,19);
#ifdef QUIET_SOIL
#ifdef REFINED_SOIL
 if(relief_active && relief_gain.z>0. && cp16_tread>0){
    n=cp16_track_normal(p,n,k);
    NORMAL=mat3(VIEW_MATRIX)*n;
 }
#endif
#endif
 vec2 plane=abs(n.y)>.52?p.xz:vec2(p.x+p.z,p.y);
#ifndef REFINED_SOIL
 vec4 marks16=texture(fleck,plane*.125)-.5;
 float grain=marks16.r;
 float footprint=length(fwidth(plane));
#ifdef HOMESTEAD
 float print_span=max(length(dFdx(plane)),length(dFdy(plane)));
#endif
 float detail=aggregate?1.-smoothstep(.064,.28,footprint):0.;
 float mottled=tex(plane*4.);
#ifdef BRUSH
 vec2 center=(floor(plane*16.)+.5)/16.;
 // The wide strokes wash across survey squares. Keep open water's
 // original eddies and the sharp stones below the riffles.
 float broad=k==4?tex(plane*.5):wash_ink(center+vec2(.42*mottled,.35*grain),.55);
#else
 float broad=tex(plane*.5);
#endif
 vec3 dye=pigments[k];
#ifdef PRINTED_EARTH
 // Keep the base face for paths, stairs, moss and all cliff walls.
 float top_sheet=(k<=2 || (k==13 && cut_print>0.)) && n.y>.52 ? float(textureSize(relief,0).z-1) : 0.;
 vec4 ink=texture(relief,vec3(plane*plate_scale,top_sheet))-vec4(.502);
 if(k<=2)dye=turf_color(k);
#endif
 float woodland=k==1?1.:0.;
#ifdef HOMESTEAD
 vec2 climate=vec2(0.);
 if(woodline>0. && k<=2){
    // Stagger moss and seed-head islands in world texels across cell edges.
    vec2 grid=bank_texel(p,n);
    vec2 drift=vec2(broad+mottled*.45,grain*.23+ink.a*.44);
    vec2 chart=(grid+drift*1.42-domain.xy)/domain.zw;
    if(woodline>2.5)chart=(grid+.5+drift*1.13-domain.xy)/domain.zw;
    vec3 belt=textureLod(thicket,chart,woodline>2.5?.78:woodline>1.5?1.06:.45).rgb;
    if(planted && sky_block>0.){
       AO=1.-belt.b*sky_block*day;
       AO_LIGHT_AFFECT=0.;
    }
    float chatter=woodline>1.5?.34*mottled+.21*ink.g+.19*broad:.08*ink.r;
    woodland=smoothstep(.085,.91,belt.r+chatter);
    if(woodline>2.5)woodland=smoothstep(.14,.81,belt.r+chatter*.79);
    if(catchment>0.){
        float moisture=clamp((belt.g-.502)*2.01,-1.,1.);
        climate=catchment*smoothstep(vec2(.035),vec2(.94),vec2(moisture,-moisture));
        belt.g=max(0.,moisture);
    }
    float dry=smoothstep(.08,.95,belt.g+.48*chatter);
    dye=mix(mix(lawn,seed_head,dry),shade,woodland);
 }
#endif
#else
 // The creek still uses its flow maps. Dry tiles skip the old washes.
 float footprint=length(fwidth(plane));
 float detail=aggregate?1.-smoothstep(.064,.28,footprint):0.;
 vec2 center=(floor(plane*16.)+.5)/16.;
 vec3 dye=pigments[k];
 vec2 water_dx=dFdx(plane);
 vec2 water_dy=dFdy(plane);
 vec4 marks16=vec4(0.);
 vec4 ink=vec4(0.);
 float grain=0.;
 float mottled=0.;
 float broad=0.;
 float patchwork=0.;
 float variation=0.;
 float woodland=k==1?1.:0.;
 if(k==4){
    marks16=textureGrad(fleck,plane*.125,water_dx*.125,water_dy*.125)-.5;
    ink=textureGrad(relief,vec3(plane*plate_scale,0.),water_dx*plate_scale,water_dy*plate_scale)-.502;
    grain=marks16.r;
    mottled=tex(plane*4.);
    broad=tex(plane*.5);
    patchwork=tex(plane*.097);
 }
#endif
 bool row_crop=k==6 || k==7;
 bool farmland=row_crop || k==8 || k>=16;
 bool bank=banks && (k<=2 || farmland);
 float field_return=0.;
 float ao=bank?1.:1.-loc.g*.23;
 float recess=0.;
 float lip=0.;
#ifdef SOD_TURN
 vec3 sod_normal=n;
#endif
#ifdef HOMESTEAD
 float bank_cover=0.;
 float bank_depth=-1.;
#endif
 float code=round(loc.g*255.);
 bool ledged=bank;
#ifdef HOMESTEAD
 if(footstep){ledged=true;code=step_code;}
 // Keep both wheel coordinates intact. Reuse the meadow edge calculation
 // only for contacts tagged on the height survey, never flat road tiles.
 float track_cut=0.;
#ifdef ROOT_CHANNEL
 if((k==9 || k==10) && loc.g>.001 && stamped.a>.08 && stamped.a<.4 && painted_ground*track_relief>0.){
    code=round(stamped.a*255.)-20.;
    ledged=true;
    track_cut=painted_ground*track_relief;
    if(abs(n.y)<.42)track_cut*=1.-smoothstep(.05,.62,footprint);
 }
#endif
 if(k==15 && shelves>0.){
    ledged=true;
    ao=1.-floor(code/81.)*.1;
    code=mod(code,81.);
 }
#endif
 if(ledged && code>0. && code<243. && abs(n.y)>.52){
    // Adjacent uphill faces absorb light, only the exposed shoulders catch it.
    // Encoded before cutting into cells, so neither effect sees a chunk edge.
    vec2 at=fract(p.xz);
    vec4 edge=vec4(at.x,1.-at.x,at.y,1.-at.y);
    vec4 mask=mod(floor(code/vec4(1.,3.,9.,27.)),3.);
    vec4 foot=edge+abs(mask-1.);
    vec4 rim=edge+abs(mask-2.);
    float fade=1.-smoothstep(.095,.53,length(fwidth(p.xz)));
    float occlusion=min(min(foot.x,foot.y),min(foot.z,foot.w));
    float outside=min(min(rim.x,rim.y),min(rim.z,rim.w));
    // Keep the contact footprint below half a metre. The colour breaks
    // follow the existing soil pixels instead of a straight screen line.
    recess=fade*(1.-smoothstep(.0,.432,occlusion+mottled*.14+grain*.068));
    lip=fade*(1.-smoothstep(.026,.19,outside+.044*grain));
    ao*=1.-.225*recess-.043*fade*(1.-smoothstep(.015,.094,occlusion));
#ifdef SOD_LIGHT
    if(bank && n.y>.98){
       lip*=4.8;
       ao*=1.-.12*recess;
    }
#endif
#ifdef SOD_TURN
    if(bank && n.y>.98){
       ao*=1.-.12*recess;
       // Only one edge of each opposing pair can reach a pixel on a
       // metre tile. Retain both axes at corners and leave flats alone.
       if(outside<.159 && fade>0.){
          vec2 slope=vec2(1.)-smoothstep(vec2(.02),vec2(.159),min(rim.xz,rim.yw));
#ifdef SOD_FIT
          vec2 turn=sign(at-.5)*slope*(.34*fade);
#else
          vec2 turn=sign(at-.5)*slope*(.48*fade);
#endif
          sod_normal=normalize(n+vec3(turn.x,0.,turn.y));
       }
    }
#endif
 }
#ifndef REFINED_SOIL

 if(abs(n.y)<.42){

   if(k!=15 && k!=4){
    float band=fract(p.y*2.+.002);
    dye=mix(vec3(.49,.334,.201),vec3(.64,.452,.285),.5+mottled);
    if(bank){
        // Wrapped half-metre height phase places turf only at the true
        // surface, even on multi-step cuts. Deeper bands expose subsoil.
        float phase=code>=243.?code-243.:floor(code/81.);
        float down=mod(phase*.5-p.y+.00002,code>=243.?4.:1.5);
        float layer=floor(down*16.)/16.;
        float edge=.213+.184*mottled+.089*grain;
        float tilt=1.-smoothstep(.028,.23,down);
        float stone=smoothstep(.42,1.08,down-.31*mottled);
        dye=mix(vec3(.57,.41,.25),vec3(.44,.38,.314),stone);
        dye*=.87+.18*mottled+.12*smoothstep(.09,.38,down);
        if(k==1)dye*=vec3(.87,.89,.78);
        if(layer<edge)dye=mix(dye,pigments[k]*(.8+.252*tilt),.93);
        else if(layer<edge+.07)dye*=.76;
#ifdef PRINTED_EARTH
        // Keep the sod at the top of the cut, with a ragged shadow beneath.
        float drop=floor(down*16.)*.0625;
        vec4 strands=vec4(0.);
        float streaks=0.;
#ifdef BRUSH
        float drape=.09375+floor((ink.a+.46)*4.)*.0625+.076*mottled;
#ifdef HOMESTEAD
        if(tuft_edge>0. && k<=2 && down<.52){
            // Sample on the horizontal lip. Every pixel beneath the same
            // column follows its root instead of painting loose green flecks.
            vec2 anchor=bank_texel(p,n);
            float soil=textureLod(wash_plate,(anchor+vec2(7.1,4.7))*.017,0.).r-.5;
            float mantle_depth=smoothstep(-.21,.24,soil);
            float mass=tuft_edge*mantle_depth*(1.-.54*woodland);
            float extra=mass*detail;
            if(hanging){
                streaks=smoothstep(-.18,.31,soil);
                vec2 course=abs(n.x)>.5?anchor.yx:anchor;
                // The perpendicular bank uses a different row of the same plate.
                float line=floor(course.y)+step(.5,abs(n.x))*13.;
                strands=textureLod(sod_ink,vec2((course.x+line*1.57)*.125,(line+.5)/32.),0.);
                float length_px=round(.51*(round(strands.r*8.)-3.)+3.33*mass+2.384);
                // Keep one profile through the mip transition. Soften its boundary
                // below two display pixels per blade rather than shortening it.
                drape=clamp(length_px,1.,7.)*.0625;
            }else drape=min(.5,drape+floor(5.5*extra)*.0625);
            tilt=max(tilt,.63*extra*(1.-smoothstep(drape-.08,drape,drop)));
        }
#endif
#else
        float drape=.156+floor((ink.a+.46)*4.)*.0625+.066*mottled;
#endif
        vec3 clay=paint_loam(loam,ink.g);
        dye=mix(clay,paint_shale(bedrock,ink.b),stone*.86);
        dye*=.81+.17*smoothstep(.16,.46,down);
        dye*=mix(vec3(1.),vec3(.82,.87,.79),woodland);
        float coverage=drop<drape?1.:0.;
        float contact=drop>=drape && drop<drape+.0625?1.:0.;
#ifdef HOMESTEAD
        if(strands.r>0.){
           float filter_width=smoothstep(.008,.076,footprint);
           float shade_depth=.001+filter_width*.149;
           coverage=1.-smoothstep(-shade_depth,shade_depth,down-drape);
           contact=(1.-smoothstep(.03125-shade_depth,.03125+shade_depth,abs(down-drape-.03125)))*(1.-.96*filter_width);
        }
#endif
        dye*=1.-.3*contact;
        if(coverage>0.){
           vec3 top_color=k<3?turf_color(k):pigments[k];
#ifdef HOMESTEAD
           if(woodline>0. && k<=2){
              top_color=mix(k==2?seed_head:lawn,shade,woodland);
              top_color=mix(top_color,dry_turf,climate.x*.71*(1.-woodland));
              top_color=mix(top_color,vec3(.235,.472,.255),climate.y*.78*(1.-woodland));
           }
#endif
           dye=mix(dye,paint_turf(top_color,ink.r,0.)*(.78+.25*tilt),coverage);
        }
#ifdef HOMESTEAD
        if(strands.r>0.){
           float line=(drop-drape)*16.;
           float strength=1.-smoothstep(.013,.072,footprint);
           float stroke=strands.g-.502;
           if(line<0.){
              float edge_ink=(.34+smoothstep(-4.,-1.,line)*.96)*(.29+.71*streaks);
              dye+=strength*(stroke*edge_ink*vec3(.254,.192,.015)+(strands.a-.5)*vec3(.11,.07,.025));
           }else{
              if(line<1.)dye*=1.+strength*.086;
              float pebble=marks16.g;
              dye+=strength*pebble*vec3(.41,.31,.24);
              if(line>=.9 && line<strands.b*3.16+.95 && strands.b>.0){
                 dye=mix(dye,vec3(.75,.569,.274)*(.867+stroke),strength*.62);
              }
           }
        }
#endif
#endif
#ifdef HOMESTEAD
        if(code>0. && abs(n.y)<.12){
            bank_cover=coverage;
            bank_depth=down;
        }
#endif
        float turn=.095+tilt*.59;
#ifdef HOMESTEAD
        if(mantle>0. && k<=2 && down<.55){
            // The orthographic eye is a unit direction. Project half a
            // metre of world up instead. Keep the fly camera's distance law.
            bool ortho=PROJECTION_MATRIX[3].w>.5;
            float far_cover;
            if(ortho){
                float step_height=meadow_step_height(PROJECTION_MATRIX,VIEW_MATRIX[1].xyz);
                far_cover=meadow_step_wrap(step_height,down)*meadow_bank*painted_ground;
            }else far_cover=smoothstep(19.,91.,length(eye));
            far_cover*=1.-woodland*.73;
            float growth=smoothstep(-.31,.46,broad+.29*ink.a+.46*mottled);
            float wrap=clamp(mantle*far_cover*(.72+.49*growth),0.,1.);
            vec3 straw=mix(lawn,seed_head,.58+.4*growth);
            straw=mix(straw,dry_turf,climate.x*.7);
            straw=mix(straw,vec3(.235,.472,.255),climate.y*.78);
            // Exposed clay stays darker than the overhanging tufts.
            dye=mix(dye,mix(straw,shade,woodland),wrap*(ortho?.62+.18*coverage:.861));
            turn+=wrap*(ortho?.64+.48*coverage:2.1);
        }
#endif
        NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(0.,turn,0.));
    }else if(k<=2 && band>.58+grain*.39)dye=pigments[k]*.9;
    if(k==3 || k==5)dye=pigments[k]*.84;
    ao=bank?.91:.76+.24*band;
   }else dye*=.86;
 }
 // Soft 8-20 metre colour families underneath the half-metre tufts.
#ifdef BRUSH
 float patchwork=k==4?tex(plane*.097):wash_ink(center+vec2(broad,mottled)*.71,.104);
#else
 float patchwork=tex(plane*.097);
#endif
 float variation=grain*.112+mottled*.132+broad*.115+patchwork*.135;
 if(k<=2 && abs(n.y)>.52){
    float damp=clamp(min(loc.b,.73)+(bank?recess*.27:loc.g*.4),0.,1.);
    dye=mix(dye,vec3(.37,.51,.22),damp*.46);
    float litter=smoothstep(.16,.4,mottled*.64+broad*.42+patchwork*.37);
    dye=mix(dye,vec3(.49,.347,.201),litter*.78*woodland);
    dye=mix(dye,vec3(.714,.703,.319),smoothstep(.11,.5,broad+patchwork*.53)*.34*(1.-woodland));
 }
#ifdef PRINTED_EARTH
 if(k<=2 && abs(n.y)>.52){
    float island=clamp(patchwork*.92+broad*.64+.29*mottled,-.59,.59);
#ifdef BRUSH
    // Favour moss or straw in pockets rather than hard metre-square changes.
    float light_patch=smoothstep(-.29,.41,island+.29*ink.a+.18*ink.r);
    dye=mix(dye,mix(lawn,seed_head,light_patch),.45*(1.-woodland));
    dye=mix(dye,loam,smoothstep(.08,.49,island+.42*ink.g)*.48*woodland);
#ifdef HOMESTEAD
    vec2 field=climate*(1.-woodland);
    dye=mix(dye,dry_turf,field.x*(.49+.32*light_patch));
    dye=mix(dye,vec3(.235,.472,.255),field.y*(.89-.32*light_patch));
#endif
    dye=paint_turf(dye,ink.r*(.59+.73*light_patch),island);
#else
    dye=paint_turf(dye,ink.r,island);
#endif
 }
 if(k<=2 || k==9 || k==10 || k==15){
    variation=grain*.027+mottled*.073+broad*.091+patchwork*.112;
 }
#endif
 if(k<=2 && loc.b>.738 && loc.b<.92){
    float deposit=(loc.b*255.-189.)/42.;
    float wash=smoothstep(.17,.92,deposit+grain*.28+mottled*.43+broad*.31);
    vec3 scree=mix(vec3(.411,.346,.265),vec3(.537,.505,.429),smoothstep(-.28,.38,grain*.48+mottled*.84));
    dye=mix(dye,scree,wash*(abs(n.y)>.52?.89:.65));
 }
#endif
#ifdef HOMESTEAD
 // Anchor the brush at the actual streamed fan centres. Reject a stale
 // modulo slot on fast travel, including still-unplanted distant pages.
 bool bush_soil=shrub_bed.y>0. && (k==16 || k==18 || k==19);
 bool bank_fan=(k==3 || k==5) && footprint<.10;
 if(leaf_bed>0. && (k<=2 || bush_soil || bank_fan) && n.y>.52 && footprint<.143){
    vec2 tile=floor(p.xz/50.);
    vec2 slot=mod(tile,7.);
    vec2 sub=mod(floor(p.xz),50.);
    vec4 stamp=round(textureLod(roots,vec3((sub+.5)/50.,dot(slot,vec2(1.,7.))),0.)*255.);
    float label=1.+dot(mod(floor(tile/7.),7.),vec2(1.,7.));
    if(bank_fan && stamp.y==192.+label){
        vec2 root=(vec2(mod(stamp.x,16.),floor(stamp.x/16.))+.5)/16.;
        float d=length(fract(p.xz)-root);
        float contact=(1.-smoothstep(.065,.30,d))*(1.-smoothstep(.045,.10,footprint));
        ao*=1.-.46*contact;
    }else if(shrub_bed.y>0. && stamp.y>=50. && stamp.y<=58. && mod(stamp.x,50.)==label){
        float cell=stamp.y-50.;
        vec2 at=fract(center)+vec2(mod(cell,3.),floor(cell/3.))-1.5;
        float weight=(1.-smoothstep(.045,.143,footprint))*(1.-smoothstep(34.,50.,length(CAMERA_POSITION_WORLD-p)));
        float shrub_ao=shrub_foot(at,floor(stamp.x/50.),sun_axis,day*ground_direction_weight)*weight*shrub_bed.y;
        ao*=1.-shrub_ao*.86;
        dye*=1.-shrub_ao*vec3(.12,.075,.018);
    }else if(k<=2 && mod(stamp.y,64.)==label){
        vec2 base=(vec2(mod(stamp.x,16.),floor(stamp.x/16.))+.5)/16.;
        vec2 pos=fract(center);
        float opening=meadow_opening*floor(stamp.y/64.)/3.;
        float radius=block_planting?1.:meadow_radius(opening);
        if(cp16_sward>0)radius*=cp16_grass_shape(wash_plate,floor(p.xz)).x;
        float d=length(pos-base)/radius+ink.r*.075;
        vec2 edge=min(pos,1.-pos);
        float weight=smoothstep(.0,.136,min(edge.x,edge.y))*(1.-smoothstep(.036,.143,footprint));
        if(block_planting)weight*=meadow_keep(opening,floor(p.xz));
        float soft=1.-smoothstep(.075,.493,d);
        weight*=1.-smoothstep(34.,55.,length(CAMERA_POSITION_WORLD-p));
        // At eye height the fan opens, exposing the pixel lawn beneath
        // the tips. Keep their footprint cool, fading out before midrange.
        if(PROJECTION_MATRIX[3][3]<.5){
            float close=1.-smoothstep(1.5,6.8,-VERTEX.z);
            float pool=(1.-smoothstep(.18,.645,d))*weight*close*leaf_bed;
            dye*=1.-vec3(.56,.41,.19)*pool;
        }
        // Reuse the streamed tuft footprint. Keep bare grass tiles, paths
        // and open patches outside the footprint at their original colour.
        // Keep the root stationary. Only shift the outer skirt, using
        // the original edge taper and excluding flower assemblies.
        if(block_planting && stamp.z==0. && grass_cast_offset.z>0.){
            vec2 shifted=pos-base+grass_cast_offset.xy;
            float skirt=1.-smoothstep(.008,.205,dot(shifted,shifted));
            soft=mix(soft,max(soft*.82,skirt),.78*grass_cast_offset.z);
        }
        float contact=leaf_bed*weight*soft;
        // An exclusive flower cell has no grass fan below its stems.
        if(block_planting && stamp.z>0.)contact*=1.-.48*flower_cast*day;
        dye*=vec3(1.)-vec3(.40,.29,.07)*(contact*grass_bed_shade);
        ao*=1.-contact;
        if(flower_contact>0. && stamp.z>0.){
           float bed=flower_bed(stamp.zw,pos,sun_axis,day*ground_direction_weight);
           ao*=1.-min(.76,flower_contact*weight*bed*(1.-contact));
        }
    }
 }
#ifdef ROOT_RING
 if(planted && k<=2 && n.y>.52 && detail>0. && stamped.a<.998){
#else
 if(planted && k<=2 && n.y>.52 && detail>0.){
#endif
    vec2 in_cell=fract(center);
#ifdef ROOT_CHANNEL
    float code_b=255.-round(stamped.a*255.);
#else
    float code_b=round(loc.b*255.);
#endif
    float root=code_b>=240.?root_distance(in_cell,code_b):2.;
    // Continue the contact onto the adjacent face. Only level edges can
    // share a root. Do not stamp a halo down the outside of a terrace.
    vec2 from_centre=in_cell-.5;
    bool near_x=abs(from_centre.x)>abs(from_centre.y);
    vec2 side=near_x?vec2(sign(from_centre.x),0.):vec2(0.,sign(from_centre.y));
    float digit=near_x?(side.x<0.?1.:3.):(side.y<0.?9.:27.);
    if(root>.4 && code<243. && mod(floor(code/digit),3.)==0.){
#ifdef ROOT_CHANNEL
       vec3 adjacent=round(textureLod(survey,(center+side-domain.xy)/domain.zw,0.).rga*255.);
       adjacent.b=255.-adjacent.b;
#else
       vec3 adjacent=round(textureLod(survey,(center+side-domain.xy)/domain.zw,0.).rgb*255.);
#endif
       if(adjacent.r<=2. && adjacent.b>=240.)root=min(root,root_distance(in_cell-side,adjacent.b));
    }
    if(root<.89){
       float stain=1.-smoothstep(.23,.76,root+ink.r*.48+mottled*.138);
       // Keep contact under the square trunk corners even on bright soil.
       float seam=1.-smoothstep(.24,.55,root+.065*ink.g);
       vec3 floor_tone=mix(vec3(.317,.369,.149),vec3(.428,.282,.157),stain);
       dye=mix(dye,paint_loam(floor_tone,ink.g),stain*detail*.87);
       ao*=1.-detail*(.43*seam+.11*stain);
    }
 }
#else
 if(planted && k<=2 && loc.b>.92){
    float soil=1.-smoothstep(.25,.67,length(fract(p.xz)-.5)+mottled*.21);
    dye=mix(dye,vec3(.386,.275,.179),soil*.97);
    ao*=1.-.44*soil;
 }
#endif
#ifndef REFINED_SOIL
 if(k==19){
    dye=mix(dye,vec3(.35,.446,.202),loc.b*.74);
    dye=mix(dye,vec3(.681,.595,.388),smoothstep(.07,.42,broad+mottled*.32)*.56);
 }
 if(k==3 || k==5 || k==11){
    dye=mix(dye,vec3(.36,.298,.212),smoothstep(.14,.55,loc.b)*.75);
    float speck=smoothstep(.22,.41,grain+.44*mottled);
    dye=mix(dye,vec3(.731,.696,.589),speck*(.53-.4*detail));
    if(aggregate){
        // Bare shoulder, dry bar and wet shale share the pixel scale of the
        // house trim. Matrix colour follows moisture instead of shadow.
        float shingle=.722;
        if(k!=11){
            // A sand bar can span several survey squares. Break the boundary
            // with the same broad shapes on both sides of a material change.
            float sand=smoothstep(-.27,.39,broad*.49+patchwork*.86+mottled*.38+(k==5?.066:-.047));
            float wet=smoothstep(.1,.47,loc.b+.078*mottled+.071*broad);
            shingle=.962-.505*sand;
            vec3 slip=mix(vec3(.419,.352,.284),vec3(.577,.474,.331),sand);
            vec3 upper=mix(vec3(.558,.482,.359),vec3(.762,.667,.462),sand);
            dye=mix(upper,slip,wet);
            if(abs(n.y)>.52)ao=mix(ao,1.,.55);
        }
        float bed=shingle*(.56+.44*smoothstep(-.3,.25,broad+patchwork*.4+.34*mottled));
        vec3 gravel=vec3(.63,.589,.513)+.54*marks16.g+marks16.a*vec3(.16,.069,-.042);
        dye=mix(dye,gravel,detail*bed*smoothstep(.005,.102,abs(marks16.g)+.31*abs(marks16.a)));
        variation*=1.-.51*detail;
#ifdef HOMESTEAD
        // Colour a complete stone as one unit. Use the directional edge
        // ink for its facets, and let the silt show between groups.
        vec3 silt=k==11?vec3(.543,.485,.403):mix(vec3(.671,.524,.347),vec3(.422,.327,.251),smoothstep(.03,.47,loc.b));
        silt=paint_loam(silt,ink.g*.56);
        float pocket=smoothstep(-.17,.32,patchwork+broad*.81+.35*ink.a);
        vec3 shell=mix(vec3(.413,.416,.436),vec3(.675,.584,.456),clamp(.54+marks16.a*2.+broad*.43,0.,1.));
        shell+=marks16.g*vec3(.53,.48,.375);
        float rock=detail*smoothstep(.014,.082,abs(marks16.g)+abs(marks16.a)*.58);
        dye=mix(silt,shell,rock*min(1.,.31+.66*bed+.21*pocket));
        if(k!=11 && catchment>0.){
            float tide=smoothstep(.145,.465,loc.b+ink.g*.16+.082*mottled);
            dye=mix(dye,dye*vec3(.71,.79,.95)+vec3(.005,.013,.032),tide*catchment);
        }
        if(k==11 && abs(n.y)>.52 && detail>.0){
           // Only sample the neighbour towards this pixel's closest verge.
           vec2 shift=center-floor(center)-.5;
           vec2 near_axis=abs(shift.x)>abs(shift.y)?vec2(sign(shift.x),0.):vec2(0.,sign(shift.y));
           float neighbour=round(textureLod(survey,(center+near_axis-domain.xy)/domain.zw,0.).r*255.);
           float scatter=abs(dot(shift,near_axis))+.43*ink.r+.39*mottled+.23*broad;
           if(neighbour<3.)dye=mix(dye,paint_turf(turf_color(int(neighbour)),ink.r,broad),smoothstep(.19,.53,scatter)*detail);
           if(neighbour==12.)dye=mix(dye,pigments[12],smoothstep(.37,.66,scatter)*detail);
        }
#endif
    }
 }
 float lane_growth=1.;
#ifdef HOMESTEAD
 vec2 wheel_normal=vec2(0.);
 float wheel_offset=0.;
 float wheel_distance=0.;
 float wheel_wear=0.;
#endif
 if(k==9 || k==10){
    float wear=clamp(.39+broad*.41+patchwork*.59,0.,1.);
    dye=mix(dye,vec3(.75,.616,.411),wear*.39);
    ao=1.-recess*.214;
#ifdef HOMESTEAD
    if(track_cut>0.){
        ao=mix(1.,ao,track_cut);
        lip*=track_cut;
    }
#endif
    if(loc.g>.001){
        float angle=(loc.g*255.-1.)*(TAU/254.)-PI;
        vec2 lateral=vec2(cos(angle),sin(angle));
        vec2 pix=(floor(fract(p.xz)*16.)+.5)/16.-.5;
        float axis=(loc.b*255.-128.)/32.+dot(pix,lateral);
        float d=abs(axis+patchwork*.16+broad*.073);
#ifdef HOMESTEAD
        wheel_normal=lateral;
        wheel_offset=axis;
        wheel_distance=abs(axis+.07*ink.g+.05*broad);
        float join_weight=track_blend*painted_ground*(1.-smoothstep(.09,.32,footprint));
        if(join_weight>0. && n.y>.52){
            vec2 distances=track_distances(survey,domain,center,axis,
                vec2(patchwork*.16+broad*.073,.07*ink.g+.05*broad));
            d=mix(d,distances.x,join_weight);
            wheel_distance=mix(wheel_distance,distances.y,join_weight);
        }
#endif
        float fade=1.-smoothstep(.05,.62,length(fwidth(p.xz)));
        float rut=abs(d-.845);
        float marks=1.-smoothstep(.14,.29,rut+mottled*.093);
        float turf=1.-smoothstep(.21,.54,d+grain*.079+mottled*.18);
        float stressed=smoothstep(-.12,.36,patchwork+broad*.52+mottled*.18);
        turf*=.46+stressed*.52;
        float verge=smoothstep(1.42,2.28,d+broad*.49+mottled*.34);
        vec3 base=mix(vec3(.532,.394,.249),vec3(.723,.546,.355),wear);
        float shoots=max(turf*.93,verge*.64);
#ifdef HOMESTEAD
        // The gravel circuit around the saw hall carries loaded rigs.
        // Keep the county wheel coordinate but grow the centre back
        // only after the mill closes. No second ground layer or sampler.
        if(k==9 && abs(p.x+666.)<29. && abs(p.z+5.5)<26.){
            float fines=smoothstep(-.25,.38,broad+.54*patchwork);
            base=mix(base,vec3(.54,.467,.365),.34+.31*fines);
            lane_growth=aged?.31+.32*fines:.035+.088*fines;
            shoots*=lane_growth;
            marks*=1.-smoothstep(1.29,1.94,d);
        }
#endif
        base=mix(base,vec3(.51,.518,.234),shoots);
        base=mix(base,vec3(.455,.308,.187),marks*(.29+.43*wear));
        float chips=smoothstep(.411,.56,grain+.36*mottled)*(1.-turf);
        base=mix(base,vec3(.79,.721,.54),chips*.31);
        base=mix(base,vec3(.447,.369,.232),smoothstep(.27,.49,-grain-.37*mottled)*.32);
        dye=mix(mix(dye,base,.35),base,fade);
#ifdef HOMESTEAD
        if(track_cut>0. && abs(n.y)<.42){
           // Interpolated from each panel's true edge endpoints. Orientation
           // flips when the higher tile is on the far side of the seam.
           float down=n.x+n.z>0.?1.-across_panel:across_panel;
           // Sample the high tile at full strength before blending the
           // finish, so changing the slider never moves the two tracks.
           float offset=abs(axis+dot(fract(bank_texel(p,n))-.5-pix,lateral)+.07*ink.g+.05*broad);
           float stripe=1.-smoothstep(.13,.47,offset+.22*ink.r+.13*mottled);
           float grass=max(stripe*(.52+stressed*.48),smoothstep(1.37,2.03,offset+.22*mottled));
           float crumb=clamp(.18+grass*.24+.31*ink.a+.16*mottled,.11,.56);
           float cap=1.-smoothstep(crumb-.07,crumb+.06,down);
           float toe=smoothstep(.52,1.,down+.11*mottled);
           float worn=1.-smoothstep(.12,.32,abs(offset-.845)+.05*mottled);
           vec3 track=mix(vec3(.548,.404,.279),vec3(.728,.563,.38),wear);
           vec3 tread=mix(track*(1.-.23*worn),mix(lawn,seed_head,.43),grass);
           vec3 soil=paint_loam(vec3(.516,.366,.244),ink.g);
           vec3 bank_color=mix(soil,tread,cap);
           dye=mix(dye,bank_color,track_cut);
           ao*=1.-track_cut*(.26*toe+.16*(1.-cap)*(1.-smoothstep(crumb,crumb+.21,down)));
           NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(0.,track_cut*(.08+(.42+.52*grass)*cap),0.));
        }
#endif
    }else{
        dye=mix(vec3(.48,.357,.211),vec3(.704,.542,.348),wear);
        dye=mix(dye,vec3(.75,.653,.481),smoothstep(.39,.57,grain+.34*mottled)*.41);
    }
 }

#ifdef PRINTED_EARTH
 if(k==9 || k==10){
    float clay_mix=abs(n.y)>.52?.29:.6;
#ifdef HOMESTEAD
    if(abs(n.y)<.42)clay_mix*=1.-track_cut;
#endif
    dye=paint_loam(mix(dye,loam,clay_mix),ink.g);
    if(abs(n.y)<.42)dye*=.88;
#ifdef HOMESTEAD
    if(footpath>0. && k==9 && loc.g<.001 && (footstep || abs(n.y)>.52)){
       vec2 street=bank_texel(p,n);
       vec4 coverage=mod(floor(round(loc.b*255.)/vec4(64.,16.,4.,1.)),4.)/3.;
       vec2 uv=fract(street);
       vec2 edge=mix(coverage.xy,coverage.zw,uv.y);
       float mass=mix(edge.x,edge.y,uv.x);
       float chatter=grain*.053+.13*mottled+.23*ink.g+.17*ink.r+.11*broad;
       float fringe=smoothstep(.11,.64,mass+detail*chatter);
       if(footpath<1.5)fringe=smoothstep(.24,.75,mass+detail*chatter*.77);
       if(footpath>1.5 && footpath<2.5)fringe=smoothstep(.048,.49,mass+detail*chatter*1.38);
       vec2 belt=textureLod(thicket,(street+.5-domain.xy)/domain.zw,.78).rg;
       float stand=smoothstep(.59,.91,belt.r+.085*broad);
       float straw=smoothstep(.54,.88,belt.g+.14*mottled);
       vec3 verge=mix(mix(lawn,seed_head,straw),shade,stand);
       vec3 moss=paint_turf(verge,ink.r*.85,broad*.55+patchwork*.46);
       if(abs(n.y)<.52){
           // Grass hangs off unwalked corners while the tread stays clay.
           float depth=mod(floor(step_code/81.)*.5-p.y+.00002,1.5);
           float level=floor(depth*16.)*.0625;
           float sod=.094+floor((ink.a+.46)*4.)*.0625+.076*mottled;
           float turn=1.-smoothstep(.024,.2,depth);
           dye=paint_loam(loam,ink.g)*(.77+.18*turn);
           if(path_face>0.){
              // Sun-bleached tread crumbles over the riser. Keep the
              // contact at its foot, with small inclusions revealed by wear.
              float tread=1.-step(.12+.1*mottled+.07*ink.a,level);
              float toe=smoothstep(.305,.50,depth+.052*mottled);
              vec3 clay=mix(loam,vec3(.665,.519,.327),.29+.69*tread);
              float chip=smoothstep(.084,.213,abs(marks16.g)+.23*ink.b);
              vec3 stone=vec3(.671,.557,.444)+marks16.g*.62;
              dye=mix(paint_loam(clay,ink.g),stone,chip*detail*.71);
              dye*=1.-toe*.19;
              turn=.31+.55*tread+.32*turn-.21*toe;
              if(path_face>1.5){
                 turn+=.38-.29*toe;
                 dye*=1.078;
              }
           }
           dye*=1.-.18*fringe*step(sod,level)*(1.-step(sod+.0625,level));
           fringe*=1.-step(sod,level);
           moss*=.79+.18*turn;
           NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(0.,.08+turn*.51,0.));
       }
       dye=mix(dye,moss,fringe*.958);
       woodland=stand*fringe;
    }else if(woodline>2.5 && loc.g<.001 && abs(n.y)>.52 && detail>0.){
       // Preserve the walked centre. Let leaf litter and moss interrupt
       // only the dusty outer pixels bordering undisturbed ground.
       vec2 uv=fract(center)-.5;
       vec2 dir=abs(uv.x)>abs(uv.y)?vec2(sign(uv.x),0.):vec2(0.,sign(uv.y));
       float edge=abs(dot(uv,dir))+.38*ink.g+.24*mottled+.17*broad;
       if(edge>.16){
          float neighbor=round(textureLod(survey,(center+dir-domain.xy)/domain.zw,0.).r*255.);
          if(neighbor<3.){
             vec3 moss=paint_turf(turf_color(int(neighbor)),ink.r,patchwork);
             dye=mix(dye,moss,smoothstep(.16,.61,edge)*detail*.94);
          }
       }
    }
    if(loc.g>.001 && abs(n.y)>.52){
       float distance_to_road=wheel_distance;
       float tread=1.-smoothstep(.095,.267,abs(distance_to_road-.845)+.051*mottled);
       float spine=1.-smoothstep(.075,.49,distance_to_road+.36*ink.r+.125*mottled);
       float definition=1.-smoothstep(.071,.48,length(fwidth(p.xz)));
       dye=mix(dye,vec3(.395,.259,.164)+.22*ink.g,tread*definition*.37);
       dye=mix(dye,paint_turf(vec3(.518,.525,.248),ink.r,broad),spine*.76*definition*lane_growth);
       wheel_wear=tread*definition;
       float margin=distance_to_road+ink.r*.9+ink.g*.52+mottled*.42;
       float border=smoothstep(1.42,2.22,margin)*lane_growth;
       if(border>.0){
          vec2 outside=center+sign(wheel_offset)*wheel_normal*1.36;
          float flora=round(textureLod(survey,(outside-domain.xy)/domain.zw,0.).r*255.);
          vec3 verge_tone=flora==1.?shade:(flora==13.||flora>=20.?pigments[13]:mix(lawn,seed_head,.33));
          dye=mix(dye,paint_turf(verge_tone,ink.r,patchwork),border*.93);
       }
    }
#endif
 }
#endif
 if(aggregate && (woodland>.03 || k==9 || k==10 || (k<3 && loc.b>.738))){
    float trail=k==9 || k==10 ? (loc.g>.001?.25:.78) : 1.;
    if(abs(n.y)<.52){
        // Fine sediment continues through a trail cut. Leaves sit flat.
        trail=.21;
        float silt_depth=.59;
#ifdef HOMESTEAD
        // Turf is already wrapped and scree already painted on the
        // riser. Let the woods tint the earth gradually, without a
        // brown cut at the first non-zero sample of woodland.
        if(k<=2 && seam_loam>=0.)silt_depth=seam_loam*smoothstep(.03,.96,woodland);
#endif
#ifdef HOMESTEAD
        silt_depth*=1.-track_cut;
#endif
        dye=mix(dye,vec3(.49,.347,.215),silt_depth);
    }
    float melt=smoothstep(-.36,.26,patchwork+broad*.74+.41*mottled);
    float bleached=smoothstep(-.19,.4,patchwork-broad*.63+.21*grain);
    if(abs(n.y)>.52 && (woodland>.03 || (k==9 && loc.g<.001))){
        float leaf=marks16.b;
        vec3 mulch=mix(vec3(.506,.305,.121),vec3(.836,.66,.255),bleached);
        float weight=detail*trail*(.57+.43*melt)*(k<=2?woodland:1.);
#ifdef HOMESTEAD
        if(duff>0. && detail>0.){
            vec2 grid_size=ceil(domain.zw*.125)*8.;
            float conifer=textureLod(needle_map,(center-domain.xy)/grid_size,0.).r;
            float pine=smoothstep(.04,.81,conifer+.15*broad);
            float scatter=smoothstep(-.39,.38,patchwork+.54*broad+.15*mottled);
            float needle=smoothstep(.421,.458,abs(leaf));
            float layer=mix(.98-.82*pine,.12+.86*pine,needle);
            float fall=weight*(.49+.57*scatter)*layer;
            vec3 cinnamon=mix(vec3(.433,.278,.106),vec3(.819,.539,.186),bleached);
            vec3 gold=mix(vec3(.561,.302,.107),vec3(.994,.758,.235),bleached);
            float pocket=smoothstep(-.16,.42,.85*broad+.57*ink.g-.26*patchwork);
            if(duff>2.5){
                // Honey-coloured rolled edges and brown cast undersides.
                float curl=smoothstep(.11,.34,leaf);
                gold=mix(vec3(.489,.255,.099),vec3(.916,.628,.218),.56*bleached+.44*curl);
                cinnamon=mix(vec3(.405,.248,.111),vec3(.815,.534,.156),.27+.73*bleached);
                float cluster=smoothstep(-.298,.269,broad-.72*patchwork+.21*mottled);
                fall*=mix(.76,1.03,cluster);
                dye=mix(dye,vec3(.415,.276,.139),pine*pocket*weight*.84);
            }else dye=mix(dye,vec3(.378,.276,.145),pine*pocket*weight*.59);
            dye=mix(dye,mix(gold,cinnamon,needle),fall*smoothstep(.047,.251,leaf));
            dye=mix(dye,vec3(.206,.143,.079),fall*smoothstep(.042,.29,-leaf)*.89);
        }else
#endif
        {
            dye=mix(dye,mulch,weight*smoothstep(.04,.318,leaf)*.91);
            dye=mix(dye,vec3(.235,.166,.087),weight*smoothstep(.027,.26,-leaf)*.79);
        }
    }
    if(k!=1 && (k>=3 || loc.b>.738))dye+=detail*marks16.g*(.13+.32*melt)*trail;
 }
 if(k==13){
    float verge=stored>=20?float(stored-20)/7.:loc.b;
    float warmth=smoothstep(.07,.51,broad+patchwork*.53);
    dye=mix(dye,mix(pigments[0],vec3(.714,.703,.319),warmth*.49),verge*.96);
#ifdef HOMESTEAD
    if(lawn_edge && verge>0.){
       // Let grass paint creep over the last cut swath. The packed
       // plot address still drives contact, independent of the lawn.
       float island=clamp(patchwork*.92+broad*.64+.29*mottled,-.59,.59);
       float sun=smoothstep(-.29,.41,island+.29*ink.a+.18*ink.r);
       vec3 outdoor=mix(lawn,seed_head,.6*sun);
       outdoor=paint_turf(outdoor,ink.r*(.59+.73*sun),island);
       float wear=smoothstep(.08,.95,verge+ink.a*.61+mottled*.32);
       dye=mix(pigments[13],outdoor,wear);
       variation=mix(variation,grain*.027+mottled*.073+broad*.091+patchwork*.112,wear);
    }
    if(cut_print>0. && n.y>.52){
       // Mown grass. Reuse the meadow print, in shorter strokes.
       // Retain the survey's yard contact, entrance walk and asphalt.
       vec2 pixel=bank_texel(p,n);
       float tuft=ink.r+.29*ink.a;
       float clover=smoothstep(.026,.189,tuft+mottled*.076);
       float base=clamp(.49+patchwork+.65*broad,.0,1.);
       vec3 sod=paint_turf(dye,tuft,base-.5);
       float dry=smoothstep(.43,.82,base+.047*mottled);
       sod+=clover*mix(vec3(.012,.019,.009),vec3(.058,.034,-.009),dry);
       if(cut_print>=2.){
          // Long, slightly overlapping mower passes with worn edges.
          float blade=fract(dot(pixel,vec2(.364,.119))+.06*mottled+.024*ink.g);
          float stripe=smoothstep(.01,.14,blade)*(1.-smoothstep(.4,.56,blade));
          float old=aged?.19:1.;
          sod*=1.+(stripe-.48)*.085*old*(1.-verge)*detail;
       }
       float strength=cut_print==1.?.63:(cut_print==2.?.93:1.35);
       if(cut_print>3.5 && textureSize(relief,0).z>1){
          float leaf=ink.b*detail;
          float growth=clamp(.76+.32*mottled+.62*patchwork,.29,1.);
          float cool=clamp(.52+.46*broad-.68*patchwork,.0,1.);
          sod=mix(sod,paint_turf(mix(dye,lawn,.27+.21*cool),tuft*.72,base*.56-.34),.61);
          sod+=growth*(max(leaf,0.)*vec3(.51,.41,.136)+min(leaf,0.)*vec3(.349,.342,.118));
          sod+=smoothstep(.404,.454,leaf)*vec3(.216,.112,.041);
          strength=cut_print>4.5?1.26:.91;
       }
       dye=mix(dye,sod,strength*(1.-.51*verge)*(.35+.65*detail));
    }
#endif
    if(stored>=20)ao=1.;
#else
#ifdef FORK_FIELD
 float cp16_field_rim=0.;
#endif
 if(k==13){
    ao=1.;
#endif
#ifdef FORK_FIELD
    // Fork Field, north-facing. Mark the ground itself so painted lines
    // never separate from the terrain when the level of detail changes.
    if(inside_diamond(p.xz)){
       #ifdef CREEK_YOUTH_FIELD
       vec2 field=vec2(abs(p.x+235.),-88.-p.z);
       float fence=40.;
#else
       vec2 field=vec2(abs(p.x+159.),-77.-p.z);
       float fence=60.96;
#endif
       float radius=length(field);
       float foul=(field.y-field.x)*.707107;
       float mowing=smoothstep(.38,.58,fract((field.y+field.x*.36)*.21));
       float track=min(fence-radius,foul);
       vec3 sod=mix(vec3(.389,.557,.207),vec3(.469,.606,.257),mowing*.77);
       dye=mix(dye,sod,smoothstep(-4.,-.68,track));
       float dirt=min(length(field)-2.52,length(field-vec2(0.,14.02))-2.);
       vec2 square=abs(vec2((field.x+field.y)*.707107,foul)-9.144);
       float path=max(square.x,square.y);
       dirt=min(dirt,max(path-10.52,8.12-path));
       dirt=min(dirt,max(radius-(fence+.02),max(fence-2.64-radius,-foul)));
       dirt=min(dirt,max(length(field-vec2(0.,14.02))-15.89,max(8.36-path,7.4-field.y)));
       float wear=1.-smoothstep(-.06,.19,dirt+grain*.23+mottled*.31+broad*.42);
       dye=mix(dye,vec3(.714,.442,.263),wear*(aged?.55:1.));
       float chalk=1.-smoothstep(.037,.096+fwidth(foul)*.33,abs(foul));
       chalk*=step(1.03,radius)*step(radius,fence+.04)*(1.-smoothstep(.11,.58,fwidth(foul)));
       dye=mix(dye,vec3(.953,.902,.739),chalk*(aged?.36:.95));
#ifdef REFINED_SOIL
       // The pitch bounding rectangle extends into ordinary lawns. Match
       // their material well outside the foul lines and base paths.
       if(cp16_border>0 && !IN_SHADOW_PASS)
          cp16_field_rim=(1.-smoothstep(-5.4,-2.8,track))*(1.-wear)*(1.-chalk);
#endif
    }
#endif
 }
#ifndef REFINED_SOIL
#ifdef HOMESTEAD
 // The mowing line softens into the woods. Sample only the adjoining
 // natural ground, keeping the curb, slab and painted edges untouched.
 if((k==1 || k==13) && abs(n.y)>.52 && detail>0.){
    vec2 at=fract(center)-.5;
    vec2 toward=abs(at.x)>abs(at.y)?vec2(sign(at.x),0.):vec2(0.,sign(at.y));
    float distance_to_edge=.5-abs(dot(at,toward));
    float feather=clamp(.36-distance_to_edge+.36*ink.r+.31*mottled+.19*broad,0.,.53);
    if(feather>.0){
       float other=round(textureLod(survey,(center+toward-domain.xy)/domain.zw,0.).r*255.);
       if((k==1 && (other==13. || other>=20.)) || (k==13 && other==1.)){
           vec3 under=k==1?pigments[13]:shade;
           dye=mix(dye,paint_turf(under,ink.r,patchwork),smoothstep(.012,.51,feather)*detail*.87);
       }
       if(other==9. || other==10.){
           dye=mix(dye,paint_loam(loam,ink.g),smoothstep(.172,.56,feather)*detail*.83);
       }
    }
 }
#endif
#endif
 float window_light=0.;
 if(stored>=20 && yard_shading){
    vec2 tile=round(loc.gb*255.)+fract(p.xz-n.xz*.012);
    vec2 lot=texture(plot_contact,tile/256.).rg;
    float contact=lot.r;
    window_light=lot.g*house_power*max(n.y,0.);
    ao=1.-contact*.61;
    float scuff=smoothstep(.045,.47,contact*(.76+mottled*.53+broad*.33));
    dye=mix(dye,vec3(.526,.412,.251),scuff*.52);
 }
#ifdef HOMESTEAD
 // Keep the actual meadow biome and root data. Only its narrow strip
 // behind the porches receives the border pixels from the lawn chart.
 if(park_back.z>=0. && p.z>=park_back.w && p.z<park_back.y+28.
    && p.x>=park_back.x && p.x<park_back.x+112. && (k==0 || k==2) && yard_shading){
    vec2 pos=p.xz-park_back.xy;
    float slot=park_back.z+floor(pos.x/28.);
    vec2 tile=vec2(mod(slot,8.),floor(slot/8.))*32.+2.+vec2(mod(pos.x,28.),pos.y);
    // The meadow shares the lawn contact page even when windows are off.
    vec2 border_lot=texture(plot_contact,tile/256.).rg;
    ao=min(ao,1.-border_lot.r*.61*max(n.y,0.));
    window_light=border_lot.g*house_power*max(n.y,0.);
 }
#endif
#ifdef ROOT_CHANNEL
 // Tags shared with the separate track receiver. Keep lawn tree pivots
 // (16..19 and 101..253) independent of the smaller utility posts.
 float post_tag=round(stamped.a*255.)-21.;
 bool post_cell=post_tag>=0. && post_tag<80. && (k<=2 || k==11 || k==13);
 if(!post_cell && k==13 && planted && n.y>.52 && stamped.a<.994 && detail>0.){
    float tag=round(stamped.a*255.);
    bool street=tag>=101.;
    float corner=tag-16.;
    vec2 stem=vec2(mod(corner,2.),floor(corner*.5));
    // Same snapped pivot on both sides of each lawn cell boundary.
    if(street)stem=(vec2(mod(tag-101.,12.),floor((tag-101.)/12.))-3.)*.2;
    vec2 gap=abs(fract(center)-stem);
    float run=mix(length(gap),max(gap.x,gap.y),.34);
    if(tag>=245.){
       vec4 pair=lawn_pairs[clamp(int(tag)-245,0,8)];
       vec4 d=abs(fract(center).xyxy-pair);
       vec2 radii=mix(vec2(length(d.xy),length(d.zw)),max(d.xz,d.yw),.34);
       run=min(radii.x,radii.y);
    }
    float scuff=1.-smoothstep(.35,.91,run+clamp(ink.r*.51+.235*mottled+.12*broad,-.131,.186));
    scuff*=1.-smoothstep(.86,.994,run);
    float joint=1.-smoothstep(.28,.585,run+ink.g*.112);
    vec3 mulch=paint_loam(mix(vec3(.42,.315,.173),vec3(.32,.373,.154),smoothstep(.41,.78,run)),ink.g);
    // Outside .8 m neighbouring cells may be untagged.
    float weight=street?lawn_roots*(1.-smoothstep(.62,.8,run)):1.;
    dye=mix(dye,mulch,scuff*.82*detail*weight);
    ao*=1.-(.48*joint+.14*scuff)*detail*weight;
 }
#endif
#ifndef REFINED_SOIL
 if(k==6 || k==7){
   float row=loc.b>.5?p.z:p.x;
   #ifdef HOMESTEAD
   if(n.y>.52){
      // The parting lies between the planted roots. Alternate seed rows
      // with exposed soil, and break the ridges into clumps of stubble.
      float row_px=loc.b>.5?center.y:center.x;
      float lane=fract(row_px)+ink.g*.22+ink.a*.17;
      float focus=1.-smoothstep(.057,.48,fwidth(row));
      float trough=1.-smoothstep(.02,.245,min(lane,1.-lane));
      float sprouts=smoothstep(.08,.35,ink.r+.24*patchwork+.25*mottled);
      vec3 soil=paint_loam(loam*vec3(.88,.86,.77),ink.g);
      vec3 stubble=k==6?vec3(.822,.656,.307):vec3(.554,.654,.253);
      vec3 face=mix(dye,stubble,sprouts*.73);
      float broken=smoothstep(-.28,.24,ink.r*.52+ink.g*.81+.41*broad+.44*mottled);
      face=mix(face,soil,.14+(.35-.21*broken)*trough+.19*broken);
      face+=ink.a*vec3(.29,.229,.071);
      variation=variation*.52+focus*(.062*(1.-smoothstep(.03,.19,abs(lane-.31)))-trough*.065);
      dye=mix(dye*.931,face,focus);
   }
#else
   variation+=.064*(step(.54,fract(row))*2.-1.)*(1.-smoothstep(.14,.48,fwidth(row)));
#endif
   if(aged)dye=mix(dye,pigments[2],.33);
 }
 if(k==8 || k>=16){
   float stripe=loc.b>.5?p.z:p.x;
   if(k==8){
      // Nine metre passes. Windrows at half-cell centres line up with
      // the thicker cuttings on Willow and the unbaled side of Price.
      float reach=abs(fract((stripe+4.)/9.)-.5)*9.;
      float footprint=fwidth(stripe);
      float pass=1.-smoothstep(1.87,2.63+footprint*.54,reach);
      variation+=(.071*pass-.036)*(1.-smoothstep(.96,4.3,footprint));
      float taper=1.-smoothstep(.25,1.12,footprint);
      if(p.x<0. || (p.x>=234. && p.x<400.)){
         float edge=reach+patchwork*.16+mottled*.31;
         variation+=taper*(.14*(1.-smoothstep(.23,.63,edge))-.084*(1.-smoothstep(.055,.23,abs(edge-.62))));
      }else{
         variation-=.046*(1.-smoothstep(.091,.28,abs(reach-1.09)))*taper;
      }
   }
   if(k==17)dye=mix(dye,vec3(.48,.521,.206),smoothstep(.05,.42,broad+mottled*.26));
   if(k==18 || k==16)dye=mix(dye,vec3(.731,.634,.31),smoothstep(.05,.48,broad+patchwork*.48)*.6);
 }
#ifdef HOMESTEAD
 if((k==8 || k>=16) && n.y>.52){
    float regrowth=smoothstep(-.33,.47,patchwork+broad*.69+.24*mottled+ink.r*.39);
    if(k==17){
       float old_row=abs(fract(center.x+.26*ink.g)-.5);
       float packed=smoothstep(.32,.49,old_row)*(1.-smoothstep(.06,.58,fwidth(p.x)));
       dye=mix(paint_loam(loam,ink.g),dye,.39+.56*regrowth-packed*.2);
    }
    if(k==8)dye=mix(dye,vec3(.798,.622,.259),regrowth*.41);
    float straw=clamp(.27+regrowth*.62+ink.a,0.,1.);
    dye=paint_turf(dye,ink.r*.69+ink.a*.26,patchwork*.64);
    dye+=max(ink.g,0.)*straw*vec3(.29,.247,.083);
    variation-=grain*.056+mottled*.056;
 }
#endif
 vec3 strata_mask=vec3(0.);
 if(k==15){
   float ledge=tex(abs(n.y)>.52 ? plane*vec2(2.,.5) : vec2((p.x+p.z)*.5,p.y*6.));
   variation+=ledge*.18;
   dye=mix(dye,vec3(.353,.404,.424),.31+patchwork*.31);
#ifdef PRINTED_EARTH
#ifdef BRUSH
   dye=paint_shale(bedrock,ink.b*.72);
#else
   dye=paint_shale(bedrock,ink.b);
#endif
   dye+=vec3(.085,.058,.025)*broad;
   variation-=ledge*.083;
#endif
   float dip=.052*p.x+.034*p.z+.32*sin(p.x*.21+p.z*.13);
   float bed=fract((p.y-dip+mottled*.16)/3.75);
   float chalk=smoothstep(.34,.44,bed)*(1.-smoothstep(.5,.63,bed));
   dye=mix(dye,vec3(.659,.562,.417),chalk*(.43+.45*broad));
   float seam=1.-smoothstep(.023,.074,abs(bed-.66));
   variation+=.086*smoothstep(.27,.4,ledge)-.19*seam;
   float lichen=mottled*.54+broad*.38+patchwork*.57+.11*max(n.y,0.);
   dye=mix(dye,vec3(.414,.489,.232),smoothstep(.105,.339,lichen)*.79);
#ifdef HOMESTEAD
   if(shelves>0.){
      // Drop from the surveyed surface, never from a repeating band.
      float drop=max(0.,(.5*(round(loc.b*255.)-128.)-p.y));
      float catch_light=(1.-smoothstep(.025,.16,drop))*step(abs(n.y),.42);
      float level=floor((p.y-dip+.12*ink.b+.14*mottled)*16.)/16.;
      float course=fract(level/3.75);
      vec2 tablet=shelves>2.5?vec2(.061,.092):vec2(.043,.072);
      vec4 chip=texture(relief,vec3(plane*tablet,0.))-.502;
      float vein=chip.b*.71+ink.b*.54+ink.a*.18;
      float band=smoothstep(.24,.33,course)-smoothstep(.48,.57,course);
      float split=1.-smoothstep(.012,.044,abs(course-.651)+ink.b*.04);
      float glint=smoothstep(.63,.67,course)-smoothstep(.69,.74,course);
      float pocket=smoothstep(.02,.28,patchwork*.41+broad*.63+chip.r*.46);
      vec3 slate=mix(vec3(.362,.391,.478),vec3(.552,.544,.537),.56+chip.b+pocket*.24);
      if(shelves<1.5)slate=mix(slate,vec3(.704,.542,.389),.32+.21*broad);
      vec3 sand=mix(vec3(.645,.503,.351),vec3(.674,.588,.482),step(1.5,shelves));
      if(shelves>2.5){
         // Iron staining fades away from the farm escarpment into the blue cut.
         float rust=smoothstep(-530.,-60.,p.z);
         slate+=vec3(.064,.028,-.016)*(.35+rust*.65+.33*pocket);
         sand=vec3(.698,.582,.422);
         vein=chip.b*.48+ink.b*.57+ink.a*.12;
      }
      dye=mix(slate,sand,band*(.45+.61*broad+.31*chip.b));
      dye=paint_shale(dye,vein);
      float wet=broad*.35+patchwork*.67+ink.r*.36+chip.r*.66+mottled*.18+.13*max(n.y,0.);
      float moss=smoothstep(.088,.234,wet+.07*split+.08*recess);
      vec3 olive=mix(vec3(.234,.343,.207),vec3(.589,.647,.249),.45+chip.r+ink.a);
      if(shelves>2.5){
         float patch=patchwork*.57+broad*.48+ink.r*.42+chip.r*.55;
         float spill=1.-smoothstep(.025,.54,drop-patch*.69);
         moss=smoothstep(.134,.274,patch+.141*spill+.085*recess+.05*split);
         olive=mix(vec3(.258,.367,.214),vec3(.612,.69,.253),.36+chip.r+ink.a+.24*spill);
      }
      dye=mix(dye,olive,moss*.88);
      strata_mask=vec3(moss,band*(.45+.61*broad+.31*chip.b),catch_light);
      variation=grain*.026+mottled*.043+broad*.105+patchwork*.118+ledge*.042;
      // Each wall is one quad. tiles.py emits the positive side's two
      // vertices first, then the negative side. Use the surveyed top to
      // recover distance to the real support, including tall scarps.
      if(foot_tone>0. && abs(n.y)<.12){
          float t=(n.x+n.z)>0.?1.-across_panel:across_panel;
          float above=drop*(1.-t)/max(.001,t);
          float line=1.-smoothstep(.02,.49,above);
          float skirt=1.-smoothstep(.0,.117,above);
          float patch=clamp(1.+chip.a*.33+ink.b*.24,.8,1.2);
          ao*=1.-foot_tone*(.84*line+.16*skirt)*patch*smoothstep(.035,.12,drop);
      }
      variation+=.078*glint-.215*split+.11*catch_light;
      NORMAL=mat3(VIEW_MATRIX)*normalize(n+vec3(0.,.38*catch_light,0.));
   }
#endif
 }
 if(k==1 && grain>.37 && mottled>.09)dye=mix(dye,vec3(.58,.395,.165),.65);
#endif
#ifdef HOMESTEAD
#ifdef PRINTED_LANES
 // A lane chart covers one site. Only its painted pixels need the
 // original page address for the edge, or every lawn repeats at 8 m.
 vec2 lane=vec2(0.);
 if(k==13 && n.y>.52 && lane_uv.z>0.)lane=lane_at(center);
 bool lane_receiver=lane.r>0.;
#else
 bool lane_receiver=false;
#endif
#ifndef REFINED_SOIL
 bool farm=field_print>0. && farmland;
 if((painted_ground>0. || lane_receiver) && (farm || k<=3 || k==5 || (k>=9 && k<=11) || k==13 || k==15)){
    vec4 print_ink;
    if(n.y>.52 && (k<=2 || k==13 || ((k==9 || k==10) && trail_print>0.))){
       // Neighbouring pixels can take different branches on a lane shoulder.
       float lod=log2(max(1.,print_span*16.));
       if(lane_receiver)print_ink=textureLod(ground_motifs,plane*.125,lod);
       else print_ink=turf_ink(ground_motifs,plane,lod);
    }else{
       print_ink=texture(ground_motifs,plane*.125);
    }
    vec3 pigment=print_ink.rba-vec3(.502);
    float amount=painted_ground*(1.-smoothstep(.085,.32,footprint));
    if(farm){
       amount*=field_print;
       field_return=amount;
    }
    if(farm || k<=2 || k==13){
       if(farm && n.y>.52){
          float dry=k==8 || k==6 ? 1. : k==7 ? .28 : clamp(.38+patchwork+.46*broad,0.,1.);
          float growth=clamp(patchwork+.69*broad+.24*mottled,-.65,.65);
          float worn=k==17?.84:k==19?.69:row_crop?.53:k==8?.27:.43;
          vec3 worked=harvest_paint(dye,print_ink,dry,growth,row_crop?1.:0.,worn);
          // The surveyed headland is unplanted. Borrow short strokes from
          // the nearest planted strip, without spilling onto roads or water.
          if(k==19 && footprint<.15){
             vec2 edge=fract(center)-.5;
             vec2 probe=center+sign(edge)*(.37+.41*pigment.x+.23*ink.g);
             int near_kind=int(round(textureLod(survey,(probe-domain.xy)/domain.zw,0.).r*255.));
             if(near_kind>=6 && near_kind<=8){
                float edge_wear=smoothstep(.12,.51,max(abs(edge.x),abs(edge.y))+.36*pigment.x+.15*ink.g);
                worked=mix(worked,pigments[near_kind],edge_wear*.78*(1.-smoothstep(.069,.15,footprint)));
             }
          }
          dye=mix(dye,worked,amount);
          // Keep the hand-set furrow ridges and nine-metre hay passes.
          variation*=1.-((k==8 || row_crop)?.17:.46)*amount;
       }else if(n.y>.52){
          // Warmer hay and cooler undergrowth share the same stepped marks.
          float dry=clamp(.5+patchwork+.38*broad+climate.x-climate.y,0.,1.);
          vec3 grass_stamp=print_ink.rgb;
          float wear=meadow_wear(grass_stamp,smoothstep(-.27,.37,.13+patchwork-.39*broad));
          if(k==13)wear*=.18;
          vec3 sod=meadow_paint(dye,grass_stamp,dry,woodland,wear,k==13?.47:.86);
          dye=mix(dye,sod,amount);
       }else{
          dye+=amount*(pigment.x*vec3(.131,.097,.052)+pigment.z*vec3(.19,.163,.094));
          if(bank_depth>=0. && meadow_bank*amount>0.){
             float t=n.x+n.z>0.?1.-across_panel:across_panel;
             ao*=meadow_bank_finish(dye,bank_texel(p,n),pigment,bank_cover,
                    bank_depth,t,footprint,woodland,amount*meadow_bank);
          }
       }
    }else{
       // The same chips read as gravel in paths and facets in bedrock.
       bool stone=k==15;
       vec3 chip=stone?vec3(.186,.198,.223):vec3(.23,.212,.17);
       float grass=smoothstep(.005,.095,dye.g-dye.r);
       vec3 base=stone?vec3(.486,.516,.546):vec3(.617,.501,.406);
       dye=mix(dye,base,amount*(1.-grass)*(stone?.21:.28));
       dye+=amount*(pigment.x*vec3(.16,.147,.128)+pigment.z*chip);
       if((k==3 || k==5) && shore_print>0.){
          float wet=smoothstep(.06,.49,loc.b+.08*broad+.074*ink.g);
          float sand=smoothstep(-.29,.41,patchwork*.81+broad*.52+pigment.x*.22+(k==5?.08:-.07));
          dye=mix(dye,paint_shingle(pigment,wet,sand,broad),amount*shore_print*.68);
       }
       if((k==9 || k==10) && n.y>.52 && trail_print>0.){
          vec3 soil=trail_paint(dye,print_ink,broad,patchwork,wheel_wear);
          dye=mix(dye,soil,amount*trail_print);
       }
       if(stone && stone_print>0. && shelves>0.){
          vec3 print_face=paint_rock_face(dye,pigment,print_ink.g,strata_mask.r,strata_mask.g,
                    broad,max(lip,strata_mask.b),recess);
          dye=mix(dye,print_face,stone_print*amount);
       }
    }
    if(!farm)variation*=1.-.68*amount;
#ifdef PRINTED_LANES
    if(lane_receiver)paint_lane(lane,print_ink,grain,patchwork,amount,dye,variation);
#endif
 }
#endif
#endif
#ifdef QUIET_SOIL
 vec2 quiet_lines=vec2(0.);
#endif
 if(k==12){
    vec4 chip=vec4(0.);
#ifdef HOMESTEAD
    chip=ink;
#endif
    county_surface(p,n.y,grain,broad,mottled,patchwork,detail,marks16,chip,dye,variation
#ifdef QUIET_SOIL
       ,quiet_lines
#endif
    );
 }
 if(k==4){
   // Flow follows the spline. Crossfade two short translations so that
   // adjoining bends never pull apart, even after hours of playback.
   int flow_code=int(round(loc.g*255.));
   int reach=flow_code>>6;
   float bearing=(float(flow_code&63)-1.)*(6.2831853/62.)-3.141593;
   bool still=loc.g<.002;
   vec2 drift=still?vec2(.11,.05):vec2(cos(bearing),sin(bearing))*.89;
   float rest_mix=0.;
#ifdef BRUSH
   if(cp16_water && cp16_current && cp16_stream_count.x>0 && !still && reach==0 && n.y>.78){
      rest_mix=cp16_estuary(p.xz,broad);
      if(rest_mix>0.)drift=mix(drift,vec2(.11,.05),rest_mix);
   }
#endif
   float flow_weight=still?0.:1.-rest_mix;
   float clock=TIME;
#ifdef HOMESTEAD
   if(water_clock>=0.)clock=water_clock;
#endif
   float ripple=moving_water(clock,plane,drift);
   float shallow=1.-smoothstep(.55,.921,loc.b);
   float bed_height=loc.b;
   float edge_light=0.;
#ifdef HOMESTEAD
   if(brook>0.){
      // Vertical falls use planar UVs for the streaks, xz for the bed.
      vec2 bed_cell=bank_texel(p,n);
      vec2 uv=(bed_cell+vec2(mottled,grain)*.157-domain.xy)/domain.zw;
      float bed=textureLod(depth_wash,uv,0.).b;
      float depth=mix(loc.b,clamp(bed,.56,.917),.954)+.033*ink.g+.021*broad;
      bed_height=mix(loc.b,clamp(bed,.56,.917),.82);
      shallow=1.-smoothstep(.558,.935,depth);
      if(brook>1.5)ripple*=still?.73:.88-.15*rest_mix;
   }
#endif
   float grazing=1.-abs(dot(normalize(CAMERA_POSITION_WORLD-p),n));
   if(clear_reach){
      grazing=1.-abs(dot(normalize(eye),n));
      float metres=max(.35,(bed_height*255.-128.)/68.-.05*flow_weight);
      dye=reach_bed(grazing,metres,ripple,mottled,detail);
   }else dye=bed_color(grazing,ripple,shallow,mottled,grain,detail,marks16);
#ifdef HOMESTEAD
   float shore=painted_ground*shore_print;
   if(shore>0. && n.y>.78){
      float visible=1.-smoothstep(.085,.32,footprint);
      vec2 chips=(texture(ground_motifs,plane*.125).ra-.502)*visible;
      float contact=0.;
      if(visible>0.){
         vec2 cell=floor(p.xz)+.5;
         vec2 delta=p.xz-cell;
         vec2 edge=.5-abs(delta);
         float d=min(shore_distance(cell,vec2(sign(delta.x),0.),edge.x),
                     shore_distance(cell,vec2(0.,sign(delta.y)),edge.y));
         // The closest dry cell can meet the water at just one corner.
         // Only sample the diagonal where neither shared edge was dry.
         if(wet_banks && d>.31 && max(edge.x,edge.y)<.31){
            d=shore_distance(cell,sign(delta),length(edge));
         }
         contact=visible*(1.-smoothstep(.015,.264+.105*chips.x,d));
         edge_light=visible*(1.-smoothstep(.028,.067+footprint*.22,d));
      }
      // The nearest-sampled 2 m foam mask makes visible squares if
      // magnified into a colour ramp. Filter only the bed pigment.
      float bar=ink.r;
#ifdef BRUSH
      bar=wash_ink(center+.36*vec2(mottled,grain),.71);
#endif
      float view=1.-abs(dot(normalize(eye),n));
      if(clear_reach){
         vec3 bank_tint=still && wet_banks ? vec3(.15,.17,.146) : vec3(.08,.196,.275);
         if(wet_banks && rest_mix>0.)bank_tint=mix(bank_tint,vec3(.15,.17,.146),rest_mix);
         dye=mix(dye,bank_tint,contact*(plunge_water?.96:.87));
         if(quiet_water)edge_light*=smoothstep(-.43,-.015,mottled+.5*ripple);
         if(wet_banks){
            float broken=smoothstep(-.24,.18,mottled*.59+grain*.33+ripple*.45);
            // Sheltered water catches isolated glints, not a continuous
            // bright contour around every squared-off bank.
            edge_light*=still ? .04+.39*broken*broken : mix(.49+.64*broken,.04+.39*broken*broken,rest_mix);
            if(!still)dye=mix(dye,vec3(.076,.235,.294),.22*contact*flow_weight);
         }
         // Keep submerged gravel warmer than the channel, but let broken
         // sky ribbons cross it. Use existing bed and flow samples only.
         if(ford_glaze>0. && !still && reach==0){
            float veil=ford_glaze*shallow*visible*(1.-contact)*flow_weight;
            float glass=smoothstep(-.32,.28,bar+.28*mottled+.29*ripple);
            dye=mix(dye,vec3(.126,.362,.412),veil*(.098+.154*glass)*(1.-.5*pool_night));
            // Break repeated paired flecks with the independently scaled bed grain.
            float streak=smoothstep(.195,.407,ripple+.08*grain);
            streak*=smoothstep(-.24,.17,mottled+.32*grain);
            dye+=veil*(.36+.64*glass)*streak*vec3(.068,.09,.095);
         }
         dye=mix(dye,vec3(.53,.654,.687),edge_light*.81);
      }else dye=mix(dye,paint_shallows(chips,shallow,bar,ripple,view,contact),shore*.91);
   }
#endif
   vec3 cp16_pool_fill=vec3(0.);
   float foam=smoothstep(.28,.46,ripple)*(.12+.21*shallow)*(still?.16:1.-.84*rest_mix);
   if(clear_reach)foam*=.19;
   if(plunge_water && !still)foam+=.18*smoothstep(.31,.48,ripple+.28*mottled)*smoothstep(.0,.29,grain)*flow_weight;
   bool frothy=reach!=0;
#ifdef HOMESTEAD
   frothy=frothy || rapids>0.;
#endif
   if(frothy){
      // A narrow broken crest and an irregular tongue of bubbles.
      // Falling sheets move vertically, regardless of compass direction.
      bool cascade=abs(n.y)<.42;
      vec2 tangent=normalize(drift);
      float cp16_surge=-1.;
#ifdef BRUSH
      if(cp16_water && cp16_falls && cp16_current && cp16_stream_count.y>0 &&
         plunge_water && clear_reach && quiet_water)
         cp16_surge=cp16_runoff(p,tangent);
#endif
      float across=dot(p.xz,vec2(-tangent.y,tangent.x));
      float along=dot(p.xz,tangent);
      vec2 stream=cascade?vec2(across*7.,-p.y*2.):vec2(across*6.,along*4.);
      float turbulence,broken;
#ifdef BRUSH
      if(wave_angle>0. || filter_crest){
         // Freeze spatial coverage on a 16 px/m grid but advance the
         // two foam layers continuously. Derivatives precede snapping.
         vec2 cell=(floor(vec2(across,cascade?-p.y:along)*16.)+.5)/16.;
         vec2 plate=cell*(cascade?vec2(7.,2.):vec2(6.,4.));
         vec2 rush=plate/128.-vec2(0.,clock*(84./3600.));
         vec2 crown=plate*vec2(2.14,2.27)/128.-vec2(0.,clock*(160./3600.));
         turbulence=1.27*(textureGrad(wash_plate,rush,dFdx(stream)/128.,dFdy(stream)/128.).r-.5);
         broken=1.27*(textureGrad(wash_plate,crown,dFdx(stream)/58.,dFdy(stream)/58.).r-.5);
      }else
#endif
      {
         turbulence=tex(stream-vec2(0.,clock*3.));
         broken=tex(stream*vec2(2.14,2.27)-vec2(.0,clock*5.7));
      }
      float run=dot(fract(p.xz)-.5,tangent);
      float aeration=reach==1?smoothstep(-.09,.54,run):reach==2?.96-.5*run:.31-.42*run;
      if(cascade)aeration=.89;
      float impact=0.;
      float froth=smoothstep(-.24,.39,.58*turbulence+.55*broken+.31*grain+.53*patchwork);
#ifdef HOMESTEAD
      if(brook>0.){
         vec4 corners=mod(floor(rapids/vec4(1.,3.,9.,27.)),3.)*.5;
         vec2 blend=fract(p.xz-n.xz*.012);
         vec2 wake=mix(corners.xy,corners.zw,blend.y);
         float white=mix(wake.x,wake.y,blend.x);
         float foamline=smoothstep(.046,.96,white*(1.08+.26*mottled+.31*broad));
         if(brook<1.5)aeration=foamline;
         else{
            float streak=smoothstep(-.23,.41,turbulence+.35*broken+.14*mottled+.28*patchwork);
            froth=mix(froth,streak,.42);
            aeration=mix(foamline,white,.51)*(brook<2.5?.79:1.);
         }
         if(cascade){
            aeration=.91;
            dye=mix(dye,vec3(.235,.505,.539),.48);
         }
         if(breakwater>0. && (cascade || reach==2 || (plunge_water && (reach==1 || reach==3 || (reach==0 && rapids>0.))))){
            vec2 axis=step(vec2(.5),blend);
            vec2 edge=abs(axis-blend);
            float rim=1.;
            if(cascade)rim=fract((p.y+.05)*2.+.0001)*.5;
            else if(plunge_water){
#ifdef FOAM_MAP
               rim=baked_plunge(int(round(stamped.a*255.)),blend);
#else
               rim=plunge_distance(floor(p.xz)+.5,blend,reach);
#endif
            }
            else if(min(edge.x,edge.y)<.43){
               vec2 c=floor(p.xz)+.5;
               rim=min(lip_distance(c,vec2(2.*axis.x-1.,0.),edge.x),
                       lip_distance(c,vec2(0.,2.*axis.y-1.),edge.y));
            }
            float curl=clamp(.62+.49*turbulence+.37*broken+.35*mottled,.07,1.);
            float distance_px=floor(rim*16.)+.5;
            float granular=clamp(curl+.57*grain+.43*broken,.0,1.);
            if(plunge_water && !cascade && reach!=1){
               impact=(1.-smoothstep(1.3,4.6+7.4*granular,distance_px))*breakwater;
            }
            // Keep most aeration below the fall. Only a broken ribbon of
            // one to three texels turns over the actual upstream edge.
            bool crest_cell=plunge_water && !cascade && reach==1;
            if(crest_cell)impact=(1.-smoothstep(.3,1.+2.4*granular,distance_px))*smoothstep(.31,.9,granular)*.57*breakwater;
            float size_px=crest_cell?2.1:(cascade?2.6:6.1);
            float spray=1.-smoothstep(.42,.9+size_px*granular,distance_px);
            // Both the coloured spray and the white impact layer used
            // to outline every metre of a short diagonal drop.
            if(cp16_surge>=0. && !cascade){
               spray*=.055+.71*cp16_surge;
               impact*=.13+.87*cp16_surge;
            }
            float bubbles=spray*(.43+.7*granular)*breakwater;
            if(cascade){
               // Thin streaks just over the lip, intermittent at eye height.
               float curl_top=smoothstep(.395,.47,rim)*smoothstep(.29,.78,granular);
               bubbles=max(bubbles,.67*curl_top*breakwater);
               if(plunge_water){
                  // Flow over the top in short pixel fingers. Face-space
                  // columns stay distinct even on a step parallel to drift.
                  float column=floor((p.x+p.z)*16.);
                  float cluster=fract(floor(column*.31)*.754878);
                  float thread=fract(column*.56984+.32*cluster);
                  float pulse=smoothstep(.46,.99,.57*cluster+.43*thread+.47*turbulence+.28*broken);
                  float length_px=1.2+3.6*pulse;
                  float finger=smoothstep(7.5-length_px,9.-length_px,distance_px);
                  bubbles=max(bubbles,.72*pulse*finger*breakwater);
               }
            }
            foam=max(foam,bubbles);
            dye=mix(dye,vec3(.52,.74,.675),.5*spray);
         }
      }
#endif
      if(clear_reach){
         // A darker falling sheet and a bright, concentrated plunge pool.
         if(cascade){
            dye=mix(vec3(.078,.235,.313),vec3(.175,.411,.51),smoothstep(.13,.65,froth));
            foam=foam*.66+smoothstep(.59,.89,froth)*.22;
         }else{
            float burst=smoothstep(.38,.78,aeration+.27*(froth-.5));
            foam=foam*.81+burst*(.24+.45*froth);
         }
         if(quiet_water){
           if(cascade){
             dye=mix(dye,vec3(.146,.308,.353),.49);
             foam*=.66;
             if(plunge_water)dye=mix(dye,vec3(.163,.433,.448),.56);
           }else if(plunge_water){
             foam=mix(.14*foam,min(.94,.61+.41*froth),impact);
           }else{
             // Group the foam at the foot instead of filling the whole riffle.
             float toe=smoothstep(.58,.85,aeration+.19*turbulence);
             foam=mix(foam*.23,min(.94,.55+foam*.48),toe);
           }
         }
         foam=min(foam,.96);
      }else foam=clamp(foam+aeration*(.13+.73*froth),0.,.96);
#ifdef BRUSH
      if(cp16_water && cp16_falls && plunge_water && clear_reach && quiet_water)cp16_cataract(cp16_pool_fill,p,n,cascade,reach,clock,footprint,grain,turbulence,broken,froth,impact,foam,dye);
      if(cp16_surge>=0. && cascade){
         foam*=.16+.84*cp16_surge;
         dye=mix(dye,mix(vec3(.263,.346,.339),vec3(.165,.243,.28),smoothstep(.025,.34,dot(sun_axis,normalize(n+vec3(0.,1.29,0.))))),.68*(1.-cp16_surge));
      }
#endif
   }
#ifdef HOMESTEAD
   // The skyline proxy cannot see the deck above this shallow pond.
   // Keep the still-water sheen outside its footprint and along each post.
   float jetty=0.;
   vec2 rel=p.xz-jetty_axis.xy;
   if(still && wet_banks && jetty_width.x>0. && dot(rel,rel)<361.){
      vec2 axis=jetty_axis.zw;
      vec2 q=vec2(abs(dot(rel,vec2(axis.y,-axis.x))),dot(rel,axis));
      vec4 dz=abs(jetty_rows-q.y);
      float pile=min(length(vec2(q.x-jetty_width.x,min(dz.x,dz.y))),
                     length(vec2(q.x-jetty_width.y,min(dz.z,dz.w))));
      float walkway=max(q.x-1.08,abs(q.y-12.17)-2.38);
      float head=max(q.x-2.79,abs(q.y-15.95)-1.405);
      float deck_shadow=1.-smoothstep(-.55,.77,min(walkway,head)+.13*mottled);
      float foot=1.-smoothstep(.10,.44,pile+.042*grain);
      jetty=max(.69*deck_shadow,.96*foot);
      dye*=1.-.21*deck_shadow-.34*foot;
      float ring=1.-smoothstep(.015,.061,abs(pile-.174+.051*grain+.037*ripple));
      foam=max(foam,.34*ring*smoothstep(-.065,.31,mottled+grain*.35+.45*ripple));
   }
   // Broken waterline along the moored tandem, using the existing
   // river ripple samples. No second water surface or transparent card.
   vec2 bow=abs(p.xz-mooring.xy);
   if(mooring.z>0. && wet_banks && n.y>.78 && bow.x<2.7 && bow.y<1.){
      float hull=max(bow.y-.49+.30*max(0.,bow.x-.79),bow.x-2.15);
      float touch=1.-smoothstep(.01,.26,hull+.036*grain);
      dye*=1.-.39*touch;
      jetty=max(jetty,.78*touch);
      float rim=1.-smoothstep(.018,.063,abs(hull-.105+.038*ripple+.048*grain));
      foam=max(foam,.39*rim*smoothstep(-.12,.37,mottled+.45*ripple));
   }
   // Stamp only the resident 50 m tile under the current camera.
   // Soft contact under a clump, with a few broken pixels at immersion.
   if(wet_banks && leaf_bed>0. && n.y>.78 && footprint<.12 && loc.b<.91){
      vec2 tile=floor(p.xz/50.);
      vec2 cell=mod(floor(p.xz),50.);
      float page=dot(mod(tile,7.),vec2(1.,7.));
      vec2 seed=round(textureLod(roots,vec3((cell+.5)/50.,page),0.).rg*255.);
      float owner=1.+dot(mod(floor(tile/7.),7.),vec2(1.,7.));
      if(mod(seed.y,64.)==owner && seed.y>=64. && seed.y<192.){
         vec2 root=(vec2(mod(seed.x,16.),floor(seed.x/16.))+.5)/16.;
         vec2 pos=fract(bank_texel(p,n));
         vec2 delta=pos-root;
         bool rock=seed.y>=128.;
         float r=length(delta)+grain*.045;
         float weight=(1.-smoothstep(.051,.12,footprint))*(1.-smoothstep(42.,65.,length(CAMERA_POSITION_WORLD-p)));
         weight*=smoothstep(.0,.105,min(min(pos.x,pos.y),min(1.-pos.x,1.-pos.y)));
         dye*=1.-weight*.42*(1.-smoothstep(.14,rock?.51:.415,r));
         float crest=1.-smoothstep(.017,.068,abs(r-(rock?.29:.217)-.037*ripple));
         foam=max(foam,.32*weight*crest*smoothstep(.075,.415,mottled+.49*ripple+.24*grain));
      }
   }
   if(wading && n.y>.78){
      float contact=0.;
      float broken=smoothstep(-.37,.23,mottled*.42+.74*ripple+.57*grain+.13);
      if(boots.w>0. && abs(boots.y-p.y)<.075){
         float d=length(p.xz-boots.xz)+.088*mottled+.041*grain+.048*ripple;
         contact=boots.w*(1.-smoothstep(.018,.079,abs(d-.321)));
         dye*=1.-.34*boots.w*(1.-smoothstep(.239,.424,d));
      }
      float wave=0.;
      for(int j=0;j<3;j++){
         wave=max(wave,step_ripple(footfalls[j],p,drift,.042*grain+.052*mottled));
      }
      foam=max(foam,(.63*contact+.73*wave)*broken);
   }
#endif
   dye=mix(dye,clear_reach?vec3(.81,.844,.832):vec3(.826,.862,.765),min(1.,foam));
   if(sky_sheen && n.y>.78){
      vec3 ray=normalize(eye)*vec3(-1.,1.,-1.);
      float rake=1.-clamp(ray.y,0.,1.);
      float fresnel=rake*rake*rake;
      ray.xz+=vec2(ripple,broad)*.082;
      ray.y+=.129*ripple+.04*grain;
#ifdef BRUSH
      if(wave_angle>0.){
         // A single filtered read of the shared 128 px stone grain. The wind
         // crosses the pond independently of the current, even where it bends.
         vec2 sweep=center*vec2(1.8,6.7)+clock*(128./3600.)*vec2(5.,-29.);
         vec2 wave=textureLod(wash_plate,sweep/128.,0.).rg-.5;
         float width=1.-smoothstep(.10,.54,footprint);
         vec2 slope=wave_angle*width*(1.-foam)*(vec2(.41,1.)*wave.gr+.29*vec2(mottled,ripple));
         NORMAL=mat3(VIEW_MATRIX)*normalize(vec3(slope.x,1.,slope.y));
         float crest=dot(ray.xz,slope);
         ray.y+=crest*.5-low_sun*(.068*ripple+.029*grain);
         fresnel=clamp(fresnel*(1.+crest*2.85),.0,1.);
      }
#endif
      // At low sun the forest casts long shadows across the still pools.
      // Let small moving facets vary the sky return without masking shadows.
      if(still && travelling_ripples){
         float facets=smoothstep(.36,.86,rake)*low_sun*detail*(1.-foam);
         fresnel=clamp(fresnel*(1.+facets*(.19*ripple+.18*mottled)),0.,1.);
      }
      float sky=open_sky(ray,p);
      #ifdef HOMESTEAD
      if(mirror_dock && still && wet_banks && jetty_width.x>0. && dot(rel,rel)<784.){
         vec3 reflected=mix(normalize(eye)*vec3(-1.,1.,-1.),ray,.37);
         float wood=dock_return(rel,reflected,ripple)*(1.-foam)*smoothstep(.012,.58,fresnel);
         jetty=max(jetty,.91*wood);
         dye*=1.-vec3(.22,.36,.41)*wood;
      }
      sky*=1.-jetty;
#endif
      EMISSION=cp16_pool_fill+river_light(ray,sky,fresnel,foam,shallow,dye);
#ifdef BRUSH
      if(cp16_water)cp16_water_light(p,eye,broad,grain,ripple,shallow,foam,footprint,flow_weight,dye,EMISSION);
#endif
   }else if(pool_night>0. && frothy){
      // Vertical sheets see valley fill, not an upward reflection.
      // Keep the foam separate from the cool, translucent middle.
      dye*=mix(vec3(1.),vec3(1.06,1.13,.71),pool_night*(1.-foam));
      EMISSION+=pool_night*vec3(.0009,.0035,.0021)*(.48+.52*foam);
   }
#ifdef BRUSH
   // Rapids also include flat stretches. Only the survey's actual
   // waterfall edges and the vertical sheets carry moonlit foam.
   bool cp16_lip_pixel=abs(n.y)<.42;
#ifdef FOAM_MAP
   cp16_lip_pixel=cp16_lip_pixel || stamped.a>0.;
#else
   cp16_lip_pixel=cp16_lip_pixel || reach==1 || reach==2;
#endif
   if(cp16_water && cp16_falls && clear_reach && quiet_water && plunge_water && frothy && cp16_lip_pixel && pool_night>0.){
      // Keep the sky reflection and the guide's warm light on still water.
      // On falling faces and aerated toes, soften the blue diffuse return
      // and carry a little neutral skylight through the foam after dusk.
      float cp16_air=smoothstep(.09,.81,foam);
      float cp16_wall=abs(n.y)<.42?1.:0.;
      float cp16_veil=pool_night*pool_night*mix(cp16_air,1.,cp16_wall);
      dye*=mix(vec3(1.),vec3(.96,.89,.70),cp16_veil);
      EMISSION+=cp16_veil*(vec3(.0008,.0008,.0016)*cp16_wall+vec3(.005,.007,.008)*cp16_air);
      // Warm light on a cyan sheet produces a green band. Treat the
      // aerated face as a softer neutral reflector inside the lamp radius.
      if(cp16_wall>0. && cp16_guide.w>0.){
         vec3 to_lamp=p-cp16_guide.xyz;
         float cp16_wash_radius=cp16_guide.w*cp16_guide.w;
         float lamp_weight=1.-smoothstep(.04,.75,dot(to_lamp,to_lamp)/cp16_wash_radius);
         float pigment=dot(dye,vec3(.21,.64,.15));
         dye=mix(dye,pigment*vec3(.76,.80,.88),cp16_veil*lamp_weight);
      }
   }
#endif
   ao=1.;
   variation=grain*.029+ripple*.135+patchwork*.15;
#ifdef HOMESTEAD
   if(shore>0.){
      variation-=shore*(.013*grain+.062*ripple+.132*patchwork);
      if(abs(n.y)<.42 && frothy){
         // Wrap skylight onto tumbling water, keeping the physical normal
         // for the survey, current, foam and boot rings above.
         n=normalize(n+vec3(0.,shore*(1.29+.71*foam),0.));
#if defined(BRUSH) && defined(FOAM_MAP)
         if(cp16_water && cp16_falls && (cp16_ripples&64)!=0 && plunge_water && clear_reach && quiet_water)
            cp16_ledge_normal(p,eye,foam,dye,n,EMISSION);
#endif
         NORMAL=mat3(VIEW_MATRIX)*n;
      }
   }
#endif
   if(clear_reach)variation*=.36;
   ROUGHNESS=.51+.08*shallow;
   if(quiet_water)ROUGHNESS+=.056*shallow;
   SPECULAR=(.205-.114*stream_mist)*(1.-(wave_angle>0.?.35:0.)*low_sun);
#ifdef HOMESTEAD
   // Sky tint and the renderer's specular return both see the same roof.
   SPECULAR*=(1.-.92*jetty)*(1.-.65*pool_night);
   ROUGHNESS+=.14*jetty;
#endif
#ifdef BRUSH
   // In a vertical orthographic view all water pixels have parallel rays.
   // The local specular lobe otherwise follows the camera across still water,
   // leaving a bright corner per tile. Retain sky return and wave shading.
   if(cp16_water && PROJECTION_MATRIX[3].w>.5)SPECULAR*=1.-smoothstep(.959,.999,eye.y);
#endif
 }else{ROUGHNESS=.94;SPECULAR=.08;}
#ifdef ROOT_CHANNEL
 if(post_tag==-1. && (k<=2 || k==9) && n.y>.9 && detail>0.){
    vec2 gap=max(abs(fract(p.xz)-.5)-vec2(.073),vec2(0.));
    float r=length(gap);
    ao*=1.-detail*(.39*(1.-smoothstep(.0,.095,r))+.24*(1.-smoothstep(.0,.36,r)));
 }
 if(post_cell && n.y>.9 && detail>0.){
    vec2 pivot=(vec2(mod(post_tag,10.),floor(post_tag*.1))-vec2(2.,1.))*vec2(.2,.25);
    vec2 gap=max(abs(fract(p.xz)-pivot)-vec2(.114),vec2(0.));
    float r=length(gap);
    if(post_tag>=70.){
       vec4 pair=post_pairs[clamp(int(post_tag)-70,0,9)];
       vec4 gaps=max(abs(fract(p.xz).xyxy-pair)-vec4(.114),vec4(0.));
       r=min(length(gaps.xy),length(gaps.zw));
    }
    ao*=1.-detail*(.38*(1.-smoothstep(.0,.115,r))+.23*(1.-smoothstep(.0,.282,r)));
 }
#endif
 variation+=lip*(.038+.069*smoothstep(.25,.47,grain+mottled*.38));
 ALBEDO=pow(max(vec3(.02),dye*(1.+variation)),vec3(2.2))*ao;
#ifdef QUIET_SOIL
 bool meadow=k<=2 || k==13;
 bool driveway=false;
#ifdef PRINTED_LANES
 driveway=lane.r>=.5;
#endif
 bool replace_ground=meadow || k==9 || k==10;
 int tile=meadow?(soil_alt?1:0):3;
 vec2 local_uv=plane;
#ifndef ZIP_SOIL
 replace_ground=k!=4 && k!=14;
#ifdef FORK_FIELD
 if(k==13 && inside_diamond(p.xz))replace_ground=false;
#endif
 if(k==1)tile=4;
 if(k==2)tile=12;
 if(k==3 || k==5)tile=10;
 if(farmland)tile=13;
 if(k==9 || k==10)tile=5;
 if(k==11)tile=7;
 if(k==12)tile=8;
 if(k==15)tile=6;
#ifdef REFINED_SOIL
 // Keep lichen along selected exposed lips only. Stagger the stone
 // courses without changing the physical size of any texel.
 if(k==15 && abs(n.y)<.52){
   float drop=max(0.,.5*(round(loc.b*255.)-128.)-p.y);
   float course=floor(p.y);
   local_uv.x+=mod(course*7.,16.)/16.;
   if(shelves>0.){
     float pocket=mod(floor(plane.x*.5)*7.+floor(p.y+.5)*3.,13.);
     if(drop<.3125 && pocket<5.)tile=14;
     float t=(n.x+n.z)>0.?1.-across_panel:across_panel;
     float above=drop*(1.-t)/max(.001,t);
     ao*=1.-foot_tone*(1.-smoothstep(.02,.39,above))*smoothstep(.035,.12,drop);
     lip=1.-smoothstep(.025,.105,drop);
   }
 }
 if(k==3)tile=11;
 if(k==7 || k==16 || k==18)tile=0;
 if(k==19 || k==8)tile=12;
#ifdef SEED_ROWS
 if(row_crop && n.y>.52){
    // Keep the crown under each plant even when the survey rotates the drill.
    if(loc.b>.5)local_uv=local_uv.yx;
    vec2 cell=floor(local_uv);
    if(k==7){
       // Stagger along each drill, never across the roots. A small
       // integer hash clusters volunteer leaves on two-metre patches.
       ivec2 patch_id=ivec2(floor(cell*.5));
       uint patch_key=uint(patch_id.x)*1597334677u ^ uint(patch_id.y)*3812015801u;
       patch_key=(patch_key^(patch_key>>16u))*2246822519u;
       tile=(patch_key&7u)<2u?16:15;
       if((patch_key&8u)!=0u)local_uv.x=-local_uv.x;
       local_uv.y+=mod(cell.x*7.,16.)/16.;
    }
 }
#endif
 if(k==0 && mod(dot(floor(p.xz),vec2(13.,7.)),37.)<1.)tile=1;
#ifdef PRINTED_LANES
 // Break up a lane shoulder in groups of 2-4 pixels. Leave the centre clear.
 if(lane.r>.0){
   vec2 steps=floor(center*6.);
   float jog=mod(steps.x+2.*steps.y,5.)*.026;
   // Carry the apron up to the straight curb where a farm lane meets Mill.
   float apron=1.-smoothstep(4.95,6.37,abs(center.y-24.));
   driveway=lane.r>.42+jog-apron*.24;
 }
#endif
#endif
#endif
 if(abs(n.y)<.52){
    float phase=code>=243.?code-243.:floor(code/81.);
    float down=mod(phase*.5-p.y+.00002,code>=243.?4.:1.5);
    local_uv.y=down;
    if(meadow || farmland)tile=down<1.?2:3;
    else if(k!=15)tile=3;
#ifdef SEED_ROWS
    if(row_crop && down<1.)tile=17;
#endif
 }
#ifdef REFINED_SOIL
 // Cut hay (8) and worked soil (17) share the existing plough face.
 // A broken row of dry straw rolls over just the first 0-2 texels.
 if(cp16_cropland && (k==8 || k==17)){
    if(abs(n.y)<.52 && local_uv.y<1.){
       float straw=creek_chip(vec2(floor(plane.x*4.),floor(p.y+local_uv.y)));
       tile=(k==8 && local_uv.y<floor(straw*3.)*.0625)?12:17;
    }else if(n.y>.52){
       // Offset the print along each drill. Keep the texel size and
       // derivatives intact even at the start of the next metre.
       local_uv.y+=mod(floor(plane.x)*7.,16.)*.0625;
       float clod=creek_chip(floor(center*vec2(4.,6.)));
       float patch=creek_chip(floor(center*vec2(.51,.37)+.18*clod));
       ao*=1.+(.13*(patch-.5)+.105*(clod-.5))*(1.-smoothstep(.065,.27,footprint));
    }
 }
#endif
#ifdef SOIL_CARD
 if(p.x>155. && n.y>.52)tile=1;
#endif
 if(driveway){
#ifdef ZIP_SOIL
   tile=3;
#else
   tile=5;
#endif
 }
 if(n.y<-.52)tile=3;
 vec2 dx=dFdx(plane)*soil_scale;
 vec2 dy=dFdy(plane)*soil_scale;
 vec4 sample_soil=vec4(0.);
 if(replace_ground){
   sample_soil=textureGrad(soil_tiles,vec3(local_uv*soil_scale,float(tile)),dx,dy);
#ifdef SOD_TURN
   NORMAL=mat3(VIEW_MATRIX)*sod_normal;
#else
   NORMAL=mat3(VIEW_MATRIX)*n;
#endif
   ALBEDO=sample_soil.rgb;
#ifdef ZIP_SOIL
   ROUGHNESS=sample_soil.a;
   SPECULAR=.5;
#else
#ifdef REFINED_SOIL
#ifdef PRINTED_LANES
   // The recessed lot rises just 109 mm onto a farm drive. Keep the
   // walkable mesh but suppress the A-C diagonal in this nearly flat pad.
   if(lane.r>0. && n.y>.98)NORMAL=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
#endif
   if(tile==5){
      // Warm umber rather than the pale sand used for the first swatch.
      ALBEDO*=vec3(.765,.659,.727);
      sample_soil.rgb=ALBEDO;
      float rut=0.;
#ifdef PRINTED_LANES
      if(driveway)rut=smoothstep(.35,.68,lane.g);
#endif
      if((k==9 || k==10) && loc.g>.001){
         float bearing=(loc.g*255.-1.)*(TAU/254.)-PI;
         float axis=(loc.b*255.-128.)/32.+dot(fract(center)-.5,vec2(cos(bearing),sin(bearing)));
         rut=1.-smoothstep(.105,.26,abs(abs(axis)-.845));
      }
      ALBEDO*=1.-.125*rut*detail;
   }
#ifdef LEAF_SHEEN
   if(tile<=2 || tile==4 || tile==12){
      ROUGHNESS=.71;
      SPECULAR=.39;
#ifdef QUIET_SOIL
      // A horizontal bed of leaves has a broad response. At grazing
      // incidence the old smooth lobe turned the entire field white.
      if(relief_active && relief_gain.z>0.){
         float grass_glint=1.-smoothstep(.38,.69,abs(dot(normalize(eye),n)));
         ROUGHNESS+=.11*grass_glint;
         SPECULAR=mix(.39,.075,grass_glint);
      }
#endif
   }
#endif
#ifdef HOMESTEAD
   // Filter the cover byte only. The categorical field id stays nearest.
   if(k==17 && (p.z<0. || rested_pasture) && n.y>.9){
      vec3 bed=textureLod(depth_wash,(center-domain.xy)/domain.zw,0.).rgb;
      float cover=abs(bed.r*255.-17.)<.01?bed.b:loc.b;
      vec3 sod=textureGrad(soil_tiles,vec3(local_uv*soil_scale,soil_alt?1.:0.),dx,dy).rgb;
      float cluster=dot(sod,vec3(.33,.72,.12))-.29;
      float hay=smoothstep(.10,.87,cover+.77*cluster*detail);
      vec3 tint=p.z<0.?vec3(1.28,1.,.85):mix(vec3(.86,.96,1.14),vec3(1.27,1.06,.83),smoothstep(-1.4,.9,p.y));
      ALBEDO=mix(ALBEDO,sod*tint,hay*.90);
      // Damp footprints under the plinth and hydrant. Use the same snapped
      // world pixels as the field so the contact cannot slide with the view.
      vec2 delta=center-watering.xy;
      if(rested_pasture && dot(delta,delta)<13.){
         vec2 q=vec2(dot(delta,watering.zw),dot(delta,vec2(-watering.w,watering.z)));
         vec2 side=max(abs(q)-vec2(1.27,.52),vec2(0.));
         float dist=min(length(side),length(q-vec2(1.45,0.))-.14);
         float damp=1.-smoothstep(.08,1.22,dist+cluster*.7);
         float joint=1.-smoothstep(.0,.19,dist);
         ALBEDO*=vec3(1.)-vec3(.38,.31,.22)*damp-.31*joint;
      }
   }
   // Leave the centre of the farm turning lane straw-coloured. Only
   // level edges adjoining green pasture or standing corn grow inward.
   if(k==19 && n.y>.98 && stamped.a<.7 && !driveway){
      int label=int(round(stamped.a*255.));
      int pad=label>=32?label&15:0;
      int diagonals=label>=32?(label>>5)-1:0;
      int tips=label<32?(label&15):((diagonals&1)*9+(diagonals>>1)*6);
      vec2 cell=fract(center);
      vec2 margin=min(vec2((pad&1)!=0?cell.x:2.,(pad&4)!=0?cell.y:2.),
                      vec2((pad&2)!=0?1.-cell.x:2.,(pad&8)!=0?1.-cell.y:2.));
      vec2 speck=floor(center*4.);
      float chip=fract(dot(speck,vec2(.319,.713))+.113*mod(speck.x*speck.y,7.))-.5;
      float d=min(margin.x,margin.y);
      if(tips!=0){
         // A full edge already covers both its corners.
         if((tips&1)!=0 && (pad&5)==0)d=min(d,length(cell));
         if((tips&2)!=0 && (pad&6)==0)d=min(d,length(cell-vec2(1.,0.)));
         if((tips&4)!=0 && (pad&9)==0)d=min(d,length(cell-vec2(0.,1.)));
         if((tips&8)!=0 && (pad&10)==0)d=min(d,length(cell-1.));
      }
      float fringe=1.-smoothstep(.03,.84,d+.23*chip+.022*detail);
      if(d<1.){
         vec3 clover=textureGrad(soil_tiles,vec3(local_uv*soil_scale,soil_alt?1.:0.),dx,dy).rgb;
         ALBEDO=mix(ALBEDO,clover,fringe*.95);
      }
      if((label&16)!=0){
         float radius=length(cell-.5);
         float litter=1.-smoothstep(.19,.432,radius+chip*.076);
         ALBEDO=mix(ALBEDO,ALBEDO*vec3(.73,.48,.33),litter*.86);
         ao*=1.-.72*(1.-smoothstep(.159,.421,radius));
      }
   }
   // Continue the mown strip into the first metres of Park's dry meadow.
   // Confirm a lawn behind the current column so the open gaps stay wild.
   if(k==2 && n.y>.98 && park_back.z>=0. && p.z>=park_back.w && p.z<park_back.w+5.
       && p.x>=park_back.x && p.x<park_back.x+112. && !driveway){
      vec2 lane_cell=vec2(floor(p.x)+.5,park_back.w-.5);
      float owner=round(textureLod(survey,(lane_cell-domain.xy)/domain.zw,0.).r*255.);
      if(owner==13. || (owner>=20. && owner<=27.)){
         vec3 turf=textureGrad(soil_tiles,vec3(local_uv*soil_scale,soil_alt?1.:0.),dx,dy).rgb;
         float reach=3.1+.69*sin(floor(p.x*2.)*.39)+.59*cos(floor(p.x*.5)*1.63);
         float border=local_uv.y-park_back.w;
         float fade=smoothstep(.4,reach,border+.34*clamp((sample_soil.g-.21)*9.,-.9,.9));
         ALBEDO=mix(turf,ALBEDO,fade);
      }
   }
#endif
   if(cp16_cropland && farmland && n.y>.92 && !driveway && !IN_SHADOW_PASS) ALBEDO=cp16_crop_print(ALBEDO,p.xz,k,footprint);
   if(meadow || farmland || ledged)ALBEDO*=mix(1.,ao,.79)+lip*.039;
   if(k==15){
      ALBEDO*=vec3(.845,.92,1.03);
      if(slate_run>0. && abs(p.x-749.)<112. && abs(p.z+284.)<104.)
         ALBEDO=slate_exposure(ALBEDO,p,detail,max(n.y,0.));
   }
   if(cp16_shingle>0 && (k==3 || k==5) && !driveway)
      ALBEDO=cp16_strand(ALBEDO,p,n,k,detail);
   if(cp16_quarry>0. && (k==15 || k==5))
      ALBEDO=quarry_finish(ALBEDO,p,n,k==15,detail,lip,recess);
#ifdef BRUSH
#ifdef HOMESTEAD
#ifdef QUIET_SOIL
   if(cp16_water && cp16_tide>0 && cp16_tide!=2 && relief_active && k==15 && footprint<.26){
      // Limit the stain to ledges adjoining actual water, including a
      // thin wet lip on the bank. No terrain, collision or depth edits.
      vec2 rock_p=bank_texel(p,n);
      vec2 rock_center=floor(rock_p)+.5;
      vec2 offset_px=rock_p-rock_center;
      vec2 radius=.5-abs(offset_px);
      vec2 side_x=vec2(sign(offset_px.x),0.);
      vec2 side_z=vec2(0.,sign(offset_px.y));
      float edge=1.;
      vec2 uv=(rock_center-domain.xy)/domain.zw;
      vec2 axis=radius.x<radius.y?side_x:side_z;
      vec2 other=radius.x<radius.y?side_z:side_x;
      float rise=0.;
      if(min(radius.x,radius.y)<.405){
         vec2 sample_uv=uv+axis/domain.zw;
         vec3 toe=round(textureLod(survey,sample_uv,0.).rgb*255.);
         edge=min(radius.x,radius.y);
         if(toe.r!=4. && max(radius.x,radius.y)<.405){
            sample_uv=uv+other/domain.zw;
            toe=round(textureLod(survey,sample_uv,0.).rgb*255.);
            edge=max(radius.x,radius.y);
         }
         if(toe.r!=4.)edge=1.;
         else {
            float surface=textureLod(relief_height,sample_uv,0.).r+max(.0,(toe.b-128.)/68.);
            rise=smoothstep(.46,.81,p.y-surface);
         }
      }
      float mark=(1.-smoothstep(.016,.30+.16*grain+.17*mottled,edge))*(1.-rise);
      ALBEDO*=mix(vec3(1.),vec3(.71,.793,.844),mark*(1.-smoothstep(.08,.26,footprint)));
   }
#endif
#endif
#endif
#ifdef ROOT_CHANNEL
   if((k==5 || k==15) && n.y>.98 && stamped.a<.89){
      // One packed survey sample. Recover slope across the 1 m cell
      // before adding smaller clumps in the shared 16 px/m grid.
      int code_soil=int(round(stamped.a*255.));
      vec2 slope=vec2(float(code_soil%5),float((code_soil/5)%5))-2.;
      vec2 chip=floor(p.xz*8.);
      vec2 shift=(chip+.5)*.125-floor(p.xz)-.5;
      float radius=.15*float(code_soil/25)+dot(shift,slope)/6.;
      float clod=fract(dot(chip,vec2(.324,.735))+.17*mod(chip.x*chip.y,9.))-.5;
      float reach=1.-smoothstep(.24,1.1,radius+.22*detail*clod);
      vec3 humus=mix(vec3(.24,.165,.081),vec3(.145,.194,.058),smoothstep(.18,.84,reach));
      ALBEDO=mix(ALBEDO,humus*(.78+.85*ALBEDO.g+.18*clod*detail),.86*reach);
   }
#endif
   if(row_crop && n.y>.52){
      float row=loc.b>.5?p.z:p.x;
      float furrow=.105;
#ifdef SEED_ROWS
      if(k==7)furrow=.073;
#endif
      ALBEDO*=1.-detail*furrow*(1.-smoothstep(.08,.21,abs(fract(row)-.5)));
   }
#else
   ALBEDO*=1.-recess*.19+lip*.025;
#endif

#ifdef RAW_SOIL
   ALBEDO=sample_soil.rgb;
#endif
   if(k==12)ALBEDO=mix(ALBEDO,vec3(.81,.44,.063),quiet_lines.x);
   if(k==12)ALBEDO=mix(ALBEDO,vec3(.735,.7,.54),quiet_lines.y);
#endif
 }
#endif
#ifdef RAW_SOIL
 vec3 soil_raw=ALBEDO;
#endif
#ifdef HOMESTEAD
 // Carry the shingle over the top of each exposed step. The two
 // windings share a falloff, even along vertical cuts higher than 0.5 m.
 if(wet_banks && (k==3 || k==5) && abs(n.y)<.12){
    float down=n.x+n.z>0.?1.-across_panel:across_panel;
    float cap=1.-smoothstep(.08,.18,down+.17*mottled+.09*grain);
    float root=smoothstep(.56,1.,down+.09*grain);
    float lip_gain=k==5?.51:.39;
#ifdef REFINED_SOIL
    if(cp16_shingle>=4){
       float wet=smoothstep(-.15,.21,broad+.33*mottled);
       lip_gain*=mix(.045,.46,wet);
       if(cp16_shingle==5)lip_gain*=.49;
    }
#endif
    ALBEDO=mix(ALBEDO,vec3(.54,.38,.19)*(.96+.34*grain+.19*mottled),cap*lip_gain);
    ALBEDO*=1.-.35*root;
 }
#ifdef QUIET_SOIL
 if(relief_active && !IN_SHADOW_PASS && k!=4){
    vec2 relief_level=relief_read(p,n,relief_corner);
    if(cp16_paving>0 && relief_gain.z>0. && n.y>.92 && !driveway){
       if(k==12){
          vec2 d=fract(p.xz)-.5;
          vec2 uv=floor(p.xz)+.5-domain.xy;
          float a=round(textureLod(survey,(uv+vec2(sign(d.x),0.))/domain.zw,0.).r*255.);
          float b=round(textureLod(survey,(uv+vec2(0.,sign(d.y)))/domain.zw,0.).r*255.);
          float curb=min(a==12.?1.:.5-abs(d.x),b==12.?1.:.5-abs(d.y));
          ALBEDO=cp16_road(ALBEDO,p.xz,footprint,max(quiet_lines.x,quiet_lines.y),false,curb);
       }
#ifdef FORK_FIELD
       if(k==13 && !replace_ground){
          vec2 px=(floor(p.xz*16.)+.5)/16.;
          vec4 wear=textureLod(ground_motifs,px*.125,0.)-.5;
          vec3 sod=textureLod(soil_tiles,vec3(px*soil_scale,0.),0.).rgb;
          float green=smoothstep(.01,.084,ALBEDO.g-ALBEDO.r);
          float mask=1.-smoothstep(.41,.62,min(ALBEDO.g,ALBEDO.r));
          float coat=textureLod(wash_plate,px/174.,0.).r-.5;
          vec3 clay=ALBEDO*(1.+wear.r*.49+wear.a*.47+.31*coat);
          vec3 pitch=mix(ALBEDO*vec3(.70,.93,.92),sod*vec3(1.35,1.07,1.11),.59);
          pitch*=1.+.35*wear.r+.27*wear.a+.58*coat;
          ALBEDO=mix(ALBEDO,mix(clay,pitch,green),mask*(cp16_paving==1?.57:1.));
       }
#endif
    }
    int print_kind=k;
    bool print_ground=replace_ground;
#ifdef REFINED_SOIL
#ifdef FORK_FIELD
    vec3 cp16_field_color=ALBEDO;
#endif
    if(cp16_border>0 && relief_gain.z>0. && n.y>.98 && !driveway && (k==19 || k==13)){
       // The compact survey has no headland alpha mask. Share the
       // meadow print here, without reclassifying crops, AO or banks.
       if(k==19){
          vec3 headland_sod=textureGrad(soil_tiles,vec3(plane*soil_scale,soil_alt?1.:0.),dx,dy).rgb;
          headland_sod*=mix(1.,ao,.79)+lip*.039;
          ALBEDO=cp16_headland(headland_sod,ALBEDO,center);
          print_kind=0;
       }else{
#ifdef FORK_FIELD
          if(!replace_ground && cp16_field_rim>0.){
             ALBEDO=textureGrad(soil_tiles,vec3(plane*soil_scale,soil_alt?1.:0.),dx,dy).rgb;
             ALBEDO*=mix(1.,ao,.79)+lip*.039;
             print_ground=true;
          }
#endif
          if(print_ground && (cp16_lawn==0 || !replace_ground || (stored!=13 && cp16_lawn!=3)) && cp16_meadow_fringe(center))print_kind=0;
       }
    }
#endif
    if(cp16_turf_ink>0 && cp16_turf_ink!=2 && print_kind<=2 && n.y>.9){
       float blend=cp16_turf_ink==3?.75:.46;
       if(cp16_turf_ink>=5){
          float wild=smoothstep(.12,.93,woodland);
          float strength=mix(cp16_turf_ink==5?.23:.35,.43,wild);
          vec2 ratio=mix(vec2(.638,.257),vec2(.709,.314),wild);
          ALBEDO=cp16_leaf_stock(ALBEDO,ratio,strength);
       }else ALBEDO=cp16_leaf_stock(ALBEDO,vec2(.709,.314),blend);
    }
    float obscured=relief_level.x*relief_gain.x;
    float touching=relief_level.y*relief_gain.y;
    float occlusion=max(obscured,touching);
    if(relief_gain.z>0. && n.y>.92 && !driveway && print_ground)
       ALBEDO=relief_paint(ALBEDO,p.xz,print_kind,domain,footprint,relief_gain.y>0.?relief_level.y:0.);
#ifdef REFINED_SOIL
#ifdef FORK_FIELD
    if(print_ground && !replace_ground)ALBEDO=mix(cp16_field_color,ALBEDO,cp16_field_rim);
#endif
    // Inside lot lighting pages, turf uses the receiver IDs 20..27.
    if(cp16_lawn>0 && (stored==13 || (cp16_lawn==3 && stored>=20 && stored<=27)) && relief_gain.z>0. && n.y>.98 && !driveway && replace_ground)
       ALBEDO=cp16_lawn_print(ALBEDO,center,footprint,touching);
#endif
    if(cp16_verge>0 && relief_gain.z>0. && n.y>.92 && !driveway && replace_ground)
       ALBEDO=cp16_verge_print(ALBEDO,p.xz,k,footprint);
#ifdef REFINED_SOIL
    if(cp16_bank_soil>0 && relief_gain.z>0. && ledged && k!=15 && !driveway && replace_ground){
       vec2 low_bank=vec2(0.);
       float bank_softness=cp16_earthen_edge(ALBEDO,p,n,k,recess,lip,footprint,low_bank);
       if(low_bank.x>0.){
          // On the refined terrain path the old farm bounce amount is zero.
          // Use the existing sun-facing response on short field risers only.
          if(farmland)field_return=max(field_return,low_bank.x*relief_gain.w*(cp16_bank_light==1?.77:1.15));
          if(cp16_bank_light>=8 && (k==0 || k==2 || k==8 || k==19)){
             // Reflect a narrow patch of the grass top into an exposed
             // riser. Direct sky light still follows the tree shadows.
             float room=(1.-smoothstep(.04,.54,woodland))*low_bank.x;
             float lift=room*(1.-smoothstep(-.18,.23,dot(n,sun_axis)));
             float broad=cp16_bank_light==8?.56:.78;
             NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,broad*lift));
             if(cp16_bank_light==9)ALBEDO*=1.+vec3(.21,.24,.16)*lift;
          }
          if(cp16_bank_light>1){
             occlusion*=1.-.82*low_bank.y;
             if(k==9 || k==10 || farmland)ALBEDO*=1.+vec3(.18,.168,.142)*low_bank.x;
          }
       }
#ifdef SOD_TURN
       if(bank_softness>0.)NORMAL=normalize(mix(NORMAL,mat3(VIEW_MATRIX)*n,bank_softness));
#endif
    }
    float slope_light=1.;
    // The broad bounce is useful on sunlit cuts under a low sun.
    // Do not silhouette every step on a shaded hillside or a service track.
    bool grade_face=cp16_slope==1 && (ledged || k==5 || k==9 || k==10);
    if(cp16_slope==2 && ledged && (k==0 || k==1 || k==2 || k==8))
        grade_face=abs(n.y)<.12 && dot(n,sun_axis)>.19;
    if(grade_face && relief_gain.z>0. && !driveway && replace_ground)
       slope_light=cp16_slope_paint(ALBEDO,NORMAL,mat3(VIEW_MATRIX),p,n,k,recess,lip,relief_level.x,touching,footprint);
    else if(cp16_contours>0 && relief_gain.z>0. && ledged && !driveway && replace_ground)
       cp16_contour(ALBEDO,NORMAL,mat3(VIEW_MATRIX),p,n,k,code,recess,lip,footprint);
    // Regrowing cut only. Grazing light catches every riser on diagonal
    // benches. Keep the treads and the night lantern response untouched.
    if(cp16_veins==16 && cp16_quarry>0. && (k==15 || k==5) && abs(n.y)<.12 && p.y>-.7){
        float ledge_loss=mix(.46,.06,smoothstep(.28,.81,sun_axis.y));
        float dry_cut=cp16_quarry_mask(p)*smoothstep(-.7,.4,p.y)*cp16_quarry;
        ALBEDO*=1.-dry_cut*ledge_loss*smoothstep(.02,.66,day);
    }
    if(cp16_silt_edge>0 && relief_gain.z>0. && (k==3 || k==5) && !driveway && replace_ground)
       cp16_silt_bank(ALBEDO,NORMAL,mat3(VIEW_MATRIX),p,n,k,loc.b,loc.g,stamped.a,footprint,occlusion);
#endif
    // The last soil tile replaces the original paint. Some families
    // already applied their AO after replacement. Increase to a target,
    // never multiply two contact masks or cast an extra Jade shadow.
    float paid=(meadow || farmland || ledged)?clamp((1.-ao)*.79,0.,.84):0.;
    float missing=max(0.,occlusion-paid)/max(.16,1.-paid);
    ALBEDO*=1.-vec3(1.,.966,.835)*missing;
    if(relief_gain.w>0. && day>0.){
       float flank=1.-smoothstep(.08,.82,abs(n.y));
#ifdef REFINED_SOIL
       flank*=slope_light;
       // Forest walls already collect a cool return from the canopy.
       // Avoid adding a second full band of soil bounce along each cut.
       if(cp16_bank_cast>=3 && k==1 && ledged)flank*=.30;
#endif
       EMISSION+=ALBEDO*day*relief_gain.w*flank*vec3(.132,.165,.192)*(1.-occlusion);
    }
 }
#endif
 // Reject distant receivers before evaluating both sole and ankle kernels.
 // Conservative for both feet: ankle_contact stops at 1.2 m, sole at .66 m.
 vec2 closest_boot=min(abs(p.xz-gaf_player_sole_left.xz),abs(p.xz-gaf_player_sole_right.xz));
 if(n.y>.9 && k!=4 && max(closest_boot.x,closest_boot.y)<1.21){
    float light=gaf_player_contact(p,CAMERA_POSITION_WORLD);
    vec3 view_delta=CAMERA_POSITION_WORLD-gaf_player_sole_camera;
    if(casting_boots>0. && max(gaf_player_sole_left.w,gaf_player_sole_right.w)>0. && dot(view_delta,view_delta)<=.0001){
       float ankle=max(ankle_contact(p,sun_axis,gaf_player_sole_left),ankle_contact(p,sun_axis,gaf_player_sole_right));
       light=mix(light,1.-max(.47*(1.-light),ankle*1.36),casting_boots);
    }
    ALBEDO*=light;
 }
#endif
#ifdef HOMESTEAD
 if(cp16_moss_lamp.w>0. && !IN_SHADOW_PASS && (k<=2 || k==13) && n.y>.90)ALBEDO=cp16_lit_grass(ALBEDO,p);
 if(!IN_SHADOW_PASS && k!=4 && cp16_shelter_gain.x>0.)ALBEDO*=cp16_woodlight(p.xz);
#endif
 if(k!=12 && k!=14)EMISSION+=sky_return(ALBEDO)*(k==4?.45:1.);
 // Diffuse return from neighboring grass and the bare cut beneath it.
 // Keep the contact and texture differences in the reflected light.
 if(soil_bounce>0. && abs(n.y)<.25 && (k<=3 || k==5 || k==9 || k==10 || k==15 || field_return>0.)){
    float bounce=farmland?field_return:(k==15?.58:1.);
    EMISSION+=bank_return(ALBEDO,n,sun_axis,soil_bounce*(1.-woodland*.24)*bounce);
 }
 if(window_light>0. && !aged)EMISSION+=window_light*vec3(1.,.388,.109)*(.129+.812*ALBEDO);
 if(grid_energy>0. && abs(p.y)<.4)EMISSION+=road_spill(p,CAMERA_POSITION_WORLD,ALBEDO);
 // Diffuse return from low grass, fading with the relief and foliage.
 if(floor_return>0. && woodland>0. && detail>0.){
   float flank=1.-smoothstep(.12,.8,abs(n.y));
   float energy=mix(.24,.77,flank)*woodland*floor_return*detail;
   // Cool diffuse skylight is most visible where the direct key is
   // occluded. Keep warm cut banks and low-sun light in the mix.
   vec3 reflected=ALBEDO*vec3(.83,1.05,1.16);
   float value=dot(ALBEDO,vec3(.24,.61,.15));
   vec3 skylight=ALBEDO*vec3(.31,.71,.92)+value*vec3(.09,.44,1.44+.8*smoothstep(.24,.74,sun_axis.y));
#ifdef QUIET_SOIL
   // Keep the tread and night response intact. Confine the reduction
   // to vertical woodland faces, including the ends of short runs.
   if(cp16_bank_cast>=3 && k==1 && ledged)
      energy*=mix(1.,.045,flank*smoothstep(.1,.7,day));
#endif
   EMISSION+=mix(reflected,skylight,day*day*(.87-.50*flank))*energy;
 }
 // Approximate the direct share on opaque ground. Leave reflected light,
 // window spill, river glints and the unlit night palette independent.
 if(!IN_SHADOW_PASS && clouds_enabled && day>0.){
   float sun_share=.87*day*ground_direction_weight*smoothstep(-.07,.53,dot(n,sun_axis));
   ALBEDO*=mix(1.,world_cloud_shade(p),sun_share);
 }
#ifdef QUIET_SOIL
 // Keep step tops crisp. Only the grass cap loses the saturated stripe.
 // Round the lighting normal near the carried light, never the geometry.
 if(cp16_bank_cast>=3 && ledged && abs(n.y)<.12 && k<=1){
    if(cp16_bank_lamp.w>0.){
       vec3 delta=p-cp16_bank_lamp.xyz;
       float reach=(1.-smoothstep(5.,28.,dot(delta,delta)))*cp16_bank_lamp.w;
       NORMAL=normalize(mix(NORMAL,VIEW_MATRIX[1].xyz,reach*.63));
    }
    if(k==0){
       float green=smoothstep(.005,.06,ALBEDO.g-ALBEDO.r);
       ALBEDO*=mix(vec3(1.),vec3(.93,mix(.72,.53,day),.92),green);
    }
 }
 if(relief_active && relief_show>0 && k!=4){
    vec2 mask=relief_read(p,n,relief_corner);
    vec3 sample_rgb=ALBEDO;
    if(relief_show==1)sample_rgb=vec3(1.-mask.x);
    if(relief_show==2)sample_rgb=vec3(1.-mask.y);
    if(relief_show==4)sample_rgb=vec3(clamp((-VERTEX.z-23.)/26.,0.,1.));
    ALBEDO=vec3(0.);
    SPECULAR=0.;
    EMISSION=sample_rgb;
 }
#endif
#ifdef RAW_SOIL
 if(replace_ground){
   ALBEDO=soil_raw;
   EMISSION=vec3(0.);
   AO=1.;
 }
#endif
#ifdef TURF_PROOF
 // Instrument only horizontal woodland turf. Calibration chip is linear
 // reflectance converted from an sRGB swatch, not an atlas or texture.
 if(k!=1 || n.y<.98 || woodland<.8)ALBEDO=vec3(0.);
 if(FRAGCOORD.x<64.)ALBEDO=vec3(.10224,.14413,.04519);
 EMISSION=vec3(0.);
#endif
}
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
#ifdef QUIET_SOIL
 // Reduce only the casting band's reach at a half-block riser. The
 // receiving surface, contact term and unrelated casters stay in place.
 if(IN_SHADOW_PASS && cp16_bank_cast>0 && sun_axis.y>.04){
    float retreat=.08;
    if(cp16_bank_cast>=2){
       // Sample in world units. A vertex shared by two cells must have
       // the same height on both sides of the seam, including the skirts.
       vec4 bed=textureLod(survey,(floor(p.xz+.001)+.5-domain.xy)/domain.zw,0.);
       int soil=int(round(255.*bed.r));
       bool field=(soil>=6 && soil<=8) || (soil>=16 && soil<=19);
       if(field || soil==15)retreat=.165;
       if(soil==4 || soil>29 || soil==3 || soil==5)retreat=.04;
       // Only the upper lip of isolated half-metre steps casts a shorter
       // shadow. Use all four columns so adjoining cell skirts agree.
       if(cp16_bank_cast>=3 && (soil<=2 || field) && relief_active){
          vec2 centre=floor(p.xz+.001)-domain.xy;
          vec4 neighbours=vec4(
             textureLod(relief_height,(centre+vec2(-.5,-.5))/domain.zw,0.).r,
             textureLod(relief_height,(centre+vec2( .5,-.5))/domain.zw,0.).r,
             textureLod(relief_height,(centre+vec2(-.5, .5))/domain.zw,0.).r,
             textureLod(relief_height,(centre+vec2( .5, .5))/domain.zw,0.).r);
          float lowest=min(min(neighbours.x,neighbours.y),min(neighbours.z,neighbours.w));
          float highest=max(max(neighbours.x,neighbours.y),max(neighbours.z,neighbours.w));
          if(abs(highest-lowest-.5)<.03 && abs(p.y-highest)<.03){
             float avg_y=dot(neighbours,vec4(.25));
             // Preserve enough shadow for a half-step to remain legible
             // in a wide, sunlit meadow, especially at convex corners.
             float bias=p.y-avg_y+.045;
             if(cp16_bank_cast==4)bias=min(bias,.185);
             retreat=max(retreat,bias);
          }
       }

    }
    VERTEX.y-=retreat*smoothstep(.04,.38,sun_axis.y);
 }
 relief_corner=0.;
 if(relief_active && (relief_gain.x>0. || relief_show==1))relief_corner=relief_vertex(p,domain);
#endif
#ifdef HOMESTEAD
 across_panel=float((VERTEX_ID>>1)&1);
#endif
}
