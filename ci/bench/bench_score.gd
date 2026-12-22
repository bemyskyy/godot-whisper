extends SceneTree
## CI bench of SpeechToText.score(): the text that was said must fit the sound better than another text.
##   godot --headless --path ci/bench -s bench_score.gd

const SAID: String = " And so my fellow Americans, ask not what your country can do for you, ask what you can do for your country."
const OTHER: String = " The weather is going to be rainy tomorrow morning, so please do not forget to take your umbrella with you."


func _initialize() -> void:
	if not ClassDB.class_exists(&"SpeechToText") or not ClassDB.class_has_method(&"SpeechToText", &"score"):
		printerr("[SCORE] FAIL: no SpeechToText.score()")
		quit(1)
		return
	ProjectSettings.set_setting("audio/input/transcribe/use_gpu", false)
	var stt: Object = ClassDB.instantiate(&"SpeechToText")
	stt.set(&"language", 1)
	stt.set(&"language_model", load("res://model.bin"))
	var pcm: PackedFloat32Array = _pcm("res://jfk.wav")
	var ok: bool = true
	for i: int in 3:
		var t: int = Time.get_ticks_msec()
		var out: Dictionary = stt.call(&"score", pcm, PackedStringArray([SAID, OTHER]), 600, 32)
		var ms: int = Time.get_ticks_msec() - t
		var scores: Array = out.get("scores", [])
		if scores.size() != 2:
			printerr("[SCORE] FAIL: %d scores, answer %s" % [scores.size(), out])
			ok = false
			break
		var said: float = float(scores[0]["logprob"])
		var other: float = float(scores[1]["logprob"])
		print("[SCORE] run %d: %d ms, said %.2f, other %.2f, heard «%s»" % [i + 1, ms, said, other, out.get("text", "")])
		ok = ok and said > other
	(stt as Node).free()
	print("[SCORE] %s" % ("ok" if ok else "FAIL"))
	quit(0 if ok else 1)


func _pcm(path: String) -> PackedFloat32Array:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var out := PackedFloat32Array()
	var i: int = 44
	while i + 1 < bytes.size():
		out.append(float(bytes.decode_s16(i)) / 32768.0)
		i += 2
	return out
