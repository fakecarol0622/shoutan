extends Node
# 两个补充测试（无头 4 倍速）：
#  1) 无作弊的“走位机器人”能撑到第几波（粗看前期难度和经济是否合理）
#  2) 10 种武器 × 4 个等级逐一开火，确认每种攻击逻辑都真的跑得通
# 运行： godot --headless --path . res://tools/bot_test.tscn

var main
var _dirs := ["move_left", "move_right", "move_up", "move_down"]
var _phase := "kite"
var _shop_done := false
var _weapon_idx := 0
var _tier := 2
var _swap_t := 0.0
var _spawn_t := 0.0
var _frame := 0

func _ready() -> void:
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._goto_select()
	await get_tree().process_frame
	main.select_screen.close()
	Engine.time_scale = 4.0
	# ── 阶段一：无作弊走位
	main.start_run("tuan")
	await _run_kite()
	print("[bot] KITE RESULT: died=%s wave=%d hp=%.0f/%.0f level=%d weapons=%s items=%d mats=%d kills=%d" % [
		str(main.state == main.State.GAMEOVER), main.run.wave, main.player.hp, main.run.get_stat("max_hp"),
		main.run.level, str(main.run.weapons.map(func(w): return "%s%d" % [w.id, w.tier])), main.run.items.size(),
		main.run.materials, main.run.kills])
	# 等结算画面出现
	await _wait(1.5)
	if "--kite-only" in OS.get_cmdline_user_args():
		Engine.time_scale = 1.0
		get_tree().quit()
		return
	# ── 阶段二：全武器开火
	main.end_screen.close()
	main._show_screen(null)
	get_tree().paused = false
	main.start_run("zao")
	main.run.xp_next = 999999
	main.player.hp = 5000.0
	main.run.recompute()
	await _run_all_weapons()
	Engine.time_scale = 1.0
	_release()
	print("[bot] ALL WEAPON RUNS DONE, kills=%d" % main.run.kills)
	get_tree().quit()

func _run_kite() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000:
		await get_tree().process_frame
		_frame += 1
		match main.state:
			main.State.WAVE:
				_shop_done = false
				if main.player == null or not main.player.alive:
					continue
				_bot_move()
			main.State.LEVELUP:
				if main.levelup_screen._options.size() > 0 and not main.levelup_screen._busy:
					main._on_levelup_chosen(_pick_levelup())
			main.State.SHOP:
				if main.shop_screen.visible and not _shop_done:
					_shop_done = true
					_bot_shop()
					if main.run.wave >= 6:
						return
					main._on_next_wave()
			main.State.GAMEOVER, main.State.WIN:
				if main._ending == "":
					return
	_release()

var _last_dir := 0

func _bot_move() -> void:
	var pl = main.player
	var pos: Vector2 = pl.position
	var best_dir := Vector2.ZERO
	var best_score := -1e9
	var best_i := -1
	for i in 8:
		var d := Vector2.from_angle(TAU * float(i) / 8.0)
		var np: Vector2 = pos + d * 56.0
		if np.x < 24.0 or np.x > 616.0 or np.y < 44.0 or np.y > 336.0:
			continue
		var score := 0.0
		for e in main.enemies:
			if not is_instance_valid(e) or e.dead:
				continue
			var dist: float = np.distance_to(e.position)
			var w := 1.0
			if e.behavior in ["charge", "bomber", "boss_cat", "boss_king"]:
				w = 2.0
			score += minf(dist, 70.0) * w
			if dist < 18.0:
				score -= 1200.0
		score -= np.distance_to(Vector2(320.0, 190.0)) * 0.05
		# 乖一点，别来回抖
		var di: int = mini(absi(i - _last_dir), 8 - absi(i - _last_dir))
		if di <= 1:
			score += 9.0
		if score > best_score:
			best_score = score
			best_dir = d
			best_i = i
	if best_i >= 0:
		_last_dir = best_i
	_release()
	if best_dir.x > 0.3:
		Input.action_press("move_right")
	elif best_dir.x < -0.3:
		Input.action_press("move_left")
	if best_dir.y > 0.3:
		Input.action_press("move_down")
	elif best_dir.y < -0.3:
		Input.action_press("move_up")

func _bot_shop() -> void:
	var bought_any := false
	# 先买武器（直接翻倍输出），再买道具
	for pass_i in 2:
		for i in main.run.shop_offers.size():
			var o: Dictionary = main.run.shop_offers[i]
			if (pass_i == 0) != (o.kind == "weapon"):
				continue
			if _try_buy(i):
				bought_any = true
	if bought_any and main.run.materials >= main.run.reroll_cost and main.run.weapons.size() < 6:
		if main.run.reroll():
			for i in main.run.shop_offers.size():
				_try_buy(i)

func _pick_levelup() -> Dictionary:
	var score_map := {"damage": 1.0, "attack_speed": 1.0, "max_hp": 0.9, "crit": 0.8, "armor": 0.7, "hp_regen": 0.6,
		"dodge": 0.5, "range": 0.5, "speed": 0.4, "harvest": 0.4, "pickup": 0.2, "luck": 0.3}
	var best: Dictionary = main.levelup_screen._options[0]
	var best_score := -1.0
	for o in main.levelup_screen._options:
		var s := 0.0
		for k in o.stats:
			s += float(score_map.get(k, 0.0)) * float(o.stats[k])
		if o.id == "grand":
			s = 30.0
		if s > best_score:
			best_score = s
			best = o
	return best

func _try_buy(i: int) -> bool:
	var o: Dictionary = main.run.shop_offers[i]
	if o.sold or main.run.materials < o.price:
		return false
	if o.kind == "weapon" and main.run.weapons.size() >= 6 and not main.run.can_add_weapon(o.id, o.tier):
		return false
	var res: Dictionary = main.run.buy_offer(i)
	return res.ok

func _run_all_weapons() -> void:
	var order: Array = main.Defs.WEAPON_ORDER
	var t0 := Time.get_ticks_msec()
	_swap_t = 0.0
	_spawn_t = 0.0
	main.run.weapons.clear()
	main.run.weapons.append({"id": order[0], "tier": _tier, "timer": 0.1})
	main.player.position = Vector2(320, 190)
	main.wave_time_left = 999.0
	main.wave_total = 999.0
	while Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		if main.state != main.State.WAVE:
			continue
		_swap_t += get_process_delta_time()
		_spawn_t += get_process_delta_time()
		if _spawn_t >= 0.35:
			_spawn_t = 0.0
			var kinds := ["rat", "cat", "dog", "pigeon", "roach"]
			for i in 3:
				var a := randf() * TAU
				main.spawn_enemy_at(kinds[randi() % kinds.size()], main.player.position + Vector2.from_angle(a) * randf_range(30.0, 110.0), false)
		if _swap_t >= 1.4:
			_swap_t = 0.0
			_weapon_idx += 1
			if _weapon_idx >= order.size():
				_weapon_idx = 0
				_tier += 1
				if _tier > 4:
					return
			main.run.weapons.clear()
			main.run.weapons.append({"id": order[_weapon_idx], "tier": _tier, "timer": 0.05})
			main.player.position = Vector2(320, 190)
			print("[bot] fire test: %s T%d" % [order[_weapon_idx], _tier])

func _release() -> void:
	for d in _dirs:
		if Input.is_action_pressed(d):
			Input.action_release(d)

func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
