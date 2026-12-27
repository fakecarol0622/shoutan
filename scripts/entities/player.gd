extends Node2D
# 玩家：WASD / 方向键 / 手柄左摇杆移动，武器全自动开火。

const Art := preload("res://scripts/core/art.gd")
const WeaponCtl := preload("res://scripts/entities/weapon_ctl.gd")

const MOVE_SPEED := 108.0
const BOUNDS := Rect2(14.0, 34.0, 612.0, 310.0)

var main
var run
var char_def: Dictionary = {}
var sprite: Sprite2D
var shadow: Sprite2D
var wctl: Node2D
var hp := 10.0
var alive := true
var invuln := 0.0
var invite := 0.0
var _regen_t := 0.0
var _tex_a: Texture2D
var _tex_b: Texture2D
var _anim_t := 0.0
var _frame := 0
var _facing := 1
var _knock := Vector2.ZERO
var _lunge := Vector2.ZERO
var _squash := 1.0
var _dust_t := 0.0
var _moving := false

func setup(main_, run_, char_def_: Dictionary) -> void:
	main = main_
	run = run_
	char_def = char_def_
	_tex_a = Art.tex(char_def.sprite + "_a")
	_tex_b = Art.tex(char_def.sprite + "_b")
	z_index = 5
	shadow = Art.sprite("fx_shadow")
	shadow.position = Vector2(0.0, 10.0)
	shadow.modulate = Color(1, 1, 1, 0.85)
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = _tex_a
	add_child(sprite)
	hp = run.hp
	run.hp = hp
	wctl = WeaponCtl.new()
	wctl.main = main
	wctl.player = self
	wctl.run = run
	wctl.process_physics_priority = -1
	add_child(wctl)

func _physics_process(delta: float) -> void:
	if not alive or main == null:
		return
	var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if mv.length() > 1.0:
		mv = mv.normalized()
	var spd: float = MOVE_SPEED * (1.0 + run.get_stat("speed") / 100.0)
	_moving = mv.length() > 0.05
	position += (mv * spd + _knock + _lunge) * delta
	_knock = _knock.move_toward(Vector2.ZERO, 700.0 * delta)
	_lunge = _lunge.move_toward(Vector2.ZERO, 900.0 * delta)
	position.x = clampf(position.x, BOUNDS.position.x, BOUNDS.end.x)
	position.y = clampf(position.y, BOUNDS.position.y, BOUNDS.end.y)

	if absf(mv.x) > 0.1:
		_facing = 1 if mv.x > 0.0 else -1
	sprite.flip_h = _facing < 0

	invuln = maxf(invuln - delta, 0.0)
	_anim_t += delta * ((8.0 + spd * 0.035) if _moving else 2.0)
	if _anim_t >= 1.0:
		_anim_t -= 1.0
		_frame = 1 - _frame
		sprite.texture = _tex_b if _frame == 1 else _tex_a

	_squash = lerpf(_squash, 1.0, clampf(delta * 15.0, 0.0, 1.0))
	sprite.scale = Vector2(2.0 - _squash, _squash)

	if invuln > 0.0 and int(invuln * 22.0) % 2 == 0:
		sprite.modulate = Color(1.0, 0.5, 0.5, 0.55)
	else:
		sprite.modulate = Color.WHITE

	var regen: float = run.get_stat("hp_regen")
	if regen > 0.0 and hp < run.get_stat("max_hp"):
		_regen_t += delta
		if _regen_t >= 3.0:
			_regen_t -= 3.0
			heal(regen)
			main.hud.refresh()

	if _moving:
		_dust_t -= delta
		if _dust_t <= 0.0:
			_dust_t = 0.18
			main.fx.burst(position + Vector2(0.0, 9.0), [Color(0.23, 0.2, 0.32, 0.7), Color(0.32, 0.28, 0.44, 0.7)], 1, 4.0, 14.0, 0.28, 2.0)

func tiny_lunge(dir: Vector2) -> void:
	_lunge += dir * 24.0
	_squash = 0.86

func take_damage(amount: float, from_pos := Vector2.ZERO) -> bool:
	if not alive or invuln > 0.0 or main.state != main.State.WAVE:
		return false
	if run.rng.randf() * 100.0 < run.get_stat("dodge"):
		invuln = 0.4
		main.fx.float_text(position + Vector2(0.0, -16.0), "闪开！", Art.CYAN)
		Audio.play("sfx_click", 1.3)
		return false
	var dmg := maxf(1.0, round(amount - run.get_stat("armor")))
	hp -= dmg
	run.hp = hp
	invuln = 0.6
	main.fx.shake(0.5)
	main.hitstop(0.05)
	main.fx.screen_flash(Color("e8483f"), 0.22, 0.2)
	main.fx.float_text(position + Vector2(0.0, -16.0), "-%d" % int(dmg), Art.RED, 16, true)
	main.fx.burst(position, [Art.RED, Art.PINK, Art.CREAM], 9, 50.0, 140.0, 0.32, 2.5)
	Audio.play("sfx_hurt", randf_range(0.95, 1.08))
	if from_pos != Vector2.ZERO:
		_knock += (position - from_pos).normalized() * 150.0
	main.hud.refresh()
	if hp <= 0.0:
		if run.revive_left > 0:
			run.revive_left -= 1
			hp = ceilf(run.get_stat("max_hp") * 0.45)
			run.hp = hp
			invuln = 1.8
			main.fx.float_text(position + Vector2(0.0, -22.0), "替身汤圆救场！", Art.GOLD, 16, true)
			main.fx.ring(position, 70.0, Art.GOLD, 0.45)
			main.fx.burst(position, [Art.GOLD, Art.CREAM], 20, 60.0, 190.0, 0.5, 2.5)
			main.fx.shake(0.7)
			Audio.play("sfx_levelup", 0.8)
			main.hud.refresh()
		else:
			_die()
	return true

func heal(v: float) -> void:
	if not alive or v <= 0.0:
		return
	var mx: float = run.get_stat("max_hp")
	if hp >= mx:
		return
	hp = minf(mx, hp + v)
	run.hp = hp

func _die() -> void:
	if not alive:
		return
	alive = false
	hp = 0.0
	run.hp = 0.0
	main.fx.burst(position, [Art.CREAM, Art.PINK, Art.GOLD], 26, 60.0, 220.0, 0.6, 2.5)
	main.fx.ring(position, 60.0, Art.CREAM, 0.4)
	main.fx.screen_flash(Color("fff6e8"), 0.5, 0.4)
	main.fx.shake(0.9)
	main.hitstop(0.12)
	sprite.visible = false
	shadow.visible = false
	Audio.play("sfx_die_big", 0.9)
	main.on_player_died()
