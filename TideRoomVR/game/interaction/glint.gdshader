shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// Expand the back faces in pixel space, with a world-size cap at distance.
// Keep real scene depth so no rim can ever be seen through a wall.
uniform vec4 sea : source_color = vec4(0.31,0.95,0.96,1.);
uniform vec4 sun : source_color = vec4(1.,0.76,0.31,1.);
uniform float amount : hint_range(0.,1.) = 0.;
uniform float latch : hint_range(0.,1.) = 0.;
uniform float person = 0.;
varying float tint;
void vertex(){
	vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	vec3 n=normalize(MODELVIEW_NORMAL_MATRIX*NORMAL);
	vec2 shift=n.xy/max(length(n.xy),0.33);
	float px=1.65+1.85*amount+0.67*latch-0.39*person;
	float meters=min(mix(.014,.009,person),max(.001,(-eye.z)*px*2./max(8.,PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y)));
	eye.xy+=shift*meters;
	eye.z-=.00076;
	POSITION=PROJECTION_MATRIX*eye;
	tint=.31+.69*smoothstep(-.76,.871,n.y+.19*n.x);
}
void fragment(){
	vec3 c=mix(sea.rgb,sun.rgb,latch);
	ALBEDO=mix(c,vec3(1.),tint*.47);
	ALPHA=amount*(.65+.28*tint)*mix(1.,.68,person);
}
