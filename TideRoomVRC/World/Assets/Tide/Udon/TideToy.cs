using UdonSharp;
using UnityEngine;
using VRC.SDKBase;
using VRC.SDK3.Components;
using VRC.Udon.Common.Interfaces;
using VRC.SDK3.UdonNetworkCalling;
[UdonBehaviourSyncMode(BehaviourSyncMode.NoVariableSync)]
public class TideToy:UdonSharpBehaviour {
    public TideHouse home;
    public VRCPickup pickup;
    public VRCObjectSync links;
    public Rigidbody body;
    public AudioSource sound;
    public ParticleSystem mist;
    public int gift;
    public int effect;
    private float nextCheck,nextUse,thump;
    public void Recall(){
        if(pickup.IsHeld)return;
        if(Networking.IsOwner(gameObject))Place();
        else SendCustomNetworkEvent(NetworkEventTarget.Owner,nameof(Place));
    }
    [NetworkCallable(maxEventsPerSecond:2)]
    public void Place(){
        if(!Networking.IsOwner(gameObject)||pickup.IsHeld)return;
        links.Respawn();
        if(!body.isKinematic){body.velocity=Vector3.zero;body.angularVelocity=Vector3.zero;}
    }
    public override void OnPickupUseDown(){
        if(Time.time<nextUse)return;
        nextUse=Time.time+.43f;
        int who=home.Nearest(transform.position,1.17f);
        if(who>=0){home.SelectPerson(who);home.people[who].Ask(gift,Vector3.zero);}
        SendCustomNetworkEvent(NetworkEventTarget.All,nameof(Splash));
    }
    [NetworkCallable(maxEventsPerSecond:3)]
    public void Splash(){
        if(Utilities.IsValid(sound))sound.Play();
        if(Utilities.IsValid(mist))mist.Play();
        if(effect==2&&transform.position.x< -4.6f&&transform.position.z<-.65f)home.water.Feed();
    }
    public void OnCollisionEnter(Collision other){
        if(Time.time<thump||Time.timeSinceLevelLoad<2.25f||pickup.IsHeld)return;
        float speed=other.relativeVelocity.magnitude;
        if(speed<1.12f)return;
        thump=Time.time+.23f;
        sound.PlayOneShot(home.chimes[2],Mathf.Min(speed*.14f,.78f));
        if(gift==17&&Networking.IsOwner(gameObject)){
            int who=home.Nearest(transform.position,.739f);
            if(who>=0)home.people[who].Ask(17,Vector3.zero);
        }
    }
    private void Update(){
        if(Time.time<nextCheck)return;
        nextCheck=Time.time+1.08f;
        if(pickup.IsHeld||!Networking.IsOwner(gameObject))return;
        Vector3 p=transform.position;
        if(p.y<-.95f||p.z>9.67f||p.z< -5.79f||Mathf.Abs(p.x)>7.58f)Place();
    }
}
