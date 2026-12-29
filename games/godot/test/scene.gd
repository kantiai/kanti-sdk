extends SceneTree

var peak := 0.0
var last := -1.0
var frames := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var guide = load("res://example/Npc.tscn").instantiate()
	root.add_child(guide)
	guide.voice.loudness.connect(meter)
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 15000:
		await process_frame
		frames += 1
		if peak > 0 and last == 0 and not guide.voice.playing:
			break
	var ok: bool = peak > 0 and last == 0 and frames > 1 and not guide.voice.playing
	print("NPC frames=", frames, " peak=", peak, " final=", last)
	guide.voice.stop()
	guide.voice.stream = null
	guide.queue_free()
	await process_frame
	await process_frame
	quit(0 if ok else 1)

func meter(value: float) -> void:
	peak = maxf(value, peak)
	last = value
