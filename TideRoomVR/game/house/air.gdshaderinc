// Shared linear-light palette. One clock drives both eyes, the weather, and the boats.
uniform vec3 zenith=vec3(.103,.465,.87);
uniform vec3 haze=vec3(.817,.876,.91);
uniform vec3 glass=vec3(.09,.449,.573);
uniform vec3 sun_tint=vec3(1.,.93,.82);
uniform vec3 sun_at=vec3(-.296,.195,-.935);
uniform vec3 grade=vec3(1.);
uniform float dusk=0.;
uniform float rain=0.;
uniform float mist=0.;
uniform float night=0.;
uniform float snow=0.;
uniform float wet=0.;
uniform float seconds=0.;
uniform bool mobile=false;
const float LEVEL=-1.016;
uniform sampler2D waves: filter_linear_mipmap,repeat_enable;
float sat(float x){return clamp(x,0.,1.);}
float hash2(vec2 x){
	vec3 p=fract(x.xyx*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float swell(vec2 p){
	return (1.+wet*.38)*(.044*sin(seconds*1.45+p.y*.922+p.x*.37)
		+.022*sin(p.y*1.334-p.x*.57-seconds*1.919)+.025*cos(.873*seconds+p.x*.616-p.y*.291));
}
float veil(float dist){
	float k=mist*mist;
	return min(.985,(.124*mist+1.1*k)*smoothstep(1.05,32.-15.*k,dist)+.41*mist*smoothstep(5.,53.,dist));
}
