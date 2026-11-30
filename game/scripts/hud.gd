extends CanvasLayer


const UI: = preload("res://scripts/ui.gd")
const LpcScript: = preload("res://scripts/lpc.gd")
const DevScript: = preload("res://scripts/dev.gd")
const BuildScript: = preload("res://scripts/build.gd")
const DialogScript: = preload("res://scripts/dialog.gd")
const TalksScript: = preload("res://scripts/talks.gd")



class TouchBtn extends Node2D:
	var hud
	var radius: = 26.0
	var icon: Texture2D
	var text: = ""
	var sub: = ""
	var pressed: = false
	var just: = false
	var idx: = -1
	var tint: = Color(0.22, 0.14, 0.32, 0.7)
	var ring: = Color(0.95, 0.8, 0.45, 0.85)
	var active: = true

	func _input(ev: InputEvent) -> void :
		if not visible or hud.modal:
			idx = -1
			pressed = false
			return
		if ev is InputEventScreenTouch:
			var st: = ev as InputEventScreenTouch
			if st.pressed:
				if idx == -1 and st.position.distance_to(global_position) <= radius * 1.15:
					idx = st.index
					pressed = true
					just = true
					get_viewport().set_input_as_handled()
					queue_redraw()
			elif st.index == idx:
				idx = -1
				pressed = false
				queue_redraw()

	func take() -> bool:
		var j: = just
		just = false
		return j

	func _draw() -> void :
		var a: = 1.0 if active else 0.45
		draw_circle(Vector2(0, 2), radius, Color(0, 0, 0, 0.3))
		draw_circle(Vector2.ZERO, radius, Color(tint.r, tint.g, tint.b, tint.a * a))
		draw_arc(Vector2.ZERO, radius - 1, 0, TAU, 40, Color(ring.r, ring.g, ring.b, ring.a * a), 2.0)
		if icon != null:
			var s: = radius * 1.25
			draw_texture_rect(icon, Rect2( - s / 2, - s / 2 - (4 if text != "" else 0), s, s), false, Color(1, 1, 1, a))
		if pressed:
			draw_circle(Vector2.ZERO, radius, Color(1, 1, 1, 0.18))
		var f: Font = Game.font
		if text != "":
			var fs: = 9 if radius < 22 else 10
			var y: = radius * 0.55 if icon != null else 4.0
			draw_string_outline(f, Vector2(-45, y), text, HORIZONTAL_ALIGNMENT_CENTER, 90, fs, 3, Color(0, 0, 0))
			draw_string(f, Vector2(-45, y), text, HORIZONTAL_ALIGNMENT_CENTER, 90, fs, Color(1, 1, 1, a))
		if sub != "":
			draw_string_outline(f, Vector2(radius * 0.2, radius), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0, 0, 0))
			draw_string(f, Vector2(radius * 0.2, radius), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 0.7))


class Joy extends Node2D:
	var hud
	var idx: = -1
	var center: = Vector2.ZERO
	var knob: = Vector2.ZERO
	var out: = Vector2.ZERO
	var rest: = Vector2(80, 280)
	var R: = 42.0

	func _input(ev: InputEvent) -> void :
		if hud.modal:
			if idx != -1:
				idx = -1
				out = Vector2.ZERO
				queue_redraw()
			return
		if ev is InputEventScreenTouch:
			var st: = ev as InputEventScreenTouch
			var vs: Vector2 = hud.vp()
			if st.pressed and idx == -1 and st.position.x < vs.x * 0.42 and st.position.y > 70 and st.position.y < vs.y - 4:
				if st.position.distance_to(rest) < R * 2.2 or st.position.x < vs.x * 0.32:
					idx = st.index
					center = st.position
					knob = center
					queue_redraw()
			elif not st.pressed and st.index == idx:
				idx = -1
				out = Vector2.ZERO
				queue_redraw()
		elif ev is InputEventScreenDrag:
			var sd: = ev as InputEventScreenDrag
			if sd.index == idx:
				var d: = sd.position - center
				if d.length() > R:
					d = d.normalized() * R
				knob = center + d
				out = d / R
				if out.length() < 0.15:
					out = Vector2.ZERO
				queue_redraw()

	func _draw() -> void :
		var c: = center if idx != -1 else rest
		var k: = knob if idx != -1 else rest
		draw_circle(c, R, Color(0.1, 0.05, 0.15, 0.35))
		draw_arc(c, R, 0, TAU, 48, Color(0.95, 0.8, 0.45, 0.5), 2.0)
		draw_circle(k, 17, Color(0.75, 0.6, 1, 0.6))
		draw_arc(k, 17, 0, TAU, 32, Color(1, 1, 1, 0.5), 1.5)


