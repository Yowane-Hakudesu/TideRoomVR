shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled,fog_disabled;
uniform vec3 ambient=vec3(.56,.48,.49);
uniform vec3 daylight=vec3(.77,.86,.95);
uniform vec3 lamps=vec3(1.17,.69,.32);
uniform float bulbs=1.;
uniform vec3 bow=vec3(0.,0.,.194);
uniform vec3 elbow=vec3(0.,0.,.33);
uniform vec3 shoulder=vec3(0.,0.,.61);
uniform vec3 upper=vec3(0.,0.,.46);
uniform vec3 wrist=vec3(0.,0.,.09);
uniform vec3 axis_hint=vec3(1.,0.,0.);
varying vec3 wn;
void vertex(){
	float u=VERTEX.z;
	vec3 a=wrist;
	vec3 b=bow;
	vec3 d=elbow;
	vec3 e=shoulder;
	vec3 half_bend=normalize(normalize(d-b)+normalize(upper-d))*.048;
	vec3 c=d-half_bend;
	if(u>=.5) {
		a=elbow;
		b=elbow+half_bend;
		c=upper;
		d=e;
	}
	float t=clamp((u>=.5?u-.5:u)*2.,0.,1.);
	vec3 j=mix(a,b,t),k=mix(b,c,t),l=mix(c,d,t);
	vec3 m=mix(j,k,t),n=mix(k,l,t);
	vec3 mid=mix(m,n,t);
	vec3 tangent=normalize(n-m);
	vec3 axis=normalize(mix(vec3(1.,0.,0.),axis_hint,smoothstep(.01,.4,u)));
	vec3 minor=cross(tangent,axis);
	if(length(minor)<.09)minor=cross(tangent,vec3(.0,1.,.0));
	minor=normalize(minor);
	vec3 major=normalize(cross(minor,tangent));
	float fit = 1.0 - 0.087*smoothstep(0.015,0.17,u)*(1.0-smoothstep(0.61,0.96,u));
	VERTEX=mid+(major*VERTEX.x+minor*VERTEX.y)*fit;
	NORMAL=normalize(major*NORMAL.x+minor*NORMAL.y+tangent*NORMAL.z);
	wn=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 n=normalize(wn);
	vec3 view=mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 key=normalize(vec3(-.362,.82,-.381));
	float d=dot(n,key);
	float r=1.-clamp(dot(view,n),.0,1.);
	vec3 tint=clamp(ambient*.63+.26*daylight+.146*lamps+vec3(.291,.284,.319),vec3(.47,.49,.61),vec3(1.06,1.021,1.048));
	vec3 base=COLOR.rgb;
	float knit=1.-smoothstep(.34,1.06,fwidth(UV.x)*73.);
	float twill=sin(UV.x*440.+UV.y*53.)*cos(UV.y*650.);
	base*=1.+.028*knit*twill;
	float seam=1.-smoothstep(.0025,.007+fwidth(UV.x),abs(UV.x-.5));
	base*=1.-.16*seam;
	float light=.828+.164*smoothstep(-.51,.43,d)+.066*d;
	vec3 sheen=vec3(.05,.079,.113)*r*r*r;
	vec3 stripe=vec3(.36,.21,.084)*pow(max(dot(normalize(view+key),n),0.),31.)*COLOR.a;
	ALBEDO=(base*light+sheen+stripe)*tint;
}
