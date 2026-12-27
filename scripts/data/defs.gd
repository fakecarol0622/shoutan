extends RefCounted
# 全部数值与文案：属性、角色、武器、道具、敌人、升级选项、波次规则。

const MAX_WAVE := 20

const BASE_STATS := {
	"max_hp": 12.0, "hp_regen": 0.0, "damage": 0.0, "attack_speed": 0.0, "crit": 5.0,
	"range": 0.0, "armor": 0.0, "dodge": 0.0, "speed": 0.0, "pickup": 0.0, "harvest": 0.0, "luck": 0.0,
}

const STAT_META := {
	"max_hp": {"name": "最大生命", "icon": "s_hp", "suffix": ""},
	"hp_regen": {"name": "生命恢复", "icon": "s_regen", "suffix": "/3秒"},
	"damage": {"name": "伤害", "icon": "s_dmg", "suffix": "%"},
	"attack_speed": {"name": "攻速", "icon": "s_as", "suffix": "%"},
	"crit": {"name": "暴击率", "icon": "s_crit", "suffix": "%"},
	"range": {"name": "范围", "icon": "s_range", "suffix": "%"},
	"armor": {"name": "护甲", "icon": "s_armor", "suffix": ""},
	"dodge": {"name": "闪避", "icon": "s_dodge", "suffix": "%"},
	"speed": {"name": "移速", "icon": "s_speed", "suffix": "%"},
	"pickup": {"name": "拾取范围", "icon": "s_pickup", "suffix": "%"},
	"harvest": {"name": "收获", "icon": "s_harvest", "suffix": ""},
	"luck": {"name": "幸运", "icon": "s_luck", "suffix": ""},
}
const STAT_ORDER := ["max_hp", "hp_regen", "damage", "attack_speed", "crit", "range", "armor", "dodge", "speed", "pickup", "harvest", "luck"]

# ────────────────────────────── 角色 ──────────────────────────────

const CHARACTERS := [
	{
		"id": "tuan", "name": "阿团", "title": "汤圆摊少东家", "sprite": "p_tuan",
		"weapon": "skewer",
		"mods": {"max_hp": 2.0},
		"quirk": "好胃口", "quirk_desc": "升级时多一个选项",
		"bonus_choices": 1,
		"desc": "白胖汤圆，靠着实在劲儿把摊子支到了今天。",
	},
	{
		"id": "zao", "name": "老灶", "title": "祖传大铁锅", "sprite": "p_zao",
		"weapon": "pan",
		"mods": {"max_hp": 6.0, "armor": 2.0, "speed": -10.0},
		"quirk": "皮糙肉厚", "quirk_desc": "生命 +6，护甲 +2\n移速 -10%",
		"bonus_choices": 0,
		"desc": "灶上供了三十年的老锅，锅气比脾气还大。",
	},
	{
		"id": "la", "name": "小辣", "title": "暴躁小米辣", "sprite": "p_la",
		"weapon": "firecracker",
		"mods": {"damage": 25.0, "max_hp": -2.0, "speed": 10.0},
		"quirk": "火爆脾气", "quirk_desc": "伤害 +25%，生命 -2\n移速 +10%",
		"bonus_choices": 0,
		"desc": "一口下去能喷火，脾气一点就着。",
	},
	{
		"id": "juan", "name": "阿卷", "title": "煎饼卷掌柜", "sprite": "p_juan",
		"weapon": "slingshot",
		"mods": {"harvest": 4.0, "pickup": 30.0, "max_hp": -1.0},
		"quirk": "会过日子", "quirk_desc": "收获 +4，生命 -1\n拾取范围 +30%",
		"bonus_choices": 0,
		"desc": "卷得一手好煎饼，也算得一手好账。",
	},
]

# ────────────────────────────── 武器（10 种，每种 4 级） ──────────────────────────────

const WEAPON_PRICE := [0, 12, 26, 46, 75]
const WEAPON_ORDER := ["skewer", "pan", "slingshot", "firecracker", "zapper", "stool", "watergun", "boba", "cleaver", "fan"]

