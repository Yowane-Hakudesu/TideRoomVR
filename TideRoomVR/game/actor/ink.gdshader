shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, fog_disabled;
uniform float width = 0.0;
uniform vec3 tint: source_color = vec3(.095,.098,.209);
varying float band;
#include "res://actor/cushion.gdshaderinc"
void vertex(){
	float w=width > 0.0? width:UV2.x * .00405;
	band=w;
	VERTEX=support_cloth(VERTEX+NORMAL*w,MODEL_MATRIX);
}
void fragment(){
	if(band<0.00004){discard;}
	ALBEDO=tint;
}

