class_name NegotiationManager
extends Node

signal state_changed(phase: String, round_idx: int, total_rounds: int)
signal npc_vocalized(sound_key: String, note_index: int)
signal judgement_made(judgement: int, reason: String, sound_key: String, haggle: float, hearts: int, streak: int)
signal sustain_tick(sound_key: String, haggle: float)
signal hold_resolved(sound_key: String, status: String, bonus_points: int, haggle: float)
signal score_updated(total_score: int, delta_points: int, combo: int, multiplier: float, kind: String)
signal npc_rejected(reject_line: String, next_bpm: float)
signal last_stand_started(total_rounds: int, next_bpm: float)
signal negotiation_finished(won: bool, quick_deal: bool)

enum Phase { IDLE, COUNT_IN, NPC_TURN, TURN_GAP, PLAYER_TURN, PRE_NPC_GAP, NPC_REJECT, FINISHED }

# True 8-beat bar-locked Call & Response (4-beat NPC Call + 4-beat MC Answer = 2 exact 4/4 bars)
# Divides the 64-beat (16-bar) BGM loops cleanly so every call & response lands dead-on Downbeat 1!
const NPC_TURN_BEATS := 4.0
const TURN_GAP_BEATS := 0.0
const PLAYER_TURN_BEATS := 4.0
const PRE_NPC_GAP_BEATS := 0.0
const ROUND_STRIDE_BEATS := 8.0

const NO_DEAL_THRESHOLD := 0.18
const NO_DEAL_MAX_TIME := 3.2
const HOLD_GRACE_SEC := 0.085 # 85ms finger-slip grace buffer (rhythm game best practice)

var clock: RhythmClock
var phase: Phase = Phase.IDLE
var is_paused: bool = false
var is_last_stand: bool = false
var difficulty_level: int = 1
var _reject_timer: float = 0.0

var npc_data: Dictionary = {}
var audio_tuning: Dictionary = {}
var is_risky: bool = false
var active_bpm: float = 90.0
var rounds: Array = []
var current_round_idx: int = 0

var haggle: float = 0.50
var hearts: int = 3
var max_hearts: int = 3
var no_deal_danger_time: float = 0.0
var perfect_streak: int = 0
var combo_count: int = 0
var held_keys: Dictionary = {"A": false, "S": false, "D": false, "F": false}
var _sustain_accum: float = 0.0

# Confirmed Point System runtime metrics
var score: int = 0
var base_score: int = 0
var bonus_score: int = 0
var max_combo: int = 0
var perfect_count: int = 0
var good_count: int = 0
var miss_count: int = 0
var hold_perfect_count: int = 0
var hold_drop_count: int = 0

# Current turn note instances with absolute target_time and beat_in_bar
var npc_notes: Array = []
var player_notes: Array = []
var current_turn_start_beat: float = 0.0

var _vowel_players: Array[AudioStreamPlayer] = []
var _player_sustain_player: AudioStreamPlayer
var _npc_sustain_player: AudioStreamPlayer
var _player_sustain_fade: Tween = null
var _npc_sustain_fade: Tween = null
var _npc_sustain_end_beat: float = -1.0

var _npc_wavs: Dictionary = {}
var _npc_voice_banks: Dictionary = {} # npc_id -> { "A": AudioStream, ... }
var _npc_hold_banks: Dictionary = {}  # npc_id -> { "A": AudioStream, ... }
var _player_wavs: Dictionary = {}
var _player_hold_wavs: Dictionary = {}
var _voice_crack_wav: AudioStream
var _miss_wav: AudioStream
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


