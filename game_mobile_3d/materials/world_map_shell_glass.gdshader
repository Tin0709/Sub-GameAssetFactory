shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// GAF_SHARED_MIST is enabled by the active biome's material provider.
#define SHELL_GLASS
#include "res://materials/world_map_shell_atlas.gdshaderinc"
