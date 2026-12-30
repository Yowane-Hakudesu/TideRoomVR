# 恢复潮声小筑

版本为独立游戏 1.4.0、VRChat 世界 PC v1、Avatar PC v3。制作环境使用 Windows x64、Blender 5.3.1、Godot 4.8 stable、Unity 2022.3.22f1 和 VRChat SDK 3.10.7。所有 SDK、编辑器和签名工具使用各自的官方安装方式。

## 一、先核对文件

- **只想玩**。在 [Release](https://github.com/Yowane-Hakudesu/tide-room-studio/releases/tag/v1.4.0-vrc.1) 选择 Windows 或 PICO 压缩包。用 `Get-FileHash -Algorithm SHA256 -LiteralPath .\文件名.zip` 与该页的 `SHA256SUMS.txt` 对照。解压后将「指南.html」与程序、Notices 放在同一层。升级请使用已签名的原版 APK。
- **恢复全部工程**。在有权限的账号下克隆仓库，或下载该标签的源码 ZIP。保留原始目录层级，首次打开前用 Python 3.11 或更高版本运行 `python verify.py`。该程序只读取清单内的文件。
- **恢复单个工程**。Blender、Godot、VRChat World、VRChat Avatar 压缩包各有独立的 `SHA256SUMS`。先在每个包里单独运行 `python verify.py`。如需组合，只复制其中的 TideRoomVR、TideRoomVRC 或 WhaleMaid_Blender 目录，保留各份校验清单。
- **批量核对发行件**。把 6 个 ZIP 和 `SHA256SUMS.txt` 放在同一目录，运行 `python 路径\verify.py 路径\SHA256SUMS.txt`。Windows、PICO 解压后的内部清单也可同样检查。校验后在新副本中开发，编辑器会重写部分导入文件。

## 二、独立游戏

直接用 Godot 的项目管理器打开 `TideRoomVR/game/project.godot`，等待首次资源导入完成。项目已有生成完成的角色、场景、LOD、字体、中文识别桥接代码和短叫声库。缺少可选的外部 VRM 时，住客会使用鲸汐外观。按 F5 启动会使用这台电脑原有的玩家配置。需要隔离时，在工程副本中将项目设置里的 `application/config/custom_user_dir_name` 改为新的名称。

### 在 Windows 上从源码重新导出

在简短的可写路径中准备新的源码副本，使用 UTF-8，保留子目录。以下示例从仓库根目录运行。把路径换成本机实际位置。

1. 安装 Godot 4.8 stable 标准版和同版本导出模板。构建器要求 Windows x64、.NET Framework 4.8 编译器和 Python 3.11 或更新版本。
2. 下载并校验本版本 Windows 压缩包，解压后准备其中的 `Voice` 目录。此步骤复用已验证的 Vosk 运行库和词典，语音桥接程序会从 C# 重新编译。PICO 单独构建也可复用这个离线词典。
3. 如需 PICO，在 Godot 编辑器的 Android 导出设置中配置 Android SDK 和 JDK。验证环境为 JDK 21、Android 36 平台、Build Tools 36.1.0、Platform Tools、Gradle 8.14.5。把 JAVA_HOME 指向 JDK 根目录，ANDROID_HOME 指向 Android SDK。需要能从 Maven 获取 Vosk Android 0.3.75、JNA 5.18.1 与 Android Gradle 依赖，或已在 Gradle 缓存中备好。
4. 首次运行前保持 `game/android/build` 不存在。工具从官方模板生成该目录，补上语音桥、PICO 启动标签、头显资源和 Gradle 配置。若该目录已经存在，工具会停止并保留已有 Android 工程。可在另一个干净副本中重建。

```powershell
$godot = 'C:\Tools\Godot\Godot_v4.8-stable_win64_console.exe'
$templates = "$env:APPDATA\Godot\export_templates\4.8.stable"
$voice = 'C:\BuildInput\TideRoom-Windows-x64-1.4.0-Archive\Voice'
python .\TideRoomVR\tools\rebuild.py --godot $godot --templates $templates --pc-runtime $voice --platform both
```

只打电脑包可改为 `--platform PC`，只需 Android 时可改为 `--platform PICO`。若已备好官方 `gradle-8.14.5-bin.zip`，用 `--gradle-zip` 指向该文件，脚本会先检查 SHA-256。Windows 的模板需同时安装在该 Godot 实例能发现的导出模板目录。也可从上游另行准备 `vosk-0.3.45-py3-none-win_amd64.whl` 和已解压的 `vosk-model-small-cn-0.22`，放入 `TideRoomVR/dev/stt`，届时省略 `--pc-runtime`。

- 电脑输出在 `TideRoomVR/build/PC`。`Desktop.cmd` 强制桌面，`SteamVR.cmd` 启用 OpenXR。从源码可在控制台加 `--xr-mode off -- --skip --test --test-house --high` 或 `--lite`。正常完成会出现 `TIDE_HOUSE` 和 `faults=[]`。
- 一体机输出为 `TideRoomVR/build/unsigned/TideRoom.apk`，包名 `org.tideroom.cove`，版本号 7，ARM64，最低 Android API 29，目标 35。**该输出未签名，不能直接覆盖头显上的正式版。** 在仓库外用 Android Build Tools 的 zipalign 对齐，再用原作者持有的发布密钥通过 apksigner 签名，最后运行 `apksigner verify --verbose` 和 `zipalign -c -P 16 4`。原签名密钥独立离线保管，不随任何压缩包提供。仅恢复游戏可直接用已签名发行件。
- 编译器生成的程序标识和 Godot 首次导入的子资源标识可能不同。SHA-256 用于核对归档文件。自行构建的文件另外检查资源、启动、交互和签名。

## 三、VRChat PC / 桌面和 PC VR

1. 安装 Unity 2022.3.22f1 与 Windows 构建支持。在 VRChat Creator Companion 中分别添加已存在的 `TideRoomVRC/World` 和 `TideRoomVRC/Avatar` 项目，按各自的 `Packages/vpm-manifest.json` 恢复包。两个项目都使用 Base 3.10.7，另各自安装 Worlds 或 Avatars 3.10.7。每个目录都是一个完整的 Unity 项目。
2. 等待 Unity 导入并完成脚本重载。World 使用 TextMesh Pro 3.0.6。首次打开若出现导入提示请选择 **Import TMP Essentials**，也可在 Window → TextMeshPro → Import TMP Essential Resources 中导入。SDK 会在本机自动生成 UdonSharp 工具脚本和已编译程序。仓库只存项目自己的资源、场景、源码、元数据和包清单。
3. **世界导入分两步**。初次打开后先等 SDK 生成工具脚本，关闭并重开一次，待编译结束。再运行菜单 **Tide Room → Verify restored scene**。如果首次批处理同时完成导入和校验，可能短暂提示无法取得新生成工具脚本的 C# 类。完成脚本重载后再执行校验。菜单会编译自己的 UdonSharp 源码，并检查动作、中文字符、脚本、材质、舞台和世界编号。
4. Avatar 也有同名校验菜单，检查 Humanoid、形态键、口型、菜单、网格和已有关联。两份校验都只检查本地工程，看到 Console 中 `TIDE-PASS` 即通过。世界可用 SDK 的 Build & Test 进行本地验证，Avatar 可用 SDK 本地构建。多人和 PC VR 跟踪应另做联机实机测试。
5. 再次发布前核实登录账号和条目权属。工程已保留原编号，不要 Detach 或创建副本。可见性以 VRChat 实际记录为准。首次备份时世界的 `canPublish` 为 false，需平台开放 Community Labs 发布资格后才能申请公开。[官方说明](https://creators.vrchat.com/worlds/submitting-a-world-to-be-made-public/)

| 场景 | 原条目 | 恢复检查 |
| --- | --- | --- |
| `World/Assets/TideRoom.unity` | [wrld_26315ab3-8f29-4cf7-8ef4-16cd685120eb](https://vrchat.com/home/world/wrld_26315ab3-8f29-4cf7-8ef4-16cd685120eb) | 1,868 个对象，148 个有效 Udon 组件，58 个动作，30 个音频，20 个蒙皮渲染器 |
| `Avatar/Assets/Mio.unity` | [avtr_64b53ad5-6a19-475b-b579-031d29c5a41b](https://vrchat.com/home/avatar/avtr_64b53ad5-6a19-475b-b579-031d29c5a41b) | Humanoid、114 根骨骼、121 个形态、15 个口型、2 个蒙皮渲染器 |

上述工程保存可编辑源内容。VRChat 的分发副本、SDK 上传工具、登录态与缓存均不在备份内。独立版的 PICO APK 与 VRChat Android 是两种不同的交付物，本次 VRChat 工程仅面向 Windows。

## 四、Blender 美术母版

在 Blender 5.3.1 中用 File → Open 打开目标文件。已检查四份文件的外链，所需的三张织物图已打包进鲸汐相关母版，无外部链接库。

| 文件 | 内容 |
| --- | --- |
| `WhaleMaid_Blender/Mio.blend` | 主角色、材质、表情与绑定，35 个动作数据块。使用 Text Editor 阅读内置说明。手工核对脚本后可在当前会话运行内置的 Mio_Controls.py。 |
| `TideRoomVR/Blender/Tide_Actions.blend` | 小屋专用动作母版，47 个动作数据块。 |
| `TideRoomVR/Blender/Tide_Hands.blend` | 独立第一人称双手与控制骨架。 |
| `TideRoomVR/Blender/Tide_House.blend` | 室内、露台和海湾的可编辑场景。波浪、灯光、天气及交互逻辑由引擎补充。 |

重建鲸汐的建模脚本与局部测试见 `WhaleMaid_Blender/source/README.md`。额外的房屋生成、人物动作、手和低模工具位于 `TideRoomVR/tools`。这些生成脚本用于继续创作，日常构建直接使用已有的 .blend 和 `game/art` 中的 GLB，无需重新烘焙。

## 五、须在私人设备上另外保留的内容

- Windows 存档为 `%APPDATA%\TideRoomVR` 中的 home.json 和 home.bak。退出游戏以后再备份。头显进度在头显的应用目录中。
- 只在有权持有的本机导入获授权的可选外部模型。不要把原始 VRM、模型的转换缓存或私人测试场景加入 Git。
- 个人 API 配置、Android 签名材料、原始图像和录音单独保管。更换电脑后使用启动器重新配置服务，避免把密钥发到聊天或版本库中。
