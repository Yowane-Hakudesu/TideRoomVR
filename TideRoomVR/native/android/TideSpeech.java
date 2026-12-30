package org.tideroom.cove;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.AssetManager;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.util.Base64;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Locale;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONObject;
import org.vosk.Model;
import org.vosk.Recognizer;

/** On-device push-to-talk and a scoped-storage bridge for the owner's VRM. */
public final class TideSpeech extends GodotPlugin {
    private static final int PERMISSION=8313, PICK=8314;
    private static final String DIGEST="c14879ff5c42501043896aae03ce971b2c11eee2e76106d47ee98741aa842ff5";
    private final ExecutorService worker=Executors.newSingleThreadExecutor();
    private final ConcurrentLinkedQueue<String> replies=new ConcurrentLinkedQueue<>();
    private final AtomicInteger generation=new AtomicInteger();
    private volatile boolean listening,closed,loading;
    private volatile AudioRecord mic;
    private volatile Model model;
    private volatile String imported="";
    public TideSpeech(Godot godot){super(godot);}
    @Override public String getPluginName(){return "TideSpeech";}
    @UsedByGodot public String pollMessage(){
        String s=replies.poll();
        return s==null?"":s;
    }
    private void warm(){
        if(model!=null){replies.offer("READY");return;}
        if(closed||loading)return;
        loading=true;
        final Activity activity=getActivity();
        worker.execute(()->{
            try{
                File cache=new File(activity.getFilesDir(),"speech-zh-022");
                File flag=new File(cache,"ready-v1");
                if(!flag.isFile()){
                    copyTree(activity.getAssets(),"cn022",cache);
                    flag.createNewFile();
                }
                model=new Model(cache.getAbsolutePath());
                replies.offer("READY");
            }catch(Throwable error){replies.offer("NOMODEL");}
            finally{loading=false;}
        });
    }
    private static void copyTree(AssetManager source,String name,File dest)throws IOException{
        String[] list=source.list(name);
        if(list!=null && list.length>0){
            if(!dest.isDirectory() && !dest.mkdirs())throw new IOException("No space");
            for(String id:list)copyTree(source,name+"/"+id,new File(dest,id));
            return;
        }
        try(InputStream in=source.open(name); FileOutputStream out=new FileOutputStream(dest)){
            byte[] data=new byte[131072];
            for(int n;(n=in.read(data))>0;)out.write(data,0,n);
        }
    }
    @UsedByGodot public void command(String code){
        if(closed)return;
        switch(code){
            case "W": warm();break;
            case "P": press();break;
            case "R": stop(false);break;
            case "C": stop(true);break;
            case "Q": stop(true);break;
        }
    }
    private void press(){
        if(model==null){warm();return;}
        final Activity a=getActivity();
        if(a==null){replies.offer("NOINPUT");return;}
        if(a.checkSelfPermission(Manifest.permission.RECORD_AUDIO)!=PackageManager.PERMISSION_GRANTED){
            replies.offer("REQUEST");
            runOnUiThread(()->a.requestPermissions(new String[]{Manifest.permission.RECORD_AUDIO},PERMISSION));
            return;
        }
        if(listening)return;
        int token=generation.incrementAndGet();
        listening=true;
        worker.execute(()->record(token));
    }
    private void stop(boolean cancel){
        if(cancel)generation.incrementAndGet();
        listening=false;
        AudioRecord r=mic;
        if(r!=null){
            try{if(r.getRecordingState()==AudioRecord.RECORDSTATE_RECORDING)r.stop();}
            catch(RuntimeException ignored){}
        }
    }
    private void record(int token){
        byte[] audio=new byte[16000*2*16];
        int at=0;
        AudioRecord current=null;
        boolean success=false;
        try{
            if(!listening || token!=generation.get()){if(token==generation.get())replies.offer("TXT:");return;}
            int size=AudioRecord.getMinBufferSize(16000,AudioFormat.CHANNEL_IN_MONO,AudioFormat.ENCODING_PCM_16BIT);
            if(size<0)throw new IllegalStateException("audio");
            current=new AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION,16000,
                AudioFormat.CHANNEL_IN_MONO,AudioFormat.ENCODING_PCM_16BIT,Math.max(size*2,8192));
            if(current.getState()!=AudioRecord.STATE_INITIALIZED)throw new IllegalStateException("input");
            mic=current;
            if(listening && token==generation.get()){
                current.startRecording();
                replies.offer("MIC");
                while(listening && token==generation.get() && at<audio.length){
                    int n=current.read(audio,at,Math.min(1024,audio.length-at));
                    if(n<0 && listening)throw new IOException("read");
                    if(n<=0)break;
                    at+=n;
                }
            }
            success=true;
        }catch(Throwable e){if(token==generation.get())replies.offer("NOINPUT");}
        finally{
            if(token==generation.get())listening=false;
            mic=null;
            if(current!=null){
                try{if(current.getRecordingState()==AudioRecord.RECORDSTATE_RECORDING)current.stop();}catch(Throwable ignored){}
                current.release();
            }
        }
        if(!success || closed || token!=generation.get())return;
        if(at<4000){replies.offer("TXT:");return;}
        try(Recognizer recognizer=new Recognizer(model,16000.f)){
            recognizer.acceptWaveForm(audio,at);
            String raw=new JSONObject(recognizer.getFinalResult()).optString("text","").replace(" ","");
            if(token==generation.get())replies.offer("TXT:"+Base64.encodeToString(raw.getBytes(StandardCharsets.UTF_8),Base64.NO_WRAP));
        }catch(Throwable e){if(token==generation.get())replies.offer("FAIL");}
        finally{java.util.Arrays.fill(audio,(byte)0);}
    }
    @Override public void onMainRequestPermissionsResult(int id,String[] permissions,int[] grants){
        if(id==PERMISSION)replies.offer(grants.length>0 && grants[0]==PackageManager.PERMISSION_GRANTED?"GRANTED":"DENIED");
    }
    // No shared storage permission. Accept only the supplied model's exact uncompressed bytes.
    @UsedByGodot public String photoFolder(){
        Activity a=getActivity();
        if(a==null)return "";
        File dest=a.getExternalFilesDir("Photos");
        return dest==null?"":dest.getAbsolutePath();
    }
    // This optional file is written only when the player chooses "Send API settings"
    // in their local USB utility. No keys are embedded in the application.
    @UsedByGodot public String profileFolder(){
        Activity a=getActivity();
        if(a==null)return "";
        File dir=a.getExternalFilesDir(null);
        return dir==null?"":dir.getAbsolutePath();
    }
    @UsedByGodot public String privateBlue(){
        Activity activity=getActivity();
        if(activity==null)return "";
        File own=new File(activity.getFilesDir(),"Blue.vrm");
        if(own.isFile() && own.length()==18480432)return own.getAbsolutePath();
        File external=activity.getExternalFilesDir(null);
        if(external==null)return "";
        File incoming=new File(external,"Blue.vrm");
        if(!incoming.isFile() || incoming.length()!=18480432)return "";
        try{return ingest(new FileInputStream(incoming),own);}
        catch(Exception ex){return "";}
    }
    private String ingest(InputStream src,File target)throws Exception{
        if(src==null)return "";
        File tmp=new File(target.getParentFile(),"Blue.incoming");
        MessageDigest sum=MessageDigest.getInstance("SHA-256");
        int total=0;
        try(InputStream in=src;FileOutputStream out=new FileOutputStream(tmp)){
            byte[] buf=new byte[65536];
            for(int n;(n=in.read(buf))>0;){
                total+=n;
                if(total>18480432)break;
                sum.update(buf,0,n);
                out.write(buf,0,n);
            }
        }
        StringBuilder hex=new StringBuilder();
        for(byte b:sum.digest())hex.append(String.format(Locale.ROOT,"%02x",b&255));
        if(total!=18480432 || !DIGEST.equals(hex.toString())){tmp.delete();return "";}
        if(tmp.renameTo(target))return target.getAbsolutePath();
        tmp.delete();return "";
    }
    @UsedByGodot public void pickBlue(){
        runOnUiThread(()->{
            try{
                Intent doc=new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*");
                doc.addCategory(Intent.CATEGORY_OPENABLE);
                getActivity().startActivityForResult(doc,PICK);
            }catch(Exception e){imported="unavailable";}
        });
    }
    @Override public void onMainActivityResult(int id,int code,Intent data){
        if(id!=PICK || closed)return;
        if(code!=Activity.RESULT_OK||data==null||data.getData()==null){imported="cancel";return;}
        final Activity active=getActivity();
        worker.execute(()->{
            try{
                String path=ingest(active.getContentResolver().openInputStream(data.getData()),new File(active.getFilesDir(),"Blue.vrm"));
                imported=path.length()>0?path:"wrong";
            }catch(Exception e){imported="wrong";}
        });
    }
    @UsedByGodot public String importResult(){String v=imported;if(v.length()>0)imported="";return v;}
    private synchronized void cleanup(){
        if(closed)return;
        closed=true;
        stop(true);
        worker.execute(()->{if(model!=null){model.close();model=null;}});
        worker.shutdown();
    }
    @Override public void onMainPause(){stop(true);}
    @Override public void onGodotTerminating(){cleanup();}
    @Override public void onMainDestroy(){cleanup();}
}

