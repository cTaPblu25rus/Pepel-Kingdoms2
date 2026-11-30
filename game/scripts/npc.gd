extends CharacterBody2D


const LpcScript: = preload("res://scripts/lpc.gd")

var world
var nid: = ""
var job: = "villager"
var gender: = "m"
var npc_name: = ""
var personality: = "добрый"
var likes: Array = []
var look: Dictionary = {}
var town: Dictionary = {}
var home: = Vector2.ZERO
var role: = ""
var is_child: = false
var body: Node2D
var label: Label
var mark: Label
var wander_t: = 0.0
var target: = Vector2.ZERO
var talk_lock: = 0.0
var atk_cd: = 0.0
var t: = 0.0
var offer = null

const Chatter: = preload("res://scripts/chatter.gd")
const LIFE_JOBS: = ["villager", "farmer", "smith", "merchant", "hunter", "healer", "baker", "carpenter", "jeweler", "lady", "jester", "child", "lumberjack", "adventurer", "alchemist", "apprentice", "nun", "knight"]
var act: = ""
var act_t: = 0.0
var path: Array = []
var partner = null
var chat: Array = []
var chat_i: = 0
var chat_t: = 0.0
var chat_cd: = 0.0
var work_t: = 0.0
var stuck_t: = 0.0
var poi_i: = -1
var chat_lead: = false
var travel_t: = 0.0
static var bubbles_shown: = 0
static var chat_lines: = 0


func setup(id: String, j: String, g: String, rng: RandomNumberGenerator, tw: Dictionary, h: Vector2) -> void :
	nid = id
	job = j
	gender = g
	town = tw
	home = h
	is_child = j == "child"
	var names: Array = Db.FEMALE_NAMES if g == "f" else Db.MALE_NAMES
	npc_name = names[rng.randi() % names.size()]
	personality = Db.PERSONALITY[rng.randi() % Db.PERSONALITY.size()]
	likes = [Db.LIKES[rng.randi() % Db.LIKES.size()], Db.LIKES[rng.randi() % Db.LIKES.size()]]
	look = LpcScript.random_look(rng, g, j, is_child)


func setup_family(info: Dictionary, r: String, h: Vector2) -> void :
	role = r
	home = h
	nid = info.get("id", "family_" + str(info.get("name", "")))
	npc_name = info.get("name", "")
	gender = info.get("gender", "m")
	look = info.get("look", {})
	is_child = r == "child"
	job = "child" if is_child else str(info.get("job", "villager"))
	personality = info.get("pers", "добрый")
	likes = info.get("likes", ["flowers", "pie"])



func _fix_romance() -> void :
	if role != "" or not Game.state["npcs"].has(nid):
		return
	var r: Dictionary = Game.state["npcs"][nid]
	if str(r.get("status", "")) in ["dating", "engaged"] and gender == str(Game.P().get("gender", "m")):
		r["status"] = "friend"
		if str(Game.state.get("fiance", {}).get("id", "")) == nid:
			Game.state.erase("fiance")


func rel() -> Dictionary:
	var all: Dictionary = Game.state["npcs"]
	if role == "spouse":
		return Game.state["spouse"]
	if not all.has(nid):
		all[nid] = {"aff": 0, "status": ""}
	return all[nid]


func title() -> String:
	if role == "spouse":
		return "Супруг" if gender == "m" else "Супруга"
	if role == "child":
		return "Сын" if gender == "m" else "Дочь"
	if has_meta("title"):
		return str(get_meta("title"))
	if gender == "f":
		var ft: String = {"count": "Графиня", "baron": "Баронесса", "royal": "Королевская гвардейка", "militia": "Ополченка", "advisor": "Королевская советница", "knight": "Воительница", "elder": "Староста"}.get(job, "")
		if ft != "":
			return ft
	return Db.JOBS.get(job, "Житель")


