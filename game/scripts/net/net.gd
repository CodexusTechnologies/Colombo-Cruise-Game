extends Node
## Local network play. One player hosts, others find the session automatically
## or type an address. No internet server is involved.

signal status(text: String, state: String)
signal sessions_changed
signal players_changed
signal chat(from: String, text: String, system: bool)
signal world(data: Dictionary)
signal event(data: Dictionary)
signal joined
signal left

const PORT := 24555
const DISCOVERY := 24556
const VERSION := "1.0"
const MAX := 12
var on := false
var hosting := false
var state := "offline"
var session := ""
var address := ""
var players := {}          ## id: {name, look, veh, spec}
var states := {}           ## id: buffered movement states
var sessions := {}
var pings := {}
var talking := {}
var ptt := false
var open_mic := false
var _udp_out: PacketPeerUDP
var _udp_in: PacketPeerUDP
var _beat := 0.0
var _retry := 0
var _retry_t := 0.0
var _voices := {}
var _cap: AudioEffectCapture
var _mic: AudioStreamPlayer
var _acc := 0.0
var _chat_times: Array[int] = []
var _ping_t := 0.0

func _ready() -> void:
	multiplayer.peer_connected.connect(_peer_on); multiplayer.peer_disconnected.connect(_peer_off); multiplayer.connected_to_server.connect(_connected); multiplayer.connection_failed.connect(_failed); multiplayer.server_disconnected.connect(_lost)

func me() -> Dictionary: return {"name": clean(Profile.d.name, 18), "look": Profile.look(), "veh": Profile.d.current, "spec": Profile.d.vehicles[Profile.d.current], "level": Profile.level(), "v": VERSION}
static func clean(t: String, n: int) -> String: return t.strip_edges().replace("\n", " ").replace("\t", " ").left(n)
func my_id() -> int: return multiplayer.get_unique_id() if on else 1
func set_state(s: String, t: String) -> void: state = s; status.emit(t, s)

func host(title: String) -> String:
	stop(); var p := ENetMultiplayerPeer.new(); var e := p.create_server(PORT, MAX - 1, 4)
	if e != OK: set_state("offline", "Could not start a session. Another one may be running here."); return "error"
	multiplayer.multiplayer_peer = p; on = true; hosting = true; session = clean(title, 24) if title.strip_edges() != "" else Profile.d.name + "'s cruise"; players = {1: me()}
	_udp_out = PacketPeerUDP.new(); _udp_out.set_broadcast_enabled(true); set_state("online", "Hosting " + session); Profile.bump("sessions"); Profile.check(); players_changed.emit(); joined.emit(); return ""

func join(ip: String) -> String:
	ip = ip.strip_edges(); var port := PORT
	if ip.count(":") == 1: var q := ip.split(":"); ip = q[0]; port = int(q[1])
	if not ip.is_valid_ip_address() and ip != "localhost": set_state("offline", "Please enter a valid address, for example 192.168.1.20"); return "error"
	var keep := _retry; stop(); _retry = keep; var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, port, 4) != OK: set_state("offline", "Could not open a connection"); return "error"
	address = "%s:%d" % [ip, port]; multiplayer.multiplayer_peer = p; on = true; hosting = false; set_state("connecting", "Connecting to " + ip); return ""

func leave() -> void: _retry = 0; address = ""; stop(); set_state("offline", "You left the session")
func stop() -> void:
	var was := on
	if multiplayer.multiplayer_peer and on: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); on = false; hosting = false; players.clear(); states.clear(); pings.clear(); talking.clear()
	if _udp_out: _udp_out.close(); _udp_out = null
	for v in _voices.values(): v.queue_free()
	_voices.clear(); mic(false); players_changed.emit()
	if was: left.emit()

