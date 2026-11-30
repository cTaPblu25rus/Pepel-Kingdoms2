extends Node


const HorseScript: = preload("res://scripts/horse.gd")
const TS: = 32
const HORSE_NAMES: = ["Буран", "Ветер", "Гром", "Звёздочка", "Уголёк", "Сокол", "Буря", "Рыжик", "Метель", "Искра"]
const REGROW: = {"wreck": 7 * 1440.0, "ruin": 7 * 1440.0, "grave": 3 * 1440.0}

var world


func hud():
	return world.hud



func _sr_key(n: Node2D) -> String:
	return str(n.get_meta("o")["i"])


func can_search(n: Node2D) -> bool:
	var o: Dictionary = n.get_meta("o")
	if o["k"] == "caravan":
		return not Game.flag("car_" + str(o["id"]))
	var st: Dictionary = world.chunk_state(n.get_meta("c"))
	if not st.has("sr"):
		return true
	var t = st["sr"].get(_sr_key(n), null)
	return t == null or Game.minutes() - float(t) > float(REGROW.get(str(o.get("sk", "wreck")), 7 * 1440.0))


func mark_searched_look(n: Node2D) -> void :
	if not can_search(n):
		n.get_node("S").modulate = Color(0.72, 0.68, 0.66)


func search_done(n: Node2D) -> void :
	if not can_search(n):
		return
	var o: Dictionary = n.get_meta("o")
	var kind: String = "caravan" if o["k"] == "caravan" else str(o.get("sk", "wreck"))
	if kind == "caravan":
		Game.set_flag("car_" + str(o["id"]))
	else:
		var st: Dictionary = world.chunk_state(n.get_meta("c"))
		if not st.has("sr"):
			st["sr"] = {}
		st["sr"][_sr_key(n)] = Game.minutes()
	n.get_node("S").modulate = Color(0.72, 0.68, 0.66)
	var pos: Vector2 = n.position + Vector2(0, 14)
	var mult: float = world.difficulty_at(n.position)
	match kind:
		"wreck":
			_loot(pos, [["wood", 3, 0.8], ["plank", 3, 0.5], ["bread", 2, 0.6], ["water", 1, 0.5], ["arrow", 8, 0.4], ["iron_bar", 1, 0.35], ["cloth", 2, 0.3], ["seed_tomato", 3, 0.2], ["saddle", 1, 0.08], ["whistle", 1, 0.05]], 2, 4)
			_gold(randi_range(3, 15))
			hud().toast("Брошенная повозка: кто-то оставил вещи", Color(1, 0.9, 0.6))
		"ruin":
			_loot(pos, [["stone", 4, 0.7], ["crystal", 1, 0.5], ["book", 1, 0.3], ["gold_bar", 1, 0.25], ["scroll_town", 1, 0.2], ["scroll_home", 1, 0.15], ["rune_return", 1, 0.15], ["sapphire", 1, 0.12], ["amulet_ward", 1, 0.04], ["scroll_skill", 1, 0.05]], 2, 3)
			_gold(randi_range(5, 25))
			hud().toast("Среди камней руин нашлось кое-что ценное", Color(1, 0.9, 0.6))
		"grave":
			_loot(pos, [["bone", 2, 0.8], ["necklace", 1, 0.15], ["potion_mp", 1, 0.3], ["ring", 1, 0.04], ["scroll_skill", 1, 0.05], ["silver_bar", 1, 0.2]], 1, 3)
			_gold(randi_range(8, 30))
			if randf() < 0.55:
				var m = world.spawn_mob(["zombie", "skeleton", "ghost"][randi() % 3], n.position + Vector2(randf_range(-30, 30), 40), "wild", mult)
				m.always_aggro = true
				hud().banner("Из могилы поднялся мертвец!", "")
				Game.sfx("roar.ogg", -4)
			else:
				hud().toast("Могила обыскана. Покойся с миром...", Color(0.8, 0.8, 0.9))
		"caravan":
			_loot(pos, [["silver_bar", 2, 0.7], ["gold_bar", 2, 0.5], ["cloth", 3, 0.6], ["wine", 2, 0.5], ["saddle", 1, 0.4], ["saddlebag", 2, 0.6], ["ruby", 1, 0.25], ["scroll_ghost_horse", 1, 0.08], ["potion_shield", 1, 0.3]], 3, 6)
			_gold(randi_range(60, 150))
			hud().banner("Караван обыскан!", "Богатая добыча")
			Game.sfx("levelup.ogg", -6)
	gen_loot({"wreck": 1, "ruin": 2, "grave": 1, "caravan": 2}.get(kind, 1), pos, 0 if kind != "caravan" else 2, 1 if kind != "caravan" else 4)
	world.add_xp(6 if kind != "caravan" else 25)