class Bars extends Control:
	var frame := UI.box(Color("#192c37e8"), Color("#c4975e"), 4, 2, 4)
	var hud

	func _bar(pos: Vector2, w: float, h: float, r: float, col: Color, txt: String) -> void :
		draw_rect(Rect2(pos - Vector2(1, 1), Vector2(w + 2, h + 2)), Color(0, 0, 0, 0.75))
		draw_rect(Rect2(pos, Vector2(w * clamp(r, 0.0, 1.0), h)), col)
		draw_rect(Rect2(pos, Vector2(w * clamp(r, 0.0, 1.0), h * 0.35)), Color(1, 1, 1, 0.18))
		if txt != "":
			draw_string(Game.font, pos + Vector2(0, h - 1), txt, HORIZONTAL_ALIGNMENT_CENTER, w, 8, Color(1, 1, 1, 0.95))

	func _gauge(c: Vector2, r: float, tex: Texture2D, ratio: float, col: Color) -> void :
		draw_circle(c, r + 2, Color(0, 0, 0, 0.6))
		draw_arc(c, r, - PI / 2, - PI / 2 + TAU * clamp(ratio, 0.0, 1.0), 32, col, 3.0)
		draw_texture_rect(tex, Rect2(c - Vector2(r * 0.7, r * 0.7), Vector2(r * 1.4, r * 1.4)), false)

	func _draw() -> void :
		var P: Dictionary = Game.P()
		var f: Font = Game.font
		draw_style_box(frame, Rect2(4, 4, 190, 58))
		draw_texture_rect(hud.prof_icon, Rect2(9, 9, 30, 30), false)
		draw_string_outline(f, Vector2(8, 54), "Ур.%d" % int(P["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
		draw_string(f, Vector2(8, 54), "Ур.%d" % int(P["level"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UI.GOLD)
		_bar(Vector2(44, 9), 104, 9, float(P["hp"]) / float(P["max_hp"]), Color(0.85, 0.15, 0.2), "%d/%d" % [int(P["hp"]), int(P["max_hp"])])
		_bar(Vector2(44, 21), 104, 7, float(P["mp"]) / float(P["max_mp"]), Color(0.25, 0.4, 0.95), "")
		_bar(Vector2(44, 31), 104, 5, float(P["st"]) / 100.0, Color(0.95, 0.8, 0.2), "")
		_bar(Vector2(44, 39), 104, 3, float(P["xp"]) / float(hud.world.xp_needed()), Color(0.6, 1, 0.5), "")
		_gauge(Vector2(166, 18), 9, hud.food_icon, float(P["food"]) / 100.0, Color(1, 0.6, 0.3))
		_gauge(Vector2(166, 44), 9, hud.water_icon, float(P["drink"]) / 100.0, Color(0.4, 0.7, 1))
		draw_texture_rect(hud.gold_icon, Rect2(46, 45, 12, 12), false)
		draw_string_outline(f, Vector2(60, 55), str(int(P["gold"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
		draw_string(f, Vector2(60, 55), str(int(P["gold"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 0.85, 0.3))
		var vs: Vector2 = hud.vp()
		var ct: String = Game.clock_text()
		var icon: = "☀" if not Game.is_night() else "☾"
		draw_string_outline(f, Vector2(vs.x - 210, 16), icon + " " + ct, HORIZONTAL_ALIGNMENT_RIGHT, 100, 10, 3, Color.BLACK)
		draw_string(f, Vector2(vs.x - 210, 16), icon + " " + ct, HORIZONTAL_ALIGNMENT_RIGHT, 100, 10, Color(1, 0.95, 0.8))


var bars_elapsed := 0.0

class Reticle extends Node2D:
	var t: = 0.0
	func _process(d: float) -> void :
		t += d
		rotation = t * 2.0
		scale = Vector2.ONE * (1.0 + sin(t * 6.0) * 0.08)
	func _draw() -> void :
		for i in 4:
			var a: = i * PI / 2.0
			draw_arc(Vector2.ZERO, 11, a + 0.25, a + 1.3, 8, Color(1, 0.3, 0.25, 0.95), 2.0)
		draw_circle(Vector2.ZERO, 2, Color(1, 0.4, 0.3, 0.9))



var world
var modal: = false
var demolish: = false
var prof_icon: Texture2D
var food_icon: Texture2D
var water_icon: Texture2D
var gold_icon: Texture2D
var root: Control
var bars: Bars
var joy: Joy
var b_attack: TouchBtn
var b_use: TouchBtn
var b_bag: TouchBtn
var b_map: TouchBtn
var b_journal: TouchBtn
var b_pause: TouchBtn
var b_build: TouchBtn
var b_chat: TouchBtn
var boss_box: Control
var boss_fill: ColorRect
var boss_name: Label
var net_label: Label
var hot: Array = []
var tracker: Label
var tracker_bg: Panel
var toasts: VBoxContainer
var window: Control = null
var ghost: Sprite2D
var arrow: Polygon2D
var _tab: = "bag"
var _sel_slot: = -1
var fade_rect: ColorRect
var _ctx: Dictionary = {}
var reticle: Reticle
var dev = null
var no_banners: = false
var b_dev: TouchBtn
var dev_label: Label
var _aim_t = null
var build
var dlg
var talks


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	prof_icon = load(Db.PROFESSIONS[Game.prof()]["icon"])
	food_icon = load("res://assets/ui/ui_food.png")
	water_icon = load("res://assets/ui/ui_water.png")
	gold_icon = load("res://assets/ui/ui_gold.png")
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.make_theme()
	add_child(root)
	bars = Bars.new()
	bars.hud = self
	bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bars)
	tracker_bg = Panel.new()
	tracker_bg.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.04, 0.1, 0.65), Color(0.95, 0.78, 0.35, 0.6), 6, 1, 4))
	tracker_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tracker_bg)
	tracker = UI.label("", 10, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tracker)
	toasts = VBoxContainer.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(toasts)
	joy = Joy.new()
	joy.hud = self
	joy.R = 42.0 * float(Game.settings["joy"])
	add_child(joy)
	b_attack = _tb(null, 30)
	b_use = _tb(load("res://assets/ui/ui_talk.png"), 22)
	b_use.tint = Color(0.45, 0.32, 0.1, 0.75)
	b_bag = _tb(load("res://assets/ui/ui_bag.png"), 17)
	b_build = _tb(load("res://assets/ui/ui_build.png"), 17)
	b_map = _tb(load("res://assets/ui/ui_map.png"), 15)
	b_journal = _tb(load("res://assets/ui/ui_quest.png"), 15)
	b_pause = _tb(null, 15)
	b_pause.text = "II"
	b_chat = _tb(null, 15)
	b_chat.text = "Чат"
	net_label = Label.new()
	net_label.add_theme_font_size_override("font_size", 8)
	net_label.add_theme_color_override("font_color", Color(0.6, 1, 0.75))
	net_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	net_label.add_theme_constant_override("outline_size", 3)
	root.add_child(net_label)
	boss_box = Control.new()
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(boss_box)
	var bb_bg: = ColorRect.new()
	bb_bg.color = Color(0.05, 0.02, 0.06, 0.85)
	bb_bg.size = Vector2(260, 12)
	bb_bg.position = Vector2(0, 14)
	boss_box.add_child(bb_bg)
	boss_fill = ColorRect.new()
	boss_fill.color = Color(0.85, 0.15, 0.2)
	boss_fill.size = Vector2(256, 8)
	boss_fill.position = Vector2(2, 16)
	boss_box.add_child(boss_fill)
	boss_name = UI.label("", 10, UI.GOLD)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.size = Vector2(260, 12)
	boss_box.add_child(boss_name)
	boss_box.visible = false
	for i in Game.HOTBAR:
		var hb: = _tb(null, 15)
		hb.tint = Color(0.12, 0.08, 0.16, 0.8)
		hb.ring = Color(0.5, 0.4, 0.7, 0.8)
		hot.append(hb)
	ghost = Sprite2D.new()
	ghost.modulate = Color(0.5, 1, 0.5, 0.55)
	ghost.z_index = 30
	ghost.centered = false
	world.fx_layer.add_child(ghost)
	arrow = Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(11, 0), Vector2(-6, -7), Vector2(-2, 0), Vector2(-6, 7)])
	arrow.color = Color(1, 0.85, 0.2, 0.9)
	arrow.z_index = 40
	world.fx_layer.add_child(arrow)
	reticle = Reticle.new()
	reticle.z_index = 41
	reticle.visible = false
	world.fx_layer.add_child(reticle)
	if DevScript.enabled():
		dev = DevScript.new(self)
		b_dev = _tb(null, 15)
		b_dev.text = "DEV"
		b_dev.tint = Color(0.1, 0.4, 0.35, 0.85)
		dev_label = UI.label("", 8, Color(0.6, 1, 0.9))
		dev_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		dev_label.add_theme_constant_override("outline_size", 3)
		dev_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(dev_label)
	build = BuildScript.new(self)
	add_child(build)
	dlg = DialogScript.new(self)
	add_child(dlg)
	talks = TalksScript.new(self)
	add_child(talks)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)
	get_viewport().size_changed.connect(_layout)
	_layout()


func vp() -> Vector2:
	return get_viewport().get_visible_rect().size


func _tb(icon: Texture2D, r: float) -> TouchBtn:
	var b: = TouchBtn.new()
	b.hud = self
	b.radius = r
	b.icon = icon
	add_child(b)
	return b


func _update_boss_bar() -> void :
	var best = null
	var bd: = 650.0
	if world != null and world.player != null:
		for b in get_tree().get_nodes_in_group("bigboss"):
			if b.dead:
				continue
			var d: float = b.position.distance_to(world.player.position)
			if d < bd:
				bd = d
				best = b
	boss_box.visible = best != null and not modal
	if best != null:
		var s: = get_viewport().get_visible_rect().size
		boss_box.position = Vector2((s.x - 260) / 2.0, 30)
		boss_fill.size.x = 256.0 * clampf(best.hp / best.max_hp, 0.0, 1.0)
		boss_name.text = "☠ " + str(best.data["n"]) + (" — ярость!" if best.phase2 else "")


const CHAT_PHRASES: = ["Привет! 👋", "Иди сюда!", "Помоги!", "Спасибо!", "Пошли в пещеру", "Пошли в подземелье", "Я строю дом", "Есть еда?", "Ха-ха!", "Осторожно, монстры!", "Пока!", "👍"]


func open_chat() -> void :
	var v: = _window("Чат", 420, 270)
	var g: = GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	v.add_child(g)
	for ph in CHAT_PHRASES:
		var t: String = ph
		g.add_child(UI.button(t, null, func():
			Net.say(t)
			_close(), Vector2(130, 28), 10))
	var row: = HBoxContainer.new()
	v.add_child(row)
	var le: = LineEdit.new()
	le.placeholder_text = "Своё сообщение…"
	le.max_length = 80
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(le)
	var send: = func():
		Net.say(le.text)
		_close()
	le.text_submitted.connect( func(_t): send.call())
	row.add_child(UI.button("Отправить", null, send, Vector2(90, 28), 10))
	var who: = "Игроки: " + ", ".join(Net.peers.values().map( func(i): return "%s (ур.%d)" % [i.get("name", "?"), int(i.get("level", 1))]))
	v.add_child(UI.label(who, 9, Color(0.75, 0.9, 1)))


func _layout() -> void :
	var s: = vp()
	b_attack.position = Vector2(s.x - 52, s.y - 56)
	b_use.position = Vector2(s.x - 122, s.y - 40)
	b_bag.position = Vector2(s.x - 44, s.y - 128)
	b_build.position = Vector2(s.x - 92, s.y - 106)
	b_pause.position = Vector2(s.x - 20, 34)
	b_chat.position = Vector2(s.x - 156, 34)
	net_label.position = Vector2(6, 52)
	b_journal.position = Vector2(s.x - 54, 34)
	b_map.position = Vector2(s.x - 88, 34)
	joy.rest = Vector2(72, s.y - 72)
	if b_dev != null:
		b_dev.position = Vector2(s.x - 122, 34)
		dev_label.position = Vector2(6, 64)
	var hw: = Game.HOTBAR * 34
	var x0: = (s.x - hw) / 2.0 - 30
	for i in hot.size():
		hot[i].position = Vector2(x0 + i * 34 + 17, s.y - 19)
	tracker.position = Vector2(s.x / 2 - 130, 6)
	tracker.size = Vector2(260, 24)
	toasts.position = Vector2(s.x / 2 - 170, s.y - 150)
	toasts.size = Vector2(340, 100)
	joy.queue_redraw()



func _process(_delta: float) -> void :
	var p = world.player
	if p == null:
		return
	bars_elapsed += _delta
	if bars_elapsed >= 0.1:
		bars_elapsed = 0.0
		bars.queue_redraw()
	var P: Dictionary = Game.P()
	if dev != null:
		dev.tick()
		dev_label.text = dev.overlay_text()
		b_dev.visible = not modal
		if not modal and b_dev.take():
			dev.open()
	if not modal:
		p.move_input = joy.out
		if b_attack.pressed:
			p.action()
		if b_use.take():
			p.interact()
		if b_chat.take():
			open_chat()
		if b_bag.take() or Input.is_action_just_pressed("inventory"):
			open_inventory("bag")
		if b_build.take() or Input.is_action_just_pressed("build"):
			demolish = false
			build.toggle( not build.active)
		if b_map.take() or Input.is_action_just_pressed("map"):
			open_map()
		if b_journal.take() or Input.is_action_just_pressed("journal"):
			open_journal()
		if b_pause.take() or Input.is_action_just_pressed("pause"):
			open_pause()
		for i in hot.size():
			if hot[i].take():
				P["sel"] = i
	else:
		p.move_input = Vector2.ZERO

	var inv: Array = Game.inv()
	for i in hot.size():
		var hb: TouchBtn = hot[i]
		var it: Dictionary = inv[i]
		hb.icon = Db.icon(str(it["id"])) if not it.is_empty() else null
		hb.sub = str(it["c"]) if not it.is_empty() and int(it["c"]) > 1 else ""
		var sel: = int(P["sel"]) == i
		hb.ring = Color(1, 0.85, 0.3, 1) if sel else Color(0.5, 0.4, 0.7, 0.8)
		hb.tint = Color(0.35, 0.24, 0.12, 0.85) if sel else Color(0.12, 0.08, 0.16, 0.8)
		hb.queue_redraw()
	var sid: String = Game.selected_id()
	b_attack.icon = Db.icon(sid) if sid != "" else load("res://assets/ui/ui_sword.png")
	b_attack.ring = Color(1, 0.4, 0.3, 0.9) if demolish else Color(0.95, 0.8, 0.45, 0.85)
	b_attack.text = "Снос" if demolish else ""
	b_attack.queue_redraw()
	if Engine.get_process_frames() % 6 == 0 or _ctx.is_empty():
		_ctx = p.context()
		if _ctx.is_empty():
			_ctx = {"none": true}
	var c: Dictionary = {} if _ctx.has("none") else _ctx
	b_use.active = not c.is_empty()
	b_use.text = c.get("label", "Действие")
	b_use.queue_redraw()
	b_build.ring = Color(1, 0.5, 0.3) if build.active else Color(0.95, 0.8, 0.45, 0.85)
	b_build.text = "Стройка"
	b_build.queue_redraw()
	for b in [b_attack, b_use, b_bag, b_build, b_map, b_journal, b_pause] + hot:
		b.visible = not modal
	b_attack.visible = not modal and not build.active
	b_chat.visible = not modal and Net.active
	_update_boss_bar()
	net_label.visible = Net.active
	if Net.active:
		net_label.text = Net.lobby_text()
	build.tick()
	joy.visible = not modal
	var tt: String = world.quests.tracker_text()
	tracker.text = tt
	tracker.visible = tt != "" and not modal
	tracker_bg.visible = tracker.visible
	tracker_bg.position = tracker.position - Vector2(4, 2)
	tracker_bg.size = Vector2(268, 6 + 13 * max(1, tracker.get_line_count()))
	var wk: String = p.weapon_kind()
	if Engine.get_process_frames() % 5 == 0:
		_aim_t = p.find_target(380.0 if wk in ["bow", "staff"] else 70.0) if wk in ["bow", "staff", "melee"] else null
	if _aim_t != null and is_instance_valid(_aim_t) and not _aim_t.dead and not modal:
		reticle.visible = true
		reticle.position = _aim_t.position + Vector2(0, -16)
	else:
		reticle.visible = false
	_update_ghost(p, sid)
	_update_arrow(p)


func _update_ghost(p, sid: String) -> void :
	var it: Dictionary = Db.item(sid)
	var oid: = ""
	if it.get("t", "") == "place":
		oid = it["obj"]
	elif it.get("tool", "") == "hoe":
		oid = "plot"
	if oid == "" or modal or p.dead or demolish or build.active:
		ghost.visible = false
		return
	var t: Vector2i = p.front_tile()
	var tex: Texture2D = Game.res("res://assets/obj/%s.png" % world.sprite_for(sid if oid != "plot" else "plot", 0)) if oid != "campfire" else Db.icon("campfire")
	if tex == null:
		ghost.visible = false
		return
	ghost.texture = tex
	ghost.visible = true
	var pp: Vector2 = world.placed_pos(sid if oid != "plot" else "plot", t)
	ghost.position = Vector2(pp.x - tex.get_width() / 2.0, pp.y + 2 - tex.get_height())
	var ok: bool = world.can_place(t, sid if oid != "plot" else "plot")
	ghost.modulate = Color(0.5, 1, 0.5, 0.55) if ok else Color(1, 0.4, 0.4, 0.5)


func _update_arrow(p) -> void :
	var q = world.quests.tracked()
	var tp = world.quests.target_of(q)
	if tp == null or p.dead or world.mode == "cave":
		arrow.visible = false
		return
	var to: Vector2 = (tp as Vector2) - p.position
	if to.length() < 90:
		arrow.visible = false
		return
	arrow.visible = true
	var d: = to.normalized()
	arrow.position = p.position + Vector2(0, -22) + d * 42.0
	arrow.rotation = d.angle()



func toast(t: String, col: Color = Color.WHITE) -> void :
	var l: = UI.label(t, 11, col, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(340, 0)
	toasts.add_child(l)
	if toasts.get_child_count() > 4:
		toasts.get_child(0).queue_free()
	var tw: = l.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)


func pickup_note(id: String, n: int) -> void :
	if n > 0:
		toast("+%d %s" % [n, Db.iname(id)], Color(0.8, 1, 0.8))


func banner(t: String, sub: String = "") -> void :
	if no_banners:
		return
	var s: = vp()
	var pc: = PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.box(Color(0.08, 0.05, 0.12, 0.88), UI.GOLD, 10, 2, 8))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pc.add_child(v)
	v.add_child(UI.title(t, 16))
	if sub != "":
		var sl: = UI.label(sub, 10, Color(0.9, 0.85, 1), HORIZONTAL_ALIGNMENT_CENTER)
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size = Vector2(300, 0)
		v.add_child(sl)
	root.add_child(pc)
	pc.reset_size()
	pc.position = Vector2((s.x - pc.size.x) / 2.0, 70 + 0 * get_tree().get_nodes_in_group("banner").size())
	pc.add_to_group("banner")
	pc.modulate.a = 0.0
	pc.position.y -= 20
	var tw: = pc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pc, "modulate:a", 1.0, 0.3)
	tw.tween_property(pc, "position:y", pc.position.y + 20, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(2.4)
	tw.chain().tween_property(pc, "modulate:a", 0.0, 0.6)
	tw.chain().tween_callback(pc.queue_free)
	for other in get_tree().get_nodes_in_group("banner"):
		if other != pc and is_instance_valid(other):
			other.queue_free()


func float_text(pos: Vector2, t: String, col: Color) -> void :
	var l: = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 3)
	l.position = pos + Vector2(randf_range(-10, 4), 0)
	world.fx_layer.add_child(l)
	var tw: = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position", l.position + Vector2(0, -22), 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func fade(mid: Callable) -> void :
	_set_modal(true)
	var tw: = create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.8)
	tw.tween_callback(mid)
	tw.tween_interval(0.6)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.8)
	tw.tween_callback( func():
		_set_modal(false)
		if world.pending_scene.is_valid():
			var cb: Callable = world.pending_scene
			world.pending_scene = Callable()
			cb.call())



