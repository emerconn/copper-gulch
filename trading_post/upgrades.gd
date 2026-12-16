class_name Upgrades
extends RefCounted
## A fresh deck belongs to each run. Only the tonic can be bought again at another stop.

enum Item { DEADEYE, SPURS, TUMBLEWEED, STAR, QUICK_DRAW, BUCKSKIN, TONIC, BANDOLIER }

const TITLES := [
	"Deadeye",
	"Silver Spurs",
	"Tumbleweed",
	"Tin Star",
	"Quick Draw",
	"Buckskin",
	"Tonic",
	"Bandolier"
]
const DETAILS := [
	"+1 damage per hit",
	"+25% move speed",
	"Roll every 1.4s",
	"+1 heart, filled",
	"25% less shot delay",
	"+0.6s safety after hits",
	"Heal up to 2 hearts",
	"+2 shots per reload"
]
const PRICES := [24, 13, 14, 16, 19, 12, 7, 15]
const PERKS := [
	Item.DEADEYE,
	Item.SPURS,
	Item.TUMBLEWEED,
	Item.STAR,
	Item.QUICK_DRAW,
	Item.BUCKSKIN,
	Item.BANDOLIER
]

var owned: Array[int] = []
var choices: Array[int] = []
var stock: Array[int] = []
var sold: Array[int] = []
var selected := -1


func _draw_perks() -> Array[int]:
	var pool: Array[int] = []
	for perk in PERKS:
		if perk not in owned:
			pool.append(perk)
	pool.shuffle()
	return pool


func deal() -> void:
	selected = -1
	choices = _draw_perks().slice(0, 3)
	sold.clear()
	stock.clear()


func choose(slot: int, hero: Gunhand) -> bool:
	if selected != -1 or slot < 0 or slot >= choices.size():
		return false
	selected = choices[slot]
	_apply(selected, hero)
	stock = _draw_perks().slice(0, 2)
	stock.append(Item.TONIC)
	return true


func unavailable(item: int, hero: Gunhand, cash: int) -> String:
	if item in sold:
		return "Sold"
	if item == Item.TONIC and hero.hp == hero.max_hp:
		return "Full health"
	if cash < PRICES[item]:
		return "Need $%d more" % (PRICES[item] - cash)
	return ""


func purchase(slot: int, hero: Gunhand, cash: int) -> int:
	if slot < 0 or slot >= stock.size():
		return 0
	var item := stock[slot]
	if not unavailable(item, hero, cash).is_empty():
		return 0
	sold.append(item)
	_apply(item, hero)
	return PRICES[item]


func _apply(item: int, hero: Gunhand) -> void:
	if item == Item.TONIC:
		hero.hp = mini(hero.hp + 2, hero.max_hp)
		return
	owned.append(item)
	match item:
		Item.STAR:
			hero.max_hp += 1
			hero.hp += 1
		Item.TUMBLEWEED:
			hero.roll_cooldown = 1.4
		Item.SPURS:
			hero.speed_scale = 1.25
		Item.QUICK_DRAW:
			hero.fire_scale = 0.75
		Item.DEADEYE:
			hero.damage += 1
		Item.BUCKSKIN:
			hero.hit_protection += 0.6
		Item.BANDOLIER:
			hero.gun.capacity += 2
			hero.gun.refill()