func _ready() -> void :
	add_to_group("npc")
	_fix_romance()
	chat_cd = randf_range(2.0, 20.0)
	if role != "":
		add_to_group("family")
	collision_layer = 0
	collision_mask = 1 | 8
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs: = CollisionShape2D.new()
	var sh: = CircleShape2D.new()
	sh.radius = 6.0
	cs.shape = sh
	cs.position = Vector2(0, -5)
	add_child(cs)
	body = Node2D.new()
	body.set_script(LpcScript)
	add_child(body)
	body.set_look(look)
	if is_child:
		body.scale = Vector2(0.95, 0.95)
	label = Label.new()
	label.text = npc_name
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1, 1, 0.85))
	var lord: bool = job in ["king", "queen", "count", "baron", "elder"]
	if lord:
		label.text = title() + "\n" + npc_name
		label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(-40, -80 if lord else -70)
	if job == "royal":
		label.visible = false
	label.size = Vector2(80, 10)
	add_child(label)
	mark = Label.new()
	mark.add_theme_font_size_override("font_size", 14)
	mark.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	mark.add_theme_constant_override("outline_size", 4)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.position = Vector2(-10, -90)
	mark.size = Vector2(20, 18)
	add_child(mark)
	target = position
	if role == "" and not job in ["royal", "militia"]:
		offer = world.quests.offer_for(self)


func _draw() -> void :
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 10.0, Color(0, 0, 0, 0.28))


func indoors_now() -> bool:
	if not has_meta("house") or role != "" or job in ["guard", "king", "queen", "royal", "militia", "count", "baron", "elder", "knight", "advisor", "jester", "lady"] or has_meta("fixed") or has_meta("inside"):
		return false
	var h: float = Game.hour()
	return h >= 22.0 or h < 6.0


func _physics_process(delta: float) -> void :
	t += delta
	talk_lock -= delta
	atk_cd -= delta
	var p = world.player
	var to_p: Vector2 = p.position - position
	var v: = Vector2.ZERO
	if Engine.get_physics_frames() % 30 == 0:
		var inside: = indoors_now()
		visible = not inside
		if inside:
			position = home
	if not visible:
		return
	if has_meta("follow"):
		_follow(delta)
		return
	if has_meta("fixed"):
		if to_p.length() < 90.0:
			body.set_dir_vec(to_p)
		elif has_meta("face"):
			body.dir = int(get_meta("face"))
		else:
			body.set_dir_vec(Vector2.DOWN)
		body.walk(false)
		_update_mark()
		return

	if job in ["guard", "hunter", "royal", "militia", "knight", "adventurer"]:
		var foe = _nearest_hostile(260.0 if has_meta("post") else 220.0)
		if foe != null and has_meta("post") and foe.position.distance_to(home) > 320.0:
			foe = null
		if foe != null:
			var to_f: Vector2 = foe.position - position
			if to_f.length() < 34.0:
				if atk_cd <= 0.0:
					atk_cd = 0.9
					body.set_dir_vec(to_f)
					body.play("thrust" if job in ["guard", "royal", "militia"] else "slash")
					foe.take_damage(14.0 + world.difficulty_at(position) * 4.0, position)
			else:
				v = to_f.normalized() * 1.3
			_move(v, delta)
			return
	elif role != "spouse":
		var danger = _nearest_hostile(120.0)
		if danger != null:
			v = (position - danger.position).normalized() * 1.4
			_move(v, delta)
			return
	if talk_lock > 0.0 or (to_p.length() < 60.0 and not p.dead):
		body.set_dir_vec(to_p)
		_move(Vector2.ZERO, delta)
		_update_mark()
		return
	if _has_life():
		_life(delta)
		_update_mark()
		return
	var night: bool = Game.is_night()
	var radius: = 140.0
	if night and job != "guard":
		radius = 30.0
	if job == "guard":
		radius = 40.0 if has_meta("post") else 320.0
	if has_meta("radius"):
		radius = float(get_meta("radius"))
	if job in ["king", "queen"]:
		radius = 50.0
	wander_t -= delta
	if wander_t <= 0.0:
		wander_t = randf_range(2.0, 5.0)
		if randf() < 0.35:
			target = position
		else:
			target = home + Vector2(randf_range( - radius, radius), randf_range( - radius * 0.6, radius * 0.6))
	var to_t: = target - position
	if to_t.length() > 6.0:
		v = to_t.normalized() * (0.5 if not is_child else 0.8)
	_move(v, delta)
	_update_mark()



