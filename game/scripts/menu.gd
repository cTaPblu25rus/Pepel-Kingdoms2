extends Control


const UI: = preload("res://scripts/ui.gd")
const WorldGen: = preload("res://scripts/worldgen.gd")
const LpcScript: = preload("res://scripts/lpc.gd")

var main
var t: = 0.0
var letters: Array = []
var panel: Control = null
var buttons_box: VBoxContainer
var title_box: Control

var cc: = {"name": "", "gender": "m", "hair": 1, "hair_col": 1, "skin": 1, "cloth": 1, "prof": "warrior", "seed": 0}
var preview: Node2D
var prof_label: Label
var name_edit: LineEdit
var prof_btns: Dictionary = {}
var preview_t: = 0.0


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.make_theme()
	Game.music("chip_menu.ogg")
	_build_background()
	_build_title()
	_build_buttons()
	Ya.loading_ready()
	var emb: = CPUParticles2D.new()
	emb.amount = 40
	emb.lifetime = 6.0
	emb.position = Vector2(320, 380)
	emb.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emb.emission_rect_extents = Vector2(420, 10)
	emb.direction = Vector2(0, -1)
	emb.spread = 25.0
	emb.gravity = Vector2(0, -6)
	emb.initial_velocity_min = 15.0
	emb.initial_velocity_max = 40.0
	emb.scale_amount_min = 1.0
	emb.scale_amount_max = 2.5
	var gr: = Gradient.new()
	gr.set_color(0, Color(1, 0.7, 0.3, 0.0))
	gr.add_point(0.2, Color(1, 0.75, 0.35, 0.9))
	gr.set_color(1, Color(1, 0.3, 0.1, 0.0))
	emb.color_ramp = gr
	add_child(emb)


func vp() -> Vector2:
	return get_viewport().get_visible_rect().size



func _build_background() -> void :
	var panorama := TextureRect.new()
	panorama.texture = preload("res://assets/chronicle/citadel.svg")
	panorama.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panorama.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	panorama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panorama)
	panorama.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: = ColorRect.new()
	shade.color = Color(0.05, 0.0, 0.1, 0.18)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var vign: = TextureRect.new()
	var gt: = GradientTexture2D.new()
	var g2: = Gradient.new()
	g2.set_color(0, Color(0, 0, 0, 0))
	g2.set_color(1, Color(0, 0, 0, 0.75))
	gt.gradient = g2
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.1, 0.5)
	vign.texture = gt
	vign.stretch_mode = TextureRect.STRETCH_SCALE
	vign.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vign)


