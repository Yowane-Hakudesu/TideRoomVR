// Fixed-cost lighting on the headset. Facial blend surfaces keep silk.gdshaderinc.
uniform vec3 light_tint=vec3(1.);
uniform vec3 deck_tint=vec3(1.);
uniform vec3 back_rim=vec3(0.);
uniform float lift=0.;
#include "res://actor/cushion.gdshaderinc"
#ifdef OWNER_SKIN
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 pigment:source_color=vec3(1.);
#else
varying flat float surface;
varying vec3 ribbon;
#endif
varying float ground;
varying vec3 wn;
const vec3 KEY=vec3(-.48,.79,.37);
void vertex(){
	VERTEX=support_cloth(VERTEX,MODEL_MATRIX);
	wn=MODEL_NORMAL_MATRIX*NORMAL;
	ground=.77+.23*smoothstep(.0,.115,VERTEX.y);
	#ifndef OWNER_SKIN
	surface=floor(UV2.y*32.+.5);
	ribbon=MODEL_NORMAL_MATRIX*BINORMAL;
	#endif
}
void fragment(){
	vec3 base;
	#ifdef OWNER_SKIN
	vec4 img=texture(tex,UV);
	#ifdef LID_MARKS
	if(img.a<.45){discard;}
	#endif
	base=img.rgb*pigment;
	#else
	vec3 c=COLOR.rgb;
	base=c*(c*(c*.305306+.682171)+.012523);
	#endif
	vec3 n=normalize(wn);
	vec3 v=mat3(INV_VIEW_MATRIX)*VIEW;
	float k=dot(n,KEY);
	float edge=1.-clamp(abs(dot(n,v)),.0,1.);
	float rim=edge*edge*edge*(.1+.9*smoothstep(-.42,.64,dot(n,vec3(-.65,.61,-.45))));
	float light=smoothstep(-.43,.68,k);
	vec3 col=base*mix(vec3(.801,.826,.925),vec3(1.084,1.062,1.041),light);
	col+=vec3(.195,.226,.457)*rim*(.22+max(max(base.r,base.g),base.b)*.4);
	#ifndef OWNER_SKIN
	vec3 half_v=normalize(v+KEY);
	float h=max(.0,dot(n,half_v));
	float h2=h*h;
	float h4=h2*h2;
	float h8=h4*h4;
	float h16=h8*h8;
	if(surface==12. || surface==23.){
		float t=dot(ribbon,half_v)*inversesqrt(max(.0001,dot(ribbon,ribbon)));
		float band=1.-t*t;
		band*=band;band*=band;band*=band;
		float spec=(.234*band+.427*band*band*band*band)*smoothstep(.14,.781,h);
		float strand=UV.x*87.+UV.y*2.74;
		float silk=sin(strand)*(1.-smoothstep(.25,2.9,fwidth(strand)));
		col=base*mix(vec3(.771,.782,.899),vec3(1.064,1.065,1.088),smoothstep(-.133,.35,k))*(1.+.018*silk);
		col+=vec3(.072,.096,.174)*spec+vec3(.16,.245,.527)*rim*(.588+.328*max(k,.0));
	}else if(surface==13.||surface==14.||surface==15.){
		float thread=UV.x*268.+UV.y*19.382;
		float fiber=1.+.061*sin(thread)*(1.-smoothstep(.82,3.,fwidth(thread)));
		if(surface==14.){
			col=base*mix(vec3(.881,.847,.924),vec3(1.036,1.031,1.018),light)*fiber;
			col+=vec3(.048,.048,.062)*h8+vec3(.07,.07,.085)*rim;
		}else{
			col=base*mix(vec3(.762,.753,.871),vec3(1.097,1.082,1.114),light)*fiber;
			col+=vec3(.031,.039,.059)*(h16+rim*1.81);
		}
	}else if(surface==17. ||(surface==18. && base.r>.489 && base.b<base.r*.529)){
		col=base*mix(vec3(.746,.655,.632),vec3(1.216,1.143,1.078),light);
		col+=vec3(.653,.492,.306)*h16*h16+vec3(.214,.125,.06)*rim;
	}else if(surface==16. || surface==19. || surface==22.){
		col+=vec3(.244,.465,.55)*h16*h16+vec3(.028,.054,.139)*rim;
	}else if(surface<=2.){
		col=base*mix(vec3(.962,.921,.936),vec3(1.002,1.01,1.013),light)+vec3(.058,.043,.034)*rim;
	}
	if(surface>=12. && surface<=19. && UV2.x>.063){
		float roll=smoothstep(.573,.969,edge)*mix(.79,1.,min(1.,UV2.x*2.));
		col=mix(col,vec3(.019,.016,.064),roll*(surface==14.?.27:.62));
	}
	#endif
	float sea=1.-smoothstep(-6.15,-5.32,NODE_POSITION_WORLD.z);
	float horizon=smoothstep(-.22,.72,dot(n,vec3(-.3,.46,-.848)));
	ALBEDO=col*ground*mix(light_tint,deck_tint,sea)+back_rim*sea*horizon*(.091+.654*edge*edge)*(.225+.81*base)+lift*vec3(.12,.32,.5);
}

