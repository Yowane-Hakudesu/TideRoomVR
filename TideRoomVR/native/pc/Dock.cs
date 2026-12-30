// 潮声小筑 / Tide Room. Local Windows helper, never runs ADB on startup.
// .NET Framework 4.8. The device ID is supplied by the USB list, never by a shell.
using System;
using System.IO;
using System.IO.Compression;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace Tide {
internal static class Library {
    internal static readonly string Base=Path.GetFullPath(AppDomain.CurrentDomain.BaseDirectory);
    internal static readonly string Home=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),"TideRoomVR");
    internal static readonly string Photos=Path.Combine(Home,"Photos");
    internal static readonly string Profile=Path.Combine(Home,"assistant.cfg");
    internal static readonly string Blue=Path.Combine(Home,"Blue.vrm");
    internal static readonly string PC=Find("build/PC/TideRoom.exe","TideRoom.exe","../PC/TideRoom.exe");
    internal static readonly string Pico=Find("build/PICO/TideRoom.apk","TideRoom.apk","../PICO/TideRoom.apk");
    internal static string Adb;
    internal const string DeviceFolder="/sdcard/Android/data/org.tideroom.cove/files";
    const string Hash="c14879ff5c42501043896aae03ce971b2c11eee2e76106d47ee98741aa842ff5";
    internal static string Find(params string[] files) {
        foreach(string f in files){var p=Path.GetFullPath(Path.Combine(Base,f));if(File.Exists(p))return p;}
        return "";
    }
    internal static string FindBridge(){
        var local=Find("dev/android/sdk/platform-tools/adb.exe","../../dev/android/sdk/platform-tools/adb.exe","platform-tools/adb.exe");
        if(local!="")return local;
        foreach(string env in new[]{"ANDROID_HOME","ANDROID_SDK_ROOT","LOCALAPPDATA"}){
            string dir=Environment.GetEnvironmentVariable(env);
            if(String.IsNullOrWhiteSpace(dir))continue;
            string file=Path.Combine(dir,env=="LOCALAPPDATA"?"Android/sdk/platform-tools/adb.exe":"platform-tools/adb.exe");
            if(File.Exists(file))return file;
        }
        foreach(string dir in (Environment.GetEnvironmentVariable("PATH")??"").Split(';')){
            try{
                string p=dir.Trim().Trim('"');
                if(p.Length>2 && Path.IsPathRooted(p)&&File.Exists(Path.Combine(p,"adb.exe")))return Path.Combine(p,"adb.exe");
            }catch{}
        }
        return "";
    }
    internal static string Quoted(string path){
        if(path.Contains("\"")||path.IndexOfAny(new[]{'\n','\r'})>=0)throw new Exception("文件名不受支持。");
        return "\""+path+"\"";
    }
    internal static string Call(string device,string operation,int wait=120000) {
        if(!File.Exists(Adb))throw new Exception("先选择 Android 平台工具中的 adb.exe。");
        if(device!=""&&!Regex.IsMatch(device,@"^[a-zA-Z0-9_.:\-]{1,118}$"))throw new Exception("设备编号无效，请重新连接。");
        var psi=new ProcessStartInfo(Adb,(device==""?"":"-s "+Quoted(device)+" ")+operation);
        psi.UseShellExecute=false;psi.CreateNoWindow=true;psi.RedirectStandardOutput=true;psi.RedirectStandardError=true;
        psi.StandardOutputEncoding=Encoding.UTF8;psi.StandardErrorEncoding=Encoding.UTF8;
        using(var proc=Process.Start(psi)){
            var stdout=proc.StandardOutput.ReadToEndAsync();var stderr=proc.StandardError.ReadToEndAsync();
            if(!proc.WaitForExit(wait)){
                try{proc.Kill();}catch{}
                throw new Exception("设备暂未响应。请保持 USB 连接，检查头显里的授权提示。");
            }
            string text=stdout.Result.Trim(),error=stderr.Result.Trim();
            if(proc.ExitCode!=0){
                var line=(error+" "+text).Trim();
                if(line.Contains("unauthorized"))throw new Exception("请在头显里允许这台电脑进行 USB 调试，再刷新。");
                if(line.Contains("UPDATE_INCOMPATIBLE"))throw new Exception("已装版本的签名不同。请先备份存档，本工具不会卸载应用。");
                if(line.Contains("INSUFFICIENT_STORAGE"))throw new Exception("头显剩余空间不足，请腾出空间再试。");
                if(line.Contains("No such file"))throw new Exception("暂未找到这个目录。请先在头显里运行游戏或拍一张照片。");
                if(line.Contains("Permission denied"))throw new Exception("设备不允许写入。请先运行一次游戏，或在游戏内手动导入。");
                throw new Exception(line.Length>176?line.Substring(0,176):line);
            }
            return text;
        }
    }
    internal static List<string> PickDevices(string output,out string status){
        List<string> list=new List<string>();bool waiting=false,offline=false;
        foreach(string line in output.Split('\n')){
            Match row=Regex.Match(line.Trim(),@"^([a-zA-Z0-9_.:\-]{1,118})\s+(device|unauthorized|offline)(?:\s+|$)");
            if(!row.Success)continue;
            string state=row.Groups[2].Value;
            if(state=="unauthorized")waiting=true;
            if(state=="offline")offline=true;
            if(state=="device")list.Add(row.Groups[1].Value);
        }
        status=list.Count>0?"找到 "+list.Count+" 台已授权设备。请核对上方编号后操作。":waiting?"请在头显里允许 USB 调试，再点刷新设备。":offline?"设备离线。请唤醒头显，检查数据线后再刷新。":"暂未找到设备。请用数据线连接，打开头显里的 USB 调试。";
        return list;
    }
    internal static bool Valid(byte[] b){
        if(b==null||b.Length!=18480432)return false;
        using(SHA256 sha=SHA256.Create())return BitConverter.ToString(sha.ComputeHash(b)).Replace("-","").ToLowerInvariant()==Hash;
    }
    internal static byte[] Owned(string path){
        if(!File.Exists(path)||new FileInfo(path).Length>24000000)return null;
        if(Path.GetExtension(path).ToLowerInvariant()==".zip"){
            using(var z=ZipFile.OpenRead(path)){
                foreach(var file in z.Entries){
                    if(file.Length!=18480432||!file.FullName.EndsWith(".vrm",StringComparison.OrdinalIgnoreCase))continue;
                    using(Stream stream=file.Open())using(BinaryReader reader=new BinaryReader(stream)){
                        byte[] b=reader.ReadBytes(18480432);
                        if(Valid(b))return b;
                    }
                }
            }
            return null;
        }
        byte[] bytes=File.ReadAllBytes(path);
        return Valid(bytes)?bytes:null;
    }
    internal static string BuildProfile(string endpoint,string model,string token){
        endpoint=endpoint.Trim();model=model.Trim();token=token.Trim();
        Uri u;
        if(!Uri.TryCreate(endpoint,UriKind.Absolute,out u)||!(u.Scheme=="https" || (u.Scheme=="http"&&(u.Host=="localhost"||u.Host=="127.0.0.1"||u.Host=="[::1]")))||
            u.AbsolutePath.Length<2||u.Query.Length>0||u.Fragment.Length>0||u.UserInfo.Length>0||
            endpoint.Contains("@")||endpoint.Contains(" ")||endpoint.Length>600)
            throw new Exception("填写完整 HTTPS 对话地址。HTTP 只接受本机回环地址。");
        if(model.Length==0||model.Length>180)throw new Exception("请先填写模型名。");
        if(token.Length>4096)throw new Exception("密钥过长。");
        if(Regex.IsMatch(endpoint+model+token,"[\"\\\\\\x00-\\x1f]"))throw new Exception("地址、模型名或密钥中有不支持的字符。");
        return "[dialogue]\r\nendpoint=\""+endpoint+"\"\r\nmodel=\""+model+"\"\r\nsecret=\""+token+"\"\r\n";
    }
    internal static int BridgePort(string value){
        Uri u;
        if(!Uri.TryCreate(value.Trim(),UriKind.Absolute,out u)||u.Scheme!="http"||!String.IsNullOrEmpty(u.UserInfo))return 0;
        if(u.Host!="127.0.0.1"&&u.Host!="localhost"&&u.Host!="[::1]")return 0;
        return u.Port>=1024&&u.Port<=65535?u.Port:0;
    }
    internal static string Reverse(string device,int port){
        if(port<1024||port>65535)throw new Exception("请先填写电脑本机地址和端口，例如 127.0.0.1:11434。");
        string route="tcp:"+port;
        string rows=Call(device,"reverse --list");
        foreach(string row in rows.Split('\n')){
            string[] parts=Regex.Split(row.Trim(),@"\s+");
            if(parts.Length<2 || parts[parts.Length-2]!=route)continue;
            if(parts[parts.Length-1]!=route)throw new Exception("此头显端口已转到其他服务。请换端口，现有连接已保留。");
            return "USB 转发已就绪，电脑端口 "+port+"。请在游戏里测试连接。";
        }
        Call(device,"reverse --no-rebind "+route+" "+route);
        if(!Call(device,"reverse --list").Contains(route+" "+route))throw new Exception("未能确认 USB 转发，请重新连接后再试。");
        return "已连接电脑端口 "+port+"。请保持 USB 连接，在游戏里测试。";
    }
    internal static string Push(string device,byte[] bytes,string name){
        if(name!="Blue.vrm" && name!="assistant.cfg")throw new ArgumentException();
        if(name=="Blue.vrm"&&!Valid(bytes))throw new InvalidDataException("这个文件没有通过小蓝原件检查。");
        if(!Call(device,"shell pm path org.tideroom.cove").Contains("package:"))throw new Exception("请先安装游戏，再执行此步骤。");
        var tmp=Path.Combine(Path.GetTempPath(),"tideroom-"+Guid.NewGuid().ToString("N"));
        try{
            Call(device,"shell mkdir -p "+DeviceFolder);
            File.WriteAllBytes(tmp,bytes);
            string remote=DeviceFolder+"/"+name;
            Call(device,"push "+Quoted(tmp)+" "+remote+".part");
            string result=Call(device,"shell wc -c "+remote+".part");
            if(result.Trim().Split(' ')[0]!=bytes.Length.ToString())throw new Exception("传输长度不一致，请重新发送。");
            if(name=="Blue.vrm"&&!Call(device,"shell sha256sum "+remote+".part").ToLowerInvariant().StartsWith(Hash))throw new Exception("VRM 文件校验失败。");
            Call(device,"shell mv "+remote+".part "+remote);
            return name=="Blue.vrm"?"已导入小蓝，文件校验一致。重新启动头显中的游戏即可见到她。":"已发送。按左摇杆 → 模型与对话 → 重新读取 → 测试连接。确认成功后开启联网对话。";
        }finally{if(File.Exists(tmp))File.Delete(tmp);}
    }
    internal static string Install(string device){
        if(!File.Exists(Pico))throw new Exception("没有找到 TideRoom.apk，请把它与头显助手放在同一目录。");
        string reply=Call(device,"install -r "+Quoted(Pico),240000);
        if(!reply.Contains("Success"))throw new Exception("安装未完成。请在头显里检查提示。");
        return "安装完成。可继续导入小蓝，在头显应用列表中打开「潮声小筑」。";
    }
    internal static string Pull(string device){
        Directory.CreateDirectory(Photos);
        string folder=Path.Combine(Photos,"PICO_"+DateTime.Now.ToString("yyyyMMdd_HHmmss_fff"));
        Directory.CreateDirectory(folder);
        Call(device,"pull "+DeviceFolder+"/Photos/. "+Quoted(folder),240000);
        return "取回 "+Directory.GetFiles(folder,"*.png",SearchOption.AllDirectories).Length+" 张照片。点右下角的相册查看。";
    }
}


