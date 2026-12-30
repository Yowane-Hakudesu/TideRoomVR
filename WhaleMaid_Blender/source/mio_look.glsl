// Gooseberry-blush and material response shared with the Godot edition.
// Camera and tangent attributes use Three's skinned orthographic conventions.
varying vec3 mioN;
varying vec3 mioP;
varying vec2 mioUV;
varying float mioStyle;
uniform vec4 emotion;
vec3 face_color(vec3 base,vec2 p){
	vec2 d=(vec2(abs(p.x),p.y)-vec2(88.,541.0))/vec2(33.,18.);
	float oval=exp2(-1.27*dot(d,d));
	vec2 front=(p-vec2(0.,538.))/vec2(113.,19.);
	float band=exp2(-dot(front,front)*1.64);
	float deep=emotion.y*emotion.y;
	float flush=clamp(oval*(.133+.497*emotion.x)+deep*band*.57,.0,.786);
	// Shy warmth crosses the bridge of the nose, with softened ink hatching.
	float q=(p.x+.413*(p.y-538.))*.837;
	float aa=max(0.,1.-fwidth(q)*.35);
	float strokes=smoothstep(.65,.98,cos(q)) * band * band * deep * aa;
	return mix(mix(base,vec3(1.0,.239,.213),flush),vec3(.91,.145,.128),strokes*.53);
}

