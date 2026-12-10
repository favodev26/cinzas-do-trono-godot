extends CharacterBody3D

const MODELS := [
	[preload("res://assets/fauna/lebre_dourada.glb"),preload("res://assets/fauna/lebre_parda.glb")],
	[preload("res://assets/fauna/raposa_ruiva.glb"),preload("res://assets/fauna/raposa_cinzenta.glb")],
	[preload("res://assets/fauna/borboleta_ambar.glb"),preload("res://assets/fauna/borboleta_azul.glb")]]
enum { HARE, FOX, BUTTERFLY }

var land
var species:int
var home:Vector2
var target:Vector2
var phase:=0.
var wait_time:=0.
var flee_time:=0.
var model:Node3D
var motion:AnimationPlayer
var rng:=RandomNumberGenerator.new()

func setup(terrain,kind:int,variant:int,center:Vector2,individual_seed:int)->void:
	land=terrain
	species=kind
	home=center
	target=center
	rng.seed=individual_seed
	phase=rng.randf_range(0.,TAU)
	wait_time=rng.randf_range(.5,2.6)
	position=land.point(center)+Vector3.UP*.17
	rotation.y=phase
	collision_layer=0
	collision_mask=1 if species!=BUTTERFLY else 0
	floor_snap_length=.28
	if species!=BUTTERFLY:
		var hit:=CollisionShape3D.new()
		var shape:=CapsuleShape3D.new()
		shape.radius=.15 if species==HARE else .20
		shape.height=shape.radius*2.+.1
		hit.shape=shape
		hit.position.y=shape.height*.5
		add_child(hit)
	model=MODELS[kind][variant].instantiate()
	add_child(model)
	motion=model.find_children("*","AnimationPlayer",true,false)[0]
	for clip in motion.get_animation_list():
		motion.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	motion.play("Passeio" if species==BUTTERFLY else "Repouso")
	motion.seek(rng.randf()*motion.current_animation_length,true)
	add_to_group("fauna")

func _physics_process(delta:float)->void:
	var player:=get_tree().get_first_node_in_group("player") as Node3D
	if not player:return
	var distance:=global_position.distance_squared_to(player.global_position)
	var awake:bool=distance<65.*65. and (species!=BUTTERFLY or land.daylight.darkness<.58)
	if awake!=visible:
		visible=awake
		model.process_mode=Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	if not awake:return
	if species==BUTTERFLY:
		phase+=delta*1.28
		var orbit:=home+Vector2(1.05*sin(phase),.58*sin(2.*phase+.3))
		position=land.point(orbit)+Vector3.UP*(.74+.18*cos(phase*2.7))
		rotation.y=atan2(-1.05*cos(phase),-1.16*cos(2.*phase+.3))
		return
	var here:=Vector2(position.x,position.z)
	var nearby:=Vector2(player.position.x,player.position.z)
	var alert_radius:=3.6 if species==HARE else 4.8
	flee_time=maxf(0.,flee_time-delta)
	if distance<alert_radius*alert_radius and flee_time<=0.:
		var away:=nearby.direction_to(here)
		choose_target(here,here+away.rotated(rng.randf_range(-.45,.45))*4.4)
		wait_time=0.
		flee_time=1.45
	elif wait_time>0.:
		wait_time-=delta
		if wait_time<=0.:
			var offset:=Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(1.3,3.6)
			choose_target(here,home+offset)
	var moving:=wait_time<=0. and here.distance_squared_to(target)>.09
	if not moving and wait_time<=0.:wait_time=rng.randf_range(1.1,3.2)
	var speed:=2.8 if flee_time>0. else (.85 if species==HARE else 1.18)
	var direction:=here.direction_to(target) if moving else Vector2.ZERO
	velocity.x=direction.x*speed
	velocity.z=direction.y*speed
	velocity.y=0. if is_on_floor() else maxf(velocity.y-20.*delta,-14.)
	move_and_slide()
	if moving:
		rotation.y=rotate_toward(rotation.y,atan2(-direction.x,-direction.y),delta*8.)
		if is_on_wall():
			target=here
			wait_time=.35
	var clip:StringName=&"Passeio" if moving else &"Repouso"
	if motion.current_animation!=clip:motion.play(clip,.12)
	motion.speed_scale=1.55 if moving and flee_time>0. else 1.
	phase+=delta*TAU*motion.speed_scale/(.49 if species==HARE else .57)
	model.position.y=maxf(0.,sin(phase))*.11 if moving and species==HARE else 0.

func choose_target(here:Vector2,wanted:Vector2)->void:
	target=home+(wanted-home).limit_length(7.)
	for step in 6:
		var sample:=here.lerp(target,(step+1)/6.)
		if absf(sample.y-land.river(sample.x))<5. or absf(land.elevation(sample.x,sample.y)-land.elevation(here.x,here.y))>1.5:
			target=here
			return
