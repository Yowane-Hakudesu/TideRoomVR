using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using TMPro;

[UdonBehaviourSyncMode(BehaviourSyncMode.None)]
public class TideLook:UdonSharpBehaviour {
    public TideResident mind;
    public TideHouse home;
    public Animator animator;
    public SkinnedMeshRenderer skin,coat;
    public Transform head,wristL,wristR,root;
    public Transform armL,armR,foreL,foreR;
    public Transform[] locks;
    public Quaternion[] bases;
    public float[] softness;
    public Transform badge,shadow,quilt,stool;
    public GameObject card;
    public TextMeshPro words;
    public AudioSource calls;
    public GameObject[] props;
    public Material eyes,dress;
    public ParticleSystem retort;
    public int[] viseme;
    public int[] mouthCode;
    public int blink,lookL,lookR,up,glint,browSad,wet,cheek;
    public int actor;
    private int pose,prop=-1;
    private int clip=-1;
    private float blinkAt,letterUntil,said,ageAt,sinceVoice,brightness;
    private float hitAt=-15,shy=0;
    private float nextFace,nextJoints;
    private bool started,closing,near,ending;
    private string curve="";
    private Vector3 reaction;
    private Vector3 oldPos,oldSpeed;
    private Vector3 wave;
    private Vector2 gaze,lead;
    private Vector3 tilt;
    private Quaternion orient;
    private float[] lips=new float[6];
    private float reachWeight,reachSide;
    private Vector3 goalHand;
    private void HoldHand(float dt){
        bool ask=clip==47||clip==49||clip==52||clip==55||clip==39;
        float w=0;
        if(ask&&mind.visitor>=0){
            var v=VRCPlayerApi.GetPlayerById(mind.visitor);
            if(Utilities.IsValid(v)&&v.IsUserInVR()){
                Vector3 a=v.GetTrackingData(VRCPlayerApi.TrackingDataType.LeftHand).position;
                Vector3 b=v.GetTrackingData(VRCPlayerApi.TrackingDataType.RightHand).position;
                if(v.isLocal){a=home.hands.left;b=home.hands.right;}
                bool left=clip==52;
                Vector3 hand=left?wristL.position:wristR.position;
                Vector3 palm=(hand-a).sqrMagnitude<(hand-b).sqrMagnitude?a:b;
                float d=(hand-palm).magnitude;
                if(d<.31f*mind.size+.071f){
                    Vector3 toward=palm-hand;
                    Vector3 goal=hand+Vector3.ClampMagnitude(toward,.122f*mind.size);
                    if(reachWeight<.01f)goalHand=hand;
                    if((goalHand-hand).sqrMagnitude>.085f)goalHand=hand;
                    goalHand=Vector3.Lerp(goalHand,goal,1-Mathf.Exp(-dt*11.76f));
                    reachSide=left?1:0;
                    w=Mathf.Clamp01((.354f-d)*4.15f)*.91f;
                }
            }
        }
        reachWeight=Mathf.Lerp(reachWeight,w,1-Mathf.Exp(-dt*9.08f));
        if(reachWeight<.015f)return;
        Transform shoulder=reachSide>.5f?armL:armR;
        Transform elbow=reachSide>.5f?foreL:foreR;
        Transform handJoint=reachSide>.5f?wristL:wristR;
        Vector3 h=handJoint.position,e=elbow.position,s=shoulder.position;
        Quaternion hold=handJoint.rotation;
        Vector3 target=Vector3.Lerp(h,goalHand,reachWeight);
        Vector3 aim=(target-s).normalized;
        float l1=(e-s).magnitude,l2=(h-e).magnitude;
        if(l1<.005f||l2<.005f||aim.sqrMagnitude<.01f)return;
        float dist=Mathf.Clamp((target-s).magnitude,Mathf.Abs(l1-l2)+.002f,l1+l2-.001f);
        Vector3 outwards=transform.right*(reachSide>.5f?-1:1);
        Vector3 bend=Vector3.ProjectOnPlane(e-s+outwards*.024f-Vector3.up*.044f,aim).normalized;
        float along=(l1*l1-l2*l2+dist*dist)/(2*dist);
        Vector3 mid=s+aim*along+bend*Mathf.Sqrt(Mathf.Max(0,l1*l1-along*along));
        shoulder.rotation=Quaternion.FromToRotation(e-s,mid-s)*shoulder.rotation;
        elbow.rotation=Quaternion.FromToRotation(handJoint.position-elbow.position,s+aim*dist-elbow.position)*elbow.rotation;
        handJoint.rotation=hold;
    }
    public void Start(){
        oldPos=mind.anchor.position;orient=mind.anchor.rotation;
        blinkAt=Time.time+2.27f+(.796f*actor)%2.2f;
        card.SetActive(false);started=true;
        Perform(mind.task,mind.condition);
    }
    public void OnEnable(){
        if(started){oldPos=mind.anchor.position;orient=mind.anchor.rotation;oldSpeed=Vector3.zero;wave=Vector3.zero;clip=-1;Perform(mind.task,mind.condition);}
    }
    public void Perform(int anim,int kind){
        pose=kind;
        if(!started||!gameObject.activeInHierarchy)return;
        if(anim<0||anim>=home.actions.Length)anim=0;
        if(clip==anim&&kind!=5&&kind!=6)return;
        int last=clip;clip=anim;
        float fade=last<0?.01f:anim==1||anim==2?.177f:kind==5?.078f:.239f;
        if(animator.isActiveAndEnabled){
            if(last<0)animator.Play(home.actions[anim],0,actor*.063f);
            else animator.CrossFadeInFixedTime(home.actions[anim],fade,0,0f);
        }
        closing=anim==9||anim==8||anim==7||anim==18||anim==24||anim==23||anim==21||anim==5||anim==6||anim==39||anim==48||anim==50||anim==56||anim==57;
        int item=home.things[anim];
        for(int j=0;j<props.Length;j++)if(props[j].activeSelf!=(j==item))props[j].SetActive(j==item);
        prop=item;
        if(clip==1||clip==2)animator.speed=.92f+actor*.017f;else animator.speed=1f;
        hitAt=Time.time;
    }
    public void Quiet(){if(calls.isPlaying)calls.Stop();curve="";ending=true;}
    public void Retort(){if(Utilities.IsValid(retort))retort.Play();}
    public void Respond(int line,int voice,Vector3 force,float age){
        if(!started||!gameObject.activeInHierarchy)return;
        reaction=Vector3.ClampMagnitude(force,4.5f);
        hitAt=Time.time-age;
        if(line>=0&&line<home.thingsToSay.Length){
            words.text=home.thingsToSay[line];card.SetActive(true);
            letterUntil=Time.time+4.01f-age;said=Time.time-age;
        }else if(pose==5||pose==6||clip==1){letterUntil=0;}
        if(!home.quiet&&voice>=0&&voice<home.voices.Length&&age<.81f){
            var audio=home.voices[voice];
            if(Utilities.IsValid(audio)&&age<audio.length){
                calls.Stop();calls.clip=audio;calls.pitch=.966f+.019f*(actor%5);calls.time=Mathf.Clamp(age,0,audio.length-.033f);calls.Play();
                curve=home.envelopes[voice];sinceVoice=Time.time-age;
                ending=true;
            }
        }
    }
    private void Speak(float dt){
        if(!ending)return;
        int x=-1;
        if(curve.Length>0&&calls.isPlaying)x=Mathf.FloorToInt(calls.time*50);
        float power=0;int channel=-1;
        if(x>=0&&x<curve.Length){
            int code=(int)curve[x]-65;
            channel=code/32;
            power=.87f*(code%32)/30;
            if(channel==5)power=Mathf.Max(power,.48f);
        }
        float smooth=1-Mathf.Exp(-dt*36);
        float blend=0;
        for(int i=0;i<6;i++){
            lips[i]=Mathf.Lerp(lips[i],i==channel?power*100:0,smooth);
            blend+=lips[i];if(viseme[i]>=0)skin.SetBlendShapeWeight(viseme[i],lips[i]);
        }
        if(clip>=0&&clip<mouthCode.Length){
            int id=mouthCode[clip];
            if(id>=0&&channel>=0)skin.SetBlendShapeWeight(id,skin.GetBlendShapeWeight(id)*Mathf.Clamp01(1-blend*.017f));
        }
        if(channel<0&&blend<.65f){
            curve="";ending=false;
            for(int k=0;k<6;k++)if(viseme[k]>=0)skin.SetBlendShapeWeight(viseme[k],0);
        }
    }
    private void Item(float phase){
        if(prop<0||prop>=props.Length)return;
        Transform item=props[prop].transform;
        Vector3 left=transform.InverseTransformPoint(wristL.position);
        Vector3 right=transform.InverseTransformPoint(wristR.position);
        Vector3 p=(left+right)*.5f;
        Quaternion q=Quaternion.identity;
        if(prop==0){p+=new Vector3(.0f,.022f,.027f);q=Quaternion.Euler(-10,0,0);}
        if(prop==1){p+=new Vector3(.0f,.012f,.017f);q=Quaternion.Euler(-19,3,2);}
        if(prop==2){p+=new Vector3(0,.007f,.036f);q=Quaternion.Euler(-26,0,0);}
        if(prop==3)p+=new Vector3(0,.016f,.044f);
        if(prop==4)p+=new Vector3(.038f,0,.019f);
        if(prop==5){p+=new Vector3(0,.0f,.036f);q=Quaternion.Euler(-7,0,22+14*Mathf.Sin(phase*1.34f));}
        if(prop==6)p=left+new Vector3(.018f,-.005f,.016f);
        if(prop==7){p+=new Vector3(0,.017f,.016f);q=Quaternion.Euler(-26,0,0);}
        if(prop==8){p+=new Vector3(0,.001f,.046f);q=Quaternion.Euler(4,164,0);}
        if(prop==10){p+=new Vector3(.02f,.0f,.01f);q=Quaternion.Euler(-15,0,0);}
        if(prop==9){p=right+new Vector3(.011f,-.018f,.019f);q=Quaternion.Euler(34,-8,16);}
        item.localPosition=p;item.localRotation=q;
    }
    private void Face(float t,float dt,Vector3 eye){
        if(!closing&&blink>=0){
            if(t>blinkAt+.2f)blinkAt=t+2.7f+Mathf.Repeat(t*.491f+actor*.37f,2.66f);
            float f=t-blinkAt;
            if(f>=0&&f<.195f){
                float b=Mathf.SmoothStep(0,1,Mathf.Clamp01(f/.067f))*Mathf.SmoothStep(1,0,Mathf.Clamp01((f-.081f)/.114f));
                skin.SetBlendShapeWeight(blink,Mathf.Max(skin.GetBlendShapeWeight(blink),b*100));
            }
        }
        Vector3 aim=eye;
        if(mind.focus>=0){
            VRCPlayerApi other=VRCPlayerApi.GetPlayerById(mind.focus);
            if(Utilities.IsValid(other))aim=other.GetTrackingData(VRCPlayerApi.TrackingDataType.Head).position;
        }
        Vector3 local=transform.InverseTransformPoint(aim)-new Vector3(0,.646f,0);
        float interest=clip==48?.036f:pose==4||pose==7||clip==28||clip==34||clip==35||clip==32||clip==45?0:Mathf.Clamp01((2.9f-local.magnitude)*.871f)*Mathf.Clamp01(local.z*2+.25f);
        float yaw=Mathf.Clamp(Mathf.Atan2(local.x,Mathf.Max(.01f,local.z))*57.296f,-29f,29f);
        float pitch=-Mathf.Clamp(Mathf.Atan2(local.y,Mathf.Max(.12f,local.z))*57.296f,-12f,24.5f);
        Vector2 dir=new Vector2(pitch,yaw)*interest;
        lead=Vector2.Lerp(lead,dir,1-Mathf.Exp(-dt*5.21f));
        gaze=Vector2.Lerp(gaze,dir,1-Mathf.Exp(-dt*16.3f));
        if(!closing&&interest>.03f){
            if(lookL>=0)skin.SetBlendShapeWeight(lookL,Mathf.Clamp(-gaze.y*1.56f,0,42));
            if(lookR>=0)skin.SetBlendShapeWeight(lookR,Mathf.Clamp(gaze.y*1.56f,0,42));
            if(up>=0)skin.SetBlendShapeWeight(up,Mathf.Clamp(-gaze.x*1.15f,0,27));
        }else if(interest<=.03f&&up>=0)skin.SetBlendShapeWeight(up,0);
        Quaternion bq=transform.rotation;
        head.rotation=bq*Quaternion.Euler(lead.x*.821f,lead.y*.653f,Mathf.Sin(t*1.94f+actor)*interest*1.9f)*Quaternion.Inverse(bq)*head.rotation;
        if(mind.upset>2&&clip!=9&&clip!=11){
            if(browSad>=0)skin.SetBlendShapeWeight(browSad,44);
            if(wet>=0)skin.SetBlendShapeWeight(wet,55);
        }else{
            if(browSad>=0)skin.SetBlendShapeWeight(browSad,0);
            if(wet>=0)skin.SetBlendShapeWeight(wet,0);
        }
        float warm=clip==24||clip==8||clip==7?.743f:clip==11||clip==9?.068f:clip==4||clip==21?.45f:.18f;
        shy=Mathf.Lerp(shy,warm,dt*5.7f);
        eyes.SetFloat("_Warm",shy);eyes.SetFloat("_Sparkle",clip==20||clip==21||clip==39?.92f:.2f);
        brightness=Mathf.Lerp(brightness,(home.hands.Near(actor)&&!mind.pickup.IsHeld)?.64f:0,dt*9);
        dress.SetFloat("_Lift",brightness);
    }


