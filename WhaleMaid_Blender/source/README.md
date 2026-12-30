# 重建参考

仅在工程副本中重建，以免覆盖用户编辑。使用 Blender 5.3.1 自带的 Python 与 NumPy。所有命令在副本根目录执行。Windows PowerShell 中将 $b 指向本机的 blender.exe。

```powershell
New-Item -ItemType Directory -Force -Path work,work/stills3,work/frames4,work/logs,preview,game,checks
$env:WHALE_LOD='0'
& $b -b -t 6 --factory-startup --python-exit-code 1 -P source/build.py
& $b -b work/rest.blend -t 6 --python-exit-code 1 -P source/animate.py
& $b -b work/animated.blend -t 6 --python-exit-code 1 -P source/finish.py
$env:WHALE_LOD='1'
& $b -b -t 6 --factory-startup --python-exit-code 1 -P source/build.py
& $b -b work/rest_low.blend -t 6 --python-exit-code 1 -P source/gltf.py
$env:WHALE_LOD='0'
& $b -b Mio.blend -t 6 --python-exit-code 1 -P checks/qa.py
& $b -b Mio.blend -t 6 --python-exit-code 1 -P checks/panel_test.py
& $b -b Mio.blend -t 6 --python-exit-code 1 -P checks/continuity.py
& $b -b Mio.blend -t 6 --python-exit-code 1 -P checks/nail_surface.py
& $b -b Mio.blend -t 6 --python-exit-code 1 -P checks/hand_anatomy.py -- --strict
```

`face.py` 和 `expressions.py` 定义眼眶与口腔曲面、睫毛和形态变化。`tresses.py`、`headdress.py`、`lace.py`、`trim.py` 生成发束和衣饰。`limbs.py` 与 `motion.py` 共享以掌面、桡侧和指尖为基准的局部坐标。`clearance.py` 处理衣裙间距。`studio.py` 配置材质。`mio_look.glsl` 供离线预览使用。
