extends Node
# 自动跑一整局的冒烟测试（无头模式，4 倍速）：
#   godot --headless --path . res://tools/autoplay.tscn
# 机器人会躲不躲无所谓（血量低于 60% 就回满），重点是把 10 种武器、升级、商店、
# 合成/刷新/卖出、Boss 10 与 Boss 20、通关结算都真实走一遍，看有没有运行时报错。

var main
var rng := RandomNumberGenerator.new()
var _dirs := ["move_left", "move_right", "move_up", "move_down"]
var _cur_dir := ""
var _dir_t := 0.0
var _frame := 0
var _shop_done := false
var _waves_tested: Array = []
var _kinds_seen := {}
var _merged := 0
var _bought := 0
var _rerolled := 0
var _sold := 0

func _ready() -> void:
	rng.seed = 424242
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait_real(0.15)
	main._goto_select()
	await _wait_real(0.1)
	main.select_screen.close()
	main.start_run("tuan")
	main.run.materials = 5000
	Engine.time_scale = 4.0
	await _play()
	Engine.time_scale = 1.0
	_release_dirs()
	print("[autoplay] SUMMARY waves=%s kinds=%s bought=%d merged=%d rerolled=%d sold=%d level=%d items=%d mats=%d kills=%d" % [
		str(_waves_tested), str(_kinds_seen.keys()), _bought, _merged, _rerolled, _sold,
		main.run.level, main.run.items.size(), main.run.materials, main.run.kills])
	get_tree().quit()

func _play() -> void:
	var t0 := Time.get_ticks_msec()
	var timed_out := true
	while Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
		_step_bot()
		if main.state == main.State.WIN:
			print("[autoplay] WIN wave=%d kills=%d level=%d" % [main.run.wave, main.run.kills, main.run.level])
			timed_out = false
			break
		if main.state == main.State.GAMEOVER:
			print("[autoplay] UNEXPECTED GAMEOVER at wave %d" % main.run.wave)
			timed_out = false
			break
	if timed_out:
		print("[autoplay] TIMEOUT state=%d wave=%d boss=%s" % [main.state, main.run.wave, str(main.boss != null)])
	await _wait_real(0.2)

func _step_bot() -> void:
	_frame += 1
	match main.state:
		main.State.WAVE:
			_shop_done = false
			_dir_t -= 0.016
			if _dir_t <= 0.0:
				_dir_t = 0.45
				_release_dirs()
				_cur_dir = _dirs[rng.randi() % _dirs.size()]
				Input.action_press(_cur_dir)
			if main.player != null and main.player.alive and main.player.hp < main.run.get_stat("max_hp") * 0.6:
				main.player.hp = main.run.get_stat("max_hp")
			if _frame % 90 == 0 and main.run.weapons.size() < 6:
				var id: String = main.Defs.WEAPON_ORDER[(main.run.wave + main.run.weapons.size() * 3) % main.Defs.WEAPON_ORDER.size()]
				main.run.take_weapon(id, 1 + (main.run.weapons.size() % 4))
				main.run.recompute()
			if main.run.items.size() < 3 and _frame % 60 == 0:
				main.run.add_item(main.Defs.ITEM_ORDER[rng.randi() % main.Defs.ITEM_ORDER.size()])
		main.State.LEVELUP:
			if main.levelup_screen._options.size() > 0 and not main.levelup_screen._busy:
				_choose_levelup()
		main.State.SHOP:
			if main.shop_screen.visible and not _shop_done:
				_shop_done = true
				_do_shop()
		_:
			pass

func _choose_levelup() -> void:
	var opt: Dictionary = main.levelup_screen._options[0]
	main._on_levelup_chosen(opt)

func _do_shop() -> void:
	_waves_tested.append(int(main.run.wave))
	for w in main.run.weapons:
		_kinds_seen[w.id] = true
	# 第一间店用界面上的真实按钮路径，后面几间直接调数据层
	if _waves_tested.size() == 1:
		for i in main.run.shop_offers.size():
			main.shop_screen._on_buy(i)
			if main.run.shop_offers[i].sold:
				_bought += 1
				if main.run.shop_offers[i].kind == "weapon":
					pass
		main.shop_screen._on_reroll()
		_rerolled += 1
		main.shop_screen._on_buy(0)
		if main.run.shop_offers[0].sold:
			_bought += 1
		main.shop_screen._on_sell_weapon(0)
		if main.run.items.size() > 0:
			var before: int = main.run.items.size()
			main.shop_screen._on_sell_item(0)
			if main.run.items.size() < before:
				_sold += 1
		main.run.materials += 400
		main.shop_screen._rebuild()
	else:
		for i in main.run.shop_offers.size():
			var res: Dictionary = main.run.buy_offer(i)
			if res.ok:
				_bought += 1
				if res.get("merged", false):
					_merged += 1
		if main.run.reroll():
			_rerolled += 1
		for i in main.run.shop_offers.size():
			var res2: Dictionary = main.run.buy_offer(i)
			if res2.ok:
				_bought += 1
				if res2.get("merged", false):
					_merged += 1
		if main.run.items.size() > 4:
			var refund: int = main.run.sell_item(0)
			main.run.materials += refund
			_sold += 1
	# 凑齐武器种类，确保每种开火逻辑都被执行
	if main.run.weapons.size() < 6:
		var next_id: String = main.Defs.WEAPON_ORDER[(int(main.run.wave) + main.run.weapons.size()) % main.Defs.WEAPON_ORDER.size()]
		main.run.take_weapon(next_id, 2)
		main.run.recompute()
	main.run.materials += 300
	# 推进：1→2→3 正常走；3 之后跳到 10 打大橘；10 之后跳到 20 打夜猫王
	var w: int = main.run.wave
	if w == 3:
		main.run.wave = 9
	elif w == 10:
		main.run.wave = 19
	_shop_done = false
	main._on_next_wave()

func _release_dirs() -> void:
	for d in _dirs:
		if Input.is_action_pressed(d):
			Input.action_release(d)

func _wait_real(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