internal static class Styles {
    internal static Color C(string s){return ColorTranslator.FromHtml("#"+s);}
    internal static readonly Color Paper=C("FFFAF1"),Ink=C("163E50"),Muted=C("526F78"),Teal=C("247B7A"),Gold=C("FFCE82"),White=C("FFFFFF"),Pale=C("E2F2EB");
    internal static GraphicsPath Round(RectangleF r,float d){
        GraphicsPath path=new GraphicsPath();
        path.AddArc(r.X,r.Y,d,d,180,90);path.AddArc(r.Right-d,r.Y,d,d,270,90);
        path.AddArc(r.Right-d,r.Bottom-d,d,d,0,90);path.AddArc(r.X,r.Bottom-d,d,d,90,90);
        path.CloseFigure();return path;
    }
    internal static Font F(float px,bool bold=false){return new Font("Microsoft YaHei UI",px,bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel);}
    internal static void Caption(Graphics g,string s,Font font,Rectangle rect,Color color,bool center=false){
        TextRenderer.DrawText(g,s,font,rect,color,TextFormatFlags.SingleLine|TextFormatFlags.VerticalCenter|TextFormatFlags.EndEllipsis|TextFormatFlags.NoPadding|TextFormatFlags.NoPrefix|(center?TextFormatFlags.HorizontalCenter:TextFormatFlags.Left));
    }
}
internal sealed class TabButton:Button {
    public int Skin;
    public string Fine="";
    public float K=1f;
    public int Header=0;
    public bool Hover,Down;
    public TabButton(){
        SetStyle(ControlStyles.UserPaint|ControlStyles.AllPaintingInWmPaint|ControlStyles.OptimizedDoubleBuffer,true);
        Cursor=Cursors.Hand;FlatStyle=FlatStyle.Flat;FlatAppearance.BorderSize=0;
    }
    protected override void OnMouseEnter(EventArgs e){Hover=true;Invalidate();base.OnMouseEnter(e);}
    protected override void OnMouseLeave(EventArgs e){Hover=Down=false;Invalidate();base.OnMouseLeave(e);}
    protected override void OnMouseDown(MouseEventArgs e){Down=true;Invalidate();base.OnMouseDown(e);}
    protected override void OnMouseUp(MouseEventArgs e){Down=false;Invalidate();base.OnMouseUp(e);}
    int U(int x){return (int)Math.Round(K*x);}
    protected override void OnPaint(PaintEventArgs e){
        Graphics g=e.Graphics;g.SmoothingMode=SmoothingMode.AntiAlias;g.Clear(Parent.BackColor);
        bool on=Enabled&&Hover;
        Color fill=Styles.White,ink=Styles.Ink;
        switch(Skin){
            case 1:fill=on?Styles.C("348989"):Styles.Teal;ink=Styles.White;break;
            case 2:fill=on?Styles.C("FFDA9D"):Styles.Gold;break;
            case 3:fill=on?Styles.C("C6E6E0"):Styles.Pale;break;
            case 4:fill=on?Styles.C("E7F0E9"):Parent.BackColor;ink=Styles.Muted;break;
            case 5:fill=on?Styles.C("255A63"):Styles.Ink;ink=Styles.White;break;
            default:if(on)fill=Styles.C("F2F8EF");break;
        }
        if(!Enabled){fill=Styles.C("EDECE7");ink=Styles.C("8A9B9C");}
        float y=(Down&&Enabled)?2*K:0;
        var r=new RectangleF(1,y+1,Width-2,Height-y-2);
        using(var path=Styles.Round(r,Header==0?22*K:34*K)){
            using(var b=new SolidBrush(fill))g.FillPath(b,path);
            if(Skin==0 || Focused){
                Color border=Focused?Styles.Teal:Styles.C("E0DBCA");
                using(Pen pen=new Pen(border,Focused?K*2:K))g.DrawPath(pen,path);
            }
        }
        if(Header==0){
            Styles.Caption(g,Text,Font,new Rectangle(0,(int)y,Width,Height),ink,true);
            return;
        }
        g.TranslateTransform(U(25),U(28));g.ScaleTransform(K,K);
        using(Pen p=new Pen(ink,2.6f)){
            p.StartCap=p.EndCap=LineCap.Round;p.LineJoin=LineJoin.Round;
            if(Header==1){
                using(var path=Styles.Round(new RectangleF(0,1,44,29),8))g.DrawPath(p,path);
                g.DrawLine(p,22,30,22,37);g.DrawLine(p,10,37,34,37);
                g.DrawLine(p,14,9,7,16);g.DrawLine(p,21,9,9,21);
            }else{
                using(var path=new GraphicsPath()){
                    path.AddBezier(2,15,3,4,41,4,44,15);path.AddLine(44,15,46,31);
                    path.AddBezier(46,31,44,37,33,37,30,32);
                    path.AddBezier(30,32,26,25,20,25,16,32);path.AddBezier(16,32,11,37,1,37,0,31);
                    path.CloseFigure();g.DrawPath(p,path);
                }
                g.DrawLine(p,9,7,12,2);g.DrawLine(p,37,7,34,2);
                g.DrawEllipse(p,10,16,3,3);g.DrawEllipse(p,33,16,3,3);
            }
        }
        g.ResetTransform();
        Styles.Caption(g,Text,Font,new Rectangle(U(91),U(17),Width-U(118),U(33)),ink);
        using(Font sm=Styles.F(14*K))Styles.Caption(g,Fine,sm,new Rectangle(U(92),U(49),Width-U(108),U(26)),ink);
    }
}

