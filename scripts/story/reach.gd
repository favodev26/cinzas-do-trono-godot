extends SkeletonModifier3D
## Keep one hand on a moving prop, preserving the rest of the animation.
var target: Node3D
var side := "r"
var guard_arm := false
var upper := -1
var lower := -1
var hand := -1

func _process_modification() -> void:
	if not is_instance_valid(target): return
	var sk := get_skeleton()
	if upper < 0:
		upper = sk.find_bone("UpperArm."+side.to_upper() if guard_arm else "upperarm_"+side)
		lower = sk.find_bone("Forearm."+side.to_upper() if guard_arm else "lowerarm_"+side)
		hand = sk.find_bone(("Sword" if side=="r" else "WristBow") if guard_arm else "hand_"+side)
	if mini(upper,mini(lower,hand)) < 0: return
	var shoulder := sk.get_bone_global_pose(upper).origin
	var elbow := sk.get_bone_global_pose(lower).origin
	var wrist := sk.get_bone_global_pose(hand).origin
	var end := sk.to_local(target.global_position)
	var direction := shoulder.direction_to(end)
	var a := shoulder.distance_to(elbow)
	var b := elbow.distance_to(wrist)
	if direction.is_zero_approx() or minf(a,b) < .0001: return
	var span := clampf(shoulder.distance_to(end),absf(a-b)+.0001,a+b-.0001)
	var along := (a*a-b*b+span*span)/(2.*span)
	var bend := (elbow-shoulder).slide(direction)
	if bend.length_squared()<.00001: bend = Vector3.DOWN.slide(direction)
	var elbow_target := shoulder+direction*along+bend.normalized()*sqrt(maxf(0.,a*a-along*along))
	_turn(sk,upper,lower,elbow_target)
	_turn(sk,lower,hand,shoulder+direction*span)

func _turn(sk:Skeleton3D,bone:int,child:int,goal:Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	var from := pose.origin.direction_to(sk.get_bone_global_pose(child).origin)
	var to := pose.origin.direction_to(goal)
	if from.is_zero_approx() or to.is_zero_approx(): return
	pose.basis = Basis(Quaternion(from,to))*pose.basis
	sk.set_bone_global_pose(bone,pose)
