using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using VRC.SDK3.Components;
using VRC.Udon.Common.Interfaces;
using VRC.SDK3.UdonNetworkCalling;

[UdonBehaviourSyncMode(BehaviourSyncMode.Manual)]
public class TideResident:UdonSharpBehaviour {
    public TideHouse home;
    public TideLook look;
    public Transform anchor;
    public Rigidbody rb;
    public VRCPickup pickup;
    public VRCObjectSync objectSync;
    public CapsuleCollider capsule;
    public int index;
    public float size=1;
    public bool alive;
    [UdonSynced]public int task;
    [UdonSynced]public int destination=-1;
    [UdonSynced]public int leader=-1;
    [UdonSynced]public int line=-1;
    [UdonSynced]public int note=-1;
    [UdonSynced]public int news;
    [UdonSynced]public int upset;
    [UdonSynced]public int condition;
    [UdonSynced]public int focus=-1;
    [UdonSynced]public Vector3 impact;
    [UdonSynced]public int at;
    [UdonSynced]public int lastGreeting;
    private int seen;
    private int mode;
    private int here=-1;
    private int next=-1;
    private int target=-1;
    private int sequence;
    private int moodSlot=-1;
    private int reserved=-1;
    private float until;
    private float speed;
    private float voiceAt;
    private float routeAt;
    private float dropped;
    private float startDock;
    private float tension;
    private float glanceAt;
    private float blocked;
    private float strongest;
    private float flatYaw;
    private bool initialized;
    private bool suspended;
    private bool recalled;
    private Vector3 approach;
    private Vector3 dock;
    private Vector3 step;
    private Vector3 point;
    private Quaternion heading;
    private Quaternion lastFacing;
    // A visit lives on the same owner as navigation. The local player sends a
    // heartbeat only while stopped and looking at this particular resident.
    [UdonSynced]public int visitor=-1;
    private float attended,replyAt,stopAt,lastVisit,quietUntil,holdAt;
    private int turns,visits,resume=-1;
    private bool seatedVisit;
    private void EndVisit(){
        if(visitor>=0)lastVisit=Time.time;
        visitor=-1;seatedVisit=false;replyAt=0;resume=-1;
    }
    private void FinishVisit(bool goodbye){
        bool sat=seatedVisit;
        int was=resume;
        EndVisit();focus=-1;
        if(sat&&destination>=0){
            mode=3;until=Time.time+5.2f;
            SetState(was>=0?was:27,0,-1,-1);
        }else{
            mode=0;until=Time.time+(goodbye?2.9f:.9f);
            SetState(goodbye?53:0,0,goodbye&&visits%3==1?34:-1,-1);
        }
    }
    private void Meet(int gesture,int player,VRCPlayerApi p){
        if(mode>=4&&mode!=9||mode==2||condition!=0||task==18||Time.time<quietUntil)return;
        if(leader>=0&&leader!=player||reserved>=0||upset>=3)return;
        float t=Time.time;
        Vector3 dp=p.GetPosition()-anchor.position;
        float dist=dp.sqrMagnitude;
        if(dist>5.67f||Mathf.Abs(dp.y)>1.56f)return;
        if(visitor>=0&&visitor!=player&&t<attended+5)return;
        if(mode!=9){
            if(task==23&&t<until||t<lastVisit+6f&&visits>0&&gesture==21)return;
            if(mode==0&&t<until&&task!=0&&task!=4&&task!=38&&task!=29&&task!=1)return;
            if(mode==3&&destination>=11&&destination<=16)return;
            seatedVisit=mode==3&&destination>=0&&(destination<=10||destination>=17&&destination<=19);
            if(seatedVisit&&Vector3.Dot(anchor.forward,dp)<-.12f)return;
            if(!seatedVisit)destination=-1;
            resume=task;
            mode=9;speed=0;target=-1;next=-1;step=Vector3.zero;impact=Vector3.zero;
            visitor=player;focus=player;turns=0;visits++;
            attended=t;stopAt=t+56f+index%5*4.3f;
            bool familiar=visits>1&&t-lastVisit<36;
            int first=seatedVisit?54:familiar?13:46;
            SetState(first,0,familiar?-1:27,(!familiar&&(visits+index)%3==1)?0:-1);
            replyAt=t+(familiar?2.47f:3.63f);holdAt=t+.95f;
            return;
        }
        attended=t;
        if(gesture==21||t<holdAt)return;
        holdAt=t+3.45f;stopAt=Mathf.Max(stopAt,t+34f);
        if(gesture==22){
            SetState(seatedVisit?54:46,0,32,-1);replyAt=t+4.26f;
        }else if(gesture==23){
            SetState(seatedVisit?55:49,0,(news+index)%2==1?33:-1,-1);replyAt=t+5.41f;
        }
    }
    private void VisitStep(float dt){
        float t=Time.time;
        VRCPlayerApi p=VRCPlayerApi.GetPlayerById(visitor);
        if(!Utilities.IsValid(p)){FinishVisit(false);return;}
        Vector3 delta=p.GetPosition()-anchor.position;
        if(delta.sqrMagnitude>7.5f||t>attended+5.45f||t>stopAt){
            bool bye=delta.sqrMagnitude<13.22f&&t>attended+2;
            if(t>stopAt)quietUntil=t+15;
            FinishVisit(bye);return;
        }
        if(!seatedVisit){
            float facing=Vector3.Dot(anchor.forward,delta.normalized);
            if(facing<.963f)Turn(delta,dt);
        }
        if(t<replyAt)return;
        turns++;
        int which=(turns+visits+index*3)%10;
        if(turns==1)which=index%3==1?3:2;
        int gesture=29,text=-1;
        float span=3.81f;
        if(seatedVisit){gesture=turns%4==1?55:turns%4==3?54:27;span=5.04f;}
        else if(upset>0){gesture=14;span=3.13f;}
        else if(which==2||which==7){
            gesture=47;span=6.46f;
            if(turns==1||turns%5==0)text=28;
        }else if(which==3){
            gesture=48;span=5.86f;text=turns<5?29:-1;
        }else if(which==4){
            gesture=50;span=4.83f;
        }else if(which==5){
            gesture=51;span=6.42f;text=30;
        }else if(which==0){
            gesture=52;span=6.49f;text=turns%2==0?31:-1;
        }else if(which==6){gesture=index%2==0?16:21;span=3.52f;}
        else if(which==8){gesture=12;span=3.33f;}
        else if(which==9){gesture=15;span=3.91f;}
        else {gesture=(index+turns)%3==1?13:29;span=4.14f;}
        SetState(gesture,0,text,-1);
        replyAt=t+span+.31f*(index%4);
    }
    private void AnswerVisit(int action,float duration,int text,int sound){
        holdAt=Time.time+duration;
        replyAt=holdAt+.63f;attended=Time.time;
        stopAt=Mathf.Max(stopAt,Time.time+40);
        if(seatedVisit)action=action==39?55:54;
        SetState(action,0,text,sound);
    }
    public void Start(){
        initialized=true;
        Live(index<home.count,false);
    }
    public void Live(bool enable,bool reset){
        if(!initialized)return;
        if(enable==alive&&!reset&&recalled)return;
        alive=enable;recalled=true;
        look.gameObject.SetActive(enable);
        capsule.enabled=enable;
        pickup.pickupable=enable;
        if(!enable&&pickup.IsHeld&&Networking.IsOwner(anchor.gameObject))pickup.Drop();
        if(Networking.IsOwner(anchor.gameObject)&&Networking.IsOwner(gameObject)){
            if(!pickup.IsHeld){
                SetSolid(true);
                if(enable)ResetSelf();
            }
        }else if(enable)look.Perform(task,condition);
    }
    private void SetSolid(bool script){
        if(!Networking.IsOwner(anchor.gameObject))return;
        if(script&&!rb.isKinematic){rb.velocity=Vector3.zero;rb.angularVelocity=Vector3.zero;}
        objectSync.SetKinematic(script);
        objectSync.SetGravity(!script);
        rb.isKinematic=script;rb.useGravity=!script;
        capsule.isTrigger=script;
    }
    public void ResetSelf(){
        if(!alive||pickup.IsHeld)return;
        EndVisit();lastVisit=0;visits=0;quietUntil=0;
        int id=home.arrival[index];
        var p=home.spots[id];
        objectSync.FlagDiscontinuity();
        anchor.position=new Vector3(p.x,.012f,p.z);
        anchor.rotation=Quaternion.Euler(0,home.facing[id],0);
        mode=0;speed=0;here=home.doorNodes[id];next=-1;target=-1;reserved=-1;
        moodSlot=-1;until=Time.time+4.6f+index*1.38f;sequence=index*3;
        leader=-1;focus=-1;upset=0;destination=-1;impact=Vector3.zero;
        SetState(index==2?4:index==0?38:0,0,-1,-1);
    }
    public override void OnDeserialization(){
        if(!alive||!initialized)return;
        look.Perform(task,condition);
        if(seen!=news){seen=news;int dt=Networking.GetServerTimeInMilliseconds()-at;
            if(dt>=-400&&dt<4500)look.Respond(line,note,impact,Mathf.Max(0,dt*.001f));}
    }
    public override void OnOwnershipTransferred(VRCPlayerApi who){
        if(!Utilities.IsValid(who)||!who.isLocal||!alive)return;
        here=-1;next=-1;target=-1;reserved=-1;mode=0;
        until=Time.time+.64f;
        if(visitor>=0){EndVisit();RequestSerialization();}
        if(pickup.IsHeld)mode=4;
        else if(condition==2){mode=5;dropped=Time.time;}
    }
    public void QuietNow(){look.Quiet();}
    public string Status(){
        if(!alive)return "休息中";
        if(visitor>=0)return "陪你玩";
        if(condition==1)return "被抱着";
        if(condition==2)return "腾空";
        if(condition==3)return "正在起身";
        if(upset>=3)return "需要安慰";
        if(leader>=0)return "跟随中";
        if(task>=0&&task<home.activity.Length)return home.activity[task];
        return "发呆";
    }
    public Vector3 Center(){return anchor.position+Vector3.up*(size*.54f);}
    public Vector3 Crown(){return look.head.position+anchor.up*(size*.35f);}
    public void Ask(int request,Vector3 value){
        if(!alive||!Utilities.IsValid(Networking.LocalPlayer))return;
        int player=Networking.LocalPlayer.playerId;
        if(Networking.IsOwner(gameObject))React(request,player,value);
        else SendCustomNetworkEvent(NetworkEventTarget.Owner,nameof(React),request,player,value);
    }
    // 1..10 are roster actions. 11..20 are distinct physical gestures and gifts.
    [NetworkCallable(maxEventsPerSecond: 16)]
    public void React(int request,int player,Vector3 value){
        if(!Networking.IsOwner(gameObject)||!alive||!Networking.IsOwner(anchor.gameObject))return;
        VRCPlayerApi p=VRCPlayerApi.GetPlayerById(player);
        if(!Utilities.IsValid(p)||request<1||request>23)return;
        if(request>=11&&(p.GetPosition()-anchor.position).sqrMagnitude>16f)return;
        if(request>=21){Meet(request,player,p);return;}
        if(mode==5||mode==6||mode==7)return;
        if(mode==4&&request!=3&&request!=7&&request!=11)return;
        if((request==13||request==14)&&mode==4)return;
        if(request==13||request==14){Strike(request==13,player,value);return;}
        if(mode==4){
            if(Time.time>glanceAt){glanceAt=Time.time+3.1f;SetState(42,1,11,request==7?11:-1);}return;
        }
        if(request>=11&&request<=12&&Time.time<glanceAt)return;
        if(mode==9&&visitor==player&&(request==11||request==12||request==9||request==3||request>=15)){
            if(request==11){
                glanceAt=Time.time+4.28f;
                if(upset>0){AnswerVisit(14,2.15f,14,-1);return;}
                AnswerVisit(24,2.96f,news%3==0?15:-1,news%4==0?11:-1);
            }else if(request==12||request==9){
                glanceAt=Time.time+1.29f;
                AnswerVisit(39,2.54f,news%2==0?12:-1,news%4==1?3:-1);
            }else if(request==3){
                AnswerVisit(19,4.03f,3+(index+news)%4,news%2==0?4:-1);
            }else{
                int handle=request==15?25:request==16?26:request==17?43:request==18?28:request==19?40:41;
                AnswerVisit(handle,4.04f,request==15?16:request==16?17:18,-1);
            }
            return;
        }
        if(request==11&&(task==18||task==56)){SetState(task,condition,-1,-1);glanceAt=Time.time+2.5f;return;}
        if(request==1){leader=player;focus=player;reserved=-1;Pause(13,1.1f,1,1);return;}
        if(request==2){leader=-1;focus=player;reserved=-1;Pause(4,1.69f,2,0);return;}
        if(request==3){focus=player;int kind=(index+sequence+news)%4;Pause(kind==0?12:kind==1?21:19,4.25f,3+kind,kind==0?2:kind==1?4:1);return;}
        if(request==4){leader=-1;focus=-1;Pause(23,8.02f,7,3);return;}
        if(request==5||request==6){
            leader=-1;focus=player;
            reserved=request==5?5+index%4:11+index%6;Pause(13,1.12f,request==5?8:9,request==5?0:10);return;
        }
        if(request==7){upset=Mathf.Max(0,upset-2);focus=player;Pause(upset>0?29:6,2.7f,10,11);return;}
        if(request==8){focus=player;Pause(4,2.98f,0,1);return;}
        if(request==9||request==12){focus=player;glanceAt=Time.time+1.26f;Pause(39,2.33f,12,news%3==0?3:-1);return;}
        if(request==10){leader=-1;focus=player;reserved=33+index%6;Pause(16,1.4f,13,-1);return;}
        if(request==11){
            focus=player;glanceAt=Time.time+4.48f;
            if(upset>=2){Pause(14,2.12f,14,-1);return;}
            int a=(index+news)%4;int v=(a==0&&upset==0)?11:-1;
            Pause(a==1?29:a==2?15:24,2.64f,a==1||a==2?-1:15,v);return;
        }
        if(request>=15){
            focus=player;
            if(request==15||request==16)upset=Mathf.Max(0,upset-1);
            int anim=request==15?25:request==16?26:request==17?43:request==18?28:request==19?40:41;
            Pause(anim,4.02f,request==15?16:request==16?17:18,news%2==0?3:-1);
        }
    }
    private void Strike(bool closed,int player,Vector3 v){
        if(mode==9){if(seatedVisit)Leave();EndVisit();}
        quietUntil=Time.time+8;
        leader=-1;reserved=-1;focus=player;upset=Mathf.Min(7,upset+1);
        tension=Time.time+22;
        v=Vector3.ClampMagnitude(v,5.8f);
        impact=anchor.InverseTransformDirection(v);
        int act=10,category=19,sound=6;
        int style=index%3;
        if(upset>=2){act=style==0?11:style==1?9:14;category=style==0?20:style==1?21:22;sound=style==0?7:8;}
        if(upset>=4){act=style==0?22:style==1?9:57;category=style==0?23:style==1?24:25;sound=style==0?7:9;}
        if(!closed&&upset==1)act=14;
        if(mode==3||mode==2){Leave();reserved=-1;}
        if(mode==0&&task==18){anchor.position=DockNode();}
        if(upset>=3&&style==0&&news%2==0)look.Retort();
        if(mode!=1&&mode!=0)mode=0;
        if(Outside(anchor.position))v*=.5f;
        Vector3 planar=new Vector3(v.x,0,v.z);
        if(planar.sqrMagnitude>.01f){
            Vector3 away=anchor.position+Vector3.ClampMagnitude(planar*.086f,.32f);
            if(!Outside(away)){
                int node=home.NearNode(away);
                if((home.pathNodes[node]-away).sqrMagnitude<.105f&&CanStep(anchor.position,away))step=planar.normalized*Mathf.Min(.88f,planar.magnitude*.16f);
            }
        }
        mode=0;until=Time.time+(upset>=4?4.7f:2.0f);here=-1;next=-1;
        SetState(act,upset>=4&&style==2?6:5,category,news%3==1?-1:sound);
    }
    private void Pause(int clip,float span,int text,int voice){
        if(mode==9){if(seatedVisit)Leave();EndVisit();}
        if(mode==3||mode==2)Leave();
        mode=0;impact=Vector3.zero;speed=0;here=-1;next=-1;target=-1;destination=-1;
        until=Time.time+span;SetState(clip,0,text,voice);
    }
    private void SetState(int clip,int pose,int text,int voice){
        if(!alive||!Networking.IsOwner(gameObject))return;
        task=clip;condition=pose;news++;seen=news;
        at=Networking.GetServerTimeInMilliseconds();
        line=text<0?-1:4*text+(index+sequence+news)%4;
        note=-1;
        if(voice>=0&&voice<home.variants.Length&&Time.time>=voiceAt&&home.variants[voice]>0){
            note=home.firstVoices[voice]+(news+index)%home.variants[voice];voiceAt=Time.time+5.9f+index*.27f;
        }
        look.Perform(task,condition);look.Respond(line,note,impact,0);
        RequestSerialization();
    }
    private bool Outside(Vector3 p){return p.z>5.66f;}
    private Vector3 DockNode(){
        if(destination<0)return anchor.position;
        int id=home.doorNodes[destination];return id<0?home.spots[destination]:home.pathNodes[id]+Vector3.up*.013f;
    }
    private bool CanStep(Vector3 a,Vector3 b){
        Vector3 h=Vector3.up*.227f;
        return !Physics.Linecast(a+h,b+h,1<<11,QueryTriggerInteraction.Ignore);
    }
    private void Leave(){
        Vector3 v=DockNode();
        anchor.SetPositionAndRotation(v,Quaternion.Euler(0,anchor.eulerAngles.y,0));
        here=-1;next=-1;target=-1;mode=0;
    }


