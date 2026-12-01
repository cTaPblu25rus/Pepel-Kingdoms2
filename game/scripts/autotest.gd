extends Node


var main
var mode: = "--auto"
var w


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func say(s: String) -> void :
	print("[TEST] ", s)


func wait(t: float) -> void :
	await get_tree().create_timer(t, true, false, true).timeout


func snap(n: String) -> void :
	if mode != "--auto-shots":
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var img: = get_viewport().get_texture().get_image()
	img.save_png("/tmp/s2_%s.png" % n)
	say("shot " + n)


func close_ui() -> void :
	if w.hud.window != null:
		w.hud._close()


func _soak() -> void :
	await wait(1.0)
	var data: = {"name": "Тест", "gender": "m", "prof": "warrior", "seed": 4321, "look": main.current._look()}
	main.start_new(data)
	await wait(1.0)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.P()["hp"] = 99999.0
	Game.P()["max_hp"] = 99999.0
	Game.state["time"] = 20 * 60.0
	var t: Dictionary = w.gen.town(1, 1)

	var den = w.quests._nearest_site(w.player.position, "den")
	say("den=" + str(den))
	var dirs: = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	for i in 160:
		w.player.move_input = dirs[(i / 20) % 4]
		if i % 5 == 0:
			w.player.action_cd = 0
			w.player.action()
		if i == 40 and den != null:
			w.player.position = Vector2(int(den["tx"]) * 32, int(den["ty"]) * 32 + 300)
		if i == 80:
			w.player.position = w.town_center_px(t) + Vector2(0, 100)
			Game.state["time"] = 23 * 60.0
		if i == 120:
			for k in 6:
				w.spawn_mob("zombie", w.player.position + Vector2(randf_range(-150, 150), randf_range(-100, 100)), "wild", 1.0)
		await wait(0.25)
	say("soak: kills=%d mobs=%d npcs=%d dens=%s fps=%d" % [int(Game.P()["kills"]), w.mobs().size(), get_tree().get_nodes_in_group("npc").size(), str(w.den_state.keys()), Engine.get_frames_per_second()])
	say("ALL DONE")
	get_tree().quit(0)


func _gallery() -> void :
	await wait(0.5)
	var g = Node2D.new()
	g.set_script(load("res://scripts/gallery.gd"))
	main._clear()
	main.add_child(g)
	main.current = g
	await wait(0.5)
	for i in 6:
		g.cam.position = Vector2(640, 360 + i * 720)
		await wait(0.3)
		var img: = get_viewport().get_texture().get_image()
		img.save_png("/tmp/gal_%d.png" % i)
	get_tree().quit(0)


func _aimtest() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "hunter", "seed": 99, "look": main.current._look()}
	main.start_new(data)
	await wait(1.0)
	w = main.current
	await _skip_cut()
	close_ui()
	var t: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(t) + Vector2(0, 32 * 30)
	await wait(1.0)
	var hits: = 0
	for wpn in ["bow", "staff"]:
		Game.add_item(wpn, 1)
		_select(wpn)
		for trial in 4:
			for m in w.mobs():
				m.queue_free()
			await wait(0.1)
			var off: = Vector2.from_angle(trial * 1.3 + 0.4) * 200.0
			var m = w.spawn_mob("slime", w.player.position + off, "wild", 1.0)
			m.max_hp = 5
			m.hp = 5
			m.speed = 40
			w.player.facing = - off.normalized().rotated(0.9)
			w.player.move_input = off.normalized().rotated(0.5)
			Game.P()["mp"] = 999.0
			Game.add_item("arrow", 2)
			w.player.action_cd = 0
			w.player.action()
			w.player.move_input = Vector2.ZERO
			await wait(1.4)
			if not is_instance_valid(m) or m.dead:
				hits += 1
	say("aim hits=%d/8" % hits)
	get_tree().quit(0)


func _cine() -> void :
	await wait(0.5)
	var data: = {"name": "Мира", "gender": "f", "prof": "mage", "seed": 777}
	main.current.cc["gender"] = "f"
	main.current.cc["prof"] = "mage"
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.5)
	w = main.current
	var i: = 0
	while w.cutscene.running:
		await wait(2.0)
		var img: = get_viewport().get_texture().get_image()
		img.save_png("/tmp/cine_%02d.png" % i)
		i += 1
	say("prologue frames=%d" % i)
	await wait(1.0)
	var img2: = get_viewport().get_texture().get_image()
	img2.save_png("/tmp/cine_after.png")

	var t: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(t) + Vector2(0, 120)
	Game.state["home"] = [int(w.player.position.x / 32), int(w.player.position.y / 32) + 30]
	await wait(1.5)
	var lover = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.role == "" and not n.is_child and not n.job in ["king", "queen", "guard"]:
			lover = n
			break
	Game.add_item("ring", 1)
	w.hud._propose(lover)
	var j: = 0
	while w.cutscene.running:
		await wait(2.5)
		get_viewport().get_texture().get_image().save_png("/tmp/cine_w%02d.png" % j)
		j += 1
	say("wedding frames=%d" % j)
	get_tree().quit(0)


func _devtest() -> void :
	await wait(0.5)
	var data: = {"name": "Дев", "gender": "m", "prof": "warrior", "seed": 4242}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.5)
	w = main.current
	while w.cutscene.running:
		w.cutscene.skipping = true
		await wait(0.2)
	var t: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(t) + Vector2(0, 120)
	await wait(1.5)
	var dev = w.hud.dev
	say("dev=%s" % str(dev != null))
	for tab in ["player", "items", "world", "mobs", "social", "scenes"]:
		dev.tab = tab
		dev.open()
		await wait(0.3)
		get_viewport().get_texture().get_image().save_png("/tmp/dev_%s.png" % tab)
		var labels: Array = []
		for b in _buttons(w.hud.window):
			labels.append(b.text)
		var pressed: = 0
		for i in labels.size():
			if labels[i] in ["✕", "Умереть (тест)", "Войти в пещеру здесь", "ТП: 3000 пикс. на восток"] or labels[i].begins_with("ТП") or labels[i].begins_with("Время x") or labels[i].begins_with("Скорость") or labels[i].begins_with("Сквозь"):
				continue
			if w.hud.window == null:
				dev.tab = tab
				dev.open()
				await wait(0.1)
			var bl: = _buttons(w.hud.window)
			if i >= bl.size():
				break
			bl[i].emit_signal("pressed")
			pressed += 1
			await wait(0.05)
			while w.cutscene.running:
				w.cutscene.skipping = true
				await wait(0.2)
			if w.hud.window == null and tab in ["player", "items", "world", "mobs", "social", "scenes"]:
				w.hud._set_modal(false)
		say("tab %s pressed %d" % [tab, pressed])
		if w.hud.window != null:
			w.hud._close()
	say("spouse=%s kids=%d gold=%d lvl=%d" % [str(Game.state["spouse"].get("name", "")), Game.state["children"].size(), int(Game.P()["gold"]), int(Game.P()["level"])])
	say("ALL DONE")
	get_tree().quit(0)


func _skip_cut() -> void :
	await wait(0.3)
	while w.cutscene.running:
		w.cutscene.skipping = true
		await wait(0.2)


func _buttons(n) -> Array:
	var out: Array = []
	if n == null:
		return out
	for c in n.get_children():
		if c is Button:
			out.append(c)
		out += _buttons(c)
	return out


func shot(n: String) -> void :
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var tex = get_viewport().get_texture()
	if tex == null:
		return
	var img = tex.get_image()
	if img != null:
		img.save_png("/tmp/v3_%s.png" % n)
	say("shot " + n)



func drive(picks: Array = [], max_steps: int = 40) -> void :
	var dl = w.hud.dlg
	var k: = 0
	var last: = ""
	var rep: = 0
	for i in max_steps:
		await wait(0.15)
		if not dl.open:
			return
		if dl.typing:
			dl.text_lbl.visible_ratio = 1.0
			dl.typing = false
		if dl.choices.get_child_count() > 0:
			var c: int = picks[k] if k < picks.size() else 0
			k += 1
			say("  dlg ask: %s -> %s" % [dl.text_lbl.text.left(60).replace("\n", " "), dl.choices.get_child(min(c, dl.choices.get_child_count() - 1)).text])
			dl._clear_choices()
			dl.advanced.emit(min(c, dl.choices.get_child_count() - 1))
		else:
			say("  dlg say: %s: %s" % [dl.name_lbl.text, dl.text_lbl.text.left(70).replace("\n", " ")])
			dl.advanced.emit(-1)


