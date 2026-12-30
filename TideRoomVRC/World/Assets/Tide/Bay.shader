Shader "Tide/Glass Bay" {
 Properties {
  _Wave("Spindrift",2D)="gray"{}
  _Coast("Shoals",2D)="white"{}
  _Evening("Golden hour",Range(0,1))=0
  _Night("Midnight",Range(0,1))=0
  _Rain("Rain",Range(0,1))=0
  _Wake("Keel & heading",Vector)=(-3.1,-12.9,1,0)
  _Visitor("Breach",Vector)=(-5,-3,-19,0)
 }
 SubShader{
  Tags{"RenderType"="Opaque" "Queue"="Geometry+12"}
  Pass{
   Cull Off ZWrite On
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma target 3.0
   #pragma multi_compile_instancing
   #include "UnityCG.cginc"
   sampler2D _Wave,_Coast;
   float _Evening,_Night,_Rain;
   float4 _Wake,_Visitor;
   struct A {float4 vertex:POSITION;UNITY_VERTEX_INPUT_INSTANCE_ID};
   struct F {float4 pos:SV_POSITION;float3 p:TEXCOORD0;UNITY_VERTEX_OUTPUT_STEREO};
   F vert(A v){
    F o;UNITY_SETUP_INSTANCE_ID(v);UNITY_INITIALIZE_OUTPUT(F,o);UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float2 x=o.p.xz*float2(1,-1);float t=_Time.y;
    o.p.y+=(1+_Rain*.38)*(.044*sin(t*1.45+x.y*.922+x.x*.37)+.022*sin(x.y*1.334-x.x*.57-t*1.919)+.025*cos(.873*t+x.x*.616-x.y*.291));
    o.pos=UnityWorldToClipPos(o.p);return o;
   }
   float3 timeof(float3 day,float3 sun,float3 moon){return lerp(lerp(day,sun,_Evening),moon,_Night);}
   float hash(float2 p){return frac(sin(dot(p,float2(14.67,27.81)))*18291.829);}
   float4 frag(F i):SV_Target{
    UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
    float2 x=i.p.xz*float2(1,-1);
    float3 eye=_WorldSpaceCameraPos.xyz;
    float3 ray=normalize(i.p-eye);
    float dist=length(i.p-eye);float t=_Time.y;
    float3 a=tex2D(_Wave,x*float2(.081,.238)+float2(.0057,.031)*t).rgb;
    float3 b=tex2D(_Wave,x*float2(.123,.42)+float2(.0094,-.054)*t+.096*a.r).rgb;
    float3 c=tex2D(_Wave,x*float2(.039,.089)+float2(-.0053,.0074)*t).rgb;
    float noise=.512*a.r+.25*b.r+.238*c.r;
    float ripple=.488*a.g+.346*b.g+.166*c.g;
    float depth=tex2D(_Coast,x/90+.5).r*8-1;
    float shelf=1-smoothstep(.168,4.39,depth+noise*1.52-.9);
    float shallow=saturate(.119+shelf*.792+.439*(1-smoothstep(6,26,dist))+.21*c.r);
    float3 deep=timeof(float3(.026,.222,.46),float3(.082,.153,.332),float3(.012,.029,.104));
    float3 glass=timeof(float3(.107,.676,.749),float3(.258,.426,.524),float3(.021,.144,.238));
    float3 haze=timeof(float3(.685,.815,.925),float3(1.025,.514,.314),float3(.113,.156,.312));
    float3 col=lerp(deep,glass,shallow*.93);
    col+=glass*(.176*smoothstep(.462,.537,noise)+.036*sin(.83*x.x+1.51*x.y+1.58*t));
    col=lerp(col,haze,.31*smoothstep(12,64,dist)+.043);
    float tide=.5+.5*sin(t*1.19-2.7*depth+noise*6);
    float wet=depth+noise*.386+.143*cos(t*1.66+x.y*.279);
    float foam=(1-smoothstep(.51,1.75,wet))*(.56*smoothstep(.64,.916,tide)+.44*smoothstep(.392,.559,ripple));
    foam=max(foam,.73*(1-smoothstep(.21,.46,wet)));
    float2 diff=x-_Wake.xy;
    float behind=-dot(diff,_Wake.zw);
    float lineDistance=abs(abs(dot(diff,float2(-_Wake.w,_Wake.z)))-.19-.25*behind);
    foam=max(foam,(1-smoothstep(.013,.087+.099*max(0,behind),lineDistance))*smoothstep(-1,-.05,behind)*(1-smoothstep(.94,4.8,behind)));
    float splash=length(x-_Visitor.xz);
    foam=max(foam,smoothstep(-2,-1.38,_Visitor.y)*(1-smoothstep(.046,.33,abs(splash-.72-c.r*.53)))*saturate(1.99*ripple-.29));
    float2 light=normalize(timeof(float3(-.39,1,0),float3(-.245,1,0),float3(.319,1,0)).xy);
    float path=pow(saturate(dot(normalize(ray.xz+.0001),light)),63);
    float reflected=path*(.196+.686*smoothstep(.526,.673,ripple)+.851*smoothstep(.684,.749,ripple));
    float3 glow=timeof(float3(.98,.922,.74),float3(1,.557,.202),float3(.538,.748,1));
    float bits=smoothstep(.685,.752,ripple)*(.45-.33*_Rain)+.13*smoothstep(.69,.715,a.r);
    if(_Rain>.01&&dist<28){
     float2 spot=x*2.11;float h=hash(floor(spot));float age=frac(t*1.54+h);
     float r=length(frac(spot)-.5);
     bits+=_Rain*(1-smoothstep(.01,.035,abs(r-age*.39)))*(1-age)*step(.52,h)*(1-smoothstep(12,28,dist))*.81;
    }
    col=lerp(col,timeof(float3(.72,.926,.946),float3(1,.74,.571),float3(.138,.286,.431)),saturate(foam));
    col+=glow*(bits+reflected*(1-_Rain*.89));
    col=lerp(col,col*float3(.716,.793,.88)+.033,_Rain);
    col=lerp(col,haze,smoothstep(53,137,dist));
    return float4(col,1);
   }
   ENDCG
  }
 }
}
