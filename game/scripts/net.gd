extends Node










const PORT: = 7777
const DISC_PORT: = 7778
const MAX_PLAYERS: = 4
const PROTO: = 1

const INTERNET_SERVER: = ""
const INTERNET_PORT: = 7777

signal joined
signal join_failed(msg: String)
signal lobby_changed

var active: = false
var is_host: = false
var dedicated: = false
var world = null
var main = null
var peers: = {}
var avatars: = {}
var puppets: = {}
var found: = {}
var my_save: = {}
var host_name: = ""
var host_over: = true
var _disc: PacketPeerUDP = null
var _listen: PacketPeerUDP = null
var _disc_t: = 0.0
var _send_t: = 0.0
var _mob_t: = 0.0
var _clock_t: = 0.0
var _mob_seq: = 0
var _last_look: = ""
var _pending_snap: = {}
var _applying: = false
var last_chat: = ""


func _ready() -> void :
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)


func guest() -> bool:
	return active and not is_host


func internet_ready() -> bool:
	return INTERNET_SERVER != ""


func my_id() -> int:
	return multiplayer.get_unique_id() if active else 1


func local_ips() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and a.count(".") == 3):
			out.append(a)
	return out




func host(as_dedicated: bool = false, port: int = PORT, websocket: bool = false) -> String:
	stop()
	var p: MultiplayerPeer
	var err: Error
	if websocket:
		var ws := WebSocketMultiplayerPeer.new()
		err = ws.create_server(port)
		p = ws
	else:
		var udp := ENetMultiplayerPeer.new()
		err = udp.create_server(port, MAX_PLAYERS - 1)
		p = udp
	if err != OK:
		return "Не удалось открыть игру (порт %d занят?)" % port
	multiplayer.multiplayer_peer = p
	active = true
	is_host = true
	dedicated = as_dedicated
	_mob_seq = 0
	if not websocket and port == PORT:
		_disc = PacketPeerUDP.new()
		_disc.set_broadcast_enabled(true)
		_disc.set_dest_address("255.255.255.255", DISC_PORT)
	return ""



func join(addr: String, port: int = PORT) -> String:
	stop_listen()
	stop()
	if not Game.has_save():
		return "Сначала создайте героя: «Новая игра» — с ним вы придёте в гости."
	my_save = Game.read_save()
	if my_save.is_empty():
		return "Не удалось прочитать ваше сохранение."
	var server := addr.strip_edges()
	var p: MultiplayerPeer
	var err: Error
	if server.begins_with("wss://") or server.begins_with("ws://"):
		var ws := WebSocketMultiplayerPeer.new()
		err = ws.create_client(server)
		p = ws
	else:
		var udp := ENetMultiplayerPeer.new()
		err = udp.create_client(server, port)
		p = udp
	if err != OK:
		return "Неверный адрес: %s" % addr
	multiplayer.multiplayer_peer = p
	active = true
	is_host = false
	return ""


func stop() -> void :
	if multiplayer.multiplayer_peer != null and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	active = false
	is_host = false
	dedicated = false
	peers.clear()
	for a in avatars.values():
		if is_instance_valid(a):
			a.queue_free()
	avatars.clear()
	puppets.clear()
	_disc = null
	host_over = true



func start_listen() -> void :
	stop_listen()
	_listen = PacketPeerUDP.new()
	if _listen.bind(DISC_PORT) != OK:
		_listen = null
	found.clear()


func stop_listen() -> void :
	if _listen != null:
		_listen.close()
	_listen = null


func _poll_discovery(delta: float) -> void :
	if _listen != null:
		while _listen.get_available_packet_count() > 0:
			var pkt: = _listen.get_packet().get_string_from_utf8()
			var ip: = _listen.get_packet_ip()
			var parts: = pkt.split("|")
			if parts.size() >= 4 and parts[0] == "PEPEL" and int(parts[1]) == PROTO:
				var isnew: = not found.has(ip)
				found[ip] = {"name": parts[2], "players": int(parts[3]), "t": Time.get_ticks_msec()}
				if isnew:
					lobby_changed.emit()
		for ip in found.keys():
			if Time.get_ticks_msec() - int(found[ip]["t"]) > 4000:
				found.erase(ip)
				lobby_changed.emit()
	if is_host and _disc != null:
		_disc_t -= delta
		if _disc_t <= 0.0:
			_disc_t = 1.0
			var nm: = "Мир " + str(Game.P().get("name", "героя")) if not Game.state.is_empty() else "Мир"
			_disc.put_packet(("PEPEL|%d|%s|%d" % [PROTO, nm, peers.size() + (0 if dedicated else 1)]).to_utf8_buffer())



