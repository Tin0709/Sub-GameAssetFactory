// CP14's flooded slate cut and the exposed ledges above the north fork.
// The compact map has a different water level and origin to the older pit.
#ifdef REFINED_SOIL
uniform float cp16_quarry=0.;

// Sand is 5 and stone 15. The filtered copy softens only their pigment.
// Four short offsets retain the haul bench but suppress one-cell islands.
float quarry_sand(vec2 cell){
    vec2 uv=(cell-domain.xy)/domain.zw;
    vec2 q=vec2(.457)/domain.zw;
    float plate=textureLod(depth_wash,uv+q,0.).r+textureLod(depth_wash,uv-q,0.).r;
    q.y=-q.y;
    plate+=textureLod(depth_wash,uv+q,0.).r+textureLod(depth_wash,uv-q,0.).r;
    return clamp(1.5-plate*6.375,0.,1.);
}

vec3 quarry_finish(vec3 base,vec3 point,vec3 face,bool rock,float detail,float lip,float recess){
    vec2 pit=abs(point.xz-vec2(451.,-303.));
    float site=1.-smoothstep(0.,1.,max((pit.x-133.)/22.,(pit.y-100.)/24.));
    float fork=rock?1.-smoothstep(28.,55.,length(point.xz-vec2(-169.,-402.))):0.;
    float weight=max(site,fork)*cp16_quarry;
    if(weight<=0.)return base;
    bool wall=abs(face.y)<.52;
    vec3 cell=(floor((point-face*.012)*16.)+.5)/16.;
    vec2 q=cell.xz;
    float bed=textureLod(wash_plate,(q+vec2(.38,-.24)*cell.y)*(.184/128.),0.).r-.5;
    vec2 plane=vec2(q.x-.48*q.y+.21*cell.y,.64*q.x+q.y+.45*cell.y);
    float facet=textureLod(wash_plate,plane*vec2(.78,1.31)/128.,0.).r-.5;
    float flake=textureLod(wash_plate,(plane*4.6+cell.y*2.)/128.,0.).r-.5;
    float grain=clamp(base.g/(rock?.20:(wall?.116:.424))-.99,-.23,.23);
    float breaks=facet+.41*bed+detail*(.37*flake+.29*grain);
    float drift=0.;
    if(site>0.){
        float bar=quarry_sand(q+vec2(.15*facet,.17*bed));
        drift=smoothstep(.18,.91,bar+.30*bed+.23*breaks);
        if(wall)drift*=.46;
    }

    // Continuous bedding intersects the stepped walls and flat benches.
    // A broken mineral seam and a darker parting follow the same dip.
    float layer=cell.y-.083*q.x+.047*q.y+.73*bed+.12*breaks;
    float plane_y=fract(.213*layer+.061*max(0.,bed))*4.69;
    float stain=smoothstep(.31,.84,plane_y)*(1.-smoothstep(1.12,1.78,plane_y));
    float split=(1.-smoothstep(.013,.119,abs(plane_y-1.76)))*smoothstep(-.21,.13,facet);
    float quartz=(1.-smoothstep(.022,.16,abs(plane_y-1.56)))*smoothstep(-.07,.28,breaks);
    float warm=smoothstep(-.21,.27,bed+.39*facet);
    vec3 slate=mix(vec3(.132,.158,.184),vec3(.225,.213,.194),warm);
    slate=mix(slate,vec3(.296,.212,.146),stain*(.24+.42*warm));
    slate*=1.+detail*(.43*grain+.055*flake+.43*quartz-.31*split);
    vec3 grit=mix(vec3(.345,.277,.193),vec3(.482,.382,.236),smoothstep(-.26,.24,bed-.53*facet));
    grit*=1.+detail*(.32*grain+.086*flake);
    vec3 stone=mix(slate,grit,drift);

    // Damp, sheltered pockets carry the moss across a lip in small groups.
    // Retain the original voxel occlusion and contact at the foot of a wall.
    float drop=wall?((face.x+face.z)>0.?1.-across_panel:across_panel):0.;
    float wet=site*(1.-smoothstep(-1.62,-.53,cell.y+.41*facet));
    float pocket=.69*bed-.54*facet+.26*flake*detail+.17*recess+.11*lip;
    float moss=smoothstep(.162,.327,pocket+.086*fork+.083*wet-.17*drop)*(1.-drift*.86);
    vec3 olive=mix(vec3(.086,.129,.064),vec3(.198,.252,.079),smoothstep(-.32,.25,breaks));
    stone=mix(stone,olive,.78*moss);
    stone*=mix(vec3(1.),vec3(.59,.69,.74),wet*(.79-.26*drift));
    stone*=1.+.14*breaks+.075*lip-.21*recess;
    if(wall)stone*=.87-.18*smoothstep(.65,1.,drop);
    return mix(base,stone,weight*.91);
}
#endif
