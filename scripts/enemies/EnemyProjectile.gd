extends Area3D

@export var lifetime: float = 4.0
var direction: Vector3 = Vector3.FORWARD
var damage: float = 7.0
var speed: float = 8.5
var source: Node
var _lifetime_remaining: float

func launch(flight_direction: Vector3, hit_damage: float, flight_speed: float, owner_node: Node = null) -> void:
	direction = flight_direction.normalized()
	damage = hit_damage
	speed = flight_speed
	source = owner_node
	look_at(global_position + direction, Vector3.UP)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_lifetime_remaining = lifetime

func _physics_process(delta: float) -> void:
	_lifetime_remaining -= delta
	if _lifetime_remaining <= 0.0 or is_queued_for_deletion():
		queue_free()
		return

	var next_position := global_position + direction * speed * delta
	# Sweep the path to catch narrow obstacles and moving characters.
	var ray := PhysicsRayQueryParameters3D.create(global_position, next_position, collision_mask)
	ray.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		_on_body_entered(hit["collider"] as Node3D)
		return
	global_position = next_position

func _on_body_entered(body: Node3D) -> void:
	if is_queued_for_deletion() or (is_instance_valid(source) and body == source):
		return
	if body != null and body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(roundi(damage), source if is_instance_valid(source) else null)
	queue_free()