func _loot(pos: Vector2, table: Array, mn: int, mx: int) -> void :
	var cnt: = randi_range(mn, mx)
	var got: = 0
	var tries: = 0
	while got < cnt and tries < 40:
		tries += 1
		var e: Array = table[randi() % table.size()]
		if randf() < float(e[2]):
			world.drop_item(str(e[0]), randi_range(1, int(e[1])), pos + Vector2(randf_range(-22, 22), randf_range(-6, 10)))
			got += 1



func gen_loot(tier: int, pos: Vector2, mn: int, mx: int) -> void :
	var pool: Array = Db.GenScript.loot(tier)
	if pool.is_empty():
		return
	for i in randi_range(mn, mx):
		world.drop_item(str(pool[randi() % pool.size()]), 1, pos + Vector2(randf_range(-24, 24), randf_range(-6, 12)))


func _gold(g: int) -> void :
	var P: Dictionary = Game.P()
	P["gold"] = int(P["gold"]) + g
	hud().float_text(world.player.position + Vector2(0, -50), "+%d зол." % g, Color(1, 0.85, 0.3))


func open_bag(id: String) -> void :
	var P: Dictionary = Game.P()
	Game.remove_slot(int(P["sel"]), 1)
	Game.sfx("chest.ogg")
	var pos: Vector2 = world.player.position + world.player.facing * 22.0
	var bi: Dictionary = Db.item(id)
	if bi.has("gold"):
		if int(bi["gold"]) > 0:
			_gold(randi_range(int(bi["gold"]) / 2, int(bi["gold"])))
		else:
			gen_loot(1 + randi() % 3, pos, 2, 3)
		hud().toast("Вы открыли: " + str(bi["n"]), Color(1, 0.9, 0.6))
		return
	_loot(pos, [["bread", 2, 0.6], ["meat", 1, 0.4], ["arrow", 10, 0.5], ["potion_hp", 1, 0.4], ["water", 1, 0.5], ["iron_bar", 1, 0.3], ["whistle", 1, 0.06], ["scroll_town", 1, 0.1]], 2, 3)
	_gold(randi_range(10, 40))
	hud().toast("Вы открыли седельную сумку", Color(1, 0.9, 0.6))



