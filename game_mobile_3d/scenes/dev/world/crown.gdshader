shader_type spatial;
render_mode cull_back,specular_disabled;
#define TREE_CROWN
#include "res://materials/harvest_light.gdshaderinc"
uniform bool stepped_crowns=false;
uniform float crown_wrap=0.;
uniform float crown_wind=0.;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#include "res://scenes/dev/world/foliage.gdshaderinc"
