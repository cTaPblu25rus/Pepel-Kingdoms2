extends Node


const TITLES: = [[0, "Чужеземец"], [20, "Гражданин"], [60, "Рыцарь"], [120, "Барон"], [220, "Лорд"]]
const TUT: = [
	["Добудьте 5 древесины — подойдите к дереву и нажмите кнопку атаки", "wood5"], 
	["Откройте Сумку → Крафт и сделайте верстак", "bench"], 
	["Выберите верстак на панели и поставьте его кнопкой атаки", "bench_placed"], 
	["Поешьте или попейте: голод и жажда со временем убывают", "eat"], 
	["Поговорите с жителем города — у многих есть задания", "talk"], 
]

var world


func title_for(rep: int) -> String:
	var t: = "Чужеземец"
	for tt in TITLES:
		if rep >= int(tt[0]):
			t = tt[1]
	return t


func active() -> Array:
	return Game.state["quests"]



func start_tutorial_quiet() -> void :
	Game.set_flag("tut", 0)
	world.hud.banner("Обучение", TUT[0][0])


func start_tutorial() -> void :
	Game.set_flag("tut", 0)
	world.hud.story_intro()


func tut_text() -> String:
	var st: = int(Game.state["flags"].get("tut", 99))
	if st >= TUT.size():
		return ""
	return "Обучение: " + TUT[st][0]


func tut_check(ev: String = "") -> void :
	var st: = int(Game.state["flags"].get("tut", 99))
	if st >= TUT.size():
		return
	var key: String = TUT[st][1]
	var ok: = false
	match key:
		"wood5":
			ok = Game.count_item("wood") >= 5
		"bench":
			ok = Game.count_item("workbench") > 0 or ev == "bench_placed"
		"bench_placed":
			for n in get_tree().get_nodes_in_group("placed"):
				if n.get_meta("p")["o"] == "workbench":
					ok = true
		"eat":
			ok = ev == "eat"
		"talk":
			ok = ev == "talk"
	if ok:
		Game.set_flag("tut", st + 1)
		Game.sfx("quest.ogg")
		if st + 1 >= TUT.size():
			world.hud.banner("Обучение пройдено!", "Мир открыт: стройте, торгуйте, сражайтесь, любите")
			Game.P()["gold"] = int(Game.P()["gold"]) + 50
		else:
			world.hud.banner("Готово!", TUT[st + 1][0])
		tut_check(ev)



