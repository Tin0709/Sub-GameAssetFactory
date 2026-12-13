shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

instance uniform float corpse_fade : instance_index(3) = 0.0;
#define ZOMBIE_CORPSE_FADE
#define MOSSY_SKIN
#include "res://materials/mechanic_lab_zombie_skin.gdshaderinc"
