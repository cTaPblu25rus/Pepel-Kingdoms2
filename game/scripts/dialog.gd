extends Node





const UI: = preload("res://scripts/ui.gd")
const LpcScript: = preload("res://scripts/lpc.gd")

signal advanced(choice: int)

var hud
var root: Control
var box: Panel
var portrait: Control
var por_frame: Panel
var por_char: Node2D
var name_plate: PanelContainer
var name_lbl: Label
var text_lbl: RichTextLabel
var hint: Label
var choices: GridContainer
var dim: ColorRect
var open: = false
var typing: = false
var _tw: Tween
var _choice_mode: = false
var _owned_modal: = false
var emo_layer: Node2D


func _init(h) -> void :
	hud = h


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.visible = false
	hud.root.add_child(root)
	dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.25)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_tap)
	root.add_child(dim)

	portrait = Control.new()
	portrait.clip_contents = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(portrait)
	por_frame = Panel.new()
	por_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	por_frame.add_theme_stylebox_override("panel", _frame_style(Color(0.18, 0.2, 0.3, 0.92)))
	portrait.add_child(por_frame)
	por_char = Node2D.new()
	por_char.set_script(LpcScript)
	portrait.add_child(por_char)
	emo_layer = Node2D.new()
	portrait.add_child(emo_layer)

	box = Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.gui_input.connect(_on_tap)
	box.add_theme_stylebox_override("panel", _frame_style(Color(0.1, 0.12, 0.2, 0.95)))
	root.add_child(box)
	text_lbl = RichTextLabel.new()
	text_lbl.bbcode_enabled = true
	text_lbl.fit_content = false
	text_lbl.scroll_active = false
	text_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_lbl.add_theme_font_override("normal_font", Game.bold_font)
	text_lbl.add_theme_font_size_override("normal_font_size", 13)
	text_lbl.add_theme_color_override("default_color", Color(0.97, 0.95, 0.9))
	text_lbl.add_theme_constant_override("outline_size", 3)
	text_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	box.add_child(text_lbl)
	hint = UI.label("▼", 12, UI.GOLD)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hint)
	name_plate = PanelContainer.new()
	name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_plate.add_theme_stylebox_override("panel", _frame_style(Color(0.12, 0.14, 0.22, 0.98), 4))
	root.add_child(name_plate)
	name_lbl = UI.label("", 12, Color(1, 0.95, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	name_lbl.add_theme_font_override("font", Game.bold_font)
	name_plate.add_child(name_lbl)
	choices = GridContainer.new()
	choices.add_theme_constant_override("h_separation", 4)
	choices.add_theme_constant_override("v_separation", 3)
	root.add_child(choices)
	hud.get_viewport().size_changed.connect(_layout)
	_layout()


func _frame_style(bg: Color, margin: int = 10) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.78, 0.72, 0.55)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 3
	sb.set_content_margin_all(margin)
	sb.expand_margin_left = 0
	return sb


func _layout() -> void :
	var s: Vector2 = hud.vp()
	var bh: = 92.0
	box.position = Vector2(118, s.y - bh - 6)
	box.size = Vector2(s.x - 124, bh)
	text_lbl.position = Vector2(14, 12)
	text_lbl.size = Vector2(box.size.x - 40, bh - 18)
	hint.position = Vector2(box.size.x - 22, bh - 22)
	portrait.position = Vector2(6, s.y - 176)
	portrait.size = Vector2(124, 150)
	por_frame.size = portrait.size
	por_char.position = Vector2(62, 205)
	por_char.scale = Vector2(3.8, 3.8)
	name_plate.position = Vector2(4, s.y - 34)
	name_plate.size = Vector2(124, 28)




func begin() -> void :
	if open:
		return
	open = true
	if hud.window != null:
		hud._close(false)
	_owned_modal = not hud.modal
	hud._set_modal(true)
	root.visible = true
	box.modulate.a = 0.0
	portrait.modulate.a = 0.0
	var tw: = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(box, "modulate:a", 1.0, 0.15)
	tw.tween_property(portrait, "modulate:a", 1.0, 0.2)


func end() -> void :
	if not open:
		return
	open = false
	root.visible = false
	emote("")
	_clear_choices()
	hud._set_modal(false)



func _set_speaker(who) -> void :
	var nm: = ""
	var look: = {}
	var t: = ""
	if typeof(who) == TYPE_STRING:
		if who == "player":
			nm = str(Game.P()["name"])
			look = Game.P()["look"]
		else:
			nm = who
	elif typeof(who) == TYPE_DICTIONARY:
		nm = str(who.get("name", ""))
		look = who.get("look", {})
		t = str(who.get("title", ""))
	elif who != null and is_instance_valid(who):
		nm = who.npc_name
		look = who.look
		t = who.title()
	name_lbl.text = nm
	name_plate.visible = nm != ""
	portrait.visible = not look.is_empty()
	if not look.is_empty():
		por_char.set_look(look)
		por_char.dir = 2
		por_char.walk(false)
	if t != "" and nm != "":
		name_lbl.text = nm
	box.position.x = 118 if portrait.visible else 6
	box.size.x = hud.vp().x - box.position.x - 6
	text_lbl.size.x = box.size.x - 40
	hint.position.x = box.size.x - 22



func emote(kind: String) -> void :
	for c in emo_layer.get_children():
		c.queue_free()
	if kind == "" or not portrait.visible:
		return
	var tw_base: = por_char.position
	match kind:
		"blush", "shy", "hearts":
			for cx in [38.0, 86.0]:
				var b: = Polygon2D.new()
				var pts: = PackedVector2Array()
				for i in 16:
					var a: = i * TAU / 16.0
					pts.append(Vector2(cx + cos(a) * 9.0, 116.0 + sin(a) * 4.5))
				b.polygon = pts
				b.color = Color(1, 0.35, 0.45, 0.0)
				emo_layer.add_child(b)
				b.create_tween().tween_property(b, "color:a", 0.55, 0.4)
				for k in 3:
					var ln: = Line2D.new()
					ln.points = PackedVector2Array([Vector2(cx - 5 + k * 4, 113), Vector2(cx - 7 + k * 4, 119)])
					ln.width = 1.5
					ln.default_color = Color(0.85, 0.2, 0.3, 0.8)
					emo_layer.add_child(ln)
			if kind == "shy":
				var sw: = _emo_label("●", Color(0.6, 0.85, 1), Vector2(100, 40), 10)
				sw.create_tween().set_loops(3).tween_property(sw, "position:y", 46.0, 0.4)
			if kind == "hearts":
				for i in 6:
					var h: = _emo_label("♥", Color(1, 0.4, 0.6), Vector2(20 + (i * 19) % 90, 140), 14 + (i % 3) * 4)
					h.modulate.a = 0.0
					var tw: = h.create_tween()
					tw.tween_interval(i * 0.22)
					tw.tween_property(h, "modulate:a", 1.0, 0.15)
					tw.parallel().tween_property(h, "position:y", 10.0, 1.6).set_ease(Tween.EASE_OUT)
					tw.tween_property(h, "modulate:a", 0.0, 0.3)
			var bt: = por_char.create_tween()
			bt.tween_property(por_char, "position:y", tw_base.y - 6, 0.12)
			bt.tween_property(por_char, "position:y", tw_base.y, 0.18)
		"happy":
			var st: = _emo_label("✦", Color(1, 0.95, 0.5), Vector2(96, 20), 16)
			st.create_tween().set_loops(4).tween_property(st, "rotation", TAU, 0.6)
			var bt2: = por_char.create_tween()
			for i in 2:
				bt2.tween_property(por_char, "position:y", tw_base.y - 8, 0.12)
				bt2.tween_property(por_char, "position:y", tw_base.y, 0.14)
		"angry":
			var an: = _emo_label("╬", Color(1, 0.3, 0.2), Vector2(92, 18), 20)
			an.create_tween().set_loops(3).tween_property(an, "scale", Vector2(1.25, 1.25), 0.25)
			var sh: = por_char.create_tween()
			for i in 3:
				sh.tween_property(por_char, "position:x", tw_base.x - 3, 0.05)
				sh.tween_property(por_char, "position:x", tw_base.x + 3, 0.05)
			sh.tween_property(por_char, "position:x", tw_base.x, 0.05)
		"sad":
			_emo_label("…", Color(0.7, 0.75, 1), Vector2(90, 20), 20)
			var tear: = _emo_label("●", Color(0.6, 0.8, 1), Vector2(40, 108), 8)
			tear.create_tween().set_loops(2).tween_property(tear, "position:y", 140.0, 0.9)
		"surprise":
			var ex: = _emo_label("!", Color(1, 0.9, 0.3), Vector2(96, 6), 26)
			ex.scale = Vector2(0.2, 0.2)
			ex.create_tween().tween_property(ex, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _emo_label(t: String, col: Color, pos: Vector2, sz: int) -> Label:
	var l: = Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 3)
	l.position = pos
	emo_layer.add_child(l)
	return l


func say(who, text: String, emo: String = "") -> void :
	begin()
	_set_speaker(who)
	emote(emo)
	_clear_choices()
	_choice_mode = false
	_type(text)
	await advanced


func ask(who, text: String, opts: Array, emo: String = "") -> int:
	begin()
	_set_speaker(who)
	emote(emo)
	_clear_choices()
	_choice_mode = true
	_type(text)
	hint.visible = false
	var i: = 0
	var two: = opts.size() > 3
	var three: = opts.size() > 12
	choices.columns = 3 if three else (2 if two else 1)
	var bw: = 190.0 if three else (236.0 if two else 320.0)
	for o in opts:
		var b: = Button.new()
		b.text = str(o)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(bw, 28 if two else 30)
		b.add_theme_font_size_override("font_size", 11 if two else 12)
		b.add_theme_stylebox_override("normal", _btn_style(Color(0.12, 0.14, 0.24, 0.95)))
		b.add_theme_stylebox_override("hover", _btn_style(Color(0.24, 0.22, 0.38, 0.98)))
		b.add_theme_stylebox_override("pressed", _btn_style(Color(0.35, 0.28, 0.15, 1)))
		b.add_theme_stylebox_override("focus", _btn_style(Color(0.24, 0.22, 0.38, 0.98)))
		var idx: = i
		b.pressed.connect( func():
			Game.sfx("click.ogg", -8)
			_clear_choices()
			advanced.emit(idx))
		choices.add_child(b)
		b.modulate.a = 0.0
		b.create_tween().tween_property(b, "modulate:a", 1.0, 0.15).set_delay(0.04 * i)
		i += 1
	choices.reset_size()
	var cs: = choices.get_combined_minimum_size()
	var s: Vector2 = hud.vp()
	var avail: float = box.position.y - 10.0
	if cs.y > avail:
		choices.scale = Vector2.ONE * (avail / cs.y)
	else:
		choices.scale = Vector2.ONE
	choices.size = cs
	var real: = cs * choices.scale
	choices.position = Vector2(s.x - real.x - 8, box.position.y - real.y - 6)
	var r: int = await advanced
	return r


func _btn_style(bg: Color) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(0.78, 0.72, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(6)
	sb.content_margin_left = 12
	return sb


func _clear_choices() -> void :

	for c in choices.get_children():
		choices.remove_child(c)
		c.queue_free()
	choices.scale = Vector2.ONE


func _type(text: String) -> void :
	text_lbl.text = text
	text_lbl.visible_ratio = 0.0
	typing = true
	hint.visible = false
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = text_lbl.create_tween()
	_tw.tween_property(text_lbl, "visible_ratio", 1.0, clamp(text.length() * 0.022, 0.25, 2.2))
	_tw.tween_callback( func():
		typing = false
		hint.visible = not _choice_mode)


func _on_tap(ev: InputEvent) -> void :
	var tap: = false
	if ev is InputEventScreenTouch and ev.pressed:
		tap = true
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		tap = true
	if not tap or not open:
		return
	if typing:
		if _tw != null and _tw.is_valid():
			_tw.kill()
		text_lbl.visible_ratio = 1.0
		typing = false
		hint.visible = not _choice_mode
		return
	if _choice_mode:
		return
	advanced.emit(-1)


func _unhandled_input(ev: InputEvent) -> void :
	if not open:
		return
	if ev.is_action_pressed("use") or ev.is_action_pressed("ui_accept"):
		var fake: = InputEventMouseButton.new()
		fake.pressed = true
		fake.button_index = MOUSE_BUTTON_LEFT
		_on_tap(fake)
		get_viewport().set_input_as_handled()
