extends CharacterBody3D

signal health_changed(current: int, maximum: int)
signal died
signal attack_started
signal heavy_attack_started
signal attack_finished
signal dodge_started
signal bolt_fired
signal resonance_cast
signal enemy_hit(enemy: Node, damage: int)
signal cooldowns_changed(
	heavy_left: float, heavy_max: float,
	bolt_left: float, bolt_max: float,
	resonance_left: float, resonance_max: float
)

const BOLT_SCENE: PackedScene = preload("res://scenes/PlayerBolt.tscn")
const BLADE_TRAIL = preload("res://scripts/player/blade_trail.gd")
const FOLLOW_THROUGH = preload("res://scripts/player/nara_follow_through.gd")
const GAITS := [&"fundicao/Run",&"passos/Caminhar"]

# Contact times correspond to Blender keys at 30 fps (the first key is frame 1).
const ROLL_LENGTH := 18.0 / 30.0
const HEAVY_CONTACT := 15.0 / 30.0
const BOLT_RELEASE := 9.0 / 30.0
const PULSE_RELEASE := 11.0 / 30.0
const WALK_SPEED := 1.30
const JUMP_SPEED := 6.8
const GRAVITY := 24.
# The planted foot travels about 0.55 m during half the imported walk cycle.
const WALK_STRIDE_SPEED := 0.85

@export var move_speed: float = 5.0
@export var acceleration: float = 24.0
@export var dodge_speed: float = 11.0
@export var dodge_duration: float = 0.24
@export var dodge_cooldown: float = 0.65
@export var attack_damage: int = 25
@export var attack_range: float = 1.65
@export var attack_cooldown: float = 0.52
@export var heavy_attack_damage: int = 45
@export var heavy_attack_range: float = 2.05
@export var heavy_attack_cooldown: float = 1.15
@export var bolt_damage: int = 18
@export var bolt_speed: float = 16.0
@export var bolt_cooldown: float = 1.40
@export var resonance_damage: int = 20
@export var resonance_radius: float = 3.8
@export var resonance_stun: float = 1.25
@export var resonance_heal_per_hit: int = 10
@export var resonance_cooldown: float = 6.0
@export var max_health: int = 100
@export var invulnerability_after_hit: float = 0.35

var health: int
var _attack_timer := 0.0
var _heavy_cooldown_timer := 0.0
var _bolt_cooldown_timer := 0.0
var _resonance_cooldown_timer := 0.0
var _dodge_timer := 0.0
var _dodge_cooldown_timer := 0.0
var _invulnerability_timer := 0.0
var _attack_lock_timer := 0.0
var _lunge_timer := 0.0
var _motion_clip_time := 0.0
var _guard_time := 0.0
var _dodge_direction := Vector3.ZERO
var _lunge_direction := Vector3.ZERO
var _facing := Vector3.FORWARD
var _dead := false
var _jumping := false
var _jump_elapsed := 0.
var _contact: Node3D
var _animation: AnimationPlayer
var _slash_mesh: ImmediateMesh
var _slash_material: StandardMaterial3D
var _bolt_muzzle: Node3D
var _trail:BLADE_TRAIL
var _cloth: FOLLOW_THROUGH

func _ready() -> void:
	_contact = get_node_or_null("SombraDeContato") as Node3D
	health = max_health
	add_to_group("player")
	health_changed.emit(health, max_health)
	_emit_cooldowns()
	_bolt_muzzle = find_child("Saida_Besta", true, false) as Node3D
	var sword:=find_child("Espada_Nara",true,false) as Node3D
	if sword:
		_trail=BLADE_TRAIL.new()
		_trail.blade=sword
		add_child(_trail)
	else:
		_build_slash_mesh()
	var animation_players := find_children("*", "AnimationPlayer", true, false)
	if not animation_players.is_empty():
		_animation = animation_players[0] as AnimationPlayer
		_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		if _animation.has_animation(&"Run"):
			_animation.add_animation_library(&"fundicao",preload("res://assets/characters/nara/movimentos.res"))
			_animation.add_animation_library(&"passos",preload("res://assets/characters/nara/marcha.res"))
			_animation.add_animation_library(&"salto",preload("res://assets/characters/nara/salto.res"))
			var skeletons := find_children("*","Skeleton3D",true,false)
			if not skeletons.is_empty():
				_cloth = FOLLOW_THROUGH.new()
				skeletons[0].add_child(_cloth)
		for clip in [&"Idle", &"Run"]:
			if _animation.has_animation(clip):
				_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_play_animation(&"Idle")

