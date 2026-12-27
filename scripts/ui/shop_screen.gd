extends Control
# 波次之间的商店：买武器/道具、同级同款自动合成、刷新、卖库存、开下一波。

signal next_wave_requested

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")
const Ui := preload("res://scripts/ui/ui_kit.gd")

const CARD_W := 112.0
const CARD_H := 160.0
const CARD_GAP := 8.0
const CARD_Y := 32.0
const CARD_X0 := 84.0
const FOOT_H := 24.0
const STAT_Y := 89.0
const STAT_STEP := 15.0
const STAT_AREA := 42.0

var main
var run
var _bonus := 0
var _toast_label: Label
var _toast_t := 0.0
var _detail_label: Label
var _detail_default := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open(main_, run_, bonus: int) -> void:
	main = main_
	run = run_
	_bonus = bonus
	_toast_t = 0.0
	visible = true
	if bonus > 0:
		_detail_default = "打烊！本波收获 +%d 钢镚   ·   看中什么点一下，点库存可以卖掉" % bonus
	else:
		_detail_default = "看中什么点一下，点库存可以卖掉"
	_rebuild()

func close() -> void:
	visible = false
	_clear()

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func _tier_color(tier: int) -> Color:
	if tier <= 1:
		return Art.CREAM
	return Art.TIER_COLORS[tier]