func _build_title() -> void :
	title_box = Control.new()
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_box)
	var text: = "ПЕПЕЛ И ЧАРЫ II"
	var x: = 0.0
	for ch in text:
		var l: = Label.new()
		l.text = ch
		l.add_theme_font_override("font", Game.title_font)
		l.add_theme_font_size_override("font_size", 38)
		l.add_theme_color_override("font_color", Color(1, 0.78, 0.35))
		l.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.12))
		l.add_theme_constant_override("outline_size", 9)
		l.position = Vector2(x, 0)
		title_box.add_child(l)
		letters.append(l)
		x += 22.0 if ch != " " else 12.0
	title_box.set_meta("w", x)
	var sub: = UI.label("КОРОЛЕВСТВА  ·  ПЕПЕЛЬНЫЙ РУБЕЖ" + ("   [DEV]" if OS.has_feature("dev") or "--dev" in OS.get_cmdline_user_args() else ""), 14, Color(0.85, 0.75, 1), HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_font_override("font", Game.bold_font)
	sub.add_theme_color_override("font_outline_color", Color(0.15, 0.05, 0.25))
	sub.add_theme_constant_override("outline_size", 6)
	sub.position = Vector2(0, 46)
	sub.size = Vector2(x, 20)
	title_box.add_child(sub)


func _build_buttons() -> void :
	buttons_box = VBoxContainer.new()
	buttons_box.add_theme_constant_override("separation", 7)
	add_child(buttons_box)
	var items: Array = []
	if Game.has_save():
		items.append(["Продолжить", "ui_sword", func(): main.continue_game()])
	items.append(["Новая игра", "ui_crown", func(): _open_create()])
	if not OS.has_feature("web"):
		items.append(["Играть вместе", "ui_talk", func(): _open_coop()])
	items.append(["Настройки", "ui_settings", func(): _open_settings()])
	items.append(["Об игре", "ui_book", func(): _open_about()])
	var i: = 0
	for it in items:
		var b: = UI.button(it[0], load("res://assets/ui/%s.png" % it[1]), it[2], Vector2(200, 36), 14)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		buttons_box.add_child(b)
		b.modulate.a = 0.0
		var tw: = b.create_tween()
		tw.tween_interval(0.25 + i * 0.1)
		tw.tween_property(b, "modulate:a", 1.0, 0.3)
		i += 1


func _process(delta: float) -> void :
	t += delta
	var s: = vp()
	var tw: float = title_box.get_meta("w")
	title_box.position = Vector2((s.x - tw) / 2.0, 18 if panel == null else -200)
	title_box.visible = panel == null
	for i in letters.size():
		letters[i].position.y = sin(t * 1.5 + i * 0.35) * 0.8
		letters[i].modulate = Color(1, 1, 1).lerp(Color(1, 0.85, 0.6), (sin(t * 3.0 + i * 0.6) + 1.0) / 2.0)
	buttons_box.position = Vector2((s.x - 200) / 2.0, 108)
	buttons_box.visible = panel == null
	if preview != null and is_instance_valid(preview):
		preview_t += delta
		if preview_t > 2.2:
			preview_t = 0.0
			var pd: Dictionary = Db.PROFESSIONS[cc["prof"]]
			var a: String = {"melee": "slash", "bow": "shoot", "staff": "spellcast"}[pd["attack"]]
			if randf() < 0.5:
				preview.play(a)
			else:
				preview.dir = (preview.dir + 1) % 4
		preview.moving = true


func _close_panel() -> void :
	if panel != null:
		panel.queue_free()
		panel = null
		preview = null


func _panel(title: String, w: float, h: float) -> VBoxContainer:
	_close_panel()
	var s: = vp()
	panel = PanelContainer.new()
	panel.size = Vector2(min(w, s.x - 12), min(h, s.y - 10))
	panel.position = (s - panel.size) / 2.0
	add_child(panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var top: = HBoxContainer.new()
	v.add_child(top)
	var tl: = UI.title(title, 17)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	top.add_child(UI.button("✕", null, _close_panel, Vector2(30, 26)))
	UI.pop_in(panel)
	return v



func _look() -> Dictionary:
	var rng: = RandomNumberGenerator.new()
	rng.seed = 1
	var fem: bool = cc["gender"] == "f"
	var hairs_f: = ["hair_long", "hair_bob", "hair_pixie", "hair_curly", "hair_bangs", "hair_messy"]
	var hairs_m: = ["hair_plain", "hair_messy", "hair_buzz", "hair_bangs", "hair_long", "hair_curly"]
	var hl: Array = hairs_f if fem else hairs_m
	var l: = {
		"body": "body_f" if fem else "body_m", "head": "head_f" if fem else "head_m", 
		"skin": Db.SKINS[int(cc["skin"]) % Db.SKINS.size()], 
		"hair": hl[int(cc["hair"]) % hl.size()], "hair_col": Db.HAIR_COLORS[int(cc["hair_col"]) % Db.HAIR_COLORS.size()], 
		"torso": "tunic_f" if fem else "shirt_m", "torso_col": Db.CLOTH_COLORS[int(cc["cloth"]) % Db.CLOTH_COLORS.size()], 
		"legs": "pants_f" if fem else "pants_m", "legs_col": "4a3a2a", 
		"feet": "boots_f" if fem else "boots_m", "feet_col": "6a4a30", 
	}
	match cc["prof"]:
		"mage", "warlock", "elementalist":
			l["hat"] = "wizard"
			l["torso"] = "robe_f"
			l["torso_col"] = {"mage": "3a4fa0", "warlock": "2a1a3a", "elementalist": "a03a2a"}[cc["prof"]]
		"cleric", "druid", "scholar", "alchemist":
			l["torso"] = "robe_f"
			l["torso_col"] = {"cleric": "e8e2d0", "druid": "3f6a35", "scholar": "6a4a30", "alchemist": "4a7a5a"}[cc["prof"]]
			if cc["prof"] in ["cleric", "druid"]:
				l["hat"] = "hood"
				l["hat_col"] = l["torso_col"]
		"paladin", "knight", "berserker", "mercenary", "ranger", "rogue", "lumberjack", "miner", "tamer":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
		"hunter":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
		"warrior", "_":
			l["torso"] = "leather_f" if fem else "leather_m"
			l["torso_col"] = ""
	return l


func _refresh_preview() -> void :
	if preview == null:
		return
	var l: = _look()
	var pd: Dictionary = Db.PROFESSIONS[cc["prof"]]
	l["weapon"] = {"melee": "dagger", "bow": "bow", "staff": "staff"}[pd["attack"]]
	var d: int = preview.dir
	preview.set_look(l)
	preview.dir = d
	prof_label.text = "%s\n%s" % [pd["n"], pd["d"]]
	for k in prof_btns.keys():
		var b: Button = prof_btns[k]
		b.add_theme_stylebox_override("normal", UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6) if k == cc["prof"] else UI.box(Color(0.22, 0.15, 0.3, 0.95), Color(0.45, 0.34, 0.62), 6, 2, 6))


func _random_name() -> void :
	var lst: Array = Db.FEMALE_NAMES if cc["gender"] == "f" else Db.MALE_NAMES
	cc["name"] = lst[randi() % lst.size()]
	if name_edit != null:
		name_edit.text = cc["name"]


func _open_create() -> void :
	cc["seed"] = randi() % 999999
	if cc["name"] == "":
		_random_name()
	var v: = _panel("Создание героя", 620, 350)
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)

	var left: = VBoxContainer.new()
	h.add_child(left)
	var frame: = PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.18, 0.28, 0.18, 0.95), UI.GOLD, 10, 2, 0))
	frame.custom_minimum_size = Vector2(150, 190)
	left.add_child(frame)
	var holder: = Control.new()
	frame.add_child(holder)
	var plat: = ColorRect.new()
	plat.color = Color(0, 0, 0, 0.25)
	plat.position = Vector2(40, 165)
	plat.size = Vector2(70, 8)
	holder.add_child(plat)
	preview = Node2D.new()
	preview.set_script(LpcScript)
	preview.position = Vector2(75, 172)
	preview.scale = Vector2(3, 3)
	holder.add_child(preview)
	var rot: = HBoxContainer.new()
	rot.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(rot)
	rot.add_child(UI.button("◀", null, func(): preview.dir = (preview.dir + 3) % 4, Vector2(40, 26)))
	rot.add_child(UI.button("▶", null, func(): preview.dir = (preview.dir + 1) % 4, Vector2(40, 26)))

	var sc: = ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var right: = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 5)
	sc.add_child(right)
	var nh: = HBoxContainer.new()
	right.add_child(nh)
	nh.add_child(UI.label("Имя", 11))
	name_edit = LineEdit.new()
	name_edit.text = cc["name"]
	name_edit.max_length = 16
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect( func(s): cc["name"] = s)
	nh.add_child(name_edit)
	nh.add_child(UI.button("Случайно", null, _random_name, Vector2(80, 28), 10))
	var gh: = HBoxContainer.new()
	right.add_child(gh)
	gh.add_child(UI.button("Мужчина", null, func():
		cc["gender"] = "m"
		_refresh_preview(), Vector2(110, 28)))
	gh.add_child(UI.button("Женщина", null, func():
		cc["gender"] = "f"
		_refresh_preview(), Vector2(110, 28)))
	right.add_child(_cycler("Причёска", "hair", 6))
	right.add_child(_swatches("Цвет волос", "hair_col", Db.HAIR_COLORS))
	right.add_child(_swatches("Кожа", "skin", Db.SKINS))
	right.add_child(_swatches("Одежда", "cloth", Db.CLOTH_COLORS))
	right.add_child(UI.label("Профессия", 12, UI.GOLD))
	var gsc: = ScrollContainer.new()
	gsc.custom_minimum_size = Vector2(372, 108)
	gsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(gsc)
	var grid: = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	gsc.add_child(grid)
	prof_btns.clear()
	for k in Db.PROFESSIONS.keys():
		var pd: Dictionary = Db.PROFESSIONS[k]
		var b: = UI.button(pd["n"], load(pd["icon"]), func():
			cc["prof"] = k
			_refresh_preview(), Vector2(118, 32), 10)
		grid.add_child(b)
		prof_btns[k] = b
	prof_label = UI.label("", 10, Color(0.9, 0.85, 1))
	prof_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prof_label.custom_minimum_size = Vector2(330, 40)
	right.add_child(prof_label)
	var start: = UI.button("Начать путь", load("res://assets/ui/ui_crown.png"), func():
		var data: = cc.duplicate()
		if str(data["name"]).strip_edges() == "":
			data["name"] = "Странник"
		data["look"] = _look()
		main.start_new(data), Vector2(0, 36), 15)
	right.add_child(start)
	_refresh_preview()


