"""Build a small WinForms starter with embedded illustrations from the local game."""
from pathlib import Path
import os,subprocess,shutil
import sys
root=Path(__file__).resolve().parents[1]
out=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else root/'build'
out.mkdir(parents=True,exist_ok=True)
code=root/'native/pc'
brand=code/'brand'
csc=Path(os.environ['WINDIR'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
exe=out/'潮声小筑.exe'
flags=['/nologo','/platform:x64','/target:winexe','/optimize+','/codepage:65001','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll','/out:'+str(exe),'/win32icon:'+str(brand/'tide.ico'),'/resource:'+str(brand/'cover.jpg')+',cover','/resource:'+str(brand/'wordmark.png')+',brand',str(code/'Dock.cs')]
subprocess.run([csc]+flags,check=True)
for path in [out/'PC/启动潮声小筑.exe',out/'PICO/头显助手.exe']:
    path.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(exe,path)
subprocess.run([exe,'--check'],check=True,creationflags=0x08000000)
print('Launcher built. Visual resources and local checks passed.')