func set_audio_tuning(tuning_dict: Dictionary) -> void:
	audio_tuning = tuning_dict.duplicate(true)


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

	_player_sustain_player = AudioStreamPlayer.new()
	_player_sustain_player.bus = "SFX"
	add_child(_player_sustain_player)

	_npc_sustain_player = AudioStreamPlayer.new()
	_npc_sustain_player.bus = "SFX"
	add_child(_npc_sustain_player)

	for k in ["A", "S", "D", "F"]:
		_npc_wavs[k] = _load_audio_or_fallback(
			"res://assets/audio/vocals/npc_%s.wav" % k,
			SynthAudio.create_vowel_sound(k, true)
		)
		_player_wavs[k] = _load_audio_or_fallback(
			"res://assets/audio/vocals/player_%s.wav" % k,
			SynthAudio.create_vowel_sound(k, false)
		)
		_player_hold_wavs[k] = _load_audio_or_fallback(
			"res://assets/audio/vocals/player_%s_hold.wav" % k,
			_player_wavs[k]
		)
	for npc_id in ["elder_trader", "farmer", "blacksmith", "tribal_leader"]:
		var bank := {}
		var hbank := {}
		for k in ["A", "S", "D", "F"]:
			bank[k] = _load_audio_or_fallback(
				"res://assets/audio/vocals/%s_%s.wav" % [npc_id, k],
				_npc_wavs[k]
			)
			hbank[k] = _load_audio_or_fallback(
				"res://assets/audio/vocals/%s_%s_hold.wav" % [npc_id, k],
				bank[k]
			)
		_npc_voice_banks[npc_id] = bank
		_npc_hold_banks[npc_id] = hbank
	_voice_crack_wav = _load_audio_or_fallback("res://assets/audio/sfx/voice_crack.wav", SynthAudio.create_voice_crack())
	_miss_wav = _load_audio_or_fallback("res://assets/audio/sfx/miss.wav", _voice_crack_wav)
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
	score = 0
	base_score = 0
	bonus_score = 0
	max_combo = 0
	perfect_count = 0
	good_count = 0
	miss_count = 0
	hold_perfect_count = 0
	hold_drop_count = 0
	held_keys = {"A": false, "S": false, "D": false, "F": false}
	_sustain_accum = 0.0
	_npc_sustain_end_beat = -1.0
	_stop_sustain_audio(true, true)
	_stop_sustain_audio(false, true)
	_reject_timer = 0.0
	is_paused = false
	_schedule_phase_rounds(rounds, active_bpm)
	score_updated.emit(0, 0, 0, _get_total_multiplier(), "RESET")


func _schedule_phase_rounds(round_list: Array, target_bpm: float) -> void:
	rounds = round_list
	active_bpm = target_bpm
	current_round_idx = 0
	npc_notes.clear()
	player_notes.clear()
	current_turn_start_beat = 0.0
	_npc_sustain_end_beat = -1.0
	_stop_sustain_audio(true, true)
	_stop_sustain_audio(false, true)

	phase = Phase.COUNT_IN
	clock.start(active_bpm)

	var sec_per_beat := 60.0 / active_bpm
	for r_idx in range(rounds.size()):
		var r_data: Dictionary = rounds[r_idx]
		var npc_bar_start := 4.0 + float(r_idx) * ROUND_STRIDE_BEATS
		var player_bar_start := npc_bar_start + NPC_TURN_BEATS
		var r_npc_notes: Array = r_data.get("npc_notes", r_data.get("notes", []))
		# True Echo guarantee: MC ALWAYS echoes the exact same vocal sequence & rhythm as the NPC
		var r_player_notes: Array = r_npc_notes
		for n in r_npc_notes:
			var beat_in_bar := float(n["beat"]) - 1.0
			var npc_abs := npc_bar_start + beat_in_bar
			npc_notes.append({
				"round_idx": r_idx,
				"beat_in_bar": beat_in_bar,
				"abs_beat": npc_abs,
				"hold_beats": float(n.get("hold_beats", 0.0)),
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
				"hold_status": "",
				"hold_grace": 0.0,
				"hold_release_beat": -1.0,
				"target_time": pl_abs * sec_per_beat,
				"sound": String(pn["sound"]),
				"judged": false,
				"result": "",
				"owner": "PLAYER"
			})

	state_changed.emit("COUNT_IN", 0, rounds.size())


