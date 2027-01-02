// Applied only to the Creek's tinted, rooted fans. 0 keeps their original
// response, 1 transfers the local meadow pigment, 2 reads the actual sod.
// 3 follows direct light, 4 estimates the same fade using the field pigment.
uniform int cp16_blade=0;
#ifdef GAF_MEADOW_WRAP
// Group four atlas columns per leaf. Leave the crease at the soil dark
// and release both corrections before the lantern takes over.
void cp16_root_tint(inout vec3 leaf,inout float crest,float h,float column){
    float tip=smoothstep(.12,.91,h);
    float broad=fract(floor(column*.25)*.618+.17);
    float day=smoothstep(.18,.87,sole_grade);
    leaf=mix(leaf,vec3(.71,1.,.315)*leaf.g,(1.-tip)*day*.72);
    crest=mix(crest,.23*smoothstep(0.,.20,h)+.68*tip+.09*broad,day);
}

// Work inside the existing diffuse pass so shadow visibility, cloud
// attenuation and the light colour apply once, including the back face.
vec3 gaf_meadow_wrap(vec3 light_dir,vec3 face,float front,float up,float tip){
    float missing=max(0.,up-front);
    float back=max(0.,-dot(face,light_dir));
    return smoothstep(.18,.87,sole_grade)*vec3(1.,.96,.68)*
        (.48*missing*(.52+.48*tip)+.19*back*tip);
}
#endif
uniform sampler2D cp16_blade_survey : filter_nearest,repeat_disable;
uniform sampler2DArray cp16_blade_tiles : source_color,filter_nearest_mipmap,repeat_enable;

// A tuft stays in the same 1 m survey cell as it bends. Follow the soil
// layer choice in earth.gdshader, including the dry grass near pasture.
// Use the broad part of relief_paint, without projecting grit up the leaf.
vec3 cp16_blade_soil(vec2 cell,vec3 fallback){
    vec2 root=cell+.5;
    int kind=int(round(textureLod(cp16_blade_survey,(root-county.xy)/county.zw,0.).r*255.));
    bool lawn=kind==13 || (kind>=20 && kind<=27);
    if(kind>2 && !lawn && kind!=18)return fallback;
    float layer=kind==1?4.:(kind==2?12.:0.);
    if(kind==0 && mod(dot(cell,vec2(13.,7.)),37.)<1.)layer=1.;
    vec3 sod=textureLod(cp16_blade_tiles,vec3(root,layer),1.).rgb;
    if(sod.g<.02 || sod.b>.64)return fallback;
    sod=cp16_leaf_stock(sod,lawn?vec2(.598,.268):vec2(.709,.314),lawn?.66:.46);
    float bed=textureLod(creek_wash,(root+vec2(8.5,11.75))/213.,0.).r-.5;
    float spot=smoothstep(.005,.27,bed);
    vec3 wash=mix(vec3(.43,.65,.91),vec3(1.06,.97,.85),spot);
    return sod*mix(wash,vec3(1.),lawn?.68:.08);
}

// Keep the existing blade pigment and creases at the top. Only the bottom
// of a pressed blade follows its actual distance above the supporting cell.
// Both experiments stay active when the daytime contact lift fades out.
vec3 cp16_blade_paint(vec3 leaf,vec3 field,vec4 support,float rise,float h,
                      float column,out float crest,out float flatten){
    const vec3 lum=vec3(.2126,.7152,.0722);
    float full=smoothstep(.025,.23,rise);
    float dusk=4.*sole_grade*(1.-sole_grade);
    vec3 bed=field*field*vec3(.42,.395,.34);
    float cool=1.-sole_grade;
    flatten=0.;
    // The field already carries warm/cool spatial variation. Use that
    // in direct sunshine and restore the dusk response continuously.
    float sun_pool=smoothstep(.57,.95,sole_grade);
    vec3 day_color=leaf;
    float day_tip=0.;
    if(cp16_blade==1 || cp16_blade>=3){
        // A broad green-to-straw ramp. No new texture reads. Keep some
        // of the printed variation even in the lowest row of pixels.
        crest=smoothstep(.41,.89,h);
        float socket=1.-smoothstep(.045,.68,h)*(.61+.39*full);
        float shade=clamp(dot(leaf,lum)/max(.035,dot(bed,lum)),.53,1.36);
        vec3 stock=bed*(.73+.24*shade);
        vec3 blade=mix(leaf,stock,.74*socket);
        vec3 lower=vec3(.90,.96,1.)-vec3(.17,.11,.034)*cool-vec3(.14,.095,.02)*dusk;
        day_color=blade*mix(lower,vec3(1.,1.02,1.),crest);
        if(cp16_blade==1 || sun_pool>=1.)return day_color;
        day_tip=crest;
    }

    // Follow groups of four existing atlas columns. Adjacent tips catch
    // the light at slightly different heights, fixed to the moving blade.
    float pen=fract(floor(column*.25)*.618+.17);
    crest=smoothstep(.42+.18*pen,.77+.16*pen,h);
    float spring=smoothstep(.11,.79,h)*(.52+.48*full);
    flatten=(1.-spring)*.89;
    vec3 sod=bed*vec3(.93,1.01,1.13);
    if(cp16_blade!=4)sod=cp16_blade_soil(support.xy,bed);
    float ratio=dot(leaf,lum)/max(.025,dot(sod,lum));
    // Retain relief on either side of the local turf value. Avoid both
    // the black sockets of a dark card and a solid, luminous lower fan.
    float grain=clamp(ratio-1.,-.74,1.25);
    vec3 base=sod*(.925+.205*grain+.078*(pen-.5));
    vec3 stem=mix(leaf,base,.91*(1.-spring));
    float fold=(pen-.5)*.19*smoothstep(.19,.51,h);
    vec3 low=vec3(.95,.995,1.)-vec3(.28,.12,.018)*cool-vec3(.15,.11,.021)*dusk;
    vec3 night_color=stem*mix(low,vec3(1.065,1.055,1.),crest)*(1.+fold);
    if(cp16_blade==2)return night_color;
    crest=mix(crest,day_tip,sun_pool);
    flatten*=1.-sun_pool;
    return mix(night_color,day_color,sun_pool);
}
