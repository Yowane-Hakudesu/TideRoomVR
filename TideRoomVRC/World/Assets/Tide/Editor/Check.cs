#define TIDE_WORLD
// Tide Room. Editor-only, no account, network or publication operations.
using System;
using System.Linq;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using VRC.Core;
#if TIDE_WORLD
using UdonSharp.Compiler;
using VRC.Udon;
using VRC.SDK3.Components;
using TMPro;
#endif
namespace TideArchive {
public static class Check {
    static void Need(bool ok,string info) {
        if(!ok) throw new InvalidDataException("Tide Room: "+info);
    }
    [MenuItem("Tide Room/Verify restored scene")]
    public static void Run() {
#if TIDE_WORLD
        const string source="Assets/TideRoom.unity";
        const string id="wrld_26315ab3-8f29-4cf7-8ef4-16cd685120eb";
        Need(AssetDatabase.GUIDToAssetPath("fe393ace9b354375a9cb14cdbbc28be4").Length>0,"Use Window > TextMeshPro > Import TMP Essential Resources first, then run again.");
        UdonSharpCompilerV1.CompileSync();
#else
        const string source="Assets/Mio.unity";
        const string id="avtr_64b53ad5-6a19-475b-b579-031d29c5a41b";
#endif
        if (!Application.isBatchMode&&!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo())return;
        var scene=EditorSceneManager.OpenScene(source);
        var nodes=scene.GetRootGameObjects().SelectMany(g=>g.GetComponentsInChildren<Transform>(true)).ToArray();
        int missing=nodes.Sum(n=>GameObjectUtility.GetMonoBehavioursWithMissingScriptCount(n.gameObject));
        Need(missing==0,"Missing MonoBehaviours: "+missing);
        var pipe=nodes.Select(t=>t.GetComponent<PipelineManager>()).Where(c=>c).Single();
        Need(pipe.blueprintId==id,"Check linked VRChat entry. Do not create a duplicate.");
        var skins=nodes.Select(t=>t.GetComponent<SkinnedMeshRenderer>()).Where(c=>c).ToArray();
        Need(skins.All(r=>r.sharedMesh&&r.bones.All(b=>b)),"Missing skinned mesh or joint");
        var renderers=nodes.Select(t=>t.GetComponent<Renderer>()).Where(r=>r).ToArray();
        int incomplete=renderers.Count(r=>r.sharedMaterials.Any(m=>!m||!m.shader||m.shader.name=="Hidden/InternalErrorShader"));
        Need(incomplete==0,"Missing material or shader: "+incomplete);
        int shapes=skins.Max(s=>s.sharedMesh.blendShapeCount);
        string report=source+" | objects="+nodes.Length+" renderers="+renderers.Length+" skins="+skins.Length+" maxShapes="+shapes+" missingScripts="+missing;
#if TIDE_WORLD
        var u=nodes.SelectMany(t=>t.GetComponents<UdonBehaviour>()).ToArray();
        int assigned=u.Count(b=>b.programSource&&b.programSource.SerializedProgramAsset);
        int live=u.Count(b=>b.programSource&&b.programSource.SerializedProgramAsset&&b.programSource.SerializedProgramAsset.RetrieveProgram()!=null);
        var a=AssetDatabase.FindAssets("t:AnimationClip",new[]{"Assets/Tide/Generated/Acting"});
        var s=AssetDatabase.LoadAssetAtPath<TMP_FontAsset>("Assets/Tide/Generated/Type/Harbour SDF.asset");
        var sounds=AssetDatabase.FindAssets("t:AudioClip",new[]{"Assets/Tide/Audio"});
        report+=" Udon="+u.Length+" assigned="+assigned+" live="+live+" actions="+a.Length+" sounds="+sounds.Length;
        Debug.Log("TIDE-CHECK "+report);
        Need(s&&s.material&&s.material.shader&&s.HasCharacter('鲸')&&s.HasCharacter('潮'),"Chinese glyphs");
        Need(skins.Length>=20&&shapes>=100&&a.Length==58&&sounds.Length==30,"Guests, actions or sounds");
        Need(live>=140&&live==u.Length&&assigned==live,"Recompile all UdonSharp programs and re-open");
#else
        var d=nodes.Select(n=>n.GetComponent<VRC.SDK3.Avatars.Components.VRCAvatarDescriptor>()).Where(v=>v).Single();
        var animator=d.GetComponent<Animator>();
        int bones=skins.Max(s=>s.bones.Length);
        report+=" humanoid="+(animator&&animator.isHuman)+" bones="+bones+" visemes="+d.VisemeBlendShapes.Length;
        Debug.Log("TIDE-CHECK "+report);
        Need(d.expressionsMenu&&d.expressionParameters&&animator&&animator.isHuman,"Expression menus or humanoid avatar");
        Need(skins.Length==2&&shapes>=120&&bones>=50&&d.VisemeBlendShapes.Length==15,"Face, joints or visemes");
        Need(d.VisemeBlendShapes.All(s=>d.VisemeSkinnedMesh.sharedMesh.GetBlendShapeIndex(s)>=0),"Missing visemes");
#endif
        Debug.Log("TIDE-PASS "+report);
    }
}
}