func _trigger_npc_rejection() -> void:
	phase = Phase.NPC_REJECT
	_stop_sustain_audio(true, true)
	_stop_sustain_audio(false, true)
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
	var line := String(npc_data.get("reject_line", ""))
	npc_rejected.emit(line, next_bpm)


func _start_last_stand() -> void:
	is_last_stand = true
	hearts = maxi(hearts, 2)
	var next_bpm := float(npc_data.get("last_stand_bpm", float(npc_data.get("bpm", 90)) + 10.0))
	if is_risky:
		next_bpm += float(npc_data.get("risky_bpm_bonus", 15))
	var ls_rounds: Array = npc_data.get("last_stand_rounds", []).duplicate(true)
	last_stand_started.emit(ls_rounds.size(), next_bpm)
	_schedule_phase_rounds(ls_rounds, next_bpm)


func stop_negotiation() -> void:
	phase = Phase.IDLE
	is_paused = false
	_stop_sustain_audio(true, true)
	_stop_sustain_audio(false, true)
	if clock:
		clock.stop()


func set_paused(paused: bool) -> void:
	if phase == Phase.IDLE or phase == Phase.FINISHED:
		is_paused = false
		return
	is_paused = paused
	if _player_sustain_player != null:
		_player_sustain_player.stream_paused = paused
	if _npc_sustain_player != null:
		_npc_sustain_player.stream_paused = paused
	if clock:
		clock.set_paused(paused)


func is_npc_camera_focus(beat: float) -> bool:
	# Smooth musical camera framing synced to the 8-beat bar-locked duet:
	# - Pulls out 1.15 beats before Player's Downbeat 1 so Beat Track & incoming Beat-1 note are crisp!
	if phase == Phase.COUNT_IN and beat >= 2.9:
		return true
	if phase == Phase.NPC_TURN:
		return beat < (current_turn_start_beat + NPC_TURN_BEATS - 1.15)
	if phase == Phase.PLAYER_TURN and current_round_idx + 1 < rounds.size():
		return beat >= (current_turn_start_beat + PLAYER_TURN_BEATS - 0.15)
	return false


