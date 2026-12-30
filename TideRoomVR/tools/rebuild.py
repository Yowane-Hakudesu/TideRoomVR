"""Rebuild Tide Room on Windows in an editable copy. No download of personal data or signing keys."""
from pathlib import Path
import argparse, hashlib, os, shutil, subprocess, sys, zipfile
root = Path(__file__).resolve().parents[1]
game, dev, build = root/'game',root/'dev',root/'build'
ap=argparse.ArgumentParser(description=__doc__)
ap.add_argument('--godot',type=Path,required=True,help='Godot 4.8 stable console executable')
ap.add_argument('--platform',choices=['PC','PICO','both'],default='both')
ap.add_argument('--pc-runtime',type=Path,help='Voice directory from the verified Windows archive')
ap.add_argument('--templates',type=Path,default=Path(os.getenv('APPDATA','.'))/'Godot/export_templates/4.8.stable')
ap.add_argument('--gradle-zip',type=Path,help='Optional copy of the official Gradle 8.14.5 bin ZIP')
args=ap.parse_args()
exe=args.godot.resolve(strict=True)
templates=args.templates.resolve(strict=True)
def run(command):
    subprocess.run([str(s)for s in command],cwd=root,check=True)
def copy_dep(source,dest):
    if not source.is_file():raise FileNotFoundError(source)
    dest.parent.mkdir(exist_ok=True,parents=True)
    shutil.copyfile(source,dest)
def android():
    target=game/'android/build'
    if target.exists():
        raise SystemExit('Use a clean copy without game/android/build. Existing Android projects are preserved.')
    target.mkdir(parents=True)
    with zipfile.ZipFile(templates/'android_source.zip')as z:
        if any(not (target/n).resolve().is_relative_to(target) for n in z.namelist()):raise ValueError('Invalid template path')
        z.extractall(target)
    (target.parent/'.build_version').write_text('4.8.stable\n','utf8')
    (target/'.gdignore').touch()
    def patch(name,old,new):
        p=target/name
        data=p.read_text('utf8')
        if old not in data:raise ValueError('Template does not match 4.8 stable: '+name)
        p.write_text(data.replace(old,new,1),'utf8')
    patch('dataLib/build.gradle','    compileSdk = versions.compileSdk','    compileSdk = versions.compileSdk\n    buildToolsVersion versions.buildTools')
    patch('gradle.properties','org.gradle.jvmargs=-Xmx4536m','org.gradle.jvmargs=-Xmx2016m\norg.gradle.workers.max=3\norg.gradle.daemon=false')
    if args.gradle_zip:
        f=args.gradle_zip.resolve(strict=True)
        with f.open('rb')as data:
            if hashlib.file_digest(data,'sha256').hexdigest()!='6f74b601422d6d6fc4e1f9a1ab6522f642c2fdcbc15ae33ebd30ba3d7198e854':raise ValueError('Expected Gradle 8.14.5 bin')
        patch('gradle/wrapper/gradle-wrapper.properties',r'https\://services.gradle.org/distributions/gradle-8.14.5-bin.zip',f.as_uri())
    run([sys.executable,root/'tools/link_android.py'])
if args.pc_runtime:
    voice=args.pc_runtime.resolve(strict=True)
    for name in ['README','am/final.mdl','conf/mfcc.conf','conf/model.conf','graph/Gr.fst','graph/HCLr.fst','graph/disambig_tid.int','graph/phones/word_boundary.int','ivector/final.dubm','ivector/final.ie','ivector/final.mat','ivector/global_cmvn.stats','ivector/online_cmvn.conf','ivector/splice.conf']:
        copy_dep(voice/'model'/name,dev/'stt/vosk-model-small-cn-0.22'/name)
if args.platform!='PC':android()
run([exe,'--headless','--path',game,'--import'])
if args.platform!='PICO':
    pc=build/'PC'
    pc.mkdir(parents=True,exist_ok=True)
    run([exe,'--headless','--path',game,'--export-release','PC',pc/'TideRoom.exe'])
    if args.pc_runtime:
        folder=pc/'Voice'
        for name in ('libgcc_s_seh-1.dll','libstdc++-6.dll','libvosk.dll','libwinpthread-1.dll'):
            copy_dep(voice/name,folder/name)
        shutil.copytree(dev/'stt/vosk-model-small-cn-0.22',folder/'model',dirs_exist_ok=True)
        csc=Path(os.environ['WINDIR'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
        run([csc,'/nologo','/target:exe','/platform:x64','/optimize+','/r:System.Web.Extensions.dll','/out:'+str(folder/'TideVoice.exe'),root/'native/pc/TideVoice.cs'])
    else:
        run([sys.executable,root/'tools/windows_voice.py'])
    for name,mode in [('Desktop','off'),('SteamVR','on')]:
        (pc/(name+'.cmd')).write_bytes(('@echo off\r\nstart "" /D "%~dp0" "%~dp0TideRoom.exe" --xr-mode '+mode+'\r\n').encode('ascii'))
    copy_dep(root/'docs/指南.html',pc/'指南.html')
    shutil.copytree(root/'docs/Notices',pc/'Notices',dirs_exist_ok=True)
    run([sys.executable,root/'tools/windows_dock.py'])
    if (pc/'TideRoom.pck').stat().st_size<50000000:raise RuntimeError('PC assets not exported')
    print('TIDE_BUILD_PC OK',flush=True)
if args.platform!='PC':
    out=build/'unsigned/TideRoom.apk'
    if out.exists(): raise FileExistsError('Use a new build folder')
    out.parent.mkdir(parents=True,exist_ok=True)
    run([exe,'--headless','--path',game,'--export-release','PICO',out])
    with zipfile.ZipFile(out)as zip:
        names=zip.namelist()
        if zip.testzip()or not all(n in names for n in ('assets/audio/reactions.bank','assets/cn022/am/final.mdl','lib/arm64-v8a/libgodot_android.so')):raise RuntimeError('Incomplete APK')
    print('TIDE_BUILD_PICO UNSIGNED OK. Align and sign outside the repository before installing.',flush=True)

