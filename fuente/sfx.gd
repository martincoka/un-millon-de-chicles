extends Node
var pool: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var vac: AudioStreamPlayer
var snd := {}
var last := {}
var cur := "calma"
func _ready() -> void:
	AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, "Musica")
	for n in ["click", "stick", "buy", "pop", "gold", "stage", "scrape", "ice", "canon", "boom", "static", "coin", "step"]: snd[n] = load("res://sfx/%s.wav" % n)
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); pool.append(p)
	music = AudioStreamPlayer.new(); add_child(music)
	var m: AudioStreamOggVorbis = load("res://sfx/music.ogg"); m.loop = true
	music.stream = m; music.volume_db = -9.0; music.bus = "Musica"
	vac = AudioStreamPlayer.new(); add_child(vac); vac.stream = load("res://sfx/vac.wav"); vac.volume_db = -80.0
	vac.finished.connect(vac.play)
	apply()
func apply() -> void:
	AudioServer.set_bus_mute(0, not G.sound)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(maxf(.0001, G.music_vol)))
	if G.sound and not vac.playing: vac.play()
	var own := G.station in ["calma", "pachanga", "muineira"]
	if own:
		if cur != G.station: cur = G.station; var mm: AudioStreamOggVorbis = load("res://sfx/%s.ogg" % {"calma": "music"}.get(cur, cur)); mm.loop = true; music.stream = mm; music.play()
		elif not music.playing: music.play()
	else: music.stop()
func motor(on: bool, d: float) -> void: vac.volume_db = move_toward(vac.volume_db, -12.0 if on else -60.0, d * 220.0)
func play(n: String, db := -6.0, pitch := 1.0, gap := 45) -> void:
	var t := Time.get_ticks_msec()
	if t - last.get(n, -999) < gap: return
	last[n] = t
	for p in pool:
		if not p.playing:
			p.stream = snd[n]; p.volume_db = db; p.pitch_scale = pitch * randf_range(.93, 1.07); p.play(); return