func _follow(delta: float) -> void :
	var p = world.player
	var foe = _nearest_hostile(200.0)
	var v: = Vector2.ZERO
	if foe != null and foe.position.distance_to(p.position) < 260.0:
		var to_f: Vector2 = foe.position - position
		if to_f.length() < 34.0:
			if atk_cd <= 0.0:
				atk_cd = 0.8
				body.set_dir_vec(to_f)
				body.play("slash")
				foe.take_damage(10.0 + float(get_meta("follow_pow", 1)) * 4.0, position)
		else:
			v = to_f.normalized() * 1.6
	else:
		var to_p: Vector2 = p.position + Vector2(-30, 10) - position
		if to_p.length() > 400.0:
			position = p.position + Vector2(-30, 10)
		elif to_p.length() > 40.0:
			v = to_p.normalized() * clamp(to_p.length() / 60.0, 0.6, 2.2)
	_move(v, delta)


func _move(v: Vector2, _delta: float) -> void :
	velocity = v * 60.0
	move_and_slide()
	if v.length() > 0.05:
		body.set_dir_vec(v)
	body.walk(v.length() > 0.05)
	if get_real_velocity().length() < 5.0 and v.length() > 0.1:
		wander_t = min(wander_t, 0.2)


func _nearest_hostile(r: float):
	var best = null
	var bd: = r
	for m in world.mobs():
		if m.dead or not m.hostile:
			continue
		var d: float = m.position.distance_to(position)
		if d < bd:
			bd = d
			best = m
	return best


func _update_mark() -> void :
	if Engine.get_process_frames() % 20 != 0:
		return
	var r: = rel()
	var txt: = ""
	var col: = Color(1, 0.85, 0.2)
	if world.quests.has_turn_in(nid):
		txt = "?"
		col = Color(0.4, 1, 0.4)
	elif offer != null and not world.quests.is_taken(offer):
		txt = "!"
	elif str(r.get("status", "")) in ["dating", "spouse"]:
		txt = "♥"
		col = Color(1, 0.45, 0.65)
	mark.text = txt
	mark.add_theme_color_override("font_color", col)
	mark.position.y = -90.0 + sin(t * 4.0) * 2.0



