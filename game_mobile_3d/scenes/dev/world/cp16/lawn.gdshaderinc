// 1: short turf and worn gravel shoulders. 2: taller woodland margins.
// 3: one cut across plain and light-mapped lawns (survey 13 and 20..27).
// Only a real meadow or forest border gets the cooler outside edge.
uniform int cp16_lawn=0;

// Distances to rough grass, woods and gravel. A second survey column
// counts only across uninterrupted lawn, never across a path or a plot.
void cp16_lawn_edge(vec2 cell,vec2 dir,float reach,inout vec3 nearest){
    int id=cp16_neighbor(cell+dir);
    if(id==11)nearest.z=min(nearest.z,reach);
    if(cp16_lawn<2)return;
    float distance_m=reach;
    if(cp16_lawn==2 && id==13 && reach<.5){
        id=cp16_neighbor(cell+2.*dir);
        distance_m+=1.;
    }
    if(id<=2)nearest.x=min(nearest.x,distance_m);
    if(id==1)nearest.y=min(nearest.y,distance_m);
}

// Called on the clipped side only, after relief_paint and before the
// road/curb pass. center is the terrain's 16 px per metre texel centre.
vec3 cp16_lawn_print(vec3 base,vec2 center,float span,float contact){
    bool rough=cp16_lawn==2;
    bool shared_cut=cp16_lawn==3;
    float grass=smoothstep(.002,.052,base.g-base.r);
    vec2 stock=shared_cut?vec2(.598,.268):vec2(.639,.254);
    vec3 sod=cp16_leaf_stock(base,rough?vec2(.624,.293):stock,rough?.81:.66);
    sod*=rough?.867:.915;
    float detail=1.-smoothstep(.07,.225,span);
    if(detail>0.){
        vec2 cell=floor(center)+.5;
        vec2 f=center-cell;
        vec2 gap=.5-abs(f);
        vec2 across=vec2(sign(f.x),0.);
        vec2 along=vec2(0.,sign(f.y));
        vec3 near_edge=vec3(2.);
        cp16_lawn_edge(cell,across,gap.x,near_edge);
        cp16_lawn_edge(cell,along,gap.y,near_edge);
        if(rough || shared_cut){
            cp16_lawn_edge(cell,-across,1.-gap.x,near_edge);
            cp16_lawn_edge(cell,-along,1.-gap.y,near_edge);
        }

        // Reuse the meadow's paired shoots and the same broad colour
        // regions as relief_paint. No new page or per-lot random seeds.
        vec4 ink=turf_ink(ground_motifs,center,0.);
        float blade_chip=creek_chip(floor(center*vec2(8.,16./3.)))-.5;
        float bed=textureLod(wash_plate,(center+vec2(8.5,11.75))/213.,0.).r-.5;
        float patch=ink.r-.502;
        float tuft=clamp(patch+.63*bed+.35*blade_chip,-.61,.61);
        float root=smoothstep(.037,.24,contact);
        float verge=0.;
        if(rough){
            // At the outside of the second row, all weights go to zero
            // before the facing probe changes direction at half a metre.
            float width=clamp(1.13+.84*tuft+.23*root,.53,1.5);
            verge=1.-smoothstep(.04,width,near_edge.x);
            float woods=1.-smoothstep(.08,width,near_edge.y);
            sod*=mix(vec3(1.),vec3(.87,.91,1.08),verge*detail);
            sod*=mix(vec3(1.),vec3(.97,.86,.99),woods*detail);
        }else if(shared_cut && near_edge.x<1.){
            // Preserve the broad cut and the original plot AO. Let the
            // paired shoots vary the last strip before the wild turf.
            float reach=clamp(.74+.62*tuft+.12*root,.38,1.);
            verge=1.-smoothstep(.045,reach,near_edge.x);
            float forest=1.-smoothstep(.07,reach,near_edge.y);
            vec3 fringe=mix(vec3(.89,.969,1.09),vec3(.84,.86,1.13),forest);
            sod*=mix(vec3(1.),fringe,verge*detail);
        }
        float shoot=ink.b-.502;
        float blade=shoot*(.61+.49*verge+.23*root);
        vec3 cut=sod*(1.+.26*patch+.072*blade_chip+.38*blade);
        cut+=vec3(.087,.067,.014)*max(0.,blade);
        float thatch=ink.g*(.09+.27*root+.18*verge);
        cut=mix(cut,vec3(.172,.132,.049)*(.89+.34*tuft),thatch);

        // Only survey 11 owns this wear. Keep driveway paint, dirt
        // trails and asphalt with their respective receiving materials.
        if(near_edge.z<.5){
            float grit=ink.a-.502;
            float shoulder=clamp(.28+.31*tuft+.095*blade_chip,.084,.5);
            float spill=1.-smoothstep(.012,shoulder,near_edge.z);
            vec3 dirt=mix(vec3(.166,.107,.052),vec3(.323,.231,.145),.5+.75*tuft);
            vec3 stone=mix(dirt,vec3(.43,.365,.286),smoothstep(.07,.24,grit));
            cut=mix(cut,stone*(1.+.29*grit),spill*(.70+.25*tuft));
        }
        sod=mix(sod,cut,detail);
    }
    return mix(base,sod,grass);
}
