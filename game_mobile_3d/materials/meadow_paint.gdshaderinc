// Move the 8 m print by whole texels between overlapping regions.
// The ramp is continuous across a region boundary. Explicit mip levels
// keep the discrete change of address out of the texture derivatives.
uniform bool varied_turf = true;
uniform bool broad_shoots = false;
uniform float turf_wash : hint_range(0.,1.) = 1.;
vec4 turf_ink(sampler2D page, vec2 xz, float lod){
    vec2 uv=xz*.125;
    if(!varied_turf)return textureLod(page,uv,lod);
    float drift=abs(fract(dot(xz,vec2(.061,-.046)))-.5);
    float region=dot(xz,vec2(.221,.563))+.24*drift;
    vec2 id=mod(floor(region)+vec2(0.,1.),128.);
    // Integer-valued translations preserve the silhouettes and pixel grid.
    vec2 u=mod(id*(id*4.+37.),128.);
    vec2 v=mod(id*(id*6.+59.),128.);
    float weight=smoothstep(.355,.645,fract(region));
    vec2 first=uv+vec2(u.x,v.x)/128.;
    vec2 next=uv+vec2(u.y,v.y)/128.;
    // Outside the crossover one sample suffices, including for grass roots.
    if(weight<=0. || weight>=1.)return textureLod(page,mix(first,next,weight),lod);
    return mix(textureLod(page,first,lod),textureLod(page,next,lod),weight);
}

// A half-metre step spans this fraction of an orthographic viewport.
// The view direction is unit length even when the player zooms out.
float meadow_step_height(mat4 projection,vec3 view_up){
    return projection[3].w>.5 ? .25*abs(projection[1][1])*length(view_up.xy) : 1.;
}

float meadow_step_wrap(float projected_height,float down){
    float distant=1.-smoothstep(.012,.038,projected_height);
    return distant*(1.-smoothstep(.26,.54,down));
}

// Break up the repeated page in broad regions. Keep the little paired
// leaf marks together and reserve the strongest ones for sheltered turf.
float meadow_wear(inout vec3 stamp, float exposure) {
    stamp.b = .502 + (stamp.b - .502) * mix(1.14,broad_shoots ? .57 : .17,exposure*exposure);
    return stamp.g * exposure;
}

// World-space turf pigment. Incoming and outgoing colours are in the
// palette's display space. Keep light response outside the paint pass.
vec3 meadow_paint(vec3 base, vec3 stamp, float dry, float woods, float wear, float amount){
    float fresh=smoothstep(-.042,.105,base.g-base.r);
    vec3 green=mix(vec3(.345,.515,.287),vec3(.576,.615,.293),dry);
    green=mix(green,vec3(.297,.445,.264),woods);
    vec3 sod=mix(base,green,(.28+.52*fresh)*amount);
    // Group the cool leaf clumps and sunny tips into stepped colour
    // families. Use pigment and moisture only, so shadows still travel.
    float patch=stamp.r-.502;
    float cool=1.-smoothstep(.33,.56,dry+patch*.69);
    float tip=smoothstep(.52,.84,dry+patch*.64);
    vec3 tint=mix(vec3(-.058,.008,.027),vec3(.023,.018,-.009),tip);
    tint+=cool*vec3(-.072,-.027,.043);
    sod+=tint*(amount*turf_wash*(.48+.52*fresh));
    sod=mix(sod,mix(vec3(.584,.457,.368),vec3(.396,.339,.261),woods),wear);
    sod+=(stamp.r-.502)*vec3(.162,.129,.053);
    sod+=(stamp.b-.502)*vec3(.29,.259,.072)*(1.-wear);
    return sod;
}
