extends Node2D
# 打击感层：像素粒子、飘字、冲击波、刀光、闪电、闪屏、顿帧、震屏。

const Art := preload("res://scripts/core/art.gd")
const PixelFx := preload("res://scripts/core/pixelfx.gd")

var cam: Node = null
var flash_rect: ColorRect = null

var _parts: Array[Dictionary] = []
var _had_parts := false
var _hitstop_until_ms := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1337
	z_index = 20

func _process(delta: float) -> void:
	if _hitstop_until_ms > 0 and Time.get_ticks_msec() >= _hitstop_until_ms:
		_hitstop_until_ms = 0
		Engine.time_scale = 1.0
	if _parts.is_empty():
		if _had_parts:
			_had_parts = false
			queue_redraw()
		return
	_had_parts = true
	var i := _parts.size() - 1
	while i >= 0:
		var p: Dictionary = _parts[i]
		p.life -= delta
		if p.life <= 0.0:
			_parts.remove_at(i)
		else:
			p.vel.y += p.grav * delta
			p.vel = p.vel.move_toward(Vector2.ZERO, p.drag * delta)
			p.pos += p.vel * delta
		i -= 1
	queue_redraw()

func _draw() -> void:
	for p in _parts:
		var a := clampf(p.life / p.max_life, 0.0, 1.0)
		var c: Color = p.col
		c.a *= minf(1.0, a * 1.6)
		var s: float = maxf(1.0, round(p.size * (0.45 + 0.55 * a)))
		draw_rect(Rect2((p.pos - Vector2(s, s) * 0.5).round(), Vector2(s, s)), c)

func burst(pos: Vector2, colors: Array, count: int, speed_min: float, speed_max: float, life: float,
		size: float = 2.0, grav: float = 0.0, dir: float = -1.0, spread: float = TAU) -> void:
	for i in count:
		var ang := _rng.randf() * TAU if dir < 0.0 else dir + _rng.randf_range(-spread * 0.5, spread * 0.5)
		var spd := _rng.randf_range(speed_min, speed_max)
		var lf := life * _rng.randf_range(0.6, 1.0)
		_parts.append({
			"pos": pos + Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0)),
			"vel": Vector2.from_angle(ang) * spd,
			"life": lf, "max_life": lf,
			"col": colors[_rng.randi() % colors.size()],
			"size": size, "grav": grav, "drag": 170.0,
		})

func float_text(pos: Vector2, text: String, color: Color = Color("fff6e8"), size: int = 12, crit := false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Art.font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Art.INK)
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 40
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.reset_size()
	l.pivot_offset = l.size * 0.5
	l.position = (pos - l.size * 0.5).round() + Vector2(_rng.randf_range(-5.0, 5.0), -10.0)
	if crit:
		l.scale = Vector2(0.5, 0.5)
	var rise := 26.0 if crit else 18.0
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - rise, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if crit:
		tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.22).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

func ring(pos: Vector2, radius: float, color: Color = Color("fff6e8"), dur: float = 0.28) -> void:
	var s := Sprite2D.new()
	s.texture = Art.tex("fx_ring")
	s.position = pos.round()
	s.z_index = 30
	s.modulate = color
	s.scale = Vector2(0.15, 0.15)
	add_child(s)
	var target := radius / 27.0
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "scale", Vector2(target, target), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, dur * 0.7).set_delay(dur * 0.3)
	tw.chain().tween_callback(s.queue_free)

func poof(pos: Vector2, size: float = 1.0) -> void:
	var s := Sprite2D.new()
	s.texture = Art.tex("fx_poof")
	s.position = pos.round()
	s.z_index = 24
	s.scale = Vector2(size, size)
	add_child(s)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "position:y", s.position.y - 6.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.25).set_delay(0.08)
	tw.tween_property(s, "scale", Vector2(size * 1.35, size * 1.35), 0.25)
	tw.chain().tween_callback(s.queue_free)

# pixelfx 图集特效（见 scripts/core/pixelfx.gd）
func sheet(name: String, pos: Vector2, opts := {}) -> void:
	PixelFx.spawn(self, name, pos, opts)

# 定向特效：原画朝右，按方向旋转；朝左时上下翻转，免得刀光倒着挥
func sheet_dir(name: String, pos: Vector2, dir: Vector2, opts := {}) -> void:
	var o: Dictionary = opts.duplicate()
	o["rot"] = dir.angle()
	o["flip"] = dir.x < 0.0
	PixelFx.spawn(self, name, pos, o)

func screen_flash(color: Color = Color("ffffff"), alpha: float = 0.3, dur: float = 0.18) -> void:
	if flash_rect == null:
		return
	flash_rect.color = Color(color.r, color.g, color.b, alpha)
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, dur)

func hitstop(dur: float = 0.05, scale: float = 0.05) -> void:
	var end := Time.get_ticks_msec() + int(dur * 1000.0)
	if end <= _hitstop_until_ms:
		return
	_hitstop_until_ms = end
	Engine.time_scale = scale

func cancel_hitstop() -> void:
	_hitstop_until_ms = 0
	Engine.time_scale = 1.0

func shake(amount: float) -> void:
	if cam != null and cam.has_method("add_trauma"):
		cam.add_trauma(amount)
