// Optional CP16 response for the river and falls in earth.gdshader.
// Use the existing geometry, water clock, surveyed depth and reflections.
#ifdef BRUSH
uniform bool cp16_water = false;
uniform int cp16_tide=0;
uniform bool cp16_falls = false;
uniform bool cp16_current = false;
uniform bool cp16_stream_shade = false;
uniform int cp16_ripples = 0; // 1: early trial, 2: canopy, 4: rolling foam, 8: low ledge finish
// 16: rock chutes, 32: foam columns, 64: upward normal, 128: shared flow normal
// 256: low sill jets, 512: rock wakes, 1024: distinguish broad and narrow sills
// 2048: split at the stepped outcrops that cover two adjoining panels
// 4096: daylight transmitted through the low sheet and into its own shadow
uniform ivec2 cp16_stream_count = ivec2(0);
uniform vec4 cp16_mouth_bounds = vec4(0.);
uniform vec4 cp16_mouths[8]; // xz centre and half extents of a shared edge
uniform vec4 cp16_riffles[13]; // xz centre, radius squared and upper level
uniform vec4 cp16_sluices[13]; // xz mean flow, height, half width for rock chutes only
uniform vec4 cp16_ed_rests[13]; // signed distances across the current at the wet stones
uniform vec4 cp16_span = vec4(0.); // center xz, half width and length
uniform vec4 cp16_axis = vec4(0.); // unit direction xz, deck level, post spacing
uniform vec2 cp16_head = vec2(0.); // landing half extents
uniform vec4 cp16_guide = vec4(0.); // guide position and radius

// Distance is evaluated on flowing, horizontal, non-rapid cells only.
// A dry gap between two segments keeps its own rounded end on either side.
float cp16_estuary(vec2 at, float broad) {
    if (any(lessThan(at,cp16_mouth_bounds.xy-4.)) ||
        any(greaterThan(at,cp16_mouth_bounds.zw+4.))) return 0.;
    float cp16_gap2 = 16.;
    for (int i=0;i<cp16_stream_count.x;i++) {
        vec4 cp16_edge = cp16_mouths[i];
        vec2 cp16_sep = max(abs(at-cp16_edge.xy)-cp16_edge.zw,vec2(0.));
        cp16_gap2 = min(cp16_gap2,dot(cp16_sep,cp16_sep));
    }
    return 1.-smoothstep(.04,3.23+1.35*broad,sqrt(cp16_gap2));
}

// One world-aligned veil across both faces of a corner. Longitudinal
// streaks are anchored at the surveyed fall, with animation left to the
// existing bubble layers. A negative result selects the original cascade.
float cp16_runoff(vec3 point,vec2 tangent) {
    for (int i=0;i<cp16_stream_count.y;i++) {
        vec4 cp16_drop = cp16_riffles[i];
        vec2 cp16_xy = (floor(point.xz*16.)+.5)/16.-cp16_drop.xy;
        if (point.y>cp16_drop.w+.02 || point.y<cp16_drop.w-.52 ||
            dot(cp16_xy,cp16_xy)>cp16_drop.z) continue;
        // The original surface treatment only registered half steps.
        if ((cp16_ripples & 4) != 0 && cp16_sluices[i].z>.75) continue;
        vec2 cp16_axis_uv = vec2(dot(cp16_xy,vec2(-tangent.y,tangent.x)),
                                 dot(cp16_xy,tangent));
        vec2 cp16_crest_uv = cp16_drop.xy+cp16_axis_uv*vec2(1.42,.26);
        float cp16_swell = textureLod(wash_plate,cp16_crest_uv/128.,0.).r-.5;
        float cp16_thread = textureLod(wash_plate,(cp16_crest_uv*2.21+cp16_axis_uv*.43)/128.,0.).r-.5;
        float cp16_run = smoothstep(-.092,.187,cp16_swell+.42*cp16_thread);
        if ((cp16_ripples & 5) != 0) {
            // The shared pass uses the same weight for horizontal foam
            // and the dark fallback on a vertical face. Keep the broken
            // foam footprint, letting the sheet supply its own colour.
            float cp16_below = cp16_drop.w-point.y;
            float cp16_wall = smoothstep(.0002,.014,min(cp16_below,.5-cp16_below));
            float cp16_wall_mix = (cp16_ripples & 4) != 0 ? 1. : .79;
            cp16_run += (1.-cp16_run)*(cp16_wall_mix*cp16_wall*day*(1.-pool_night));
        }
        return cp16_run;
    }
    return -1.;
}

