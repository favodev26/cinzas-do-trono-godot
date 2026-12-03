extends Camera3D

const ZOOM := preload("res://scripts/camera_zoom.gd")
const DISTANCE := 4.15
const SENSITIVITY := 0.0028

var target: CharacterBody3D
var yaw := 0.0
var pitch := deg_to_rad(12.0)
var arm_length := DISTANCE
var sweep := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
	projection = PROJECTION_PERSPECTIVE
	fov = 66.0
	near = 0.06
	current = true
	yaw = target.rotation.y
	var probe := SphereShape3D.new()
	probe.radius = 0.19
	sweep.shape = probe
	sweep.collision_mask = 1
	sweep.exclude = [target.get_rid()]
	update_view(1.0)
	_sync_cursor()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_PAUSED, NOTIFICATION_UNPAUSED, NOTIFICATION_WM_WINDOW_FOCUS_IN] and is_node_ready():
		_sync_cursor()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _sync_cursor() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused or not get_window().has_focus() else Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if get_tree().paused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		yaw = wrapf(yaw - event.screen_relative.x * SENSITIVITY, -PI, PI)
		pitch = clampf(pitch + event.screen_relative.y * SENSITIVITY, deg_to_rad(-28.), deg_to_rad(62.))
	elif ZOOM.handle(event):
		get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	update_view(delta)

func update_view(delta: float) -> void:
	var pivot := target.global_position + Vector3.UP * 1.34
	var orbit := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	var desired := orbit * Vector3(0.39, 0, DISTANCE * ZOOM.factor)
	sweep.transform = Transform3D(Basis.IDENTITY,pivot)
	sweep.motion = desired
	var safe := get_world_3d().direct_space_state.cast_motion(sweep)
	var limit := maxf(0.08,desired.length() * safe[0] - 0.035)
	arm_length = minf(limit,lerpf(arm_length,limit,1.0-exp(-8.0*delta)))
	global_position = pivot + desired.normalized() * arm_length
	global_basis = orbit
