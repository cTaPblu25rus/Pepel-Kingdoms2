extends Node




const UI: = preload("res://scripts/ui.gd")

var hud
var world
var dlg


const PREF: = {
	"добрый": {"kind": 5, "joke": 2, "flirt": 2, "rude": -9, "brave": 2, "wise": 3}, 
	"ворчливый": {"kind": 1, "joke": -2, "flirt": -3, "rude": -3, "brave": 4, "wise": 4}, 
	"весёлый": {"kind": 2, "joke": 6, "flirt": 3, "rude": -5, "brave": 2, "wise": -1}, 
	"застенчивый": {"kind": 6, "joke": 1, "flirt": -1, "rude": -11, "brave": 1, "wise": 2}, 
	"гордый": {"kind": 0, "joke": -1, "flirt": 1, "rude": -7, "brave": 6, "wise": 3}, 
	"мечтательный": {"kind": 3, "joke": 2, "flirt": 4, "rude": -6, "brave": 2, "wise": 6}, 
}

const REACT: = {
	"добрый": [["Ты такой хороший человек!", "Мне приятно это слышать."], ["Понимаю...", "Хм, интересно."], ["Зачем ты так?..", "Это было жестоко."]], 
	"ворчливый": [["Хм. А ты не так прост, как кажешься.", "Ладно, это толково."], ["Ну-ну.", "Допустим."], ["Ещё и хамит. Проваливай.", "Тьфу на тебя."]], 
	"весёлый": [["Ха-ха-ха! Вот это ты выдал!", "Обожаю тебя, честное слово!"], ["Ну ты даёшь.", "Ага, ага."], ["Эй, ну не порть настроение!", "Фу, какой ты злой."]], 
	"застенчивый": [["О... с-спасибо. Это очень мило.", "Я... я рада, что мы говорим."], ["Д-да...", "Наверное..."], ["П-прости, я пойду...", "Мне... мне больно это слышать."]], 
	"гордый": [["Достойный ответ. Уважаю.", "Вот это речь настоящего героя!"], ["Как скажешь.", "Сойдёт."], ["Следи за языком!", "Ты забываешься."]], 
	"мечтательный": [["Ах, как красиво ты сказал...", "Ты понимаешь меня, как никто."], ["Может быть...", "Звёзды знают."], ["Ты разбиваешь мне сердце.", "Зачем так грубо?.."]], 
}

const TOPICS: = [
	{"q": "Как тебе жизнь в нашем городе?", "o": [["Здесь уютно, и люди добрые.", "kind"], ["Скучновато. Но с тобой веселее!", "flirt"], ["Главное — стены крепкие. Остальное приложится.", "brave"], ["Если бы не стража, вас бы давно сожрали.", "rude"]]}, 
	{"q": "Ночью из леса доносится вой... Тебе не страшно?", "o": [["Страшно. Но кто-то должен их остановить.", "brave"], ["Если что — зови меня, я рядом.", "kind"], ["Это ветер! Хочешь анекдот про зомби?", "joke"], ["Не мои проблемы.", "rude"]]}, 
	{"q": "Чем ты занимаешься, когда не сражаешься?", "o": [["Строю дом и выращиваю урожай.", "kind"], ["Смотрю на звёзды... и думаю о тебе.", "flirt"], ["Читаю старые книги о магии.", "wise"], ["Тебя это не касается.", "rude"]]}, 
	{"q": "Говорят, некромант всё ещё жив...", "o": [["Тогда я найду его и покончу с этим.", "brave"], ["Магию смерти можно разрушить — нужно лишь понять её.", "wise"], ["Пусть сунется — получит по костям!", "joke"], ["Сказки для детей.", "rude"]]}, 
	{"q": "Какая у тебя любимая еда?", "o": [["Тыквенный пирог, как дома.", "kind"], ["Всё, что приготовлено с любовью. Угостишь?", "flirt"], ["Жареное мясо после удачной охоты!", "brave"], ["Еда как еда.", "rude"]]}, 
	{"q": "Мне сегодня как-то грустно...", "o": [["Хочешь, я просто посижу рядом?", "kind"], ["Давай я тебя рассмешу!", "joke"], ["Грусть проходит. Главное — не сдаваться.", "wise"], ["Переживёшь.", "rude"]]}, 
	{"q": "Ты веришь в судьбу?", "o": [["Верю. Иначе как бы мы встретились?", "flirt"], ["Судьбу делают своими руками.", "brave"], ["Звёзды подсказывают, но решаем мы.", "wise"], ["Я верю в золото.", "joke"]]}, 
	{"q": "Можно попросить совета?", "o": [["Конечно, я выслушаю.", "kind"], ["Если про любовь — я эксперт!", "joke"], ["Сначала пойми, чего ты хочешь сам.", "wise"], ["Мне некогда.", "rude"]]}, 
	{"q": "Скоро праздник урожая... Пойдёшь?", "o": [["Пойду, если ты пойдёшь со мной.", "flirt"], ["Обязательно! Обожаю танцы.", "joke"], ["Я буду охранять город, пока вы веселитесь.", "brave"], ["Праздники — пустая трата времени.", "rude"]]}, 
	{"q": "Что ты думаешь о нашем короле?", "o": [["Он делает всё, чтобы защитить людей.", "kind"], ["Корона ему велика, но сердце у него на месте.", "wise"], ["Король? Я бы справился лучше!", "joke"], ["Сидит в замке, пока мы гибнем.", "rude"]]}, 
	{"q": "У тебя есть мечта?", "o": [["Чтобы в мире снова было спокойно.", "kind"], ["Найти человека, с которым не страшно.", "flirt"], ["Стать легендой королевства.", "brave"], ["Мечты — для слабаков.", "rude"]]}, 
	{"q": "Ты много путешествуешь. Что видел самого красивого?", "o": [["Рассвет над озером после страшной ночи.", "wise"], ["Сейчас вижу. Прямо перед собой.", "flirt"], ["Логово орков, когда оно горело!", "brave"], ["Ничего особенного.", "rude"]]}, 
]

const FLIRT: = [["У тебя чудесная улыбка.", "flirt"], ["Я бы прошёл через всю нежить, чтобы снова тебя увидеть.", "brave"], ["Ты украл моё сердце. Верни, пожалуйста! Хотя нет, оставь.", "joke"]]
class GuildGiver extends RefCounted:
	var nid: = ""
	var job: = "guild"
	var role: = ""
	var npc_name: = "главе гильдии"
	var town: Dictionary = {}
	var home: = Vector2.ZERO
	var position: = Vector2.ZERO
	var is_child: = false


const GUILD_RANKS: = [["Медный", 0], ["Бронзовый", 3], ["Серебряный", 8], ["Золотой", 15], ["Мифриловый", 25]]


func _init(h) -> void :
	hud = h
	world = h.world


var gen
var church


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	dlg = hud.dlg
	gen = load("res://scripts/talk_gen.gd").new(self)
	church = load("res://scripts/church.gd").new(self)



func gs(npc, m: String, f: String) -> String:
	return f if npc.gender == "f" else m


func ps(m: String, f: String) -> String:
	return f if Game.P()["gender"] == "f" else m


func pname() -> String:
	return str(Game.P()["name"])


func aff_add(npc, n: int) -> void :
	var r: Dictionary = npc.rel()
	if n > 0:
		n = int(ceil(n * (1.0 + Game.skill("charm") * 0.2) * Game.perk("aff")))
	var before: = int(r.get("aff", 0))
	r["aff"] = clamp(before + n, -30, 100)
	if n != 0 and npc is Node2D and is_instance_valid(npc):
		hud.float_text(npc.position + Vector2(0, -60), ("♥ +%d" % n) if n > 0 else ("💔 %d" % n), Color(1, 0.5, 0.7) if n > 0 else Color(0.6, 0.6, 0.8))
	if int(r["aff"]) >= 40 and str(r.get("status", "")) == "":
		r["status"] = "friend"
		hud.toast("%s теперь ваш друг!" % npc.npc_name, Color(1, 0.7, 0.85))


func mem(npc) -> Dictionary:
	var r: Dictionary = npc.rel()
	if not r.has("mem"):
		r["mem"] = {}
	return r["mem"]


func _finish(npc) -> void :
	dlg.end()
	if is_instance_valid(npc):
		npc.talk_lock = 2.0


