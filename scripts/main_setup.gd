extends Node3D

func _ready() -> void:
    if not get_node_or_null("Player"):
        push_warning("Player scene is instantiated by GameController.")