func use_magic(id: String, it: Dictionary) -> void :
	var p = world.player
	var kind: String = it.get("magic", "")
	var dest: = Vector2.INF
	match kind:
		"treasure":
			if world.mode != "over":
				p._warn("Карта работает только на поверхности")
				return
			Game.remove_slot(int(Game.P()["sel"]), 1)
			var tp: Vector2 = p.position + Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * 60.0
			world.fx(tp, "res://assets/fx/heal.png", 64, 64, 6, 10.0, Vector2(1.2, 1.2), Color(1, 0.85, 0.3))
			_gold(randi_range(60, 180))
			gen_loot(2, tp, 2, 4)
			hud().banner("Клад найден!", "Карта привела вас к тайнику")
			Game.sfx("levelup.ogg", -4)
			return
		"exit":
			if world.mode != "cave":
				p._warn("Руна работает только в пещере или подземелье")
				return
			Game.remove_slot(int(Game.P()["sel"]), 1)
			_flash(p.position)
			world.exit_cave()
			_flash(p.position)
			return
		"home":
			if Game.state["home"].size() == 2:
				dest = Vector2(int(Game.state["home"][0]) * TS + 16, int(Game.state["home"][1]) * TS + 60)
			else:
				var c: Dictionary = world.gen.town(1, 1)
				dest = world.town_center_px(c) + Vector2(0, 140)
		"town":
			var tx: = floori(p.position.x / TS)
			var ty: = floori(p.position.y / TS)
			if world.mode != "over" and Game.state["cave_return"].size() == 2:
				tx = floori(float(Game.state["cave_return"][0]) / TS)
				ty = floori(float(Game.state["cave_return"][1]) / TS)
			var towns: Array = world.gen.nearest_towns(tx, ty, 2)
			if towns.is_empty():
				p._warn("Поблизости нет городов")
				return
			dest = world.town_center_px(towns[0]) + Vector2(0, 140)
	if dest == Vector2.INF:
		return
	Game.remove_slot(int(Game.P()["sel"]), 1)
	_flash(p.position)
	if world.mode == "cave":
		world.exit_cave()
	elif world.mode == "house":
		world.exit_house()
	p.position = dest
	world.camera.reset_smoothing()
	world._update_chunks(true)
	world._update_towns()
	_flash(dest)
	hud().toast("Свиток перенёс вас: " + str(it["n"]), Color(0.75, 0.85, 1))


func _flash(pos: Vector2) -> void :
	world.fx(pos + Vector2(0, -24), "res://assets/fx/lightning.png", 64, 64, 10, 24.0, Vector2(1.2, 1.2), Color(0.7, 0.8, 1))
	Game.sfx("bolt.ogg", -4)



func saddle_horse(m) -> void :
	if not Game.state.get("horse", {}).is_empty():
		var ans: int = await hud().dlg.ask("", "У вас уже есть конь — %s. Оседлать эту лошадь вместо него? Старый конь уйдёт на волю." % Game.state["horse"].get("name", ""), ["Да, оседлать", "Нет"])
		hud().dlg.end()
		if ans != 0:
			return
		for h in get_tree().get_nodes_in_group("myhorse"):
			h.queue_free()
	if not is_instance_valid(m) or m.dead:
		return
	var color: String = m.get_meta("color", "brown")
	var nm: String = HORSE_NAMES[randi() % HORSE_NAMES.size()]
	Game.remove_slot(int(Game.P()["sel"]), 1)
	Game.state["horse"] = {"color": color, "name": nm, "x": m.position.x, "y": m.position.y}
	m.queue_free()
	world.player.mount("horse")
	hud().banner("У вас теперь есть конь!", "Его зовут %s. Свисток позовёт его откуда угодно" % nm)
	Game.sfx("levelup.ogg", -4)


func spawn_my_horse() -> void :
	var hs: Dictionary = Game.state.get("horse", {})
	for h in get_tree().get_nodes_in_group("myhorse"):
		h.queue_free()
	if hs.is_empty() or world.mode != "over" or world.player.riding == "horse":
		return
	var h: = Node2D.new()
	h.set_script(HorseScript)
	h.world = world
	h.color = str(hs.get("color", "brown"))
	h.position = Vector2(float(hs.get("x", 0.0)), float(hs.get("y", 0.0)))
	world.entities.add_child(h)


func whistle() -> void :
	var p = world.player
	Game.sfx("quest.ogg", -4)
	if Game.state.get("horse", {}).is_empty():
		p._warn("У вас пока нет коня. Оседлайте дикую лошадь!")
		return
	if p.riding == "horse":
		p._warn("Вы и так в седле")
		return
	if world.mode != "over":
		p._warn("Конь не услышит вас здесь")
		return
	var found: = false
	for h in get_tree().get_nodes_in_group("myhorse"):
		h.come_to(p.position)
		found = true
	if not found:
		Game.state["horse"]["x"] = p.position.x - 260.0
		Game.state["horse"]["y"] = p.position.y + 40.0
		spawn_my_horse()
		for h in get_tree().get_nodes_in_group("myhorse"):
			h.come_to(p.position)
	hud().toast("%s скачет к вам!" % Game.state["horse"].get("name", "Конь"), Color(1, 0.9, 0.6))



