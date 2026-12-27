extends SceneTree
# 像素美术生成器：所有 sprite 都由这里的字符画 + 程序化绘制产出到 res://assets/gen/。
# 运行： godot --headless --path . --script res://tools/art_gen.gd
# 预览拼图会写到 res://tools/out/ （不参与游戏运行）。

const P := preload("res://tools/pixel_lib.gd")
const OUT := "res://assets/gen/"
const PREV := "res://tools/out/"

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREV))
	build_players()
	build_enemies()
	build_bosses()
	build_pickups_fx()
	build_weapons()
	build_items()
	build_stat_icons()
	build_ui()
	build_tiles()
	build_decor()
	print("[art_gen] all sprites written to ", ProjectSettings.globalize_path(OUT))
	quit()

# 保存单帧，并把（可放大后的）图收集进 preview 数组
func emit(name: String, im: Image, preview = null, outlined_im := true) -> Image:
	var final := P.outlined(im) if outlined_im else im
	P.save(final, OUT + name + ".png")
	if preview != null:
		preview.append(final)
	return final

# ────────────────────────────── 角色 ──────────────────────────────

const TUAN := [
	"....................",
	".........rr.........",
	"........rrxr........",
	"......rrrrrrrr......",
	".....rrxxrrrrrR.....",
	"....rrxrrrrrrrRR....",
	"....wwwwwwwwwwww....",
	"...wffwwwwwwwwwww...",
	"..wwfwwwwwwwwwwwww..",
	"..wwwfewwwwwwfewww..",
	"..wwweewwwwwweewwW..",
	"..wppwwwwwwwwwwppW..",
	"..wwwwwwwPPwwwwwwW..",
	"..wwwwwwwwwwwwwwWW..",
	"...wwwwwwwwwwwWWW...",
	"....wwwwwwwwWWWW....",
	".....wwwwwwSSSS.....",
	".....rrr....rrr.....",
	".....RRR....RRR.....",
	"....................",
]

const ZAO := [
	"....................",
	".........yy.........",
	"........yyyy........",
	".......rryyrr.......",
	".......royyor.......",
	"......rroooorr......",
	"....GGGGGGGGGGGG....",
	"..GGGGGGGGGGGGGGGG..",
	"ddgGgggggggggggggddd",
	"ddgGggyyggggyygddddd",
	"..ggggoyggggoygddd..",
	"..gggggggooggggddd..",
	"..ggggggggggggdddd..",
	"..ggggggggggggdddd..",
	"...ggggggggggdddd...",
	"....ggggggggdddd....",
	".....ggggggdddd.....",
	"......dddddddd......",
	"....................",
	"....................",
]

const LA := [
	"....................",
	"..........n.........",
	".........nmn........",
	"........nNNn........",
	"......rnnNNnnr......",
	".....rrnnNNnnrr.....",
	".....rxxrrrrrRR.....",
	"....rfxrrrrrrRR.....",
	"....reerrrrreeR.....",
	"....rferrrrrfeR.....",
	"....reerrrrreeR.....",
	"....pprrrrrrpR......",
	"....rrrreerrR.......",
	"....rrrrrrRR........",
	".....rrrrrRR........",
	".....rrrrRR.........",
	"......rrRR..........",
	"......RR............",
	"....................",
	"....................",
]

const JUAN := [
	"....................",
	"....WWWWWWWWWWWW....",
	"....WnyybbbyynnW....",
	"....WWWWWWWWWWWW....",
	"....wwwwwwwwwwww....",
	"....wwwwwwwwwwWW....",
	"....wwwwwwwwwwWW....",
	"....wwfewwwwfeWW....",
	"....wweewwwweeWW....",
	"....ppwwwwwwwppW....",
	"....wwwwwPPwwwWW....",
	"....wwwwwwwwwwWW....",
	"....wwwwwwwwwwWW....",
	"....wwwwwwwwwwWW....",
	"...SWWWWWWWWWWWSS...",
	"...SWWWWWWWWWWWSS...",
	"...SWWWWWWWWWWWSS...",
	"....SSSSSSSSSSSS....",
	"....................",
	"....................",
]

func build_players() -> void:
	var prev: Array = []
	for pair in [[TUAN, "p_tuan"], [ZAO, "p_zao"], [LA, "p_la"], [JUAN, "p_juan"]]:
		var a := P.art(pair[0])
		var b := P.bob(a, 1, 0)
		emit(pair[1] + "_a", a, prev)
		emit(pair[1] + "_b", b, prev)
	P.contact(prev, PREV + "prev_players.png", 8, 8)

# ────────────────────────────── 小怪 ──────────────────────────────

const RAT := [
	".gg...gg....",
	"gggggggggg..",
	"ggggggggggg.",
	"ggeegggggggp",
	"gggggggggggp",
	"pgggggggggg.",
	".ggggggggg..",
	"..gg...gg...",
]

const PIGEON := [
	"........gggg..",
	".......gggggg.",
	".......ggeegg.",
	"......ggcggooo",
	".....gggcgggg.",
	"....gggggggg..",
	"...dgggggggg..",
	"..ddgggGGggg..",
	".dddggGGGggg..",
	".ddggggggggg..",
	"..dgggggggg...",
	"...o...o......",
	"...o...o......",
	"..............",
]

const CAT := [
	".dd..........dd.",
	".dPd........dPd.",
	".dddddddddddddd.",
	"..dddddddddddd..",
	"..ddyyddddyydd..",
	"..ddyeddddeydd..",
	"..dddddddddddd..",
	"..ddddpddpdddd..",
	"...dddddddddd...",
	"..dddddddddddd..",
	"..dddddddddddddd",
	"..dddddddddddd.d",
	"..dddddddddddd.d",
	"..dd.d......d.dd",
]

const ROACH := [
	"b............b",
	".b..bbbbbb..b.",
	"..bbbbbbbbbb..",
	".bbbBbbbbBbbb.",
	".brbbbbbbbbrb.",
	"..bbbbbbbbbb..",
	"..bBbbbbbbBb..",
	".b..b....b..b.",
	"b....b..b....b",
	"..............",
]

