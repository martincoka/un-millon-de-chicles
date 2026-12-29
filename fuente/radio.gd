extends Node
## Radio real. Baja un stream MP3 (Icecast/Shoutcast), lo decodifica a trozos en un hilo y lo reproduce seguido.
## En el navegador usa el <audio> de la página (ver index.html); si está bloqueado, ofrece abrirla en otra pestaña.
signal state(txt)
const T := "https://playerservices.streamtheworld.com/api/livestream-redirect/"
const N := "https://dispatcher.rndfnk.com/crtve/"
const L := "https://s2.we4stream.com/listen/"
# nombre, tipo, dirección
const K := "https://flucast03-o-cloud.flumotion.com/cope/"
const LIST := [
	["RockFM", "Rock clásico", K + "rockfm.mp3"],
	["Cadena 100", "Éxitos", K + "cadena100.mp3"],
	["MegaStarFM", "Éxitos", K + "megastar.mp3"],
	["MariskalRock", "Rock y metal", "https://media.profesionalhosting.com:8047/stream"],
	["LOS40 Urban", "Urbano", T + "LOS40_URBAN.mp3"],
	["CUAC FM", "Comunitaria de A Coruña", "http://streaming.cuacfm.org/cuacfm-128k.mp3"],
	["Radio Voz", "Galicia", "https://live.radiovoz.es/mp3/stream_santiago.mp3"],
	["Radio Nacional Galicia", "Noticias y magacín", N + "rne1/gal/mp3/high"],
	["Radio Marca Coruña", "Deportes", T + "RADIOMARCA_CORUNA.mp3"],
	["Radio 3", "Música y cultura", N + "rner3/main/mp3/high"],
	["Radio Clásica", "Clásica", N + "rnerc/main/mp3/high"],
	["Radio Swiss Jazz", "Jazz tranquilo", "https://stream.srg-ssr.ch/m/rsj/mp3_128"],
	["Loca Chill Out", "Chill", L + "loca_chill_out/live"],
	["Loca Ambient", "Ambient", L + "loca_ambient/live"],
	["Ibiza Global Radio", "Electrónica", "https://listenssl.ibizaglobalradio.com:8024/stream"],
	["LOS40", "Éxitos", T + "LOS40.mp3"],
	["LOS40 Classic", "Éxitos de antes", T + "LOS40_CLASSIC.mp3"],
	["Kiss FM", "Pop", "https://kissfm.kissfmradio.cires21.com/kissfm.mp3"],
	["Hit FM", "Éxitos", "https://kissfm.kissfmradio.cires21.com/hitfm.mp3"],
	["Cadena Dial", "Música en español", T + "CADENADIAL.mp3"],
	["Radiolé", "Flamenco y rumba", T + "RADIOLE.mp3"],
	["RockStar", "Rock", "https://stream.emisorasmusicales.net/radio/8060/rockstar.mp3"],
	["Loca 80's", "Ochentas", L + "loca_80s/live"],
	["Loca FM", "Dance", "https://s3.we4stream.com:2020/stream/locafm"],
	["Flaix FM", "Dance", "https://stream.flaixfm.cat/icecast"],
	["Cadena SER", "Generalista", T + "CADENASER.mp3"],
	["COPE Coruña", "Generalista", "https://wecast-bl01.flumotion.com/copesedes/lacoruna.mp3"],
]
var player: AudioStreamPlayer
var thread: Thread
var mx := Mutex.new()
var stop_flag := false
var pcm: Array[PackedVector2Array] = []   # trozos listos para sonar
var pcm_n := 0
var title := ""
var msg := ""
var rate := 44100.0
var playing := false
var url_now := ""
var retry := 0.0
var _last_msg := ""

var big: Array = []        # directorio completo, para el buscador
func _ready() -> void:
	if true:
		var j = JSON.parse_string(FileAccess.get_file_as_string("res://radios.json")); if typeof(j) == TYPE_ARRAY: big = j
	rate = AudioServer.get_mix_rate()
func search(q: String) -> Array:
	q = _plain(q); var o := []; var seen := {}
	for s in LIST + big:
		if seen.has(s[2]) or seen.has(_plain(s[0])): continue
		seen[s[2]] = true; seen[_plain(s[0])] = true
		if q in _plain(s[0]) or q in _plain(s[1]): o.append(s)
		if o.size() >= 30: break
	return o
static func _plain(s: String) -> String:
	s = s.to_lower().replace(" ", "")
	for p in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"]]: s = s.replace(p[0], p[1])
	return s