func auto_dismount() -> void :
	var p = world.player
	if p.riding == "":
		return
	var was: String = p.riding
	p.dismount(true)
	if was == "horse":
		var hs: Dictionary = Game.state.get("horse", {})
		hs["x"] = p.position.x + 40.0
		hs["y"] = p.position.y + 30.0



func dungeon_menu(n: Node2D) -> void :
	var o: Dictionary = n.get_meta("o")
	var did: String = str(o["id"])
	var best: int = int(Game.state.get("dungeons", {}).get(did, 0))
	var opts: Array = ["Этаж 1"]
	var floors: Array = [1]
	var cp: = 5
	while cp < best:
		opts.append("Этаж %d" % (cp + 1))
		floors.append(cp + 1)
		cp += 5
	opts.append("Уйти")
	var txt: = "Подземелье Испытаний. С каждым этажом враги сильнее, а награда богаче. Каждый пятый этаж охраняет босс."
	if best > 0:
		txt += " Ваш рекорд: этаж %d." % best
	var k: int = await hud().dlg.ask("", txt, opts)
	hud().dlg.end()
	if k >= floors.size():
		return
	auto_dismount()
	world.enter_cave("dg:%s:%d" % [did, floors[k]])


static func dg_floor(cid: String) -> int:
	if not cid.begins_with("dg:"):
		return 0
	var parts: = cid.split(":")
	return int(parts[parts.size() - 1])


static func dg_id(cid: String) -> String:
	var parts: = cid.split(":")
	return parts[1] if parts.size() >= 3 else ""


func setup_floor(cid: String, objs: Node2D, origin: Vector2) -> void :
	var fl: = dg_floor(cid)
	var did: = dg_id(cid)
	var rec: Dictionary = Game.state.get("dungeons", {})
	Game.state["dungeons"] = rec
	if fl > int(rec.get(did, 0)):
		rec[did] = fl
	var floor_cells: Array = world.cave_data["floor"]
	var far: Vector2i = floor_cells[0]
	var sp: Vector2 = world.cave_data["spawn"]
	for c in floor_cells:
		if Vector2(c.x * TS, c.y * TS).distance_to(sp) > Vector2(far.x * TS, far.y * TS).distance_to(sp):
			far = c
	var far_px: = origin + Vector2(far.x * TS + 16, far.y * TS + 28)
	world.cave_data["stairs_px"] = far_px
	var mult: = 1.0 + fl * 0.32
	var pools: = [["bat", "slime", "skeleton", "zombie"], ["skeleton", "zombie", "goblin", "eyeball", "ghost"], ["skeleton", "bandit", "goblin", "ghost", "eyeball"], ["skeleton", "orc", "ghost", "bandit", "eyeball"]]
	var pool: Array = pools[min(int((fl - 1) / 4), pools.size() - 1)]
	var cnt: int = min(20 + fl * 3, 48)
	for i in cnt:
		var cell: Vector2i = floor_cells[(i * 11 + 5) % floor_cells.size()]
		var wp: Vector2 = origin + Vector2(cell.x * TS + 16, cell.y * TS + 16)
		if wp.distance_to(origin + sp) < 300:
			continue
		world.spawn_mob(world.variant_for(pool[i % pool.size()], "cave", true, wp), wp, "dungeon", mult)

	for i in 2 + int(fl / 5):
		var cell2: Vector2i = floor_cells[(i * 37 + 19) % floor_cells.size()]
		var o: = {"k": "loot", "s": "chest", "x": origin.x + cell2.x * TS + 16, "y": origin.y + cell2.y * TS + 28, "i": 500 + i, "dg": fl}
		world._make_obj(objs, o, Vector2i(-9999, -9999))
	if fl % 5 == 0:
		var boss_kind: String = ["orc", "pumpking", "orc_berserk", "pumpking_frost"][int(fl / 5) % 4]
		var b = world.spawn_mob(boss_kind, far_px + Vector2(0, -30), "dgboss", mult * 1.6)
		b.max_hp *= 1.5
		b.hp = b.max_hp
		b.always_aggro = true
		b.show_bar = true
		hud().banner("Подземелье — этаж %d" % fl, "Этаж стража! Победите босса, чтобы спуститься")
	else:
		_place_stairs(objs, far_px)
		hud().banner("Подземелье — этаж %d" % fl, "Найдите лестницу вниз")


