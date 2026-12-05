class_name NegotiationManager
extends Node

signal state_changed(phase: String, round_idx: int, total_rounds: int)
signal npc_vocalized(sound_key: String, note_index: int)
signal judgement_made(judgement: int, reason: String, sound_key: String, haggle: float, hearts: int, streak: int)
signal sustain_tick(sound_key: String, haggle: float)
signal npc_rejected(reject_line: String, next_bpm: float)
signal last_stand_started(total_rounds: int, next_bpm: float)
signal negotiation_finished(won: bool, quick_deal: bool)

enum Phase { IDLE, COUNT_IN, NPC_TURN, TURN_GAP, PLAYER_TURN, PRE_NPC_GAP, NPC_REJECT, FINISHED }

const NPC_TURN_BEATS := 4.0
const TURN_GAP_BEATS := 2.0
const PLAYER_TURN_BEATS := 4.0
const PRE_NPC_GAP_BEATS := 2.0
const ROUND_STRIDE_BEATS := 12.0 # 4 (NPC) + 2 (Gap) + 4 (Player) + 2 (Pre-NPC)

var clock: RhythmClock
var phase: Phase = Phase.IDLE
var is_paused: bool = false
var is_last_stand: bool = false
var difficulty_level: int = 1
var _reject_timer: float = 0.0

var npc_data: Dictionary = {}
var is_risky: bool = false
var active_bpm: float = 90.0
var rounds: Array = []
var current_round_idx: int = 0

const NO_DEAL_THRESHOLD := 0.18
const NO_DEAL_MAX_TIME := 3.2

var haggle: float = 0.50
var hearts: int = 3
var max_hearts: int = 3
var no_deal_danger_time: float = 0.0
var perfect_streak: int = 0
var combo_count: int = 0
var held_keys: Dictionary = {"A": false, "S": false, "D": false, "F": false}
var _sustain_accum: float = 0.0

# Current turn note instances with absolute target_time and beat_in_bar
var npc_notes: Array = []
var player_notes: Array = []
var current_turn_start_beat: float = 0.0

var _vowel_players: Array[AudioStreamPlayer] = []
var _npc_wavs: Dictionary = {}
var _npc_voice_banks: Dictionary = {} # npc_id -> { "A": AudioStream, ... }
var _player_wavs: Dictionary = {}
var _voice_crack_wav: AudioStream
var _perfect_ting_wav: AudioStream
var _beat_tap_wav: AudioStream
var _fanfare_wav: AudioStream
var _fail_wav: AudioStream


func _load_audio_or_fallback(path: String, fallback: AudioStream) -> AudioStream:
	if ResourceLoader.exists(path):
		var s := load(path) as AudioStream
		if s != null:
			return s
	return fallback


func _ready() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_vowel_players.append(p)

	# Load real tuned open-source vocal & acoustic SFX WAVs (fallback to SynthAudio only if missing)
	for k in ["A", "S", "D", "F"]:
		_npc_wavs[k] = _load_audio_or_fallback(
			"res://assets/audio/vocals/npc_%s.wav" % k,
			SynthAudio.create_vowel_sound(k, true)
		)
		_player_wavs[k] = _load_audio_or_fallback(
			"res://assets/audio/vocals/player_%s.wav" % k,
			SynthAudio.create_vowel_sound(k, false)
		)
	# Per-NPC personality voice banks (elder_trader, farmer, blacksmith, tribal_leader)
	for npc_id in ["elder_trader", "farmer", "blacksmith", "tribal_leader"]:
		var bank := {}
		for k in ["A", "S", "D", "F"]:
			bank[k] = _load_audio_or_fallback(
				"res://assets/audio/vocals/%s_%s.wav" % [npc_id, k],
				_npc_wavs[k]
			)
		_npc_voice_banks[npc_id] = bank
	_voice_crack_wav = _load_audio_or_fallback("res://assets/audio/sfx/voice_crack.wav", SynthAudio.create_voice_crack())
	_perfect_ting_wav = _load_audio_or_fallback("res://assets/audio/sfx/perfect_ting.wav", null)
	_beat_tap_wav = _load_audio_or_fallback("res://assets/audio/sfx/beat_tap.wav", null)
	_fanfare_wav = _load_audio_or_fallback("res://assets/audio/sfx/barter_fanfare.wav", null)
	_fail_wav = _load_audio_or_fallback("res://assets/audio/sfx/fail.wav", null)


