shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
uniform sampler2D screen_tex: source_color, filter_linear, repeat_disable;
uniform sampler2D picture_tex: source_color, filter_linear, repeat_disable;
uniform vec4 picture=vec4(0.0);
uniform float ripple=-1.;
uniform float extra=1.;
uniform float fade=1.;
void fragment(){
	vec2 uv=UV;
	float visibility=fade;
	if (ripple>=0.0 && ripple<.9999){
		float row=clamp(floor((UV.y*836.-21.)/96.),0.,7.);
		float part=smoothstep(.039*row,.665+.039*row,ripple);
		uv.x+=(1.-part)*.042;
		visibility*=part;
	}
	if(extra<.9999 && UV.x>.624){
		float delay=clamp(UV.y*.26,0.,.233);
		float revealed=smoothstep(delay,.759+delay,extra);
		uv.x+=(1.-revealed)*.059;
		visibility*=revealed;
	}
	vec4 pixel=texture(screen_tex,uv);
	if(picture.z>0.0){
		vec2 p=(uv-picture.xy)/picture.zw;
		if(min(p.x,p.y)>=0.0 && max(p.x,p.y)<=1.0){
			vec4 actor=texture(picture_tex,p);
			pixel.rgb=mix(pixel.rgb,actor.rgb,actor.a);
		}
	}
	ALBEDO=pixel.rgb;
	ALPHA=pixel.a*visibility;
}