func _place_stairs(objs: Node2D, px: Vector2) -> void :
	var o: = {"k": "stairs", "s": "stairs", "x": px.x, "y": px.y, "i": 990}
	var n = world._sprite_node("stairs", px, objs, 4.0)
	n.set_meta("o", o)
	n.set_meta("c", Vector2i(-9999, -9999))
	n.add_to_group("obj")
	var l: = PointLight2D.new()
	l.texture = Game.light_texture(128)
	l.color = Color(0.7, 0.45, 1.0)
	l.energy = 0.9
	l.position = Vector2(0, -12)
	n.add_child(l)


func on_boss_killed(m) -> void :
	var fl: = dg_floor(str(Game.state.get("cave", "")))
	if fl <= 0:
		return
	var objs: Node2D = world.cave_node.get_meta("objs")
	_place_stairs(objs, world.cave_data.get("stairs_px", m.position))
	var pos: Vector2 = m.position
	_gold(50 * fl)
	var first: bool = not Game.flag("dgboss_%d" % fl)
	Game.set_flag("dgboss_%d" % fl)
	match fl:
		5:
			if first:
				world.drop_item("scroll_ghost_horse", 1, pos)
		10:
			world.drop_item("amulet_ward", 1, pos)
		15:
			if first:
				world.drop_item("horn_fire_horse", 1, pos)
	_loot(pos, [["diamond", 1, 0.3], ["ruby", 2, 0.5], ["gold_bar", 3, 0.8], ["potion_big", 2, 0.6], ["potion_shield", 1, 0.5], ["sword_crystal", 1, 0.08 + fl * 0.005], ["staff_fire", 1, 0.06 + fl * 0.004]], 3, 5)
	gen_loot(3, pos, 2, 4)
	hud().banner("Страж этажа повержен!", "Лестница вниз открыта")
	Game.sfx("levelup.ogg")


func chest_loot(fl: int, pos: Vector2) -> void :
	var t1: = [["potion_hp", 2, 0.7], ["arrow", 12, 0.6], ["iron_bar", 2, 0.6], ["gold_bar", 1, 0.4], ["crystal", 2, 0.5], ["bread", 2, 0.4], ["rune_return", 1, 0.25]]
	var t2: = [["silver_bar", 2, 0.6], ["ruby", 1, 0.35], ["sapphire", 1, 0.35], ["potion_big", 1, 0.5], ["scroll_home", 1, 0.3], ["potion_shield", 1, 0.35], ["arrow_fire", 10, 0.4]]
	var t3: = [["diamond", 1, 0.3], ["emerald", 1, 0.35], ["gold_bar", 3, 0.6], ["elixir", 1, 0.3], ["scroll_skill", 1, 0.15], ["sword_silver", 1, 0.08], ["bow_gold", 1, 0.06], ["scroll_ghost_horse", 1, 0.04]]
	var table: Array = t1.duplicate()
	if fl >= 5:
		table += t2
	if fl >= 10:
		table += t3
	_loot(pos, table, 2 + int(fl / 4), 4 + int(fl / 3))
	gen_loot(1 + int(fl / 5), pos, 1, 2 + int(fl / 6))
	_gold(10 + fl * 8)


