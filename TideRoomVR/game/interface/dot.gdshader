shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
uniform vec3 ink:source_color=vec3(.013,.354,.33);
void fragment(){
	float r=length(UV-vec2(.5))*27.;
	float a=clamp(fwidth(r)*.52,.45,1.37);
	float band=1.-smoothstep(1.3-a,1.3+a,abs(r-8.));
	float mid=1.-smoothstep(3.-a,3.+a,r);
	float rim=1.-smoothstep(2.-a,2.+a,abs(r-10.));
	ALBEDO=mix(vec3(1.,.93,.79),ink,max(band,mid));
	ALPHA=max(max(band,mid),rim);
}

