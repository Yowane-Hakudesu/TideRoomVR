shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled;
uniform float softness=1.;
uniform vec3 shade_color:source_color=vec3(.20,.11,.21);
uniform float opacity=.46;
void fragment(){
	float d=distance(UV,vec2(.5))*2.;
	ALBEDO=shade_color;
	ALPHA=opacity*pow(1.-smoothstep(.04,.992,d),softness);
}
