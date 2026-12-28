extends Node
# 主流程：标题 → 选人 → 波次战斗 → 升级 / 进货 → 下一波 …… → 结算。
# 同时扮演战斗调度中心：生成弹道、结算伤害、掉落、Boss 事件。

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")
const RunStateScript := preload("res://scripts/core/run_state.gd")
const FxScript := preload("res://scripts/core/fx.gd")
const ShakeCamScript := preload("res://scripts/core/shake_cam.gd")
const ArenaScript := preload("res://scripts/world/arena.gd")
const DirectorScript := preload("res://scripts/world/wave_director.gd")
const PlayerScript := preload("res://scripts/entities/player.gd")
const EnemyScript := preload("res://scripts/entities/enemy.gd")
const ProjectileScript := preload("res://scripts/entities/projectile.gd")
const PickupScript := preload("res://scripts/entities/pickup.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const TitleScript := preload("res://scripts/ui/title_screen.gd")
const SelectScript := preload("res://scripts/ui/char_select.gd")
const ShopScript := preload("res://scripts/ui/shop_screen.gd")
const LevelUpScript := preload("res://scripts/ui/level_up_screen.gd")
const PauseScript := preload("res://scripts/ui/pause_screen.gd")
const EndScript := preload("res://scripts/ui/end_screen.gd")

enum State { TITLE, SELECT, WAVE, LEVELUP, SHOP, PAUSE, GAMEOVER, WIN }

const RECORD_PATH := "user://record.cfg"

const WAVE_FLAVOR := [
	"",
	"开张！先把烤串签热一热。",
	"隔壁摊的猫已经开始转悠了。",
	"看紧钢镚，小毛贼的手很快。",
	"蟑螂冲锋前会先抖三下。",
	"鸽子看着人畜无害，啄人挺疼。",
	"臭鸡蛋闪红光的时候，离它远点。",
	"流浪狗皮厚，靠暴击和穿透。",
	"蚊子爱走位，别被它绕晕。",
	"熊孩子站得远，优先揍他。",
	"",
	"多囤点道具，后面越来越难。",
	"电蚊拍连锁起来很解压。",
	"商店里买同名武器，会自动合成升级。",
	"每 5 波会明显变难，撑住。",
	"范围大了，平底锅抡得更爽。",
	"护甲减固定伤害，闪避看脸。",
	"收获越高，每波结束拿的钢镚越多。",
	"幸运高了，商店更容易出好货。",
	"最后一波！把夜猫王打回老家。",
]

var state: int = State.TITLE
var run: RefCounted = null
var director: RefCounted = null

var world: Node2D
var arena: Node2D
var pickups_root: Node2D
var enemies_root: Node2D
var projectiles_root: Node2D
var fx: Node2D
var player: Node2D = null
var cam: Camera2D
var glow: Sprite2D
var hud: Control
var screen_root: Control
var title_screen: Control
var select_screen: Control
var shop_screen: Control
var levelup_screen: Control
var pause_screen: Control
var end_screen: Control
var flash_rect: ColorRect
var fade_rect: ColorRect

var enemies: Array = []
var boss = null
var wave_time_left := 0.0
var wave_total := 1.0
var levelup_queue := 0
var _levelup_context := "wave"
var _wave_bonus := 0
var _auto_collect := false
var _ending := ""
var _pending_endscreen := 0.0
var _record := {"best_wave": 0, "wins": 0, "kills": 0}
var _mute_flash := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_load_record()
	_build_scene()
	_goto_title()

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Art.clear_cache()

# ────────────────────────────── 初始化 ──────────────────────────────

func _setup_input() -> void:
	_add_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_add_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_add_action("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add_action("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add_action("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])

func _add_action(action: String, keys: Array, buttons := [], axes := []) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, 0.25)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[0]
		jm.axis_value = a[1]
		InputMap.action_add_event(action, jm)

func _build_scene() -> void:
	world = Node2D.new()
	world.name = "World"
	# Main 自己是 ALWAYS（暂停时也要处理界面），世界必须单独标成 PAUSABLE，
	# 否则 get_tree().paused = true 冻不住玩家/敌人/武器，升级和暂停界面背后战斗会继续跑
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)

	arena = ArenaScript.new()
	world.add_child(arena)

	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow = Sprite2D.new()
	glow.texture = Art.tex("fx_glow")
	glow.material = mat
	glow.modulate = Color(1.0, 0.82, 0.6, 0.2)
	glow.scale = Vector2(2.6, 2.6)
	glow.z_index = 1
	glow.visible = false
	world.add_child(glow)

	pickups_root = Node2D.new()
	pickups_root.name = "Pickups"
	world.add_child(pickups_root)

	enemies_root = Node2D.new()
	enemies_root.name = "Enemies"
	world.add_child(enemies_root)

	projectiles_root = Node2D.new()
	projectiles_root.name = "Projectiles"
	world.add_child(projectiles_root)

	fx = FxScript.new()
	fx.name = "Fx"
	world.add_child(fx)

	cam = ShakeCamScript.new()
	cam.position = Vector2(320.0, 180.0)
	world.add_child(cam)
	cam.make_current()
	fx.cam = cam

	# ── UI 层
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)

	hud = HudScript.new()
	hud.visible = false
	ui_layer.add_child(hud)

	screen_root = Control.new()
	screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_root.theme = Art.theme()
	ui_layer.add_child(screen_root)

	title_screen = TitleScript.new()
	screen_root.add_child(title_screen)
	title_screen.start_pressed.connect(_goto_select)

	select_screen = SelectScript.new()
	screen_root.add_child(select_screen)
	select_screen.chosen.connect(_on_char_chosen)
	select_screen.back_pressed.connect(_goto_title)

	levelup_screen = LevelUpScript.new()
	screen_root.add_child(levelup_screen)
	levelup_screen.chosen.connect(_on_levelup_chosen)

	shop_screen = ShopScript.new()
	screen_root.add_child(shop_screen)
	shop_screen.next_wave_requested.connect(_on_next_wave)

	pause_screen = PauseScript.new()
	screen_root.add_child(pause_screen)
	pause_screen.resume_pressed.connect(_resume_from_pause)
	pause_screen.restart_pressed.connect(_on_pause_restart)
	pause_screen.quit_pressed.connect(_on_pause_quit)

	end_screen = EndScript.new()
	screen_root.add_child(end_screen)
	end_screen.retry_pressed.connect(_on_retry)
	end_screen.title_pressed.connect(_on_end_to_title)

	# ── 覆盖层：暗角 + 闪屏
	var overlay := CanvasLayer.new()
	overlay.layer = 5
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	var vig := TextureRect.new()
	vig.texture = Art.tex("fx_vignette")
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(vig)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(flash_rect)
	fx.flash_rect = flash_rect

	# ── 转场黑幕
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 10
	fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.05, 0.03, 0.08, 0.0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade_rect)

