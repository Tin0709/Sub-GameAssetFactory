// The gravel pads in cp14/urban.gd::_works use the ordinary opaque
// StreetKit batch. Match the builder's pigment (linear) AND the slab
// dimensions. Local +Z points away from the door, including rotated lots.
#ifdef WORLD_TILES
uniform int cp16_track=0;
// Brush the lip of the small household drives into the existing ground.
// StreetKit tags apply only to known slabs with a matching section.
// Step in world texels to keep the footprint stable under a moving eye.
uniform int cp16_drive=0;
bool cp16_house_drive(int tag,vec2 witness,vec2 unit,vec2 dims,vec2 xz,vec2 dx,vec2 dy,
                      float exposure,bool shadow_pass,inout vec3 base){
    vec2 p=(floor(xz*16.)+.5)/16.;
    vec2 rim=(.5-abs(unit))*dims;
    if(cp16_drive>=4 && tag!=233){
        ivec2 keys=ivec2(round(witness*255.));
        if((keys.x & (unit.x<0.?1:2))!=0)rim.x+=1.;
        if((keys.y & (unit.y<0.?1:2))!=0)rim.y+=1.;
    }
    float across=dims.x<dims.y?rim.x:rim.y;
    float stop=dims.x<dims.y?rim.y:rim.x;
    vec4 grain=textureLod(ground_motifs,p*.125,0.)-.502;
    vec4 root=textureLod(ground_motifs,vec2(-p.y,p.x)/21.,0.)-.502;
    float dust=clamp(root.r*1.9+grain.a*.76+grain.r*1.13,-.78,.88);
    float spill=clamp(.44+dust+.24*root.g,0.,1.);
    float stray=.5+.5*clamp(grain.r*1.8+root.a*1.3,-1.,1.);
    bool wheel=tag==233;
    bool walk=tag==234;
    bool shoulder=cp16_drive!=1;
    float bite=walk?.11:(wheel?.07:.28);
    float lip=bite*(.27+1.51*spill)*(shoulder?1.:.55);
    float end=(wheel?.62:(walk?.03:.32))*(.54+.92*stray+.63*dust);
    float edge=min(across-lip,stop-end);
    if(edge<0.)return true;
    if(shadow_pass)return false;
    float soft=1.-smoothstep(.011,.221,max(length(dx),length(dy)));
    vec3 track=textureGrad(soil_tiles,vec3(xz,5.),dx,dy).rgb*vec3(.928,.892,.881);
    vec3 chips=textureGrad(soil_tiles,vec3(xz,7.),dx,dy).rgb*vec3(1.21,1.,.87);
    float gravel=clamp(.21+.34*dust+.14*grain.a+.12*stray,.04,.83);
    vec3 pigment=mix(track,chips,gravel);
    float pressure=1.-smoothstep(.02,.155,edge);
    if(wheel){
        // Intermittent, darker ruts. The space between tyres stays light.
        if((cp16_drive==3 || cp16_drive==5) && (dust<-.43 || stop<.74))return true;
        pigment*=mix(vec3(.66,.61,.52),vec3(.94,.97,.96),.62*spill+.38*pressure);
    }else{
        float fall=1.-smoothstep(.015,walk?.16:.43,across-lip);
        float tuft=clamp(.29+.82*stray+.47*root.g,.13,.89);
        vec3 edge_color=mix(vec3(.17,.11,.062),vec3(.117,.18,.042),tuft);
        pigment=mix(pigment,edge_color,tuft*fall*soft*(shoulder?.86:.44));
        if((cp16_drive==3 || cp16_drive==5) && !walk){
            float crown=abs((dims.x<dims.y?unit.x:unit.y)*min(dims.x,dims.y));
            float grass=(1.-smoothstep(.06,.36,crown+.18*dust))*smoothstep(.43,.79,spill);
            pigment=mix(pigment,edge_color,grass*soft*.82);
        }
    }
    base=mix(base,pigment*exposure,.56+.44*soft);
    return false;
}


bool cp16_track_slab(vec3 tint,vec2 size_m,vec3 swatch,vec2 span_m){
    return all(lessThan(abs(size_m-span_m),vec2(.008))) &&
           all(lessThan(abs(tint-swatch),vec3(.004)));
}

