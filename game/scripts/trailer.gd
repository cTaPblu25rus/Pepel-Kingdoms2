extends Node


const LpcS: = preload("res://scripts/lpc.gd")

var main
var scene: = ""
var w
var t: = 0.0
var dur: = 6.0
var started: = false
var tick: Callable = Callable()
var keep_banners: = false
var clean_hud: = false


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_go.call_deferred()


func wait(x: float) -> void :
	await get_tree().create_timer(x, true, false, true).timeout


func _process(delta: float) -> void :
	if not started:
		return
	t += delta
	if not keep_banners:
		for b in get_tree().get_nodes_in_group("banner"):
			b.queue_free()
	if w != null and is_instance_valid(w) and w.player != null:
		w.player.invuln = 1.0
		Game.P()["hp"] = max(float(Game.P()["hp"]), 120.0)
	if clean_hud and w != null and is_instance_valid(w) and w.get("hud") != null:
		w.hud.visible = false
	if tick.is_valid():
		tick.call(delta)
	if t >= dur:
		get_tree().quit(0)


func start_world(prof: String, gender: String, seed_v: int, skip: bool = true) -> void :
	var m = main.current
	m.cc["prof"] = prof
	m.cc["gender"] = gender
	m.cc["hair"] = 0 if gender == "f" else 1
	m.cc["hair_col"] = 2 if gender == "f" else 1
	m.cc["cloth"] = 4 if prof == "mage" else 1
	var data: Dictionary = m.cc.duplicate()
	data["name"] = "Мира" if gender == "f" else "Ярослав"
	data["look"] = m._look()
	data["seed"] = seed_v
	if skip:
		Game.new_state(data)
		Game.set_flag("intro")
		main._start_world()
	else:
		main.start_new(data)
	await wait(0.2)
	w = main.current
	Game.set_flag("tut", 99)
	Game.P()["max_hp"] = 180.0
	Game.P()["hp"] = 180.0
	Game.P()["level"] = 7
	Game.P()["gold"] = 1240
	w.hud.no_banners = true


func give_sel(id: String, n: int = 1) -> void :
	Game.add_item(id, n)
	var a: Array = Game.inv()
	for i in a.size():
		if a[i].get("id", "") == id:
			var tmp = a[0]
			a[0] = a[i]
			a[i] = tmp
			Game.P()["sel"] = 0
			return


func capital() -> Dictionary:
	return w.gen.town(1, 1)


func tp(p: Vector2) -> void :
	w.player.position = p
	w.camera.reset_smoothing()
	w._update_chunks(true)
	w._update_towns()


func clear_around(r: float) -> void :
	for n in get_tree().get_nodes_in_group("obj"):
		if n.position.distance_to(w.player.position) < r:
			n.queue_free()


func set_hour(h: float) -> void :
	Game.state["time"] = floorf(Game.minutes() / 1440.0) * 1440.0 + h * 60.0


