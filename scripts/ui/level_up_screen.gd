extends Control
# 升级时暂停游戏，三选一（阿团四选一）。

signal chosen(opt: Dictionary)

const Art := preload("res://scripts/core/art.gd")
const Defs := preload("res://scripts/data/defs.gd")
const Ui := preload("res://scripts/ui/ui_kit.gd")

var _options: Array = []
var _cards: Array[Button] = []
var _queue := 1
var _busy := false
var _open_t := 0.0

const CARD_Y := 96.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open(run, queue_left: int) -> void:
	_queue = queue_left
	_busy = false
	_open_t = 0.0
	_clear()
	_options.clear()
	_cards.clear()
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.02, 0.08, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var pool: Array = Defs.LEVELUPS.duplicate()
	var n: int = 3 + int(run.char_def.get("bonus_choices", 0))
	while _options.size() < n and not pool.is_empty():
		var i: int = run.rng.randi() % pool.size()
		_options.append(pool[i])
		pool.remove_at(i)

	var title := Ui.label("升级！", 24, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER, 4)
	title.position = Vector2(0, 22)
	title.size = Vector2(640, 30)
	add_child(title)
	var sub_txt := "Lv.%d  ·  挑一样顺手的" % run.level
	if _queue > 1:
		sub_txt += "（后面还有 %d 次）" % (_queue - 1)
	var sub := Ui.label(sub_txt, 12, Art.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 56)
	sub.size = Vector2(640, 16)
	add_child(sub)

	var cw := 140.0
	var ch := 152.0
	var gap := 10.0
	var total := _options.size() * cw + (_options.size() - 1) * gap
	var x0 := 320.0 - total * 0.5
	for i in _options.size():
		var opt: Dictionary = _options[i]
		var card := Ui.card_button()
		card.position = Vector2(x0 + i * (cw + gap), CARD_Y)
		card.size = Vector2(cw, ch)
		card.pressed.connect(_pick.bind(i))
		add_child(card)
		_cards.append(card)
		var key := Ui.label("[%d]" % (i + 1), 12, Art.DIM)
		key.position = Vector2(9, 6)
		card.add_child(key)
		var well := Ui.well(46.0, 40.0)
		well.position = Vector2((cw - 46.0) * 0.5, 12.0)
		card.add_child(well)
		var icon := Ui.icon(opt.icon, 32.0)
		icon.position = Vector2((cw - 32.0) * 0.5, 16)
		card.add_child(icon)
		var name_l := Ui.label(opt.title, 16, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		name_l.position = Vector2(4, 55)
		name_l.size = Vector2(cw - 8.0, 20)
		card.add_child(name_l)
		var div := Ui.divider(cw - 24.0)
		div.position = Vector2(12, 80)
		card.add_child(div)
		var desc_l := Ui.label(opt.desc, 12, Art.CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		desc_l.position = Vector2(8, 86)
		desc_l.size = Vector2(cw - 16.0, 42)
		card.add_child(desc_l)
		var foot := Ui.foot(cw, 24.0)
		foot.position = Vector2(0, ch - 24.0)
		card.add_child(foot)
		var pick_l := Ui.label("选 它", 12, Art.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		pick_l.position = Vector2(0, ch - 24.0 + 6.0)
		pick_l.size = Vector2(cw, 14)
		card.add_child(pick_l)
	visible = true

func _clear() -> void:
	for c in get_children():
		c.queue_free()

func close() -> void:
	visible = false
	_clear()

func _process(delta: float) -> void:
	if not visible:
		return
	_open_t = minf(_open_t + delta, 1.0)
	for i in _cards.size():
		var c := _cards[i]
		if is_instance_valid(c):
			var k := clampf(_open_t * 4.0 - float(i) * 0.35, 0.0, 1.0)
			c.modulate.a = k
			c.position.y = CARD_Y + (1.0 - k) * 10.0

func _pick(i: int) -> void:
	if _busy or i < 0 or i >= _options.size():
		return
	_busy = true
	Audio.play("sfx_ok")
	chosen.emit(_options[i])

func _input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		var kc: int = event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_4:
			_pick(kc - KEY_1)
			get_viewport().set_input_as_handled()
		elif kc >= KEY_KP_1 and kc <= KEY_KP_4:
			_pick(kc - KEY_KP_1)
			get_viewport().set_input_as_handled()
