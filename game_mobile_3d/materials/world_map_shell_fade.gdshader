shader_type spatial;
// Use the opaque atlas shader for the backing floor. Only the outer
// surface needs a colour blend. The biome provider enables GAF_SHARED_MIST.
render_mode cull_disabled, depth_prepass_alpha, depth_draw_always;
#define SHELL_FADE
#include "res://materials/world_map_shell_atlas.gdshaderinc"
