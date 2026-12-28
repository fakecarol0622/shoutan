extends Node2D
# 敌人：普通小怪 / 精英 / 两只 Boss 都走这一个脚本，靠 behavior 分行为。

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")

var main
var kind := ""
var def: Dictionary = {}
var elite := false
var boss := false
var hp := 10.0
var max_hp := 10.0
var speed := 90.0
var damage := 5.0
var radius := 6.0
var xp_value := 1
var coin_chance := 0.4
var behavior := "chase"
var dead := false
var state := "move"
var state_t := 0.0
var attack_cd := 0.0
var shoot_cd := 0.0
var kb := Vector2.ZERO
var vel_est := Vector2.ZERO
var slow_t := 0.0
var stun_t := 0.0
var flash_t := 0.0
var armor := 0.0
var knock_resist := 0.0
var sprite: Sprite2D
var shadow: Sprite2D
var crown: Sprite2D
var _tex_a: Texture2D
var _tex_b: Texture2D
var _anim_t := 0.0
var _frame := 0
var _t := 0.0
var _phase := 0.0
var _dir := Vector2.ZERO
var _dash_hit := false
var _stolen := 0
var _summon_cd := 7.0
var _skill_cd := 2.0
var _enraged := false
var _chain := 0
var _moves := 0
var _extra_t := 0.0
var _tint := Color.WHITE

func setup(main_, kind_: String, wave: int, is_elite: bool, pos: Vector2) -> void:
	main = main_
	kind = kind_
	def = Defs.ENEMIES[kind]
	boss = def.get("boss", false)
	elite = is_elite and not boss
	behavior = def.behavior
	radius = def.radius
	xp_value = def.xp
	coin_chance = def.coin
	armor = def.get("armor", 0.0)
	knock_resist = 0.35
	if boss:
		knock_resist = 1.0
		hp = def.hp
		damage = def.dmg
		speed = def.speed
		_skill_cd = 2.4
		_summon_cd = 8.0
	else:
		hp = def.hp * Defs.enemy_hp_mult(wave)
		damage = def.dmg * Defs.enemy_dmg_mult(wave)
		speed = def.speed * Defs.enemy_speed_mult(wave)
		if behavior == "tank":
			knock_resist = 0.75
		if behavior == "ranged":
			shoot_cd = 1.0 + main.run.rng.randf()
	if elite:
		hp *= 3.2
		damage *= 1.4
		radius *= 1.2
		xp_value *= 3
		coin_chance = 1.0
		knock_resist = maxf(knock_resist, 0.6)
	max_hp = hp
	position = pos
	_phase = main.run.rng.randf() * TAU
	_tex_a = Art.tex(def.sprite + "_a")
	_tex_b = Art.tex(def.sprite + "_b")
	shadow = Art.sprite("fx_shadow")
	shadow.position = Vector2(0.0, radius * 0.85)
	shadow.scale = Vector2(radius / 5.5, radius / 6.5)
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = _tex_a
	add_child(sprite)
	_tint = Color(1.14, 1.11, 1.18)
	if elite:
		crown = Art.sprite("e_crown")
		crown.position = Vector2(0.0, -radius - 8.0)
		add_child(crown)
		_tint = Color(1.28, 1.14, 0.86)
	sprite.modulate = _tint
	z_index = 4 if boss else 3

