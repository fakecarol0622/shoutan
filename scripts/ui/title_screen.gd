extends Control
# 标题画面：夜市场景全部在 _draw 里拼出来。

signal start_pressed

const Art := preload("res://scripts/core/art.gd")
const Ui := preload("res://scripts/ui/ui_kit.gd")

const LANTERNS := [70, 150, 230, 310, 390, 470, 550]
const CHARS := ["p_tuan", "p_zao", "p_la", "p_juan"]
const CHAR_X := [217, 271, 325, 379]
const PUDDLES := [Vector2i(6, 15), Vector2i(24, 17), Vector2i(15, 20), Vector2i(33, 16)]

var _t := 0.0
var _prompt: Label
var _record_label: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt = Ui.label("按 空格 / 回车  出摊", 16, Art.CREAM, HORIZONTAL_ALIGNMENT_CENTER, 4)
	_prompt.position = Vector2(0, 292)
	_prompt.size = Vector2(640, 20)
	add_child(_prompt)
	_record_label = Ui.label("", 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_record_label.position = Vector2(0, 322)
	_record_label.size = Vector2(640, 16)
	add_child(_record_label)
	var footer := Ui.label("美术 · 音效 · 代码 全部由程序生成      M 静音      F11 全屏", 12, Color("6f6790"), HORIZONTAL_ALIGNMENT_CENTER)
	footer.position = Vector2(0, 344)
	footer.size = Vector2(640, 14)
	add_child(footer)

func set_record(best_wave: int, wins: int, kills: int) -> void:
	if best_wave <= 0:
		_record_label.text = "还没出过摊，今晚就是第一夜"
	else:
		_record_label.text = "最佳纪录：第 %d 波   ·   成功收摊 %d 次   ·   累计击倒 %d" % [best_wave, wins, kills]

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_prompt.modulate.a = 0.55 + 0.45 * sin(_t * 4.0)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept"):
		Audio.play("sfx_ok")
		start_pressed.emit()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	var f := Art.font()
	# 夜空
	draw_rect(Rect2(0, 0, 640, 360), Color("1a1327"))
	draw_rect(Rect2(0, 0, 640, 120), Color("150f22"))
	# 星星
	for i in 26:
		var sx := float((i * 97 + 31) % 640)
		var sy := float((i * 53 + 11) % 110)
		var tw := 0.4 + 0.6 * absf(sin(_t * 1.5 + float(i) * 1.7))
		draw_rect(Rect2(sx, sy, 1.0, 1.0), Color(1.0, 0.92, 0.75, 0.5 * tw))
	# 地面
	for ty in range(12, 23):
		for tx in 40:
			var v := (tx * 7 + ty * 13 + (tx * ty) % 3) % 3
			draw_texture(Art.tex("tile_floor_%d" % v), Vector2(tx * 16, ty * 16))
	for p in PUDDLES:
		draw_texture(Art.tex("tile_puddle"), Vector2(p.x * 16, p.y * 16))
	# 灯笼串
	draw_line(Vector2(0, 34), Vector2(640, 34), Art.INK, 1.0)
	for lx in LANTERNS:
		var sway := roundf(sin(_t * 1.8 + float(lx) * 0.02) * 1.5)
		draw_texture(Art.tex("deco_lantern"), Vector2(lx - 6 + sway, 24))
	# 摊位（2 倍大）
	var stall := Art.tex("deco_stall")
	draw_rect(Rect2(232, 212, 176, 6), Color(0, 0, 0, 0.35))
	draw_texture_rect(stall, Rect2(224, 146, 192, 132), false)
	# 四个摊主在摊前蹦跶
	for i in CHARS.size():
		var frame := "a" if int(_t * 3.0 + float(i) * 0.7) % 2 == 0 else "b"
		var tex := Art.tex(CHARS[i] + "_" + frame)
		draw_texture_rect(tex, Rect2(CHAR_X[i], 206, 44, 44), false)
	# 标题
	var title := "守摊儿"
	var tsize := 48
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize).x
	var tx := roundf(320.0 - tw * 0.5)
	draw_string(f, Vector2(tx + 3.0, 99.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize, Color("7a1f33"))
	draw_string(f, Vector2(tx, 96.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, tsize, Art.GOLD)
	draw_string(f, Vector2(0, 124), "夜  市  保  卫  战", HORIZONTAL_ALIGNMENT_CENTER, 640.0, 12, Art.PINK)
	# 小提示牌
	draw_rect(Rect2(268, 282, 104, 1), Color(0.6, 0.48, 0.75, 0.35))
