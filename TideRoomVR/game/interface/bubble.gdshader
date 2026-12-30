shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_opaque;
uniform sampler2D ink_tex : filter_linear, repeat_disable;
uniform vec2 dimensions=vec2(320.,84.);
uniform bool name_only=false;
uniform bool notice=false;
uniform bool focus=false;
void fragment(){
	vec2 point=(UV-.5)*dimensions;
	float tail=name_only || notice ? 0. : 19.;
	float radius=name_only?25.:22.;
	vec2 v=vec2(point.x,point.y+.5*tail);
	vec2 half_size=vec2(dimensions.x,dimensions.y-tail)*.5;
	vec2 q=abs(v)-half_size+vec2(radius)+1.;
	float sdf=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-radius;
	if(tail>0.){
		float h=dimensions.y*.5-point.y;
		float tri=max(abs(point.x)-.831*h,point.y-dimensions.y*.5);
		if(point.y>0.)sdf=min(sdf,tri);
	}
	if(sdf>0.)discard;
	vec3 cream=vec3(1.,.945,.789);
	vec3 dark=vec3(.018,.093,.121);
	vec3 teal=vec3(.024,.245,.257);
	vec3 face=notice?dark:(name_only?(focus?teal:dark):cream);
	vec3 border=notice?vec3(.39,.727,.629):(name_only?face:vec3(.624,.427,.23));
	vec3 paper=mix(face,border,smoothstep(-3.2,-.21,sdf));
	vec3 letters=(notice||name_only)?vec3(1.0,.943,.815):vec3(.011,.044,.077);
	float coverage=texture(ink_tex,UV).a;
	ALBEDO=mix(paper,letters,smoothstep(.025,.81,coverage));
}