const WEAPONS := {
	"skewer": {
		"name": ["烤串签", "铁签", "红柳大串", "霸王签"],
		"kind": "thrust", "icon": "w_skewer", "proj": "pr_skewer",
		"desc": "往前一捅，一串穿一排。",
		"sfx": "sfx_thrust",
		"dmg": [9.0, 13.0, 18.0, 25.0],
		"cd": [0.75, 0.70, 0.65, 0.60],
		"range": [58.0, 64.0, 70.0, 78.0],
		"pierce": [2, 3, 4, 5],
		"kb": 70.0,
	},
	"pan": {
		"name": ["平底锅", "铸铁锅", "高压锅", "乾坤锅"],
		"kind": "arc", "icon": "w_pan",
		"desc": "抡圆了一拍，连锅气都带上了。",
		"sfx": "sfx_slash",
		"dmg": [14.0, 20.0, 28.0, 38.0],
		"cd": [1.2, 1.1, 1.0, 0.9],
		"range": [52.0, 56.0, 60.0, 66.0],
		"arc": 120.0, "kb": 180.0,
	},
	"slingshot": {
		"name": ["弹弓", "强力弹弓", "钢珠弹弓", "百步穿杨"],
		"kind": "shot", "icon": "w_slingshot", "proj": "pr_pellet",
		"desc": "啪的一声，专打最前面那只。",
		"sfx": "sfx_shot",
		"dmg": [8.0, 11.0, 15.0, 21.0],
		"cd": [0.5, 0.45, 0.4, 0.35],
		"range": [190.0, 200.0, 210.0, 220.0],
		"speed": 430.0, "pierce": [0, 1, 2, 3], "kb": 60.0,
	},
	"firecracker": {
		"name": ["小鞭炮", "大地红", "二踢脚", "烟花炮"],
		"kind": "lob", "icon": "w_firecracker", "proj": "pr_firecracker",
		"desc": "噼里啪啦，炸一圈。",
		"sfx": "sfx_lob",
		"dmg": [18.0, 27.0, 38.0, 54.0],
		"cd": [1.6, 1.5, 1.4, 1.2],
		"range": [160.0, 170.0, 180.0, 190.0],
		"blast": [30.0, 34.0, 38.0, 44.0], "kb": 130.0,
	},
	"zapper": {
		"name": ["电蚊拍", "高压电蚊拍", "电网", "雷公拍"],
		"kind": "chain", "icon": "w_zapper",
		"desc": "滋啦滋啦，电光在怪堆里乱跳。",
		"sfx": "sfx_zap",
		"dmg": [9.0, 13.0, 18.0, 25.0],
		"cd": [1.3, 1.2, 1.1, 1.0],
		"range": [120.0, 130.0, 140.0, 150.0],
		"chains": [2, 3, 4, 5], "chain_range": 74.0, "kb": 30.0,
	},
	"stool": {
		"name": ["塑料凳", "红胶凳", "铁板凳", "龙椅"],
		"kind": "boomerang", "icon": "w_stool", "proj": "pr_stool",
		"desc": "扔出去还会自己飞回来。",
		"sfx": "sfx_throw",
		"dmg": [12.0, 17.0, 24.0, 33.0],
		"cd": [1.5, 1.4, 1.3, 1.2],
		"range": [165.0, 175.0, 185.0, 195.0],
		"speed": 310.0, "kb": 90.0,
	},
	"watergun": {
		"name": ["水枪", "高压水枪", "消防水带", "人工喷泉"],
		"kind": "cone", "icon": "w_watergun", "proj": "pr_drop",
		"desc": "近距离糊一脸，还能冲退。",
		"sfx": "sfx_shot",
		"dmg": [4.0, 6.0, 8.0, 11.0],
		"cd": [1.1, 1.0, 0.9, 0.8],
		"range": [72.0, 78.0, 84.0, 92.0],
		"drops": [4, 5, 6, 7], "spread": 42.0, "speed": 360.0, "kb": 50.0,
	},
	"boba": {
		"name": ["珍珠奶茶", "大杯奶茶", "芋泥波波", "满杯珍珠"],
		"kind": "boba", "icon": "w_boba", "proj": "pr_boba",
		"desc": "珍珠黏脚，被打中的会慢半拍。",
		"sfx": "sfx_shot",
		"dmg": [9.0, 13.0, 18.0, 25.0],
		"cd": [1.0, 0.9, 0.8, 0.7],
		"range": [180.0, 190.0, 200.0, 210.0],
		"speed": 330.0, "pierce": [2, 3, 4, 5], "slow": 0.45, "kb": 50.0,
	},
	"cleaver": {
		"name": ["西瓜刀", "杀猪刀", "斩骨刀", "屠龙刀"],
		"kind": "arc", "icon": "w_cleaver",
		"desc": "大开大合，暴击特别多。",
		"sfx": "sfx_slash",
		"dmg": [22.0, 32.0, 45.0, 64.0],
		"cd": [1.7, 1.6, 1.5, 1.3],
		"range": [50.0, 54.0, 58.0, 64.0],
		"arc": 150.0, "kb": 130.0, "crit_bonus": [0.15, 0.2, 0.25, 0.3],
	},
	"fan": {
		"name": ["小台扇", "落地扇", "工业大风扇", "龙卷风"],
		"kind": "orbit", "icon": "w_fan", "proj": "pr_blade",
		"desc": "围着你转，谁来削谁。",
		"sfx": "sfx_slash",
		"dmg": [6.0, 9.0, 12.0, 17.0],
		"cd": [0.45, 0.42, 0.40, 0.36],
		"range": [44.0, 48.0, 52.0, 58.0],
		"blades": [1, 2, 3, 4], "kb": 40.0, "spin": 3.0,
	},
}

