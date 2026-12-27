extends Node2D
# 掉落物：经验灯笼、钢镚、热汤。

const Art := preload("res://scripts/core/art.gd")

const TEX := {"xp": "pk_xp", "coin": "pk_coin", "soup": "pk_soup"}

var main
var kind := "xp"
var value := 1
var vel := Vector2.ZERO
var age := 0.0
var magnet := false
var collected := false
var spr: Sprite2D

func setup(main_, kind_: String, pos: Vector2, value_: int) -> void:
	main = main_
	kind = kind_
	value = value_
	position = pos
	z_index = 1
	var rng: RandomNumberGenerator = main.run.rng
	vel = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(24.0, 78.0)
	spr = Sprite2D.new()
	spr.texture = Art.tex(TEX.get(kind, "pk_xp"))
	add_child(spr)

func _physics_process(delta: float) -> void:
	if collected or main == null:
		return
	age += delta
	var pl = main.player
	if pl == null:
		return
	var to_p: Vector2 = pl.position - position
	var dist := to_p.length()
	var pick_r: float = 30.0 * (1.0 + main.run.get_stat("pickup") / 100.0)
	if not magnet and dist < pick_r:
		magnet = true
	if magnet:
		vel = vel.lerp(to_p.normalized() * 270.0, clampf(delta * 12.0, 0.0, 1.0))
		position += vel * delta
		if dist < 10.0:
			_collect()
	else:
		position += vel * delta
		vel = vel.move_toward(Vector2.ZERO, 260.0 * delta)
	spr.position.y = round(sin(age * 5.0 + position.x * 0.1) * 1.0)

func _collect() -> void:
	if collected:
		return
	collected = true
	match kind:
		"xp":
			main.add_xp(value)
			Audio.play("sfx_xp", randf_range(0.92, 1.3))
		"coin":
			main.add_materials(value)
			main.fx.sheet("collect", position, {"scale": 0.5, "speed": 1.5, "z": 4, "max": 6, "fade": 0.08})
			Audio.play("sfx_coin", randf_range(0.95, 1.12))
		"soup":
			main.heal_player(round(main.run.get_stat("max_hp") * 0.12))
			if main.player != null:
				main.fx.sheet("heal", main.player.position + Vector2(0.0, 6.0), {"scale": 0.85, "speed": 1.2, "z": 4, "max": 2, "fade": 0.14})
			Audio.play("sfx_heal")
	queue_free()
