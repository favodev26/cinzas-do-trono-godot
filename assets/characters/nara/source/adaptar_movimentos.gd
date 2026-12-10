extends SceneTree
var src:Skeleton3D
var dst:Skeleton3D
var motion:AnimationPlayer
var hero:AnimationPlayer
var align:Quaternion
func _initialize():run.call_deferred()
func bone_transform(s:Skeleton3D,n:String,rest:=false)->Transform3D:
	var i:=s.find_bone(n)
	return s.global_transform*(s.get_bone_global_rest(i) if rest else s.get_bone_global_pose(i))
func rotation(t:Transform3D)->Quaternion:return t.basis.orthonormalized().get_rotation_quaternion()
func run():
	var doc:=GLTFDocument.new()
	var data:=GLTFState.new()
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or args.size()>2 or (args.size()==2 and args[1] not in ["--marcha","--salto"]):
		push_error("Informe UAL1_Standard.glb e, opcionalmente, --marcha ou --salto.")
		quit(1)
		return
	if doc.append_from_file(args[0],data)!=OK:quit(1);return
	var source:=doc.generate_scene(data)
	var target=load("res://assets/characters/nara/nara.glb").instantiate()
	root.add_child(source)
	root.add_child(target)
	src=source.find_children("*","Skeleton3D",true,false)[0]
	dst=target.find_children("*","Skeleton3D",true,false)[0]
	motion=source.find_children("*","AnimationPlayer",true,false)[0]
	hero=target.find_children("*","AnimationPlayer",true,false)[0]
	var sx:=bone_transform(src,"thigh_r",true).origin-bone_transform(src,"thigh_l",true).origin
	var dx:=bone_transform(dst,"Thigh.R",true).origin-bone_transform(dst,"Thigh.L",true).origin
	align=Quaternion(Vector3.UP,atan2(dx.x,dx.z)-atan2(sx.x,sx.z))
	if not args.has("--marcha"):
		var jumps:=AnimationLibrary.new()
		for phase in [["Jump_Start","Impulso",.16],["Jump_Loop","Voo",.4],["Jump_Land","Pouso",.17]]:
			if not motion.has_animation(phase[0]):
				push_error("Fase de pulo ausente: "+str(phase[0]))
				quit(2)
				return
			var jump:=bake(phase[0],"Idle")
			retime(jump,phase[2])
			jump.loop_mode=Animation.LOOP_LINEAR if phase[1]=="Voo" else Animation.LOOP_NONE
			jumps.add_animation(phase[1],jump)
		var jump_error:=ResourceSaver.save(jumps,"res://assets/characters/nara/salto.res")
		if jump_error!=OK or args.has("--salto"):
			quit(jump_error)
			return
	var walk_name: StringName = &"Walk_Loop" if motion.has_animation(&"Walk_Loop") else &"Walk"
	if not motion.has_animation(walk_name):
		push_error("A caminhada não foi encontrada na biblioteca de origem.")
		quit(2)
		return
	var walk := bake(walk_name,"Idle")
	# Retain the donor's footfall cadence and stretch the quieter Idle accessory tracks to match.
	var duration := motion.get_animation(walk_name).length
	retime(walk,duration)
	walk.resource_name = "Caminhar"
	var gait_library := AnimationLibrary.new()
	gait_library.add_animation(&"Caminhar",walk)
	var saved := ResourceSaver.save(gait_library,"res://assets/characters/nara/marcha.res")
	if saved!=OK or args.has("--marcha"):
		quit(saved)
		return
	var library:=AnimationLibrary.new()
	for pair in [["Jog_Fwd","Run"],["Roll","Dodge"],["Sword_Idle","Guard"],["Sword_Attack","Attack"]]:
		var clip: StringName
		for n in motion.get_animation_list():
			if str(n).begins_with(pair[0]):clip=n;break
		if clip.is_empty():push_error(str(pair));quit(2);return
		var template: String="Idle" if pair[1]=="Guard" else pair[1]
		library.add_animation(pair[1],bake(clip,template))
	print("Motions ",library.get_animation_list())
	quit(ResourceSaver.save(library,"res://assets/characters/nara/movimentos.res"))
func retime(clip:Animation,duration:float)->void:
	var stretch:=duration/clip.length
	for track in clip.get_track_count():
		var count:=clip.track_get_key_count(track)
		for step in count:
			var key:=count-1-step if stretch>1. else step
			clip.track_set_key_time(track,key,clip.track_get_key_time(track,key)*stretch)
	clip.length=duration

