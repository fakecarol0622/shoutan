extends RefCounted
# 一局游戏的全部状态：属性汇总、背包、等级、商店报价。

const Defs := preload("res://scripts/data/defs.gd")

const MAX_WEAPONS := 6

var rng := RandomNumberGenerator.new()
var char_id := ""
var char_def: Dictionary = {}
var level := 1
var xp := 0
var xp_next := 5
var materials := 0
var wave := 1
var hp := 10.0
var weapons: Array[Dictionary] = []
var items: Array[Dictionary] = []
var bonuses: Array[Dictionary] = []
var stats: Dictionary = {}
var revive_left := 0
var kills := 0
var total_earned := 0
var shop_offers: Array[Dictionary] = []
var reroll_cost := 2
var rerolls := 0

func setup(char_id_: String, seed_value: int = -1) -> void:
	char_id = char_id_
	char_def = {}
	for c in Defs.CHARACTERS:
		if c.id == char_id:
			char_def = c
			break
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	weapons.clear()
	weapons.append({"id": char_def.weapon, "tier": 1, "timer": 0.35})
	xp_next = Defs.xp_to_next(level)
	recompute()
	hp = get_stat("max_hp")

func recompute() -> void:
	stats = Defs.BASE_STATS.duplicate()
	for k in char_def.get("mods", {}):
		stats[k] += char_def.mods[k]
	for it in items:
		var def: Dictionary = Defs.ITEMS[it.id]
		for k in def.stats:
			if k == "revive":
				continue
			stats[k] += def.stats[k]
	for b in bonuses:
		for k in b:
			stats[k] += b[k]
	stats["max_hp"] = maxf(stats["max_hp"], 1.0)
	stats["crit"] = clampf(stats["crit"], 0.0, 100.0)
	stats["dodge"] = clampf(stats["dodge"], 0.0, 60.0)
	stats["armor"] = maxf(stats["armor"], 0.0)
	stats["attack_speed"] = maxf(stats["attack_speed"], -60.0)
	stats["speed"] = maxf(stats["speed"], -50.0)
	stats["pickup"] = maxf(stats["pickup"], -60.0)
	if hp > stats["max_hp"]:
		hp = stats["max_hp"]

func get_stat(k: String) -> float:
	return float(stats.get(k, 0.0))

func add_xp(v: int) -> int:
	xp += v
	var gained := 0
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		xp_next = Defs.xp_to_next(level)
		gained += 1
	return gained

func add_item(id: String) -> bool:
	items.append({"id": id})
	var revived := false
	if Defs.ITEMS[id].stats.has("revive"):
		revive_left += int(Defs.ITEMS[id].stats["revive"])
		revived = true
	recompute()
	return revived

func sell_item(index: int) -> int:
	if index < 0 or index >= items.size():
		return 0
	var id: String = items[index].id
	var refund := int(Defs.ITEM_PRICE[Defs.ITEMS[id].tier] * 0.6)
	if Defs.ITEMS[id].stats.has("revive"):
		revive_left = maxi(revive_left - int(Defs.ITEMS[id].stats["revive"]), 0)
	items.remove_at(index)
	recompute()
	return refund

func can_add_weapon(id: String, tier: int) -> bool:
	if _find_merge(id, tier) >= 0:
		return true
	return weapons.size() < MAX_WEAPONS

func _find_merge(id: String, tier: int) -> int:
	if tier >= 4:
		return -1
	for i in weapons.size():
		if weapons[i].id == id and weapons[i].tier == tier:
			return i
	return -1

func _has_mergeable_weapon() -> bool:
	for w in weapons:
		if w.tier < 4:
			return true
	return false

# 商店买武器：同级同款自动合成，返回 "merged" / "added" / "full"
func take_weapon(id: String, tier: int) -> String:
	if tier < 4:
		var idx := _find_merge(id, tier)
		if idx >= 0:
			weapons[idx].tier = tier + 1
			return "merged"
	if weapons.size() >= MAX_WEAPONS:
		return "full"
	weapons.append({"id": id, "tier": tier, "timer": 0.25})
	return "added"

