"""Patch only Tide Room's own extracted Godot 4.8 Android build directory."""
from pathlib import Path
import shutil
root=Path(__file__).resolve().parents[1]
base=root/'game/android/build'
assert (base/'build.gradle').is_file()
def patch(path,before,after):
 p=base/path
 raw=p.read_text(encoding='utf-8-sig')
 if after in raw:return
 if before not in raw: raise ValueError(f'Unexpected release template {path}')
 p.write_text(raw.replace(before,after,1),encoding='utf8')
if "com.alphacephei:vosk-android" not in (base/'build.gradle').read_text('utf8'):
 patch('build.gradle','dependencies {\n    // Android instrumented','''dependencies {
    implementation "com.alphacephei:vosk-android:0.3.75@aar"
    implementation "net.java.dev.jna:jna:5.18.1@aar"
    // Android instrumented''')
patch('build.gradle',"main.res.srcDirs += ['res']","""main.res.srcDirs += ['res']
        main.assets.srcDirs += ['../../../dev/android/voiceAssets']""")
if "org.godotengine.plugin.v2.TideSpeech" not in (base/'src/main/AndroidManifest.xml').read_text():
 patch('src/main/AndroidManifest.xml','        <profileable','''        <meta-data android:name="org.godotengine.plugin.v2.TideSpeech"
            android:value="org.tideroom.cove.TideSpeech" />
        <profileable''')
out=base/'src/main/java/org/tideroom/cove'
out.mkdir(exist_ok=True,parents=True)
shutil.copyfile(root/'native/android/TideSpeech.java',out/'TideSpeech.java')
rules=base/'proguard-rules.pro'
if 'TideSpeech' not in rules.read_text():
 with rules.open('a') as f:f.write("\n-keep class org.tideroom.cove.TideSpeech { *; }\n-keep class org.vosk.** { *; }\n-keep class com.sun.jna.** { *; }\n")
shutil.copytree(root/'dev/stt/vosk-model-small-cn-0.22',root/'dev/android/voiceAssets/cn022',dirs_exist_ok=True)
print('TideSpeech / cn022 attached')

# Godot creates a variant manifest with mergeOnlyAttributes at export time.
# Add PICO's application tag and launcher category before Gradle merges it.
patch('src/main/AndroidManifest.xml','        <profileable','''        <meta-data android:name="pvr.app.type" android:value="vr" />
        <profileable''')
gradle=(base/'build.gradle')
if 'Tide Room PICO launch support' not in gradle.read_text('utf-8'):
 with gradle.open('a',encoding='utf-8') as f:
  f.write('''
// Tide Room PICO launch support in the generated OpenXR launcher alias.
['debug', 'release'].each { buildKind ->
    def entry = file("src/" + buildKind + "/AndroidManifest.xml")
    if (entry.isFile()) {
        def content = entry.getText('UTF-8')
        def tag = '<category android:name="org.khronos.openxr.intent.category.IMMERSIVE_HMD" />'
        def picoTag = '<category android:name="com.picovr.intent.category.VR" />'
        if (content.contains(tag) && !content.contains(picoTag)) {
            entry.write(content.replace(tag,tag + System.lineSeparator() + '                ' + picoTag), 'UTF-8')
        }
    }
}
''')

patch('src/main/AndroidManifest.xml','    <supports-screens', '''    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" tools:node="remove" />

    <supports-screens''')