func next_floor() -> void :
	var cid: String = str(Game.state.get("cave", ""))
	var fl: = dg_floor(cid)
	if fl <= 0:
		return
	var did: = dg_id(cid)
	var ret: Array = Game.state["cave_return"].duplicate()
	world.exit_cave(true)
	Game.state["cave_return"] = ret
	world.enter_cave("dg:%s:%d" % [did, fl + 1], true)



const SPELL_FX: = {
	"fire": ["res://assets/fx/explosion.png", 256, 128, 12, Color(1, 0.7, 0.4)], "ice": ["res://assets/fx/ice_nova.png", 64, 64, 8, Color(0.7, 0.9, 1)], 
	"thunder": ["res://assets/fx/lightning.png", 64, 64, 10, Color(1, 1, 0.7)], "holy": ["res://assets/fx/heal.png", 64, 64, 6, Color(1, 0.95, 0.6)], 
	"shadow": ["res://assets/fx/smoke.png", 50, 47, 19, Color(0.6, 0.2, 0.9)], "wind": ["res://assets/fx/smoke.png", 50, 47, 19, Color(0.8, 1, 0.9)], 
	"earth": ["res://assets/fx/smoke.png", 50, 47, 19, Color(0.7, 0.5, 0.3)], "water": ["res://assets/fx/freeze.png", 64, 64, 4, Color(0.5, 0.7, 1)], 
	"poison": ["res://assets/fx/smoke.png", 50, 47, 19, Color(0.5, 1, 0.3)], "magic": ["res://assets/fx/darkbolt.png", 64, 64, 8, Color(0.8, 0.6, 1)], 
	"light": ["res://assets/fx/heal.png", 64, 64, 6, Color(1, 1, 1)], "buff": ["res://assets/fx/heal.png", 64, 64, 6, Color(1, 0.8, 0.4)], 
	"blade": ["res://assets/fx/smoke.png", 50, 47, 19, Color(0.9, 0.9, 1)], "arrow": ["res://assets/fx/smoke.png", 50, 47, 19, Color(1, 0.9, 0.7)], 
}


func _fx_at(elem: String, pos: Vector2, scl: float = 1.0) -> void :
	var f: Array = SPELL_FX.get(elem, SPELL_FX["magic"])
	var sz: = Vector2(scl, scl) * (0.35 if int(f[1]) == 256 else 1.2)
	world.fx(pos, f[0], int(f[1]), int(f[2]), int(f[3]), 20.0, sz, f[4])


func _visible_foes(r: float) -> Array:
	var p = world.player
	var out: Array = []
	for m in world.mobs():
		if m.dead or not m.hostile or m.tamed:
			continue
		if m.position.distance_to(p.position) <= r and p.clear_line(p.position + Vector2(0, -6), m.position + Vector2(0, -6)):
			out.append(m)
	out.sort_custom( func(a, b): return a.position.distance_to(p.position) < b.position.distance_to(p.position))
	return out


