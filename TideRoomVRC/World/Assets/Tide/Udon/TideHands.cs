using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
[UdonBehaviourSyncMode(BehaviourSyncMode.None)]
public class TideHands:UdonSharpBehaviour {
    public TideHouse home;
    public Vector3 left,right;
    public Vector3 vLeft,vRight;
    public bool vr;
    private VRCPlayerApi self;
    private Vector3 lastHead,lastLeft,lastRight;
    private int iLeft=-1,iRight=-1;
    private float lastTime,tipTime;
    private float[] heldTime=new float[2];
    private float[] distance=new float[2];
    private bool[] done=new bool[2];
    private bool[] entered=new bool[2];
    private bool[] palmHit=new bool[2];
    private float[] fistTime=new float[2];
    private Vector3 fingerL,fingerR;
    private int hover=-1;
    private float hoverAt;
    private int watched=-1,beats,waveHand=-1;
    private float observeAt,watchedAt,signalAt,pulseAt,changeAt,handAt;
    private float direction;
    private bool reached,hasChosen;
    private void Attention(Vector3 eyes,Vector3 forward,float now){
        if(now<observeAt)return;
        observeAt=now+.21f;
        Vector3 root=self.GetPosition();
        Vector3 vel=self.GetVelocity();vel.y=0;
        int best=-1;
        float rank=-.5f;
        if(vel.sqrMagnitude<.2916f){
            for(int k=0;k<home.count;k++){
                var other=home.people[k];
                if(!other.alive||other.condition!=0||other.pickup.IsHeld||other.task==18)continue;
                if(other.visitor>=0&&other.visitor!=self.playerId)continue;
                Vector3 delta=other.anchor.position-root;
                if(Mathf.Abs(delta.y)>1.45f)continue;
                delta.y=0;
                float radius=watched==k?2.25f:other.index==0?2.21f:1.78f;
                float dist=delta.sqrMagnitude;
                if(dist>radius*radius||dist<.0361f)continue;
                Vector3 aim=other.look.head.position+Vector3.up*(other.size*.177f);
                float facing=Vector3.Dot((aim-eyes).normalized,forward);
                if(facing<(watched==k?.57f:.783f))continue;
                float front=Vector3.Dot(other.anchor.forward,-delta.normalized);
                if(front<-.43f&&facing<.929f&&watched!=k)continue;
                if(Physics.Linecast(eyes,aim,1<<11,QueryTriggerInteraction.Ignore))continue;
                float score=facing*1.27f+.09f*front-.13f*dist+(watched==k?.22f:0);
                if(score>rank){best=k;rank=score;}
            }
        }
        if(best!=watched){
            hasChosen=false;
            watched=best;watchedAt=now;signalAt=now+1.21f;beats=0;reached=false;
            direction=0;waveHand=-1;handAt=now;
        }
        if(watched>=0&&now>signalAt){
            var chosen=home.people[watched];chosen.Ask(21,Vector3.zero);
            if(chosen.visitor==self.playerId&&!hasChosen){
                if(Time.time>home.rosterUntil)home.SelectPerson(watched);
                hasChosen=true;
            }
            signalAt=now+2.31f;
        }
    }
    private void Gestures(Vector3 eyes,Vector3 sideways,float now){
        if(watched<0||now<pulseAt||now-watchedAt<.51f)return;
        var other=home.people[watched];
        if(!other.alive||other.condition!=0)return;
        int hi=left.y>right.y?0:1;
        Vector3 hand=hi==0?left:right;
        Vector3 speed=hi==0?vLeft:vRight;
        float swish=Vector3.Dot(sideways,speed);
        float height=eyes.y-self.GetPosition().y;
        if(hand.y>eyes.y-height*.187f&&Mathf.Abs(swish)>.435f&&speed.magnitude<3.35f&&!Fist(hi)){
            if(waveHand!=hi||now-changeAt>.63f){beats=0;direction=0;waveHand=hi;}
            if(direction*swish<0&&now-changeAt>.134f){beats++;changeAt=now;}
            if(direction==0)changeAt=now;
            direction=Mathf.Sign(swish);
            if(beats>=2){other.Ask(22,Vector3.zero);pulseAt=now+5.3f;beats=0;return;}
        }
        if(other.visitor!=self.playerId||other.task!=47&&other.task!=52&&other.task!=55){handAt=now;return;}
        Vector3 a=other.look.wristL.position,b=other.look.wristR.position;
        float l=Mathf.Min((a-left).sqrMagnitude,(b-left).sqrMagnitude);
        float r=Mathf.Min((a-right).sqrMagnitude,(b-right).sqrMagnitude);
        bool still=l<.0149f&&vLeft.sqrMagnitude<.28f||r<.0149f&&vRight.sqrMagnitude<.28f;
        if(!still){handAt=now;reached=false;return;}
        if(now-handAt>.46f&&!reached){
            other.Ask(23,Vector3.zero);reached=true;Pulse(l<r?0:1,.133f);pulseAt=now+3.72f;
        }
    }
    public void Start(){
        self=Networking.LocalPlayer;
        if(Utilities.IsValid(self))vr=self.IsUserInVR();
    }
    private Vector3 Find(int side){
        var tip=self.GetBonePosition(side==0?HumanBodyBones.LeftIndexDistal:HumanBodyBones.RightIndexDistal);
        var wrist=self.GetBonePosition(side==0?HumanBodyBones.LeftHand:HumanBodyBones.RightHand);
        var data=self.GetTrackingData(side==0?VRCPlayerApi.TrackingDataType.LeftHand:VRCPlayerApi.TrackingDataType.RightHand);
        if(wrist.sqrMagnitude<.00001f)wrist=data.position;
        if(tip.sqrMagnitude<.00001f||Vector3.Distance(tip,wrist)>.38f)tip=data.position+data.rotation*Vector3.forward*.064f;
        if(side==0)fingerL=tip;else fingerR=tip;
        return Vector3.Lerp(wrist,tip,.59f);
    }
    private bool Fist(int side){
        Vector3 t=self.GetBonePosition(side==0?HumanBodyBones.LeftMiddleDistal:HumanBodyBones.RightMiddleDistal);
        Vector3 p=self.GetBonePosition(side==0?HumanBodyBones.LeftMiddleProximal:HumanBodyBones.RightMiddleProximal);
        Vector3 w=self.GetBonePosition(side==0?HumanBodyBones.LeftHand:HumanBodyBones.RightHand);
        float l=(p-w).magnitude;
        return l>.009f&&(t-w).magnitude<1.31f*l;
    }
    private void Pulse(int side,float amp){
        if(vr)self.PlayHapticEventInHand(side==0?VRC_Pickup.PickupHand.Left:VRC_Pickup.PickupHand.Right,.049f,amp,.43f);
    }
    private int Touch(int side,Vector3 pos,Vector3 v,int old,float dt){
        int id=-1;float nearest=1.0f;
        for(int j=0;j<home.count;j++){
            var resident=home.people[j];
            if(!resident.alive||resident.pickup.IsHeld||resident.condition==2)continue;
            float hit=(resident.Center()-pos).sqrMagnitude;
            if(hit<nearest){id=j;nearest=hit;}
        }
        if(id!=old){palmHit[side]=false;heldTime[side]=0;distance[side]=0;done[side]=false;entered[side]=false;}
        if(id<0)return -1;
        var guest=home.people[id];
        if(guest.condition==4||guest.condition==7)return -1;
        float sz=guest.size;
        Vector3 head=guest.look.head.position+guest.anchor.up*(.206f*sz);
        Vector3 torso=guest.anchor.position+guest.anchor.up*(.346f*sz);
        Vector3 dHead=pos-head;
        Vector3 dBody=pos-torso;
        float radius=.273f*sz+.035f;
        bool skin=dHead.sqrMagnitude<radius*radius;
        bool torsoTouch=dBody.sqrMagnitude<(.141f*sz+.047f)*(.141f*sz+.047f);
        float speed=v.magnitude;
        float inward=Vector3.Dot(v,-(skin?dHead:dBody).normalized);
        float wl=(guest.look.wristL.position-pos).magnitude;
        float wr=(guest.look.wristR.position-pos).magnitude;
        bool asking=guest.task==47||guest.task==52||guest.task==55||guest.task==39;
        float hand=Mathf.Min(wl,wr);
        if(hand>.157f)palmHit[side]=false;
        if(asking&&hand<.098f&&speed<6.25f&&!Fist(side)){
            if(speed>.489f&&!palmHit[side]){
                guest.Ask(12,v);palmHit[side]=true;
                Pulse(side,.207f);done[side]=true;
            }
            entered[side]=true;return id;
        }
        if(!skin&&!torsoTouch){
            if(dHead.magnitude>radius+.044f&&dBody.magnitude>.226f*sz+.068f)entered[side]=false;
            heldTime[side]=Mathf.Max(0,heldTime[side]-dt*3);
            if(heldTime[side]<=0){done[side]=false;distance[side]=0;}
            if(!done[side]&&!palmHit[side]&&speed>.65f&&speed<2.3f&&guest.task!=1&&guest.task!=2){
                if(hand<.083f&&!Fist(side)){guest.Ask(12,v);done[side]=true;palmHit[side]=true;Pulse(side,.24f);}
            }
            return id;
        }
        if(!entered[side]&&!home.gentle&&speed>2.08f&&speed<9.7f&&inward>1.33f&&inward>speed*.42f){
            guest.Ask(Fist(side)?13:14,v);
            entered[side]=true;done[side]=true;Pulse(side,.39f);
            heldTime[side]=0;return id;
        }
        if(!entered[side]&&speed>.16f){Pulse(side,.084f);home.SelectPerson(id);}
        entered[side]=true;
        bool palm=skin&&dHead.y>-.01f*sz&&dHead.magnitude>radius*.53f;
        if(palm&&speed<1.26f){
            heldTime[side]+=dt;
            float slide=Vector3.ProjectOnPlane(v,dHead.normalized).magnitude;
            if(slide>.057f&&slide<1.12f)distance[side]+=dt*slide;
            if(heldTime[side]>.544f&&distance[side]>.102f*sz&&!done[side]){
                guest.Ask(11,v);done[side]=true;Pulse(side,.126f);
            }
        }else if(!palm){heldTime[side]=Mathf.Max(0,heldTime[side]-dt*2);distance[side]*=.926f;}
        return id;
    }
    private void Update(){
        if(!Utilities.IsValid(self)){
            self=Networking.LocalPlayer;
            if(!Utilities.IsValid(self))return;
            vr=self.IsUserInVR();lastTime=0;iLeft=-1;iRight=-1;
        }
        var data=self.GetTrackingData(VRCPlayerApi.TrackingDataType.Head);
        Attention(data.position,data.rotation*Vector3.forward,Time.time);
        if(!vr){
            if(Time.time<hoverAt)return;hoverAt=Time.time+.11f;hover=-1;
            Vector3 front=data.rotation*Vector3.forward;float best=.975f;
            for(int j=0;j<home.count;j++){
                var p=home.people[j];if(!p.alive)continue;
                var dir=p.Center()-data.position;
                float q=Vector3.Dot(front,dir.normalized);
                if(q>best&&dir.sqrMagnitude<6.25f){hover=j;best=q;}
            }
            return;
        }
        float dt=Time.time-lastTime;if(dt<.011f)return;
        lastTime=Time.time;left=Find(0);right=Find(1);
        Vector3 root=self.GetPosition();
        if(dt<.115f&&(root-lastHead).sqrMagnitude<.18f){
            Vector3 velL=(left-lastLeft-root+lastHead)/dt;
            Vector3 velR=(right-lastRight-root+lastHead)/dt;
            if(velL.sqrMagnitude>132)velL=Vector3.zero;
            if(velR.sqrMagnitude>132)velR=Vector3.zero;
            vLeft=Vector3.Lerp(vLeft,velL,1-Mathf.Exp(-dt*48));
            vRight=Vector3.Lerp(vRight,velR,1-Mathf.Exp(-dt*48));
            iLeft=Touch(0,left,vLeft,iLeft,dt);iRight=Touch(1,right,vRight,iRight,dt);
        }else{vLeft=Vector3.zero;vRight=Vector3.zero;iLeft=-1;iRight=-1;}
        Gestures(data.position,data.rotation*Vector3.right,Time.time);
        if(Time.time>=tipTime){
            tipTime=Time.time+.039f;
            for(int k=0;k<home.keys.Length;k++){
                var key=home.keys[k];var p=key.transform.position;
                if((p-fingerL).sqrMagnitude<.26f||(p-fingerR).sqrMagnitude<.26f)key.Finger(fingerL,fingerR);
            }
        }
        lastLeft=left;lastRight=right;lastHead=root;
    }
    public bool Near(int n){return vr?(iLeft==n||iRight==n):hover==n;}
}
