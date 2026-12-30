shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
void fragment(){
	vec3 n=normalize(NORMAL);
	float fres=1.-max(dot(n,VIEW),0.);
	float s=pow(max(dot(n,normalize(vec3(-.42,.45,.78))),0.),97.);
	float b=smoothstep(.89,.998,dot(n,normalize(vec3(.36,-.74,.56))));
	vec3 tone=mix(vec3(.35,.85,1.),vec3(1.,.47,.62),.5+.5*sin(n.y*5.+n.x*2.4+TIME*1.38));
	ALBEDO=tone+.9*s+.36*b;
	ALPHA=clamp(.056+fres*.52+fres*fres*.476+s+.66*b,0.,1.);
}