func _react(npc, tone: String) -> int:
	var pref: Dictionary = PREF.get(npc.personality, PREF["добрый"])
	var d: = int(pref.get(tone, 0))
	var r: Dictionary = npc.rel()
	if tone == "flirt" and int(r.get("aff", 0)) < 20:
		d = min(d, -1)
	var lines: Array = REACT.get(npc.personality, REACT["добрый"])
	var grp: Array = lines[0] if d >= 3 else (lines[1] if d >= 0 else lines[2])
	if tone == "rude":
		mem(npc)["rude"] = int(mem(npc).get("rude", 0)) + 1
	await dlg.say(npc, grp[randi() % grp.size()])
	return d



func talk(npc) -> void :
	if dlg.open or not is_instance_valid(npc):
		return
	if npc.job in ["king", "queen"] and npc.role == "" and not Game.flag("audience_" + str(npc.town.get("kkey", ""))):
		Game.set_flag("audience_" + str(npc.town.get("kkey", "")))
		await world.cutscene.king_audience(npc)
	world.quests.tut_check("talk")
	npc.talk_lock = 999.0
	if npc.role == "spouse":
		await spouse_talk(npc)
		_finish(npc)
		return
	if npc.role == "child":
		await child_talk(npc)
		_finish(npc)
		return
	var r: Dictionary = npc.rel()
	var done: Array = world.quests.turn_in(npc)
	var aff: = int(r.get("aff", 0))
	if aff <= -15:
		await dlg.say(npc, ["Не хочу с тобой разговаривать.", "Уходи. Я помню, как ты со мной обошёл%s." % ps("ся", "ась"), "..."][randi() % 3])
		var i0: int = await dlg.ask(npc, "Чего тебе?", ["Прости меня, я был%s неправ%s." % [ps("", "а"), ps("", "а")], "Уйти"])
		if i0 == 0:
			if int(r.get("sorry_day", -1)) != Game.day():
				r["sorry_day"] = Game.day()
				aff_add(npc, 8)
				await dlg.say(npc, "...Ладно. Посмотрим, как ты себя покажешь.")
		_finish(npc)
		return
	if not r.get("met", false):
		r["met"] = true
		await dlg.say(npc, _intro(npc))
	if done.size() > 0:
		await dlg.say(npc, "Спасибо тебе! Вот твоя награда за «%s»." % ", ".join(done))

	var req: Dictionary = r.get("req", {})
	if not req.is_empty() and Game.day() > int(req["due"]):
		r.erase("req")
		aff_add(npc, -6)
		await dlg.say(npc, "Ты так и не принес%s %s... Я на тебя рассчитывал%s." % [ps("", "ла"), Db.iname(req["id"]), gs(npc, "", "а")])
		req = {}

	if await _events(npc):
		_finish(npc)
		return
	var greet: String = npc.greeting()
	while true:
		r = npc.rel()
		aff = int(r.get("aff", 0))
		req = r.get("req", {})
		var opts: Array = []
		var acts: Array = []
		var day: = Game.day()
		if npc.shop_list().size() > 0:
			opts.append("Покажи свои товары")
			acts.append("trade")
		if not npc.is_child:
			opts.append("Расспросить…")
			acts.append("ask")
		if int(r.get("topic_day", -1)) != day:
			opts.append("Поговорить по душам")
			acts.append("topic")
		else:
			opts.append("Поболтать")
			acts.append("chat")
		if not req.is_empty() and Game.count_item(req["id"]) >= int(req["n"]):
			opts.append("Вот %s, как ты просил%s" % [Db.iname(req["id"]), gs(npc, "", "а")])
			acts.append("req")
		if npc.offer != null and not world.quests.is_taken(npc.offer):
			opts.append("Нужна помощь?")
			acts.append("quest")
		if int(r.get("about_day", -1)) != day and _unknown_fact(npc) != "":
			opts.append("Расскажи о себе")
			acts.append("about")
		opts.append("Подарить подарок")
		acts.append("gift")
		if npc.job == "innkeeper":
			opts.append("Снять комнату (15 зол.)")
			acts.append("room")
		if npc.job == "guildmaster":
			opts.append("О гильдии")
			acts.append("guild")
		if npc.job == "priest":
			opts.insert(0, "Обряды и служба ✝")
			acts.insert(0, "church")
		if npc.has_meta("inside") and npc.job in ["villager", "farmer", "smith", "healer", "hunter", "merchant"] and Game.is_night() and aff >= 50:
			opts.append("Можно переночевать у тебя?")
			acts.append("stay")
		_romance_opts(npc, r, opts, acts)
		opts.append("До встречи")
		acts.append("bye")
		var i: int = await dlg.ask(npc, greet, opts)
		match acts[i]:
			"trade":
				_finish(npc)
				hud.open_trade(npc)
				return
			"ask":
				await gen.ask_menu(npc)
				greet = _after_line(npc)
			"topic":
				await _topic(npc)
				greet = _after_line(npc)
			"chat":
				if int(r.get("talk_day", -1)) != day:
					r["talk_day"] = day
					aff_add(npc, 2)
				await dlg.say(npc, npc.rumor())
				greet = _after_line(npc)
			"req":
				Game.remove_item(req["id"], int(req["n"]))
				r.erase("req")
				aff_add(npc, 12)
				var gold: = 20 + Db.price(req["id"]) * int(req["n"])
				Game.P()["gold"] = int(Game.P()["gold"]) + gold
				Game.sfx("coin.ogg")
				await dlg.say(npc, "Ты правда принес%s! Спасибо, я этого не забуду. Вот, возьми %d золотых." % [ps("", "ла"), gold])
				mem(npc)["helped"] = int(mem(npc).get("helped", 0)) + 1
				greet = "Ещё что-нибудь?"
			"quest":
				var q: Dictionary = npc.offer
				var k: int = await dlg.ask(npc, "%s\n[color=#f5c85a]Награда: %d зол., %d опыта[/color]" % [q["desc"], q["gold"], q["xp"]], ["Я возьмусь за это", "Не сейчас"])
				if k == 0:
					world.quests.accept(q)
					await dlg.say(npc, "Спасибо! Удачи тебе.")
				greet = "Что-то ещё?"
			"gift":
				_finish(npc)
				hud._gift_pick(npc)
				return
			"about":
				r["about_day"] = day
				await tell_fact(npc)
				greet = _after_line(npc)
			"room":
				if int(Game.P()["gold"]) < 15:
					await dlg.say(npc, "Комната стоит 15 монет. Приходи, когда будут деньги.")
				else:
					Game.P()["gold"] = int(Game.P()["gold"]) - 15
					await dlg.say(npc, "Комната твоя. Сладких снов!")
					_finish(npc)
					world.sleep()
					return
			"guild":
				await guild_talk(npc)
				greet = "Чем ещё помочь?"
			"church":
				if await church.priest_menu(npc):
					return
				greet = "Да хранит тебя свет."
			"stay":
				await dlg.say(npc, "Конечно! Ложись на лавке, я дам тебе одеяло.")
				_finish(npc)
				world.sleep()
				return
			"bye":
				await dlg.say(npc, ["Береги себя!", "Заходи ещё.", "Пока-пока!", "Ступай с миром."][randi() % 4] if aff >= 0 else "Ну и иди.")
				_finish(npc)
				return
			_:
				var res: bool = await _romance_act(npc, acts[i])
				if res:
					_finish(npc)
					return
				greet = _after_line(npc)
	_finish(npc)


func _intro(npc) -> String:
	var job: String = Db.JOBS.get(npc.job, "житель")
	match npc.personality:
		"ворчливый":
			return "Ещё один странник... Я %s, %s. Чего встал%s?" % [npc.npc_name, job.to_lower(), ps("", "а")]
		"застенчивый":
			return "Ой... з-здравствуй. Меня зовут %s. Я тут... %s." % [npc.npc_name, job.to_lower()]
		"гордый":
			return "Перед тобой %s, %s этого города. Запомни это имя." % [npc.npc_name, job.to_lower()]
		"весёлый":
			return "О, новое лицо! Я %s! Добро пожаловать в %s!" % [npc.npc_name, npc.town.get("name", "наш город")]
		"мечтательный":
			return "Ты пришл%s со стороны леса? Я %s... Мне снилось, что сегодня придёт кто-то важный." % [ps("ёл", "а"), npc.npc_name]
	return "Привет! Я %s, %s. Рад%s знакомству, %s." % [npc.npc_name, job.to_lower(), gs(npc, "", "а"), pname()]