func _my_info() -> Dictionary:
	var P: Dictionary = Game.P() if not Game.state.is_empty() else my_save.get("player", {})
	if guest() and not my_save.is_empty():
		P = my_save["player"]
	var look: Dictionary = P.get("look", {})
	if world != null and world.player != null and world.player.body != null:
		look = world.player.body.look
	return {"name": str(P.get("name", "Гость")), "gender": str(P.get("gender", "m")), "prof": str(P.get("prof", "warrior")), 
		"level": int(P.get("level", 1)), "look": look}


func _on_connected() -> void :
	rpc_id(1, "hello", PROTO, _my_info())


func _on_failed() -> void :
	stop()
	join_failed.emit("Не удалось подключиться. Проверьте адрес, UDP-порт и доступность хоста.")


func _on_server_gone() -> void :
	var w = world
	if w != null and is_instance_valid(w):
		w.autosave()
	stop()
	if main != null:
		main.show_menu()
		main.current.call_deferred("notice", "Хост закрыл игру. Ваш герой сохранён.")


func _on_peer_connected(_id: int) -> void :
	pass


func _on_peer_disconnected(id: int) -> void :
	var info: Dictionary = peers.get(id, {})
	peers.erase(id)
	if avatars.has(id):
		if is_instance_valid(avatars[id]):
			avatars[id].queue_free()
		avatars.erase(id)
	if world != null and is_instance_valid(world) and not info.is_empty():
		world.hud.toast("%s покинул%s игру" % [info.get("name", "Игрок"), "а" if info.get("gender", "m") == "f" else ""], Color(0.8, 0.85, 1))
	lobby_changed.emit()


@rpc("any_peer", "reliable")
func hello(proto: int, info: Dictionary) -> void :
	if not is_host:
		return
	var id: = multiplayer.get_remote_sender_id()
	if peers.has(id) or info.size() > 8 or not info.get("look", {}) is Dictionary:
		return
	if proto != PROTO:
		rpc_id(id, "refused", "Разные версии игры. Обновите игру у всех игроков.")
		return
	if peers.size() >= MAX_PLAYERS - 1:
		rpc_id(id, "refused", "В мире уже %d игрока." % MAX_PLAYERS)
		return
	peers[id] = info
	var snap: = {"seed": Game.state["seed"], "time": Game.state["time"], "chunks": Game.state["chunks"], "spawn": _spawn_point(), 
		"host": _my_info(), "host_id": 1, "others": {}}
	for pid in peers.keys():
		if pid != id:
			snap["others"][pid] = peers[pid]
	if dedicated:
		snap["host"] = {}
	var bytes: = var_to_bytes(snap).compress(FileAccess.COMPRESSION_ZSTD)
	rpc_id(id, "welcome", bytes, var_to_bytes(snap).size())
	for pid in peers.keys():
		if pid != id:
			rpc_id(pid, "peer_joined", id, info)
	_add_avatar(id, info)
	if world != null:
		world.hud.toast("%s присоедин%s к игре!" % [info.get("name", "Гость"), "илась" if info.get("gender", "m") == "f" else "ился"], Color(0.7, 1, 0.7))
	lobby_changed.emit()


func _spawn_point() -> Array:
	if world == null:
		return [0.0, 0.0]
	var p: Vector2 = world.player.position
	if world.mode != "over":
		var r: Array = Game.state.get("house_return", [p.x, p.y])
		p = Vector2(float(r[0]), float(r[1]))
		if world.mode == "cave":
			var P: Dictionary = Game.P()
			p = Vector2(float(P["x"]), float(P["y"]))
	return [p.x + 40.0, p.y + 10.0]


@rpc("authority", "reliable")
func refused(msg: String) -> void :
	stop()
	join_failed.emit(msg)


