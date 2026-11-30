extends RefCounted

# Persistent, deterministic town simulation. Existing saves need no migration.
const SEASONS = ["Весна", "Лето", "Осень", "Зима"]
const EVENTS = ["Обычный день", "Ярмарка", "Богатый урожай", "Нехватка припасов", "Прибытие каравана"]
static func season(day: int) -> String:
	return SEASONS[posmod(floori(float(day - 1) / 14.0), 4)]

static func profile(town: Dictionary, day: int, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%s:%d" % [seed, str(town.get("rx", 0)), str(town.get("ry", 0)), day])
	var event: int = rng.randi_range(0, 9)
	event = event if event < 5 else 0
	var supply: int = rng.randi_range(65, 110)
	var prosperity: int = rng.randi_range(45, 80)
	if season(day) == "Зима":
		supply -= 15
	match event:
		1: prosperity += 10
		2: supply += 25
		3: supply -= 25
		4: supply += 15
	supply = clampi(supply, 30, 140)
	return {"season": season(day), "event": EVENTS[event], "supply": supply, "prosperity": prosperity, "price": clampf(1.0 + (90.0 - supply) / 180.0, 0.75, 1.35)}

static func current(town: Dictionary) -> Dictionary:
	return profile(town, Game.day(), int(Game.state.get("seed", 0)))

# Markets recover three units of demand per game day.
static func market(town: Dictionary) -> Dictionary:
	var key := "%d,%d" % [town.get("rx", 0), town.get("ry", 0)]
	var markets: Dictionary = Game.state.get("markets", {})
	var book: Dictionary = markets.get(key, {"day": Game.day(), "demand": 0})
	var elapsed := maxi(0, Game.day() - int(book.day))
	book.demand = int(move_toward(float(book.demand), 0.0, elapsed * 3.0))
	book.day = Game.day()
	markets[key] = book
	Game.state["markets"] = markets
	return book

static func traded(town: Dictionary, amount: int) -> void:
	if town.is_empty() or Net.guest():
		return
	var book := market(town)
	book.demand = clampi(int(book.demand) + amount, -20, 20)

static func news(town: Dictionary) -> String:
	var p := current(town)
	return "%s • %s • Припасы: %d%%" % [p["season"], p["event"], p["supply"]]

static func price_factor(town: Dictionary) -> float:
	if town.is_empty():
		return 1.0
	var modifier := 0.0
	if not Net.guest():
		modifier = market(town).demand * 0.012
		var front: Dictionary = Game.state.get("frontiers", {}).get(town.get("kkey", ""), {})
		if not front.is_empty():
			modifier += -0.08 if front.truce or front.victory else 0.12
	return clampf(float(current(town)["price"]) + modifier, 0.65, 1.65)

static func remember(npc_id: String) -> void:
	if Net.guest() or npc_id.is_empty():
		return
	var history: Dictionary = Game.state.get("living_contacts", {})
	var entry: Dictionary = history.get(npc_id, {})
	entry["visits"] = mini(9999, int(entry.get("visits", 0)) + 1)
	entry["last_day"] = Game.day()
	history[npc_id] = entry
	Game.state["living_contacts"] = history

static func familiar(npc_id: String) -> bool:
	var history: Dictionary = Game.state.get("living_contacts", {})
	return int(history.get(npc_id, {}).get("visits", 0)) >= 3