func can_accept_player_input() -> bool:
	if is_paused or phase == Phase.IDLE or phase == Phase.NPC_REJECT or phase == Phase.FINISHED or clock == null:
		return false
	if phase == Phase.PLAYER_TURN:
		return true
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

	# 1. Advance phase & round transitions strictly on 4-beat bar boundaries (8-beat round stride)
	match phase:
		Phase.COUNT_IN:
			if beat >= 4.0:
				_begin_npc_turn(0)
		Phase.NPC_TURN:
			if beat >= current_turn_start_beat + NPC_TURN_BEATS:
				_begin_player_turn(current_round_idx)
		Phase.PLAYER_TURN:
			if beat >= current_turn_start_beat + PLAYER_TURN_BEATS:
				if current_round_idx + 1 < rounds.size():
					_begin_npc_turn(current_round_idx + 1)
				elif not is_last_stand and npc_data.get("last_stand_rounds", []).size() > 0:
					_trigger_npc_rejection()
				else:
					_finish(true, false)

	# 2. Stop NPC sustain voice smoothly right at its hold_beats endpoint
	if _npc_sustain_end_beat > 0.0 and beat >= _npc_sustain_end_beat:
		_npc_sustain_end_beat = -1.0
		_stop_sustain_audio(false, false)

	# 2b. Trigger NPC vocals on exact beat (uses sustained *_hold.wav when NPC sings a hold note!)
	var active_npc_id := String(npc_data.get("npc_id", ""))
	var active_bank: Dictionary = _npc_voice_banks.get(active_npc_id, _npc_wavs)
	var active_hold_bank: Dictionary = _npc_hold_banks.get(active_npc_id, active_bank)
	var voc_db := float(audio_tuning.get("vocal_gain_db", -1.2))
	for i in range(npc_notes.size()):
		var n: Dictionary = npc_notes[i]
		if not n["played"] and beat >= float(n["abs_beat"]):
			n["played"] = true
			var sk := String(n["sound"])
			var hb := float(n.get("hold_beats", 0.0))
			var npc_pitch := _calc_vocal_pitch(active_npc_id, sk, int(n["round_idx"]), float(n["beat_in_bar"]), false)
			if hb > 0.05:
				_start_sustain_audio(false, active_hold_bank.get(sk, active_bank.get(sk, null)), npc_pitch, voc_db)
				_npc_sustain_end_beat = float(n["abs_beat"]) + hb
			else:
				_stop_sustain_audio(false, true)
				_play_wav(active_bank.get(sk, _npc_wavs.get(sk, null)), npc_pitch, voc_db)
			npc_vocalized.emit(sk, i)

	# 3. Collect expired player misses across all pre-scheduled player notes
	var expired := InputEvaluator.collect_expired_misses(t, player_notes)
	for idx in expired:
		var missed_sound: String = String(player_notes[idx]["sound"])
		if float(player_notes[idx].get("hold_beats", 0.0)) > 0.05:
			player_notes[idx]["hold_status"] = "MISSED"
			player_notes[idx]["hold_done"] = true
		_apply_judgement(InputEvaluator.Judgement.MISS, "MISSED", missed_sound)
		if phase == Phase.FINISHED:
			return

	# 3b. Active Hold Note enforcement (true audio sustain + 85ms grace buffer + early-drop penalty + full-hold bonus!)
	var active_sustain_key := ""
	for n in player_notes:
		if bool(n.get("holding", false)):
			var s_key := String(n["sound"])
			var abs_b := float(n["abs_beat"])
			var hb := float(n.get("hold_beats", 0.0))
			var end_b := abs_b + hb

			if beat >= end_b - 0.05:
				# Completed full hold!
				_resolve_hold_note(n, beat, true)
				if phase == Phase.FINISHED:
					return
				continue

			if not bool(held_keys.get(s_key, false)):
				# Grace buffer (85ms) so tiny finger slips don't instantly punish
				n["hold_grace"] = float(n.get("hold_grace", 0.0)) + delta
				if float(n["hold_grace"]) >= HOLD_GRACE_SEC:
					_resolve_hold_note(n, beat, false)
					if phase == Phase.FINISHED:
						return
			else:
				n["hold_grace"] = 0.0
				active_sustain_key = s_key
				var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
				var rate := (0.048 if is_last_stand else 0.032) * (active_bpm / 90.0)
				haggle = clampf(haggle + rate * delta, 0.0, max_haggle)
				_sustain_accum += delta
				if _sustain_accum >= 0.11:
					_sustain_accum = 0.0
					var tick_pts := int(round(40.0 * _get_mode_multiplier()))
					score += tick_pts
					base_score += tick_pts
					score_updated.emit(score, tick_pts, combo_count, _get_total_multiplier(), "SUSTAIN")
					sustain_tick.emit(s_key, haggle)
				if haggle >= 0.90 and (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()):
					_resolve_hold_note(n, beat, true)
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