@rpc("authority", "reliable")
func welcome(bytes: PackedByteArray, raw_size: int) -> void :
	if raw_size <= 0 or raw_size > 32 * 1024 * 1024:
		stop()
		join_failed.emit("Размер данных мира вне допустимого диапазона.")
		return
	var snap = bytes_to_var(bytes.decompress(raw_size, FileAccess.COMPRESSION_ZSTD))
	if not snap is Dictionary:
		join_failed.emit("Ошибка данных мира.")
		stop()
		return
	_pending_snap = snap
	host_name = str(snap["host"].get("name", "Сервер"))

	var mine: Dictionary = my_save
	Game.new_state({})
	Game.state["seed"] = int(snap["seed"])
	Game.state["time"] = float(snap["time"])
	Game.state["chunks"] = snap["chunks"]
	Game.state["player"] = mine["player"].duplicate(true)
	Game.state["flags"] = mine.get("flags", {}).duplicate(true) if mine.has("flags") else Game.state.get("flags", {})
	Game.set_flag("intro")
	for k in ["skills", "upg", "buffs", "stats"]:
		if mine.has(k):
			Game.state[k] = mine[k].duplicate(true) if mine[k] is Dictionary or mine[k] is Array else mine[k]
	var sp: Array = snap["spawn"]
	Game.P()["x"] = float(sp[0])
	Game.P()["y"] = float(sp[1])
	Game.state["cave"] = ""
	Game.state["riding"] = ""
	if not snap["host"].is_empty():
		peers[1] = snap["host"]
	for pid in snap["others"].keys():
		peers[int(pid)] = snap["others"][pid]
	joined.emit()
	if main != null:
		main._start_world()


@rpc("authority", "reliable")
func peer_joined(id: int, info: Dictionary) -> void :
	peers[id] = info
	_add_avatar(id, info)
	if world != null:
		world.hud.toast("%s присоедин%s к игре!" % [info.get("name", "Гость"), "илась" if info.get("gender", "m") == "f" else "ился"], Color(0.7, 1, 0.7))



func on_world_ready(w) -> void :
	world = w
	if not active:
		return
	for id in peers.keys():
		_add_avatar(id, peers[id])
	if is_host and dedicated:
		w.player.visible = false
		w.player.set_physics_process(false)
		w.player.dead = true
		w.hud.visible = false
	var ips: = local_ips()
	if is_host and not dedicated:
		w.hud.toast("Мир открыт для друзей! Ваш адрес в Wi‑Fi: %s" % (ips[0] if ips.size() > 0 else "—"), Color(0.7, 1, 0.7))
	elif guest():
		w.hud.toast("Вы в гостях у: %s" % host_name, Color(0.7, 0.9, 1))


func _add_avatar(id: int, info: Dictionary) -> void :
	if world == null or not is_instance_valid(world) or info.is_empty():
		return
	if avatars.has(id) and is_instance_valid(avatars[id]):
		avatars[id].set_info(info)
		return
	var a: = Node2D.new()
	a.set_script(load("res://scripts/remote_player.gd"))
	a.world = world
	a.peer = id
	world.entities.add_child(a)
	a.set_info(info)
	avatars[id] = a



func _process(delta: float) -> void :
	_poll_discovery(delta)
	if not active or world == null or not is_instance_valid(world) or world.player == null:
		return
	_send_t -= delta
	if _send_t <= 0.0:
		_send_t = 1.0 / 15.0
		_send_me()
	if is_host:
		_mob_t -= delta
		if _mob_t <= 0.0:
			_mob_t = 0.1
			_send_mobs()
		_clock_t -= delta
		if _clock_t <= 0.0:
			_clock_t = 1.0
			var wk: String = world.weather.kind if world.weather != null else "clear"
			rpc("clock", float(Game.state["time"]), wk, world.mode != "cave" or dedicated)


func area_key(w) -> String:
	if w.mode == "house":
		return "h:" + str(w.house_data.get("id", ""))
	if w.mode == "cave":
		return "c:" + str(w.get("cave_id") if "cave_id" in w else "")
	return ""


func _send_me() -> void :
	if dedicated:
		return
	var pl = world.player
	var b = pl.body
	var P: Dictionary = Game.P()
	var lk: = str(b.look)
	if lk != _last_look:
		_last_look = lk
		rpc("plook", b.look, int(P["level"]), str(P["prof"]))
	rpc("pstate", [pl.position.x, pl.position.y, b.dir, b.anim, b.moving, world.mode, area_key(world), 
		float(P["hp"]), float(P["max_hp"]), pl.dead, pl.riding])


@rpc("any_peer", "unreliable_ordered")
func pstate(s: Array) -> void :
	if s.size() != 11:
		return
	var id: = multiplayer.get_remote_sender_id()
	var a = avatars.get(id, null)
	if a != null and is_instance_valid(a):
		a.apply_state(s)


