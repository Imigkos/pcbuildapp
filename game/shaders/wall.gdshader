shader_type spatial;
render_mode unshaded, shadows_disabled, ambient_light_disabled, fog_disabled;
// For parts with wide flat faces: shade and glow are worked out for every pixel
#define BIG
#include "solid.gdshaderinc"
