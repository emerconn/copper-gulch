extends SceneTree

var failed := false


func check(condition: bool, description: String) -> void:
	if not condition:
		failed = true
		push_error(description)


func _initialize() -> void:
	seed(123)
	var hero := Gunhand.new(Gunhand.Role.COWBOY, Vector2.ZERO)
	check(hero.gun.capacity == 6, "A fresh run should start with six shots")
	var deck := Upgrades.new()
	for stop in 2:
		deck.deal()
		check(deck.choices.size() == 3, "Each reward should offer three perks")
		for item in deck.choices:
			check(item not in deck.owned and deck.choices.count(item) == 1, "Duplicate perk")
		check(not deck.choose(-1, hero), "Invalid slot accepted")
		check(deck.choose(stop, hero), "Expected one free upgrade")
		check(not deck.choose(1, hero), "Only one free choice per stop")
		check(deck.stock.size() == 3, "The shop needs two perks and a tonic")
		check(deck.purchase(2, hero, 100) == 0, "No charge at full health")
		hero.hp -= 1
		check(deck.purchase(2, hero, 6) == 0 and hero.hp == hero.max_hp - 1, "Cannot afford tonic")
		check(deck.purchase(2, hero, 7) == 7 and hero.hp == hero.max_hp, "Heal up to max HP")
		hero.hp -= 1
		check(deck.purchase(2, hero, 20) == 0, "Tonic already sold")
		hero.hp += 1
		for slot in 2:
			var item := deck.stock[slot]
			var price: int = Upgrades.PRICES[item]
			check(item not in deck.owned, "Shop offered an equipped item")
			check(deck.purchase(slot, hero, price - 1) == 0, "Cannot overspend")
			check(deck.purchase(slot, hero, price) == price, "Exact funds should work")
			check(deck.purchase(slot, hero, price) == 0, "Cannot buy an item twice")
	# Exercise the seventh perk left after two free picks and four purchases.
	deck.deal()
	check(deck.choices.size() == 1 and deck.choose(0, hero), "Missing final perk")
	check(hero.gun.capacity == 8 and hero.gun.rounds == 8, "Bandolier should add two loaded shots")
	for i in 8:
		check(hero.gun.fire(1) == 1, "Bandolier started reloading early")
	check(hero.gun.is_reloading(), "Eight shots should trigger a reload")
	hero.gun.tick(SixShooter.DURATION)
	check(hero.gun.rounds == 8, "Reload lost the extra shots")
	check(hero.max_hp == 6 and hero.hp == 6, "Tin Star must add a filled heart")
	check(hero.damage == 2 and hero.fire_scale == 0.75, "Offensive perks did not apply")
	check(hero.speed_scale == 1.25 and hero.roll_cooldown == 1.4, "Movement perks did not apply")
	check(is_equal_approx(hero.hit_protection, 1.65), "Buckskin did not apply")
	hero.free()
	quit(1 if failed else 0)