func _fade(dur := 0.3) -> void:
	fade_rect.color = Color(0.05, 0.03, 0.08, 1.0)
	var tw := fade_rect.create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, dur)

func _load_record() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RECORD_PATH) == OK:
		_record.best_wave = int(cfg.get_value("record", "best_wave", 0))
		_record.wins = int(cfg.get_value("record", "wins", 0))
		_record.kills = int(cfg.get_value("record", "kills", 0))

func _save_record() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("record", "best_wave", _record.best_wave)
	cfg.set_value("record", "wins", _record.wins)
	cfg.set_value("record", "kills", _record.kills)
	cfg.save(RECORD_PATH)

# ────────────────────────────── 画面切换 ──────────────────────────────

func _show_screen(s: Control) -> void:
	for scr in [title_screen, select_screen, levelup_screen, shop_screen, pause_screen, end_screen]:
		if scr != null:
			scr.visible = (scr == s)
	# 商店 / 升级是整屏菜单，HUD 在底下露着只会添乱；暂停时留着方便看血条
	if run != null and state != State.TITLE:
		hud.visible = s == null or s == pause_screen

func _clear_world() -> void:
	for root in [pickups_root, enemies_root, projectiles_root]:
		for c in root.get_children():
			c.queue_free()
	for c in fx.get_children():
		c.queue_free()
	fx._parts.clear()
	enemies.clear()
	boss = null
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = null
	if glow != null:
		glow.visible = false
	fx.cancel_hitstop()

func _goto_title() -> void:
	get_tree().paused = false
	state = State.TITLE
	_clear_world()
	run = null
	hud.visible = false
	title_screen.set_record(int(_record.best_wave), int(_record.wins), int(_record.kills))
	_show_screen(title_screen)
	Audio.play_music("bgm_shop")

func _goto_select() -> void:
	state = State.SELECT
	_show_screen(null)
	select_screen.open()
	_show_screen(select_screen)

func _on_char_chosen(char_id: String) -> void:
	select_screen.close()
	start_run(char_id)
	_fade(0.35)