void cp16_strands(vec3 point, vec3 face, bool cascade, int reach, float clock,
                   float footprint, float grain, float turbulence, float broken,
                   float froth, float impact, inout float foam, inout vec3 dye) {
#ifdef HOMESTEAD
    if (breakwater <= 0. || (!cascade && impact <= 0.)) return;
    // A single pattern follows the lip around the corners and breaks up
    // its footprint below. Use the same world pixels as the moving foam.
    vec2 cell = (floor(point.xz*16.)+.5)/16.;
    float feed = textureLod(wash_plate,cell*(.94/128.),0.).r-.5;
    float rush = smoothstep(-.23,.24,feed+.24*turbulence+.10*broken);
    float fine = 1.-smoothstep(.08,.26,footprint);
    if (!cascade) {
        // The existing impact mask bounds the spray at the surveyed
        // lip and plunge. Leave quieter parts of the pool untouched.
        float air = smoothstep(-.23,.27,.46*turbulence+.48*broken+.23*grain);
        float lace = mix(.48,air,fine);
        float plume = .12+.55*rush+.25*lace+.16*froth;
        float cover = smoothstep(.08,.86,impact+.23*(rush-.5)+.15*(lace-.5));
        float gain = reach==1 ? .08+.67*rush : mix(.14,plume,cover);
        // Pool foam gathers at a few intersecting streams. Keep the
        // crest discontinuous along equal-height stair-step runs.
        if (cp16_current) gain *= .35+.65*smoothstep(.17,.77,rush+.17*air);
        foam *= mix(1.,gain,smoothstep(0.,.17,impact));
        foam = min(foam,.93);
        return;
    }
    // Each panel spans the whole drop (0.5–3 m here). Reverse the
    // winding when the camera sees the low cell through the sheet.
    bool forward = (face.x+face.z>0.) != (reach==2);
    float down = forward ? 1.-across_panel : across_panel;
    // For short drops the same white edges used to swallow both banks.
    float height_m = fwidth(point.y)/max(.0001,fwidth(across_panel));
    float ledge = 1.-smoothstep(.56,1.31,height_m);
    // Elongated moving threads cross the current even where a face is
    // parallel to it. The clock advances by whole repeats in 3600 s.
    float fall = (floor(-point.y*16.)+.5)/16.;
    vec2 uv = vec2(dot(cell,vec2(8.3,-6.7)),dot(cell,vec2(1.7,2.6))+fall*1.13)/128.;
    uv.y -= clock*(93./3600.);
    float thread = (textureLod(wash_plate,uv,0.).r-.5)*fine;
    float veil = smoothstep(-.24,.31,thread+.56*turbulence+.26*broken+.21*feed);
    float bead = smoothstep(.11,.39,thread+.33*turbulence+.12*grain);
    float fringe = 1.-smoothstep(.008,.036+.11*veil+.068*rush,down);
    float toe = smoothstep(.91-.20*veil-.13*rush,1.,down);
    float bubbles = max(fringe*(.09+.43*veil+.16*rush),toe*(.20+.43*rush+.18*veil));
    foam = min(.89,.046*froth+bead*(.075+.25*rush)+breakwater*bubbles);
    dye = mix(vec3(.106,.201,.262),vec3(.238,.387,.425),.58*veil+.42*rush);
    foam *= 1.-ledge*(1.-toe)*(.78-.42*rush);
    dye = mix(dye,vec3(.207,.38,.431)+.04*veil,ledge*.78);
    if (cp16_current) {
        // Low riffles are only half a metre tall. Avoid a continuous
        // bright cyan step at the top, especially under cool skylight.
        vec3 wisp = mix(vec3(.172,.254,.281),vec3(.243,.365,.378),veil);
        dye = mix(dye,wisp,ledge*(.92-.31*rush));
        foam *= 1.-ledge*(.65-.45*rush);
        if ((cp16_ripples & 1) != 0 && height_m<1.46 && day>.02) {
            // A half-step can face away from the sun while its adjoining
            // face is fully lit. Feed both with the same running sheet,
            // lifting the shaded return without changing physical normals.
            float cp16_short = (1.-smoothstep(1.04,1.46,height_m))*day*(1.-pool_night);
            float cp16_back = 1.-smoothstep(-.32,.23,dot(face.xz,sun_axis.xz));
            float cp16_filament = smoothstep(.31,.81,.44*rush+.56*veil+.17*bead);
            vec3 cp16_sheet = mix(vec3(.194,.291,.325),vec3(.263,.371,.391),cp16_filament);
            // Sample the filtered bed on the edge itself so that both
            // sides of a shallow lip inherit the sand at its landing.
            float cp16_depth = textureLod(depth_wash,(point.xz-domain.xy)/domain.zw,0.).b;
            float cp16_silt = 1.-smoothstep(.65,.845,cp16_depth);
            cp16_sheet = mix(cp16_sheet,vec3(.346,.319,.274),.67*cp16_silt);
            dye = mix(dye,cp16_sheet*(1.+.39*cp16_back),cp16_short);
            // Leave a few moving streaks at the foot of the fall instead
            // of tracing each metre of the upper rim with a white line.
            foam *= mix(1.,.22+.59*cp16_filament+.14*toe,cp16_short);
        }
    }
#endif
}

#if defined(HOMESTEAD) && defined(FOAM_MAP)
// Match EDDY_HALF_SPAN in water_response.gd. Preserve the original
// strands and stone placement at narrow metre-high drops.
bool cp16_ed_apply(vec4 cp16_ed_source) {
    if ((cp16_ripples & 256)==0 || cp16_ed_source.z>1.) return false;
    return (cp16_ripples & 1024)==0 || cp16_ed_source.z<.75 || cp16_ed_source.w>=12.;
}

// Trace toward the sun across the existing one-cell lip mask. Cardinal
// bits describe the first face crossed. At an outside corner a diagonal
// bit only counts when the ray crosses both edges before crest height.
float cp16_ed_shadow(int edges, vec2 cell_uv, float fall_height) {
    vec2 cp16_ed_ray = sun_axis.xz*(fall_height/max(.23,sun_axis.y));
    vec2 cp16_ed_span = abs(cp16_ed_ray);
    vec2 cp16_ed_dist = mix(cell_uv,1.-cell_uv,step(vec2(0.),cp16_ed_ray));
    vec2 cp16_ed_hit = smoothstep(vec2(-.063),vec2(.12),cp16_ed_span-cp16_ed_dist)
                     * smoothstep(vec2(.01),vec2(.14),cp16_ed_span);
    int cp16_ed_xbit = cp16_ed_ray.x<0.?1:2;
    int cp16_ed_zbit = cp16_ed_ray.y<0.?4:8;
    int cp16_ed_diag = 16 << ((cp16_ed_ray.x<0.?0:1)+(cp16_ed_ray.y<0.?0:2));
    float cp16_ed_order = smoothstep(-.042,.042,
        cp16_ed_span.x*cp16_ed_dist.y-cp16_ed_span.y*cp16_ed_dist.x);
    float cp16_ed_seen = mix((edges & cp16_ed_zbit)!=0?cp16_ed_hit.y:0.,
                             (edges & cp16_ed_xbit)!=0?cp16_ed_hit.x:0.,cp16_ed_order);
    if ((edges & cp16_ed_diag)!=0) cp16_ed_seen = max(cp16_ed_seen,min(cp16_ed_hit.x,cp16_ed_hit.y));
    return cp16_ed_seen*smoothstep(.17,.44,sun_axis.y);
}

