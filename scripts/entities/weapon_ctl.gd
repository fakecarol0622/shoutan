extends Node2D
# 自动索敌开火：每个武器独立计时，围着玩家转的电风扇单独处理。

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")

var main
var player
var run
var _orbit_angle := 0.0
var _orbit_t := 0.0
var _orbit_hit := {}
var _blade_nodes: Array[Sprite2D] = []

func _ready() -> void:
	z_index = 7

func _physics_process(delta: float) -> void:
	if main == null or run == null or player == null or not player.alive:
		return
	_orbit_t += delta
	var rmod: float = 1.0 + run.get_stat("range") / 100.0
	var as_mult: float = 1.0 + run.get_stat("attack_speed") / 100.0
	var as_eff: float = maxf(as_mult, 0.35)
	var orb_weapons: Array = []
	for w in run.weapons:
		if Defs.WEAPONS[w.id].kind == "orbit":
			orb_weapons.append(w)
	_update_orbit(delta, orb_weapons, rmod, as_eff)
	for w in run.weapons:
		var def: Dictionary = Defs.WEAPONS[w.id]
		if def.kind == "orbit":
			continue
		w.timer -= delta * as_eff
		if w.timer <= 0.0:
			if _fire(w, def, rmod):
				w.timer = def.cd[w.tier - 1]
			else:
				w.timer = 0.06

func _update_orbit(delta: float, orb_weapons: Array, rmod: float, as_eff: float) -> void:
	var want := 0
	for w in orb_weapons:
		want += int(Defs.WEAPONS[w.id].blades[w.tier - 1])
	while _blade_nodes.size() < want:
		var s := Sprite2D.new()
		s.texture = Art.tex("pr_blade")
		add_child(s)
		_blade_nodes.append(s)
	while _blade_nodes.size() > want:
		var old: Sprite2D = _blade_nodes.pop_back()
		old.queue_free()
	if want == 0:
		return
	_orbit_angle += delta * 3.0 * (0.8 + 0.2 * as_eff)
	var ppos: Vector2 = player.position
	var idx := 0
	for w in orb_weapons:
		var def: Dictionary = Defs.WEAPONS[w.id]
		var n: int = def.blades[w.tier - 1]
		var rad: float = def.range[w.tier - 1] * rmod
		var hit_w: float = def.cd[w.tier - 1] / as_eff
		for k in n:
			var a: float = _orbit_angle + TAU * float(idx) / float(want)
			var off := Vector2.from_angle(a) * rad
			var node: Sprite2D = _blade_nodes[idx]
			node.position = off.round()
			node.rotation = a + _orbit_t * 9.0
			idx += 1
			var blade_pos: Vector2 = ppos + off
			for e in main.enemies:
				if not is_instance_valid(e) or e.dead:
					continue
				var eid: int = e.get_instance_id()
				if float(_orbit_hit.get(eid, -1.0)) > _orbit_t:
					continue
				var rr: float = 9.0 + e.radius
				if blade_pos.distance_squared_to(e.position) <= rr * rr:
					_orbit_hit[eid] = _orbit_t + hit_w
					var kdir: Vector2 = (e.position - blade_pos).normalized()
					if kdir == Vector2.ZERO:
						kdir = Vector2.from_angle(a)
					_apply_damage(e, def.dmg[w.tier - 1], 0.0, kdir * float(def.get("kb", 40.0)), 0.0)
					main.fx.burst(e.position, [Art.CREAM, Art.CYAN], 3, 30.0, 80.0, 0.2, 2.0)
					Audio.play("sfx_slash", 1.25, -12.0)
	if _orbit_hit.size() > 48:
		for eid2 in _orbit_hit.keys():
			if float(_orbit_hit[eid2]) <= _orbit_t:
				_orbit_hit.erase(eid2)

func _apply_damage(e, base_dmg: float, crit_bonus: float, kb_vec: Vector2, slow: float) -> void:
	var r: Dictionary = main.roll_damage(base_dmg, crit_bonus)
	main.deal_damage(e, r.amount, r.crit, kb_vec, slow)

