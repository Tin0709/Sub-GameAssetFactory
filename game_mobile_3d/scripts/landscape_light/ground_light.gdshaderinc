// Local relief lighting for metre-grid maps. A = all switches off.
// height is in world metres. region.xy is a snapped origin, z inverse span.
uniform sampler2D relief_height : filter_nearest, repeat_disable;
uniform sampler2D relief_contact : filter_linear, repeat_disable;
uniform vec3 relief_region;
uniform vec4 relief_gain; // voxel sky, contact, material transition, bounce
uniform bool relief_active=false;
uniform int relief_show=0;
uniform float relief_quality=0.;
varying float relief_corner;

float relief_vertex(vec3 at,vec4 bounds){
 // Every real terrain corner sees the four adjacent columns. No occlusion
 // at the upper lip. Single diagonal, step and inside corner are distinct.
 vec2 q=round(at.xz)-bounds.xy;
 vec4 h=vec4(textureLod(relief_height,(q+vec2(-.5,-.5))/bounds.zw,0.).r,
             textureLod(relief_height,(q+vec2(.5,-.5))/bounds.zw,0.).r,
             textureLod(relief_height,(q+vec2(-.5,.5))/bounds.zw,0.).r,
             textureLod(relief_height,(q+.5)/bounds.zw,0.).r);
 vec4 occupied=smoothstep(vec4(.15),vec4(.56),h-at.y);
 return min(1.,dot(occupied,vec4(.35))+.18*step(.95,max(max(h.x,h.y),max(h.z,h.w))-at.y));
}

float creek_chip(vec2 v){
 uvec2 key=uvec2(ivec2(v));
 uint s=key.x*1597334677u ^ key.y*3812015801u;
 s=(s^(s>>16u))*2246822519u;
 return float((s^(s>>13u))&1023u)/1023.;
}

uniform int cp16_folds=2;
vec4 relief_kind(vec2 center,vec4 bounds){
 int id=int(round(textureLod(survey,(center-bounds.xy)/bounds.zw,0.).r*255.));
 bool trail=id==9 || id==10 || id==28;
 bool green=id<3 || id==13 || (id>=20 && id<28) || (cp16_folds>0 && (id==16 || id==18 || id==19));
 return vec4(float(trail),float(green),float(id==2),float(id==1));
}