func _resolve_hold_note(n: Dictionary, cur_beat: float, reached_end: bool) -> void:
	var s_key := String(n["sound"])
	var abs_b := float(n["abs_beat"])
	var hb := maxf(float(n.get("hold_beats", 0.0)), 0.05)
	var end_b := abs_b + hb
	var held_ratio := 1.0 if reached_end else clampf((cur_beat - abs_b) / hb, 0.0, 1.0)
	n["holding"] = false
	n["hold_done"] = true
	n["hold_release_beat"] = cur_beat

	if reached_end or held_ratio >= 0.78 or cur_beat >= end_b - 0.16:
		# Full hold completed -> smooth fade-out + rewarding HOLD PERFECT bonus!
		_stop_sustain_audio(true, false)
		n["hold_status"] = "PERFECT"
		hold_perfect_count += 1
		var bonus_pts := int(round(150.0 * _get_total_multiplier()))
		score += bonus_pts
		base_score += bonus_pts
		var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
		haggle = clampf(haggle + 0.036, 0.0, max_haggle)
		_play_wav(_perfect_ting_wav, 1.12, -2.5)
		score_updated.emit(score, bonus_pts, combo_count, _get_total_multiplier(), "HOLD_PERFECT")
		hold_resolved.emit(s_key, "PERFECT", bonus_pts, haggle)
	elif held_ratio >= 0.50:
		# Partial hold (50-78%) -> smooth release + partial bonus, keeps combo
		_stop_sustain_audio(true, false)
		n["hold_status"] = "OK"
		var bonus_pts := int(round(75.0 * _get_mode_multiplier()))
		score += bonus_pts
		base_score += bonus_pts
		score_updated.emit(score, bonus_pts, combo_count, _get_total_multiplier(), "HOLD_OK")
		hold_resolved.emit(s_key, "OK", bonus_pts, haggle)
	else:
		# Released WAY too early (<50%, e.g. tapped once!) -> immediate cutoff + combo break + haggle penalty!
		_stop_sustain_audio(true, true)
		_play_wav(_miss_wav, 1.0, -2.0)
		n["hold_status"] = "DROPPED"
		hold_drop_count += 1
		perfect_streak = 0
		combo_count = 0
		var pen := 0.062 if is_risky else 0.045
		haggle = clampf(haggle - pen, 0.0, 1.0)
		score_updated.emit(score, 0, combo_count, _get_total_multiplier(), "HOLD_DROP")
		hold_resolved.emit(s_key, "DROPPED", 0, haggle)
		if haggle <= 0.02:
			_finish(false, false)


func handle_player_input(sound_key: String) -> void:
	held_keys[sound_key] = true
	if not can_accept_player_input():
		return
	var t := clock.get_song_time()
	var res := InputEvaluator.evaluate_press(sound_key, t, player_notes)
	var j: int = res["judgement"]
	var n_idx: int = int(res.get("note_index", -1))
	var voc_db := float(audio_tuning.get("vocal_gain_db", -1.2))
	var is_hold_hit := false
	if j != InputEvaluator.Judgement.MISS and n_idx >= 0 and n_idx < player_notes.size():
		if float(player_notes[n_idx].get("hold_beats", 0.0)) > 0.05:
			is_hold_hit = true
			player_notes[n_idx]["holding"] = true
			player_notes[n_idx]["hold_status"] = "HOLDING"
			player_notes[n_idx]["hold_grace"] = 0.0
	elif j == InputEvaluator.Judgement.MISS and n_idx >= 0 and n_idx < player_notes.size():
		if float(player_notes[n_idx].get("hold_beats", 0.0)) > 0.05:
			player_notes[n_idx]["hold_status"] = "MISSED"
			player_notes[n_idx]["hold_done"] = true

	if j == InputEvaluator.Judgement.MISS:
		_stop_sustain_audio(true, true)
		_play_wav(_miss_wav, 1.0, -1.5)
	else:
		var note_r_idx := current_round_idx
		var note_bib := 0.0
		if n_idx >= 0 and n_idx < player_notes.size():
			note_r_idx = int(player_notes[n_idx].get("round_idx", current_round_idx))
			note_bib = float(player_notes[n_idx].get("beat_in_bar", 0.0))
		var pl_pitch := _calc_vocal_pitch("player", sound_key, note_r_idx, note_bib, true)
		if is_hold_hit:
			# Launch continuous sustained vowel on the monophonic player sustain channel!
			_start_sustain_audio(true, _player_hold_wavs.get(sound_key, _player_wavs.get(sound_key, null)), pl_pitch, voc_db)
		else:
			_stop_sustain_audio(true, true)
			_play_wav(_player_wavs.get(sound_key, null), pl_pitch, voc_db)
		_play_wav(_beat_tap_wav, 1.0, -3.5)
	_apply_judgement(j, String(res["reason"]), sound_key)