func _after_line(npc) -> String:
	var aff: = int(npc.rel().get("aff", 0))
	if aff >= 60:
		return "С тобой так легко разговаривать. Что-то ещё?"
	if aff < 0:
		return "Ну? Что ещё?"
	return ["О чём ещё поговорим?", "Что-нибудь ещё?", "Слушаю тебя."][randi() % 3]


func _topic(npc) -> void :
	var r: Dictionary = npc.rel()
	r["topic_day"] = Game.day()
	var seen: Array = r.get("topics", [])
	var pool: Array = []
	for i in TOPICS.size():
		if not i in seen:
			pool.append(i)
	if pool.is_empty():
		seen = []
		for i in TOPICS.size():
			pool.append(i)
	var ti: int = pool[randi() % pool.size()]
	seen.append(ti)
	r["topics"] = seen
	var tp: Dictionary = TOPICS[ti]
	var labels: Array = []
	var tones: Array = []
	for o in tp["o"]:
		if o[1] == "flirt" and not can_romance(npc):
			continue
		labels.append(o[0])
		tones.append(o[1])
	var k: int = await dlg.ask(npc, tp["q"], labels)
	var tone: String = tones[k]
	var d: int = await _react(npc, tone)
	aff_add(npc, d)
	if tone == "flirt" and d > 0:
		_jealousy(npc)



func _events(npc) -> bool:
	var r: Dictionary = npc.rel()
	var aff: = int(r.get("aff", 0))
	var day: = Game.day()
	var m: = mem(npc)

	if int(m.get("rude", 0)) >= 2 and not m.get("rude_said", false) and aff < 30:
		m["rude_said"] = true
		await dlg.say(npc, "Знаешь, я помню, как грубо ты со мной разговаривал%s. Это было неприятно." % ps("", "а"))
		var k: int = await dlg.ask(npc, "Тебе есть что сказать?", ["Прости. Я был%s не в духе." % ps("", "а"), "Сам%s виноват%s." % [gs(npc, "", "а"), gs(npc, "", "а")]])
		if k == 0:
			m["rude"] = 0
			aff_add(npc, 5)
			await dlg.say(npc, "Хорошо... Давай начнём сначала.")
		else:
			aff_add(npc, -8)
			await dlg.say(npc, "Вот как. Ну и разговаривать нам не о чем.")
			return true

	if aff >= 15 and r.get("req", {}).is_empty() and int(r.get("req_day", -99)) + 3 <= day and npc.role == "" and not npc.job in ["king", "queen", "guard"]:
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash(npc.nid + str(day))
		if rng.randf() < 0.45:
			r["req_day"] = day
			var want: String = npc.likes[rng.randi() % npc.likes.size()]
			if Db.item(want).get("t", "") == "gift" and want in ["ring"]:
				want = "flowers"
			var n: = rng.randi_range(1, 3) if Db.price(want) < 20 else 1
			var k2: int = await dlg.ask(npc, "Слушай, можно тебя попросить? Мне очень нужно: %s ×%d. Принесёшь за пару дней? Я в долгу не останусь." % [Db.iname(want), n], ["Конечно, принесу!", "Извини, сейчас не могу."])
			if k2 == 0:
				r["req"] = {"id": want, "n": n, "due": day + 3}
				aff_add(npc, 2)
				await dlg.say(npc, "Спасибо! Я буду ждать.")
			else:
				await dlg.say(npc, "Понимаю... Ничего страшного.")

	var known: Array = m.get("facts", [])
	if aff >= 25 and known.size() >= 2 and int(m.get("quiz_day", -99)) + 4 <= day and randf() < 0.4:
		m["quiz_day"] = day
		await fact_quiz(npc, known)

	if aff >= 35 and not r.get("invited", false) and npc.has_meta("house"):
		r["invited"] = true
		await dlg.say(npc, "Знаешь что? Заходи ко мне в гости, когда будешь рядом! Для тебя моя дверь всегда открыта.")
		hud.toast("%s приглашает вас в гости" % npc.npc_name, Color(1, 0.85, 0.6))

	var free: bool = Game.state["spouse"].is_empty() and _dating_with() == ""
	if aff >= 65 and str(r.get("status", "")) == "friend" and free and can_romance(npc) and not r.get("friendzone", false) and not npc.is_child and not npc.job in ["king", "queen"] and not r.get("confessed", false):
		r["confessed"] = true
		await dlg.say(npc, "Подожди... Мне нужно кое-что тебе сказать. Я долго собирал%s с духом." % gs(npc, "ся", "ась"))
		var k3: int = await dlg.ask(npc, "Кажется... ты мне нравишься. Очень. Что скажешь?", ["Ты мне тоже очень нравишься ♥", "Давай останемся друзьями.", "Мне нужно подумать."])
		match k3:
			0:
				r["status"] = "dating"
				aff_add(npc, 10)
				hud._fireworks()
				await dlg.say(npc, "Правда?! Я... я так счастлив%s! Теперь мы вместе ♥" % gs(npc, "", "а"))
				hud.banner("Вы встречаетесь!", "%s — ваша вторая половинка" % npc.npc_name)
			1:
				r["friendzone"] = true
				aff_add(npc, -5)
				await dlg.say(npc, "Понятно... Хорошо, друзьями так друзьями.")
			2:
				r["confessed"] = false
				await dlg.say(npc, "Я подожду. Только не тяни слишком долго, ладно?")
		return false
	return false


func _dating_with() -> String:
	for k in Game.state["npcs"].keys():
		if str(Game.state["npcs"][k].get("status", "")) in ["dating", "engaged"]:
			return k
	return ""



func _jealousy(npc) -> void :
	var d: = _dating_with()
	if d == "" or d == npc.nid:
		return
	var parts: PackedStringArray = d.split("_")
	var mine: PackedStringArray = str(npc.nid).split("_")
	if parts.size() >= 2 and mine.size() >= 2 and parts[0] == mine[0] and parts[1] == mine[1]:
		var rr: Dictionary = Game.state["npcs"][d]
		rr["aff"] = int(rr.get("aff", 0)) - 10
		if not rr.has("mem"):
			rr["mem"] = {}
		rr["mem"]["jealous"] = npc.npc_name
		hud.toast("Кажется, кто-то видел, как вы флиртуете...", Color(1, 0.6, 0.6))




static func can_romance(npc) -> bool:
	return str(npc.gender) != str(Game.P().get("gender", "m"))


func _romance_opts(npc, r: Dictionary, opts: Array, acts: Array) -> void :
	if npc.is_child or npc.job in ["king", "queen"] or not Game.state["spouse"].is_empty() or not can_romance(npc):
		return
	var aff: = int(r.get("aff", 0))
	var st: = str(r.get("status", ""))
	if aff >= 15:
		opts.append("Флирт ♥")
		acts.append("flirt")
	if st == "friend" and aff >= 50 and _dating_with() == "":
		opts.append("Признаться в чувствах ♥")
		acts.append("confess")
	if st == "engaged":
		opts.append("Когда наша свадьба? 💍")
		acts.append("wedq")
	if st == "dating":
		if int(r.get("date_day", -1)) != Game.day():
			opts.append("Пойдём на свидание? ♥")
			acts.append("date")
		if Game.count_item("ring") > 0 or Game.count_item("g_ring_wedding") > 0:
			opts.append("Сделать предложение 💍")
			acts.append("propose")
		opts.append("Нам нужно расстаться...")
		acts.append("breakup")


func _romance_act(npc, act: String) -> bool:
	var r: Dictionary = npc.rel()
	var aff: = int(r.get("aff", 0))
	match act:
		"flirt":
			await flirt_menu(npc)
		"confess":
			if aff >= 60 and not r.get("friendzone", false):
				r["status"] = "dating"
				aff_add(npc, 10)
				hud._fireworks()
				await dlg.say(npc, "Я... я тоже давно хотел%s это сказать. Давай будем вместе ♥" % gs(npc, "", "а"))
				hud.banner("Вы встречаетесь!", "%s — ваша вторая половинка" % npc.npc_name)
			else:
				aff_add(npc, -4)
				await dlg.say(npc, "Ох... Ты мне нравишься, но давай не будем торопиться. Узнаем друг друга получше.")
		"date":
			await date_event(npc)
			return true
		"propose":
			return await _propose(npc)
		"wedq":
			await dlg.say(npc, ["Хоть завтра! Приходи в церковь и поговори со священником — я буду там. ♥", "Я уже выбрал%s, что надену! Жду тебя у алтаря." % gs(npc, "", "а"), "Священник ждёт нас. Не тяни, а то передумаю! Шучу ♥"][randi() % 3], "happy")
		"breakup":
			var k2: int = await dlg.ask("player", "Точно расстаться?", ["Да, так будет лучше.", "Нет, я передумал%s." % ps("", "а")])
			if k2 == 0:
				r["status"] = "friend"
				r["aff"] = 20
				r["friendzone"] = true
				await dlg.say(npc, "...Я поняла. Не подходи ко мне какое-то время." if npc.gender == "f" else "...Я понял. Не подходи ко мне какое-то время.")
				return true
	return false