func cast_spell(id: String, it: Dictionary) -> void :
	var p = world.player
	var P: Dictionary = Game.P()
	var elem: String = it.get("spell", "magic")
	var pw: = float(it.get("pw", 20)) * (1.0 + int(P["level"]) * 0.04) * Game.perk("spell") * (Game.perk("night") if Game.is_night() else 1.0)
	Game.remove_slot(int(P["sel"]), 1)
	p.body.play("spellcast")
	Game.sfx({"fire": "fire.ogg", "ice": "ice.ogg", "thunder": "bolt.ogg", "holy": "heal.ogg", "water": "drink.ogg"}.get(elem, "bolt.ogg"), -4)
	var foes: = _visible_foes(230.0)
	match elem:
		"buff":
			if not P.has("buffs"):
				P["buffs"] = {}
			P["buffs"][it.get("buff", "str")] = Game.minutes() + float(it.get("dur", 120))
			_fx_at("buff", p.position + Vector2(0, -24))
			hud().toast("Усиление: " + str(it["n"]).replace("Свиток: ", ""), Color(1, 0.9, 0.5))
			return
		"holy", "light":
			P["hp"] = min(float(P["max_hp"]), float(P["hp"]) + pw * (1.2 if elem == "holy" else 0.5))
			_fx_at(elem, p.position + Vector2(0, -24), 1.4)
			for m in foes:
				if m.kind in ["zombie", "skeleton", "ghost", "pumpking"] or str(m.data.get("variant_of", "")) in ["zombie", "skeleton", "ghost"] or elem == "light":
					m.take_damage(pw * (1.5 if elem == "holy" else 0.8), p.position)
					_fx_at(elem, m.position + Vector2(0, -16))
		"water":
			P["hp"] = min(float(P["max_hp"]), float(P["hp"]) + pw * 0.6)
			P["drink"] = 100.0
			_fx_at("water", p.position + Vector2(0, -20), 1.5)
			for n in get_tree().get_nodes_in_group("placed"):
				if n.get_meta("p")["o"] == "plot" and n.position.distance_to(p.position) < 220.0:
					n.get_meta("p")["d"]["wet"] = Game.minutes()
					world._refresh_crop(n)
			for m in foes:
				m.take_damage(pw * 0.5, p.position)
		"thunder":
			for m in foes.slice(0, 3 + int(pw / 60.0)):
				m.take_damage(pw * 1.2, p.position)
				_fx_at("thunder", m.position + Vector2(0, -20))
			world.shake(5)
		"shadow":
			var drained: = 0.0
			for m in foes.slice(0, 4):
				m.take_damage(pw, p.position)
				drained += pw * 0.35
				_fx_at("shadow", m.position + Vector2(0, -16))
			P["hp"] = min(float(P["max_hp"]), float(P["hp"]) + drained)
		"wind":
			_fx_at("wind", p.position + Vector2(0, -20), 2.0)
			for m in foes:
				m.take_damage(pw * 0.6, p.position)
				m.knock = (m.position - p.position).normalized() * 520.0
		"ice":
			_fx_at("ice", p.position + Vector2(0, -16), 2.2)
			for m in foes:
				m.take_damage(pw * 0.9, p.position)
				m.apply_slow(4.0)
		"poison":
			_fx_at("poison", p.position + Vector2(0, -16), 2.2)
			for m in foes:
				for k in 5:
					get_tree().create_timer(0.6 * k + 0.1).timeout.connect( func():
						if is_instance_valid(m) and not m.dead:
							m.take_damage(pw * 0.3, m.position))
		"arrow":
			var look: Vector2 = p.facing
			for m in foes:
				if (m.position - p.position).normalized().dot(look) > 0.2:
					m.take_damage(pw, p.position)
					_fx_at("arrow", m.position + Vector2(0, -14), 0.6)
		_:
			_fx_at(elem, p.position + Vector2(0, -16), 2.0)
			for m in foes.filter( func(mm): return mm.position.distance_to(p.position) < (120.0 if elem == "blade" else 230.0)):
				m.take_damage(pw, p.position)
				_fx_at(elem, m.position + Vector2(0, -14), 0.7)
	if foes.is_empty() and not elem in ["holy", "water", "light"]:
		hud().toast("Заклинание прочитано, но врагов рядом нет", Color(0.8, 0.8, 0.9))


func read_book(id: String, it: Dictionary) -> void :
	var read: Dictionary = Game.state.get("books_read", {})
	Game.state["books_read"] = read
	await hud().dlg.say("", "«%s»\n\n%s" % [it["n"], it.get("text", "")])
	hud().dlg.end()
	if not read.has(id):
		read[id] = true
		world.add_xp(int(it.get("xp", 30)))
		hud().toast("Вы узнали что-то новое (+опыт)", Color(0.8, 0.9, 1))
