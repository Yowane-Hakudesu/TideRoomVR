using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using VRC.SDK3.Components;
using VRC.Udon.Common.Interfaces;
using VRC.SDK3.UdonNetworkCalling;
[UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
public class TidePen:UdonSharpBehaviour {
    public TideStroke[] paper;
    public VRCPickup pickup;
    public VRCObjectSync links;
    public Transform nib;
    public MeshRenderer swatch;
    public Material[] inks;
    public int hue;
    private bool drawing;
    private Vector3 last;
    private int cursor=-1;
    private float tick;
    private float resetAt;
    private void NewStroke(Vector3 p){
        cursor=(cursor+1)%paper.Length;
        paper[cursor].StartLine(hue,p);last=p;
    }
    public void NextColour(){
        hue=(hue+1)%inks.Length;
        swatch.sharedMaterial=inks[hue];
    }
    public override void OnPickupUseDown(){
        if(drawing||!pickup.IsHeld)return;
        NewStroke(nib.position);drawing=true;
    }
    public override void OnPickupUseUp(){Finish();}
    public override void OnDrop(){Finish();}
    public void Finish(){
        if(!drawing)return;
        drawing=false;paper[cursor].CloseLine();
    }
    public void ClearMe(){
        if(pickup.IsHeld&&!Networking.IsOwner(gameObject))return;
        Finish();
        for(int i=0;i<paper.Length;i++)paper[i].Erase();
        cursor=-1;
    }
    public void ReturnPen(){
        if(pickup.IsHeld)return;
        if(Networking.IsOwner(gameObject))DockPen();
        else SendCustomNetworkEvent(NetworkEventTarget.Owner,nameof(DockPen));
    }
    [NetworkCallable(maxEventsPerSecond:2)]
    public void DockPen(){
        if(!pickup.IsHeld&&Networking.IsOwner(gameObject))links.Respawn();
    }
    private void LateUpdate(){
        if(!drawing){
            if(Time.time>resetAt){
                resetAt=Time.time+1.16f;
                if(!pickup.IsHeld&&transform.position.y<-.75f&&Networking.IsOwner(gameObject))DockPen();
            }
            return;
        }
        if(!pickup.IsHeld||!Networking.IsOwner(gameObject)){Finish();return;}
        if(Time.time<tick)return;
        tick=Time.time+.015f;
        Vector3 p=nib.position;float delta=(p-last).sqrMagnitude;
        if(delta<.000077f)return;
        if(delta>.31f){Finish();return;}
        if(paper[cursor].points>=paper[cursor].path.Length){paper[cursor].CloseLine();NewStroke(last);}
        paper[cursor].Push(p);last=p;
    }
}