// Assemble the nested rectangles back into one yard. The coordinates
// are in parcel metres, not camera or survey coordinates. No wear line
// can run across an internal join between two sections of the same lane.
int cp16_track_lot(vec3 tint,vec2 size_m,inout vec2 p){
    if(tint.b<.105 || tint.b>.166 || tint.g<.199 || tint.g>.307 || size_m.y<1.6)return 0;
    // SF-11 barn.
    if(cp16_track_slab(tint,size_m,vec3(.3515,.2623,.1441),vec2(12.5,8.58))){
        p+=vec2(-6.2,10.32);
        return 1;
    }
    if(cp16_track_slab(tint,size_m,vec3(.4233,.3005,.1559),vec2(5.22,9.02))){
        p+=vec2(-2.6,18.9);
        return 1;
    }
    // SF-12 machine shed. Modes 1 and 2 use the marks from site_edges.
    if(cp16_track_slab(tint,size_m,vec3(.4072,.2961,.1590),vec2(16.,9.06))){
        p+=vec2(-8.,4.12);
        return 2;
    }
    if(cp16_track_slab(tint,size_m,vec3(.4179,.3005,.1559),vec2(7.6,10.72))){
        p+=vec2(-3.8,13.18);
        return 2;
    }
    // Farm-F freight yard with two raised tyre strips.
    if(cp16_track_slab(tint,size_m,vec3(.3712,.2705,.1470),vec2(18.9,7.517))){
        p+=vec2(-10.2,4.627);
        return 3;
    }
    if(cp16_track_slab(tint,size_m,vec3(.3712,.2705,.1470),vec2(12.75,3.056))){
        p+=vec2(-10.2,12.144);
        return 3;
    }
    if(cp16_track_slab(tint,size_m,vec3(.4072,.2874,.1559),vec2(10.45,2.25))){
        p+=vec2(-7.9,15.2);
        return 3;
    }
    if(cp16_track_slab(tint,size_m,vec3(.4179,.2789,.1413),vec2(6.47,1.63))){
        p+=vec2(-3.92,17.45);
        return 3;
    }
    if(cp16_track_slab(tint,size_m,vec3(.3095,.2051,.1119),vec2(.36,10.84)))return 4;
    return 0;
}

// site_edges::_holloway paints the old straight shoulder and tyre marks
// on a second, unscaled ArrayMesh. Moving the shoulder without retiring
// its paint leaves a line of grass running between two separate surfaces.
// Match just those flat quads, never the fronds, their roots or other lots.
// Swatches are linear vertex colours in the packed mesh's byte units.
bool cp16_track_paint(vec3 bytes,vec3 ink){
    return all(lessThan(abs(bytes-ink),vec3(1.1)));
}

bool cp16_shed_marks(vec3 tint,vec3 point){
    if(min(abs(point.y-.007),min(abs(point.y-.020),abs(point.y-.023)))>.0002)return false;
    vec3 ink=tint*255.;
    return cp16_track_paint(ink,vec3(71.12,55.04,16.99)) ||   // 908049
           cp16_track_paint(ink,vec3(84.78,59.81,25.47)) ||   // 9c8559
           cp16_track_paint(ink,vec3(74.40,48.76,24.30)) ||   // 937957
           cp16_track_paint(ink,vec3(61.78,45.36,13.89)) ||   // 877542
           cp16_track_paint(ink,vec3(81.23,58.84,24.88)) ||   // 998458
           cp16_track_paint(ink,vec3(77.77,49.63,22.61)) ||   // 967a54
           cp16_track_paint(ink,vec3(82.40,55.04,26.68)) ||   // 9a805b
           cp16_track_paint(ink,vec3(63.79,40.54,17.94)) ||   // 896f4b
           cp16_track_paint(ink,vec3(113.53,81.23,38.24));    // b2996c
}

// Vertex stage only. Pass local parcel coordinates in place of box UVs
// on untagged gravel. The flat key identifies the receiving surface.
vec3 cp16_track_vertex(vec3 tint,vec3 point,vec3 size_m){
    if(abs(size_m.y-.2)<.001){
        vec2 yard=(point.xz+.5)*size_m.xz;
        int lot=cp16_track_lot(tint,size_m.xz,yard);
        if(lot>0)return vec3(yard,float(lot));
    }else if(cp16_track==3 && all(lessThan(abs(size_m-1.),vec3(.001)))){
        if(cp16_shed_marks(tint,point))return vec3(point.xz,5.);
    }
    return vec3(point.xz,0.);
}

// Distance to the outside of a stepped shoulder. Round only the exposed
// convex corner, with the inner throat always open to traffic.
float cp16_track_turn(float outer,float inner,float remaining){
    float wing=max(inner,remaining);
    float corner=max(0.,1.-abs(outer-wing));
    return min(outer,wing)-.25*corner*corner;
}

// x = lateral clearance, y = distance to the adjoining dirt road,
// z = distance to the building. The first metre of the mouth overlaps
// the surveyed road on all three lots. Keep the sill and the wheel beds.
vec3 cp16_track_margins(int lot,vec2 p){
    if(lot==1){
        float d=cp16_track_turn(6.25-abs(p.x-.05),2.61-abs(p.x-.01),18.9-p.y);
        return vec3(d,27.92-p.y,p.y-10.32);
    }
    if(lot==2){
        float d=cp16_track_turn(8.-abs(p.x),3.8-abs(p.x),13.18-p.y);
        return vec3(d,23.9-p.y,p.y-4.12);
    }
    float west=cp16_track_turn(p.x+10.2,p.x+7.9,15.2-p.y);
    west=cp16_track_turn(west,p.x+3.92,17.45-p.y);
    float east=cp16_track_turn(8.7-p.x,2.55-p.x,12.144-p.y);
    return vec3(min(west,east),19.08-p.y,p.y-4.627);
}