// At the low steps, the long-lived jets belong to the channel, not to
// individual square panels. Connect irregularly spaced pockets of air on
// the lip, then fan the same jets out over the shadow in the lower pool.
void cp16_eddy(int index, vec2 strip, vec4 course, bool wall, bool upper,
               float lee, float deep, float lane, float lace, float fibre, float froth,
               inout float foam, inout vec3 dye) {
    float cp16_ed_mix = smoothstep(.03,.81,day)*(1.-pool_night)*breakwater;
    float cp16_ed_head = course.z*2.-1.; // half and full steps
    float cp16_ed_crest = abs(strip.y+course.z);
    float cp16_ed_foot = abs(strip.y);
    float cp16_ed_fall = clamp(1.+strip.y/course.z,0.,1.);
    bool cp16_ed_select = (cp16_ripples & 1024)!=0;
    bool cp16_ed_broad = cp16_ed_select && course.z>.75;
    // Unequal broad openings, independent of the one-metre terrain grid.
    float cp16_ed_u = strip.x*(.82-.19*cp16_ed_head)+cp16_riffles[index].w*.47;
    vec2 cp16_ed_knots = fract((floor(cp16_ed_u)+vec2(0.,1.))*.618034+.28);
    float cp16_ed_feed = mix(cp16_ed_knots.x,cp16_ed_knots.y,smoothstep(.09,.91,fract(cp16_ed_u)));
    float cp16_ed_jet = smoothstep(.26,.72,.71*cp16_ed_feed+.24*lane+.09*deep);
    float cp16_ed_shelter = 0.;
    bool cp16_ed_spur = (cp16_ripples & 2048)!=0;
    if ((cp16_ripples & 512)!=0 && (!cp16_ed_select || cp16_ed_broad || cp16_ed_spur)) {
        // The grounded caps interrupt the sheet. Route aeration around
        // their flanks, keeping a dark, widening lee behind each toe.
        vec4 cp16_ed_gaps = abs(vec4(strip.x)-cp16_ed_rests[index]);
        float cp16_ed_gap = min(min(cp16_ed_gaps.x,cp16_ed_gaps.y),min(cp16_ed_gaps.z,cp16_ed_gaps.w));
        cp16_ed_gap += .10*fibre;
        // The group spans both faces and has a shallower, wider toe.
        // Split the jet outside that toe and leave a quiet strip behind.
        if (cp16_ed_spur) cp16_ed_gap *= .61-.064*cp16_ed_fall;
        cp16_ed_shelter = 1.-smoothstep(.17,.62+.20*cp16_ed_fall,cp16_ed_gap);
        float cp16_ed_side = 1.-smoothstep(.07,.39,abs(cp16_ed_gap-.69));
        cp16_ed_jet = max(cp16_ed_jet,.88*cp16_ed_side)*(1.-.92*cp16_ed_shelter);
    }
    float cp16_ed_fast = (.71+.19*cp16_ed_head+.10*deep)*cp16_ed_jet;
    float cp16_ed_air = smoothstep(.17,.87,.53*lace+.28*froth+.19*lane+.21*fibre);
    float cp16_ed_curl = 1.-smoothstep(.009,.063+.14*cp16_ed_fast+.058*cp16_ed_air,cp16_ed_crest);
    float cp16_ed_white = cp16_ed_curl*cp16_ed_fast*(.18+.49*cp16_ed_air);
    float cp16_ed_width = (wall?.066:.14)+(wall?.26:.59)*cp16_ed_fast*(.77+.23*cp16_ed_air);
    float cp16_ed_toe = 1.-smoothstep(.06,1.,cp16_ed_foot/cp16_ed_width);
    float cp16_ed_splash = cp16_ed_toe*(.075+.77*cp16_ed_fast)*(.52+.48*cp16_ed_air);
    if (cp16_ed_select && !cp16_ed_broad) {
        // A half step only has eight vertical pixels. Let fine flecks
        // cross its lip between the brighter bursts in the plunge pool.
        cp16_ed_white = cp16_ed_curl*(.023+.21*cp16_ed_air)*(.94-.69*cp16_ed_jet);
        cp16_ed_splash *= .64+.24*lane;
    }
    if (wall) {
        float cp16_ed_lines = (.04+.29*cp16_ed_air)*(.12+.88*cp16_ed_fast)*(.57+.43*cp16_ed_fall);
        if (cp16_ed_broad) {
            // Keep the original moving vertical filaments inside each
            // wide opening. The taller sheet has room for both layers.
            cp16_ed_lines = max(cp16_ed_lines,(.76*foam+.083*lace)*(1.-.81*cp16_ed_shelter));
        }
        vec3 cp16_ed_sheet = mix(vec3(.316,.321,.286),vec3(.177,.299,.336),deep);
        cp16_ed_sheet += vec3(.043,.052,.049)*(.44*lane+.56*cp16_ed_fast);
        cp16_ed_sheet *= 1.-.24*cp16_ed_shelter;
        if ((cp16_ripples & 8192)!=0) {
            // The falling water opens in tongues. A thin contact remains
            // at the bottom where the jet curls into the darker pool.
            float cp16_chute = smoothstep(.18,.77,cp16_ed_jet+.26*fibre);
            float cp16_fan = smoothstep(.16,.81,cp16_ed_air)*cp16_chute;
            cp16_ed_sheet *= (.84+.26*cp16_chute)*(.87+.13*smoothstep(.02,.27,cp16_ed_fall));
            cp16_ed_lines += .37*cp16_fan*(.61+.39*cp16_ed_fall);
            cp16_ed_white *= .29+.71*cp16_chute;
        }
        dye = mix(dye,cp16_ed_sheet,cp16_ed_mix);
        foam = mix(foam,min(.89,max(cp16_ed_white,cp16_ed_splash)+cp16_ed_lines),cp16_ed_mix);
    } else {
        float cp16_ed_zone = 1.-smoothstep(.47,1.,upper?cp16_ed_crest/.24:cp16_ed_foot/.84);
        float cp16_ed_strand = upper?.81*cp16_ed_white:cp16_ed_splash+.074*cp16_ed_air*cp16_ed_fast;
        float cp16_ed_cover = cp16_ed_mix*cp16_ed_zone;
        if ((cp16_ripples & 4096)!=0 && !upper) {
            // Carry pale silt and aerated jets across the blue bed shadow.
            // Stop at the foot of the actual stones and inside this cell.
            cp16_ed_cover = mix(cp16_ed_cover,cp16_ed_mix*(1.-smoothstep(.55,1.,cp16_ed_foot)),lee);
            float cp16_ed_through = lee*(1.-cp16_ed_shelter);
            if ((cp16_ripples & 8192)!=0)
                cp16_ed_through *= (.73+.27*cp16_ed_jet)*smoothstep(.0,.20,cp16_ed_foot);
            float cp16_ed_burst = (.16+.29*cp16_ed_air)*(.44+.56*cp16_ed_fast);
            cp16_ed_strand = max(cp16_ed_strand,cp16_ed_through*cp16_ed_burst);
            dye += vec3(.10,.092,-.018)*cp16_ed_through*cp16_ed_cover*(.74+.26*cp16_ed_fast);
        } else if (cp16_ed_broad && !upper) {
            // The crest shadows the lower bed when the sun is upstream.
            // Carry air across the actual shadow length without lighting
            // the rest of the reach, or painting over the stone contacts.
            float cp16_ed_length = max(0.,-dot(course.xy,sun_axis.xz))*course.z/max(.21,sun_axis.y);
            float cp16_ed_cast = smoothstep(.0,.29,cp16_ed_length-cp16_ed_foot)*(1.-cp16_ed_shelter);
            float cp16_ed_spray = (.11+.28*cp16_ed_air)*(.40+.60*cp16_ed_jet);
            cp16_ed_strand = max(cp16_ed_strand,cp16_ed_cast*cp16_ed_spray);
            dye *= 1.+vec3(.27,.11,.016)*cp16_ed_cast*cp16_ed_cover;
        }
        foam = mix(foam,max(.07*foam,cp16_ed_strand),cp16_ed_cover);
        dye *= 1.-.32*cp16_ed_shelter*cp16_ed_cover;
    }
}
#endif