const MOSQUITO := [
	"..G....G..",
	".GGG..GGG.",
	"..GGdddGG.",
	"....dddd..",
	"...ddddde.",
	"....dddd..",
	".....ddn..",
	"......n...",
	"..........",
	"..........",
]

const EGG := [
	"..G......G..",
	"...G....G...",
	"....GGGG....",
	"...GGGGGG...",
	"..GGGGGGGG..",
	".GGGgGGgGGG.",
	".GGgGGGGgGG.",
	".GeegGGGeeg.",
	".GGGGgggGGG.",
	"..GGGGGGGG..",
	"...gggggg...",
	"............",
]

const DOG := [
	"...........bbb........",
	"..........bbbbb..bbbbb",
	"...bb.....bbbbbbbbbbbb",
	"..bbbb...bbbbbbbbbbbe.",
	"..bbbbbbbbbbbbbbbbbbb.",
	"..bbbbbbbbbbbbbbbbbbbe",
	".bbbbbbbbbbbbbbbbbbbpp",
	".bBbbbbbbbbbbbbbbbpp..",
	".bbbbbbbbbbbbbbbbb....",
	"..bbbbbbbbbbbbbbbb....",
	"..bBbbbBbbbbbbbbbb....",
	"..bbbbbbbbbbbbbbbbb...",
	"...bb...bb...bb...bb..",
	"...bb...bb...bb...bb..",
	"...bb...bb...bb...bb..",
	"...BB...BB...BB...BB..",
]

const BRAT := [
	"....nnnnnn....",
	"...nnnnnnnn...",
	"...nnnnnnnnnn.",
	"...WWeeWWee...",
	"...WWWWWWWW...",
	"...WWWKKWWW...",
	"....WWWWWW....",
	"...oooooooo.Y.",
	"..oWooooooWYY.",
	"..oWooooooWY..",
	"...oooooooo...",
	"...uuu..uuu...",
	"...uuu..uuu...",
	"...uuu..uuu...",
	"...bb....bb...",
	"...bb....bb...",
]

const THIEF := [
	"....dddddd....",
	"...dddddddd...",
	"...WWWWWWWW...",
	"...eeeeeeee...",
	"...eWeWWeWe...",
	"...WWWWWWWW...",
	"....WWWWWW....",
	"..wwDDDDDDww..",
	"..DwDwDDwDwD..",
	"..wDwDDwDwDw..",
	"..DwDwDDwDwD..",
	"...DDDDDDDD...",
	"...DD....DD...",
	"...DD....DD...",
	"...ee....ee...",
	"..............",
]

func build_enemies() -> void:
	var prev: Array = []
	var defs := [
		[RAT, "e_rat"], [PIGEON, "e_pigeon"], [CAT, "e_cat"], [ROACH, "e_roach"],
		[MOSQUITO, "e_mosquito"], [EGG, "e_egg"], [DOG, "e_dog"], [BRAT, "e_brat"], [THIEF, "e_thief"],
	]
	for d in defs:
		var a := P.art(d[0])
		emit(d[1] + "_a", a, prev)
		emit(d[1] + "_b", P.bob(a, 1, 0), prev)
	P.contact(prev, PREV + "prev_enemies.png", 6, 6)

# ────────────────────────────── 拾取物 / 弹道 / 特效 ──────────────────────────────

const XP_LANTERN := [
	"..yY..",
	".rRRr.",
	"rRrrRr",
	"rryyrR",
	"rRrrRr",
	".rRRr.",
	"..Yy..",
	"...y..",
]

const COIN := [
	"..yyyy..",
	".yyyyyy.",
	"yyyYYyyy",
	"yyYeeYyy",
	"yyYeeYyy",
	"yyyYYyyy",
	".yyyyyy.",
	"..yyyy..",
]

const SOUP := [
	"..w..w..w...",
	".WWWWWWWWWW.",
	".WrrrrrrrrW.",
	".WrrwrrwrrW.",
	"..WrrrrrrW..",
	".WWWWWWWWWW.",
	"..SSSSSSSS..",
	"...SSSSSS...",
]

const PELLET := [
	"oyy.",
	"oyyo",
	"oyyo",
	".oo.",
]

const SKEWER := [
	"....bbbb....",
	"...boyyo....",
	"..bbbbbb....",
	"..YY........",
	".YY.........",
	"..bbbb......",
	".boyyo......",
	"..bbbb......",
	"...YY.......",
	"...YY.......",
]

const STOOL := [
	"..rrrrrrrr..",
	".rrrrrrrrrr.",
	".rRrrrrrrRr.",
	"rRrrrrrrrrRr",
	".r.r....r.r.",
	".r.r....r.r.",
	".r.r....r.r.",
	".rrr....rrr.",
]

const FIRECRACKER := [
	"...y....",
	"..yy....",
	"..rrrr..",
	".rrrrrr.",
	".ryyyyr.",
	".rrrrrr.",
	".rRrrRr.",
	"..rrrr..",
]

const BOBA := [
	".wwww.",
	"wWWWWw",
	"wWBBWw",
	"wBBBBw",
	".wwww.",
	"......",
]

const DROP := [
	".cc.",
	"cccc",
	"CccC",
	".CC.",
]

const BLADE := [
	"...gg...",
	"..gGGg..",
	".gGGGGg.",
	"gGGggGGg",
	"gGg..gGg",
	".g....g.",
	"..g..g..",
	"...gg...",
]

const SLASH := [
	"........ffff............",
	"......ffffffff..........",
	"....ffff....ffff........",
	"...fff........fff.......",
	"..fff..........fff......",
	".fff............fff.....",
	".ff..............ff.....",
	"ff................ff....",
	"ff......................",
	".ff.....................",
	"..fff...................",
	"...ffff.................",
	"......fffff.............",
	"..........fffffff.......",
	"...............fffff....",
	"..................fff...",
]

