Shader "Tide/Trade winds" {
 Properties {
  _Evening ("Golden hour",Range(0,1))=0
  _Night ("Moon",Range(0,1))=0
  _Rain ("Rain",Range(0,1))=0
 }
 SubShader{
  Tags {"Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox"}
  Cull Off ZWrite Off
  Pass {
   CGPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #pragma target 3.0
   #pragma multi_compile_instancing
   #include "UnityCG.cginc"
   float _Evening,_Night,_Rain;
   struct A {float4 vertex:POSITION; UNITY_VERTEX_INPUT_INSTANCE_ID};
   struct F {float4 pos:SV_POSITION;float3 ray:TEXCOORD0;UNITY_VERTEX_OUTPUT_STEREO};
   F vert(A i){F o;UNITY_SETUP_INSTANCE_ID(i);UNITY_INITIALIZE_OUTPUT(F,o);UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
    o.pos=UnityObjectToClipPos(i.vertex);o.ray=i.vertex.xyz;return o;}
   float3 tone(float3 c,float3 d,float3 n){return lerp(lerp(c,d,_Evening),n,_Night);}
   float hash(float2 q){float3 a=frac(q.xyx*float3(.1031,.103,.0973));a+=dot(a,a.yzx+33.33);return frac((a.x+a.y)*a.z);}
   float stars(float2 q,float t){
     float2 cell=floor(q);float h=hash(cell);
     float2 p=frac(q)-.26-.47*float2(hash(cell+2),hash(cell+7));
     float size=lerp(.012,.055,h*h);float d=length(p);
     float aa=clamp(fwidth(d),.005,.18);
     float light=1-smoothstep(max(0,size-aa),size+aa,d);
     float flare=pow(saturate(1-4.9*abs(p.x)-17*abs(p.y)),2)+pow(saturate(1-17*abs(p.x)-4.9*abs(p.y)),2);
     return step(.817,h)*(.62+.38*sin(t*(.34+h)+h*126.3))*(.88*light+step(.974,h)*flare*.62);
   }
   float4 frag(F i):SV_Target{
    float3 d=normalize(i.ray);float y=max(d.y,0);
    float3 haze=tone(float3(.698,.866,.981),float3(1.151,.598,.322),float3(.092,.157,.312));
    float3 top=tone(float3(.071,.334,.691),float3(.168,.154,.388),float3(.007,.014,.066));
    float3 mid=tone(float3(.222,.611,.917),float3(.926,.289,.243),float3(.038,.066,.198));
    float3 col=lerp(haze,mid,smoothstep(-.038,.266,y));
    col=lerp(col,top,smoothstep(.115,.747,y));
    float3 key=normalize(lerp(float3(-.39,.366,1),float3(-.245,.124,1),_Evening));
    float3 moon=normalize(float3(.319,.262,1));
    float s=length(d-key),m=length(d-moon);
    float3 solar=lerp(float3(1,.92,.722),float3(1,.53,.144),_Evening);
    col+=(1-_Night)*solar*(.53*exp(-5.6*s)+1.23*exp(-18*s));
    col=lerp(col,lerp(float3(2,1.8,1.5),float3(1.8,1.06,.526),_Evening),(1-_Night)*(1-smoothstep(.066,.068,s)));
    float2 at=d.xz/(.35+y);
    if(_Night>.014){
     float st=stars(at*37,_Time.y)+.558*stars(at*62+41,_Time.y*.516);
     col+=st*float3(1,.929,.855)*_Night*smoothstep(.04,.19,d.y);
     col+=float3(.213,.347,.694)*_Night*(.47*exp(-6*m)+.96*exp(-17*m));
     float2 soot=d.xy-moon.xy;
     float spot=1-.086*smoothstep(.41,.68,hash(floor(soot*85)));
     col=lerp(col,float3(1.08,1.046,.858)*spot,_Night*(1-smoothstep(.052,.054,m)));
    }
    float3 storm=lerp(haze*.78,top*.64,smoothstep(-.06,.6,d.y))*float3(.88,.958,1.06);
    col=lerp(col,lerp(storm,dot(storm,float3(.23,.62,.15)),.46),_Rain*.91);
    return float4(col,1);
   }
   ENDCG
  }
 }
}
