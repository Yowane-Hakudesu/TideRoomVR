shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://house/paint.gdshaderinc"
instance uniform float bend : instance_index(3) = 0.0;
// Arc-length-preserving curl in the local finger plane. Cotton pads and
// normal vectors follow the same neutral line with no per-frame mesh rebuild.
void vertex(){
	float depth=max(.0,-VERTEX.z-.006);
	float theta=bend*depth;
	float s=sin(theta),c=cos(theta);
	float radius=1./max(.0001,bend);
	if(depth>.00001 && bend>.01){
		VERTEX.yz=vec2(VERTEX.y*c+radius*(c-1.),-(radius+VERTEX.y)*s-.006);
		NORMAL.yz=mat2(vec2(c,-s),vec2(s,c))*NORMAL.yz;
	}
	nw=MODEL_NORMAL_MATRIX*NORMAL;
}
