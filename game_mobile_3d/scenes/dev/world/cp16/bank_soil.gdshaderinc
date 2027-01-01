// 0 retains the original cut. 1 is a narrow, worn shelf. 2 carries
// larger patches of hanging sod and fallen clods around the same edge.
// The caller requires CP16 ground paint and the resident height survey.
// 3 preserves the broad vertical cap with a narrow, neutral crest.
uniform int cp16_bank_soil = 3;
uniform int cp16_bank_light = 0;
uniform bool cp16_bank_moss = false;

float cp16_earthen_edge(inout vec3 base, vec3 at, vec3 face, int kind,
                        float foot, float rim, float footprint, inout vec2 ledge_light) {
    bool wall = abs(face.y)<.12;
    if (footprint>=.245 || (!wall && (face.y<.98 || max(foot,rim)<=.001))) return 0.;
    bool full_step = false;
    float above = 0.;
    float below = 0.;
    if (wall) {
        // Read both actual surface levels. A tall cut cannot repeat its
        // cap every half metre, and a shallow ramp must never grow a lip.
        vec2 uv = at.xz-domain.xy;
        float upper = textureLod(relief_height,(uv-face.xz*.23)/domain.zw,0.).r;
        float lower = textureLod(relief_height,(uv+face.xz*.23)/domain.zw,0.).r;
        if (upper-lower<.36 || at.y>upper+.01 || at.y<lower-.01) return 0.;
        full_step = abs(upper-lower-1.)<.03;
        above = (floor((at.y-lower)*16.)+.5)/16.;
        below = (floor((upper-at.y)*16.)+.5)/16.;
        if (min(above,below)>.58) return 0.;
        if (cp16_bank_light>0 && upper-lower<.61) {
            float gap=clamp(above/.5,0.,1.);
            float light=smoothstep(.02,.55,gap);
            float fade=1.-smoothstep(.087,.22,footprint);
            ledge_light.x=(.30+.70*light)*fade;
            ledge_light.y=smoothstep(.07,.21,above)*fade;
        }
    }

    // One broken contour in plan across the shoulder, vertical face and
    // apron. Align to the same 16 px/m grid as the resident soil tiles.
    vec2 px = floor((at.xz-face.xz*.012)*16.);
    float chip = creek_chip(floor(px/vec2(3.,4.)))-.5;
    float clod = creek_chip(floor((px+1.7*chip)/vec2(8.,7.)))-.5;
    float mass = creek_chip(floor((px+4.*clod)/vec2(26.,22.)))-.5;
    float sod = smoothstep(-.36,.39,mass+.59*clod+.2*chip);
    float fade = relief_gain.z*(1.-smoothstep(.074,.245,footprint));
    float broad_cut = (cp16_bank_soil==2 || (cp16_bank_soil==3 && wall)) ? 1. : 0.;
    bool track = kind==9 || kind==10;
    bool stubble = kind==2 || kind==8 || kind==19;
    bool tilled = track || kind==6 || kind==17;
    vec3 turf = kind==1 ? vec3(.077,.118,.031) : vec3(.056,.153,.031);
    if (stubble) turf = vec3(.252,.202,.067);
    if (tilled) turf = vec3(.252,.133,.061);
    vec3 clay = mix(vec3(.137,.078,.039),vec3(.221,.137,.064),.5+.52*clod+.27*chip);
    vec3 humus = mix(clay,turf,tilled ? .32 : .14+.38*sod);

    if (wall) {
        // The first row follows the upper ground colour. A broken lower
        // seam follows the foot, where the existing sky occlusion lands.
        float rows = floor(mix(2.+3.9*sod,1.+6.9*sod,broad_cut)+chip*.88);
        float cap = 1.-smoothstep(rows-.53,rows+.48,below*16.);
        float toe = 1.-smoothstep(.01,.19+.09*sod,above);
        vec3 cut = mix(clay,turf,cap);
        cut = mix(cut,humus,.71*toe);
        cut *= 1.+.092*clod+.055*chip;
        base = mix(base,cut,fade*(.69+.22*broad_cut));
        // Only natural grass and forest cuts.
        if (cp16_bank_moss && (kind==0 || kind==1)) {
            bool forest = kind==1;
            if (ledge_light.x>0.) {
                float depth = smoothstep(.02,.42,above);
                vec3 moss = forest ? vec3(.044,.079,.029) : vec3(.079,.138,.034);
                float value = forest ? mix(.62,.85,depth) : mix(.81,1.,depth);
                float weight = forest ? .87+.12*cap : .82+.14*cap;
                moss *= (.70+.39*sod+.16*chip)*value;
                base = mix(base,moss,fade*weight*(.76+.24*depth));
            } else if (full_step) {
                // Vary the turf overhang around corners. Leave the foot
                // exposed so the full step still reads as a taller cut.
                float patch_size = smoothstep(.1,.84,sod+.28*chip);
                float hang = 1.-smoothstep(.18,.32,below-.49*patch_size);
                float low = 1.-smoothstep(.02,.25,above);
                vec3 fern = forest ? vec3(.041,.074,.024) : vec3(.084,.140,.029);
                vec3 shale = mix(vec3(.084,.067,.039),vec3(.156,.110,.063),.49+.57*clod+.28*chip);
                vec2 strata = vec2(px.x+px.y+chip*3.,below*16.);
                shale *= .81+.32*creek_chip(floor(strata/vec2(5.,3.)));
                vec3 layer = mix(shale,fern*(.79+.25*patch_size),hang);
                base = mix(base,layer*(1.-.34*low),.91*fade);
            }
        }
        return 0.;
    }

    // Use the survey's decoded uphill and downhill sides. No dark outline
    // on the exposed lip and no additional ambient-occlusion pass.
    float debris = smoothstep(.12,.79,foot+.57*(.5-sod))*smoothstep(.0,.19,foot);
    float wear = smoothstep(.06,.85,rim)*(.18+.82*(1.-sod));
    if (cp16_bank_soil==3) wear*=.48;
    float fill = mix(.42,.73,broad_cut)*debris;
    vec3 apron = mix(base,humus*(1.+.1*chip-.21*foot),fill);
    base = mix(base,mix(apron,clay,wear*(.19+.23*broad_cut)),fade);
    return fade*rim*(.19+.31*broad_cut+.29*(1.-sod));
}
