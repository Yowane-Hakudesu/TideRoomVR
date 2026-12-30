Shader "Tide/Saltwood" {
 Properties {
  _Color("Pigment",Color)=(1,1,1,1)
  _Fibre("Maple, twill and paper",2D)="gray"{}
  _Wave("Spray",2D)="gray"{}
  _Beam("Deck shadows",2D)="gray"{}
  _Kind("Material family",Float)=0
  _Evening("Sunset",Range(0,1))=0
  _Night("Midnight",Range(0,1))=0
  _Rain("Rain",Range(0,1))=0
  _Lamp("Lamps",Range(0,1))=.8
  _Tint("Selection",Range(0,1))=0
 }
 SubShader {
  Tags {"RenderType"="Opaque" "Queue"="Geometry" "DisableBatching"="True"}
  Pass {
   Cull Off ZWrite On
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_instancing
   #include "UnityCG.cginc"
   sampler2D _Fibre,_Wave,_Beam;
   float _Kind,_Evening,_Night,_Rain,_Lamp,_Tint;
   float4 _Color;
   struct Vertex{float4 vertex:POSITION;float3 normal:NORMAL;float4 color:COLOR;float2 uv:TEXCOORD0;float2 light:TEXCOORD1;UNITY_VERTEX_INPUT_INSTANCE_ID};
   struct V{float4 pos:SV_POSITION;float4 base:COLOR;float4 u:TEXCOORD0;float3 p:TEXCOORD1;float3 n:TEXCOORD2;float kind:TEXCOORD3;UNITY_VERTEX_OUTPUT_STEREO};
   V vert(Vertex v){
    V o;UNITY_SETUP_INSTANCE_ID(v);UNITY_INITIALIZE_OUTPUT(V,o);UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    float3 p=mul(unity_ObjectToWorld,v.vertex).xyz;
    float a=floor(v.color.a*7.96875);
    float t=_Time.y;
    if(_Kind==5&&a==4){
     float d=sin(t*6.129+v.uv.y+.375*v.uv.x);
     v.vertex.y+=smoothstep(-.75,.44,cos(t*.925+v.uv.y*.794))*d*v.uv.x*v.uv.x*.369;
    }else if(_Kind==6&&v.vertex.x<-.8)v.vertex.y+=.245*sin(t*4+v.vertex.x)*(-v.vertex.x-.8);
    else if(_Kind==7)v.vertex.z+=.092*sin(t*6+v.vertex.x*18)*max(.0,-v.vertex.x)*4;
    else if(_Kind>=2&&a==2){
     float breeze=(.027+.035*_Rain)*sin(1.51*t+.879*p.x+.575*p.z)*smoothstep(.1,2,p.y);
     v.vertex.x+=breeze;v.vertex.z+=.49*breeze;
    }
    o.pos=UnityObjectToClipPos(v.vertex);o.p=mul(unity_ObjectToWorld,v.vertex).xyz;
    o.n=UnityObjectToWorldNormal(v.normal);
    o.base=float4(GammaToLinearSpace(v.color.rgb),v.color.a);
    o.kind=a;o.u=float4(v.uv,v.light);return o;
   }
   float3 tones(float3 day,float3 late,float3 nocturne){return lerp(lerp(day,late,_Evening),nocturne,_Night);}
   float4 frag(V i):SV_Target{
    UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
    float mode=round(i.kind);
    float3 c=i.base.rgb*_Color.rgb;float3 p=i.p,n=normalize(i.n);
    float3 delta=_WorldSpaceCameraPos-p;
    float dist=length(delta);float3 v=delta/max(.01,dist);
    float edge=pow(saturate(1-abs(dot(n,v))),3);
    float3 light=tones(float3(.58,.556,.547),float3(.57,.406,.387),float3(.147,.184,.287));
    light*=1-_Rain*float3(.24,.15,.064);
    float3 sun=tones(float3(.774,.831,.935),float3(1.106,.567,.371),float3(.093,.165,.337))*(1-_Rain*.5);
    float3 fire=float3(1.137,.713,.359)*(1+.426*_Night)*_Lamp;
    if(_Kind<2||_Kind==7){
     if(mode==1)c*=.845+.295*tex2D(_Fibre,i.u.xy*float2(.64,1.19)).r;
     if(mode==2)c*=.89+.213*tex2D(_Fibre,i.u.xy*2.83).g;
     if(mode==4)c*=.941+.104*tex2D(_Fibre,i.u.xy*.24).b;
     float3 ambient=light+sun*i.u.z*1.5+fire*i.u.w*1.8;
     if(_Kind!=0)ambient=(.81+.28*max(-.5,dot(n,float3(-.3,.86,-.45))))*(light+sun*.36+fire*.26);
     if(mode==3)ambient=lerp(ambient*.58,float3(1.69,1.47,1.15),_Lamp);
     if(mode>=5||_Kind==7)ambient+=float3(.17,.33,.47);
     c*=ambient;
     if(_Kind==7)c+=edge*float3(.18,.36,.45);
    }else{
     float3 L=normalize(lerp(float3(-.492,.665,.668),float3(.235,.17,1),_Evening));
     float key=dot(n,L);
     float sol=saturate(dot(-v,L));
     float3 fog=tones(float3(.676,.842,.93),float3(1,.526,.298),float3(.129,.19,.374));
     fog=lerp(fog,tones(float3(.454,.594,.704),float3(.58,.439,.449),float3(.104,.152,.243)),_Rain);
     if(_Kind==4){
       float h=saturate(.56+key*.27+n.y*.36);
       float3 low=tones(float3(.539,.684,.822),float3(.625,.302,.319),float3(.055,.079,.194));
       float3 high=tones(float3(1.08,1.04,1.01),float3(1.32,.836,.495),float3(.302,.43,.669));
       c=lerp(low,high,.43*h+.57*smoothstep(.27,.77,h));
       c=lerp(c,fog*.71,_Rain*.83)+edge*pow(sol,9)*.143;
     }else{
       float3 grade=tones(float3(1.05,1.02,1),float3(1.27,.746,.577),float3(.194,.244,.468));
       grade*=lerp(1,float3(.66,.77,.91),_Rain);
       float3 shade=lerp(float3(.627,.711,.857),float3(1.14,1.084,1.029),.66*smoothstep(-.18,.32,key)+.34*saturate(.46+.56*n.y));
       if(mode==1)c*=.847+.285*tex2D(_Fibre,i.u.xy*float2(.569,1.754)).r;
       if(mode==2){
        float3 leaf=tex2D(_Wave,p.xz*float2(.517,.41)+p.y*.95).rgb;
        c*=float3(1.077,1.092,1.025)*(.9+.187*leaf.r)+smoothstep(.62,.79,leaf.g)*float3(.21,.19,.01);
       }
       float3 base=c;
       c*=grade*shade*(.73+.44*i.u.z);
       if(_Kind==3){
        c+=base*fire*(.17+i.u.w*1.1);
        if(abs(p.y)<.031){
          float2 window=tex2D(_Beam,(float2(p.x,-p.z)+float2(6.5,9.02))/float2(13,3.66)).rg;
          float sunlit=lerp(window.r,window.g,_Evening);
          c*=lerp(float3(.557,.644,.77),1,lerp(sunlit,1,max(_Rain,_Night)));
        }
       }
       if(mode==3)c=lerp(c,base*float3(2.6,1.79,1.05),.48+.5*max(_Night,_Evening));
       if(_Kind==6)c+=float3(.036,.087,.119)*(edge+.26);
       float haze=smoothstep(7,84,dist)*.49+.22*smoothstep(7,35,dist)+_Rain*.244*smoothstep(8,36,dist);
       c=lerp(c,fog,saturate(haze));c+=sol*sol*sol*sol*edge*float3(.064,.061,.026);
     }
     c=lerp(c,fog,smoothstep(77,137,dist));
    }
    c+=_Tint*(.032+edge)*float3(.24,.86,1);
    return float4(c,1);
   }
   ENDCG
  }
 }
}
