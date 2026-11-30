extends RefCounted

const REALMS := ["rift:ember", "rift:glass"]
const NAMES := ["Пепельная переправа", "Стеклянное море"]
const BOSSES := ["ash_regent", "glass_oracle"]
const UI := preload("res://scripts/ui.gd")

static func campaign(key: String) -> Dictionary:
	var fronts: Dictionary = Game.state.get("frontiers", {})
	if not fronts.has(key):
		fronts[key] = {"army": 15, "enemy": 24, "day": Game.day(), "truce": false, "victory": false}
	Game.state["frontiers"] = fronts
	var f: Dictionary = fronts[key]
	var days := maxi(0, Game.day() - int(f.day))
	if days > 0 and not f.truce and not f.victory:
		var rounds := mini(days, 24)
		for i in rounds:
			var damage := maxi(1, int(f.army) / 5)
			f.army = maxi(0, int(f.army) - maxi(1, int(f.enemy) / 8))
			f.enemy = maxi(0, int(f.enemy) - damage) if damage > 1 or f.army > 0 else f.enemy
			if f.enemy == 0:
				f.victory = true
				break
	f.day = Game.day()
	return f

static func council(hud) -> void:
	var list: VBoxContainer = hud._scroll(hud._window("Пограничный совет", 478, 320))
	if Net.guest() or hud.world.mode != "over":
		list.add_child(UI.label("Совет доступен хозяину мира на поверхности.", 12))
		return
	var key: String = hud.world.kingdom_key_here()
	var xy := key.split(",")
	var home := Vector2i(int(xy[0]), int(xy[1]))
	var f := campaign(key)
	var other: String = hud.world.gen.kingdom_name(home + Vector2i.RIGHT)
	list.add_child(UI.title(hud.world.gen.kingdom_name(home) + "  ·  " + other, 14))
	var status := "Соглашение о мире" if f.truce else ("Рубеж удержан" if f.victory else "Война за переправу")
	list.add_child(UI.label("%s   ·   Ополчение %d   ·   Силы соседа %d" % [status, f.army, f.enemy], 11))
	if not f.truce and not f.victory:
		list.add_child(UI.label("На рассвете армии вступают в бой. Совет принимает ваше решение.", 10))
		for option in [["Снарядить 8 бойцов · 12 зол.", 12], ["Отправить посла · 24 зол.", 24]]:
			var cost: int = option[1]
			var b := UI.button(option[0], null, func():
				if Game.P().gold < cost or f.victory or f.truce or not list.is_visible_in_tree():
					return
				list.hide()
				Game.P().gold -= cost
				if cost == 12:
					f.army += 8
				else:
					f.truce = true
				hud.world.autosave()
				council(hud))
			b.disabled = Game.P().gold < cost
			list.add_child(b)
	var chapter := int(Game.state.get("rift_chapter", 0))
	list.add_child(UI.title("Летопись переправы", 14))
	var narrative := ["Гонец принёс оплавленную корону. За переправой кто-то снова зажёг погребальные башни.", "Регент пал. В его короне остался осколок моря. По ту сторону стекла вас ждёт Оракул.", "Оракул отпустил пленников. Караваны снова идут через переправу, и летопись хранит ваше имя."]
	var story := UI.label(narrative[clampi(chapter, 0, 2)], 11)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(story)
	if chapter < 2:
		var gate := UI.button("Открыть разлом · " + str(NAMES[chapter]), null, func():
			hud._close()
			hud.world.enter_cave(REALMS[chapter])
			hud.world.autosave())
		gate.disabled = not f.truce and not f.victory
		list.add_child(gate)
		if gate.disabled:
			list.add_child(UI.label("Чтобы открыть путь, заключите мир или удержите рубеж.", 10))

static func populate(world, chapter: int) -> void:
	var cells: Array = world.cave_data.floor
	var champion := Vector2.ZERO
	var distance := -1.0
	for cell: Vector2i in cells:
		var at: Vector2 = world.cave_node.position + Vector2(cell * 32) + Vector2(16,16)
		var d := at.distance_squared_to(world.player.position)
		if d > distance:
			distance = d
			champion = at
	if distance >= 0 and int(Game.state.get("rift_chapter", 0)) == chapter:
		world.spawn_mob(BOSSES[chapter], champion, "cave", 1.0)
	for i in mini(12, cells.size()):
		var at: Vector2 = world.cave_node.position + Vector2(cells[i] * 32) + Vector2(16,16)
		if at.distance_to(world.player.position) > 240:
			world.spawn_mob("skeleton" if chapter == 0 else "eyeball", at, "cave", 1.0 + chapter * 0.25)
	world.hud.banner(NAMES[chapter], "Найдите хранителя разлома. Лестница ведёт обратно.")

static func defeated(world, kind: String) -> void:
	var chapter := BOSSES.find(kind)
	if chapter < 0 or int(Game.state.get("rift_chapter", 0)) != chapter:
		return
	Game.state["rift_chapter"] = chapter + 1
	Game.P().gold += 50 * (chapter + 1)
	world.hud.banner("Разлом запечатан", "Вернитесь в пограничный совет")
	world.autosave()

static func field_patrol(world, pos: Vector2) -> bool:
	var key: String = world.kingdom_key_here()
	var fronts: Dictionary = Game.state.get("frontiers", {})
	if not fronts.has(key):
		return false
	var f := campaign(key)
	if f.truce or f.victory or f.enemy <= 0 or f.get("patrol_day", 0) == Game.day():
		return false
	var positions: Array[Vector2] = []
	for offset in [Vector2.ZERO, Vector2(32, 0), Vector2(0, 32)]:
		var spot: Vector2 = pos + offset
		if world.tile_code(floori(spot.x / 32), floori(spot.y / 32)) != world.gen.WATER and not world.safe_at(spot):
			positions.append(spot)
	if positions.is_empty():
		return false
	f.patrol_day = Game.day()
	for i in mini(int(f.enemy), positions.size()):
		world.spawn_mob("border_scout", positions[i], "patrol:" + key, 1.0)
	world.hud.toast("Дозор противника вышел на тракт.", Color("#ffcf85"))
	return true

static func patrol_loss(tag: String) -> void:
	if not tag.begins_with("patrol:"):
		return
	var f := campaign(tag.trim_prefix("patrol:"))
	if not f.truce:
		f.enemy = maxi(0, int(f.enemy) - 1)
		f.victory = f.enemy == 0
