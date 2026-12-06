class_name RhythmClock
extends Node

signal beat_tick(beat_index: int, beat_in_bar: int)

var bpm: float = 90.0
var sec_per_beat: float = 60.0 / 90.0
var bar_duration: float = 4.0 * (60.0 / 90.0)

var is_running: bool = false
var is_paused: bool = false
var song_time: float = 0.0
var current_beat: float = 0.0

var _player: AudioStreamPlayer
var _loop_count: int = 0
var _loop_duration: float = 4.0 * (60.0 / 90.0)
var _last_raw_pos: float = 0.0
var _last_emitted_beat: int = -1
var _use_fallback_clock: bool = false
var _use_movie_clock: bool = false
var _start_usec: int = 0
var _paused_total_usec: int = 0
var _pause_begin_usec: int = 0
var _dsp_offset: float = 0.0


func _ready() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
	_player = AudioStreamPlayer.new()
	_player.name = "MetronomePlayer"
	_player.bus = "Music"
	add_child(_player)


func start(target_bpm: float) -> void:
	bpm = maxf(target_bpm, 40.0)
	sec_per_beat = 60.0 / bpm
	bar_duration = sec_per_beat * 4.0

	_loop_count = 0
	_loop_duration = bar_duration
	_last_raw_pos = 0.0
	_last_emitted_beat = -1
	song_time = 0.0
	current_beat = 0.0
	is_paused = false
	_paused_total_usec = 0
	_pause_begin_usec = 0
	_dsp_offset = 0.0

	_player.stop()
	_player.stream_paused = false
	var target_i := int(round(bpm))
	var bgm_path := "res://assets/audio/loops/bgm_neg_%d.wav" % target_i
	var tifa_path := "res://assets/audio/loops/tifa_%d.wav" % target_i
	var loop_path := bgm_path if ResourceLoader.exists(bgm_path) else tifa_path
	if ResourceLoader.exists(loop_path):
		var loaded := load(loop_path)
		if loaded is AudioStreamWAV:
			var wav: AudioStreamWAV = loaded.duplicate()
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
			_loop_duration = maxf(wav.get_length(), bar_duration)
			_player.stream = wav
		else:
			_player.stream = loaded
	else:
		_player.stream = SynthAudio.create_metronome_loop(bpm)
	_player.play()

	_use_movie_clock = OS.has_feature("movie")
	_use_fallback_clock = (AudioServer.get_driver_name() == "Dummy")
	_start_usec = Time.get_ticks_usec()
	is_running = true


func stop() -> void:
	is_running = false
	is_paused = false
	if _player:
		_player.stream_paused = false
		_player.stop()


func set_paused(paused: bool) -> void:
	if not is_running or is_paused == paused:
		return
	is_paused = paused
	if _player:
		_player.stream_paused = paused
	if paused:
		_pause_begin_usec = Time.get_ticks_usec()
	else:
		_paused_total_usec += Time.get_ticks_usec() - _pause_begin_usec


func _get_wall_elapsed() -> float:
	var now_usec := _pause_begin_usec if is_paused else Time.get_ticks_usec()
	return float(now_usec - _start_usec - _paused_total_usec) / 1_000_000.0


func get_song_time() -> float:
	if not is_running or is_paused:
		return maxf(song_time, 0.0)
	if _use_movie_clock:
		return maxf(song_time, 0.0)

	var wall := _get_wall_elapsed()
	if _use_fallback_clock:
		song_time = maxf(wall, song_time)
		return song_time

	var raw_pos := _player.get_playback_position()
	var mix_delta := AudioServer.get_time_since_last_mix()
	var latency := AudioServer.get_output_latency()

	# Detect looping wrap-around on the AudioStreamWAV
	if raw_pos < _last_raw_pos - (_loop_duration * 0.5):
		_loop_count += 1
	_last_raw_pos = raw_pos

	var dsp_time := (_loop_count * _loop_duration) + raw_pos + mix_delta - latency
	# Gently phase-lock smooth monotonic wall clock to DSP clock to eliminate buffer-chunk jumps
	var err := dsp_time - (wall + _dsp_offset)
	if absf(err) < 0.15:
		_dsp_offset += err * 0.12
	var smooth := wall + _dsp_offset
	if smooth > song_time:
		song_time = smooth
	return maxf(song_time, 0.0)


func get_current_beat() -> float:
	return get_song_time() / sec_per_beat


func _process(delta: float) -> void:
	if not is_running or is_paused:
		return
	if _use_movie_clock:
		song_time += delta
	var t := get_song_time()
	current_beat = t / sec_per_beat
	var whole_beat := int(floor(current_beat))
	if whole_beat > _last_emitted_beat and whole_beat >= 0:
		_last_emitted_beat = whole_beat
		beat_tick.emit(whole_beat, whole_beat % 4)
