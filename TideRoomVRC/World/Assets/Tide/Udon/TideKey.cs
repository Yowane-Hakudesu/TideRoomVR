using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
[UdonBehaviourSyncMode(BehaviourSyncMode.None)]
public class TideKey:UdonSharpBehaviour {
    public TideHouse home;
    public int code;
    public int seat=-1;
    public override void OnStationEntered(VRCPlayerApi p){
        if(seat<0)return;
        home.occupied[seat]=true;
        for(int i=0;i<home.count;i++)home.people[i].OfferSeat(seat);
    }
    public override void OnStationExited(VRCPlayerApi p){
        if(seat>=0)home.occupied[seat]=false;
    }
    public Transform cap;
    public Vector3 rest;
    public Vector2 halfSize;
    private float pressed=-20;
    private bool touching;
    public override void Interact(){
        if(Time.time-pressed<.25f||!Utilities.IsValid(Networking.LocalPlayer))return;
        pressed=Time.time;
        if(code==-1){Networking.LocalPlayer.UseAttachedStation();return;}
        if(code==-2){Networking.LocalPlayer.TeleportTo(home.interior.position,home.interior.rotation);return;}
        if(Utilities.IsValid(cap)){cap.localPosition=rest+Vector3.forward*.009f;SendCustomEventDelayedSeconds(nameof(Release),.146f);}
        home.Poke(code);
    }
    public void Release(){if(Utilities.IsValid(cap))cap.localPosition=rest;}
    public void Finger(Vector3 left,Vector3 right){
        bool inside=Contact(left)||Contact(right);
        if(inside&&!touching&&Time.time-pressed>.41f)Interact();
        touching=inside;
    }
    private bool Contact(Vector3 a){
        Vector3 p=transform.InverseTransformPoint(a);
        return Mathf.Abs(p.x)<halfSize.x&&Mathf.Abs(p.y)<halfSize.y&&p.z>-.055f&&p.z<.016f;
    }
}
