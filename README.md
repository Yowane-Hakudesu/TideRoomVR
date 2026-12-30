# 潮声小筑 · Tide Room

![窗边的鲸汐](TideRoomVR/native/pc/brand/cover.jpg)

在海边的家里，陪鲸汐吃点心、一起听雨，或者拿着画笔去露台看灯塔。这里收录 Windows 与 PICO Neo3 独立游戏、VRChat 的 PC 世界和可穿戴形象，以及四份可编辑的 Blender 母版。

[下载发行件](https://github.com/Yowane-Hakudesu/tide-room-studio/releases/tag/v1.4.0-vrc.1)　·　[恢复与构建](RESTORE.md)　·　[VRChat 玩法](TideRoomVRC/PLAY.md)　·　[文件校验值](SHA256SUMS)

## 开始游玩

| 设备 | 下载与入口 |
| --- | --- |
| Windows 桌面、PC VR | [Windows 压缩包](https://github.com/Yowane-Hakudesu/tide-room-studio/releases/download/v1.4.0-vrc.1/TideRoom-Windows-x64-1.4.0-Archive.zip) 解压后双击「启动潮声小筑.exe」。也可直接打开 Desktop.cmd 或 SteamVR.cmd。PC VR 需要已就绪的 OpenXR 运行环境。 |
| PICO Neo3 一体机 | [PICO 压缩包](https://github.com/Yowane-Hakudesu/tide-room-studio/releases/download/v1.4.0-vrc.1/TideRoom-PICO-Neo3-1.4.0-Archive.zip) 包含原签名 1.4.0 APK、头显助手和指南。已安装时请用同签名覆盖更新，保留本机存档。 |
| VRChat 世界 | [潮声小筑](https://vrchat.com/home/world/wrld_26315ab3-8f29-4cf7-8ef4-16cd685120eb) 在 Windows 客户端运行，首次备份时为 v1 私有。可见性受 VRChat 账号权限控制。 |
| VRChat Avatar | [鲸汐 · Mio of the Tides](https://vrchat.com/home/avatar/avtr_64b53ad5-6a19-475b-b579-031d29c5a41b) 在 Windows 客户端使用，首次备份时为 v3 公开。可从世界的相框试穿。 |

独立版在手册中选「小屋设置 → 双手校准」调整手腕。轻轻移动手掌摸头，等她抬手再击掌。按左 X 说普通话，桌面按 V。想使用自己的模型服务时，请打开压缩包的「指南.html」并进入「配置 API」。联网对话需要单独开启，默认使用本地规则。VRChat 世界采用 Udon、自主日程和现场互动。

## 工程入口

| 需要编辑的内容 | 路径 |
| --- | --- |
| 鲸汐外观、骨骼与动作 | [Mio.blend](WhaleMaid_Blender/Mio.blend) · [Mio.glb](WhaleMaid_Blender/game/Mio.glb) · [建模代码与校验](WhaleMaid_Blender/source/README.md) |
| 室内与海湾、双手、日常动作 | [房屋](TideRoomVR/Blender/Tide_House.blend) · [双手](TideRoomVR/Blender/Tide_Hands.blend) · [动作](TideRoomVR/Blender/Tide_Actions.blend) |
| 独立游戏、语音与设备助手 | [Godot 工程](TideRoomVR/game/project.godot) · [原生代码](TideRoomVR/native) · [重建工具](TideRoomVR/tools/rebuild.py) |
| VRChat PC | [世界工程](TideRoomVRC/World) · [交互脚本](TideRoomVRC/World/Assets/Tide/Udon) · [可穿戴工程](TideRoomVRC/Avatar) |

下载单独的工程压缩包时，只会看到对应的目录。合并工程时按原目录层级放置。完整仓库可在根目录运行 `python verify.py`，逐项核对 SHA-256。先校验，后用编辑器打开副本。

## 保存范围

这是私人恢复副本。项目的鲸汐依据委托人提供的设计制作。场景、动画、脚本和游戏内素材由本项目制作或已获在本项目中使用的授权。世界的《晨潮》和《灯塔晚风》为本作生成。18 条短叫声已获项目所有者确认可随本作使用。独立游戏的灵感来自 [fatfish-rainhouse](https://github.com/zwxy135/fatfish-rainhouse)。组件及字体许可随 [Notices](TideRoomVR/docs/Notices) 保存。

游戏可在本机读取持有人有权使用的小蓝原件。仓库和发行件均不含该模型、转换结果或私人双角色世界，也不含原始参考、私人照片和录像、签名材料、联网配置、存档、VRChat SDK 缓存及账号数据。只有鲸汐也能直接游玩。请勿将私人原件补进仓库。