func _set_modal(on: bool) -> void :
	modal = on

	get_tree().paused = on and not Net.active


func _window(title: String, w: float = 420, h: float = 290) -> VBoxContainer:
	if dlg != null and dlg.open:
		dlg.end()
	_close(false)
	_set_modal(true)
	var s: = vp()
	window = Control.new()
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(window)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(dim)
	var panel: = PanelContainer.new()
	panel.size = Vector2(min(w, s.x - 16), min(h, s.y - 12))
	panel.position = (s - panel.size) / 2.0
	window.add_child(panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var top: = HBoxContainer.new()
	v.add_child(top)
	var tl: = UI.title(title, 16)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	var x: = UI.button("✕", null, func(): _close(), Vector2(30, 26), 12)
	top.add_child(x)
	UI.pop_in(panel)
	return v


func _close(unpause: bool = true) -> void :
	if window != null:
		window.queue_free()
		window = null
	if unpause:
		_set_modal(false)


func _scroll(parent: Control, h: float = 0) -> VBoxContainer:
	var sc: = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if h > 0:
		sc.custom_minimum_size = Vector2(0, h)
	parent.add_child(sc)
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	sc.add_child(v)
	return v



func open_inventory(tab: String = "bag") -> void :
	_tab = tab
	var v: = _window("Сумка", 560, 330)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	v.add_child(tabs)
	for t in [["bag", "Вещи", "ui_bag"], ["craft", "Крафт", "ui_craft"], ["hero", "Герой", "ui_crown"], ["skills", "Навыки" + (" (%d)" % int(Game.P().get("sp", 0)) if int(Game.P().get("sp", 0)) > 0 else ""), "ui_book"]]:
		var b: = UI.button(t[1], load("res://assets/ui/%s.png" % t[2]), func(): open_inventory(t[0]), Vector2(112, 28))
		if t[0] == _tab:
			b.add_theme_stylebox_override("normal", UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6))
		tabs.add_child(b)
	match _tab:
		"bag":
			_inv_bag(v)
		"craft":
			_inv_craft(v)
		"hero":
			_inv_hero(v)
		"skills":
			_inv_skills(v)


