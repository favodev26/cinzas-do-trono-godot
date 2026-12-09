extends "res://scripts/enemies/EnemyBase.gd"

const WORLD_LAYER := 1
const RING_SEGMENTS := 48
const IMPACT_FLASH_TIME := 0.14
const POSE_PIVOTS := [
	&"Quadril", &"Tronco", &"Cabeca",
	&"Coxa_D", &"Coxa_E", &"Canela_D", &"Canela_E",
	&"Braco_D", &"Braco_E", &"Antebraco_D", &"Antebraco_E",
]

enum AttackPhase { CHASE, WINDUP, RECOVERY }

@export var melee_range := 1.6
@export_range(0.05, 2.0, 0.01) var windup_duration := 0.45
@export_range(0.15, 2.0, 0.01) var recovery_duration := 0.60

var _phase := AttackPhase.CHASE
var _phase_time := 0.0
var _warning_ring: MeshInstance3D
var _warning_fill: MeshInstance3D
var _ring_material: StandardMaterial3D
var _fill_material: StandardMaterial3D
var _steering_side := 1.0
var terrain_height:Callable
var _pose_nodes: Dictionary[StringName, Node3D] = {}
var _rest_transforms: Dictionary[StringName, Transform3D] = {}
var _walk_cycle := 0.0
var _walk_weight := 0.0
var _heavy_recoil := 0.0

func is_winding_up() -> bool:
	return _phase == AttackPhase.WINDUP

func take_damage(amount: float, source: Node = null, heavy: bool = false) -> void:
	if heavy and not dead:
		_heavy_recoil = 1.0
	super.take_damage(amount, source, heavy)

func _ready() -> void:
	max_health = 55.0
	move_speed = 2.8
	attack_damage = 10.0
	attack_cooldown = 0.20
	detection_range = 12.0
	super._ready()
	_register_hit_visuals()
	_bind_model_pivots()
	_build_telegraph()

func _physics_process(delta: float) -> void:
	if dead:
		return
	var last_position := global_position
	if _stun_timer > 0.0 or _phase == AttackPhase.CHASE:
		super._physics_process(delta)
	else:
		_advance_attack(delta)
	var travel := global_position - last_position
	_animate_model(delta, Vector2(travel.x, travel.z).length())

func _on_interrupted() -> void:
	if _phase != AttackPhase.CHASE:
		_phase = AttackPhase.CHASE
		_phase_time = 0.0
		attack_timer = maxf(attack_timer, 0.45)
	if is_instance_valid(_warning_ring):
		_warning_ring.hide()
	if is_instance_valid(_warning_fill):
		_warning_fill.hide()

func _advance_attack(delta: float) -> void:
	_phase_time = maxf(0.0, _phase_time - delta)
	match _phase:
		AttackPhase.WINDUP:
			var progress := 1.0 - _phase_time / windup_duration
			_warning_fill.scale = Vector3.ONE * lerpf(0.14, 1.0, progress)
			if _phase_time <= 0.0:
				_resolve_attack()
		AttackPhase.RECOVERY:
			if _phase_time <= recovery_duration - IMPACT_FLASH_TIME:
				_warning_ring.hide()
				_warning_fill.hide()
			if _phase_time <= 0.0:
				_phase = AttackPhase.CHASE
				attack_timer = attack_cooldown

func _engage(offset: Vector3, delta: float) -> void:
	var distance := offset.length()
	if distance <= melee_range and _has_clear_strike():
		if distance > 0.01:
			look_at(global_position + offset, Vector3.UP)
		if attack_timer <= 0.0:
			_begin_attack()
			return
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 5.0 * delta)
	else:
		var direction := _steer(offset.normalized())
		if direction.length_squared() > 0.0:
			look_at(global_position + direction, Vector3.UP)
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	move_and_slide()

func _begin_attack() -> void:
	_phase = AttackPhase.WINDUP
	_phase_time = windup_duration
	velocity = Vector3.ZERO
	_ring_material.albedo_color = Color(1.0, 0.57, 0.07, 0.88)
	_fill_material.albedo_color = Color(1.0, 0.42, 0.04, 0.24)
	_warning_fill.scale = Vector3.ONE * 0.14
	_warning_ring.show()
	_warning_fill.show()