func _v3() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "warrior", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	var t: Dictionary = w.gen.town(1, 1)
	var c: Vector2 = w.town_center_px(t)
	w.player.position = c + Vector2(0, 40)
	await wait(2.0)
	await shot("town_center")
	w.player.position = c + Vector2(260, 240)
	await wait(1.0)
	await shot("stalls")
	w.player.position = c + Vector2(0, w.town_half(t) + 60)
	await wait(1.0)
	await shot("gate")
	var towers: = 0
	for n in w.towns_spawned.values():
		for ch in n.get_children():
			if ch.has_method("_process") and ch.get("cd") != null:
				towers += 1
				if towers == 1:
					say("tower at %s" % str(ch.position - c))
	say("towers=%d" % towers)
	w.player.position = c + Vector2( - w.town_half(t) + 60, - w.town_half(t) + 60)
	await wait(1.0)
	await shot("tower")

	w.player.position = c + Vector2(0, 40)
	await wait(0.5)
	var hp0: = float(Game.P()["hp"])
	var z = w.spawn_mob("zombie", c + Vector2(30, 60), "wild", 1.0)
	await wait(3.0)
	say("safe: hp %d -> %d, zombie alive=%s dist=%d" % [hp0, float(Game.P()["hp"]), str(is_instance_valid(z) and not z.dead), (z.position.distance_to(c) if is_instance_valid(z) else -1)])

	var npc = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.job in ["villager", "farmer", "healer", "merchant"] and not n.has_meta("fixed") and n.visible:
			npc = n
			break
	w.player.position = npc.position + Vector2(0, 40)
	await wait(0.3)
	w.hud.talks.talk(npc)
	await wait(0.3)
	w.hud.dlg.advanced.emit(-1)
	await wait(1.6)
	await shot("dialog")
	await drive([1, 0, 0])
	say("aff after talk=%d" % int(npc.rel().get("aff", 0)))
	npc.rel()["aff"] = 66
	npc.rel()["status"] = "friend"
	w.hud.talks.talk(npc)
	await wait(0.4)
	await shot("confess")
	await drive([0, 0, 0, 0])
	say("status=%s" % str(npc.rel().get("status", "")))
	w.hud.talks.flirt_menu(npc)
	await wait(0.2)
	await drive([0, 1], 3)
	await wait(0.5)
	await shot("flirt")
	await drive([3, 0, 1, 2, 5], 12)
	w.hud.dlg.end()
	Game.add_item(npc.likes[0], 1)
	w.hud.talks.gift_scene(npc, npc.likes[0])
	await wait(0.3)
	await drive([], 1)
	await wait(0.9)
	await shot("gift")
	await drive([0], 8)
	say("aff after flirt+gift=%d" % int(npc.rel().get("aff", 0)))

	var door = null
	for d in get_tree().get_nodes_in_group("town_door"):
		if d.get_meta("house")["kind"] == "home" and d.get_meta("house")["residents"].size() > 0:
			door = d
			break
	for rid in door.get_meta("house")["residents"]:
		if Game.state["npcs"].has(rid):
			Game.state["npcs"][rid]["aff"] = 30
		else:
			Game.state["npcs"][rid] = {"aff": 30, "status": ""}
	w.player.position = door.position + Vector2(0, 20)
	w.player.facing = Vector2.UP
	await wait(0.3)
	say("door ctx=%s" % str(w.player.context().get("label", "")))
	w.hud.talks.door(door.get_meta("house"))
	await wait(0.3)
	await shot("knock")
	await drive([0, 0])
	await wait(1.0)
	say("mode after knock=%s" % w.mode)
	await shot("interior_home")
	w.exit_house()
	await wait(0.5)

	var gdoor = null
	for d in get_tree().get_nodes_in_group("town_door"):
		if d.get_meta("house")["kind"] == "guild":
			gdoor = d
	w.player.position = gdoor.position + Vector2(0, 20)
	await wait(0.3)
	w.hud.talks.door(gdoor.get_meta("house"))
	await wait(1.0)
	say("guild mode=%s staff=%s" % [w.mode, str(get_tree().get_nodes_in_group("house_npc").map( func(n): return n.job + "@" + str(Vector2i((n.position - w.house_node.position) / 32))))])
	await shot("interior_guild")
	var ex_y: float = w.player.position.y
	w.player.position.y = w.house_node.position.y + int(w.house_data.get("h", 7)) * 32 + 20
	await wait(0.8)
	say("walk-out exit mode=%s" % w.mode)
	if w.mode == "over":
		w.hud.talks.door(gdoor.get_meta("house"))
		await wait(1.0)
	var gm = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.job == "guildmaster" and n.has_meta("inside"):
			gm = n
	Game.P()["gold"] = 500
	if gm != null:
		w.hud.talks.guild_talk(gm)
		await drive([0], 4)
		w.hud.dlg.end()
	say("guild member=%s" % str(w.hud.talks.guild()["member"]))
	w.hud.talks.guild_board(w.house_data)
	await wait(0.5)
	await shot("guild_board")
	close_ui()
	w.exit_house()
	await wait(0.5)

	var st = get_tree().get_nodes_in_group("stall")[0]
	w.player.position = st.get_meta("front") + Vector2(0, 10)
	w.player.facing = Vector2.UP
	await wait(0.3)
	say("stall ctx=%s" % str(w.player.context().get("label", "")))
	w.hud.open_trade(st.get_meta("vendor"))
	await wait(0.4)
	await shot("trade")
	close_ui()

	w.player.position = c + Vector2(0, w.town_half(t) + 32 * 12)
	await wait(1.0)
	for id in ["wall_brick", "wall_window", "floor_carpet", "door_dark", "chair_fancy", "bed_double", "table_round", "plant_pot", "lamp_table", "curtains", "fireplace"]:
		Game.add_item(id, 20)
	w.hud.build.toggle(true)
	var base: Vector2i = w.tile_of(w.player.position) + Vector2i(-3, -4)
	w.hud.build.item = "wall_brick"
	for x in 7:
		w.hud.build.apply_at(base + Vector2i(x, 0))
	for y in range(1, 6):
		w.hud.build.apply_at(base + Vector2i(0, y))
		w.hud.build.apply_at(base + Vector2i(6, y))
	Game.add_item("floor_carpet", 40)
	w.hud.build.item = "wall_window"
	w.hud.build.apply_at(base + Vector2i(2, 0))
	w.hud.build.item = "floor_carpet"
	for y in range(1, 6):
		for x in range(1, 6):
			w.hud.build.apply_at(base + Vector2i(x, y))
	w.hud.build.item = "chair_fancy"
	for r in 4:
		w.hud.build.rot = r
		w.hud.build.apply_at(base + Vector2i(1 + r, 2))
	w.hud.build.rot = 0
	w.hud.build.item = "bed_double"
	w.hud.build.apply_at(base + Vector2i(4, 5))
	w.hud.build.item = "fireplace"
	w.hud.build.apply_at(base + Vector2i(3, 1))
	w.hud.build.item = "plant_pot"
	w.hud.build.apply_at(base + Vector2i(5, 1))
	w.hud.build.item = "door_dark"
	w.hud.build.apply_at(base + Vector2i(3, 6))
	var placed0: = get_tree().get_nodes_in_group("placed").size()
	w.hud.build.set_tool("hammer")
	w.hud.build.apply_at(base + Vector2i(5, 1))
	var placed1: = get_tree().get_nodes_in_group("placed").size()
	w.hud.build.set_tool("move")
	w.hud.build.apply_at(base + Vector2i(1, 2))
	w.hud.build.apply_at(base + Vector2i(2, 4))
	await wait(0.3)
	say("build placed=%d after hammer=%d plant_back=%d" % [placed0, get_tree().get_nodes_in_group("placed").size(), Game.count_item("plant_pot")])
	w.hud.build.set_tool("place")
	w.hud.build.item = "table_round"
	w.player.position = (base + Vector2i(3, 4)) * 32 + Vector2i(16, 16)
	w.hud.build.hover = base + Vector2i(2, 3)
	w.hud.build.has_hover = true
	Game.state["time"] = 21 * 60.0
	await wait(1.0)
	await shot("build")

	w.hud.build.toggle(false)
	var bee = w.spawn_mob("bee", (base + Vector2i(3, -4)) * 32, "wild", 1.0)
	await wait(5.0)
	var inside: = Rect2(Vector2(base * 32), Vector2(7 * 32, 7 * 32)).has_point(bee.position) if is_instance_valid(bee) else false
	say("bee inside walls=%s" % str(inside))
	Game.state["time"] = 12 * 60.0

	Game.add_item("iron_bar", 20)
	Game.add_item("sword_iron", 1)
	w.hud.open_anvil()
	await wait(0.3)
	await shot("anvil")
	Game.P()["sp"] = 3
	w.hud.open_inventory("skills")
	await wait(0.3)
	await shot("skills")
	close_ui()
	w.hud.build.toggle(true)
	w.hud.build.open_palette("furn")
	await wait(0.3)
	await shot("palette")
	close_ui()
	w.hud.build.toggle(false)

	var sp: = {"id": "test_sp", "name": "Алёна", "gender": "f", "look": npc.look, "job": "villager", "pers": "добрый", "likes": ["pie"], "aff": 70, "status": "spouse", "wed_day": 0, "baby_due": -1.0, "last_talk": 0}
	Game.state["spouse"] = sp
	var ht: Vector2i = w.tile_of(w.player.position) + Vector2i(0, 3)
	Game.state["home"] = [ht.x, ht.y]
	w.spawn_family()
	await wait(0.5)
	var spn = null
	for n in get_tree().get_nodes_in_group("family"):
		if n.role == "spouse":
			spn = n
	say("spouse npc=%s" % str(spn != null))
	w.hud.talks.talk(spn)
	await wait(0.3)
	await shot("spouse")
	await drive([4, 1, 5, 0, 8])
	say("duty=%s want_kids=%s aff=%d" % [sp.get("duty", ""), str(sp.get("want_kids", false)), int(sp["aff"])])
	sp["baby_due"] = Game.minutes() - 1.0
	w._family_morning()
	await wait(0.2)
	if w.pending_scene.is_valid():
		var cb: Callable = w.pending_scene
		w.pending_scene = Callable()
		cb.call()
	await wait(0.3)
	await shot("baby_name")
	await drive([2], 6)
	await wait(1.0)
	await _skip_cut()
	say("children=%s" % str(Game.state["children"].map( func(c): return c["name"])))
	Game.state["children"][0]["born"] = Game.day() - 12
	w.spawn_family()
	await wait(0.5)
	for n in get_tree().get_nodes_in_group("family"):
		if n.role == "child":
			w.hud.talks.talk(n)
			await drive([2, 0, 3])
			say("child follow=%s lvl=%d" % [str(n.has_meta("follow")), int(Game.state["children"][0].get("lvl", 0))])
	say("ALL DONE")
	get_tree().quit()


func _art() -> void :
	await wait(0.5)
	var data: = {"name": "Маг", "gender": "m", "prof": "mage", "seed": 777}
	var lk: Dictionary = main.current._look()
	lk["hat"] = "wizard"
	lk["hat_col"] = "4a2a7a"
	data["look"] = lk
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	for n in w.hud.get_children():
		if n is CanvasItem:
			n.visible = false
	w.hud.root.visible = false
	w.player.invuln = 9999.0
	Game.state["time"] = 12 * 60.0
	w.time_mul = 0.0
	w.player.position = Vector2(-50000, -50000)
	w.mode = "art"
	await wait(0.5)
	for m in get_tree().get_nodes_in_group("mob"):
		m.queue_free()
	var bg: = ColorRect.new()
	bg.color = Color(1, 0, 1)
	bg.position = w.player.position - Vector2(2000, 2000)
	bg.size = Vector2(4000, 4000)
	bg.z_index = -1
	bg.z_as_relative = false
	w.add_child(bg)
	w.canvas_mod.color = Color.WHITE
	w.camera.reset_smoothing()
	await wait(0.3)

	w.player.body.set_dir_vec(Vector2(1, 0.2))
	w.player.body.play("spellcast")
	await wait(0.42)
	get_tree().paused = true
	await shot("art_hero")
	get_tree().paused = false
	await wait(0.6)
	w.player.body.set_dir_vec(Vector2(0, 1))
	w.player.body.play("spellcast")
	await wait(0.42)
	get_tree().paused = true
	await shot("art_hero_front")
	get_tree().paused = false

	w.player.visible = false
	var foes: = [["zombie", Vector2(-130, -40)], ["skeleton", Vector2(-40, -60)], ["zombie", Vector2(60, -30)], ["zombie", Vector2(150, -50)], ["skeleton", Vector2(-90, 30)], ["zombie", Vector2(10, 40)], ["ghost", Vector2(110, 35)], ["zombie", Vector2(200, 30)]]
	for f in foes:
		var m = w.spawn_mob(f[0], w.player.position + f[1], "art", 1.0)
		m.set_physics_process(false)
		m._set_dir(Vector2(-1, 0.15))
		m._anim(0.3, true)
	await wait(0.4)
	get_tree().paused = true
	await shot("art_horde")
	get_tree().paused = false
	say("ALL DONE")
	get_tree().quit()


