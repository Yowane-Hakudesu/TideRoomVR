using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
[UdonBehaviourSyncMode(BehaviourSyncMode.None)]
public class TideWater:UdonSharpBehaviour {
    public TideHouse home;
    public Material[] palette;
    public Material sea;
    public Transform bell,sails,sailboat,boat,gulls,visitor,clouds,beam,lightDot;
    public Transform[] fish;
    public ParticleSystem shower,plume,fizz,feed,bubbles,motes;
    public Light sun;
    public AudioSource waves,rain;
    public Color[] sunColors;
    private float lastBell=-100;
    private float lastMeal=-100;
    private bool raining;
    private float t,dusk,night,wet,lamps=1;
    private float updateAt;
    private float fishAt;
    private bool emerged;
    public void Start(){
        if(!waves.isPlaying)waves.Play();
        if(!rain.isPlaying)rain.Play();
        rain.volume=0;
        Climate(1);
    }
    public void Ring(){lastBell=t;}
    public void Feed(){lastMeal=t;feed.Play();}
    public void Bubbles(){bubbles.Play();}
    private float Ease(float x){
        x=Mathf.Clamp01(x);return x*x*(3-2*x);
    }
    private void Climate(float f){
        float h=home.hour;
        float day=1-Ease((Mathf.Abs(h-12.25f)-4.7f)/2.2f);
        float target=Ease((Mathf.Abs(h-12.2f)-5.88f)/2.05f);
        float sunset=(1-day)*(1-target);
        if(home.daylight==2)sunset=1;
        dusk=Mathf.Lerp(dusk,sunset,f);night=Mathf.Lerp(night,target,f);
        wet=Mathf.Lerp(wet,home.drizzle?1:0,f);
        lamps=Mathf.Lerp(lamps,home.lamps?.72f+.28f*Mathf.Max(wet,Mathf.Max(dusk,night)):.02f,f);
        for(int i=0;i<palette.Length;i++){
            Material m=palette[i];if(!Utilities.IsValid(m))continue;
            m.SetFloat("_Evening",dusk);m.SetFloat("_Night",night);
            if(m.HasProperty("_Rain"))m.SetFloat("_Rain",wet);
            if(m.HasProperty("_Lamp"))m.SetFloat("_Lamp",lamps);
        }
        sun.color=Color.Lerp(Color.Lerp(sunColors[0],sunColors[1],dusk),sunColors[2],night);
        sun.intensity=.714f-.38f*night-.124f*wet;
        sun.transform.rotation=Quaternion.Euler(Mathf.Lerp(49,21,dusk),151,0);
        bool show=night+dusk*.61f+wet*.44f>.28f;
        if(beam.gameObject.activeSelf!=show)beam.gameObject.SetActive(show);
        if(lightDot.gameObject.activeSelf!=show)lightDot.gameObject.SetActive(show);
        if(home.drizzle!=raining){
            raining=home.drizzle;
            if(raining){shower.Play();motes.Stop();}else{shower.Stop();motes.Play();}
        }
        var listener=Networking.LocalPlayer;
        bool outside=false;
        if(Utilities.IsValid(listener))outside=listener.GetPosition().z>5.5f;
        waves.volume=Mathf.Lerp(waves.volume,outside?.39f:.098f,.28f);
        rain.volume=wet*(outside?.34f:.206f);
    }
    private float Wave(float x,float z){
        return (1+.38f*wet)*(.044f*Mathf.Sin(t*1.45f-z*.922f+x*.37f)+.022f*Mathf.Sin(-z*1.334f-x*.57f-t*1.919f)+.025f*Mathf.Cos(.873f*t+x*.616f+z*.291f));
    }
    private void Sail(Transform obj,float x,float z,float a,float draft){
        float dx=.677f*Mathf.Cos(a);float dz=-.677f*Mathf.Sin(a);
        float fore=Wave(x+dx,z+dz);float back=Wave(x-dx,z-dz);
        obj.position=new Vector3(x,-1.016f+.37f*Wave(x,z)+.315f*(fore+back)+draft,z);
        obj.rotation=Quaternion.Euler(2.8f*Mathf.Sin(t*1.72f),a*57.29578f,Mathf.Atan((fore-back)/1.354f)*57.29578f);
    }
    public void Update(){
        t=Time.time;
        if(updateAt<t){updateAt=t+.103f;Climate(.16f);}
        float tm=t*.061f-.382f;
        float x=8.2f*Mathf.Sin(tm),z=14.541f-1.887f*Mathf.Cos(tm);
        float bearing=Mathf.Atan2(-1.887f*Mathf.Sin(tm),8.2f*Mathf.Cos(tm));
        Sail(sailboat,x,z,bearing,.007f);
        sea.SetVector("_Wake",new Vector4(x,-z,Mathf.Cos(bearing),Mathf.Sin(bearing)));
        Sail(boat,3.872f+.19f*Mathf.Sin(.418f*t),18.753f-.164f*Mathf.Cos(.31f*t),-1.232f-.135f*Mathf.Cos(.47f*t),-.024f);
        float age=t-lastBell;
        bell.localRotation=Quaternion.Euler(-28.2f*Mathf.Exp(-1.573f*age)*Mathf.Sin(14.1f*age)-1.08f*Mathf.Sin(t*2.132f),0,0);
        sails.localRotation=Quaternion.Euler(0,-18,-36.1f-t*(21.1f+5*wet));
        clouds.localRotation=Quaternion.Euler(0,-2.69f*Mathf.Sin(t*.017f)-t*.12f,0);
        float a=t*.148f+.72f;
        gulls.localPosition=new Vector3(16.738f*Mathf.Sin(a),4.444f+.539f*Mathf.Sin(.792f*t)+.716f*Mathf.Cos(t*.376f),21.216f-6.972f*Mathf.Cos(a));
        gulls.localRotation=Quaternion.Euler(-11.05f*Mathf.Cos(a),-57.3f*Mathf.Atan2(6.972f*Mathf.Sin(a),16.738f*Mathf.Cos(a)),7.33f*Mathf.Cos(t*.729f));
        float u=Mathf.Min(1,Mathf.Repeat(t+1.87f,31.21f)/6.74f);
        float y=-3.584f+2.784f*Mathf.Sin(Mathf.PI*u);float wx=-7.264f+8.09f*u;
        visitor.localPosition=new Vector3(wx,y,19.994f-2.115f*u);
        visitor.localRotation=Quaternion.Euler(16.39f*Mathf.Sin(Mathf.PI*u),11.86f,33.92f*Mathf.Cos(Mathf.PI*u));
        bool visible=y>-1.97f;
        if(visible!=emerged){visitor.gameObject.SetActive(visible);emerged=visible;}
        sea.SetVector("_Visitor",new Vector4(wx,y,-visitor.position.z,0));
        if(u>.437f&&u<.49f&&!plume.isPlaying){
            plume.transform.position=visitor.position+new Vector3(.328f,.832f,0);plume.Play();
        }
        beam.localRotation=Quaternion.Euler(4.6f,t*19,0);
        if(t<fishAt)return;
        fishAt=t+1f/36f;
        float gather=Ease((t-lastMeal)*.54f)*(1-Ease((t-lastMeal-7)*.34f));
        for(int j=0;j<fish.Length;j++){
            float phase=t*(.381f+.049f*(j%5))+j*1.976f;
            float p=-2.93f+(1.19f+.117f*(j%3))*Mathf.Sin(phase);
            float b=1.405f+.334f*Mathf.Sin(phase*1.53f+j)+.137f*Mathf.Cos(phase*.93f);
            p=Mathf.Lerp(p,-2.83f+.56f*Mathf.Sin(phase*2+j),gather);
            b=Mathf.Lerp(b,1.83f+.111f*Mathf.Cos(phase*2.36f+j),gather);
            fish[j].localPosition=new Vector3(-6.543f+.276f*Mathf.Cos(phase),b,p);
            float heading=Mathf.Atan2(-Mathf.Cos(phase),-.184f*Mathf.Sin(phase))*57.29578f;
            fish[j].localRotation=Quaternion.Euler(0,heading,5.4f*Mathf.Sin(phase*2.21f));
        }
    }
}