    public void OfferSeat(int id){
        if(!alive||destination!=id||!Networking.IsOwner(gameObject)||pickup.IsHeld)return;
        if(mode==9)EndVisit();
        if(mode==3||mode==2||mode==9)Leave();
        reserved=-1;leader=-1;focus=-1;
        Pause(5,2.71f,-1,-1);
    }
    private bool Taken(int id){
        if(id>=0&&id<home.occupied.Length&&home.occupied[id])return true;
        for(int k=0;k<home.count;k++){
            if(k!=index&&home.people[k].alive&&home.people[k].destination==id)return true;
        }
        return false;
    }
    private int Pick(int[] choices,int seed){
        for(int k=0;k<choices.Length;k++){
            int value=choices[(seed+k)%choices.Length];
            if(value!=destination&&!Taken(value))return value;
        }
        for(int k=0;k<home.freeSpots.Length;k++){
            int value=home.freeSpots[(seed+k)%home.freeSpots.Length];
            if(value>=20&&value<46&&!Taken(value))return value;
        }
        return choices[seed%choices.Length];
    }
    private int Period(){
        float h=home.hour;
        if(h<6.6f||h>=21.4f)return 0;
        if(h<8.44f||(h>11.68f&&h<13.21f)||(h>=17.82f&&h<=19.08f))return 1;
        if(h>=16.73f)return 2;
        return 3;
    }
    private void Choose(){
        step=Vector3.zero;focus=-1;impact=Vector3.zero;sequence++;
        int slot=Period();
        int id=reserved;reserved=-1;
        if(id<0){
            if(slot==0)id=Pick(home.sleepSpots,index);
            else if(slot==1)id=Pick(home.mealSpots,(index*3+sequence)%home.mealSpots.Length);
            else if(slot==2)id=Pick(home.eveningSpots,index*5+sequence);
            else{
                int which=(sequence*5+index*11)%home.freeSpots.Length;
                if(sequence%3==0)which=index;
                id=Pick(home.freeSpots,which);
            }
        }else if(Taken(id)){
            if(id>=11&&id<=16)id=Pick(home.sleepSpots,index);
            else if(id>=5&&id<=8)id=Pick(home.mealSpots,index);else id=Pick(home.freeSpots,index+sequence);
        }
        moodSlot=slot;
        if(home.drizzle&&id>=47)id=Pick(home.eveningSpots,index);
        Travel(id);
    }
    private void Travel(int id){
        mode=1;destination=id;
        target=home.doorNodes[id];here=-1;next=-1;blocked=0;speed=0;
        routeAt=Time.time+.1f;
        if(Outside(anchor.position)){
            if(id<47)Through(false);
        }else if(id>=47)target=home.doorNodes[46];
        SetState(1,0,-1,-1);
    }
    private void Through(bool outwards){
        int id=outwards?47:46;
        objectSync.FlagDiscontinuity();
        anchor.SetPositionAndRotation(home.spots[id]+Vector3.up*.012f,Quaternion.Euler(0,home.facing[id],0));
        here=-1;next=-1;
    }
    private void Turn(Vector3 direction,float dt){
        direction.y=0;
        if(direction.sqrMagnitude<.001f)return;
        var goal=Quaternion.LookRotation(direction);
        float angle=Quaternion.Angle(anchor.rotation,goal);
        var eased=Quaternion.Slerp(anchor.rotation,goal,1-Mathf.Exp(-dt*7.6f));
        anchor.rotation=Quaternion.RotateTowards(anchor.rotation,eased,(119+Mathf.Min(69,angle))*dt);
    }
    private void TravelStep(float dt){
        Vector3 p=anchor.position;
        bool follow=leader>=0;
        bool deck=Outside(p);
        bool toDeck=destination>=47;
        Vector3 goal=destination>=0?home.spots[destination]:p;
        if(follow){
            var player=VRCPlayerApi.GetPlayerById(leader);
            if(!Utilities.IsValid(player)){leader=-1;Choose();return;}
            var other=player.GetPosition();
            toDeck=Outside(other);
            float range=1.05f+size*.15f+.11f*(index%3);
            Vector3 difference=p-other;difference.y=0;
            if(toDeck==deck&&difference.sqrMagnitude<range*range){
                speed=0;Turn(-difference,dt);
                if(task==1||task==2)SetState(29,0,-1,-1);
                return;
            }
            if(deck&&!toDeck){Through(false);p=anchor.position;deck=false;}
            goal=other+difference.normalized*(range-.23f);
            if(!deck&&Time.time>=routeAt){
                int dest=toDeck?home.doorNodes[46]:home.NearNode(goal);routeAt=Time.time+.45f;
                if(dest!=target){target=dest;here=-1;next=-1;}
            }
            if(task!=1&&task!=2)SetState(difference.sqrMagnitude>13?2:1,0,-1,-1);
        }
        if(deck){
            goal.x=Mathf.Clamp(goal.x,-5.19f,5.19f);
            goal.z=Mathf.Clamp(goal.z,goal.x< -2.88f?7.09f:6.49f,Mathf.Abs(goal.x)>3.19f?7.81f:8.33f);
        }else{
            if(target<0){target=toDeck?home.doorNodes[46]:home.NearNode(goal);}
            if(next<0){int atNode=home.NearNode(p);next=atNode;here=atNode;}
            goal=home.pathNodes[next];
        }
        Vector3 aim=goal-p;aim.y=0;
        float distance=aim.magnitude;
        if(distance<.068f){
            if(!deck&&next!=target){
                here=next;next=home.NextNode(here,target);return;
            }
            if(!deck&&toDeck){Through(true);target=-1;return;}
            if(follow){
                var companion=VRCPlayerApi.GetPlayerById(leader);
                if(!Utilities.IsValid(companion)){leader=-1;Choose();return;}
                speed=0;Turn(companion.GetPosition()-p,dt);
                if(task!=29&&Time.time>=routeAt)SetState(29,0,-1,-1);
                return;
            }
            Dock();return;
        }
        Vector3 dir=aim/distance;
        float spacing=.0f;
        if(!deck){
            for(int j=0;j<home.count;j++){
                if(j==index||!home.people[j].alive)continue;
                Vector3 away=p-home.people[j].anchor.position;away.y=0;
                float ds=away.sqrMagnitude;
                if(ds>.0001f&&ds<.368f){
                    float side=Vector3.Dot(away,Vector3.Cross(Vector3.up,dir));
                    if(Mathf.Abs(side)<.025f)side=(index+j)%2==0?.05f:-.05f;
                    spacing+=Mathf.Sign(side)*(.39f-Mathf.Sqrt(ds)*.64f);
                }
            }
            Vector3 slide=dir+Vector3.Cross(Vector3.up,dir)*Mathf.Clamp(spacing,-.54f,.54f);
            if(distance>.33f&&CanStep(p,p+slide*.34f))dir=slide.normalized;
        }
        Turn(dir,dt);
        float pace=(task==2?1.47f:.695f)*Mathf.Lerp(.91f,1.09f,(index%4)/3f);
        pace*=Mathf.Clamp01(.21f+.83f*Vector3.Dot(anchor.forward,dir));
        if((deck||next==target)&&distance<.48f)pace*=.29f+1.45f*distance;
        speed=Mathf.MoveTowards(speed,pace,dt*2.43f);
        float delta=Mathf.Min(distance,speed*dt);
        Vector3 np=p+dir*delta;np.y=Mathf.MoveTowards(p.y,.015f,dt*1.18f);
        if(!deck&&!CanStep(p,np)&&p.y<.14f){
            blocked+=dt;
            if(blocked>.63f){anchor.position=home.pathNodes[home.NearNode(p)]+Vector3.up*.02f;here=-1;next=-1;blocked=0;}
        }else{blocked=0;anchor.position=np;}
    }
    private void Dock(){
        if(destination<0){Choose();return;}
        approach=anchor.position;startDock=Time.time;lastFacing=anchor.rotation;
        dock=home.spots[destination];
        if(destination<=10||destination>=17&&destination<=19)dock.y=Mathf.Max(.03f,dock.y-.132f*size);
        else if(destination>=11&&destination<=16)dock.y+=.012f;
        else dock.y+=.012f;
        heading=Quaternion.Euler(0,home.facing[destination],0);
        speed=0;mode=2;
        int clip=home.visits[destination];
        if(destination==0||destination==1||destination==2)dock+=new Vector3(0,.065f,-.156f);
        if(moodSlot==0&&destination>=11&&destination<=16)clip=18;
        else if(moodSlot==0&&(destination<=4||destination==9||destination==10))clip=56;
        else if(moodSlot==1&&destination<11)clip=destination%2==0?44:45;
        else if(destination<3&&sequence%2==0)clip=28;
        else if(destination==20&&sequence%3==0)clip=41;
        else if(destination>=32&&destination<=34&&sequence%2==0)clip=40;
        if(clip==35||clip==33||clip==32){
            float raise=clip==35?Mathf.Clamp(1.053f-size*.40f,.393f,.78f):Mathf.Clamp(.916f-size*.369f,.211f,.702f);
            dock.y+=raise;
        }
        int form=clip==18?(destination>=11&&destination<=16?4:7):clip==56?7:0;
        SetState(clip,form,-1,-1);
        until=Time.time+(clip==18||clip==56?120f:9.26f+((sequence*17+index*11)%12));
    }
    public void Grab(){
        if(!alive||!Networking.IsOwner(gameObject))return;
        EndVisit();mode=4;leader=-1;focus=-1;reserved=-1;impact=Vector3.zero;destination=-1;speed=0;glanceAt=Time.time+1.5f;
        SetSolid(true);
        SetState(42,1,news%4==0?11:-1,news%5==0?2:-1);
    }
    public void DropBody(Vector3 release,Vector3 spin){
        if(!Networking.IsOwner(anchor.gameObject))return;
        if(!alive){SetSolid(true);return;}
        float v=release.magnitude;
        bool gentle=v<.82f&&anchor.position.y<.31f&&anchor.position.y>-.12f&&Vector3.Dot(anchor.up,Vector3.up)>.66f;
        dropped=Time.time;strongest=0;
        if(gentle){
            SetSolid(true);mode=7;lastFacing=anchor.rotation;
            heading=Quaternion.Euler(0,anchor.eulerAngles.y,0);
            approach=anchor.position;dock=new Vector3(approach.x,.015f,approach.z);
            until=Time.time+.37f;SetState(13,0,-1,-1);
            return;
        }
        SetSolid(false);
        rb.velocity=Vector3.ClampMagnitude(release*1.105f,8.7f);
        rb.angularVelocity=Vector3.ClampMagnitude(spin*.65f+Vector3.Cross(Vector3.up,release)*.89f,8.6f);
        mode=5;leader=-1;impact=Vector3.zero;
        SetState(v>1.95f?10:42,2,-1,-1);
    }
    public void Land(float amount){
        if(!Networking.IsOwner(gameObject)||mode!=5||Time.time-dropped<.035f)return;
        strongest=Mathf.Max(strongest,amount);
        if(Time.time-dropped>.11f&&amount>.82f)Recover();
    }
    private void Recover(){
        Vector3 p=anchor.position;
        if(p.y< -1.75f||Mathf.Abs(p.x)>7.6f||p.z>9.2f||p.z< -5.53f){ResetSelf();return;}
        bool hard=strongest>3.7f||Vector3.Dot(anchor.up,Vector3.up)<.47f;
        SetSolid(true);
        int node=home.NearNode(p);
        bool outThere=Outside(p);
        Vector3 to=outThere?new Vector3(Mathf.Clamp(p.x,-5.1f,5.1f),0,Mathf.Clamp(p.z,7.11f,7.78f)):home.pathNodes[node];
        var flat=new Vector3(p.x,0,p.z);
        if(!outThere&&(flat-to).sqrMagnitude<.216f&&CanStep(flat,to)&&p.y<.29f)to=flat;
        dock=to+Vector3.up*.015f;
        approach=anchor.position;lastFacing=anchor.rotation;
        heading=Quaternion.Euler(0,anchor.eulerAngles.y,0);
        mode=hard?6:7;until=Time.time+(hard?1.19f:.42f);dropped=Time.time;
        if(hard){upset=Mathf.Min(7,upset+1);tension=Time.time+19;}
        SetState(hard?(index%2==0?10:9):13,hard?3:0,hard?26:-1,hard?8:-1);
    }
    private void GetUp(){
        float q=Mathf.Clamp01((Time.time-dropped)/Mathf.Max(.1f,until-dropped));
        float u=Mathf.SmoothStep(0,1,q);
        anchor.position=Vector3.Lerp(approach,dock,u)+Vector3.up*(Mathf.Sin(Mathf.PI*u)*(mode==6?.147f:.018f));
        anchor.rotation=Quaternion.Slerp(lastFacing,heading,u);
        if(q>=1){
            if(mode==6)Pause(upset>2?9:30,2.94f,-1,-1);else Pause(0,.66f,-1,-1);
        }
    }