func _peer_on(_id: int) -> void: pass
func _connected() -> void: _hello.rpc_id(1, me())
func _failed() -> void: _try_again("Could not reach the host")
func _lost() -> void: _try_again("The connection to the host was lost")
func _try_again(why: String) -> void:
	var a := address; stop(); address = a
	if a != "" and _retry < 5: _retry += 1; _retry_t = 1.5 * _retry; set_state("reconnecting", "%s. Trying again, attempt %d of 5" % [why, _retry])
	else: _retry = 0; address = ""; set_state("offline", why)
func _peer_off(id: int) -> void:
	if players.has(id): chat.emit("", players[id].name + " left the session", true)
	players.erase(id); states.erase(id); pings.erase(id); talking.erase(id)
	if _voices.has(id): _voices[id].queue_free(); _voices.erase(id)
	players_changed.emit()

@rpc("any_peer", "reliable") func _hello(info: Dictionary) -> void:
	if not hosting: return
	var id := multiplayer.get_remote_sender_id()
	if String(info.get("v", "")) != VERSION: _refuse.rpc_id(id, "This session uses another game version"); return
	var i := _safe(info); var n := String(i.name); var k := 2
	while players.values().any(func(p): return p.name == i.name): i.name = "%s %d" % [n, k]; k += 1
	players[id] = i; _roster.rpc(players, session); chat.emit("", i.name + " joined the session", true); _notice.rpc(i.name + " joined the session"); players_changed.emit(); world_now.rpc_id(id, last_world)
@rpc("authority", "reliable") func _refuse(why: String) -> void: _retry = 0; address = ""; stop(); set_state("offline", why)
@rpc("authority", "reliable") func _notice(t: String) -> void: chat.emit("", t, true)
@rpc("authority", "reliable") func _roster(p: Dictionary, title: String) -> void:
	var first := state != "online"; players = p; session = title; _retry = 0; players_changed.emit()
	if first: set_state("online", "Joined " + title); Profile.bump("sessions"); Profile.check(); joined.emit()
func _safe(i: Dictionary) -> Dictionary:
	var v := String(i.get("veh", "mynah")); var lk = i.get("look", {}); var sp = i.get("spec", {}); var o := {"name": clean(String(i.get("name", "Guest")), 18), "look": lk if lk is Dictionary and lk.size() < 40 else {}, "veh": v if Catalog.VEHICLES.has(v) else "mynah", "spec": sp if sp is Dictionary and sp.size() < 8 else {}, "level": clampi(int(i.get("level", 1)), 1, 60), "v": VERSION}
	if o.name == "": o.name = "Guest"
	return o
func refresh_me() -> void:
	if not on or state != "online": return
	if hosting: var m := me(); m.name = players[1].name; players[1] = m; _roster.rpc(players, session); players_changed.emit()
	else: _update.rpc_id(1, me())
