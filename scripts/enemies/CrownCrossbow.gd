extends "res://scripts/enemies/EnemyBase.gd"

signal bolt_fired

const WORLD_LAYER := 1
const MUZZLE_OFFSET := Vector3(0.13, 1.23, -0.60)
const TARGET_HEIGHT := 0.78
const RECOIL_DURATION := 0.22

@export var preferred_range: float = 6.5
@export var projectile_scene: PackedScene = preload("res://scenes/EnemyProjectile.tscn")
@export var projectile_speed: float = 8.5
@export var aim_duration: float = 0.75

var _aim_remaining := 0.0
var _aim_origin := Vector3.ZERO
var _aim_target := Vector3.ZERO
var _aim_line: MeshInstance3D
var _muzzle: Node3D
var _sight: MeshInstance3D
var _aim_material: StandardMaterial3D
var _charge_line: MeshInstance3D
var _sidestep_side := 1.0

var _pose_nodes: Dictionary[StringName, Node3D] = {}
var _rest_poses: Dictionary[StringName, Transform3D] = {}
var _stride_phase := 0.0
var _stride_blend := 0.0
var _stride_direction := Vector2(0.0, 1.0)
var _brace_blend := 0.0
var _recoil_remaining := 0.0

func _ready() -> void:
	max_health = 35.0
	move_speed = 2.0
	attack_damage = 7.0
	attack_cooldown = 1.7
	detection_range = 15.0
	super._ready()
	attack_timer = 0.8
	_register_hit_visuals()
	_capture_rest_poses()
	_muzzle = find_child("Boca_da_balestra", true, false) as Node3D

	_aim_material = StandardMaterial3D.new()
	_aim_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := BoxMesh.new()
	var guide_material := StandardMaterial3D.new()
	guide_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	guide_material.albedo_color = Color("b24e2e")
	mesh.material = guide_material
	_aim_line = MeshInstance3D.new()
	_aim_line.name = "AimCue"
	_aim_line.mesh = mesh
	_aim_line.top_level = true
	_aim_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_line.hide()
	add_child(_aim_line)
	_charge_line = MeshInstance3D.new()
	var charge_mesh := BoxMesh.new()
	charge_mesh.size = Vector3(0.082, 0.082, 1.0)
	charge_mesh.material = _aim_material
	_charge_line.mesh = charge_mesh
	_charge_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_line.add_child(_charge_line)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.15
	ring.outer_radius = 0.19
	ring.rings = 20
	ring.ring_segments = 5
	ring.material = _aim_material
	_sight = MeshInstance3D.new()
	_sight.mesh = ring
	_sight.rotation.x = PI / 2
	_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aim_line.add_child(_sight)

func _physics_process(delta: float) -> void:
	if dead:
		return
	var last_position := global_position
	_recoil_remaining = maxf(0.0, _recoil_remaining - delta)
	if _stun_timer > 0.0 or _aim_remaining <= 0.0:
		super._physics_process(delta)
	else:
		_aim_remaining = maxf(0.0, _aim_remaining - delta)
		var charge := 1.0 - _aim_remaining / maxf(aim_duration, 0.01)
		_update_charge_line(charge)
		if _aim_remaining <= 0.0:
			_aim_line.hide()
			attack_timer = attack_cooldown
			_fire()
	_update_pose(delta, (global_position - last_position) / maxf(delta, 0.0001))

func _on_interrupted() -> void:
	if _aim_remaining > 0.0:
		_aim_remaining = 0.0
		attack_timer = maxf(attack_timer, 0.85)
	if is_instance_valid(_aim_line):
		_aim_line.hide()

func _engage(offset: Vector3, delta: float) -> void:
	var distance := offset.length()
	if distance < 0.01:
		return

	var toward_player := offset / distance
	look_at(global_position + toward_player, Vector3.UP)
	var target := player.global_position + Vector3.UP * TARGET_HEIGHT
	var muzzle := _muzzle.global_position if _muzzle else to_global(MUZZLE_OFFSET)
	if distance < preferred_range * 0.72:
		_move_horizontally(-toward_player * move_speed, delta)
	elif distance > preferred_range * 1.2:
		if test_move(global_transform, toward_player * 0.55):
			_reposition(toward_player, delta)
		else:
			_move_horizontally(toward_player * move_speed, delta)
	elif _world_blocks(global_position + Vector3.UP * MUZZLE_OFFSET.y, muzzle) or _world_blocks(muzzle, target):
		_reposition(toward_player, delta)
	elif attack_timer <= 0.0:
		velocity = Vector3.ZERO
		_start_aim(muzzle, target)
	else:
		_move_horizontally(Vector3.ZERO, delta)

func _move_horizontally(desired: Vector3, delta: float) -> void:
	velocity.x = move_toward(velocity.x, desired.x, move_speed * 5.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, move_speed * 5.0 * delta)
	move_and_slide()

func _reposition(toward_player: Vector3, delta: float) -> void:
	var sideways := toward_player.cross(Vector3.UP) * _sidestep_side
	if test_move(global_transform, sideways * 0.75):
		sideways = -sideways
		_sidestep_side = -_sidestep_side
	if test_move(global_transform, sideways * 0.75):
		sideways = toward_player
	_move_horizontally(sideways * move_speed, delta)

