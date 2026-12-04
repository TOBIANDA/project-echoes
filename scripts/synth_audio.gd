class_name SynthAudio
extends RefCounted

const SAMPLE_RATE := 44100


static func _samples_to_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var clamped := clampf(samples[i], -1.0, 1.0)
		var pcm := int(round(clamped * 32767.0))
		bytes.encode_s16(i * 2, pcm)
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


static func _bandpass(src: PackedFloat32Array, freq: float, q: float) -> PackedFloat32Array:
	var w0 := TAU * freq / float(SAMPLE_RATE)
	var alpha := sin(w0) / (2.0 * q)
	var a0 := 1.0 + alpha
	var b0 := alpha / a0
	var b2 := -alpha / a0
	var a1 := (-2.0 * cos(w0)) / a0
	var a2 := (1.0 - alpha) / a0

	var out := PackedFloat32Array()
	out.resize(src.size())
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in range(src.size()):
		var xi := src[i]
		var yi := b0 * xi + b2 * x2 - a1 * y1 - a2 * y2
		out[i] = yi
		x2 = x1
		x1 = xi
		y2 = y1
		y1 = yi
	return out


static func create_metronome_loop(bpm: float) -> AudioStreamWAV:
	# Clean 4/4 wooden pulse so player can lock into the communication rhythm
	var sec_per_beat := 60.0 / bpm
	var bar_duration := sec_per_beat * 4.0
	var total_samples := int(round(bar_duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(total_samples)
	samples.fill(0.0)

	for beat_idx in range(4):
		var start_sample := int(round(beat_idx * sec_per_beat * SAMPLE_RATE))
		var is_downbeat := (beat_idx == 0)
		var hit_len := int(round((0.14 if is_downbeat else 0.07) * SAMPLE_RATE))
		for i in range(hit_len):
			var idx := start_sample + i
			if idx >= total_samples:
				break
			var t := float(i) / float(SAMPLE_RATE)
			var sample_val := 0.0
			if is_downbeat:
				var freq := 120.0 * exp(-t * 16.0) + 66.0
				sample_val = sin(TAU * freq * t) * 0.45 * exp(-t * 22.0)
			else:
				var base_f := 640.0 if beat_idx == 2 else 540.0
				sample_val = sin(TAU * base_f * t) * 0.24 * exp(-t * 50.0)
			samples[idx] = clampf(samples[idx] + sample_val, -0.95, 0.95)

	return _samples_to_wav(samples, true)


static func create_vowel_sound(sound_key: String, is_npc: bool = false) -> AudioStreamWAV:
	# Expressive 2-formant vocal syllable ("AA", "UU", "II", "OO") for Call-and-Response communication
	var duration := 0.26
	var total_samples := int(round(duration * SAMPLE_RATE))
	var src := PackedFloat32Array()
	src.resize(total_samples)

	var base_freq := 261.63
	var f1 := 730.0
	var f2 := 1090.0
	match sound_key:
		"A": # "AA" (C4)
			base_freq = 261.63
			f1 = 730.0
			f2 = 1090.0
		"S": # "UU" (E4)
			base_freq = 329.63
			f1 = 320.0
			f2 = 870.0
		"D": # "II" (G4)
			base_freq = 392.00
			f1 = 290.0
			f2 = 2250.0
		"F": # "OO" (A4)
			base_freq = 440.00
			f1 = 550.0
			f2 = 860.0

	var pitch_scale := 0.78 if is_npc else 1.0
	var fmt_scale := 0.88 if is_npc else 1.0
	var phase := 0.0

	for i in range(total_samples):
		var t := float(i) / float(SAMPLE_RATE)
		var scoop := 1.0 - 0.04 * exp(-t * 36.0)
		var vib := 1.0 + 0.007 * sin(TAU * 6.0 * t)
		var f := (base_freq * pitch_scale) * scoop * vib
		phase += TAU * f / float(SAMPLE_RATE)
		# Harmonic-rich glottal wave
		var g := 0.0
		for k in range(1, 9):
			g += sin(phase * float(k)) / pow(float(k), 1.1)
		src[i] = g

	var band1 := _bandpass(src, f1 * fmt_scale, 5.5)
	var band2 := _bandpass(src, f2 * fmt_scale, 7.0)

	var samples := PackedFloat32Array()
	samples.resize(total_samples)
	var peak := 0.001
	for i in range(total_samples):
		var t := float(i) / float(SAMPLE_RATE)
		var attack := minf(t / 0.016, 1.0)
		var release := clampf((duration - t) / 0.065, 0.0, 1.0)
		var env := attack * release * exp(-t * 1.8)
		var val := (band1[i] * 1.3 + band2[i] * 0.95) * env
		samples[i] = val
		peak = maxf(peak, absf(val))

	for i in range(total_samples):
		samples[i] = clampf((samples[i] / peak) * 0.82, -0.95, 0.95)

	return _samples_to_wav(samples, false)


static func create_voice_crack() -> AudioStreamWAV:
	# Comedic off-pitch vocal crack when the player misspeaks a vowel
	var duration := 0.26
	var total_samples := int(round(duration * SAMPLE_RATE))
	var samples := PackedFloat32Array()
	samples.resize(total_samples)

	var phase := 0.0
	for i in range(total_samples):
		var t := float(i) / float(SAMPLE_RATE)
		var freq := 300.0
		if t < 0.065:
			freq = lerpf(300.0, 640.0, t / 0.065)
		elif t < 0.14:
			freq = lerpf(640.0, 170.0, (t - 0.065) / 0.075)
		else:
			freq = 170.0 + sin(TAU * 30.0 * t) * 24.0
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := minf(t / 0.01, 1.0) * clampf((duration - t) / 0.07, 0.0, 1.0)
		var raw := sin(phase) + 0.45 * sin(phase * 2.0) + 0.3 * sin(phase * 3.0)
		samples[i] = clampf(tanh(raw * 1.8) * 0.45 * env, -0.95, 0.95)

	return _samples_to_wav(samples, false)