func _resolve_attack() -> void:
	_phase = AttackPhase.RECOVERY
	_phase_time = recovery_duration
	_ring_material.albedo_color = Color(1.0, 0.82, 0.38, 1.0)
	_fill_material.albedo_color = Color(1.0, 0.35, 0.03, 0.52)

	if not is_instance_valid(player):
		return
	var offset := player.global_position - global_position
	var ground_distance := Vector2(offset.x, offset.z).length()
	if ground_distance <= melee_range and absf(offset.y) <= 0.9 and _has_clear_strike():
		_damage_player(attack_damage)

func _has_clear_strike() -> bool:
	var height := Vector3.UP * 0.55
	var trace := PhysicsRayQueryParameters3D.create(
		global_position + height, player.global_position + height, WORLD_LAYER
	)
	return get_world_3d().direct_space_state.intersect_ray(trace).is_empty()

func _steer(forward: Vector3) -> Vector3:
	if _step_is_clear(forward * 0.72):
		return forward
	for angle: float in [42.0, 75.0, 112.0]:
		for side: float in [_steering_side, -_steering_side]:
			var detour := forward.rotated(Vector3.UP, deg_to_rad(angle * side))
			if _step_is_clear(detour * 0.58):
				_steering_side = side
				return detour
	return Vector3.ZERO

func _step_is_clear(motion:Vector3)->bool:
	var start:=global_transform
	if terrain_height.is_valid():
		var next:=start.origin+motion
		motion.y=terrain_height.call(next.x,next.z)-start.origin.y
		# Keep the steering probe just above the earth as it follows the grade.
		start.origin.y+=.12
	return not test_move(start,motion)

func _bind_model_pivots() -> void:
	var model := get_node_or_null("CharacterModel") as Node3D
	if model == null:
		for child in get_children():
			if child is MeshInstance3D and child.visible:
				_pose_nodes[&"Model"] = child
				_rest_transforms[&"Model"] = child.transform
				break
		return
	_pose_nodes[&"Model"] = model
	_rest_transforms[&"Model"] = model.transform
	for pivot_name: StringName in POSE_PIVOTS:
		var pivot := model.find_child(pivot_name, true, false) as Node3D
		if pivot != null:
			_pose_nodes[pivot_name] = pivot
			_rest_transforms[pivot_name] = pivot.transform