# ────────────────────────────── 道具（32 件） ──────────────────────────────

const ITEM_PRICE := [0, 10, 24, 42, 66]

const ITEMS := {
	# 普通
	"laoganma": {"name": "老干妈辣酱", "tier": 1, "icon": "i_laoganma", "stats": {"damage": 8.0}, "flavor": "拌啥都香，打啥都疼。"},
	"thermos": {"name": "保温杯", "tier": 1, "icon": "i_thermos", "stats": {"max_hp": 8.0, "hp_regen": 1.0}, "flavor": "中年人的续命水。"},
	"gloves": {"name": "一次性手套", "tier": 1, "icon": "i_gloves", "stats": {"pickup": 30.0}, "flavor": "一抓一大把。"},
	"luckycat": {"name": "招财猫", "tier": 1, "icon": "i_luckycat", "stats": {"harvest": 2.0}, "flavor": "举左手招财，举右手招……还是财。"},
	"slippers": {"name": "人字拖", "tier": 1, "icon": "i_slippers", "stats": {"speed": 7.0}, "flavor": "啪嗒啪嗒，跑得飞快。"},
	"bandaid": {"name": "创可贴", "tier": 1, "icon": "i_bandaid", "stats": {"hp_regen": 2.0}, "flavor": "贴上就不疼了，大概。"},
	"spoon": {"name": "不锈钢勺", "tier": 1, "icon": "i_spoon", "stats": {"attack_speed": 6.0}, "flavor": "干饭人的本命武器。"},
	"glowstick": {"name": "荧光棒", "tier": 1, "icon": "i_glowstick", "stats": {"range": 12.0}, "flavor": "演唱会顺来的，照亮你的摊位。"},
	"clover": {"name": "四叶草", "tier": 1, "icon": "i_clover", "stats": {"luck": 15.0}, "flavor": "路边绿化带里薅的。"},
	# 精良
	"cutglove": {"name": "防割手套", "tier": 2, "icon": "i_cutglove", "stats": {"armor": 2.0}, "flavor": "后厨老师傅的推荐。"},
	"dancefan": {"name": "广场舞扇", "tier": 2, "icon": "i_dancefan", "stats": {"speed": 10.0, "dodge": 4.0}, "flavor": "扇子一开，烦恼走开。"},
	"energy": {"name": "熬夜快乐水", "tier": 2, "icon": "i_energy", "stats": {"attack_speed": 14.0, "max_hp": -5.0}, "flavor": "喝完能再战三小时。"},
	"glasses": {"name": "老花镜", "tier": 2, "icon": "i_glasses", "stats": {"crit": 8.0}, "flavor": "看得清，才打得准。"},
	"cashier": {"name": "收银机", "tier": 2, "icon": "i_cashier", "stats": {"harvest": 5.0}, "flavor": "叮的一声，钱就来了。"},
	"apron": {"name": "铁皮围裙", "tier": 2, "icon": "i_apron", "stats": {"armor": 3.0, "speed": -4.0}, "flavor": "刀枪不入，就是有点沉。"},
	"megaphone": {"name": "大喇叭", "tier": 2, "icon": "i_megaphone", "stats": {"range": 20.0}, "flavor": "全场都能听见你。"},
	"wristband": {"name": "护腕", "tier": 2, "icon": "i_wristband", "stats": {"damage": 12.0}, "flavor": "搬货练出来的。"},
	"warmpatch": {"name": "暖宝宝", "tier": 2, "icon": "i_warmpatch", "stats": {"max_hp": 15.0, "hp_regen": 1.0}, "flavor": "贴上暖到心里。"},
	# 稀有
	"brick": {"name": "板砖", "tier": 3, "icon": "i_brick", "stats": {"damage": 18.0, "armor": 2.0, "speed": -6.0}, "flavor": "街头智慧的结晶。"},
	"luckystar": {"name": "幸运星", "tier": 3, "icon": "i_luckystar", "stats": {"luck": 35.0}, "flavor": "折了一千只的那种。"},
	"sneakers": {"name": "跑鞋", "tier": 3, "icon": "i_sneakers", "stats": {"speed": 16.0}, "flavor": "还没到打折，先跑为敬。"},
	"goldchain": {"name": "金链子", "tier": 3, "icon": "i_goldchain", "stats": {"harvest": 6.0, "damage": 6.0}, "flavor": "假的，但气势是真的。"},
	"steelapron": {"name": "防弹围裙", "tier": 3, "icon": "i_steelapron", "stats": {"armor": 5.0}, "flavor": "上一件围裙的升级款。"},
	"qigong": {"name": "大力丸", "tier": 3, "icon": "i_qigong", "stats": {"damage": 22.0, "attack_speed": -6.0}, "flavor": "吃完感觉能扛起一头牛。"},
	"magnet": {"name": "吸铁石", "tier": 3, "icon": "i_magnet", "stats": {"pickup": 60.0}, "flavor": "小时候玩剩下的。"},
	"gymcard": {"name": "健身卡", "tier": 3, "icon": "i_gymcard", "stats": {"max_hp": 25.0, "hp_regen": 2.0}, "flavor": "办卡就是改变的开始。"},
	# 传说
	"pearl": {"name": "夜明珠", "tier": 4, "icon": "i_pearl", "stats": {"range": 30.0, "luck": 25.0}, "flavor": "据说是祖上从宫里顺出来的。"},
	"heirloom": {"name": "传家宝菜刀", "tier": 4, "icon": "i_heirloom", "stats": {"damage": 30.0, "crit": 10.0}, "flavor": "传了三代，切过一切。"},
	"pixiu": {"name": "金元宝", "tier": 4, "icon": "i_pixiu", "stats": {"harvest": 10.0, "luck": 20.0}, "flavor": "只进不出。"},
	"goldenbell": {"name": "金钟罩", "tier": 4, "icon": "i_goldenbell", "stats": {"armor": 8.0, "dodge": 8.0}, "flavor": "刀枪不入，童叟无欺。"},
	"ironsand": {"name": "铁砂掌秘籍", "tier": 4, "icon": "i_ironsand", "stats": {"damage": 25.0, "attack_speed": 15.0, "max_hp": -10.0}, "flavor": "欲练此功，先掉层血。"},
	"standin": {"name": "替身汤圆", "tier": 4, "icon": "i_standin", "stats": {"revive": 1.0}, "flavor": "替你挡一回，仅一回。"},
}
const ITEM_ORDER := ["laoganma", "thermos", "gloves", "luckycat", "slippers", "bandaid", "spoon", "glowstick", "clover",
	"cutglove", "dancefan", "energy", "glasses", "cashier", "apron", "megaphone", "wristband", "warmpatch",
	"brick", "luckystar", "sneakers", "goldchain", "steelapron", "qigong", "magnet", "gymcard",
	"pearl", "heirloom", "pixiu", "goldenbell", "ironsand", "standin"]

