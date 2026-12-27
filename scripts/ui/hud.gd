extends Control
# 战斗 HUD：血条、经验、波次倒计时、Boss 血条、钢镚、武器栏、道具栏、波次横幅。

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")

const SLOT_COUNT := 6
const ITEM_COLS := 11

var main
var run
var banner_t := 0.0
var banner_title := ""
var banner_sub := ""
var banner_col: Color = Art.GOLD
var _banner_total := 2.2

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func bind(main_, run_) -> void:
	main = main_
	run = run_
	queue_redraw()

func banner(title: String, sub: String = "", col: Color = Art.GOLD) -> void:
	banner_title = title
	banner_sub = sub
	banner_col = col
	banner_t = 2.2
	_banner_total = 2.2
	queue_redraw()

func refresh() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	if banner_t > 0.0:
		banner_t = maxf(banner_t - delta, 0.0)
	if visible and run != null and main != null:
		queue_redraw()

func _draw() -> void:
	if run == null or main == null or main.player == null:
		return
	var f := Art.font()
	var pl = main.player
	# ── 左上：血条
	var hp: float = maxf(pl.hp, 0.0)
	var mx: float = run.get_stat("max_hp")
	draw_texture(Art.tex("s_hp"), Vector2(8, 7))
	var bx := 24.0
	var by := 9.0
	var bw := 84.0
	var bh := 8.0
	draw_rect(Rect2(bx - 1.0, by - 1.0, bw + 2.0, bh + 2.0), Art.INK)
	draw_rect(Rect2(bx, by, bw, bh), Color("3a1626"))
	var ratio := clampf(hp / mx, 0.0, 1.0)
	if ratio > 0.0:
		var fw := maxf(2.0, round(bw * ratio))
		draw_rect(Rect2(bx, by, fw, bh), Art.RED)
		draw_rect(Rect2(bx, by, fw, 2.0), Color("ff8f7a"))
		draw_rect(Rect2(bx, by + bh - 2.0, fw, 2.0), Art.RED_DEEP)
	draw_string(f, Vector2(bx + bw + 5.0, by + bh - 1.0), "%d/%d" % [int(ceil(hp)), int(round(mx))], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Art.CREAM)

	# ── 左上：经验条
	draw_texture(Art.tex("pk_xp"), Vector2(8, 19))
	var ex := 24.0
	var ey := 23.0
	var ew := 84.0
	var eh := 4.0
	draw_rect(Rect2(ex - 1.0, ey - 1.0, ew + 2.0, eh + 2.0), Art.INK)
	draw_rect(Rect2(ex, ey, ew, eh), Color("1c2638"))
	var xr := clampf(float(run.xp) / float(maxi(run.xp_next, 1)), 0.0, 1.0)
	if xr > 0.0:
		draw_rect(Rect2(ex, ey, maxf(2.0, round(ew * xr)), eh), Art.CYAN)
		draw_rect(Rect2(ex, ey, maxf(2.0, round(ew * xr)), 1.0), Color("c8fff6"))
	draw_string(f, Vector2(ex + ew + 5.0, ey + eh + 2.0), "Lv.%d" % run.level, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Art.CREAM)

	# ── 顶部中央：波次 + 倒计时
	var is_last: bool = run.wave >= Defs.MAX_WAVE
	var wave_txt := "第 %d 波" % run.wave if not is_last else "收摊战"
	draw_string(f, Vector2(250.0, 15.0), wave_txt, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 12, Art.GOLD)
	var tw := 140.0
	var tx := 320.0 - tw * 0.5
	var ty := 20.0
	draw_rect(Rect2(tx - 1.0, ty - 1.0, tw + 2.0, 7.0), Art.INK)
	draw_rect(Rect2(tx, ty, tw, 5.0), Color("221938"))
	var tr := clampf(main.wave_time_left / maxf(main.wave_total, 0.01), 0.0, 1.0)
	if tr > 0.0:
		var tcol: Color = Art.GOLD if main.wave_time_left > 5.0 else Art.ORANGE
		var tfill := maxf(2.0, round(tw * tr))
		draw_rect(Rect2(tx, ty, tfill, 5.0), tcol)
		draw_rect(Rect2(tx, ty, tfill, 1.0), Color("fff0b0"))
	draw_string(f, Vector2(tx, ty + 17.0), "%d 秒" % int(ceil(maxf(main.wave_time_left, 0.0))), HORIZONTAL_ALIGNMENT_CENTER, tw, 12, Art.CREAM)

	# ── Boss 血条
	if main.boss != null and is_instance_valid(main.boss) and not main.boss.dead:
		var b = main.boss
		var bbw := 220.0
		var bbx := 320.0 - bbw * 0.5
		var bby := 62.0
		var btitle: String = "「%s」" % b.def.name
		if b._enraged:
			btitle += " · 狂暴"
		draw_string(f, Vector2(bbx, bby - 3.0), btitle, HORIZONTAL_ALIGNMENT_CENTER, bbw, 12, Art.PINK)
		draw_rect(Rect2(bbx - 1.0, bby - 1.0, bbw + 2.0, 9.0), Art.INK)
		draw_rect(Rect2(bbx, bby, bbw, 7.0), Color("3a1626"))
		var br := clampf(b.hp / b.max_hp, 0.0, 1.0)
		if br > 0.0:
			var bf := maxf(2.0, round(bbw * br))
			draw_rect(Rect2(bbx, bby, bf, 7.0), Art.PINK)
			draw_rect(Rect2(bbx, bby, bf, 2.0), Color("ffd0da"))

	# ── 右上：钢镚
	var mat_txt := str(run.materials)
	var mtw := f.get_string_size(mat_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_texture(Art.tex("pk_coin"), Vector2(round(632.0 - mtw - 13.0), 6.0))
	draw_string(f, Vector2(632.0 - mtw, 16.0), mat_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Art.GOLD)

	# ── 左下：武器栏
	var slot_tex := Art.tex("ui_slot")
	for i in SLOT_COUNT:
		var sx := 8.0 + i * 22.0
		var sy := 332.0
		if i < run.weapons.size():
			var w: Dictionary = run.weapons[i]
			var def: Dictionary = Defs.WEAPONS[w.id]
			draw_texture(slot_tex, Vector2(sx, sy))
			var it := Art.tex(def.icon)
			draw_texture(it, Vector2(round(sx + (20.0 - it.get_width()) * 0.5), round(sy + (20.0 - it.get_height()) * 0.5)))
			var tcol: Color = Art.TIER_COLORS[int(w.tier)]
			for k in int(w.tier):
				draw_rect(Rect2(sx + 2.0 + k * 4.0, sy + 17.0, 3.0, 2.0), tcol)
		else:
			draw_texture_rect(slot_tex, Rect2(sx, sy, 20.0, 20.0), false, Color(1, 1, 1, 0.4))

	# ── 右下：道具栏
	for idx in run.items.size():
		var it: Dictionary = run.items[idx]
		var def: Dictionary = Defs.ITEMS[it.id]
		var tex := Art.tex(def.icon)
		var col: int = idx % ITEM_COLS
		var row: int = idx / ITEM_COLS
		if row > 1:
			break
		var ix: float = 632.0 - (ITEM_COLS - col) * 15.0 + (15.0 - tex.get_width()) * 0.5
		var iy: float = 342.0 - row * 15.0 - tex.get_height()
		draw_texture(tex, Vector2(round(ix), round(iy)))

	# ── 第一波开头给一句操作提示
	if run.wave == 1 and main.state == main.State.WAVE:
		var elapsed: float = main.wave_total - main.wave_time_left
		if elapsed < 9.0:
			var ha := clampf(minf(elapsed * 2.0, (9.0 - elapsed) * 1.5), 0.0, 1.0)
			draw_string(f, Vector2(150.0, 349.0), "WASD / 方向键 移动   ·   武器会自动开火   ·   Esc 暂停", HORIZONTAL_ALIGNMENT_CENTER, 340.0, 12, Color(1.0, 0.96, 0.9, 0.75 * ha))

	# ── 波次横幅
	if banner_t > 0.0:
		var t := _banner_total - banner_t
		var a := 1.0
		if t < 0.22:
			a = t / 0.22
		if banner_t < 0.4:
			a = banner_t / 0.4
		var yoff := 0.0
		if t < 0.22:
			yoff = (1.0 - t / 0.22) * -14.0
		draw_rect(Rect2(0.0, 126.0 + yoff, 640.0, 48.0), Color(0.05, 0.03, 0.09, 0.62 * a))
		draw_rect(Rect2(0.0, 126.0 + yoff, 640.0, 1.0), Color(0.6, 0.48, 0.75, 0.5 * a))
		draw_rect(Rect2(0.0, 173.0 + yoff, 640.0, 1.0), Color(0.6, 0.48, 0.75, 0.5 * a))
		draw_string(f, Vector2(0.0, 155.0 + yoff), banner_title, HORIZONTAL_ALIGNMENT_CENTER, 640.0, 24, Color(banner_col.r, banner_col.g, banner_col.b, a))
		if banner_sub != "":
			draw_string(f, Vector2(0.0, 170.0 + yoff), banner_sub, HORIZONTAL_ALIGNMENT_CENTER, 640.0, 12, Color(1.0, 0.96, 0.9, a * 0.92))