func start_negotiation(target_npc: Dictionary, risky: bool, rhythm_clock: RhythmClock) -> void:
	clock = rhythm_clock
	npc_data = target_npc
	is_risky = risky
	is_last_stand = false
	difficulty_level = clampi(int(npc_data.get("difficulty", 1)), 1, 4)
	active_bpm = float(npc_data.get("bpm", 90)) + (float(npc_data.get("risky_bpm_bonus", 15)) if risky else 0.0)

	var all_rounds: Array = npc_data.get("rounds", [])
	rounds = all_rounds.duplicate(true)
	if risky and rounds.size() > 2:
		rounds.pop_back()

	haggle = 0.48
	hearts = max_hearts
	no_deal_danger_time = 0.0
	perfect_streak = 0
	combo_count = 0
	_reject_timer = 0.0
	is_paused = false
	_schedule_phase_rounds(rounds, active_bpm)


func _schedule_phase_rounds(round_list: Array, target_bpm: float) -> void:
	rounds = round_list
	active_bpm = target_bpm
	current_round_idx = 0
	npc_notes.clear()
	player_notes.clear()
	current_turn_start_beat = 0.0

	phase = Phase.COUNT_IN
	clock.start(active_bpm)

	var sec_per_beat := 60.0 / active_bpm
	for r_idx in range(rounds.size()):
		var r_data: Dictionary = rounds[r_idx]
		var npc_bar_start := 4.0 + float(r_idx) * ROUND_STRIDE_BEATS
		var player_bar_start := npc_bar_start + NPC_TURN_BEATS + TURN_GAP_BEATS
		var r_npc_notes: Array = r_data.get("npc_notes", r_data.get("notes", []))
		var r_player_notes: Array = r_data.get("player_notes", r_data.get("notes", []))
		for n in r_npc_notes:
			var beat_in_bar := float(n["beat"]) - 1.0
			var npc_abs := npc_bar_start + beat_in_bar
			npc_notes.append({
				"round_idx": r_idx,
				"beat_in_bar": beat_in_bar,
				"abs_beat": npc_abs,
				"target_time": npc_abs * sec_per_beat,
				"sound": String(n["sound"]),
				"played": false,
				"owner": "NPC"
			})
		for pn in r_player_notes:
			var p_beat_in_bar := float(pn["beat"]) - 1.0
			var pl_abs := player_bar_start + p_beat_in_bar
			player_notes.append({
				"round_idx": r_idx,
				"beat_in_bar": p_beat_in_bar,
				"abs_beat": pl_abs,
				"hold_beats": float(pn.get("hold_beats", 0.0)),
				"holding": false,
				"hold_done": false,
				"target_time": pl_abs * sec_per_beat,
				"sound": String(pn["sound"]),
				"judged": false,
				"result": "",
				"owner": "PLAYER"
			})

	state_changed.emit("COUNT_IN", 0, rounds.size())


func _trigger_npc_rejection() -> void:
	phase = Phase.NPC_REJECT
	if clock:
		clock.stop()
	npc_notes.clear()
	player_notes.clear()
	haggle = 0.40
	_reject_timer = 2.6
	_play_wav(_fail_wav)
	var next_bpm := float(npc_data.get("last_stand_bpm", float(npc_data.get("bpm", 90)) + 10.0))
	if is_risky:
		next_bpm += float(npc_data.get("risky_bpm_bonus", 15))
	var line := String(npc_data.get("reject_line", "Tidak semudah itu! Ini kesempatan terakhirmu!"))
	npc_rejected.emit(line, next_bpm)


func _start_last_stand() -> void:
	is_last_stand = true
	hearts = maxi(hearts, 2) # Ensure at least 2 hearts for a tense but fair climax
	var next_bpm := float(npc_data.get("last_stand_bpm", float(npc_data.get("bpm", 90)) + 10.0))
	if is_risky:
		next_bpm += float(npc_data.get("risky_bpm_bonus", 15))
	var ls_rounds: Array = npc_data.get("last_stand_rounds", []).duplicate(true)
	last_stand_started.emit(ls_rounds.size(), next_bpm)
	_schedule_phase_rounds(ls_rounds, next_bpm)


