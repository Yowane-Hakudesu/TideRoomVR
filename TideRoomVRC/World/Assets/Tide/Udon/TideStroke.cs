using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
[UdonBehaviourSyncMode(BehaviourSyncMode.Manual)]
public class TideStroke:UdonSharpBehaviour {
    public LineRenderer ink;
    public Color[] colours;
    [UdonSynced]public Vector3[] path=new Vector3[72];
    [UdonSynced]public int points;
    [UdonSynced]public int hue;
    private float syncAt;
    public void Take(){
        if(Utilities.IsValid(Networking.LocalPlayer)&&!Networking.IsOwner(gameObject))Networking.SetOwner(Networking.LocalPlayer,gameObject);
    }
    private void Dye(){
        int value=Mathf.Clamp(hue,0,colours.Length-1);
        ink.startColor=colours[value];ink.endColor=colours[value];
    }
    public void StartLine(int pick,Vector3 p){
        Take();points=1;hue=pick;Dye();
        path[0]=p;ink.positionCount=1;ink.SetPosition(0,p);
        syncAt=Time.time+.14f;
    }
    public void Push(Vector3 p){
        if(points>=path.Length||points<1||!Networking.IsOwner(gameObject))return;
        path[points]=p;ink.positionCount=points+1;ink.SetPosition(points,p);points++;
        if(Time.time>syncAt&&!Networking.IsClogged){syncAt=Time.time+.24f;RequestSerialization();}
    }
    public void CloseLine(){
        if(!Networking.IsOwner(gameObject))return;
        if(points==1){path[1]=path[0]+Vector3.up*.0017f;points=2;ink.positionCount=2;ink.SetPosition(1,path[1]);}
        RequestSerialization();
    }
    public void Erase(){
        if(points==0)return;
        Take();points=0;ink.positionCount=0;RequestSerialization();
    }
    public override void OnDeserialization(){
        points=Mathf.Clamp(points,0,path.Length);Dye();
        ink.positionCount=points;
        for(int i=0;i<points;i++)ink.SetPosition(i,path[i]);
    }
}
