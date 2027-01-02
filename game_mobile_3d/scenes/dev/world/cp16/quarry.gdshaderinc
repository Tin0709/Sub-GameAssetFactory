// CP14's flooded slate cut and the exposed ledges above the north fork.
// The compact map has a different water level and origin to the older pit.
#ifdef REFINED_SOIL
uniform float cp16_quarry=0.;
uniform int cp16_veins=0;
// A continuous wet apron shared by silt and sand. Pigment follows the
// neighbouring survey cells, with 16 px/m shell chips only in the light.
// Alpha and the geometry of the actual shoreline remain untouched.
uniform int cp16_shingle=0;
vec3 cp16_strand(vec3 under,vec3 point,vec3 face,int kind,float detail) {
    vec3 q=(floor((point-face*.018)*16.)+.5)/16.;
    vec2 rel=q.xz-domain.xy;
    vec2 uv=rel/domain.zw;
    vec3 plate=textureLod(depth_wash,uv,0.).rgb;
    float damp=plate.b;
    // Keep the light quarry benches as their own formation.
    float bank=1.-smoothstep(.7,1.,max(abs(q.x-451.)/153.,abs(q.z+303.)/122.));
    if(bank>=1.)return under;
    float field=textureLod(wash_plate,(q.xz*.27+vec2(9.,31.))/128.,0.).r-.5;
    float grains=textureLod(wash_plate,q.xz*1.57/128.,0.).r-.5;
    float flake_luma=textureLod(wash_plate,(q.xz+q.y)*5.12/128.,0.).r-.5;
    // k=3 alluvial soil, k=4 water, k=5 dry sand. The linear map
    // distinguishes a band of dry sand from a bank in grass.
    vec2 tap=vec2(.88,.38)/domain.zw;
    vec3 own=textureLod(depth_wash,uv+tap,0.).rgb+textureLod(depth_wash,uv-tap,0.).rgb;
    tap=vec2(-.38,.88)/domain.zw;
    own+=textureLod(depth_wash,uv+tap,0.).rgb+textureLod(depth_wash,uv-tap,0.).rgb;
    float sand=smoothstep(3.27,4.89,own.r*63.75);
    float earth=smoothstep(.18,.53,damp*.53+own.b*.117+field*.29+.088*grains);
    float light=field*.55+grains*.31+detail*flake_luma*.14;
    float bars=smoothstep(-.23,.17,light+.29*sand-.29*earth-.025);
    vec3 silt=mix(vec3(.23,.132,.074),vec3(.101,.069,.046),earth);
    vec3 chalk=mix(vec3(.419,.293,.164),vec3(.351,.278,.169),sand);
    float pebble=smoothstep(.16,.34,grains*.5+flake_luma*.59+field*.19)*detail;
    vec3 weather=mix(silt, chalk,bars);
    weather=mix(weather,vec3(.321,.278,.221),pebble*.8);
    weather*=1.+.31*field+(.19*grains+.11*flake_luma)*detail;
    float original=kind==5?.29:.36;
    if(cp16_shingle==2){
        float green=1.-smoothstep(.03,.24,light+(sand-.47)*.28+earth*.12);
        weather=mix(weather,vec3(.131,.142,.045)*(1.+.34*grains),green*.55);
        original=.13;
    }
    if(cp16_shingle>=3){
        // The blue channel stores 128 + 68 * (water surface - terrain)
        // in the bank. Follow it to carry the wet line through the bars.
        float low=smoothstep(.14,.36,plate.b+.079*field+.042*grains);
        float flat_sand=smoothstep(3.52,4.82,own.r*63.75);
        float soft=smoothstep(-.19,.21,field+.28*grains+.22*flake_luma*detail);
        float fringe=smoothstep(.02,.61,.43*flat_sand+.42*low-.47*soft);
        vec3 diffuse=mix(vec3(.198,.116,.060),vec3(.327,.224,.13),soft);
        vec3 umber=mix(vec3(.134,.09,.053),vec3(.228,.166,.10),soft);
        vec3 coat=mix(diffuse,umber,.68*low);
        weather=mix(coat,weather,.21+flat_sand*.67);
        weather=mix(weather,vec3(.113,.121,.046)*(1.+.36*grains),.41*fringe);
        weather*=1.+detail*(.14*grains+.08*flake_luma);
        original=.27-.13*flat_sand;
        if(cp16_shingle>=4){
            // A shallow strand is an apron of silt with a few dry bars.
            // Do not trace the whole waterway with a uniform rim.
            float beach=smoothstep(-.14,.21,field+.29*grains+.09*flake_luma);
            float trough=1.-smoothstep(.025,.23,light+.13*flat_sand);
            vec3 alluvial=mix(vec3(.177,.104,.056),vec3(.353,.241,.145),beach);
            vec3 shingle=mix(alluvial,vec3(.207,.181,.115),.42*trough);
            shingle*=1.+.37*grains+.21*flake_luma*detail;
            float coat_amount=kind==5?.79:.39;
            if(cp16_shingle==5)coat_amount*=.22+.72*trough;
            weather=mix(weather,shingle,coat_amount);
            original*=.62;
            if(cp16_shingle>=6) {
                // Along a single shelf gravel comes and goes in broad
                // shoals. Leave quiet areas of fine sand between them.
                bool wall=cp16_shingle>=8 && abs(face.y)<.45;
                // Carry the broad band around the bend. Break the smaller
                // pigment on vertical faces in wall coordinates.
                vec2 stamp=wall?vec2(q.x+q.z,q.y):q.xz;
                float layer=textureLod(wash_plate,(floor(stamp*2.)+.5)/128.,0.).r-.5;
                float crumb=textureLod(wash_plate,(floor(stamp*8.)+.5)/128.,0.).r-.5;
                if(wall)grains=mix(grains,flake_luma,.83);
                float wetbar=1.-smoothstep(-.11,.105,field+.31*grains+.126*layer+.069*crumb);
                float shallows=smoothstep(.05,.45,damp+.1*grains);
                float soaked=.29+.55*shallows;
                vec3 peat=mix(vec3(.178,.104,.051),vec3(.103,.076,.057),soaked);
                vec3 cream=mix(vec3(.375,.256,.158),vec3(.227,.139,.069),.63*shallows);
                vec3 bed=mix(cream,peat,wetbar);
                float specks=smoothstep(.16,.32,.52*crumb+.43*layer+.28*flake_luma)*detail;
                bed=mix(bed,vec3(.305,.255,.173),.63*specks);
                bed*=1.+.23*grains+.148*layer+.09*crumb;
                if(wall)bed=mix(bed,peat,.28-.23*layer);
                float amount=cp16_shingle==6 || cp16_shingle==8?.9:.55;
                weather=mix(weather,bed,amount);
            }
        }
    }
    if(abs(face.y)<.45)weather*=.80;
    return mix(under,weather,(1.-original)*(1.-bank));
}


