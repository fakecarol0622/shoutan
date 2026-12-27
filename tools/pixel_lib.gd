extends RefCounted
# 像素绘制小工具：字符画 → Image，外加描边、几何图形、九宫格面板、预览拼图。

const PAL := {
	" ": Color(0, 0, 0, 0),
	".": Color(0, 0, 0, 0),
	"K": Color("140f1c"),
	"D": Color("241b33"),
	"d": Color("453c5c"),
	"g": Color("847ca0"),
	"G": Color("c4bed8"),
	"w": Color("fff6e8"),
	"W": Color("e6d2bd"),
	"S": Color("bfa48d"),
	"p": Color("ff8fa3"),
	"P": Color("d94f7a"),
	"r": Color("e8483f"),
	"R": Color("a32a3a"),
	"o": Color("ff9640"),
	"O": Color("c9612a"),
	"y": Color("ffe27a"),
	"Y": Color("e0a93b"),
	"b": Color("94603e"),
	"B": Color("5c3a2a"),
	"n": Color("7fc25a"),
	"N": Color("417a3d"),
	"m": Color("a8de7c"),
	"x": Color("ff7a5e"),
	"c": Color("4fe0cc"),
	"C": Color("288a8c"),
	"u": Color("5b8ee6"),
	"U": Color("33509e"),
	"v": Color("9b6ee0"),
	"V": Color("5e3a9e"),
	"e": Color("1e1726"),
	"f": Color("ffffff"),
}

static func img(w: int, h: int, col: Color = Color(0, 0, 0, 0)) -> Image:
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(col)
	return im

static func art(rows: Array) -> Image:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, (r as String).length())
	var im := img(w, h)
	for y in h:
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch != " " and ch != ".":
				if not PAL.has(ch):
					push_error("unknown palette char '%s'" % ch)
					im.set_pixel(x, y, Color.MAGENTA)
				else:
					im.set_pixel(x, y, PAL[ch])
	return im

static func px(im: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, col)

static func rect(im: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(im, xx, yy, col)

static func hline(im: Image, x: int, y: int, w: int, col: Color) -> void:
	for xx in range(x, x + w):
		px(im, xx, y, col)

static func vline(im: Image, x: int, y: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		px(im, x, yy, col)

static func ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	for y in im.get_height():
		for x in im.get_width():
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				im.set_pixel(x, y, col)

static func disc(im: Image, cx: float, cy: float, r: float, col: Color) -> void:
	ellipse(im, cx, cy, r, r, col)

static func blit(dst: Image, src: Image, at: Vector2i) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), at)

# 越界安全的贴图，逐像素拷贝（小图用，够快）
static func paste(dst: Image, src: Image, at: Vector2i, flip_h := false) -> void:
	for y in src.get_height():
		for x in src.get_width():
			var c := src.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var sx := (src.get_width() - 1 - x) if flip_h else x
			px(dst, at.x + sx, at.y + y, c)

static func shifted(im: Image, dx: int, dy: int) -> Image:
	var out := img(im.get_width(), im.get_height())
	paste(out, im, Vector2i(dx, dy))
	return out

static func recolored(im: Image, map: Dictionary) -> Image:
	var out := im.duplicate() as Image
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			for from in map:
				if c.is_equal_approx(from):
					out.set_pixel(x, y, map[from])
					break
	return out

# 走路/呼吸用的上下抖动帧
static func bob(im: Image, dy := 1, dx := 0) -> Image:
	return shifted(im, dx, dy)

static func padded(im: Image, n: int) -> Image:
	var out := img(im.get_width() + n * 2, im.get_height() + n * 2)
	out.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(n, n))
	return out

static func outlined(im: Image, col: Color = PAL["K"], grow := true) -> Image:
	var out := padded(im, 1) if grow else im.duplicate() as Image
	var w := out.get_width()
	var h := out.get_height()
	var marks: Array[Vector2i] = []
	for y in h:
		for x in w:
			if out.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and out.get_pixel(nx, ny).a > 0.0:
					near = true
					break
			if near:
				marks.append(Vector2i(x, y))
	for m in marks:
		out.set_pixel(m.x, m.y, col)
	return out

static func scaled(im: Image, s: int) -> Image:
	var out := im.duplicate() as Image
	out.resize(im.get_width() * s, im.get_height() * s, Image.INTERPOLATE_NEAREST)
	return out

# 圆角像素面板（九宫格用）：切角 + 墨线 + 内框 + 顶部受光 + 底部压暗
static func panel(w: int, h: int, fill: Color, border: Color, hi: Color, lo: Color) -> Image:
	var im := img(w, h)
	rect(im, 1, 0, w - 2, h, border)
	rect(im, 0, 1, w, h - 2, border)
	rect(im, 2, 1, w - 4, h - 2, fill)
	rect(im, 1, 2, w - 2, h - 4, fill)
	hline(im, 2, 1, w - 4, hi)
	vline(im, 1, 2, h - 4, hi)
	hline(im, 2, h - 2, w - 4, lo)
	vline(im, w - 2, 2, h - 4, lo)
	return im