func prepare_sword_draw() -> void:
	if _animation and _animation.has_animation(&"DrawSword"):
		_animation.play(&"DrawSword", 0.0)
		_animation.seek(0.0, true)
		_animation.pause()

func draw_sword() -> void:
	if _animation and _animation.has_animation(&"DrawSword"):
		_animation.speed_scale = 1.0
		_animation.play(&"DrawSword", 0.0)
		_animation.seek(0.0, true)
		_motion_clip_time = _animation.get_animation(&"DrawSword").length
		_attack_lock_timer = _motion_clip_time

func _physics_process(delta: float) -> void:
	if _dead:
		return
	var had_cooldowns := _heavy_cooldown_timer > 0.0 or _bolt_cooldown_timer > 0.0 or _resonance_cooldown_timer > 0.0
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_heavy_cooldown_timer = maxf(0.0, _heavy_cooldown_timer - delta)
	_bolt_cooldown_timer = maxf(0.0, _bolt_cooldown_timer - delta)
	_resonance_cooldown_timer = maxf(0.0, _resonance_cooldown_timer - delta)
	_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)
	_attack_lock_timer = maxf(0.0, _attack_lock_timer - delta)
	_lunge_timer = maxf(0.0, _lunge_timer - delta)
	_motion_clip_time = maxf(0.0, _motion_clip_time - delta)
	_guard_time = maxf(0.0, _guard_time - delta)
	if had_cooldowns:
		_emit_cooldowns()

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var walking := InputMap.has_action("walk") and Input.is_action_pressed("walk")
	var desired_speed := input_dir.length() * (WALK_SPEED if walking else move_speed)
	var direction := Vector3(input_dir.x, 0.0, input_dir.y).normalized()
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		direction = direction.rotated(Vector3.UP, camera.global_rotation.y)
	if direction.length_squared() > 0.001 and _dodge_timer <= 0.0 and _attack_lock_timer <= 0.0:
		rotation.y = rotate_toward(rotation.y,atan2(-direction.x,-direction.z),delta*12.5)
		_facing = -global_transform.basis.z.normalized()

	var takeoff := Input.is_action_just_pressed("jump") and is_on_floor() and _attack_lock_timer<=0. and _dodge_timer<=0.
	if takeoff:
		_jumping=true
		_jump_elapsed=0.
		_motion_clip_time=0.
		velocity.y=JUMP_SPEED
		_play_animation(&"salto/Impulso")
		if _contact:_contact.hide()
	elif Input.is_action_just_pressed("dodge") and is_on_floor():
		_start_dodge(direction)

	var heavy_mouse := InputMap.has_action("heavy_attack_mouse") and Input.is_action_just_pressed("heavy_attack_mouse")
	var heavy_key := InputMap.has_action("heavy_attack") and Input.is_action_just_pressed("heavy_attack")
	var light_mouse := Input.is_action_just_pressed("attack_mouse")
	var light_key := Input.is_action_just_pressed("attack")


	if not _jumping and InputMap.has_action("resonance") and Input.is_action_just_pressed("resonance"):
		_cast_resonance()
	elif not _jumping and InputMap.has_action("crossbow") and Input.is_action_just_pressed("crossbow"):
		_fire_bolt()
	elif not _jumping and (heavy_mouse or heavy_key):
		_attack(true)
	elif not _jumping and (light_mouse or light_key):
		_attack(false)

	if _dodge_timer > 0.0:
		var phase_before := 1.0 - _dodge_timer / ROLL_LENGTH
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		var phase_after := 1.0 - _dodge_timer / ROLL_LENGTH
		var progress := smoothstep(0.0, 1.0, phase_after) - smoothstep(0.0, 1.0, phase_before)
		var speed := dodge_speed * dodge_duration * progress / delta
		velocity.x = _dodge_direction.x * speed
		velocity.z = _dodge_direction.z * speed
	elif _lunge_timer > 0.0 and _lunge_timer <= 0.19:
		velocity.x = _lunge_direction.x * 3.0
		velocity.z = _lunge_direction.z * 3.0
	else:
		var target_velocity := direction * desired_speed
		if _attack_lock_timer > 0.0:
			target_velocity = Vector3.ZERO
		velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif not takeoff:
		velocity.y = 0.0
	move_and_slide()
	var actual := get_real_velocity()
	var speed := Vector2(actual.x,actual.z).length()
	if _cloth:
		_cloth.follow(delta,rotation.y,speed)
	if _jumping:
		_jump_elapsed+=delta
		if is_on_floor():
			_jumping=false
			if _contact:_contact.show()
			_play_animation(&"salto/Pouso")
			_motion_clip_time=.13
		elif _jump_elapsed>=.15:
			_play_animation(&"salto/Voo")
		return
	if _animation and _motion_clip_time > 0.0 and _attack_lock_timer <= 0.0 and desired_speed > 0.0:
		if _animation.current_animation in [&"fundicao/Attack",&"HeavyAttack"] and speed > .18:
			_motion_clip_time = 0.0
	if _dodge_timer > 0.0 or _motion_clip_time > 0.0:
		return
	if speed < .18:
		_play_animation(&"fundicao/Guard" if _guard_time>0.0 else &"Idle")
	elif desired_speed <= WALK_SPEED+.15 and (desired_speed > 0.0 or (_animation and _animation.current_animation == &"passos/Caminhar")):
		_play_animation(&"passos/Caminhar",clampf(speed/WALK_STRIDE_SPEED,.48,1.65))
	else:
		_play_animation(&"fundicao/Run",clampf(speed/move_speed,.55,1.1))

