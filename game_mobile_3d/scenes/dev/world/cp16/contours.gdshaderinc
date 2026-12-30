// 1 rolls the upper print over short cuts. 2 lights a run of steps
// according to the surveyed slope, including its alternating corners.
// Use after the original soil pass and before contact and player shade.
uniform int cp16_contours=0;

void cp16_contour(inout vec3 base,inout vec3 view_normal,mat3 to_eye,
                  vec3 at,vec3 face,int kind,float code,float foot,float rim,float footprint){
    bool riser=abs(face.y)<.12;
    bool track=kind==9 || kind==10;
    bool rock=kind==15;
    bool dry=kind==2 || kind==8;
    if(kind>2 && kind!=8 && kind!=19 && !track && !rock)return;
    if(footprint>=.34 || code<=0. || code>=243.)return;
    // The survey stores four trits. Only the second trial reaches the
    // horizontal edge. Leave the centre of the tread and any ramp alone.
    if(!riser && (cp16_contours==1 || face.y<.98 || max(foot,rim)<.01))return;
    float depth_px=0.;
    if(riser){
        // Same addresses as cp16_earthen_edge. Reject skirts and tall
        // cliffs, including those with a half-step on a different side.
        vec2 uv=at.xz-domain.xy;
        float upper=textureLod(relief_height,(uv-face.xz*.23)/domain.zw,0.).r;
        float lower=textureLod(relief_height,(uv+face.xz*.23)/domain.zw,0.).r;
        if(abs(upper-lower-.5)>.03 || at.y>upper+.01 || at.y<lower-.01)return;
        depth_px=floor((upper-at.y)*16.)+.5;
    }
    // A common patch crosses both faces of a corner. The small bites
    // recede first at distance, leaving the larger masses in place.
    vec2 px=floor((at.xz-face.xz*.012)*16.);
    vec2 centre=(px+.5)/16.;
    float bed=textureLod(wash_plate,(centre+vec2(8.5,11.75))/213.,0.).r-.5;
    float far_mix=smoothstep(.038,.128,footprint);
    float strength=relief_gain.z*(1.-smoothstep(.18,.34,footprint));
    float tooth=(creek_chip(floor(px/vec2(4.,3.)))-.5)*(1.-far_mix);
    float mass=smoothstep(-.23,.24,bed+.21*tooth);
    float heel=1.-smoothstep(5.1,8.,depth_px);

    if(cp16_contours==1){
        // Borrow whole pixels from the actual top stock. Keep exposed
        // earth between groups and a deeper contact at the bottom.
        float rows=floor(2.7+5.7*mass+1.16*tooth);
        float drape=1.-smoothstep(rows-.72-far_mix,rows+.72+far_mix,depth_px);
        float wrap=strength*heel*(.16+.84*drape);
        if(rock){
            // Keep the slate and moss already printed by the quarry.
            base*=1.-.16*wrap;
        }else{
            float stock=track?5.:dry?12.:kind==1?4.:0.;
            vec2 fold=centre-face.xz*floor(depth_px*.75)/16.;
            vec3 sod=textureLod(soil_tiles,vec3(fold*soil_scale,stock),0.).rgb;
            if(kind==8)sod=mix(sod,vec3(.166,.163,.054),.54);
            if(!dry && !track)sod*=mix(vec3(.64,.78,.94),vec3(1.03,.99,.87),mass);
            base=mix(base,sod*(.87+.13*mass),wrap*(track?.58:.88));
        }
        view_normal=normalize(mix(view_normal,to_eye[1],wrap*(.28+.18*far_mix)));
        return;
    }

    // West, east, north and south: 0 equal, 1 up, 2 down. A diagonal
    // stair has both downhill components in the SAME cell. Lighting
    // each riser by its own axis would alternate sun and dark every metre.
    vec4 trit=mod(floor(code/vec4(1.,3.,9.,27.)),3.);
    vec4 down=2.*step(vec4(1.5),trit)-step(vec4(.5),trit);
    vec2 fall=down.yw-down.xz;
    float diagonal=min(1.,abs(fall.x*fall.y));
    vec3 grade=normalize(vec3(.31*fall.x,1.,.31*fall.y));
    float spread=strength*(.44+.56*mass)*(.86+.14*far_mix);
    if(riser){
        // Keep the bottom two rows close to the original wall normal.
        // The muted earth patch continues around the turn.
        float cover=spread*(.26+.74*heel);
        float bend=cover*(.57+.26*diagonal);
        if(!rock && !dry && !track){
            float bare=smoothstep(.80,1.55,base.r/max(base.g,.01));
            base*=mix(vec3(1.),vec3(.48,1.11,.71),bare*cover);
        }
        if(rock)base*=1.-.17*cover;
        view_normal=normalize(mix(view_normal,to_eye*grade,bend));
    }else{
        // Keep the actual ground joint. Break only the broad recess,
        // ahead of the separate plant, shoe and prop contact passes.
        float shoulder=max(rim,.58*foot);
        base*=1.+spread*(.17*foot-.065*rim);
        view_normal=normalize(mix(view_normal,to_eye*grade,spread*shoulder*.53));
    }
}
