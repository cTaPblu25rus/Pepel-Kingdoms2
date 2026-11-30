extends RefCounted


var T
var dlg

const START_GEAR: = {"warrior": {"sword_wood": 1}, "hunter": {"bow": 1, "arrow": 30}, "mage": {"staff": 1, "potion_mp": 2}, 
	"farmer": {"hoe": 1, "can": 1, "seed_carrot": 4}, "smith": {"pickaxe": 1, "axe": 1}, "merchant": {"flowers": 2}}


const SHORT: = {"warrior": "+40 здоровья, меч", "hunter": "лук, добыча x2", "mage": "чары, +50 маны", "farmer": "урожай x2", "smith": "руда x2", "merchant": "выгодная торговля", 
	"paladin": "свет против нежити", "knight": "броня, -20% урона", "berserker": "+45% урона", "rogue": "скорость, золото", "ranger": "лук и скорость", 
	"mercenary": "золото x2", "warlock": "чары ночью", "elementalist": "свитки +50%", "cleric": "лечение, свет", "druid": "природа, лечение", 
	"alchemist": "сильные зелья", "bard": "обаяние, скидки", "scholar": "+30% опыта", "lumberjack": "дерево x2", "miner": "руда x2", 
	"fisher": "редкая рыба", "cook": "сытная еда", "tamer": "звери и кони", "builder": "двойной крафт"}


func _init(talks) -> void :
	T = talks
	dlg = talks.dlg


func _st() -> Dictionary:
	if not Game.state.has("church"):
		Game.state["church"] = {"changes": 0, "change_day": -99, "pray_day": -1, "bless_day": -1, "gear": []}
	return Game.state["church"]


func change_cost() -> int:
	return 150 + 100 * int(_st()["changes"])


func fiance() -> Dictionary:
	return Game.state.get("fiance", {})



func priest_menu(npc) -> bool:
	var greet: = "Мир тебе, %s. Чем храм может помочь?" % T.pname()
	while true:
		var opts: Array = ["Сменить класс (призвание)"]
		var acts: Array = ["class"]
		var fi: = fiance()
		if not fi.is_empty():
			opts.append("Венчание: вы и %s 💍" % fi.get("name", ""))
			acts.append("wed")
		elif not Game.state.get("spouse", {}).is_empty():
			opts.append("Благословить нашу семью")
			acts.append("family")
		else:
			opts.append("Как здесь венчаются?")
			acts.append("howwed")
		opts.append_array(["Благословение (30 зол.) — исцеление", "Помолиться", "Расскажи о храме", "До свидания"])
		acts.append_array(["bless", "pray", "lore", "bye"])
		var k: int = await dlg.ask(npc, greet, opts)
		greet = "Что-нибудь ещё, дитя?"
		match acts[k]:
			"bye":
				await dlg.say(npc, "Ступай с миром. Свет да хранит тебя.")
				return false
			"class":
				await change_class(npc)
			"wed":
				return await wed(npc)
			"family":
				await dlg.say(npc, "Да будет ваш дом полон тепла, а очаг никогда не гаснет.", "happy")
				Game.state["spouse"]["aff"] = mini(100, int(Game.state["spouse"].get("aff", 80)) + 5)
			"howwed":
				await dlg.say(npc, "Найди того, кто тебе дорог, и подари кольцо. Ювелир продаёт обручальные. Когда скажут «да» — приходи сюда, и я обвенчаю вас перед алтарём.")
			"bless":
				var st: = _st()
				if int(Game.P()["gold"]) < 30:
					await dlg.say(npc, "Храм не берёт последнего. Приходи, когда будут лишние монеты.")
				elif int(st["bless_day"]) == Game.day():
					await dlg.say(npc, "Ты уже получил%s благословение сегодня. Завтра — снова." % T.ps("", "а"))
				else:
					Game.P()["gold"] = int(Game.P()["gold"]) - 30
					st["bless_day"] = Game.day()
					var P: Dictionary = Game.P()
					P["hp"] = float(P["max_hp"])
					P["mp"] = float(P["max_mp"])
					P["st"] = 100.0
					T.world.cutscene.sparkle(T.world.player.position + Vector2(0, -30), Color(1, 0.9, 0.5))
					Game.sfx("heal.ogg", -4)
					await dlg.say(npc, "Да коснётся тебя свет. Раны затянулись, силы вернулись.", "happy")
			"pray":
				var st2: = _st()
				if int(st2["pray_day"]) == Game.day():
					await dlg.say("", "Вы снова склоняете голову. В храме тихо, только потрескивают свечи.")
				else:
					st2["pray_day"] = Game.day()
					Game.P()["st"] = 100.0
					T.world.add_xp(15)
					Game.sfx("heal.ogg", -10)
					var lines: = ["Вы молитесь о тех, кого унесла та ночь. На душе становится легче.", "Вы просите сил для завтрашнего пути. Свечи вспыхивают ярче.", 
						"Вы благодарите за ещё один день. Орган тихо гудит, будто отвечает.", "Вы молитесь о близких. Где-то наверху ударил колокол."]
					await dlg.say("", lines[randi() % lines.size()] + " (+15 опыта, бодрость восстановлена)")
			"lore":
				await dlg.say(npc, "Этот храм стоял здесь ещё до королей. В ночь нашествия люди прятались за его стенами — и мёртвые не смогли переступить порог.")
				await dlg.say(npc, "Здесь венчают влюблённых, а тем, кто ищет новый путь, я помогаю сменить призвание. Опыт и вещи остаются с тобой — меняется лишь дар.")
	return false


