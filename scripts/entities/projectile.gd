extends Node2D
# 弹道：玩家的直线弹 / 回旋镖 / 奶茶珍珠，以及敌人的弹丸。

const Art := preload("res://scripts/core/art.gd")

var main
var hostile := false
var kind := "pellet"
var vel := Vector2.ZERO
var dmg := 8.0
var crit_bonus := 0.0
var pierce := 0
var life := 1.0
var radius := 5.0
var kb := 60.0
var slow := 0.0
var spin := 0.0
var proj_tex := "pr_pellet"
var hit_ids := {}
var boomerang := false
var boom_out := true
var origin := Vector2.ZERO
var max_dist := 160.0
var hostile_dmg := 5.0
var lob_blast := 0.0
var lob_kb := 100.0
var lob_t := 0.0
var lob_total := 0.42
var lob_origin := Vector2.ZERO
var lob_aim := Vector2.ZERO
var lob_target = null
var lob_arc := 12.0
var sprite: Sprite2D

func setup(main_, cfg: Dictionary) -> void:
	main = main_
	kind = cfg.get("kind", "pellet")
	hostile = cfg.get("hostile", false)
	vel = cfg.get("vel", Vector2.ZERO)
	dmg = cfg.get("dmg", 8.0)
	crit_bonus = cfg.get("crit_bonus", 0.0)
	pierce = cfg.get("pierce", 0)
	life = cfg.get("life", 1.0)
	radius = cfg.get("radius", 5.0)
	kb = cfg.get("kb", 60.0)
	slow = cfg.get("slow", 0.0)
	spin = cfg.get("spin", 0.0)
	proj_tex = cfg.get("tex", "pr_pellet")
	boomerang = cfg.get("boomerang", false)
	origin = cfg.get("origin", Vector2.ZERO)
	max_dist = cfg.get("max_dist", 160.0)
	hostile_dmg = cfg.get("hostile_dmg", 5.0)
	lob_blast = cfg.get("lob_blast", 0.0)
	lob_kb = cfg.get("lob_kb", 100.0)
	lob_total = cfg.get("lob_total", 0.42)
	lob_origin = cfg.get("lob_origin", cfg.get("pos", Vector2.ZERO))
	lob_aim = cfg.get("lob_aim", lob_origin)
	lob_target = cfg.get("lob_target", null)
	lob_arc = cfg.get("lob_arc", 12.0)
	position = cfg.get("pos", Vector2.ZERO)
	z_index = 6
	sprite = Sprite2D.new()
	sprite.texture = Art.tex(proj_tex)
	add_child(sprite)

func _physics_process(delta: float) -> void:
	if main == null:
		return
	if hostile:
		position += vel * delta
		life -= delta
		if life <= 0.0:
			queue_free()
			return
		var pl = main.player
		if pl != null and pl.alive and position.distance_squared_to(pl.position) < (radius + 6.0) * (radius + 6.0):
			pl.take_damage(hostile_dmg, position)
			main.fx.burst(position, [Art.RED, Art.ORANGE], 5, 30.0, 80.0, 0.22, 2.0)
			queue_free()
		return

	if kind == "lob":
		# 飞行途中一直按目标的预判落点修正，落点最后收在怪身上（不追着死掉的目标）
		lob_t += delta
		if lob_target != null and is_instance_valid(lob_target) and not lob_target.dead:
			lob_aim = lob_target.aim_pos(maxf(lob_total - lob_t, 0.0))
		var u: float = clampf(lob_t / lob_total, 0.0, 1.0)
		position = lob_origin.lerp(lob_aim, u)
		sprite.position.y = -sin(u * PI) * lob_arc
		sprite.rotation += delta * 9.0
		if lob_t >= lob_total:
			position = lob_aim
			main.explode_at(position, lob_blast, dmg, lob_kb)
			queue_free()
		return

	if boomerang:
		if boom_out:
			position += vel * delta
			if position.distance_to(origin) >= max_dist:
				boom_out = false
				hit_ids.clear()
		else:
			var pl2 = main.player
			var to_p: Vector2 = pl2.position - position
			vel = vel.move_toward(to_p.normalized() * 340.0, 1500.0 * delta)
			position += vel * delta
			if to_p.length() < 12.0:
				queue_free()
				return
	else:
		position += vel * delta
		life -= delta
		if life <= 0.0:
			queue_free()
			return

	if spin != 0.0:
		sprite.rotation += spin * delta
	elif vel.length_squared() > 4.0:
		sprite.rotation = vel.angle()

	for e in main.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var eid: int = e.get_instance_id()
		if hit_ids.has(eid):
			continue
		var rr: float = radius + e.radius
		if position.distance_squared_to(e.position) <= rr * rr:
			hit_ids[eid] = true
			var kb_dir := Vector2.ZERO
			if vel.length_squared() > 4.0:
				kb_dir = vel.normalized()
			main.deal_damage(e, dmg, crit_bonus, kb_dir * kb, slow)
			if kind == "stool":
				main.fx.burst(position, [Art.RED, Art.PINK], 3, 30.0, 70.0, 0.2, 2.0)
			pierce -= 1
			if pierce < 0:
				_impact()
				return

func _impact() -> void:
	main.fx.burst(position, [Art.CREAM, Art.GOLD], 4, 25.0, 70.0, 0.18, 2.0)
	queue_free()