static func web() -> bool: return OS.has_feature("web")

var js                     # en el navegador suena con el <audio> de la página
var js_t := 0.0
func tune(url: String, name_ := "") -> void:
	off()
	if web():
		js = JavaScriptBridge.get_interface("window"); url_now = url; title = ""; msg = "Sintonizando…"
		if js: js.radioPlay(url, name_, G.music_vol if G.sound else 0.0)
		return
	url_now = url; stop_flag = false; title = ""; msg = "Sintonizando…"; pcm.clear(); pcm_n = 0
	var g := AudioStreamGenerator.new(); g.mix_rate = rate; g.buffer_length = 1.0
	player = AudioStreamPlayer.new(); player.stream = g; player.bus = "Musica"; add_child(player)
	thread = Thread.new(); thread.start(_run.bind(url))
func off() -> void:
	if web():
		url_now = ""
		if js: js.radioStop()
		return
	stop_flag = true; playing = false; url_now = ""
	if thread: thread.wait_to_finish(); thread = null
	if player: player.stop(); player.queue_free(); player = null
func _exit_tree() -> void: off()

func _process(d: float) -> void:
	if url_now == "": return
	if web():
		js_t -= d
		if js_t <= 0 and js:
			js_t = .4; js.radioVol(G.music_vol if G.sound else 0.0); var s := str(js.radioState()); msg = {"cargando": "Sintonizando…", "suena": "En directo", "pestana": "En otra pestaña"}.get(s, "No responde")
			if msg != _last_msg: _last_msg = msg; state.emit(msg)
		return
	mx.lock(); var have := pcm_n; var m := msg; mx.unlock()
	if m != _last_msg: _last_msg = m; state.emit(m)
	if not playing:
		if have > rate * 2.2: playing = true; player.play(); mx.lock(); msg = "En directo"; mx.unlock()
	if playing and player:
		var pb: AudioStreamGeneratorPlayback = player.get_stream_playback(); var room := pb.get_frames_available()
		mx.lock()
		while not pcm.is_empty() and room > 0:
			var c: PackedVector2Array = pcm[0]
			if c.size() <= room: pb.push_buffer(c); room -= c.size(); pcm_n -= c.size(); pcm.pop_front()
			else: pb.push_buffer(c.slice(0, room)); pcm[0] = c.slice(room); pcm_n -= room; room = 0
		if pcm_n == 0 and pb.get_frames_available() > rate * .9: playing = false; player.stop(); msg = "Cargando…"
		mx.unlock()
	if thread and not thread.is_alive(): # se cayó: reintenta
		retry += d
		if retry > 4.0: retry = 0.0; var u := url_now; tune(u)

func _say(s: String) -> void: mx.lock(); msg = s; mx.unlock()

