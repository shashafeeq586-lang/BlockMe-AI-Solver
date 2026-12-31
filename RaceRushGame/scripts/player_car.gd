extends CharacterBody3D

var max_speed := 46.0
var acceleration_rate := 10.0
var handling := 110.0
var current_speed := 0.0
var target_x := 0.0
var driving := false
var braking := false
var boosting := false
var steering_visual := 0.0
var stunt_time := 0.0
var stunt_duration := 1.35
var stunt_is_loop := false
var stunt_start_y := 0.35
var stunt_start_z := 2.0
var stunt_radius := 3.4

func configure(speed_stat: float, acceleration_stat: float, handling_stat: float) -> void:
    max_speed = clampf(speed_stat * 0.2, 20.0, 62.0)
    acceleration_rate = clampf(acceleration_stat, 3.0, 28.0)
    handling = clampf(handling_stat, 60.0, 220.0)

func reset_car() -> void:
    current_speed = 0.0
    target_x = 0.0
    steering_visual = 0.0
    braking = false
    boosting = false
    stunt_time = 0.0
    driving = false
    velocity = Vector3.ZERO
    position = Vector3(0, 0.35, 2)
    rotation = Vector3.ZERO

func steer(amount: float) -> void:
    target_x = clampf(target_x + amount * 0.012, -4.35, 4.35)
    steering_visual = clampf(amount, -8.0, 8.0)

func start_stunt(is_loop: bool) -> void:
    if not driving or stunt_time > 0.0:
        return
    stunt_time = 0.0001
    stunt_duration = 1.55 if is_loop else 1.05
    stunt_is_loop = is_loop
    stunt_start_y = position.y
    stunt_start_z = position.z

func _physics_process(delta: float) -> void:
    if not driving:
        velocity = Vector3.ZERO
        return
    var desired_speed := 0.0 if braking else max_speed * (1.35 if boosting else 1.0)
    var rate := acceleration_rate * (0.7 if braking else (3.0 if boosting else 1.0))
    current_speed = move_toward(current_speed, desired_speed, rate * delta)
    if stunt_time > 0.0:
        stunt_time += delta
        var progress := clampf(stunt_time / stunt_duration,0.0,1.0)
        if stunt_is_loop:
            var angle := progress*TAU
            position.y = stunt_start_y + stunt_radius*(1.0-cos(angle))
            position.z = stunt_start_z - stunt_radius*sin(angle)
            rotation.x = angle
        else:
            position.y = stunt_start_y + sin(progress*PI)*5.2
            rotation.x = lerpf(rotation.x,0.0,delta*2.0)
        if progress >= 1.0:
            stunt_time = 0.0
            position.y = 0.35
            position.z = 2.0
            rotation.x = 0.0
    else:
        position.y = move_toward(position.y,0.35,delta*8.0)
    var error_x := target_x - position.x
    var lateral_speed := clampf(error_x * handling * 0.12, -handling * 0.045, handling * 0.045)
    velocity = Vector3(lateral_speed, 0.0, 0.0)
    move_and_slide()
    position.x = clampf(position.x, -4.35, 4.35)
    var desired_roll := clampf(-lateral_speed * 0.025, -0.16, 0.16)
    rotation.z = lerpf(rotation.z, desired_roll, minf(1.0, 5.0 * delta))
    steering_visual = move_toward(steering_visual, 0.0, 20.0 * delta)