func _inv_bag(v: VBoxContainer) -> void :
	var h: = HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var gridbox: = VBoxContainer.new()
	h.add_child(gridbox)
	gridbox.add_child(UI.label("Первый ряд — панель быстрого доступа", 9, Color(0.75, 0.7, 0.85)))
	var grid: = GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	gridbox.add_child(grid)
	var inv: Array = Game.inv()
	for i in inv.size():
		var b: = UI.slot(inv[i], 34, i == _sel_slot or (i == int(Game.P()["sel"]) and _sel_slot < 0))
		b.pressed.connect(_on_slot.bind(i))
		grid.add_child(b)
	var info: = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	h.add_child(info)
	if _sel_slot >= 0 and not inv[_sel_slot].is_empty():
		var id: String = inv[_sel_slot]["id"]
		var it: Dictionary = Db.item(id)
		var hh: = HBoxContainer.new()
		hh.add_child(UI.icon_rect(Db.icon(id), 34))
		var nl: = UI.label(str(it["n"]), 13, UI.GOLD)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hh.add_child(nl)
		info.add_child(hh)
		var d: = UI.label(_describe(id), 10, Color(0.85, 0.82, 0.95))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(150, 0)
		info.add_child(d)
		var t: String = it.get("t", "")
		if t in ["food", "potion"]:
			info.add_child(UI.button("Съесть", Db.icon(id), func():
				Game.P()["sel"] = _sel_slot
				world.player._consume(id, it)
				world.quests.tut_check("eat")
				open_inventory("bag"), Vector2(140, 28)))
		if t in ["spell", "magic", "bag", "book"]:
			info.add_child(UI.button({"spell": "Прочитать свиток", "book": "Читать", "bag": "Открыть"}.get(t, "Использовать"), Db.icon(id), func():
				Game.P()["sel"] = _sel_slot
				_close()
				world.player.action_cd = 0.0
				world.player.action(), Vector2(140, 28)))
		if t == "armor":
			var slotn: String = it.get("slot", "armor")
			var equipped: bool = Game.P()["equip"].get(slotn, "") == id
			info.add_child(UI.button("Снять" if equipped else "Надеть", null, func():
				equip(slotn, "" if equipped else id)
				open_inventory("bag"), Vector2(140, 28)))
		info.add_child(UI.button("На панель", null, func():
			var sel: = int(Game.P()["sel"])
			var a: Array = Game.inv()
			var tmp = a[sel]
			a[sel] = a[_sel_slot]
			a[_sel_slot] = tmp
			_sel_slot = -1
			open_inventory("bag"), Vector2(140, 28)))
		info.add_child(UI.button("Выбросить", null, func():
			var a2: Array = Game.inv()
			a2[_sel_slot] = {}
			_sel_slot = -1
			open_inventory("bag"), Vector2(140, 28)))
	else:
		var tip: = UI.label("Нажмите на предмет, чтобы увидеть его свойства.\nНажмите на два слота подряд, чтобы поменять их местами.", 10, Color(0.8, 0.75, 0.9))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.custom_minimum_size = Vector2(150, 0)
		info.add_child(tip)



func equip(slotn: String, id: String) -> void :
	var P: Dictionary = Game.P()
	var old: String = P["equip"].get(slotn, "")
	if old != "":
		P["max_hp"] = float(P["max_hp"]) - float(Db.item(old).get("hp", 0))
		P["max_mp"] = float(P["max_mp"]) - float(Db.item(old).get("mp", 0))
	P["equip"][slotn] = id
	if id != "":
		P["max_hp"] = float(P["max_hp"]) + float(Db.item(id).get("hp", 0))
		P["max_mp"] = float(P["max_mp"]) + float(Db.item(id).get("mp", 0))
	P["hp"] = min(float(P["hp"]), float(P["max_hp"]))
	P["mp"] = min(float(P["mp"]), float(P["max_mp"]))
	world.player.refresh_look()


func _on_slot(i: int) -> void :
	var a: Array = Game.inv()
	if _sel_slot >= 0 and _sel_slot != i:
		var tmp = a[i]
		a[i] = a[_sel_slot]
		a[_sel_slot] = tmp
		_sel_slot = -1
	elif _sel_slot == i:
		_sel_slot = -1
		if i < Game.HOTBAR:
			Game.P()["sel"] = i
	else:
		_sel_slot = i
		if i < Game.HOTBAR:
			Game.P()["sel"] = i
	open_inventory("bag")


func _describe(id: String) -> String:
	var it: Dictionary = Db.item(id)
	var lines: Array = []
	match it.get("t", ""):
		"food":
			if it.has("d"):
				lines.append(str(it["d"]))
			if it.has("food"):
				lines.append("Сытость +%d" % it["food"])
			if it.has("drink"):
				lines.append("Жажда +%d" % it["drink"])
			if it.has("hp"):
				lines.append("Здоровье %+d" % it["hp"])
		"potion":
			for k in [["hp", "Здоровье"], ["mp", "Мана"], ["st", "Бодрость"], ["xp", "Опыт"]]:
				if it.has(k[0]):
					lines.append("%s +%d" % [k[1], it[k[0]]])
			if it.has("buff"):
				lines.append({"speed": "Скорость +30%", "str": "Урон +25%", "def": "Защита +6", "shield": "Щит: урон вдвое меньше"}.get(it["buff"], "Усиление") + " на %d мин." % int(it.get("dur", 120)))
			if it.has("d"):
				lines.append(str(it["d"]))
		"weapon":
			lines.append("Урон: %d%s" % [it["dmg"], ("  (улучшение +%d)" % Game.upg(id)) if Game.upg(id) > 0 else ""])
			if it.has("reach"):
				lines.append("Длинный выпад")
			if it.get("slow", false):
				lines.append("Медленный, но мощный")
			if it.get("fast", false):
				lines.append("Очень быстрые удары")
			lines.append({"melee": "Ближний бой", "bow": "Стрельба (нужны стрелы)", "staff": "Огненный шар (10 маны)"}.get(it["w"], ""))
			if it.get("legend", false):
				lines.append("★ Легендарное оружие")
		"tool":
			lines.append({"axe": "Рубит деревья", "pickaxe": "Добывает камень и руду", "hoe": "Вскапывает грядки; на песке копает песок, у воды — глину", "can": "Поливает грядки — урожай растёт быстрее", "rod": "Встаньте у воды и закиньте удочку", "hammer": "Сносит постройки и возвращает их в сумку"}.get(it["tool"], str(it.get("d", ""))))
			if it.has("pow"):
				lines.append("Сила инструмента: %d%s" % [int(it["pow"]), ("  (+%d)" % Game.upg(id)) if Game.upg(id) > 0 else ""])
		"armor":
			if it.has("def"):
				lines.append("Защита: %d%s" % [it["def"], ("  (+%d)" % Game.upg(id)) if Game.upg(id) > 0 else ""])
			for kk in [["hp", "Здоровье +%d"], ["mp", "Мана +%d"]]:
				if it.has(kk[0]):
					lines.append(kk[1] %int(it[kk[0]]))
			if it.has("spd"):
				lines.append("Скорость +%d%%" % int(float(it["spd"]) * 100))
			if it.has("atk"):
				lines.append("Урон +%d%%" % int(float(it["atk"]) * 100))
			lines.append({"head": "Надевается на голову", "feet": "Обувь", "acc": "Украшение", "back": "Плащ за спиной", "outfit": "Наряд"}.get(str(it.get("slot", "")), "Доспех"))
			if it.has("d"):
				lines.append(str(it["d"]))
		"seed":
			lines.append("Посадите на вскопанную грядку")
		"spell", "book", "bag", "magic":
			if it.has("pw"):
				lines.append("Сила: %d" % int(it["pw"]))
			if it.has("d"):
				lines.append(str(it["d"]))
			if it.get("t", "") == "book":
				lines.append("Прочтите — и узнаете что-то новое")
		"place":
			lines.append("Строится в режиме строительства (кнопка с молотком) или атакой — прямо перед собой")
			if it.has("d"):
				lines.append(str(it["d"]))
		"gift":
			lines.append("Хороший подарок для жителей")
			if it.has("d"):
				lines.append(str(it["d"]))
			if id == "ring":
				lines.append("С ним можно сделать предложение")
		"quest":
			lines.append("Предмет задания")
	lines.append("Цена: %d зол." % Db.price(id))
	return "\n".join(lines)


func stations_near() -> Array:
	var st: Array = [""]
	var p: Vector2 = world.player.position
	for n in get_tree().get_nodes_in_group("placed"):
		var o: String = str(Db.item(n.get_meta("p")["o"]).get("station", ""))
		if o != "" and n.position.distance_to(p) < 120.0:
			if not o in st:
				st.append(o)
	for n in get_tree().get_nodes_in_group("npc"):
		if n.visible and n.position.distance_to(p) < 130.0:
			match n.job:
				"smith":
					st += ["workbench", "furnace", "anvil"]
				"innkeeper", "baker":
					st += ["stove", "campfire"]
				"healer":
					st += ["alchemy", "stove"]
				"carpenter":
					st += ["workbench", "carpentry"]
	for n in get_tree().get_nodes_in_group("obj"):
		var o2: Dictionary = n.get_meta("o")
		if o2["k"] == "den" and n.position.distance_to(p) < 110.0:
			st.append("campfire")
	return st


var _craft_filter: = "can"
var _craft_cat: = ""


