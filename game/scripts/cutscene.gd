extends Node



const LpcScript: = preload("res://scripts/lpc.gd")
const TSZ: = 32
const UI: = preload("res://scripts/ui.gd")

var world
var cam: Camera2D
var layer: CanvasLayer
var bar_top: ColorRect
var bar_bot: ColorRect
var sub: Label
var caption: Label
var black: ColorRect
var skip_btn: Button
var actors: Array = []
var skipping: = false
var running: = false
var _old_mod: = Color.WHITE


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS



func _begin() -> void :
	running = true
	skipping = false
	world.hud._set_modal(true)
	world.hud.root.visible = false
	_old_mod = world.canvas_mod.color
	cam = Camera2D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.position = world.player.position
	world.add_child(cam)
	cam.make_current()
	layer = CanvasLayer.new()
	layer.layer = 50
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	var root: = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UI.make_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)
	bar_top = ColorRect.new()
	bar_top.color = Color(0, 0, 0)
	bar_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar_top.offset_bottom = 0
	root.add_child(bar_top)
	bar_bot = ColorRect.new()
	bar_bot.color = Color(0, 0, 0)
	bar_bot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar_bot.offset_top = 0
	root.add_child(bar_bot)
	var tw: = create_tween()
	tw.set_parallel(true)
	tw.tween_property(bar_top, "offset_bottom", 38.0, 0.6)
	tw.tween_property(bar_bot, "offset_top", -38.0, 0.6)
	sub = UI.label("", 12, Color(1, 0.97, 0.9), HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	sub.add_theme_constant_override("outline_size", 4)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sub.offset_top = -36
	sub.offset_left = 40
	sub.offset_right = -40
	root.add_child(sub)
	caption = UI.label("", 18, Color(1, 0.9, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	caption.add_theme_font_override("font", Game.bold_font)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = 60
	caption.offset_right = -60
	caption.modulate.a = 0.0
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(caption)
	skip_btn = UI.button("Пропустить ▶▶", null, func(): skipping = true, Vector2(120, 26), 10)
	skip_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_btn.position = Vector2(-128, 6)
	root.add_child(skip_btn)


func _end() -> void :
	skipping = false
	for a in actors:
		if is_instance_valid(a):
			a.queue_free()
	actors.clear()
	for n in get_tree().get_nodes_in_group("npc"):
		n.visible = true
	world.player.visible = true
	world.canvas_mod.color = _old_mod
	world.camera.make_current()
	world.camera.reset_smoothing()
	if cam != null:
		cam.queue_free()
	if layer != null:
		layer.queue_free()
	world.hud.root.visible = true
	world.hud._set_modal(false)
	running = false


func wait(t: float) -> void :
	if skipping:
		return
	await get_tree().create_timer(t, true, false, true).timeout


func line(text: String, t: float = -1.0) -> void :
	if skipping:
		return
	sub.text = text
	sub.visible_ratio = 0.0
	var tw: = sub.create_tween()
	tw.tween_property(sub, "visible_ratio", 1.0, min(1.2, text.length() * 0.025))
	await wait(t if t > 0 else 1.2 + text.length() * 0.045)
	sub.text = ""



func speak(a: Node2D, who: String, text: String, t: float = -1.0) -> void :
	if skipping:
		return
	var dur: float = t if t > 0 else 1.6 + text.length() * 0.05
	bubble(a, text, dur, true)
	await line("%s: «%s»" % [who, text], dur)


func title_card(text: String, t: float = 3.0) -> void :
	if skipping:
		return
	caption.text = text
	var tw: = caption.create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.7)
	await wait(t)
	var tw2: = caption.create_tween()
	tw2.tween_property(caption, "modulate:a", 0.0, 0.6)
	await wait(0.7)


func fade(to: float, t: float = 0.8) -> void :
	var tw: = black.create_tween()
	tw.tween_property(black, "color:a", to, 0.01 if skipping else t)
	await wait(t)


func cam_to(p: Vector2, t: float = 1.5, zoom: float = 1.0) -> void :
	if skipping:
		cam.position = p
		cam.zoom = Vector2(zoom, zoom)
		return
	var tw: = cam.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cam, "position", p, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "zoom", Vector2(zoom, zoom), t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func tint(c: Color, t: float = 1.5) -> void :
	var tw: = create_tween()
	tw.tween_property(world.canvas_mod, "color", c, 0.01 if skipping else t)


func shake(amount: float, t: float = 0.6) -> void :
	if skipping:
		return
	var tw: = cam.create_tween()
	for i in int(t / 0.05):
		tw.tween_property(cam, "offset", Vector2(randf_range( - amount, amount), randf_range( - amount, amount)), 0.05)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)


func actor(look: Dictionary, pos: Vector2, dir: int = 2, scl: float = 1.0) -> Node2D:
	var a: = Node2D.new()
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	a.position = pos
	var shadow: = Polygon2D.new()
	var pts: = PackedVector2Array()
	for i in 12:
		pts.append(Vector2(cos(i * TAU / 12) * 10, sin(i * TAU / 12) * 4.5 - 1))
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.3)
	a.add_child(shadow)
	var body: = Node2D.new()
	body.set_script(LpcScript)
	body.name = "Body"
	body.scale = Vector2(scl, scl)
	a.add_child(body)
	body.set_look(look)
	body.dir = dir
	world.entities.add_child(a)
	actors.append(a)
	return a