func handle_player_release(sound_key: String) -> void:
	held_keys[sound_key] = false
	# Grace buffer (85ms) in _process resolves early release smoothly;
	# if player clearly released and key isn't held for >0.085s, _resolve_hold_note triggers!


func _begin_npc_turn(r_idx: int) -> void:
	current_round_idx = r_idx
	phase = Phase.NPC_TURN
	current_turn_start_beat = 4.0 + float(r_idx) * ROUND_STRIDE_BEATS
	state_changed.emit("NPC_TURN", current_round_idx, rounds.size())


func _begin_player_turn(r_idx: int) -> void:
	phase = Phase.PLAYER_TURN
	current_turn_start_beat = 4.0 + float(r_idx) * ROUND_STRIDE_BEATS + NPC_TURN_BEATS
	state_changed.emit("PLAYER_TURN", current_round_idx, rounds.size())


func _get_combo_multiplier() -> float:
	if combo_count >= 20:
		return 2.0
	elif combo_count >= 10:
		return 1.5
	elif combo_count >= 5:
		return 1.25
	return 1.0


func _get_mode_multiplier() -> float:
	return 1.5 if is_risky else 1.0


func _get_total_multiplier() -> float:
	return _get_combo_multiplier() * _get_mode_multiplier()


func _apply_judgement(j: int, reason: String, sound_key: String) -> void:
	if phase == Phase.FINISHED:
		return
	var perf_table: Array[float] = [0.036, 0.030, 0.026, 0.022]
	var miss_table: Array[float] = [0.080, 0.090, 0.100, 0.110]
	var base_perf: float = perf_table[difficulty_level - 1]
	var base_miss: float = miss_table[difficulty_level - 1]
	if is_last_stand:
		base_perf *= 1.65

	var delta_pts := 0
	var kind_str := "MISS"
	match j:
		InputEvaluator.Judgement.PERFECT:
			perfect_count += 1
			perfect_streak += 1
			combo_count += 1
			max_combo = maxi(max_combo, combo_count)
			delta_pts = int(round(300.0 * _get_total_multiplier()))
			score += delta_pts
			base_score += delta_pts
			kind_str = "PERFECT"
			_play_wav(_perfect_ting_wav, 1.0, -2.5)
			var push := base_perf + (0.014 if is_risky else 0.0)
			if perfect_streak >= 4:
				push += 0.012
			var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
			haggle = clampf(haggle + push, 0.0, max_haggle)
		InputEvaluator.Judgement.GOOD:
			good_count += 1
			perfect_streak = 0
			combo_count += 1
			max_combo = maxi(max_combo, combo_count)
			delta_pts = int(round(150.0 * _get_total_multiplier()))
			score += delta_pts
			base_score += delta_pts
			kind_str = "GOOD"
			var max_haggle := 1.0 if (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()) else 0.84
			haggle = clampf(haggle + 0.012, 0.0, max_haggle)
		InputEvaluator.Judgement.MISS:
			miss_count += 1
			perfect_streak = 0
			combo_count = 0
			kind_str = "MISS"
			haggle = clampf(haggle - (base_miss + (0.025 if is_risky else 0.0)), 0.0, 1.0)
			if reason == "MISSED":
				_play_wav(_miss_wav, 1.0, -1.5)

	score_updated.emit(score, delta_pts, combo_count, _get_total_multiplier(), kind_str)
	judgement_made.emit(j, reason, sound_key, haggle, hearts, combo_count)

	if haggle <= 0.02:
		_finish(false, false)
	elif haggle >= 0.90 and (is_last_stand or npc_data.get("last_stand_rounds", []).is_empty()):
		_finish(true, true)