func _inv_craft(v: VBoxContainer) -> void :
	var st: = stations_near()
	var names: Array = []
	for s in st:
		names.append(Db.STATION_NAMES[s])
	var info: = UI.label("Доступно: " + ", ".join(names) + ". Другие рецепты — у верстака, плавильни, печи, стола алхимика или столярного стола (или рядом с кузнецом, плотником, знахарем).", 9, Color(0.8, 0.75, 0.9))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	var bar: = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 3)
	v.add_child(bar)
	var bar2: = HFlowContainer.new()
	bar2.add_theme_constant_override("h_separation", 3)
	bar2.add_theme_constant_override("v_separation", 3)
	v.add_child(bar2)
	for f in [["can", "Можно сделать"], ["all", "Все рецепты"]]:
		var fb: = UI.button(f[1], null, func():
			_craft_filter = f[0]
			open_inventory("craft"), Vector2(96, 22), 9)
		if _craft_filter == f[0]:
			fb.add_theme_stylebox_override("normal", UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6))
		bar.add_child(fb)
	for c in [["", "Все разделы"], ["weapon", "Оружие"], ["armor", "Броня"], ["food", "Еда"], ["potion", "Зелья"], ["spell", "Свитки"], ["place", "Стройка"], ["res", "Материалы"]]:
		var cb: = UI.button(c[1], null, func():
			_craft_cat = c[0]
			open_inventory("craft"), Vector2(56, 22), 9)
		if _craft_cat == c[0]:
			cb.add_theme_stylebox_override("normal", UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6))
		bar2.add_child(cb)
	var list: = _scroll(v)
	var shown: = 0
	for r in Db.RECIPES:
		if not r["st"] in st:
			continue
		if _craft_cat != "":
			var tt: String = Db.item(r["o"]).get("t", "")
			if tt != _craft_cat and not (_craft_cat == "potion" and tt == "gift" and str(r["o"]).begins_with("g_pot")) and not (_craft_cat == "res" and tt in ["res", "gift", "tool"]):
				continue
		if _craft_filter == "can" and not Game.can_craft(r):
			continue
		shown += 1
		if shown > 70:
			list.add_child(UI.label("…и ещё рецепты. Выберите раздел выше, чтобы увидеть их.", 10, Color(0.8, 0.75, 0.9)))
			break
		var row: = PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0.13, 0.09, 0.18, 0.9), Color(0.35, 0.27, 0.48), 6, 1, 4))
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		row.add_child(h)
		h.add_child(UI.icon_rect(Db.icon(r["o"]), 30))
		var nm: = UI.label("%s ×%d" % [Db.iname(r["o"]), r["c"]], 11)
		nm.custom_minimum_size = Vector2(150, 0)
		h.add_child(nm)
		var needs: = HBoxContainer.new()
		needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for k in r["need"].keys():
			needs.add_child(UI.icon_rect(Db.icon(k), 18))
			var have: = Game.count_item(k)
			needs.add_child(UI.label("%d/%d " % [have, r["need"][k]], 9, Color(0.6, 1, 0.6) if have >= int(r["need"][k]) else Color(1, 0.5, 0.5)))
		h.add_child(needs)
		var can: bool = Game.can_craft(r)
		var b: = UI.button("Создать", null, func(): _craft(r), Vector2(80, 26), 11)
		b.disabled = not can
		h.add_child(b)
		list.add_child(row)
	if shown == 0:
		list.add_child(UI.label("Пока нечего сделать из того, что есть в сумке. Нажмите «Все рецепты», чтобы увидеть, что можно сделать здесь.", 10, Color(0.8, 0.75, 0.9)))


func _craft(r: Dictionary) -> void :
	if not Game.can_craft(r):
		return
	for k in r["need"].keys():
		Game.remove_item(k, int(r["need"][k]))
	var cnt: = int(r["c"])
	var st_: String = str(r.get("st", ""))
	var cb: = Game.perk("craft_alchemy", 0.0) if st_ == "alchemy" else (Game.perk("craft_build", 0.0) if st_ in ["workbench", "carpentry", ""] else 0.0)
	var bonus: = randf() < Game.skill("craft") * 0.1 + cb
	if bonus:
		cnt *= 2
	var left: int = Game.add_item(r["o"], cnt)
	if left > 0:
		world.drop_item(r["o"], left, world.player.position)
	Game.sfx("craft.ogg")
	toast(("Мастерство! " if bonus else "") + "Создано: %s ×%d" % [Db.iname(r["o"]), cnt], Color(0.8, 1, 0.8))
	world.quests.on_item()
	open_inventory("craft")


func _inv_skills(v: VBoxContainer) -> void :
	var P: Dictionary = Game.P()
	var sp: = int(P.get("sp", 0))
	v.add_child(UI.label("Очки навыков: %d   (1 очко за каждый уровень, ещё — из Свитка мудрости)" % sp, 11, UI.GOLD))
	var list: = _scroll(v)
	var grid: = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	list.add_child(grid)
	for k in Game.SKILLS.keys():
		var sd: Dictionary = Game.SKILLS[k]
		var rank: = Game.skill(k)
		var row: = PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0.13, 0.09, 0.18, 0.9), Color(0.35, 0.27, 0.48), 6, 1, 4))
		row.custom_minimum_size = Vector2(258, 0)
		var h: = HBoxContainer.new()
		row.add_child(h)
		h.add_child(UI.icon_rect(Db.icon(sd["icon"]), 28))
		var col: = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		var stars: = ""
		for i in Game.SKILL_MAX:
			stars += "★" if i < rank else "☆"
		col.add_child(UI.label("%s  %s" % [sd["n"], stars], 11, UI.GOLD))
		var dl: = UI.label(sd["d"], 8, Color(0.85, 0.8, 0.95))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(170, 0)
		col.add_child(dl)
		var kk: String = k
		var b: = UI.button("+", null, func():
			if int(P.get("sp", 0)) <= 0 or Game.skill(kk) >= Game.SKILL_MAX:
				return
			P["sp"] = int(P["sp"]) - 1
			if not P.has("skills"):
				P["skills"] = {}
			P["skills"][kk] = Game.skill(kk) + 1
			if kk == "vit":
				P["max_hp"] = float(P["max_hp"]) + 15.0
				P["hp"] = float(P["hp"]) + 15.0
			Game.sfx("levelup.ogg", -8)
			open_inventory("skills"), Vector2(32, 30), 14)
		b.disabled = sp <= 0 or rank >= Game.SKILL_MAX
		h.add_child(b)
		grid.add_child(row)



const UPG_MAX: = 5


func upg_cost(id: String) -> Dictionary:
	var lv: = Game.upg(id) + 1
	var c: = {"iron_bar": lv * 2}
	if lv >= 3:
		c["gold_bar"] = lv - 2
	if lv >= 5:
		c["crystal"] = 2
	return c


func open_anvil() -> void :
	var v: = _window("Наковальня — улучшение снаряжения", 560, 320)
	var P: Dictionary = Game.P()
	v.add_child(UI.label("Каждое улучшение: оружие +12%% урона, броня +1 защиты, инструмент +1 к силе со 2-го уровня. Максимум +%d." % UPG_MAX, 9, Color(0.85, 0.8, 0.95)))
	v.add_child(UI.label("Золото: %d" % int(P["gold"]), 11, Color(1, 0.85, 0.3)))
	var list: = _scroll(v)
	var seen: = {}
	for s2 in Game.inv():
		if s2.is_empty() or seen.has(s2["id"]):
			continue
		var id: String = s2["id"]
		var it: Dictionary = Db.item(id)
		if not it.get("t", "") in ["weapon", "tool", "armor"] or (it.get("t", "") == "tool" and not it.has("pow")) or (it.get("t", "") == "armor" and not it.has("def")):
			continue
		seen[id] = true
		_anvil_row(list, id)
	for slot in P["equip"].keys():
		var eid: String = P["equip"][slot]
		if eid != "" and not seen.has(eid) and Db.item(eid).has("def"):
			seen[eid] = true
			_anvil_row(list, eid)
	if seen.is_empty():
		list.add_child(UI.label("Нет снаряжения для улучшения.", 11))


func _anvil_row(list: VBoxContainer, id: String) -> void :
	var lv: = Game.upg(id)
	var row: = PanelContainer.new()
	row.add_theme_stylebox_override("panel", UI.box(Color(0.13, 0.09, 0.18, 0.9), Color(0.35, 0.27, 0.48), 6, 1, 4))
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	row.add_child(h)
	h.add_child(UI.icon_rect(Db.icon(id), 30))
	var nm: = UI.label("%s  +%d" % [Db.iname(id), lv], 11, UI.GOLD if lv > 0 else Color(1, 1, 1))
	nm.custom_minimum_size = Vector2(170, 0)
	h.add_child(nm)
	var needs: = HBoxContainer.new()
	needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(needs)
	if lv >= UPG_MAX:
		needs.add_child(UI.label("Максимум!", 10, Color(0.6, 1, 0.6)))
	else:
		var cost: = upg_cost(id)
		var gold: = 25 * (lv + 1)
		var ok: = int(Game.P()["gold"]) >= gold
		for k in cost.keys():
			needs.add_child(UI.icon_rect(Db.icon(k), 18))
			var have: = Game.count_item(k)
			needs.add_child(UI.label("%d/%d " % [have, cost[k]], 9, Color(0.6, 1, 0.6) if have >= int(cost[k]) else Color(1, 0.5, 0.5)))
			if have < int(cost[k]):
				ok = false
		needs.add_child(UI.label("%d зол." % gold, 9, Color(1, 0.85, 0.3)))
		var b: = UI.button("Улучшить", null, func():
			for k2 in cost.keys():
				Game.remove_item(k2, int(cost[k2]))
			Game.P()["gold"] = int(Game.P()["gold"]) - gold
			if not Game.P().has("upg"):
				Game.P()["upg"] = {}
			Game.P()["upg"][id] = lv + 1
			Game.sfx("mine.ogg")
			Game.sfx("levelup.ogg", -10)
			toast("%s теперь +%d!" % [Db.iname(id), lv + 1], Color(1, 0.9, 0.5))
			open_anvil(), Vector2(90, 26), 11)
		b.disabled = not ok
		h.add_child(b)
	list.add_child(row)


