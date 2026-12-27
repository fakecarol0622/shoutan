extends Camera2D
# 只负责震屏的相机：抖动只改 offset，不动任何实体的位置。

const DECAY := 1.7
const MAX_OFFSET := Vector2(7.0, 5.0)

var trauma := 0.0
var _t := 0.0

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	if trauma <= 0.0:
		if offset != Vector2.ZERO:
			offset = Vector2.ZERO
		return
	trauma = maxf(trauma - DECAY * delta, 0.0)
	var s := trauma * trauma
	_t += delta * 42.0
	offset = Vector2(MAX_OFFSET.x * s * sin(_t * 1.7), MAX_OFFSET.y * s * sin(_t * 2.3)).round()