@rpc("any_peer", "reliable")
func plook(look: Dictionary, level: int, prof: String) -> void :
	var id: = multiplayer.get_remote_sender_id()
	if peers.has(id):
		peers[id]["look"] = look
		peers[id]["level"] = level
		peers[id]["prof"] = prof
	var a = avatars.get(id, null)
	if a != null and is_instance_valid(a):
		a.set_look(look, level)


@rpc("authority", "unreliable")
func clock(t: float, wk: String, over: bool) -> void :
	if world == null or not is_instance_valid(world):
		return
	if abs(float(Game.state["time"]) - t) > 2.0:
		Game.state["time"] = t
	if world.weather != null:
		world.weather.set_kind(wk, false)
	if over != host_over:
		host_over = over
		if not over:

			for id in puppets.keys():
				if is_instance_valid(puppets[id]):
					puppets[id].queue_free()
			puppets.clear()
			world.hud.toast("Хост в подземелье — снаружи вы сами по себе", Color(0.9, 0.85, 0.7))



func guest_puppets() -> bool:
	return guest() and host_over and world != null and world.mode == "over"




func targets() -> Array:
	var out: Array = []
	if world == null:
		return out
	if not dedicated and world.mode == "over":
		out.append(world.player)
	if is_host:
		for a in avatars.values():
			if is_instance_valid(a) and a.in_world():
				out.append(a)
	return out


func nearest_target(pos: Vector2):
	var best = world.player
	var bd: = 1000000000000.0
	for t in targets():
		if t.dead:
			continue
		var d: float = t.position.distance_squared_to(pos)
		if d < bd:
			bd = d
			best = t
	return best



func anchors() -> Array:
	var out: Array = []
	if world == null:
		return out
	if not dedicated and world.mode == "over":
		out.append(world.player.position)
	if is_host:
		for a in avatars.values():
			if is_instance_valid(a) and a.in_world():
				out.append(a.position)
	if out.is_empty() and world.mode == "over":
		out.append(world.player.position)
	return out



func next_mob_id() -> int:
	_mob_seq += 1
	return _mob_seq


func _send_mobs() -> void :
	if peers.is_empty() or (world.mode == "cave" and not dedicated):
		return
	var arr: Array = []
	for m in world.mobs():
		if m.net_id == 0 or m.dead:
			continue
		arr.append([m.net_id, m.kind, int(m.position.x), int(m.position.y), m.dir, m.velocity.length() > 5.0, int(m.hp), int(m.max_hp), m.attack_t >= 0.0, m.tag == "tamed"])

	var i: = 0
	while i < arr.size() or i == 0:
		rpc("mobs", arr.slice(i, i + 10), i == 0)
		i += 10
		if arr.is_empty():
			break


var _seen_round: = {}


@rpc("authority", "unreliable_ordered")
func mobs(arr: Array, first: bool) -> void :
	if not guest_puppets():
		return
	if first:
		_sweep_puppets()
		_seen_round = {}
	var seen: = _seen_round
	for e in arr:
		var id: int = int(e[0])
		seen[id] = true
		var m = puppets.get(id, null)
		if m == null or not is_instance_valid(m):
			if not Db.MOBS.has(str(e[1])):
				continue
			m = world.spawn_mob(str(e[1]), Vector2(e[2], e[3]), "net", 1.0)
			if m == null:
				continue
			m.make_puppet(id)
			puppets[id] = m
		m.puppet_update(Vector2(e[2], e[3]), int(e[4]), bool(e[5]), float(e[6]), float(e[7]), bool(e[8]), bool(e[9]))



func _sweep_puppets() -> void :
	var seen: = _seen_round
	if seen.is_empty() and puppets.is_empty():
		return
	for id in puppets.keys():
		if not seen.has(id):
			var m2 = puppets[id]
			if is_instance_valid(m2):
				m2.puppet_missing()
			if not is_instance_valid(m2) or m2.get_meta("gone", 0.0) > 1.5:
				if is_instance_valid(m2):
					m2.queue_free()
				puppets.erase(id)



func mob_hit_local(net_id: int, d: float, src: Vector2) -> void :
	rpc_id(1, "mob_hit", net_id, d, src)


@rpc("any_peer", "reliable")
func mob_hit(net_id: int, d: float, src: Vector2) -> void :
	if not is_host or world == null:
		return
	var id: = multiplayer.get_remote_sender_id()
	if not peers.has(id) or not is_finite(d) or d <= 0 or not src.is_finite():
		return
	for m in world.mobs():
		if m.net_id == net_id and not m.dead:
			m.set_meta("net_killer", id)
			m.take_damage(d, src)
			return