func _chk(cond: bool, what: String) -> void :
	say(("OK   " if cond else "FAIL ") + what)


func _v33() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "farmer", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	var t: Dictionary = w.gen.town(1, 1)
	var c: Vector2 = w.town_center_px(t)
	w.player.position = c + Vector2(0, w.town_half(t) + 32 * 14)
	w._update_chunks(true)
	await wait(0.5)

	Game.add_item("saddle", 1)
	_select("saddle")
	var hm = w.spawn_mob("horse", w.player.position + Vector2(0, 30), "wild")
	hm.set_meta("color", "gray")
	hm.set_physics_process(false)
	w.player.facing = Vector2.DOWN
	var ctx: Dictionary = w.player.context()
	_chk(ctx.get("kind", "") == "saddle_up", "context saddle_up: %s" % ctx.get("label", ""))
	w.player.interact()
	await wait(0.4)
	_chk(w.player.riding == "horse" and not Game.state.get("horse", {}).is_empty(), "riding after saddle, horse=%s" % str(Game.state.get("horse", {})))
	_chk(Game.count_item("saddle") == 0, "saddle consumed")
	var p0: Vector2 = w.player.position
	w.hud.joy.out = Vector2(1, 0)
	await wait(1.0)
	w.hud.joy.out = Vector2.ZERO
	var ridden: float = w.player.position.distance_to(p0)
	_chk(ridden > 150.0, "horse speed: %.0f px/s" % ridden)
	w.player.dismount()
	await wait(0.2)
	_chk(get_tree().get_nodes_in_group("myhorse").size() == 1, "horse stands after dismount")
	w.player.position += Vector2(600, 0)
	Game.add_item("whistle", 1)
	_select("whistle")
	w.player.action_cd = 0.0
	w.player.action()
	await wait(3.5)
	var hn = get_tree().get_nodes_in_group("myhorse")[0]
	_chk(hn.position.distance_to(w.player.position) < 90.0, "whistle brings horse: %.0f" % hn.position.distance_to(w.player.position))
	w.player.facing = (hn.position - w.player.position).normalized()
	_chk(w.player.context().get("kind", "") == "ride", "context ride")
	w.player.interact()
	await wait(0.2)
	_chk(w.player.riding == "horse", "remount")

	w.player.dismount()
	Game.add_item("scroll_ghost_horse", 1)
	_select("scroll_ghost_horse")
	w.player.action_cd = 0.0
	w.player.action()
	_chk(w.player.riding == "ghost", "ghost horse")
	w.player.action_cd = 0.0
	w.player.action()
	_chk(w.player.riding == "", "ghost dismissed")
	Game.add_item("horn_fire_horse", 1)
	_select("horn_fire_horse")
	w.player.action_cd = 0.0
	w.player.action()
	_chk(w.player.riding == "fire", "fire steed")
	var z = w.spawn_mob("zombie", w.player.position + Vector2(20, 0), "wild", 1.0)
	var zhp: float = z.hp
	w.hud.joy.out = Vector2(0.2, 0)
	await wait(0.6)
	w.hud.joy.out = Vector2.ZERO
	_chk( not is_instance_valid(z) or z.hp < zhp or z.dead, "fire trail burns")
	w.player.dismount()

	for hh in get_tree().get_nodes_in_group("myhorse"):
		hh.position += Vector2(0, 600)
	var base: Vector2 = w.player.position
	var kinds: = [["wreck", "wreck"], ["ruin", "ruin"], ["tombstone", "grave"]]
	for k in kinds.size():
		var pos: Vector2 = base + Vector2(k * 120 - 120, -60)
		var o: = {"k": "search", "s": kinds[k][0], "sk": kinds[k][1], "x": pos.x, "y": pos.y, "i": 7000 + k}
		var cc: = Vector2i(floori(pos.x / 512.0), floori(pos.y / 512.0))
		var n = w._make_obj(w.entities, o, cc)
		w.player.position = pos + Vector2(0, 34)
		w.player.facing = Vector2.UP
		var gold0: = int(Game.P()["gold"])
		var c2: Dictionary = w.player.context()
		_chk(c2.get("kind", "") == "search", "context search %s" % kinds[k][1])
		w.player.interact()
		await wait(1.2)
		_chk(int(Game.P()["gold"]) > gold0 and not w.adv.can_search(n), "searched %s gold +%d" % [kinds[k][1], int(Game.P()["gold"]) - gold0])

	var cpos: Vector2 = base + Vector2(0, 260)
	var co: = {"k": "caravan", "s": "caravan", "id": "caravan_t", "mob": "bandit", "x": cpos.x, "y": cpos.y, "i": 9100}
	var cn = w._make_obj(w.entities, co, Vector2i(floori(cpos.x / 512.0), floori(cpos.y / 512.0)))
	w.player.position = cpos + Vector2(0, 50)
	w.check_dens()
	_chk(w.count_tag("den:caravan_t") >= 4, "caravan guards: %d" % w.count_tag("den:caravan_t"))
	for m in w.mobs():
		if m.tag == "den:caravan_t":
			m.take_damage(99999.0, w.player.position)
	await wait(0.5)
	w.player.facing = Vector2.UP
	w.player.interact()
	await wait(1.2)
	_chk(Game.flag("car_caravan_t"), "caravan looted")

	Game.add_item("saddlebag", 1)
	_select("saddlebag")
	var g1: = int(Game.P()["gold"])
	var b1: = Game.count_item("saddlebag")
	w.player.action_cd = 0.0
	w.player.action()
	_chk(int(Game.P()["gold"]) > g1 and Game.count_item("saddlebag") == b1 - 1, "saddlebag opened")

	Game.add_item("potion_shield", 1)
	_select("potion_shield")
	w.player.action_cd = 0.0
	w.player.action()
	_chk(Game.buff("shield"), "shield buff")
	w.player.position = base + Vector2(2000, 2000)
	Game.P()["hp"] = 100.0
	w.player.invuln = 0.0
	w.player.take_damage(40.0, w.player.position)
	_chk(float(Game.P()["hp"]) > 75.0, "shield halves damage: hp=%.0f" % float(Game.P()["hp"]))

	w.player.position = base + Vector2(0, -400)
	w._update_chunks(true)
	await wait(0.3)
	var bt: Vector2i = w.tile_of(w.player.position) + Vector2i(-1, -3)
	for y in 3:
		for x in 3:
			w.place(bt + Vector2i(x, y), "plot", {"crop": "carrot", "prog": 0.0, "last": Game.minutes()})
	w.place(bt + Vector2i(4, 1), "sprinkler", {})
	w.place(bt + Vector2i(-2, 1), "scarecrow", {})
	w._update_crops()
	var wet_n: = 0
	for n2 in get_tree().get_nodes_in_group("placed"):
		var a: Dictionary = n2.get_meta("p")
		if a["o"] == "plot" and float(a["d"].get("wet", -9999.0)) >= Game.minutes() - 1.0:
			wet_n += 1
	_chk(wet_n >= 3, "sprinkler waters plots: %d" % wet_n)
	w.player.position = Vector2((bt.x + 1) * 32 + 16, (bt.y + 3) * 32 + 30)
	w.player.facing = Vector2.UP
	Game.add_item("fertilizer", 1)
	_select("fertilizer")
	var fp = w.placed_at(w.player.front_tile())
	_chk(fp != null, "plot in front: %s" % str(w.player.front_tile()))
	if fp != null:
		var st0: int = w.crop_stage(fp.get_meta("p")["d"])
		w.player.action_cd = 0.0
		w.player.action()
		_chk(w.crop_stage(fp.get_meta("p")["d"]) > st0, "fertilizer grows")
	Game.add_item("can_gold", 1)
	_select("can_gold")
	for n3 in get_tree().get_nodes_in_group("placed"):
		if n3.get_meta("p")["o"] == "plot":
			n3.get_meta("p")["d"]["wet"] = -9999.0
	w.player.action_cd = 0.0
	w.player.action()
	var wet2: = 0
	for n4 in get_tree().get_nodes_in_group("placed"):
		var a2: Dictionary = n4.get_meta("p")
		if a2["o"] == "plot" and float(a2["d"].get("wet", -9999.0)) >= Game.minutes() - 1.0:
			wet2 += 1
	_chk(wet2 >= 6, "golden can waters 3x3: %d" % wet2)

	Game.state["home"] = []
	Game.add_item("scroll_town", 1)
	_select("scroll_town")
	w.player.position = c + Vector2(3000, 3000)
	w.player.action_cd = 0.0
	w.player.action()
	await wait(0.3)
	var near: = 1000000000.0
	for tt in w.gen.nearest_towns(floori(w.player.position.x / 32.0), floori(w.player.position.y / 32.0), 1):
		near = min(near, w.town_center_px(tt).distance_to(w.player.position))
	_chk(near < 300.0, "scroll_town: %.0f px to town" % near)

	var p_before: Vector2 = w.player.position
	w.enter_cave("dg:test_1_2:4")
	await wait(0.6)
	_chk(w.mode == "cave" and w.count_tag("dungeon") > 5, "dungeon floor 4 mobs=%d" % w.count_tag("dungeon"))
	var stairs = null
	var exitn = null
	var chests: = 0
	for n5 in get_tree().get_nodes_in_group("obj"):
		var k5: String = n5.get_meta("o")["k"]
		if k5 == "stairs":
			stairs = n5
		elif k5 == "exit":
			exitn = n5
		elif k5 == "loot":
			chests += 1
	_chk(stairs != null and chests >= 2, "stairs and chests=%d" % chests)
	w.player.position = exitn.position + Vector2(0, -30)
	w.player.facing = Vector2.DOWN
	_chk(w.player.context().get("kind", "") == "exit", "cave exit reachable (ladder bug fixed)")
	for n6 in get_tree().get_nodes_in_group("obj"):
		if n6.get_meta("o")["k"] == "loot":
			var g2: = int(Game.P()["gold"])
			w.player.position = n6.position + Vector2(0, 30)
			w.player.facing = Vector2.UP
			w.player.interact()
			_chk(int(Game.P()["gold"]) > g2, "dungeon chest gold")
			break
	w.player.position = stairs.position + Vector2(0, 30)
	w.player.facing = Vector2.UP
	_chk(w.player.context().get("kind", "") == "stairs", "context stairs")
	w.player.interact()
	await wait(0.6)
	_chk(str(Game.state["cave"]) == "dg:test_1_2:5" and w.count_tag("dgboss") == 1, "floor 5 with boss")
	var boss = null
	for m in w.mobs():
		if m.tag == "dgboss":
			boss = m
	var mob_far: = 0
	for m in w.mobs():
		if m.tag == "dungeon" and m.position.distance_to(w.player.position) > 5000.0:
			mob_far += 1
	_chk(mob_far == 0, "dungeon mobs share player space")
	boss.take_damage(999999.0, w.player.position)
	await wait(0.5)
	var st2: = false
	for n7 in get_tree().get_nodes_in_group("obj"):
		if n7.get_meta("o")["k"] == "stairs":
			st2 = true
	_chk(st2, "stairs after boss")
	_chk(int(Game.state.get("dungeons", {}).get("test_1_2", 0)) == 5, "record floor 5")

	Game.save_game()
	say("inv: " + str(Game.inv().map( func(x): return x.get("id", "") if x is Dictionary else "-")))
	Game.add_item("rune_return", 1)
	_select("rune_return")
	w.player.action_cd = 0.0
	w.player.action()
	await wait(0.4)
	_chk(w.mode == "over" and w.player.position.distance_to(p_before) < 200.0, "rune_return exits dungeon")
	_chk(get_tree().get_nodes_in_group("mob").filter( func(m): return m.tag in ["dungeon", "dgboss"]).size() == 0, "dungeon mobs cleaned")
	_chk(get_tree().get_nodes_in_group("myhorse").size() == 1, "horse back on surface")
	main.continue_game()
	await wait(1.0)
	w = main.current
	_chk(w.mode == "cave" and str(Game.state["cave"]).begins_with("dg:"), "load restores dungeon")
	say("V33 DONE")
	get_tree().quit(0)


