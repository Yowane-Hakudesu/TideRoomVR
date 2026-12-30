from pathlib import Path
import subprocess,os,shutil,zipfile
root=Path(__file__).resolve().parents[1]
out=root/'build/PC/Voice'
out.mkdir(parents=True,exist_ok=True)
src=root/'dev/stt'
with zipfile.ZipFile(next(src.glob('vosk-*.whl'))) as z:
 for entry in z.namelist():
  if entry.endswith('.dll'): (out/Path(entry).name).write_bytes(z.read(entry))
shutil.copytree(src/'vosk-model-small-cn-0.22',out/'model',dirs_exist_ok=True)
compiler=Path(os.environ['WINDIR'])/'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
subprocess.run([str(compiler),'/nologo','/target:exe','/platform:x64','/optimize+','/r:System.Web.Extensions.dll','/out:'+str(out/'TideVoice.exe'),str(root/'native/pc/TideVoice.cs')],check=True)
print('Windows local recognizer built.')