void cp16_cataract(inout vec3 pool_fill, vec3 point, vec3 face, bool cascade, int reach, float clock,
                   float footprint, float grain, float turbulence, float broken,
                   float froth, float impact, inout float foam, inout vec3 dye) {
    cp16_strands(point,face,cascade,reach,clock,footprint,grain,turbulence,broken,
                 froth,impact,foam,dye);
#if defined(HOMESTEAD) && defined(FOAM_MAP)
    // At night only falling sheets need the surveyed lip. The pool
    // continues to use cheap foam, without walking the stream table.
    bool night_sheet = cascade && pool_night>0. && (cp16_ripples & 32)!=0;
    if ((cp16_ripples & 4)==0 || (day<=.02 && !night_sheet) || breakwater<=0.) return;
    // Unroll the upper shelf, vertical sheet and plunge into one strip.
    // Keep the real edge distances, including wrapped lower corners.
    for (int i=0;i<cp16_stream_count.y;i++) {
        vec4 cp16_lip = cp16_riffles[i];
        vec4 cp16_course = cp16_sluices[i];
        vec2 cp16_delta = point.xz-cp16_lip.xy;
        float cp16_drop_y = cp16_lip.w-point.y;
        if (cp16_drop_y<-.02 || cp16_drop_y>cp16_course.z+.02 ||
            dot(cp16_delta,cp16_delta)>cp16_lip.z) continue;
        if (day<=.02 && (cp16_course.z<=1.5 || cp16_course.w<=0.)) return;
        float cp16_wet = day*(1.-pool_night)*breakwater;
        float cp16_step = cp16_drop_y-cp16_course.z;
        bool cp16_upper = !cascade && reach==1;
        bool cp16_ed_low = cp16_ed_apply(cp16_course);
        float cp16_ed_pool_lee = 0.;
        if (!cascade) {
            int cp16_mask = int(round(textureLod(survey,(floor(point.xz)+.5-domain.xy)/domain.zw,0.).a*255.));
            float cp16_gap = baked_plunge(cp16_mask,fract(point.xz));
            if (!cp16_upper && (cp16_ed_low || cp16_course.z>1.5) && (cp16_ripples & 4096)!=0) {
                if (cp16_gap>=1.) return;
                cp16_ed_pool_lee = cp16_ed_shadow(cp16_mask,fract(point.xz),cp16_course.z);
                if (cp16_gap>=.84 && cp16_ed_pool_lee<=0.) return;
            } else if (cp16_gap>=(cp16_upper?.24:.84)) return;
            cp16_step = cp16_upper ? -cp16_course.z-cp16_gap : cp16_gap;
        }
        // One fixed lateral coordinate across every turn avoids restarting
        // the moving strands on each square face. Clock wraps at one hour.
        vec2 cp16_st = vec2(dot(cp16_delta,vec2(-cp16_course.y,cp16_course.x)),cp16_step);
        cp16_st = (floor(cp16_st*16.)+.5)/16.;
        vec2 cp16_lip_uv = cp16_lip.xy/128.;
        float cp16_flow = textureLod(wash_plate,cp16_lip_uv+cp16_st*vec2(1.16,.34)/128.,0.).r-.5;
        vec2 cp16_travel = cp16_lip_uv+cp16_st*vec2(5.2,2.12)/128.;
        // Whole periods preserve the loop. Speed scales as sqrt(drop)
        // because the survey stores direction, not a velocity magnitude.
        float cp16_ed_rate = cp16_ed_low ? (cp16_course.z<.75?48.:68.) : 61.;
        cp16_travel.y -= clock*(cp16_ed_rate/3600.);
        float cp16_fibre = (textureLod(wash_plate,cp16_travel,0.).r-.5)*(1.-smoothstep(.08,.22,footprint));
        float cp16_lane = smoothstep(-.135,.18,cp16_flow+.25*cp16_fibre);
        float cp16_lace = smoothstep(.012,.29,cp16_fibre+.23*cp16_flow+.09*turbulence);
        float cp16_bed = textureLod(depth_wash,(point.xz-domain.xy)/domain.zw,0.).b;
        float cp16_deep = smoothstep(.637,.865,cp16_bed);
        if (cp16_ed_low) {
            cp16_eddy(i,cp16_st,cp16_course,cascade,cp16_upper,cp16_ed_pool_lee,cp16_deep,cp16_lane,
                      cp16_lace,cp16_fibre,froth,foam,dye);
            return;
        }
        float cp16_push = (.65+.35*cp16_deep)*(.19+.81*cp16_lane);
        if (cp16_course.w>0.) {
            // Two irregular channels on each side of the river. Stone
            // positions are snapped to real edges near these same offsets.
            // Reuse the roller samples, including the pixel-sized drift.
            float cp16_shoulder = sign(cp16_st.x);
            float cp16_inset = cp16_course.w-abs(cp16_st.x);
            float cp16_slot = min(abs(cp16_inset-(1.73+.41*cp16_shoulder)),
                                  abs(cp16_inset-(cp16_course.w*.68+.48*cp16_shoulder)));
            float cp16_split = 1.-smoothstep(.19,1.05,cp16_slot+.14*cp16_flow);
            if ((cp16_ripples & 32)!=0) {
                // Keep the original aerated strands on the vertical sheet.
                // Bundle five water pixels at a time, with narrower fast
                // jets inside them. All three surfaces share one column ID.
                float cp16_rill_id = floor(cp16_st.x*16.);
                float cp16_bunch = fract(floor((cp16_rill_id+2.)*.2)*.754878+cp16_lip_uv.x);
                float cp16_rill = fract(cp16_rill_id*.56984+.52*cp16_bunch);
                float cp16_flux = smoothstep(.13,.83,.39*cp16_bunch+.31*cp16_lane+.22*cp16_rill+.12*cp16_deep);
                float cp16_ribbon = smoothstep(.27,.93,.56*cp16_rill+.33*cp16_bunch+.21*cp16_lace+
                                             .33*turbulence+.26*broken+.27*cp16_fibre);
                float cp16_packet = (.49+.51*cp16_flux)*(1.-.35*cp16_split);
                float cp16_top_dist = abs(cp16_st.y+cp16_course.z);
                float cp16_curl = 1.-smoothstep(.012,.085+.14*cp16_ribbon+.056*cp16_flux,cp16_top_dist);
                float cp16_wisp = cp16_curl*cp16_packet*(.45+.45*cp16_ribbon);
                float cp16_spread = (cascade?.12:.31)+(cascade?.27:.51)*(.63*cp16_flux+.37*cp16_ribbon);
                float cp16_toe = 1.-smoothstep(.08,1.,abs(cp16_st.y)/cp16_spread);
                float cp16_plume = cp16_toe*(.43+.29*cp16_flux+.26*cp16_ribbon)*(.81+.19*cp16_lace);
                float cp16_white_mix = smoothstep(.03,.81,day)*(1.-pool_night)*breakwater;
                if (cascade) {
                    float cp16_lee = 1.-smoothstep(-.46,.11,dot(face.xz,sun_axis.xz));
                    // Do not compensate twice when a short sheet uses the
                    // upward or flow-aligned normal at the lighting stage.
                    if ((cp16_ripples & 64)!=0) cp16_lee *= .18;
                    float cp16_rush = .28+.72*cp16_packet;
                    vec3 cp16_fill = mix(vec3(.267,.325,.326),vec3(.16,.29,.341),cp16_deep);
                    cp16_fill += vec3(.056,.072,.077)*cp16_ribbon;
                    cp16_fill = mix(dye,cp16_fill,.36)*(.84+.21*cp16_rush);
                    cp16_fill *= mix(vec3(1.),vec3(1.64,1.44,1.22),cp16_lee);
                    float cp16_threads = cp16_ribbon*cp16_rush*(.16+.19*cp16_lace+.06*cp16_lee);
                    float cp16_lather = max(foam*.95,max(cp16_wisp,cp16_plume))+.78*cp16_threads;
                    dye = mix(dye,cp16_fill,cp16_white_mix);
                    foam = mix(foam,min(.94,cp16_lather),cp16_white_mix);
                } else {
                    // A shallow fall viewed from upstream shows very little
                    // wall. Let the moving jets fan out over its shadow.
                    float cp16_pool_mix = 1.-smoothstep(.47,1.,cp16_step/.84);
                    float cp16_roller = max(foam*.79,cp16_plume*(.79+.18*cp16_lace));
                    if (cp16_upper) {
                        cp16_pool_mix = 1.-smoothstep(.13,.24,cp16_top_dist);
                        cp16_roller = max(foam*.75,cp16_wisp*.79);
                    }
                    foam = mix(foam,cp16_roller,cp16_pool_mix*cp16_white_mix);
                }
                // Keep long jets continuous over tall faces. Fade out the
                // reflected spray when the low sun throws a long shadow.
                if (cp16_course.z>1.5) {
                    float spray = smoothstep(.17,.72,cp16_lane*.54+cp16_flux*.38+cp16_ribbon*.23);
                    float fan = 1.-smoothstep(.05,.30+.46*spray,abs(cp16_st.y));
                    float roll = fan*(.36+.29*spray+.18*cp16_lace);
                    if (cascade) {
                        float jet = spray*(.12+.17*cp16_ribbon+.14*cp16_fibre);
                        float strings = max(jet*smoothstep(.04,.41,cp16_drop_y),cp16_wisp*(.45+.34*cp16_flux));
                        float sheet = max(cp16_white_mix,pool_night*breakwater);
                        foam = mix(foam,max(strings,roll),sheet*.81);
                    } else if (!cp16_upper) {
                        foam = max(foam,roll*.84*cp16_white_mix);
                        float scatter = cp16_ed_pool_lee*cp16_white_mix*(1.-smoothstep(.55,1.,cp16_step));
                        pool_fill = vec3(.14,.155,.113)*scatter*(.32+.68*foam)*.55*smoothstep(.52,.84,sun_axis.y);
                    }
                }
                return;
            }
            float cp16_spill = (.12+.88*cp16_push)*(1.-.89*cp16_split);
            float cp16_spume = smoothstep(.08,.77,cp16_spill)*(.29+.53*cp16_lace);
            float cp16_landing = (cascade?.14:.32)+(cascade?.26:.44)*cp16_spill;
            float cp16_splash = 1.-smoothstep(.11,1.,abs(cp16_st.y)/cp16_landing);
            float cp16_beads = .11*cp16_spume*(1.-smoothstep(.01,.15,abs(cp16_st.y+cp16_course.z)));
            float cp16_race_mix = smoothstep(.03,.81,day)*(1.-pool_night)*breakwater;
            if (cascade) {
                // The wrapped normal in earth.gdshader can still see blue
                // skylight only on alternating panels. Model the scattered
                // light in the falling sheet, keeping physical sun shadows.
                float cp16_side_sun = dot(face.xz,sun_axis.xz);
                float cp16_dim = 1.-smoothstep(-.51,.05,cp16_side_sun);
                cp16_dim = max(cp16_dim,1.-smoothstep(-.12,.71,cp16_side_sun+1.33*sun_axis.y));
                vec3 cp16_race = mix(vec3(.293,.292,.261),vec3(.178,.261,.276),cp16_deep);
                cp16_race += vec3(.073,.107,.101)*cp16_spill*(.78+.42*cp16_lace);
                cp16_race *= mix(vec3(1.),vec3(1.78,1.61,1.32),cp16_dim);
                cp16_race *= 1.-.22*cp16_split;
                float cp16_jet = cp16_spume*(.058+.134*cp16_drop_y/cp16_course.z);
                dye = mix(dye,cp16_race,cp16_race_mix);
                foam = mix(foam,cp16_beads+cp16_jet+.52*cp16_splash*cp16_spume,cp16_race_mix);
            } else {
                float cp16_fray = cp16_upper ? -cp16_course.z-cp16_step : cp16_step;
                float cp16_fringe = 1.-smoothstep(.23,.98,cp16_fray/(cp16_upper?.24:.84));
                float cp16_churn = cp16_spume*(.09+.71*cp16_splash);
                float cp16_tail = max(.15*foam,cp16_churn);
                foam = mix(foam,cp16_upper?cp16_beads:cp16_tail,cp16_race_mix*cp16_fringe);
                dye *= 1.-.23*cp16_split*cp16_fringe*cp16_race_mix;
            }
            return;
        }
        // Bursts broaden after reaching the lower pool. Short descending
        // fingers and the first eddy share the same flow and contact colour.
        float cp16_width = cascade ? .036+.18*cp16_push : .102+.53*cp16_push;
        cp16_width *= .87+.34*cp16_lace;
        // Half-step punches are close together. Keep the width of the
        // large bursts tied to the slower feed, not each moving filament.
        bool cp16_half_step = (cp16_ripples & 8)!=0 && cp16_course.z<.75;
        float cp16_burst = 1.;
        float cp16_raking = 0.;
        if (cp16_half_step) {
            cp16_burst = .68+.25*smoothstep(.08,.34,cp16_flow+.11*cp16_fibre);
            cp16_raking = (1.-smoothstep(.42,.66,sun_axis.y))*(.58+.42*cp16_deep);
            cp16_width *= cp16_burst;
        }
        float cp16_heel = 1.-smoothstep(.27,1.,abs(cp16_st.y)/cp16_width);
        float cp16_fizz = cp16_heel*cp16_push*(.45+.37*cp16_lace);
        float cp16_over = 1.-smoothstep(.014,.16,abs(cp16_st.y+cp16_course.z));
        cp16_over *= (.035+.24*cp16_lace)*cp16_push;
        if (cp16_half_step) {
            cp16_fizz *= cp16_burst*(1.-.30*cp16_raking);
            cp16_over *= .85-.27*cp16_raking;
        }
        if (cascade) {
            // Blocked sunlight loses the warm diffuse part over a short
            // vertical turn. Return more of the local bed through that
            // sheet, retaining the real geometry and normal for lighting.
            float cp16_occluded = smoothstep(.025,.30,-dot(face.xz,sun_axis.xz));
            cp16_occluded *= smoothstep(.23,.69,sun_axis.y);
            vec3 cp16_body = mix(vec3(.31,.302,.269),vec3(.16,.268,.315),cp16_deep);
            cp16_body += vec3(.036,.043,.036)*(.62*cp16_lane+.38*cp16_lace);
            cp16_body *= mix(vec3(1.),vec3(2.08,1.91,1.65),cp16_occluded);
            if (cp16_half_step) {
                // On low sun the shadowed sheet otherwise inherits the
                // full blue ambient colour while the pool filters it.
                cp16_body *= mix(vec3(1.),vec3(1.12,.93,.70),cp16_raking);
                cp16_body *= 1.+vec3(.065,.072,.019)*cp16_occluded*cp16_deep;
            }
            dye = mix(dye,cp16_body,cp16_wet);
            float cp16_streak = cp16_push*cp16_lace*(.065+.12*cp16_drop_y);
            float cp16_fall_foam = max(cp16_over,cp16_streak)+cp16_fizz;
            foam = mix(foam,min(.91,cp16_fall_foam*(1.+.27*cp16_occluded)),cp16_wet);
        } else {
            float cp16_extent = cp16_upper ? .24 : .84;
            float cp16_edge = cp16_upper ? -cp16_course.z-cp16_step : cp16_step;
            float cp16_zone = 1.-smoothstep(.19,.98,cp16_edge/cp16_extent);
            float cp16_swirl = cp16_fizz+.094*cp16_lace*cp16_push;
            foam = mix(foam,cp16_upper?cp16_over:max(.16*foam,cp16_swirl),cp16_zone*cp16_wet);
        }
        return;
    }
#endif
}

