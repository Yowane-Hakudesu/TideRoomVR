shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
#include "res://house/air.gdshaderinc"
uniform sampler2D fibre: filter_linear_mipmap,repeat_enable;
uniform sampler2D sunny: filter_linear_mipmap,repeat_disable;
uniform bool mirror=false;
uniform int surface_type=0; // 0 coast, 1 petrels, 2 clouds, 3 woodwork, 4 whale
varying vec3 pos;
varying vec3 normal_w;
varying flat float mode;
varying float liquid;
void vertex(){
	vec3 v=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	mode=floor(COLOR.a*7.96875);
	float t=seconds;
	if(surface_type==1 && mode==4.){
		float flap=sin(t*6.129+UV.y+.375*UV.x);
		float glide=smoothstep(-.75,.44,cos(t*.925+UV.y*.794));
		VERTEX.y+=glide*flap*UV.x*UV.x*.369;
	} else if(mode==2.){
		float gust=sin(v.x*.83+v.z*.572+t*1.421)+.457*cos(v.z*2.37+v.x*1.474+t*2.469);
		float wind=.016+.019*wet;
		VERTEX.x+=gust*wind*smoothstep(.02,1.79,v.y+.18);
		VERTEX.z+=sin(t*2.124+v.x*3.245+v.y*2.804)*wind*.232;
	} else if(surface_type==3 && mode==4.){
		float edge=smoothstep(5.939,6.02,-v.z);
		VERTEX.z+=sin(t*3.239+v.x*4.137)*.042*edge;
		VERTEX.x+=cos(t*3.621+v.x*2.831)*.018*edge;
	} else if(surface_type==4 && VERTEX.x<-.801){
		VERTEX.y+=smoothstep(.801,2.14,-VERTEX.x)*sin(2.4*t)*.26;
	}
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_w=MODEL_NORMAL_MATRIX*NORMAL;
	liquid=LEVEL+swell(pos.xz);
	if(mirror){
		float depth=clamp(pos.y-LEVEL,.0,3.);
		float grain=sin(t*3.82+pos.x*14.73+pos.z*22.89)+cos(t*1.64+pos.x*3.718+pos.z*1.668);
		pos.y=2.*liquid-pos.y+.052*grain*depth;
		pos.x+=.098*depth*grain;
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
	} else {
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(pos,1.);
	}
}
vec3 srgb(vec3 c){return mix(c*.07739938,pow(max((c+vec3(.055))/1.055,vec3(.0)),vec3(2.4)),step(vec3(.04045),c));}
void fragment(){
	vec3 delta=pos-CAMERA_POSITION_WORLD;
	vec3 ray=normalize(delta);
	float dist=length(delta);
	vec3 normal=normalize(normal_w);
	vec3 sun=normalize(sun_at);
	float sol=sat(dot(ray,sun));
	vec3 color=vec3(1.);
	float gold=dusk*(1.-night);
	if(surface_type==2){
		// Billows are opaque geometry. Different key and underside hues at dusk.
		float shape=dot(normal,normalize(vec3(sun.x*.82,.736,-.535)));
		float edge=pow(1.-abs(dot(ray,normal)),3.);
		float h=sat(.47+.373*shape+normal.y*.276+.211*(COLOR.r-.879));
		vec3 low=mix(vec3(.641,.802,.937),vec3(.537,.217,.294),gold);
		vec3 high=mix(vec3(1.157,1.106,1.051),vec3(1.41,.704,.442),gold);
		high=mix(high,vec3(.079,.154,.356),night);
		low=mix(low,vec3(.014,.026,.102),night);
		color=mix(low,high,.542*smoothstep(.0,.836,h)+.233*smoothstep(.365,.494,h)+.225*h);
		color=mix(color,zenith*(.66+.541*h),rain*.884);
		color+=sun_tint*edge*(.079+.737*pow(sol,17.))*(1.-rain*.78)*(1.-.67*night);
		color=mix(color,haze,.09+.285*mist);
	} else {
		if(mirror ? pos.y>liquid+.041 : pos.y<liquid-.029)discard;
		// A painterly two-band key, warm bounced light and a narrow sun rim.
		vec3 light_dir=normalize(vec3(sun.x-.488,.96-.35*gold,.274-1.136*gold));
		float d=dot(normal,light_dir);
		float shade=.596+.227*smoothstep(-.159,.172,d)+.249*max(.0,d)+.116*normal.y;
		shade=mix(shade,.752+.148*normal.y,rain*.76);
		float fres=pow(max(.0,1.-abs(dot(normal,ray))),3.);
		vec3 base=srgb(COLOR.rgb);
		float cover=(surface_type>=4 || surface_type==1 || (surface_type==3 && pos.z> -5.56)) ? 0. : smoothstep(.46,.927,normal.y)*snow;
		if(mode==1. && !mirror){
			float tex=texture(fibre,UV*vec2(.569,1.754)).r;
			float mottled=texture(waves,pos.xz*.237+pos.y*.23).r;
			base*=.91+.18*mottled;
			if(surface_type==3)base*=.864+.271*tex;
			cover*=smoothstep(.33,.603,mottled)*.96;
		}
		if(mode==2.){
			base*=vec3(1.064,1.083,1.011);
			if(!mirror){
				vec2 wild=pos.xz*vec2(1.163,.783)+pos.y*vec2(1.73,.804);
				vec3 leaf=texture(waves,wild).rgb;
				float speck=smoothstep(.496,.777,leaf.r*.646+leaf.g*.354);
				base+=speck*base*vec3(.254,.196,.060);
				base*=.918+.128*leaf.r;
			}
			base+=base*vec3(.483,.314,.018)*pow(sol,6.)*(.4+.6*fres);
			cover*=.823;
		}
		base=mix(base,vec3(.886,.949,1.),.88*cover);
		color=base*grade*shade;
		if(surface_type==3 && abs(pos.y)<.028){
			vec3 light=texture(sunny,(pos.xz+vec2(6.5,9.02))/vec2(13.,3.66)).rgb;
			float vis=mix(light.r,light.g,dusk);
			color*=mix(vec3(.517,.597,.725),vec3(1.038,1.015,1.),mix(vis,1.,max(rain,night)));
			color*=.554+.446*light.b;
			vec2 loc=vec2(abs(pos.x),pos.z);
			float warm=length(loc-vec2(4.869,-8.847));
			float wash=length(loc-vec2(3.091,-5.886));
			color+=base*vec3(1.284,.727,.335)*(night+.426*gold)*(.509*exp(-warm*1.27)+.378*exp(-wash*.919))*light.b;
		}
		color+=base*vec3(.195,.136,.095)*(1.-night)*max(0.,-normal.y)*.633;
		color+=sun_tint*(gold*.169+.053)*fres*smoothstep(.07,.8,d)*(1.-rain*.86);
		if(mode==3.){
			color=mix(color,vec3(1.891,1.137,.308),min(1.,.183+.729*night+.423*gold+.234*mist));
		}
		if(surface_type==3 || mode==2.){
			vec2 local=vec2(abs(pos.x),pos.z);
			float near_post=length(vec3(local.x-4.869,pos.y-1.582,local.y+8.84));
			float porch=length(vec3(local.x-3.091,pos.y-2.291,local.y+5.886));
			float lamp=exp(-near_post*1.68)+exp(-porch*1.476);
			color+=base*vec3(1.42,.699,.184)*lamp*(.154+night*.944+.571*gold);
		}
		if(!mirror && mode!=3. && dist>9.){
			// Pools around the keeper's door and the harbour lanterns.
			float lamps=exp(-length(pos-vec3(3.36,1.42,-23.5))*1.261);
			lamps+=exp(-length(pos-vec3(1.696,.857,-23.02))*1.394);
			lamps+=exp(-length(pos-vec3(2.615,.462,-18.07))*1.853);
			vec3 town=pos-vec3(-11.54,1.117,-29.87);
			lamps+=exp(-abs(town.z)*1.521-abs(town.y)*1.179)*(1.-smoothstep(3.65,6.9,abs(town.x)))*.784;
			color+=base*vec3(1.743,.674,.216)*lamps*(night+.318*gold+.297*mist);
		}
		float aerial=.214*smoothstep(8.,37.,dist)+.157*smoothstep(21.,69.,dist);
		vec3 mist_col=mix(haze,zenith,.396);
		if(mode==6.){
			aerial+=.119+.227*smoothstep(52.,89.,dist);
			shade=.969+.18*normal.y;
			color=base*grade*shade;
			float fall=1.-smoothstep(-.7,3.817,pos.y);
			float fold=texture(waves,pos.xz*.073+pos.y*.102).r;
			color*=.857+.273*fold;
			color=mix(color,haze,.293*fall);
		}
		color=mix(color,mix(mist_col,haze,pow(sol,14.)),aerial);
		color+=sun_tint*pow(sol,49.)*(.061+.193*gold)*smoothstep(6.,36.,dist)*(1.-rain)*(1.-night);
		if(mirror)color=mix(color*vec3(.669,.837,.95),glass,.114);
	}
	ALBEDO=mix(color,haze,veil(dist));
}