func _start_dodge(direction: Vector3) -> void:
	if _dodge_cooldown_timer > 0.0 or _dodge_timer > 0.0 or _attack_lock_timer > 0.0:
		return
	_dodge_direction = direction if direction.length_squared() > 0.001 else _facing
	_dodge_timer = ROLL_LENGTH
	_motion_clip_time = ROLL_LENGTH
	_dodge_cooldown_timer = dodge_cooldown
	_invulnerability_timer = maxf(_invulnerability_timer, dodge_duration)
	_facing = _dodge_direction
	look_at(global_position + _facing, Vector3.UP)
	_play_animation(&"fundicao/Dodge")
	dodge_started.emit()

func _attack(heavy: bool) -> void:
	if _dodge_timer > 0.0 or _attack_lock_timer > 0.0:
		return
	if heavy and _heavy_cooldown_timer > 0.0:
		return
	if not heavy and _attack_timer > 0.0:
		return
	_face_camera_heading()
	_guard_time = 2.2
	if heavy:
		_heavy_cooldown_timer = heavy_attack_cooldown
		_attack_timer = 0.45
		_attack_lock_timer = 0.60
		_lunge_timer = HEAVY_CONTACT + 0.06
		_lunge_direction = _facing
		_motion_clip_time = 29.0 / 30.0
		heavy_attack_started.emit()
		_play_animation(&"HeavyAttack")
		_emit_cooldowns()
	else:
		_attack_timer = attack_cooldown
		_attack_lock_timer = 0.30
		_motion_clip_time = 0.60
		attack_started.emit()
		_play_animation(&"fundicao/Attack")

	var windup := HEAVY_CONTACT if heavy else 0.233
	if _trail:_trail.swing(windup,heavy)
	await get_tree().create_timer(windup, false, true).timeout
	if not is_inside_tree() or _dead:
		return
	if not _trail:_show_slash(heavy)
	var strike_range := heavy_attack_range if heavy else attack_range
	var strike_damage := heavy_attack_damage if heavy else attack_damage
	_strike_arc(strike_range, strike_damage, heavy)
	attack_finished.emit()