#if defined(HOMESTEAD) && defined(FOAM_MAP)
// Vertical panels only, after all bank/foot contacts. Keep this independent
// of the original survey normal and never relight a horizontal water cell.
void cp16_ledge_normal(vec3 point, vec3 eye, float foam, vec3 dye,
                       inout vec3 wrapped, inout vec3 bounce) {
    if (day<=.02 || breakwater<=0.) return;
    for (int i=0;i<cp16_stream_count.y;i++) {
        vec4 cp16_sheet_lip = cp16_riffles[i];
        vec4 cp16_sheet_flow = cp16_sluices[i];
        float cp16_sheet_y = cp16_sheet_lip.w-point.y;
        vec2 cp16_sheet_delta = point.xz-cp16_sheet_lip.xy;
        bool cp16_ed_panel = cp16_ed_apply(cp16_sheet_flow);
        if ((!cp16_ed_panel && cp16_sheet_flow.w<=0.) || cp16_sheet_y<-.02 || cp16_sheet_y>cp16_sheet_flow.z+.02 ||
            dot(cp16_sheet_delta,cp16_sheet_delta)>cp16_sheet_lip.z) continue;
        float cp16_sheet_mix = smoothstep(.03,.81,day)*(1.-pool_night)*breakwater;
        if ((cp16_ripples & 128)==0) {
            wrapped = normalize(mix(wrapped,vec3(0.,1.,0.),.74*cp16_sheet_mix));
            return;
        }
        // A connected course has a single downstream direction, including
        // the short returns at ninety-degree bends. Roll the sheet over
        // the lip and back up where it meets the aerated plunge pool.
        float cp16_sheet_t = cp16_sheet_y/cp16_sheet_flow.z;
        float cp16_sheet_roll = 1.-smoothstep(.0,.31,min(cp16_sheet_t,1.-cp16_sheet_t));
        float cp16_sheet_lift = 1.97+1.58*cp16_sheet_roll+.84*foam;
        vec3 cp16_sheet_axis = normalize(vec3(cp16_sheet_flow.x,cp16_sheet_lift,cp16_sheet_flow.y));
        float cp16_sheet_lee = 1.-smoothstep(.04,.61,dot(wrapped,sun_axis));
        // Preserve the physical face direction before the common rolling
        // normal replaces it. Only the return facing away from the sun
        // receives this fraction of light transmitted by the upper water.
        if (cp16_ed_panel && sky_sheen && (cp16_ripples & 4096)!=0) {
            float cp16_ed_incident = -dot(wrapped.xz/max(.001,length(wrapped.xz)),sun_axis.xz);
            float cp16_ed_veil = smoothstep(.012,.285,cp16_ed_incident)*smoothstep(.17,.44,sun_axis.y);
            vec3 cp16_ed_tint = vec3(.022,.033,.017)+min(dye*dye,vec3(.23))*vec3(.18,.20,.12);
            if ((cp16_ripples & 8192)!=0){
                cp16_ed_veil *= (.71+.29*smoothstep(.04,.36,foam))*(1.-smoothstep(.79,1.,cp16_sheet_t));
            }
            bounce += cp16_ed_tint*cp16_ed_veil*cp16_sheet_mix*(1.-.69*foam);
        }
        wrapped = normalize(mix(wrapped,cp16_sheet_axis,cp16_sheet_mix));
        if (sky_sheen) {
            if (cp16_ed_panel) {
                // The upper terrace still casts a real shadow onto the
                // outward return. Scatter local water colour through it
                // instead of reflecting a second band of blue sky there.
                float cp16_ed_back = 1.-smoothstep(-.21,.36,dot(cp16_sheet_flow.xy,sun_axis.xz));
                float cp16_ed_scatter = .34+.51*cp16_ed_back+.15*cp16_sheet_lee;
                bounce += cp16_sheet_mix*cp16_ed_scatter*(1.-.65*foam)*
                          (dye*dye*vec3(.48,.36,.19)+vec3(.008,.011,.009));
                return;
            }
            // The step still casts a real shadow. Scatter a little local
            // colour under it and let clear strands catch grazing sky.
            float cp16_sheet_rim = 1.-clamp(dot(wrapped,normalize(eye)),0.,1.);
            float cp16_sheet_gloss = .023+.26*cp16_sheet_rim*cp16_sheet_rim*cp16_sheet_rim;
            vec3 cp16_sheet_sky = mix(zenith,haze,.54)*cp16_sheet_gloss*(1.-.68*foam);
            vec3 cp16_sheet_air = dye*dye*vec3(.24,.29,.21)*(.23+.77*cp16_sheet_lee);
            bounce += (cp16_sheet_sky+cp16_sheet_air)*cp16_sheet_mix;
        }
        return;
    }
}
#endif

