shader_type sky;
uniform vec3 zenith:source_color;
uniform vec3 haze:source_color;
uniform vec3 sun_axis;
uniform float day;
uniform float valley_blend=0.;
uniform vec3 valley_air=vec3(0.);
uniform float moon=0.;
uniform float low_sun=0.;
float hash21(vec2 v){return fract(sin(dot(v,vec2(16.42,72.13)))*1478.14);}
float mist(vec2 uv){
 vec2 cell=floor(uv);
 vec2 s=smoothstep(vec2(0.),vec2(1.),fract(uv));
 return mix(mix(hash21(cell),hash21(cell+vec2(1.,0.)),s.x),
 mix(hash21(cell+vec2(0.,1.)),hash21(cell+1.),s.x),s.y);
}
void sky(){
 vec3 v=EYEDIR;
 float y=max(v.y,0.);
 float glow=pow(max(dot(sun_axis,v),0.),18.);
 vec3 color=mix(haze,zenith,smoothstep(0.,.74,pow(y,.7)));
 vec2 cloud=round((v.xz*1.6/(y+.12))*65.)/65.;
 float a=mist(cloud)*.58+mist(cloud*2.7)*.32+mist(cloud*6.)*.1;
 color=mix(color,haze*1.37,smoothstep(.55,.76,a)*.68*smoothstep(.01,.17,y));
 color+=vec3(1.,.78,.49)*day*(glow*.48+smoothstep(.99978,.99996,dot(sun_axis,v))*2.1);
 // A single light supplies the inherited directional key in both phases.
 float facing=clamp(dot(sun_axis,v),0.,1.);
 float halo=pow(facing,64.);
 color+=vec3(1.,.49,.2)*low_sun*(glow*.18+halo*.47);
 color+=vec3(.62,.78,1.)*moon*(.082*glow+.12*halo+.93*smoothstep(.99984,.99996,facing));
 float ridge=.038+.078*mist(floor(v.xz*124.)*.05)+.023*mist(floor(v.xz*256.)*.24);
 if(v.y<ridge)color=haze*vec3(.62,.683,.76);
 if(v.y<ridge*.6+.032*mist(floor(v.xz*380.)*.06))color=haze*vec3(.4,.495,.544);
 // Return distant ridges to the same air as the terrain, with a
 // broader pool of light below the sun instead of a flat silhouette.
 float foot=1.-smoothstep(.016,ridge*.91,v.y);
 vec3 source=valley_air+vec3(1.,.76,.49)*day*glow*.17;
 color=mix(color,source,foot*valley_blend);
 COLOR=color;
}