# 带厚度的立体像素面板（24px 九宫格 / 边距 6）：
# 2px 墨线 + 2px 切角 + 内高光 + 内阴影，顶部渐亮、底部渐暗（渐变行都落在不会被拉伸的边带里）
static func frame(w: int, h: int, fill: Color, border: Color, hi: Color, lo: Color) -> Image:
	var im := img(w, h)
	rect(im, 2, 0, w - 4, h, border)
	rect(im, 1, 1, w - 2, h - 2, border)
	rect(im, 0, 2, w, h - 4, border)
	rect(im, 2, 2, w - 4, h - 4, fill)
	hline(im, 2, 2, w - 4, hi)
	vline(im, 2, 2, h - 4, hi)
	hline(im, 2, h - 3, w - 4, lo)
	vline(im, w - 3, 2, h - 4, lo)
	hline(im, 2, 3, w - 4, fill.lerp(hi, 0.26))
	hline(im, 2, 4, w - 4, fill.lerp(hi, 0.12))
	hline(im, 2, h - 4, w - 4, fill.lerp(lo, 0.38))
	hline(im, 2, h - 5, w - 4, fill.lerp(lo, 0.18))
	return im

# 内凹的槽（图标底座）：光影方向与 frame 相反，顶部压暗、底部提亮
static func well_frame(w: int, h: int, fill: Color, border: Color, shadow: Color, lit: Color) -> Image:
	var im := img(w, h)
	rect(im, 2, 0, w - 4, h, border)
	rect(im, 1, 1, w - 2, h - 2, border)
	rect(im, 0, 2, w, h - 4, border)
	rect(im, 2, 2, w - 4, h - 4, fill)
	hline(im, 2, 2, w - 4, shadow)
	vline(im, 2, 2, h - 4, shadow)
	hline(im, 2, h - 3, w - 4, lit)
	vline(im, w - 3, 2, h - 4, lit)
	hline(im, 2, 3, w - 4, fill.lerp(shadow, 0.45))
	hline(im, 2, h - 4, w - 4, fill.lerp(lit, 0.3))
	return im

# 卡片底部的价格条：顶部敞开，靠一条分隔线接到卡面；左右与底部沿用卡片外框
static func card_foot(w: int, h: int, fill: Color, border: Color, sep: Color) -> Image:
	var im := img(w, h)
	rect(im, 2, 0, w - 4, h, border)
	rect(im, 1, 0, w - 2, h - 1, border)
	rect(im, 0, 0, w, h - 2, border)
	rect(im, 2, 0, w - 4, h - 3, fill)
	rect(im, 3, h - 3, w - 6, 1, fill)
	hline(im, 2, 0, w - 4, sep)
	hline(im, 2, 1, w - 4, fill.lerp(Color(1, 1, 1, 1), 0.14))
	vline(im, 2, 1, h - 4, fill.lerp(Color(1, 1, 1, 1), 0.06))
	vline(im, w - 3, 1, h - 4, fill.lerp(Color(0, 0, 0, 1), 0.16))
	hline(im, 2, h - 5, w - 4, fill.lerp(Color(0, 0, 0, 1), 0.1))
	hline(im, 2, h - 4, w - 4, fill.lerp(Color(0, 0, 0, 1), 0.18))
	hline(im, 3, h - 3, w - 6, fill.lerp(Color(0, 0, 0, 1), 0.26))
	return im

static func save(im: Image, res_path: String) -> void:
	var abs_path := ProjectSettings.globalize_path(res_path)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var err := im.save_png(abs_path)
	if err != OK:
		push_error("save failed: %s (%d)" % [res_path, err])

# 把一组图排成放大后的预览表，方便肉眼检查
static func contact(items: Array, res_path: String, scale: int = 4, cols: int = 8, bg := Color("2a2338"), gap: int = 3) -> void:
	var cell_w := 0
	var cell_h := 0
	for it in items:
		var im: Image = it
		cell_w = maxi(cell_w, im.get_width())
		cell_h = maxi(cell_h, im.get_height())
	cell_w += gap * 2
	cell_h += gap * 2
	var rows := int(ceil(float(items.size()) / float(cols)))
	var sheet := img(cell_w * cols, cell_h * rows, bg)
	for i in items.size():
		var im: Image = items[i]
		var cx := (i % cols) * cell_w + gap
		var cy := (i / cols) * cell_h + gap
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(cx, cy))
	save(scaled(sheet, scale), res_path)