func greeting() -> String:
	var r: = rel()
	var aff: = int(r.get("aff", 0))
	var pname: String = Game.P()["name"]
	if role == "spouse":
		var lines: = ["Я так рада, что ты дома, %s." if gender == "f" else "Хорошо, что ты вернулась, %s." if Game.P()["gender"] == "f" else "Рад, что ты дома, %s.", 
			"Дети сегодня весь день спрашивали о тебе.", "Я приготовил%s ужин. Ты, наверное, голоден?" % ("а" if gender == "f" else ""), "Люблю тебя. Будь осторожен%s там, за стенами." % ("а" if Game.P()["gender"] == "f" else "")]
		var s: String = lines[randi() % lines.size()]
		return s % pname if s.find("%s") >= 0 else s
	if role == "child":
		var cl: = ["Мама, папа, смотри, я поймал жука!", "Расскажи сказку про драконов!", "А когда я вырасту, я тоже стану героем?", "Я помогал%s поливать грядки!" % ("а" if gender == "f" else ""), "Обними меня!"]
		return cl[randi() % cl.size()]
	if job == "king" or job == "queen":
		var rep: = int(Game.state["rep"].get(str(town.get("kkey", "")), 0))
		return "Добро пожаловать в %s, странник. Королевству %s нужны смелые люди. Ваша репутация у нас: %d." % [town.get("name", ""), town.get("kingdom", ""), rep]
	var base: = {
		"добрый": ["Рад%s тебя видеть! Чудесный денёк." % ("а" if gender == "f" else ""), "Береги себя, ночью из лесов выходят мертвецы.", "Если что-то понадобится — заходи!"], 
		"ворчливый": ["Чего надо?", "Опять эти монстры... житья от них нет.", "Ходят тут всякие..."], 
		"весёлый": ["Ха! Слыхал%s, как трактирщик свалился в колодец?" % ("а" if Game.P()["gender"] == "f" else ""), "Жизнь прекрасна, даже в конце света!", "Потанцуем на празднике?"], 
		"застенчивый": ["О... п-привет.", "Я... я тут просто стою.", "Ты правда хочешь со мной поговорить?"], 
		"гордый": ["Мой род служит королю уже три поколения.", "Не каждый достоин моего внимания.", "Ну, говори."], 
		"мечтательный": ["Говорят, в глубоких пещерах спят древние артефакты...", "Я мечтаю увидеть море.", "Ты видел%s звёзды этой ночью?" % ("а" if Game.P()["gender"] == "f" else "")], 
	}
	var lst: Array = base.get(personality, base["добрый"])
	var s2: String = lst[randi() % lst.size()]
	if aff >= 60:
		s2 = "%s! Как же я рад%s тебя видеть." % [pname, "а" if gender == "f" else ""]
	if randf() < 0.3:
		s2 += " " + rumor()
	return s2


func rumor() -> String:
	if not town.is_empty() and randf() < 0.55:
		return preload("res://scripts/living_world.gd").news(town)
	var tips: = [
		"Кстати, я слышал%s, что в пещерах полно руды и сундуков." % ("а" if gender == "f" else ""), 
		"Если приручить корову морковкой, она будет давать молоко каждый день.", 
		"Говорят, обручальное кольцо можно выплавить из золота и кристалла.", 
		"Ночью мёртвые встают из земли. Лучше сидеть у костра или дома.", 
		"На проклятых землях бродят скелеты, но там много угля.", 
		"Король щедро платит тем, кто помогает королевству.", 
		"Разбойники разбивают лагеря в глуши. Там бывает добыча.", 
		"Лучше всего мне по душе %s." % Db.iname(likes[0]), 
	]
	return tips[randi() % tips.size()]


func shop_list() -> Array:
	var base: = _shop_base()
	if base.is_empty():
		return base
	for g in Db.GenScript.shop(job, Game.day() + nid.hash() % 5):
		if not g in base:
			base.append(g)
	return base