const SPARK := [
	"...y...",
	".y.y.y.",
	"..yYy..",
	"yyYYYyy",
	"..yYy..",
	".y.y.y.",
	"...y...",
]

const BOOM := [
	"....yy..yy....",
	"..yyYYyyYYyy..",
	".yYYoooooYYy..",
	".yYoorrrrooYy.",
	"yYoorryyrrooYy",
	"yYorrywwyrroYy",
	"yYorrywwyrroYy",
	"yYoorryyrrooYy",
	".yYoorrrrooYy.",
	".yYYoooooYYy..",
	"..yyYYyyYYyy..",
	"....yy..yy....",
]

const POOF := [
	"..GG..GG..",
	".GGGGGGGG.",
	"GGGgGGgGGG",
	"GGgggggggG",
	"GGgggggggG",
	".GGggggGG.",
	"..GG..GG..",
]

const CROWN := [
	"y..y..y..y",
	"yy.yy.y.yy",
	"yyyyyyyyyy",
	"yYyyyyyyYy",
	"yyyyyyyyyy",
]

func build_pickups_fx() -> void:
	var prev: Array = []
	emit("pk_xp", P.art(XP_LANTERN), prev)
	emit("pk_coin", P.art(COIN), prev)
	emit("pk_soup", P.art(SOUP), prev)
	emit("pr_pellet", P.art(PELLET), prev)
	emit("pr_skewer", P.art(SKEWER), prev)
	emit("pr_stool", P.art(STOOL), prev)
	emit("pr_firecracker", P.art(FIRECRACKER), prev)
	emit("pr_boba", P.art(BOBA), prev)
	emit("pr_drop", P.art(DROP), prev)
	emit("pr_blade", P.art(BLADE), prev)
	emit("fx_slash", P.art(SLASH), prev, false)
	emit("fx_spark", P.art(SPARK), prev, false)
	emit("fx_boom", P.art(BOOM), prev, false)
	emit("fx_poof", P.art(POOF), prev, false)
	emit("e_crown", P.art(CROWN), prev)
	P.contact(prev, PREV + "prev_fx.png", 6, 6)

# === SECTIONS ===

# ────────────────────────────── Boss（程序化画的大猫） ──────────────────────────────

func mask_over(dst: Image, layer: Image, mask: Image) -> void:
	for y in dst.get_height():
		for x in dst.get_width():
			var c := layer.get_pixel(x, y)
			if c.a > 0.0 and mask.get_pixel(x, y).a > 0.0:
				dst.set_pixel(x, y, c)