func date_event(npc) -> void :
	var r: Dictionary = npc.rel()
	r["date_day"] = Game.day()
	var night: bool = Game.is_night()
	var places: Array = ["Прогулка у реки", "Ужин в таверне (20 зол.)", "Пикник на лугу"]
	if night:
		places.append("Смотреть на звёзды")
	var k: int = await dlg.ask(npc, "Свидание? С удовольствием! Куда пойдём?", places + ["Передумал%s" % ps("", "а")])
	if k == places.size():
		await dlg.say(npc, "Ну вот... А я уже обрадовал%s." % gs(npc, "ся", "ась"))
		aff_add(npc, -2)
		return
	var place: String = places[k]
	var bonus: = 3
	if k == 1:
		if int(Game.P()["gold"]) < 20:
			await dlg.say(npc, "Кажется, у тебя не хватает денег... Давай просто погуляем.")
		else:
			Game.P()["gold"] = int(Game.P()["gold"]) - 20
			bonus = 6
	var likes: = {"добрый": 2, "ворчливый": 1, "весёлый": 1, "застенчивый": 0, "гордый": 1, "мечтательный": 3}
	if likes.get(npc.personality, 0) == k:
		bonus += 4
	dlg.end()
	await _fade_wait()
	await dlg.say("", "Вы с %s отправились: %s." % [npc.npc_name, place.to_lower()])
	var qs: = [
		["О чём ты мечтаешь, когда остаёшься один?", [["О доме, где меня ждут.", "kind"], ["О тебе. Честно.", "flirt"], ["О великих подвигах!", "brave"]]], 
		["Как думаешь, мы правда можем спасти этот мир?", [["Вместе — сможем всё.", "kind"], ["Нужно лишь найти слабость некроманта.", "wise"], ["Конечно! Я ж непобедим%s!" % ps("", "а"), "joke"]]], 
		["Тебе со мной не скучно?", [["С тобой время летит незаметно.", "flirt"], ["Ни капли! Ты лучш%s." % gs(npc, "ий", "ая"), "kind"], ["Скучно? Да я тут чуть со смеху не умер%s!" % ps("", "ла"), "joke"]]], 
	]
	var qq: Array = qs[randi() % qs.size()]
	var labels: Array = []
	for o in qq[1]:
		labels.append(o[0])
	var a: int = await dlg.ask(npc, qq[0], labels)
	var d: int = await _react(npc, qq[1][a][1])
	aff_add(npc, bonus + max(0, d))
	Game.state["time"] = Game.minutes() + 120.0
	hud._fireworks()
	await dlg.say("", "Время пролетело незаметно. %s улыбается и держит вас за руку ♥" % npc.npc_name)


func _fade_wait() -> void :
	var fr: ColorRect = hud.fade_rect
	var tw: Tween = hud.create_tween()
	tw.tween_property(fr, "color:a", 1.0, 0.5)
	tw.tween_interval(0.3)
	tw.tween_property(fr, "color:a", 0.0, 0.5)
	await tw.finished


func _propose(npc) -> bool:
	var r: Dictionary = npc.rel()
	if int(r.get("aff", 0)) < 85:
		await dlg.say(npc, "Кольцо?.. Ты такой милый... Но мне кажется, ещё слишком рано. Давай подождём.")
		return false
	if Game.state["home"].size() != 2:
		await dlg.say(npc, "Я бы с радостью... Но где мы будем жить? Сначала обзаведись домом — хотя бы поставь кровать.")
		return false
	var k: int = await dlg.ask("player", "Вы опускаетесь на одно колено...", ["Ты — мой свет в этом пепельном мире. Будь со мной навсегда.", "Выходи за меня! Обещаю каждое утро пирог.", "Я не мастер речей. Просто... будь моей семьёй."])
	if k == 1 and npc.personality == "гордый":
		await dlg.say(npc, "Пирог?.. Хм. Ну ладно, это даже мило.")
	await dlg.say(npc, "Да! Да, тысячу раз да! ♥")
	dlg.end()
	if Game.count_item("g_ring_wedding") > 0:
		Game.remove_item("g_ring_wedding", 1)
	else:
		Game.remove_item("ring", 1)
	r["status"] = "engaged"
	Game.state["fiance"] = {"id": npc.nid, "name": npc.npc_name, "gender": npc.gender, "look": npc.look, "job": npc.job, "pers": npc.personality, 
		"likes": npc.likes, "town_name": str(npc.town.get("name", ""))}
	await dlg.say(npc, "Обвенчаемся в церкви — по-настоящему, с колоколами и гостями! Поговори со священником, когда будешь готов%s. ♥" % ps("", "а"), "happy")
	dlg.end()
	hud.banner("Помолвка! 💍", "Обвенчаться можно в церкви любого города — поговорите со священником")
	world.autosave()
	return true



func spouse_talk(npc) -> void :
	var sp: Dictionary = Game.state["spouse"]
	var aff: = int(sp.get("aff", 80))
	var day: = Game.day()
	var mood: = ""
	if aff >= 80:
		mood = ["Я так рад%s, что ты дома, %s!" % [gs(npc, "", "а"), pname()], "Любимый человек вернулся! Как я соскучил%s." % gs(npc, "ся", "ась")][randi() % 2]
	elif aff >= 50:
		mood = "Привет. Ты сегодня поздно."
	else:
		mood = "Ты совсем перестал%s уделять мне время... Мне одиноко." % ps("", "а")
	var preg: float = float(sp.get("baby_due", -1.0))
	if preg > 0.0:
		mood += " Малыш уже толкается!"
	var greet: = mood
	while true:
		aff = int(sp.get("aff", 80))
		var opts: Array = ["Как прошёл день?", "Обнять (поднимает настроение)", "Поцеловать ♥", "Подарить подарок", "Помощь по хозяйству", "Поговорить о детях", "Пойдём на свидание"]
		var acts: Array = ["day", "hug", "kiss", "gift", "duty", "kids", "date"]
		if Game.is_night():
			opts.append("Пойдём спать вместе")
			acts.append("night")
		opts.append("Пока")
		acts.append("bye")
		var i: int = await dlg.ask(npc, greet, opts)
		match acts[i]:
			"day":
				await _spouse_day(npc, sp)
				greet = "Что-нибудь ещё, дорог%s?" % ps("ой", "ая")
			"hug":
				if int(sp.get("hug_day", -1)) != day:
					sp["hug_day"] = day
					sp["aff"] = min(100, aff + 4)
					hud.float_text(npc.position + Vector2(0, -60), "♥ +4", Color(1, 0.5, 0.7))
				sp["last_talk"] = day
				await dlg.say("", "Вы крепко обнимаете %s. Объятия поднимают настроение супруга (раз в день)." % sp["name"])
				greet = "Мне так тепло с тобой."
			"kiss":
				if int(sp.get("kiss_day", -1)) != day:
					sp["kiss_day"] = day
					sp["aff"] = min(100, aff + 3)
				sp["last_talk"] = day
				hud.float_text(npc.position + Vector2(0, -60), "♥", Color(1, 0.4, 0.6))
				await dlg.say(npc, "Ммм... ещё ♥")
				greet = "Ты сегодня особенно мил%s." % ps("", "а")
			"gift":
				dlg.end()
				hud._gift_pick(npc)
				return
			"duty":
				var k: int = await dlg.ask(npc, "Чем мне заняться, пока тебя нет?", ["Поливай грядки каждое утро", "Готовь мне завтрак", "Ухаживай за животными (молоко, шерсть)", "Отдыхай, ты и так много делаешь"])
				sp["duty"] = ["water", "cook", "animals", "rest"][k]
				if k == 3:
					sp["aff"] = min(100, aff + 3)
				await dlg.say(npc, ["Хорошо, буду поливать огород на рассвете.", "Договорились! Каждое утро — горячий завтрак.", "Позабочусь о наших зверушках.", "Спасибо! Отдохну немного ♥"][k])
				greet = "Что-нибудь ещё?"
			"kids":
				var want: bool = sp.get("want_kids", false)
				var k2: int = await dlg.ask(npc, "Ты хочешь поговорить о детях?..", ["Я хочу, чтобы у нас был ребёнок ♥", "Давай пока подождём."])
				sp["want_kids"] = k2 == 0
				if k2 == 0:
					await dlg.say(npc, "Я тоже об этом мечтаю ♥" if not want else "Я помню. Будем надеяться, что скоро...")
				else:
					await dlg.say(npc, "Хорошо, не будем торопиться.")
				greet = "О чём ещё поговорим?"
			"date":
				if int(sp.get("date_day", -1)) == day:
					await dlg.say(npc, "Мы сегодня уже гуляли, но спасибо ♥")
				else:
					sp["date_day"] = day
					sp["aff"] = min(100, aff + 8)
					sp["last_talk"] = day
					dlg.end()
					await _fade_wait()
					Game.state["time"] = Game.minutes() + 120.0
					hud._fireworks()
					await dlg.say("", "Вы с %s гуляете до заката, держась за руки. Настроение супруга заметно улучшилось." % sp["name"])
				greet = "Хорошо, что ты у меня есть."
			"night":
				dlg.end()
				hud._night_together(npc)
				return
			"bye":
				sp["last_talk"] = day
				await dlg.say(npc, "Будь осторож%s там! Я жду тебя." % ps("ен", "на"))
				return


