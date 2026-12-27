extends Node
# 截图 / 冒烟测试用：窗口模式运行，把关键时刻的画面存到 tools/out/。
# 运行： godot --path . res://tools/harness.tscn

const OUT := "res://tools/out/"

var main

func _ready() -> void:
	await get_tree().process_frame
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(0.7)
	await _shot("shot_01_title")
	main._goto_select()
	await _wait(0.4)
	await _shot("shot_02_select")
	main.select_screen.close()
	main.start_run("tuan")
	main.run.xp_next = 999999
	await _wait(0.9)
	await _shot("shot_03_wave_banner")
	await _wait(2.2)
	var kinds := ["rat", "pigeon", "cat", "roach", "dog", "mosquito", "brat", "egg", "thief"]
	for i in kinds.size():
		var a := TAU * float(i) / float(kinds.size())
		main.spawn_enemy_at(kinds[i], Vector2(320, 190) + Vector2.from_angle(a) * 68.0, i == 3)
	main.run.weapons.append({"id": "slingshot", "tier": 2, "timer": 0.2})
	main.run.weapons.append({"id": "firecracker", "tier": 2, "timer": 0.2})
	main.run.weapons.append({"id": "zapper", "tier": 2, "timer": 0.2})
	main.run.weapons.append({"id": "cleaver", "tier": 1, "timer": 0.2})
	main.run.materials = 60
	await _wait(0.75)
	await _shot("shot_04_combat")
	main.player.invuln = 60.0
	main.player.hp = main.run.get_stat("max_hp")
	main.run.hp = main.player.hp
	await _wait(0.55)
	await _shot("shot_05_combat2")
	await _wait(0.6)
	await _shot("shot_05b_combat3")
	main.toggle_pause()
	await _wait(0.35)
	await _shot("shot_06_pause")
	main._resume_from_pause()
	await _wait(0.2)
	main.run.materials = 48
	main.run.items.append({"id": "laoganma"})
	main.run.items.append({"id": "dancefan"})
	main.run.items.append({"id": "heirloom"})
	main.end_wave()
	await _wait(0.5)
	await _shot("shot_07_shop")
	main.shop_screen.close()
	main.levelup_queue = 2
	main._start_levelup_flow("shop")
	await _wait(0.45)
	await _shot("shot_08_levelup")
	main.levelup_screen.close()
	main._show_screen(null)
	get_tree().paused = false
	main.state = main.State.WAVE
	main.run.wave = 10
	main.wave_total = 30.0
	main.wave_time_left = 25.0
	var b = main.spawn_enemy_at("boss_cat", Vector2(320, 104), false, true)
	main.on_boss_spawned(b)
	for i in 6:
		main.spawn_enemy_at("cat", Vector2(130 + i * 70, 240), false)
	await _wait(1.1)
	await _shot("shot_09_boss_intro")
	await _wait(1.6)
	await _shot("shot_10_boss")
	await _wait(1.6)
	await _shot("shot_10b_boss")
	main.run.wave = 20
	main.wave_total = 40.0
	main.wave_time_left = 33.0
	main.boss = null
	var k = main.spawn_enemy_at("boss_king", Vector2(320, 104), false, true)
	main.on_boss_spawned(k)
	await _wait(2.6)
	await _shot("shot_11_king")
	main.run.kills = 321
	main.run.level = 17
	main.run.total_earned = 486
	main._win_soon()
	await _wait(1.25)
	await _shot("shot_12_fireworks")
	await _wait(2.0)
	await _shot("shot_13_win")
	get_tree().quit()

func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout

func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + shot_name + ".png"))
	print("[harness] shot ", shot_name)