shader_type spatial;
render_mode blend_add,unshaded,shadows_disabled,cull_disabled,depth_draw_never,fog_disabled;
uniform float brightness=.0;
uniform float fog=.0;
uniform float pulse=1.;
uniform bool beam=false;
uniform bool star=false;
varying float travel;
varying vec3 eye_v;
varying vec3 normal_v;
void vertex(){
	travel=clamp(.5-VERTEX.y/13.,.0,1.);
	if(!beam){
		vec3 center=MODEL_MATRIX[3].xyz;
		vec3 towards=normalize(CAMERA_POSITION_WORLD-center);
		VERTEX.xy*=1.+.193*pulse;
		vec3 world=center+INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y+towards*(star?.724:.102);
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
	}else{
		vec4 p=MODEL_MATRIX*vec4(VERTEX,1.);
		eye_v=p.xyz-CAMERA_POSITION_WORLD;
		normal_v=MODEL_NORMAL_MATRIX*NORMAL;
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*p;
	}
}
void fragment(){
	float light=1.;
	if(beam){
		float soft=abs(dot(normalize(eye_v),normalize(normal_v)));
		light=pow(1.-travel,1.73)*smoothstep(.0,.74,soft)*(.098+.078*fog);
	}else{
		vec2 uv=2.*(UV-.5);
		float d=length(uv);
		float wing=max(.0,1.-d);
		float spike=pow(wing,2.)*exp(-abs(uv.x*uv.y)*81.)*(star?.48:.211);
		light=pow(wing,3.9)*.68+spike;
	}
	ALBEDO=vec3(1.341,.838,.352);
	ALPHA=light*brightness*(.769+.641*pulse);
}
