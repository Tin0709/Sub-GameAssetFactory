// Study 1 uses poured gutter pans. Study 2 lets crushed stone, old
// binder and tracked soil gather against the same curb. Study 3 keeps
// the cast gutter and carries the dirt path across the cut. Study 4
// follows the visible end of the walk and chips exposed grid corners.
uniform int cp16_verge=0;
uniform int cp16_verge_count=0;
uniform vec4 cp16_verge_walks[24];
uniform vec2 cp16_verge_center;
uniform int cp16_verge_links=0;
uniform vec4 cp16_verge_mouths[8];
uniform int cp16_verge_pad_count=0;
// A negative X extent indicates a paved return, positive a grass strip.
uniform vec4 cp16_verge_pads[8];

// Each walk owns an uninterrupted mortar bed. Keep the signed distance
// along the bed as well as the distance to its outline for worn returns.
vec3 cp16_walk_edge(vec2 at){
    vec3 edge=vec3(2.,-2.,0.);
    vec2 q=abs(at-cp16_verge_center);
    if(cp16_verge_count==0 || max(q.x,q.y)>46.)return edge;
    for(int i=0;i<cp16_verge_count;i++){
        vec4 bed=cp16_verge_walks[i];
        vec2 gap=abs(at-bed.xy)-bed.zw;
        float dist=max(gap.x,gap.y);
        if(dist<edge.x){
            bool east=abs(bed.w-.825)<.002;
            edge=vec3(dist,east?gap.x:gap.y,east?at.x:at.y);
        }
    }
    edge.x+=smoothstep(37.,46.,max(q.x,q.y));
    return edge;
}

int cp16_neighbor(vec2 cell){
    return int(round(textureLod(survey,(cell-domain.xy)/domain.zw,0.).r*255.));
}

// Distance to the asphalt boundary from either side. At an inside turn,
// both orthogonal neighbours can still be road. Include the corner cell
// so the gutter wraps the return without crossing a through lane.
vec4 cp16_tar_edge(vec2 at,int kind){
    vec2 cell=floor(at)+.5;
    vec2 f=at-cell;
    vec2 dir=step(vec2(0.),f)*2.-1.;
    vec2 d=.5-abs(f);
    int a=cp16_neighbor(cell+vec2(dir.x,0.));
    int b=cp16_neighbor(cell+vec2(0.,dir.y));
    float outside=2.;
    if(cp16_verge==4){
        if((kind==11 && (a<3 || a==13)) || (kind==13 && a==11))outside=d.x;
        if((kind==11 && (b<3 || b==13)) || (kind==13 && b==11))outside=min(outside,d.y);
    }
    bool paved=kind==12;
    if((a==12)==paved)d.x=2.;
    if((b==12)==paved)d.y=2.;
    int other=d.x<d.y?a:b;
    float edge=min(d.x,d.y);
    if(edge>1. && min(abs(f.x),abs(f.y))>.04){
        other=cp16_neighbor(cell+dir);
        if((other==12)!=paved)edge=length(.5-abs(f));
    }
    if(paved && (other==4 || other==5))edge=2.;
    int soil=paved?other:kind;
    return vec4(edge,(soil==9 || soil==10 || soil==28)?1.:0.,d.x+d.y,outside);
}

// Local approach coordinates. No additional texture lookups to find
// an entrance. Only the small footprint around a surveyed join passes.
vec3 cp16_approach(vec2 at,out float near_join){
    vec3 patch=vec3(0.);
    near_join=0.;
    float nearest=32.;
    for(int i=0;i<cp16_verge_links;i++){
        vec4 join_at=cp16_verge_mouths[i];
        vec2 delta=at-join_at.xy;
        float d2=dot(delta,delta);
        if(d2>=nearest)continue;
        if(cp16_verge==4)near_join=max(near_join,1.-smoothstep(10.,26.,d2));
        float radius=length(join_at.zw);
        vec2 aim=join_at.zw/radius;
        float along=dot(delta,aim);
        float side=abs(dot(delta,vec2(-aim.y,aim.x)));
        if(along<=-1.75 || along>=2.38 || side>=radius+.85)continue;
        patch=vec3(along,side,radius);
        nearest=d2;
    }
    return patch;
}

