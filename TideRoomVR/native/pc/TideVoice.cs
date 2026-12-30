// Tide Room. Windows helper. No network or persistent audio data.
// stdin: P = push, R = release, C = cancel, Q = shutdown, B = sanity check (silence).
// stdout: newline framed ASCII, optional base64 UTF-8 payload.
using System;
using System.IO;
using System.Text;
using System.Runtime.InteropServices;
using System.Threading;
using System.Diagnostics;
using System.Web.Script.Serialization;

internal sealed class InputWave : IDisposable {
    [StructLayout(LayoutKind.Sequential, Pack=2)]
    struct Format { public ushort tag, channels; public uint rate, rateBytes; public ushort align, bits, extra; }
    [StructLayout(LayoutKind.Sequential)]
    struct Header { public IntPtr samples; public uint size, written; public IntPtr user; public uint flags, loops; public IntPtr next, reserved; }
    [DllImport("winmm.dll")] static extern uint waveInOpen(out IntPtr device,uint which,ref Format fmt,IntPtr callback,IntPtr instance,uint flags);
    [DllImport("winmm.dll")] static extern uint waveInClose(IntPtr device);
    [DllImport("winmm.dll")] static extern uint waveInPrepareHeader(IntPtr device,IntPtr header,int size);
    [DllImport("winmm.dll")] static extern uint waveInUnprepareHeader(IntPtr device,IntPtr header,int size);
    [DllImport("winmm.dll")] static extern uint waveInAddBuffer(IntPtr device,IntPtr header,int size);
    [DllImport("winmm.dll")] static extern uint waveInStart(IntPtr device);
    [DllImport("winmm.dll")] static extern uint waveInStop(IntPtr device);
    [DllImport("winmm.dll")] static extern uint waveInReset(IntPtr device);
    const int Limit=32000*16;
    IntPtr device=IntPtr.Zero, pcm=IntPtr.Zero, header=IntPtr.Zero;
    readonly int n=Marshal.SizeOf(typeof(Header));
    bool prepared=false;
    static void Check(uint error) { if(error!=0)throw new IOException("audio"); }
    public void Begin() {
        Format f=new Format{tag=1,channels=1,rate=16000,rateBytes=32000,align=2,bits=16,extra=0};
        Check(waveInOpen(out device,0xFFFFFFFF,ref f,IntPtr.Zero,IntPtr.Zero,0));
        header=Marshal.AllocHGlobal(n);
        pcm=Marshal.AllocHGlobal(Limit);
        var h=new Header{samples=pcm,size=Limit};
        Marshal.StructureToPtr(h,header,false);
        Check(waveInPrepareHeader(device,header,n));
        prepared=true;
        Check(waveInAddBuffer(device,header,n));
        Check(waveInStart(device));
    }
    public byte[] End() {
        if(device==IntPtr.Zero)return new byte[0];
        waveInStop(device);
        waveInReset(device);
        var h=(Header)Marshal.PtrToStructure(header,typeof(Header));
        int count=(int)Math.Min(h.written,Limit);
        byte[] bytes=new byte[count & ~1];
        if(bytes.Length>0)Marshal.Copy(pcm,bytes,0,bytes.Length);
        return bytes;
    }
    public void Dispose(){
        if(device!=IntPtr.Zero){
            waveInReset(device);
            if(prepared)waveInUnprepareHeader(device,header,n);
            waveInClose(device);
            device=IntPtr.Zero;
        }
        if(header!=IntPtr.Zero){Marshal.FreeHGlobal(header);header=IntPtr.Zero;}
        if(pcm!=IntPtr.Zero){Marshal.FreeHGlobal(pcm);pcm=IntPtr.Zero;}
    }
}
static class TideVoice {
    const CallingConvention C=CallingConvention.Cdecl;
    [DllImport("libvosk.dll",CallingConvention=C)] static extern void vosk_set_log_level(int n);
    [DllImport("libvosk.dll",CallingConvention=C)] static extern IntPtr vosk_model_new(string path);
    [DllImport("libvosk.dll",CallingConvention=C)] static extern void vosk_model_free(IntPtr model);
    [DllImport("libvosk.dll",CallingConvention=C)] static extern IntPtr vosk_recognizer_new(IntPtr model,float rate);
    [DllImport("libvosk.dll",CallingConvention=C)] static extern void vosk_recognizer_free(IntPtr r);
    [DllImport("libvosk.dll",CallingConvention=C)] static extern int vosk_recognizer_accept_waveform(IntPtr r,byte[] data,int size);
    [DllImport("libvosk.dll",CallingConvention=C)] static extern IntPtr vosk_recognizer_final_result(IntPtr r);
    static IntPtr model;
    static InputWave wave;
    static Timer timer;
    static readonly object gate=new object();
    static Stream output;
    static void Send(string state) {
        byte[] b=Encoding.ASCII.GetBytes(state+"\n");
        lock(output){output.Write(b,0,b.Length);output.Flush();}
    }
    static void Discard(){
        if(timer!=null){timer.Dispose();timer=null;}
        if(wave!=null){wave.Dispose();wave=null;}
    }
    static void Push() {
        lock(gate){
            if(wave!=null)return;
            wave=new InputWave();
            try{
                wave.Begin();
                var expected=wave;
                timer=new Timer(delegate(object _){
                    lock(gate){
                        if(wave!=expected)return;
                        Discard();
                        try{Send("TIME");}catch{}
                    }
                },null,16100,Timeout.Infinite);
                Send("MIC");
            }catch{Discard();Send("NOINPUT");}
        }
    }
    static string Recognize(byte[] buf){
        if(buf.Length<4000)return "";
        IntPtr r=vosk_recognizer_new(model,16000);
        if(r==IntPtr.Zero)throw new Exception("recognizer");
        try{
            if(vosk_recognizer_accept_waveform(r,buf,buf.Length)<0)throw new Exception("pcm");
            IntPtr p=vosk_recognizer_final_result(r);
            int len=0;
            while(len<65535 && Marshal.ReadByte(p,len)!=0)len++;
            byte[] b=new byte[len];
            Marshal.Copy(p,b,0,len);
            var result=new JavaScriptSerializer().Deserialize<System.Collections.Generic.Dictionary<string,object>>(Encoding.UTF8.GetString(b));
            return result.ContainsKey("text")?(Convert.ToString(result["text"])??"").Replace(" ",""):"";
        } finally{vosk_recognizer_free(r);}
    }
    static void ProcessAudio(byte[] data) {
        try{
            var answer=Recognize(data);
            Send("TXT:"+Convert.ToBase64String(Encoding.UTF8.GetBytes(answer)));
        }catch{Send("FAIL");}
        finally{Array.Clear(data,0,data.Length);}
    }
    static void Release() {
        byte[] data;
        lock(gate){
            if(wave==null)return;
            try{data=wave.End();}
            finally{Discard();}
        }
        ProcessAudio(data);
    }
    static byte[] TestWav(string path){
        using(var reader=new BinaryReader(File.OpenRead(path))){
            if(reader.ReadUInt32()!=0x46464952)throw new Exception("RIFF required");
            reader.ReadInt32();reader.ReadInt32();
            while(reader.BaseStream.Position+8<=reader.BaseStream.Length){
                uint code=reader.ReadUInt32();
                int length=reader.ReadInt32();
                if(code==0x61746164)return reader.ReadBytes(Math.Min(length,32000*16));
                reader.BaseStream.Position+=length+(length&1);
            }
        }
        throw new Exception("No data");
    }
    static int Main(string[] args){
        var exe=AppDomain.CurrentDomain.BaseDirectory;
        Directory.SetCurrentDirectory(exe);
        output=Console.OpenStandardOutput();
        try{
            vosk_set_log_level(-1);
            model=vosk_model_new("model");
            if(model==IntPtr.Zero){Send("NOMODEL");return 2;}
            if(args.Length>1 && args[0]=="--verify"){
                for(int i=1;i<args.Length;i++)ProcessAudio(TestWav(args[i]));
                return 0;
            }
            Send("READY");
            using(var input=new StreamReader(Console.OpenStandardInput(),Encoding.ASCII,false,512)){
                string s;
                while((s=input.ReadLine())!=null && s!="Q"){
                    if(s=="P")Push();
                    else if(s=="R")Release();
                    else if(s=="C"){lock(gate){Discard();}}
                    else if(s=="B")ProcessAudio(new byte[16000]);
                }
            }
            return 0;
        }catch{try{Send("FAIL");}catch{}return 1;}
        finally{
            lock(gate){Discard();}
            if(model!=IntPtr.Zero)vosk_model_free(model);
        }
    }
}

