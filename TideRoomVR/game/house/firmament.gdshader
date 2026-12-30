shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://house/air.gdshaderinc"
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float stars(vec2 p,float density,float disc){
	vec2 cell=floor(p);
	float id=hash2(cell);
	vec2 q=fract(p)-vec2(.23)-.54*vec2(fract(id*127.149),fract(id*44.183));
	float size=disc*(.576+.68*fract(81.7*id));
	float d=length(q)/size;
	float core=1.-smoothstep(.0,1.15,d);
	float wings=max(0.,1.-abs(q.x*q.y)*3941.)*max(0.,1.-d*.31);
	return step(1.-density,id)*(core+.142*wings)*(.768+.23*cos(seconds*2.263+id*892.46));
}
float meteor(vec3 ray){
	float pulse=mod(seconds+2.31,18.);
	vec2 p=ray.xy-vec2(-.57+.58*pulse,.529-.241*pulse);
	float y=p.y+.416*p.x;
	float x=-p.x;
	float tail=1.-smoothstep(.0,.273,max(0.,x));
	return (1.-smoothstep(.00031,.0026,abs(y)))*tail*tail*smoothstep(-.006,0.,x)*smoothstep(.0,.32,pulse)*(1.-smoothstep(.68,1.22,pulse))*step(.4,-ray.z);
}
void fragment(){
	vec3 ray=normalize(pos-CAMERA_POSITION_WORLD);
	vec3 sun=normalize(sun_at);
	float height=abs(ray.y);
	float h=smoothstep(-.078,.42,height);
	float amber=dusk*(1.-night);
	vec3 deep=mix(vec3(.012,.204,.647),vec3(.16,.138,.373),amber);
	deep=mix(deep,vec3(.005,.011,.071),night);
	deep=mix(deep,zenith*.517,rain);
	vec3 color=mix(haze,zenith,pow(h,.601));
	color=mix(color,deep,smoothstep(.235,.891,height));
	float gap=distance(vec3(ray.x,height,ray.z),sun);
	float clear=1.-.886*rain;
	float glow=clear*(.261*exp(-gap*3.61)+.463*exp(-gap*10.9));
	color+=sun_tint*glow*(.752+1.584*amber-.437*night);
	color+=vec3(.335,.056,.041)*amber*exp(-abs(height-.173)*11.)*clear;
	float cover=step(.0,ray.y);
	if(ray.y>.007){
		vec2 uv=ray.xz/(height+.111);
		vec2 shift=vec2(seconds*.0016,.0);
		float high=texture(waves,uv*vec2(.084,.339)+shift).r;
		float fibre=texture(waves,uv*vec2(.273,.527)+shift*1.6).g;
		float silk=smoothstep(.517,.921,high*.76+fibre*.24)*smoothstep(.005,.124,height)*(1.-smoothstep(.623,.995,height));
		color=mix(color,mix(vec3(1.,.989,.935),sun_tint,.46),silk*(.216+.216*amber)*(1.-night));
		if(night>.005){
			vec2 dome=ray.xz/(1.+height);
			float dust=stars(dome*81.,.116,.069)+.747*stars(dome*48.+42.,.205,.054);
			if(!mobile)dust+=.56*stars(dome*163.,.09,.098);
			float ribbon=ray.y-.446-.423*ray.x;
			color+=vec3(.109,.153,.295)*(.217+.84*high+.24*fibre)*exp(-abs(ribbon)*8.)*night*clear;
			color+=(vec3(.93,.966,1.)*dust+vec3(.94,.834,.873)*meteor(ray))*night*clear*smoothstep(.016,.091,height);
		}
	}
	float disc=cover*(1.-smoothstep(.0398,.0416,gap));
	vec3 mm=normalize(sun+vec3(.021,.014,-.003));
	float cut=1.-smoothstep(.0336,.0354,distance(ray,mm));
	float crescent=disc*(1.-night*cut);
	color+=sun_tint*clear*(.36*exp(-max(.0,gap-.041)*62.)+.39*exp(-gap*16.))*(1.-.775*night);
	color=mix(color,vec3(1.9,1.637,1.282),crescent*(1.-smoothstep(.11,1.,rain)));
	ALBEDO=mix(color,haze,min(.94,mist*(1.-height*.36)));
}