func _cycler(lbl: String, key: String, n: int) -> HBoxContainer:
	var h: = HBoxContainer.new()
	var l: = UI.label(lbl, 11)
	l.custom_minimum_size = Vector2(90, 0)
	h.add_child(l)
	var val: = UI.label("%d / %d" % [int(cc[key]) % n + 1, n], 11, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	val.custom_minimum_size = Vector2(60, 0)
	h.add_child(UI.button("◀", null, func():
		cc[key] = (int(cc[key]) + n - 1) % n
		val.text = "%d / %d" % [int(cc[key]) + 1, n]
		_refresh_preview(), Vector2(34, 26)))
	h.add_child(val)
	h.add_child(UI.button("▶", null, func():
		cc[key] = (int(cc[key]) + 1) % n
		val.text = "%d / %d" % [int(cc[key]) + 1, n]
		_refresh_preview(), Vector2(34, 26)))
	return h


func _swatches(lbl: String, key: String, cols: Array) -> HBoxContainer:
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 3)
	var l: = UI.label(lbl, 11)
	l.custom_minimum_size = Vector2(90, 0)
	h.add_child(l)
	for i in cols.size():
		var b: = Button.new()
		b.custom_minimum_size = Vector2(24, 24)
		b.focus_mode = Control.FOCUS_NONE
		var col: = Color.html("#" + str(cols[i]))
		b.add_theme_stylebox_override("normal", UI.box(col, Color(0, 0, 0, 0.6), 12, 2, 0))
		b.add_theme_stylebox_override("hover", UI.box(col, UI.GOLD, 12, 2, 0))
		b.add_theme_stylebox_override("pressed", UI.box(col, Color.WHITE, 12, 3, 0))
		b.pressed.connect( func():
			cc[key] = i
			UI.press_anim(b)
			_refresh_preview())
		h.add_child(b)
	return h