func _physics_process(delta: float) -> void:
	if dead or main == null:
		return
	var prev_pos: Vector2 = position
	_t += delta
	flash_t = maxf(flash_t - delta, 0.0)
	if stun_t > 0.0:
		stun_t -= delta
		var stun_prev: Vector2 = position
		position += kb * delta
		kb = kb.move_toward(Vector2.ZERO, 760.0 * delta)
		_track_vel(stun_prev, delta)
		_update_visual(delta, false)
		return
	if slow_t > 0.0:
		slow_t -= delta
	attack_cd = maxf(attack_cd - delta, 0.0)

	var spd := speed * (0.62 if slow_t > 0.0 else 1.0)
	var pl = main.player
	if pl == null:
		return
	var ppos: Vector2 = pl.position
	var to_p: Vector2 = ppos - position
	var dist := maxf(to_p.length(), 0.001)
	var dir := to_p / dist
	var move := Vector2.ZERO

	match behavior:
		"chase", "tank":
			move = dir
		"hop":
			move = dir * (0.35 if fmod(_t * 1.7 + _phase, TAU) < 1.6 else 1.1)
		"weave":
			move = (dir + dir.orthogonal() * sin(_t * 6.0 + _phase) * 0.85).normalized()
		"charge":
			move = _ai_charge(delta, dir, dist)
		"ranged":
			move = _ai_ranged(delta, dir, dist)
		"thief":
			move = _ai_thief(delta, dir, dist)
		"bomber":
			move = _ai_bomber(delta, dir, dist)
		"boss_cat":
			move = _ai_boss(delta, dir, dist, false)
		"boss_king":
			move = _ai_boss(delta, dir, dist, true)

	position += (move * spd + kb) * delta
	position.x = clampf(position.x, -24.0, 664.0)
	position.y = clampf(position.y, -24.0, 384.0)
	_track_vel(prev_pos, delta)
	kb = kb.move_toward(Vector2.ZERO, 760.0 * delta)

	if not boss and behavior in ["chase", "hop", "weave", "tank"]:
		if dist < radius + 7.0 and _t > 0.3 and attack_cd <= 0.0:
			attack_cd = 0.7
			pl.take_damage(damage, position)
	_update_visual(delta, move.length() > 0.15)

func _track_vel(prev_pos: Vector2, delta: float) -> void:
	vel_est = vel_est.lerp((position - prev_pos) / maxf(delta, 0.0001), 0.35)

# 预判 t 秒后的位置，给抛投类武器算落点用
func aim_pos(t: float) -> Vector2:
	var p: Vector2 = position + vel_est * t
	return Vector2(clampf(p.x, 14.0, 626.0), clampf(p.y, 32.0, 346.0))

func _update_visual(delta: float, moving: bool) -> void:
	_anim_t += delta * (3.2 if moving else 1.6)
	if _anim_t >= 1.0:
		_anim_t -= 1.0
		_frame = 1 - _frame
		sprite.texture = _tex_b if _frame == 1 else _tex_a
	if flash_t > 0.0:
		sprite.modulate = Color(2.6, 2.6, 2.6)
	elif state in ["charge_pre", "slam_pre", "ring_pre", "tele", "fuse"] and int(_t * 22.0) % 2 == 0:
		sprite.modulate = Color(1.6, 1.25, 1.2)
	else:
		sprite.modulate = _tint
	var pl = main.player
	if not boss and pl != null:
		sprite.flip_h = pl.position.x < position.x

# ────────────────────────────── 行为 ──────────────────────────────

func _ai_charge(delta: float, dir: Vector2, dist: float) -> Vector2:
	match state:
		"tele":
			state_t -= delta
			sprite.position.x = round(sin(_t * 70.0) * 1.5)
			if state_t <= 0.0:
				state = "dash"
				state_t = 0.36
				_dash_hit = false
				sprite.position.x = 0.0
				Audio.play("sfx_ok", 0.55, -8.0)
			return Vector2.ZERO
		"dash":
			state_t -= delta
			var pl = main.player
			if not _dash_hit and position.distance_to(pl.position) < radius + 8.0:
				_dash_hit = true
				pl.take_damage(damage, position)
			if state_t <= 0.0:
				state = "move"
				attack_cd = 0.9
			return _dir * 3.4
		_:
			if dist < 125.0 and attack_cd <= 0.0:
				state = "tele"
				state_t = 0.5
				_dir = dir
			return dir

func _ai_ranged(delta: float, dir: Vector2, dist: float) -> Vector2:
	shoot_cd -= delta
	var move := Vector2.ZERO
	if dist > 135.0:
		move = dir
	elif dist < 92.0:
		move = -dir
	else:
		move = dir.orthogonal() * (0.7 if sin(_t * 0.8 + _phase) > 0.0 else -0.7)
	if shoot_cd <= 0.0 and dist < 215.0:
		shoot_cd = 2.3
		main.spawn_enemy_shot(position + dir * 7.0, dir, damage * 0.8, 150.0)
		Audio.play("sfx_shot", 0.65, -8.0)
	return move

