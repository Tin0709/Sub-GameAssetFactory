// Optional CP16 response for the river and falls in earth.gdshader.
// Use the existing geometry, water clock, surveyed depth and reflections.
#ifdef BRUSH
uniform bool cp16_water = false;
uniform bool cp16_falls = false;
uniform bool cp16_current = false;
uniform bool cp16_stream_shade = false;
uniform ivec2 cp16_stream_count = ivec2(0);
uniform vec4 cp16_mouth_bounds = vec4(0.);
uniform vec4 cp16_mouths[8]; // xz centre and half extents of a shared edge
uniform vec4 cp16_riffles[8]; // xz centre, radius squared and upper level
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
        vec2 cp16_axis_uv = vec2(dot(cp16_xy,vec2(-tangent.y,tangent.x)),
                                 dot(cp16_xy,tangent));
        vec2 cp16_strand = cp16_drop.xy+cp16_axis_uv*vec2(1.42,.26);
        float cp16_swell = textureLod(wash_plate,cp16_strand/128.,0.).r-.5;
        float cp16_thread = textureLod(wash_plate,(cp16_strand*2.21+cp16_axis_uv*.43)/128.,0.).r-.5;
        return smoothstep(-.092,.187,cp16_swell+.42*cp16_thread);
    }
    return -1.;
}

void cp16_cataract(vec3 point, vec3 face, bool cascade, int reach, float clock,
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
    }
#endif
}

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
    light *= 1.-.68*roof;
    light += ring*fine*mix(vec3(.036,.084,.091)*sunlit,vec3(.003,.005,.006),night);
}
#endif
