# 守摊儿 —— 夜市保卫战

一款像素风的单屏割草肉鸽动作小游戏（玩法气质参考《土豆兄弟》：固定场地、自动索敌开火、波次之间进货、同名武器合成升级、撑过 20 波）。

你是夜市里的一个小摊主，天黑了，夜猫子、老鼠、鸽子、蟑螂、流浪狗……还有两个专门来收摊的大家伙，都想在你的摊子上揩油。撑到天亮，就算收摊大吉。

- **引擎**：Godot 4.7（GL Compatibility 渲染器），纯 GDScript
- **画面**：640×360 逻辑像素 + 整数倍放大（默认 1280×720）
- **美术**：角色、敌人、道具、UI、场景全部由 `tools/art_gen.gd` 用 GDScript 字符画 + 程序化绘制生成
- **打击特效**：14 个像素特效图集来自开源项目 [pixelfx](https://github.com/patch-gg/pixelfx)（MIT），由 `tools/pixelfx_export.mjs` 裁切、重打包到 `assets/pixelfx/`（详见 [assets/pixelfx/ATTRIBUTION.md](assets/pixelfx/ATTRIBUTION.md)）
- **音效与 BGM**：全部由 `tools/sfx_gen.gd` 合成 WAV（25 个音效 + 3 首循环 BGM）
- **字体**：[Zpix 最像素](https://github.com/SolidZORO/zpix-pixel-font) v3.3.0（MIT），放在 `assets/fonts/zpix.ttf`

## 运行

四种方式，随便挑一种：

1. **双击 `play.bat`** —— 直接用本机 Godot 起游戏窗口，不打开编辑器（`play.bat` 里写的是本机 Godot 路径，换机器时把 `GODOT=` 那行改成你的路径即可）。
2. **双击 `play_web.bat`** —— 在浏览器里玩已导出的网页版（本机起一个 `127.0.0.1:8765` 静态服务并打开浏览器，需要 Node.js；导出产物在 `build/web/`）。
3. **用 Godot 4.7 编辑器**：打开本目录的 `project.godot`，按 F5。
4. **命令行**：`godot --path .`

第一次打开如果字体或贴图没导入，先执行一次 `godot --headless --path . --import`。

导出模板目录（`%APPDATA%\Godot\export_templates\4.7.1.stable\`）里目前有 Windows 桌面模板和 Web 单线程模板：网页版见下面「导出网页版（HTML）」，想导独立 `.exe` 的话在编辑器里 `Project → Export` 加一个 Windows Desktop 预设即可（还没配预设）。

## 怎么玩

| 操作 | 按键 |
|---|---|
| 移动 | WASD / 方向键 / 手柄左摇杆、十字键 |
| 开火 | 不用管，每把武器自动打最近的敌人 |
| 暂停 | Esc / P / 手柄 Start |
| 商店：购买 | 鼠标点卡片，或数字键 1-4 |
| 商店：刷新 | R 或点“刷新”（每次刷新贵 2 钢镚） |
| 商店：卖掉库存 | 直接点“库存”里的武器 / 道具（退 6 折） |
| 商店：下一波 | 回车 / 空格 / 点按钮 |
| 升级三选一 | 鼠标点，或数字键 1-4（阿团是四选一） |
| 静音 / 全屏 / 截图 | M / F11 / F12（截图存到游戏 user:// 目录） |

### 一局的流程

1. **开摊**：从 4 个摊主里挑一个，每人自带一把武器和一条“脾气”。
2. **波次**：每波限时 `20 + 波数` 秒。时间一到就“打烊”：剩下的小怪化作烟溜走，地上的灯笼、钢镚、热汤自动收走，然后进入进货时间。
3. **升级**：吃经验灯笼升级，游戏会暂停让你挑一项属性强化。升级可以在一波里连升好几次。
4. **进货**：4 件货（武器或道具）。**买到同名同级的武器会自动合成升一级**（T1 → T4，名字也会变：烤串签 → 铁签 → 红柳大串 → 霸王签）。武器最多带 6 把。
5. **第 10 波** Boss「大橘」来砸场子；**第 20 波**最终 Boss「夜猫王」。把夜猫王打回老家即通关。
6. 血量归零则摊子被砸，结算时记录到达波次 / 击倒 / 钢镚 / 等级，标题画面会显示最佳纪录（存在 `user://record.cfg`）。

### 摊主

| 摊主 | 脾气 | 起步武器 |
|---|---|---|
| 阿团（汤圆） | 升级时多一个选项；生命 +2 | 烤串签 |
| 老灶（铁锅） | 生命 +6，护甲 +2，移速 -10% | 平底锅 |
| 小辣（小米辣） | 伤害 +25%，生命 -2，移速 +10% | 小鞭炮 |
| 阿卷（煎饼卷） | 收获 +4，拾取范围 +30%，生命 -1 | 弹弓 |

### 12 项属性

最大生命、生命恢复（每 3 秒回一次）、伤害、攻速、暴击率（暴击 = 双倍伤害）、范围（攻击距离 / 爆炸半径 / 旋转半径）、护甲（每次挨打固定减伤）、闪避（上限 60%）、移速、拾取范围、收获（每波打烊时的钢镚分红）、幸运（商店更容易出高阶货）。

### 10 种武器（每种 4 级）

| 武器 | 打法 |
|---|---|
| 烤串签 | 戳刺：向前一捅，穿透一排 |
| 平底锅 / 西瓜刀 | 扇形挥砍：范围伤害 + 击退，西瓜刀暴击更多 |
| 弹弓 | 直线弹丸，单体高射速 |
| 鞭炮 | 抛向怪最多的一堆，飞行途中一直追着预判落点，落地爆炸（落点有橙圈预警） |
| 电蚊拍 | 连锁闪电，最多电 5 个并短暂麻痹 |
| 塑料凳 | 回旋镖：飞出去再飞回来，来回都能打 |
| 水枪 | 近距离扇形喷水，多滴伤害并冲退 |
| 珍珠奶茶 | 穿透弹，被打中的会减速 |
| 电风扇 | 环绕自身的扇叶，持续切割 |

### 32 件道具（普通 / 精良 / 稀有 / 传说四档）

从老干妈辣酱、保温杯、人字拖，到铁皮围裙、板砖、夜明珠、传家宝菜刀、替身汤圆（抵挡一次致命伤）……每档对应不同的价格和商店出现概率，幸运会提高高档货的概率。

### 夜市的常客

老鼠、鸽子（一跳一跳）、夜猫、蟑螂（先抖三下再冲锋）、流浪狗（皮厚、抗击退）、蚊子（走位飘）、熊孩子（远程丢石子）、**小毛贼**（摸走你的钢镚，打死它双倍吐出来）、臭鸡蛋（闪红光就爆）、精英怪（戴小皇冠，血厚掉落多）、Boss 大橘 / 夜猫王（冲锋、跳砸震地、摇人、夜猫王还会环形弹幕，40% 血以下狂暴）。

## 工程结构

```
project.godot / main.tscn
scripts/
  main.gd                主流程 + 战斗调度（刷怪、伤害结算、掉落、Boss 事件）
  data/defs.gd           全部数值与文案：属性、角色、武器、道具、敌人、升级、波次规则
  core/
    art.gd               贴图缓存、像素字体、配色、九宫格样式
    audio.gd             音效 / BGM 播放（autoload: Audio）
    fx.gd                打击感层：粒子、飘字、冲击波、闪屏、顿帧、调用 pixelfx 图集特效
    pixelfx.gd           pixelfx 图集动画播放器（AnimatedSprite2D，播完自动释放，带并发上限）
    shake_cam.gd         只改 offset 的震屏相机（trauma² 衰减）
    run_state.gd         单局状态：属性汇总、背包、商店报价、合成 / 卖出
  entities/
    player.gd  enemy.gd  weapon_ctl.gd  projectile.gd  pickup.gd
  world/
    arena.gd             场地背景（一次性 _draw）
    wave_director.gd     刷怪节奏、精英概率、Boss 出场时机
  ui/
    ui_kit.gd  hud.gd  title_screen.gd  char_select.gd
    level_up_screen.gd  shop_screen.gd  pause_screen.gd  end_screen.gd
tools/
  pixel_lib.gd  art_gen.gd    像素美术生成器（字符画 → 描边 → PNG + 预览拼图）
  sfx_gen.gd                  WAV 合成器（音效 + 3 首 BGM）
  pixelfx_export.mjs          从 pixelfx 源码导出/裁切/重打包特效图集（Node 18+，仅重新导出时需要）
  harness.gd / autoplay.gd / bot_test.gd    截图与自动冒烟测试
assets/
  gen/*.png          生成的 120 张贴图（已在工程里，可直接跑）
  gen/audio/*.wav    生成的 28 个音频文件
  pixelfx/*.png|json 14 个 pixelfx 特效图集 + 精简 JSON（含 ATTRIBUTION.md 与 MIT 许可原文）
  fonts/zpix.ttf
```

调数值只需要改 `scripts/data/defs.gd`（武器表、道具表、敌人表、波次倍率），文案也都在那里面。

## 重新生成资源

```powershell
# 重新生成全部贴图（同时把预览拼图写到 tools/out/prev_*.png）
godot --headless --path . --script res://tools/art_gen.gd
# 重新合成全部音效与 BGM
godot --headless --path . --script res://tools/sfx_gen.gd
# 重新导入资源
godot --headless --path . --import
```

贴图怎么来的：`tools/pixel_lib.gd` 里有一张固定 32 色的调色板，sprite 用字符画写出剪影与色块，生成时统一自动描 1px 墨线（`outlined()`），所以轮廓和光照（左上受光、右下压暗）是一致的。Boss 两只大猫是程序化画出来的（椭圆 + 三角形 + 蒙版叠色），脚本在 `art_gen.gd` 的 `make_cat_boss()`。

重新导出 pixelfx 特效（已导出的图集就在 `assets/pixelfx/`，平时不用跑）：

```powershell
git clone --depth 1 https://github.com/patch-gg/pixelfx ..\pixelfx-src
node tools/pixelfx_export.mjs ..\pixelfx-src
godot --headless --path . --import
```

### pixelfx 特效怎么用的

`scripts/core/pixelfx.gd` 读 `assets/pixelfx/<name>.json` + `.png`（等大小帧的网格图集），第一次用到时才加载，用 `AnimatedSprite2D` 播一遍就自动释放，每个特效有并发上限（比如命中火花最多 14 个同时存在），定向特效会自动旋转 / 镜像：

| 事件 | 特效 | 事件 | 特效 |
|---|---|---|---|
| 普通命中 | `hit_spark`（带受击方向） | 暴击 | `crit_hit` |
| 烤串签戳刺 | `thrust` | 平底锅 / 西瓜刀挥砍 | `slash` / `cleave` |
| 鞭炮 / 臭鸡蛋爆炸 | `explosion` | 电蚊拍连锁 | `zap`（每一跳） |
| 小怪 / 精英倒下 | `poof`（小 / 大） | 捡钢镚 | `collect` |
| 喝热汤 | `heal` | Boss 跳砸 | `slam` |
| Boss 登场 | `portal` | 夜猫王环形弹幕 | `thunder` |
| 打跑大橘 / 通关 | `firework` | | |

导出时做的改动（裁透明边、截掉过长的尾巴、隔帧抽样、重新打图集）和每个特效的来源对照写在 [assets/pixelfx/ATTRIBUTION.md](assets/pixelfx/ATTRIBUTION.md)。

## 自动测试

```powershell
# 机器人 4 倍速打通 20 波：验证 升级 / 商店买卖 / 刷新 / 合成 / 大橘 / 夜猫王 / 通关结算
godot --headless --path . res://tools/autoplay.tscn
# 无作弊走位机器人（粗测前期难度）+ 10 种武器 × 4 个等级逐一开火
godot --headless --path . res://tools/bot_test.tscn
# 窗口运行并截图到 tools/out/shot_*.png（标题、选人、战斗、暂停、商店、升级、两个 Boss、通关）
godot --path . res://tools/harness.tscn
```

## 导出网页版（HTML）

需要 Godot 4.7.1 的 Web 导出模板：`%APPDATA%\Godot\export_templates\4.7.1.stable\web_nothreads_release.zip`
（官方模板整包 1.2GB，只缺这一个文件时可以从整包里单独取，服务器上只需要它约 10MB）。

```powershell
godot --headless --path . --export-release "Web" build/web/index.html
```

**已发布**：<https://fakecarol0622.github.io/shoutan/>。仓库 `main` 分支是工程源码，`gh-pages` 分支只放 `build/web` 的产物。更新网页版的流程：

```powershell
godot --headless --path . --export-release "Web" build/web/index.html
git worktree add .pages gh-pages          # 第一次需要
Copy-Item build\web\* .pages -Recurse -Force
cd .pages; git add -A; git commit -m "web build"; git push; cd ..
git worktree remove .pages
```

导出到 `build/web/`（已在 `.gitignore` 里，`build/.gdignore` 让 Godot 不扫描它）：

| 文件 | 大小 | 说明 |
|---|---|---|
| `index.html` | 5 KB | 入口页，canvas 自适应窗口、整数缩放到 640×360 |
| `index.js` | 273 KB | Godot 启动脚本 |
| `index.wasm` | 38.6 MB | 引擎本体（首次加载稍慢，之后走浏览器缓存） |
| `index.pck` | 7.0 MB | 游戏资源包（贴图 / 音频 / pixelfx 图集 / 字体 / 脚本） |
| `index.audio.*.js`、`index.png` 等 | 小 | 音频 worklet 与图标 |

注意：

- **不能直接双击 `index.html`**（`file://` 会被浏览器拦），要起一个静态服务器或丢到 itch.io / GitHub Pages / 任意静态托管。
  本地预览：`npx serve build/web` 或 `python -m http.server -d build/web 8765`，然后开 `http://127.0.0.1:8765/`。
- 浏览器要求先有一次用户交互才能出声，所以第一次点击画布 / 按空格后才会有音乐和音效。
- 存档（`user://record.cfg`）在网页版存到浏览器的 IndexedDB 里，清浏览器数据就没了。
- 用的是 `variant/thread_support=false`（单线程）模板，不需要 COOP/COEP 响应头，任何静态托管都能跑。
- 网页版里没有系统字体兜底，界面文字只能用 zpix 字库里有的字（`▶` 就没有，按钮上用的是 `→`）。

## 打击感与画面上的取舍

- **受击反馈是叠出来的**：命中飘数字（暴击更大更黄）+ 闪白 + 粒子 + 击退 + 轻微震屏，暴击和击杀有单独音效；玩家挨打额外有顿帧、红屏闪、无敌闪烁。
- **武器开火有“身子一顶”**：每次出手玩家会朝目标方向小顶一下并压扁回弹（squash & stretch），手感比纯站桩好很多。
- **震屏只动相机 offset**，用 trauma² 衰减 + 正弦采样，不抖动实体，也不会嗡嗡乱颤。
- **顿帧用真实时间计时**，不会和 `Engine.time_scale` 互相卡死；暂停时会强制复位。
- **场地只在启动时 `_draw` 一次**（40×23 块砖 + 水洼 + 灯笼串 + 摊位 + 箱子路锥），玩家脚下有一团加色暖光，其余全是暗色，战斗信息才抢眼。
- 文案刻意写得像夜市里的人话（“大橘为重，先跑为敬”“欲练此功，先掉层血”），每波开场提示也会顺手教一条机制。

## 已知取舍

- 单屏固定场地，没有镜头跟随（只需要震屏）。
- 商店没有“锁定”功能；道具图标是 12×12 的字符画，个别小图标辨识度一般。
- 音效和 BGM 是程序合成的，够用、有反馈，但谈不上编曲。
- 只在 Windows + Godot 4.7.1（桌面版）和 Chromium 内核浏览器（网页版）上验证过；没有触屏虚拟摇杆，网页版适合键盘玩。

## 来源与许可

- 代码、像素美术（角色 / 敌人 / 道具 / UI / 场景）、音效、BGM：本项目内原创，由 `tools/` 下的代码生成。
- 打击特效：来自 [patch-gg/pixelfx](https://github.com/patch-gg/pixelfx)（`main` @ `5294518`，MIT License，© 2026 Patch、Hugo Duprez）。只导出了 14 个特效并做了裁切与重打包，许可原文在 `assets/pixelfx/LICENSE-pixelfx.txt`，对照表在 `assets/pixelfx/ATTRIBUTION.md`。
- 字体：Zpix（最像素）v3.3.0 — MIT License — <https://github.com/SolidZORO/zpix-pixel-font>
- 玩法参考《Brotato》与《吸血鬼幸存者》这类“自动开火 + 波次之间配装”的肉鸽，没有使用它们的任何素材或代码。