func _spouse_day(npc, sp: Dictionary) -> void :
	sp["last_talk"] = Game.day()
	var ev: = randi() % 4
	match ev:
		0:
			var k: int = await dlg.ask(npc, "Соседка сегодня опять жаловалась на шум. Говорит, это твои взрывы в кузнице!", ["Я извинюсь перед ней.", "Пусть привыкает, я герой!", "Каких ещё взрывов? Это не я!"])
			sp["aff"] = min(100, int(sp["aff"]) + [3, 0, 1][k])
			await dlg.say(npc, ["Вот за это я тебя и люблю.", "Ох, герой ты мой...", "Ха-ха, конечно не ты!"][k])
		1:
			var k2: int = await dlg.ask(npc, "Я нашл%s на рынке такие красивые ткани... Можно я куплю новые шторы?" % gs(npc, "ёл", "а"), ["Конечно! (30 золотых)", "Давай в другой раз."])
			if k2 == 0 and int(Game.P()["gold"]) >= 30:
				Game.P()["gold"] = int(Game.P()["gold"]) - 30
				Game.add_item("curtains", 1)
				sp["aff"] = min(100, int(sp["aff"]) + 6)
				await dlg.say(npc, "Спасибо! Я положил%s их тебе в сумку — повесишь?" % gs(npc, "", "а"))
			else:
				sp["aff"] = max(0, int(sp["aff"]) - 1)
				await dlg.say(npc, "Ну ладно...")
		2:
			var kids: Array = Game.state["children"]
			if kids.size() > 0:
				var c: Dictionary = kids[randi() % kids.size()]
				await dlg.say(npc, "%s сегодня сказал%s, что хочет быть как ты, когда вырастет." % [c["name"], "а" if c["gender"] == "f" else ""])
			else:
				await dlg.say(npc, "Я весь день думал%s о том, как здорово было бы, если бы в доме звучал детский смех..." % gs(npc, "", "а"))
		3:
			var k3: int = await dlg.ask(npc, "Мне приснился страшный сон: будто мертвецы ворвались в наш дом...", ["Я никому не позволю тебя обидеть.", "Давай поставим больше факелов и крепкую дверь.", "Это просто сон, спи спокойно."])
			sp["aff"] = min(100, int(sp["aff"]) + [4, 3, 2][k3])
			await dlg.say(npc, ["Я знаю. С тобой не страшно.", "Хорошая мысль! Монстры не пройдут через дверь.", "Ты права... то есть, прав. Просто сон." if Game.P()["gender"] == "m" else "Ты права. Просто сон."][k3])


func child_info(npc) -> Dictionary:
	return npc.get_meta("info", {})


func child_stage(ch: Dictionary) -> int:
	var age: = Game.day() - int(ch.get("born", Game.day()))
	return 0 if age < 3 else (1 if age < 10 else 2)


func child_talk(npc) -> void :
	var ch: Dictionary = child_info(npc)
	var stage: = child_stage(ch)
	var nm: String = npc.npc_name
	var lines: = [["Агу! *тянет к вам ручки*", "*сладко сопит*"], ["Мама, папа, смотри, я поймал жука!", "Расскажи сказку про драконов!", "А когда я вырасту, я тоже стану героем?"], ["Я уже почти взрослый! Возьми меня с собой.", "Я тренировался весь день!", "Можно я сам схожу в лес?"]]
	var greet: String = lines[stage][randi() % lines[stage].size()]
	if ch.get("gender", "m") == "f":
		greet = greet.replace("поймал", "поймала").replace("взрослый", "взрослая").replace("тренировался", "тренировалась").replace("сам ", "сама ")
	while true:
		var opts: Array = ["Поиграть", "Обнять"]
		var acts: Array = ["play", "hug"]
		if stage >= 1:
			opts.append("Позаниматься с тобой")
			acts.append("teach")
		if stage >= 2:
			if npc.has_meta("follow"):
				opts.append("Иди домой, отдохни")
				acts.append("home")
			else:
				opts.append("Пойдёшь со мной в поход?")
				acts.append("follow")
		opts.append("Пока")
		acts.append("bye")
		var i: int = await dlg.ask(npc, greet, opts)
		match acts[i]:
			"play":
				var day: = Game.day()
				if int(ch.get("play_day", -1)) != day:
					ch["play_day"] = day
					ch["joy"] = int(ch.get("joy", 50)) + 10
				await dlg.say("", "Вы играете с %s в догонялки. Смеху на весь двор!" % nm)
				greet = "Ещё! Ещё!"
			"hug":
				await dlg.say(npc, "*крепко обнимает вас* Я тебя люблю!")
				greet = "Что будем делать?"
			"teach":
				var k: int = await dlg.ask(npc, "Чему ты меня научишь?", ["Фехтованию", "Стрельбе из лука", "Магии", "Работе на ферме"])
				var path: String = ["sword", "bow", "magic", "farm"][k]
				if ch.get("path", "") != path:
					ch["path"] = path
				var day2: = Game.day()
				if int(ch.get("teach_day", -1)) != day2:
					ch["teach_day"] = day2
					ch["lvl"] = int(ch.get("lvl", 0)) + 1
				await dlg.say(npc, "Ура! Я буду стараться! (мастерство: %d)" % int(ch.get("lvl", 0)))
				greet = "У меня уже лучше получается?"
			"follow":
				npc.set_meta("follow", true)
				npc.set_meta("follow_pow", int(ch.get("lvl", 0)))
				ch["follow"] = true
				await dlg.say(npc, "Правда?! Я тебя не подведу!")
				return
			"home":
				npc.remove_meta("follow")
				ch["follow"] = false
				await dlg.say(npc, "Ладно... Но в следующий раз возьмёшь снова!")
				return
			"bye":
				return


func name_baby(child: Dictionary) -> void :
	var g: String = child["gender"]
	var pool: Array = (Db.FEMALE_NAMES if g == "f" else Db.MALE_NAMES).duplicate()
	pool.shuffle()
	var opts: Array = [child["name"], pool[0], pool[1], pool[2]]
	var k: int = await dlg.ask("", "У вас родил%s %s! Как назовёте малыш%s?" % ["ась" if g == "f" else "ся", "дочка" if g == "f" else "сын", "ку" if g == "f" else "а"], opts)
	child["name"] = opts[k]
	dlg.end()


func birth_flow(child: Dictionary) -> void :
	await name_baby(child)
	await world.cutscene.birth(child)



