extends RefCounted


const GOLD: = Color(0.95, 0.78, 0.35)
const BG: = Color("#172330f8")
const BG2: = Color(0.16, 0.11, 0.22, 0.95)
const BORDER: = Color("#ad895e")


static func graphics_controls(parent: Control) -> void:
	parent.add_child(label("Качество графики", 11, GOLD))
	var quality := OptionButton.new()
	for name in Game.GRAPHICS_NAMES:
		quality.add_item(name)
	quality.select(Game.graphics_quality())
	quality.item_selected.connect(func(index: int):
		Game.settings["quality"] = index
		Game.save_settings())
	parent.add_child(quality)
	parent.add_child(label("Ограничение FPS", 11, GOLD))
	var fps := OptionButton.new()
	for cap in Game.FPS_LIMITS:
		fps.add_item("Без лимита" if cap == 0 else str(cap))
	fps.select(maxi(0, Game.FPS_LIMITS.find(int(Game.settings["fps_limit"]))))
	fps.item_selected.connect(func(index: int):
		Game.settings["fps_limit"] = Game.FPS_LIMITS[index]
		Game.save_settings())
	parent.add_child(fps)
	var counter := CheckButton.new()
	counter.text = "Показывать FPS"
	counter.button_pressed = bool(Game.settings["show_fps"])
	counter.toggled.connect(func(value: bool):
		Game.settings["show_fps"] = value
		Game.save_settings())
	parent.add_child(counter)


static func box(bg: Color, border: Color, radius: int = 8, bw: int = 2, margin: int = 8) -> StyleBoxFlat:
	var sb: = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func make_theme() -> Theme:
	var th: = Theme.new()
	th.default_font = Game.font
	th.default_font_size = 12
	th.set_stylebox("panel", "Panel", box(BG, BORDER))
	th.set_stylebox("panel", "PanelContainer", box(BG, BORDER, 8, 2, 10))
	var n: = box(Color("#233849"), Color("#987551"), 3, 2, 6)
	var h: = box(Color("#345263"), GOLD, 3, 2, 6)
	var p: = box(Color(0.38, 0.26, 0.15, 1.0), GOLD, 6, 2, 6)
	var d: = box(Color(0.14, 0.12, 0.16, 0.8), Color(0.3, 0.28, 0.34), 6, 2, 6)
	th.set_stylebox("normal", "Button", n)
	th.set_stylebox("hover", "Button", h)
	th.set_stylebox("pressed", "Button", p)
	th.set_stylebox("disabled", "Button", d)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color(1, 0.96, 0.9))
	th.set_color("font_hover_color", "Button", GOLD)
	th.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.52, 0.58))
	th.set_constant("h_separation", "Button", 6)
	th.set_color("font_color", "Label", Color(0.95, 0.92, 1))
	th.set_stylebox("normal", "LineEdit", box(Color(0.06, 0.04, 0.09), BORDER, 6, 2, 6))
	th.set_stylebox("focus", "LineEdit", box(Color(0.06, 0.04, 0.09), GOLD, 6, 2, 6))
	th.set_stylebox("grabber_area", "HSlider", box(GOLD, GOLD, 3, 0, 2))
	th.set_stylebox("slider", "HSlider", box(Color(0.2, 0.15, 0.25), BORDER, 3, 1, 2))
	th.set_stylebox("panel", "TabContainer", box(BG, BORDER))
	th.set_stylebox("tab_selected", "TabContainer", box(BG2, GOLD, 6, 2, 6))
	th.set_stylebox("tab_unselected", "TabContainer", box(Color(0.1, 0.07, 0.14), BORDER, 6, 2, 6))
	th.set_stylebox("tab_hovered", "TabContainer", box(BG2, BORDER, 6, 2, 6))
	var sv: = StyleBoxFlat.new()
	sv.bg_color = Color(0.6, 0.48, 0.85, 0.7)
	sv.set_corner_radius_all(3)
	th.set_stylebox("grabber", "VScrollBar", sv)
	th.set_stylebox("grabber_highlight", "VScrollBar", sv)
	th.set_stylebox("grabber_pressed", "VScrollBar", sv)
	th.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 3, 0, 2))
	return th


static func label(text: String, size: int = 12, col: Color = Color(0.95, 0.92, 1), align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	return l


static func title(text: String, size: int = 18) -> Label:
	var l: = label(text, size, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_font_override("font", Game.bold_font)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.05, 0.15))
	l.add_theme_constant_override("outline_size", 5)
	return l


static func button(text: String, icon: Texture2D = null, cb: Callable = Callable(), min_size: Vector2 = Vector2(0, 30), fs: int = 12) -> Button:
	var b: = Button.new()
	b.text = text
	if icon != null:
		b.icon = icon
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", int(min_size.y - 8))
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", fs)
	b.focus_mode = Control.FOCUS_NONE
	b.pivot_offset = min_size / 2.0
	if cb.is_valid():
		b.pressed.connect( func():
			Game.sfx("page.ogg", -14)
			press_anim(b)
			cb.call())
	return b


static func press_anim(c: Control) -> void :
	c.pivot_offset = c.size / 2.0
	var tw: = c.create_tween()
	tw.tween_property(c, "scale", Vector2(0.9, 0.9), 0.05)
	tw.tween_property(c, "scale", Vector2(1, 1), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func pop_in(c: Control, delay: float = 0.0) -> void :
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(0.85, 0.85)
	c.modulate.a = 0.0
	var tw: = c.create_tween()
	tw.set_parallel(true)
	tw.tween_property(c, "scale", Vector2(1, 1), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.15).set_delay(delay)


static func slot(item: Dictionary, size: float = 40.0, selected: bool = false) -> Button:
	var b: = Button.new()
	b.custom_minimum_size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	var sb: = box(Color(0.12, 0.09, 0.17, 0.92), GOLD if selected else Color(0.4, 0.32, 0.55), 6, 2 if not selected else 3, 2)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", box(Color(0.2, 0.14, 0.28, 0.95), GOLD, 6, 2, 2))
	b.add_theme_stylebox_override("pressed", box(Color(0.3, 0.2, 0.12, 0.95), GOLD, 6, 2, 2))
	if not item.is_empty():
		var tr: = TextureRect.new()
		tr.texture = Db.icon(str(item["id"]))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 4
		tr.offset_top = 4
		tr.offset_right = -4
		tr.offset_bottom = -4
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
		if int(item.get("c", 1)) > 1:
			var l: = label(str(item["c"]), 9, Color(1, 1, 0.8))
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
			l.add_theme_constant_override("outline_size", 3)
			l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
			l.position -= Vector2(14, 12)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(l)
	return b


static func icon_rect(tex: Texture2D, size: float) -> TextureRect:
	var tr: = TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(size, size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