func start_run(char_id: String) -> void:
	_clear_world()
	run = RunStateScript.new()
	run.setup(char_id, -1)
	director = DirectorScript.new()
	levelup_queue = 0
	_levelup_context = "wave"
	_wave_bonus = 0
	_ending = ""
	player = PlayerScript.new()
	player.setup(self, run, run.char_def)
	player.position = Vector2(320.0, 190.0)
	world.add_child(player)
	glow.visible = true
	glow.position = player.position
	hud.bind(self, run)
	hud.visible = true
	_show_screen(null)
	get_tree().paused = false
	begin_wave(1)

# ────────────────────────────── 波次流程 ──────────────────────────────

func begin_wave(w: int) -> void:
	run.wave = w
	state = State.WAVE
	wave_total = Defs.wave_duration(w)
	wave_time_left = wave_total
	director.begin(w, run.rng)
	var sub: String = WAVE_FLAVOR[clampi(w - 1, 0, WAVE_FLAVOR.size() - 1)]
	var title := "第 %d 波" % w if w < Defs.MAX_WAVE else "收摊战"
	hud.banner(title, sub, Art.GOLD)
	Audio.play("sfx_wave_start")
	Audio.play_music("bgm_boss" if (w == 10 or w == 20) else "bgm_battle")
	hud.refresh()

func _physics_process(delta: float) -> void:
	if state != State.WAVE:
		return
	_prune_enemies()
	director.tick(delta, self)
	wave_time_left -= delta
	if run.wave >= Defs.MAX_WAVE:
		if wave_time_left < 0.0:
			wave_time_left = 0.0
	else:
		if wave_time_left <= 0.0:
			end_wave()

func _process(delta: float) -> void:
	if player != null and is_instance_valid(player) and player.alive:
		glow.position = player.position
	if _ending != "":
		_pending_endscreen -= delta
		if _pending_endscreen <= 0.0:
			var kind := _ending
			_ending = ""
			_show_end_screen(kind)

func _prune_enemies() -> void:
	var i := enemies.size() - 1
	while i >= 0:
		var e = enemies[i]
		if not is_instance_valid(e) or e.dead:
			enemies.remove_at(i)
		i -= 1
	if boss != null and (not is_instance_valid(boss) or boss.dead):
		boss = null

func end_wave() -> void:
	if state != State.WAVE:
		return
	state = State.SHOP
	# 剩下的怪化作烟溜了（Boss 也算被赶跑）
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			if e.boss:
				fx.sheet("explosion", e.position, {"scale": 0.8, "speed": 1.2, "z": 3, "max": 2, "fade": 0.2})
				_wave_bonus += 20 + run.wave * 2
			else:
				fx.poof(e.position, 0.9)
			e.dead = true
			e.queue_free()
	enemies.clear()
	boss = null
	# 场上掉落全部自动收走
	_auto_collect = true
	for p in pickups_root.get_children():
		if is_instance_valid(p) and not p.collected:
			p._collect()
	_auto_collect = false
	_wave_bonus += run.grant_harvest()
	Audio.play("sfx_wave_end")
	fx.screen_flash(Color("ffe27a"), 0.12, 0.3)
	hud.refresh()
	if levelup_queue > 0:
		_start_levelup_flow("shop")
	else:
		_open_shop()

func _start_levelup_flow(context: String) -> void:
	_levelup_context = context
	state = State.LEVELUP
	get_tree().paused = true
	fx.cancel_hitstop()
	levelup_screen.open(run, levelup_queue)
	_show_screen(levelup_screen)

func _on_levelup_chosen(opt: Dictionary) -> void:
	var old_max: float = run.get_stat("max_hp")
	run.bonuses.append(opt.stats)
	run.recompute()
	apply_run_change(old_max)
	levelup_queue = maxi(levelup_queue - 1, 0)
	Audio.play("sfx_levelup", 1.0, -2.0)
	hud.refresh()
	if levelup_queue > 0:
		levelup_screen.open(run, levelup_queue)
	else:
		levelup_screen.close()
		_show_screen(null)
		if _levelup_context == "shop":
			_open_shop()
		else:
			state = State.WAVE
			get_tree().paused = false

func _open_shop() -> void:
	state = State.SHOP
	get_tree().paused = true
	fx.cancel_hitstop()
	run.roll_shop()
	Audio.play_music("bgm_shop")
	shop_screen.open(self, run, _wave_bonus)
	_show_screen(shop_screen)
	_wave_bonus = 0