func _ai_thief(delta: float, dir: Vector2, dist: float) -> Vector2:
	if state == "flee":
		state_t -= delta
		if state_t <= 0.0:
			state = "move"
		return -dir * 1.25
	if dist < radius + 9.0 and attack_cd <= 0.0:
		attack_cd = 1.2
		var run = main.run
		var steal := mini(run.materials, 4 + run.wave)
		if steal > 0:
			_stolen += steal
			run.materials -= steal
			main.hud.refresh()
			main.fx.float_text(position + Vector2(0.0, -radius - 10.0), "被摸走 %d 钢镚！" % steal, Art.GOLD)
			Audio.play("sfx_coin", 0.55)
		state = "flee"
		state_t = 4.0
	return dir

func _ai_bomber(delta: float, dir: Vector2, dist: float) -> Vector2:
	if state == "fuse":
		state_t -= delta
		if state_t <= 0.0:
			_explode()
		return Vector2.ZERO
	if dist < 32.0:
		state = "fuse"
		state_t = 0.85
	return dir * 0.9

func _explode() -> void:
	var pl = main.player
	main.fx.sheet("explosion", position, {"scale": 0.62, "speed": 1.45, "z": 3, "max": 5, "fade": 0.14})
	main.fx.shake(0.35)
	Audio.play("sfx_boom", 1.25, -4.0)
	if pl != null and pl.alive and position.distance_to(pl.position) < 42.0:
		pl.take_damage(damage, position)
	die(false)

func _ai_boss(delta: float, dir: Vector2, dist: float, king: bool) -> Vector2:
	var pl = main.player
	_summon_cd -= delta
	if _summon_cd <= 0.0:
		_summon_cd = 6.5 if _enraged else 9.5
		if state == "move":
			_summon(4 if king else 3)
	match state:
		"charge_pre":
			state_t -= delta
			if state_t <= 0.0:
				state = "charge"
				state_t = 0.36 if _enraged else 0.42
				_dash_hit = false
			return Vector2.ZERO
		"charge":
			state_t -= delta
			if not _dash_hit and position.distance_to(pl.position) < radius + 11.0:
				_dash_hit = true
				pl.take_damage(damage, position)
				main.fx.shake(0.5)
			if state_t <= 0.0:
				if _chain > 0 and king:
					_chain -= 1
					_dir = (pl.position - position).normalized()
					state = "charge_pre"
					state_t = 0.26
				else:
					state = "recover"
					state_t = 0.35 if _enraged else 0.55
			return _dir * (4.7 if king else 4.1)
		"slam_pre":
			state_t -= delta
			sprite.position.y = -absf(sin(state_t * 14.0)) * 6.0
			if state_t <= 0.0:
				sprite.position.y = 0.0
				var slam_r := 88.0 if king else 74.0
				main.fx.sheet("slam", position, {"scale": clampf(slam_r / 112.0, 0.55, 0.9), "speed": 1.3, "z": -17, "max": 2, "fade": 0.22})
				main.fx.shake(0.75)
				Audio.play("sfx_boom", 0.85, -2.0)
				if position.distance_to(pl.position) < slam_r:
					pl.take_damage(damage * 1.25, position)
				state = "recover"
				state_t = 0.55
			return Vector2.ZERO
		"ring_pre":
			state_t -= delta
			if state_t <= 0.0:
				state = "ring"
				state_t = 0.44
				_extra_t = 0.0
				main.fx.sheet("thunder", position, {"scale": 0.72, "speed": 1.3, "z": 2, "max": 1, "fade": 0.12})
				main.fx.shake(0.35)
			return Vector2.ZERO
		"ring":
			state_t -= delta
			_extra_t -= delta
			if _extra_t <= 0.0:
				_extra_t = 0.22
				var count := 14
				var off := randf() * TAU
				for i in count:
					var a := off + TAU * float(i) / float(count)
					main.spawn_enemy_shot(position, Vector2.from_angle(a), damage * 0.55, 128.0)
				Audio.play("sfx_lob", 0.8, -4.0)
				main.fx.burst(position, [Art.PURPLE, Art.PINK], 8, 40.0, 110.0, 0.3, 2.0)
			if state_t <= 0.0:
				state = "recover"
				state_t = 0.5
			return Vector2.ZERO
		"recover":
			state_t -= delta
			if state_t <= 0.0:
				state = "move"
				if king:
					_skill_cd = 1.3 if _enraged else 2.2
				else:
					_skill_cd = 1.6 if _enraged else 2.6
			return Vector2.ZERO
		_:
			_skill_cd -= delta
			if _skill_cd <= 0.0:
				_moves += 1
				if dist < 95.0:
					state = "slam_pre"
					state_t = 0.5
				elif king and _moves % 3 == 0:
					state = "ring_pre"
					state_t = 0.55
				else:
					_chain = 2 if king else 0
					_dir = dir
					state = "charge_pre"
					state_t = 0.46 if _enraged else 0.62
			return dir * (0.95 if _enraged else 0.82)