// Compare the water point and its reflected ray with the underside of
// the closest timber crossing. Break the reflection at moving crests.
float cp16_shelter(vec3 point, vec3 eye, vec2 chop, float grain, out float ring) {
    ring = 0.;
    if (cp16_span.z <= 0.) return 0.;
    vec2 side = vec2(cp16_axis.y, -cp16_axis.x);
    vec2 delta = point.xz - cp16_span.xy;
    vec2 at = vec2(dot(delta,side),dot(delta,cp16_axis.xy));
    if (abs(at.x)>15. || abs(at.y)>cp16_span.w+15.) return 0.;
    vec2 step_xz = vec2(dot(eye.xz,side),dot(eye.xz,cp16_axis.xy));
    float rise = max(0.,cp16_axis.z-point.y-.38);
    vec2 hit = at - step_xz * (rise / max(.22,eye.y)) + chop*.40;
    vec2 slab = abs(at)-cp16_span.zw;
    vec2 mirror = abs(hit)-cp16_span.zw;
    float deck = max(slab.x,slab.y);
    float reflected = max(mirror.x,mirror.y);

    // End the repeated row at the last real support. Crossings use
    // one pair of piles half a bay in from each end.
    float bay = cp16_axis.w;
    float along = mod(at.y+cp16_span.w,bay)-.5*bay;
    float post = length(vec2(abs(at.x)-.66*cp16_span.z,along));
    post = max(post,slab.y+.5*bay);
    float radius = .306;
    if (cp16_head.x>0.) {
        vec2 center = vec2(0.,cp16_span.w+cp16_head.y);
        vec2 edge = abs(at-center)-cp16_head;
        vec2 head_hit = abs(hit-center)-cp16_head;
        deck = min(deck,max(edge.x,edge.y));
        reflected = min(reflected,max(head_hit.x,head_hit.y));
        float corner = length(edge+vec2(.186,.203));
        if (corner<post) {
            post = corner;
            radius = .189;
        }
    }
    float wet = post+.049*grain+.04*chop.y;
    float collar = 1.-smoothstep(radius*.70,radius+.29,wet);
    ring = (1.-smoothstep(.016,.077,abs(wet-radius))) *
            smoothstep(-.24,.25,chop.x+grain+.52*chop.y);
    float overhead = 1.-smoothstep(-.44,.47,deck);
    float cover = 1.-smoothstep(-.21,.34,reflected);
    return max(.49*overhead+.35*cover,.79*collar);
}