// At 16 px per metre, merge 2-5 pixel clods into broken shelves at the
// shoulder. Read land use next door. No asphalt invasion or screen noise.
vec3 relief_paint(vec3 base,vec2 at,int kind,vec4 bounds,float width,float root_occlusion){
 bool path=kind==9 || kind==10;
 bool crop=cp16_folds>0 && (kind==16 || kind==18);
 bool apron=cp16_folds>0 && kind==19;
 bool is_grass=kind<=2 || kind==13 || crop || apron;
 bool shoulder=kind==11 || kind==3 || kind==5;
 if(!path && !is_grass && !shoulder)return base;
 vec2 cell=floor(at);
 vec2 px=floor(at*16.);
 vec2 center=(px+.5)/16.;
 vec2 d=center-cell-.5;
 float grain=creek_chip(px)-.5;
 float sand=creek_chip(floor(px/2.+.36))-.5;
 float flake=creek_chip(floor(px/vec2(4.,3.)+.25*sand))-.5;
 float chip_tint=textureLod(wash_plate,center/64.,0.).r-.5;
 float bed=textureLod(wash_plate,(center+vec2(8.5,11.75))/213.,0.).r-.5;
 float cut=.15*sand+.25*flake+.056*grain+.77*chip_tint;
 vec2 side=sign(d);
 vec4 vote=relief_kind(cell+.5+vec2(side.x,0.),bounds)*abs(d.x)*(1.-abs(d.y))+
           relief_kind(cell+.5+vec2(0.,side.y),bounds)*abs(d.y)*(1.-abs(d.x))+
           relief_kind(cell+.5+side,bounds)*abs(d.x*d.y);
 float accent=.20*grain+.44*sand+.58*flake+1.3*chip_tint;
 float sunspot=smoothstep(.005,.27,bed+accent*.14);
 vec3 turf=mix(vec3(.069,.165,.036),vec3(.235,.34,.063),sunspot);
 vec3 earth=mix(vec3(.18,.112,.063),vec3(.384,.247,.128),clamp(.52+.46*accent+.53*bed,0.,1.));
 vec3 ore=mix(vec3(.297,.22,.159),vec3(.47,.39,.28),sand+.5);
 float pebble=smoothstep(.255,.44,sand+.14*grain-.28*flake+.48*chip_tint);
 vec3 next=base;
 if(is_grass){
   // Feather adjoining forest, pasture and hay using the actual tile
   // from the other side. Perturb one shared boundary on a 16 px/m grid.
   float self_weight=(1.-abs(d.x))*(1.-abs(d.y));
   vec2 soil=vote.zw+self_weight*vec2(float(kind==2),float(kind==1));
   float wild=clamp(soil.x+soil.y,.0,1.);
   bool own_wild=kind==1 || kind==2;
   float field=vote.y+self_weight;
   float other=own_wild?max(.0,field-wild):wild;
   if(other>.004){
     float swing=clamp(cut,-.26,.26)*smoothstep(.0,.23,other);
     float blend=smoothstep(.015,.985,wild/field+swing);
     float tile=own_wild?0.:(soil.x>soil.y?12.:4.);
     vec3 neighbor=textureLod(soil_tiles,vec3(center*soil_scale,tile),0.).rgb;
     base=mix(base,neighbor,own_wild?1.-blend:blend);
   }
   vec3 cool=mix(vec3(.43,.65,.91),vec3(1.06,.97,.85),sunspot);
   next=base*mix(cool,vec3(1.),kind==13?.68:.08)*(1.+.21*accent);
   float tongue=smoothstep(.13,.49,vote.x+cut)*smoothstep(.005,.135,vote.x);
   next=mix(next,mix(earth,ore,pebble*.52),tongue);
   // Treat field margins and trimmed grass as permeable borders. Keep the
   // centre of each cultivated field distinct from the wild verge.
   if(cp16_folds>0 && (kind==13 || crop || apron)){
      float shelter=smoothstep(.06,.36,other+.5*vote.x);
      float wave=textureLod(wash_plate,(center+vec2(42.,7.))/365.,0.).r-.5;
      float mixed=smoothstep(-.15,.22,bed+.7*wave+accent*.10);
      vec3 cool_sod=vec3(.65,.91,.99);
      vec3 ripe_sod=vec3(1.22,1.04,.90);
      vec3 ground=mix(cool_sod,ripe_sod,mixed);
      if(apron){
         float gap=smoothstep(.095,.52,vote.x+cut*.8);
         next=mix(base*ground,mix(turf,earth,gap),.63+.14*accent);
         next=mix(next,earth,.75*gap);
      }else{
         float share=kind==13?.56+.34*shelter:.79;
         if(cp16_folds>=2){
            // A second scale follows the meadow. Repeated irregular shade
            // is broken by shelves, roots and warm straw on open ground.
            float tuft=creek_chip(floor(px/vec2(8.,6.)+.65*flake));
            float spread=smoothstep(-.12,.22,bed+.58*wave+.19*flake+.32*chip_tint+.19*(tuft-.5));
            ground=mix(vec3(.52,.86,.98),vec3(1.26,1.03,.81),spread);
            if(kind==18)ground=mix(vec3(.45,.75,1.13),vec3(1.18,1.06,.88),spread);
            if(kind==16)ground*=mix(vec3(.98,.82,.8),vec3(1.),spread);
            float moss=smoothstep(.08,.56,vote.x+cut*.81+.14*(tuft-.5));
            moss*=max(smoothstep(.001,.12,vote.x),.31*smoothstep(.02,.23,root_occlusion));
            next=mix(next,mix(earth,ore,pebble*.4),moss);
         }
         next*=mix(vec3(1.),ground,share);
      }
   }
 }else if(path){
   next=mix(base,earth,.63);
   next=mix(next,ore,pebble*(.21+smoothstep(.04,.27,vote.y)*.50));
   float moss=smoothstep(.13,.53,vote.y-cut)*smoothstep(.006,.135,vote.y);
   next=mix(next,turf*(1.+.33*accent),moss);
 }else{
   next=kind==11?mix(base,mix(earth,ore,pebble)*vec3(.89,.92,1.08),.78):base;
   next=mix(next,earth,.74*smoothstep(.015,.45,vote.x+cut)*smoothstep(.005,.15,vote.x));
   next=mix(next,turf,.82*smoothstep(.11,.58,vote.y-cut)*smoothstep(.005,.19,vote.y));
   next*=1.+.19*accent;
 }
 // Group a little straw around rocks and on dry turf. The deep
 // greens of cultivated lawns stay quiet. Reuse the existing contact
 // lookup for material wear, with no second shadow.
 if((is_grass || path) && width<.21){
   float wear=smoothstep(.064,.46,root_occlusion);
   float dry=smoothstep(.35,.66,base.r/max(.001,base.g));
   float mass=creek_chip(floor(px/vec2(6.,5.)));
   float bare=creek_chip(floor((px+3.*mass)/vec2(31.,23.)));
   float depth=.58*mass+.42*bare+.72*chip_tint+.32*sand-.19*bed;
   float litter=smoothstep(.67,.88,depth+wear*.17);
   if(is_grass){
     vec3 straw=mix(vec3(.21,.147,.064),vec3(.353,.325,.105),mass);
     next=mix(next,next*vec3(.67,.53,.46),wear*.63);
     next=mix(next,straw,litter*(.25*dry+.28*wear));
   }else{
     vec3 shale=mix(vec3(.172,.135,.088),vec3(.345,.291,.173),bare);
     next=mix(next,shale,litter*.59);
   }
 }
 return mix(base,next,relief_gain.z*(1.-smoothstep(.065,.21,width)));
}