func _shop_base() -> Array:
	match job:
		"baker":
			return ["bread", "pie", "cheese", "milk", "honey", "juice", "salad", "soup", "water", "corn", "seed_tomato", "seed_radish"]
		"carpenter":
			return ["plank", "wood", "stone", "brick", "glass", "clay", "sand", "hammer", "workbench", "carpentry", "door", "wall_wood", "floor_wood", "chair_wood", "table", "bed_simple", "chest", "torch", "fence", "candle", "plant_pot", "rug_small", "crate", "barrel"]
		"jeweler":
			return ["ring", "necklace", "amulet_life", "amulet_mana", "ring_power", "ruby", "sapphire", "emerald", "crystal", "gold_bar", "silver_bar", "wine", "amulet_ward"]
		"guildmaster":
			return ["potion_hp", "potion_big", "potion_speed", "potion_str", "antidote", "arrow", "arrow_fire", "boots", "scroll_skill"]
		"merchant":
			return ["seed_carrot", "seed_potato", "seed_corn", "seed_cabbage", "seed_beet", "seed_pepper", "seed_tomato", "bread", "water", "arrow", "rod", "hoe", "can", "flowers", "necklace", "ring", "book", "wool", "cloth", "string", "leather", "lemon", "orange", "grapes", "banana", "wine", "saddle", "whistle"]
		"smith":
			return ["axe", "pickaxe", "axe_iron", "pickaxe_iron", "hammer", "dagger", "sword_iron", "sword_steel", "spear", "mace", "bow", "bow_long", "arrow", "armor_leather", "armor_chain", "armor_iron", "helm", "boots", "iron_bar", "coal", "anvil", "furnace", "torch"]
		"farmer":
			return ["seed_carrot", "seed_potato", "seed_corn", "seed_watermelon", "seed_pumpkin", "seed_pepper", "seed_tomato", "seed_radish", "carrot", "corn", "tomato", "cabbage", "potato", "milk", "cheese", "honey", "hoe", "can", "hay", "grain_basket", "fertilizer", "sprinkler", "scarecrow"]
		"alchemist":
			return ["potion_hp", "potion_mp", "potion_st", "potion_big", "potion_speed", "potion_str", "antidote", "elixir", "potion_shield", "potion_regen", "potion_luck", 
				"potion_wisdom", "potion_giant", "potion_invis", "mushroom", "berries", "crystal", "honey", "feather", "slime", "glass", "alchemy", "cauldron", "potion_shelf", "herb_rack", "book"]
		"apprentice":
			return ["potion_hp", "potion_mp", "antidote", "berries", "mushroom", "herb_rack", "candle"]
		"healer":
			return ["potion_hp", "potion_mp", "potion_st", "potion_big", "antidote", "berries", "mushroom", "lemon", "staff", "staff_ice", "book", "alchemy", "hat_mage", "scroll_home", "scroll_town", "rune_return", "potion_shield"]
		"innkeeper":
			return ["meat", "fish", "bread", "pie", "milk", "water", "cheese"]
		"hunter":
			return ["bow", "bow_long", "arrow", "arrow_fire", "hide", "leather", "raw_meat", "meat", "raw_fish", "fish", "feather", "boots", "saddle"]
	return []


func price_mul() -> float:
	var m: = preload("res://scripts/living_world.gd").price_factor(town)
	m *= Game.perk("buy")
	var rep: = int(Game.state["rep"].get(str(town.get("kkey", "")), 0))
	if rep >= 60:
		m *= 0.9
	if int(rel().get("aff", 0)) >= 50:
		m *= 0.9
	return m


func gift_reaction(id: String) -> int:
	if id in likes:
		return 15
	var gi: Dictionary = Db.item(id)
	if gi.has("gift_aff"):
		return int(gi["gift_aff"]) + 6
	if str(id).begins_with("g_bouquet") or str(id).begins_with("g_cut_") or str(id).begins_with("g_pot_pink"):
		return 12
	var t: String = gi.get("t", "")
	if t == "gift":
		return 10
	if t == "food":
		return 4
	if id in ["stone", "slime", "bone", "raw_meat", "eye"]:
		return -5
	return 2



func _has_life() -> bool:
	return role == "" and not has_meta("fixed") and not has_meta("radius") and not has_meta("inside") and not has_meta("post") and job in LIFE_JOBS and not town.is_empty()


func _tc() -> Vector2:
	return world.town_center_px(town)


func _th() -> float:
	return world.town_half(town)


func _inside(p: Vector2) -> bool:
	var d: = (p - _tc()).abs()
	return d.x < _th() - 6.0 and d.y < _th() - 6.0


func _gates() -> Array:
	var out: Array = [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)]
	if not town.get("capital", false):
		out.append(Vector2(0, -1))
	return out



func _route(dest: Vector2) -> void :
	path = []
	if _inside(position) != _inside(dest):
		var c: = _tc()
		var h: = _th()
		var best: Vector2 = _gates()[0]
		var bd: = 1000000000.0
		for g in _gates():
			var gp: Vector2 = c + g * h
			var d: float = position.distance_to(gp) + gp.distance_to(dest)
			if d < bd:
				bd = d
				best = g
		var inner: Vector2 = c + best * (h - 46.0)
		var outer: Vector2 = c + best * (h + 56.0)
		path = [inner, outer] if _inside(position) else [outer, inner]
	path.append(dest)
	stuck_t = 0.0



