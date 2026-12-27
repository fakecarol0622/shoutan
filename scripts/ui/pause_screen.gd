extends Control
# 暂停菜单。

signal resume_pressed
signal restart_pressed
signal quit_pressed

const Art := preload("res://scripts/core/art.gd")
const Ui := preload("res://scripts/ui/ui_kit.gd")

var _focus_btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open() -> void:
	_clear()
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.08, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var panel := Ui.panel("ui_panel", 6)
	panel.position = Vector2(196, 70)
	panel.size = Vector2(248, 220)
	add_child(panel)
	var title := Ui.label("歇 口 气", 24, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 4)
	title.position = Vector2(0, 14)
	title.size = Vector2(248, 30)
	panel.add_child(title)
	var tip := Ui.label("WASD / 方向键 移动\n武器会自动打最近的敌人\n合成同名武器能升到 4 级", 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	tip.position = Vector2(10, 52)
	tip.size = Vector2(228, 52)
	panel.add_child(tip)
	var b1 := Ui.button("继续摆摊", Vector2(150, 28))
	b1.position = Vector2(49, 112)
	b1.pressed.connect(func(): resume_pressed.emit())
	panel.add_child(b1)
	var b2 := Ui.button("重新开始", Vector2(150, 28))
	b2.position = Vector2(49, 146)
	b2.pressed.connect(func(): restart_pressed.emit())
	panel.add_child(b2)
	var b3 := Ui.button("回标题", Vector2(150, 28))
	b3.position = Vector2(49, 180)
	b3.pressed.connect(func(): quit_pressed.emit())
	panel.add_child(b3)
	_focus_btn = b1
	visible = true
	b1.grab_focus.call_deferred()

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func close() -> void:
	visible = false
	_clear()
