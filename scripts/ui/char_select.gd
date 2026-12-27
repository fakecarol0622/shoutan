extends Control
# 选摊主：四张卡片，点一下直接开局。

signal chosen(char_id: String)
signal back_pressed

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")
const Ui := preload("res://scripts/ui/ui_kit.gd")

const CARD_W := 140.0
const CARD_H := 216.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open() -> void:
	_clear()
	var bg := ColorRect.new()
	bg.color = Color("1a1327")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := Ui.label("挑 个 摊 主", 24, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 4)
	title.position = Vector2(0, 12)
	title.size = Vector2(640, 30)
	add_child(title)
	var sub := Ui.label("点一张卡片直接出摊   ·   数字键 1-4 也可以   ·   Esc 返回", 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 44)
	sub.size = Vector2(640, 16)
	add_child(sub)
	var gap := 10.0
	var n: int = Defs.CHARACTERS.size()
	var x0 := 320.0 - (n * CARD_W + (n - 1) * gap) * 0.5
	for i in n:
		var c: Dictionary = Defs.CHARACTERS[i]
		var card := Ui.card_button()
		card.position = Vector2(x0 + i * (CARD_W + gap), 68)
		card.size = Vector2(CARD_W, CARD_H)
		card.pressed.connect(_pick.bind(c.id))
		add_child(card)
		var key := Ui.label("[%d]" % (i + 1), 12, Art.DIM)
		key.position = Vector2(9, 6)
		card.add_child(key)
		var spr := Ui.icon(c.sprite + "_a", 66.0)
		spr.position = Vector2((CARD_W - 66.0) * 0.5, 10)
		card.add_child(spr)
		var nm := Ui.label(c.name, 16, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		nm.position = Vector2(4, 80)
		nm.size = Vector2(CARD_W - 8.0, 20)
		card.add_child(nm)
		var tt := Ui.label(c.title, 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		tt.position = Vector2(0, 103)
		tt.size = Vector2(CARD_W, 14)
		card.add_child(tt)
		var qk := Ui.label("「%s」" % c.quirk, 12, Art.PINK, HORIZONTAL_ALIGNMENT_CENTER)
		qk.position = Vector2(0, 123)
		qk.size = Vector2(CARD_W, 14)
		card.add_child(qk)
		var qd := Ui.label(c.quirk_desc, 12, Art.CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		qd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		qd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		qd.position = Vector2(10, 141)
		qd.size = Vector2(CARD_W - 20.0, 30)
		card.add_child(qd)
		var foot := Ui.foot(CARD_W, 32.0)
		foot.position = Vector2(0, CARD_H - 32.0)
		card.add_child(foot)
		var wdef: Dictionary = Defs.WEAPONS[c.weapon]
		var wtxt: String = "起步：" + str(wdef.name[0])
		var ww: float = Art.font().get_string_size(wtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var wx := roundf((CARD_W - (18.0 + 4.0 + ww)) * 0.5)
		var wi := Ui.icon(wdef.icon, 18.0)
		wi.position = Vector2(wx, CARD_H - 32.0 + 7.0)
		card.add_child(wi)
		var wn := Ui.label(wtxt, 12, Art.CREAM)
		wn.position = Vector2(wx + 22.0, CARD_H - 32.0 + 10.0)
		card.add_child(wn)
	var foot := Ui.label("同一把武器在商店里买两次，会自动合成升一级（最高 4 级）", 12, Color("6f6790"), HORIZONTAL_ALIGNMENT_CENTER)
	foot.position = Vector2(0, 304)
	foot.size = Vector2(640, 16)
	add_child(foot)
	visible = true

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func close() -> void:
	visible = false
	_clear()

func _pick(id: String) -> void:
	if not visible:
		return
	Audio.play("sfx_ok")
	chosen.emit(id)

func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		var kc: int = event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_4:
			var idx := kc - KEY_1
			if idx < Defs.CHARACTERS.size():
				_pick(Defs.CHARACTERS[idx].id)
			get_viewport().set_input_as_handled()
		elif kc == KEY_ESCAPE:
			back_pressed.emit()
			get_viewport().set_input_as_handled()