func _fire(w: Dictionary, def: Dictionary, rmod: float) -> bool:
	var t: int = w.tier
	var ppos: Vector2 = player.position
	var rng: RandomNumberGenerator = run.rng
	match def.kind:
		"thrust":
			var reach: float = def.range[t - 1] * rmod
			var target = main.nearest_enemy(ppos, reach)
			if target == null:
				return false
			var dir: Vector2 = (target.position - ppos).normalized()
			var hits: Array = main.enemies_in_line(ppos + dir * 10.0, ppos + dir * (reach + 14.0), 13.0)
			hits.sort_custom(func(a, b): return ppos.distance_squared_to(a.position) < ppos.distance_squared_to(b.position))
			var n: int = mini(hits.size(), int(def.pierce[t - 1]))
			for i in n:
				var e = hits[i]
				_apply_damage(e, def.dmg[t - 1], 0.0, dir * float(def.kb), 0.0)
			main.fx.sheet_dir("thrust", ppos + Vector2(0.0, 6.0), dir, {"scale": clampf(reach / 112.0, 0.45, 0.85), "speed": 1.45, "z": 5, "max": 8, "fade": 0.1})
			Audio.play(def.sfx, rng.randf_range(0.95, 1.08))
			player.tiny_lunge(dir)
			return true
		"arc":
			var reach: float = def.range[t - 1] * rmod
			var target = main.nearest_enemy(ppos, reach + 8.0)
			if target == null:
				return false
			var dir: Vector2 = (target.position - ppos).normalized()
			var hits: Array = main.enemies_in_arc(ppos, dir, reach + 10.0, deg_to_rad(float(def.arc) * 0.5))
			var cb: float = float(def.get("crit_bonus", [0.0, 0.0, 0.0, 0.0])[t - 1])
			for e in hits:
				var kdir: Vector2 = (e.position - ppos).normalized()
				if kdir == Vector2.ZERO:
					kdir = dir
				_apply_damage(e, def.dmg[t - 1], cb, kdir * float(def.kb), 0.0)
			if w.id == "cleaver":
				main.fx.sheet_dir("cleave", ppos + Vector2(0.0, 6.0), dir, {"scale": clampf(reach / 72.0, 0.6, 0.95), "speed": 1.45, "z": 5, "max": 5, "fade": 0.12})
			else:
				main.fx.sheet_dir("slash", ppos + Vector2(0.0, 6.0), dir, {"scale": clampf(reach / 67.0, 0.7, 1.05), "speed": 1.35, "z": 5, "max": 8, "fade": 0.1})
			Audio.play(def.sfx, rng.randf_range(0.92, 1.08))
			player.tiny_lunge(dir)
			main.fx.shake(0.1)
			return true
		"shot", "boba":
			var reach: float = def.range[t - 1] * rmod
			var target = main.nearest_enemy(ppos, reach)
			if target == null:
				return false
			var dir: Vector2 = (target.position - ppos).normalized()
			var speed: float = def.speed
			main.spawn_projectile({
				"kind": def.kind, "tex": def.proj, "pos": ppos + dir * 9.0,
				"vel": dir * speed, "dmg": def.dmg[t - 1], "pierce": int(def.pierce[t - 1]),
				"life": reach / speed + 0.06, "radius": 5.5 if def.kind == "boba" else 5.0,
				"kb": float(def.kb), "slow": float(def.get("slow", 0.0)),
			})
			Audio.play(def.sfx, rng.randf_range(0.94, 1.1))
			player.tiny_lunge(dir)
			return true
		"boomerang":
			var reach: float = def.range[t - 1] * rmod
			var target = main.nearest_enemy(ppos, reach + 20.0)
			if target == null:
				return false
			var dir: Vector2 = (target.position - ppos).normalized()
			main.spawn_projectile({
				"kind": "stool", "tex": def.proj, "pos": ppos + dir * 8.0,
				"vel": dir * float(def.speed), "dmg": def.dmg[t - 1], "pierce": 99,
				"life": 5.0, "radius": 8.0, "kb": float(def.kb),
				"boomerang": true, "origin": ppos, "max_dist": reach, "spin": 17.0,
			})
			Audio.play(def.sfx, rng.randf_range(0.92, 1.08), 2.0)
			player.tiny_lunge(dir)
			return true
		"lob":
			var reach: float = def.range[t - 1] * rmod
			var blast: float = def.blast[t - 1] * rmod
			var target = main.best_bomb_target(ppos, reach, 0.42, blast)
			if target == null:
				return false
			var to_t: Vector2 = target.position - ppos
			var dist: float = to_t.length()
			# 近的扔得快、远的抛得慢，别让贴脸的怪还要等半个世纪
			var flight: float = clampf(dist / 380.0, 0.22, 0.5)
			var dir: Vector2 = to_t.normalized() if dist > 0.01 else Vector2.RIGHT
			var origin: Vector2 = ppos + dir * 6.0
			main.spawn_projectile({
				"kind": "lob", "tex": def.proj, "pos": origin,
				"dmg": def.dmg[t - 1], "pierce": 0,
				"life": flight + 0.5, "radius": 5.0,
				"lob_origin": origin, "lob_aim": target.aim_pos(flight), "lob_target": target,
				"lob_blast": blast, "lob_kb": float(def.kb), "lob_total": flight,
				"lob_arc": clampf(8.0 + dist * 0.05, 9.0, 18.0),
			})
			# 落点预警圈：圈涨到爆炸半径的时候正好炸
			main.fx.ring(target.aim_pos(flight), blast, Color(1.0, 0.68, 0.32, 0.55), flight)
			Audio.play(def.sfx, rng.randf_range(0.94, 1.08))
			player.tiny_lunge(dir)
			return true
		"cone":
			var reach: float = def.range[t - 1] * rmod
			var target = main.nearest_enemy(ppos, reach)
			if target == null:
				return false
			var dir: Vector2 = (target.position - ppos).normalized()
			var n: int = int(def.drops[t - 1])
			var spread: float = deg_to_rad(float(def.spread))
			var speed: float = def.speed
			for i in n:
				var k: float = float(i) / float(maxi(n - 1, 1)) - 0.5
				var a: float = dir.angle() + k * spread + rng.randf_range(-0.06, 0.06)
				var d := Vector2.from_angle(a)
				main.spawn_projectile({
					"kind": "drop", "tex": def.proj, "pos": ppos + d * 8.0,
					"vel": d * speed * rng.randf_range(0.85, 1.1), "dmg": def.dmg[t - 1], "pierce": 0,
					"life": reach / speed + 0.05, "radius": 4.5, "kb": float(def.kb),
				})
			Audio.play(def.sfx, rng.randf_range(1.05, 1.2))
			player.tiny_lunge(dir)
			return true
		"chain":
			var reach: float = def.range[t - 1] * rmod
			var first = main.nearest_enemy(ppos, reach)
			if first == null:
				return false
			var max_chains: int = int(def.chains[t - 1])
			var hit := {}
			var prev_pos: Vector2 = ppos
			var cur = first
			for i in max_chains:
				if cur == null:
					break
				hit[cur.get_instance_id()] = true
				var hop: Vector2 = cur.position - prev_pos
				main.fx.sheet_dir("zap", cur.position, hop, {"scale": 0.72, "speed": 1.5, "z": 5, "max": 8, "fade": 0.06})
				prev_pos = cur.position
				_apply_damage(cur, def.dmg[t - 1], 0.0, Vector2.ZERO, 0.0)
				cur.stun(0.2)
				cur = main.nearest_enemy(prev_pos, float(def.chain_range), hit)
			Audio.play(def.sfx, rng.randf_range(0.92, 1.1))
			return true
	return false
