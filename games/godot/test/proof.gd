extends SceneTree
var voice := KantiSay.new()
var errors: Array[int] = []
var streamed := PackedByteArray()
func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	root.add_child(voice)
	voice.failed.connect(func(code): errors.append(code))
	var blank := await voice.say("  ")
	if blank.size() or errors != [ERR_INVALID_PARAMETER]:
		quit(2)
		return
	var lines := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../test/sentences.txt").strip_edges().split("\n")
	var expected := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../test/expected.txt").strip_edges().split("\n")
	if lines.size() != 50 or expected.size() != 50:
		quit(3)
		return
	for i in range(50):
		var pcm := await voice.say(lines[i])
		var hash_value := 2166136261
		for byte in pcm:
			hash_value = ((hash_value ^ byte) * 16777619) & 0xffffffff
		var row := "%d %d %d" % [i+1, pcm.size()/2, hash_value]
		if row != expected[i]:
			printerr(row, " expected ", expected[i])
			quit(1)
			return
		if i == 0:
			await voice.stream_samples(lines[i], func(b): streamed.append_array(b))
			await process_frame
			if streamed != pcm:
				quit(4)
				return
	await voice.speak("Hello.")
	await create_timer(0.25).timeout
	if not voice.stream is AudioStreamGenerator:
		quit(5)
		return
	voice.stop()
	voice.stream = null
	voice.queue_free()
	await process_frame
	await process_frame
	print("KantiSay PASS 50/50, empty input, stream, generator")
	quit(0)