func _rebuild() -> void:
	_clear()
	var f := Art.font()
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.08, 0.8)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# 顶栏
	var board_w := 320.0
	var board := Ui.panel("ui_board", 6)
	board.position = Vector2(320.0 - board_w * 0.5, 2.0)
	board.size = Vector2(board_w, 26.0)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	var title := Ui.label("进 货 时 间", 12, Art.GOLD)
	title.position = Vector2(16, 7)
	board.add_child(title)
	var mat_txt := "钢镚 %d" % run.materials
	var mat_w := f.get_string_size(mat_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var mat_l := Ui.label(mat_txt, 12, Art.GOLD)
	mat_l.position = Vector2(board_w - mat_w - 14.0, 7)
	board.add_child(mat_l)
	var coin := Ui.icon("pk_coin", 12.0)
	coin.position = Vector2(board_w - mat_w - 28.0, 9.0)
	board.add_child(coin)

	# 商品卡片
	for i in run.shop_offers.size():
		_build_card(i, run.shop_offers[i])

	# 说明行
	_detail_label = Ui.label(_detail_default, 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_label.position = Vector2(20, 195)
	_detail_label.size = Vector2(600, 16)
	add_child(_detail_label)

	# 库存
	_build_inventory()

	# 操作按钮
	var reroll_btn := Ui.button("刷新  %d" % run.reroll_cost, Vector2(136, 28), 12, false)
	reroll_btn.position = Vector2(152, 287)
	reroll_btn.disabled = run.materials < run.reroll_cost
	reroll_btn.pressed.connect(_on_reroll)
	add_child(reroll_btn)
	# 用 → 不用 ▶：▶ 不在 zpix 字库里，桌面靠系统字体兜底，网页版没兜底会变方块
	var next_btn := Ui.button("下一波  →" if run.wave < Defs.MAX_WAVE else "收摊战  →", Vector2(136, 28), 12, false)
	next_btn.position = Vector2(352, 287)
	next_btn.pressed.connect(_on_next)
	add_child(next_btn)

	var hint := Ui.label("数字键 1-4 买   ·   R 刷新   ·   回车 开下一波   ·   点击库存卖掉", 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	hint.position = Vector2(0, 321)
	hint.size = Vector2(640, 16)
	add_child(hint)

	_toast_label = Ui.label("", 12, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.position = Vector2(0, 337)
	_toast_label.size = Vector2(640, 16)
	add_child(_toast_label)

func _build_card(i: int, offer: Dictionary) -> void:
	var tier: int = offer.tier
	var card := Ui.card_button()
	card.position = Vector2(CARD_X0 + i * (CARD_W + CARD_GAP), CARD_Y)
	card.size = Vector2(CARD_W, CARD_H)
	card.pressed.connect(_on_buy.bind(i))
	card.mouse_entered.connect(_on_hover_offer.bind(i))
	add_child(card)

	var is_weapon: bool = offer.kind == "weapon"
	var def: Dictionary = Defs.WEAPONS[offer.id] if is_weapon else Defs.ITEMS[offer.id]
	var icon_name: String = def.icon
	var display_name: String = Defs.weapon_display_name(offer.id, tier) if is_weapon else def.name
	var tcol: Color = _tier_color(tier)

	# 顶栏：键位 / 档位 / 类别
	var key_l := Ui.label("[%d]" % (i + 1), 12, Art.DIM)
	key_l.position = Vector2(9, 7)
	card.add_child(key_l)
	var tier_l := Ui.label("T%d" % tier, 12, tcol)
	tier_l.position = Vector2(31, 7)
	card.add_child(tier_l)
	var kind_l := Ui.label("武器" if is_weapon else "道具", 12, Art.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	kind_l.position = Vector2(CARD_W - 46.0, 7)
	kind_l.size = Vector2(37, 14)
	card.add_child(kind_l)

	# 图标底座 + 图标
	var well := Ui.well(44.0, 34.0)
	well.position = Vector2((CARD_W - 44.0) * 0.5, 22.0)
	card.add_child(well)
	var ic := Ui.icon(icon_name, 28.0)
	ic.position = Vector2((CARD_W - 28.0) * 0.5, 25.0)
	card.add_child(ic)

	# 名字：大一号 + 档位色
	var name_l := Ui.label(display_name, 16, tcol, HORIZONTAL_ALIGNMENT_CENTER)
	name_l.position = Vector2(4, 61)
	name_l.size = Vector2(CARD_W - 8.0, 20)
	card.add_child(name_l)

	var div := Ui.divider(CARD_W - 22.0)
	div.position = Vector2(11, 82)
	card.add_child(div)

	# 描述：逐行「属性名（暗）+ 数值（亮）」，行数少时在属性区垂直居中
	var rows: Array = Defs.weapon_offer_pairs(offer.id, tier) if is_weapon else Defs.item_stat_pairs(offer.id)
	var f := Art.font()
	var row_y := roundf(STAT_Y + (STAT_AREA - (rows.size() * STAT_STEP - 3.0)) * 0.5)
	for r in rows:
		var lab: String = r[0]
		var val: String = r[1]
		var lw: float = f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var vw: float = f.get_string_size(val, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var x := roundf((CARD_W - (lw + 5.0 + vw)) * 0.5)
		var lab_l := Ui.label(lab, 12, Art.DIM)
		lab_l.position = Vector2(x, row_y)
		card.add_child(lab_l)
		var vcol: Color = Art.BAD if r.size() > 2 and int(r[2]) < 0 else Art.CARD_TEXT
		var val_l := Ui.label(val, 12, vcol)
		val_l.position = Vector2(x + lw + 5.0, row_y)
		card.add_child(val_l)
		row_y += STAT_STEP

	# 底部价格条
	var foot_y := CARD_H - FOOT_H
	var foot := Ui.foot(CARD_W, FOOT_H)
	foot.position = Vector2(0, foot_y)
	card.add_child(foot)

	if offer.sold:
		card.disabled = true
		card.modulate = Color(1, 1, 1, 0.42)
		var sold_l := Ui.label("已 售 出", 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		sold_l.position = Vector2(0, foot_y + 5.0)
		sold_l.size = Vector2(CARD_W, 14)
		card.add_child(sold_l)
		return

	var price_txt := str(offer.price)
	var can_afford: bool = run.materials >= offer.price
	var pw := f.get_string_size(price_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var total_w := 12.0 + 3.0 + pw
	var px := roundf((CARD_W - total_w) * 0.5)
	var coin := Ui.icon("pk_coin", 12.0)
	coin.position = Vector2(px, foot_y + 5.0)
	card.add_child(coin)
	var price_l := Ui.label(price_txt, 12, Art.GOLD if can_afford else Art.BAD)
	price_l.position = Vector2(px + 15.0, foot_y + 5.0)
	card.add_child(price_l)

func _build_inventory() -> void:
	var panel := Ui.panel("ui_panel", 6)
	panel.position = Vector2(40, 210)
	panel.size = Vector2(560, 70)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var t := Ui.label("库存（点一下卖掉）", 12, Art.DIM)
	t.position = Vector2(12, 3)
	panel.add_child(t)

	# 武器（最多 6 把）
	for i in run.weapons.size():
		var w: Dictionary = run.weapons[i]
		var def: Dictionary = Defs.WEAPONS[w.id]
		var b := _slot_button(Vector2(12.0 + i * 29.0, 17.0), Vector2(26, 26))
		var ic := Ui.icon(def.icon, 18.0)
		ic.position = Vector2(4, 4)
		b.add_child(ic)
		var bar := ColorRect.new()
		bar.color = Art.TIER_COLORS[int(w.tier)]
		bar.position = Vector2(4, 22)
		bar.size = Vector2(18, 2)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bar)
		var wname: String = Defs.weapon_display_name(w.id, w.tier)
		var refund := int(Defs.WEAPON_PRICE[int(w.tier)] * 0.6)
		b.mouse_entered.connect(_show_detail.bind("%s（%s T%d）  ·  点击卖出 +%d 钢镚" % [wname, Art.TIER_NAMES[int(w.tier)], int(w.tier), refund]))
		b.pressed.connect(_on_sell_weapon.bind(i))
		panel.add_child(b)

	# 道具
	for idx in run.items.size():
		var it: Dictionary = run.items[idx]
		var def: Dictionary = Defs.ITEMS[it.id]
		var col: int = idx % 12
		var row: int = idx / 12
		if row > 1:
			break
		var b2 := _slot_button(Vector2(224.0 + col * 26.0, 16.0 + row * 24.0), Vector2(22, 22))
		var ic2 := Ui.icon(def.icon, 18.0)
		ic2.position = Vector2(2, 2)
		b2.add_child(ic2)
		var refund2 := int(Defs.ITEM_PRICE[int(def.tier)] * 0.6)
		b2.mouse_entered.connect(_show_detail.bind("%s  ·  点击卖出 +%d 钢镚" % [def.name, refund2]))
		b2.pressed.connect(_on_sell_item.bind(idx))
		panel.add_child(b2)

func _slot_button(pos: Vector2, sz: Vector2) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.position = pos
	b.size = sz
	b.add_theme_stylebox_override("normal", Art.stylebox("ui_slot", 5, 2, 2))
	b.add_theme_stylebox_override("hover", Art.stylebox("ui_card_hi", 5, 2, 2))
	b.add_theme_stylebox_override("pressed", Art.stylebox("ui_card_hi", 5, 2, 2))
	return b

func _show_detail(txt: String) -> void:
	if _detail_label != null and is_instance_valid(_detail_label):
		_detail_label.text = txt
		_detail_label.add_theme_color_override("font_color", Art.CREAM)

func _on_hover_offer(i: int) -> void:
	if i < 0 or i >= run.shop_offers.size():
		return
	var o: Dictionary = run.shop_offers[i]
	if o.kind == "weapon":
		var def: Dictionary = Defs.WEAPONS[o.id]
		_show_detail("%s：%s" % [Defs.weapon_display_name(o.id, o.tier), def.desc])
	else:
		var idef: Dictionary = Defs.ITEMS[o.id]
		_show_detail("%s：%s" % [idef.name, idef.flavor])

func _toast(msg: String, col: Color) -> void:
	if _toast_label == null or not is_instance_valid(_toast_label):
		return
	_toast_label.text = msg
	_toast_label.add_theme_color_override("font_color", col)
	_toast_label.modulate.a = 1.0
	_toast_t = 1.8

func _process(delta: float) -> void:
	if not visible:
		return
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_label != null and is_instance_valid(_toast_label):
			_toast_label.modulate.a = clampf(_toast_t / 0.4, 0.0, 1.0)

func _on_buy(i: int) -> void:
	var old_max: float = run.get_stat("max_hp")
	var res: Dictionary = run.buy_offer(i)
	if res.ok:
		main.apply_run_change(old_max)
		if res.get("merged", false):
			Audio.play("sfx_levelup", 1.0, -4.0)
		else:
			Audio.play("sfx_buy")
		_toast(res.msg, Art.GOLD)
		_rebuild()
		if _toast_label != null:
			_toast_label.text = res.msg
			_toast_label.add_theme_color_override("font_color", Art.GOLD)
		return
	Audio.play("sfx_click", 0.6)
	_toast(res.msg, Art.RED)

func _on_reroll() -> void:
	if run.reroll():
		Audio.play("sfx_reroll")
		_rebuild()
		_toast("换了一批货", Art.DIM)
	else:
		Audio.play("sfx_click", 0.6)
		_toast("钢镚不够刷新了", Art.RED)

func _on_sell_weapon(i: int) -> void:
	if i >= run.weapons.size():
		return
	var w: Dictionary = run.weapons[i]
	var wname: String = Defs.weapon_display_name(w.id, w.tier)
	var old_max: float = run.get_stat("max_hp")
	var refund: int = run.sell_weapon(i)
	if refund < 0:
		Audio.play("sfx_click", 0.6)
		_toast("至少得留一把武器守摊", Art.RED)
		return
	run.materials += refund
	main.apply_run_change(old_max)
	Audio.play("sfx_coin", 0.9)
	_rebuild()
	_toast("卖出 %s  +%d 钢镚" % [wname, refund], Art.GOLD)

func _on_sell_item(i: int) -> void:
	if i >= run.items.size():
		return
	var id: String = run.items[i].id
	var iname: String = Defs.ITEMS[id].name
	var old_max: float = run.get_stat("max_hp")
	var refund: int = run.sell_item(i)
	if refund <= 0:
		return
	run.materials += refund
	main.apply_run_change(old_max)
	Audio.play("sfx_coin", 0.9)
	_rebuild()
	_toast("卖出 %s  +%d 钢镚" % [iname, refund], Art.GOLD)

func _on_next() -> void:
	Audio.play("sfx_ok")
	next_wave_requested.emit()

func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		var kc: int = event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_4:
			_on_buy(kc - KEY_1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_R:
			_on_reroll()
			get_viewport().set_input_as_handled()
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			_on_next()
			get_viewport().set_input_as_handled()
