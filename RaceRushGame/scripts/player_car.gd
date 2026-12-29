extends CharacterBody3D

func _physics_process(_delta: float) -> void:
    velocity = Vector3.ZERO
    move_and_slide()