internal sealed class Dock:Form {
    [DllImport("user32.dll")]static extern bool SetProcessDPIAware();
    const int W=938,H=636,Head=277;
    float k;
    int page;
    Image cover,brand;
    Label notes;
    TextBox endpoint,model,token;
    ComboBox usb;
    bool busy=false,preview=false;
    string selected="",helperStatus="",endpointDraft="",modelDraft="",tokenDraft="";
    List<string> devices=new List<string>();
    List<Control> actions=new List<Control>();
    static Image Resource(string name){
        using(var source=Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
        using(var img=Image.FromStream(source))return new Bitmap(img);
    }
    int U(int i){return (int)Math.Round(i*k);}
    Rectangle R(int x,int y,int w,int h){return new Rectangle(U(x),U(y),U(w),U(h));}
    public Dock(bool mock){
        preview=mock;Text="潮声小筑    ·    Tide Room VR";
        Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        AutoScaleMode=AutoScaleMode.None;
        StartPosition=FormStartPosition.CenterScreen;FormBorderStyle=FormBorderStyle.FixedSingle;
        BackColor=Styles.Paper;DoubleBuffered=true;MaximizeBox=false;
        var space=Screen.PrimaryScreen.WorkingArea;
        using(Graphics g=Graphics.FromHwnd(IntPtr.Zero))k=Math.Min(Math.Max(g.DpiX/96f,1f),Math.Min((space.Width-44)/(float)W,(space.Height-70)/(float)H));
        if(mock)k=1f;
        ClientSize=new Size(U(W),U(H));
        cover=Resource("cover");brand=Resource("brand");
        page=(Library.PC.Length==0||Path.GetFileName(Application.ExecutablePath).Contains("头显"))?1:0;
        Library.Adb=Library.FindBridge();
        helperStatus="用 USB 数据线连接头显并打开 USB 调试，点「刷新设备」后在头显里允许连接。";
        FormClosing+=delegate(object sender,FormClosingEventArgs e){if(busy && e.CloseReason==CloseReason.UserClosing)e.Cancel=true;};
        ShowPage(page);
    }
    protected override void OnPaint(PaintEventArgs e){
        base.OnPaint(e);var g=e.Graphics;
        g.InterpolationMode=InterpolationMode.HighQualityBicubic;g.SmoothingMode=SmoothingMode.AntiAlias;
        int dh=U(W)*cover.Height/cover.Width;
        g.DrawImage(cover,new Rectangle(0,U(Head)-dh,U(W),dh));
        var grad=new LinearGradientBrush(R(0,0,496,Head),Styles.C("103547"),Color.Transparent,0f);
        var colors=new ColorBlend(4);
        colors.Positions=new[]{0f,.36f,.72f,1f};
        colors.Colors=new[]{Color.FromArgb(255,12,46,64),Color.FromArgb(242,16,50,66),Color.FromArgb(177,21,47,64),Color.FromArgb(0,21,47,64)};
        grad.InterpolationColors=colors;g.FillRectangle(grad,R(0,0,496,Head));grad.Dispose();
        using(Pen p=new Pen(Styles.C("79D3CE"),2*k))g.DrawLine(p,U(46),U(68),U(84),U(68));
        using(Font f=Styles.F(k*14,true))Styles.Caption(g,"T  I  D  E    R  O  O  M      /      V  R",f,R(100,53,281,30),Styles.C("BAE8DF"));
        g.DrawImage(brand,R(42,94,306,83));
        using(Font f=Styles.F(k*17))Styles.Caption(g,"海边的家，有人在等你。",f,R(44,192,362,29),Styles.C("FFF4D5"));
        using(Pen pen=new Pen(Styles.C("E1DCCD"),k)){
            g.DrawLine(pen,U(35),U(350),U(903),U(350));
            g.DrawLine(pen,U(35),U(578),U(903),U(578));
        }
    }
    T Add<T>(T child,int x,int y,int w,int h) where T:Control {
        child.Bounds=R(x,y,w,h);Controls.Add(child);return child;
    }
    Label Caption(string s,int x,int y,int w,int h,int px,bool bold,Color ink) {
        var l=new Label{Text=s,ForeColor=ink,Font=Styles.F(px*k,bold),TextAlign=ContentAlignment.MiddleLeft,UseMnemonic=false,AutoEllipsis=true};
        return Add(l,x,y,w,h);
    }
    TabButton ButtonAt(string text,int x,int y,int w,int h,int skin,Action fn,int size=15,int header=0,string descr=""){
        var b=new TabButton{Skin=skin,Text=text,Font=Styles.F(size*k,skin!=4),K=k,Header=header,Fine=descr};
        b.Click+=delegate{if(busy)return;try{fn();}catch(Exception err){Feedback(err.Message,true);}};
        actions.Add(b);return Add(b,x,y,w,h);
    }
    TextBox Field(int x,int y,int w,string value,bool password=false){
        var t=new TextBox{Font=Styles.F(16*k),BackColor=Color.White,ForeColor=Styles.Ink,BorderStyle=BorderStyle.FixedSingle,Text=value,UseSystemPasswordChar=password,MaxLength=4096};
        return Add(t,x,y,w,33);
    }
    void Feedback(string status,bool error=false){
        if(notes!=null&&!notes.IsDisposed){
            notes.Text=status;notes.ForeColor=error?Styles.C("A65038"):Styles.Teal;
        }
    }
    void ShowPage(int p){
        if(endpoint!=null&&!endpoint.IsDisposed){endpointDraft=endpoint.Text;tokenDraft=token.Text;modelDraft=model.Text;}
        SuspendLayout();
        page=p;actions.Clear();
        while(Controls.Count>0)Controls[0].Dispose();
        ButtonAt("电脑游玩",35,291,129,44,p==0?5:4,delegate{ShowPage(0);},16);
        ButtonAt("PICO 一体机",174,291,157,44,p==1?5:4,delegate{ShowPage(1);},16);
        ButtonAt("对话服务",341,291,130,44,p==2?5:4,delegate{ShowPage(2);},16);
        ButtonAt("使用指南  ↗",771,291,132,44,3,Guide,15);
        if(p==0)Computer();else if(p==1)Headset();else Settings();
        Caption("小蓝模型    木子恶魔 / MZEM · 模之屋      |      仅限个人非商业游玩",35,591,585,32,13,false,Styles.Muted);
        ButtonAt("存档目录",665,588,110,38,4,delegate{OpenFolder(Library.Home);},14);
        ButtonAt("我的相册",785,588,118,38,3,delegate{OpenFolder(Library.Photos);},14);
        ResumeLayout(true);Invalidate();
    }
    void Computer(){
        Caption("今天怎么进屋？",36,362,498,36,21,true,Styles.Ink);
        bool blue=File.Exists(Library.Blue)||File.Exists(Path.Combine(Library.Home,"Blue.zip"));
        Caption(blue?"本机已放入小蓝文件":"可在游戏的设置中导入小蓝",535,363,223,34,14,false,Styles.Muted);
        ButtonAt("导入小蓝",764,361,139,38,0,ImportPC,14);
        ButtonAt("桌面模式",35,409,424,94,2,delegate{Launch(false);},21,1,"键盘和鼠标  ·  直接进入");
        ButtonAt("电脑 VR",473,409,430,94,1,delegate{Launch(true);},21,2,"SteamVR  /  OpenXR  ·  先连头显");
        notes=Caption(Library.PC==""?"请先解压 Windows 版，或切换到 PICO 一体机。":"按 Tab 打开手册，回车聊天，按住 V 说话。VR 中按右手 B 打开手册。",36,513,866,54,15,false,Styles.Teal);
    }
    void Headset(){
        Caption("目标头显",35,366,95,40,17,true,Styles.Ink);
        usb=Add(new ComboBox{DropDownStyle=ComboBoxStyle.DropDownList,Font=Styles.F(16*k)},139,373,408,34);
        foreach(string item in devices)usb.Items.Add(item);
        if(devices.Count>0)usb.SelectedIndex=Math.Max(0,devices.IndexOf(selected));
        else{usb.Items.Add("尚未选择设备");usb.SelectedIndex=0;}
        usb.SelectedIndexChanged+=delegate{if(devices.Count>0)selected=devices[usb.SelectedIndex];};
        ButtonAt("刷新设备",562,365,162,45,3,RefreshDevices);
        ButtonAt("选择 adb.exe",736,365,167,45,0,Choose);
        ButtonAt("①  安装或更新游戏",35,424,272,58,2,delegate{Device("正在安装游戏，请保留 USB 连接。",Library.Install);},16);
        ButtonAt("②  导入小蓝",319,424,274,58,1,SendBlue,16);
        ButtonAt("取回头显照片",605,424,298,58,0,delegate{Device("正在取回照片…",Library.Pull);},16);
        notes=Caption(helperStatus,36,487,865,46,15,false,Styles.Teal);
        Caption("游戏和模型分开传输。可导入原始 ZIP 或 VRM，游戏更新会保留原存档。",36,535,865,27,14,false,Styles.Muted);
    }

    void Settings(){
        Caption("可选的联网对话",35,360,238,38,20,true,Styles.Ink);
        Caption("电脑本地模型",286,360,116,38,14,false,Styles.Muted);
        ButtonAt("填入 Ollama",400,358,139,38,4,delegate{LocalModel(11434);},14);
        ButtonAt("填入 LM Studio",548,358,163,38,4,delegate{LocalModel(1234);},14);
        ButtonAt("重连 USB 转发",720,358,183,38,3,Reconnect,14);
        Caption("对话地址",35,406,107,32,15,true,Styles.Ink);
        endpoint=Field(142,410,476,endpointDraft);
        Caption("完整地址，通常以 /chat/completions 结尾",624,407,287,32,13,false,Styles.Muted);
        Caption("模型名称",35,450,100,32,15,true,Styles.Ink);
        model=Field(142,454,248,modelDraft);
        Caption("密钥",404,450,55,32,15,true,Styles.Ink);
        token=Field(466,454,437,tokenDraft,true);
        ButtonAt("保存到这台电脑",35,495,238,43,1,delegate{SetProfile(false);});
        ButtonAt("发送到选中的头显",283,495,249,43,3,delegate{SetProfile(true);});
        ButtonAt("清空输入",543,495,122,43,0,delegate{endpoint.Clear();token.Clear();model.Clear();});
        Caption(selected!=""?"已选中头显  ·  可发送":"头显请先到 PICO 页刷新",678,496,228,41,14,false,Styles.Muted);
        notes=Caption("设置保存在设备上的明文文件中。请勿分享文件，也不要在公共设备上填写密钥。",35,541,870,29,14,false,Styles.Teal);
    }
    bool Yes(string s){return MessageBox.Show(this,s,"潮声小筑",MessageBoxButtons.OKCancel,MessageBoxIcon.Information,MessageBoxDefaultButton.Button2)==DialogResult.OK;}
    void LocalModel(int port){
        string addr="http://127.0.0.1:"+port+"/v1/chat/completions";
        if(endpoint.Text!=addr){
            if((endpoint.Text!=""||token.Text!=""||model.Text!="")&&!Yes("将改为电脑模型地址，并清空当前模型名和密钥输入。已保存的配置不受影响。继续吗？"))return;
            token.Clear();tokenDraft="";model.Clear();modelDraft="";
        }
        endpoint.Text=addr;
        model.Focus();
        Feedback("填写电脑服务实际加载的模型 ID。未要求密钥可留空，发送到头显时会提示建立 USB 转发。");
    }
    void Reconnect(){
        int port=Library.BridgePort(endpoint.Text);
        if(port==0){Feedback("仅电脑本地服务需要 USB 转发。请先选用上方本地地址，或输入本机地址和端口。");return;}
        if(selected==""){Feedback("请先到 PICO 一体机页刷新并选择头显。");return;}
        if(!Yes("允许已选头显通过 USB 访问这台电脑的本地端口 "+port+"？请确认运行的是你的模型服务。拔掉数据线会断开转发。"))return;
        Device("正在建立 USB 转发…",delegate(string d){return Library.Reverse(d,port);});
    }
    void SetProfile(bool mobile){
        var config=Library.BuildProfile(endpoint.Text,model.Text,token.Text);
        if(mobile && selected==""){Feedback("请先到 PICO 一体机页刷新并选择头显。");return;}
        int port=mobile?Library.BridgePort(endpoint.Text):0;
        string message=port>0?"\n将通过 USB 连接电脑端口 "+port+"。拔线后需要重新转发。":"";
        if(!Yes("将覆盖"+(mobile?"头显 "+selected:"本机")+" 的对话配置。密钥会明文保存在应用目录，请确认设备和服务地址可信。"+message+"\n是否保存？"))return;
        byte[] data=Encoding.UTF8.GetBytes(config);
        if(mobile)Device("正在写入头显的专用目录…",delegate(string d){
            if(port>0)Library.Reverse(d,port);
            return Library.Push(d,data,"assistant.cfg");
        });
        else{
            Directory.CreateDirectory(Library.Home);
            File.WriteAllBytes(Library.Profile,data);Feedback("已保存。小屋设置 → 模型与对话 → 重新读取 → 测试连接，成功后开启联网对话。");
        }
        token.Clear();tokenDraft="";
    }
    void Launch(bool vr){
        if(!File.Exists(Library.PC)||!File.Exists(Path.ChangeExtension(Library.PC,".pck")))throw new Exception("Windows 版文件不完整。请连同 .pck 和 Voice 文件夹一起解压。");
        Process.Start(new ProcessStartInfo(Library.PC,vr?"--xr-mode on":"--xr-mode off"){
            UseShellExecute=false,WorkingDirectory=Path.GetDirectoryName(Library.PC)});
        Close();
    }
    void Guide(){
        var guide=Library.Find("指南.html","docs/指南.html","../../docs/指南.html","玩法说明.txt","README.md");
        if(guide!="")Process.Start(new ProcessStartInfo(guide){UseShellExecute=true});
        else MessageBox.Show(this,"右 B 打开手册，右 A 聊天，左 X 按住说话。扳机互动，握把拿取。\n桌面用 WASD 移动，回车聊天，按住 V 讲话，Tab 打开手册。\n进入小屋后可在手册中查看完整按键。","玩法帮助");
    }
    static void OpenFolder(string path){
        Directory.CreateDirectory(path);
        Process.Start(new ProcessStartInfo(path){UseShellExecute=true});
    }
    bool ChooseBridge(){
        using(OpenFileDialog file=new OpenFileDialog{Title="选择 Android SDK 的 adb.exe",Filter="Android Debug Bridge|adb.exe",CheckFileExists=true}){
            if(file.ShowDialog(this)!=DialogResult.OK)return false;
            if(!String.Equals(Path.GetFileName(file.FileName),"adb.exe",StringComparison.OrdinalIgnoreCase))throw new Exception("请选择正确的 adb.exe。");
            Library.Adb=file.FileName;return true;
        }
    }
    void Choose(){if(ChooseBridge())RefreshDevices();}
    string ChooseAvatar(){
        using(OpenFileDialog file=new OpenFileDialog{Title="选择小蓝的原始压缩包或 VRM",Filter="小蓝模型|*.vrm;*.zip",CheckFileExists=true}){
            return file.ShowDialog(this)==DialogResult.OK?file.FileName:"";
        }
    }
    void ImportPC(){
        string source=ChooseAvatar();if(source=="")return;
        var data=Library.Owned(source);
        if(data==null)throw new Exception("请选择木子恶魔制作的蓝色小肥鱼原始文件。");
        Directory.CreateDirectory(Library.Home);
        if(File.Exists(Library.Blue) && Library.Owned(Library.Blue)==null){
            if(!Yes("同名文件与小蓝原件不同。是否备份同名文件后再导入？"))return;
            File.Copy(Library.Blue,Library.Blue+"."+DateTime.Now.ToString("yyyyMMdd_HHmmss")+".bak");
        }
        if(Library.Owned(Library.Blue)==null)File.WriteAllBytes(Library.Blue,data);
        ShowPage(0);Feedback("小蓝已入住。启动或重新打开游戏就可以看到她。");
    }
    void SendBlue(){
        if(selected==""){Feedback("请先点击刷新设备并选择头显。");return;}
        byte[] vrm=Library.Owned(Library.Blue);
        if(vrm==null){string p=ChooseAvatar();if(p=="")return;vrm=Library.Owned(p);}
        if(vrm==null)throw new Exception("请选择木子恶魔制作的蓝色小肥鱼原始文件。");
        if(!Yes("只将小蓝的 VRM 原件复制到个人头显 "+selected+" 的潮声小筑目录。请确认这是你自己的设备。"))return;
        Device("正在复制本机原件并校验头显上的文件…",delegate(string d){return Library.Push(d,vrm,"Blue.vrm");});
    }
    void LockUI(bool state){
        busy=state;UseWaitCursor=state;
        foreach(Control c in Controls)if(c is TabButton||c is ComboBox||c is TextBox)c.Enabled=!state;
    }
    async void RefreshDevices(){
        if(!File.Exists(Library.Adb) && !ChooseBridge())return;
        Feedback("正在读取已授权的设备…");LockUI(true);
        try{
            var text=await Task.Run(()=>Library.Call("","devices -l",20000));
            devices=Library.PickDevices(text,out helperStatus);
            if(!devices.Contains(selected))selected=devices.Count>0?devices[0]:"";
            ShowPage(1);
        }catch(Exception e){devices.Clear();selected="";helperStatus="请检查 Android 平台工具和 USB 连接。";ShowPage(1);Feedback(e.Message,true);}
        finally{LockUI(false);}
    }
    async void Device(string progress,Func<string,string> task){
        if(selected==""||!devices.Contains(selected)){Feedback("请在 PICO 一体机页先刷新并选择头显。");return;}
        string serial=selected;
        Feedback(progress);LockUI(true);
        try{string answer=await Task.Run(()=>task(serial));Feedback(answer);}
        catch(Exception e){Feedback(e.Message,true);}
        finally{LockUI(false);}
    }
    protected override bool ShowWithoutActivation {get{return preview;}}
    void Preview(string folder){
        Directory.CreateDirectory(folder);
        ShowInTaskbar=false;StartPosition=FormStartPosition.Manual;Location=new Point(-22200,-22000);Opacity=0;Show();Application.DoEvents();
        for(int i=0;i<3;i++){
            ShowPage(i);PerformLayout();Application.DoEvents();
            using(Bitmap image=new Bitmap(Width,Height)){
                DrawToBitmap(image,new Rectangle(0,0,Width,Height));
                image.Save(Path.Combine(folder,"Dock"+i+".png"),System.Drawing.Imaging.ImageFormat.Png);
            }
        }
    }
    static int Check(string[] args){
        string msg;
        List<string> items=Library.PickDevices("List of devices attached\nBN-083F01   device product:pico\nunconnected  unauthorized\nemulator-5554 offline",out msg);
        if(items.Count!=1||items[0]!="BN-083F01")return 11;
        Library.PickDevices("Q1\tunauthorized",out msg);if(!msg.Contains("授权")&&!msg.Contains("允许"))return 12;
        if(!Library.BuildProfile("https://example.invalid/v1/chat/completions","demo","").Contains("secret=\"\""))return 13;
        foreach(string invalid in new[]{"http://example.invalid/chat","not a url"," " }){
            bool rejected=false;try{Library.BuildProfile(invalid,"demo","abc");}catch{rejected=true;}
            if(!rejected)return 14;
        }
        if(Library.BridgePort("http://127.0.0.1:11434/v1/chat/completions")!=11434 || Library.BridgePort("http://localhost:1234/v1/chat/completions")!=1234)return 17;
        if(Library.BridgePort("https://example.net:8443/v1/chat/completions")!=0||Library.BridgePort("http://localhost.invalid:1234")!=0)return 18;
        if(args.Length>1&&!Library.Valid(Library.Owned(args[1])))return 15;
        if(args.Length>2&&!Library.Valid(Library.Owned(args[2])))return 16;
        return 0;
    }
    [STAThread] static int Main(string[] args){
        try{
            if(args.Length>0&&args[0]=="--check")return Check(args);
            SetProcessDPIAware();Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
            bool demo=args.Length>1&&args[0]=="--preview";
            using(Dock dock=new Dock(demo)){
                if(demo)dock.Preview(args[1]);
                else Application.Run(dock);
            }
            return 0;
        }catch(Exception e){
            if(args.Length>0)Console.Error.WriteLine(e);
            else MessageBox.Show("未能打开启动页。可直接运行 TideRoom.exe。\n"+e.Message,"潮声小筑");
            return 1;
        }
    }
}
}