func _on_next_wave() -> void:
	shop_screen.close()
	_show_screen(null)
	get_tree().paused = false
	begin_wave(run.wave + 1)

# ────────────────────────────── 暂停 / 结算 ──────────────────────────────

func toggle_pause() -> void:
	if state == State.WAVE:
		state = State.PAUSE
		get_tree().paused = true
		fx.cancel_hitstop()
		pause_screen.open()
		_show_screen(pause_screen)
		Audio.play("sfx_click")
	elif state == State.PAUSE:
		_resume_from_pause()

func _resume_from_pause() -> void:
	pause_screen.close()
	_show_screen(null)
	state = State.WAVE
	get_tree().paused = false

func _on_pause_restart() -> void:
	pause_screen.close()
	_show_screen(null)
	get_tree().paused = false
	start_run(run.char_id)
	_fade(0.3)

func _on_pause_quit() -> void:
	pause_screen.close()
	_goto_title()

func on_player_died() -> void:
	if _ending == "win":
		return
	state = State.GAMEOVER
	_ending = "lose"
	_pending_endscreen = 1.1
	Audio.stop_music()
	Audio.play("sfx_lose")

func _win_soon() -> void:
	if _ending != "":
		return
	_ending = "win"
	_pending_endscreen = 2.7
	Audio.stop_music()
	Audio.play("sfx_win")
	fx.screen_flash(Color("ffe27a"), 0.5, 0.6)
	fx.shake(0.6)
	# 收摊烟花
	fx.sheet("firework", Vector2(150.0, 306.0), {"scale": 0.95, "speed": 1.05, "z": -2, "max": 5, "fade": 0.4})
	fx.sheet("firework", Vector2(486.0, 314.0), {"scale": 1.0, "speed": 1.0, "flip": true, "z": -2, "max": 5, "fade": 0.4})
	fx.sheet("firework", Vector2(320.0, 328.0), {"scale": 1.15, "speed": 0.95, "z": -2, "max": 5, "fade": 0.4})
	# Boss 倒下后小怪作鸟兽散，别在结算前偷鸡
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			fx.poof(e.position, 0.9)
			e.dead = true
			e.queue_free()
	enemies.clear()
	hud.refresh()

