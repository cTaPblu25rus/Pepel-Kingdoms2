extends Node




const UI: = preload("res://scripts/ui.gd")
const REACH: = 9.0 * 32.0

var hud
var world
var active: = false
var tool: = "place"
var item: = ""
var rot: = 0
var carry = null
var bar: PanelContainer
var info: Label
var ghost: Sprite2D
var sel_box: Line2D
var touch_idx: = -1
var last_tile: = Vector2i(999999, 999999)
var hover: = Vector2i.ZERO
var has_hover: = false
var _btns: = {}
var _warn_t: = 0


func _init(h) -> void :
	hud = h
	world = h.world


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	ghost = Sprite2D.new()
	ghost.centered = false
	ghost.z_index = 30
	ghost.visible = false
	world.fx_layer.add_child(ghost)
	sel_box = Line2D.new()
	sel_box.width = 1.5
	sel_box.default_color = Color(1, 0.9, 0.3, 0.9)
	sel_box.z_index = 31
	sel_box.closed = true
	sel_box.visible = false
	world.fx_layer.add_child(sel_box)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UI.box(Color(0.08, 0.05, 0.12, 0.88), UI.GOLD, 8, 2, 4))
	bar.visible = false
	hud.root.add_child(bar)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	bar.add_child(v)
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	v.add_child(h)
	_btns["pick"] = UI.button("", load("res://assets/ui/ui_bag.png"), func(): open_palette(), Vector2(34, 30))
	_btns["rot"] = UI.button("", load("res://assets/ui/ui_rotate.png"), func(): rotate(), Vector2(34, 30))
	_btns["place"] = UI.button("", load("res://assets/ui/ui_build.png"), func(): set_tool("place"), Vector2(34, 30))
	_btns["hammer"] = UI.button("", load("res://assets/ui/ui_hammer.png"), func(): set_tool("hammer"), Vector2(34, 30))
	_btns["move"] = UI.button("", load("res://assets/ui/ui_move.png"), func(): set_tool("move"), Vector2(34, 30))
	_btns["exit"] = UI.button("✕", null, func(): toggle(false), Vector2(30, 30), 12)
	for k in ["pick", "rot", "place", "hammer", "move", "exit"]:
		h.add_child(_btns[k])
	info = UI.label("", 9, Color(1, 0.95, 0.8))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(214, 0)
	v.add_child(info)


func toggle(on: bool) -> void :
	active = on
	bar.visible = on
	carry = null
	if on:
		if item == "" or Game.count_item(item) <= 0:
			var sid: String = Game.selected_id()
			item = sid if Db.item(sid).get("t", "") == "place" else _first_owned()
		tool = "place"
		hud.toast("Строительство: касайтесь земли, чтобы ставить. Протяните пальцем — построите ряд.", Color(1, 0.9, 0.6))
	_refresh()


func _first_owned() -> String:
	for s in Game.inv():
		if not s.is_empty() and Db.item(s["id"]).get("t", "") == "place":
			return s["id"]
	return ""


func set_tool(t: String) -> void :
	tool = t
	carry = null
	_refresh()


func rotate() -> void :
	var oid: = item
	if tool == "move" and carry != null and is_instance_valid(carry):
		oid = carry.get_meta("p")["o"]
	var n: int = world.rot_count(oid)
	if n <= 1:
		hud.toast("Этот предмет нельзя повернуть", Color(0.9, 0.85, 0.8))
		return
	rot = (rot + 1) % n
	Game.sfx("click.ogg", -8)
	_refresh()


func _refresh() -> void :
	if not active:
		ghost.visible = false
		sel_box.visible = false
		return
	var col_on: = UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6)
	for k in ["place", "hammer", "move"]:
		var b: Button = _btns[k]
		if k == tool:
			b.add_theme_stylebox_override("normal", col_on)
		else:
			b.remove_theme_stylebox_override("normal")
	var t: = ""
	match tool:
		"place":
			t = "Ставить: %s ×%d" % [Db.iname(item), Game.count_item(item)] if item != "" else "Ставить: нажмите на сумку и выберите постройку"
		"hammer":
			t = "Снести: коснитесь постройки — она вернётся в сумку"
		"move":
			t = "Перенести: коснитесь постройки, потом нового места" if carry == null else "Куда поставить «%s»? (можно повернуть)" % Db.iname(carry.get_meta("p")["o"])
	info.text = t
	bar.reset_size()
	var s: Vector2 = hud.vp()
	bar.position = Vector2(6, 116)