func reward_killer(m) -> bool:
	if not is_host or not m.has_meta("net_killer"):
		return false
	var id: int = int(m.get_meta("net_killer"))
	if id == 1 or not peers.has(id):
		return false
	var items: Array = []
	for d in m.drops:
		if randf() < float(d[2]):
			items.append([str(d[0]), int(d[1])])
	rpc_id(id, "reward", m.net_id, int(m.xp), int(m.gold_drop), items)
	return true


@rpc("authority", "reliable")
func reward(net_id: int, xp: int, gold: int, items: Array) -> void :
	if world == null:
		return
	var m = puppets.get(net_id, null)
	var pos: Vector2 = world.player.position
	if m != null and is_instance_valid(m):
		pos = m.position
		world.quests.on_kill(m)
	world.add_xp(xp)
	Game.P()["kills"] = int(Game.P()["kills"]) + 1
	if gold > 0:
		Game.P()["gold"] = int(Game.P()["gold"]) + gold
		world.hud.float_text(pos + Vector2(0, -40), "+%d зол." % gold, Color(1, 0.85, 0.3))
	for it in items:
		world.drop_item(str(it[0]), int(it[1]), pos + Vector2(randf_range(-10, 10), randf_range(-6, 6)))


func mob_died(m) -> void :
	if is_host and m.net_id != 0 and not peers.is_empty():
		rpc("mob_dead", m.net_id)


@rpc("authority", "reliable")
func mob_dead(net_id: int) -> void :
	var m = puppets.get(net_id, null)
	if m != null and is_instance_valid(m):
		m.puppet_die()
	puppets.erase(net_id)



func hurt_remote(peer: int, d: float, src: Vector2) -> void :
	rpc_id(peer, "hurt", d, src)


@rpc("authority", "reliable")
func hurt(d: float, src: Vector2) -> void :
	if world != null and world.player != null:
		world.player.take_damage(d, src)



func on_place(a: Dictionary) -> void :
	if active and not _applying:
		rpc("w_place", int(a["x"]), int(a["y"]), str(a["o"]), a.get("d", {}), int(a.get("r", 0)))


func on_unplace(a: Dictionary) -> void :
	if active and not _applying:
		rpc("w_unplace", int(a["x"]), int(a["y"]), str(a["o"]))


func on_rm_natural(ck: String, idx: String) -> void :
	if active and not _applying:
		rpc("w_rmnat", ck, idx)


@rpc("any_peer", "reliable")
func w_place(x: int, y: int, oid: String, d: Dictionary, r: int) -> void :
	if world == null or not peers.has(multiplayer.get_remote_sender_id()):
		return
	_applying = true
	world.place_remote(Vector2i(x, y), oid, d, r)
	_applying = false


@rpc("any_peer", "reliable")
func w_unplace(x: int, y: int, oid: String) -> void :
	if world == null or not peers.has(multiplayer.get_remote_sender_id()):
		return
	_applying = true
	world.unplace_remote(Vector2i(x, y), oid)
	_applying = false


@rpc("any_peer", "reliable")
func w_rmnat(ck: String, idx: String) -> void :
	var xy := ck.split(",")
	if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int():
		return
	if world == null or not peers.has(multiplayer.get_remote_sender_id()):
		return
	_applying = true
	world.rm_natural_remote(ck, idx)
	_applying = false



func say(text: String) -> void :
	text = text.strip_edges().left(80)
	if text == "" or not active:
		return
	rpc("chat", text)
	if world != null:
		world.player_bubble(world.player, text)


@rpc("any_peer", "reliable")
func chat(text: String) -> void :
	var id: = multiplayer.get_remote_sender_id()
	var nm: = str(peers.get(id, {}).get("name", "Игрок"))
	last_chat = text
	if world == null:
		return
	world.hud.toast("%s: %s" % [nm, text.left(80)], Color(0.85, 0.95, 1))
	var a = avatars.get(id, null)
	if a != null and is_instance_valid(a):
		world.player_bubble(a, text.left(80))


func lobby_text() -> String:
	if not active:
		return ""
	if is_host:
		var ips: = local_ips()
		return "🌐 Хост · %s · игроков: %d" % [ips[0] if ips.size() > 0 else "—", peers.size() + (0 if dedicated else 1)]
	return "🌐 В гостях у %s · игроков: %d" % [host_name, peers.size() + 1]