@rpc("any_peer", "reliable") func _update(info: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and players.has(id): var m := _safe(info); m.name = players[id].name; players[id] = m; _roster.rpc(players, session); players_changed.emit()

## movement: x z yaw speed mode carx carz caryaw carspeed steer flags
func send_state(s: PackedFloat32Array) -> void:
	if on and state == "online" and players.size() > 1: _move.rpc(s)
@rpc("any_peer", "unreliable_ordered", "call_remote", 1) func _move(s: PackedFloat32Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if s.size() != 12 or not players.has(id): return
	for f in s: if not is_finite(f): return
	var b: Array = states.get_or_add(id, []); b.append([Time.get_ticks_msec() / 1000.0, s])
	if b.size() > 12: b.pop_front()
## smooth state 120 ms in the past
func sample(id: int) -> PackedFloat32Array:
	var b: Array = states.get(id, [])
	if b.is_empty(): return PackedFloat32Array()
	var t := Time.get_ticks_msec() / 1000.0 - 0.12
	for i in range(b.size() - 1, 0, -1):
		if b[i - 1][0] <= t:
			var k := clampf((t - b[i - 1][0]) / maxf(0.001, b[i][0] - b[i - 1][0]), 0.0, 1.3); var p: PackedFloat32Array = b[i - 1][1]; var q: PackedFloat32Array = b[i][1]; var o := q.duplicate()
			for j in [0, 1, 3, 5, 6, 8, 9]: o[j] = lerpf(p[j], q[j], k)
			for j in [2, 7]: o[j] = lerp_angle(p[j], q[j], k)
			if Vector2(p[0], p[1]).distance_to(Vector2(q[0], q[1])) > 25.0: return q
			return o
	return b[b.size() - 1][1]

var last_world := {"hour": 8.0, "rain": 0.0, "cover": 0.4, "event": {}}
func push_world(w: Dictionary) -> void:
	last_world = w
	if hosting: world_now.rpc(w)
@rpc("authority", "reliable") func world_now(w: Dictionary) -> void: last_world = w; world.emit(w)
func start_event(e: Dictionary) -> void:
	if on and not hosting: return
	if on: _event.rpc(e)
	event.emit(e)
@rpc("authority", "reliable") func _event(e: Dictionary) -> void: event.emit(e)
func finish_event(secs: float) -> void:
	if not on: return
	if hosting: _result(1, secs)
	else: _finish.rpc_id(1, secs)
var results := {}
@rpc("any_peer", "reliable") func _finish(secs: float) -> void: if hosting and is_finite(secs) and secs > 0: _result(multiplayer.get_remote_sender_id(), secs)
func _result(id: int, secs: float) -> void:
	if results.has(id) or not players.has(id): return
	results[id] = secs; var t := "%s finished in place %d with %.1f seconds" % [players[id].name, results.size(), secs]; _notice.rpc(t); chat.emit("", t, true)

func say(t: String) -> void:
	t = clean(t, 160); var now := Time.get_ticks_msec()
	if t == "": return
	_chat_times = _chat_times.filter(func(x): return now - x < 5000)
	if _chat_times.size() >= 5: chat.emit("", "Please slow down a little", true); return
	_chat_times.append(now); chat.emit(Profile.d.name, t, false)
	if on: _say.rpc(t)
@rpc("any_peer", "reliable", "call_remote", 2) func _say(t: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if players.has(id): chat.emit(players[id].name, clean(t, 160), false)

# ---------- voice ----------
func mic(en: bool) -> void:
	if en and not _mic:
		if OS.get_name() == "Android": OS.request_permission("RECORD_AUDIO")
		var b := AudioServer.get_bus_index("Mic"); AudioServer.set_bus_mute(b, false)
		if AudioServer.get_bus_effect_count(b) == 0: AudioServer.add_bus_effect(b, AudioEffectCapture.new()); var a := AudioEffectAmplify.new(); a.volume_db = -80.0; AudioServer.add_bus_effect(b, a)
		_cap = AudioServer.get_bus_effect(b, 0); _mic = AudioStreamPlayer.new(); _mic.stream = AudioStreamMicrophone.new(); _mic.bus = "Mic"; add_child(_mic); _mic.play()
	elif not en and _mic: _mic.stop(); _mic.queue_free(); _mic = null
static func enc(x: float) -> int:   ## mu law, one byte for each sample
	var s := clampf(x, -1.0, 1.0); return int(round(signf(s) * log(1.0 + 255.0 * absf(s)) / log(256.0) * 127.0)) + 128
static func dec(b: int) -> float: var y := (b - 128) / 127.0; return signf(y) * (pow(256.0, absf(y)) - 1.0) / 255.0
const VR := 12000.0
func _voice_out() -> void:
	if not _cap: return
	var n := _cap.get_frames_available()
	if n < 800: return
	var f := _cap.get_buffer(n)
	if not (ptt or open_mic) or players.size() < 2: talking.erase(my_id()); return
	var step := AudioServer.get_mix_rate() / VR; var out := PackedByteArray(); var pk := 0.0; var i := 0.0
	while int(i) < f.size(): var v := (f[int(i)].x + f[int(i)].y) * 0.5; pk = maxf(pk, absf(v)); out.append(enc(v)); i += step
	if pk > 0.012: talking[my_id()] = Time.get_ticks_msec(); for o in range(0, out.size(), 1000): _voice.rpc(out.slice(o, o + 1000))
@rpc("any_peer", "unreliable_ordered", "call_remote", 3) func _voice(d: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id) or d.size() > 1200: return
	if not _voices.has(id): var p := AudioStreamPlayer.new(); var g := AudioStreamGenerator.new(); g.mix_rate = VR; g.buffer_length = 0.5; p.stream = g; p.bus = "Voice"; add_child(p); p.play(); _voices[id] = p
	var pl: AudioStreamPlayer = _voices[id]
	if not pl.playing: pl.play()
	var pb: AudioStreamGeneratorPlayback = pl.get_stream_playback(); talking[id] = Time.get_ticks_msec(); var fr := PackedVector2Array()
	for b in d: var v := dec(b); fr.append(Vector2(v, v))
	if pb.can_push_buffer(fr.size()): pb.push_buffer(fr)
func is_talking(id: int) -> bool: return talking.has(id) and Time.get_ticks_msec() - talking[id] < 400

# ---------- discovery ----------
func listen(en: bool) -> void:
	if en and not _udp_in:
		_udp_in = PacketPeerUDP.new()
		if _udp_in.bind(DISCOVERY) != OK: _udp_in = null
	elif not en and _udp_in: _udp_in.close(); _udp_in = null; sessions.clear()
func local_ips() -> Array:
	var o := []
	for a in IP.get_local_addresses(): if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."): o.append(a)
	return o
func _process(dt: float) -> void:
	if _retry_t > 0.0: _retry_t -= dt; if _retry_t <= 0.0 and address != "": join(address)
	if hosting and _udp_out:
		_beat -= dt
		if _beat <= 0.0:
			_beat = 1.0; var m := JSON.stringify({"g": "colombo_cruise", "n": session, "h": Profile.d.name, "p": players.size(), "m": MAX, "v": VERSION, "port": PORT}).to_utf8_buffer(); var to := ["255.255.255.255", "127.0.0.1"]
			for a in local_ips(): var q: PackedStringArray = a.split("."); to.append("%s.%s.%s.255" % [q[0], q[1], q[2]])
			for a in to: _udp_out.set_dest_address(a, DISCOVERY); _udp_out.put_packet(m)
	if _udp_in:
		while _udp_in.get_available_packet_count() > 0:
			var b := _udp_in.get_packet(); var ip := _udp_in.get_packet_ip()
			if b.size() > 600: continue
			var j = JSON.parse_string(b.get_string_from_utf8())
			if j is Dictionary and j.get("g", "") == "colombo_cruise": var k := "%s:%d" % [ip, int(j.get("port", PORT))]; var fresh: bool = not sessions.has(k) or sessions[k].p != int(j.get("p", 1)); sessions[k] = {"n": clean(String(j.get("n", "")), 24), "h": clean(String(j.get("h", "")), 18), "p": int(j.get("p", 1)), "m": int(j.get("m", MAX)), "ok": j.get("v", "") == VERSION, "t": Time.get_ticks_msec()}; if fresh: sessions_changed.emit()
		for k in sessions.keys(): if Time.get_ticks_msec() - sessions[k].t > 4000: sessions.erase(k); sessions_changed.emit()
	if on:
		_acc += dt; if _acc > 0.04: _acc = 0.0; _voice_out()
		_ping_t -= dt
		if _ping_t <= 0.0 and not hosting and state == "online": _ping_t = 2.0; _ping.rpc_id(1, Time.get_ticks_msec())
@rpc("any_peer", "unreliable") func _ping(t: int) -> void: if hosting: _pong.rpc_id(multiplayer.get_remote_sender_id(), t)
@rpc("authority", "unreliable") func _pong(t: int) -> void: pings[1] = Time.get_ticks_msec() - t
