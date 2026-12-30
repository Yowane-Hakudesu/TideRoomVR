Shader "Tide/Enamel"{
 Properties {
    _Color("Pigment",Color)=(1,1,1,1)
    _Evening("Sunset",Range(0,1))=0
    _Night("Night",Range(0,1))=0
    _Gold("Brass",Float)=0
    _Wood("Wood",Float)=0
 }
 SubShader {
    Tags { "Queue"="Geometry" "RenderType"="Opaque" }
    Pass {
    Cull Off
    CGPROGRAM
    #pragma vertex vert
    #pragma fragment frag
    #pragma multi_compile_instancing
    #include "UnityCG.cginc"
    float4 _Color;float _Night,_Evening,_Gold,_Wood;
    struct a2v {float4 vertex:POSITION;float3 normal:NORMAL;float4 color:COLOR;UNITY_VERTEX_INPUT_INSTANCE_ID};
    struct v2f {float4 pos:SV_POSITION;float3 normal:TEXCOORD0;float3 world:TEXCOORD1;float4 color:COLOR;UNITY_VERTEX_OUTPUT_STEREO};
    v2f vert(a2v v){
      v2f o;UNITY_SETUP_INSTANCE_ID(v);UNITY_INITIALIZE_OUTPUT(v2f,o);UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
      o.pos=UnityObjectToClipPos(v.vertex);
      o.normal=UnityObjectToWorldNormal(v.normal);o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
      o.color=v.color;return o;
    }
    half4 frag(v2f i,half f:VFACE):SV_Target{
      float3 n=normalize(i.normal)*(f<0?-1:1);
      float3 p=i.world;float3 v=normalize(_WorldSpaceCameraPos-p);
      half3 col=GammaToLinearSpace(i.color.rgb)*_Color.rgb;
      float heat=_Evening;
      float gold=saturate(_Gold+step(.91,i.color.a)*step(i.color.a,.97));
      float wood=saturate(_Wood+step(.79,i.color.a)*step(i.color.a,.86));
      float grain=p.y*178+2*sin((p.x+p.z)*9.6+sin(p.y*41));
      float g=.96+.028*sin(grain)+.023*sin(grain*3.8);
      float3 sky=lerp(float3(1,.962,.897),float3(1,.73,.54),heat);
      sky=lerp(sky,float3(.64,.683,.826),_Night);
      float3 l=normalize(float3(-.43,.818,.34));
      float light=.792+.222*dot(n,l)+.125*saturate(n.z+.6);
      float shine=saturate(dot(n,normalize(v+float3(-.146,.286,.31))));
      half3 result=col*sky*light*lerp(1,g,wood)+gold*(.21*pow(shine,18)+.31*pow(shine,108))*float3(1,.759,.31);
      result+=pow(1-saturate(dot(n,v)),5)*(.019+gold*.072);
      return half4(result,1);
    }
    ENDCG
    }
 }
}
