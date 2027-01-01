shader_type spatial;
#ifdef CP14_EDGE
render_mode cull_disabled,world_vertex_coords;
#else
render_mode cull_disabled,world_vertex_coords,specular_disabled;
#endif
uniform sampler2D ink:filter_nearest_mipmap,repeat_enable;
uniform sampler2D haze_field:filter_linear_mipmap,repeat_enable;
uniform sampler2DArray relief:filter_nearest_mipmap,repeat_enable;
uniform sampler2D wash_plate:filter_linear_mipmap,repeat_enable;
uniform float plate_scale=.125;
uniform bool aged=false;
uniform bool paved=false;
uniform bool printed=false;
uniform sampler2D bank_rise:filter_linear,repeat_disable;
uniform sampler2D depth_wash:filter_linear,repeat_disable;
uniform vec4 domain;
uniform vec3 lawn;
uniform vec3 shade;
uniform vec3 seed_head;
uniform vec3 loam;
uniform vec3 bedrock;
uniform float ink_strength=1.;
uniform bool sky_sheen=false;
uniform vec3 zenith:source_color;
uniform vec3 haze:source_color;
uniform vec3 sun_axis;
uniform float day;
#include "res://materials/world_map_clouds.gdshaderinc"
uniform vec4 border_sun=vec4(0.);
uniform float low_sun;
uniform float water_clock=-1.;
#ifdef CP14_EDGE
uniform vec4 edge_profiles[4];
uniform vec4 flow_codes;
#ifdef CP14_SOIL
uniform sampler2DArray soil_tiles:source_color,filter_nearest_mipmap,repeat_enable;
uniform float soil_scale=1.;
uniform bool soil_alt=false;
#endif
#endif
#include "res://scenes/dev/world/night_return.gdshaderinc"
float tex(vec2 q){return texture(ink,q/128.).r-.5;}
#define HOMESTEAD
#include "res://scenes/dev/world/county_paving.gdshaderinc"
#include "res://scenes/dev/world/meadow_ink.gdshaderinc"
#include "res://scenes/dev/world/creek_surface.gdshaderinc"
uniform sampler2D lip_pages:filter_nearest,repeat_disable;
varying vec3 loc;
void vertex(){
 if(UV.y>3.5){
    int slot=int(round(UV.y))/4-1;
    UV.y=mod(UV.y,4.);
    if(texelFetch(lip_pages,ivec2(slot,0),0).r<.5)VERTEX.y=CUSTOM0.r;
 }
 loc=VERTEX;
 NORMAL=vec3(0.,1.,0.);
}
void fragment(){
 float d=UV.x;
 float side=round(UV.y);
 vec2 p=loc.xz;
 float t=side<1.5?p.y:p.x;
#ifdef CP14_EDGE
 vec4 route=edge_profiles[int(side)];
 float lane=abs(t-route.x);
 float margin=route.w;
 vec3 wave_face=vec3(0.,1.,0.);
 ROUGHNESS=1.;
 SPECULAR=0.;
#else
 float lane=abs(t-(side<1.5?24.:(side<2.5?-46.:37.)));
 float margin=side<1.5?6.5:6.;
#endif
 float brook=abs(UV2.x);
 vec3 fold=texture(ink,p/716.).rgb-.5;
 float moss=texture(ink,p/64.).r-.5;
 float trees=texture(ink,p/104.).r-.5;
 float brush=texture(haze_field,p*.00027).r-.5;
 float patch=texture(haze_field,p*.00127).r-.5;
 float swale=.53+.7*brush+.4*patch+.41*fold.g+.74*trees;
 vec3 leaf=mix(vec3(.036,.095,.046),vec3(.185,.31,.074),smoothstep(.09,1.,swale));
 leaf*=1.+moss*.8+fold.r*.71;
 vec3 grass=vec3(.164,.32,.051)*(1.+moss*.74+fold.r*.56);
 float bank=smoothstep(5.,16.,min(lane,brook));
 float distance_fade=smoothstep(10.,181.,d);
 vec2 pixel=floor(p*2.)*.5;
 float gravel=texture(ink,pixel/81.).r-.5;
 float bankline=1.-smoothstep(8.2,9.7,brook+.87*moss+.7*fold.r);
 float shallows=brook+.64*gravel+.66*fold.r;
#ifdef CP14_EDGE
 bankline=1.-smoothstep(margin+1.7,margin+3.2,brook+.87*moss+.7*fold.r);
#endif
 vec3 close_leaf=vec3(.032,.181,.035)*(1.+moss*.67+patch*.5+trees*.44);
 vec3 rust=vec3(.308,.116,.045)*(1.+gravel*.41);
 float fern=smoothstep(.23,.52,brush*.84+patch*.59+.41*fold.r);
 leaf=mix(leaf,mix(close_leaf,rust,fern),.87*(1.-distance_fade));
 vec3 opening=mix(grass,vec3(.312,.295,.058)*(1.+moss*.57),.48+.39*brush);
 ALBEDO=mix(grass,leaf,bank);
 ALBEDO=mix(ALBEDO,opening,smoothstep(.13,.87,UV2.y+.37*patch));
 ALBEDO*=1.+.21*smoothstep(0.,1.,UV2.y)*(1.-distance_fade);
 vec3 gravel_tone=mix(vec3(.137,.058,.032),vec3(.262,.187,.11),smoothstep(-.18,.43,gravel+.44*moss));
 ALBEDO=mix(ALBEDO,gravel_tone,bankline);
#ifdef CP14_EDGE
 bool road=lane<route.y+1.;
#else
 bool road=paved && lane<(side<1.5?6.:5.);
#endif
 float local=printed ? 1.-smoothstep(48.,185.,d) : 0.;
 if(road || local>0.){

   vec4 marks16=texture(ink,p*.125)-.5;
   float grain=marks16.r;
   float detail=1.-smoothstep(.064,.28,length(fwidth(p)));
   float mottled=tex(p*4.);
   vec2 center=(floor(p*16.)+.5)/16.;
   float broad=texture(wash_plate,(center+vec2(.42*mottled,.35*grain))*(.55/128.)).r-.5;
   float patchwork=texture(wash_plate,(center+vec2(broad,mottled)*.71)*(.104/128.)).r-.5;
   float variation=grain*.112+mottled*.132+broad*.115+patchwork*.135;
   float bottom=brook-margin+(shallows-brook)*smoothstep(52.,155.,d);
   bool turf=!road && bottom>0.;
   float sheet=turf?float(textureSize(relief,0).z-1):0.;
   vec4 plate=texture(relief,vec3(p*plate_scale,sheet))-vec4(.502);
   vec3 dye=vec3(.397,.401,.394);
   if(turf){
      float island=clamp(patchwork*.92+broad*.64+.29*mottled,-.59,.59);
      float bloom=smoothstep(-.29,.41,island+.29*plate.a+.18*plate.r);
      float wood=1.-smoothstep(.12,.91,UV2.y+.28*island+.14*plate.r);
      dye=mix(mix(lawn,seed_head,.45*bloom),shade,wood);
      dye=mix(dye,loam,smoothstep(.08,.49,island+.42*plate.g)*.48*wood);
      dye=paint_turf(dye,plate.r*(.59+.73*bloom),island);
      float sand=smoothstep(-.27,.39,broad*.49+patchwork*.86+mottled*.38);
      vec3 bar=mix(vec3(.419,.352,.284),vec3(.577,.474,.331),sand);
      bar=paint_loam(bar,plate.g*.56)+detail*marks16.g*vec3(.53,.48,.375);
      dye=mix(bar,dye,smoothstep(1.2,4.4,bottom+.64*island+.49*mottled));
      variation=grain*.027+mottled*.073+broad*.091+patchwork*.112;
   }else if(!road){
      // Match the bearing and depth shelves of the two surveyed mouths.
#ifdef CP14_EDGE
      float code=flow_codes[int(side)];
#else
      float code=side<1.5?(UV2.x<3.5?41.:40.):(UV2.x<3.?54.:53.);
#endif
      float bearing=(code-1.)*(6.2831853/62.)-3.141593;
      vec2 drift=vec2(cos(bearing),sin(bearing))*.89;
      float ripple=.88*moving_water(water_clock>=0.?water_clock:TIME,p,drift);
      // Read the last depth profile at the matching cross-stream location.
      // Remap in the direction of the bend instead of stretching the survey.
#ifdef CP14_EDGE
      vec2 tail=vec2(route.z+UV2.x,domain.y+(side<2.5?.5:domain.w-.5));
#else
      vec2 tail=side<1.5?vec2(domain.x,UV2.x-258.5):vec2(UV2.x+828.,domain.y+domain.w);
#endif
      vec2 uv=((floor(tail*16.)+.5)/16.+vec2(mottled,grain)*.157-domain.xy)/domain.zw;
      float bed=clamp(textureLod(depth_wash,uv,0.).b,.56,.917);
      float shallow=1.-smoothstep(.558,.935,bed+.033*plate.g+.021*tex(p*.5));
      shallow=mix(shallow,smoothstep(-4.2,.31,bottom-.33*plate.g+.18*grain),smoothstep(1.,14.,d));
#ifdef CP14_EDGE
      vec3 eye=normalize(PROJECTION_MATRIX[3].w>.5?INV_VIEW_MATRIX[2].xyz:CAMERA_POSITION_WORLD-loc);
#else
      vec3 eye=normalize(CAMERA_POSITION_WORLD-loc);
#endif
      float path_depth=mix(max(.35,(bed*255.-128.)/68.-.05),mix(2.25,.45,shallow),smoothstep(1.,14.,d));
      dye=clear_reach?reach_bed(1.-abs(eye.y),path_depth,ripple,mottled,detail):
         bed_color(1.-abs(eye.y),ripple,shallow,mottled,grain,detail,marks16);
      float foam=smoothstep(.28,.46,ripple)*(.12+.21*shallow);
      if(clear_reach)foam*=.19;
#ifdef CP14_EDGE
      // Keep the broken glints, not just the ripple phase, across the seam.
      if(plunge_water)foam+=.18*smoothstep(.31,.48,ripple+.28*mottled)*smoothstep(.0,.29,grain);
      ROUGHNESS=.51+.08*shallow+(quiet_water?.056*shallow:0.);
      SPECULAR=(.205-.114*stream_mist)*(1.-(wave_angle>0.?.35:0.)*low_sun)*(1.-.65*pool_night);
#endif
      dye=mix(dye,vec3(.826,.862,.765),foam);
      if(sky_sheen){
         vec3 ray=eye*vec3(-1.,1.,-1.);
         float rake=1.-clamp(ray.y,0.,1.);
         ray.xz+=vec2(ripple,tex(p*.5))*.082;
         ray.y+=.129*ripple+.04*grain;
         float fresnel=rake*rake*rake;
#ifdef CP14_EDGE
         if(wave_angle>0.){
            vec2 sweep=center*vec2(1.8,6.7)+(water_clock>=0.?water_clock:TIME)*(128./3600.)*vec2(5.,-29.);
            vec2 wave=textureLod(wash_plate,sweep/128.,0.).rg-.5;
            float visibility=1.-smoothstep(.10,.54,length(fwidth(p)));
            vec2 slope=wave_angle*visibility*(1.-foam)*(vec2(.41,1.)*wave.gr+.29*vec2(mottled,ripple));
            wave_face=normalize(vec3(slope.x,1.,slope.y));
            float crest=dot(ray.xz,slope);
            ray.y+=crest*.5-low_sun*(.068*ripple+.029*grain);
            fresnel=clamp(fresnel*(1.+crest*2.85),.0,1.);
         }
#endif
         float sky=mix(open_sky(ray,loc),smoothstep(-.085,.09,ray.y-.09),smoothstep(2.,26.,d));
         EMISSION=local*river_light(ray,sky,fresnel,foam,shallow,dye);
      }
      variation=grain*.029+ripple*.135+tex(p*.097)*.15;
      if(clear_reach)variation*=.36;
#ifdef CP14_EDGE
   }else{
      dye=lane<route.y?vec3(.384,.415,.454):vec3(.63,.60,.54);
      variation*=.38;
#else
   }else if(lane<4.){
      county_surface(loc,1.,grain,broad,mottled,patchwork,detail,marks16,plate,dye,variation);
   }else{
      float bed=.722*(.56+.44*smoothstep(-.3,.25,broad+patchwork*.4+.34*mottled));
      float pocket=smoothstep(-.17,.32,patchwork+broad*.81+.35*plate.a);
      vec3 shell=mix(vec3(.413,.416,.436),vec3(.675,.584,.456),clamp(.54+marks16.a*2.+broad*.43,0.,1.));
      shell+=marks16.g*vec3(.53,.48,.375);
      float rock=detail*smoothstep(.014,.082,abs(marks16.g)+abs(marks16.a)*.58);
      dye=mix(vec3(.543,.485,.403)+plate.g*.2,shell,rock*min(1.,.31+.66*bed+.21*pocket));
      variation*=1.-.51*detail;
#endif
   }
   vec3 surface=pow(max(vec3(.02),dye*(1.+variation)),vec3(2.2));
#ifdef CP14_EDGE
   if(road){
      // Match the two striping profiles in cp14/mill_road.gd.
#ifdef CP14_SOIL
      surface=texture(soil_tiles,vec3(p*soil_scale,lane<route.y?8.:7.)).rgb;
#endif
      float footprint=max(.0001,fwidth(t));
      float edge=footprint*.5;
      vec2 offset=abs(vec2(lane-.147,lane-(side<1.5?3.206:2.79)));
      vec2 width=vec2(.0555,.0545);
      vec2 lines=clamp((min(offset+edge,width)-max(offset-edge,-width))/footprint,0.,1.);
      surface=mix(surface,vec3(.73,.434,.063),lines.x);
      surface=mix(surface,vec3(.768,.73,.63),lines.y);
   }
#ifdef CP14_SOIL
   // Read only the categorical last cell. Keep world-space pixels and fade
   // into the broad background palette before narrow clearings become stripes.
   if(turf && d<14.){
      vec2 sample_at=p;
      if(margin>0.)sample_at.x=route.z+UV2.x;
      vec2 cell=clamp(floor(sample_at-domain.xy),vec2(0.),domain.zw-1.);
      int k=int(round(texelFetch(depth_wash,ivec2(cell),0).r*255.));
      float tile=soil_alt?1.:0.;
      if(k==1)tile=4.;
      if(k==2)tile=12.;
      if(k==3)tile=11.;
      if(k==5)tile=10.;
      if(k==15)tile=6.;
      vec3 rim=texture(soil_tiles,vec3(p*soil_scale,tile)).rgb;
      if(k==15)rim*=vec3(.845,.92,1.03);
      surface=mix(rim,surface,smoothstep(.7,14.,d*(1.+.45*patchwork+.24*mottled)));
   }
#endif
#endif
   ALBEDO=mix(ALBEDO,surface,road?1.:local);
   if(!road)EMISSION+=sky_return(surface)*local*(turf?1.:.45);
 }else if(!paved && lane<5.7){
   ALBEDO=vec3(.178,.153,.108);
   if(lane<4.){
     ALBEDO=vec3(.087,.083,.082);
     if(lane<.21)ALBEDO=vec3(.69,.451,.091);
     if(abs(lane-3.51)<.07)ALBEDO=vec3(.66);
   }
   ALBEDO*=1.+moss*.56;
 }
#ifdef CP14_EDGE
 shallows+=6.3-margin;
#endif
 if(shallows<6.3 && local<1.){
   float shallow=smoothstep(3.71,6.11,shallows);
   float rake=1.-abs(normalize(CAMERA_POSITION_WORLD-loc).y);
   float sheen=smoothstep(.24,.86,rake+moss*.27);
   vec3 dye=mix(vec3(.122,.321,.333),vec3(.385,.578,.481),shallow);
   dye=mix(dye,vec3(.531,.706,.773),sheen*.69);
   dye=mix(dye,vec3(.48,.42,.293)+gravel*.35,shallow*(.55-.36*sheen));
   ALBEDO=mix(ALBEDO,pow(dye*(1.+moss*.17+fold.r*.16),vec3(2.2)),1.-local);
 }
#ifdef CP14_EDGE
 vec3 face=(road || printed)?wave_face:vec3(.03,1.,.05);
#else
 vec3 face=(road || printed)?vec3(0.,1.,0.):vec3(.03,1.,.05);
#endif
 vec3 grad=cross(dFdx(loc),dFdy(loc));
 if(printed && d<6. && abs(grad.y)<.51*length(grad)){
    // Project upright cuts into the same 16 px/m earth and shale print.
    face=normalize(grad);
    if(dot(face,CAMERA_POSITION_WORLD-loc)<0.)face=-face;
    vec2 wall=vec2(p.x+p.y,loc.y);
    vec4 seam=texture(relief,vec3(wall*plate_scale,0.))-vec4(.502);
    float down=mod(-loc.y+.00002,.5);
    float drop=floor(down*16.)*.0625;
    vec3 clay=paint_loam(loam,seam.g);
    float shelf=tex(wall*4.);
    vec3 soil=mix(clay,paint_shale(bedrock,seam.b),.2+.22*shelf);
    soil*=.78+.16*smoothstep(.16,.46,down);
    float drape=.09375+floor((seam.a+.46)*4.)*.0625+.076*shelf;
    vec3 sod=paint_turf(mix(shade,lawn,clamp(UV2.y,0.,1.)),seam.r,patch);
    if(brook<9.4)soil=mix(vec3(.392,.325,.241)+seam.g*.31,paint_shale(bedrock,seam.b),.44);
    else if(drop<drape)soil=.88*sod;
    else if(drop<drape+.07)soil*=.74;
    ALBEDO=pow(max(vec3(.02),soil),vec3(2.2));
    EMISSION=sky_return(ALBEDO);
 }
 NORMAL=normalize(mat3(VIEW_MATRIX)*face);
 ALBEDO*=1.-smoothstep(0.,120.,d)*.25;
 // Continue the survey's diffuse shade across the lip. Keep sky and river emission.
 if(!IN_SHADOW_PASS && clouds_enabled && border_sun.w>0. && d<185.){
    float direct=border_sun.w*smoothstep(-.07,.53,dot(face,border_sun.xyz));
    ALBEDO*=mix(1.,world_cloud_shade(loc),direct*local);
 }
#ifndef CP14_EDGE
 ROUGHNESS=1.;
#endif
}
