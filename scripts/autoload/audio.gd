extends Node
## Procedural audio: every sound effect and music loop is synthesized at runtime.
## Add a song by adding an entry to SONGS (chords per bar + 8th-note melody).

const SR := 22050
var _sfx := {}
var _players: Array = []
var _next := 0
var _music: AudioStreamPlayer
var _songs := {}
var _current_song := ""
var _thread: Thread
var _pending_song := ""

const NOTE := {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
const CHORD_TYPES := {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "sus": [0, 5, 7], "dim": [0, 3, 6]}

# melody tokens: note+octave (A4), "-" hold, "." rest. 8 tokens per bar.
const SONGS := {
	"title": {"bpm": 128, "chords": ["Am", "F", "C", "G", "Am", "F", "G", "E"], "drums": "k.h.s.h.k.k.s.h.",
		"lead": "A4 . C5 . E5 - D5 C5 | A4 - - . F4 . A4 . | G4 . C5 . E5 - G5 - | D5 - - . B4 . G4 . | A4 . C5 . E5 - D5 C5 | F5 - E5 - D5 - C5 - | D5 - B4 - G4 - D5 - | E5 - - - G#4 - B4 -", "lead_vol": 0.16},
	"calm": {"bpm": 92, "chords": ["C", "Am", "F", "G", "C", "Am", "Dm", "G"], "drums": "k...h...k...h...",
		"lead": "E5 - - . D5 - C5 - | C5 - - . A4 - - . | A4 - C5 - F5 - E5 - | D5 - - - - . . . | E5 - - . G5 - E5 - | C5 - - . A4 - - . | D5 - F5 - A5 - G5 - | G5 - - - - . . .", "lead_vol": 0.11},
	"tension": {"bpm": 108, "chords": ["Dm", "Dm", "A#", "A", "Dm", "Dm", "G", "A"], "drums": "k..hk.s.k..hk.sh",
		"lead": "D5 . . D5 . . F5 . | E5 - - . . . . . | D5 . . D5 . . A#4 . | A4 - - - . . . . | D5 . F5 . A5 . G5 . | F5 - E5 - D5 - . . | G4 . A#4 . D5 . G5 . | E5 - - - C#5 - - -", "lead_vol": 0.12},
	"fight": {"bpm": 150, "chords": ["Em", "Em", "C", "D", "Em", "Em", "C", "B"], "drums": "k.hsk.hsk.hsk.ss",
		"lead": "E5 . E5 . G5 . E5 . | B5 - A5 - G5 - F#5 - | E5 . E5 . G5 . A5 . | F#5 - - - D5 - - - | E5 . E5 . G5 . E5 . | B5 - A5 - G5 - B5 - | C6 - B5 - A5 - G5 - | F#5 - - - D#5 - - -", "lead_vol": 0.13},
	"street": {"bpm": 140, "chords": ["Am", "Am", "G", "G", "F", "F", "E", "E"], "drums": "k.hsk.hs",
		"lead": "A4 . A4 C5 . A4 G4 . | A4 - - - E4 - - . | G4 . G4 B4 . G4 F#4 . | G4 - - - D4 - - . | F4 . A4 . C5 . F5 . | E5 - D5 - C5 - A4 - | G#4 . B4 . E5 . G#5 . | E5 - - - - - . .", "lead_vol": 0.12},
	"boss": {"bpm": 160, "chords": ["Cm", "Cm", "G#", "G#", "A#", "A#", "G", "G"], "drums": "kkhsk.hskkhsk.ss",
		"lead": "C5 . D#5 . G5 . C6 . | A#5 - G5 - D#5 - D5 - | C5 . D#5 . G#5 . C6 . | A#5 - G#5 - G5 - - - | A#4 . D5 . F5 . A#5 . | A5 - F5 - D5 - A#4 - | B4 . D5 . G5 . B5 . | D6 - C6 - B5 - G5 -", "lead_vol": 0.13},
	"sad": {"bpm": 72, "chords": ["Am", "F", "C", "E", "Am", "Dm", "E", "Am"], "drums": "",
		"lead": "E5 - - - C5 - - - | A4 - - - - - . . | G4 - C5 - E5 - - - | G#4 - - - - - . . | A4 - C5 - E5 - A5 - | F5 - - - D5 - - - | E5 - D5 - B4 - G#4 - | A4 - - - - - - .", "lead_vol": 0.12},
	"final": {"bpm": 144, "chords": ["Am", "F", "G", "Em", "F", "G", "Am", "E"], "drums": "k.hsk.hsk.hskkss",
		"lead": "A5 - E5 - C5 - E5 - | F5 - - - A5 - - - | G5 - D5 - B4 - D5 - | E5 - - - G5 - - - | F5 . E5 . D5 . C5 . | D5 . E5 . F5 . G5 . | A5 - - - C6 - B5 - | G#5 - - - E5 - - -", "lead_vol": 0.14},
	"montage": {"bpm": 132, "chords": ["C", "G", "Am", "F", "C", "G", "F", "G"], "drums": "k.hsk.hsk.hsk.ss",
		"lead": "C5 . E5 . G5 - E5 . | D5 - - . B4 . G4 . | A4 . C5 . E5 - A5 . | F5 - - - E5 - D5 - | C5 . E5 . G5 - C6 . | B5 - - . G5 . D5 . | A5 - G5 - F5 - E5 - | D5 - - - G5 - B5 -", "lead_vol": 0.13},
	"ashes": {"bpm": 84, "chords": ["Em", "C", "G", "D", "Em", "C", "Am", "B"], "drums": "k.......k...s...",
		"lead": "B4 - - - G4 - - - | E4 - - - - - . . | D5 - - - B4 - G4 - | A4 - - - - - . . | B4 - - - E5 - - - | G5 - - - E5 - C5 - | A4 - C5 - E5 - D5 - | D#5 - - - - - . .", "lead_vol": 0.11},
	"hope": {"bpm": 100, "chords": ["F", "G", "Em", "Am", "F", "G", "C", "C"], "drums": "k...s...k.k.s...",
		"lead": "A4 - C5 - F5 - - - | G5 - F5 - E5 - D5 - | E5 - - - B4 - - - | C5 - - - - - . . | A4 - C5 - F5 - A5 - | G5 - - - F5 - E5 - | E5 - - - D5 - C5 - | C5 - - - - - - .", "lead_vol": 0.12},
	"party": {"bpm": 124, "chords": ["C", "F", "G", "C", "Am", "F", "G", "G"], "drums": "k.hsk.hsk.hsk.hs",
		"lead": "C5 . E5 G5 . E5 C5 . | F5 - A5 - G5 . F5 . | D5 . G5 . B5 - A5 G5 | C6 - - - G5 - - . | A5 . G5 E5 . C5 E5 . | F5 - E5 - D5 - C5 - | B4 . D5 . G5 . F5 . | E5 - D5 - B4 - G4 -", "lead_vol": 0.13},
	"space": {"bpm": 112, "chords": ["Am7", "F", "Dm7", "Esus", "Am7", "F", "G", "E"], "drums": "k...s.h.k.k.s.h.",
		"lead": "A4 . E5 . A5 . G5 . | F5 - - - C5 - A4 . | D5 . F5 . A5 . C6 . | B5 - - - E5 - - . | A5 . G5 . E5 . C5 . | F5 - A5 - C6 - A5 - | G5 . D5 . B4 . D5 . | E5 - - - G#5 - - -", "lead_vol": 0.12},
	"arcade": {"bpm": 138, "chords": ["D", "A", "Bm", "G", "D", "A", "G", "A"], "drums": "k.hsk.hs",
		"lead": "D5 . F#5 . A5 . F#5 . | E5 - A5 - C#6 - A5 . | B5 . A5 . F#5 . D5 . | G5 - - - B5 - - . | A5 . F#5 . D5 . F#5 . | E5 - C#5 - E5 - A5 - | G5 . F#5 . E5 . D5 . | E5 - - - A4 - C#5 -", "lead_vol": 0.13},
	"survival": {"bpm": 162, "chords": ["Gm", "Gm", "D#", "F", "Gm", "Gm", "D#", "D"], "drums": "kkhsk.hskkhsk.ss",
		"lead": "G5 . G5 . A#5 . G5 . | D6 - C6 - A#5 - A5 - | G5 . G5 . A#5 . C6 . | A5 - - - F5 - - - | G5 . A#5 . D6 . G6 . | F6 - D#6 - D6 - C6 - | A#5 . G5 . D#5 . G5 . | F#5 - - - D5 - - -", "lead_vol": 0.12},
	"sunset": {"bpm": 96, "chords": ["G", "D", "Em", "C", "G", "D", "C", "D"], "drums": "k...h...k.k.h...",
		"lead": "B4 - D5 - G5 - - . | F#5 - E5 - D5 - - . | E5 - G5 - B5 - - . | A5 - G5 - E5 - - . | D5 - G5 - B5 - D6 - | C6 - B5 - A5 - F#5 - | G5 - - - E5 - C5 - | D5 - - - - - . .", "lead_vol": 0.12},
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_build_sfx()
	if OS.has_feature("web"):
		# web build has no threads: songs render on demand instead
		return
	_thread = Thread.new()
	_thread.start(_render_all_songs)

func _exit_tree() -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()

# ------------------------------------------------------------ helpers
func _to_wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w

func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * SR))
	return b