# ---------- hilo: red + decodificación ----------
func _run(url: String) -> void:
	var hops := 0; var meta := 0; var io: StreamPeer; var tcp: StreamPeerTCP; var rx := PackedByteArray(); var chunked := false
	while true: # conexión hecha a mano: HTTPClient corta los directos que no mandan "Connection: close"
		var tls := url.begins_with("https://"); var rest := url.substr(8 if tls else 7); var sl := rest.find("/"); var host := rest if sl < 0 else rest.left(sl); var path := "/" if sl < 0 else rest.substr(sl)
		var port := 443 if tls else 80; var co := host.rfind(":")
		if co > 0: port = int(host.substr(co + 1)); host = host.left(co)
		var ip := IP.resolve_hostname(host); var t0 := Time.get_ticks_msec()
		if ip == "": _say("Sin internet o sin emisora"); return
		tcp = StreamPeerTCP.new()
		if tcp.connect_to_host(ip, port) != OK: _say("No se pudo conectar"); return
		while tcp.get_status() == StreamPeerTCP.STATUS_CONNECTING:
			tcp.poll(); OS.delay_msec(10)
			if stop_flag: return
			if Time.get_ticks_msec() - t0 > 9000: _say("La emisora no contesta"); return
		if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED: _say("Sin conexión con la emisora"); return
		io = tcp
		if tls:
			var ts := StreamPeerTLS.new()
			if ts.connect_to_stream(tcp, host) != OK: _say("No se pudo conectar"); return
			while ts.get_status() == StreamPeerTLS.STATUS_HANDSHAKING:
				ts.poll(); OS.delay_msec(10)
				if stop_flag: return
				if Time.get_ticks_msec() - t0 > 12000: _say("La emisora no contesta"); return
			if ts.get_status() != StreamPeerTLS.STATUS_CONNECTED: _say("No se pudo conectar"); return
			io = ts
		var hh := host if port in [80, 443] else "%s:%d" % [host, port]
		io.put_data(("GET %s HTTP/1.0\r\nHost: %s\r\nUser-Agent: UnMillonDeChicles/0.4\r\nIcy-MetaData: 1\r\nAccept: audio/mpeg, */*\r\nConnection: close\r\n\r\n" % [path, hh]).to_utf8_buffer())
		rx = PackedByteArray(); var end := -1
		while end < 0:
			var c = _recv(io)
			if c == null or stop_flag or Time.get_ticks_msec() - t0 > 16000 or rx.size() > 65536: if not stop_flag: _say("La emisora no contesta")
			if c == null or stop_flag or Time.get_ticks_msec() - t0 > 16000 or rx.size() > 65536: return
			if c.is_empty(): OS.delay_msec(8); continue
			rx.append_array(c)
			for q in range(3, rx.size()):
				if rx[q] == 10 and rx[q - 1] == 13 and rx[q - 2] == 10: end = q + 1; break
		var lines := rx.slice(0, end).get_string_from_utf8().split("\r\n"); rx = rx.slice(end); var hd := {}
		for k in lines:
			var c: int = k.find(":")
			if c > 0: hd[k.left(c).to_lower()] = k.substr(c + 1).strip_edges()
		var code := int(lines[0].get_slice(" ", 1))
		if code in [301, 302, 303, 307, 308] and hd.has("location") and hops < 6:
			hops += 1; var loc: String = hd.location; tcp.disconnect_from_host()
			url = loc if loc.begins_with("http") else ("https://" if tls else "http://") + host + ":" + str(port) + loc; continue
		if code != 200: _say("Emisora no disponible (%d)" % code); return
		if "aac" in str(hd.get("content-type", "")): _say("Ese formato no vale, tiene que ser MP3"); return
		chunked = "chunked" in str(hd.get("transfer-encoding", "")).to_lower(); meta = int(hd.get("icy-metaint", "0")); break
	var cl := 0; var cb := PackedByteArray()
	var buf := PackedByteArray(); var left := meta; var ml := -1; var mb := PackedByteArray()
	var frames: Array[PackedByteArray] = []; var fresh := 0; var tail := PackedVector2Array(); var quiet := Time.get_ticks_msec()
	while not stop_flag:
		mx.lock(); var full := pcm_n > rate * 12; mx.unlock()
		if full: OS.delay_msec(60); continue
		var got = rx if not rx.is_empty() else _recv(io)
		if got == null: tcp.disconnect_from_host(); _say("Se cortó la emisión. Reintentando…"); return
		var ch: PackedByteArray = got; rx = PackedByteArray()
		if chunked and not ch.is_empty(): # quitar los tamaños de trozo
			cb.append_array(ch); ch = PackedByteArray(); var q := 0
			while q < cb.size():
				if cl > 0: var n := mini(cl, cb.size() - q); ch.append_array(cb.slice(q, q + n)); q += n; cl -= n; continue
				var nl := cb.find(10, q)
				if nl < 0: break
				var hx := cb.slice(q, nl).get_string_from_ascii().strip_edges().get_slice(";", 0); q = nl + 1
				if hx != "": cl = hx.hex_to_int()
			cb = cb.slice(q)
		if ch.is_empty():
			OS.delay_msec(12)
			if Time.get_ticks_msec() - quiet > 12000: _say("Se cortó la emisión. Reintentando…"); return
			continue
		quiet = Time.get_ticks_msec()
		if meta <= 0: buf.append_array(ch)
		else: # separar la canción que suena del audio
			var i := 0
			while i < ch.size():
				if left > 0: var n := mini(left, ch.size() - i); buf.append_array(ch.slice(i, i + n)); left -= n; i += n
				elif ml < 0: ml = ch[i] * 16; i += 1; mb.clear(); if ml == 0: ml = -1; left = meta
				else:
					var n := mini(ml - mb.size(), ch.size() - i); mb.append_array(ch.slice(i, i + n)); i += n
					if mb.size() >= ml:
						var s := mb.get_string_from_utf8(); if s == "": s = mb.get_string_from_ascii()
						var a := s.find("StreamTitle='"); var b := s.find("';", a)
						if a >= 0 and b > a: mx.lock(); title = s.substr(a + 13, b - a - 13).strip_edges(); mx.unlock()
						ml = -1; left = meta
		# cortar en frames MP3
		var p := 0
		while p + 4 <= buf.size():
			var fl := _flen(buf, p)
			if fl <= 0: p += 1; continue
			if p + fl + 4 > buf.size(): break
			if frames.is_empty() and _flen(buf, p + fl) <= 0: p += 1; continue
			if frames.is_empty(): # cabecera Xing/Info: no es audio
				var hx := buf.slice(p, p + 48).hex_encode()
				if "496e666f" in hx or "58696e67" in hx: p += fl; continue
			frames.append(buf.slice(p, p + fl)); fresh += 1; p += fl
		if p > 0: buf = buf.slice(p)
		while fresh >= 41: # 40 frames nuevos + 1 para fundir con el siguiente
			var st := frames.size() - fresh; var pre := mini(10, st)
			tail = _decode(frames, st - pre, pre, 40, tail)
			fresh -= 40; frames = frames.slice(maxi(0, st + 40 - 10))