func door(house: Dictionary) -> void :
	if dlg.open:
		return
	var kind: String = house["kind"]
	var h: float = Game.hour()
	if kind != "home":
		if kind == "castle" and (h < 8.0 or h >= 21.0):
			await dlg.say("", "Стражник у ворот: «Королевский приём окончен. Приходите утром, с восьми часов».")
			dlg.end()
			return
		if kind in ["shop", "guild"] and (h < 7.0 or h >= 21.0):
			await dlg.say("", "На двери табличка: «Закрыто. Откроемся в 7 утра».")
			dlg.end()
			return
		world.enter_house(house)
		return
	var owner = _resident(house)
	await dlg.say("", "Тук-тук-тук...")
	if owner == null:
		await dlg.say("", "Никто не отвечает. Похоже, дома никого нет.")
		dlg.end()
		return
	var r: Dictionary = owner.rel()
	var aff: = int(r.get("aff", 0))
	var night: bool = h >= 22.0 or h < 6.0
	var who: String = "Кто там?" if not r.get("met", false) else "Кто там? А, это ты, %s." % pname()
	var allow: = false
	var reason: = ""
	if aff <= -10:
		reason = "Не хочу тебя видеть. Уходи!"
	elif night:
		if aff >= 70 or str(r.get("status", "")) == "dating":
			allow = true
		else:
			reason = "Ты время видел%s? Ночь на дворе! Приходи завтра." % ps("", "а")
	elif r.get("invited", false) or aff >= 20:
		allow = true
	else:
		var open_p: float = {"добрый": 0.8, "весёлый": 0.7, "мечтательный": 0.5, "застенчивый": 0.25, "гордый": 0.3, "ворчливый": 0.1}.get(owner.personality, 0.4)
		var rng: = RandomNumberGenerator.new()
		rng.seed = hash(owner.nid + str(Game.day()))
		allow = rng.randf() < open_p
		if not allow:
			reason = {"ворчливый": "Я незнакомцев не пускаю. Проваливай.", "застенчивый": "Простите... я не могу открыть... я вас не знаю.", "гордый": "Я не принимаю гостей без приглашения."}.get(owner.personality, "Извини, сейчас неудобно.")
	if not allow:
		await dlg.say(owner, who + " " + reason)
		var k: int = await dlg.ask("player", "Что ответить?", ["Извините за беспокойство.", "Ну и ладно!"])
		if k == 0 and aff >= -5:
			aff_add(owner, 1)
		dlg.end()
		return
	var k2: int = await dlg.ask(owner, who + " " + ["Заходи, не стой на пороге!", "Проходи, я как раз поставил%s чайник." % gs(owner, "", "а"), "О, гости! Входи."][randi() % 3], ["Войти", "Я просто проходил%s мимо" % ps("", "а")])
	dlg.end()
	if k2 == 0:
		if not r.get("visited", false):
			r["visited"] = true
			aff_add(owner, 3)
		world.enter_house(house)


func _resident(house: Dictionary):
	for nid in house["residents"]:
		for n in get_tree().get_nodes_in_group("npc"):
			if n.nid == nid and n.role == "" and not n.has_meta("inside"):
				return n
	return null



func vendor(npc) -> void :
	if npc == null or not is_instance_valid(npc):
		return
	var r: Dictionary = npc.rel()
	if not r.get("met", false):
		await talk(npc)
		return
	var calls: = {"farmer": "Свежие овощи с грядки! Подходи!", "hunter": "Мясо, шкуры, стрелы — всё для охоты!", "healer": "Травы и зелья от любой хвори.", 
		"baker": "Горячий хлеб и пироги! Только из печи!", "carpenter": "Доски, мебель, всё для стройки!", "smith": "Лучшая сталь королевства!", 
		"jeweler": "Кольца, амулеты, драгоценные камни...", "merchant": "Товары со всех концов света!"}
	var k: int = await dlg.ask(npc, calls.get(npc.job, "Что желаете?"), ["Посмотреть товары", "Поговорить", "Уйти"])
	if k == 0:
		dlg.end()
		hud.open_trade(npc)
	elif k == 1:
		dlg.end()
		await talk(npc)
	else:
		dlg.end()



func guild() -> Dictionary:
	if not Game.state.has("guild"):
		Game.state["guild"] = {"member": false, "done": 0}
	return Game.state["guild"]


func guild_rank() -> int:
	var g: = guild()
	var r: = 0
	for i in GUILD_RANKS.size():
		if int(g["done"]) >= int(GUILD_RANKS[i][1]):
			r = i
	return r


func rank_name() -> String:
	if not guild()["member"]:
		return "не состоит"
	return str(GUILD_RANKS[guild_rank()][0])


func guild_talk(npc) -> void :
	var g: = guild()
	if not g["member"]:
		var k: int = await dlg.ask(npc, "Гильдия искателей приключений даёт контракты на охоту, зачистку логовищ и поиск сокровищ. Платим щедро. Вступительный взнос — 50 золотых.", ["Вступить (50 зол.)", "Подумаю"])
		if k == 0:
			if int(Game.P()["gold"]) < 50:
				await dlg.say(npc, "Возвращайся, когда наберёшь 50 монет.")
				return
			Game.P()["gold"] = int(Game.P()["gold"]) - 50
			g["member"] = true
			Game.add_item("guild_badge", 1)
			Game.sfx("levelup.ogg")
			await dlg.say(npc, "Добро пожаловать в гильдию, %s! Твой ранг — Медный. Контракты — на доске у стены." % pname())
			hud.banner("Вы вступили в гильдию!", "Ранг: Медный")
		return
	var rk: = guild_rank()
	var nxt: = "максимальный ранг!" if rk >= GUILD_RANKS.size() - 1 else "до ранга «%s» осталось контрактов: %d" % [GUILD_RANKS[rk + 1][0], int(GUILD_RANKS[rk + 1][1]) - int(g["done"])]
	await dlg.say(npc, "Твой ранг: %s. Выполнено контрактов: %d, %s Чем выше ранг — тем выше награды." % [GUILD_RANKS[rk][0], int(g["done"]), nxt])


func on_contract_done() -> void :
	var g: = guild()
	var before: = guild_rank()
	g["done"] = int(g["done"]) + 1
	var after: = guild_rank()
	if after > before:
		hud.banner("Новый ранг гильдии: " + str(GUILD_RANKS[after][0]), "Награды за контракты выросли")
		Game.P()["gold"] = int(Game.P()["gold"]) + 100 * after
		Game.add_item(["potion_big", "scroll_skill", "elixir", "ring_power"][min(after - 1, 3)], 1)


func guild_board(house: Dictionary) -> void :
	if not guild()["member"]:
		await dlg.say("", "Контракты доступны только членам гильдии. Поговорите с главой гильдии.")
		dlg.end()
		return
	var t: Dictionary = house.get("town", {})
	var v: VBoxContainer = hud._window("Контракты гильдии — ранг %s" % rank_name(), 480, 300)
	var list: VBoxContainer = hud._scroll(v)
	var found: = 0
	for i in 3:
		var gv: = GuildGiver.new()
		gv.nid = "guild_%d_%d_%d" % [int(t.get("rx", 0)), int(t.get("ry", 0)), i]
		gv.job = "guild"
		gv.town = t
		gv.home = world.town_center_px(t) if not t.is_empty() else world.player.position
		gv.position = gv.home
		var done: Array = world.quests.turn_in(gv)
		for d in done:
			hud.toast("Контракт «%s» выполнен!" % d, Color(0.7, 1, 0.7))
		var q = world.quests.offer_for(gv)
		if q == null or world.quests.is_taken(q):
			continue
		found += 1
		var row: = PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0.9, 0.85, 0.72, 0.95), Color(0.45, 0.3, 0.15), 4, 2, 6))
		var hb: = HBoxContainer.new()
		row.add_child(hb)
		var lb: = UI.label("%s\n%s\nНаграда: %d зол., %d опыта" % [q["title"], q["desc"], q["gold"], q["xp"]], 10, Color(0.15, 0.1, 0.05))
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(340, 0)
		hb.add_child(lb)
		var qq: Dictionary = q
		hb.add_child(UI.button("Взять", null, func():
			world.quests.accept(qq)
			guild_board(house), Vector2(70, 28)))
		list.add_child(row)
	if found == 0:
		list.add_child(UI.label("Новых контрактов нет. Загляните завтра.", 11))