    private void Update(){
        if(!alive||!initialized||!Networking.IsOwner(gameObject)||!Networking.IsOwner(anchor.gameObject))return;
        float t=Time.time,dt=Mathf.Min(.07f,Time.deltaTime);
        if(pickup.IsHeld){if(mode!=4)Grab();return;}
        if(mode==4){DropBody(Vector3.zero,Vector3.zero);return;}
        if(upset>0&&t>tension){upset--;tension=t+12f;RequestSerialization();}
        if(mode==5){
            if(anchor.position.y< -1.6f||t-dropped>2.62f||(t-dropped>.48f&&rb.velocity.sqrMagnitude<.074f))Recover();
            return;
        }
        if(mode==6||mode==7){GetUp();return;}
        if(mode==9){VisitStep(dt);return;}
        if(mode==1){TravelStep(dt);return;}
        if(mode==2){
            float u=Mathf.Clamp01((t-startDock)/.85f);
            float f=Mathf.SmoothStep(0,1,u);
            anchor.position=Vector3.Lerp(approach,dock,f)+Vector3.up*Mathf.Sin(f*Mathf.PI)*.14f;
            anchor.rotation=Quaternion.Slerp(lastFacing,heading,f);
            if(u>=1)mode=3;
            return;
        }
        if(mode==3){
            if(destination>=0&&home.occupied[destination]){OfferSeat(destination);return;}
            if(t>until||Period()!=moodSlot&&t>startDock+5.3f){
                if((task==18||task==56)&&Period()==0){until=t+16;return;}
                approach=anchor.position;dock=DockNode();startDock=t;
                SetState(task==18||task==56?30:0,0,-1,-1);mode=8;
            }
            return;
        }
        if(mode==8){
            float u=Mathf.Clamp01((t-startDock)/.92f);
            float f=Mathf.SmoothStep(0,1,u);
            anchor.position=Vector3.Lerp(approach,dock,f)+Vector3.up*Mathf.Sin(f*Mathf.PI)*.095f;
            if(u>=1)Choose();return;
        }
        if(step.sqrMagnitude>.001f){
            Vector3 pp=anchor.position+step*dt;
            if(CanStep(anchor.position,pp))anchor.position=pp;
            step=Vector3.Lerp(step,Vector3.zero,dt*5.78f);
        }
        if(focus>=0){
            var person=VRCPlayerApi.GetPlayerById(focus);
            if(Utilities.IsValid(person))Turn(person.GetPosition()-anchor.position,dt);
        }
        if(t<=until)return;
        if(leader>=0){
            mode=1;next=-1;target=-1;routeAt=0;destination=-1;
            SetState(1,0,-1,-1);
        }else Choose();
    }
}

