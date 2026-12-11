extends SkeletonModifier3D
## Offsets for the braced pull and the involuntary turn toward the implant.
var effort := 0.
var listen := 0.
var gaze := 0.
var joints := {}

func _ready() -> void:
	for joint:String in ["Hips","Spine","Head","Thigh.L","Thigh.R","Shin.L","Shin.R","Ponytail","Mantle"]:
		joints[joint]=get_skeleton().find_bone(joint)

func _process_modification_with_delta(_delta:float) -> void:
	var sk:=get_skeleton()
	turn(sk,"Hips",Vector3(.07*effort,-.15*effort,0))
	turn(sk,"Spine",Vector3(.27*effort+.09*listen,-.11*effort,.11*effort))
	turn(sk,"Head",Vector3(-.21*effort+.10*listen,gaze+.21*listen,-.16*listen))
	turn(sk,"Thigh.L",Vector3(-.24*effort,0,-.05*effort))
	turn(sk,"Thigh.R",Vector3(.12*effort,0,.045*effort))
	turn(sk,"Shin.L",Vector3(.29*effort,0,0))
	turn(sk,"Shin.R",Vector3(.12*effort,0,0))
	turn(sk,"Ponytail",Vector3(-.15*effort,0,.10*listen))
	turn(sk,"Mantle",Vector3(-.09*effort,0,0))

func turn(sk:Skeleton3D,joint:String,angles:Vector3) -> void:
	var id:int=joints[joint]
	if id<0 or angles.length_squared()<.000002: return
	var axes:=sk.get_bone_global_pose(id).basis.orthonormalized().get_rotation_quaternion()
	var offset:=Quaternion.from_euler(angles)
	sk.set_bone_pose_rotation(id,(sk.get_bone_pose_rotation(id)*axes.inverse()*offset*axes).normalized())