func _go() -> void :
	if scene.ends_with("_c"):
		clean_hud = true
		scene = scene.trim_suffix("_c")
	await wait(0.3)
	match scene:
		"menu":
			dur = 7.0
		"create":
			dur = 7.5
			main.current._open_create()
			var profs: = ["warrior", "hunter", "mage", "farmer", "smith", "merchant"]
			var i: = [0]
			var acc: = [0.0]
			tick = func(d):
				acc[0] += d
				if acc[0] > 1.1:
					acc[0] = 0.0
					i[0] += 1
					main.current.cc["prof"] = profs[i[0] %profs.size()]
					main.current.cc["gender"] = "f" if i[0] %2 == 0 else "m"
					main.current.cc["hair_col"] = i[0] %8
					main.current._refresh_preview()
		"prologue":
			dur = 62.0
			await start_world("mage", "f", 777, false)
		"explore":
			dur = 8.0
			await start_world("mage", "f", 777)
			set_hour(17.2)
			var c: = capital()
			tp(w.town_center_px(c) + Vector2(-300, 32 * 22))
			tick = func(d):
				var dirv: = Vector2(1, 0.25) if t < 4 else Vector2(0.6, 0.8)
				w.player.move_input = dirv.normalized()
		"beach":
			dur = 6.0
			await start_world("hunter", "m", 777)
			set_hour(9.5)
			var found = _find_biome("beach")
			if found != null:
				tp(found)
			tick = func(d): w.player.move_input = Vector2(-1, 0.3).normalized()
		"magic":
			dur = 7.0
			await start_world("mage", "f", 777)
			set_hour(21.3)
			var c2: = capital()
			tp(w.town_center_px(c2) + Vector2(400, 32 * 30))
			clear_around(330.0)
			w.place(w.tile_of(w.player.position) + Vector2i(-3, -2), "torch", {})
			w.place(w.tile_of(w.player.position) + Vector2i(3, -2), "torch", {})
			give_sel("staff_gold")
			_ring(["zombie", "skeleton", "zombie", "ghost", "zombie", "skeleton", "zombie"], 170.0)
			var acc2: = [0.0]
			tick = func(d):
				Game.P()["mp"] = 999.0
				acc2[0] += d
				w.player.action_cd = 0 if acc2[0] > 0.45 else w.player.action_cd
				if acc2[0] > 0.45:
					acc2[0] = 0.0
					w.player.action()
				if w.count_tag("rec") < 3 and t < 5.0:
					_ring(["zombie", "skeleton"], 200.0)
		"bow":
			dur = 6.0
			await start_world("hunter", "m", 777)
			set_hour(13.0)
			var c3: = capital()
			tp(w.town_center_px(c3) + Vector2(-500, 32 * 32))
			clear_around(300.0)
			give_sel("bow")
			Game.add_item("arrow", 99)
			_ring(["slime", "bandit", "goblin", "snake", "slime", "bandit"], 210.0)
			var acc3: = [0.0]
			tick = func(d):
				acc3[0] += d
				if acc3[0] > 0.6:
					acc3[0] = 0.0
					w.player.action_cd = 0
					w.player.action()
				w.player.move_input = Vector2(sin(t * 1.3), cos(t * 0.9)) * 0.5
		"melee":
			dur = 6.5
			await start_world("warrior", "m", 777)
			set_hour(19.6)
			Game.P()["equip"]["armor"] = "armor_iron"
			Game.P()["equip"]["head"] = "helm"
			w.player.refresh_look()
			var c4: = capital()
			tp(w.town_center_px(c4) + Vector2(600, 32 * 30))
			clear_around(300.0)
			give_sel("sword_gold")
			_ring(["skeleton", "bandit", "skeleton", "goblin"], 90.0)
			var boss = w.spawn_mob("orc", w.player.position + Vector2(140, -40), "rec", 1.0)
			boss.always_aggro = true
			tick = func(d):
				w.player.action()
				var tgt = w.player.find_target(200.0)
				if tgt != null and tgt.position.distance_to(w.player.position) > 40:
					w.player.move_input = (tgt.position - w.player.position).normalized()
				else:
					w.player.move_input = Vector2.ZERO
		"build":
			dur = 7.0
			await start_world("smith", "m", 777)
			set_hour(19.3)
			var c5: = capital()
			tp(w.town_center_px(c5) + Vector2(0, 32 * 27))
			clear_around(360.0)
			var base: Vector2i = w.tile_of(w.player.position) + Vector2i(-3, -4)
			var plan: Array = []
			for y in 5:
				for x in 7:
					plan.append([x, y, "floor_wood"])
			for x in 7:
				plan.append([x, -1, "wall_wood"])
			for y in range(-1, 5):
				plan.append([-1, y, "wall_stone"])
				plan.append([7, y, "wall_stone"])
			plan += [[1, 0, "bed"], [3, 0, "bookshelf"], [5, 0, "chest"], [0, 3, "workbench"], [6, 3, "stove"], [3, 2, "table"], [-2, 5, "torch"], [8, 5, "torch"], [2, 5, "door"], [5, 6, "campfire"], [4, 0, "clock"], [6, 0, "rack"]]
			var idx: = [0]
			var acc5: = [0.0]
			w.player.position = Vector2((base.x + 3) * 32 + 16, (base.y + 8) * 32)
			tick = func(d):
				acc5[0] += d
				while acc5[0] > 0.07 and idx[0] < plan.size():
					acc5[0] -= 0.07
					var pl: Array = plan[idx[0]]
					w.place(base + Vector2i(pl[0], pl[1]), pl[2], {})
					idx[0] += 1
				w.player.move_input = Vector2(0, -0.4) if t < 1.0 else Vector2.ZERO
		"farm":
			dur = 7.0
			await start_world("farmer", "f", 777)
			set_hour(8.0)
			var c6: = capital()
			tp(w.town_center_px(c6) + Vector2(-200, 32 * 26))
			clear_around(300.0)
			var base2: Vector2i = w.tile_of(w.player.position) + Vector2i(-4, -5)
			var crops: = ["carrot", "cabbage", "corn", "pumpkin", "watermelon", "pepper", "potato", "beet"]
			for y in 4:
				for x in 8:
					var tt: Vector2i = base2 + Vector2i(x, y)
					w.place(tt, "plot", {"crop": crops[(x + y) % 8], "prog": float(x * 30 + y * 20), "last": Game.minutes(), "wet": Game.minutes()})
			w.time_mul = 25.0
			tick = func(d):
				w.player.move_input = Vector2(1, 0) if fmod(t, 3.0) < 1.5 else Vector2(-1, 0)
				if Engine.get_process_frames() % 10 == 0:
					w._update_crops()
		"town":
			dur = 9.0
			await start_world("merchant", "f", 777)
			set_hour(11.0)
			var c7: = capital()
			tp(w.town_center_px(c7) + Vector2(0, 200))
			var stage: = [0]
			tick = func(d):
				if t < 3.5:
					w.player.move_input = Vector2(0, -0.6)
				else:
					w.player.move_input = Vector2.ZERO
				if t > 3.5 and stage[0] == 0:
					stage[0] = 1
					var npc = _nearest_npc()
					if npc != null:
						npc.rel()["aff"] = 70
						w.hud.open_npc(npc)
				if t > 6.3 and stage[0] == 1:
					stage[0] = 2
					var npc2 = _nearest_npc()
					if npc2 != null and npc2.shop_list().size() > 0:
						w.hud.open_trade(npc2)
					else:
						w.hud.open_inventory("craft")
		"v3build":
			dur = 13.0
			await start_world("smith", "m", 777)
			set_hour(17.5)
			var cb: = capital()
			tp(w.town_center_px(cb) + Vector2(0, w.town_half(cb) + 32 * 9))
			clear_around(420.0)
			for id in ["wall_brick", "wall_brick_window", "floor_carpet", "door_dark", "chair_fancy", "table_round", "bed_double", "fireplace", "plant_pot", "lamp_table", "bookshelf2", "curtains"]:
				Game.add_item(id, 60)
			w.hud.build.toggle(true)
			for tt in get_tree().get_nodes_in_group("toast"):
				tt.queue_free()
			var bb: Vector2i = w.tile_of(w.player.position) + Vector2i(-3, -5)
			var plan: Array = []
			for x in 7:
				plan.append(["wall_brick", Vector2i(x, 0), 0])
			for y in range(1, 6):
				plan.append(["wall_brick", Vector2i(0, y), 0])
				plan.append(["wall_brick", Vector2i(6, y), 0])
			plan.append(["hammer", Vector2i(3, 0), 0])
			plan.append(["wall_brick_window", Vector2i(3, 0), 0])
			for y in range(1, 6):
				for x in range(1, 6):
					plan.append(["floor_carpet", Vector2i(x, y), 0])
			plan += [["fireplace", Vector2i(2, 1), 0], ["bookshelf2", Vector2i(5, 1), 0], ["table_round", Vector2i(3, 3), 0], 
				["chair_fancy", Vector2i(2, 3), 1], ["chair_fancy", Vector2i(4, 3), 3], ["chair_fancy", Vector2i(3, 2), 0], ["bed_double", Vector2i(4, 5), 0], 
				["plant_pot", Vector2i(1, 5), 0], ["door_dark", Vector2i(3, 6), 0], ["move", Vector2i(1, 5), 0], ["drop", Vector2i(1, 4), 0]]
			var pi: = [0]
			var acc: = [0.0]
			w.player.position = Vector2((bb.x + 5) * 32 + 16, (bb.y + 3) * 32 + 24)
			w.camera.reset_smoothing()
			tick = func(d):
				acc[0] += d
				var step: = 0.2 if pi[0] < 19 else 0.07
				if pi[0] >= 44:
					step = 0.42
				while acc[0] > step and pi[0] < plan.size():
					acc[0] -= step
					var pl: Array = plan[pi[0]]
					var b = w.hud.build
					b.hover = bb + pl[1]
					b.has_hover = true
					match pl[0]:
						"hammer":
							b.set_tool("hammer")
							b.apply_at(bb + pl[1])
						"move":
							b.set_tool("move")
							b.apply_at(bb + pl[1])
						"drop":
							b.apply_at(bb + pl[1])
							b.set_tool("place")
						_:
							b.set_tool("place")
							b.item = pl[0]
							b.rot = pl[2]
							b.apply_at(bb + pl[1])
					pi[0] += 1
				for tt in get_tree().get_nodes_in_group("toast"):
					tt.queue_free()
		"v3items":
			dur = 9.0
			await start_world("smith", "m", 777)
			set_hour(11.0)
			for id in Db.ITEMS.keys():
				if Db.ITEMS[id].get("t", "") == "place" and id != "plot":
					Game.add_item(id, 5)
			w.hud.build.toggle(true)
			var cats: = ["wall", "floor", "door", "furn", "light", "deco", "station"]
			var ci: = [-1]
			tick = func(d):
				var want: = int(t / 1.25)
				if want != ci[0] and want < cats.size():
					ci[0] = want
					w.hud.build.open_palette(cats[want])
		"v3skills":
			dur = 10.0
			await start_world("warrior", "m", 777)
			set_hour(11.0)
			Game.P()["sp"] = 4
			Game.add_item("iron_bar", 30)
			Game.add_item("gold_bar", 6)
			Game.add_item("sword_steel", 1)
			Game.add_item("pickaxe_gold", 1)
			Game.add_item("armor_gold", 1)
			var st: = [0]
			w.hud.open_inventory("skills")
			tick = func(d):
				if t > 1.2 and st[0] == 0:
					st[0] = 1
					Game.P()["sp"] = 3
					Game.P()["skills"] = {"str": 1}
					w.hud.open_inventory("skills")
				if t > 2.2 and st[0] == 1:
					st[0] = 2
					Game.P()["sp"] = 2
					Game.P()["skills"] = {"str": 2}
					w.hud.open_inventory("skills")
				if t > 3.2 and st[0] == 2:
					st[0] = 3
					Game.P()["sp"] = 1
					Game.P()["skills"] = {"str": 2, "magic": 1}
					w.hud.open_inventory("skills")
				if t > 4.8 and st[0] == 3:
					st[0] = 4
					w.hud.open_anvil()
				if t > 6.3 and st[0] == 4:
					st[0] = 5
					Game.P()["upg"] = {"sword_steel": 1}
					w.hud.open_anvil()
					w.hud.toast("Стальной меч теперь +1!", Color(1, 0.9, 0.5))
				if t > 7.8 and st[0] == 5:
					st[0] = 6
					Game.P()["upg"] = {"sword_steel": 2}
					w.hud.open_anvil()
					w.hud.toast("Стальной меч теперь +2!", Color(1, 0.9, 0.5))
		"v3walls":
			dur = 11.0
			await start_world("hunter", "m", 777)
			set_hour(18.6)
			var cw: = capital()
			var cen: Vector2 = w.town_center_px(cw)
			var half: float = w.town_half(cw)
			tp(cen + Vector2(0, half + 150))
			clear_around(330.0)
			w.camera.offset = Vector2(0, -60)
			for i in 4:
				var m = w.spawn_mob(["zombie", "skeleton", "zombie", "zombie"][i], cen + Vector2(-140 + i * 90, half + 260), "rec", 1.0)
				m.always_aggro = true
			tick = func(d):
				w.player.move_input = Vector2(0, -0.7) if t < 7.5 else Vector2.ZERO
		"v3towers":
			dur = 8.0
			await start_world("hunter", "m", 777)
			set_hour(18.8)
			var ct: = capital()
			var cen2: Vector2 = w.town_center_px(ct)
			var half2: float = w.town_half(ct)
			tp(cen2 + Vector2( - half2 + 70, half2 - 150))
			await wait(0.3)
			for i in 5:
				var m2 = w.spawn_mob(["zombie", "skeleton", "zombie", "ghost", "zombie"][i], cen2 + Vector2( - half2 - 120 - i * 30, half2 - 260 + i * 60), "rec", 1.0)
				m2.always_aggro = true
		"v3market":
			dur = 11.0
			await start_world("merchant", "f", 777)
			set_hour(10.5)
			var cm: = capital()
			var cen3: Vector2 = w.town_center_px(cm)
			tp(cen3 + Vector2(-560, 640))
			var st3: = [0]
			tick = func(d):
				if t < 5.5:
					w.player.move_input = Vector2(1, 0)
				else:
					w.player.move_input = Vector2.ZERO
				if t > 5.6 and st3[0] == 0:
					st3[0] = 1
					var stall = null
					var bd: = 1000000000.0
					for sn in get_tree().get_nodes_in_group("stall"):
						var dd: float = sn.get_meta("front").distance_to(w.player.position)
						if dd < bd:
							bd = dd
							stall = sn
					if stall != null:
						w.player.position = stall.get_meta("front") + Vector2(0, 8)
						w.player.facing = Vector2.UP
						w.hud.talks.vendor(stall.get_meta("vendor"))
						auto_dlg([0], 1.4, 3)
		"v3house":
			dur = 14.0
			await start_world("mage", "f", 777)
			set_hour(16.0)
			var ch: = capital()
			await wait(0.3)
			var door = null
			for dn in get_tree().get_nodes_in_group("town_door"):
				if dn.get_meta("house")["kind"] == "home" and dn.get_meta("house")["residents"].size() > 0:
					door = dn
					break
			for rid in door.get_meta("house")["residents"]:
				Game.state["npcs"][rid] = {"aff": 35, "status": "", "met": true}
			tp(door.position + Vector2(0, 110))
			var st4: = [0]
			tick = func(d):
				if t < 1.6:
					w.player.move_input = Vector2(0, -1)
				else:
					w.player.move_input = Vector2.ZERO
				if t > 1.8 and st4[0] == 0:
					st4[0] = 1
					w.player.position = door.position + Vector2(0, 22)
					w.player.facing = Vector2.UP
					w.hud.talks.door(door.get_meta("house"))
					auto_dlg([0], 1.6, 5)
				if w.mode == "house" and st4[0] == 1:
					st4[0] = 2
				if st4[0] == 2:
					w.player.move_input = Vector2(-0.6, -1) if t < 11.0 else Vector2(1, 0.2)
		"v3guild":
			dur = 15.0
			await start_world("warrior", "m", 777)
			set_hour(12.0)
			var cg: = capital()
			await wait(0.3)
			var gdoor = null
			for dn in get_tree().get_nodes_in_group("town_door"):
				if dn.get_meta("house")["kind"] == "guild":
					gdoor = dn
			tp(gdoor.position + Vector2(0, 40))
			await wait(0.2)
			w.enter_house(gdoor.get_meta("house"))
			for bn in get_tree().get_nodes_in_group("banner"):
				bn.queue_free()
			var st5: = [0]
			tick = func(d):
				if t < 2.5:
					w.player.move_input = Vector2(0.15, -1)
				else:
					w.player.move_input = Vector2.ZERO
				if t > 2.6 and st5[0] == 0:
					st5[0] = 1
					var gm = npc_where( func(n): return n.job == "guildmaster" and n.has_meta("inside"))
					if gm != null:
						w.player.position = gm.position + Vector2(0, 50)
						w.player.facing = Vector2.UP
						w.hud.talks.talk(gm)
						auto_dlg([4, 0, 99], 1.5, 6)
				if t > 11.0 and st5[0] == 1:
					st5[0] = 2
					w.hud.dlg.end()
					w.hud.talks.guild()["member"] = true
					w.hud.talks.guild_board(w.house_data)
		"v3dialog":
			dur = 13.0
			await start_world("mage", "m", 777)
			set_hour(11.5)
			var cd: = capital()
			tp(w.town_center_px(cd) + Vector2(-60, 140))
			await wait(0.4)
			var girl = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.job in ["queen", "guard"] and not n.has_meta("fixed"))
			if girl != null:
				girl.rel()["aff"] = 30
				girl.rel()["met"] = true
				girl.rel()["status"] = ""
				girl.set_physics_process(false)
				w.player.position = girl.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				w.hud.talks.talk(girl)
				auto_dlg([1, 0, 99], 1.8, 7)
		"v3flirt":
			dur = 16.0
			await start_world("warrior", "m", 777)
			set_hour(17.0)
			var cf: = capital()
			tp(w.town_center_px(cf) + Vector2(80, 140))
			await wait(0.4)
			var girl2 = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.job in ["queen", "guard"] and not n.has_meta("fixed"))
			if girl2 != null:
				girl2.rel()["aff"] = 58
				girl2.rel()["met"] = true
				girl2.rel()["status"] = "dating"
				girl2.set_physics_process(false)
				w.player.position = girl2.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				var st6: = [0]
				w.hud.talks.flirt_menu(girl2)
				auto_dlg([0, 0, 4], 1.6, 6)
				tick = func(d):
					if t > 9.0 and st6[0] == 0:
						st6[0] = 1
						w.hud.dlg.end()
						Game.add_item(girl2.likes[0], 1)
						w.hud.talks.gift_scene(girl2, girl2.likes[0])
						auto_dlg([0], 1.5, 6)
		"v3family":
			dur = 13.0
			await start_world("farmer", "m", 777)
			set_hour(9.0)
			var cfa: = capital()
			tp(w.town_center_px(cfa) + Vector2(0, w.town_half(cfa) + 32 * 10))
			clear_around(400.0)
			var ht: Vector2i = w.tile_of(w.player.position) + Vector2i(2, -1)
			w.place(ht, "bed", {})
			Game.state["home"] = [ht.x, ht.y]
			var lk: Dictionary = LpcS.random_look(RandomNumberGenerator.new(), "f", "villager", false)
			Game.state["spouse"] = {"id": "rec_sp", "name": "Алёна", "gender": "f", "look": lk, "job": "villager", "pers": "добрый", "likes": ["pie"], "aff": 85, "status": "spouse", "wed_day": 0, "baby_due": -1.0, "last_talk": 0}
			Game.state["children"] = [{"name": "Ваня", "gender": "m", "born": Game.day() - 12, "lvl": 3}, {"name": "Маша", "gender": "f", "born": Game.day() - 4}]
			w.spawn_family()
			await wait(0.4)
			var spn = npc_where( func(n): return n.role == "spouse")
			if spn != null:
				spn.set_physics_process(false)
				w.player.position = spn.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				w.hud.talks.talk(spn)
				auto_dlg([4, 1, 5, 0, 8], 1.5, 8)
		"v3fact":
			dur = 10.0
			await start_world("warrior", "m", 777)
			set_hour(15.0)
			var c_v3fact: = capital()
			tp(w.town_center_px(c_v3fact) + Vector2(-60, 140))
			await wait(0.4)
			var g_v3fact = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.job in ["queen", "guard"] and not n.has_meta("fixed"))
			if g_v3fact != null:
				g_v3fact.rel()["aff"] = 45
				g_v3fact.rel()["met"] = true
				g_v3fact.set_physics_process(false)
				w.player.position = g_v3fact.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				w.hud.dlg.begin()
				w.hud.talks.tell_fact(g_v3fact)
				auto_dlg([0, 0], 1.8, 6)
		"v3quiz":
			dur = 10.0
			await start_world("warrior", "m", 777)
			set_hour(15.0)
			var c_v3quiz: = capital()
			tp(w.town_center_px(c_v3quiz) + Vector2(-60, 140))
			await wait(0.4)
			var g_v3quiz = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.job in ["queen", "guard"] and not n.has_meta("fixed"))
			if g_v3quiz != null:
				g_v3quiz.rel()["aff"] = 45
				g_v3quiz.rel()["met"] = true
				g_v3quiz.set_physics_process(false)
				w.player.position = g_v3quiz.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				w.hud.dlg.begin()
				w.hud.talks.mem(g_v3quiz)["facts"] = ["color", "hobby"]
				w.hud.talks.fact_quiz(g_v3quiz, ["color"])
				auto_dlg([0, 0], 2.2, 6)
		"v3compl":
			dur = 8.0
			await start_world("warrior", "m", 777)
			set_hour(15.0)
			var c_v3compl: = capital()
			tp(w.town_center_px(c_v3compl) + Vector2(-60, 140))
			await wait(0.4)
			var g_v3compl = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.job in ["queen", "guard"] and not n.has_meta("fixed"))
			if g_v3compl != null:
				g_v3compl.rel()["aff"] = 45
				g_v3compl.rel()["met"] = true
				g_v3compl.set_physics_process(false)
				w.player.position = g_v3compl.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				w.hud.dlg.begin()
				w.hud.talks._compliment_reaction(g_v3compl, w.hud.talks.fav_compliment(g_v3compl))
				auto_dlg([0], 1.8, 5)
		"v3jeal":
			dur = 6.0
			await start_world("warrior", "m", 777)
			set_hour(15.0)
			var c_v3jeal: = capital()
			tp(w.town_center_px(c_v3jeal) + Vector2(-60, 140))
			await wait(0.4)
			var g_v3jeal = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.job in ["queen", "guard"] and not n.has_meta("fixed"))
			if g_v3jeal != null:
				g_v3jeal.rel()["aff"] = 45
				g_v3jeal.rel()["met"] = true
				g_v3jeal.set_physics_process(false)
				w.player.position = g_v3jeal.position + Vector2(0, 46)
				w.player.facing = Vector2.UP
				w.hud.dlg.begin()
				var parts: PackedStringArray = str(g_v3jeal.nid).split("_")
				var rid: = parts[0] + "_" + parts[1] + "_rival"
				Game.state["npcs"][rid] = {"aff": 60, "status": "dating", "met": true}
				w.hud.dlg.say(g_v3jeal, "Ты такой милый, когда улыбаешься!", "happy")
				w.hud.talks._jealousy(g_v3jeal)
		"v33ride":
			dur = 12.0
			await start_world("warrior", "m", 777)
			set_hour(10.0)
			var cr: = capital()
			tp(w.town_center_px(cr) + Vector2(0, w.town_half(cr) + 32 * 12))
			clear_around(500.0)
			give_sel("saddle", 1)
			var hm = w.spawn_mob("horse", w.player.position + Vector2(60, 0), "wild")
			hm.set_meta("color", "brown")
			hm.set_physics_process(false)
			await wait(0.8)
			w.adv.saddle_horse(hm)
			tick = func(d):
				var seq: = [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]
				if t < 1.5:
					w.hud.joy.out = Vector2.ZERO
				elif t < 9.5:
					w.hud.joy.out = seq[int((t - 1.5) / 2.0) % 4]
				else:
					w.hud.joy.out = Vector2.ZERO
		"v33magic":
			dur = 10.0
			await start_world("mage", "f", 777)
			set_hour(20.0)
			var cm: = capital()
			tp(w.town_center_px(cm) + Vector2(0, w.town_half(cm) + 32 * 12))
			clear_around(500.0)
			give_sel("scroll_ghost_horse", 1)
			await wait(0.5)
			w.player.action()
			tick = func(d):
				if t > 4.5 and w.player.riding == "ghost":
					w.player.dismount()
					give_sel("horn_fire_horse", 1)
					w.player.action()
				w.hud.joy.out = Vector2(1, 0.3) if t < 4.5 else Vector2(-1, -0.2)
		"v33search":
			dur = 14.0
			await start_world("hunter", "f", 777)
			set_hour(15.0)
			var cs: = capital()
			tp(w.town_center_px(cs) + Vector2(0, w.town_half(cs) + 32 * 14))
			clear_around(600.0)
			var base: Vector2 = w.player.position
			var spots: = [["wreck", "wreck", Vector2(-140, -40)], ["ruin", "ruin", Vector2(0, -60)], ["tombstone", "grave", Vector2(140, -40)]]
			var nodes: = []
			for k in spots.size():
				var sp: Array = spots[k]
				var pos: Vector2 = base + sp[2]
				var o: = {"k": "search", "s": sp[0], "sk": sp[1], "x": pos.x, "y": pos.y, "i": 7000 + k}
				var cc: = Vector2i(floori(pos.x / 512.0), floori(pos.y / 512.0))
				nodes.append(w._make_obj(w.entities, o, cc))
			var st7: = [0]
			tick = func(d):
				var k2: = int((t - 1.0) / 4.0)
				if t > 1.0 and k2 < 3 and st7[0] <= k2:
					st7[0] = k2 + 1
					var nd = nodes[k2]
					w.player.position = nd.position + Vector2(0, 40)
					w.player.facing = Vector2.UP
					w.player.body.set_dir_vec(Vector2.UP)
					w.camera.reset_smoothing()
					w.player.interact()
		"v33dungeon":
			dur = 16.0
			await start_world("warrior", "m", 777)
			set_hour(12.0)
			Game.P()["max_hp"] = 900.0
			w.enter_cave("dg:test_1_2:4")
			var st8: = [0]
			tick = func(d):
				if t > 5.0 and st8[0] == 0:
					st8[0] = 1
					w.adv.next_floor()
				if t > 9.0 and st8[0] == 1:
					st8[0] = 2
					for m in w.mobs():
						if m.tag == "dgboss":
							w.player.position = m.position + Vector2(0, 90)
							w.camera.reset_smoothing()
				if t > 11.0 and st8[0] == 2:
					st8[0] = 3
					for m in w.mobs():
						if m.tag == "dgboss":
							m.take_damage(99999.0, w.player.position)
		"v33garden":
			dur = 12.0
			await start_world("farmer", "m", 777)
			set_hour(9.0)
			var cg2: = capital()
			tp(w.town_center_px(cg2) + Vector2(0, w.town_half(cg2) + 32 * 12))
			clear_around(500.0)
			var bt: Vector2i = w.tile_of(w.player.position) + Vector2i(-2, -4)
			var crops: = ["carrot", "cabbage", "pumpkin", "tomato", "corn"]
			for y in 3:
				for x in 5:
					w.place(bt + Vector2i(x, y), "plot", {"crop": crops[x], "prog": 60.0 * y, "last": Game.minutes()})
			w.place(bt + Vector2i(6, 1), "sprinkler", {})
			w.place(bt + Vector2i(-2, 1), "scarecrow", {})
			w.player.position = Vector2((bt.x + 2) * 32 + 16, (bt.y + 3) * 32 + 30)
			w.camera.reset_smoothing()
			give_sel("can_gold", 1)
			var st9: = [0]
			tick = func(d):
				w.player.facing = Vector2.UP
				w.player.body.set_dir_vec(Vector2.UP)
				if t > 2.0 and st9[0] == 0:
					st9[0] = 1
					w.player.action()
				if t > 5.0 and st9[0] == 1:
					st9[0] = 2
					give_sel("fertilizer", 3)
					w.player.action_cd = 0.0
					w.player.action()
				if t > 7.0 and st9[0] == 2:
					st9[0] = 3
					w._update_crops()
		"v33caravan":
			dur = 9.0
			await start_world("warrior", "m", 777)
			set_hour(16.0)
			var cv: = capital()
			tp(w.town_center_px(cv) + Vector2(0, w.town_half(cv) + 32 * 16))
			clear_around(600.0)
			var cpos: Vector2 = w.player.position + Vector2(0, -150)
			var co: = {"k": "caravan", "s": "caravan", "id": "caravan_rec", "mob": "bandit", "x": cpos.x, "y": cpos.y, "i": 9100}
			w._make_obj(w.entities, co, Vector2i(floori(cpos.x / 512.0), floori(cpos.y / 512.0)))
			w.check_dens()
			tick = func(d):
				w.hud.joy.out = Vector2(0, -0.6) if t < 1.2 else Vector2.ZERO
		"v33items":
			dur = 6.0
			await start_world("mage", "f", 777)
			set_hour(12.0)
			for it in ["scroll_home", "scroll_town", "rune_return", "potion_shield", "amulet_ward", "saddle", "whistle", "scroll_ghost_horse", "horn_fire_horse", "fertilizer", "can_gold", "sprinkler", "scarecrow", "saddlebag"]:
				Game.add_item(it, 1)
			await wait(0.4)
			w.hud.open_inventory("bag")
		"v35throne":
			dur = 15.0
			await start_world("warrior", "m", 777)
			set_hour(11.0)
			var cth: = capital()
			tp(w.town_center_px(cth) + Vector2(0, 200))
			await wait(0.6)
			var cdoor = null
			for dn in get_tree().get_nodes_in_group("town_door"):
				if dn.get_meta("house")["kind"] == "castle":
					cdoor = dn
			keep_banners = true
			w.hud.no_banners = false
			w.enter_house(cdoor.get_meta("house"))
			await wait(0.4)
			w.player.position = w.house_node.position + Vector2(11 * 32, 12 * 32)
			w.camera.reset_smoothing()
			tick = func(d):
				if t > 1.5 and t < 3.9:
					w.hud.joy.out = Vector2(0, -1)
				else:
					w.hud.joy.out = Vector2.ZERO
		"v35towns":
			dur = 24.0
			await start_world("hunter", "f", 777)
			set_hour(10.0)
			keep_banners = true
			w.hud.no_banners = false
			var ranks: = ["village", "town", "city", "capital"]
			var tl: Array = []
			for r in ranks:
				tl.append(find_rank(r))
			var st: = [-1]
			tick = func(d):
				var k: = int(t / 6.0)
				if k < 4 and st[0] != k:
					st[0] = k
					var tt: Dictionary = tl[k]
					if not tt.is_empty():
						tp(w.town_center_px(tt) + Vector2(0, w.town_half(tt) + 70))
						w._check_region_names()
				w.hud.joy.out = Vector2(0, -1) if fmod(t, 6.0) > 0.6 else Vector2.ZERO
		"v35talk":
			dur = 44.0
			await start_world("mage", "m", 777)
			set_hour(11.5)
			var ct: = capital()
			tp(w.town_center_px(ct) + Vector2(-60, 140))
			await wait(0.4)
			var gt = npc_where( func(n): return n.gender == "f" and n.role == "" and not n.is_child and not n.has_meta("fixed") and not n.job in ["queen", "guard", "royal"])
			gt.rel()["aff"] = 45
			gt.rel()["met"] = true
			gt.set_physics_process(false)
			w.player.position = gt.position + Vector2(0, 46)
			w.player.facing = Vector2.UP
			w.camera.reset_smoothing()
			w.hud.dlg.begin()
			w.hud.talks.gen.ask_menu(gt)
			auto_dlg([0, 8, 0, 7, 1, 4, 2, 2, 1, 0, 0, 2, 1, 10], 1.5, 40)
		"v35wedding":
			dur = 34.0
			await start_world("warrior", "m", 777)
			set_hour(15.0)
			var c9: = capital()
			tp(w.town_center_px(c9) + Vector2(0, 120))
			await wait(0.5)
			var lv = npc_where( func(n): return n.role == "" and not n.is_child and n.gender == "f" and not n.job in ["queen", "guard", "royal", "lady"])
			w.cutscene.wedding(lv)
		"v35weather":
			dur = 17.0
			await start_world("farmer", "f", 777)
			set_hour(13.0)
			var cw: = capital()
			tp(w.town_center_px(cw) + Vector2(80, 40))
			var stw: = [-1]
			tick = func(d):
				var k: = int(t / 4.2)
				if stw[0] != k:
					stw[0] = k
					w.weather.set_kind(["rain", "storm", "snow", "fog", "clear"][min(k, 4)])
					if k == 1:
						w.weather.bolt_t = 0.6
				w.hud.joy.out = Vector2(0.7, 0.3) if fmod(t, 4.2) > 1.0 else Vector2.ZERO
		"v35events":
			dur = 14.0
			await start_world("warrior", "m", 777)
			give_sel("g_sword_dragon", 1)
			set_hour(23.0)
			var ce: = capital()
			tp(w.town_center_px(ce) + Vector2(0, w.town_half(ce) + 32 * 14))
			clear_around(600.0)
			w.hud.no_banners = false
			var ste: = [0]
			tick = func(d):
				if t > 0.8 and ste[0] == 0:
					ste[0] = 1
					w.weather.star_shower()
				if t > 7.0 and ste[0] == 1:
					ste[0] = 2
					w.weather.bandit_raid()
				if t > 8.0:
					var tgt = null
					for m in w.mobs():
						if m.tag == "raid":
							tgt = m
							break
					if tgt != null:
						var dv: Vector2 = tgt.position - w.player.position
						w.hud.joy.out = dv.normalized() if dv.length() > 40 else Vector2.ZERO
						w.player.facing = dv.normalized()
						if dv.length() < 60:
							w.player.action_cd = 0.0
							w.player.action()
		"v35items":
			dur = 8.0
			await start_world("mage", "f", 777)
			set_hour(12.0)
			for it in ["g_wedding_dress", "g_tuxedo", "g_veil", "g_tiara", "g_tophat", "g_ballgown", "g_cape_red", "g_sword_dragon", "g_staff_star", "g_bow_leg0", "g_bouquet_pink", "g_ring_wedding", "g_star_shard", "g_gem_opal", "g_helm_gold", "g_armor_mythril", "g_amulet_0", "g_pie_fish"]:
				Game.add_item(it, 1)
			await wait(0.4)
			w.hud.open_inventory("bag")
		"v35mobs":
			dur = 10.0
			await start_world("warrior", "m", 777)
			set_hour(14.0)
			Game.P()["max_hp"] = 180.0
			var cmo: = capital()
			tp(w.town_center_px(cmo) + Vector2(0, w.town_half(cmo) + 32 * 16))
			clear_around(700.0)
			for m in w.mobs():
				m.queue_free()
			var vk: = ["slime_fire", "slime_ice", "bat_vamp", "ghost_banshee", "skeleton_knight", "zombie_burnt", "bandit_chief", "goblin_shaman", "orc_berserk", "flower_poison", "bee_wasp", "eye_abyss"]
			for i in vk.size():
				var a: = i * TAU / vk.size()
				var mm = w.spawn_mob(vk[i], w.player.position + Vector2(cos(a) * 1.5, sin(a) * 0.85) * 150, "rec", 1.0)
				mm.set_physics_process(false)
			tick = func(d):
				w.hud.joy.out = Vector2.ZERO
				w.weather.slot = int(Game.hour() / 4.0)
				w.weather.set_kind("clear", false)
		"v38church":
			dur = 15.0
			await start_world("cleric", "f", 777)
			set_hour(11.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			tp(w.town_center_px(capital()) + Vector2(560, -100))
			await wait(0.6)
			var cd = door_of("church")
			tp(cd.position + Vector2(0, 200))
			var st0: = [0]
			tick = func(d):
				if t < 5.5:
					w.hud.joy.out = Vector2(0, -1) if t > 0.8 else Vector2.ZERO
				elif st0[0] == 0:
					st0[0] = 1
					w.hud.joy.out = Vector2.ZERO
					w.hud.talks.door(cd.get_meta("house"))
				elif t > 7.0 and t < 12.0:
					w.hud.joy.out = Vector2(0, -1)
				else:
					w.hud.joy.out = Vector2.ZERO
		"v38class":
			dur = 20.0
			await start_world("warrior", "m", 777)
			set_hour(11.0)
			Game.P()["gold"] = 900
			tp(w.town_center_px(capital()) + Vector2(560, -100))
			await wait(0.6)
			var cd2 = door_of("church")
			w.hud.talks.door(cd2.get_meta("house"))
			await wait(0.8)
			w.player.position = w.house_node.position + Vector2(8 * 32, 5 * 32 + 10)
			w.player.facing = Vector2.UP
			w.camera.reset_smoothing()
			await wait(0.5)
			var pr = npc_where( func(n): return n.job == "priest")
			w.hud.dlg.begin()
			w.hud.talks.church.priest_menu(pr)
			auto_dlg([0, 1, 0, 0, 5], 1.9, 14)
		"v38wedding":
			dur = 34.0
			await start_world("knight", "m", 777)
			set_hour(13.0)
			tp(w.town_center_px(capital()) + Vector2(560, -100))
			await wait(0.6)
			var lv = npc_where( func(n): return n.role == "" and not n.is_child and n.gender == "f" and n.job == "villager")
			var cd3 = door_of("church")
			w.hud.talks.door(cd3.get_meta("house"))
			await wait(0.8)
			w.cutscene.wedding({"name": lv.npc_name, "gender": "f", "look": lv.look, "town": lv.town})
		"v38coop":
			dur = 16.0
			await start_world("ranger", "m", 777)
			set_hour(10.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			var cc: = capital()
			tp(w.town_center_px(cc) + Vector2(0, w.town_half(cc) + 32 * 12))
			clear_around(500.0)
			Net.world = w
			var fl: = {"body": "body_f", "head": "head_f", "skin": "f0d8c0", "hair": "hair_long", "hair_col": "9c3020", "torso": "robe_f", "torso_col": "3a4fa0", "hat": "wizard", "hat_col": "3a4fa0", "feet": "boots_f", "weapon": "staff"}
			Net._add_avatar(77, {"name": "Алёна", "gender": "f", "level": 12, "look": fl})
			var av = Net.avatars[77]
			for i in 3:
				w.spawn_mob("slime", w.player.position + Vector2(140 + i * 30, -40 + i * 30), "wild", 1.0)
			var sb: = [0]
			tick = func(d):
				var tp_: Vector2 = w.player.position + Vector2(-50 + sin(t) * 20, 30)
				var an: = "spellcast" if fmod(t, 2.0) < 0.6 and t > 4.0 else "walk"
				av.apply_state([tp_.x, tp_.y, 3, an, t > 1.0 and t < 4.0, "over", "", 140.0, 160.0, false, ""])
				var m0 = null
				for m in w.mobs():
					if m.kind == "slime":
						m0 = m
				if m0 != null and t > 3.0:
					var dv: Vector2 = m0.position - w.player.position
					w.hud.joy.out = dv.normalized() if dv.length() > 60.0 else Vector2.ZERO
					w.player.facing = dv.normalized()
					if dv.length() < 120.0 and fmod(t, 0.7) < d * 1.5:
						w.player.action_cd = 0.0
						w.player.action()
						m0.take_damage(18.0, w.player.position)
				else:
					w.hud.joy.out = Vector2(1, 0) if t > 1.0 and t < 3.0 else Vector2.ZERO
				if t > 1.5 and sb[0] == 0:
					sb[0] = 1
					w.player_bubble(av, "Привет! Пошли вместе!")
				if t > 9.0 and sb[0] == 1:
					sb[0] = 2
					w.player_bubble(w.player, "Отлично! Спасибо!")
		"v38alchemy":
			dur = 13.0
			await start_world("alchemist", "f", 777)
			set_hour(12.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			tp(w.town_center_px(capital()) + Vector2(-600, -100))
			await wait(0.6)
			var ad = door_of("alchemy")
			tp(ad.position + Vector2(0, 150))
			var st1: = [0]
			tick = func(d):
				if t < 4.0:
					w.hud.joy.out = Vector2(0, -1) if t > 0.6 else Vector2.ZERO
				elif st1[0] == 0:
					st1[0] = 1
					w.hud.joy.out = Vector2.ZERO
					w.hud.talks.door(ad.get_meta("house"))
				elif t > 5.5 and t < 7.5:
					w.hud.joy.out = Vector2(0, -1)
				elif t > 7.5 and st1[0] == 1:
					st1[0] = 2
					w.hud.joy.out = Vector2.ZERO
					var al = npc_where( func(n): return n.job == "alchemist")
					w.hud.open_trade(al)
				else:
					w.hud.joy.out = Vector2.ZERO
		"v38potion":
			dur = 10.0
			await start_world("berserker", "m", 777)
			set_hour(12.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			var cp: = capital()
			tp(w.town_center_px(cp) + Vector2(0, w.town_half(cp) + 32 * 12))
			clear_around(400.0)
			give_sel("potion_giant", 1)
			var sp: = [0]
			tick = func(d):
				if t > 1.5 and sp[0] == 0:
					sp[0] = 1
					w.player.action_cd = 0.0
					w.player.action()
					w.cutscene.sparkle(w.player.position + Vector2(0, -40), Color(1, 0.6, 0.3))
				if t > 3.5 and sp[0] == 1:
					sp[0] = 2
					give_sel("axe_iron", 1)
				if t > 4.0 and fmod(t, 0.8) < d * 1.5:
					w.player.action_cd = 0.0
					w.player.action()
				w.hud.joy.out = Vector2(1, 0) if t > 6.5 and t < 8.5 else Vector2.ZERO
		"v38build":
			dur = 12.0
			await start_world("builder", "m", 777)
			set_hour(12.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			var cb: = capital()
			tp(w.town_center_px(cb) + Vector2(400, w.town_half(cb) + 32 * 14))
			clear_around(400.0)
			for it in ["chair_fancy", "table", "pew", "cauldron", "potion_shelf"]:
				Game.add_item(it, 10)
			w.hud.b_build.just = true
			var bi: = [0]
			tick = func(d):
				if t > 1.0 and fmod(t, 1.4) < d * 1.5 and bi[0] < 6:
					var items: = ["pew", "pew", "chair_fancy", "chair_fancy", "cauldron", "potion_shelf"]
					w.hud.build.item = items[bi[0]]
					if bi[0] == 3:
						w.hud.build.rotate()
						w.hud.build.rotate()
					w.hud.build._refresh()
					var tt: Vector2i = w.player.front_tile() + Vector2i(-3 + (bi[0] %3) * 3, -2 - (bi[0] / 3) * 2)
					w.hud.build.apply_at(tt)
					bi[0] += 1
		"v38witch":
			dur = 22.0
			await boss_scene("witch")
		"v38leshy":
			dur = 22.0
			await boss_scene("leshy")
		"v38worm":
			dur = 24.0
			await boss_scene("sandworm")
		"covworm":
			dur = 14.0
			await boss_scene("sandworm", true)
		"covleshy":
			dur = 10.0
			await boss_scene("leshy", true)
		"life":
			dur = 45.0
			await start_world("warrior", "m", 777)
			set_hour(10.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			tp(w.town_center_px(capital()) + Vector2(0, 60))
			w.camera.zoom = Vector2(0.8, 0.8)
		"bubtest":
			dur = 6.0
			await start_world("warrior", "m", 777)
			set_hour(10.0)
			tp(w.town_center_px(capital()) + Vector2(0, 60))
			await wait(1.0)
			var nn = npc_where( func(n): return n.position.distance_to(w.player.position) < 400)
			print("BUBTEST npc=", nn, " skipping=", w.cutscene.skipping, " running=", w.cutscene.running)
			w.cutscene.bubble(nn, "Тестовая реплика жителя!", 5.0, true)
			w.cutscene.bubble(w.player, "Реплика героя", 5.0, true)
		"lifeout":
			dur = 45.0
			await start_world("warrior", "m", 777)
			set_hour(9.0)
			w.weather.slot = int(Game.hour() / 4.0)
			w.weather.set_kind("clear", false)
			var cl: = capital()
			tp(w.town_center_px(cl) + Vector2(0, w.town_half(cl) + 140))
			w.camera.zoom = Vector2(0.5, 0.5)
		"castledoor":
			dur = 9.0
			await start_world("warrior", "m", 777)
			set_hour(12.0)
			var cdd = door_of("castle")
			tp(cdd.position + Vector2(30, 140))
			tick = func(d):
				if t < 3.0:
					w.hud.joy.out = Vector2(-0.25, -1).normalized()
				else:
					w.hud.joy.out = Vector2.ZERO
		"v34fix":
			dur = 9.0
			await start_world("mage", "m", 777)
			set_hour(12.5)
			var cx: = capital()
			tp(w.town_center_px(cx) + Vector2(0, w.town_half(cx) + 32 * 14))
			clear_around(600.0)
			var cpos: Vector2 = w.player.position + Vector2(-120, 0)
			w._make_obj(w.entities, {"k": "cave", "s": "cave", "id": "cave_fx", "x": cpos.x, "y": cpos.y, "i": 9300}, Vector2i(floori(cpos.x / 512.0), floori(cpos.y / 512.0)))
			var dpos: Vector2 = w.player.position + Vector2(260, 0)
			var dn = w._make_obj(w.entities, {"k": "den", "s": "logs", "id": "den_fx", "mob": "bandit", "x": dpos.x, "y": dpos.y, "i": 9301}, Vector2i(floori(dpos.x / 512.0), floori(dpos.y / 512.0)))
			Game.set_flag("den_den_fx")
			w.player.position = cpos + Vector2(80, -12)
			tick = func(d):
				if t < 3.0:
					w.hud.joy.out = Vector2(-1, 0)
				elif t < 3.2:
					w.player.position = dpos + Vector2(-20, 90)
					w.camera.reset_smoothing()
				elif t < 6.5:
					w.hud.joy.out = Vector2(0.15, -1)
				else:
					w.hud.joy.out = Vector2.ZERO
		"v34wall":
			dur = 6.0
			await start_world("mage", "m", 777)
			set_hour(12.5)
			var cw: = capital()
			tp(w.town_center_px(cw) + Vector2(0, w.town_half(cw) + 32 * 14))
			clear_around(600.0)
			var pt: Vector2i = w.tile_of(w.player.position)
			for x in range(-3, 4):
				w.place(pt + Vector2i(x, -3), "wall_stone", {})
			var z = w.spawn_mob("skeleton", w.player.position + Vector2(0, -170), "rec", 1.0)
			z.set_physics_process(false)
			w.player.facing = Vector2.UP
			w.player.body.set_dir_vec(Vector2.UP)
			tick = func(d):
				if int(t * 10) % 9 == 0 and t > 0.5:
					w.player.action_cd = 0.0
					Game.P()["mp"] = 100.0
					w.player.facing = Vector2.UP
					w.player.action()
		"devmenu":
			dur = 10.0
			await start_world("mage", "m", 777)
			set_hour(13.0)
			var tabs: = ["player", "items", "world", "mobs", "social", "scenes"]
			var ti: = [-1]
			tick = func(d):
				var want: = int(t / 1.5)
				if want != ti[0] and want < tabs.size():
					ti[0] = want
					w.hud.dev.tab = tabs[want]
					w.hud.dev.open()
		"wedding":
			dur = 26.0
			await start_world("warrior", "m", 777)
			set_hour(15.0)
			var c8: = capital()
			tp(w.town_center_px(c8) + Vector2(0, 120))
			await wait(0.5)
			Game.state["home"] = [int(w.player.position.x / 32), int(w.player.position.y / 32) + 30]
			var lover = null
			for n in get_tree().get_nodes_in_group("npc"):
				if n.role == "" and not n.is_child and n.gender == "f" and not n.job in ["queen", "guard"]:
					lover = n
					break
			Game.add_item("ring", 1)
			w.hud._propose(lover)
		"cave":
			dur = 6.0
			await start_world("mage", "f", 777)
			w.enter_cave("cave_trailer")
			give_sel("staff")
			var acc9: = [0.0]
			tick = func(d):
				Game.P()["mp"] = 999.0
				w.player.move_input = Vector2(0.2, -1).normalized() * 0.8
				acc9[0] += d
				if acc9[0] > 0.5:
					acc9[0] = 0.0
					w.player.action_cd = 0
					w.player.action()
				if w.mobs().size() < 6 and t < 4.0:
					w.spawn_mob(["bat", "eyeball", "slime"][randi() % 3], w.player.position + Vector2(randf_range(-150, 150), -170), "cave", 1.0)
		"night":
			dur = 6.0
			await start_world("warrior", "m", 777)
			set_hour(23.0)
			var c10: = capital()
			tp(w.town_center_px(c10) + Vector2(150, 300))
			for i in 5:
				w.spawn_mob("zombie", w.player.position + Vector2(-250 + i * 90, 160), "rec", 1.0)
			tick = func(d): w.player.move_input = Vector2(0, -0.3)
		"map":
			dur = 4.0
			await start_world("mage", "f", 777)
			var pc: = Vector2i(floori(w.player.position.x / 512.0), floori(w.player.position.y / 512.0))
			for dy in range(-12, 13):
				for dx in range(-20, 21):
					Game.state["explored"]["%d,%d" % [pc.x + dx, pc.y + dy]] = true
			for t2 in w.gen.nearest_towns(floori(w.player.position.x / 32), floori(w.player.position.y / 32), 4):
				Game.state["towns_known"]["town:%d,%d" % [t2["rx"], t2["ry"]]] = [w.town_center_px(t2).x, w.town_center_px(t2).y, t2["name"], t2["capital"]]
			await wait(0.3)
			w.hud.open_map()
		"birth":
			dur = 12.0
			await start_world("warrior", "m", 777)
			var c11: = capital()
			tp(w.town_center_px(c11) + Vector2(300, 32 * 26))
			clear_around(250.0)
			var ht: Vector2i = w.tile_of(w.player.position)
			w.place(ht, "bed", {})
			Game.state["home"] = [ht.x, ht.y]
			var rng: = RandomNumberGenerator.new()
			rng.seed = 9
			Game.state["spouse"] = {"id": "sp", "name": "Алёна", "gender": "f", "look": LpcS.random_look(rng, "f", "villager"), "wed_day": 1}
			var ch: = {"name": "Злата", "gender": "f", "look": LpcS.random_look(rng, "f", "child", true)}
			w.cutscene.birth(ch)
	started = true




func find_lair(boss: String) -> Dictionary:
	for r in 12:
		for rx in range( - r, r + 1):
			for ry in range( - r, r + 1):
				if max(abs(rx), abs(ry)) != r:
					continue
				for st in w.gen.region_sites(rx + 1, ry + 1):
					if st["kind"] == "lair" and st["boss"] == boss:
						return st
	return {}


func door_of(kind: String):
	for dn in get_tree().get_nodes_in_group("town_door"):
		if dn.get_meta("house")["kind"] == kind:
			return dn
	return null


func boss_scene(boss: String, clean: = false) -> void :
	await start_world("berserker", "m", 777)
	set_hour(14.0)
	Game.P()["max_hp"] = 5000.0
	Game.P()["hp"] = 5000.0
	give_sel("sword_worm", 1)
	var st: = find_lair(boss)
	var lp: = Vector2(int(st["tx"]) * 32 + 16, int(st["ty"]) * 32 + 28)
	tp(lp + Vector2(0, 260))
	w.weather.slot = int(Game.hour() / 4.0)
	w.weather.set_kind("fog" if boss == "witch" else "clear", false)
	await wait(1.0)
	w.check_dens()
	if clean:
		w.hud.visible = false
	var hit_t: = [0.0]
	tick = func(d):
		Game.P()["hp"] = max(float(Game.P()["hp"]), 2500.0)
		w.weather.slot = int(Game.hour() / 4.0)
		var b = null
		for m in get_tree().get_nodes_in_group("bigboss"):
			if not m.dead:
				b = m
		if b == null:
			w.hud.joy.out = Vector2.ZERO
			return
		var dv: Vector2 = b.position - w.player.position
		var keep: = 70.0 if boss == "leshy" else 50.0
		if t < 2.5:
			w.hud.joy.out = Vector2.ZERO
		elif dv.length() > keep:
			w.hud.joy.out = dv.normalized()
		else:
			w.hud.joy.out = dv.normalized().orthogonal() * 0.6
		w.player.facing = dv.normalized()
		hit_t[0] -= d
		if t > 2.5 and dv.length() < keep + 40.0 and hit_t[0] <= 0.0 and b.collision_layer != 0 and not clean:
			hit_t[0] = 0.45
			w.player.action_cd = 0.0
			w.player.action()
			b.take_damage(b.max_hp * (0.025 if t < dur * 0.55 else 0.06), w.player.position)


func auto_dlg(picks: Array, step: float = 1.7, n: int = 30) -> void :
	var k: = 0
	for i in n:
		await wait(step)
		var dl = w.hud.dlg
		if not dl.open:
			continue
		if dl.typing:
			continue
		if dl.choices.get_child_count() > 0:
			var c: int = picks[k] if k < picks.size() else 0
			k += 1
			c = min(c, dl.choices.get_child_count() - 1)
			var b: Button = dl.choices.get_child(c)
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed"))
			await wait(0.45)
			dl._clear_choices()
			dl.advanced.emit(c)
		else:
			dl.advanced.emit(-1)


func find_rank(rank: String) -> Dictionary:
	var best: = {}
	var bd: = 1000000000.0
	for rx in range(-3, 6):
		for ry in range(-3, 6):
			var tt: Dictionary = w.gen.town(rx, ry)
			if tt.is_empty() or str(tt.get("rank", "")) != rank:
				continue
			var d: = Vector2(rx - 1, ry - 1).length()
			if d < bd:
				bd = d
				best = tt
	return best


func npc_where(f: Callable):
	for n in get_tree().get_nodes_in_group("npc"):
		if n.visible and f.call(n):
			return n
	return null


func _ring(kinds: Array, r: float) -> void :
	for i in kinds.size():
		var a: = i * TAU / kinds.size() + randf() * 0.3
		var m = w.spawn_mob(kinds[i], w.player.position + Vector2(cos(a), sin(a)) * r, "rec", 1.0)
		m.always_aggro = true


func _nearest_npc():
	var best = null
	var bd: = 1000000000.0
	for n in get_tree().get_nodes_in_group("npc"):
		if n.is_child or n.job in ["king", "queen", "guard"]:
			continue
		var d: float = n.position.distance_to(w.player.position)
		if d < bd:
			bd = d
			best = n
	return best


func _find_biome(b: String):
	var p0: Vector2 = w.player.position
	for gy in range(-40, 41):
		for gx in range(-40, 41):
			var tx: = floori(p0.x / 32) + gx * 25
			var ty: = floori(p0.y / 32) + gy * 25
			if w.gen.biome(tx, ty) == b:
				return Vector2(tx * 32, ty * 32)
	return null
