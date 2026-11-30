extends SceneTree

func _initialize() -> void:
	sample.call_deferred()

func sample() -> void:
	change_scene_to_file("res://scenes/Main.tscn")
	await scene_changed
	for i in 45:
		await process_frame
	var times: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	for i in 120:
		await process_frame
		var now := Time.get_ticks_usec()
		times.append((now-last)/1000.0)
		last = now
	times.sort()
	print("SAMPLE %s; fps %.2f; frame_p95_ms %.2f; nodes %d; static_MiB %.1f; viewport %s" % [
		DisplayServer.get_name(), 120000000.0/(last-start), times[113], get_node_count(),
		Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0,root.size])
	quit()

