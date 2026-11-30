extends RefCounted


const UI: = preload("res://scripts/ui.gd")
const LpcScript: = preload("res://scripts/lpc.gd")

var hud
var world
var god: = false
var noclip: = false
var infinite: = false
var speed: = 1.0
var time_mul: = 1.0
var overlay: = true
var tab: = "player"


static func enabled() -> bool:
	return OS.has_feature("dev") or "--dev" in OS.get_cmdline_user_args()


func _init(h) -> void :
	hud = h
	world = h.world


func tick() -> void :
	var p = world.player
	var P: Dictionary = Game.P()
	if god:
		P["hp"] = float(P["max_hp"])
	if infinite:
		P["st"] = 100.0
		P["mp"] = float(P["max_mp"])
		P["food"] = 100.0
		P["drink"] = 100.0
	p.collision_mask = 0 if noclip else (1 | 4 | 8)
	p.set_meta("speed_mul", speed)


func overlay_text() -> String:
	if not overlay:
		return ""
	var p: Vector2 = world.player.position
	var tx: = floori(p.x / 32.0)
	var ty: = floori(p.y / 32.0)
	return "DEV  FPS %d  тайл %d,%d  биом %s  чанков %d  существ %d  %s%s%s" % [Engine.get_frames_per_second(), tx, ty, world.gen.biome(tx, ty), world.chunks.size(), world.mobs().size(), 
		"БЕССМ " if god else "", "СКВОЗЬ " if noclip else "", "x%.0f" % speed if speed != 1.0 else ""]


