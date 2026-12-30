// Optional CP16 response for the horizontal surface in earth.gdshader.
// Existing geometry, water clock, surveyed depth, foam and reflections remain authoritative.
#ifdef BRUSH
uniform bool cp16_water = false;
uniform vec4 cp16_span = vec4(0.); // center xz, half width and length
uniform vec4 cp16_axis = vec4(0.); // unit direction xz, deck level, post spacing
uniform vec2 cp16_head = vec2(0.); // landing half extents
uniform vec4 cp16_guide = vec4(0.); // guide position and radius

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
        vec2 shade = abs(hit-center)-cp16_head;
        deck = min(deck,max(edge.x,edge.y));
        reflected = min(reflected,max(shade.x,shade.y));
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
                      float shallow, float foam, float footprint, inout vec3 dye, inout vec3 light) {
    float night = pool_night;
    float column = (1.-foam)*(1.-shallow);
    float fine = 1.-smoothstep(.08,.25,footprint);
    // Two scales from the same filtered wash as the banks. Strokes are
    // fixed in world texels while the existing current lights their tips.
    vec2 pix = (floor(point.xz*12.)+.5)/12.;
    vec2 wave = textureLod(wash_plate,pix*vec2(.32,.57)/128.,0.).rg-.5;
    vec2 mark = textureLod(wash_plate,pix*vec2(1.05,4.3)/128.,0.).rg-.5;
    float cloud = smoothstep(-.26,.26,wave.x+.17*mark.x+.045*grain);
    float tile = smoothstep(.07,.42,mark.x+.22*ripple+.12*grain)*fine;
    float glint = smoothstep(.19,.41,ripple+.26*mark.y+.08*grain)*fine;
    float tip = glint*smoothstep(.10,.42,mark.x+wave.y*.38+.20*broad);
    float ink = .81+.28*cloud+.11*tile+.031*grain+.12*tip;
    float ring;
    float roof = cp16_shelter(point,normalize(eye),vec2(mark.y,ripple),grain,ring);
    float reflectance = clamp(dot(dye,vec3(.23,.63,.14))/.274,.3,1.25);
    // The night pool's green diffuse pigment catches the amber guide
    // twice as strongly as open sky. Attenuate that return with depth,
    // leaving foam and shallow silt more responsive than deep water.
    dye *= mix(vec3(1.),vec3(.45,.326,.45),night*(.34+.66*column));
    dye *= mix(vec3(1.),vec3(.86,.90,1.045),column*(1.-night));
    dye *= (1.-.38*roof)*(1.+.54*(ink-1.)*column);
    // Flecks in the guide's footprint still receive real light and shadow.
    float sparkle = tip+.10*glint;
    if (cp16_guide.w>0.) {
        vec3 beam = (point-cp16_guide.xyz)/cp16_guide.w;
        float pool = 1.-smoothstep(.08,.95,dot(beam,beam));
        dye += pool*night*sparkle*column*vec3(.29,.16,.035)*(1.-roof);
    }
    // Keep the sky share in the surface reflection, independent of the
    // guide, and retain the deck and post silhouettes at shallow angles.
    vec3 midnight = vec3(.0019,.00325,.0031)*ink+vec3(.0017,.003,.004)*sparkle;
    vec3 daylight = vec3(.008,.035,.055)*(.12*tile+.15*cloud+.58*sparkle);
    light += column*reflectance*mix(daylight,midnight,night);
    light *= 1.-.68*roof;
    light += ring*fine*mix(vec3(.045,.10,.105),vec3(.004,.008,.01),night);
}
#endif