func bake(clip:StringName,template:String)->Animation:
	var result:=hero.get_animation(template).duplicate(true) as Animation
	var tracks:={}
	var hips_pos:=-1
	var blade_track:=-1
	var wielding:=template=="Attack" or clip.begins_with("Sword_Idle")
	var weapon:=dst.find_bone("Sword")
	var mesh:=dst.find_child("Espada_Nara",true,false) as Node3D
	# The exported mesh and the wrist have different rest axes.
	hero.stop()
	dst.reset_bone_poses()
	var edge_local:=rotation(bone_transform(dst,"Sword",true)).inverse()*mesh.global_basis.y.normalized()
	for i in result.get_track_count():
		var bone:=str(result.track_get_path(i).get_concatenated_subnames())
		if result.track_get_type(i)==Animation.TYPE_ROTATION_3D and bone not in ["Sword","Root","Mantle","MantleHem","Ponytail","PonytailTip","WristBow"]:
			tracks[bone]=i
		elif wielding and bone=="Sword" and result.track_get_type(i)==Animation.TYPE_ROTATION_3D:
			blade_track=i
		elif result.track_get_type(i)==Animation.TYPE_POSITION_3D and bone=="Hips":
			hips_pos=i
		else:continue
		while result.track_get_key_count(i)>0:result.track_remove_key(i,0)
	if wielding and blade_track<0:
		blade_track=result.add_track(Animation.TYPE_ROTATION_3D)
		var path:=result.track_get_path(tracks["Forearm.R"])
		result.track_set_path(blade_track,NodePath(str(path.get_concatenated_names())+":Sword"))
	motion.play(clip)
	hero.play(template)
	var length:=motion.get_animation(clip).length
	var steps:=maxi(28,ceili(result.length*48))
	var joints: Array=[["Hips","pelvis"],["Spine","spine_03"],["Head","Head"]]
	for side:String in ["L","R"]:
		var s:="_"+side.to_lower()
		for chain:Array in [["Thigh","thigh","calf"],["Shin","calf","foot"],["Foot","foot","ball"],["UpperArm","upperarm","lowerarm"],["Forearm","lowerarm","hand"]]:
			joints.append([chain[0]+"."+side,chain[1]+s,chain[2]+s])
	for k in steps+1:
		var t:=float(k)/steps
		var phase:=t
		if template=="Attack":
			# Spend time loading the back foot, then pass the target at 7/30 s.
			if t<.39:
				phase=t*.295/.39
			else:
				phase=.295+(t-.39)*.705/.61
		motion.seek(length*phase,true)
		hero.seek(result.length*t,true)
		for pair:Array in joints:
			var name:String=pair[0]
			var i:=dst.find_bone(name)
			var src_pose:=bone_transform(src,pair[1])
			var src_rest:=bone_transform(src,pair[1],true)
			var rest:=bone_transform(dst,name,true)
			var posed:=align*rotation(src_pose)*rotation(src_rest).inverse()*align.inverse()*rotation(rest)
			if pair.size()==3:
				var aim:=align*(bone_transform(src,pair[2]).origin-src_pose.origin).normalized()
				# Preserve the animated twist and align Nara's shorter segment to the observed joint.
				var axis:=posed*Vector3.UP
				posed=Quaternion(axis.normalized(),aim)*posed
			var parent:=dst.global_transform*dst.get_bone_global_pose(dst.get_bone_parent(i))
			if name=="Hips":
				var delta:=align*(src_pose.origin-src_rest.origin)
				if clip.begins_with("Jump_"):delta.y=clampf(delta.y,-.21,.045)
				var local:=parent.affine_inverse()*(rest.origin+Vector3.UP*delta.y*.94)
				dst.set_bone_pose_position(i,local)
				result.position_track_insert_key(hips_pos,result.length*t,local)
			var q:Quaternion=(rotation(parent).inverse()*posed).normalized()
			dst.set_bone_pose_rotation(i,q)
			result.rotation_track_insert_key(tracks[name],result.length*t,q)
		if wielding:
			# The long axis of a closed grip runs from the little finger to the index.
			var grip:=align*(bone_transform(src,"index_01_r").origin-bone_transform(src,"pinky_01_r").origin).normalized()
			var parent_pose:=bone_transform(dst,"Forearm.R")
			var rest_q:=rotation(dst.get_bone_rest(weapon))
			var local_grip:=rotation(parent_pose).inverse()*grip
			var wrist:Quaternion=Quaternion((rest_q*edge_local).normalized(),local_grip.normalized())*rest_q
			result.rotation_track_insert_key(blade_track,result.length*t,wrist.normalized())
	result.loop_mode=Animation.LOOP_NONE if template in ["Dodge","Attack"] else Animation.LOOP_LINEAR
	return result