func get_score_summary() -> Dictionary:
	var total_n := perfect_count + good_count + miss_count
	var acc := 0.0
	if total_n > 0:
		acc = clampf((float(perfect_count) + 0.6 * float(good_count)) / float(total_n), 0.0, 1.0)
	var fc := (total_n > 0 and miss_count == 0 and hold_drop_count == 0)
	var rank := "C"
	if (acc >= 0.95 and miss_count == 0) or acc >= 0.97:
		rank = "S"
	elif acc >= 0.85:
		rank = "A"
	elif acc >= 0.70:
		rank = "B"
	return {
		"score": score,
		"base_score": base_score,
		"bonus_score": bonus_score,
		"perfect": perfect_count,
		"good": good_count,
		"miss": miss_count,
		"hold_perfect": hold_perfect_count,
		"hold_drop": hold_drop_count,
		"max_combo": max_combo,
		"accuracy": acc,
		"rank": rank,
		"full_combo": fc,
		"is_bold": is_risky,
	}


func _finish(won: bool, quick_deal: bool) -> void:
	if phase == Phase.FINISHED:
		return
	phase = Phase.FINISHED
	_stop_sustain_audio(true, true)
	_stop_sustain_audio(false, true)
	if clock:
		clock.stop()

	# Award win completion bonuses (confirmed Point System specification)
	if won:
		var win_bonus := 0
		# 1. Deal Bar Surplus Bonus (up to +1000)
		win_bonus += int(round(clampf(haggle - 0.50, 0.0, 0.50) * 2000.0))
		# 2. Quick Deal Bonus (+1200)
		if quick_deal:
			win_bonus += 1200
		# 3. Full Combo Bonus (+1500)
		var total_n := perfect_count + good_count + miss_count
		if total_n > 0 and miss_count == 0 and hold_drop_count == 0:
			win_bonus += 1500
		# 4. Last Stand Clutch Bonus (+800)
		if is_last_stand:
			win_bonus += 800
		bonus_score = win_bonus
		score += win_bonus
		score_updated.emit(score, win_bonus, combo_count, _get_total_multiplier(), "WIN_BONUS")

	_play_wav(_fanfare_wav if won else _fail_wav)
	negotiation_finished.emit(won, quick_deal)


func play_turnaround_cue() -> void:
	# Subtle woody drummer pickup on Beat 4 of NPC's bar ("...3 - [tik] -> PLAYER DOWNBEAT 1!")
	_play_wav(_beat_tap_wav, 1.15, -8.5)


func _calc_vocal_pitch(_char_id: String, _sound_key: String, _r_idx: int, _beat_in_bar: float, _is_player: bool) -> float:
	# Pure original recorded voice timbre (1.0x pitch_scale, zero melodic pitch-shifting)
	return 1.0


func _start_sustain_audio(is_player: bool, wav: AudioStream, pitch_mult: float, vol_db: float) -> void:
	var p: AudioStreamPlayer = _player_sustain_player if is_player else _npc_sustain_player
	if p == null or wav == null:
		return
	if is_player and _player_sustain_fade != null and _player_sustain_fade.is_valid():
		_player_sustain_fade.kill()
	elif not is_player and _npc_sustain_fade != null and _npc_sustain_fade.is_valid():
		_npc_sustain_fade.kill()
	p.stop()
	p.stream = wav
	p.pitch_scale = pitch_mult
	p.volume_db = vol_db
	p.stream_paused = false
	p.play()


func _stop_sustain_audio(is_player: bool, immediate: bool) -> void:
	var p: AudioStreamPlayer = _player_sustain_player if is_player else _npc_sustain_player
	if p == null or not p.playing:
		return
	if is_player and _player_sustain_fade != null and _player_sustain_fade.is_valid():
		_player_sustain_fade.kill()
	elif not is_player and _npc_sustain_fade != null and _npc_sustain_fade.is_valid():
		_npc_sustain_fade.kill()
	if immediate:
		p.stop()
		return
	var tw := create_tween()
	tw.tween_property(p, "volume_db", -42.0, 0.055)
	tw.tween_callback(func():
		if p != null:
			p.stop()
	)
	if is_player:
		_player_sustain_fade = tw
	else:
		_npc_sustain_fade = tw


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