func offer_for(npc) -> Variant:
	if npc.job in ["child", "guard"] or npc.role != "":
		return null
	var day: int = Game.day()
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash("%s_%d_%d" % [npc.nid, day, int(Game.state["seed"])])
	var king: bool = npc.job in ["king", "queen"]
	var guild: bool = npc.job == "guild"
	if not king and not guild and rng.randf() > 0.55:
		return null
	var diff: float = world.difficulty_at(npc.position)
	var q: = {"id": "%s_d%d" % [npc.nid, day], "giver": npc.nid, "giver_name": npc.npc_name, "giver_job": npc.job, 
		"giver_pos": [npc.home.x, npc.home.y], "town": npc.town.get("name", ""), "kkey": npc.town.get("kkey", ""), 
		"have": 0, "state": "active", "rep": 8 if king else 3}
	var types: = ["hunt", "gather", "gather", "deliver", "den", "cave"]
	if king:
		types = ["den", "cave", "hunt"]
	if guild:
		types = ["hunt", "hunt", "den", "cave"]
	var ty: String = types[rng.randi() % types.size()]
	var gold: = 0
	match ty:
		"hunt":
			var pool: = ["slime", "snake", "zombie", "skeleton", "bat", "goblin", "bandit", "ghost"]
			var mob: String = pool[rng.randi() % pool.size()]
			q["mob"] = mob
			q["need"] = rng.randi_range(3, 7)
			q["title"] = "Охота: %s" % Db.MOBS[mob]["n"]
			q["desc"] = "Уничтожьте: %s ×%d. Затем вернитесь к %s." % [Db.MOBS[mob]["n"], q["need"], npc.npc_name]
			gold = 12 * int(q["need"])
		"gather":
			var items: = {"farmer": ["wood", "stone", "carrot", "corn", "wool"], "smith": ["iron_ore", "coal", "stone", "gold_ore"], "merchant": ["hide", "wool", "berries", "mushroom", "fish"], 
				"healer": ["mushroom", "berries", "slime", "bat_wing", "crystal"], "innkeeper": ["raw_meat", "raw_fish", "milk", "pumpkin"], "hunter": ["hide", "fang", "feather", "raw_meat"]}
			var lst: Array = items.get(npc.job, ["wood", "stone", "berries", "raw_meat"])
			var it: String = lst[rng.randi() % lst.size()]
			q["item"] = it
			q["need"] = rng.randi_range(3, 8)
			q["title"] = "Поручение: %s" % Db.iname(it)
			q["desc"] = "%s просит принести: %s ×%d." % [npc.npc_name, Db.iname(it), q["need"]]
			gold = int(Db.price(it) * int(q["need"]) * 1.8) + 10
		"deliver":
			var towns: Array = world.gen.nearest_towns(floori(npc.home.x / 32.0), floori(npc.home.y / 32.0), 3)
			var dest = null
			for t in towns:
				if t["name"] != npc.town.get("name", ""):
					dest = t
					break
			if dest == null:
				return null
			q["to_town"] = dest["name"]
			q["target"] = [int(dest["cx"]) * 32 + 16, int(dest["cy"]) * 32 + 16]
			q["need"] = 1
			q["title"] = "Доставка в %s" % dest["name"]
			q["desc"] = "Отнесите посылку любому жителю города %s." % dest["name"]
			gold = 40 + int(world.town_center_px(dest).distance_to(npc.position) / 60.0)
		"den":
			var den = _nearest_site(npc.position, "den")
			if den == null:
				return null
			q["den"] = den["id"]
			q["target"] = [int(den["tx"]) * 32 + 16, int(den["ty"]) * 32 + 16]
			q["need"] = 1
			q["title"] = "Логово: %s" % Db.MOBS[den["mob"]]["n"]
			q["desc"] = "Уничтожьте логово (%s) и вернитесь к %s." % [Db.MOBS[den["mob"]]["n"], npc.npc_name]
			gold = 120
		"cave":
			var cave = _nearest_site(npc.position, "cave")
			if cave == null:
				return null
			q["cave"] = cave["id"]
			q["target"] = [int(cave["tx"]) * 32 + 16, int(cave["ty"]) * 32 + 16]
			q["need"] = 1
			q["title"] = "Древний артефакт"
			q["desc"] = "В пещере неподалёку спрятан артефакт. Найдите его в сундуке и принесите %s." % npc.npc_name
			gold = 150
	q["type"] = ty
	q["gold"] = int(gold * (0.8 + diff * 0.4) * (1.6 if king else 1.0))
	if guild:
		var rk: int = world.hud.talks.guild_rank()
		q["gold"] = int(q["gold"] * (1.5 + rk * 0.3))
		q["title"] = "Контракт: " + str(q["title"])
		if q.has("need") and q["type"] == "hunt":
			q["need"] = int(q["need"]) + rk * 2
	q["xp"] = int(q["gold"] * 0.8)
	return q


func _nearest_site(p: Vector2, kind: String):
	var reg: Vector2i = world.gen.region_of(floori(p.x / 32.0), floori(p.y / 32.0))
	var best = null
	var bd: = 1000000000.0
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			for s in world.gen.region_sites(reg.x + dx, reg.y + dy):
				if s["kind"] != kind:
					continue
				if kind == "den" and Game.flag("den_" + str(s["id"])):
					continue
				var d: = Vector2(int(s["tx"]) * 32, int(s["ty"]) * 32).distance_to(p)
				if d < bd and d > 300.0:
					bd = d
					best = s
	return best


func is_taken(q) -> bool:
	if q == null:
		return true
	if Game.flag("qdone_" + str(q["id"])):
		return true
	for a in active():
		if a["id"] == q["id"]:
			return true
	return false


func accept(q: Dictionary) -> void :
	if is_taken(q) or active().size() >= 8:
		if active().size() >= 8:
			world.hud.toast("Слишком много заданий (макс. 8)", Color(1, 0.6, 0.5))
		return
	var qq: Dictionary = q.duplicate(true)
	for a in active():
		a["tracked"] = false
	qq["tracked"] = true
	active().append(qq)
	if qq["type"] == "deliver":
		Game.add_item("package", 1)
	Game.sfx("quest.ogg")
	world.hud.banner("Новое задание", qq["title"])
	on_item()



