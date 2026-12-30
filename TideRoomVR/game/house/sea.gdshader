shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never,fog_disabled;
#include "res://house/air.gdshaderinc"
uniform sampler2D bathymetry: filter_linear_mipmap,repeat_disable;
uniform vec2 keel=vec2(.0,-15.);
uniform vec2 bow=vec2(1.,.0);
uniform vec3 visitor=vec3(.0,-5.,-19.);
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float lift=swell(pos.xz);
	VERTEX.y+=lift;
	pos.y+=lift;
}
float ringlets(vec2 x, float t){
	vec2 id=floor(x);
	float n=hash2(id+vec2(118.5,70.49));
	float life=fract(t*1.548+n);
	vec2 loc=vec2(fract(n*8.9),fract(n*28.71))*.37+.316;
	float r=length(fract(x)-loc);
	return (1.-smoothstep(.0,.036,abs(r-life*.331)))*(1.-life)*step(.514,n);
}
void fragment(){
	vec3 delta=pos-CAMERA_POSITION_WORLD;
	vec3 rays=normalize(delta);
	vec3 sun=normalize(sun_at);
	float dist=length(delta);
	float t=seconds;
	vec2 x=pos.xz;
	vec3 a=texture(waves,x*vec2(.081,.238)+vec2(.0057,.031)*t).rgb;
	vec3 b=texture(waves,x*vec2(.123,.42)+vec2(.0094,-.054)*t+.096*a.r).rgb;
	vec3 c=texture(waves,x*vec2(.039,.089)+vec2(-.0053,.0074)*t).rgb;
	float pattern=.512*a.r+.25*b.r+.238*c.r;
	float ripples=.488*a.g+.346*b.g+.166*c.g;
	float coast=texture(bathymetry,x/90.+.5).r*8.-1.;
	float shelf=1.-smoothstep(.168,4.39,coast+pattern*1.52-.9);
	float shallow=sat(.119+shelf*.792+.439*(1.-smoothstep(6.,26.,dist))+.21*c.r);
	float dusk_l=dusk*(1.-night);
	vec3 blue=glass*vec3(.549,.622,.861);
	vec3 aqua=glass*vec3(1.414,1.518,1.058)+vec3(.022,.031,.026)*(1.-night);
	vec3 color=mix(blue,aqua,shallow*.93);
	color*=.88+.159*pattern+.159*ripples;
	color+=glass*(.179*smoothstep(.47,.512,pattern)+.033*sin(.83*x.x+1.51*x.y+1.58*t));
	color+=vec3(.121,.257,.243)*(a.b+.33*b.b)*shallow*shallow*(1.-night*.831);
	color=mix(color,haze,.32*smoothstep(12.,63.,dist)+.046);
	// Successive breakers follow a signed distance map from the actual cliffs and rocks.
	float wet_edge=coast+.43*pattern+.19*ripples;
	float tide=sin(wet_edge*12.4-2.531*t+2.9*b.r);
	float surf=(1.-smoothstep(.57,1.772,wet_edge))*
		(.55*smoothstep(.61,.912,tide)+.44*smoothstep(.396,.571,ripples));
	surf=max(surf,.83*(1.-smoothstep(.21,.469,wet_edge)));
	vec2 course=x-keel;
	vec2 towards=normalize(bow);
	float behind=-dot(course,towards);
	float wake=abs(dot(course,vec2(-towards.y,towards.x)));
	float wake_line=abs(wake-.311-.195*behind-.131*b.r);
	float trail=(1.-smoothstep(.012,.086+.102*max(.0,behind),wake_line))*smoothstep(-1.,-.05,behind)*(1.-smoothstep(.94,4.8,behind));
	surf=max(surf,trail*sat(ripples*1.9-.2));
	float splash=length((x-visitor.xz)*vec2(.526,.935));
	surf=max(surf,smoothstep(-2.,-1.38,visitor.y)*(1.-smoothstep(.046,.33,abs(splash-.72-c.r*.531)))*sat(1.99*ripples-.29));
	float sparkle=smoothstep(.685,.752,ripples);
	vec3 foam=mix(vec3(.81,1.03,1.07),vec3(.993,.687,.607),dusk_l);
	foam=mix(foam,vec3(.152,.327,.548),night);
	float bits=sparkle*(.44-.33*rain)+.13*smoothstep(.69,.715,a.r);
	if(wet>.008 && dist<28.){
		bits+=wet*ringlets(x*2.103,t)*(1.-smoothstep(12.,28.,dist))*.83;
	}
	color=mix(color,foam,sat(surf+bits));
	// A long path of dichroic glints follows the moving solar disc or the moon.
	float align=max(.0,dot(normalize(sun.xz),normalize(rays.xz)));
	float path=pow(align,28.+164.*(1.-abs(rays.y)));
	float arc=.029+sat(1.-abs(rays.y+sun.y)*3.27);
	float reflected=path*(.286*arc+.736*smoothstep(.51,.657,ripples)+.88*smoothstep(.681,.759,ripples));
	reflected+=pow(align,14.)*.208*(.314+ripples);
	color+=sun_tint*reflected*(1.-rain*.874)*(1.+dusk_l*.35-night*.329);
	color=mix(color,haze,veil(dist));
	float filter_color=.78-.204*smoothstep(.59,.968,1.-abs(rays.y))+.153*max(.0,pattern-.38);
	ALBEDO=color;
	ALPHA=sat(filter_color+.127*surf+.155*bits+.267*reflected+.34*mist);
}