func _build_sfx() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	# hit: thump + noise
	var b := _buf(0.16)
	for i in b.size():
		var t := float(i) / SR
		var env := exp(-t * 30.0)
		b[i] = (sin(TAU * (140.0 - t * 500.0) * t) * 0.8 + rng.randf_range(-1, 1) * 0.5 * exp(-t * 60.0)) * env
	_sfx["hit"] = _to_wav(b)
	b = _buf(0.3)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (sin(TAU * (110.0 - t * 200.0) * t) * 0.9 + rng.randf_range(-1, 1) * 0.6 * exp(-t * 25.0)) * exp(-t * 14.0)
	_sfx["hit_big"] = _to_wav(b)
	b = _buf(0.1)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (rng.randf_range(-1, 1) * 0.4 + sin(TAU * 900.0 * t) * 0.3) * exp(-t * 50.0)
	_sfx["block"] = _to_wav(b)
	b = _buf(0.14)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / SR
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.15 + t * 2.0)
		b[i] = lp * sin(PI * t / 0.14) * 0.6
	_sfx["whoosh"] = _to_wav(b)
	b = _buf(1.6)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (sin(TAU * 880.0 * t) * 0.5 + sin(TAU * 1320.0 * t) * 0.25 + sin(TAU * 2210.0 * t) * 0.15) * exp(-t * 2.5) * 0.7
	_sfx["bell"] = _to_wav(b)
	b = _buf(0.06)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (1.0 if fmod(t * 660.0, 1.0) < 0.5 else -1.0) * 0.18 * (1.0 - t / 0.06)
	_sfx["blip"] = _to_wav(b)
	b = _buf(0.14)
	for i in b.size():
		var t := float(i) / SR
		var f := 520.0 if t < 0.06 else 780.0
		b[i] = (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.18 * (1.0 - t / 0.14)
	_sfx["select"] = _to_wav(b)
	b = _buf(0.02)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (1.0 if fmod(t * 1200.0, 1.0) < 0.5 else -1.0) * 0.06
	_sfx["text"] = _to_wav(b)
	b = _buf(0.5)
	for i in b.size():
		var t := float(i) / SR
		var f := 200.0 + t * 900.0
		b[i] = (1.0 if fmod(t * f, 1.0) < 0.3 else -1.0) * 0.15 * (1.0 - t / 0.5)
	_sfx["power"] = _to_wav(b)
	b = _buf(0.3)
	for i in b.size():
		var t := float(i) / SR
		b[i] = rng.randf_range(-1, 1) * 0.5 * exp(-t * 10.0) * (1.0 if fmod(t * 60.0, 1.0) < 0.5 else 0.3)
	_sfx["zap"] = _to_wav(b)
	b = _buf(0.4)
	lp = 0.0
	for i in b.size():
		var t := float(i) / SR
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.08)
		b[i] = lp * 1.6 * exp(-t * 5.0)
	_sfx["fire"] = _to_wav(b)
	b = _buf(0.35)
	for i in b.size():
		var t := float(i) / SR
		b[i] = sin(TAU * (1800.0 - t * 2000.0) * t) * 0.25 * exp(-t * 8.0) + rng.randf_range(-1, 1) * 0.1 * exp(-t * 20.0)
	_sfx["ice"] = _to_wav(b)
	b = _buf(0.6)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (sin(TAU * (60.0 + 30.0 * sin(t * 20.0)) * t) * 0.8 + rng.randf_range(-1, 1) * 0.3) * exp(-t * 4.0)
	_sfx["slam"] = _to_wav(b)
	b = _buf(0.25)
	for i in b.size():
		var t := float(i) / SR
		b[i] = (sin(TAU * 660.0 * t) + sin(TAU * 990.0 * t)) * 0.2 * exp(-t * 9.0)
	_sfx["counter"] = _to_wav(b)
	b = _buf(1.4)
	lp = 0.0
	for i in b.size():
		var t := float(i) / SR
		lp = lerpf(lp, rng.randf_range(-1, 1), 0.3)
		b[i] = lp * 0.5 * sin(PI * t / 1.4)
	_sfx["crowd"] = _to_wav(b)
	b = _buf(0.5)
	for i in b.size():
		var t := float(i) / SR
		b[i] = sin(TAU * 220.0 * t * (1.0 + t)) * 0.3 * exp(-t * 4.0)
	_sfx["teleport"] = _to_wav(b)
	b = _buf(0.9)
	for i in b.size():
		var t := float(i) / SR
		b[i] = sin(TAU * (50.0 + t * 40.0) * t) * 0.7 * (1.0 - t / 0.9)
	_sfx["gravity"] = _to_wav(b)