func _inv_hero(v: VBoxContainer) -> void :
	var P: Dictionary = Game.P()
	var h: = HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var pv: = Control.new()
	pv.custom_minimum_size = Vector2(110, 150)
	h.add_child(pv)
	var ch: = Node2D.new()
	ch.set_script(LpcScript)
	ch.position = Vector2(55, 130)
	ch.scale = Vector2(2, 2)
	pv.add_child(ch)
	ch.set_look(world.player.body.look)
	ch.moving = true
	var col: = _scroll(h)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lines: = [
		"%s — %s" % [P["name"], Db.PROFESSIONS[P["prof"]]["n"]], 
		"Уровень %d   Опыт %d/%d" % [int(P["level"]), int(P["xp"]), world.xp_needed()], 
		"Здоровье %d/%d   Мана %d/%d" % [int(P["hp"]), int(P["max_hp"]), int(P["mp"]), int(P["max_mp"])], 
		"Золото: %d   Убито врагов: %d" % [int(P["gold"]), int(P["kills"])], 
		"Заданий выполнено: %d" % int(Game.state["quests_done"]), 
		"Броня: %s   Шлем: %s" % [Db.iname(P["equip"]["armor"]) if P["equip"]["armor"] != "" else "—", Db.iname(P["equip"]["head"]) if P["equip"]["head"] != "" else "—"], 
		"Обувь: %s   Украшение: %s" % [Db.iname(P["equip"].get("feet", "")) if P["equip"].get("feet", "") != "" else "—", Db.iname(P["equip"].get("acc", "")) if P["equip"].get("acc", "") != "" else "—"], 
		"Защита: %d   Гильдия: %s" % [int(Game.gear("def")), _guild_rank_name()], 
	]
	for l in lines:
		col.add_child(UI.label(l, 11))
	col.add_child(UI.label("Семья", 13, UI.GOLD))
	var sp: Dictionary = Game.state["spouse"]
	if sp.is_empty():
		col.add_child(UI.label("Пока нет супруга. Подружитесь с жителем, ходите на свидания и сделайте предложение с кольцом.", 10, Color(0.8, 0.75, 0.9)))
		col.get_child(col.get_child_count() - 1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		col.add_child(UI.label("♥ %s (в браке с %d дня)" % [sp["name"], int(sp.get("wed_day", 1))], 11, Color(1, 0.6, 0.75)))
	for c in Game.state["children"]:
		col.add_child(UI.label("  Ребёнок: %s" % c["name"], 10))
	col.add_child(UI.button("Пограничный совет", null, func(): preload("res://scripts/frontier.gd").council(self)))
	col.add_child(UI.label("Королевства", 13, UI.GOLD))
	var rep: Dictionary = Game.state["rep"]
	if rep.is_empty():
		col.add_child(UI.label("Выполняйте задания жителей, чтобы заслужить титулы.", 10, Color(0.8, 0.75, 0.9)))
	for k in rep.keys():
		var kk: PackedStringArray = str(k).split(",")
		var nm: String = world.gen.kingdom_name(Vector2i(int(kk[0]), int(kk[1])))
		col.add_child(UI.label("%s: %s (репутация %d)" % [nm, world.quests.title_for(int(rep[k])), int(rep[k])], 10))



func open_npc(npc) -> void :
	preload("res://scripts/living_world.gd").remember(npc.nid)
	if window != null:
		_close()
	talks.talk(npc)


func _guild_rank_name() -> String:
	return talks.rank_name()


func _add_aff(npc, n: int) -> void :
	var r: Dictionary = npc.rel()
	var before: = int(r.get("aff", 0))
	r["aff"] = clamp(before + n, -20, 100)
	if n > 0:
		float_text(npc.position + Vector2(0, -60), "♥ +%d" % n, Color(1, 0.5, 0.7))
	if int(r["aff"]) >= 40 and str(r.get("status", "")) == "":
		r["status"] = "friend"
		toast("%s теперь ваш друг!" % npc.npc_name, Color(1, 0.7, 0.85))


func _romance_buttons(grid: GridContainer, npc, r: Dictionary, bs: Vector2) -> void :
	if npc.is_child or npc.job in ["king", "queen"]:
		return
	var aff: = int(r.get("aff", 0))
	var st: = str(r.get("status", ""))
	var day: int = Game.day()
	var married: bool = not Game.state["spouse"].is_empty()
	if npc.role == "spouse":
		grid.add_child(UI.button("Обнять", load("res://assets/ui/ui_heart.png"), func():
			if int(r.get("hug_day", -1)) != day:
				r["hug_day"] = day
				r["aff"] = min(100, aff + 3)
			toast("%s крепко обнимает вас" % npc.npc_name, Color(1, 0.7, 0.85)), bs))
		if Game.is_night():
			grid.add_child(UI.button("Провести ночь", load("res://assets/icons/bed.png"), func(): _night_together(npc), bs))
		return
	if married or npc.role != "":
		return
	if aff >= 30 and st in ["friend", ""]:
		grid.add_child(UI.button("Флиртовать", load("res://assets/ui/ui_heart.png"), func():
			if int(r.get("flirt_day", -1)) == day:
				toast("%s смущённо улыбается: «Не сегодня...»" % npc.npc_name, Color(1, 0.7, 0.85))
				return
			r["flirt_day"] = day
			var ok: = randf() < 0.5 + aff / 200.0
			if ok:
				_add_aff(npc, 6)
				toast("%s краснеет и смеётся" % npc.npc_name, Color(1, 0.7, 0.85))
			else:
				_add_aff(npc, -2)
				toast("%s смотрит на вас с недоумением" % npc.npc_name, Color(0.9, 0.8, 0.8)), bs))
	if aff >= 60 and st == "friend":
		grid.add_child(UI.button("Пригласить на свидание", load("res://assets/icons/pie.png"), func():
			r["status"] = "dating"
			_add_aff(npc, 10)
			_close()
			_scene([
				["", "Вы с %s гуляете по городу до самого заката..." % npc.npc_name], 
				["", "Смеётесь, делитесь историями и смотрите, как зажигаются фонари."], 
				["", "%s: «Мне давно не было так хорошо. Давай встречаться?»" % npc.npc_name], 
				["", "Теперь вы встречаетесь! ♥"], 
			]), bs))
	if st == "dating":
		if int(r.get("date_day", -1)) != day:
			grid.add_child(UI.button("Свидание", load("res://assets/icons/pie.png"), func():
				r["date_day"] = day
				_add_aff(npc, 5)
				toast("Чудесное свидание с %s ♥" % npc.npc_name, Color(1, 0.7, 0.85)), bs))
		var b: = UI.button("Сделать предложение", load("res://assets/icons/ring.png"), func(): _propose(npc), bs)
		b.disabled = Game.count_item("ring") <= 0 or aff < 85
		if b.disabled:
			b.tooltip_text = "Нужно обручальное кольцо и 85+ симпатии"
		grid.add_child(b)


func _propose(npc) -> void :
	if Game.state["home"].size() != 2:
		toast("Сначала обзаведитесь домом: поставьте кровать", Color(1, 0.6, 0.5))
		return
	Game.remove_item("ring", 1)
	var r: Dictionary = npc.rel()
	r["status"] = "spouse"
	var sp: = {"id": npc.nid, "name": npc.npc_name, "gender": npc.gender, "look": npc.look, "job": npc.job, "pers": npc.personality, 
		"likes": npc.likes, "aff": 90, "status": "spouse", "wed_day": Game.day(), "baby_due": -1.0}
	Game.state["spouse"] = sp
	_close()
	await world.cutscene.wedding(npc)
	npc.queue_free()
	world.spawn_family()
	world.autosave()
	banner("Свадьба!", "Теперь у вас есть семья")


func _night_together(npc) -> void :
	_close()
	var sp: Dictionary = Game.state["spouse"]
	fade( func():
		var m: float = Game.minutes()
		var target: = floorf(m / Game.DAY_MIN) * Game.DAY_MIN + 6.5 * 60.0
		if target <= m:
			target += Game.DAY_MIN
		Game.state["time"] = target
		var P: Dictionary = Game.P()
		P["hp"] = float(P["max_hp"])
		P["st"] = 100.0
		sp["aff"] = min(100, int(sp.get("aff", 80)) + 5)
		var married_days: int = Game.day() - int(sp.get("wed_day", Game.day()))
		if sp.get("want_kids", false) and float(sp.get("baby_due", -1.0)) < 0 and married_days >= 1 and Game.state["children"].size() < 4 and randf() < 0.5:
			sp["baby_due"] = Game.minutes() + Game.DAY_MIN * 2.0
			banner("Чудесная новость!", "%s ждёт ребёнка. Малыш появится через пару дней" % sp["name"])
		else:
			banner("Утро", "Вы проснулись рядом с любимым человеком ♥")
		world._family_morning()
		world.autosave())


func _fireworks() -> void :
	var p: Vector2 = world.player.position
	for i in 6:
		var tw: = create_tween()
		tw.tween_interval(i * 0.3)
		tw.tween_callback( func():
			var pp: = p + Vector2(randf_range(-120, 120), randf_range(-140, -40))
			world.fx(pp, "res://assets/fx/heal.png", 64, 64, 6, 10.0, Vector2(1.5, 1.5), Color.from_hsv(randf(), 0.6, 1.0))
			Game.sfx("boom.ogg", -14, 0.4))


func _gift_pick(npc) -> void :
	var r: Dictionary = npc.rel()
	if int(r.get("gift_day", -1)) == Game.day():
		talks.already_gifted(npc)
		return
	var v: = _window("Подарок для " + npc.npc_name, 420, 250)
	v.add_child(UI.label("Что подарить? Каждый житель любит своё.", 10, Color(0.85, 0.8, 0.95)))
	var grid: = GridContainer.new()
	grid.columns = 8
	v.add_child(grid)
	var inv: Array = Game.inv()
	for i in inv.size():
		var it: Dictionary = inv[i]
		if it.is_empty() or Db.item(it["id"]).get("t", "") in ["tool", "weapon", "quest"]:
			continue
		var b: = UI.slot(it, 40)
		b.pressed.connect( func():
			var id: String = it["id"]
			Game.remove_item(id, 1)
			r["gift_day"] = Game.day()
			_close()
			talks.gift_scene(npc, id))
		grid.add_child(b)
	v.add_child(UI.button("Назад", null, func(): open_npc(npc), Vector2(120, 28)))


func _offer_window(npc, q: Dictionary) -> void :
	var v: = _window(q["title"], 420, 220)
	var d: = UI.label(q["desc"], 12)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(380, 0)
	v.add_child(d)
	v.add_child(UI.label("Награда: %d золота, %d опыта, +%d репутации" % [q["gold"], q["xp"], q["rep"]], 11, UI.GOLD))
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	h.add_child(UI.button("Принять", load("res://assets/ui/ui_quest.png"), func():
		world.quests.accept(q)
		_close(), Vector2(150, 30)))
	h.add_child(UI.button("Отказаться", null, func():
		if npc is Node:
			open_npc(npc)
		else:
			_close(), Vector2(150, 30)))



class BoardGiver extends RefCounted:
	var nid: = ""
	var job: = "villager"
	var role: = ""
	var npc_name: = "Доска объявлений"
	var town: Dictionary = {}
	var home: = Vector2.ZERO
	var position: = Vector2.ZERO
	var is_child: = false


func open_board(t: Dictionary) -> void :
	var v: = _window("Доска объявлений — " + str(t["name"]), 460, 300)
	var center: Vector2 = world.town_center_px(t)
	var list: = _scroll(v)
	var found: = 0
	for i in 3:
		var g: = BoardGiver.new()
		g.nid = "board_%d_%d_%d" % [t["rx"], t["ry"], i]
		g.job = ["merchant", "hunter", "smith"][i]
		g.town = t
		g.home = center
		g.position = center
		var done: Array = world.quests.turn_in(g)
		for d in done:
			toast("Задание «%s» сдано!" % d, Color(0.7, 1, 0.7))
		var q = world.quests.offer_for(g)
		if q == null or world.quests.is_taken(q):
			continue
		found += 1
		var row: = PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0.9, 0.85, 0.72, 0.95), Color(0.45, 0.3, 0.15), 4, 2, 6))
		var h: = HBoxContainer.new()
		row.add_child(h)
		var lb: = UI.label("%s\n%s\nНаграда: %d зол." % [q["title"], q["desc"], q["gold"]], 10, Color(0.15, 0.1, 0.05))
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(320, 0)
		h.add_child(lb)
		var qq: Dictionary = q
		h.add_child(UI.button("Взять", null, func():
			world.quests.accept(qq)
			open_board(t), Vector2(70, 28)))
		list.add_child(row)
	if found == 0:
		list.add_child(UI.label("Сегодня новых объявлений нет. Загляните завтра.", 11))



