extends Node2D
# 场地背景：夜市的石板地、灯笼串、摊位、箱子、路锥。全部在 _draw 里一次性画好。

const Art := preload("res://scripts/core/art.gd")

const PUDDLES := [Vector2i(11, 13), Vector2i(26, 6), Vector2i(33, 17), Vector2i(5, 19), Vector2i(19, 20), Vector2i(30, 9)]
const CRATES := [Vector2(620, 148), Vector2(4, 238), Vector2(612, 300)]
const CONES := [Vector2(80, 336), Vector2(604, 60), Vector2(300, 342), Vector2(120, 56)]
const LANTERNS := [92, 168, 244, 320, 396, 472, 548]

var _floor: Array = []

func _ready() -> void:
	z_index = -10
	for i in 3:
		_floor.append(Art.tex("tile_floor_%d" % i))
	queue_redraw()

func _draw() -> void:
	for ty in 23:
		for tx in 40:
			var v := (tx * 7 + ty * 13 + (tx * ty) % 3) % 3
			draw_texture(_floor[v], Vector2(tx * 16, ty * 16))
	var puddle := Art.tex("tile_puddle")
	for p in PUDDLES:
		draw_texture(puddle, Vector2(p.x * 16, p.y * 16))
	# 灯笼串
	draw_line(Vector2(0, 31), Vector2(640, 31), Art.INK, 1.0)
	var lantern := Art.tex("deco_lantern")
	for lx in LANTERNS:
		draw_texture(lantern, Vector2(lx - 6, 24))
	# 摊位（稍压暗，别抢戏）
	draw_texture_rect(Art.tex("deco_stall"), Rect2(6, 28, 40, 32), false, Color(1, 1, 1, 0.82))
	var crate := Art.tex("deco_crate")
	for c in CRATES:
		draw_rect(Rect2(c.x + 2.0, c.y + 11.0, 12.0, 3.0), Color(0, 0, 0, 0.3))
		draw_texture(crate, c)
	var cone := Art.tex("deco_cone")
	for c in CONES:
		draw_rect(Rect2(c.x + 2.0, c.y + 10.0, 6.0, 2.0), Color(0, 0, 0, 0.3))
		draw_texture(cone, c)