func _pois() -> Array:
	var par = get_parent()
	if par.has_meta("pois"):
		return par.get_meta("pois")
	var h: = _th()
	var out: Array = [_tc() + Vector2(0, 40), _tc() + Vector2( - h * 0.45, - h * 0.3), _tc() + Vector2(h * 0.45, - h * 0.3), _tc() + Vector2( - h * 0.5, h * 0.45), _tc() + Vector2(h * 0.5, h * 0.45)]
	for n in par.get_children():
		if n.is_in_group("town_door"):
			out.append(n.position + Vector2(0, 44))
		elif n.is_in_group("stall") and n.has_meta("front"):
			out.append(n.get_meta("front") + Vector2(0, 26))
		elif n.is_in_group("board"):
			out.append(n.position + Vector2(0, 40))
	par.set_meta("pois", out)
	par.set_meta("pois_occ", {})
	return out


func _poi_take() -> Vector2:
	var pois: = _pois()
	var occ: Dictionary = get_parent().get_meta("pois_occ")
	_poi_free()
	var free: Array = []
	for k in pois.size():
		if int(occ.get(k, 0)) < 1:
			free.append(k)
	var k: int = free[randi() % free.size()] if not free.is_empty() else randi() % pois.size()
	occ[k] = int(occ.get(k, 0)) + 1
	poi_i = k
	return pois[k] + Vector2(randf_range(-70, 70), randf_range(-14, 40))


func _poi_free() -> void :
	if poi_i >= 0 and get_parent().has_meta("pois_occ"):
		var occ: Dictionary = get_parent().get_meta("pois_occ")
		occ[poi_i] = maxi(0, int(occ.get(poi_i, 1)) - 1)
	poi_i = -1


func _outside_spot(dmin: float, dmax: float) -> Vector2:
	var g: Vector2 = _gates()[randi() % _gates().size()]
	var side: = Vector2(g.y, g.x)
	return _tc() + g * (_th() + randf_range(dmin, dmax)) + side * randf_range( - dmax * 0.7, dmax * 0.7)


func _find_tree(near: Vector2) -> Vector2:
	var best: = Vector2.INF
	var bd: = 380.0
	for n in get_tree().get_nodes_in_group("obj"):
		if not n.has_meta("o") or str(n.get_meta("o").get("k", "")) != "tree":
			continue
		var d: float = n.position.distance_to(near)
		if d < bd and not _inside(n.position):
			bd = d
			best = n.position
	return best


func _set_act(a: String, dur: float, dest = null) -> void :
	act = a
	act_t = dur
	work_t = 0.0
	if dest != null:
		_route(dest)
	else:
		path = []


func _choose() -> void :
	if partner != null:
		_end_chat()
	var h: float = Game.hour()
	if Game.is_night() or h < 7.0:
		_poi_free()
		_set_act("rest", randf_range(15, 30), home + Vector2(randf_range(-30, 30), randf_range(-6, 16)))
		return
	if h >= 18.0 and h < 21.0 and job != "guard":
		_set_act("stroll", randf_range(8, 15), _poi_take())
		return
	var r: = randf()
	if chat_cd <= 0.0 and r < (0.5 if not job in ["lumberjack", "adventurer", "farmer", "hunter"] else 0.15) and _try_chat():
		return
	r = randf()
	match job:
		"lumberjack":
			if r < 0.7:
				var tr: = _find_tree(_outside_spot(120, 380))
				if tr != Vector2.INF:
					_set_act("chop", randf_range(10, 16), tr + Vector2(-20 if randf() < 0.5 else 20, 6))
					set_meta("work_at", tr)
					return
		"farmer":
			if r < 0.6:
				_set_act("farm", randf_range(10, 18), _outside_spot(60, 200))
				return
		"hunter":
			if r < 0.55:
				_set_act("hunt", randf_range(18, 30), _outside_spot(200, 520))
				return
		"adventurer":
			if r < 0.45:
				_set_act("quest", randf_range(25, 45), _outside_spot(500, 1000))
				return
			elif r < 0.65:
				_poi_free()
				_set_act("board", randf_range(5, 9), _tc() + Vector2(randf_range(-40, 40), 30))
				return
		"smith", "carpenter", "baker", "healer", "alchemist", "apprentice", "jeweler":
			if r < 0.5:
				_set_act("work", randf_range(10, 20), home + Vector2(randf_range(-20, 20), 0))
				return
		"merchant":
			if r < 0.6:
				_set_act("idle", randf_range(10, 20), home)
				return
		"child":
			if r < 0.6:
				_set_act("play", randf_range(8, 14), _tc() + Vector2(randf_range(-150, 150), randf_range(-60, 120)))
				return
	_set_act("stroll", randf_range(6, 14), _poi_take())



