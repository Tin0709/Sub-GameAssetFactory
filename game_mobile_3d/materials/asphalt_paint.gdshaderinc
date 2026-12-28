// Relative pigment in display space, shared by terrain and opaque road decks.
// Use the map's existing 16 texel/m page. A second, coarser impression
// breaks up the small chips and groups them into warm and cool patches.
uniform float asphalt_print : hint_range(0.,1.) = 0.;

vec3 asphalt_pigment(vec2 xz,vec4 brush){
    vec4 wash=texture(ground_motifs,vec2(-xz.y,xz.x)*.0625);
    float age=wash.r-.502;
    float stone=brush.a-.502;
    float rubbed=brush.g*(.38+.62*wash.g);
    float road_value=(brush.r-.502)*.282+age*.164+stone*.416-.068*rubbed;
    float warmth=smoothstep(.08,.41,age+rubbed*.37);
    return vec3(1.+road_value)+mix(vec3(-.034,.004,.065),vec3(.043,.017,.009),warmth);
}
