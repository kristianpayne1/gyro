extends Node3D

@export var max_tilt_degrees: float = 10.0

var input_handle: int = 0
var last_q := Quaternion.IDENTITY
var reference_grav := Vector3.DOWN
var latest_gravity := Vector3.DOWN
var correction := Quaternion(Vector3(1, 0, 0), deg_to_rad(-90))
var has_gravity := false              # have we received a valid reading yet?

@onready var ball: RigidBody3D = $"../Ball"
@onready var start_ui: ColorRect = $"../UI/Start"
@onready var warning_label: Label = $"../UI/Start/Center/WarningLabel"

func _ready() -> void:
	Steam.input_device_connected.connect(_on_device_connected)
	ball.freeze = true
	start_ui.visible = true

func _on_device_connected(handle: int) -> void:
	input_handle = handle

func _unhandled_input(event: InputEvent) -> void:
	if start_ui.visible and event.is_action_pressed("start"):
		if has_gravity:                # don't start until we have a real reading
			start_game()

func start_game() -> void:
	reference_grav = latest_gravity
	last_q = Quaternion.IDENTITY
	transform.basis = Basis.IDENTITY   # snap to neutral, no lerp
	ball.freeze = false
	start_ui.visible = false

func _has_controller() -> bool:
	if not Root.steam_ready:
		warning_label.text = "Connect to Steam..."
		return false
	if input_handle == 0:
		var controllers: Array = Steam.getConnectedControllers()
		if controllers.size() > 0:
			input_handle = controllers[0]
		else:
			warning_label.text = "Connect a controller..."
		return input_handle != 0
	warning_label.text = ""
	return true

func _physics_process(_delta: float) -> void:
	if not _has_controller():
		return

	Steam.runFrame()
	var motion: Dictionary = Steam.getMotionData(input_handle)
	var g_steam := Vector3(
		-motion["pos_accel_x"],
		-motion["pos_accel_y"],
		motion["pos_accel_z"]
	)
	if g_steam.length() < 1.0:
		return                          # junk frame

	latest_gravity = (correction * g_steam).normalized()
	has_gravity = true

	# while waiting, keep reading gravity but don't tilt and don't roll
	if start_ui.visible:
		return

	var tilt := Quaternion(reference_grav, latest_gravity)

	var max_tilt := deg_to_rad(max_tilt_degrees)
	if tilt.get_angle() > max_tilt:
		tilt = Quaternion(tilt.get_axis(), max_tilt)

	last_q = last_q.slerp(tilt, 0.2)
	transform.basis = Basis(last_q)