func _walls() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "mage", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	var t: Dictionary = w.gen.town(1, 1)
	var c: Vector2 = w.town_center_px(t)
	w.player.position = c + Vector2(0, w.town_half(t) + 32 * 14)
	w._update_chunks(true)
	await wait(0.3)
	for n in get_tree().get_nodes_in_group("obj"):
		if n.position.distance_to(w.player.position) < 300:
			n.queue_free()
	await wait(0.2)
	var pt: Vector2i = w.tile_of(w.player.position)
	for x in range(-3, 4):
		w.place(pt + Vector2i(x, -2), "wall_stone", {})
	await wait(0.2)
	var z = w.spawn_mob("goblin", w.player.position + Vector2(0, -130), "test", 1.0)
	z.set_physics_process(false)
	_chk(w.player.find_target(400.0) == null, "no auto-aim through wall")
	Game.add_item("staff", 1)
	_select("staff")
	w.player.facing = Vector2.UP
	var hp0: float = z.hp
	for i in 4:
		w.player.action_cd = 0.0
		Game.P()["mp"] = 100.0
		w.player.action()
		await wait(0.8)
	_chk(z.hp == hp0, "staff blocked by wall: hp %.0f -> %.0f" % [hp0, z.hp])
	z.position = w.player.position + Vector2(0, -42)
	_chk( not w.player.clear_line(w.player.position + Vector2(0, -6), z.position + Vector2(0, -6)), "wall blocks line")

	z.position = w.player.position + Vector2(160, 0)
	_chk(w.player.find_target(400.0) == z, "auto-aim without wall")

	var cpos: Vector2 = w.player.position + Vector2(-300, 200)
	var co: = {"k": "cave", "s": "cave", "id": "cave_t", "x": cpos.x, "y": cpos.y, "i": 9300}
	w._make_obj(w.entities, co, Vector2i(floori(cpos.x / 512.0), floori(cpos.y / 512.0)))
	await wait(0.2)
	w.player.position = cpos + Vector2(70, -10)
	w.hud.joy.out = Vector2(-1, 0)
	await wait(1.0)
	w.hud.joy.out = Vector2.ZERO
	_chk(w.player.position.x > cpos.x + 25.0, "cave side is solid: dx=%.0f" % (w.player.position.x - cpos.x))
	say("WALLS DONE")
	get_tree().quit(0)


func _find_lair(boss: String) -> Dictionary:
	for r in 12:
		for rx in range( - r, r + 1):
			for ry in range( - r, r + 1):
				if max(abs(rx), abs(ry)) != r:
					continue
				for st in w.gen.region_sites(rx + 1, ry + 1):
					if st["kind"] == "lair" and st["boss"] == boss:
						return st
	return {}