# 最大生命变化时，让当前生命跟着涨（买 +生命道具立刻生效），缩水时夹紧上限
func apply_run_change(old_max_hp: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var new_max: float = run.get_stat("max_hp")
	if new_max > old_max_hp:
		player.hp = minf(new_max, player.hp + (new_max - old_max_hp))
	elif player.hp > new_max:
		player.hp = new_max
	run.hp = player.hp
	hud.refresh()

func _show_end_screen(kind: String) -> void:
	get_tree().paused = true
	fx.cancel_hitstop()
	state = State.WIN if kind == "win" else State.GAMEOVER
	var new_record := false
	if run.wave > int(_record.best_wave):
		_record.best_wave = run.wave
		new_record = true
	_record.kills = int(_record.kills) + run.kills
	if kind == "win":
		_record.wins = int(_record.wins) + 1
		new_record = true
	_save_record()
	hud.visible = false
	end_screen.open(kind, run, new_record)
	_show_screen(end_screen)

func _on_retry() -> void:
	end_screen.close()
	_show_screen(null)
	get_tree().paused = false
	start_run(run.char_id)
	_fade(0.3)

func _on_end_to_title() -> void:
	end_screen.close()
	_goto_title()

# ────────────────────────────── 输入 ──────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state == State.WAVE or state == State.PAUSE:
			toggle_pause()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.physical_keycode
		if kc == KEY_M:
			var muted := Audio.toggle_mute()
			if player != null and is_instance_valid(player) and state == State.WAVE:
				fx.float_text(player.position + Vector2(0.0, -24.0), "静音了" if muted else "声音回来了", Art.CREAM)
			get_viewport().set_input_as_handled()
		elif kc == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			get_viewport().set_input_as_handled()
		elif kc == KEY_F12:
			_save_screenshot()
			get_viewport().set_input_as_handled()

func _save_screenshot() -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "user://screenshot_%d.png" % Time.get_unix_time_from_system()
	img.save_png(ProjectSettings.globalize_path(path))
	if player != null and is_instance_valid(player):
		fx.float_text(player.position + Vector2(0.0, -24.0), "截图已保存", Art.CREAM)

# ────────────────────────────── 战斗调度 API ──────────────────────────────

func nearest_enemy(pos: Vector2, max_range: float, exclude = null):
	var best = null
	var best_d := max_range * max_range
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if exclude != null and exclude.has(e.get_instance_id()):
			continue
		var d: float = pos.distance_squared_to(e.position)
		if d <= best_d:
			best_d = d
			best = e
	return best

# 抛投类（鞭炮）挑目标：谁落地时能罩住的怪最多就炸谁，并列时挑离得近的
func best_bomb_target(pos: Vector2, max_range: float, flight: float, blast: float):
	var best = null
	var best_score := -1.0
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var aim: Vector2 = e.aim_pos(flight)
		if e.position.distance_to(pos) > max_range and aim.distance_to(pos) > max_range:
			continue
		var covered := 0.0
		for o in enemies:
			if not is_instance_valid(o) or o.dead:
				continue
			if o.aim_pos(flight).distance_to(aim) <= blast + o.radius:
				covered += 1.0
		var score: float = covered - 0.4 * aim.distance_to(pos) / maxf(max_range, 1.0)
		if score > best_score:
			best_score = score
			best = e
	return best

func enemies_in_arc(pos: Vector2, dir: Vector2, reach: float, half_angle: float) -> Array:
	var out: Array = []
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var v: Vector2 = e.position - pos
		var d := v.length()
		if d > reach + e.radius:
			continue
		if d < 16.0 or absf(dir.angle_to(v)) <= half_angle:
			out.append(e)
	return out

func enemies_in_line(a: Vector2, b: Vector2, width: float) -> Array:
	var out: Array = []
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(e.position, a, b)
		if closest.distance_to(e.position) <= width * 0.5 + e.radius:
			out.append(e)
	return out

func deal_damage(e, amount: float, crit: bool, kb_vec: Vector2 = Vector2.ZERO, slow: float = 0.0) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	e.take_damage(amount, crit, kb_vec, slow)

func roll_damage(base: float, crit_bonus := 0.0) -> Dictionary:
	var amount: float = base * (1.0 + run.get_stat("damage") / 100.0)
	var crit: bool = run.rng.randf() * 100.0 < (run.get_stat("crit") + crit_bonus * 100.0)
	if crit:
		amount *= 2.0
	return {"amount": amount, "crit": crit}

func explode_at(pos: Vector2, radius: float, dmg: float, kb: float) -> void:
	fx.sheet("explosion", pos, {"scale": clampf(radius / 62.0, 0.45, 0.95), "speed": 1.4, "z": 3, "max": 6, "fade": 0.14})
	fx.shake(0.2)
	Audio.play("sfx_boom", randf_range(0.95, 1.08))
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if pos.distance_to(e.position) <= radius + e.radius:
			var r: Dictionary = roll_damage(dmg)
			var kdir: Vector2 = (e.position - pos).normalized()
			if kdir == Vector2.ZERO:
				kdir = Vector2.RIGHT
			deal_damage(e, r.amount, r.crit, kdir * kb, 0.0)

func spawn_projectile(cfg: Dictionary) -> void:
	var p := ProjectileScript.new()
	projectiles_root.add_child(p)
	p.setup(self, cfg)

func spawn_enemy_shot(pos: Vector2, dir: Vector2, dmg: float, speed: float) -> void:
	spawn_projectile({
		"hostile": true, "tex": "e_pellet", "pos": pos, "vel": dir * speed,
		"hostile_dmg": dmg, "life": 2.8, "radius": 5.0,
	})

func spawn_pickup(kind: String, pos: Vector2, value: int) -> void:
	if pickups_root.get_child_count() > 240:
		return
	var p := PickupScript.new()
	pickups_root.add_child(p)
	p.setup(self, kind, pos, value)

func spawn_enemy_at(kind: String, pos: Vector2, elite := false, is_summon := false):
	if enemies.size() >= 220 and not Defs.ENEMIES[kind].get("boss", false):
		return null
	var e := EnemyScript.new()
	enemies_root.add_child(e)
	e.setup(self, kind, run.wave, elite, pos)
	enemies.append(e)
	return e

func alive_enemy_count() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n

func count_enemy_kind(kind: String) -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead and e.kind == kind:
			n += 1
	return n

func add_xp(v: int) -> void:
	var gained: int = run.add_xp(v)
	if gained > 0:
		levelup_queue += gained
		if state == State.WAVE and not _auto_collect:
			_start_levelup_flow("wave")
	hud.refresh()

func add_materials(v: int) -> void:
	run.materials += v
	run.total_earned += v
	hud.refresh()

func heal_player(v: float) -> void:
	if player == null or not is_instance_valid(player) or not player.alive:
		return
	var before: float = player.hp
	player.heal(v)
	var gained: float = player.hp - before
	if gained > 0.5:
		fx.float_text(player.position + Vector2(0.0, -16.0), "+%d" % int(round(gained)), Art.GREEN)
	hud.refresh()

func hitstop(dur := 0.05) -> void:
	fx.hitstop(dur)

func _coin_value() -> int:
	var v := 1 + int((run.wave - 1) / 4)
	if run.rng.randf() < 0.35:
		v += 1
	return v

func on_boss_spawned(b) -> void:
	boss = b
	var sub := "大橘为重，先跑为敬" if b.kind == "boss_cat" else "夜宵界的传说，今晚来收摊"
	hud.banner("「%s」登场！" % b.def.name, sub, Art.RED)
	Audio.play("sfx_boss")
	fx.shake(0.55)
	fx.sheet("portal", b.position + Vector2(0.0, 8.0), {"scale": 0.8, "speed": 1.3, "z": -17, "max": 1, "fade": 0.3})

func on_boss_killed(e) -> void:
	if run.wave >= Defs.MAX_WAVE:
		_win_soon()
	else:
		var bonus: int = 25 + int(run.wave) * 2
		run.materials += bonus
		run.total_earned += bonus
		hud.banner("「%s」被打跑了！" % e.def.name, "掉落 %d 钢镚，继续撑到打烊" % bonus, Art.GOLD)
		fx.sheet("firework", Vector2(e.position.x, minf(e.position.y + 40.0, 300.0)), {"scale": 0.9, "speed": 1.05, "z": -2, "max": 5, "fade": 0.35})
		Audio.play("sfx_wave_end")
		hud.refresh()

func on_enemy_died(e, give_drops: bool) -> void:
	run.kills += 1
	var pos: Vector2 = e.position
	var is_boss: bool = e.boss
	var is_elite: bool = e.elite
	if give_drops:
		var n_xp := 1
		if is_elite:
			n_xp = 3
		if is_boss:
			n_xp = 12
		var per: int = maxi(1, int(round(float(e.xp_value) / float(n_xp))))
		for i in n_xp:
			var off := Vector2(run.rng.randf_range(-10.0, 10.0), run.rng.randf_range(-10.0, 10.0))
			spawn_pickup("xp", pos + off, per)
		if run.rng.randf() < e.coin_chance:
			var n_coins := 1
			if is_elite:
				n_coins = 3
			if is_boss:
				n_coins = 8
			for i in n_coins:
				var off2 := Vector2(run.rng.randf_range(-12.0, 12.0), run.rng.randf_range(-12.0, 12.0))
				spawn_pickup("coin", pos + off2, _coin_value())
		if not is_boss and run.rng.randf() < 0.035 and player != null and player.hp < run.get_stat("max_hp"):
			spawn_pickup("soup", pos + Vector2(8.0, 0.0), 1)
		if e._stolen > 0:
			spawn_pickup("coin", pos, e._stolen * 2)
			fx.float_text(pos + Vector2(0.0, -20.0), "抢回来了！+%d" % (e._stolen * 2), Art.GOLD)
	if is_boss:
		fx.sheet("explosion", pos, {"scale": 0.98, "speed": 1.0, "z": 6, "max": 2, "fade": 0.3})
		fx.ring(pos, 64.0, Art.ORANGE, 0.4)
		fx.burst(pos, [Art.CREAM, Art.PINK, Art.GOLD], 14, 50.0, 160.0, 0.32, 2.0)
		fx.shake(0.9)
		fx.hitstop(0.12)
		fx.screen_flash(Color("ffe27a"), 0.4, 0.45)
		Audio.play("sfx_die_big", 0.8)
		on_boss_killed(e)
	elif is_elite:
		fx.sheet("poof", pos, {"scale": 0.95, "speed": 1.4, "z": 4, "max": 8, "fade": 0.14})
		fx.burst(pos, [Art.CREAM, Art.PINK, Art.GOLD], 8, 50.0, 160.0, 0.32, 2.0)
		fx.shake(0.22)
		Audio.play("sfx_die_big", 1.35, -4.0)
	else:
		fx.sheet("poof", pos, {"scale": 0.6, "speed": 1.6, "z": 4, "max": 10, "fade": 0.12})
		Audio.play("sfx_die", randf_range(0.9, 1.12))
