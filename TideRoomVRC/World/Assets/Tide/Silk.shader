Shader "Tide/Porcelain and silk" {
 Properties {
  _Brocade ("Embroidery",2D)="black"{}
  _Ink ("Ink",Range(0,2))=1
  _Color ("Base",Color) = (1,1,1,1)
  _Warm ("Cheeks",Range(0,1)) = .18
  _Sparkle ("Sea glass",Range(0,1)) = .18
  _Style ("Dye",Range(0,6)) = 0
  _Evening ("Twilight",Range(0,1)) = 0
  _Night ("Moon",Range(0,1)) = 0
  _Lift ("Selection",Range(0,1)) = 0
 }
 SubShader {
  Tags {"Queue"="Geometry" "RenderType"="Opaque" "VRCFallback"="ToonDoubleSided"}
  Pass {
   Name "Ink"
   Cull Front ZWrite On Offset 1,1
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex edge
   #pragma fragment stroke
   #pragma multi_compile_instancing
   #include "UnityCG.cginc"
   float _Ink,_Lift;
   struct A {float4 vertex:POSITION;float3 normal:NORMAL;float4 color:COLOR;float2 mask:TEXCOORD1;float4 cut:TEXCOORD2;UNITY_VERTEX_INPUT_INSTANCE_ID};
   struct F {float4 pos:SV_POSITION;float4 c:COLOR;UNITY_VERTEX_OUTPUT_STEREO};
   F edge(A v){
    F o;UNITY_SETUP_INSTANCE_ID(v);UNITY_INITIALIZE_OUTPUT(F,o);UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    float s=floor(v.mask.y*32+.5),a=floor(v.cut.w+.5);
    float w=(s>=12&&s<=23||s==1)?smoothstep(.04,.65,v.mask.x):0;
    if(a==14||a==23||a==15||a==28||a==29||a==55||a==32||a==41||a==65||a==67)w=0;
    if(a==66||a==67)w=.115;
    float3 n=UnityObjectToWorldNormal(v.normal);
    float sc=length(unity_ObjectToWorld._m00_m10_m20);
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float depth=max(.001,dot(_WorldSpaceCameraPos.xyz-p,UNITY_MATRIX_V[2].xyz));
    float width=min(.00185*sc,.0007*sc+.00067*depth)*w*_Ink;
    o.pos=UnityWorldToClipPos(p+n*width);
    float3 ink=lerp(float3(.009,.006,.026),GammaToLinearSpace(v.color.rgb),s==1?.37:s==14?.29:.135);
    o.c=float4(lerp(ink,float3(.15,.79,1.0),_Lift),w*_Ink);
    return o;
   }
   float4 stroke(F v):SV_Target {clip(v.c.a-.01);return float4(v.c.rgb,1);}
   ENDCG
  }
  Pass {
   Tags { "LightMode"="ForwardBase" }
   Cull Off ZWrite On
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_instancing
   #include "UnityCG.cginc"
   #include "Lighting.cginc"
   float _Warm,_Sparkle,_Style,_Night,_Evening,_Lift;
   float4 _Color;
   sampler2D _Brocade;
   struct Attr { float4 vertex:POSITION; float4 color:COLOR; float3 normal:NORMAL; float4 tangent:TANGENT; float2 uv:TEXCOORD0; float2 mask:TEXCOORD1; float4 chart:TEXCOORD2; UNITY_VERTEX_INPUT_INSTANCE_ID };
   struct Frag { float4 pos:SV_POSITION; float4 c:COLOR; float3 p:TEXCOORD0; float3 n:TEXCOORD1; float4 u:TEXCOORD2; float3 t:TEXCOORD3; float3 env:TEXCOORD4; float4 chart:TEXCOORD5; UNITY_VERTEX_OUTPUT_STEREO };
   float3 dye(float3 c,float select){
     float3 m=c;
     float l=dot(c,float3(.26,.56,.18));
     if(select<.5)return c;
     if(select<1.5)m=float3(c.r*.66,c.g*.86+c.b*.38,c.b*.93);
     else if(select<2.5)m=float3(c.r*.75+c.b*.39,c.g*.78,c.b*.99);
     else if(select<3.5)m=float3(c.r*.48+c.b*.78,c.g*.59+c.r*.42,c.b*.54);
     else if(select<4.5)m=float3(c.r*.78,c.g*.56+c.b*.51,c.b*.69);
     else if(select<5.5)m=float3(c.b*.6+c.r*.78,c.g*.69+c.b*.19,c.b*.61);
     else m=float3(c.b*.76+c.r*.36,c.g*.88+c.b*.2,c.b*.36+c.r*.21);
     return lerp(c,m,saturate((c.b-c.r)*18));
   }
   Frag vert(Attr v){
    Frag o;
    UNITY_SETUP_INSTANCE_ID(v);
    UNITY_INITIALIZE_OUTPUT(Frag,o);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    o.pos=UnityObjectToClipPos(v.vertex);o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    o.n=UnityObjectToWorldNormal(v.normal);
    o.t=mul((float3x3)unity_ObjectToWorld,cross(v.normal,v.tangent.xyz)*v.tangent.w);
    o.chart=v.chart;
    o.u=float4(v.uv,v.mask.x,floor(v.mask.y*32+.5));
    float3 base=GammaToLinearSpace(v.color.rgb);
    if(o.u.w>=12||o.u.w==3)base=dye(base,_Style);
    o.c=float4(base,1);
    float3 n=normalize(o.n);
    float3 probe=max(0,ShadeSH9(float4(n*.64 + float3(0,.24,0),1)));
    o.env=saturate(probe*.78+_LightColor0.rgb*(.21+.2*saturate(dot(n,_WorldSpaceLightPos0.xyz))));
    return o;
   }
   float3 blush(float3 base,float2 uv){
    float2 p=float2((uv.x-.5)*850,uv.y*960);
    float2 d=(float2(abs(p.x),p.y)-float2(88,541))/float2(33,18);
    float oval=exp2(-1.27*dot(d,d));
    float2 b=(p-float2(0,538))/float2(113,19);
    float band=exp2(-dot(b,b)*1.64);
    float deep=pow(saturate((_Warm-.37)*1.6),2);
    float f=min(.78,oval*(.128+.486*_Warm)+deep*band*.52);
    float q=(p.x+.413*(p.y-538))*.837;
    float st=smoothstep(.65,.98,cos(q))*band*band*deep*saturate(1-fwidth(q)*.35);
    return lerp(lerp(base,float3(1,.229,.195),f),float3(.94,.144,.128),st*.53);
   }
   float4 frag(Frag i):SV_Target{
    UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
    float3 n=normalize(i.n);
    float3 V=normalize(_WorldSpaceCameraPos.xyz-i.p);
    if(unity_OrthoParams.w>.5)V=normalize(UNITY_MATRIX_V[2].xyz);
    float3 L=normalize(float3(-.48,.79,.37)+.21*_WorldSpaceLightPos0.xyz);
    float3 H=normalize(V+L);
    float key=dot(n,L),k=smoothstep(-.39,.67,key);
    float edge=1-saturate(abs(dot(n,V)));
    float rim=pow(edge,3.45)*(.17+.83*smoothstep(-.4,.6,dot(n,float3(-.65,.61,-.45))));
    float h=saturate(dot(n,H)),s=floor(i.u.w+.5);
    float3 base=i.c.rgb*_Color.rgb;
    float3 col=base*lerp(float3(.79,.82,.94),float3(1.095,1.064,1.055),k)+float3(.1,.13,.23)*rim;
    if(s<=2){
     if(s==2)base=blush(base,i.u.xy);
     col=base*lerp(float3(.941,.877,.904),float3(1.01,1.017,1.033),smoothstep(-.72,.42,key));
     col+=float3(1,.72,.60)*(.012*pow(h,14)+.061*rim);
    }else if(s==3){
     col=base*(.97+.04*k)+float3(.025,.046,.091)*pow(h,23)*(.43+.78*_Sparkle)+float3(.067,.147,.23)*rim*(.42+_Sparkle);
    }else if(s==4)col=base*(1.02+.18*_Sparkle)+float3(.052,.083,.11)*smoothstep(.62,.99,h);
    else if(s==5||s==11)col=base*(.975+.05*k)+float3(.012,.006,.012)*pow(h,18);
    else if(s<=8)col=base*(.968+.061*k)+float3(.076,.027,.043)*pow(h,24);
    else if(s==9||s==10)col=base*(.98+.09*k)+float3(.37,.42,.56)*pow(h,32)+float3(.15,.21,.31)*rim;
    else if(s==12||s==23){
     float streak=dot(normalize(i.t+.00001),H);
     float a=(i.u.x+sin(i.u.y*11)*.019)*88;
     float vis=1-smoothstep(.29,2.45,fwidth(a));
     float grain=sin(a)+.45*sin(a*2.7+.41)+.17*sin(a*7.27+.75);
     float band=streak+.039*grain*vis;
     float lobe=pow(saturate(1-band*band),31)*smoothstep(.18,.736,h);
     float soft=pow(saturate(1-streak*streak),8)*smoothstep(.12,.85,h);
     float3 hair=base*lerp(float3(.735,.745,.88),float3(1.081,1.067,1.113),smoothstep(-.18,.39,key));
     hair*=1+.021*grain*vis;
     hair+=float3(.161,.259,.54)*rim*(.52+.38*saturate(key));
     hair+=float3(.071,.094,.17)*(.4*lobe+.216*soft);
     col=lerp(col,hair,.887);
    }else if(s==13||s==14||s==15){
     float2 p=i.u.xy*(s==14?53:44),w=6.283185*p;float2 bw=fwidth(p);
     float stitch=(sin(w.x+1.37*sin(w.y))*.46+sin(w.y)*.37+.29*cos(.64*(w.x-w.y)))*(1-smoothstep(.21,.56,max(bw.x,bw.y)));
     float3 shade=s==14?float3(.87,.855,.91):float3(.743,.746,.84);
     col=base*lerp(shade,float3(1.08,1.06,1.09),k)*(1+stitch*(s==14?.054:.093));
     col+=float3(.02,.023,.048)*pow(h,12)+float3(.051,.061,.116)*rim;
     if(s==15)col+=float3(.088,.104,.134)*pow(h,17);
    }else if(s==17||(s==18&&base.r>.489&&base.b<base.r*.529)){
     col=base*lerp(float3(.731,.629,.618),float3(1.23,1.17,1.081),k);
     col+=float3(.611,.466,.281)*pow(h,41)+float3(.23,.129,.061)*rim;
     col+=float3(.203,.149,.113)*pow(saturate(dot(n,float3(.712,.153,.687))),27);
    }else if(s==16||s==19)col+=float3(.41,.75,.98)*pow(h,52)+float3(.12,.15,.21)*rim;
    else if(s==22)col=base*(.69+.31*smoothstep(.32,.92,h))+float3(.092,.135,.218)*pow(h,17);
    float panel=floor(i.chart.w+.5);
    if(panel==37||panel==40){
     float a=atan2(i.chart.x,i.chart.y);
     float2 coord=float2(.5+a*(panel==37?1.9098593:3.8197186),(panel==37?(i.chart.z-798):(i.chart.z-840+64))*.0078125);
     float2 dx=ddx(coord),dy=ddy(coord);dx.x=frac(dx.x+.5)-.5;dy.x=frac(dy.x+.5)-.5;
     float4 stitch=tex2Dgrad(_Brocade,coord,dx,dy);
     stitch*=panel==37?smoothstep(799,806,i.chart.z):smoothstep(842,855,i.chart.z);
     float3 thread=(panel==37?float3(.862,.521,.247):float3(.798,.559,.329))*(.89+.13*k+.16*stitch.w);
     thread+=float3(.37,.24,.16)*pow(h,33)*stitch.w;
     col=lerp(col,panel==37?float3(.425,.169,.115):float3(.681,.485,.666),stitch.b);
     col=lerp(col,float3(1,.97,.97),stitch.g);
     col=lerp(col,thread,stitch.r);
    }
    if(s>=12&&s<=19&&i.u.z>.063)col=lerp(col,float3(.019,.016,.064),smoothstep(.61,.972,edge)*(s==14?.24:.55));
    col*=lerp(float3(.888,.885,.908),float3(1.151,1.133,1.119),i.env);
    col*=lerp(1,float3(1.1,.857,.78),_Evening)*lerp(1,float3(.64,.71,.91),_Night);
    col+=_Lift*float3(.31,.83,1.2)*smoothstep(.4,.93,edge);
    return float4(col,1);
   }
   ENDCG
  }
 }
 Fallback "Unlit/Color"
}