func open() -> void :
	var v: VBoxContainer = hud._window("Меню разработчика", 600, 340)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	v.add_child(tabs)
	for t in [["player", "Игрок"], ["items", "Предметы"], ["world", "Мир"], ["mobs", "Существа"], ["social", "Люди"], ["scenes", "Сцены"]]:
		var b: = UI.button(t[1], null, func():
			tab = t[0]
			open(), Vector2(92, 26), 10)
		if t[0] == tab:
			b.add_theme_stylebox_override("normal", UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6))
		tabs.add_child(b)
	var body: VBoxContainer = hud._scroll(v)
	var grid: = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	var bs: = Vector2(180, 28)
	var add: = func(txt: String, cb: Callable):
		grid.add_child(UI.button(txt, null, func():
			cb.call()
			hud.toast("DEV: " + txt, Color(0.6, 1, 0.9)), bs, 10))
	var P: Dictionary = Game.P()
	match tab:
		"player":
			add.call("Бессмертие: " + ("ВКЛ" if god else "выкл"), func():
				god = not god
				open())
			add.call("Бесконечные силы: " + ("ВКЛ" if infinite else "выкл"), func():
				infinite = not infinite
				open())
			add.call("Сквозь стены: " + ("ВКЛ" if noclip else "выкл"), func():
				noclip = not noclip
				open())
			add.call("Скорость x%.0f" % speed, func():
				speed = 1.0 if speed >= 4.0 else speed * 2.0
				open())
			add.call("+1 уровень", func(): world.add_xp(world.xp_needed() - int(P["xp"])))
			add.call("+5 уровней", func():
				for i in 5:
					world.add_xp(world.xp_needed() - int(P["xp"])))
			add.call("+1000 золота", func(): P["gold"] = int(P["gold"]) + 1000)
			add.call("+5 очков навыков", func(): P["sp"] = int(P.get("sp", 0)) + 5)
			add.call("Все навыки на максимум", func():
				P["skills"] = {}
				for sk in Game.SKILLS.keys():
					P["skills"][sk] = Game.SKILL_MAX)
			add.call("Улучшить всё снаряжение +1", func():
				if not P.has("upg"):
					P["upg"] = {}
				for s2 in Game.inv():
					if not s2.is_empty() and Db.item(s2["id"]).get("t", "") in ["weapon", "tool", "armor"]:
						P["upg"][s2["id"]] = min(5, Game.upg(s2["id"]) + 1))
			add.call("Стройматериалы ×20 (всё для дома)", func():
				for id2 in Db.ITEMS.keys():
					if Db.ITEMS[id2].get("t", "") == "place" and id2 != "plot":
						Game.add_item(id2, 20 if Game.max_stack(id2) > 1 else 1))
			add.call("Наковальня", func(): hud.open_anvil())
			add.call("Полное восстановление", func():
				P["hp"] = float(P["max_hp"])
				P["mp"] = float(P["max_mp"])
				P["st"] = 100.0
				P["food"] = 100.0
				P["drink"] = 100.0)
			add.call("Голод и жажда до 5", func():
				P["food"] = 5.0
				P["drink"] = 5.0)
			for k in Db.PROFESSIONS.keys():
				add.call("Профессия: " + Db.PROFESSIONS[k]["n"], func():
					P["prof"] = k
					hud.prof_icon = load(Db.PROFESSIONS[k]["icon"]))
			add.call("Обзор: " + ("ВКЛ" if overlay else "выкл"), func():
				overlay = not overlay
				open())
			add.call("Умереть (тест)", func():
				hud._close()
				world.player.die())
		"items":
			grid.columns = 8
			for id in Db.ITEMS.keys():
				var b: = UI.slot({"id": id, "c": 1}, 40)
				b.tooltip_text = Db.iname(id)
				b.pressed.connect( func():
					var n: = 10 if Game.max_stack(id) > 1 else 1
					Game.add_item(id, n)
					world.quests.on_item()
					hud.toast("+%d %s" % [n, Db.iname(id)], Color(0.6, 1, 0.9)))
				grid.add_child(b)
		"world":
			for h in [[6.0, "Утро"], [12.0, "Полдень"], [19.5, "Вечер"], [23.0, "Ночь"]]:
				add.call("Время: " + h[1], func():
					var m: float = Game.minutes()
					Game.state["time"] = floorf(m / Game.DAY_MIN) * Game.DAY_MIN + float(h[0]) * 60.0)
			add.call("+1 день", func(): Game.state["time"] = Game.minutes() + Game.DAY_MIN)
			add.call("Время x%.0f" % time_mul, func():
				time_mul = 1.0 if time_mul >= 8.0 else time_mul * 2.0
				Engine.time_scale = 1.0
				world.time_mul = time_mul
				open())
			add.call("Вырастить урожай", func():
				for n in hud.get_tree().get_nodes_in_group("placed"):
					var a: Dictionary = n.get_meta("p")
					if a["o"] == "plot" and a["d"].has("crop"):
						a["d"]["prog"] = 99999.0
						world._refresh_crop(n))
			add.call("Открыть карту вокруг", func():
				var pc: = Vector2i(floori(world.player.position.x / 512.0), floori(world.player.position.y / 512.0))
				for dy in range(-30, 31):
					for dx in range(-30, 31):
						Game.state["explored"]["%d,%d" % [pc.x + dx, pc.y + dy]] = true)
			add.call("Сохранить", func(): world.autosave())
			add.call("ТП: ближайший город", func(): _tp_town(false))
			add.call("ТП: столица", func(): _tp_town(true))
			add.call("ТП: пещера", func(): _tp_site("cave"))
			add.call("ТП: логово", func(): _tp_site("den"))
			add.call("ТП: дом", func():
				if Game.state["home"].size() == 2:
					_tp(Vector2(int(Game.state["home"][0]) * 32 + 16, int(Game.state["home"][1]) * 32 + 80)))
			add.call("ТП: 3000 пикс. на восток", func(): _tp(world.player.position + Vector2(3000, 0)))
			add.call("Войти в пещеру здесь", func():
				hud._close()
				world.enter_cave("dev_%d" % randi()))
			add.call("Выйти из пещеры", func():
				hud._close()
				world.exit_cave())
			add.call("Все задания выполнены", func():
				for q in world.quests.active():
					q["state"] = "ready"
					if q["type"] == "gather":
						Game.add_item(q["item"], int(q["need"]))
					if q["type"] == "cave":
						Game.add_item("artifact", 1))
			add.call("Пропустить обучение", func(): Game.set_flag("tut", 99))
		"mobs":
			grid.columns = 4
			for k in Db.MOBS.keys():
				grid.add_child(UI.button(Db.MOBS[k]["n"], null, func():
					var a: = randf() * TAU
					world.spawn_mob(k, world.player.position + Vector2(cos(a), sin(a)) * 90.0, "wild")
					hud.toast("Призван: " + Db.MOBS[k]["n"], Color(0.6, 1, 0.9)), Vector2(136, 28), 10))
			grid.add_child(UI.button("Убить всех врагов", null, func():
				for m in world.mobs():
					if m.hostile:
						m.take_damage(99999.0, m.position + Vector2(1, 0)), Vector2(136, 28), 10))
			grid.add_child(UI.button("Убрать всех", null, func():
				for m in world.mobs():
					m.queue_free(), Vector2(136, 28), 10))
		"social":
			add.call("Гильдия: вступить / ранг +1", func():
				var g: Dictionary = hud.talks.guild()
				if not g["member"]:
					g["member"] = true
				else:
					hud.talks.on_contract_done()
					for i in 4:
						hud.talks.on_contract_done())
			add.call("Войти в ближайший дом", func():
				var best = null
				var bd: = 1000000000.0
				for d in world.get_tree().get_nodes_in_group("town_door"):
					var dd: float = d.position.distance_to(world.player.position)
					if dd < bd:
						bd = dd
						best = d
				if best != null:
					hud._close()
					world.enter_house(best.get_meta("house")))
			add.call("Ближайший житель: 70♥ (признание)", func():
				var n = _nearest_npc()
				if n != null:
					n.rel()["aff"] = 70
					n.rel()["status"] = "friend"
					n.rel()["confessed"] = false)
			add.call("Ближайший житель: 100♥", func():
				var n = _nearest_npc()
				if n != null:
					n.rel()["aff"] = 100
					n.rel()["status"] = "dating")
			add.call("Свадьба с ближайшим", func():
				var n = _nearest_npc()
				if n == null:
					return
				if Game.state["home"].size() != 2:
					var t: Vector2i = world.tile_of(world.player.position)
					Game.state["home"] = [t.x, t.y + 3]
				n.rel()["aff"] = 100
				n.rel()["status"] = "dating"
				Game.add_item("ring", 1)
				hud._close()
				hud.talks._propose(n))
			add.call("Родить ребёнка", func():
				if Game.state["spouse"].is_empty():
					hud.toast("Сначала свадьба", Color(1, 0.6, 0.5))
					return
				Game.state["spouse"]["baby_due"] = Game.minutes() - 1.0
				hud._close()
				world._family_morning()
				if world.pending_scene.is_valid():
					var cb: Callable = world.pending_scene
					world.pending_scene = Callable()
					cb.call())
			add.call("Развод (сброс семьи)", func():
				Game.state["spouse"] = {}
				Game.state["children"] = []
				world.spawn_family())
			add.call("Репутация +100", func():
				var kk: String = world.kingdom_key_here()
				Game.state["rep"][kk] = int(Game.state["rep"].get(kk, 0)) + 100)
			add.call("Новые задания у всех", func():
				for n in hud.get_tree().get_nodes_in_group("npc"):
					if n.role == "":
						n.offer = world.quests.offer_for(n))
		"scenes":
			add.call("Пролог «Ночь пепла»", func():
				hud._close()
				world.cutscene.prologue())
			add.call("Аудиенция у короля", func():
				var k = null
				for n in hud.get_tree().get_nodes_in_group("npc"):
					if n.job == "king":
						k = n
				if k == null:
					hud.toast("Король не рядом — ТП в столицу", Color(1, 0.6, 0.5))
					return
				hud._close()
				world.cutscene.king_audience(k))
			add.call("Сцена свадьбы", func():
				var n = _nearest_npc()
				if n != null:
					hud._close()
					world.cutscene.wedding(n))
			add.call("Сцена рождения", func():
				var rng: = RandomNumberGenerator.new()
				var ch: = {"name": "Малыш", "gender": "m", "look": LpcScript.random_look(rng, "m", "child", true)}
				if Game.state["spouse"].is_empty():
					hud.toast("Нужна семья (вкладка Люди)", Color(1, 0.6, 0.5))
					return
				hud._close()
				world.cutscene.birth(ch))