// Sand is 5 and stone 15. The filtered copy softens only their pigment.
// Two opposing pairs in metres. The second axis is rotated before
// conversion to UV so the rectangular survey keeps a circular footprint.
float quarry_sand(vec2 cell,vec2 cp16_cut_radius){
    vec2 uv=(cell-domain.xy)/domain.zw;
    vec2 q=cp16_cut_radius/domain.zw;
    float plate=textureLod(depth_wash,uv+q,0.).r+textureLod(depth_wash,uv-q,0.).r;
    q=vec2(cp16_cut_radius.y,-cp16_cut_radius.x)/domain.zw;
    plate+=textureLod(depth_wash,uv+q,0.).r+textureLod(depth_wash,uv-q,0.).r;
    return clamp(1.5-plate*6.375,0.,1.);
}

// Sample category before blending. Filtered material numbers would turn
// forest beside stone into a gravel or a trail that does not exist.
vec2 cp16_rock_margin(vec2 chart){
    float owner=round(textureLod(survey,chart,0.).r*255.);
    return vec2(float(owner<=2.),float(owner==5.));
}

// The same 16 px/m slab and split ink as the freestanding moss rocks.
// The underlying survey already includes the shadow at a real joint.
vec3 cp16_exposed_slate(vec3 base,vec3 point,vec3 face,float detail,float lip,float recess,float site){
    bool overgrown=cp16_veins>=4;
    bool wall=abs(face.y)<.52;
    vec3 tile_pos=(floor((point-face*.012)*16.)+.5)/16.;
    vec2 centre=floor(tile_pos.xz)+.5;
    vec2 shift=tile_pos.xz-centre;
    vec2 addr=(centre-domain.xy)/domain.zw;
    vec2 delta=sign(shift)/domain.zw;
    vec2 edge=abs(shift);
    vec2 soil=cp16_rock_margin(addr+vec2(delta.x,0.))*edge.x*(1.-edge.y)
             +cp16_rock_margin(addr+vec2(0.,delta.y))*edge.y*(1.-edge.x)
             +cp16_rock_margin(addr+delta)*edge.x*edge.y;
    float down=0.;
    if(wall){
        // paint_shelves stores the unbroken summit in half blocks.
        float summit=.5*(round(textureLod(survey,addr,0.).b*255.)-128.);
        down=max(0.,summit-tile_pos.y);
    }
    vec2 sheet=wall?vec2(abs(face.x)>.5?tile_pos.z:tile_pos.x,tile_pos.y):tile_pos.xz;
    vec4 slabs=textureLod(relief,vec3(sheet*.125,0.),1.8*(1.-detail))-.502;
    slabs*=detail;

    // A shallow dip through several risers and a cross joint shared by
    // the upper surfaces and the vertical cuts. No repeated height bands.
    vec2 axis=vec2(tile_pos.x-.47*tile_pos.z,tile_pos.z+.47*tile_pos.x);
    float mass=textureLod(wash_plate,(axis*vec2(.18,.25)+tile_pos.y*.026)/128.,0.).r-.5;
    float dip=tile_pos.y+dot(axis,vec2(.123,-.085))+mass*1.42;
    float fault=textureLod(wash_plate,(vec2(axis.x*.17,dip*.76)+vec2(41.,9.))/128.,0.).r-.5;
    float fracture=textureLod(wash_plate,(axis*vec2(.82,.59)+tile_pos.y*vec2(.085,-.12))/128.,0.).r-.5;
    float peel=textureLod(wash_plate,(axis*vec2(1.89,2.63)+tile_pos.y*.57)/128.,0.).r-.5;
    float chip=fracture*.28+detail*(peel*.12+slabs.b*.18);
    float lode=fault+.39*mass+chip;
    float pale=smoothstep(.063,.155,lode);
    float cold=1.-smoothstep(-.21,-.106,lode);
    float cleft=smoothstep(.10,.32,fracture+.41*mass)*(1.-smoothstep(.012,.047,abs(lode+.03)));
    vec3 body=mix(vec3(.143,.151,.188),vec3(.226,.194,.170),smoothstep(-.24,.23,mass+chip));
    body=mix(body,vec3(.095,.106,.136),cold*.77);
    body=mix(body,vec3(.32,.282,.242),pale*.76);
    float split=smoothstep(.18,.3,-slabs.b);
    body*=1.+.68*slabs.b-.16*split+.26*chip-.22*cleft;

    // A broken moss mat can turn over an exposed upper lip. Its
    // denser heart stops sooner down the wall than the olive fringe.
    float rooted=smoothstep(.045,.46,soil.x);
    float scree=smoothstep(.045,.45,soil.y);
    float spill=1.-smoothstep(.06,.63,down-.29*fracture);
    float shade_pool=.79*mass-.48*fracture+.29*fault+slabs.r*.47+.083*peel*detail;
    float growth=shade_pool+.32*rooted+.061*recess-.12*site-.35*scree;
    growth+=.054*spill-.21*(1.-spill)-.063*smoothstep(20.,34.,tile_pos.y);
    float moss=smoothstep(.074,.168,growth);
    vec3 olive=mix(vec3(.117,.164,.049),vec3(.282,.298,.091),smoothstep(-.22,.24,fault+chip));
    // Sand on both sides leaves unsheltered caps dry. Continue the
    // mineral streak over a lip instead of painting each tread separately.
    float sandbelt=0.;
    if(cp16_veins>=5){
        vec2 s=1./domain.zw;
        float beds=cp16_rock_margin(addr+vec2(s.x,0.)).y+cp16_rock_margin(addr-vec2(s.x,0.)).y;
        beds+=cp16_rock_margin(addr+vec2(0.,s.y)).y+cp16_rock_margin(addr-vec2(0.,s.y)).y;
        sandbelt=smoothstep(.35,2.,beds+.34*scree);
        if(cp16_veins>=6){
            float fracture_band=1.-smoothstep(.56,1.71,abs(fract(dot(axis,vec2(.086,.053))+.033*tile_pos.y+.093*mass+.5)-.5)*9.6+.62*chip);
            float cut=smoothstep(-.13,.28,fault+mass*.48+.24*fracture);
            body*=1.-fracture_band*(.08+.30*cut);
            shade_pool-=.25*fracture_band*cut;
        }
    }
    if(overgrown){
        // Broad liverwort colonies creeping in from the turf, with
        // exposed shale left between patches rather than a green rim.
        float mat=shade_pool-.26*fault+.29*rooted-.164*site-.38*scree;
        float core=smoothstep(.084,.189,mat+.12*spill-.29*down+.17*slabs.a);
        float fringe=smoothstep(-.098,.021,mat+.047*spill-.18*down);
        vec3 under=mix(vec3(.111,.113,.079),vec3(.214,.204,.111),pale);
        body=mix(body,under,fringe*.75);
        olive=mix(vec3(.091,.149,.035),vec3(.268,.309,.083),smoothstep(-.12,.17,fracture+slabs.a+.086*lip));
        moss=max(core,moss*.73);
    }
    if(cp16_veins>=5){
        moss*=1.-.98*sandbelt;
        vec3 cap=vec3(.375,.29,.176)*(1.+.31*chip+.20*mass+.13*fault);
        body=mix(body,cap,sandbelt*(wall?.49:.91));
    }
    body=mix(body,olive*(1.+.54*slabs.a+.24*chip),moss*.91);
    float drift=scree*(wall?.28:.83)*smoothstep(-.33,.097,mass+.27*fault+.14*fracture);
    body=mix(body,vec3(.362,.278,.164)*(1.+.45*chip),drift);
    body*=clamp(4.92*base.g,.54,1.15);
    return mix(base,body,cp16_quarry*(overgrown?.90:.79));
}

