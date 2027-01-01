extends CanvasLayer
## Readout plus an on-screen gamepad for phones and tablets.

@onready var _speed: Label = $Speed
@onready var _prompt: Label = $Prompt

var _game: Node
var _held_keys: Dictionary = {}
var _touch_layer: Control


func _ready() -> void:
	_game = get_tree().get_first_node_in_group("game")
	var keyboard_help := get_node_or_null("Controls") as Label
	if keyboard_help:
		keyboard_help.hide()
	_build_touch_gamepad()


func _process(_delta: float) -> void:
	if _game == null:
		_game = get_tree().get_first_node_in_group("game")
		return

	var active: Node = _game.get_active()
	if active == null:
		return

	if _game.driving != null:
		_speed.text = "%d km/h" % roundi(active.get_speed_kmh())
		if active.boosting:
			_speed.text += "   BOOST"
			_speed.modulate = Color(1.0, 0.72, 0.3)
		else:
			_speed.modulate = Color.WHITE
		_prompt.text = "○  EXIT"
	else:
		_speed.text = "ON FOOT"
		_speed.modulate = Color.WHITE
		_prompt.text = "○  GET IN" if _game.nearest_vehicle() != null else ""


func _build_touch_gamepad() -> void:
	_touch_layer = Control.new()
	_touch_layer.name = "TouchGamepad"
	_touch_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_touch_layer)

	# Left-hand directional pad.
	_add_key_button("▲", KEY_W, Vector2(116, -250), Vector2(84, 84))
	_add_key_button("▼", KEY_S, Vector2(116, -82), Vector2(84, 84))
	_add_key_button("◀", KEY_A, Vector2(32, -166), Vector2(84, 84))
	_add_key_button("▶", KEY_D, Vector2(200, -166), Vector2(84, 84))

	# PlayStation-style face buttons on the right.
	_add_key_button("△", KEY_SHIFT, Vector2(-202, -250), Vector2(80, 80), Color(0.20, 0.62, 0.36), 32)
	_add_key_button("□", KEY_F, Vector2(-286, -166), Vector2(80, 80), Color(0.28, 0.48, 0.88), 32)
	_add_key_button("○", KEY_E, Vector2(-118, -166), Vector2(80, 80), Color(0.82, 0.25, 0.30), 32)
	_add_key_button("×", KEY_SPACE, Vector2(-202, -82), Vector2(80, 80), Color(0.30, 0.48, 0.88), 32)

	# Extra compact controls: boost, brake/jump are above; respawn is small.
	_add_key_button("R", KEY_R, Vector2(-92, -92), Vector2(54, 54), Color(0.25, 0.27, 0.31), 22)


func _add_key_button(label: String, key: Key, offset: Vector2, size: Vector2,
	colour: Color = Color(0.16, 0.18, 0.22, 0.86), font_size: int = 27) -> void:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = size
	button.size = size
	button.position = Vector2.ZERO
	button.anchor_left = 1.0 if offset.x < 0.0 else 0.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = offset.x
	button.offset_right = offset.x + size.x
	button.offset_top = offset.y
	button.offset_bottom = offset.y + size.y
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = colour
	normal.corner_radius_top_left = 32
	normal.corner_radius_top_right = 32
	normal.corner_radius_bottom_left = 32
	normal.corner_radius_bottom_right = 32
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(0.88, 0.90, 0.95, 0.8)
	button.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = colour.lightened(0.28)
	button.add_theme_stylebox_override("pressed", pressed)
	button.button_down.connect(_press_key.bind(key))
	button.button_up.connect(_release_key.bind(key))
	_touch_layer.add_child(button)


func _press_key(key: Key) -> void:
	if _held_keys.has(key):
		return
	_held_keys[key] = true
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)


func _release_key(key: Key) -> void:
	if not _held_keys.has(key):
		return
	_held_keys.erase(key)
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = false
	Input.parse_input_event(event)


func _exit_tree() -> void:
	for key in _held_keys.keys():
		_release_key(key)
