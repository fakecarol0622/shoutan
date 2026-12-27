extends RefCounted
# 波次导演：按波次决定刷什么怪、刷多快、什么时候放 Boss。

const Defs := preload("res://scripts/data/defs.gd")

var wave := 1
var rng: RandomNumberGenerator
var spawn_t := 0.0
var spawn_interval := 0.9
var spawn_stop_at := 999.0
var elapsed := 0.0
var boss_t := -1.0
var boss_spawned := false
var alive_cap := 80

func begin(w: int, rng_: RandomNumberGenerator) -> void:
	wave = w
	rng = rng_
	elapsed = 0.0
	spawn_t = 0.45
	spawn_interval = clampf(1.1 - float(wave - 1) * 0.042, 0.25, 1.1)
	alive_cap = 70 + wave * 4
	spawn_stop_at = 999.0
	boss_t = -1.0
	boss_spawned = false
	if wave == 10 or wave == 20:
		boss_t = 1.2
		if wave == 20:
			spawn_stop_at = 12.0

func tick(delta: float, main) -> void:
	elapsed += delta
	if boss_t >= 0.0:
		boss_t -= delta
		if boss_t <= 0.0 and not boss_spawned:
			boss_spawned = true
			var kind := "boss_cat" if wave == 10 else "boss_king"
			var b = main.spawn_enemy_at(kind, Vector2(320.0, 104.0), false, true)
			main.on_boss_spawned(b)
	spawn_t -= delta
	if spawn_t <= 0.0:
		spawn_t = spawn_interval * rng.randf_range(0.72, 1.28)
		if elapsed < spawn_stop_at and main.alive_enemy_count() < alive_cap:
			_spawn_group(main)

func _spawn_group(main) -> void:
	var kinds: Array = []
	var weights: Array = []
	var thief_alive: bool = main.count_enemy_kind("thief") >= 1
	for id in Defs.ENEMIES:
		var d: Dictionary = Defs.ENEMIES[id]
		if d.get("boss", false):
			continue
		if int(d.unlock) > wave:
			continue
		if id == "thief" and thief_alive:
			continue
		kinds.append(id)
		weights.append(float(d.weight))
	if kinds.is_empty():
		return
	var total := 0.0
	for w in weights:
		total += w
	var extra_chance := 0.0
	if wave >= 4:
		extra_chance = 0.2
	if wave >= 9:
		extra_chance = 0.4
	if wave >= 14:
		extra_chance = 0.6
	var count := 1
	while rng.randf() < extra_chance and count < 4:
		count += 1
		extra_chance *= 0.6
	var pos := _edge_pos()
	for i in count:
		var r: float = rng.randf() * total
		var kind: String = kinds[0]
		for j in kinds.size():
			r -= float(weights[j])
			if r <= 0.0:
				kind = kinds[j]
				break
		var is_elite := false
		if kind != "thief" and wave >= 5:
			var ec := clampf(0.025 + float(wave) * 0.006, 0.0, 0.12)
			is_elite = rng.randf() < ec
		var off := Vector2(rng.randf_range(-14.0, 14.0), rng.randf_range(-14.0, 14.0))
		main.spawn_enemy_at(kind, pos + off, is_elite)

func _edge_pos() -> Vector2:
	var side := rng.randi() % 4
	var t := rng.randf()
	match side:
		0:
			return Vector2(t * 640.0, -26.0)
		1:
			return Vector2(t * 640.0, 386.0)
		2:
			return Vector2(-26.0, t * 360.0)
		_:
			return Vector2(666.0, t * 360.0)
