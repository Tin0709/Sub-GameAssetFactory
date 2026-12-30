// One exposure across several steps. All addresses refer to the terrain
// survey or the existing soil print, never the camera or a trial location.
uniform int cp16_slope=0;
uniform int cp16_tread=0;

// A cart track crossfalls over the shoulder of a half-block tread.
// Derivatives of two triangles can disagree on that diagonal. Borrow
// the grade over a few metres, using the same height source as the AO.
vec3 cp16_track_normal(vec3 at,vec3 face,int kind){
    if(cp16_tread==0 || face.y<.64 || face.y>.99998)return face;
    bool lane_tile=kind==9 || kind==10;
    bool margin=kind<=2 || kind==5 || kind==19;
    if(!lane_tile && !margin)return face;
    vec3 grade=vec3(0.,1.,0.);
    if(cp16_tread>=2){
        vec2 center=floor(at.xz-domain.xy)+.5;
        vec2 span=vec2(2.,0.);
        float dx=textureLod(relief_height,(center-span.xy)/domain.zw,0.).r
                -textureLod(relief_height,(center+span.xy)/domain.zw,0.).r;
        float dz=textureLod(relief_height,(center-span.yx)/domain.zw,0.).r
                -textureLod(relief_height,(center+span.yx)/domain.zw,0.).r;
        grade.xz=clamp(vec2(dx,dz)*.17,vec2(-.19),vec2(.19));
    }
    return normalize(mix(face,grade,(lane_tile?.92:.84)*smoothstep(.62,.83,face.y)));
}

// Return a multiplier for the existing daytime light on vertical faces.
float cp16_slope_paint(inout vec3 base,inout vec3 view_normal,mat3 to_eye,
                       vec3 at,vec3 face,int kind,float recess,float lip,
                       float sky,float contact,float footprint){
    bool wall=abs(face.y)<.12;
    bool mineral=kind==5 || kind==15;
    bool track=kind==9 || kind==10;
    bool dry=kind==2 || kind==8 || kind==19;
    if(footprint>=.34 || (kind>2 && !mineral && !track && kind!=8 && kind<16))return 1.;
    // Sand has no encoded lip. Its inside corner still has a surveyed
    // sky mask. Keep full contact at the tread and below rocks and props.
    float foot=kind==5?sky:recess;
    float rim=min(1.,lip);
    if(!wall && (face.y<.98 || max(foot,rim)<.01))return 1.;

    vec2 q=bank_texel(at,face);
    vec2 cell=floor(q)+.5-domain.xy;
    float height=0.;
    float depth_px=0.;
    if(wall){
        vec2 next_uv=(cell+face.xz)/domain.zw;
        float upper=textureLod(relief_height,cell/domain.zw,0.).r;
        float lower=textureLod(relief_height,next_uv,0.).r;
        height=upper-lower;
        // Only full and half block cuts. Leave tall cliffs, retaining
        // walls and the waterline in the original material.
        if((abs(height-.5)>.03 && (!mineral || abs(height-1.)>.03))
           || at.y>upper+.01 || at.y<lower-.01)return 1.;
        int below=int(round(textureLod(survey,next_uv,0.).r*255.));
        if(below==3 || below==4 || (below>=11 && below<=14) || (below>=20 && below!=28))return 1.;
        depth_px=floor(max(0.,upper-at.y)*16.)+.5;
    }

    // Elongated deposits, oblique to both survey axes. Keep a common
    // value through the corner, then chip the lip in 3-5 pixel groups.
    vec2 axis=vec2(.83*q.x+.56*q.y,.83*q.y-.56*q.x);
    float bed=textureLod(wash_plate,(q+vec2(8.5,11.75))/213.,0.).r-.5;
    float sheet=textureLod(wash_plate,(axis*vec2(.19,.34)+vec2(27.,41.))/128.,0.).r-.5;
    float chip=(creek_chip(floor(q*vec2(4.,5.)))-.5)*(1.-smoothstep(.044,.14,footprint));
    float deposit=smoothstep(-.22,.21,sheet+.52*bed+.17*chip);
    float fade=relief_gain.z*(1.-smoothstep(.17,.34,footprint));
    if(!wall){
        // Ease the broad recess ahead of the independent contact pass.
        // Leave the last pixel at the joint and the centre of the tread.
        float joint=(1.-smoothstep(.72,1.,foot))*(1.-smoothstep(.015,.31,contact));
        float shoulder=fade*(.21+.79*deposit)*joint;
        base*=1.+shoulder*(.33*foot-.13*rim);
        view_normal=normalize(mix(view_normal,to_eye[1],.79*shoulder*rim));
        return 1.;
    }

    // Sample a four-metre grade only on actual short cuts. Two exposed
    // faces on the same column now share the same uphill light direction.
    vec2 span=vec2(2.,0.);
    float dx=textureLod(relief_height,(cell-span.xy)/domain.zw,0.).r
            -textureLod(relief_height,(cell+span.xy)/domain.zw,0.).r;
    float dz=textureLod(relief_height,(cell-span.yx)/domain.zw,0.).r
            -textureLod(relief_height,(cell+span.yx)/domain.zw,0.).r;
    vec2 fall=clamp(vec2(dx,dz)*.18,vec2(-.43),vec2(.43));
    vec3 grade=normalize(vec3(fall.x,1.,fall.y));
    float heel=smoothstep(.6,2.6,height*16.-depth_px);
    float reach=fade*heel*(1.-.37*smoothstep(.5,1.,height));
    if(cp16_slope==2)reach*=smoothstep(.12,.57,dot(face,sun_axis));
    float bend=reach*(.47+.46*deposit);
    view_normal=normalize(mix(view_normal,to_eye*grade,bend));

    float rows=floor(1.7+7.2*deposit+1.5*chip);
    float cover=reach*(1.-smoothstep(rows-.6,rows+.6,depth_px));
    if(mineral){
        // Keep the slate and quarry sand print, with small islands of
        // warmer silt continuing around cool shaded corners.
        base*=mix(vec3(1.),vec3(1.16,1.08,.98)+.13*chip,cover);
    }else{
        float stock=track?5.:kind==17?13.:dry?12.:kind==1?4.:0.;
        vec2 fold=q-face.xz*floor(.73*depth_px)/16.;
        vec3 top=textureLod(soil_tiles,vec3(fold*soil_scale,stock),0.).rgb;
        if(track)top*=vec3(.765,.659,.727);
        else if(kind==8)top=mix(top,vec3(.181,.186,.056),.60);
        else if(!dry && kind!=17)
            top*=mix(vec3(.50,.71,.92),vec3(1.04,.97,.86),smoothstep(.005,.27,bed+.12*chip));
        base=mix(base,top,.24*reach+.62*cover);
    }
    // Reduce the light strip on sun-facing turf. Preserve a little
    // reflected daylight on the opposite bank, never on the dark heel.
    vec2 aspect=mix(face.xz,fall,bend);
    float shelter=1.-smoothstep(-.27,.31,dot(aspect,sun_axis.xz));
    base*=1.+day*bend*mix(-.22,.21,shelter);
    return 1.+bend*mix(-.81,1.48,shelter);
}