func sell_weapon(index: int) -> int:
	if index < 0 or index >= weapons.size():
		return 0
	if weapons.size() <= 1:
		return -1
	var w: Dictionary = weapons[index]
	var refund := int(Defs.WEAPON_PRICE[w.tier] * 0.6)
	weapons.remove_at(index)
	return refund

func roll_shop() -> void:
	rerolls = 0
	reroll_cost = 2
	_roll_offers()

func _roll_offers() -> void:
	shop_offers.clear()
	var used := {}
	var weapons_full := weapons.size() >= MAX_WEAPONS
	var can_merge := weapons_full and _has_mergeable_weapon()
	for i in 4:
		var want_weapon := rng.randf() < (0.34 if weapons_full else 0.46)
		if want_weapon and weapons_full and not can_merge:
			want_weapon = false
		var offer := {}
		for attempt in 14:
			var tier := Defs.pick_tier(wave, get_stat("luck"), rng)
			if want_weapon:
				var id: String = Defs.WEAPON_ORDER[rng.randi() % Defs.WEAPON_ORDER.size()]
				if not can_add_weapon(id, tier):
					continue
				var key := "w_%s_%d" % [id, tier]
				if used.has(key):
					continue
				used[key] = true
				offer = {"kind": "weapon", "id": id, "tier": tier, "price": Defs.WEAPON_PRICE[tier], "sold": false}
				break
			else:
				var pool: Array = []
				for iid in Defs.ITEM_ORDER:
					if Defs.ITEMS[iid].tier == tier:
						pool.append(iid)
				if pool.is_empty():
					continue
				var id: String = pool[rng.randi() % pool.size()]
				var key := "i_%s" % id
				if used.has(key):
					continue
				used[key] = true
				offer = {"kind": "item", "id": id, "tier": tier, "price": Defs.ITEM_PRICE[tier], "sold": false}
				break
		if offer.is_empty():
			for iid in Defs.ITEM_ORDER:
				if Defs.ITEMS[iid].tier == 1 and not used.has("i_" + iid):
					used["i_" + iid] = true
					offer = {"kind": "item", "id": iid, "tier": 1, "price": Defs.ITEM_PRICE[1], "sold": false}
					break
		if not offer.is_empty():
			shop_offers.append(offer)

func buy_offer(index: int) -> Dictionary:
	if index < 0 or index >= shop_offers.size():
		return {"ok": false, "msg": ""}
	var o: Dictionary = shop_offers[index]
	if o.sold:
		return {"ok": false, "msg": "这件已经卖掉了"}
	if materials < o.price:
		return {"ok": false, "msg": "钢镚不够"}
	if o.kind == "weapon":
		var res := take_weapon(o.id, o.tier)
		if res == "full":
			return {"ok": false, "msg": "武器栏满了（最多 6 把）"}
		materials -= o.price
		o.sold = true
		recompute()
		var msg := "入手 %s" % Defs.weapon_display_name(o.id, o.tier)
		if res == "merged":
			msg = "合成！升到 %s" % Defs.weapon_display_name(o.id, o.tier + 1)
		return {"ok": true, "msg": msg, "merged": res == "merged"}
	materials -= o.price
	o.sold = true
	add_item(o.id)
	return {"ok": true, "msg": "入手 %s" % Defs.ITEMS[o.id].name}

func reroll() -> bool:
	if materials < reroll_cost:
		return false
	materials -= reroll_cost
	rerolls += 1
	reroll_cost = 2 + rerolls * 2
	_roll_offers()
	recompute()
	return true

func grant_harvest() -> int:
	var bonus := int(round(get_stat("harvest")))
	materials += bonus
	total_earned += bonus
	return bonus