func _free_for_chat() -> bool:
	return visible and partner == null and chat_cd <= 0.0 and act in ["stroll", "idle", "board", "rest", "play"] and not has_meta("follow") and talk_lock <= 0.0


func _try_chat() -> bool:
	if Game.is_night():
		return false
	var best = null
	var bd: = 420.0
	for n in get_parent().get_children():
		if n == self or not n.is_in_group("npc") or not n.has_method("_free_for_chat"):
			continue
		if not n._has_life() or not n._free_for_chat() or n.is_child != is_child:
			continue
		var d: float = n.position.distance_to(position)
		if d < bd:
			bd = d
			best = n
	if best == null:
		return false
	var mid: Vector2 = (position + best.position) * 0.5
	if not _inside(mid):
		mid = _tc() + Vector2(randf_range(-80, 80), randf_range(-40, 60))

	var near_chats: = 0
	for n in get_parent().get_children():
		if n.get("act") == "chat" and n.get("chat_lead") == true and n != self:
			if n.position.distance_to(mid) < 130.0:
				return false
			if world.player != null and n.position.distance_to(world.player.position) < 700.0:
				near_chats += 1
	if near_chats >= 5:
		return false
	partner = best
	chat_lead = true
	best.partner = self
	best.chat_lead = false
	_poi_free()
	best._poi_free()
	var side: = Vector2(21, 0)
	_set_act("chat", 26.0, mid - side)
	best._set_act("chat", 26.0, mid + side)
	chat = Chatter.make(self, best, world)
	chat_i = 0
	chat_t = 6.0
	return true


func _end_chat() -> void :
	var p = partner
	partner = null
	chat_cd = randf_range(8, 22)
	if p != null and is_instance_valid(p) and p.partner == self:
		p.partner = null
		p.chat_cd = randf_range(8, 22)
		p.act_t = 0.0
	act_t = 0.0


func _chat_tick(delta: float) -> void :
	if partner == null or not is_instance_valid(partner) or partner.partner != self or not partner.visible:
		partner = null
		act_t = 0.0
		return
	if not path.is_empty():
		return
	body.set_dir_vec(partner.position - position)
	if not chat_lead:
		return
	chat_t -= delta
	var near: bool = partner.path.is_empty() or position.distance_to(partner.position) < 60.0
	if chat_i == 0 and not near and chat_t > 0.0:
		return
	if chat_t > 0.0 and chat_i > 0:
		return
	if chat_i >= chat.size():
		_end_chat()
		return
	var ln: Array = chat[chat_i]
	var who = self if int(ln[0]) == 0 else partner
	var txt: String = str(ln[1])
	chat_lines += 1
	if world.player != null and world.player.position.distance_to(position) < 720.0:
		bubbles_shown += 1
		world.cutscene.bubble(who, txt, 2.4 + txt.length() * 0.035, true)
		if randf() < 0.15:
			who.body.play("spellcast")
	chat_t = 2.7 + txt.length() * 0.035
	chat_i += 1



