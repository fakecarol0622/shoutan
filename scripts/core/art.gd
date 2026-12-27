extends RefCounted
# 贴图 / 像素字体 / 配色的统一入口。

const GEN := "res://assets/gen/"
const FONT_PATH := "res://assets/fonts/zpix.ttf"

const INK := Color("140f1c")
const PLUM := Color("241b33")
const CARD := Color("30264a")
const CREAM := Color("fff6e8")
const CARD_TEXT := Color("e3dcf5")
const BAD := Color("ff8181")
const DIM := Color("a59ec2")
const GOLD := Color("ffd866")
const GOLD_DEEP := Color("e0a93b")
const RED := Color("e8483f")
const RED_DEEP := Color("a32a3a")
const PINK := Color("ff8fa3")
const ORANGE := Color("ff9640")
const GREEN := Color("7fc25a")
const CYAN := Color("4fe0cc")
const BLUE := Color("5b8ee6")
const PURPLE := Color("9b6ee0")
const TIER_COLORS: Array[Color] = [Color("b9b3cc"), Color("b9b3cc"), Color("7fc25a"), Color("5b8ee6"), Color("ffd866")]
const TIER_NAMES := ["", "普通", "精良", "稀有", "传说"]

static var _tex := {}
static var _font: FontFile
static var _theme: Theme

static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := GEN + name + ".png"
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	return _tex[name]

static func font() -> FontFile:
	if _font == null:
		_font = load(FONT_PATH) as FontFile
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_font.hinting = TextServer.HINTING_NONE
		_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		_font.force_autohinter = false
	return _font

static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font()
		_theme.default_font_size = 12
	return _theme

static func stylebox(tex_name: String, margin: int = 6, pad_x: int = 4, pad_y: int = 2) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(tex_name)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

static func sprite(tex_name: String, centered := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(tex_name)
	s.centered = centered
	return s

static func color_hex(c: Color) -> String:
	return "#" + c.to_html(false)

# 退出时释放静态缓存，免得 Godot 打印 “resources still in use at exit”
static func clear_cache() -> void:
	_tex.clear()
	_theme = null
	_font = null