func change_class(npc) -> void :
	var cur: String = Game.prof()
	var cost: = change_cost()
	var st: = _st()
	if int(st["change_day"]) == Game.day():
		await dlg.say(npc, "Новый путь не выбирают дважды за день. Возвращайся завтра.")
		return
	var keys: Array = Db.PROFESSIONS.keys().filter( func(k): return k != cur)
	var labels: Array = keys.map( func(k): return "%s — %s" % [Db.PROFESSIONS[k]["n"], SHORT.get(k, "")])
	labels.append("Я передумал%s" % T.ps("", "а"))
	var k: int = await dlg.ask(npc, "Сейчас ты — %s. Кем хочешь стать? Пожертвование храму: %d зол. Уровень, навыки и вещи сохранятся." % [Db.PROFESSIONS[cur]["n"].to_lower(), cost], labels)
	if k >= keys.size():
		return
	var nk: String = keys[k]
	if int(Game.P()["gold"]) < cost:
		await dlg.say(npc, "Для обряда нужно пожертвование в %d монет. Приходи, когда соберёшь." % cost)
		return
	var c: int = await dlg.ask("player", "Стать «%s» за %d зол.?" % [Db.PROFESSIONS[nk]["n"], cost], ["Да, я готов%s" % T.ps("", "а"), "Нет, подумаю"])
	if c != 0:
		return
	Game.P()["gold"] = int(Game.P()["gold"]) - cost
	apply_class(nk)
	st["changes"] = int(st["changes"]) + 1
	st["change_day"] = Game.day()
	var w = T.world
	w.hud.prof_icon = load(Db.PROFESSIONS[nk]["icon"])
	for i in 6:
		w.cutscene.sparkle(w.player.position + Vector2(randf_range(-20, 20), randf_range(-60, 0)), Color(1, 0.9, 0.55))
	Game.sfx("levelup.ogg", -4)
	await dlg.say(npc, "Свет принимает твой новый путь. Отныне ты — %s!" % Db.PROFESSIONS[nk]["n"].to_lower(), "happy")
	var gear: Array = st["gear"]
	if not nk in gear:
		gear.append(nk)
		var got: Array = []
		for it in START_GEAR.get(nk, {}).keys():
			Game.add_item(it, int(START_GEAR[nk][it]))
			got.append(Db.iname(it))
		if not got.is_empty():
			await dlg.say(npc, "Прими и дар храма для нового пути: %s." % ", ".join(got))
	w.hud.banner("Новый класс: %s" % Db.PROFESSIONS[nk]["n"], Db.PROFESSIONS[nk]["d"])



static func apply_class(nk: String) -> void :
	var P: Dictionary = Game.P()
	var old: String = str(P["prof"])
	var po: Dictionary = Db.PROFESSIONS.get(old, {})
	var pn: Dictionary = Db.PROFESSIONS[nk]
	var dhp: = float(pn.get("hp", 0)) - float(po.get("hp", 0))
	P["max_hp"] = max(50.0, float(P["max_hp"]) + dhp)
	P["hp"] = clampf(float(P["hp"]) + max(dhp, 0.0), 1.0, float(P["max_hp"]))
	var dmp: = float(pn.get("mp", 0)) - float(po.get("mp", 0))
	P["max_mp"] = max(30.0, float(P["max_mp"]) + dmp)
	P["mp"] = clampf(float(P["mp"]), 0.0, float(P["max_mp"]))
	P["prof"] = nk


func wed(npc) -> bool:
	var fi: = fiance()
	if fi.is_empty():
		return false
	await dlg.say(npc, "Сегодня великий день! Позовём гостей, зазвоним в колокола. Готов%s ли ты?" % T.ps("", "а"))
	var c: int = await dlg.ask("player", "Венчание: вы и %s. Начинаем?" % fi.get("name", ""), ["Да! Начинайте!", "Ещё минутку…"])
	if c != 0:
		return false
	dlg.end()
	var w = T.world
	var data: = {"name": fi["name"], "gender": fi["gender"], "look": fi["look"], "town": w.house_data.get("town", {})}
	await w.cutscene.wedding(data)
	var sp: Dictionary = fi.duplicate(true)
	sp["status"] = "spouse"
	sp["aff"] = 90
	sp["wed_day"] = Game.day()
	sp["baby_due"] = -1.0
	sp["last_talk"] = Game.day()
	sp.erase("town_name")
	Game.state["spouse"] = sp
	Game.state.erase("fiance")
	var rels: Dictionary = Game.state.get("npcs", {})
	if rels.has(str(sp["id"])):
		rels[str(sp["id"])]["status"] = "spouse"
	for n in w.get_tree().get_nodes_in_group("npc"):
		if str(n.nid) == str(sp["id"]):
			n.queue_free()
	w.spawn_family()
	w.autosave()
	w.hud.banner("Свадьба!", "Вас обвенчали в церкви. Теперь у вас есть семья")
	return true