// Return true to reveal the real terrain under the raised gravel skin.
// The same world-locked cut applies to the box sides and the shadow pass.
bool cp16_farm_track(int lot,vec2 yard,vec2 size_m,vec2 at,vec2 dx,vec2 dy,
                     float exposure,bool shadow_only,inout vec3 base){
    if(lot==5)return true;
    vec2 px=(floor(at*16.)+.5)*.0625;
    vec2 p=(floor(yard*16.)+.5)*.0625;
    vec4 marks=textureLod(ground_motifs,px*.125,0.);
    vec4 clumps=textureLod(ground_motifs,vec2(-px.y,px.x)/23.5,0.);
    float patch=marks.r-.502;
    float grit=marks.a-.502;
    float body=clumps.r-.502;
    float lump=clamp(1.31*body+.99*patch+.62*grit+.35*marks.g,-.72,.84);
    bool loam=cp16_track>=2;
    bool shed=lot==2 && cp16_track==3;
    vec3 edge=cp16_track_margins(lot,p);
    float bite=0.;
    if(lot==4){
        // Especially at the road, let gravel break through the raised
        // wheel strips rather than leaving a square end above the verge.
        float bed=min(yard.y,size_m.y-yard.y);
        if(bed<.43+.41*lump || abs(yard.x-.18)>.173+.093*patch+.12*grit)return true;
    }else{
        // Let the soft edge meet the rooted tufts on the shed apron.
        float reach=shed?.81:(lot==2?.38:1.);
        bite=reach*(loam?.41:.23)*clamp(1.+1.68*lump+.37*clumps.g,.18,2.2);
        float exit_wear=(loam?.41:.24)*clamp(1.+1.32*lump,.3,1.9);
        if(edge.x<bite || edge.y<exit_wear)return true;
    }
    if(shadow_only)return false;

    // #5 is the adjacent farm road, #7 the original 16 px gravel tile.
    // Share both across the join, with small stones gathered in patches.
    float detail=1.-smoothstep(.068,.24,max(length(dx),length(dy)));
    vec3 path=textureGrad(soil_tiles,vec3(at,5.),dx,dy).rgb*vec3(.765,.659,.727);
    vec3 gravel=textureGrad(soil_tiles,vec3(at,7.),dx,dy).rgb*vec3(1.13,.995,.817);
    float stone=clamp((loam?.23:.76)+.54*lump+.52*grit,0.,1.);
    float throat=lot==4?1.:smoothstep(.16,1.82,edge.y+.49*lump);
    vec3 bed=mix(path,gravel,stone*throat);
    bed*=1.+.17*body+(.28*patch+.62*grit+.11*marks.g)*detail;

    if(lot==4){
        bed*=vec3(.76,.71,.65);
    }else{
        // Use the barn door or the shed's authored Fieldmaster axle.
        // The new shed marks share the depth and print of the gravel.
        if(lot==1 || shed){
            float drift=.26*smoothstep(11.,17.,p.y)-.43*smoothstep(18.,26.,p.y);
            if(shed)drift=.151+.29*smoothstep(6.52,11.,p.y)-.33*smoothstep(13.8,21.7,p.y);
            float axis=abs(p.x-drift);
            float tread=abs(axis-.92)+.10*patch+.045*grit;
            float wheel=1.-smoothstep(.085,loam?.335:.252,tread);
            float wear=clamp(.75+.71*body+.64*patch-.43*marks.g,.12,1.);
            wheel*=wear*smoothstep(.02,.54,edge.z)*smoothstep(.16,1.67,edge.y);
            if(shed)wheel*=.86*smoothstep(6.17,7.23,p.y);
            bed*=mix(vec3(1.),loam?vec3(.61,.53,.49):vec3(.78,.69,.61),wheel);
            if(loam && !shed){
                float crown=(1.-smoothstep(.13,.61,axis+.24*patch))*smoothstep(13.,19.,p.y);
                bed=mix(bed,gravel,crown*throat*clamp(.43+body+.57*grit,0.,.81));
            }
        }
        float depth=edge.x-bite;
        float rim=1.-smoothstep(.015,loam?.78:.47,depth);
        float root=clamp(.65+.64*patch+.67*(marks.b-.502)+.26*clumps.g,.16,.96);
        vec3 turf=mix(vec3(.171,.115,.056),vec3(.101,.156,.034),root);
        bed=mix(bed,turf,rim*root*throat);
        bed*=1.-.14*(1.-smoothstep(.02,.32,edge.z));
    }
    base=bed*exposure;
    return false;
}
#endif
