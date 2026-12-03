extends Area3D
## Terminal interativo da missão. Crie uma Area3D com CollisionShape3D como filho.
## O nó principal chama set_unlocked(true) após derrotar os inimigos e chama
## set_interactor(player) para registrar o personagem que pode apertar "interact".

signal activated
signal availability_changed(available: bool)

@export var interaction_action: StringName = &"interact"
@export var prompt_distance: float = 2.8

var _interactor: Node3D
var _unlocked := false
var _inside := false
var _completed := false


func _ready() -> void:
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func set_interactor(actor: Node3D) -> void:
	_interactor = actor


func set_unlocked(value: bool) -> void:
	_unlocked = value
	_update_availability()


func _process(_delta: float) -> void:
	if _completed or not _unlocked or not _inside or _interactor == null:
		return
	if global_position.distance_to(_interactor.global_position) > prompt_distance:
		return
	if InputMap.has_action(interaction_action) and Input.is_action_just_pressed(interaction_action):
		_completed = true
		availability_changed.emit(false)
		activated.emit()


func _on_body_entered(body: Node3D) -> void:
	if _interactor == null and body.is_in_group("player"):
		_interactor = body
	if body == _interactor:
		_inside = true
		_update_availability()


func _on_body_exited(body: Node3D) -> void:
	if body == _interactor:
		_inside = false
		_update_availability()


func _update_availability() -> void:
	var available := _unlocked and _inside and not _completed
	availability_changed.emit(available)