func open_trade(npc) -> void :
	var v: = _window("Торговля: " + npc.npc_name, 560, 320)
	v.add_child(UI.label("Ваше золото: %d" % int(Game.P()["gold"]), 12, Color(1, 0.85, 0.3)))
	var h: = HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var lb: = VBoxContainer.new()
	lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lb)
	lb.add_child(UI.label("Купить", 13, UI.GOLD))
	var buy: = _scroll(lb)
	var mul: float = npc.price_mul() * (0.8 if world.weather != null and world.weather.fair_today() else 1.0)
	for id in npc.shop_list():
		var spec: String = str(npc.town.get("kinfo", {}).get("spec", ""))
		var it_t: String = str(Db.item(id).get("t", ""))
		var cheap: bool = spec != "" and (it_t == spec or (spec == "potion" and it_t == "spell"))
		var price: = int(ceil(Db.price(id) * 1.3 * mul * (0.75 if cheap else 1.0)))
		var b: = UI.button("%s — %d" % [Db.iname(id), price], Db.icon(id), func():
			if int(Game.P()["gold"]) < price:
				toast("Не хватает золота", Color(1, 0.5, 0.5))
				return
			if Game.add_item(id, 1) > 0:
				toast("Инвентарь полон!", Color(1, 0.5, 0.5))
				return
			Game.P()["gold"] = int(Game.P()["gold"]) - price
			preload("res://scripts/living_world.gd").traded(npc.town, 1)
			Game.sfx("coin.ogg", -6)
			world.quests.on_item()
			open_trade(npc), Vector2(0, 28), 10)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		buy.add_child(b)
	var rb: = VBoxContainer.new()
	rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(rb)
	rb.add_child(UI.label("Продать", 13, UI.GOLD))
	var sell: = _scroll(rb)
	var sm: = 0.5 * Game.perk("sell")
	var seen: = {}
	for s in Game.inv():
		if s.is_empty() or seen.has(s["id"]) or Db.item(s["id"]).get("t", "") == "quest":
			continue
		seen[s["id"]] = true
		var id2: String = s["id"]
		var sp: = int(max(1, Db.price(id2) * sm))
		var b2: = UI.button("%s ×%d — %d" % [Db.iname(id2), Game.count_item(id2), sp], Db.icon(id2), func():
			if Game.remove_item(id2, 1):
				Game.P()["gold"] = int(Game.P()["gold"]) + sp
				preload("res://scripts/living_world.gd").traded(npc.town, -1)
				Game.sfx("coin.ogg", -6)
				open_trade(npc), Vector2(0, 28), 10)
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sell.add_child(b2)
	v.add_child(UI.button("Назад", null, func(): open_npc(npc), Vector2(120, 26)))



func open_chest(n) -> void :
	var a: Dictionary = n.get_meta("p")
	var key: = "%d,%d" % [a["x"], a["y"]]
	var cont: Array = Game.state["containers"].get(key, [])
	if cont.size() != 24:
		cont = []
		for i in 24:
			cont.append({})
		Game.state["containers"][key] = cont
	Game.sfx("chest.ogg", -6)
	var v: = _window("Сундук", 600, 300)
	v.add_child(UI.label("Нажмите на предмет, чтобы переложить его", 9, Color(0.8, 0.75, 0.9)))
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var g1: = GridContainer.new()
	g1.columns = 6
	var g2: = GridContainer.new()
	g2.columns = 8
	var l1: = VBoxContainer.new()
	l1.add_child(UI.label("Сундук", 12, UI.GOLD))
	l1.add_child(g1)
	var l2: = VBoxContainer.new()
	l2.add_child(UI.label("Сумка", 12, UI.GOLD))
	l2.add_child(g2)
	h.add_child(l1)
	h.add_child(l2)
	for i in cont.size():
		var b: = UI.slot(cont[i], 30)
		b.pressed.connect( func():
			if cont[i].is_empty():
				return
			var left: int = Game.add_item(cont[i]["id"], int(cont[i]["c"]))
			if left > 0:
				cont[i]["c"] = left
			else:
				cont[i] = {}
			open_chest(n))
		g1.add_child(b)
	var inv: Array = Game.inv()
	for j in inv.size():
		var b2: = UI.slot(inv[j], 30)
		b2.pressed.connect( func():
			if inv[j].is_empty():
				return
			for k in cont.size():
				if cont[k].is_empty():
					cont[k] = inv[j]
					inv[j] = {}
					break
			open_chest(n))
		g2.add_child(b2)



func open_journal() -> void :
	var v: = _window("Журнал заданий", 480, 300)
	var tt: String = world.quests.tut_text()
	if tt != "":
		var tl: = UI.label(tt, 11, Color(0.7, 1, 0.7))
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(tl)
	var list: = _scroll(v)
	var qs: Array = world.quests.active()
	if qs.is_empty():
		list.add_child(UI.label("Нет активных заданий. Ищите «!» над жителями и доски объявлений у колодцев.", 11))
	for q in qs:
		var row: = PanelContainer.new()
		row.add_theme_stylebox_override("panel", UI.box(Color(0.14, 0.1, 0.2, 0.95), UI.GOLD if q.get("tracked", false) else UI.BORDER, 6, 2, 6))
		var h: = HBoxContainer.new()
		row.add_child(h)
		var st: = " ✔ Готово — сдать: " + str(q["giver_name"]) if q["state"] == "ready" else ""
		var lb: = UI.label("%s%s\n%s\nОт: %s (%s) · Награда %d зол." % [q["title"], st, q["desc"], q["giver_name"], q["town"], q["gold"]], 10)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(340, 0)
		h.add_child(lb)
		var vb: = VBoxContainer.new()
		h.add_child(vb)
		var qq: Dictionary = q
		vb.add_child(UI.button("Следить", null, func():
			for a in world.quests.active():
				a["tracked"] = false
			qq["tracked"] = true
			open_journal(), Vector2(80, 26), 10))
		vb.add_child(UI.button("Бросить", null, func():
			world.quests.active().erase(qq)
			if qq["type"] == "deliver":
				Game.remove_item("package", 1)
			open_journal(), Vector2(80, 26), 10))
		list.add_child(row)