func open_palette(cat: String = "") -> void :
	var owned: = {}
	for s in Game.inv():
		if not s.is_empty() and Db.item(s["id"]).get("t", "") == "place":
			owned[s["id"]] = true
	if cat == "":
		cat = str(Db.item(item).get("cat", "wall")) if item != "" else "wall"
	var v: VBoxContainer = hud._window("Что строить?", 560, 320)
	var tabs: = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	v.add_child(tabs)
	for c in Db.BUILD_CATS:
		var cc: String = c[0]
		var b: = UI.button(c[1], null, func(): open_palette(cc), Vector2(0, 26), 10)
		if cc == cat:
			b.add_theme_stylebox_override("normal", UI.box(Color(0.38, 0.26, 0.15, 1.0), UI.GOLD, 6, 2, 6))
		tabs.add_child(b)
	var list: VBoxContainer = hud._scroll(v)
	var grid: = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	list.add_child(grid)
	var any: = false
	for id in Db.ITEMS.keys():
		var it: Dictionary = Db.ITEMS[id]
		if it.get("t", "") != "place" or str(it.get("cat", "")) != cat or id == "plot":
			continue
		var have: int = Game.count_item(id)
		var rec: = _recipe(id)
		if have <= 0 and rec.is_empty():
			continue
		any = true
		var row: = HBoxContainer.new()
		row.custom_minimum_size = Vector2(255, 40)
		var ic: = UI.icon_rect(Db.icon(id), 34)
		row.add_child(ic)
		var txt: = "%s\nЕсть: %d" % [Db.iname(id), have]
		if have <= 0:
			txt = "%s\n%s: %s" % [Db.iname(id), Db.STATION_NAMES.get(rec["st"], ""), _need_text(rec)]
		var lb: = UI.label(txt, 9, Color(1, 1, 1) if have > 0 else Color(0.75, 0.7, 0.8))
		lb.custom_minimum_size = Vector2(150, 0)
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lb)
		var iid: String = id
		if have > 0:
			row.add_child(UI.button("Взять", null, func():
				item = iid
				rot = 0
				tool = "place"
				hud._close()
				_refresh(), Vector2(60, 28), 10))
		elif Game.can_craft(rec) and rec["st"] in hud.stations_near():
			row.add_child(UI.button("Сделать", null, func():
				hud._craft(rec)
				open_palette(cat), Vector2(60, 28), 10))
		grid.add_child(row)
	if not any:
		list.add_child(UI.label("Нет предметов этой категории. Сделайте их на верстаке, в плавильне или в столярной мастерской.", 10))


func _recipe(id: String) -> Dictionary:
	for r in Db.RECIPES:
		if r["o"] == id:
			return r
	return {}


func _need_text(r: Dictionary) -> String:
	var parts: Array = []
	for k in r["need"].keys():
		parts.append("%s %d" % [Db.iname(k), int(r["need"][k])])
	return ", ".join(parts)



func _world_pos(screen: Vector2) -> Vector2:
	return world.get_viewport().get_canvas_transform().affine_inverse() * screen


func _unhandled_input(ev: InputEvent) -> void :
	if not active or hud.modal:
		return
	var pos: = Vector2.ZERO
	var pressed: = false
	var drag: = false
	var idx: = 0
	if ev is InputEventScreenTouch:
		pos = ev.position
		pressed = ev.pressed
		idx = ev.index
		if idx == hud.joy.idx:
			return
		if pressed and _blocked(pos):
			return
		if pressed:
			touch_idx = idx
			last_tile = Vector2i(999999, 999999)
		elif idx == touch_idx:
			touch_idx = -1
			return
		else:
			return
	elif ev is InputEventScreenDrag:
		if ev.index != touch_idx:
			return
		pos = ev.position
		drag = true
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
		pos = ev.position
		if not ev.pressed:
			touch_idx = -1
			return
		if _blocked(pos):
			return
		touch_idx = 0
		last_tile = Vector2i(999999, 999999)
	elif ev is InputEventMouseMotion and touch_idx == 0 and not DisplayServer.is_touchscreen_available():
		pos = ev.position
		drag = true
	else:
		return
	var wp: = _world_pos(pos)
	var t: Vector2i = world.tile_of(wp)
	hover = t
	has_hover = true
	if drag and (t == last_tile or tool != "place"):
		return
	last_tile = t
	get_viewport().set_input_as_handled()
	apply_at(t, drag)



func _blocked(p: Vector2) -> bool:
	var s: Vector2 = hud.vp()
	if p.y > s.y - 40 or p.y < 70:
		return true
	if p.x > s.x - 150 and p.y > s.y - 150:
		return true
	return false


