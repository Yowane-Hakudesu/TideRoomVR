shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://house/paint.gdshaderinc"
void vertex(){
	nw=MODEL_NORMAL_MATRIX*NORMAL;
}