func _life(delta: float) -> void :
	chat_cd -= delta

	if path.is_empty() or act == "chat":
		act_t -= delta
		travel_t = 0.0
	else:
		travel_t += delta
		if travel_t > 70.0:
			travel_t = 0.0
			path = []
			act_t = 0.0
	if act == "chat" and act_t <= 0.0:
		_end_chat()
	if act == "" or act_t <= 0.0:
		_choose()
	var v: = Vector2.ZERO
	var spd: = 0.5 if not is_child else 0.85
	if act in ["quest", "hunt", "chop", "farm"] and not path.is_empty():
		spd = 0.7
	if act == "play":
		spd = 1.0
	if not path.is_empty():
		var wp: Vector2 = path[0]
		var to_w: = wp - position
		if to_w.length() < 8.0:
			path.pop_front()
		else:
			v = to_w.normalized() * spd
			if get_real_velocity().length() < 4.0:
				stuck_t += delta
				if stuck_t > 1.2:
					stuck_t = 0.0
					set_meta("stucks", int(get_meta("stucks", 0)) + 1)
					if int(get_meta("stucks")) >= 4:

						set_meta("stucks", 0)
						path = []
						act_t = 0.0
						if act == "chat":
							_end_chat()
					else:

						var perp: = Vector2(to_w.y, - to_w.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
						path.push_front(position + perp * 44.0 - to_w.normalized() * 10.0)
			else:
				stuck_t = 0.0
				if path.size() == 1:
					set_meta("stucks", 0)
		_move(v, delta)
		return

	_move(Vector2.ZERO, delta)
	work_t -= delta
	match act:
		"chat":
			_chat_tick(delta)
		"chop":
			if has_meta("work_at"):
				body.set_dir_vec(get_meta("work_at") - position)
			if work_t <= 0.0:
				work_t = 0.85
				body.play("slash")
			if act_t < 0.4 and randf() < 0.4 and _near_player(600.0):
				world.cutscene.bubble(self, ["Ух, тяжёлое бревно!", "Хватит на сегодня дров.", "Ещё пара деревьев — и домой."][randi() % 3], 2.5, true)
		"farm":
			body.set_dir_vec(Vector2.DOWN)
			if work_t <= 0.0:
				work_t = 1.1
				body.play("thrust")
		"work":
			if work_t <= 0.0:
				work_t = 1.0 if job == "smith" else 2.2
				body.play("slash" if job in ["smith", "carpenter"] else "spellcast")
		"hunt":
			if work_t <= 0.0:
				work_t = randf_range(2.0, 4.0)
				var foe = _nearest_hostile(220.0)
				if foe != null:
					body.set_dir_vec(foe.position - position)
					body.play("shoot")
					foe.take_damage(9.0 + world.difficulty_at(position) * 3.0, position)
				else:
					_route(position + Vector2(randf_range(-120, 120), randf_range(-90, 90)))
		"quest":
			if work_t <= 0.0:
				work_t = randf_range(3.0, 6.0)
				if act_t > 4.0:
					_route(position + Vector2(randf_range(-160, 160), randf_range(-120, 120)))
				else:
					if _near_player(700.0):
						world.cutscene.bubble(self, ["Задание выполнено! В гильдию за наградой.", "Ещё одно логово зачищено!", "Фух... Теперь домой."][randi() % 3], 2.8, true)
					_set_act("stroll", 4.0, _tc() + Vector2(randf_range(-60, 60), 40))
		"play":
			if work_t <= 0.0:
				work_t = randf_range(1.0, 2.0)
				_route(_tc() + Vector2(randf_range(-160, 160), randf_range(-60, 130)))
		"stroll", "idle", "board":
			if work_t <= 0.0:
				work_t = randf_range(2.0, 4.0)
				if chat_cd <= 0.0 and not Game.is_night() and randf() < (0.75 if _near_player(500.0) else 0.35) and _try_chat():
					return
				body.set_dir_vec(Vector2(randf_range(-1, 1), randf_range(-1, 1)))


func _near_player(r: float) -> bool:
	return world.player != null and world.player.position.distance_to(position) < r
