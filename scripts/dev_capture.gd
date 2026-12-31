extends Node
## Dev helper. F12 saves a screenshot into res://screenshots/.
##
## Command-line self-tests, so changes can be verified without a human watching:
##   -- --shot     boot, screenshot one frame, quit
##   -- --walk     run the player on foot for 5s, log speed/position, quit
##   -- --drive    get in the car, hold throttle 5s, log, quit
##   -- --boost    same as --drive but holding SHIFT

const TEST_FRAMES := 300

var _auto_frames := -1
var _shot_count := 0

var _test := ""
var _frames_left := -1
var _test_total_frames := TEST_FRAMES


func _ready() -> void:
	var args := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	if "--shot" in args:
		# Give the city a moment to build and the car to settle on its suspension.
		_auto_frames = 120
	for mode in ["walk", "drive", "boost", "fly", "entrance"]:
		if "--" + mode in args:
			_test = mode
			_frames_left = 180 if mode == "entrance" else TEST_FRAMES
			_test_total_frames = _frames_left


func _process(_delta: float) -> void:
	if _auto_frames > 0:
		_auto_frames -= 1
		if _auto_frames == 0:
			await capture("boot")
			get_tree().quit()


func _physics_process(_delta: float) -> void:
	if _frames_left <= 0:
		return

	var game := get_tree().get_first_node_in_group("game")
	if game == null:
		return

	# The vehicle tests need to actually get in first, through the real code path.
	if _test != "walk" and game.driving == null:
		if _test == "entrance":
			# Place the player car in the right-hand approach lane and drive past the monument.
			var test_car := game.get_node_or_null("Car") as VehicleBody3D
			if test_car == null:
				push_error("entrance test: player car not found")
				get_tree().quit()
				return
			test_car.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(12.0, 1.0, 125.0))
			game.player.global_position = test_car.global_position + Vector3(2.0, 0.0, 0.0)
		if _test == "fly":
			# The heli lives on the north-edge pad; teleport the player next to it.
			var heli: Node3D = null
			for v in get_tree().get_nodes_in_group("vehicle"):
				if not v is VehicleBody3D:
					heli = v
					break
			if heli == null:
				push_error("fly test: no helicopter found")
				get_tree().quit()
				return
			game.player.global_position = heli.global_position + Vector3(3.0, 0.5, 0.0)
		game.enter_nearest_vehicle()
		return

	_send_key(KEY_W, true)
	if _test == "boost" or _test == "walk":
		_send_key(KEY_SHIFT, true)
	if _test == "fly":
		_send_key(KEY_SPACE, true)

	_frames_left -= 1

	var subject: Node = game.get_active()
	if subject and _frames_left % 60 == 0:
		var upright := 1.0
		if subject is Node3D:
			upright = subject.global_transform.basis.y.y
		print("%s test: frame %d  speed %.1f km/h  upright %.2f  pos %v"
			% [_test, _test_total_frames - _frames_left, subject.get_speed_kmh(),
				upright, subject.global_position])

	if _frames_left == 0:
		# Fail the smoke test if the car does not travel straight and upright.
		if _test == "drive" or _test == "entrance":
			var test_vehicle := subject as VehicleBody3D
			if test_vehicle == null:
				push_error("vehicle smoke test: active subject is not a VehicleBody3D")
			else:
				var final_pos := test_vehicle.global_position
				var upright_final := test_vehicle.global_transform.basis.y.y
				if _test == "drive" and (
						final_pos.z > -40.0 or absf(final_pos.x - 23.0) > 1.0
						or final_pos.y < 0.3 or upright_final < 0.8):
					push_error("drive smoke test failed: car did not travel straight and upright")
				if _test == "entrance" and (
						final_pos.z < 145.0 or final_pos.z > 160.0
						or absf(final_pos.x - 12.0) > 1.0
						or final_pos.y < 0.3 or upright_final < 0.8):
					push_error("entrance smoke test failed: car did not clear the welcome sign lane")
		_send_key(KEY_W, false)
		_send_key(KEY_SHIFT, false)
		_send_key(KEY_SPACE, false)
		# Freeze so the screenshot shows the state that was just measured, rather
		# than wherever it coasted to while the capture was awaiting a frame.
		if subject is RigidBody3D:
			subject.freeze = true
		# Watchdog: if the capture await never resolves, still quit rather than
		# leaving a zombie window behind.
		get_tree().create_timer(5.0).timeout.connect(func() -> void: get_tree().quit())
		await capture(_test)
		get_tree().quit()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F12:
			_shot_count += 1
			capture("shot_%02d" % _shot_count)


func capture(tag: String) -> void:
	# Headless CI has no viewport texture; keep the movement tests useful without screenshots.
	if DisplayServer.get_name() == "headless":
		print("screenshot skipped in headless mode: ", tag)
		return
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)

	# Don't await frame_post_draw: when macOS occludes the window it stops the
	# draw loop entirely and that signal never fires again. Force a frame instead.
	RenderingServer.force_draw()
	await get_tree().create_timer(0.3).timeout

	var image := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [dir, tag]
	var err := image.save_png(path)
	if err == OK:
		print("screenshot saved: ", path)
	else:
		push_warning("screenshot failed (%d): %s" % [err, path])


func _send_key(keycode: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.pressed = pressed
	Input.parse_input_event(ev)