vec3 cp16_verge_print(vec3 base,vec2 at,int kind,float span){
    // The survey reserves a one-metre strip of 11 or 13 at every
    // asphalt edge except trail mouths and the covered bridge bed.
    if(kind<9 || kind>13 || span>=.26)return base;
    bool pavement=kind==12;
    bool cast_pan=cp16_verge!=2;
    vec2 px=floor(at*16.);
    vec2 center=(px+.5)/16.;
    if(cp16_verge==4 && (kind==9 || kind==10)){
        // A baked trail may still occupy the narrow gap between road
        // and a later concrete walk. Restore only its buried approach.
        for(int i=0;i<cp16_verge_pad_count;i++){
            vec4 pad=cp16_verge_pads[i];
            vec2 d=abs(center-pad.xy)-abs(pad.zw);
            if(max(d.x,d.y)<0.){
                float tile=pad.z<0.?8.:0.;
                vec3 infill=textureLod(soil_tiles,vec3(center*soil_scale,tile),0.).rgb;
                float contact=1.-smoothstep(.035,.25,cp16_walk_edge(at).x);
                return infill*(.94-.32*contact);
            }
        }
    }
    vec4 boundary=cp16_tar_edge(at,kind);
    float road=boundary.x;
    vec3 entry=vec3(0.);
    float near_join=0.;
    if(cp16_verge>=3 && cp16_verge_links>0)entry=cp16_approach(center,near_join);
    if(pavement && road>=.49 && entry.z==0.)return base;
    vec3 walk=cp16_walk_edge(at);
    if(road>=.49 && walk.x>=.49 && entry.z==0. && (near_join==0. || boundary.w>=.46))return base;
    float fade=1.-smoothstep(.085,.26,span);
    float aa=clamp(.27*span,.012,.061);
    float end_wear=smoothstep(-.84,-.04,walk.y)*(1.-smoothstep(.07,.65,walk.y));
    float reach=1.-smoothstep(.36,.49,road);
    float trail=boundary.y;
    if(cp16_verge==4 && pavement && entry.z==0.)trail=0.;
    vec4 grit=textureLod(ground_motifs,center*.125,0.)-.5;
    float flake=creek_chip(floor(px/vec2(3.,2.)))-.5;
    float cluster=creek_chip(floor((px+2.*flake)/vec2(7.,6.)))-.5;
    float dust=clamp(.55*flake+.82*cluster+.64*grit.r+.26*grit.a,-.8,.8);
    float chips=smoothstep(.27,.46,flake+.5*grit.a+.22*cluster);
    vec3 sand=textureLod(soil_tiles,vec3(center*soil_scale,5.),0.).rgb*vec3(.765,.659,.727);
    vec3 gravel=mix(sand*vec3(.65,.78,.91),vec3(.38,.344,.29),chips);
    gravel*=.84+.35*dust;
    vec3 tint=base;
    if(!pavement){
        // The visible back and end of the walk sit on a narrow earthen
        // seat. Leave the exposed road/trail interface permeable.
        float spill=road+dust*(cast_pan?.13:.22);
        float shoulder=reach*(1.-smoothstep(.05,.39,spill));
        vec3 stones=mix(vec3(.092,.093,.10),gravel,.32+.53*chips);
        tint=mix(tint,stones,shoulder*(cast_pan?.58:.78)*(1.-trail*.44));
        if(walk.x<.49){
            float bed=1.-smoothstep(.075,.41,walk.x+.13*dust);
            float contact=1.-smoothstep(.014,.18,walk.x);
            float broken=smoothstep(-.19,.34,dust+.4*end_wear);
            tint=mix(tint,gravel,bed*broken*(cast_pan?.43:.74));
            tint*=1.-.48*contact-.095*bed;
        }
    }else{
        // The street kit owns the .18 m curb between asphalt and walk.
        // Stop at its true end even where the lawn survey continues.
        float curb=(1.-smoothstep(.20,.32,walk.x-road))*(1.-smoothstep(-.02,.05,walk.y));
        float soil=trail*.63+.35*end_wear;
        float wear=road-dust*(cast_pan?.15:.26)-soil*.16;
        float fray=1.-smoothstep(.013,cast_pan?.18:.31,wear);
        vec3 loose=mix(gravel,sand,.61*trail);
        vec3 open_tar=mix(base,loose,fray*(.44+.31*chips+.22*trail));
        open_tar*=1.-.22*(1.-trail)*(1.-smoothstep(.01,.115,road));
        vec3 gutter=base;
        if(cast_pan){
            // Saw cuts and occasional slotted inlets follow the bed,
            // independent of the one-metre terrain cells.
            float along=walk.z*.5;
            float unit=fract(along);
            float age=creek_chip(vec2(floor(along),floor(at.x+at.y-walk.z)))-.5;
            float joint=1.-smoothstep(.007,.009+aa*.5,min(unit,1.-unit));
            float pan=1.-smoothstep(.31-aa,.31+aa,road+.018*dust);
            float seam=1.-smoothstep(.014,.027+aa,abs(road-.33));
            vec3 cement=mix(base,vec3(.284,.257,.218),.59);
            cement*=.9+.18*age+.21*dust-.32*joint;
            cement=mix(cement,gravel,fray*(.12+.56*end_wear));
            if(age>.424 && walk.y<-.61){
                float grate=max(abs(unit-.5)*2.-.31,abs(road-.17)-.104);
                float bars=smoothstep(.16,.38,abs(fract(unit*16.)-.5));
                vec3 iron=vec3(.049,.053,.052)+.094*bars;
                cement=mix(cement,iron,1.-smoothstep(-aa,aa,grate));
            }
            gutter=mix(base,cement,pan)*(1.-.27*seam);
        }else{
            // A darker patch of broken chipseal with warm encroaching
            // grit. Keep the grouped square chips on the native grid.
            float tar=1.-smoothstep(.16,.39,road+.17*dust);
            gutter*=mix(vec3(1.),vec3(.65,.64,.62),tar);
            float wash=smoothstep(-.21,.22,cluster+.48*grit.r+.3*end_wear);
            gutter=mix(gutter,gravel,fray*(.23+.37*chips+.33*wash));
        }
        gutter*=1.-.56*(1.-smoothstep(.015,.145,road));
        tint=mix(base,mix(open_tar,gutter,curb),reach);
    }
    if(near_join>0. && walk.x>.41){
        // Reuse the two road neighbour taps. A corner has both
        // adjacent faces exposed. Break it into a clipped gravel turn.
        float corner=1.-smoothstep(.24,.445,boundary.z+.065*dust);
        vec3 edge=pavement?gravel:mix(vec3(.099,.104,.119),gravel,.26);
        tint=mix(tint,edge,corner*near_join*.89);
        float rim=1.-smoothstep(.038,.36,boundary.w+.125*dust);
        vec3 outer=kind==11?vec3(.112,.149,.053):gravel;
        tint=mix(tint,outer,rim*near_join*(.63-.33*chips));
    }
    if(entry.z>0.){
        // Both terrain IDs receive one shared profile. The curved lip
        // recedes farther into asphalt along two wheel ruts, or in the
        // middle of a narrow footpath. Keep the intact sidewalk clear.
        float broad=smoothstep(1.23,1.78,entry.z);
        float rut=abs(entry.y-.845*broad);
        float track=1.-smoothstep(.08,.39,rut+.062*flake);
        float flank=min(1.,entry.y/entry.z);
        float wing=entry.y-entry.z+.28*dust;
        float shape=1.-smoothstep(.015,.61,wing);
        shape*=smoothstep(-1.75,-.56,entry.x)*(1.-smoothstep(1.48,2.38,entry.x));
        shape*=cp16_verge==4?smoothstep(.53,.91,walk.x):smoothstep(.085,.41,walk.x);
        if(shape>.001){
            float curl=.42+.22*broad-.36*flank*flank+.29*track;
            if(cp16_verge==4 && entry.z>3.){
                // A shallow incoming lane deposits a long thin fan,
                // with a short reach into the asphalt, no sideways rut.
                curl=.14-.27*flank*flank;
                shape*=1.-smoothstep(.44,1.14,entry.x);
                if(kind==13)shape=0.;
            }
            float t=entry.x-curl+.69*dust+.15*grit.a;
            float tar=smoothstep(-.47,.74,t);
            float scour=1.-smoothstep(.03,.87,abs(t));
            vec3 asphalt=textureLod(soil_tiles,vec3(center*soil_scale,8.),0.).rgb;
            asphalt*=.94+.26*dust;
            vec3 soil=mix(sand,vec3(.278,.185,.107),.53);
            soil*=1.+.19*dust-.14*track;
            vec3 blend=mix(soil,asphalt,tar);
            blend=mix(blend,gravel,scour*(.14+.58*chips));
            if(cp16_verge==4){
                float rise=smoothstep(.015,.33,relief_corner);
                float foot=1.-smoothstep(.16,.75,abs(entry.x+.35*dust));
                blend=mix(blend,gravel*(.71+.3*chips),rise*foot*.54);
            }
            tint=mix(tint,blend,shape);
        }
    }
    return mix(base,tint,fade);
}