func stop_negotiation() -> void:
	phase = Phase.IDLE
	is_paused = false
	if clock:
		clock.stop()


func set_paused(paused: bool) -> void:
	if phase == Phase.IDLE or phase == Phase.FINISHED:
		is_paused = false
		return
	is_paused = paused
	if clock:
		clock.set_paused(paused)


func is_npc_camera_focus(beat: float) -> bool:
	if phase == Phase.NPC_TURN:
		return true
	if phase == Phase.COUNT_IN and beat >= 2.75:
		return true
	if phase == Phase.PRE_NPC_GAP and beat >= (current_turn_start_beat + PRE_NPC_GAP_BEATS - 1.25):
		return true
	return false


func can_accept_player_input() -> bool:
	if is_paused or phase == Phase.IDLE or phase == Phase.NPC_REJECT or phase == Phase.FINISHED or clock == null:
		return false
	if phase == Phase.PLAYER_TURN:
		return true
	# Allow hitting the first player note slightly early (within ±EARLY_MISS_WINDOW)
	var t := clock.get_song_time()
	for n in player_notes:
		if not n.get("judged", false):
			return absf(t - float(n["target_time"])) <= InputEvaluator.EARLY_MISS_WINDOW
	return false


func _process(delta: float) -> void:
	if is_paused or phase == Phase.IDLE or phase == Phase.FINISHED or clock == null:
		return

	if phase == Phase.NPC_REJECT:
		_reject_timer -= delta
		if _reject_timer <= 0.0:
			_start_last_stand()
		return

	var beat := clock.get_current_beat()
	var t := clock.get_song_time()

	# 1. Advance phase & round transitions FIRST so camera & state match exact note beats
	match phase:
		Phase.COUNT_IN:
			if beat >= 4.0:
				_begin_npc_turn(0)
		Phase.NPC_TURN:
			if beat >= current_turn_start_beat + NPC_TURN_BEATS:
				_begin_turn_gap(current_round_idx)
		Phase.TURN_GAP:
			if beat >= current_turn_start_beat + TURN_GAP_BEATS:
				_begin_player_turn(current_round_idx)
		Phase.PLAYER_TURN:
			if beat >= current_turn_start_beat + PLAYER_TURN_BEATS:
				if current_round_idx + 1 < rounds.size():
					_begin_pre_npc_gap(current_round_idx)
				elif not is_last_stand and npc_data.get("last_stand_rounds", []).size() > 0:
					_trigger_npc_rejection()
				else:
					_finish(true, false)
		Phase.PRE_NPC_GAP:
			if beat >= current_turn_start_beat + PRE_NPC_GAP_BEATS:
				_begin_npc_turn(current_round_idx + 1)

	# 2. Trigger NPC vocals on exact beat using that NPC's personality voice bank + musical pentatonic pitch
	var active_npc_id := String(npc_data.get("npc_id", ""))
	var active_bank: Dictionary = _npc_voice_banks.get(active_npc_id, _npc_wavs)
	for i in range(npc_notes.size()):
		var n: Dictionary = npc_notes[i]
		if not n["played"] and beat >= float(n["abs_beat"]):
			n["played"] = true
			var npc_pitch := _calc_vocal_pitch(String(n["sound"]), int(n["round_idx"]), float(n["beat_in_bar"]), false)
			_play_wav(active_bank.get(n["sound"], _npc_wavs.get(n["sound"], null)), npc_pitch)
			npc_vocalized.emit(String(n["sound"]), i)

	# 3. Collect expired player misses across all pre-scheduled player notes
	var expired := InputEvaluator.collect_expired_misses(t, player_notes)
	for idx in expired:
		var missed_sound: String = String(player_notes[idx]["sound"])
		_apply_judgement(InputEvaluator.Judgement.MISS, "MISSED", missed_sound)
		if phase == Phase.FINISHED:
			return

	# 3b. Track active Hold Note sustain bonuses (push BAR NEGO while holding!)
	var active_sustain_key := ""
	for n in player_notes:
		if bool(n.get("holding", false)):
			var s_key := String(n["sound"])
			var end_b := float(n["abs_beat"]) + float(n.get("hold_beats", 0.0))
			if not bool(held_keys.get(s_key, false)) or beat >= end_b:
				n["holding"] = false
				n["hold_done"] = true
			else:
				active_sustain_key = s_key
				var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
				var rate := (0.042 if is_last_stand else 0.026) * (active_bpm / 90.0)
				haggle = clampf(haggle + rate * delta, 0.0, max_haggle)
				_sustain_accum += delta
				if _sustain_accum >= 0.09:
					_sustain_accum = 0.0
					sustain_tick.emit(s_key, haggle)
				if haggle >= 0.90 and (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()):
					n["holding"] = false
					n["hold_done"] = true
					_finish(true, true)
					return
	if active_sustain_key == "":
		_sustain_accum = 0.0

	# 3c. Track NO DEAL danger zone timer (active singing turns only)
	if phase == Phase.NPC_TURN or phase == Phase.PLAYER_TURN:
		if haggle <= NO_DEAL_THRESHOLD:
			no_deal_danger_time += delta
			if no_deal_danger_time >= NO_DEAL_MAX_TIME:
				_finish(false, false)
				return
		else:
			no_deal_danger_time = maxf(no_deal_danger_time - delta * 1.5, 0.0)


