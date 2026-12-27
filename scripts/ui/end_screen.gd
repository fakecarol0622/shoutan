extends Control
# 结算画面：通关 / 失败共用一个面板。

signal retry_pressed
signal title_pressed

const Art := preload("res://scripts/core/art.gd")
const Ui := preload("res://scripts/ui/ui_kit.gd")

var _focus_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open(kind: String, run, new_record: bool) -> void:
	_clear()
	var win: bool = kind == "win"
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.08, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var pw := 372.0
	var ph := 250.0
	var panel := Ui.panel("ui_board" if win else "ui_panel", 6)
	panel.position = Vector2(320.0 - pw * 0.5, 54.0)
	panel.size = Vector2(pw, ph)
	add_child(panel)

	var title_txt := "收 摊 大 吉 ！" if win else "摊 子 被 砸 了 …"
	var title_col: Color = Art.GOLD if win else Art.RED
	var title := Ui.label(title_txt, 24, title_col, HORIZONTAL_ALIGNMENT_CENTER, 4)
	title.position = Vector2(0, 14)
	title.size = Vector2(pw, 30)
	panel.add_child(title)
	var sub_txt := "夜猫王被打回了老家，天也快亮了。" if win else "第 %d 波没撑住，明晚再支摊。" % run.wave
	var sub := Ui.label(sub_txt, 12, Art.CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 50)
	sub.size = Vector2(pw, 16)
	panel.add_child(sub)

	var lines := [
		["到达波次", "第 %d 波" % run.wave],
		["击倒敌人", str(run.kills)],
		["攒下钢镚", str(run.total_earned)],
		["最终等级", "Lv.%d" % run.level],
		["摊主", "%s · %s" % [run.char_def.name, run.char_def.title]],
	]
	for i in lines.size():
		var lx := 48.0
		var ly := 82.0 + i * 20.0
		var k := Ui.label(lines[i][0], 12, Art.DIM)
		k.position = Vector2(lx, ly)
		panel.add_child(k)
		var v := Ui.label(lines[i][1], 12, Art.CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
		v.position = Vector2(pw - 48.0 - 150.0, ly)
		v.size = Vector2(150, 16)
		panel.add_child(v)

	if new_record:
		var nr := Ui.label("★ 新纪录！", 12, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		nr.position = Vector2(0, 186)
		nr.size = Vector2(pw, 16)
		panel.add_child(nr)

	var b1 := Ui.button("再摆一摊", Vector2(140, 28))
	b1.position = Vector2(36, 208)
	b1.pressed.connect(func(): retry_pressed.emit())
	panel.add_child(b1)
	var b2 := Ui.button("回标题", Vector2(140, 28))
	b2.position = Vector2(pw - 176.0, 208)
	b2.pressed.connect(func(): title_pressed.emit())
	panel.add_child(b2)
	_focus_btn = b1
	visible = true
	b1.grab_focus.call_deferred()

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func close() -> void:
	visible = false
	_clear()
