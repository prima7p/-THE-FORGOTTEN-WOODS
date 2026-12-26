extends Node

func _ready() -> void:
	call_deferred("_boot")

func _boot() -> void:
	GameManager.go_to_main_menu()
