extends SkeletonModifier3D
## Layer the inertia of cloth and hair over the movement already keyed in each clip.

var _joints := PackedInt32Array()
var _previous_heading := 0.0
var _previous_speed := 0.0
var _initialized := false
var _swing := Vector2.ZERO
var _tip := Vector2.ZERO

func _ready() -> void:
	var skeleton := get_skeleton()
	for joint in [&"Ponytail", &"PonytailTip", &"Mantle", &"MantleHem"]:
		_joints.append(skeleton.find_bone(joint))

func follow(delta: float, heading: float, speed: float) -> void:
	if _initialized and delta > 0.0:
		var turn := angle_difference(_previous_heading,heading)/delta
		var acceleration := (speed-_previous_speed)/delta
		var target := Vector2(clampf(-acceleration*.010,-.19,.22),clampf(turn*.033,-.37,.37))
		_swing = _swing.lerp(target,1.0-exp(-delta*13.0))
		_tip = _tip.lerp(_swing,1.0-exp(-delta*7.0))
	_previous_heading = heading
	_previous_speed = speed
	_initialized = true

func _process_modification_with_delta(_delta: float) -> void:
	if _joints.size() != 4 or (_swing.length_squared()+_tip.length_squared()) < .000001:
		return
	var skeleton := get_skeleton()
	tilt(skeleton,_joints[0],_swing*.75)
	tilt(skeleton,_joints[1],_tip*1.15)
	tilt(skeleton,_joints[2],_swing*.38)
	tilt(skeleton,_joints[3],_tip*.67)

func tilt(skeleton: Skeleton3D, joint: int, angles: Vector2) -> void:
	if joint < 0:
		return
	var offset := Quaternion(Vector3.BACK,angles.y)*Quaternion(Vector3.RIGHT,angles.x)
	var axes := skeleton.get_bone_global_pose(joint).basis.orthonormalized().get_rotation_quaternion()
	var local := skeleton.get_bone_pose_rotation(joint)
	skeleton.set_bone_pose_rotation(joint,(local*axes.inverse()*offset*axes).normalized())