float cp16_quarry_mask(vec3 point){
    vec2 pit=abs(point.xz-vec2(451.,-303.));
    return 1.-smoothstep(0.,1.,max((pit.x-133.)/22.,(pit.y-100.)/24.));
}
vec3 quarry_finish(vec3 base,vec3 point,vec3 face,bool rock,float detail,float lip,float recess){
    float site=cp16_quarry_mask(point);
    // Keep the original warm gravel and submerged toe in both rock trials.
    bool crag=cp16_veins>=3;
    float exposed=crag && rock?1.-site*(1.-smoothstep(-1.4,.7,point.y)):0.;
    // Keep quarry tailings contiguous. One ledge may contain sand,
    // rock and grass arranged in a stair. The quarry mask is shared
    // across those neighbours, while the woodland rind is not.
    if(cp16_veins>=7) exposed*=1.-smoothstep(.01,.48,site);
    if(exposed>=1.)
        return cp16_exposed_slate(base,point,face,detail,lip,recess,site);
    bool soft_slate=cp16_veins==1 || crag;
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
        // The baked 3x3 slope test marks a strip of stone on BOTH
        // sides of a cut, even where the top is a level sand terrace.
        // On dry benches let loose fines spill over that strip. Keep
        // the four original reads and the close spacing at wet toes.
        float cp16_cut_dry=0.;
        vec2 cp16_cut_taps=vec2(.457);
        if(cp16_veins>=8 && face.y>.96){
            cp16_cut_dry=smoothstep(.48,.86,site)*smoothstep(-1.38,.42,cell.y);
            vec2 cp16_cut_spread=vec2(1.93+.67*bed,.76+.32*facet);
            if(cp16_veins>=9){
                // Retain the cool foot at the base of a wall or a boulder.
                // Dust collects on high exposed shelves, less in damp hollows.
                float dry_shelf=smoothstep(3.5,10.,cell.y-.32*bed);
                cp16_cut_dry*=mix(.29,.93,dry_shelf)*(1.-smoothstep(.02,.52,recess));
                cp16_cut_spread=mix(vec2(1.24,.42),cp16_cut_spread,.34+.66*dry_shelf);
            }
            cp16_cut_taps=mix(cp16_cut_taps,cp16_cut_spread,cp16_cut_dry);
        }
        float bar=quarry_sand(q+vec2(.15*facet,.17*bed),cp16_cut_taps);
        drift=smoothstep(.18,.91,bar+.30*bed+.23*breaks);
        if(cp16_cut_dry>0.){
            // Large patches share a world-space bed across successive
            // treads. An isolated outcrop still shows its blue core.
            float cp16_cut_fines=1.31*bar+.20+.81*bed+.26*facet+.052*grain*detail;
            float cp16_cut_settle=smoothstep(.025,.78,cp16_cut_fines);
            if(cp16_veins>=9)cp16_cut_settle=mix(drift,cp16_cut_settle,.59);
            drift=mix(drift,cp16_cut_settle,cp16_cut_dry);
        }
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
    if(cp16_veins>0){
        // A flake bed crosses the man-made steps. Rippled sand only
        // stays on sheltered terraces. The seams turn down the face.
        float fault=textureLod(wash_plate,(floor(plane*2.)*.5+31.)*vec2(.101,.29)/128.,0.).r-.5;
        float rind=textureLod(wash_plate,(floor(plane*4.)*.25-9.)*vec2(.49,.81)/128.,0.).r-.5;
        float ph=.84*bed+.61*facet+.41*fault+.23*rind+.09*flake*detail;
        float beach=smoothstep(.04,.57,drift-.47+ph*.61+.16*(1.-wet));
        float rack=smoothstep(-.12,.32,fault+bed*.72+.21*rind+.14*flake);
        float vein=abs(fract(.066*q.x+.127*q.y+.17*cell.y+.29*fault+.08*rind+.024*flake)-.5);
        float lode=(1.-smoothstep(.02,.075,vein))*(.15+.85*rack);
        float seam=1.-smoothstep(.018,.093,abs(vein-.10));
        vec3 smoke=mix(vec3(.093,.110,.157),vec3(.22,.206,.215),rack);
        smoke=mix(smoke,vec3(.27,.157,.091),smoothstep(.14,.42,ph+stain*.13)*.74);
        smoke*=1.+.31*breaks+.46*lode*detail-.19*seam;
        vec3 fines=mix(vec3(.19,.126,.089),vec3(.415,.322,.195),smoothstep(-.29,.32,ph));
        fines*=1.+.29*breaks+.14*rind;
        float seam_dark=(1.-smoothstep(-.27,.11,fault+.4*rind+.24*bed));
        float bank_mix=beach*(1.-.7*seam_dark);
        vec3 shale=mix(smoke,fines,bank_mix);
        float colonize=smoothstep(.07,.29,.55*bed-.47*facet-.45*rind+.12*lip+.06*recess);
        float survival=wall?.37:1.;
        float hair=soft_slate?.58:.88;
        shale=mix(shale,olive*(1.+.40*ph),survival*hair*colonize);
        shale*=1.+.07*lip-.21*recess-.19*wet;
        if(wall)shale*=.88-.16*smoothstep(.65,1.,drop);
        stone=mix(stone,shale,soft_slate?.61:.89);
    }
    if(cp16_veins==16 && site>0. && cell.y>-.7){
        // Iron-rich beds run through both the face and the apron.
        // The same broken stratum crosses material and tile boundaries.
        float spine=.087*q.x+.14*q.y-.37*cell.y+.78*bed+.14*facet;
        float bedding=abs(fract(spine)-.5);
        float group=smoothstep(-.25,.08,bed+.47*facet+.08*flake);
        float ash=1.-smoothstep(.095,.31,bedding+.11*facet);
        float seam_mask=smoothstep(-.35,.14,facet+.56*bed)*ash;
        float grade=smoothstep(-.13,.26,bed-.54*facet+.1*flake);
        vec3 dark=vec3(.087,.093,.11);
        vec3 ochre=vec3(.34,.181,.096);
        vec3 shale_mass=mix(dark,vec3(.246,.232,.217),group);
        shale_mass=mix(shale_mass,ochre,grade*.70);
        shale_mass*=1.+.36*breaks-.23*seam_mask+.21*quartz;
        float wall_mix=wall?.69:.29;
        float pigment=(wall_mix+.28*seam_mask+.21*grade)*(1.-.34*drift);
        float moss_bed=smoothstep(.10,.31,.61*bed+.52*facet+.13*flake+.09*recess);
        shale_mass=mix(shale_mass,vec3(.118,.137,.047)*(1.+.43*breaks),.89*moss_bed);
        pigment+=.31*moss_bed+.16;
        stone=mix(stone,shale_mass*(1.-.16*recess+.055*lip),clamp(pigment,0.,.95)*site*smoothstep(-.7,.4,cell.y));
    }
    vec3 finish=mix(base,stone,weight*.91);
    if(exposed>0.)
        finish=mix(finish,cp16_exposed_slate(base,point,face,detail,lip,recess,site),exposed);
    return finish;
}
#endif