vec3 mioShade(vec3 base) {
    vec2 UV=mioUV;
    float surface=floor(mioStyle+.5);
    vec3 dx=dFdx(mioP), dy=dFdy(mioP);
    vec3 silk_axis=dx*dFdy(UV.x)-dy*dFdx(UV.x);
    silk_axis=normalize(silk_axis + vec3(1.e-11));
    vec3 view_dir=(vec4(0.,0.,1.,0.)*viewMatrix).xyz;
	vec3 n=normalize(mioN);
	vec3 key_dir=vec3(-0.48,0.79,0.37);
	float key=dot(n,key_dir);
	float sky=0.87+0.173*smoothstep(-.5,.65,key);
	vec3 col=base*sky*mix(vec3(.915,.942,1.0),vec3(1.041,1.017,1.),smoothstep(-0.1,0.91,key));
	float edge=1.-clamp(abs(dot(n,view_dir)),0.,1.);
	float rim=pow(edge,3.5) * (0.1+0.9*smoothstep(-.42,.64,dot(n,vec3(-.65,.61,-.45))));
	col+=vec3(0.20,0.26,0.43)*rim*(.22+max(max(base.r,base.g),base.b)*.4);
	{
		
		float h=max(.0,dot(n,normalize(key_dir+view_dir)));
		float side_shine=smoothstep(.62,.99,h);
		if(surface==1.0 || surface==2.0){
			if(surface==2.0){base=face_color(base,vec2((UV.x-.5)*850.,UV.y*960.));}
			float k=smoothstep(-.72,.39,key);
			col=base*mix(vec3(.936,.848,.889),vec3(1.003,1.015,1.028),k);
			col=mix(col,base,.45)+vec3(1.,.72,.60)*(.012*pow(h,14.)+.061*rim);
		}else if(surface==3.0){
			// Cornea reflects the upper window. Paint on the iris stays readable.
			col=base*(.925+.077*sky)+vec3(.025,.046,.091)*pow(h,23.)*(.43+.78*emotion.z);
			col+=vec3(.067,.147,.23)*rim*(.42+emotion.z);
		}else if(surface==4.0){
			col=base*(1.01+.17*emotion.z)+vec3(.052,.083,.11)*side_shine;
		}else if(surface==5.0 || surface==11.0){
			col=base*(.927+.134*sky)+vec3(.012,.006,.012)*pow(h,18.);
		}else if(surface==6.0 || surface==7.0 || surface==8.0){
			col=base*(.951+.067*sky)+vec3(.076,.027,.043)*pow(h,24.);
		}else if(surface==12.0 || surface==23.0){
			// Silky response follows each lock's skinned, smoothly interpolated tangent.
			vec3 tangent=silk_axis*inversesqrt(max(dot(silk_axis,silk_axis),.0001));
			vec3 half_dir=normalize(key_dir+view_dir);
			float streak=dot(tangent,half_dir);
			float phase=(UV.x+sin(UV.y*11.)*.019)*88.;
			float visibility=1.-smoothstep(.29,2.45,fwidth(phase));
			float noise=sin(phase)+.45*sin(phase*2.7+.41)+.17*sin(phase*7.27+.75);
			float band=streak+.039*noise*visibility;
			float lobe=pow(max(0.,1.-band*band),31.)*smoothstep(.18,.736,h);
			float grain=(sin(phase*3.51)+.36*sin(phase*5.3+11.41))*visibility;
			float soft=pow(max(0.,1.-streak*streak),8.)*smoothstep(.12,.85,h);
			float k=smoothstep(-.114,.291,key);
			vec3 silk=base*mix(vec3(.774,.773,.879),vec3(1.047,1.051,1.079),k);
			silk*=1.+.018*noise*visibility+.011*grain;
			vec3 corona=vec3(.165,.269,.54)*rim*(.57+.42*max(.0,key));
			silk+=vec3(.071,.094,.169)*(.422*lobe+.234*soft)+corona;
			col=mix(col,silk,.871);
		}else if(surface==13. || surface==14. || surface==15.){
			// Physical UV scale is one decimetre. Attenuate the diagonal twill
			// below the projected thread spacing in *either* stereo view.
			vec2 p=UV*(surface==14.?53.:44.);
			vec2 size=fwidth(p);
			vec2 wave=6.2831853*p;
			float detail=1.-smoothstep(.205,.558,max(size.x,size.y));
			float crossed=sin(wave.x+1.37*sin(wave.y))*.46+sin(wave.y)*.37+.29*cos(.64*(wave.x-wave.y));
			float fiber=1.+detail*crossed*(surface==14.?.054:.091);
			if(surface==13.){
				// Matte twill and a softly lit edge to the skirt pleats.
				float k=smoothstep(-.34,.54,key);
				col=base*mix(vec3(.758,.749,.865),vec3(1.091,1.074,1.112),k)*fiber;
				col+=vec3(.018,.019,.044)*pow(max(.0,h),12.)+vec3(.055,.062,.13)*rim;
			}else if(surface==14.){
				col=base*mix(vec3(.872,.842,.915),vec3(1.039,1.026,1.018),smoothstep(-.47,.537,key))*fiber;
				col+=vec3(.05,.054,.067)*pow(h,10.)+vec3(.081,.076,.088)*rim;
			}else{
				float k=dot(normalize(silk_axis+vec3(.00001)),normalize(view_dir+key_dir));
				float glint=pow(max(0.,1.-k*k),17.)*pow(h,6.);
				col=mix(col,base*(.882+.183*smoothstep(-.38,.71,key)),.54)*fiber;
				col+=vec3(.067,.081,.113)*glint+vec3(.041,.056,.082)*pow(h,35.);
			}
		}else if(surface==17. || (surface==18. && base.r>.489 && base.b<base.r*.529)){
			float glint=pow(h,41.);
			float k=dot(n,vec3(.712,.153,.687));
			col=base*mix(vec3(.731,.629,.618),vec3(1.23,1.17,1.081),smoothstep(-.39,.73,key));
			col+=vec3(.611,.466,.281)*glint+vec3(.23,.129,.061)*rim;
			col+=vec3(.203,.149,.113)*pow(max(.0,k),27.);
		}else if(surface==18.){
			col=base*(.903+.114*smoothstep(-.31,.69,key))+vec3(.038,.032,.031)*pow(h,21.);
		}else if(surface==16. || surface==19.){
			float gem=surface==19.?1.:.443;
			vec3 tint=mix(vec3(.879,.898,.99),vec3(1.161,1.115,1.09),smoothstep(-.46,.653,key));
			col=base*tint+gem*(vec3(.41,.75,.98)*pow(h,52.)+vec3(.229,.341,.413)*rim);
		}else if(surface==22.){
			float t=smoothstep(.318,.92,h);
			col=base*vec3(.676,.69,.74)*(1.+.36*t)+vec3(.092,.135,.218)*pow(h,17.);
		}else if(surface==9.0){
			col=base*(.949+.087*sky)+vec3(.37,.42,.56)*pow(h,32.)+vec3(.15,.21,.31)*rim;
		}else if(surface==10.0){
			col=base*vec3(1.0,1.1,1.12);
		}
	}

    return col*mix(.77,1.,smoothstep(.0,.115,mioP.y));
}