func _recv(io: StreamPeer): # null si se cerró
	if io is StreamPeerTLS:
		io.poll()
		if io.get_status() != StreamPeerTLS.STATUS_CONNECTED: return null
	else:
		io.poll()
		if io.get_status() != StreamPeerTCP.STATUS_CONNECTED: return null
	var n: int = io.get_available_bytes()
	if n <= 0:
		if io is StreamPeerTLS: # algunos datos solo aparecen al leer
			var r: Array = io.get_partial_data(8192)
			return r[1] if r[0] == OK else null
		return PackedByteArray()
	var r: Array = io.get_partial_data(mini(n, 16384))
	return r[1] if r[0] == OK else null
func _decode(fr: Array[PackedByteArray], from: int, pre: int, n: int, tail: PackedVector2Array) -> PackedVector2Array:
	var d := PackedByteArray()
	for i in range(from, from + pre + n + 1): d.append_array(fr[i])
	var s := AudioStreamMP3.new(); s.data = d
	var pb := s.instantiate_playback(); if pb == null: return tail
	var hz := _hz(fr[from]); var spf := 1152 if (fr[from][1] >> 3) & 3 == 3 else 576; var k := rate / hz
	pb.start(0.0)
	# el decodificador se come los primeros frames si les falta la reserva de bits de los anteriores
	var drop := 0; var have := 0; var v3 := spf == 1152
	while drop < 8:
		var f := fr[from + drop]; var o := 4 if f[1] & 1 else 6; var mono := (f[3] >> 6) == 3
		if have >= ((f[o] << 1 | f[o + 1] >> 7) if v3 else int(f[o])): break
		have = mini(511, have + f.size() - o - ((17 if mono else 32) if v3 else (9 if mono else 17))); drop += 1
	if pre < drop: n -= drop - pre; pre = drop
	var a := int(round((pre - drop) * spf * k)); var b := int(round((pre - drop + n) * spf * k)); var e := int(floor((pre - drop + n + 1) * spf * k)) - 8
	var all := pb.mix_audio(1.0, e)
	var out := all.slice(a, b); var x := mini(256, tail.size())
	for i in x: var w := float(i) / x; out[i] = tail[i] * (1.0 - w) + out[i] * w
	mx.lock(); pcm.append(out); pcm_n += out.size(); mx.unlock()
	return all.slice(b, mini(b + 256, all.size()))
const BR1 := [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0]
const BR2 := [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0]
static func _hz(b: PackedByteArray, p := 0) -> int:
	var v := (b[p + 1] >> 3) & 3; var r := (b[p + 2] >> 2) & 3
	if r == 3 or v == 1: return 0
	return [44100, 48000, 32000][r] / (1 if v == 3 else (2 if v == 2 else 4))
static func _flen(b: PackedByteArray, p: int) -> int:
	if p + 4 > b.size() or b[p] != 0xFF or (b[p + 1] & 0xE0) != 0xE0 or ((b[p + 1] >> 1) & 3) != 1: return 0
	var v3 := (b[p + 1] >> 3) & 3 == 3; var hz := _hz(b, p); var br: int = (BR1 if v3 else BR2)[b[p + 2] >> 4]
	if hz == 0 or br == 0: return 0
	return int((144000 if v3 else 72000) * br / hz) + ((b[p + 2] >> 1) & 1)
