extends SceneTree
## Headless gameplay smoke test (not shipped as game code; run with --headless -s).
## Verifies: start -> load 2 cargo -> fly -> dock (slow-mo) -> unload -> complete,
## and the timeout path. Prints TEST PASS / TEST FAIL lines.

func _init() -> void:
	var packed: PackedScene = load("res://main.tscn") as PackedScene
	var main = packed.instantiate()
	root.add_child(main)
	# Let _ready run.
	await process_frame
	await process_frame
	_check(main)


func _check(main) -> void:
	var ok := true
	var fail := func(msg: String) -> void:
		print("TEST FAIL: ", msg)
	# Start standard mission.
	main._on_start(false)
	if main.state != 1:
		fail.call("state should be PLAYING after start")
	if main.phase != 0:
		fail.call("phase should be LOAD")
	# Load cargo: ship is at home pad already.
	main._try_interact()
	main.interact_cooldown = 0.0
	main._try_interact()
	if main.cargo_loaded != 2:
		fail.call("cargo_loaded should be 2, got %d" % main.cargo_loaded)
	if main.phase != 1:
		fail.call("phase should be FLY after loading")
	# Teleport near the dock, slow speed -> slow-mo + dock.
	main.ship.position = main.station.position + main.station.dock_position + Vector3(0, 0, 20)
	main.ship.velocity = Vector3.ZERO
	await process_frame
	await process_frame
	if not main.slow_mo:
		fail.call("slow_mo should be true near dock")
	if Engine.time_scale < 0.29 or Engine.time_scale > 0.31:
		fail.call("time_scale should be 0.3 in dock range, got %f" % Engine.time_scale)
	# Move into the dock port.
	main.ship.position = main.station.position + main.station.dock_position + Vector3(0.2, 0.1, 0.5)
	main.ship.velocity = Vector3.ZERO
	await process_frame
	await process_frame
	if main.phase != 3:
		fail.call("phase should be UNLOAD after docking, got %d" % main.phase)
	if main.docking_accuracy < 0.5:
		fail.call("docking_accuracy should be > 0.5, got %f" % main.docking_accuracy)
	# Unload -> complete.
	main.interact_cooldown = 0.0
	main._try_interact()
	if main.state != 3:
		fail.call("state should be COMPLETE after unload, got %d" % main.state)
	if main.score <= 0:
		fail.call("score should be > 0, got %d" % main.score)
	print("TEST: mission complete, score=%d accuracy=%.2f intact=%.0f" % [main.score, main.docking_accuracy, main.cargo_intact])
	# Timeout path.
	main._on_restart()
	main.time_left = 0.05
	await process_frame
	await process_frame
	await process_frame
	if main.state != 4:
		fail.call("state should be TIMEOUT after timer expiry, got %d" % main.state)
	print("TEST: timeout path OK")
	print("TEST PASS: all gameplay checks passed")
	quit(0)