func on_kill(m) -> void :
	for q in active():
		if q["type"] == "hunt" and q["state"] == "active" and q["mob"] == m.kind:
			q["have"] = int(q["have"]) + 1
			if int(q["have"]) >= int(q["need"]):
				q["state"] = "ready"
				world.hud.banner("Задание выполнено", "Вернитесь к " + str(q["giver_name"]))
				Game.sfx("quest.ogg")


func on_item() -> void :
	tut_check()
	for q in active():
		if q["type"] == "gather":
			var c: = Game.count_item(q["item"])
			q["have"] = min(c, int(q["need"]))
			var was: String = q["state"]
			q["state"] = "ready" if c >= int(q["need"]) else "active"
			if was == "active" and q["state"] == "ready":
				world.hud.banner("Всё собрано", "Отнесите %s" % q["giver_name"])
		elif q["type"] == "cave" and q["state"] == "active" and Game.count_item("artifact") > 0:
			q["state"] = "ready"
			world.hud.banner("Артефакт найден!", "Вернитесь к " + str(q["giver_name"]))


func on_den_cleared(did: String) -> void :
	for q in active():
		if q["type"] == "den" and q["den"] == did:
			q["state"] = "ready"


func on_enter_cave(cid: String) -> void :
	pass


func on_cave_chest(cid: String, pos: Vector2) -> void :
	for q in active():
		if q["type"] == "cave" and q["cave"] == cid and q["state"] == "active" and Game.count_item("artifact") == 0:
			world.drop_item("artifact", 1, pos)


func on_new_day() -> void :
	pass


func has_turn_in(nid: String) -> bool:
	for q in active():
		if q["state"] == "ready" and q["giver"] == nid:
			return true
	return false



func turn_in(npc) -> Array:
	var done: Array = []
	for q in active().duplicate():
		var ok: = false
		if q["state"] == "ready" and q["giver"] == npc.nid:
			ok = true
			if q["type"] == "gather":
				if not Game.remove_item(q["item"], int(q["need"])):
					ok = false
			elif q["type"] == "cave":
				Game.remove_item("artifact", 1)
		elif q["type"] == "deliver" and npc.town.get("name", "") == q.get("to_town", "") and npc.role == "":
			ok = Game.remove_item("package", 1)
		if ok:
			_reward(q)
			done.append(q["title"])
	return done


func _reward(q: Dictionary) -> void :
	active().erase(q)
	if str(q.get("giver", "")).begins_with("guild_"):
		world.hud.talks.on_contract_done()
	Game.set_flag("qdone_" + str(q["id"]))
	Game.state["quests_done"] = int(Game.state["quests_done"]) + 1
	var P: Dictionary = Game.P()
	P["gold"] = int(P["gold"]) + int(q["gold"])
	world.add_xp(int(q["xp"]))
	var kk: String = q.get("kkey", "")
	if kk != "":
		var rep: Dictionary = Game.state["rep"]
		var before: = int(rep.get(kk, 0))
		rep[kk] = before + int(q["rep"])
		var t0: = title_for(before)
		var t1: = title_for(int(rep[kk]))
		if t0 != t1:
			world.hud.banner("Новый титул: " + t1, "Королевство " + world.gen.kingdom_name(Vector2i(int(kk.split(",")[0]), int(kk.split(",")[1]))))
			P["gold"] = int(P["gold"]) + 100
	Game.sfx("coin.ogg")
	world.hud.toast("Награда: %d золота, %d опыта" % [q["gold"], q["xp"]], Color(1, 0.85, 0.3))
	if active().size() > 0 and tracked() == null:
		active()[0]["tracked"] = true


func tracked() -> Variant:
	for q in active():
		if q.get("tracked", false):
			return q
	return null


func target_of(q) -> Variant:
	if q == null:
		return null
	if q["state"] == "ready":
		return world._v(q["giver_pos"])
	if q.has("target"):
		return world._v(q["target"])
	if q["type"] == "hunt":
		var best = null
		var bd: = 900.0
		for m in world.mobs():
			if m.kind == q["mob"] and not m.dead:
				var d: float = m.position.distance_to(world.player.position)
				if d < bd:
					bd = d
					best = m.position
		return best
	return null


func tracker_text() -> String:
	var tt: = tut_text()
	if tt != "":
		return tt
	var qv = tracked()
	if qv == null:
		return ""
	var q: Dictionary = qv
	var s: String = q["title"]
	if q["state"] == "ready":
		s += " — сдать: " + str(q["giver_name"])
	elif q["type"] in ["hunt", "gather"]:
		s += " (%d/%d)" % [int(q["have"]), int(q["need"])]
	return s