# ────────────────────────────── 升级选项 ──────────────────────────────

const LEVELUPS := [
	{"id": "chicken", "title": "加个鸡腿", "icon": "s_hp", "stats": {"max_hp": 10.0}, "desc": "最大生命 +10"},
	{"id": "water", "title": "多喝热水", "icon": "s_regen", "stats": {"hp_regen": 2.0}, "desc": "生命恢复 +2/3秒"},
	{"id": "fire", "title": "猛火快炒", "icon": "s_dmg", "stats": {"damage": 8.0}, "desc": "伤害 +8%"},
	{"id": "hands", "title": "手速拉满", "icon": "s_as", "stats": {"attack_speed": 8.0}, "desc": "攻速 +8%"},
	{"id": "eye", "title": "眼疾手快", "icon": "s_crit", "stats": {"crit": 6.0}, "desc": "暴击率 +6%"},
	{"id": "reach", "title": "手长一截", "icon": "s_range", "stats": {"range": 10.0}, "desc": "攻击范围 +10%"},
	{"id": "iron", "title": "铁布衫", "icon": "s_armor", "stats": {"armor": 1.0}, "desc": "护甲 +1"},
	{"id": "dodge", "title": "蛇皮走位", "icon": "s_dodge", "stats": {"dodge": 5.0}, "desc": "闪避 +5%"},
	{"id": "run", "title": "溜得快", "icon": "s_speed", "stats": {"speed": 6.0}, "desc": "移动速度 +6%"},
	{"id": "eyes", "title": "眼观六路", "icon": "s_pickup", "stats": {"pickup": 30.0}, "desc": "拾取范围 +30%"},
	{"id": "thrift", "title": "会过日子", "icon": "s_harvest", "stats": {"harvest": 2.0}, "desc": "收获 +2"},
	{"id": "koi", "title": "锦鲤附体", "icon": "s_luck", "stats": {"luck": 15.0}, "desc": "幸运 +15"},
	{"id": "grand", "title": "大满贯", "icon": "s_luck", "stats": {"max_hp": 4.0, "damage": 4.0, "attack_speed": 4.0, "speed": 4.0}, "desc": "生命 +4\n伤害/攻速/移速 +4%"},
]

