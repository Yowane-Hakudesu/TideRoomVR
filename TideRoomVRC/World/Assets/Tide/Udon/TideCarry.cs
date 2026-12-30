using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using VRC.SDK3.Components;
[UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
public class TideCarry:UdonSharpBehaviour {
    public TideResident mind;
    public VRCPickup pickup;
    private Vector3 prev,oldV,currentV,spin;
    private Quaternion pose;
    private float start;
    private bool carrying;
    public override void OnPickup(){
        if(!Utilities.IsValid(Networking.LocalPlayer))return;
        if(!mind.alive){pickup.Drop();return;}
        if(!Networking.IsOwner(mind.gameObject))Networking.SetOwner(Networking.LocalPlayer,mind.gameObject);
        prev=transform.position;pose=transform.rotation;currentV=Vector3.zero;oldV=Vector3.zero;spin=Vector3.zero;carrying=true;start=Time.time;
        mind.Grab();
        mind.home.SelectPerson(mind.index);
    }
    public override void OnPickupUseDown(){mind.Ask(3,Vector3.zero);}
    public override void OnDrop(){
        if(!carrying)return;
        carrying=false;
        if(!Networking.IsOwner(gameObject))return;
        Vector3 release=currentV*.76f+oldV*.24f;
        if(Time.time-start<.112f)release=Vector3.zero;
        mind.DropBody(release,spin);
    }
    public override void OnOwnershipTransferred(VRCPlayerApi player){
        if(Utilities.IsValid(player)&&player.isLocal&&mind.alive&&!Networking.IsOwner(mind.gameObject))
            Networking.SetOwner(player,mind.gameObject);
        if(!Networking.IsOwner(gameObject))carrying=false;
    }
    private void LateUpdate(){
        if(!carrying||!pickup.IsHeld)return;
        float dt=Mathf.Clamp(Time.deltaTime,.005f,.06f);
        Vector3 d=transform.position-prev;
        if(d.sqrMagnitude<.49f){
            Vector3 v=Vector3.ClampMagnitude(d/dt,9.5f);
            oldV=Vector3.Lerp(oldV,currentV,1-Mathf.Exp(-dt*15));
            currentV=Vector3.Lerp(currentV,v,1-Mathf.Exp(-dt*34));
            Quaternion q=transform.rotation*Quaternion.Inverse(pose);
            Vector3 omega=new Vector3(q.x,q.y,q.z)*Mathf.Sign(q.w)*(2/dt);
            spin=Vector3.Lerp(spin,Vector3.ClampMagnitude(omega,10),1-Mathf.Exp(-dt*17));
        }else{currentV=Vector3.zero;oldV=Vector3.zero;}
        prev=transform.position;pose=transform.rotation;
    }
    public void OnCollisionEnter(Collision other){
        if(mind.alive&&mind.condition==2)mind.Land(other.relativeVelocity.magnitude);
    }
}