    public void OnDisable(){
        if(Utilities.IsValid(quilt))quilt.gameObject.SetActive(false);
        if(Utilities.IsValid(stool))stool.gameObject.SetActive(false);
    }
    private float bedding;
    private void Settle(float t,float dt){
        float size=mind.size;
        if(pose==4||bedding>.0001f){
            float a=Mathf.Clamp01((-tilt.x-27)/56);
            bedding=Mathf.MoveTowards(bedding,pose==4?a:0,dt*3.1f);
            bool use=bedding>.01f;
            if(use!=quilt.gameObject.activeSelf)quilt.gameObject.SetActive(use);
            if(use){
                float motion=Mathf.Sin(t*2.17f+actor)*.0059f;
                quilt.localPosition=new Vector3(0,.414f*size+motion,.557f*size-.285f);
                quilt.localScale=new Vector3(Mathf.Clamp(size*1.057f,.874f,1.09f),size*1.1f,Mathf.Min(1.48f,1.288f*size))*Mathf.SmoothStep(0,1,bedding);
            }
        }
        bool climb=clip==32||clip==33||clip==35;
        float height=Mathf.Max(0,mind.anchor.position.y-.009f);
        bool needsStool=climb&&height>.046f;
        if(stool.gameObject.activeSelf!=needsStool)stool.gameObject.SetActive(needsStool);
        if(needsStool){
            float width=Mathf.Clamp(.31f+size*.68f,.78f,1.21f);
            stool.localScale=new Vector3(width,height,width);
            stool.localPosition=new Vector3(0,-height,0);
        }
    }
    private Vector3 offset;
    private Vector3 pendulum;
    private void Sway(float t,float dt,float distance){
        var a=mind.anchor;
        Vector3 now=a.position;
        Vector3 v=(now-oldPos)/dt;oldPos=now;
        float turn=Mathf.DeltaAngle(orient.eulerAngles.y,a.eulerAngles.y)/dt;orient=a.rotation;
        if(v.sqrMagnitude>81)v=Vector3.zero;
        Vector3 drag=a.InverseTransformDirection(Vector3.ClampMagnitude((v-oldSpeed)/dt,12));
        oldSpeed=Vector3.Lerp(oldSpeed,v,1-Mathf.Exp(-dt*14f));
        Vector3 wanted=new Vector3(-drag.z*.62f,Mathf.Clamp(-turn*.049f,-12,12),drag.x*.61f);
        if(pose==1)wanted+=new Vector3(-v.z*2,0,v.x*2);
        float phase=t*3.55f+1.53f*actor;
        wanted+=new Vector3(.86f*Mathf.Sin(phase),.91f*Mathf.Cos(phase*.65f),1.8f*Mathf.Sin(phase*.82f));
        if(home.hands.vr&&distance<2.4f){
            Vector3 L=home.hands.left-head.position;
            Vector3 R=home.hands.right-head.position;
            Vector3 dir=L.sqrMagnitude<R.sqrMagnitude?L:R;
            if(dir.sqrMagnitude<.242f*mind.size*mind.size){
                Vector3 world=L.sqrMagnitude<R.sqrMagnitude?home.hands.vLeft:home.hands.vRight;
                Vector3 palm=transform.InverseTransformDirection(Vector3.ClampMagnitude(world,.9f));
                wanted+=new Vector3(palm.z*12,palm.x*4,-palm.x*14);
            }
        }
        float step=Mathf.Min(dt,.037f);
        pendulum+=(wanted-wave)*step*157f;
        pendulum*=Mathf.Exp(-step*10.52f);
        wave=Vector3.ClampMagnitude(wave+pendulum*step,14f);
        if(distance>5.35f||pose==4)return;
        Quaternion q=transform.rotation;
        Quaternion delta=q*Quaternion.Euler(wave)*Quaternion.Inverse(q);
        for(int i=0;i<locks.Length;i++){
            var lockJoint=locks[i];
            Quaternion add=Quaternion.Lerp(Quaternion.identity,delta,softness[i]);
            lockJoint.rotation=add*lockJoint.rotation;
        }
    }
    private void CarryPose(float t,float dt){
        Vector3 target=Vector3.zero;
        Vector3 shift=Vector3.zero;
        float age=t-hitAt;
        if(pose==1){
            target=new Vector3(5.4f+1.12f*Mathf.Sin(t*3.05f)+wave.x*.69f,0,wave.z*.7f);
            shift=new Vector3(-.0044f*wave.z,-.014f+.0052f*Mathf.Cos(3.8f*t),-.0033f*wave.x);
        }else if(pose==4){
            target=new Vector3(-88.5f,0,-2);
            shift=new Vector3(0,.237f+Mathf.Sin(t*2.17f+actor)*.004f,.627f-.286f/mind.size);
        }else if(pose==5||pose==6){
            float f=Mathf.Exp(-age*4.55f)*Mathf.Sin(age*14.7f);
            target=new Vector3(8.28f*reaction.z,0,-8.72f*reaction.x)*f;
            if(pose==6){target+=new Vector3(18,1,-4);shift=new Vector3(0,-.054f,-.06f);}
        }else if(pose==7)target=new Vector3(7,0,8);
        float smooth=1-Mathf.Exp(-dt*(pose==5||pose==6?34:pose==4?5.07f:9.47f));
        tilt=Vector3.Lerp(tilt,target,smooth);offset=Vector3.Lerp(offset,shift,smooth);
        transform.localRotation=Quaternion.Euler(tilt);
        transform.localPosition=offset*mind.size;
    }
    private void LateUpdate(){
        if(!started||!mind.alive||!Utilities.IsValid(Networking.LocalPlayer))return;
        float t=Time.time,dt=Mathf.Clamp(Time.deltaTime,.005f,.064f);
        var eye=Networking.LocalPlayer.GetTrackingData(VRCPlayerApi.TrackingDataType.Head).position;
        float distance=(eye-transform.position).magnitude;
        CarryPose(t,dt);
        Settle(t,dt);
        if(distance<6.4f||ending){
            Face(t,dt,eye);
            Speak(dt);
        }else if(brightness>.001f){brightness=0;dress.SetFloat("_Lift",0);}
        Sway(t,dt,distance);
        if(distance<4.5f)HoldHand(dt);
        if(prop>=0)Item(t);
        if(card.activeSelf){
            float amp=Mathf.Min((t-said)*6.6f,(letterUntil-t)*4.3f);
            if(amp<=0&&t>=letterUntil)card.SetActive(false);
            else{
                float s=Mathf.SmoothStep(0,1,amp);
                float y=mind.size*(pose==4?.77f:pose==7?1.138f:1.267f)+.093f+.009f*Mathf.Sin(t*3.5f+actor);
                Vector3 top=mind.anchor.position+Vector3.up*y;
                badge.position=top+Vector3.ClampMagnitude((eye-top)*.162f,.196f);
                Vector3 facing=badge.position-eye;
                if(facing.sqrMagnitude>.001f)badge.rotation=Quaternion.LookRotation(facing,Vector3.up);
                badge.localScale=Vector3.one*(s*Mathf.Clamp(distance*.346f,.61f,1.13f)/mind.size);
            }
        }
        if(Utilities.IsValid(shadow)){
            float low=mind.anchor.position.y;
            bool show=low<.225f&&low>-.16f&&pose!=4&&pose!=1&&pose!=2;
            if(shadow.gameObject.activeSelf!=show)shadow.gameObject.SetActive(show);
            if(show){shadow.position=new Vector3(transform.position.x,transform.position.z>5.6f?.028f:.039f,transform.position.z);shadow.rotation=Quaternion.Euler(90,0,0);}
        }
    }
}
