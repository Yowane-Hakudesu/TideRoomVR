uniform sampler2D fibres: filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ambient=vec3(.57,.55,.55);
uniform vec3 daylight=vec3(.71,.79,.87);
uniform vec3 lamps=vec3(1.14,.715,.36);
uniform float bulbs=1.;
uniform float shade=1.0;
uniform bool prop=false;
varying vec3 nw;
vec3 srgb(vec3 c){return mix(c*0.07739938,pow(max((c+vec3(0.055))/1.055,vec3(0.0)),vec3(2.4)),step(vec3(0.04045),c));}
void fragment(){
	float mode=floor(COLOR.a*7.96875);
	vec3 col=srgb(COLOR.rgb);
	if(mode>0.5 && mode<1.5) {
		float g=texture(fibres,UV*vec2(.64,1.19)).r;
		col*=.845+.295*g;
	}else if(mode>1.5 && mode<2.5){
		float g=texture(fibres,UV*2.83).g;
		col*=.89+.213*g;
	}else if(mode>3.5 && mode<4.5){
		float g=texture(fibres,UV*.24).b;
		col*=.941+.104*g;
	}
	vec3 light=ambient+daylight*UV2.x*1.5+lamps*UV2.y*1.8;
	if(prop) light=(.77+.29*max(-.5,dot(normalize(nw),vec3(-.3,.86,.45))))*(ambient+daylight*.35+lamps*.24);
	if(mode>2.5 && mode<3.5) light = mix(light*.58,vec3(1.69,1.47,1.15),bulbs);
	if(mode>4.5) light+=vec3(.18,.34,.46);
	ALBEDO=col*light*shade;
}
