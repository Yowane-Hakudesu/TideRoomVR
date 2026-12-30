Shader "Tide/Starlight"{
 Properties {
   _Color("Tint",Color)=(1,1,1,1)
   _Mode("Disc, star, rain, ink, beam",Float)=0
 }
 SubShader {
  Tags {"Queue"="Transparent" "RenderType"="Transparent" "IgnoreProjector"="True" }
  Pass {
   Blend SrcAlpha OneMinusSrcAlpha
   ZWrite Off Cull Off
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma multi_compile_instancing
   #include "UnityCG.cginc"
   float4 _Color;float _Mode;
   struct A{float4 p:POSITION;float2 uv:TEXCOORD0;half4 c:COLOR;UNITY_VERTEX_INPUT_INSTANCE_ID};
   struct F{float4 p:SV_POSITION;float2 uv:TEXCOORD0;half4 c:COLOR;UNITY_VERTEX_OUTPUT_STEREO};
   F vert(A v){
     F o;UNITY_SETUP_INSTANCE_ID(v);UNITY_INITIALIZE_OUTPUT(F,o);UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
     o.p=UnityObjectToClipPos(v.p);o.uv=v.uv;o.c=v.c;return o;
   }
   half4 frag(F i):SV_Target{
     float2 q=2*i.uv-1;float r=length(q);
     float a=1-smoothstep(.09,.99,r);
     if(_Mode<.5)a*=a;
     else if(_Mode<1.5)a=saturate((.754-length(pow(abs(q),.63)))*12)+.286*a;
     else if(_Mode<2.5)a=1-smoothstep(.25,1.0,r);
     else if(_Mode<3.5)a=1;
     else if(_Mode<4.5)a=pow(saturate(1-abs(q.x)),1.9)*pow(1-i.uv.y,1.3);
     else a=a*.21+.693*(1-smoothstep(.028,.121,abs(r-.863)))+.8*(1-smoothstep(.017,.139,length(q-float2(-.35,.44))));
     half4 c=i.c*_Color;c.a*=saturate(a);return c;
   }
   ENDCG
  }
 }
}