func body_of(a: Node2D) -> Node2D:
	if a.has_node("Body"):
		return a.get_node("Body")
	return a.body


func walk(a: Node2D, to: Vector2, speed: float = 60.0) -> void :
	var b: = body_of(a)
	var d: = to - a.position
	b.set_dir_vec(d)
	if skipping:
		a.position = to
		return
	b.moving = true
	b.walk(true)
	var tw: = a.create_tween()
	tw.tween_property(a, "position", to, d.length() / speed)
	tw.tween_callback( func():
		if is_instance_valid(b):
			b.moving = false
			b.walk(false))


func walk_wait(a: Node2D, to: Vector2, speed: float = 60.0) -> void :
	var d: = (to - a.position).length()
	walk(a, to, speed)
	await wait(d / speed)


func face(a: Node2D, dir: int) -> void :
	body_of(a).dir = dir


func act(a: Node2D, anim: String) -> void :
	body_of(a).play(anim)


func bubble(a: Node2D, text: String, t: float = -1.0, quiet: = false) -> void :
	if skipping and running:
		return
	var holder: = Node2D.new()
	holder.process_mode = Node.PROCESS_MODE_ALWAYS
	holder.z_index = 60
	holder.position = Vector2(0, -74)
	a.add_child(holder)
	var l: = Label.new()
	l.text = text
	l.add_theme_font_override("font", Game.font)
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.06))
	var sb: = UI.box(Color(1, 0.97, 0.9, 0.97), Color(0.35, 0.22, 0.12), 6, 2, 4)
	l.add_theme_stylebox_override("normal", sb)
	l.text = _wrap(text, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(l)
	l.reset_size()
	l.position = Vector2( - l.size.x / 2.0, - l.size.y)
	var tail: = Polygon2D.new()
	tail.polygon = PackedVector2Array([Vector2(-5, -1), Vector2(5, -1), Vector2(0, 7)])
	tail.color = Color(1, 0.97, 0.9)
	holder.add_child(tail)
	holder.scale = Vector2(0.3, 0.3)
	var tw: = holder.create_tween()
	tw.tween_property(holder, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not quiet:
		Game.sfx("page.ogg", -16, 0.3)
	await get_tree().create_timer(t if t > 0 else 1.4 + text.length() * 0.05, true, false, true).timeout
	if is_instance_valid(holder):
		holder.queue_free()


static func _wrap(s: String, n: int) -> String:
	var out: = ""
	var cur: = ""
	for word in s.split(" "):
		if cur.length() + word.length() + 1 > n and cur != "":
			out += cur + "\n"
			cur = word
		else:
			cur = word if cur == "" else cur + " " + word
	return out + cur


func smoke(p: Vector2, col: Color = Color(0.5, 0.3, 0.7), scl: float = 1.4) -> void :
	var a: AnimatedSprite2D = world.fx(p, "res://assets/fx/smoke.png", 50, 47, 19, 24.0, Vector2(scl, scl), col)
	a.process_mode = Node.PROCESS_MODE_ALWAYS


func sparkle(p: Vector2, col: Color) -> void :
	var a: AnimatedSprite2D = world.fx(p, "res://assets/fx/heal.png", 64, 64, 6, 10.0, Vector2(1.4, 1.4), col)
	a.process_mode = Node.PROCESS_MODE_ALWAYS


func hearts(a: Node2D) -> void :
	var p: = CPUParticles2D.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.position = Vector2(0, -40)
	p.amount = 10
	p.lifetime = 1.5
	p.one_shot = false
	p.direction = Vector2(0, -1)
	p.spread = 40.0
	p.gravity = Vector2(0, -20)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 25.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 4.0
	p.color = Color(1, 0.4, 0.6)
	a.add_child(p)


func look_like_player(child: bool = false) -> Dictionary:
	var l: Dictionary = Game.P()["look"].duplicate()
	if child:
		var rng: = RandomNumberGenerator.new()
		rng.seed = 3
		var c: = LpcScript.random_look(rng, Game.P()["gender"], "child", true)
		c["skin"] = l.get("skin", "ffffff")
		c["hair_col"] = l.get("hair_col", "5a3a22")
		c["torso_col"] = "a05a20"
		return c
	return l


static func villager(seed_v: int, g: String = "", job: String = "villager") -> Dictionary:
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed_v
	if g == "":
		g = "f" if rng.randf() < 0.5 else "m"
	return LpcScript.random_look(rng, g, job, false)



func prologue() -> void :
	_begin()
	var t: Dictionary = world.gen.town(1, 1)
	var C: Vector2 = world.town_center_px(t)
	world._update_towns()
	for n in get_tree().get_nodes_in_group("npc"):
		n.visible = false
	world.player.visible = false
	black.color.a = 1.0
	Game.music("menu.mp3")
	await title_card("Двенадцать лет назад", 2.2)
	await title_card("Столица %s.\nПраздник урожая." % t["name"], 2.4)
	tint(Color(1.0, 0.78, 0.6), 0.01)
	cam.position = C + Vector2(0, -250)

	var stage: = C + Vector2(0, 10)
	var king: = actor(villager(11, "m", "king"), C + Vector2(-20, -30), 2)
	var queen: = actor(villager(12, "f", "queen"), C + Vector2(20, -30), 2)
	var guard: = actor(villager(13, "m", "guard"), C + Vector2(-90, -24), 2)
	var guard2: = actor(villager(14, "f", "guard"), C + Vector2(90, -24), 2)
	var crowd: Array = []
	for i in 9:
		var pos: = stage + Vector2(-150 + (i % 5) * 72 + (18 if i >= 5 else 0), 40 + int(i / 5) * 26)
		crowd.append(actor(villager(100 + i), pos, 0))
	var mother: = actor(villager(77, "f"), stage + Vector2(220, 44), 0)
	var kid: = actor(look_like_player(true), stage + Vector2(246, 50), 0, 0.95)
	await fade(0.0, 1.2)
	cam_to(stage + Vector2(0, -10), 3.0)
	await wait(2.6)
	await bubble(king, "Народ %s! Десять лет мира и щедрых урожаев!" % t["kingdom"])
	await bubble(crowd[2], "Слава королю!", 1.0)
	await bubble(crowd[6], "Слава королеве!", 1.0)
	cam_to(stage + Vector2(200, 20), 1.5)
	await wait(1.0)
	await bubble(kid, "Мама, смотри! Огни!", 1.6)
	sparkle(stage + Vector2(140, -120), Color(1, 0.7, 0.3))
	Game.sfx("boom.ogg", -12, 0.4)
	await wait(0.4)
	sparkle(stage + Vector2(260, -100), Color(0.6, 0.8, 1))
	await bubble(mother, "Красиво, правда? Держись рядом, малыш.", 2.0)

	cam_to(stage + Vector2(0, 0), 1.2)
	Game.music("")
	Game.sfx("boom.ogg", 0, 0.1)
	shake(6, 0.8)
	tint(Color(0.45, 0.2, 0.35), 1.6)
	await line("Небо почернело за одно мгновение...", 2.2)
	Game.music("night.ogg")
	smoke(stage + Vector2(0, 4), Color(0.4, 0.1, 0.5), 2.2)
	Game.sfx("boss.ogg", -2)
	var necro_look: = {"body": "body_sk", "head": "head_sk", "hat": "wizard"}
	var necro: = actor(necro_look, stage + Vector2(0, 4), 2, 1.1)
	for c in crowd:
		face(c, 2)
	await wait(0.6)
	await bubble(necro, "Десять лет мира... Как трогательно.")
	await bubble(necro, "Ваши мёртвые не спят, король. Они ждут МЕНЯ.")
	await bubble(king, "Стража! Схватить его!", 1.4)
	walk(guard, necro.position + Vector2(-26, -6), 90)
	await wait(0.7)
	act(guard, "thrust")
	await wait(0.3)
	act(necro, "spellcast")
	smoke(guard.position + Vector2(0, -20), Color(0.6, 0.2, 0.8), 1.0)
	Game.sfx("fire.ogg", -4)
	await wait(0.3)
	act(guard, "hurt")
	Game.sfx("phurt.ogg", -4)
	await wait(0.8)
	await bubble(necro, "ВОССТАНЬТЕ!", 1.2)
	shake(8, 1.0)
	var zl: Dictionary = Db.MOBS["zombie"]["look"]
	var sl: Dictionary = Db.MOBS["skeleton"]["look"]
	var zombies: Array = []
	var spots: = [Vector2(-170, 130), Vector2(-60, 150), Vector2(70, 140), Vector2(170, 120), Vector2(-120, 210), Vector2(120, 200)]
	for i in spots.size():
		var sp: Vector2 = stage + spots[i]
		smoke(sp, Color(0.35, 0.45, 0.3), 1.2)
		zombies.append(actor(zl if i % 2 == 0 else sl, sp, 0))
		Game.sfx("moan%d.mp3" % (i % 3 + 1), -10, 0.2)
		await wait(0.18)
	await line("Из земли поднялись мертвецы.", 1.6)
	for i in crowd.size():
		var c2: Node2D = crowd[i]
		var away: = c2.position + Vector2((-1 if i % 2 == 0 else 1) * 400, randf_range(-200, -60))
		walk(c2, away, 120)
	walk(king, C + Vector2(-20, -140), 70)
	walk(queen, C + Vector2(20, -140), 70)
	for i in zombies.size():
		walk(zombies[i], crowd[i].position + Vector2(0, 60), 35)
	Game.sfx("phurt.ogg", -6)
	await wait(1.2)
	cam_to(mother.position + Vector2(0, -10), 1.0, 1.15)
	face(mother, 1)
	face(kid, 1)
	await bubble(mother, "Беги! Беги к лесу и не оглядывайся!", 1.8)
	await bubble(kid, "Мама!..", 1.0)
	walk(kid, kid.position + Vector2(40, 420), 110)
	walk(zombies[3], mother.position + Vector2(-20, 0), 40)
	act(mother, "slash")
	await wait(0.8)
	cam_to(kid.position + Vector2(40, 260), 3.0, 1.0)
	await wait(2.2)
	await fade(1.0, 1.4)
	tint(_old_mod, 0.01)
	await title_card("В ту ночь пала столица.\nМёртвые заполнили королевства.", 3.0)
	await title_card("Прошло двенадцать лет.\nВыжившие отстроили города и научились давать отпор.", 3.2)
	await title_card("А ты вырос%s.\n\n%s возвращается домой." % ["ла" if Game.P()["gender"] == "f" else "", Game.P()["name"]], 3.0)
	skipping = false
	_end()
	black.color.a = 0.0
	Game.music("chip_day.ogg")
	world.hud.banner(str(t["name"]), "Столица королевства " + str(t["kingdom"]) + " · 12 лет спустя")
	world.quests.start_tutorial_quiet()



func king_audience(king) -> void :
	_begin()
	var p: Vector2 = world.player.position
	cam_to((p + king.position) / 2.0 + Vector2(0, -20), 1.0, 1.2)
	await wait(1.0)
	var P: Dictionary = Game.P()
	var kn: String = king.town.get("kingdom", "")
	await bubble(king, "Подойди ближе, %s." % P["name"])
	await bubble(king, "Двенадцать лет назад некромант забрал у нас всё. Мы до сих пор отбиваемся от его мертвецов.")
	await bubble(world.player, "Я помню ту ночь. Я была там." if P["gender"] == "f" else "Я помню ту ночь. Я был там.")
	await bubble(king, "Тогда ты знаешь цену покоя. Помогай людям %s — охоться на нежить, зачищай логова." % kn)
	await bubble(king, "Докажи верность — и станешь рыцарем короны.")
	skipping = false
	_end()



func dress_wedding(look: Dictionary, g: String) -> Dictionary:
	var l: Dictionary = look.duplicate()
	var it: Dictionary = Db.item("g_wedding_dress" if g == "f" else "g_tuxedo")
	var of: Dictionary = it.get("outfit", {}).get(g, {})
	for k in of.keys():
		l[k] = of[k]
	l.erase("cape")
	if g == "f":
		l["hat"] = "tiara"
		l["hat_col"] = ""
		l["veil"] = true
	else:
		l.erase("hat")
		l.erase("veil")
	return l


func _flower_dot(parent: Node, p: Vector2, r: float, c: Color) -> Polygon2D:
	var d: = Polygon2D.new()
	var pts: = PackedVector2Array()
	for i in 8:
		pts.append(Vector2(cos(i * TAU / 8), sin(i * TAU / 8)) * r)
	d.polygon = pts
	d.color = c
	d.position = p
	parent.add_child(d)
	return d


func _wedding_arch(root: Node2D, spot: Vector2) -> Node2D:
	var arch: = Node2D.new()
	arch.z_index = 2
	arch.position = spot + Vector2(0, -6)
	root.add_child(arch)
	for side in [-1, 1]:
		var pole: = Polygon2D.new()
		pole.polygon = PackedVector2Array([Vector2(-2, -50), Vector2(2, -50), Vector2(2, 8), Vector2(-2, 8)])
		pole.color = Color(0.95, 0.95, 0.92)
		pole.position = Vector2(side * 36, 0)
		arch.add_child(pole)
	var cols: = [Color(1, 0.75, 0.85), Color(1, 1, 1), Color(1, 0.55, 0.7), Color(0.85, 1, 0.8)]
	for i in 28:
		var a: = PI + PI * i / 27.0
		var pp: = Vector2(cos(a) * 36, -50 + sin(a) * 26)
		_flower_dot(arch, pp + Vector2(randf_range(-2, 2), randf_range(-2, 2)), randf_range(3, 4.5), cols[i % 4])
	for side in [-1, 1]:
		for k in 8:
			_flower_dot(arch, Vector2(side * 36 + randf_range(-3, 3), -46 + k * 7), 3, cols[(k + 1) % 4])
	return arch


func _wedding_set(spot: Vector2, with_carpet: bool = true) -> Node2D:
	var root: = Node2D.new()
	root.z_index = -1
	world.add_child(root)
	if not with_carpet:
		var arch0: = _wedding_arch(root, spot)
		var cols0: = [Color(1, 0.75, 0.85), Color(1, 1, 1), Color(1, 0.55, 0.7), Color(0.85, 1, 0.8)]
		for i in 30:
			_flower_dot(root, spot + Vector2(randf_range(-12, 12), randf_range(-10, 250)), 1.6, cols0[i % 4])
		arch0.z_index = 2
		return root

	var carpet: = Polygon2D.new()
	carpet.polygon = PackedVector2Array([Vector2(-14, -30), Vector2(14, -30), Vector2(14, 190), Vector2(-14, 190)])
	carpet.color = Color(0.72, 0.12, 0.18)
	carpet.position = spot
	root.add_child(carpet)
	var edge: = Polygon2D.new()
	edge.polygon = PackedVector2Array([Vector2(-16, -30), Vector2(16, -30), Vector2(16, 190), Vector2(-16, 190)])
	edge.color = Color(0.95, 0.8, 0.3)
	edge.position = spot
	root.add_child(edge)
	root.move_child(edge, 0)
	_wedding_arch(root, spot)
	var cols: = [Color(1, 0.75, 0.85), Color(1, 1, 1), Color(1, 0.55, 0.7), Color(0.85, 1, 0.8)]

	for i in 40:
		_flower_dot(root, spot + Vector2(randf_range(-12, 12), randf_range(-20, 185)), 1.6, cols[i % 4])
	return root



func wedding(npc) -> void :
	_begin()
	var nd: Dictionary = {}
	if npc is Dictionary:
		nd = npc
	else:
		nd = {"name": npc.npc_name, "gender": npc.gender, "look": npc.look, "town": npc.town}
	var tc: Dictionary = nd.get("town", {})
	var in_church: bool = world.mode == "house" and str(world.house_data.get("kind", "")) == "church"
	var spot: Vector2 = world.player.position + Vector2(0, -10)
	if in_church:
		spot = world.house_node.position + Vector2(8 * TSZ, 5 * TSZ + 2)
	elif not tc.is_empty():
		spot = world.town_center_px(tc) + (Vector2(0, 14) if tc.get("capital", false) else Vector2(60, 30))
	world.player.visible = false
	for n in get_tree().get_nodes_in_group("npc"):
		n.visible = false
	var set_root: = _wedding_set(spot, not in_church)
	var pg: String = Game.P()["gender"]
	var ng: String = nd["gender"]
	var me: = actor(dress_wedding(look_like_player(), pg), spot + Vector2(-16, -14), 0)
	var partner: = actor(dress_wedding(nd["look"], ng), spot + Vector2(0, 250 if in_church else 175), 0)
	var pl: = villager(501, "m", "elder")
	if in_church:
		pl = villager(501, "m", "priest")
	var priest: = actor(pl, spot + Vector2(0, -60 if in_church else -52), 2)
	var guests: Array = []
	for i in 12:
		var side: = -1.0 if i < 6 else 1.0
		var k: = i % 6
		var gl: = villager(600 + i, "f" if i % 2 == 1 else "m")
		if i % 3 == 0:
			gl = dress_wedding(gl, "f" if i % 2 == 0 else "m")
			gl.erase("veil")
			gl.erase("hat")
			if gl.has("torso_col") and str(gl["torso_col"]) == "ffffff":
				gl["torso_col"] = ["e8a0c0", "a0c0e8", "c0e8a0"][i % 3]
				gl["legs_col"] = gl["torso_col"]
		var gp: = spot + Vector2(side * (40 + (k % 2) * 28), 34 + (k / 2) * 34)
		if in_church:

			gp = world.house_node.position + Vector2((4.5 + (k % 2) * 1.8 if side < 0 else 9.7 + (k % 2) * 1.8) * TSZ, (6 + (k / 2) * 2) * TSZ + 20)
		guests.append(actor(gl, gp, (3 if side < 0 else 1) if not in_church else 0))
	tint(Color(1, 0.9, 0.8), 1.0)
	cam_to(spot + Vector2(0, 70), 0.01, 1.25)
	await line("Звонят колокола. Весь город собрался в церкви." if in_church else "Звонят колокола. Весь город собрался на свадьбу.", 2.2)
	var sp_name: String = nd["name"]
	var who_dress: String = "%s в белом платье и фате" % sp_name if ng == "f" else "%s в строгом смокинге" % sp_name
	await line("По дорожке из лепестков идёт %s." % who_dress, 2.2)
	cam_to(spot + Vector2(0, -26 if in_church else 4), 4.2, 1.35)
	await walk_wait(partner, spot + Vector2(16, -14), 40.0)
	face(partner, 0)
	for g in guests:
		face(g, 0)
	await bubble(guests[2], "Какая красота!", 1.2)
	await bubble(guests[8], "Ах, я сейчас заплачу…", 1.2)
	await speak(priest, "Священник", "Дорогие гости! Сегодня мы соединяем два сердца.")
	await speak(priest, "Священник", "%s, берёшь ли ты %s в спутники жизни — в радости и в горе, в мире и в битве?" % [Game.P()["name"], sp_name])
	face(me, 3)
	await speak(me, str(Game.P()["name"]), "Да. Беру.", 1.4)
	await speak(priest, "Священник", "%s, берёшь ли ты %s?" % [sp_name, Game.P()["name"]])
	face(partner, 1)
	await speak(partner, sp_name, "Да! Тысячу раз да!", 1.6)
	await line("Обмен кольцами.", 1.4)
	sparkle(spot + Vector2(-8, -24), Color(1, 0.85, 0.3))
	Game.sfx("coin.ogg", -6)
	await wait(0.6)
	sparkle(spot + Vector2(8, -24), Color(1, 0.85, 0.3))
	Game.sfx("coin.ogg", -6)
	await wait(0.6)
	await speak(priest, "Священник", "Объявляю вас мужем и женой!", 2.0)

	var tw: = create_tween().set_parallel()
	tw.tween_property(me, "position", spot + Vector2(-7, -14), 0.5)
	tw.tween_property(partner, "position", spot + Vector2(7, -14), 0.5)
	await tw.finished
	await line("Поцелуй!", 1.0)
	hearts(me)
	hearts(partner)
	await bubble(guests[1], "Горько! Горько!", 1.0)
	for g in guests:
		act(g, "spellcast")
	for i in 8:
		sparkle(spot + Vector2(randf_range(-120, 120), randf_range(-110, -30)), Color.from_hsv(randf(), 0.6, 1.0))
		Game.sfx("boom.ogg", -14, 0.4)
		await wait(0.3)

	var bride: Node2D = partner if ng == "f" else (me if pg == "f" else partner)
	face(bride, 2)
	await bubble(bride, "Ловите букет!", 1.0)
	var bq: = Node2D.new()
	bq.z_index = 6
	bq.position = bride.position + Vector2(0, -30)
	world.add_child(bq)
	for i in 7:
		_flower_dot(bq, Vector2(cos(i) * 3, sin(i * 1.7) * 3), 2.6, [Color(1, 1, 1), Color(1, 0.7, 0.85)][i % 2])
	var catcher: Node2D = guests[9]
	var start: Vector2 = bq.position
	var endp: Vector2 = catcher.position + Vector2(0, -26)
	var tb: = create_tween()
	tb.tween_method( func(t: float): bq.position = start.lerp(endp, t) + Vector2(0, -70 * sin(t * PI));bq.rotation = t * 9.0, 0.0, 1.0, 1.2)
	await tb.finished
	act(catcher, "spellcast")
	sparkle(endp, Color(1, 0.8, 0.9))
	await bubble(catcher, "Поймала! Значит, следующая свадьба — моя!", 1.6)
	bq.queue_free()
	await bubble(guests[4], "Совет да любовь!", 1.2)
	await wait(0.8)
	await fade(1.0, 1.0)
	set_root.queue_free()
	await title_card("%s переезжает в ваш дом. ♥" % sp_name, 2.4)
	skipping = false
	_end()
	black.color.a = 0.0



func birth(child: Dictionary) -> void :
	_begin()
	var home: Vector2 = Vector2(int(Game.state["home"][0]) * 32 + 16, int(Game.state["home"][1]) * 32 + 70) if Game.state["home"].size() == 2 else world.player.position
	var sp: Dictionary = Game.state["spouse"]
	for n in get_tree().get_nodes_in_group("family"):
		n.visible = false
	world.player.visible = false
	var me: = actor(look_like_player(), home + Vector2(-24, 0), 3)
	var parent: = actor(sp.get("look", {}), home + Vector2(20, 0), 1)
	var baby: = actor(child["look"], home + Vector2(20, 22), 0, 0.7)
	cam_to(home + Vector2(0, -10), 1.0, 1.3)
	await line("Утро. В доме тихо и пахнет свежим хлебом.", 2.0)
	await bubble(parent, "Иди сюда... Познакомься.")
	await bubble(parent, "Это %s. Наш%s малыш." % [child["name"], "а" if child["gender"] == "f" else ""])
	hearts(baby)
	await bubble(me, "Привет, %s. Добро пожаловать в мир." % child["name"])
	await wait(1.4)
	skipping = false
	_end()
	for n in get_tree().get_nodes_in_group("family"):
		n.visible = true