func handle_player_input(sound_key: String) -> void:
	held_keys[sound_key] = true
	if not can_accept_player_input():
		return
	var t := clock.get_song_time()
	var res := InputEvaluator.evaluate_press(sound_key, t, player_notes)
	var j: int = res["judgement"]
	var n_idx: int = int(res.get("note_index", -1))
	if j != InputEvaluator.Judgement.MISS and n_idx >= 0 and n_idx < player_notes.size():
		if float(player_notes[n_idx].get("hold_beats", 0.0)) > 0.05:
			player_notes[n_idx]["holding"] = true
	if j == InputEvaluator.Judgement.MISS:
		_play_wav(_voice_crack_wav)
	else:
		var note_r_idx := current_round_idx
		var note_bib := 0.0
		if n_idx >= 0 and n_idx < player_notes.size():
			note_r_idx = int(player_notes[n_idx].get("round_idx", current_round_idx))
			note_bib = float(player_notes[n_idx].get("beat_in_bar", 0.0))
		var pl_pitch := _calc_vocal_pitch(sound_key, note_r_idx, note_bib, true)
		_play_wav(_player_wavs.get(sound_key, null), pl_pitch)
		_play_wav(_beat_tap_wav, 1.0, -2.5)
	_apply_judgement(j, String(res["reason"]), sound_key)


func handle_player_release(sound_key: String) -> void:
	held_keys[sound_key] = false
	for n in player_notes:
		if String(n.get("sound", "")) == sound_key and bool(n.get("holding", false)):
			n["holding"] = false
			n["hold_done"] = true


func _begin_npc_turn(r_idx: int) -> void:
	current_round_idx = r_idx
	phase = Phase.NPC_TURN
	current_turn_start_beat = 4.0 + float(r_idx) * ROUND_STRIDE_BEATS
	state_changed.emit("NPC_TURN", current_round_idx, rounds.size())


func _begin_turn_gap(r_idx: int) -> void:
	phase = Phase.TURN_GAP
	current_turn_start_beat = 4.0 + float(r_idx) * ROUND_STRIDE_BEATS + NPC_TURN_BEATS
	state_changed.emit("TURN_GAP", current_round_idx, rounds.size())


func _begin_player_turn(r_idx: int) -> void:
	phase = Phase.PLAYER_TURN
	current_turn_start_beat = 4.0 + float(r_idx) * ROUND_STRIDE_BEATS + NPC_TURN_BEATS + TURN_GAP_BEATS
	state_changed.emit("PLAYER_TURN", current_round_idx, rounds.size())


func _begin_pre_npc_gap(r_idx: int) -> void:
	phase = Phase.PRE_NPC_GAP
	current_turn_start_beat = 4.0 + float(r_idx) * ROUND_STRIDE_BEATS + NPC_TURN_BEATS + TURN_GAP_BEATS + PLAYER_TURN_BEATS
	state_changed.emit("PRE_NPC_GAP", current_round_idx, rounds.size())