func _open_settings() -> void :
	var v: = _panel("Настройки", 360, 310)
	for s in [["Музыка", "music", 0.0, 1.0], ["Звуки", "sfx", 0.0, 1.0], ["Размер джойстика", "joy", 0.7, 1.5]]:
		v.add_child(UI.label(s[0], 11))
		var sl: = HSlider.new()
		sl.min_value = s[2]
		sl.max_value = s[3]
		sl.step = 0.05
		sl.value = float(Game.settings[s[1]])
		var key: String = s[1]
		sl.value_changed.connect( func(x):
			Game.settings[key] = x
			Game.save_settings())
		v.add_child(sl)
	v.add_child(UI.button("Моды рецептов", null, _open_mods, Vector2(0, 26)))
	v.add_child(UI.button("Графика", null, _open_graphics, Vector2(0, 28)))
	v.add_child(UI.button("Готово", null, _close_panel, Vector2(0, 32)))


func _open_mods() -> void:
	var v := _panel("Моды рецептов", 490, 310)
	v.add_child(UI.label("Вставьте JSON или измените пример. Повторный ID обновляет рецепт.", 11))
	var editor := TextEdit.new()
	editor.text = preload("res://scripts/recipe_mods.gd").EXAMPLE
	editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(editor)
	var result := UI.label("", 11)
	v.add_child(result)
	v.add_child(UI.button("Установить рецепт", null, func():
		result.text = preload("res://scripts/recipe_mods.gd").install(editor.text, Db.ITEMS, Db.RECIPES)))
	v.add_child(UI.button("Назад", null, _open_settings))


func _open_graphics() -> void:
	var v := _panel("Графика", 360, 260)
	UI.graphics_controls(v)
	v.add_child(UI.button("Назад", null, _open_settings, Vector2(0, 30)))


var _coop_list: VBoxContainer = null
var _coop_msg: Label = null


func notice(msg: String) -> void :
	var v: = _panel("Совместная игра", 380, 150)
	var l: = UI.label(msg, 11)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	v.add_child(UI.button("Понятно", null, _close_panel, Vector2(0, 30)))