func _summon(n: int) -> void:
	var pool := ["rat", "cat"] if not _enraged else ["cat", "roach"]
	for i in n:
		var a := TAU * float(i) / float(n) + _phase
		var pos := position + Vector2.from_angle(a) * (radius + 22.0)
		pos.x = clampf(pos.x, 14.0, 626.0)
		pos.y = clampf(pos.y, 40.0, 340.0)
		main.spawn_enemy_at(pool[i % pool.size()], pos, false, true)
	main.fx.ring(position, radius + 34.0, Art.PURPLE, 0.32)
	main.fx.float_text(position + Vector2(0.0, -radius - 16.0), "摇人！", Art.PURPLE)

func _enrage() -> void:
	_enraged = true
	speed *= 1.22
	_skill_cd = 0.5
	_summon_cd = minf(_summon_cd, 2.0)
	main.fx.float_text(position + Vector2(0.0, -radius - 22.0), "「%s」生气了！" % def.name, Art.RED, 16, true)
	main.fx.shake(0.6)
	Audio.play("sfx_boss", 1.1)

# ────────────────────────────── 受伤 / 死亡 ──────────────────────────────

func take_damage(amount: float, crit: bool, kb_vec: Vector2 = Vector2.ZERO, slow: float = 0.0) -> void:
	if dead:
		return
	var dmg := maxf(1.0, amount - armor)
	hp -= dmg
	flash_t = 0.07
	if slow > 0.0:
		slow_t = maxf(slow_t, 1.4)
	if kb_vec.length_squared() > 0.01:
		kb += kb_vec * (1.0 - knock_resist)
	var pnum := position + Vector2(0.0, -radius - 6.0)
	main.fx.float_text(pnum, str(int(round(dmg))), Art.GOLD if crit else Art.CREAM, 16 if crit else 12, crit)
	if crit:
		main.fx.sheet("crit_hit", position, {"scale": 0.78, "speed": 1.25, "z": 5, "max": 5, "fade": 0.1, "rot": randf_range(-0.25, 0.25)})
		main.fx.burst(position, [Art.GOLD, Art.CREAM], 4, 40.0, 120.0, 0.22, 2.0)
		Audio.play("sfx_crit", randf_range(0.95, 1.1))
	else:
		var hdir: Vector2 = kb_vec if kb_vec.length_squared() > 0.01 else Vector2.from_angle(randf() * TAU)
		main.fx.sheet_dir("hit_spark", position, hdir, {"scale": 0.58, "speed": 1.6, "z": 4, "max": 14, "fade": 0.06})
		Audio.play("sfx_hit", randf_range(0.9, 1.12))
	if boss and not _enraged and hp < max_hp * 0.4:
		_enrage()
	if hp <= 0.0:
		die(true)

func stun(duration: float) -> void:
	if dead:
		return
	if boss:
		stun_t = maxf(stun_t, duration * 0.2)
	else:
		stun_t = maxf(stun_t, duration)

func die(give_drops := true) -> void:
	if dead:
		return
	dead = true
	main.on_enemy_died(self, give_drops)
	queue_free()
