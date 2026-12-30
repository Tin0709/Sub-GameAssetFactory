// Local shop lighting uses the measured fascia and soffit of merchants.gd.
// The original irradiance field still controls rooms and closed storefronts.
uniform int cp16_fascia=0;
uniform sampler2D cp16_contact_map : filter_linear,repeat_disable;
uniform vec3 cp16_contact_area;
float creek_fascia(vec3 q,vec3 face,float old) {
 vec2 r=q.xz-vec2(0.,8.208);
 float end=1.-smoothstep(3.48,5.03,abs(r.x));
 float outer=1.-smoothstep(.54,2.01,r.y);
 float soffit=1.-smoothstep(2.37,2.93,q.y);
 if(cp16_fascia==1) return old*end*outer*soffit*.72;
 // Project three pools. Warm bounce on the overlapping edges, dark
 // fascia above the emitters. The pavement fades before the curb.
 vec3 offsets=vec3(r.x)+vec3(-2.91,0.,2.91);
 float footprint=mix(.52,1.24,smoothstep(.0,2.6,q.y));
 vec3 lamps=1./(1.+(offsets*offsets+.97*r.y*r.y)*footprint);
 float cones=dot(lamps*lamps,vec3(.515));
 float falloff=.17*old+cones;
 float back=1.-smoothstep(.0,1.,face.z)*.43;
 return falloff*soffit*end*outer*back;
}
float creek_porch_contact(vec3 at){
 vec2 tc=(at.xz-cp16_contact_area.xy)*cp16_contact_area.z;
 vec2 edge=min(tc,1.-tc);
 return textureLod(cp16_contact_map,tc,0.).r*smoothstep(.012,.13,min(edge.x,edge.y));
}