func apply_at(t: Vector2i, drag: bool = false) -> void :
	var center: = Vector2(t.x * 32 + 16, t.y * 32 + 16)
	if center.distance_to(world.player.position) > REACH:
		if not drag:
			hud.toast("Слишком далеко — подойдите ближе", Color(1, 0.7, 0.5))
		return
	match tool:
		"place":
			if item == "" or Game.count_item(item) <= 0:
				if not drag:
					open_palette()
				return
			var oid: String = Db.item(item)["obj"] if Db.item(item).has("obj") else item
			if world.place(t, item, {}, rot):
				Game.remove_item(item, 1)
				world.player.body.play("thrust")
				if Db.item(item).get("bed", false) and Game.state["home"].is_empty():
					Game.state["home"] = [t.x, t.y]
					hud.banner("Новый дом!", "Кровать отмечает ваш дом. Здесь вы будете просыпаться")
				world.quests.on_item()
				if Game.count_item(item) <= 0:
					hud.toast("«%s» закончились" % Db.iname(item), Color(1, 0.8, 0.5))
			elif not drag and Time.get_ticks_msec() - _warn_t > 1200:
				_warn_t = Time.get_ticks_msec()
				hud.toast("Сюда нельзя поставить" + (" — это земля города" if not world.gen.town_for_tile(t.x, t.y, 2).is_empty() else ""), Color(1, 0.6, 0.5))
			if oid == "":
				pass
		"hammer":
			var n = world.placed_at(t, true)
			if n == null:
				hud.toast("Здесь нет постройки", Color(0.9, 0.85, 0.8))
				return
			world.player.body.play("slash")
			world.remove_placed(n, true)
		"move":
			if carry == null or not is_instance_valid(carry):
				var n2 = world.placed_at(t, true)
				if n2 == null:
					return
				carry = n2
				rot = int(n2.get_meta("p").get("r", 0))
				Game.sfx("click.ogg", -6)
			else:
				if world.move_placed(carry, t, rot):
					carry = null
				else:
					hud.toast("Сюда нельзя перенести", Color(1, 0.6, 0.5))
	_refresh()



func tick() -> void :
	if not active or hud.modal:
		ghost.visible = false
		sel_box.visible = false
		if active and not hud.modal:
			pass
		bar.visible = active and not hud.modal
		return
	bar.visible = true
	var t: Vector2i = hover if has_hover else world.player.front_tile()
	if not has_hover:
		t = world.player.front_tile()
	if world.tile_of(world.player.position).distance_to(t) > 8:
		t = world.player.front_tile()
	sel_box.visible = false
	ghost.visible = false
	match tool:
		"place":
			if item == "" or Game.count_item(item) <= 0:
				return
			_ghost(item, t, rot, world.can_place(t, item, rot))
		"hammer":
			var n = world.placed_at(t, true)
			if n != null:
				_box(world._fp_of(n), Color(1, 0.4, 0.3))
		"move":
			if carry != null and is_instance_valid(carry):
				var oid: String = carry.get_meta("p")["o"]
				carry.remove_from_group("placed")
				var ok: bool = world.can_place(t, oid, rot)
				carry.add_to_group("placed")
				_ghost(oid, t, rot, ok)
				_box(world._fp_of(carry), Color(0.5, 0.8, 1))
			else:
				var n2 = world.placed_at(t, true)
				if n2 != null:
					_box(world._fp_of(n2), Color(0.5, 0.8, 1))


func _ghost(oid: String, t: Vector2i, r: int, ok: bool) -> void :
	var it: Dictionary = Db.item(oid)
	var tex: Texture2D = Game.res("res://assets/obj/%s.png" % world.sprite_for(oid, r)) if oid != "campfire" else Db.icon("campfire")
	if tex == null:
		return
	ghost.texture = tex
	ghost.flip_h = world.is_mirrored(oid, r)
	var pos: Vector2 = world.placed_pos(oid, t)
	ghost.position = Vector2(pos.x - tex.get_width() / 2.0, pos.y + 2 - tex.get_height())
	ghost.modulate = Color(0.5, 1, 0.5, 0.6) if ok else Color(1, 0.35, 0.35, 0.5)
	ghost.visible = true
	_box(world.fp_rect(oid, t, r), Color(0.5, 1, 0.5) if ok else Color(1, 0.4, 0.4))


func _box(r: Rect2i, col: Color) -> void :
	var a: = Vector2(r.position * 32)
	var b: = Vector2(r.end * 32)
	sel_box.points = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
	sel_box.default_color = col
	sel_box.visible = true
