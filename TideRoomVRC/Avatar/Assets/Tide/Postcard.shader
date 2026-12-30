Shader "Tide/Studio" {
 SubShader {
  Tags {"Queue"="Geometry-20" "RenderType"="Opaque"}
  Pass {
   Cull Off ZWrite On
   CGPROGRAM
   #pragma target 3.0
   #pragma vertex vert
   #pragma fragment frag
   #include "UnityCG.cginc"
   struct F{float4 pos:SV_POSITION;float4 uv:TEXCOORD0;};
   F vert(appdata_base v){F o;o.pos=UnityObjectToClipPos(v.vertex);o.uv=ComputeScreenPos(o.pos);return o;}
   float hash(float2 p){return frac(sin(dot(p,float2(183.43,335.17)))*4158.33);}
   float disk(float2 p,float2 origin,float2 wh,float width){
    float d=length((p-origin)/wh);
    return 1-smoothstep(1-width,1+width,d);
   }
   float twinkle(float2 p,float2 q,float r){
    float2 d=abs(p-q)/r;
    float a=sqrt(d.x*1.26)+sqrt(d.y);
    return 1-smoothstep(.94,1.05,a);
   }
   float4 frag(F i):SV_Target{
    float2 uv=i.uv.xy/i.uv.w;float2 p=(uv-.5)*float2(1.33333,1);
    float3 cream=float3(1,.961,.863),blue=float3(.245,.63,.82);
    float3 c=lerp(float3(.987,.855,.779),float3(.59,.822,.916),smoothstep(-.20,.18,p.y));
    c=lerp(c,blue,smoothstep(.05,.55,p.y));
    float2 sun=float2(-.424,.183);
    float d=length(p-sun);
    c+=float3(.46,.237,.122)*exp(-max(0,d-.087)*8);
    c=lerp(c,cream,disk(p,sun,.104,.015));
    for(int b=0;b<2;b++){
     float2 q=p*float2(1,1.1)-float2(.0,b?.073:-.03);
     for(int j=0;j<18;j++){
      float2 seed=float2(b,j);
      float2 centerUV=float2((j-8.5)*.086,.042*hash(seed+4.41)+.042*cos(j*.75+b));
      c=lerp(c,b?float3(1,.956,.904):float3(.985,.954,.886),disk(q,centerUV,float2(.061+.085*hash(seed+3.1),.015+.069*hash(seed+1.1)),.024)*(b?.26:.75));
     }
    }
    float h=-.116+.003*sin(16*p.x);
    float strand=-.281+.025*cos(p.x*8)+.014*cos(p.x*14);
    c=lerp(c,float3(.471,.682,.798),1-smoothstep(h,h+.002,p.y));
    if(p.y<h){
     float t=(h-p.y)*3;
     c=lerp(float3(.388,.655,.801),float3(.449,.861,.912),saturate(t*1.8));
     float2 cell=p*float2(9,145);
     float j=hash(floor(cell));
     float light=smoothstep(.35,.9,j)*disk(frac(cell),.5,float2(.43,.18),.17);
     c=lerp(c,cream,light*(.36+.58*exp(-abs(p.x+.424)*6)));
     c=lerp(c,float3(.966,.856,.757),1-smoothstep(strand,strand+.013,p.y));
     c=lerp(c,cream,1-smoothstep(.004,.021,abs(p.y-strand-.005)));
    }
    for(int m=0;m<25;m++){
     float2 q=(float2(hash(float2(m,1)),hash(float2(m,2)))-.5)*float2(1.36,1.0);
     float r=.011+.045*hash(float2(m,3));
     c=lerp(c,1,disk(p,q,r,.16)*.23);
     c=lerp(c,1,twinkle(p,q+float2(.01,.019),r*.66));
    }
    c=lerp(c,cream,twinkle(p,float2(.413,.211),.054));
    c=lerp(c,cream,twinkle(p,float2(.46,.166),.019));
    c=lerp(c,cream,twinkle(p,float2(-.40,-.035),.038));
    c+=.012*(hash(floor(uv*1100))-.5);
    return float4(GammaToLinearSpace(c),1);
   }
   ENDCG
  }
 }
}