func sfx(sfx_name: String, pitch: float = 1.0, vol: float = 1.0) -> void:
	if not _sfx.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sfx[sfx_name]
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.volume_db = linear_to_db(maxf(0.001, Game.settings.get("sfx", 0.8) * vol))
	p.play()

# ------------------------------------------------------------ music
func music(song: String) -> void:
	if song == _current_song and _music.playing:
		return
	_current_song = song
	if song == "" or song == "none":
		_music.stop()
		return
	if not _songs.has(song) and _thread == null and SONGS.has(song):
		_songs[song] = _to_wav(_render_song(SONGS[song]), true)
	if not _songs.has(song):
		_pending_song = song
		return
	_music.stream = _songs[song]
	_music.volume_db = linear_to_db(maxf(0.001, Game.settings.get("music", 0.7) * 0.8))
	_music.play()

func stop_music() -> void:
	_current_song = ""
	_music.stop()

func refresh_volume() -> void:
	_music.volume_db = linear_to_db(maxf(0.001, Game.settings.get("music", 0.7) * 0.8))

func _midi(tok: String) -> int:
	var name := tok.substr(0, tok.length() - 1)
	var octv := int(tok.substr(tok.length() - 1))
	return 12 * (octv + 1) + int(NOTE.get(name, 0))