func _strike_arc(strike_range: float, strike_damage: int, heavy: bool) -> void:
	var space := get_world_3d().direct_space_state
	var center := global_position + _facing * (strike_range * 0.55) + Vector3.UP * 0.8
	var sphere := SphereShape3D.new()
	sphere.radius = strike_range * (0.64 if heavy else 0.58)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collision_mask = 4
	query.exclude = [get_rid()]
	var hits := space.intersect_shape(query, 16)
	var already_hit: Array[Node3D] = []
	for hit in hits:
		var target := hit.get("collider") as Node3D
		if target == null or already_hit.has(target) or not target.is_in_group("enemies"):
			continue
		var height := Vector3.UP * 0.85
		var sight := PhysicsRayQueryParameters3D.create(
			global_position + height, target.global_position + height, 1)
		if not space.intersect_ray(sight).is_empty():
			continue
		already_hit.append(target)
		if target.has_method("take_damage"):
			_impact_sparks(target.global_position+height,heavy)
			target.call("take_damage", strike_damage, self, heavy)
			enemy_hit.emit(target, strike_damage)

func _fire_bolt() -> void:
	if _bolt_cooldown_timer > 0.0 or _dodge_timer > 0.0 or _attack_lock_timer > 0.0:
		return
	_face_camera_heading()
	_bolt_cooldown_timer = bolt_cooldown
	_attack_lock_timer = BOLT_RELEASE + 0.12
	_motion_clip_time = 22.0 / 30.0
	_play_animation(&"Bolt")
	_emit_cooldowns()
	await get_tree().create_timer(BOLT_RELEASE, false, true).timeout
	if not is_inside_tree() or _dead:
		return
	bolt_fired.emit()

	var bolt := BOLT_SCENE.instantiate()
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = _bolt_muzzle.global_position if _bolt_muzzle else global_position + _facing * 0.68 + Vector3.UP * 0.85
	if bolt.has_signal("hit_enemy"):
		bolt.connect("hit_enemy", _on_projectile_hit)
	if bolt.has_method("launch"):
		bolt.launch(_crossbow_target() - bolt.global_position, bolt_damage, bolt_speed, self)

func _cast_resonance() -> void:
	if _resonance_cooldown_timer > 0.0 or _dodge_timer > 0.0 or _attack_lock_timer > 0.0:
		return
	_resonance_cooldown_timer = resonance_cooldown
	_attack_lock_timer = PULSE_RELEASE + 0.14
	_motion_clip_time = 24.0 / 30.0
	_play_animation(&"Resonance")
	_emit_cooldowns()
	if _bolt_muzzle:
		var charge := _create_pulse_ring(0.72, 1.0, Color(0.67, 0.86, 1.0, 0.85))
		_bolt_muzzle.add_child(charge)
		charge.rotation.x = PI / 2.0
		charge.scale = Vector3.ONE * 0.14
		var gather := charge.create_tween()
		gather.tween_property(charge, "scale", Vector3.ONE * 0.032, PULSE_RELEASE)
		gather.tween_callback(charge.queue_free)
	await get_tree().create_timer(PULSE_RELEASE, false, true).timeout
	if not is_inside_tree() or _dead:
		return
	resonance_cast.emit()
	_show_resonance_pulse()

	var space := get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = resonance_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.8)
	query.collision_mask = 4
	query.exclude = [get_rid()]
	var hits := space.intersect_shape(query, 24)
	var already_hit: Array[Node3D] = []
	for hit in hits:
		var target := hit.get("collider") as Node3D
		if target == null or already_hit.has(target) or not target.is_in_group("enemies"):
			continue
		already_hit.append(target)
		var away := target.global_position - global_position
		away.y = 0.0
		var impulse := (away.normalized() if away.length_squared() > 0.001 else _facing) * 5.6
		if target.has_method("apply_stun"):
			target.call("apply_stun", resonance_stun, impulse)
		if target.has_method("take_damage"):
			target.call("take_damage", resonance_damage, self, false)
			enemy_hit.emit(target, resonance_damage)
	if not already_hit.is_empty():
		heal(resonance_heal_per_hit * already_hit.size())