func _animate_model(delta: float, travel_distance: float) -> void:
	if _pose_nodes.is_empty():
		return

	var impact := _update_hit_flash(delta)
	var stun_lean := 0.22 if _stun_timer > 0.0 else 0.0
	_heavy_recoil = move_toward(_heavy_recoil, 0.0, delta / 0.62)
	impact = maxf(impact * 0.65, stun_lean) + _heavy_recoil * 0.85

	var walk_target := clampf(travel_distance / maxf(delta * move_speed, 0.0001), 0.0, 1.0)
	if _stun_timer > 0.0:
		walk_target = 0.0
	_walk_weight = lerpf(_walk_weight, walk_target, 1.0 - exp(-15.0 * delta))
	_walk_cycle = fposmod(_walk_cycle + travel_distance * TAU / 1.70, TAU)
	var stride := sin(_walk_cycle) * _walk_weight
	var opposite_stride := -stride

	var draw := 0.0
	var strike := 0.0
	if _phase == AttackPhase.WINDUP:
		var progress := 1.0 - _phase_time / windup_duration
		strike = smoothstep(0.82, 1.0, progress)
		draw = smoothstep(0.0, 0.62, progress) * (1.0 - strike)
	elif _phase == AttackPhase.RECOVERY:
		var progress := 1.0 - _phase_time / recovery_duration
		strike = 1.0 - smoothstep(0.12, 1.0, progress)

	# The knees absorb the footfall. All movement here is visual.
	var step_lift := cos(_walk_cycle * 2.0) * 0.035 * _walk_weight
	var crouch := -0.06 * draw - 0.046 * strike - 0.09 * _heavy_recoil
	_pose(&"Model", Vector3(
		_hit_direction.z * 0.19 * impact, 0.0, -_hit_direction.x * 0.15 * impact
	), Vector3.UP * 0.022 * impact + _hit_direction * 0.23 * impact +
		Vector3.FORWARD * (0.09 * strike - 0.045 * draw))
	_pose(&"Quadril", Vector3(0.0, stride * 0.11, stride * 0.06), Vector3.UP * (step_lift + crouch))
	_pose(&"Tronco", Vector3(
		-0.21 * strike + 0.13 * draw - 0.065 * _walk_weight + _hit_direction.z * 0.16 * impact,
		-0.66 * draw + 0.55 * strike - stride * 0.18,
		-0.17 * draw + 0.15 * strike - _hit_direction.x * 0.18 * impact
	))
	_pose(&"Cabeca", Vector3(0.11 * strike + _hit_direction.z * 0.26 * impact,
		0.34 * draw - 0.31 * strike, -_hit_direction.x * 0.22 * impact))

	_pose(&"Coxa_D", Vector3(stride * 0.45 + 0.09 * draw - 0.10 * strike + 0.48 * _heavy_recoil, 0.0, 0.0))
	_pose(&"Coxa_E", Vector3(opposite_stride * 0.45 - 0.12 * draw + 0.12 * strike, 0.0, 0.0))
	_pose(&"Canela_D", Vector3(-maxf(0.0, opposite_stride) * 0.44 - 0.17 * draw - 0.55 * _heavy_recoil, 0.0, 0.0))
	_pose(&"Canela_E", Vector3(-maxf(0.0, stride) * 0.44 - 0.12 * strike, 0.0, 0.0))

	_pose(&"Braco_D", Vector3(
		opposite_stride * 0.29 - 0.69 * draw + 1.17 * strike - 0.20 * impact,
		0.16 * draw - 0.27 * strike,
		1.12 * draw - 0.49 * strike + 0.18 * impact
	))
	_pose(&"Antebraco_D", Vector3(0.63 * draw + 0.17 * strike, 0.0, 0.36 * draw - 0.28 * strike))
	_pose(&"Braco_E", Vector3(stride * 0.35 + 0.32 * draw - 0.22 * strike, 0.0, -0.15 * draw - 0.28 * strike))
	_pose(&"Antebraco_E", Vector3(0.18 * draw + 0.22 * strike, 0.0, 0.0))

func _pose(pivot_name: StringName, rotation_offset: Vector3, position_offset := Vector3.ZERO) -> void:
	var pivot: Node3D = _pose_nodes.get(pivot_name)
	if pivot == null:
		return
	var rest := _rest_transforms[pivot_name]
	var basis := rest.basis * Basis.from_euler(rotation_offset)
	pivot.transform = Transform3D(basis, rest.origin + position_offset)

func _build_telegraph() -> void:
	_ring_material = _warning_material()
	_fill_material = _warning_material()
	_warning_ring = _make_annulus("LimiteDoGolpe", melee_range - 0.07, melee_range, _ring_material)
	_warning_fill = _make_annulus("PreparoDoGolpe", 0.0, melee_range - 0.07, _fill_material)

func _warning_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func _make_annulus(
	warning_name: String, inner: float, outer: float, material: StandardMaterial3D
) -> MeshInstance3D:
	var geometry := ImmediateMesh.new()
	geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for index in range(RING_SEGMENTS):
		var start := TAU * index / RING_SEGMENTS
		var end := TAU * (index + 1) / RING_SEGMENTS
		var start_vec := Vector3(cos(start), 0.0, sin(start))
		var end_vec := Vector3(cos(end), 0.0, sin(end))
		geometry.surface_add_vertex(start_vec * inner)
		geometry.surface_add_vertex(start_vec * outer)
		geometry.surface_add_vertex(end_vec * outer)
		if inner > 0.0:
			geometry.surface_add_vertex(start_vec * inner)
			geometry.surface_add_vertex(end_vec * outer)
			geometry.surface_add_vertex(end_vec * inner)
	geometry.surface_end()

	var warning := MeshInstance3D.new()
	warning.name = warning_name
	warning.mesh = geometry
	warning.position.y = 0.025
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warning.hide()
	add_child(warning)
	return warning

