// One continuous paint datum across the surveyed and perspective meshes.
// Caller provides the pixel plate and relief so no new samplers are needed.
void county_surface(vec3 point,float face_y,float grain,float broad,float mottled,
                    float patchwork,float detail,vec4 marks16,vec4 plate,
                    inout vec3 dye,inout float variation
#ifdef QUIET_SOIL
                    ,inout vec2 quiet_lines
#endif
                    ){
    // CP14 uses its own surveyed stripe meshes. Keep the shared asphalt
    // treatment without stamping the old routes onto unrelated side streets.
#ifndef CREEK_ROAD_MESH
    // Mill Road and County 6 have different centre offsets and white lines.
    // Use real road coordinates so an intersection never rotates the paint.
    float mill=abs(point.z-24.);
    float county=abs(point.x-(point.z<0.?-46.:37.));
    bool ew=mill<4.01;
    bool trunk=ew || (county<4.01 && (point.z< -92. || point.z>104.));
    float along=ew?point.x:point.z;
    float across=ew?point.z-24.:point.x-(point.z<0.?-46.:37.);
    float t=abs(across);
    float footprint=max(fwidth(across),.0001);
    float visibility=1.-smoothstep(.13,.67,footprint);
#endif
#ifndef REFINED_SOIL
    variation*=.55;
#ifdef HOMESTEAD
    if(abs(face_y)>.52){
       // Patched blue-grey chipseal, fine cracks confined to weathered
       // patches. Road markings are painted after all the repairs.
       float age=smoothstep(-.14,.36,patchwork+broad*.46+.21*plate.g);
       vec3 pavement=mix(vec3(.357,.368,.385),vec3(.464,.451,.414),age);
       float seal=smoothstep(.24,.355,-plate.b)*smoothstep(-.21,.39,broad+.47*patchwork);
       dye=pavement+plate.g*vec3(.088,.083,.076)+marks16.g*.11;
#ifdef GAF_ROAD_PRINT
       // Before the overlay of repairs and lane markings. Perspective
       // backdrop and legacy materials have no meadow page.
       float amount=painted_ground*asphalt_print*(1.-smoothstep(.083,.28,length(fwidth(point.xz))));
       if(amount>0.){
          vec3 tar_base=mix(vec3(.392,.398,.414),vec3(.438,.425,.402),age);
          dye=mix(dye,tar_base*asphalt_pigment(point.xz,texture(ground_motifs,point.xz*.125)),amount);
          variation*=1.-.64*amount;
       }
#endif
       variation=variation*.56-.36*seal*detail;
    }
#endif
#endif
#ifndef CREEK_ROAD_MESH
    if(trunk){
       float edge=ew?3.66:3.18;
       float offset=t-edge;
       float mouth=ew ? (across>0.?min(abs(along+323.),abs(along-119.)):abs(along-155.)):
                         min(abs(along-143.),across<0.?abs(along+126.):1000.);
#ifndef REFINED_SOIL
       float faded=smoothstep(-.4,.39,broad*.6+patchwork*.85);
       // Aggregate, dark oil tracks and a mottled gravel shoulder.
       float tires=abs(abs(t-edge*.5)-.759);
       float track=1.-smoothstep(.082,.437,tires+.044*grain);
       float gravel=smoothstep(.16,.47,offset+mottled*.175+grain*.092);
       gravel*=smoothstep(3.05,3.65,mouth);
       dye=mix(dye,vec3(.562,.486,.392),gravel*.89);
       variation+=gravel*(mottled*.2+grain*.26)-track*(.022+.066*faded);
       // Narrow sealant beside a saw-cut repair. Stagger patches between lanes.
       float side=across<0.?-1.:1.;
       float block=floor((along+side*17.)/31.);
       float seed=tex(vec2(block,side+13.));
       float span=mod(along+side*17.,31.)-15.5+seed*11.;
       vec2 box_dist=abs(vec2(span,t-edge*.51+seed*.82))-vec2(2.8+seed*3.1,1.01);
       float repair=max(box_dist.x,box_dist.y)+mottled*.093;
       float tar=1.-smoothstep(.017,.108,abs(repair));
       if(seed>.156){
          variation-=(.083*(1.-smoothstep(-.11,.13,repair))+.14*tar*visibility)*(1.-gravel);
       }
       float split=abs(fract((along+.24*broad+mottled*.14)/11.7)-.5);
       variation-=.153*(1.-smoothstep(.0008,.0057,split))*visibility*faded;
#endif
       // Integrate the line across a screen pixel instead of a hard on/off test.
       float half_pixel=footprint*.5;
       vec2 dist=abs(vec2(t-.134,offset));
       vec2 bands=vec2(.053,.069);
       vec2 coverage=clamp((min(dist+half_pixel,bands)-max(dist-half_pixel,-bands))/footprint,0.,1.);
#ifdef QUIET_SOIL
       quiet_lines=visibility*coverage*vec2(1.,mouth>3.27?1.:0.)*(aged?.78:1.);
#endif
#ifndef REFINED_SOIL
       float scuff=smoothstep(.11,.53,grain+mottled*.34+.22*faded);
       float paint=visibility*(1.-scuff*(aged?.79:.39))*(aged?.78:1.);
       dye=mix(dye,vec3(.915,.691,.278),coverage.x*paint);
       if(mouth>3.27)dye=mix(dye,vec3(.874,.855,.755),coverage.y*paint);
#endif
    }
#endif
}