func _on_projectile_hit(target: Node3D, damage: int) -> void:
	enemy_hit.emit(target, damage)

func _emit_cooldowns() -> void:
	cooldowns_changed.emit(
		_heavy_cooldown_timer, heavy_attack_cooldown,
		_bolt_cooldown_timer, bolt_cooldown,
		_resonance_cooldown_timer, resonance_cooldown
	)

func _face_camera_heading() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		var forward := -camera.global_basis.z
		_facing = Vector3(forward.x,0,forward.z).normalized()
		look_at(global_position + _facing, Vector3.UP)

func _crossbow_target() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return global_position + _facing*40.0 + Vector3.UP
	var start := camera.global_position
	var end := start - camera.global_basis.z*60.0
	var query := PhysicsRayQueryParameters3D.create(start,end,5,[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("position",end)

func _build_slash_mesh() -> void:
	_slash_mesh = ImmediateMesh.new()
	_slash_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for segment in range(17):
		var angle := lerpf(-1.05, 1.05, segment / 16.0)
		var direction := Vector3.FORWARD.rotated(Vector3.UP, angle)
		var taper := sin(PI * segment / 16.0)
		_slash_mesh.surface_add_vertex(direction * (attack_range + 0.08))
		_slash_mesh.surface_add_vertex(direction * (attack_range + 0.08 - 0.30 * taper))
	_slash_mesh.surface_end()
	_slash_material = StandardMaterial3D.new()
	_slash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slash_material.albedo_color = Color(0.35, 0.94, 1.0, 0.84)

func _impact_sparks(at: Vector3,heavy: bool)->void:
	var burst:=CPUParticles3D.new()
	var shard:=PrismMesh.new()
	shard.size=Vector3(.036,.17,.035) if heavy else Vector3(.027,.12,.026)
	var hot:=StandardMaterial3D.new()
	hot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color=Color("#ffd694") if heavy else Color("#85f6ed")
	shard.material=hot
	burst.mesh=shard
	burst.amount=14 if heavy else 8
	burst.lifetime=.36
	burst.one_shot=true
	burst.explosiveness=1.
	burst.direction=Vector3.UP-_facing*.38
	burst.spread=70.
	burst.gravity=Vector3.DOWN*7.
	burst.initial_velocity_min=1.6
	burst.initial_velocity_max=3.7
	burst.angular_velocity_min=-220.
	burst.angular_velocity_max=220.
	burst.scale_amount_min=.48
	burst.scale_amount_max=1.1
	burst.emitting=false
	get_tree().current_scene.add_child(burst)
	burst.global_position=at
	burst.finished.connect(burst.queue_free)
	burst.emitting=true

func _show_slash(heavy: bool = false) -> void:
	var slash := MeshInstance3D.new()
	slash.mesh = _slash_mesh
	var mat := _slash_material.duplicate() as StandardMaterial3D
	if heavy:
		mat.albedo_color = Color(1.0, 0.78, 0.32, 0.95)
	slash.material_override = mat
	get_tree().current_scene.add_child(slash)
	slash.global_transform = global_transform
	if heavy:
		slash.scale = Vector3(1.26, 1.26, 1.26)
	slash.global_position.y += 0.83
	slash.rotate_object_local(Vector3.FORWARD, 0.42 if heavy else 0.35)
	slash.rotate_object_local(Vector3.UP, -0.45 if heavy else -0.38)
	var tween := slash.create_tween().set_parallel()
	tween.tween_property(slash, "rotation:y", slash.rotation.y + (0.85 if heavy else 0.65), 0.20 if heavy else 0.15)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22 if heavy else 0.17)
	tween.chain().tween_callback(slash.queue_free)

func _show_resonance_pulse() -> void:
	var pulse := Node3D.new()
	get_tree().current_scene.add_child(pulse)
	pulse.global_position = global_position + Vector3.UP * 0.12

	var ring := _create_pulse_ring(0.76, 1.0, Color(0.35, 0.94, 1.0, 0.90))
	var aura := _create_pulse_ring(0.0, 0.92, Color(0.76, 0.44, 1.0, 0.38))
	pulse.add_child(ring)
	pulse.add_child(aura)

	var flash := OmniLight3D.new()
	flash.position = Vector3.UP * 0.9
	flash.light_color = Color(0.45, 0.90, 1.0)
	flash.light_energy = 3.2
	flash.omni_range = resonance_radius * 1.4
	pulse.add_child(flash)

	pulse.scale = Vector3.ONE * 0.35
	var tween := pulse.create_tween().set_parallel()
	tween.tween_property(pulse, "scale", Vector3.ONE * resonance_radius, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.34)
	tween.tween_property(aura.material_override, "albedo_color:a", 0.0, 0.30)
	tween.tween_property(flash, "light_energy", 0.0, 0.34)
	tween.chain().tween_callback(pulse.queue_free)

func _create_pulse_ring(inner: float, outer: float, color: Color) -> MeshInstance3D:
	var segments := 40
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = color
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		var a := TAU * i / segments
		var b := TAU * (i + 1) / segments
		var va := Vector3(cos(a), 0.0, sin(a))
		var vb := Vector3(cos(b), 0.0, sin(b))
		mesh.surface_add_vertex(va * inner)
		mesh.surface_add_vertex(va * outer)
		mesh.surface_add_vertex(vb * outer)
		if inner > 0.0:
			mesh.surface_add_vertex(va * inner)
			mesh.surface_add_vertex(vb * outer)
			mesh.surface_add_vertex(vb * inner)
	mesh.surface_end()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func _play_animation(clip: StringName, rate: float = 1.0) -> void:
	if _animation == null:
		return
	_animation.speed_scale = rate
	if _animation.current_animation == clip and clip in [&"fundicao/Attack", &"fundicao/Dodge"]:
		_animation.seek(0.0, true)
		if not _animation.is_playing():
			_animation.play(clip, 0.04)
		return
	if _animation.has_animation(clip) and _animation.current_animation != clip:
		var keep_step := clip in GAITS and _animation.current_animation in GAITS
		var phase := 0.0
		if keep_step:
			phase = fposmod(_animation.current_animation_position/_animation.current_animation_length,1.0)
		var blend:=0.15 if clip in GAITS or clip in [&"Idle",&"fundicao/Guard"] else 0.055
		_animation.play(clip, blend)
		if keep_step:
			_animation.seek(phase*_animation.get_animation(clip).length)

func take_damage(amount: int, _source: Node = null) -> void:
	if _dead or _invulnerability_timer > 0.0 or amount <= 0:
		return
	health = maxi(0, health - amount)
	_invulnerability_timer = invulnerability_after_hit
	health_changed.emit(health, max_health)
	if health == 0:
		_dead = true
		died.emit()

func heal(amount: int) -> void:
	if _dead or amount <= 0:
		return
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)