func _v38() -> void :
	await wait(0.5)

	_chk(Db.PROFESSIONS.size() == 25, "25 classes: %d" % Db.PROFESSIONS.size())
	for k in Db.PROFESSIONS.keys():
		Game.new_state({"name": "T", "gender": "m", "prof": k, "seed": 1})
		var n: = 0
		for it in Game.inv():
			if not it.is_empty():
				n += 1
				if not Db.ITEMS.has(str(it["id"])):
					_chk(false, "%s: unknown start item %s" % [k, it["id"]])
		if n < 2:
			_chk(false, "%s start items" % k)
	main.current._open_create()
	await wait(0.6)
	await shot("v38_classes")
	main.current._close_panel()
	var data: = {"name": "Тест", "gender": "f", "prof": "alchemist", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	_chk(Game.perk("heal") == 1.4, "alchemist perk")

	var t: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(t) + Vector2(-600, -150)
	await wait(1.2)
	var ad = null
	for tries in 10:
		for dn in get_tree().get_nodes_in_group("town_door"):
			if dn.get_meta("house")["kind"] == "alchemy":
				ad = dn
		if ad != null:
			break
		await wait(0.5)
	_chk(ad != null, "alchemy shop door")
	if ad != null:
		w.player.position = ad.position + Vector2(0, 20)
		say("alchemy door at %s, town center %s" % [str(ad.position), str(w.town_center_px(t))])
		w.player.facing = Vector2.UP
		w.camera.reset_smoothing()
		await wait(1.0)
		await shot("v38_alchemy_out")
		w.hud.talks.door(ad.get_meta("house"))
		await wait(1.0)
		w.player.position = w.house_node.position + Vector2(5 * 32, 6 * 32)
		await wait(1.0)
		await shot("v38_alchemy_in")
		var al = null
		for n2 in get_tree().get_nodes_in_group("npc"):
			if n2.visible and n2.job == "alchemist":
				al = n2
		_chk(al != null and "potion_invis" in al.shop_list(), "alchemist sells new potions")
		w.exit_house()
		await wait(0.5)

	for pid in ["potion_regen", "potion_luck", "potion_wisdom", "potion_giant", "potion_invis", "witch_brew"]:
		Game.add_item(pid, 1)
		_select(pid)
		w.player.action_cd = 0.0
		w.player.action()
		await wait(0.2)
	_chk(Game.buff("giant") and Game.buff("invis") and Game.buff("str"), "buffs active (brew->str)")
	await wait(0.8)
	_chk(w.player.body.scale.x > 1.2, "giant scale %.2f" % w.player.body.scale.x)
	Game.P()["buffs"] = {}
	Game.P()["max_hp"] = 3000.0
	Game.P()["hp"] = 3000.0

	for boss in ["witch", "leshy", "sandworm"]:
		var st: = _find_lair(boss)
		_chk( not st.is_empty(), "lair found: " + boss + (" at %d,%d" % [st["tx"], st["ty"]] if not st.is_empty() else ""))
		if st.is_empty():
			continue
		var lp: = Vector2(int(st["tx"]) * 32 + 16, int(st["ty"]) * 32 + 28)
		w.player.position = lp + Vector2(0, 230)
		w._update_chunks(true)
		await wait(1.5)
		w.check_dens()
		await wait(0.5)
		var b = null
		for m in get_tree().get_nodes_in_group("bigboss"):
			if not m.dead:
				b = m
		_chk(b != null and b.big == {"witch": "witch", "leshy": "leshy", "sandworm": "worm"}[boss], boss + " spawned")
		if b == null:
			continue
		await wait(4.0 if boss != "sandworm" else 6.5)
		await shot("v38_" + boss)
		b.take_damage(b.max_hp * 0.55, w.player.position)
		await wait(3.5)
		_chk(b.phase2, boss + " phase2")
		await shot("v38_" + boss + "_p2")
		var tt: = 0.0
		while not b.dead and tt < 20.0:
			if b.collision_layer != 0:
				b.take_damage(b.max_hp, w.player.position)
			await wait(0.5)
			tt += 0.5
		_chk(b.dead, boss + " killed")
		await wait(1.0)
		_chk(int(Game.state["flags"].get("lair_" + str(st["id"]), -1)) == Game.day(), boss + " lair flag")
		_chk( not w.player.dead, "player alive after " + boss)
		Game.P()["hp"] = 3000.0
		for m in w.mobs():
			m.queue_free()
	await wait(0.5)
	w.hud.open_map()
	await wait(0.8)
	await shot("v38_map")
	say("V38 DONE")
	get_tree().quit(0)


func _nethost() -> void :
	await wait(0.5)
	var err: String = Net.host(false, Net.PORT, OS.get_environment("PEPEL_TEST_WS") == "1")
	_chk(err == "", "host started " + err)
	var data: = {"name": "Хост", "gender": "m", "prof": "warrior", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	say("HOST READY")
	var t: = 0.0
	while Net.peers.is_empty() and t < 120.0:
		await wait(0.5)
		t += 0.5
	_chk( not Net.peers.is_empty(), "guest connected after %.0fs" % t)
	await wait(3.0)
	var av = Net.avatars.values()[0] if Net.avatars.size() > 0 else null
	_chk(av != null and av.visible, "guest avatar visible")
	if av == null:
		get_tree().quit(1)
		return
	say("guest avatar at %s, host at %s" % [str(av.position), str(w.player.position)])
	for i in 3:
		w.spawn_mob("slime", av.position + Vector2(60 + i * 20, 30), "wild", 1.0)
	var ct: Vector2i = w.tile_of(av.position) + Vector2i(-3, 5)
	_chk(w.place(ct, "crate"), "host placed crate")
	await wait(4.0)
	await shot("net_host")
	t = 0.0
	var killed: = false
	while t < 40.0:
		await wait(1.0)
		t += 1.0
		var alive: = 0
		for m in w.mobs():
			if m.kind == "slime" and m.position.distance_to(av.position) < 400 and not m.dead:
				alive += 1
		if alive == 0:
			killed = true
		if killed and Net.last_chat != "":
			break
	_chk(killed, "guest killed host slimes")
	_chk(Net.last_chat != "", "chat from guest: " + Net.last_chat)
	var gb: = false
	for k in Game.state["chunks"].keys():
		for a in Game.state["chunks"][k]["add"]:
			if a["o"] == "barrel":
				gb = true
	_chk(gb, "guest barrel saved in host world")
	t = 0.0
	while not Net.peers.is_empty() and t < 40.0:
		await wait(0.5)
		t += 0.5
	_chk(Net.peers.is_empty(), "guest left")
	say("HOST DONE")
	get_tree().quit(0)


func _netguest() -> void :
	await wait(0.5)
	var data: = {"name": "Гостья", "gender": "f", "prof": "hunter", "seed": 4242}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.P()["level"] = 7
	Game.add_item("barrel", 3)
	main.current.autosave()
	main.show_menu()
	await wait(0.6)
	var address := OS.get_environment("PEPEL_TEST_SERVER")
	var err: String = Net.join("127.0.0.1" if address.is_empty() else address)
	_chk(err == "", "join started " + err)
	var t: = 0.0
	while (Net.world == null or not is_instance_valid(Net.world) or Net.world != main.current) and t < 40.0:
		await wait(0.5)
		t += 0.5
	_chk(Net.world == main.current, "guest world loaded in %.1fs" % t)
	w = main.current
	await wait(0.5)
	close_ui()
	_chk(int(Game.state["seed"]) == 777, "host seed")
	_chk(int(Game.P()["level"]) == 7 and Game.P()["name"] == "Гостья", "own hero kept")
	await wait(2.0)
	var hav = Net.avatars.get(1, null)
	_chk(hav != null and hav.visible, "host avatar visible")
	t = 0.0
	while Net.puppets.is_empty() and t < 20.0:
		await wait(0.5)
		t += 0.5
	_chk( not Net.puppets.is_empty(), "puppet mobs from host: %d" % Net.puppets.size())
	var crate: = false
	for tries in 20:
		for k in Game.state["chunks"].keys():
			for a in Game.state["chunks"][k]["add"]:
				if a["o"] == "crate":
					crate = true
		if crate:
			break
		await wait(0.5)
	_chk(crate, "host crate received")
	await shot("net_guest")
	var xp0: int = int(Game.P()["xp"]) + int(Game.P()["kills"]) * 1000
	var kills0: int = int(Game.P()["kills"])
	for round in 30:
		var any: = false
		for id in Net.puppets.keys():
			var m = Net.puppets[id]
			if is_instance_valid(m) and not m.dead:
				any = true
				m.take_damage(25.0, w.player.position)
		if not any:
			break
		await wait(0.4)
	await wait(1.5)
	_chk(int(Game.P()["kills"]) > kills0, "kill rewards: %d" % (int(Game.P()["kills"]) - kills0))
	var bt: Vector2i = w.tile_of(w.player.position) + Vector2i(2, 6)
	var placed: = false
	for dx in 6:
		if w.place(bt + Vector2i(dx, 0), "barrel"):
			placed = true
			break
	_chk(placed, "guest placed barrel")
	Net.say("Привет, хост!")
	await wait(3.0)
	Game.P()["gold"] = 777
	w.autosave()
	Net.stop()
	await wait(0.5)
	var own: Dictionary = Game.read_save()
	_chk(int(own["seed"]) == 4242, "guest's own world untouched")
	_chk(int(own["player"]["gold"]) == 777, "guest hero progress saved")
	say("GUEST DONE")
	get_tree().quit(0)


func _drive(picks: Array, max_steps: int = 400, snap: Dictionary = {}) -> void :
	var dl = w.hud.dlg
	var k: = 0
	var last: = ""
	var rep: = 0
	for i in max_steps:
		await get_tree().process_frame
		if not dl.open:
			await get_tree().process_frame
			if not dl.open:
				return
		if dl.typing:
			dl.text_lbl.visible_ratio = 1.0
			dl.typing = false
		var n: int = dl.choices.get_child_count()
		if n == 0 and dl._choice_mode:
			continue
		if n > 0:
			var c: int = picks[k] if k < picks.size() else n - 1
			if snap.has(k):
				await wait(0.6)
				await shot(snap[k])
			k += 1
			say("  ? %s -> %d" % [dl.text_lbl.text.left(70), c])
			dl._clear_choices()
			dl.advanced.emit(clampi(c, 0, n - 1))
		else:
			var tx: String = dl.text_lbl.text
			rep = rep + 1 if tx == last else 0
			last = tx
			if rep > 2:
				return
			say("  %s: %s" % [dl.name_lbl.text, tx.left(90)])
			dl.advanced.emit(-1)


func _churchtest() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "warrior", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	Game.P()["gold"] = 2000
	for tt in [w.gen.town(1, 1)]:
		var c: Vector2 = w.town_center_px(tt)
		w.player.position = c + Vector2(0, 200)
		await wait(1.0)
	var doors: Array = get_tree().get_nodes_in_group("town_door").filter( func(d): return d.get_meta("house")["kind"] == "church")
	_chk(doors.size() >= 1, "church door exists: %d" % doors.size())
	var cd = doors[0]
	for dd in doors:
		w.player.position = dd.position + Vector2(0, 150)
		w.player.facing = Vector2.UP
		w.camera.reset_smoothing()
		await wait(1.2)
		await shot("church_out_%d" % doors.find(dd))

	w.player.position = cd.position + Vector2(0, 20)
	await wait(0.3)
	var ctx: Dictionary = w.player.context()
	_chk(str(ctx.get("kind", "")) == "door", "door reachable: %s" % str(ctx))
	w.hud.talks.door(cd.get_meta("house"))
	await wait(1.0)
	_chk(w.mode == "house" and w.house_data["kind"] == "church", "inside church")
	await wait(1.0)
	await shot("church_in")
	w.player.position = w.house_node.position + Vector2(8 * 32, 7 * 32)
	await wait(1.2)
	await shot("church_in_altar")
	w.player.position = w.house_node.position + Vector2(8 * 32, 5 * 32 + 8)
	await wait(1.0)
	await shot("church_in_top")
	var priest = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.visible and n.job == "priest":
			priest = n
	_chk(priest != null, "priest present")

	var mp0: float = float(Game.P()["max_mp"])
	var hp0: float = float(Game.P()["max_hp"])
	w.hud.dlg.begin()
	w.hud.talks.church.priest_menu(priest)
	await _drive([0, 1, 0, 5], 400, {0: "church_menu", 1: "church_class"})
	w.hud.dlg.end()
	_chk(Game.prof() == "mage", "class now mage: %s" % Game.prof())
	_chk(float(Game.P()["max_mp"]) == mp0 + 50.0, "mage mana bonus")
	_chk(float(Game.P()["max_hp"]) == hp0 - 40.0, "warrior hp bonus removed")
	_chk(Game.count_item("staff") >= 1, "got staff")
	_chk(int(Game.P()["gold"]) == 2000 - 150, "paid 150")

	var bride = null
	w.exit_house()
	await wait(0.6)
	for n in get_tree().get_nodes_in_group("npc"):
		if n.visible and not n.is_child and n.role == "" and n.gender == "f" and n.job == "villager":
			bride = n
			break
	Game.state["fiance"] = {"id": bride.nid, "name": bride.npc_name, "gender": "f", "look": bride.look, "job": bride.job, "pers": bride.personality, "likes": bride.likes}
	bride.rel()["status"] = "engaged"
	Game.state["home"] = [5, 5]
	w.hud.talks.door(cd.get_meta("house"))
	await wait(1.0)
	w.player.position = w.house_node.position + Vector2(8 * 32, 7 * 32)
	await wait(0.6)
	for n in get_tree().get_nodes_in_group("npc"):
		if n.visible and n.job == "priest":
			priest = n
	w.hud.dlg.begin()
	var fin: = [false]
	var run: = func():
		await w.hud.talks.church.priest_menu(priest)
		fin[0] = true
	run.call()
	await _drive([1, 0, 0])
	await wait(10.0)
	await shot("church_wedding_aisle")
	await wait(12.0)
	await shot("church_wedding_vows")
	var tt2: = 0.0
	while not fin[0] and tt2 < 80.0:
		await wait(1.0)
		tt2 += 1.0
	_chk(fin[0], "wedding finished")
	_chk( not Game.state["spouse"].is_empty() and not Game.state.has("fiance"), "married")
	await shot("church_after")
	say("CHURCH DONE")
	get_tree().quit(0)


func _fixtest() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "warrior", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	Game.state["time"] = 12 * 60.0
	for it in ["flower", "water", "berry", "chair_fancy", "g_chair_fancy_white", "wall_stone", "floor_wood", "door"]:
		Game.add_item(it, 20)
	w.hud.open_inventory("craft")
	await wait(0.6)
	await shot("fix_craft")
	close_ui()
	await wait(0.3)
	w.hud.b_build.just = true
	await wait(0.4)
	_chk(w.hud.build.active, "build button opens build mode")
	_chk( not w.hud.demolish, "no demolish toggle")
	w.player.position += Vector2(3200, 2600)
	w._update_chunks(true)
	await wait(0.5)
	for o in get_tree().get_nodes_in_group("obj"):
		if o.position.distance_to(w.player.position) < 200:
			o.queue_free()
	await wait(0.2)
	w.hud.build.item = "g_chair_fancy_white"
	w.hud.build.rotate()
	w.hud.build._refresh()
	var t: Vector2i = w.player.front_tile() + Vector2i(1, 0)
	w.hud.build.apply_at(t)
	await wait(0.3)
	var n = w.placed_at(t, false)
	_chk(n != null, "placed rotated chair")
	await shot("fix_build")
	w.hud.build.toggle(false)
	var c: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(c) + Vector2(0, 200)
	await wait(0.8)
	var cdoor = null
	for tries in 10:
		for dn in get_tree().get_nodes_in_group("town_door"):
			if dn.get_meta("house")["kind"] == "castle":
				cdoor = dn
		if cdoor != null:
			break
		await wait(0.5)
	w.enter_house(cdoor.get_meta("house"))
	await wait(0.5)
	w.player.position = w.house_node.position + Vector2(2 * 32, 4 * 32)
	await wait(1.5)
	await shot("fix_castle_corner")
	w.exit_house()
	await wait(0.5)
	_chk(w.camera.limit_left < -1000, "camera limits reset")
	say("FIX DONE")
	get_tree().quit(0)


func _v35() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "farmer", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	_chk(Db.ITEMS.size() >= 1000, "items: %d" % Db.ITEMS.size())
	var mobs: = 0
	for m in Db.MOBS.keys():
		mobs += 1
	_chk(mobs > 20, "mob kinds: %d" % mobs)
	Game.state["time"] = 12 * 60.0
	var t: Dictionary = w.gen.town(1, 1)
	var c: Vector2 = w.town_center_px(t)
	w.player.position = c + Vector2(0, w.town_half(t) + 32 * 14)
	w._update_chunks(true)
	await wait(0.5)

	w.weather.set_kind("rain")
	await wait(1.0)
	_chk(w.weather.rain.emitting, "rain emits")
	await shot("v35_rain")
	w.weather.set_kind("storm")
	w.weather.bolt_t = 0.0
	await wait(0.6)
	await shot("v35_storm")
	w.weather.set_kind("snow")
	await wait(2.5)
	await shot("v35_snow")
	w.weather.set_kind("fog")
	await wait(3.2)
	await shot("v35_fog")
	w.weather.set_kind("clear")

	w.weather.set_kind("rain")
	var plots: Array = get_tree().get_nodes_in_group("placed").filter( func(n): return n.get_meta("p")["o"] == "plot")
	say("plots %d" % plots.size())
	w.weather.set_kind("clear")

	Game.state["time"] = 23 * 60.0
	w.weather.star_shower()
	await wait(4.0)
	var shards: = 0
	for n in w.fx_layer.get_children() + w.get_children():
		if n.has_meta("item") and str(n.get_meta("item")) == "g_star_shard":
			shards += 1
	say("shards on ground %d" % shards)
	var before: = get_tree().get_nodes_in_group("mob").size()
	w.weather.bandit_raid()
	await wait(0.3)
	_chk(get_tree().get_nodes_in_group("mob").size() > before, "raid spawns bandits")
	for m in get_tree().get_nodes_in_group("mob"):
		if m.tag == "raid":
			m.queue_free()
	Game.state["fair_day"] = Game.day()
	_chk(w.weather.fair_today(), "fair today")

	Game.state["time"] = 12 * 60.0
	w.player.position = c + Vector2(0, 80)
	await wait(1.0)
	var npc = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.visible and not n.is_child and n.role == "" and n.gender == "f":
			npc = n
			break
	_chk(npc != null, "bride found")
	w.cutscene.wedding(npc)
	await wait(9.0)
	await shot("v35_wedding_aisle")
	await wait(14.0)
	await shot("v35_wedding_vows")
	var tt: = 0.0
	while w.cutscene.running and tt < 60.0:
		await wait(1.0)
		tt += 1.0
	_chk( not w.cutscene.running, "wedding finished in %.0f s" % tt)
	say("V35 DONE")
	get_tree().quit(0)


func _talktest() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "f", "prof": "merchant", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	var t: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(t) + Vector2(0, 100)
	await wait(1.0)
	var lines: = {}
	var npcs: Array = get_tree().get_nodes_in_group("npc").filter( func(n): return n.visible and not n.is_child and n.role == "")
	say("npcs %d" % npcs.size())
	var rng: = RandomNumberGenerator.new()
	rng.seed = 3
	for it in 60:
		var npc = npcs[it % npcs.size()]
		npc.rel()["aff"] = rng.randi_range(-5, 80)
		var cat: int = it % 10
		var picks: Array = [cat, rng.randi_range(0, 9), rng.randi_range(0, 4), rng.randi_range(0, 3), 10]
		w.hud.talks.gen.ask_menu(npc)
		var dl = w.hud.dlg
		var k: = 0
		for i in 60:
			await get_tree().process_frame
			if not dl.open:
				break
			if dl.typing:
				dl.text_lbl.visible_ratio = 1.0
				dl.typing = false
			var n: int = dl.choices.get_child_count()
			if n == 0 and dl._choice_mode:
				continue
			if n > 0:
				var c: int = picks[k] if k < picks.size() else n - 1
				k += 1
				c = clampi(c, 0, n - 1)
				dl._clear_choices()
				dl.advanced.emit(c)
			else:
				var txt: String = dl.text_lbl.text
				lines[txt] = true
				if it < 12:
					say("  %s: %s" % [dl.name_lbl.text, txt.left(110).replace("\n", " ")])
				dl.advanced.emit(-1)
			if k > picks.size() + 3:
				break
		dl.end()
	say("unique lines %d" % lines.size())
	say("TALK DONE")
	get_tree().quit(0)


func _cavescan() -> void :
	await wait(0.5)
	var data: = {"name": "Тест", "gender": "m", "prof": "mage", "seed": 777}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	for ci in 4:
		w.enter_cave("cave_%d_%d" % [ci, ci + 1])
		await wait(0.5)
		var W: int = w.cave_data["w"]
		var grid: PackedByteArray = w.cave_data["grid"]
		var org: Vector2 = w.cave_node.position
		var orphans: = 0
		for b in _all_bodies(get_tree().root):
			if b == w.cave_node.get_child(2) or b.get_parent() == w.cave_node:
				continue
			for cs in b.get_children():
				if not (cs is CollisionShape2D):
					continue
				var gp: Vector2 = cs.global_position
				var host = b.get_parent()
				var vis: bool = host is CanvasItem and host.is_visible_in_tree()
				var info: String = "%s parent=%s vis=%s" % [str(gp - org), host.name if host else "-", vis]
				if gp.distance_to(w.player.position) < 3000:
					var tx: = floori((gp.x - org.x) / 32.0)
					var ty: = floori((gp.y - org.y) / 32.0)
					var o = host.get_meta("o") if host.has_meta("o") else null
					say("body %s obj=%s" % [info, str(o["k"]) if o else "?"])
					orphans += 1
		say("cave %d bodies near=%d mobs=%d" % [ci, orphans, w.mobs().size()])
		w.exit_cave()
		await wait(0.3)
	get_tree().quit(0)


func _all_bodies(n: Node) -> Array:
	var out: Array = []
	if n is StaticBody2D:
		out.append(n)
	for c in n.get_children():
		out += _all_bodies(c)
	return out


func _run() -> void :
	if mode == "--auto-frontier-views":
		var visitor := {"name": "Путник", "gender": "m", "prof": "mage", "seed": 771}
		visitor["look"] = main.current._look()
		main.start_new(visitor)
		w = main.current
		await wait(10.0)
		_chk(w.cutscene.running, "prologue is staged in the world")
		await shot("frontier_prologue")
		for tick in 60:
			if not w.cutscene.running:
				break
			await wait(1.0)
		_chk(not w.cutscene.running and w.player.visible, "full prologue returns control")
		var town: Dictionary = w.gen.town(1, 1)
		var center: Vector2 = w.town_center_px(town)
		Game.state.time = 720.0
		w.player.position = center + Vector2(-585, -52)
		w.camera.reset_smoothing()
		await wait(2)
		await shot("frontier_herbalist")
		w.player.position = center + Vector2(704, 298)
		w.camera.reset_smoothing()
		await wait(1)
		await shot("frontier_rampart")
		say("FRONTIER VIEWS DONE")
		get_tree().quit()
		return
	if mode == "--auto-dedicatedguest":
		await _dedicated_guest()
		return
	if mode == "--auto-frontier":
		await _frontier()
		return
	if mode == "--auto-art":
		await _art()
		return
	if mode == "--auto-v3":
		await _v3()
		return
	if mode == "--auto-v38":
		await _v38()
		return
	if mode == "--auto-coopmenu":
		await wait(1.0)
		main.current._open_coop()
		await wait(1.5)
		await shot("coop_menu")
		say("COOPMENU DONE")
		get_tree().quit(0)
		return
	if mode == "--auto-nethost":
		await _nethost()
		return
	if mode == "--auto-netguest":
		await _netguest()
		return
	if mode == "--auto-church":
		await _churchtest()
		return
	if mode == "--auto-fix":
		await _fixtest()
		return
	if mode == "--auto-v35":
		await _v35()
		return
	if mode == "--auto-talk":
		await _talktest()
		return
	if mode == "--auto-tele":
		await wait(0.5)
		var data: = {"name": "Тест", "gender": "m", "prof": "mage", "seed": 777}
		data["look"] = main.current._look()
		main.start_new(data)
		await wait(0.8)
		w = main.current
		await _skip_cut()
		var rng: = RandomNumberGenerator.new()
		rng.seed = 5
		for i in 60:
			w.player.position = Vector2(rng.randf_range(-20000, 20000), rng.randf_range(-20000, 20000))
			await wait(0.4)
			if i % 10 == 0:
				say("tele %d mobs=%d towns=%d" % [i, w.mobs().size(), w.towns_spawned.size()])
		say("TELE DONE")
		get_tree().quit(0)
		return
	if mode == "--auto-walls":
		await _walls()
		return
	if mode == "--auto-cavescan":
		await _cavescan()
		return
	if mode == "--auto-life":
		await wait(0.5)
		var data2: = {"name": "Тест", "gender": "m", "prof": "warrior", "seed": 777}
		data2["look"] = main.current._look()
		main.start_new(data2)
		await wait(0.8)
		w = main.current
		await _skip_cut()
		Game.state["time"] = floorf(Game.minutes() / 1440.0) * 1440.0 + 9.0 * 60.0
		var best_t: Dictionary = w.gen.town(1, 1)
		w.player.position = w.town_center_px(best_t) + Vector2(0, 60)
		w.camera.reset_smoothing()
		w._update_chunks(true)
		w._update_towns()
		await wait(2.0)
		Engine.time_scale = 4.0
		var chats: = 0
		var seen_acts: = {}
		var trk: Array = get_tree().get_nodes_in_group("npc").filter( func(n): return n.get("job") in ["lumberjack", "adventurer"])
		for k in 30:
			await wait(1.0)
			if k % 5 == 4:
				for n in trk:
					say("    t%d %s %s act=%s d=%d path=%s inside=%s" % [k, n.npc_name, n.job, n.act, int(n.position.distance_to(w.town_center_px(n.town))), str(n.path.size()), str(n._inside(n.position))])
			for n in get_tree().get_nodes_in_group("npc"):
				if n.get("act") != null and n.act != "":
					seen_acts[n.act] = int(seen_acts.get(n.act, 0)) + 1
					if n.act == "chat" and n.chat_lead and n.chat_i > 0:
						chats += 1
		Engine.time_scale = 1.0
		var life: = 0
		var outside: = 0
		var maxc: = 0
		var nodes: Array = get_tree().get_nodes_in_group("npc").filter( func(n): return n.visible and n.has_method("_has_life") and n._has_life())
		for n in nodes:
			life += 1
			if not n._inside(n.position):
				outside += 1
			var c: = 0
			for m in nodes:
				if m.position.distance_to(n.position) < 70.0:
					c += 1
			maxc = maxi(maxc, c)
		var NpcS = load("res://scripts/npc.gd")
		say("life npcs=%d outside=%d max_cluster=%d chat_ticks=%d acts=%s lines=%d bubbles=%d" % [life, outside, maxc, chats, str(seen_acts), NpcS.chat_lines, NpcS.bubbles_shown])
		for n in nodes:
			say("  %s %s act=%s pos=%s path=%d" % [n.npc_name, n.job, n.act, str((n.position - w.town_center_px(n.town)).round()), n.path.size()])
		_chk(life > 5 and chats > 0, "npc life works")
		say("[TEST] ALL DONE")
		get_tree().quit()
		return
	if mode == "--auto-conn":
		await wait(0.5)
		var data: = {"name": "Тест", "gender": "m", "prof": "mage", "seed": 777}
		data["look"] = main.current._look()
		main.start_new(data)
		await wait(0.8)
		w = main.current
		var gg = w.gen
		var bad: = 0
		var tot: = 0
		for i in 120:
			var cid: = "dg:trial%d:%d" % [i % 7, i] if i % 2 == 0 else "cave_%d_%d" % [i, i * 3]
			var cd: Dictionary = gg.gen_cave(cid, 1.0)
			var W: int = cd["w"]
			var sp: Vector2 = cd["spawn"]
			var seen: PackedByteArray = gg._flood(cd["grid"], W, Vector2i(int(sp.x / 32), int(sp.y / 32)))
			var unreach: = 0
			for c in cd["floor"]:
				if seen[c.y * W + c.x] == 0:
					unreach += 1
			tot += cd["floor"].size()
			if unreach > 0:
				bad += 1
				say("cave %s unreachable %d" % [cid, unreach])
		_chk(bad == 0, "all caves connected (%d floor cells)" % tot)
		say("[TEST] ALL DONE")
		get_tree().quit()
		return
	if mode == "--auto-v33":
		await _v33()
		return
	if mode == "--auto-dev":
		await _devtest()
		return
	if mode == "--auto-cine":
		await _cine()
		return
	if mode == "--auto-aim":
		await _aimtest()
		return
	if mode == "--auto-gallery":
		await _gallery()
		return
	if mode == "--auto-soak":
		await _soak()
		return
	await wait(1.5)
	await snap("menu")
	main.current._open_create()
	await wait(1.0)
	await snap("create")
	main.current.cc["prof"] = "farmer"
	main.current.cc["gender"] = "f"
	main.current._refresh_preview()
	var data: Dictionary = main.current.cc.duplicate()
	data["look"] = main.current._look()
	data["seed"] = 777
	main.start_new(data)
	await wait(1.0)
	w = main.current
	say("world started, pos=%s chunks=%d" % [str(w.player.position), w.chunks.size()])
	await snap("intro")
	w.cutscene.skipping = true
	while w.cutscene.running:
		w.cutscene.skipping = true
		await wait(0.2)
	say("prologue finished")
	close_ui()
	await wait(2.0)
	say("chunks=%d towns=%d npcs=%d" % [w.chunks.size(), w.towns_spawned.size(), get_tree().get_nodes_in_group("npc").size()])
	await snap("start")

	Game.add_item("wood", 30)
	Game.add_item("stone", 30)
	Game.add_item("pickaxe", 1)
	Game.add_item("wool", 5)
	w.quests.on_item()
	w.hud.open_inventory("craft")
	await wait(0.3)
	await snap("craft")
	for r in Db.RECIPES:
		if r["o"] in ["workbench", "campfire"]:
			w.hud._craft(r)
	close_ui()
	say("workbench=%d campfire=%d tut=%s" % [Game.count_item("workbench"), Game.count_item("campfire"), str(Game.state["flags"].get("tut"))])

	var t: Dictionary = w.gen.town(1, 1)
	w.player.position = w.town_center_px(t) + Vector2(0, 32 * 26)
	await wait(1.5)
	w.player.facing = Vector2.RIGHT
	for item in ["workbench", "campfire", "bed", "chest", "torch"]:
		Game.add_item(item, 1)
		_select(item)
		w.player.action_cd = 0
		w.player.action()
		w.player.position += Vector2(0, 40)
		await wait(0.2)
	for n in get_tree().get_nodes_in_group("placed"):
		say("  placed " + str(n.get_meta("p")))
	say("placed=%d home=%s" % [get_tree().get_nodes_in_group("placed").size(), str(Game.state["home"])])

	Game.add_item("wall_wood", 6)
	_select("wall_wood")
	for i in 4:
		w.player.position += Vector2(0, 32)
		w.player.action_cd = 0
		w.player.action()
		await wait(0.1)

	_select("hoe")
	w.player.position += Vector2(80, 0)
	for i in 40:
		var tt: Vector2i = w.player.front_tile()
		if w.can_place(tt, "plot") and w.tile_code(tt.x, tt.y) in [0, 1, 2, 3, 4]:
			break
		w.player.position += Vector2(32, 0)
	await wait(0.3)
	var ft: Vector2i = w.player.front_tile()
	say("hoe tile code=%d can=%s" % [w.tile_code(ft.x, ft.y), str(w.can_place(ft, "plot"))])
	w.player.action_cd = 0
	w.player.action()
	await wait(0.3)
	_select("seed_carrot")
	w.player.action_cd = 0
	w.player.action()
	var plot = w.placed_at(w.player.front_tile())
	say("plot=%s crop=%s" % [str(plot != null), str(plot.get_meta("p")["d"] if plot != null else {})])
	Game.state["time"] = Game.minutes() + 400
	w._update_crops()
	say("stage=%d ctx=%s" % [w.crop_stage(plot.get_meta("p")["d"]), str(w.player.context().get("label", ""))])
	await snap("farm")
	w.player.interact()
	await wait(1.5)
	say("carrots=%d" % Game.count_item("carrot"))

	_select("dagger")
	for k in ["slime", "zombie", "skeleton", "bandit", "bat", "cow", "sheep"]:
		var m = w.spawn_mob(k, w.player.position + Vector2(30, 0), "wild", 1.0)
		await wait(0.1)
		m.take_damage(9999, w.player.position)
	await wait(1.6)
	say("kills=%d level=%d meat=%d wool=%d" % [int(Game.P()["kills"]), int(Game.P()["level"]), Game.count_item("raw_meat"), Game.count_item("wool")])
	for k in ["zombie", "skeleton", "slime", "ghost", "goblin"]:
		w.spawn_mob(k, w.player.position + Vector2(randf_range(80, 160), randf_range(-60, 60)), "wild", 1.0)
	Game.P()["hp"] = 9999.0
	for i in 12:
		w.player.action_cd = 0
		w.player.action()
		await wait(0.15)
	await snap("combat")
	for m in w.mobs():
		m.queue_free()
	Game.P()["hp"] = 99999.0
	var kinds: = ["slime", "bat", "bee", "snake", "eyeball", "ghost", "worm", "flower", "zombie", "skeleton", "bandit", "goblin", "orc", "pumpking", "chicken", "cow", "pig", "sheep", "llama"]
	for i in kinds.size():
		var mm = w.spawn_mob(kinds[i], w.player.position + Vector2(-260 + (i % 7) * 80, -90 + int(i / 7) * 80), "wild", 1.0)
		mm.set_physics_process(false)
	await wait(0.4)
	await snap("bestiary")
	for m in w.mobs():
		m.queue_free()

	var found: = {}
	var p0: Vector2 = w.player.position
	for gy in range(-40, 41):
		for gx in range(-40, 41):
			var tx: = floori(p0.x / 32) + gx * 25
			var ty: = floori(p0.y / 32) + gy * 25
			var b: String = w.gen.biome(tx, ty)
			if not found.has(b):
				found[b] = Vector2(tx * 32, ty * 32)
	say("biomes found: " + str(found.keys()))
	for b in ["desert", "cursed", "beach", "autumn", "forest"]:
		if found.has(b):
			w.player.position = found[b]
			await wait(1.5)
			await snap("biome_" + b)
	w.player.position = p0
	await wait(1.0)

	Game.add_item("bow", 1)
	Game.add_item("arrow", 10)
	_select("bow")
	w.player.action_cd = 0
	w.player.action()
	await wait(0.5)
	Game.add_item("staff", 1)
	_select("staff")
	w.player.action_cd = 0
	w.player.action()
	await wait(0.5)
	say("arrows=%d mp=%d" % [Game.count_item("arrow"), int(Game.P()["mp"])])

	var cow = w.spawn_mob("cow", w.player.position + Vector2(20, 0), "wild", 1.0)
	Game.add_item("carrot", 2)
	_select("carrot")
	w.player.facing = Vector2.RIGHT
	await wait(0.1)
	var ctx: Dictionary = w.player.context()
	say("tame ctx=" + str(ctx.get("label", "")))
	w.player.interact()
	await wait(0.2)
	say("tamed=%d ready=%s" % [Game.state["tamed"].size(), str(cow.ready_to_collect())])
	cow.collect()
	await wait(1.4)
	say("milk=%d" % Game.count_item("milk"))

	w.player.position = w.town_center_px(t) + Vector2(0, 120)
	await wait(2.0)
	var npcs: = get_tree().get_nodes_in_group("npc")
	say("npcs in town=%d" % npcs.size())
	var target = null
	for n in npcs:
		if n.job in ["merchant", "smith", "farmer", "healer", "innkeeper", "hunter"] and n.role == "" and not n.is_child:
			target = n
			break
	w.player.position = target.position + Vector2(0, 30)
	await wait(0.6)
	await snap("town")
	w.hud.open_npc(target)
	await wait(0.6)
	await snap("npc")
	w.hud._gift_pick(target)
	await wait(0.2)
	close_ui()
	w.hud.open_trade(target)
	await wait(0.3)
	await snap("trade")
	close_ui()

	var q = null
	for n in npcs:
		if n.offer != null:
			q = n.offer
			target = n
			break
	if q != null:
		w.quests.accept(q)
		say("quest accepted type=%s title=%s" % [q["type"], q["title"]])
		var aq: Dictionary = w.quests.active()[w.quests.active().size() - 1]
		aq["state"] = "ready"
		if aq["type"] == "gather":
			Game.add_item(aq["item"], int(aq["need"]))
		elif aq["type"] == "deliver":
			aq["state"] = "active"
		var g0: = int(Game.P()["gold"])
		var done: Array = w.quests.turn_in(target)
		say("turn_in=%s gold %d->%d" % [str(done), g0, int(Game.P()["gold"])])
	say("board open")
	w.hud.open_board(t)
	await wait(0.3)
	say("board ok")
	await snap("board")
	close_ui()

	var lover = null
	for n in get_tree().get_nodes_in_group("npc"):
		if n.role == "" and not n.is_child and not n.job in ["king", "queen"]:
			lover = n
			break
	var r: Dictionary = lover.rel()
	r["aff"] = 95
	r["status"] = "dating"
	Game.add_item("ring", 1)
	say("propose")
	w.hud._propose(lover)
	await wait(0.3)
	say("propose started")
	await snap("wedding")
	while w.cutscene.running:
		w.cutscene.skipping = true
		await wait(0.2)
	for i in 6:
		if w.hud.window != null:
			w.hud._close()
	await wait(0.5)
	if is_instance_valid(lover):
		lover.queue_free()
	w.spawn_family()
	say("spouse=%s" % str(Game.state["spouse"].get("name", "")))
	var sp: Dictionary = Game.state["spouse"]
	sp["wed_day"] = Game.day() - 3
	sp["baby_due"] = Game.minutes() - 1
	w._family_morning()
	say("children=%d" % Game.state["children"].size())

	w.enter_cave("cave_test_1")
	await wait(1.0)
	say("cave mode=%s mobs=%d objs=%d" % [w.mode, w.mobs().size(), get_tree().get_nodes_in_group("obj").size()])
	w.cave_data["image"].save_png("/tmp/cave_img.png")
	await snap("cave")
	for n in get_tree().get_nodes_in_group("obj"):
		if n.get_meta("o")["k"] == "loot":
			w.cave_loot(n)
			break
	w.exit_cave()
	await wait(1.0)
	say("after cave mode=%s chunks=%d" % [w.mode, w.chunks.size()])

	w.hud.open_inventory("hero")
	await wait(0.3)
	await snap("hero")
	w.hud.open_inventory("bag")
	await wait(0.2)
	await snap("bag")
	w.hud.open_journal()
	await wait(0.2)
	w.hud.open_map()
	await wait(0.3)
	await snap("map")
	w.hud.open_pause()
	close_ui()

	Game.state["time"] = floor(Game.minutes() / 1440.0) * 1440.0 + 23 * 60
	w.player.position = w.town_center_px(t) + Vector2(0, 32 * 26)
	await wait(2.5)
	await snap("night")

	for i in 6:
		w.player.position += Vector2(1500, 900)
		await wait(0.8)
	say("far chunks=%d pos=%s biome=%s" % [w.chunks.size(), str(w.player.position), w.gen.biome(floori(w.player.position.x / 32), floori(w.player.position.y / 32))])
	await snap("far")

	w.player.take_damage(99999, w.player.position)
	await wait(2.0)
	say("death window=%s" % str(w.hud.window != null))
	close_ui()
	w.respawn()
	await wait(0.5)
	say("respawned dead=%s" % str(w.player.dead))

	w.autosave()
	main.continue_game()
	await wait(1.5)
	w = main.current
	say("reloaded pos=%s spouse=%s inv_wood=%d" % [str(w.player.position), str(Game.state["spouse"].get("name", "")), Game.count_item("wood")])
	main.show_menu()
	await wait(0.5)
	say("ALL DONE")
	get_tree().quit(0)


func _select(id: String) -> void :
	var a: Array = Game.inv()
	for i in a.size():
		if a[i].get("id", "") == id:
			if i >= 8:
				var tmp = a[0]
				a[0] = a[i]
				a[i] = tmp
				i = 0
			Game.P()["sel"] = i
			return
	if Game.add_item(id, 1) > 0:
		a[a.size() - 1] = {"id": id, "c": 1}
	_select(id)

func _press_named(label: String) -> bool:
	for button in _buttons(w.hud.window):
		if button.text.begins_with(label) and not button.disabled:
			button.pressed.emit()
			return true
	return false

func _frontier() -> void:
	const Frontier = preload("res://scripts/frontier.gd")
	const Mods = preload("res://scripts/recipe_mods.gd")
	var data := {"name": "Летописец", "gender": "m", "prof": "warrior", "seed": 771}
	data["look"] = main.current._look()
	main.start_new(data)
	await wait(0.8)
	w = main.current
	await _skip_cut()
	close_ui()
	for id in ["wall_wood", "wall_stone", "wall_brick", "wall_log", "wall_window", "wall_dark", "wall_marble", "wall_plaster", "wall_brick_window", "fence", "fence_stone"]:
		var art := "res://assets/obj/%s.png" % w.sprite_for(id, 1)
		_chk(w.rot_count(id) == 2 and w.sprite_for(id, 0) != w.sprite_for(id, 1) and ResourceLoader.exists(art), "connected side for " + id)
	var capital: Dictionary = w.gen.town(1, 1)
	var spring := Vector2i(int(capital.cx) - 13, int(capital.cy) - 4)
	_chk(w.gen.is_water(spring.x, spring.y), "herbalist spring contains real water")
	_chk(not w.gen.is_water(int(capital.cx) - 19, int(capital.cy) - 2), "herbalist doorway is dry")
	const Town = preload("res://scripts/living_world.gd")
	var market_town := {"rx": 0, "ry": 1}
	var price := Town.price_factor(market_town)
	Town.traded(market_town, 4)
	_chk(Town.price_factor(market_town) > price, "buying moves market price")
	Town.traded(market_town, -4)
	_chk(is_equal_approx(Town.price_factor(market_town), price), "selling restores price")
	var key: String = w.kingdom_key_here()
	Game.P().gold = 100
	w.hud.open_inventory("hero")
	_chk(_press_named("Пограничный совет"), "council reachable from inventory")
	_chk(_press_named("Снарядить"), "muster available")
	_chk(Game.P().gold == 88 and Frontier.campaign(key).army == 23, "muster changes treasury and army")
	Game.state.time += Game.DAY_MIN
	_chk(Frontier.campaign(key).enemy < 24, "daily battle")
	_chk(_press_named("Отправить посла"), "treaty available")
	_chk(Game.P().gold == 64 and Frontier.campaign(key).truce, "paid treaty")
	for chapter in 2:
		_chk(_press_named("Открыть разлом"), "rift portal reachable")
		await wait(0.3)
		_chk(Game.state.cave == Frontier.REALMS[chapter], "correct realm")
		var champion = null
		for mob in w.mobs():
			if mob.kind == Frontier.BOSSES[chapter]:
				champion = mob
		if champion == null:
			say("FAIL missing champion")
			get_tree().quit(1)
			return
		champion.take_damage(999999, w.player.position)
		_chk(Game.state.rift_chapter == chapter + 1, "boss advances narrative")
		w.exit_cave()
		await wait(0.3)
		w.autosave()
		_chk(Game.read_save().rift_chapter == chapter + 1, "chapter persisted")
		Frontier.council(w.hud)
	close_ui()
	var mod := Mods.install(Mods.EXAMPLE, Db.ITEMS, Db.RECIPES)
	_chk(mod.begins_with("Готово"), "sample recipe installed")
	var recovered := []
	Mods.load_all(Db.ITEMS, recovered)
	_chk(recovered.size() > 0 and recovered[0].o == "potion_hp", "recipe survives reload")
	_chk(Mods.recipe({"id":"bad","output":"missing"}, Db.ITEMS).is_empty(), "invalid mod rejected")
	_chk(preload("res://scripts/living_world.gd").season(15) == "Лето", "season transition")
	w.autosave()
	var saved_gold := int(Game.P().gold)
	Game.P().gold += 7
	w.autosave()
	_chk(int(Game.read_save().player.gold) == saved_gold + 7, "latest save committed")
	var broken := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	broken.store_8(0)
	broken.close()
	_chk(Game.load_game() and int(Game.P().gold) == saved_gold, "interrupted write recovers previous hero")
	_chk(int(Game.state.rift_chapter) == 2, "recovered campaign intact")
	say("FRONTIER DONE")
	get_tree().quit()

func _dedicated_guest() -> void:
	Game.new_state({"name": "Путник", "gender": "m", "prof": "hunter", "seed": 128})
	Game.P()["look"] = main.current._look()
	Game.save_game()
	var err := Net.join(OS.get_environment("PEPEL_TEST_SERVER"))
	if not err.is_empty():
		say("FAIL " + err)
		get_tree().quit(1)
		return
	for tick in 160:
		await wait(0.1)
		if Net.world != null and is_instance_valid(Net.world) and Net.world == main.current:
			_chk(int(Game.state.seed) == 7761, "dedicated server owns the world")
			_chk(Game.P().name == "Путник", "dedicated server preserves guest hero")
			Net.world.autosave()
			_chk(int(Game.read_save().seed) == 128, "guest save keeps home world")
			Net.stop()
			say("DEDICATED DONE")
			get_tree().quit()
			return
	say("FAIL dedicated connection timed out")
	get_tree().quit(1)
