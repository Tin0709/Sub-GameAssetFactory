shader_type spatial;
render_mode cull_back,specular_disabled;
#define TREE_CROWN
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#include "res://scenes/dev/world/foliage.gdshaderinc"