void cp16_water_light(vec3 point, vec3 eye, float broad, float grain, float ripple,
                      float shallow, float foam, float footprint, float flow_weight,
                      inout vec3 dye, inout vec3 light) {
    float night = pool_night;
    float column = (1.-foam)*(1.-shallow);
    float fine = 1.-smoothstep(.08,.25,footprint);
    // Bend the short strokes with a lower-frequency sheet. The existing
    // moving ripple lights small groups of world texels along each crest.
    vec2 pix = (floor(point.xz*12.)+.5)/12.;
    vec2 wave = textureLod(wash_plate,pix*.33/128.,0.).rg-.5;
    vec2 bend = vec2(pix.x-pix.y,pix.x+pix.y);
    // Drift by whole texture periods at the water clock rollover. The
    // fixed review clock freezes both the underlying ripple and this layer.
    float wave_time = TIME;
#ifdef HOMESTEAD
    if (water_clock >= 0.) wave_time = water_clock;
#endif
    vec2 uv = (bend*vec2(1.15,3.38)+wave*4.)/128.;
    if (travelling_ripples) uv += wave_time*vec2(-4.,5.)/3600.;
    vec2 mark = textureLod(wash_plate,uv,0.).rg-.5;
    float cloud = smoothstep(-.26,.26,wave.x+.11*mark.x+.035*grain);
    float tile = smoothstep(.09,.33,mark.x+wave.y*.28+.09*grain)*fine;
    float glint = smoothstep(.10,.21,.27*ripple+.71*mark.y+.05*grain)*fine;
    float tip = glint*smoothstep(.13,.27,mark.x+.33*wave.y+.12*broad);
    float ink = .82+.30*cloud+.10*tile+.018*grain+.12*tip;
    float ring;
    vec3 view = normalize(eye);
    float roof = cp16_shelter(point,view,vec2(mark.y,ripple),grain,ring);
#ifdef HOMESTEAD
    if (cp16_current && day>.02 && night<.95) {
        // A moving reach has a nonzero flow byte. Keep lake, pier,
        // boot rings and existing whitewater in their original range.
        vec2 center = floor(point.xz)+.5;
        if (flow_weight>0.) {
            float live = flow_weight*(1.-night)*fine*(1.-smoothstep(.11,.38,foam));
            float bank = 0.;
            if (shallow>.14) {
                vec2 delta = point.xz-center;
                vec2 edge = .5-abs(delta);
                float d = min(shore_distance(center,vec2(sign(delta.x),0.),edge.x),
                              shore_distance(center,vec2(0.,sign(delta.y)),edge.y));
                bank = (1.-smoothstep(.03,.18,d))*smoothstep(.14,.51,shallow);
            }
            // Use the same moving ripple that lights the coarse bed.
            // Keep occasional glints but break up the regular white tiles.
            float spray_mark = smoothstep(.245,.43,ripple+.056*grain);
            float pace = smoothstep(-.12,.26,mark.x+.36*wave.x+.12*grain);
            float silt = spray_mark*shallow*live*(1.-.78*pace);
            dye = max(vec3(.018),dye-silt*vec3(.089,.132,.137));
            vec3 mud = mix(vec3(.296,.278,.229),vec3(.221,.304,.313),cloud);
            dye = mix(dye,mud,bank*live*(.91-.22*pace));
            dye *= mix(vec3(1.),vec3(1.14,1.,.913),live*column);
            light *= 1.-live*(.43*bank+.19*low_sun*column);
            if (cp16_stream_shade && sky_block>0. && sun_axis.y<.62) {
                // Low sun strikes the river through holes in the canopy.
                // Sample the existing 4 m crown map up-sun at two heights.
                // Trade some direct bed colour for diffuse fill, without
                // cutting into reflected sky, foam, or the deck shadow.
                vec2 stream_cast = sun_axis.xz/max(.28,sun_axis.y);
                float stream_near = textureLod(thicket,(point.xz+stream_cast*3.9-domain.xy)/domain.zw,0.).b;
                float stream_far = textureLod(thicket,(point.xz+stream_cast*7.5-domain.xy)/domain.zw,0.).b;
                float stream_dapple = smoothstep(.035,.31,max(stream_near,stream_far));
                stream_dapple *= live*day*(1.-roof)*(1.-smoothstep(.36,.62,sun_axis.y));
                light += stream_dapple*dye*dye*vec3(.042,.056,.067);
                dye *= 1.-.29*stream_dapple;
                if ((cp16_ripples & 2) != 0) {
                    // Openings in the canopy modulate the direct term.
                    // Shift part of that return to diffuse water light
                    // under projected crowns. Reuse the drifting facets,
                    // leaving the clear river and still water alone.
                    float cp16_cover = smoothstep(.015,.197,max(stream_near,stream_far));
                    cp16_cover *= live*day*(1.-roof)*(1.-smoothstep(.43,.62,sun_axis.y));
                    cp16_cover *= .54+.46*column;
                    float cp16_scatter = .72+.39*cloud+.23*tile+.44*tip;
                    light += cp16_cover*cp16_scatter*dye*dye*vec3(.082,.081,.042);
                    dye *= mix(vec3(1.),vec3(.82,.67,.69),cp16_cover);
                }
            }
        }
    }
#endif
    float reflectance = clamp(dot(dye,vec3(.23,.63,.14))/.274,.3,1.25);
    // Reduce the green diffuse return under the amber guide with depth,
    // leaving foam and shallow silt more responsive than deep water.
    dye *= mix(vec3(1.),vec3(.41,.29,.44),night*(.34+.66*column));
    dye *= mix(vec3(1.),vec3(.86,.90,1.045),column*(1.-night));
    dye *= (1.-.38*roof)*(1.+.51*(ink-1.)*column);
    // Warm flecks are pigment lit by the guide, including real shadows.
    float sparkle = tip+.08*glint;
    if (cp16_guide.w>0.) {
        vec3 beam = point-cp16_guide.xyz;
        float pool = 1.-smoothstep(.08,.85,dot(beam,beam)/(cp16_guide.w*cp16_guide.w));
        vec2 reflected = beam.xz+view.xz*beam.y/max(.28,view.y);
        float angle = 1.-smoothstep(.25,11.,dot(reflected,reflected));
        dye += pool*night*column*vec3(.48,.32,.117)*(1.-roof)*
               (sparkle*.41+angle*(.10+tile*.39+glint*.50));
    }
    // The valley's day curve drops before the lantern reaches full night
    // strength. Subdue the sky term during this interval.
    float sunlit = .08+.92*day*day;
    vec3 midnight = vec3(.0018,.003,.0031)*ink+vec3(.00135,.0028,.0037)*sparkle;
    vec3 daylight = vec3(.012,.034,.049)*(.10*tile+.11*cloud+.38*sparkle);
    light += column*reflectance*mix(daylight*sunlit,midnight,night);
#ifdef HOMESTEAD
    // Sheltered water. Work in the same world pixels as the rock at its
    // edge. The darkest strokes belong to wet silt, not a rim of foam.
    if(cp16_tide>0 && flow_weight<.01 && fine>.02 && shallow>.12) {
        vec2 cell = floor(point.xz)+.5;
        vec2 local = (floor(point.xz*16.)+.5)/16.-cell;
        vec2 gap = .5-abs(local);
        float near_bank = min(shore_distance(cell,vec2(sign(local.x),0.),gap.x),
                         shore_distance(cell,vec2(0.,sign(local.y)),gap.y));
        float slip = (.5+mark.x)*.46+.34*tile+.2*cloud;
        float margin = (1.-smoothstep(.02,.125+.18*slip,near_bank))*fine;
        float bed_mix = smoothstep(.30,.80,shallow)*fine*(1.-foam);
        if(cp16_tide!=2) {
            dye *= mix(vec3(1.),vec3(.56,.71,.73),margin*bed_mix);
            light *= 1.-.37*margin*bed_mix;
        }
        if(cp16_tide>=2) {
            float wet = smoothstep(.23,.85,slip+grain*.29);
            float strikes = smoothstep(.11,.24,mark.y+.22*ripple+.08*grain);
            dye = mix(dye,vec3(.13,.28,.28),bed_mix*(cp16_tide==4?.09+.14*wet:.20+.23*wet));
            light += (1.-night)*day*bed_mix*strikes*(cp16_tide==4?wet*.31+.41*margin:wet*.51+.70*margin)*vec3(.092,.149,.15);
        }
    }
#endif
    light *= 1.-.68*roof;
    light += ring*fine*mix(vec3(.036,.084,.091)*sunlit,vec3(.003,.005,.006),night);
}
#endif
