extends CharacterBody3D

var max_speed := 38.0
var acceleration_rate := 10.0
var handling := 110.0
var current_speed := 0.0
var target_x := 0.0
var driving := false
var braking := false

func configure(speed_stat: float, acceleration_stat: float, handling_stat: float) -> void:
    max_speed = maxf(10.0, speed_stat * 0.2)
    acceleration_rate = maxf(1.0, acceleration_stat)
    handling = handling_stat

func reset_car() -> void:
    current_speed = 0.0
    target_x = 0.0
    braking = false
    driving = false
    velocity = Vector3.ZERO
    position = Vector3(0, 0.35, 2)
    rotation = Vector3.ZERO

func steer(relative_x: float) -> void:
    target_x = clampf(target_x + relative_x * 0.012, -4.2, 4.2)

func _physics_process(delta: float) -> void:
    if not driving:
        velocity = Vector3.ZERO
        return
    var desired_speed := 0.0 if braking else max_speed
    current_speed = move_toward(current_speed, desired_speed, acceleration_rate * (2.5 if braking else 1.0) * delta)
    var steer_speed := (target_x - position.x) * handling * 0.12
    velocity = Vector3(steer_speed, 0, 0)
    move_and_slide()
    position.x = clampf(position.x, -4.2, 4.2)
    rotation.z = lerpf(rotation.z, -velocity.x * 0.025, 5.0 * delta)
