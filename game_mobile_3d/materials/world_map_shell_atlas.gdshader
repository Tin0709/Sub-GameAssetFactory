shader_type spatial;
render_mode cull_disabled;
// GAF_SHARED_MIST is enabled by the active biome's material provider.
#define SHELL_OPAQUE
#include "res://materials/world_map_shell_atlas.gdshaderinc"