func open_map() -> void :
	var v: = _window("Карта мира", 600, 340)
	var s: = vp()
	var mw: = int(min(560.0, s.x - 40))
	var mh: = int(min(260.0, s.y - 80))
	var scale: = 2
	var img: = Image.create(mw, mh, false, Image.FORMAT_RGBA8)
	var p: Vector2 = world.player.position if world.mode == "over" else world._v(Game.state["cave_return"])
	var ptx: = floori(p.x / 32.0)
	var pty: = floori(p.y / 32.0)
	var cols: = {0: Color(0.36, 0.62, 0.3), 1: Color(0.45, 0.68, 0.35), 2: Color(0.2, 0.42, 0.2), 3: Color(0.6, 0.5, 0.32), 4: Color(0.38, 0.3, 0.26), 5: Color(0.86, 0.78, 0.5), 6: Color(0.6, 0.6, 0.62), 7: Color(0.2, 0.4, 0.75)}
	var explored: Dictionary = Game.state["explored"]
	for y in mh:
		for x in mw:
			var tx: = ptx + (x - mw / 2) * scale
			var ty: = pty + (y - mh / 2) * scale
			var ck: = "%d,%d" % [floori(tx / 16.0), floori(ty / 16.0)]
			var seen: = false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if explored.has("%d,%d" % [floori(tx / 16.0) + dx, floori(ty / 16.0) + dy]):
						seen = true
			if not seen:
				img.set_pixel(x, y, Color(0.08, 0.06, 0.1))
				continue
			img.set_pixel(x, y, cols.get(world.gen.code(tx, ty), Color.MAGENTA))
	var tr: = TextureRect.new()
	tr.texture = ImageTexture.create_from_image(img)
	tr.custom_minimum_size = Vector2(mw, mh)
	tr.stretch_mode = TextureRect.STRETCH_KEEP
	v.add_child(tr)
	var marks: Node2D = Node2D.new()
	tr.add_child(marks)
	var to_map: = func(wp: Vector2) -> Vector2:
		return Vector2(mw / 2.0, mh / 2.0) + (wp / 32.0 - Vector2(ptx, pty)) / scale
	for k in Game.state["towns_known"].keys():
		var d: Array = Game.state["towns_known"][k]
		var mp: Vector2 = to_map.call(Vector2(float(d[0]), float(d[1])))
		if mp.x < 0 or mp.y < 0 or mp.x > mw or mp.y > mh:
			continue
		var lb: = Label.new()
		lb.add_theme_font_size_override("font_size", 9)
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		lb.add_theme_constant_override("outline_size", 3)
		if str(k).begins_with("town:"):
			lb.text = ("♛ " if d[3] else "■ ") + str(d[2])
			lb.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		elif str(k).begins_with("cave:"):
			lb.text = "◉ пещера"
			lb.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
		elif str(k).begins_with("dungeon:"):
			lb.text = "▼ подземелье"
			lb.add_theme_color_override("font_color", Color(0.85, 0.6, 1))
		elif str(k).begins_with("lair:"):
			var bk: String = str(d[2]) if d.size() > 2 else "witch"
			var dead_: = Game.day() - int(Game.state["flags"].get("lair_" + str(k).substr(5), -99)) < 4
			lb.text = ("☠ " + {"witch": "ведьма", "leshy": "леший", "sandworm": "червь"}.get(bk, "босс")) if not dead_ else "✓"
			lb.add_theme_color_override("font_color", Color(0.75, 1, 0.5))
		elif str(k).begins_with("caravan:"):
			lb.text = "⛟ караван" if not Game.flag("car_" + str(k).substr(8)) else "✓"
			lb.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
		else:
			lb.text = "⚔ логово" if not Game.flag("den_" + str(k).substr(4)) else "✓"
			lb.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
		lb.position = mp - Vector2(4, 8)
		tr.add_child(lb)
	if Game.state["home"].size() == 2:
		var hl: = UI.label("⌂ дом", 9, Color(0.6, 1, 0.6))
		hl.position = to_map.call(Vector2(int(Game.state["home"][0]) * 32, int(Game.state["home"][1]) * 32)) - Vector2(4, 8)
		tr.add_child(hl)
	var tp = world.quests.target_of(world.quests.tracked())
	if tp != null:
		var ql: = UI.label("✦", 14, Color(1, 0.85, 0.2))
		ql.position = to_map.call(tp) - Vector2(5, 9)
		tr.add_child(ql)
	var me: = UI.label("●", 12, Color(0.3, 1, 0.4))
	me.position = Vector2(mw / 2.0 - 4, mh / 2.0 - 9)
	tr.add_child(me)
	var tw: = me.create_tween().set_loops()
	tw.tween_property(me, "modulate:a", 0.3, 0.5)
	tw.tween_property(me, "modulate:a", 1.0, 0.5)
	var reg: Vector2i = world.gen.region_of(ptx, pty)
	v.add_child(UI.label("Королевство: %s   ·   ● вы   ✦ цель   ♛ столица" % world.gen.kingdom_name(world.gen.kingdom_key(reg.x, reg.y)), 10, Color(0.85, 0.8, 0.95)))



func open_pause() -> void :
	var v: = _window("Пауза", 340, 348 if Ya.has_ads() else 330)
	v.add_child(UI.button("Продолжить", load("res://assets/ui/ui_sword.png"), func(): _close(), Vector2(0, 32)))
	v.add_child(UI.button("Сохранить игру", load("res://assets/ui/ui_book.png"), func():
		world.autosave()
		toast("Игра сохранена", Color(0.7, 1, 0.7)), Vector2(0, 32)))
	v.add_child(UI.label("Музыка", 10))
	var ms: = HSlider.new()
	ms.min_value = 0
	ms.max_value = 1
	ms.step = 0.05
	ms.value = float(Game.settings["music"])
	ms.value_changed.connect( func(x):
		Game.settings["music"] = x
		Game.save_settings())
	v.add_child(ms)
	v.add_child(UI.label("Звуки", 10))
	var ss: = HSlider.new()
	ss.min_value = 0
	ss.max_value = 1
	ss.step = 0.05
	ss.value = float(Game.settings["sfx"])
	ss.value_changed.connect( func(x):
		Game.settings["sfx"] = x
		Game.save_settings())
	v.add_child(ss)
	if Ya.has_ads():
		var gb: = UI.button("Подарок за рекламу: 150 зол. + зелье" if Ya.gift_ready() else "Подарок будет через %d сек" % Ya.gift_wait(), load("res://assets/ui/ui_bag.png"), func(): pass, Vector2(0, 32))
		gb.disabled = not Ya.gift_ready()
		gb.pressed.connect( func():
			if not Ya.gift_ready() or not Ya.rewarded():
				return
			var ok: bool = await Ya.reward_done
			if ok:
				Game.P()["gold"] = int(Game.P()["gold"]) + 150
				var pot: String = ["potion_hp", "potion_luck", "potion_regen", "potion_wisdom", "potion_giant"].pick_random()
				Game.add_item(pot, 1)
				toast("+150 золота и %s" % str(Db.ITEMS[pot]["n"]), Color(1, 0.9, 0.5))
				gb.disabled = true
				gb.text = "Подарок получен!")
		v.add_child(gb)
	v.add_child(UI.button("Графика", null, open_graphics, Vector2(0, 28)))
	v.add_child(UI.button("Сохранить и выйти в меню", load("res://assets/ui/ui_exit.png"), func(): world.go_menu(), Vector2(0, 32)))



func open_graphics() -> void:
	var v := _window("Графика", 360, 260)
	UI.graphics_controls(v)
	v.add_child(UI.button("Назад", null, open_pause, Vector2(0, 30)))


func _scene(lines: Array, cb: Callable = Callable()) -> void :
	_close(false)
	_set_modal(true)
	window = Control.new()
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(window)
	var bg: = ColorRect.new()
	bg.color = Color(0.03, 0.01, 0.05, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(bg)
	var l: = UI.label("", 15, Color(0.97, 0.92, 1), HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left = 50
	l.offset_right = -50
	window.add_child(l)
	var hint: = UI.label("нажмите, чтобы продолжить", 9, Color(0.6, 0.55, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position.y -= 24
	window.add_child(hint)
	var idx: = [0]
	var show: = func():
		l.text = str(lines[idx[0]][1])
		l.visible_ratio = 0.0
		l.create_tween().tween_property(l, "visible_ratio", 1.0, max(0.5, l.text.length() * 0.025))
	show.call()
	var btn: = Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.add_child(btn)
	btn.pressed.connect( func():
		if l.visible_ratio < 1.0:
			l.visible_ratio = 1.0
			return
		idx[0] += 1
		if idx[0] >= lines.size():
			_close()
			if cb.is_valid():
				cb.call()
			return
		Game.sfx("page.ogg", -14)
		show.call())


func story_intro() -> void :
	var P: Dictionary = Game.P()
	var t: Dictionary = world.gen.town(1, 1)
	_scene([
		["", "Много лет мир тонул во тьме. Мёртвые поднимались из земли, а чудища выходили из пещер."], 
		["", "Но королевства выстояли. Люди отстроили города и снова пашут землю."], 
		["", "Ты — %s, %s. Ты пришёл%s к стенам столицы %s, чтобы начать новую жизнь." % [P["name"], Db.PROFESSIONS[P["prof"]]["n"].to_lower(), "а" if P["gender"] == "f" else "", t["name"]]], 
		["", "Мир бесконечен. Строй дом, расти урожай, сражайся, торгуй, люби. Твоя история — в твоих руках."], 
	], func(): banner(str(t["name"]), "Столица королевства " + str(t["kingdom"])))


func show_death() -> void :
	var v: = _window("Вы пали...", 340, 240 if Ya.has_ads() else 200)
	var l: = UI.label("Вас нашли и выходили добрые люди.\nЧасть золота потеряна.", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if Ya.has_ads():
		v.add_child(UI.button("Воскреснуть здесь (реклама)", load("res://assets/ui/ui_crown.png"), func():
			if not Ya.rewarded():
				return
			var ok: bool = await Ya.reward_done
			if ok and world.player.dead:
				_close()
				world.player.revive(world.player.position)
				toast("Вы снова в строю! Золото сохранено", Color(1, 0.9, 0.5)), Vector2(0, 34)))
	v.add_child(UI.button("Очнуться", load("res://assets/icons/potion_hp.png"), func():
		_close()
		world.respawn()
		Ya.interstitial(), Vector2(0, 34)))