vec2 relief_read(vec3 at,vec3 face,float corner){
 vec2 rel=(at.xz-relief_region.xy)*relief_region.z;
 vec2 f=min(rel,1.-rel);
 float local=textureLod(relief_contact,rel,0.).r*smoothstep(.012,.13,min(f.x,f.y));
 float sky=0.;
 if(face.y>.78 && (corner>.0001 || relief_quality>.5)){
    vec2 cell=floor(at.xz)+.5;
    vec2 delta=at.xz-cell;
    vec2 edge=.5-abs(delta);
    vec2 uv=cell-domain.xy;
    vec2 side=sign(delta);
    float hx=textureLod(relief_height,(uv+vec2(side.x,0.))/domain.zw,0.).r;
    float hz=textureLod(relief_height,(uv+vec2(0.,side.y))/domain.zw,0.).r;
    vec2 near_step=smoothstep(vec2(.16),vec2(.53),vec2(hx,hz)-at.y);
    vec2 weight=near_step*pow(1.-smoothstep(vec2(0.),vec2(.455),edge),vec2(2.));
    sky=clamp(.69*max(weight.x,weight.y)+.31*min(weight.x,weight.y),0.,1.);
    if(relief_quality>.5){
      float hdiag=textureLod(relief_height,(uv+side)/domain.zw,0.).r;
      float diag=smoothstep(.18,.54,hdiag-at.y)*(1.-smoothstep(.0,.395,length(edge)));
      sky=max(sky,.45*diag);
    }
 }else if(abs(face.y)<.35){
    float base=textureLod(relief_height,(at.xz+face.xz*.09-domain.xy)/domain.zw,0.).r;
    sky=(1.-smoothstep(.0,.32,max(.0,at.y-base)))*min(1.,corner*2.);
 }
 // Low bright edges stay bright. No dark rim outside a convex ledge.
 return vec2(sky,local*max(0.,face.y));
}