func _nearest_npc():
	var best = null
	var bd: = 1000000000.0
	for n in hud.get_tree().get_nodes_in_group("npc"):
		if n.role != "" or n.is_child or n.job in ["king", "queen"]:
			continue
		var d: float = n.position.distance_to(world.player.position)
		if d < bd:
			bd = d
			best = n
	if best == null:
		hud.toast("Рядом нет жителей — ТП в город", Color(1, 0.6, 0.5))
	return best


func _tp(p: Vector2) -> void :
	if world.mode == "cave":
		world.exit_cave()
	world.player.position = p
	world.camera.reset_smoothing()
	world._update_chunks(true)
	hud._close()


func _tp_town(capital: bool) -> void :
	var p: Vector2 = world.player.position
	if capital:
		var reg: Vector2i = world.gen.region_of(floori(p.x / 32.0), floori(p.y / 32.0))
		var k: Vector2i = world.gen.kingdom_key(reg.x, reg.y)
		var t: Dictionary = world.gen.town(k.x * 4 + 1, k.y * 4 + 1)
		_tp(world.town_center_px(t) + Vector2(0, 120))
		return
	var ts: Array = world.gen.nearest_towns(floori(p.x / 32.0), floori(p.y / 32.0), 3)
	for t in ts:
		if world.town_center_px(t).distance_to(p) > 600.0:
			_tp(world.town_center_px(t) + Vector2(0, 120))
			return


func _tp_site(kind: String) -> void :
	var s = world.quests._nearest_site(world.player.position, kind)
	if s != null:
		_tp(Vector2(int(s["tx"]) * 32 + 16, int(s["ty"]) * 32 + 110))
