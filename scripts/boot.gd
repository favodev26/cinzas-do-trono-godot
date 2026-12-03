extends Node
func _ready() -> void:
	CampaignState.restore()
	get_tree().call_deferred("change_scene_to_file", ["res://scenes/Main.tscn","res://scenes/Cathedral.tscn","res://scenes/Finale.tscn"][CampaignState.chapter-1])

