using System;
using System.IO;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Diagnostics;
using System.Windows.Forms;
using System.Reflection;
using System.Collections.Generic;
using System.Globalization;
using System.Threading.Tasks;
using System.Runtime.InteropServices;
[assembly:AssemblyTitle("V1 Desktop Setup")]
[assembly:AssemblyDescription("An independent fan project inspired by Hakita's ULTRAKILL")]
[assembly:AssemblyCompany("2sixmcht")]
[assembly:AssemblyProduct("V1 Desktop")]
[assembly:AssemblyVersion("1.2.0.0")]

class Wizard : Form {
    static readonly int[] languages={1033,1031,1040,2052,1041,1055};
    static readonly string root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","V1 Desktop");
    static readonly string target=Path.Combine(root,"V1-Desktop.exe");
    static readonly string data=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),"Godot","app_userdata","V1 Desktop");
    static readonly Assembly binary=Assembly.GetExecutingAssembly();
    static readonly Color panel=Color.FromArgb(214,213,207),paper=Color.FromArgb(255,254,249),ink=Color.FromArgb(10,17,100);
    readonly Dictionary<string,string[]> strings=new Dictionary<string,string[]>();
    readonly Dictionary<string,Bitmap> pictures=new Dictionary<string,Bitmap>();
    readonly ComboBox language=new ComboBox();
    readonly Button back=new Button(),next=new Button(),cancel=new Button(),closeButton=new Button();
    readonly CheckBox[] options={new CheckBox(),new CheckBox(),new CheckBox(),new CheckBox()};
    readonly ProgressBar progress=new ProgressBar();
    readonly Timer timer=new Timer();
    int page,frame;
    float scale;
    bool testing;
    [DllImport("kernel32.dll")] static extern ushort GetUserDefaultUILanguage();
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern int SendMessage(IntPtr hwnd,int msg,int w,int l);
    [DllImport("user32.dll")] static extern bool ReleaseCapture();
    static int Choose(int lang) {
        for(int i=0;i<languages.Length;i++)if((lang & 1023)==(languages[i]&1023))return i;
        return 0;
    }
    int N(int n){return (int)Math.Round(n*scale);}
    void Place(Control c,int x,int y,int w,int h) {
        c.SetBounds(N(x),N(y),N(w),N(h));
        if(!Controls.Contains(c))Controls.Add(c);
    }
    Bitmap Pic(string name){
        if(!pictures.ContainsKey(name)){
            using(var s=binary.GetManifestResourceStream(name+".png"))
            using(var img=new Bitmap(s))pictures[name]=new Bitmap(img);
        }
        return pictures[name];
    }
    string T(string key){return strings[key][language.SelectedIndex+1];}
    public Wizard(bool test) {
        testing=test;
        AutoScaleMode=AutoScaleMode.None;
        using(var g=CreateGraphics())scale=test?1:Math.Min(g.DpiX/96f,Math.Min(Screen.PrimaryScreen.WorkingArea.Width/760f,Screen.PrimaryScreen.WorkingArea.Height/510f));
        Font=new Font("Tahoma",N(14),GraphicsUnit.Pixel);
        Text="V1 Desktop"; Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        DoubleBuffered=true;FormBorderStyle=FormBorderStyle.None;StartPosition=FormStartPosition.CenterScreen;
        ClientSize=new Size(N(744),N(474)); BackColor=panel;
        using(var sr=new StreamReader(binary.GetManifestResourceStream("strings.txt"))){
            string row;
            while((row=sr.ReadLine())!=null){
                var fields=row.Split('|');
                if(fields.Length!=7)throw new InvalidDataException(row);
                strings.Add(fields[0],fields);
            }
        }
        language.DropDownStyle=ComboBoxStyle.DropDownList;
        for(int i=1;i<=6;i++)language.Items.Add(strings["key"][i]);
        language.SelectedIndex=Choose(GetUserDefaultUILanguage());
        Place(language,386,53,185,28);
        for(int i=0;i<4;i++){
            var box=options[i];
            box.BackColor=paper;
            Place(box,299,i==3?218:172+i*31,425,28);
        }
        bool upgrade=File.Exists(target);
        options[0].Checked=!upgrade||HasLink(Environment.SpecialFolder.DesktopDirectory);
        options[1].Checked=HasLink(Environment.SpecialFolder.Startup);
        string cfg=Path.Combine(data,"holiday.cfg");
        options[2].Checked=true;
        try{if(File.Exists(cfg))options[2].Checked=!File.ReadAllText(cfg).Contains("enabled=false");}
        catch(IOException){options[2].Enabled=false;}
        catch(UnauthorizedAccessException){options[2].Enabled=false;}
        options[3].Checked=true;
        Place(back,397,425,100,33);Place(next,504,425,109,33);Place(cancel,629,425,100,33);
        Place(closeButton,712,8,23,22);closeButton.Text="×";
        Place(progress,300,194,408,22);progress.Style=ProgressBarStyle.Marquee;
        foreach(var b in new[]{back,next,cancel,closeButton}){
            b.FlatStyle=FlatStyle.Flat;b.FlatAppearance.BorderSize=0;
            b.BackColor=panel;
            b.Paint+=(s,e)=>ControlPaint.DrawBorder3D(e.Graphics,b.ClientRectangle,Border3DStyle.Raised);
        }
        AcceptButton=next;CancelButton=cancel;
        MouseDown+=(s,e)=>{if(e.Button==MouseButtons.Left&&e.Y<N(36)){ReleaseCapture();SendMessage(Handle,161,2,0);}};
        FormClosing+=(s,e)=>{if(page==2 && e.CloseReason==CloseReason.UserClosing)e.Cancel=true;};
        back.Click+=(s,e)=>ShowPage(0);
        cancel.Click+=(s,e)=>Close();
        closeButton.Click+=(s,e)=>Close();
        next.Click+=Advance;
        language.SelectedIndexChanged+=(s,e)=>ShowPage(0);
        timer.Tick+=(s,e)=>{frame++;Invalidate(new Rectangle(N(4),N(38),N(260),N(368)));};
        ShowPage(0);if(!test)timer.Start();
    }
    static bool HasLink(Environment.SpecialFolder place){
        return File.Exists(Path.Combine(Environment.GetFolderPath(place),"V1 Desktop.lnk"));
    }
    void ShowPage(int index){
        page=index;frame=0;timer.Interval=page==2?65:170;
        Text=T("title");language.Visible=page==0;
        back.Text=T("back");back.Enabled=page==1;
        next.Text=T(page==0?"next":page==3?"finish":"install");
        next.Enabled=closeButton.Enabled=page!=2;
        cancel.Enabled=page<2;cancel.Text=T("cancel");
        progress.Visible=page==2;
        for(int i=0;i<4;i++){
            options[i].Text=T(new[]{"shortcut","startup","holiday","launch"}[i]);
            options[i].Visible=page==(i==3?3:1);
        }
        Invalidate();
    }
    void LabelAt(Graphics g,string text,int x,int y,int w,int h,int size,Color color,bool bold=false,bool title=false){
        using(var f=new Font(title?"Times New Roman":"Tahoma",size,title?FontStyle.Bold|FontStyle.Italic:bold?FontStyle.Bold:FontStyle.Regular,GraphicsUnit.Pixel))
        using(var brush=new SolidBrush(color)){
            if(testing && g.MeasureString(text,f,w).Height>h+1)throw new Exception("Text overflow: "+text);
            g.DrawString(text,f,brush,new RectangleF(x,y,w,h));
        }
    }
    protected override void OnPaint(PaintEventArgs e){
        var g=e.Graphics;g.ScaleTransform(scale,scale);
        ControlPaint.DrawBorder3D(g,new Rectangle(0,0,744,474),Border3DStyle.Raised);
        using(var b=new LinearGradientBrush(new Rectangle(4,4,736,31),Color.Navy,Color.SteelBlue,0f))g.FillRectangle(b,4,4,736,31);
        g.InterpolationMode=InterpolationMode.NearestNeighbor;g.PixelOffsetMode=PixelOffsetMode.Half;
        g.DrawImage(Pic("v1"),9,8,23,23);
        LabelAt(g,Text,37,9,660,24,15,Color.White,true);
        g.FillRectangle(Brushes.White,4,408,736,1);
        using(var bg=new SolidBrush(paper))g.FillRectangle(bg,264,38,476,368);
        var save=g.Save();g.SetClip(new Rectangle(4,38,260,368),CombineMode.Intersect);
        g.DrawImage(Pic("desktop"),4,38,260,368);
        string pose=page==1?"idle":page==2?"run":"sit";
        g.DrawImage(Pic(pose+(frame%(page==1?8:page==2?12:16))),-138,pose=="sit"?-136:-139,540,438);
        g.Restore(save);
        if(page==0){
            LabelAt(g,T("language"),298,56,86,25,14,ink,true);
            LabelAt(g,"V1 Desktop",292,87,430,65,51,ink,true,true);
            LabelAt(g,T("version")+" 1.2.0   ·   Windows x64",299,149,420,24,13,Color.DimGray);
            LabelAt(g,T("intro"),298,182,419,70,15,Color.Black);
            LabelAt(g,T("hint"),298,256,418,49,15,Color.Black);
        }else{
            LabelAt(g,T(page==1?"settings":page==2?"progress":"done"),296,72,427,48,23,ink,true);
            if(page==1){
                LabelAt(g,T("folder"),298,114,410,23,14,Color.Black);
                LabelAt(g,@"%LOCALAPPDATA%\Programs\V1 Desktop",298,138,420,28,14,ink);
            }else LabelAt(g,T(page==2?"copy":"tip"),298,132,415,80,15,Color.Black);
        }
        g.DrawLine(Pens.Silver,300,312,706,312);
        LabelAt(g,T("author"),298,326,418,24,14,ink,true);
        LabelAt(g,T("credit"),298,350,418,54,13,Color.FromArgb(49,49,65));
        g.DrawImage(Pic("v1"),18,428,25,25);
        LabelAt(g,"V1 Desktop  1.2.0",50,432,280,25,13,Color.FromArgb(52,52,62));
    }
    static bool Running(){
        foreach(var proc in Process.GetProcessesByName("V1-Desktop"))
            using(proc)try{if(String.Equals(proc.MainModule.FileName,target,StringComparison.OrdinalIgnoreCase))return true;}catch(Exception){return true;}
        return false;
    }
    async void Advance(object sender,EventArgs e){
        if(page==0){ShowPage(1);return;}
        if(page==3){
            if(options[3].Checked && !Running())Process.Start(target);
            Close();return;
        }
        if(page!=1 || testing)return;
        if(Running()){MessageBox.Show(this,T("busy"),Text);return;}
        string args="/S /LANG="+languages[language.SelectedIndex]+" /SHORTCUT="+(options[0].Checked?1:0)+" /STARTUP="+(options[1].Checked?1:0)+(options[2].Enabled?" /HOLIDAY="+(options[2].Checked?1:0):"");
        ShowPage(2);
        try{
            await Task.Run(()=>Install(args));
            ShowPage(3);
        }catch(Exception){
            ShowPage(1);
            MessageBox.Show(this,T("error"),Text,MessageBoxButtons.OK,MessageBoxIcon.Error);
        }
    }
    static void Install(string args){
        string file=Path.Combine(Path.GetTempPath(),"V1-Setup-"+Guid.NewGuid().ToString("N")+".exe");
        try{
            using(var source=binary.GetManifestResourceStream("Payload.exe"))
            using(var output=new FileStream(file,FileMode.CreateNew,FileAccess.Write,FileShare.None))source.CopyTo(output);
            using(var p=Process.Start(new ProcessStartInfo(file,args){UseShellExecute=false})){
                p.WaitForExit();
                if(p.ExitCode!=0||!File.Exists(target))throw new IOException();
            }
        }finally{try{File.Delete(file);}catch(IOException){}}
    }
    protected override void Dispose(bool disposing){
        if(disposing){timer.Dispose();foreach(var image in pictures.Values)image.Dispose();}
        base.Dispose(disposing);
    }
    void CheckUI(string folder){
        Directory.CreateDirectory(folder);Show();
        if(Choose(2057)!=0||Choose(3079)!=1||Choose(1040)!=2||Choose(1028)!=3||Choose(1041)!=4||Choose(1055)!=5||Choose(1036)!=0)throw new Exception("locale selection");
        for(int i=0;i<6;i++){
            language.SelectedIndex=i;
            for(int j=0;j<4;j++){
                ShowPage(j);
                using(var image=new Bitmap(Width,Height)){
                    DrawToBitmap(image,ClientRectangle);
                    image.Save(Path.Combine(folder,i+"-"+j+".png"));
                }
            }
        }
    }
    [STAThread] static int Main(string[] args){
        SetProcessDPIAware();Application.EnableVisualStyles();
        bool test=args.Length==2&&args[0]=="--preview";
        using(var wizard=new Wizard(test)){
            if(test){
                try{wizard.CheckUI(args[1]);return 0;}
                catch(Exception ex){File.WriteAllText(Path.Combine(args[1],"error.txt"),ex.ToString());return 2;}
            }
            bool created;
            using(var gate=new System.Threading.Mutex(false,@"Local\V1DesktopWizard",out created)){
                if(!created){MessageBox.Show(wizard.T("duplicate"));return 1;}
                Application.Run(wizard);
            }
        }
        return 0;
    }
}

