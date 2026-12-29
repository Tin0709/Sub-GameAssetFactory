shader_type sky;
uniform vec3 zenith:source_color;
uniform vec3 haze:source_color;
uniform vec3 sun_axis;
uniform float day;
uniform float basin=0.;
uniform float valley_blend=0.;
uniform vec3 valley_air=vec3(0.);
uniform float moon=0.;
uniform float stars=0.;
uniform float low_sun=0.;
uniform float hollows=0.;
uniform float horizon_dip=0.;
uniform bool forest_irradiance=false;
uniform vec3 center;
uniform vec3 vertical;
uniform vec3 horizontal;
// Two adjacent cells must evaluate their shared corner identically. Keep
// the integer lattice exact until after the dot, before the sine hash.
float hash21(vec2 v){
 int phase=int(v.x)*1642+int(v.y)*7213;
 return fract(sin(float(phase)*.01)*1478.14);
}
float mist(vec2 uv){
 vec2 cell=floor(uv);
 vec2 s=smoothstep(vec2(0.),vec2(1.),fract(uv));
 return mix(mix(hash21(cell),hash21(cell+vec2(1.,0.)),s.x),
 mix(hash21(cell+vec2(0.,1.)),hash21(cell+1.),s.x),s.y);
}
// Equal apparent angular radius over a stereographic hemisphere. The kernel
// widens at small resolutions and conserves energy as a point moves between pixels.
vec3 starlight(vec3 dir,float coverage,float facing){
 float elev=max(dir.y,0.);
 vec2 uv=dir.xz*48./(1.+elev);
 vec2 cell=floor(uv);
 vec3 h=fract(cell.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 vec3 s=fract((h.xxy+h.yzz)*h.zyx);
 vec2 diff=(fract(uv)-.16-s.xy*.68)*(1.+elev)/48.;
 float r2=dot(diff,diff);
 float mass=smoothstep(.695,1.,s.z);
 float core=.00043+.00069*mass*mass;
 float dx=length(dFdx(dir));
 float dy=length(dFdy(dir));
 float sigma=core*core+.14*max(dx*dx,dy*dy);
 float point=core*core/sigma*exp(-.5*r2/sigma);
 float air=smoothstep(.135,.48,elev)*(1.-smoothstep(.48,.708,coverage));
 float light=mass*(.15+.54*mass*mass)*air*(1.-smoothstep(.929,.999,facing));
 return mix(vec3(.54,.76,1.),vec3(1.,.885,.685),s.y*s.y)*point*light;
}
void sky(){
 vec3 v=EYEDIR;
 float sky_pixel=clamp(fwidth(v.y),.001,.012);
 float y=max(v.y,0.);
 float glow=pow(max(dot(sun_axis,v),0.),18.);
 vec3 color=mix(haze,zenith,smoothstep(0.,.74,pow(y,.7)));
 vec2 cloud=round((v.xz*1.6/(y+.12))*65.)/65.;
 float a=mist(cloud)*.58+mist(cloud*2.7)*.32+mist(cloud*6.)*.1;
 color=mix(color,haze*1.37,smoothstep(.55,.76,a)*.68*smoothstep(.01,.17,y));
 float solar=smoothstep(.15,.34,day);
 color+=vec3(1.,.78,.49)*solar*day*(glow*.48+smoothstep(.99978,.99996,dot(sun_axis,v))*2.1);
 // A single light supplies the inherited directional key in both phases.
 float facing=clamp(dot(sun_axis,v),0.,1.);
 float halo=pow(facing,64.);
 color+=vec3(1.,.49,.2)*solar*low_sun*(glow*.18+halo*.47);
 color+=vec3(.62,.78,1.)*moon*(.082*glow+.12*halo+.93*smoothstep(.99984,.99996,facing));
 if(stars>0. && !AT_CUBEMAP_PASS){
    color+=stars*starlight(v,a,facing*moon);
 }
 // Perspective sky for high flights. The successive valley folds are
 // closer to the camera and sink faster than the most distant silhouette.
 float dip=AT_CUBEMAP_PASS?0.:horizon_dip;
 float ridge=.038+.078*mist(floor(v.xz*124.)*.05)+.023*mist(floor(v.xz*256.)*.24);
 if(v.y<ridge)color=haze*vec3(.62,.683,.76);
 if(v.y<ridge*.6+.032*mist(floor(v.xz*380.)*.06))color=haze*vec3(.4,.495,.544);
 // Return distant ridges to the same air as the terrain, with a
 // broader pool of light below the sun instead of a flat silhouette.
 float foot=1.-smoothstep(.016,ridge*.91,v.y);
 vec3 source=valley_air+vec3(1.,.76,.49)*day*glow*.17;
 color=mix(color,source,foot*valley_blend);
 // A sky silhouette at infinity, not extra playable terrain. Keep the
 // existing scattering colour at the lower seam and light-facing slopes.
 if(dip>0.)color=mix(color,mix(haze,source,.58),smoothstep(0.,.067,dip)*(1.-smoothstep(.068,.158,v.y)));
 if(hollows>0. && !AT_CUBEMAP_PASS && v.y<.23 && v.y>-.16-dip){
    vec2 ray=v.xz/max(.01,length(v.xz));
    vec2 steps=floor(ray*428.)/428.;
    float sweep=mist(steps*4.65+vec2(4.,17.));
    float saddle=mist(steps*12.73+vec2(9.,6.));
    float canopy=mist(steps*88.7);
    float crown=hash21(floor(ray*517.));
    float far_top=.071+.108*sweep+.024*saddle+.005*canopy;
    float mid_top=.036+.053*saddle+.04*(1.-sweep)+.008*canopy+.003*crown;
    float near_top=.011+.048*mist(steps*9.31)+.015*canopy+.006*crown;
    float border=sky_pixel;
    float folded=v.y+dip;
    far_top-=.36*dip;
    mid_top-=.59*dip;
    near_top-=.83*dip;
    float back=1.-smoothstep(far_top-border,far_top+border,v.y);
    float mid=1.-smoothstep(mid_top-border,mid_top+border,v.y);
    float front=1.-smoothstep(near_top-border,near_top+border,v.y);
    float toe=hollows>2.5?smoothstep(-.032,.091,folded):smoothstep(-.128,.021,v.y);
    vec3 ink=source*mix(vec3(.68,.807,.95),vec3(1.),glow*.64);
    vec3 ridge_air=mix(source,ink,.32+.46*smoothstep(.015,far_top+.36*dip,v.y+.36*dip));
    ridge_air=mix(ridge_air,ink*vec3(.92,.95,.98),mid*(.47+.44*toe));
    ridge_air=mix(ridge_air,ink*vec3(.62,.8,.8),front*(.46+.48*toe));
    if(hollows>2.5){
       // Return to the valley colour below the crest. At low sun the
       // forward-scattering highlight on terrain is broader than the disc.
       vec3 foot_air=valley_air+vec3(1.,.61,.31)*solar*day*low_sun*pow(facing,7.)*.28;
       if(forest_irradiance)foot_air=valley_air;
       vec3 far_air=mix(foot_air,ridge_air,toe);
       color=mix(color,far_air,back*.95*smoothstep(-.158,-.08,folded));
       if(forest_irradiance)color=mix(valley_air,color,smoothstep(-.036,.052,folded));
       // The final, low wooded spurs are partly hidden by the fog line.
       // Fade back to the very same scatter as distant terrain at the toe.
       // From high up we see over the nearest trees. Fill the dip with
       // two intermediate forested folds, still returning to the same
       // extinction colour at the far clipping plane. No extra fog pass.
       if(forest_irradiance && dip>.009 && folded<.105){
          float flight=smoothstep(.009,.128,dip);
          float cover=mist(steps*7.83+vec2(-14.,4.));
          float valley=smoothstep(.049,.20,dip);
          float lip=folded+.003+.25*dip*valley;
          float shoulder=.031+.052*cover+.008*canopy+.005*crown;
          float spur=.004+.028*sweep+.013*(1.-saddle)+.008*canopy+.003*crown;
          // At the sides of the frame, terrain reaches higher up the sky.
          vec2 span=SCREEN_UV-.5;
          float taper=smoothstep(.043,.26,dot(span,span));
          float depth=smoothstep(-.03,.065,lip-.32*dip*taper);
          float edge=1.-smoothstep(shoulder-border,shoulder+border,lip);
          float forest=1.-smoothstep(spur-border,spur+border,lip);
          vec3 pine=valley_air*vec3(.22,.47,.46);
          vec3 shade=mix(valley_air,pine,.52+.42*forest);
          color=mix(color,shade,flight*depth*(.59*edge+.4*forest));
       }
       if(basin>0.){
          float spur=.003+.046*mist(steps*6.4+vec2(-5.,6.))+.012*canopy+.004*crown;
          float gaps=mist(steps*3.83+vec2(6.,18.));
          float rise=smoothstep(-.012,.056+.036*gaps,folded);
          float woods=1.-smoothstep(spur-border-.003,spur+border,folded);
          vec3 dusk=valley_air*vec3(.49,.68,.58);
          color=mix(color,dusk,basin*rise*woods*(.9-.52*gaps));
       }
    }else{
       color=mix(color,ridge_air,back*toe*(hollows>1.5?.94:.59));
    }
 }
 // Match the original Forest first-order irradiance field. Distant hills
 // and the moon belong only to the view, not the diffuse environment.
 if(AT_CUBEMAP_PASS && forest_irradiance){
    color=center+vertical*v.y+horizontal*dot(v.xz,vec2(.616,-.788));
 }
 COLOR=color;
}
