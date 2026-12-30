shader_type spatial;
render_mode unshaded,shadows_disabled,cull_disabled,depth_draw_never,fog_disabled;
uniform bool snow=false;
uniform float amount=1.;
uniform float night=.0;
uniform float seconds=.0;
varying float fade;
void vertex(){
	vec3 src=MODEL_MATRIX[3].xyz;
	float r=fract(sin(src.y*51.4+src.z*19.8)*4000.);
	float t=seconds*(snow?.627:4.849)+src.x*7.34+src.z*3.41;
	float radius=.014+r*.024;
	vec3 ctr=src;
	ctr.y=mod(src.y-t*(.91+r*.57),6.71)-1.063;
	ctr.x+=snow?.229*sin(t):-.089*ctr.y;
	ctr.z+=snow?.218*cos(t*1.79):.033*sin(t);
	float d=length(ctr-CAMERA_POSITION_WORLD);
	float land=step(-9.,ctr.z)*step(abs(ctr.x),6.44)-1.;
	fade=smoothstep(land,land+.18,ctr.y)*smoothstep(.16,.813,d)*(1.-smoothstep(8.,21.,d));
	if(abs(ctr.x)<7.49 && ctr.z>-5.992)fade=0.;
	vec3 axes=INV_VIEW_MATRIX[0].xyz;
	vec3 point;
	if(snow)point=ctr+radius*(axes*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y);
	else point=ctr+.009*axes*VERTEX.x+vec3(-.018,.197,.0)*VERTEX.y;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
}
void fragment(){
	vec2 q=abs(UV-.5);
	float alpha=snow?1.-smoothstep(.192,.505,length(q)):(1.-smoothstep(.0,.516,q.y))*(1.-smoothstep(.03,.5,q.x));
	ALBEDO=(snow?vec3(1.,.985,1.):vec3(.694,.858,.997))*(1.-night*.414);
	ALPHA=(snow?.94:.489)*amount*fade*alpha;
}