func _apply_judgement(j: int, reason: String, sound_key: String) -> void:
	if phase == Phase.FINISHED:
		return
	# Per-level difficulty scaling (Lv1 forgiving -> Lv4 climax)
	var perf_table: Array[float] = [0.036, 0.030, 0.026, 0.022]
	var miss_table: Array[float] = [0.080, 0.090, 0.100, 0.110]
	var base_perf: float = perf_table[difficulty_level - 1]
	var base_miss: float = miss_table[difficulty_level - 1]
	if is_last_stand:
		base_perf *= 1.65

	match j:
		InputEvaluator.Judgement.PERFECT:
			perfect_streak += 1
			combo_count += 1
			_play_wav(_perfect_ting_wav)
			var push := base_perf + (0.014 if is_risky else 0.0)
			if perfect_streak >= 4:
				push += 0.012
			var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
			haggle = clampf(haggle + push, 0.0, max_haggle)
		InputEvaluator.Judgement.GOOD:
			perfect_streak = 0
			combo_count += 1
			var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
			haggle = clampf(haggle + 0.012, 0.0, max_haggle)
		InputEvaluator.Judgement.MISS:
			perfect_streak = 0
			combo_count = 0
			haggle = clampf(haggle - (base_miss + (0.025 if is_risky else 0.0)), 0.0, 1.0)
			if reason == "MISSED":
				_play_wav(_voice_crack_wav)

	judgement_made.emit(j, reason, sound_key, haggle, hearts, combo_count)

	if haggle <= 0.02:
		_finish(false, false)
	elif haggle >= 0.90 and (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()):
		_finish(true, true) # Sealed final DEAL in Last Stand!


func _finish(won: bool, quick_deal: bool) -> void:
	if phase == Phase.FINISHED:
		return
	phase = Phase.FINISHED
	if clock:
		clock.stop()
	_play_wav(_fanfare_wav if won else _fail_wav)
	negotiation_finished.emit(won, quick_deal)


func play_turn_gap_cue(gap_beat_idx: int) -> void:
	# Subtle rhythmic drummer stick/pickup cue during the 2-beat TURN_GAP ("tuk — TIK -> MASUK!")
	if gap_beat_idx == 0:
		_play_wav(_beat_tap_wav, 0.88, -6.5)
	else:
		_play_wav(_beat_tap_wav, 1.18, -3.5)


func _calc_vocal_pitch(sound_key: String, r_idx: int, beat_in_bar: float, is_player: bool) -> float:
	# Musical pentatonic pitch contour so NPC & Player form a cohesive Question->Answer melody:
	# Base vowel intervals (semitones): A=-2, S=0, D=+2, F=+4
	var base_semi := 0.0
	match sound_key:
		"A": base_semi = -2.0
		"S": base_semi = 0.0
		"D": base_semi = 2.0
		"F": base_semi = 4.0
	# Gentle 4-bar phrase progression (tonic -> lift -> peak -> resolve)
	var phrase_offsets: Array[float] = [0.0, 1.5, 2.5, 0.0]
	var phrase_semi: float = phrase_offsets[posmod(r_idx, 4)]
	# Question (NPC lifts +1 semi at bar tail) vs Answer (Player resolves cleanly on tonic)
	var cadence_semi := 0.0
	if beat_in_bar >= 2.5:
		cadence_semi = -0.5 if is_player else 1.0
	var total_semi := clampf(base_semi + phrase_semi + cadence_semi, -3.0, 6.0)
	return pow(2.0, total_semi / 12.0)


func _play_wav(wav: AudioStream, pitch_mult: float = 1.0, vol_db: float = 0.0) -> void:
	if wav == null:
		return
	for p in _vowel_players:
		if not p.playing:
			p.stream = wav
			p.pitch_scale = pitch_mult
			p.volume_db = vol_db
			p.play()
			return
	_vowel_players[0].stream = wav
	_vowel_players[0].pitch_scale = pitch_mult
	_vowel_players[0].volume_db = vol_db
	_vowel_players[0].play()