func _chord_notes(c: String) -> Array:
	var root := c.substr(0, 2) if c.length() > 1 and c[1] == "#" else c.substr(0, 1)
	var kind := c.substr(root.length())
	var base := 48 + int(NOTE.get(root, 0))
	var out := []
	for iv in CHORD_TYPES.get(kind, [0, 4, 7]):
		out.append(base + iv)
	return out

func _render_all_songs() -> void:
	for k in SONGS:
		var buf := _render_song(SONGS[k])
		call_deferred("_song_ready", k, buf)

func _song_ready(k: String, buf: PackedFloat32Array) -> void:
	_songs[k] = _to_wav(buf, true)
	if _pending_song == k:
		_pending_song = ""
		_current_song = ""
		music(k)

func _render_song(def: Dictionary) -> PackedFloat32Array:
	var bpm: float = def["bpm"]
	var step := 60.0 / bpm / 2.0
	var chords: Array = def["chords"]
	var lead_tokens := []
	for tok in String(def["lead"]).split(" ", false):
		if tok != "|":
			lead_tokens.append(tok)
	var steps := chords.size() * 8
	var n := int(steps * step * SR)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var spb := int(step * SR)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# bass + arp
	for bar in chords.size():
		var notes := _chord_notes(chords[bar])
		for s in 8:
			var start := (bar * 8 + s) * spb
			var bass_m: int = notes[0] - 12 if s % 4 != 3 else notes[0]
			var bf := 440.0 * pow(2.0, (bass_m - 69) / 12.0)
			var arp_m: int = notes[s % notes.size()] + 12
			var af := 440.0 * pow(2.0, (arp_m - 69) / 12.0)
			for i in spb:
				var idx := start + i
				if idx >= n: break
				var t := float(i) / SR
				var ph := fmod(t * bf, 1.0)
				var tri := 4.0 * absf(ph - 0.5) - 1.0
				buf[idx] += tri * 0.22 * minf(1.0, (spb - i) / 300.0)
				var aph := fmod(t * af, 1.0)
				buf[idx] += (1.0 if aph < 0.5 else -1.0) * 0.035 * exp(-t * 9.0)
	# lead
	var lv: float = def.get("lead_vol", 0.12)
	var i_tok := 0
	while i_tok < lead_tokens.size() and i_tok < steps:
		var tok: String = lead_tokens[i_tok]
		if tok == "." or tok == "-":
			i_tok += 1
			continue
		var length := 1
		while i_tok + length < lead_tokens.size() and lead_tokens[i_tok + length] == "-":
			length += 1
		var f := 440.0 * pow(2.0, (_midi(tok) - 69) / 12.0)
		var start := i_tok * spb
		var dur := length * spb
		for i in dur:
			var idx := start + i
			if idx >= n: break
			var t := float(i) / SR
			var vib := 1.0 + 0.004 * sin(t * 30.0) * minf(1.0, t * 4.0)
			var ph := fmod(t * f * vib, 1.0)
			var env := minf(1.0, t * 200.0) * (0.75 + 0.25 * exp(-t * 6.0)) * minf(1.0, float(dur - i) / 400.0)
			buf[idx] += (1.0 if ph < 0.25 else -1.0) * lv * env
		i_tok += length
	# drums
	var pat: String = def.get("drums", "")
	if pat != "":
		for s in steps * 2:
			var c := pat[s % pat.length()]
			var start := s * spb / 2
			match c:
				"k":
					for i in int(0.12 * SR):
						if start + i >= n: break
						var t := float(i) / SR
						buf[start + i] += sin(TAU * (120.0 - t * 600.0) * t) * 0.35 * exp(-t * 25.0)
				"s":
					for i in int(0.1 * SR):
						if start + i >= n: break
						var t := float(i) / SR
						buf[start + i] += rng.randf_range(-1, 1) * 0.16 * exp(-t * 30.0)
				"h":
					for i in int(0.03 * SR):
						if start + i >= n: break
						var t := float(i) / SR
						buf[start + i] += rng.randf_range(-1, 1) * 0.05 * exp(-t * 90.0)
	for i in n:
		buf[i] = clampf(buf[i] * 0.9, -1.0, 1.0)
	return buf
