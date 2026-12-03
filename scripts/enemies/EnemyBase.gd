extends CharacterBody3D
signal died(enemy: CharacterBody3D)
signal health_changed(current: float, maximum: float)

const HIT_REACTION_TIME := 0.28
const HIT_FLASH_TIME := 0.10

@export var max_health: float = 45.0
@export var move_speed: float = 2.2
@export var attack_damage: float = 8.0
@export var attack_cooldown: float = 1.25
@export var detection_range: float = 11.0

var health: float
var player: Node3D
var attack_timer: float = 0.0
var dead: bool = false

var _stun_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_time: float = 0.0
var _hit_direction: Vector3 = Vector3.BACK
var _hit_meshes: Array[MeshInstance3D] = []
var _hit_overlay: StandardMaterial3D

func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	player = get_tree().get_first_node_in_group("player") as Node3D

func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 14.0 * delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
		velocity.x = _knockback_velocity.x
		velocity.z = _knockback_velocity.z
		move_and_slide()
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node3D
		return
	var offset := player.global_position - global_position
	offset.y = 0.0
	if offset.length() > detection_range:
		velocity.x = move_toward(velocity.x, _knockback_velocity.x, move_speed * 4.0 * delta)
		velocity.z = move_toward(velocity.z, _knockback_velocity.z, move_speed * 4.0 * delta)
		move_and_slide()
		return
	_engage(offset, delta)

func _engage(_offset: Vector3, _delta: float) -> void:
	pass

func _on_interrupted() -> void:
	pass

func _register_hit_visuals() -> void:
	_hit_meshes.clear()
	var model := get_node_or_null("CharacterModel") as Node3D
	if model == null:
		for child in get_children():
			if child is MeshInstance3D and child.visible:
				_hit_meshes.append(child)
				break
		return
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var visual := child as MeshInstance3D
		if visual.material_overlay == null:
			_hit_meshes.append(visual)

func _trigger_hit_flash(source: Node) -> Vector3:
	_hit_time = HIT_REACTION_TIME
	_hit_direction = Vector3.BACK
	var away_world := Vector3.ZERO
	var attacker := source as Node3D if source is Node3D else player
	if is_instance_valid(attacker):
		var away := global_position - attacker.global_position
		away.y = 0.0
		if away.length_squared() > 0.0001:
			away_world = away.normalized()
			_hit_direction = global_basis.inverse() * away_world
	if _hit_overlay == null:
		_hit_overlay = StandardMaterial3D.new()
		_hit_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hit_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_overlay.albedo_color = Color(1.0, 0.83, 0.62, 0.80)
	for visual in _hit_meshes:
		if is_instance_valid(visual) and visual.material_overlay == null:
			visual.material_overlay = _hit_overlay
	return away_world

func _update_hit_flash(delta: float) -> float:
	if _hit_time <= 0.0:
		return 0.0
	_hit_time = maxf(0.0, _hit_time - delta)
	if _hit_overlay != null:
		var flash := clampf((_hit_time - HIT_REACTION_TIME + HIT_FLASH_TIME) / HIT_FLASH_TIME, 0.0, 1.0)
		if _hit_overlay.albedo_color.a > 0.0 and is_zero_approx(flash):
			for visual in _hit_meshes:
				if is_instance_valid(visual) and visual.material_overlay == _hit_overlay:
					visual.material_overlay = null
		_hit_overlay.albedo_color = Color(1.0, 0.83, 0.62, flash * 0.80)
	return smoothstep(0.0, 1.0, _hit_time / HIT_REACTION_TIME)

func apply_stun(duration: float, impulse: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	_stun_timer = maxf(_stun_timer, duration)
	if impulse.length_squared() > 0.0001:
		_knockback_velocity = Vector3(impulse.x, 0.0, impulse.z)
	_on_interrupted()

func take_damage(amount: float, source: Node = null, heavy: bool = false) -> void:
	if dead:
		return
	health = maxf(0.0, health - amount)
	var away_world := _trigger_hit_flash(source)
	if heavy:
		apply_stun(0.65, away_world * 4.8)
	health_changed.emit(health, max_health)
	if health <= 0.0:
		dead = true
		died.emit(self)
		queue_free()

func _damage_player(amount: float) -> void:
	if is_instance_valid(player) and player.has_method("take_damage"):
		player.take_damage(roundi(amount), self)