const F_COLOR: = ["синий", "красный", "зелёный", "фиолетовый", "золотой", "белый"]
const F_HOBBY: = ["вышивать узоры", "собирать травы", "петь у костра", "читать о звёздах", "рисовать углём", "ловить рыбу на рассвете", "танцевать", "вырезать фигурки из дерева"]
const F_FEAR: = ["темноты", "пауков", "мертвецов", "высоты", "одиночества", "грозы"]
const F_DREAM: = ["увидеть море", "открыть свою лавку", "научиться магии", "объехать все королевства", "встретить настоящую любовь", "построить большой дом у озера"]
const FACT_KEYS: = ["hobby", "food", "color", "fear", "dream"]


func facts(npc) -> Dictionary:
	var h: int = abs(hash(str(npc.nid) + "facts"))
	return {"color": F_COLOR[h % F_COLOR.size()], "hobby": F_HOBBY[(h / 7) % F_HOBBY.size()], "fear": F_FEAR[(h / 61) % F_FEAR.size()], 
		"dream": F_DREAM[(h / 397) % F_DREAM.size()], "food": Db.iname(npc.likes[0]).to_lower()}


func _unknown_fact(npc) -> String:
	if npc.is_child or npc.role != "":
		return ""
	var known: Array = mem(npc).get("facts", [])
	for k in FACT_KEYS:
		if not k in known:
			return k
	return ""


func tell_fact(npc) -> void :
	var k: = _unknown_fact(npc)
	if k == "":
		return
	var f: = facts(npc)
	var aff: = int(npc.rel().get("aff", 0))
	if aff < 5 and k != "hobby":
		await dlg.say(npc, "Мы не так хорошо знакомы, чтобы я рассказывал%s тебе о себе." % gs(npc, "", "а"))
		return
	var lines: = {
		"hobby": "В свободное время я люблю %s. Это меня успокаивает." % f["hobby"], 
		"food": "Обожаю, когда на столе есть %s. Это моя слабость!" % f["food"], 
		"color": "Мой любимый цвет — %s. Сама не знаю почему, просто он тёплый." % f["color"] if npc.gender == "f" else "Мой любимый цвет — %s. Сам не знаю почему." % f["color"], 
		"fear": "Можно, я признаюсь?.. Я очень боюсь %s. Только никому не говори." % f["fear"], 
		"dream": "Знаешь, о чём я мечтаю? %s. Глупо, да?" % f["dream"].capitalize(), 
	}
	var emo: = "shy" if k in ["fear", "dream"] else "happy"
	await dlg.say(npc, lines[k], emo)
	var known: Array = mem(npc).get("facts", [])
	known.append(k)
	mem(npc)["facts"] = known
	var opts: Array
	match k:
		"fear":
			opts = [["Я буду рядом, если станет страшно.", "kind"], ["Ха, серьёзно? %s?" % f["fear"].capitalize(), "rude"]]
		"dream":
			opts = [["Совсем не глупо. Я верю, у тебя получится.", "kind"], ["Возьмёшь меня с собой?", "flirt"]]
		_:
			opts = [["Как здорово! Расскажешь ещё?", "kind"], ["Теперь я знаю, чем тебя порадовать.", "flirt"]]
	var labels: Array = opts.map( func(o): return o[0])
	var a: int = await dlg.ask("player", "Что ответить?", labels)
	var d: int = await _react(npc, opts[a][1])
	aff_add(npc, max(d, -6) + 2)
	hud.toast("Вы узнали кое-что о %s — запомните, это пригодится!" % npc.npc_name, Color(1, 0.85, 0.6))


func fact_quiz(npc, known: Array) -> void :
	var k: String = known[randi() % known.size()]
	var f: = facts(npc)
	var pools: = {"color": F_COLOR, "hobby": F_HOBBY, "fear": F_FEAR, "dream": F_DREAM}
	var q: = {"color": "А ты помнишь мой любимый цвет?", "hobby": "Слушай, а ты помнишь, чем я люблю заниматься?", "fear": "Ты ведь не забыл%s, чего я боюсь?" % ps("", "а"), 
		"dream": "Помнишь, о чём я мечтаю?", "food": "А что я люблю больше всего из еды? Помнишь?"}
	var right: String = f[k]
	var opts: Array = [right]
	if k == "food":
		for x in ["хлеб", "рыба", "сыр", "пирог", "мясо", "ягоды", "тыква"]:
			if x != right and opts.size() < 3:
				opts.append(x)
	else:
		var p: Array = pools[k].duplicate()
		p.shuffle()
		for x in p:
			if x != right and opts.size() < 3:
				opts.append(x)
	opts.shuffle()
	var a: int = await dlg.ask(npc, q[k], opts.map( func(o): return str(o).capitalize()), "surprise")
	if opts[a] == right:
		aff_add(npc, 8)
		await dlg.say(npc, "Ты запомнил%s! *сияет* Мне так приятно, что ты меня слушаешь." % ps("", "а"), "hearts")
	else:
		aff_add(npc, -3)
		await dlg.say(npc, "Нет... Я же тебе рассказывал%s. Ну ладно." % gs(npc, "", "а"), "sad")



const COMPLIMENTS: = [
	["eyes", "У тебя невероятные глаза. В них можно утонуть."], 
	["smile", "Твоя улыбка ярче любого факела в этом городе."], 
	["mind", "С тобой интереснее, чем с любым мудрецом королевства."], 
	["voice", "Я бы слушал%s твой голос вечно."], 
	["look", "Тебе невероятно идёт этот наряд."], 
	["brave", "Ты смелее многих стражников, которых я знаю."], 
]


func fav_compliment(npc) -> String:
	return COMPLIMENTS[abs(hash(str(npc.nid) + "cmp")) % COMPLIMENTS.size()][0]


func flirt_menu(npc) -> void :
	var r: Dictionary = npc.rel()
	var day: = Game.day()
	if int(r.get("flirt_day", -1)) != day:
		r["flirt_day"] = day
		r["flirt_n"] = 0
	while true:
		var aff: = int(r.get("aff", 0))
		var dating: bool = str(r.get("status", "")) == "dating"
		var opts: Array = ["Сделать комплимент", "Игриво пошутить", "Подмигнуть"]
		var acts: Array = ["comp", "joke", "wink"]
		if aff >= 45 or dating:
			opts.append("Взять за руку")
			acts.append("hand")
		if dating:
			opts.append("Поцеловать в щёку")
			acts.append("kiss")
			opts.append("Обнять")
			acts.append("hug")
		opts.append("Хватит флиртовать")
		acts.append("back")
		var i: int = await dlg.ask(npc, "*смотрит на вас с интересом*" if aff >= 30 else "Ты что-то хотел%s?" % ps("", "а"), opts)
		var act: String = acts[i]
		if act == "back":
			return
		if int(r.get("flirt_n", 0)) >= 4:
			await dlg.say(npc, "Ну всё, хватит! Ты меня совсем засмущал%s... Приходи завтра. *улыбается*" % ps("", "а"), "shy")
			return
		r["flirt_n"] = int(r.get("flirt_n", 0)) + 1
		_jealousy(npc)
		match act:
			"comp":
				var labels: Array = COMPLIMENTS.map( func(c): return (c[1] %ps("", "а")) if "%s" in c[1] else c[1])
				var k: int = await dlg.ask("player", "Какой комплимент сделать?", labels)
				await _compliment_reaction(npc, COMPLIMENTS[k][0])
			"joke":
				var jokes: = ["Ты, случайно, не волшебница? Стоит тебе появиться — все остальные исчезают." if npc.gender == "f" else "Ты, случайно, не волшебник? Стоит тебе появиться — все остальные исчезают.", 
					"Если бы ты была зомби, я бы сам%s дал%s себя укусить." % [ps("", "а"), ps("", "а")] if npc.gender == "f" else "Если бы ты был зомби, я бы сам%s дал%s себя укусить." % [ps("", "а"), ps("", "а")], 
					"Я потерял%s карту. Можно я буду смотреть в твои глаза — там дорога к счастью?" % ps("", "а")]
				var j: String = str(jokes[randi() % jokes.size()])
				await dlg.say("player", j)
				var pref: int = PREF.get(npc.personality, PREF["добрый"])["joke"]
				if aff < 20:
					aff_add(npc, 0)
					await dlg.say(npc, "Э-э... Это ты так знакомишься? *нервно смеётся*", "surprise")
				elif pref >= 3:
					aff_add(npc, 5)
					await dlg.say(npc, "Ха-ха-ха! Ну ты и дурашка! *толкает вас в плечо* Но мне понравилось.", "happy")
				elif pref >= 0:
					aff_add(npc, 2)
					await dlg.say(npc, "Ох... *прыскает от смеха* Ужасная шутка. Но милая.", "blush")
				else:
					aff_add(npc, -1)
					await dlg.say(npc, "Это было... очень глупо.", "angry")
			"wink":
				await dlg.say("", "Вы игриво подмигиваете.")
				match npc.personality:
					"весёлый":
						aff_add(npc, 3)
						await dlg.say(npc, "*подмигивает в ответ* Попал%s!" % ps("ся", "ась"), "happy")
					"застенчивый":
						aff_add(npc, 3 if aff >= 25 else 0)
						await dlg.say(npc, "О-ой... *мгновенно краснеет и отворачивается*", "shy")
					"гордый", "ворчливый":
						aff_add(npc, 0 if aff < 40 else 2)
						await dlg.say(npc, "Это что ещё такое было? ...Хм. *едва заметно улыбается*" if aff >= 40 else "Глаз дёргается? Сходи к знахарю.", "surprise")
					_:
						aff_add(npc, 2)
						await dlg.say(npc, "*смущённо хихикает* Ты чего?", "blush")
			"hand":
				if aff >= 55 or dating:
					aff_add(npc, 5)
					await dlg.say(npc, "*сжимает вашу ладонь в ответ и не отпускает* ...Тёплая.", "hearts")
				else:
					aff_add(npc, -2)
					await dlg.say(npc, "Ой... *осторожно убирает руку* Давай не так быстро, ладно?", "surprise")
			"kiss":
				aff_add(npc, 6)
				hud._fireworks()
				await dlg.say(npc, "*касается щеки и краснеет до ушей* Ещё раз так сделаешь — и я тебя никуда не отпущу.", "hearts")
			"hug":
				aff_add(npc, 5)
				await dlg.say(npc, "*прижимается к вам* Вот бы так стоять целую вечность...", "hearts")