func _open_coop() -> void :
	var v: = _panel("Играть вместе", 560, 340)
	var sc: = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var c: = VBoxContainer.new()
	c.add_theme_constant_override("separation", 6)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(c)
	var info: = UI.label("До 4 игроков в одной сети Wi‑Fi (или через точку доступа с телефона). Хост открывает свой мир, друзья приходят со своими героями — уровень, вещи и класс сохраняются у каждого.", 10, Color(0.85, 0.85, 0.95))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(500, 0)
	c.add_child(info)
	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	c.add_child(row)
	var hb: = UI.button("Создать игру по Wi‑Fi", load("res://assets/ui/ui_crown.png"), func(): _coop_host(), Vector2(250, 34), 12)
	row.add_child(hb)
	var ib: = UI.button("Интернет-сервер", load("res://assets/ui/ui_map.png"), func(): _coop_internet(), Vector2(250, 34), 12)
	ib.disabled = not Game.has_save()
	row.add_child(ib)
	if not Game.has_save():
		hb.disabled = true
	c.add_child(UI.title("Игры рядом", 13))
	_coop_list = VBoxContainer.new()
	c.add_child(_coop_list)
	var ipr: = HBoxContainer.new()
	ipr.add_theme_constant_override("separation", 6)
	c.add_child(ipr)
	var le: = LineEdit.new()
	le.placeholder_text = "Адрес хоста, например 192.168.1.5"
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.text = str(Game.settings.get("last_ip", ""))
	ipr.add_child(le)
	ipr.add_child(UI.button("Подключиться", null, func(): _coop_join(le.text), Vector2(130, 30), 11))
	_coop_msg = UI.label("", 10, Color(1, 0.8, 0.6))
	_coop_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coop_msg.custom_minimum_size = Vector2(500, 0)
	c.add_child(_coop_msg)
	if not Game.has_save():
		_coop_msg.text = "Чтобы играть вместе, сначала создайте героя («Новая игра»)."
	Net.start_listen()
	if not Net.lobby_changed.is_connected(_coop_refresh):
		Net.lobby_changed.connect(_coop_refresh)
	if not Net.join_failed.is_connected(_coop_fail):
		Net.join_failed.connect(_coop_fail)
	_coop_refresh()


func _coop_refresh() -> void :
	if _coop_list == null or not is_instance_valid(_coop_list):
		return
	for ch in _coop_list.get_children():
		ch.queue_free()
	if Net.found.is_empty():
		_coop_list.add_child(UI.label("Ищем игры в вашей сети… Если друг уже открыл мир, но его нет в списке — введите адрес, который он видит в игре.", 9, Color(0.7, 0.7, 0.8)))
		return
	for ip in Net.found.keys():
		var f: Dictionary = Net.found[ip]
		var addr: String = ip
		_coop_list.add_child(UI.button("%s · игроков %d/%d · %s" % [f["name"], int(f["players"]), Net.MAX_PLAYERS, addr], null, func(): _coop_join(addr), Vector2(0, 30), 11))


func _coop_host() -> void :
	Net.stop_listen()
	var err: String = Net.host()
	if err != "":
		_coop_msg.text = err
		return
	main.continue_game()


func _coop_join(addr: String) -> void :
	if addr.strip_edges() == "":
		_coop_msg.text = "Введите адрес хоста."
		return
	Game.settings["last_ip"] = addr.strip_edges()
	Game.save_settings()
	var err: String = Net.join(addr)
	if err != "":
		_coop_msg.text = err
		return
	_coop_msg.text = "Подключаемся к %s…" % addr


func _coop_fail(msg: String) -> void :
	if _coop_msg != null and is_instance_valid(_coop_msg):
		_coop_msg.text = msg
	Net.start_listen()


func _coop_internet() -> void :
	var v := _panel("Интернет-сервер", 440, 260)
	var info := UI.label("Введите ссылку wss:// от хоста или домен/IP и UDP-порт сервера.", 11)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var address := LineEdit.new()
	address.placeholder_text = "Адрес сервера"
	address.text = str(Game.settings.get("server_address", ""))
	v.add_child(address)
	var port := SpinBox.new()
	port.min_value = 1
	port.max_value = 65535
	port.value = int(Game.settings.get("server_port", Net.PORT))
	port.prefix = "UDP"
	address.text_changed.connect(func(value: String): port.visible = not "://" in value)
	port.visible = not "://" in address.text
	v.add_child(port)
	_coop_msg = UI.label("", 11)
	v.add_child(_coop_msg)
	v.add_child(UI.button("Подключиться", null, func():
		var host := address.text.strip_edges()
		if host.is_empty():
			_coop_msg.text = "Введите адрес сервера."
			return
		var err: String = Net.join(host, int(port.value))
		_coop_msg.text = err if err != "" else "Соединение с сервером…"
		if err.is_empty():
			Game.settings["server_address"] = host
			Game.settings["server_port"] = int(port.value)
			Game.save_settings()))
	v.add_child(UI.button("Назад", null, _open_coop))


func _exit_tree() -> void :
	Net.stop_listen()


func _open_about() -> void :
	var v: = _panel("Об игре", 560, 330)
	var sc: = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var l: = UI.label(FileAccess.get_file_as_string("res://CREDITS.txt"), 10)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(520, 0)
	sc.add_child(l)
