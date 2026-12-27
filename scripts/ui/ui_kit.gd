extends RefCounted
# 界面小工具：像素字体 Label、九宫格按钮、面板。

const Art := preload("res://scripts/core/art.gd")

static func label(text: String, size: int = 12, color: Color = Color("fff6e8"), align: int = HORIZONTAL_ALIGNMENT_LEFT, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", Art.font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Art.INK)
		l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = align as HorizontalAlignment
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, min_size: Vector2 = Vector2(96, 26), size: int = 12, focusable := true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	b.add_theme_font_override("font", Art.font())
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", Color("2a1420"))
	b.add_theme_color_override("font_hover_color", Color("2a1420"))
	b.add_theme_color_override("font_pressed_color", Color("2a1420"))
	b.add_theme_color_override("font_focus_color", Color("2a1420"))
	b.add_theme_color_override("font_disabled_color", Color("8a8299"))
	b.add_theme_stylebox_override("normal", Art.stylebox("ui_btn", 6, 8, 3))
	b.add_theme_stylebox_override("hover", Art.stylebox("ui_btn_hi", 6, 8, 3))
	b.add_theme_stylebox_override("pressed", Art.stylebox("ui_btn_hi", 6, 8, 4))
	b.add_theme_stylebox_override("focus", Art.stylebox("ui_btn_hi", 6, 8, 3))
	b.add_theme_stylebox_override("disabled", Art.stylebox("ui_btn_off", 6, 8, 3))
	return b

static func card_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", Art.stylebox("ui_card", 6, 4, 4))
	b.add_theme_stylebox_override("hover", Art.stylebox("ui_card_hi", 6, 4, 4))
	b.add_theme_stylebox_override("pressed", Art.stylebox("ui_card_hi", 6, 4, 4))
	b.add_theme_stylebox_override("disabled", Art.stylebox("ui_card", 6, 4, 4))
	b.add_theme_stylebox_override("focus", Art.stylebox("ui_card_hi", 6, 4, 4))
	return b

static func panel(tex_name: String = "ui_panel", margin: int = 6) -> NinePatchRect:
	var p := NinePatchRect.new()
	p.texture = Art.tex(tex_name)
	p.patch_margin_left = margin
	p.patch_margin_right = margin
	p.patch_margin_top = margin
	p.patch_margin_bottom = margin
	return p

# 卡片底部的价格条（顶部用分隔线接到卡面）
static func foot(w: float, h: float = 24.0) -> NinePatchRect:
	var p := panel("ui_card_foot", 6)
	p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# 内凹的图标底座
static func well(w: float, h: float) -> NinePatchRect:
	var p := panel("ui_well", 6)
	p.size = Vector2(w, h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# 卡片上的分隔线：一条暗线压一条亮线，做出刻痕感
static func divider(w: float, top: Color = Color("150f24"), bottom: Color = Color("5e4d91")) -> Control:
	var c := Control.new()
	c.size = Vector2(w, 2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var r := ColorRect.new()
		r.color = top if i == 0 else bottom
		r.position = Vector2(0, float(i))
		r.size = Vector2(w, 1)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(r)
	return c

static func icon(tex_name: String, size: float = 16.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Art.tex(tex_name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = Vector2(size, size)
	t.size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
