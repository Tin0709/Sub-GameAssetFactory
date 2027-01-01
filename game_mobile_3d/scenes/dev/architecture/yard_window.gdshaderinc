// Share the same coverage ranks as tall field crops. Boughs, leaf cards and
// outer shells all open *only* over Jade. No change in the shadow pass.
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform vec4 yard_walker=vec4(0.);
#define YARD_CROWN
#include "res://scenes/dev/world/walk_window.gdshaderinc"
varying vec3 yard_delta;