# ────────────────────────────── 敌人 ──────────────────────────────

const ENEMIES := {
	"rat": {
		"name": "老鼠", "sprite": "e_rat", "hp": 9.0, "speed": 92.0, "dmg": 4.0, "radius": 6.0,
		"xp": 1, "coin": 0.62, "behavior": "chase", "unlock": 1, "weight": 10, "scale": 1.0,
	},
	"pigeon": {
		"name": "鸽子", "sprite": "e_pigeon", "hp": 14.0, "speed": 68.0, "dmg": 5.0, "radius": 6.0,
		"xp": 1, "coin": 0.62, "behavior": "hop", "unlock": 2, "weight": 8, "scale": 1.0,
	},
	"cat": {
		"name": "夜猫", "sprite": "e_cat", "hp": 26.0, "speed": 78.0, "dmg": 7.0, "radius": 8.0,
		"xp": 2, "coin": 0.55, "behavior": "chase", "unlock": 2, "weight": 8, "scale": 1.0,
	},
	"roach": {
		"name": "蟑螂", "sprite": "e_roach", "hp": 18.0, "speed": 62.0, "dmg": 6.0, "radius": 6.0,
		"xp": 2, "coin": 0.5, "behavior": "charge", "unlock": 4, "weight": 6, "scale": 1.0,
	},
	"dog": {
		"name": "流浪狗", "sprite": "e_dog", "hp": 70.0, "speed": 52.0, "dmg": 12.0, "radius": 10.0,
		"xp": 4, "coin": 0.8, "behavior": "tank", "armor": 2.0, "unlock": 5, "weight": 5, "scale": 1.0,
	},
	"mosquito": {
		"name": "蚊子", "sprite": "e_mosquito", "hp": 10.0, "speed": 116.0, "dmg": 3.0, "radius": 5.0,
		"xp": 2, "coin": 0.45, "behavior": "weave", "unlock": 6, "weight": 6, "scale": 1.0,
	},
	"brat": {
		"name": "熊孩子", "sprite": "e_brat", "hp": 24.0, "speed": 60.0, "dmg": 6.0, "radius": 6.0,
		"xp": 3, "coin": 0.6, "behavior": "ranged", "unlock": 5, "weight": 5, "scale": 1.0,
	},
	"thief": {
		"name": "小毛贼", "sprite": "e_thief", "hp": 24.0, "speed": 98.0, "dmg": 4.0, "radius": 6.0,
		"xp": 3, "coin": 0.3, "behavior": "thief", "unlock": 5, "weight": 4, "scale": 1.0,
	},
	"egg": {
		"name": "臭鸡蛋", "sprite": "e_egg", "hp": 20.0, "speed": 56.0, "dmg": 11.0, "radius": 6.0,
		"xp": 3, "coin": 0.5, "behavior": "bomber", "unlock": 6, "weight": 4, "scale": 1.0,
	},
	"boss_cat": {
		"name": "大橘", "sprite": "e_boss_cat", "hp": 1400.0, "speed": 48.0, "dmg": 15.0, "radius": 18.0,
		"xp": 25, "coin": 1.0, "behavior": "boss_cat", "boss": true, "weight": 0, "scale": 1.0,
	},
	"boss_king": {
		"name": "夜猫王", "sprite": "e_boss_king", "hp": 5600.0, "speed": 54.0, "dmg": 20.0, "radius": 18.0,
		"xp": 60, "coin": 1.0, "behavior": "boss_king", "boss": true, "weight": 0, "scale": 1.0,
	},
}

