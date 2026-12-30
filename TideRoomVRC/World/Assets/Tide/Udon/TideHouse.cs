using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using VRC.SDK3.Components;
using VRC.Udon.Common.Interfaces;
using VRC.SDK3.UdonNetworkCalling;
using TMPro;

[UdonBehaviourSyncMode(BehaviourSyncMode.Manual)]
public class TideHouse:UdonSharpBehaviour {
    [UdonSynced]public int count=3;
    [UdonSynced]public int daylight;
    [UdonSynced]public bool drizzle;
    [UdonSynced]public bool lamps=true;
    [UdonSynced]public int epoch;
    [UdonSynced]public int resetId;
    public TideResident[] people;
    public TideKey[] keys;
    public TideToy[] trinkets;
    public TidePen[] pens;
    public TideWater water;
    public TideHands hands;
    public Vector3[] pathNodes,spots;
    public float[] facing;
    public int[] hops,doorNodes,arrival,visits,things;
    public string[] actions,names,thingsToSay,personality,activity;
    public AudioClip[] voices;
    public string[] envelopes;
    public int[] firstVoices,variants;
    public GameObject mirror;
    public AudioSource player,stations,click,service;
    public AudioClip[] records,chimes;
    public TextMeshPro total,selection,thought,track,forecast,info,mirrorText,quietText;
    public Transform disc,exterior,interior,clockA,clockB;
    public int selected;
    public float rosterUntil;
    public bool quiet;
    public bool gentle;
    public bool[] occupied=new bool[53];
    public float hour;
    public float since;
    private int record=-1;
    private int applied=-1;
    private int appliedReset;
    private float volume=.17f;
    private float nextText;
    private float debounce;
    private float lastServer,boot;
    private bool ready;
    private bool paused;
    public int[] sleepSpots;
    public int[] mealSpots;
    public int[] freeSpots;
    public int[] eveningSpots;
    public void Start(){
        ready=true;
        if(epoch==0&&Networking.IsOwner(gameObject)){
            epoch=Networking.GetServerTimeInMilliseconds();
            RequestSerialization();
        }
        boot=Time.time;UpdateClock();Apply();
        player.volume=volume;
        if(Utilities.IsValid(stations)&&!stations.isPlaying)stations.Play();
    }
    public override void OnDeserialization(){if(ready)Apply();}
    public override void OnOwnershipTransferred(VRCPlayerApi p){
        if(!ready)return;
        if(Utilities.IsValid(p)&&p.isLocal&&epoch==0){epoch=Networking.GetServerTimeInMilliseconds();RequestSerialization();}
    }
    private void Apply(){
        count=Mathf.Clamp(count,0,people.Length);
        if(applied!=count||appliedReset!=resetId){
            for(int j=0;j<people.Length;j++)people[j].Live(j<count,appliedReset!=resetId);
            applied=count;appliedReset=resetId;selected=Mathf.Clamp(selected,0,Mathf.Max(0,count-1));
        }
        UpdateClock();Labels();
    }
    private void UpdateClock(){
        int stamp=Networking.GetServerTimeInMilliseconds();
        since=epoch==0?Time.time-boot:Mathf.Max(0,(stamp-epoch)*.001f);
        hour=daylight==0?Mathf.Repeat(9.7f+since/60f,24):daylight==1?11f:daylight==2?17.9f:22.6f;
    }
    public void Update(){
        if(!ready)return;
        if(record>=0&&player.isPlaying)disc.Rotate(0,0,-112*Time.deltaTime,Space.Self);
        if(Time.time>=lastServer){lastServer=Time.time+.17f;UpdateClock();}
        if(Time.time<nextText)return;
        nextText=Time.time+.56f;Labels();
    }
    private void Labels(){
        if(!Utilities.IsValid(total))return;
        total.text=count.ToString()+"  /  10";
        if(count>0){
            selection.text=names[selected]+"   ·   "+(selected+1).ToString();
            thought.text=personality[selected]+"   /   "+people[selected].Status();
        }else{selection.text="空房";thought.text="用右侧的 + 邀请住客";}
        string h=Mathf.FloorToInt(hour).ToString();
        string m=Mathf.FloorToInt((hour-Mathf.Floor(hour))*60).ToString();
        if(h.Length<2)h="0"+h;
        if(m.Length<2)m="0"+m;
        forecast.text=h+" : "+m+"   ·   "+(daylight==0?"流动":daylight==1?"白昼":daylight==2?"晚霞":"星夜")+(drizzle?"   /   雨":"   /   晴");
        string title=record==0?"晨潮":record==1?"灯塔晚风":"选择唱片";
        track.text=(paused?"已暂停   ":"")+title+"   ·   "+Mathf.RoundToInt(volume*250).ToString()+"%";
        mirrorText.text=mirror.activeSelf?"收起镜子":"打开镜子";
        quietText.text=quiet?"恢复叫声":"静音叫声";
        if(Utilities.IsValid(clockA)){
            clockA.localRotation=Quaternion.Euler(0,0,-30*hour);
            clockB.localRotation=Quaternion.Euler(0,0,-360*hour);
        }
        if(Utilities.IsValid(info))info.text=gentle?"轻触模式":"动作识别";
    }
    public int NextNode(int a,int b){
        if(a<0||b<0||a>=pathNodes.Length||b>=pathNodes.Length)return b;
        return hops[a*pathNodes.Length+b];
    }
    public int NearNode(Vector3 where){
        where.y=0;float mn=9000;int result=0;
        for(int i=0;i<pathNodes.Length;i++){float q=(where-pathNodes[i]).sqrMagnitude;if(q<mn){mn=q;result=i;}}
        return result;
    }
    public int Nearest(Vector3 pos,float radius){
        int who=-1;float best=radius*radius;
        for(int j=0;j<count;j++){
            if(!people[j].alive)continue;
            float d=(people[j].Center()-pos).sqrMagnitude;
            if(d<best){best=d;who=j;}
        }
        return who;
    }
    public void SelectPerson(int who){
        if(who>=0&&who<count){selected=who;Labels();}
    }
    public void Poke(int command){
        if(Time.time<debounce||!Utilities.IsValid(Networking.LocalPlayer))return;
        debounce=Time.time+.115f;
        if(command>=30&&command<=41||command==70)rosterUntil=Time.time+27.9f;
        if(Utilities.IsValid(click))click.PlayOneShot(chimes[0],.25f);
        if(command>0&&command<=16){
            SendCustomNetworkEvent(NetworkEventTarget.Owner,nameof(Change),command);
        }else if(command==20||command==21){
            int k=command-20;
            if(record==k&&player.isPlaying){player.time=0;return;}
            record=k;player.clip=records[record];player.volume=volume;paused=false;player.Play();
        }else if(command==22){
            if(record<0){record=0;player.clip=records[0];player.Play();paused=false;}
            else if(paused){player.UnPause();paused=false;}else{player.Pause();paused=true;}
        }else if(command==23||command==24){
            volume=Mathf.Clamp(volume+(command==23?-.04f:.04f),0,.40f);player.volume=volume;
        }else if(command==25){
            quiet=!quiet;
            if(quiet)for(int i=0;i<count;i++)people[i].QuietNow();
        }else if(command==26){gentle=!gentle;}
        else if(command==27){mirror.SetActive(!mirror.activeSelf);}
        else if(command==28||command==29){
            var dest=command==28?exterior:interior;
            Networking.LocalPlayer.TeleportTo(dest.position,dest.rotation);
        }else if(command==30||command==31){
            if(count>0)selected=(selected+count+(command==30?-1:1))%count;
        }else if(command>=32&&command<=40&&count>0){
            people[selected].Ask(command-31,Vector3.zero);
        }else if(command==41){
            for(int i=0;i<count;i++)people[i].Ask(10,Vector3.zero);
        }else if(command==60){
            SendCustomNetworkEvent(NetworkEventTarget.All,nameof(Ring));
        }else if(command==61){water.Feed();}
        else if(command==62){water.Bubbles();}
        else if(command==63){
            for(int j=0;j<trinkets.Length;j++)trinkets[j].Recall();
        }else if(command==64){
            for(int j=0;j<pens.Length;j++)pens[j].ClearMe();
        }else if(command>=65&&command<=68){
            int i=command-65;if(i<pens.Length)pens[i].NextColour();
        }else if(command==69){
            for(int j=0;j<pens.Length;j++)pens[j].ReturnPen();
        }else if(command==70&&count>0){
            int near=Nearest(Networking.LocalPlayer.GetPosition()+Vector3.up*.6f,2.9f);
            if(near>=0)selected=near;
        }
        Labels();
    }
    [NetworkCallable(maxEventsPerSecond: 6)]
    public void Change(int command){
        if(!Networking.IsOwner(gameObject))return;
        if(command==1)count=Mathf.Max(0,count-1);
        else if(command==2)count=Mathf.Min(people.Length,count+1);
        else if(command==3)count=people.Length;
        else if(command==4)count=0;
        else if(command==5)resetId++;
        else if(command==6)count=3;
        else if(command>=10&&command<=13)daylight=command-10;
        else if(command==14)drizzle=!drizzle;
        else if(command==15)lamps=!lamps;
        else if(command==16){daylight=0;epoch=Networking.GetServerTimeInMilliseconds();}
        else return;
        Apply();RequestSerialization();
    }
    [NetworkCallable(maxEventsPerSecond: 2)]
    public void Ring(){water.Ring();service.PlayOneShot(chimes[1],.68f);}
}