func _compliment_reaction(npc, topic: String) -> void :
	var aff: = int(npc.rel().get("aff", 0))
	if aff < 20:
		aff_add(npc, 1)
		await dlg.say(npc, "Мы же едва знакомы... Но спасибо. *смущается*", "shy")
		return
	if topic == fav_compliment(npc):
		aff_add(npc, 8)
		mem(npc)["fav_found"] = true
		await dlg.say(npc, "Ты... правда так думаешь? *закрывает лицо руками* Мне никто никогда такого не говорил...", "hearts")
		return
	var d: int = PREF.get(npc.personality, PREF["добрый"])["flirt"]
	aff_add(npc, clamp(d, 1, 4))
	var lines: = {
		"гордый": ["Я знаю. Но слышать это от тебя... приятно.", "Хм. Наблюдательн%s." % ps("ый", "ая")], 
		"ворчливый": ["Хм... Ну... спасибо, что ли. *отводит взгляд*", "Ещё скажи, что я тебе нравлюсь. ...Ну скажи."], 
		"застенчивый": ["Я-я... с-спасибо... *прячется за волосами*", "П-перестань, я же сейчас сгорю со стыда..."], 
		"весёлый": ["Ха! Продолжай, продолжай, мне нравится!", "Ой, ну скажешь тоже! *хихикает*"], 
		"мечтательный": ["Как в балладе... Скажи ещё что-нибудь.", "*мечтательно вздыхает* Ты умеешь подбирать слова."], 
	}
	var pool: Array = lines.get(npc.personality, ["Ой, ну скажешь тоже... *краснеет*", "Перестань, я же сейчас покраснею! ...Уже, да?"])
	await dlg.say(npc, pool[randi() % pool.size()], "shy" if npc.personality == "застенчивый" else "blush")



const ROMANTIC: = ["flowers", "necklace", "ring", "wine", "amulet_life", "amulet_mana", "ruby", "sapphire", "emerald", "diamond", "pie", "honey"]


func already_gifted(npc) -> void :
	await dlg.say(npc, "Ты уже дарил%s мне сегодня подарок! Не балуй меня так. *улыбается*" % ps("", "а"), "blush")
	dlg.end()



func gift_scene(npc, id: String) -> void :
	if not is_instance_valid(npc):
		return
	npc.talk_lock = 999.0
	var n: int = npc.gift_reaction(id)
	if id == "ring" and npc.role != "spouse":
		n = 6
	var aff: = int(npc.rel().get("aff", 0))
	var romantic: bool = id in ROMANTIC and (aff >= 30 or npc.role == "spouse" or str(npc.rel().get("status", "")) == "dating")
	var item: String = Db.iname(id)

	_npc_hop(npc, n)
	await dlg.say("", "Вы протягиваете подарок: %s." % item.to_lower())
	var emo: = "blush"
	var line: = ""
	if n >= 15:
		emo = "hearts"
		var pool: = ["Это же %s! *прижимает к груди* Откуда ты узнал%s, что я это обожаю?" % [item.to_lower(), ps("", "а")], 
			"Не может быть... %s! *глаза блестят* Ты лучш%s, честное слово!" % [item, ps("ий", "ая")], 
			"*ахает и краснеет* Это мне?.. Правда мне? Спасибо, спасибо!"]
		line = pool[randi() % pool.size()]
		if npc.personality == "застенчивый":
			line = "Э-это... мне? *краснеет до кончиков ушей* Я... я буду беречь это всегда..."
			emo = "hearts"
		elif npc.personality == "гордый":
			line = "Хм. %s. *пытается скрыть улыбку, но не может* ...Ты угадал%s. Спасибо." % [item, ps("", "а")]
	elif romantic:
		emo = "blush"
		line = ["*смущённо опускает глаза* Ты даришь мне %s?.. Это так... романтично." % item.to_lower(), 
			"Ой... *краснеет* Мне никто раньше такого не дарил. Спасибо...", 
			"*берёт подарок дрожащими руками* Ты меня смущаешь... Но мне очень приятно."][randi() % 3]
		n += 3
	elif n >= 8:
		emo = "happy"
		line = ["Какой хороший подарок! Спасибо тебе.", "О, %s! Очень кстати. Спасибо!" % item.to_lower(), "Вот это да! Мне приятно, правда."][randi() % 3]
	elif n > 0:
		emo = "happy" if npc.personality == "весёлый" else ""
		line = ["Спасибо. Пригодится.", "О, спасибо!", "Хм, мило. Спасибо."][randi() % 3]
	else:
		emo = "angry" if npc.personality in ["гордый", "ворчливый"] else "sad"
		line = ["Это... что? %s? Ты серьёзно?" % item, "*морщится* Э-э... Спасибо, наверное.", "Ты решил%s от этого избавиться за мой счёт?" % ps("", "а")][randi() % 3]
	await dlg.say(npc, line, emo)
	aff_add(npc, n)
	if npc.role == "spouse":
		var sp: Dictionary = Game.state["spouse"]
		sp["last_talk"] = Game.day()
	if n >= 15 or romantic:
		var k: int = await dlg.ask("player", "Что сказать?", ["Для тебя — что угодно.", "Рад%s, что тебе понравилось!" % ps("", "а"), "Ты заслуживаешь большего."])
		var react: String = ["*улыбается и легко касается вашей руки*", "*кивает и прячет подарок поближе к сердцу*", "*краснеет ещё сильнее* Перестань... а то я сейчас расплачусь."][k]
		await dlg.say(npc, react, "hearts" if k != 1 else "blush")
		aff_add(npc, 1)
	_finish(npc)


func _npc_hop(npc, n: int) -> void :
	if not (npc is Node2D) or not is_instance_valid(npc):
		return
	var b: Node2D = npc.body
	var tw: = b.create_tween()
	if n > 0:
		for i in 2:
			tw.tween_property(b, "position:y", -7.0, 0.12).set_ease(Tween.EASE_OUT)
			tw.tween_property(b, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)
		for i in 5:
			var t2: = get_tree().create_timer(0.15 * i, true)
			t2.timeout.connect( func():
				if is_instance_valid(npc):
					hud.float_text(npc.position + Vector2(randf_range(-14, 10), -56), "♥", Color(1, 0.45, 0.65)))
		var bl: = b.create_tween()
		bl.tween_property(b, "modulate", Color(1.15, 0.85, 0.9), 0.3)
		bl.tween_property(b, "modulate", Color.WHITE, 0.8)
	else:
		tw.tween_property(b, "position:x", -3.0, 0.06)
		tw.tween_property(b, "position:x", 3.0, 0.06)
		tw.tween_property(b, "position:x", 0.0, 0.06)
