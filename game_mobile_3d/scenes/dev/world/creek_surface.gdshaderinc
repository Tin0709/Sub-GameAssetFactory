// Conservative angular horizon, not a second rendered view. Rising
// distances keep the footprint compact on mobile. The first 3 samples
// keep narrow streams sheltered, the last two pick up the far shore.
float open_sky(vec3 ray,vec3 pos){
 float crest=-1.;
 float step_m=2.;
 for(int i=0;i<6;i++){
    vec2 uv=(pos.xz-domain.xy+ray.xz*step_m)/domain.zw;
    float h=textureLod(bank_rise,uv,0.).r;
    crest=max(crest,(h-pos.y)/step_m);
    step_m*=1.96;
 }
 return smoothstep(-.085,.09,ray.y-crest);
}
// Screen-space water colour and continuous ripples in metres. Incoming
// rays and visibility come from the actual bank or its distant silhouette.
float moving_water(float clock,vec2 plane,vec2 drift){
   float phase=fract(clock*.295);
   vec2 scale=vec2(1.85,5.5);
   float ripple=mix(tex((plane-drift*phase)*scale),
                    tex((plane-drift*fract(phase+.5))*scale),abs(phase*2.-1.));
   return ripple;
}
vec3 bed_color(float grazing,float ripple,float shallow,float mottled,float grain,float detail,vec4 marks16){
   float sheen=smoothstep(.18,.94,grazing+ripple*.24);
   vec3 dye=mix(vec3(.122,.321,.333),vec3(.385,.578,.481),shallow);
   dye=mix(dye,vec3(.531,.706,.773),sheen*.69);
   // A gravel bed shows through the shallows. A calm oxbow carries
   // fewer froth streaks than the drop at a moving reach.
   float gravel=smoothstep(-.22,.43,mottled+.42*grain);
   vec3 under=vec3(.416,.39,.256)+vec3(.245,.254,.237)*gravel;
   under+=detail*marks16.g*vec3(.56,.52,.46);
   dye=mix(dye,under,shallow*(.55-.36*sheen));
   return dye;
}
// Deeper channels pick up the colour of the valley rather than the
// high blue moon. Keep wave and foam markings visible on still evenings.
uniform float stream_mist=0.;
uniform float moon_return=0.;
uniform float wave_angle=0.;
vec3 river_light(vec3 ray,float sky,float fresnel,float foam,float shallow,inout vec3 dye){
      // The shared light axis switches to the moon at dusk. Fade only
      // directional sunlight, keeping the sky tint and water body continuous.
      float solar=low_sun*smoothstep(.15,.34,day);
      float warmth=smoothstep(.17,1.,dot(ray,sun_axis))*solar;
      vec3 light=mix(haze,zenith,smoothstep(.0,.63,ray.y));
      light=mix(light,vec3(1.,.66,.37),warmth*.61);
      if(wave_angle>0. && low_sun>0.){
         float raked=low_sun*day*(.17+.83*smoothstep(.02,.43,fresnel));
         light=mix(light,vec3(.19,.48,.57),raked*.64);
         dye*=1.-.53*raked;
         light+=raked*vec3(.04,.27,.26);
      }
      float tint=(.062+.523*fresnel)*(1.-foam)*(1.-.39*shallow);
      vec3 result=light*tint*sky*(.23+.61*day);
      dye*=1.-tint*(.45-.09*sky);
      dye=mix(dye,dye*vec3(1.12,.96,.45),stream_mist);
      result=mix(result,result*vec3(1.12,1.05,.59)+vec3(.003,.005,.006)*sky,stream_mist);
      if(wave_angle>0. && low_sun>0.){
         // Only sun-facing facets just inside the angular horizon can glint.
         vec3 delta=(normalize(ray)-sun_axis)*vec3(1.,.62,1.);
         float dist2=dot(delta,delta);
         float scatter=.20*(1.-smoothstep(.0,.019,dist2))+
                       .89*(1.-smoothstep(.0,.0028,dist2));
         result+=solar*day*sky*scatter*vec3(1.,.77,.46)*(1.-foam)*fresnel;
      }
      if(moon_return>0.){
         // Reflect the same moon axis as the sky, spread along the wave
         // slope. The surveyed bank above the ray cuts off the glint.
         vec3 delta=(normalize(ray)-sun_axis)*vec3(1.,.49,1.);
         float dist2=dot(delta,delta);
         float broken=smoothstep(.018,.087,abs(length(ray)-1.));
         float arc=.073*(1.-smoothstep(.0,.038,dist2))+
                   (.34+.33*broken)*(1.-smoothstep(.0,.003,dist2));
         result+=moon_return*sky*arc*vec3(.62,.78,1.)*(1.-foam)*(.22+.78*fresnel);
      }
      return result;
}