# ────────────────────────────── 规则 ──────────────────────────────

static func wave_duration(w: int) -> float:
	return 20.0 + float(mini(w, MAX_WAVE))

static func enemy_hp_mult(w: int) -> float:
	var k := float(w - 1)
	return 1.0 + 0.24 * k + 0.016 * k * k

static func enemy_dmg_mult(w: int) -> float:
	return 1.0 + 0.09 * float(w - 1)

static func enemy_speed_mult(w: int) -> float:
	return minf(1.0 + 0.012 * float(w - 1), 1.32)

static func xp_to_next(level: int) -> int:
	return 5 + (level - 1) * 4

static func weapon_display_name(id: String, tier: int) -> String:
	return WEAPONS[id].name[tier - 1]

# 商店卡片上的属性行：[属性名, 数值, 正负（0 中性 / 1 正面 / -1 负面）]
static func weapon_offer_pairs(id: String, tier: int) -> Array:
	var d: Dictionary = WEAPONS[id]
	var k := tier - 1
	var dmg_str := _fmt(d.dmg[k])
	if d.kind == "cone":
		dmg_str = "%s × %d 滴" % [dmg_str, int(d.drops[k])]
	var rows: Array = [["伤害", dmg_str, 0]]
	match d.kind:
		"thrust":
			rows.append(["穿透", str(int(d.pierce[k])), 0])
		"arc":
			rows.append(["扇形", "%d°" % int(d.arc), 0])
		"shot", "boba":
			rows.append(["穿透", str(int(d.pierce[k])), 0])
		"boomerang":
			rows.append(["特性", "回旋", 0])
		"lob":
			rows.append(["爆炸", str(int(d.blast[k])), 0])
		"chain":
			rows.append(["连锁", str(int(d.chains[k])), 0])
		"orbit":
			rows.append(["扇叶", "%d 片" % int(d.blades[k]), 0])
	if d.kind == "orbit":
		rows.append(["间隔", "%.2f 秒" % float(d.cd[k]), 0])
	else:
		rows.append(["冷却", "%.2f 秒" % float(d.cd[k]), 0])
	return rows

static func item_stat_pairs(item_id: String) -> Array:
	var rows: Array = []
	var st: Dictionary = ITEMS[item_id].stats
	for key in STAT_ORDER:
		if st.has(key):
			var v: float = st[key]
			var meta: Dictionary = STAT_META[key]
			var sign_str := "+" if v >= 0.0 else ""
			rows.append([meta.name, "%s%s%s" % [sign_str, _fmt(v), meta.suffix], 1 if v >= 0.0 else -1])
	if st.has("revive"):
		rows.append(["复活", "×%d" % int(st["revive"]), 1])
	return rows

static func _fmt(v: float) -> String:
	if absf(v - round(v)) < 0.01:
		return str(int(round(v)))
	return "%.1f" % v

# 商店档位权重：随波次与幸运上浮
static func offer_tier_weights(wave: int, luck: float) -> Array:
	var t4 := 0.0 if wave < 7 else clampf((wave - 6) * 3.0 + luck * 0.35, 0.0, 45.0)
	var t3 := 0.0 if wave < 4 else clampf((wave - 3) * 6.0 + luck * 0.3, 0.0, 55.0)
	var t2 := clampf(18.0 + wave * 3.2, 0.0, 52.0)
	var t1 := clampf(74.0 - wave * 4.2, 8.0, 74.0)
	return [t1, t2, t3, t4]

static func pick_tier(wave: int, luck: float, rng: RandomNumberGenerator) -> int:
	var w := offer_tier_weights(wave, luck)
	var total: float = w[0] + w[1] + w[2] + w[3]
	var r := rng.randf() * total
	for i in 4:
		r -= w[i]
		if r <= 0.0:
			return i + 1
	return 1
