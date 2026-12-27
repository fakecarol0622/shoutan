# pixelfx 特效来源与许可

本目录的 `*.png` / `*.json` 是从开源项目 **pixelfx** 导出的像素特效图集。

- 项目：<https://github.com/patch-gg/pixelfx>
- 版本：`main` @ `5294518ce7c72e48b6100a744596e0acf57f2826`（2026-11-12）
- 许可：MIT（Copyright © 2026 Patch、Hugo Duprez），原文见 [LICENSE-pixelfx.txt](./LICENSE-pixelfx.txt)
- 方法来源：Hugo Duprez《How to make (good) pixel art effects with Claude》的思路；pixelfx 由 Patch 维护

## 用到的 14 个特效

| 本工程文件 | pixelfx 特效 id | 游戏里用在哪 |
|---|---|---|
| `hit_spark` | `impacts/hit-spark` | 普通命中火花（随受击方向旋转） |
| `crit_hit` | `impacts/crit-hit` | 暴击星爆 + 破环 |
| `slash` | `melee/sword-slash` | 平底锅扇形挥砍 |
| `cleave` | `melee/heavy-cleave` | 西瓜刀重砍 |
| `thrust` | `melee/thrust` | 烤串签戳刺 |
| `explosion` | `explosions/small-explosion` | 鞭炮落地爆炸 / 臭鸡蛋爆炸 / Boss 倒下 / 打烊时没走掉的 Boss |
| `zap` | `lightning/zap-hit` | 电蚊拍连锁闪电的每一跳 |
| `poof` | `spawn/poof` | 小怪 / 精英怪倒下 |
| `collect` | `pickups/collect-burst` | 捡钢镚 |
| `heal` | `holy/heal` | 喝热汤回血 |
| `slam` | `impacts/ground-slam` | Boss 跳砸震地 |
| `portal` | `spawn/spawn-portal` | Boss 登场 |
| `firework` | `explosions/firework-burst` | 打跑大橘 / 通关收摊烟花 |
| `thunder` | `lightning/thunderclap` | 夜猫王放环形弹幕 |

## 做了哪些改动

导出脚本：[`tools/pixelfx_export.mjs`](../../tools/pixelfx_export.mjs)（只取特效本体，不带 pixelfx 的演示角色和背景）：

1. 用 pixelfx 自带的 `renderFrames(..., { actor: false, seed: 7 })` 渲染出透明底逐帧 RGBA。
2. 裁掉所有帧并集的透明边（留 1px），锚点取原特效的 `origin` 换算到裁剪后坐标。
3. 对尾巴过长的特效截断前 N 帧（如 `small-explosion` 只取前 40 帧），`firework` 每 2 帧取 1 帧。
4. 重新打成等大小帧的网格图集（`<name>.png`）+ 精简 JSON（`<name>.json`：帧宽高、列数、帧数、锚点、fps），
   由 [`scripts/core/pixelfx.gd`](../../scripts/core/pixelfx.gd) 在游戏里用 `AnimatedSprite2D` 播放；
   缩放、旋转、镜像、播放速度、淡出都在游戏侧处理。

重新导出（需要 Node.js 18+ 和一份 pixelfx 源码）：

```powershell
git clone --depth 1 https://github.com/patch-gg/pixelfx ..\pixelfx-src
node tools/pixelfx_export.mjs ..\pixelfx-src
godot --headless --path . --import
```