func tri(layer: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var min_x := int(floor(minf(a.x, minf(b.x, c.x))))
	var max_x := int(ceil(maxf(a.x, maxf(b.x, c.x))))
	var min_y := int(floor(minf(a.y, minf(b.y, c.y))))
	var max_y := int(ceil(maxf(a.y, maxf(b.y, c.y))))
	var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
	if absf(d) < 0.0001:
		return
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var p := Vector2(x + 0.5, y + 0.5)
			var w1 := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / d
			var w2 := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / d
			var w3 := 1.0 - w1 - w2
			if w1 >= 0.0 and w2 >= 0.0 and w3 >= 0.0:
				P.px(layer, x, y, col)

func make_cat_boss(c: Dictionary) -> Image:
	var W := 56
	var H := 46
	var im := P.img(W, H)
	var ink: Color = c.ink

	# 尾巴甩在右边，带环纹
	var tail_pts := [Vector2(45, 39), Vector2(48, 35), Vector2(50, 30), Vector2(48, 25), Vector2(44, 22), Vector2(39, 23)]
	for i in tail_pts.size():
		P.disc(im, tail_pts[i].x, tail_pts[i].y, 4.2, c["body"] if i % 2 == 0 else c["dark"])
	P.disc(im, 39, 23.5, 3.4, c["body"])

	# 身体
	var body := P.img(W, H)
	P.ellipse(body, 28, 32, 21, 13.5, c["body"])
	var hi := P.img(W, H)
	P.ellipse(hi, 24, 27, 13, 8, c["hi"])
	mask_over(body, hi, body)
	var stripes := P.img(W, H)
	P.rect(stripes, 8, 26, 3, 8, c["dark"])
	P.rect(stripes, 12, 22, 3, 7, c["dark"])
	P.rect(stripes, 45, 26, 3, 8, c["dark"])
	P.rect(stripes, 41, 22, 3, 7, c["dark"])
	mask_over(body, stripes, body)
	var belly := P.img(W, H)
	P.ellipse(belly, 28, 36, 11, 9, c["belly"])
	var bshade := P.img(W, H)
	P.ellipse(bshade, 28, 42, 10, 4, c["belly_sh"])
	mask_over(belly, bshade, belly)
	mask_over(body, belly, body)
	for px in [19, 37]:
		P.ellipse(body, px, 43, 6, 3.4, c["belly"])
		P.px(body, px - 2, 44, c["belly_sh"])
		P.px(body, px + 2, 44, c["belly_sh"])
	mask_over(im, body, body)

	# 脑袋 + 耳朵
	var head := P.img(W, H)
	tri(head, Vector2(13, 13), Vector2(15, 2), Vector2(25, 9), c["body"])
	tri(head, Vector2(43, 13), Vector2(41, 2), Vector2(31, 9), c["body"])
	P.ellipse(head, 28, 17, 14, 11.5, c["body"])
	var ear_in := P.img(W, H)
	tri(ear_in, Vector2(16, 11), Vector2(17, 5), Vector2(22, 9), c["ear_in"])
	tri(ear_in, Vector2(40, 11), Vector2(39, 5), Vector2(34, 9), c["ear_in"])
	mask_over(head, ear_in, head)
	var hhi := P.img(W, H)
	P.ellipse(hhi, 24, 12, 9, 5, c["hi"])
	mask_over(head, hhi, head)
	var hstr := P.img(W, H)
	P.rect(hstr, 24, 5, 2, 6, c["dark"])
	P.rect(hstr, 27, 4, 2, 7, c["dark"])
	P.rect(hstr, 30, 5, 2, 6, c["dark"])
	P.rect(hstr, 14, 16, 5, 2, c["dark"])
	P.rect(hstr, 37, 16, 5, 2, c["dark"])
	P.rect(hstr, 15, 20, 4, 2, c["dark"])
	P.rect(hstr, 37, 20, 4, 2, c["dark"])
	mask_over(head, hstr, head)
	var muzzle := P.img(W, H)
	P.ellipse(muzzle, 28, 23, 7, 5, c["belly"])
	mask_over(head, muzzle, head)
	mask_over(im, head, head)

	# 眼睛
	for ex in [21, 35]:
		P.ellipse(im, ex, 16.5, 3.6, 4.2, c["eye"])
		P.ellipse(im, ex, 17.0, 1.3, 3.4, c["pupil"])
		P.px(im, ex - 2, 14, Color("ffffff"))
		P.px(im, ex - 1, 13, Color("ffffff"))
	# 鼻子和嘴
	P.rect(im, 27, 20, 2, 1, c["nose"])
	P.rect(im, 26, 21, 4, 1, c["nose"])
	P.px(im, 28, 22, ink)
	P.px(im, 27, 23, ink)
	P.px(im, 29, 23, ink)
	P.px(im, 26, 22, ink)
	P.px(im, 30, 22, ink)
	# 胡须（画在脸内，免得飘在外面）
	for i in 3:
		var wy := 21 + i * 2
		P.hline(im, 15, wy, 6, c["whisker"])
		P.hline(im, 35, wy, 6, c["whisker"])

	if c.has("crown"):
		var cr: Color = c["crown"]
		P.rect(im, 22, 8, 12, 4, cr)
		P.rect(im, 22, 5, 3, 3, cr)
		P.rect(im, 26, 4, 4, 4, cr)
		P.rect(im, 31, 5, 3, 3, cr)
		P.hline(im, 22, 11, 12, c["crown_d"])
		P.px(im, 24, 9, c["gem"])
		P.px(im, 28, 9, c["gem"])
		P.px(im, 31, 9, c["gem"])
	return im

const E_PELLET := [
	"..oo..",
	".oyyo.",
	"oyyyyo",
	"oyyyyo",
	".oyyo.",
	"..oo..",
]

func build_bosses() -> void:
	var prev: Array = []
	var big_orange := {
		"body": Color("f08a2e"), "hi": Color("ffb24d"), "dark": Color("c25e1c"),
		"belly": Color("ffe9c8"), "belly_sh": Color("e6c39c"),
		"eye": Color("ffe27a"), "pupil": Color("1e1726"), "ear_in": Color("ff8fa3"),
		"nose": Color("e8483f"), "ink": Color("1e1726"), "whisker": Color("fff6e8"),
	}
	var king := {
		"body": Color("3b2d6e"), "hi": Color("5a48a8"), "dark": Color("241a4a"),
		"belly": Color("d9c9f0"), "belly_sh": Color("a892d0"),
		"eye": Color("ff5fc8"), "pupil": Color("140f1c"), "ear_in": Color("b04fc8"),
		"nose": Color("ff5fc8"), "ink": Color("140f1c"), "whisker": Color("c4bed8"),
		"crown": Color("ffd866"), "crown_d": Color("c98a2e"), "gem": Color("ff5fc8"),
	}
	var a := make_cat_boss(big_orange)
	emit("e_boss_cat_a", a, prev)
	emit("e_boss_cat_b", P.bob(a, 1, 0), prev)
	var k := make_cat_boss(king)
	emit("e_boss_king_a", k, prev)
	emit("e_boss_king_b", P.bob(k, 1, 0), prev)
	emit("e_pellet", P.art(E_PELLET), prev)
	P.contact(prev, PREV + "prev_boss.png", 4, 4)

# ────────────────────────────── 武器图标 ──────────────────────────────

const W_SKEWER := [
	"...........bb.",
	"..........boyb",
	"..........bbbb",
	".........yb...",
	"........y.....",
	".......bb.....",
	"......boyb....",
	"......bbbb....",
	".....y........",
	"....y.........",
	"...nb.........",
	"..nnnb........",
	".nn...........",
]

const W_PAN := [
	"....ddddd.....",
	"..ddgggggdd...",
	".dggwwwwwggd..",
	".dgwwyywwwgd..",
	".dgwwyywwwgddd",
	".dgwwwwwwwgddd",
	".dgggggggggd..",
	"..ddgggggdd...",
	"....ddddd.....",
]

const W_SLINGSHOT := [
	"..r...y...r...",
	"..b.......b...",
	"..bb.....bb...",
	"...bb...bb....",
	"....bb.bb.....",
	".....bbb......",
	"......b.......",
	"......b.......",
	"......b.......",
	"......b.......",
	".....bbb......",
]

const W_FIRECRACKER := [
	".....y....y...",
	"...rrrrrrrrr..",
	"...ryyrryrrr..",
	"...rrrrrrrrr..",
	"...rrrrrrrrr..",
	"...ryyrryrrr..",
	"...rrrrrrrrr..",
	"....rrrrrrr...",
	".....rrrrr....",
]

const W_ZAPPER := [
	".....ggggg...y",
	"....gGcGcGg...",
	"...gGcGcGcGg..",
	"...gGcGcGcGg..",
	"....gGcGcGg...",
	".....gGcGg....",
	"......bgg.....",
	".....bb.......",
	"....bb........",
	"...bb.........",
	"..bb..........",
	".bb...........",
]

const W_WATERGUN := [
	"....uuuuuu....",
	"...uUUUUUUu...",
	"..uUUUUUUUUu..",
	"..uUUUUUUUUuu.",
	"..uUUUUUUUUUuc",
	"..uUUUUUUUUuu.",
	"..uUUUUUUUUu..",
	"...uUUUUUUu...",
	"....uUUuUu....",
	"....uUU..u....",
	"....uuu..u....",
]

const W_BOBA := [
	"......pp......",
	".....pp.......",
	"....pp........",
	"..wwwwwwwww...",
	".wWWWWWWWWWw..",
	".wWBBWWBBWWw..",
	".wWBBWWBBWWw..",
	".wWWWWBBWWWw..",
	".wWBBWWBBWWw..",
	".wWWWWWWWWWw..",
	".wWBBWWBBWWw..",
	"..wWWWWWWWw...",
	"...wwwwwww....",
]

const W_CLEAVER := [
	"........GGGG..",
	".......GGGGGG.",
	"......GGGGGGG.",
	".....GGGGGGGG.",
	"....GGGGGGGG..",
	"...GGGGGGGG...",
	"..bbGGGGGG....",
	".bbb....nnnr..",
	"bbb....nnnnrr.",
	"bb......nnrrr.",
]

const W_FAN := [
	"....gggggg....",
	"...gGGGGGGg...",
	"..gGGgGGgGGg..",
	"..gGggggggGg..",
	"..gGGgGGgGGg..",
	"..gGGgGGgGGg..",
	"..gGggggggGg..",
	"...gGGgGgGg...",
	"....gggggg....",
	"......bb......",
	"......bb......",
	".....bbbb.....",
	"....bbbbbb....",
]

const WEAPON_ART := {
	"w_skewer": W_SKEWER,
	"w_pan": W_PAN,
	"w_slingshot": W_SLINGSHOT,
	"w_firecracker": W_FIRECRACKER,
	"w_zapper": W_ZAPPER,
	"w_stool": STOOL,
	"w_watergun": W_WATERGUN,
	"w_boba": W_BOBA,
	"w_cleaver": W_CLEAVER,
	"w_fan": W_FAN,
}

func build_weapons() -> void:
	var prev: Array = []
	for key in WEAPON_ART:
		emit(key, P.art(WEAPON_ART[key]), prev)
	P.contact(prev, PREV + "prev_weapons.png", 6, 5)

# ────────────────────────────── 道具图标 ──────────────────────────────

const ITEM_ART := {
	"i_laoganma": [
		"...rrrrrr...",
		"..rrrrrrrr..",
		"..RRRRRRRR..",
		".WwwwwwwwwW.",
		".WwwwwwwwwW.",
		".WwrryyrrrW.",
		".WwrrryrrrW.",
		".WwrryrrrrW.",
		".WwwwwwwwwW.",
		".WwwwwwwwwW.",
		"..WWWWWWWW..",
	],
	"i_thermos": [
		"..GGGGGG..",
		"..GggggG..",
		".WWWWWWWW.",
		".WrrrrrrW.",
		".WrrrrrrW.",
		".WrrrrrrW.",
		".WrrrrrrW.",
		".WrrrrrrW.",
		".WrrrrrrW.",
		".WWWWWWWW.",
	],
	"i_gloves": [
		"..W..W..W...",
		".W..W..W....",
		".W..W..W....",
		".WWWWWWWW...",
		".WWWWWWWW...",
		"..WWWWWW....",
		"..WWWWWW....",
		"..WWWWWW....",
		"..WWWWWW....",
		"..WWWWW.....",
	],
	"i_luckycat": [
		".W.W..W.W...",
		".WWW..WWW...",
		".WWWWWWWW...",
		".WeWWWWeW...",
		".WWWWWWWW...",
		".WWPWWPWW...",
		"..WWWWWW....",
		".rrrrrrrr...",
		"..WWWWWW....",
		"..WWWWWW....",
		".WWWWWWWW...",
	],
	"i_slippers": [
		"...rr.......",
		"..r..r......",
		"...rr.......",
		"..ppppp.....",
		"..pppppp....",
		"..pppppp....",
		"..pppppp....",
		"..pppppp....",
		"..pppppp....",
		"..ppppp.....",
		"...ppp......",
	],
	"i_bandaid": [
		"....rr......",
		"....rr......",
		"..WrrrWW....",
		".WWrrWWWW...",
		"WWWWrrrWWWW.",
		"WWWWrrrWWWW.",
		".WWWWrrWW...",
		"..WWWrrW....",
		"....rr......",
		"....rr......",
	],
	"i_spoon": [
		"........GG..",
		".......GGG..",
		"......GGG...",
		".....GGG....",
		"....GGG.....",
		"...GGG......",
		"..GGG.......",
		".GGG........",
		".GG.........",
		"GG..........",
	],
	"i_glowstick": [
		".........cc.",
		"........ccc.",
		".......ccc..",
		"......cc....",
		".....cc.....",
		"....cc......",
		"...cc.......",
		"..cc........",
		".cc.........",
		".c..........",
	],
	"i_clover": [
		".nn....nn...",
		"nnnn..nnnn..",
		"nnnnnnnnnn..",
		".nnnnnnnn...",
		"..nnnnnn....",
		".nnnnnnnn...",
		"nnnn..nnnn..",
		"nnn....nnn..",
		"......n.....",
		"......n.....",
		"......n.....",
	],
	"i_cutglove": [
		"..g..g..g...",
		".g..g..g....",
		".g..g..g....",
		".dddddddd...",
		".dGdGdGdG...",
		"..dddddd....",
		"..dddddd....",
		"..dddddd....",
		"..dddddd....",
		"..ddddd.....",
	],
	"i_dancefan": [
		"....rrrr....",
		"..rrrrrrrr..",
		".rrRrrrrRrr.",
		"rrRrrrrrrRrr",
		"rRrrRrrRrrRr",
		"rRrrRrrRrrRr",
		"rrrrrYYrrrrr",
		"......b.....",
		"......b.....",
		"......b.....",
		"......b.....",
	],
	"i_energy": [
		"..GGGGGG....",
		"..GggggG....",
		".uuuuuuuu...",
		".uUUUUUUu...",
		".uUUyyUUu...",
		".uUyyUUUu...",
		".uUUyyUUu...",
		".uUUUyyUu...",
		".uUUyyUUu...",
		".uUUUUUUu...",
		".uuuuuuuu...",
	],
	"i_glasses": [
		".YYYY..YYYY.",
		"Y....YY....Y",
		"Y.ee.YY.ee.Y",
		"Y.ee.YY.ee.Y",
		"Y....YY....Y",
		".YYYY..YYYY.",
	],
	"i_cashier": [
		"...gYYYYg...",
		"..gYYYYYYg..",
		"..gYyyyyYg..",
		"..gYYYYYYg..",
		"...gggggg...",
		"..GGeGeGeG..",
		"..GGGGGGGG..",
		"..GGeGeGeG..",
		"..GGGGGGGG..",
		"..GGGGGGGG..",
	],
	"i_apron": [
		"...G....G...",
		"..GGG..GGG..",
		"..GGGGGGGG..",
		".GGgGGGGgGG.",
		".GGgGGGGgGG.",
		".GGGGGGGGGG.",
		".GGgGGGGgGG.",
		".GGgGGGGgGG.",
		".GGgGGGGgGG.",
		"..GGgGGgGG..",
	],
	"i_megaphone": [
		"..........y.",
		"....WWWW..y.",
		"...WWWWWWy..",
		"..WrrrrWWy..",
		".WrrrrrWW...",
		"WrrrrrrWW...",
		".WrrrrrWW...",
		"..WrrrrWW...",
		"...WWWWWW...",
		"....WWWW....",
		".....bb.....",
		".....bb.....",
	],
	"i_wristband": [
		"..oooooooo..",
		".oOoOoOoOoo.",
		".oOoOoOoOoo.",
		".oooooooooo.",
		".oOoOoOoOoo.",
		"..oooooooo..",
	],
	"i_warmpatch": [
		"...yyyyyy...",
		"..yyyyyyyy..",
		".yyyyyyyyyy.",
		".yyyrryyrry.",
		".yyyrrrrrry.",
		".yyyyrrrrry.",
		".yyyyyrrryy.",
		".yyyyyyrryy.",
		".yyyyyyyyyy.",
		"..yyyyyyyy..",
		"...yyyyyy...",
	],
	"i_brick": [
		".rrrrrrrrrr.",
		".rRrrrRrrrr.",
		".rrrrrrrrrr.",
		".rrRrrrrRrr.",
		".rrrrrrrrrr.",
		".rRrrrRrrrr.",
		".rrrrrrrrrr.",
		".rrRrrrrRrr.",
		".rrrrrrrrrr.",
	],
	"i_luckystar": [
		".....yy.....",
		".....yy.....",
		"....yyyy....",
		"yyyyyyyyyyy.",
		".yyyyyyyyy..",
		"..yyyyyyy...",
		"...yyyyy....",
		"..yyyyyyy...",
		"..yyyyyyy...",
		".yyy...yyy..",
		".yy.....yy..",
	],
	"i_sneakers": [
		"..WW........",
		".WWWW.......",
		".WWWWW......",
		".WWWWWWW....",
		".WrrrrrWWW..",
		".WWWWWWWWW..",
		"WWWWWWWWWWW.",
		"WWWWWWWWWWWW",
		"rrrrrrrrrrr.",
		".gggggggggg.",
	],
	"i_goldchain": [
		"..yyyyyyyy..",
		".yy......yy.",
		"yy........yy",
		"y..........y",
		"y..........y",
		"y..........y",
		"yy........yy",
		".yy......yy.",
		"..yyyyyyyy..",
		".....yy.....",
		"....yYYy....",
		".....yy.....",
	],
	"i_steelapron": [
		".dd......dd.",
		".ddd....ddd.",
		"..dddddddd..",
		"..dGGGGGGd..",
		".ddGGGGGGdd.",
		".ddGGGGGGdd.",
		".ddGGGGGGdd.",
		"..dGGGGGGd..",
		"..dddddddd..",
		"..dddddddd..",
		"..dd....dd..",
	],
	"i_qigong": [
		"...rrrrrr...",
		"..rrryyrrr..",
		".rrrryyrrrr.",
		".rrrryyrrrr.",
		"rrrrryyrrrrr",
		"rrrrryyrrrrr",
		".rrrrrrrrrr.",
		".rrRrrrrRrr.",
		"..rrRRRRrr..",
		"...rrrrrr...",
	],
	"i_magnet": [
		"..rr....rr..",
		".rrrr..rrrr.",
		".rrrr..rrrr.",
		".rrrr..rrrr.",
		".rrrr..rrrr.",
		".rrrr..rrrr.",
		".GGGG..GGGG.",
		".GGGG..GGGG.",
		".GGGG..GGGG.",
	],
	"i_gymcard": [
		".uuuuuuuuuu.",
		".uUUUUUUUUu.",
		".uUUgUUgUUu.",
		".uUUgUUgUUu.",
		".uUUgUUgUUu.",
		".uUUUUUUUUu.",
		".uUUUUUUUUu.",
		".uUUUUUUUUu.",
		".uuuuuuuuuu.",
	],
	"i_pearl": [
		"....cc....",
		"...cGcc...",
		"..cGGGcc..",
		".cGGfGGcc.",
		".cGGGGGcC.",
		".cGGGGGcC.",
		"..cGGGcC..",
		"...cGcC...",
		"....cC....",
		"..c....c..",
	],
	"i_heirloom": [
		"........yyyy",
		".......yyyyy",
		"......yyyyyy",
		".....yyyyyyy",
		"....yyyyyyy.",
		"...yyyyyyy..",
		"..YYyyyyy...",
		".YY.........",
		"YYY.........",
		"YY..........",
	],
	"i_pixiu": [
		"..YY....YY..",
		".yyyy..yyyy.",
		".yyyyyyyyyy.",
		"yyyyyyyyyyyy",
		"yyYyyyyyyYyy",
		"yyyyyyyyyyyy",
		".yyyyyyyyyy.",
		"..yyyyyyyy..",
	],
	"i_goldenbell": [
		"....yyyy....",
		"...yy..yy...",
		"..yyyyyyyy..",
		".yyYyyyyYyy.",
		".yyyyyyyyyy.",
		"yyyyyyyyyyyy",
		"yyyyyyyyyyyy",
		".yyyyyyyyyy.",
		"..yyyyyyyy..",
		"...yyyyyy...",
		".....yy.....",
	],
	"i_ironsand": [
		"..dddddddd..",
		".dGGddddGGd.",
		".dGGddddGGd.",
		".dddddddddd.",
		".dGGddGGdd..",
		".dddddddd...",
		"..dddddd....",
		"..oOoooO....",
		"...ooooo....",
		"....ooo.....",
	],
	"i_standin": [
		"..wwww..ww..",
		".wwwwwwwwww.",
		".weewwwweew.",
		".wwwwPwwwww.",
		".wwwwwwwwww.",
		"..wwwwwwww..",
		"..ww.ww.ww..",
	],
}

func build_items() -> void:
	var prev: Array = []
	for key in ITEM_ART:
		emit(key, P.art(ITEM_ART[key]), prev)
	P.contact(prev, PREV + "prev_items.png", 5, 8)

# ────────────────────────────── 属性图标 ──────────────────────────────

const STAT_ART := {
	"s_hp": [
		".rr..rr.",
		"rrrrrrrr",
		"rrrrrrrr",
		"rrrrrrrr",
		".rrrrrr.",
		"..rrrr..",
		"...rr...",
	],
	"s_regen": [
		"..nnnn..",
		"..nnnn..",
		"nnnnnnnn",
		"nnnnnnnn",
		"..nnnn..",
		"..nnnn..",
	],
	"s_dmg": [
		"......GG",
		".....GG.",
		"....GG..",
		"...GG...",
		"..GG....",
		".bG.....",
		"bb......",
		"b.......",
	],
	"s_as": [
		"...yyy..",
		"..yyy...",
		".yyy....",
		"yyyyyy..",
		"...yyy..",
		"..yyy...",
		".yyy....",
		"yy......",
	],
	"s_crit": [
		"..rrrr..",
		".r....r.",
		"r...r..r",
		"r..ryr.r",
		"r..ryr.r",
		"r...r..r",
		".r....r.",
		"..rrrr..",
	],
	"s_range": [
		"......cc",
		".....cc.",
		"....cc..",
		"...cc...",
		"..cc....",
		".cc.....",
		"cc......",
	],
	"s_armor": [
		"uuuuuuuu",
		"uUUUUUUu",
		"uUUUUUUu",
		"uUUUUUUu",
		".uUUUUu.",
		"..uUUu..",
		"...uu...",
	],
	"s_dodge": [
		"..cccc..",
		"......c.",
		".cccccc.",
		"........",
		"..cccccc",
		"........",
		".cccc...",
	],
	"s_speed": [
		"...bbbb.",
		"...bbbb.",
		"...bbbb.",
		"...bbbb.",
		"..bbbbbb",
		".bbbbbbb",
		".bbbbbb.",
	],
	"s_pickup": [
		".rr..rr.",
		"rrr..rrr",
		"rr....rr",
		"rr....rr",
		"rr....rr",
		"GG....GG",
		"GG....GG",
	],
	"s_harvest": [
		"...YY...",
		"..bbbb..",
		".bbbbbb.",
		"bbbbbbbb",
		"bbbyybbb",
		"bbbyybbb",
		"bbbbbbbb",
		".bbbbbb.",
	],
	"s_luck": [
		".nn..nn.",
		"nnnn.nnn",
		"nnnnnnn.",
		".nnnnn..",
		"..nnn...",
		".nnnnn..",
		"nnn.nn..",
		".n...n..",
	],
}

func build_stat_icons() -> void:
	var prev: Array = []
	for key in STAT_ART:
		emit(key, P.art(STAT_ART[key]), prev)
	P.contact(prev, PREV + "prev_stats.png", 8, 6)

func build_ui() -> void:
	var prev: Array = []
	var K: Color = Color("120d1c")
	emit("ui_panel", P.frame(24, 24, Color("281f3f"), K, Color("4a3b6d"), Color("191228")), prev, false)
	emit("ui_card", P.frame(24, 24, Color("33294f"), K, Color("5e4d91"), Color("221a3c")), prev, false)
	emit("ui_card_hi", P.frame(24, 24, Color("473c76"), K, Color("a08ce0"), Color("2d2452")), prev, false)
	emit("ui_card_foot", P.card_foot(24, 24, Color("241c3d"), K, Color("150f24")), prev, false)
	emit("ui_well", P.well_frame(24, 24, Color("1f1836"), K, Color("130d24"), Color("3f3369")), prev, false)
	emit("ui_slot", P.panel(20, 20, Color("1b152c"), K, Color("100b1e"), Color("3b3060")), prev, false)
	emit("ui_btn", P.frame(24, 24, Color("ff9a44"), K, Color("ffd88a"), Color("c9612a")), prev, false)
	emit("ui_btn_hi", P.frame(24, 24, Color("ffbd68"), K, Color("fff3c2"), Color("e07b30")), prev, false)
	emit("ui_btn_off", P.frame(24, 24, Color("54496c"), K, Color("6f6588"), Color("3a324e")), prev, false)
	emit("ui_board", P.frame(24, 24, Color("4a1b2c"), K, Color("8e3a4c"), Color("2b0f1a")), prev, false)
	P.contact(prev, PREV + "prev_ui.png", 6, 5)

func build_tiles() -> void:
	var prev: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	var base := Color("2a2338")
	var spec_a := Color("322b44")
	var spec_b := Color("3b3351")
	var dark := Color("231c30")
	for v in 3:
		var t := P.img(16, 16, base)
		P.hline(t, 0, 15, 16, dark)
		P.vline(t, 15, 0, 16, dark)
		for i in 10:
			var x := rng.randi_range(0, 14)
			var y := rng.randi_range(0, 14)
			P.px(t, x, y, spec_a if rng.randf() < 0.7 else spec_b)
		emit("tile_floor_%d" % v, t, prev, false)
	# 湿漉漉的水洼
	var puddle := P.img(16, 16, base)
	P.hline(puddle, 0, 15, 16, dark)
	P.vline(puddle, 15, 0, 16, dark)
	P.ellipse(puddle, 8, 8.5, 6.2, 4.2, Color("262c52"))
	P.ellipse(puddle, 7.5, 8.0, 5.0, 3.0, Color("34406e"))
	P.hline(puddle, 5, 7, 4, Color("5a6fb0"))
	P.px(puddle, 10, 9, Color("4a5c9a"))
	emit("tile_puddle", puddle, prev, false)
	P.contact(prev, PREV + "prev_tiles.png", 8, 4)

# ────────────────────────────── 场景装饰 + 程序化光效 ──────────────────────────────

const DECO_LANTERN := [
	".....y......",
	".....y......",
	"....rrrr....",
	"...rrrrrr...",
	"..rRrrrrRr..",
	".rrryyyyrrr.",
	".rryyyyyyrr.",
	".rrryyyyrrr.",
	"..rRrrrrRr..",
	"...rrrrrr...",
	"....rrrr....",
	"....rRRr....",
	".....yy.....",
	".....yy.....",
	".....y......",
]

const DECO_CRATE := [
	".bbbbbbbbbbbbbb.",
	"bBbbbbbbbbbbbbBb",
	"bbbbbbbbbbbbbbbb",
	"bBBBBBBBBBBBBBBb",
	"bbbbbbbbbbbbbbbb",
	"bBbBBbBBbBBbBBbb",
	"bbbbbbbbbbbbbbbb",
	"bBBBBBBBBBBBBBBb",
	"bbbbbbbbbbbbbbbb",
	".BBBBBBBBBBBBBB.",
]

const DECO_CONE := [
	"....rr....",
	"....rr....",
	"...rrrr...",
	"...rrrr...",
	"..rwwrr...",
	"..rwwrrr..",
	".rrrrrrrr.",
	".rwwrrrrr.",
	"rrrrrrrrrr",
	"rrrrrrrrrr",
]

const DECO_STALL := [
	".........G.......G........G.............",
	"..........G.......G........G............",
	"........................................",
	".rrrrrrwwwwwwrrrrrrwwwwwwrrrrrrwwwwwwrr.",
	".rrrrrrwwwwwwrrrrrrwwwwwwrrrrrrwwwwwwrr.",
	".rrrrrrwwwwwwrrrrrrwwwwwwrrrrrrwwwwwwrr.",
	".RRRRRRWWWWWWRRRRRRWWWWWWRRRRRRWWWWWWRR.",
	"..rrrrrwwwwwwrrrrrrwwwwwwrrrrrrwwwwwwr..",
	"..rrrrrwwwwwwrrrrrrwwwwwwrrrrrrwwwwwwr..",
	"...rrrrwwwwwwrrrrrrwwwwwwrrrrrrwwwwww...",
	"....RRRWWWWWWRRRRRRWWWWWWRRRRRRWWWWW....",
	".bb..................................bb.",
	".bb..................................bb.",
	".bb......yyyyyyyy....................bb.",
	".bb......yYYYYYYy....................bb.",
	".bb......yyyyyyyy..........oooo......bb.",
	".bb........................oGGGo.....bb.",
	".bb...........bbbbbbb......oGgGo.....bb.",
	".bb..........bbbbbbbbb.....oGGGo.....bb.",
	".bb..........bWWWWWWWb.....oOOOo.....bb.",
	".bb..........bbbbbbbbb......bb.......bb.",
	".bb..........bbbbbbbbb......bb.......bb.",
	"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
	"bBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBb",
	"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
	"bBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBb",
	"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
	"bBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBb",
	"bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
	"bBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBb",
	"........................................",
	"..dddddddddd............dddddddddd......",
]

func build_decor() -> void:
	var prev: Array = []
	emit("deco_lantern", P.art(DECO_LANTERN), prev)
	emit("deco_crate", P.art(DECO_CRATE), prev)
	emit("deco_cone", P.art(DECO_CONE), prev)
	emit("deco_stall", P.art(DECO_STALL), prev)
	P.contact(prev, PREV + "prev_decor.png", 4, 4)

	# 脚下阴影
	var sh := P.img(16, 8)
	P.ellipse(sh, 8, 4, 7.5, 3.5, Color(0.03, 0.02, 0.06, 0.42))
	emit("fx_shadow", sh, null, false)

	# 暖色光晕（加色混合用）
	var glow := P.img(96, 96)
	for y in 96:
		for x in 96:
			var d := Vector2(x - 47.5, y - 47.5).length() / 48.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			if a > 0.003:
				glow.set_pixel(x, y, Color(1.0, 0.86, 0.62, a))
	emit("fx_glow", glow, null, false)

	# 冲击波圆环
	var ring := P.img(64, 64)
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d > 23.0 and d < 31.0:
				var a := 1.0 - absf(d - 27.0) / 4.0
				ring.set_pixel(x, y, Color(1.0, 0.92, 0.75, a))
	emit("fx_ring", ring, null, false)

	# 屏幕暗角
	var vg := P.img(640, 360)
	for y in 360:
		for x in 640:
			var dx := (x - 319.5) / 320.0
			var dy := (y - 179.5) / 180.0
			var d := sqrt(dx * dx * 0.82 + dy * dy * 0.82)
			var a := clampf((d - 0.62) / 0.75, 0.0, 1.0)
			if a > 0.002:
				vg.set_pixel(x, y, Color(0.035, 0.02, 0.075, a * a * 0.85))
	emit("fx_vignette", vg, null, false)

