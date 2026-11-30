extends Node


const WorldScript: = preload("res://scripts/world.gd")
const MenuScript: = preload("res://scripts/menu.gd")

var current: Node = null


func _ready() -> void :
	Net.main = self
	if "--server" in OS.get_cmdline_user_args():
		_run_server.call_deferred()
		return
	show_menu()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--rec="):
			var tr = Node.new()
			tr.set_script(load("res://scripts/trailer.gd"))
			tr.main = self
			tr.scene = a.substr(6)
			add_child(tr)
		if a.begins_with("--auto"):
			var at = Node.new()
			at.set_script(load("res://scripts/autotest.gd"))
			at.main = self
			at.mode = a
			add_child(at)



func _run_server() -> void :
	var port: = Net.PORT
	var sd: = randi() % 999999
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = int(a.substr(7))
		if a.begins_with("--seed="):
			sd = int(a.substr(7))
	if not Game.load_game():
		Game.new_state({"name": "Сервер", "gender": "m", "prof": "warrior", "seed": sd})
		Game.set_flag("intro")
		Game.save_game()
	var err: = Net.host(true, port, "--websocket" in OS.get_cmdline_user_args())
	if err != "":
		printerr(err)
		get_tree().quit(1)
		return
	print("Сервер «Пепел и Чары» запущен, порт %d" % port)
	_start_world()


func _clear() -> void :
	get_tree().paused = false
	if current != null:
		current.queue_free()
		current = null


func show_menu() -> void :
	_clear()
	if Net.active:
		Net.stop()
	var m = Control.new()
	m.set_script(MenuScript)
	m.main = self
	current = m
	add_child(m)


func start_new(char_data: Dictionary) -> void :
	Game.delete_save()
	Game.new_state(char_data)
	_start_world()
	current.autosave()
	if Game.has_save():
		print("Kingdoms: new world saved")


func continue_game() -> void :
	if not Game.load_game():
		return
	_start_world()
	print("Kingdoms: saved world resumed")


func _start_world() -> void :
	_clear()
	var w = Node2D.new()
	w.set_script(WorldScript)
	w.main = self
	current = w
	add_child(w)