func _world_blocks(origin: Vector3, target: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(origin, target, WORLD_LAYER)
	ray.hit_from_inside = true
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _start_aim(origin: Vector3, target: Vector3) -> void:
	_aim_remaining = maxf(aim_duration, 0.01)
	_aim_origin = origin
	_aim_target = target
	_aim_material.albedo_color = Color("f86b30")
	var mesh := _aim_line.mesh as BoxMesh
	mesh.size = Vector3(0.035, 0.035, origin.distance_to(target))
	_aim_line.global_position = (origin + target) * 0.5
	_aim_line.look_at(target, Vector3.UP)
	_update_charge_line(0.0)
	_aim_line.show()

func _update_charge_line(progress: float) -> void:
	var distance := _aim_origin.distance_to(_aim_target)
	_sight.position.z = -distance * 0.5 + minf(0.48, distance * 0.1)
	_sight.scale = Vector3.ONE * lerpf(1.8, 0.52, progress)
	var length := maxf(0.01, distance * progress)
	_charge_line.scale.z = length
	_charge_line.position.z = (distance - length) * 0.5
	_aim_material.albedo_color = Color("ff9638").lerp(Color("fff4ad"), progress)

func _fire() -> void:
	if projectile_scene == null or not is_instance_valid(player):
		return
	var projectile := projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = _aim_origin
	if projectile.has_method("launch"):
		projectile.launch(_aim_target - _aim_origin, attack_damage, projectile_speed, self)
		_recoil_remaining = RECOIL_DURATION
		bolt_fired.emit()

func _capture_rest_poses() -> void:
	var model := get_node_or_null("CharacterModel") as Node3D
	if model == null:
		for child in get_children():
			if child is MeshInstance3D:
				_store_rest_pose(&"Model", child)
				return
		return

	_store_rest_pose(&"Model", model)
	for pivot: StringName in [
		&"Tronco", &"Capacete", &"Manto", &"Coxa.E", &"Coxa.D",
		&"Caneleira.E", &"Caneleira.D", &"Bota.E", &"Bota.D", &"Braço.E", &"Braço.D"
	]:
		var node := model.find_child(pivot, true, false) as Node3D
		if node == null:
			node = model.find_child(String(pivot).replace(".", "_"), true, false) as Node3D
		if node != null:
			_store_rest_pose(pivot, node)

func _store_rest_pose(part: StringName, node: Node3D) -> void:
	_pose_nodes[part] = node
	_rest_poses[part] = node.transform

func _update_pose(delta: float, travel_velocity: Vector3) -> void:
	var impact := maxf(_update_hit_flash(delta), 0.22 if _stun_timer > 0.0 else 0.0)

	var local_velocity := global_basis.inverse() * travel_velocity
	var horizontal := Vector2(local_velocity.x, -local_velocity.z)
	var step_speed := horizontal.length()
	if step_speed > 0.05:
		_stride_direction = horizontal / step_speed
		_stride_phase = fposmod(_stride_phase + step_speed * delta * TAU / 1.26, TAU)
	_stride_blend = lerpf(_stride_blend, clampf(step_speed / move_speed, 0.0, 1.0),
		1.0 - exp(-12.0 * delta))
	_brace_blend = move_toward(_brace_blend, 1.0 if _aim_remaining > 0.0 else 0.0, delta * 7.0)

	var recoil := pow(_recoil_remaining / RECOIL_DURATION, 2.0)
	var step := sin(_stride_phase) * _stride_blend
	var bob := cos(_stride_phase * 2.0) * 0.026 * _stride_blend
	var brace := _brace_blend
	_pose_part(&"Model", Vector3(
		-0.035 * brace + 0.14 * recoil + _hit_direction.z * 0.14 * impact,
		0.0, 0.040 * step - _hit_direction.x * 0.16 * impact
	), Vector3(0.0, bob - 0.049 * brace, 0.072 * recoil) + _hit_direction * 0.19 * impact)
	_pose_part(&"Tronco", Vector3(
		-0.070 * brace + 0.14 * recoil + _hit_direction.z * 0.17 * impact,
		0.045 * step, -0.030 * step - _hit_direction.x * 0.19 * impact
	))
	_pose_part(&"Capacete", Vector3(0.064 * brace - 0.090 * recoil + _hit_direction.z * 0.26 * impact,
		-0.034 * step, -_hit_direction.x * 0.22 * impact))
	_pose_part(&"Manto", Vector3(-0.10 * _stride_blend + 0.21 * recoil, 0.13 * step, 0.05 * step))

	var arm_raise := 0.18 * brace + 0.25 * recoil - 0.20 * impact
	_pose_part(&"Braço.E", Vector3(arm_raise + 0.045 * step, 0.0, -0.13 * impact))
	_pose_part(&"Braço.D", Vector3(arm_raise + 0.045 * step, 0.0, 0.11 * impact))
	_pose_leg(&"Coxa.E", &"Caneleira.E", &"Bota.E", step)
	_pose_leg(&"Coxa.D", &"Caneleira.D", &"Bota.D", -step)

func _pose_leg(thigh: StringName, shin: StringName, boot: StringName, step: float) -> void:
	var swing := 0.42 * step * _stride_direction.y
	var side_step := 0.26 * step * _stride_direction.x
	var knee_flex := -0.33 * maxf(0.0, step)
	_pose_part(thigh, Vector3(swing, 0.0, side_step))
	_pose_part(shin, Vector3(knee_flex - 0.06 * _brace_blend, 0.0, -0.25 * side_step))
	_pose_part(boot, Vector3(-0.36 * swing - 0.45 * knee_flex, 0.0, -0.45 * side_step))

func _pose_part(part: StringName, rotation_offset: Vector3, position_offset := Vector3.ZERO) -> void:
	var node: Node3D = _pose_nodes.get(part)
	if not is_instance_valid(node):
		return
	var rest: Transform3D = _rest_poses[part]
	node.transform = Transform3D(rest.basis * Basis.from_euler(rotation_offset),
		rest.origin + position_offset)


