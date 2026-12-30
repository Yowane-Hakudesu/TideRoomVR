shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled,fog_disabled;
uniform vec3 ambient=vec3(.56,.48,.49);
uniform vec3 daylight=vec3(.77,.86,.95);
uniform vec3 lamps=vec3(1.17,.69,.32);
uniform float bulbs=1.;
varying vec3 wn;
void vertex(){
	wn=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 raw=COLOR.rgb;
	vec3 base=raw*(raw*(raw*.305306+.682171)+.012523);
	vec3 n=normalize(wn);
	vec3 view=mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 key=normalize(vec3(-.362,.82,-.381));
	float d=dot(n,key);
	float r=1.-clamp(dot(view,n),.0,1.);
	float rim=r*r*r;
	float h=clamp(dot(normalize(view+key),n),.0,1.);
	float id=UV.x;
	vec3 tint=ambient*.63+.26*daylight+.146*lamps;
	tint=clamp(tint+vec3(.291,.284,.319),vec3(.47,.49,.61),vec3(1.06,1.021,1.048));
	float shade=.862+.153*smoothstep(-.42,.493,d)+.051*d;
	vec3 color=base*shade;
	if(id<1.48){
		color*=mix(vec3(1.,.84,.867),vec3(1.,1.012,1.024),smoothstep(-.821,.547,d));
		color+=vec3(.064,.041,.038)*rim+vec3(1.,.928,.856)*pow(h,31.)*(id>.6?.194:.024);
	}else if(id>2.47){
		color*=.917+.372*smoothstep(-.236,.577,d);
		color+=vec3(.621,.377,.097)*pow(h,40.)+vec3(.177,.161,.143)*rim;
	}else{
		color+=vec3(.038,.066,.128)*rim;
		color*=.988+.021*cos(2412.*UV.y)*(1.-smoothstep(.286,1.58,2412.*fwidth(UV.y)));
	}
	ALBEDO=color*tint;
}
