extends RefCounted
# pixelfx 图集动画播放器（特效来自 patch-gg/pixelfx，MIT；导出见 tools/pixelfx_export.mjs）。
# 每个特效 = assets/pixelfx/<name>.json + <name>.png（等大小帧的网格图集），
# 第一次用到时才加载，用 AnimatedSprite2D 播一遍就自动释放。

const DIR := "res://assets/pixelfx/"

static var _cache := {}
static var _live := {}

static func _info(name: String) -> Dictionary:
	if _cache.has(name):
		return _cache[name]
	var info := {}
	var json_path := DIR + name + ".json"
	var png_path := DIR + name + ".png"
	if not FileAccess.file_exists(json_path) or not ResourceLoader.exists(png_path):
		_cache[name] = info
		return info
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		_cache[name] = info
		return info
	var cfg: Dictionary = parsed
	var tex: Texture2D = load(png_path)
	var fw: int = int(cfg.w)
	var fh: int = int(cfg.h)
	var cols: int = maxi(int(cfg.cols), 1)
	var count: int = int(cfg.count)
	var fps: float = maxf(float(cfg.fps), 1.0)
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", fps)
	sf.set_animation_loop("default", false)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2((i % cols) * fw, (i / cols) * fh, fw, fh)
		at.filter_clip = true
		sf.add_frame("default", at)
	var pv: Array = cfg.get("pivot", [fw / 2, fh / 2])
	info = {
		"frames": sf,
		"pivot": Vector2(float(pv[0]), float(pv[1])),
		"duration": float(count) / fps,
		"size": Vector2(fw, fh),
	}
	_cache[name] = info
	return info

# opts:
#   scale: 缩放（默认 1.0）  speed: 播放倍速（默认 1.0）
#   rot: 旋转弧度（朝右的原画直接转；朝左时配合 flip 上下翻）
#   flip: 是否上下翻转（用于朝左的定向特效）
#   z: 相对 FxLayer 的 z_index（默认 4）
#   fade: 结尾淡出时长（秒，默认 0.1）
#   max: 同时存在的上限（默认 14）
#   modulate: 颜色
static func spawn(parent: Node, name: String, pos: Vector2, opts := {}) -> AnimatedSprite2D:
	var info := _info(name)
	if info.is_empty():
		return null
	var cap: int = int(opts.get("max", 14))
	if int(_live.get(name, 0)) >= cap:
		return null
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = info.frames
	spr.animation = "default"
	spr.centered = false
	spr.offset = -info.pivot
	spr.position = pos.round()
	spr.z_index = int(opts.get("z", 4))
	spr.scale = Vector2.ONE * float(opts.get("scale", 1.0))
	if opts.has("rot"):
		spr.rotation = float(opts.rot)
	spr.flip_v = bool(opts.get("flip", false))
	spr.speed_scale = float(opts.get("speed", 1.0))
	if opts.has("modulate"):
		spr.modulate = opts.modulate
	parent.add_child(spr)
	_live[name] = int(_live.get(name, 0)) + 1
	spr.tree_exited.connect(func(): _live[name] = maxi(int(_live.get(name, 0)) - 1, 0))
	spr.play("default")
	var total: float = float(info.duration) / spr.speed_scale
	var tail: float = minf(float(opts.get("fade", 0.1)), total * 0.4)
	if tail > 0.0:
		var tw := spr.create_tween()
		tw.tween_interval(maxf(total - tail, 0.0))
		tw.tween_property(spr, "modulate:a", 0.0, tail)
	spr.animation_finished.connect(spr.queue_free)
	return spr

static func total_duration(name: String) -> float:
	var info := _info(name)
	if info.is_empty():
		return 0.0
	return float(info.duration)
