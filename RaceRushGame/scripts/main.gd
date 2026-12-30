extends Node3D

const CAR_SCRIPT = preload("res://scripts/player_car.gd")
var car = CAR_SCRIPT.new()
var road_segments: Array[Node3D] = []
var hud: CanvasLayer
var status_label: Label
var speed_label: Label
var progress_bar: ProgressBar
var finish_distance := 1200.0
var distance := 0.0
var racing := false
var level := 1
var coins := 70
var handling := 110
var top_speed := 230
var acceleration := 10
var touch_braking := false
const SAVE_PATH := "user://race_rush.cfg"
var obstacles: Array[Node3D] = []
var obstacle_distances: Array[float] = []
var obstacle_hits: Array[bool] = []

func _ready() -> void:
    _load_progress()
    _make_world()
    _make_track()
    _make_car()
    _make_obstacles()
    _make_hud()
    _show_garage()

func _mat(color: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = _mat(color)
    parent.add_child(node)
    return node

func _make_world() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.72, 0.9)
    env.ambient_light_energy = 0.8
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.2
    add_child(sun)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 5.2, 10)
    camera.rotation_degrees = Vector3(-18, 0, 0)
    camera.current = true
    add_child(camera)

func _make_track() -> void:
    for i in range(8):
        var segment := Node3D.new()
        segment.position.z = -float(i) * 24.0
        add_child(segment)
        _box(segment, Vector3(12, 0.3, 24), Vector3(0, -0.25, 0), Color(0.12, 0.14, 0.18))
        _box(segment, Vector3(0.18, 0.08, 24), Vector3(-5.3, -0.05, 0), Color(1, 0.82, 0.18))
        _box(segment, Vector3(0.18, 0.08, 24), Vector3(5.3, -0.05, 0), Color(1, 0.82, 0.18))
        road_segments.append(segment)
    for i in range(20):
        for side in [-1, 1]:
            _box(self, Vector3(0.5, 1.8, 0.5), Vector3(side * 8.0, 0.8, -float(i) * 10.0), Color(0.12, 0.48, 0.22))

func _make_car() -> void:
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.7, 1.0, 2.8)
    collision.shape = shape
    collision.position = Vector3(0, 0.55, 0)
    car.add_child(collision)
    car.position = Vector3(0, 0.35, 2)
    add_child(car)
    _box(car, Vector3(1.65, 0.55, 2.8), Vector3(0, 0.55, 0), Color(0.02, 0.32, 0.95))
    _box(car, Vector3(1.15, 0.48, 1.25), Vector3(0, 1.02, 0.1), Color(0.05, 0.12, 0.2))
    for x in [-0.82, 0.82]:
        for z in [-0.85, 0.85]:
            _box(car, Vector3(0.28, 0.55, 0.48), Vector3(x, 0.3, z), Color(0.025, 0.025, 0.03))

func _make_obstacles() -> void:
    for i in range(16):
        var obstacle := Node3D.new()
        var lane: float = [-3.0, 0.0, 3.0][i % 3]
        obstacle.position = Vector3(lane, 0, 0)
        _box(obstacle, Vector3(1.8, 1.2, 1.8), Vector3(0, 0.6, 0), Color(1, 0.3, 0.05))
        add_child(obstacle)
        obstacles.append(obstacle)
        obstacle_distances.append(60.0 + i * 70.0)
        obstacle_hits.append(false)
    _update_obstacles()

func _update_obstacles() -> void:
    for i in range(obstacles.size()):
        var obstacle := obstacles[i]
        obstacle.position.z = car.position.z + distance - obstacle_distances[i]
        obstacle.visible = racing and not obstacle_hits[i] and obstacle.position.z > -150.0 and obstacle.position.z < 8.0
        if obstacle.visible and absf(obstacle.position.z - car.position.z) < 2.3 and absf(obstacle.position.x - car.position.x) < 1.7:
            obstacle_hits[i] = true
            obstacle.visible = false
            car.current_speed *= 0.45

func _load_progress() -> void:
    var config := ConfigFile.new()
    if config.load(SAVE_PATH) != OK:
        return
    level = maxi(1, int(config.get_value("progress", "level", 1)))
    coins = maxi(0, int(config.get_value("progress", "coins", 70)))
    handling = maxi(1, int(config.get_value("upgrades", "handling", 110)))
    top_speed = maxi(10, int(config.get_value("upgrades", "top_speed", 230)))
    acceleration = maxi(1, int(config.get_value("upgrades", "acceleration", 10)))

func _save_progress() -> void:
    var config := ConfigFile.new()
    config.set_value("progress", "level", level)
    config.set_value("progress", "coins", coins)
    config.set_value("upgrades", "handling", handling)
    config.set_value("upgrades", "top_speed", top_speed)
    config.set_value("upgrades", "acceleration", acceleration)
    var error := config.save(SAVE_PATH)
    if error != OK:
        push_warning("Could not save race progress: %s" % error)

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var top := ColorRect.new()
    top.color = Color(0.02, 0.05, 0.12, 0.86)
    top.size = Vector2(720, 145)
    hud.add_child(top)
    status_label = Label.new()
    status_label.position = Vector2(24, 18)
    status_label.add_theme_font_size_override("font_size", 28)
    hud.add_child(status_label)
    speed_label = Label.new()
    speed_label.position = Vector2(540, 18)
    speed_label.add_theme_font_size_override("font_size", 26)
    hud.add_child(speed_label)
    progress_bar = ProgressBar.new()
    progress_bar.position = Vector2(180, 92)
    progress_bar.size = Vector2(360, 22)
    progress_bar.max_value = finish_distance
    hud.add_child(progress_bar)
    var brake := Button.new()
    brake.text = "BRAKE"
    brake.position = Vector2(470, 1010)
    brake.size = Vector2(220, 120)
    brake.button_down.connect(_brake_down)
    brake.button_up.connect(_brake_up)
    hud.add_child(brake)
    var banner := ColorRect.new()
    banner.name = "AdMobBannerReservedSlot"
    banner.color = Color(0.04, 0.07, 0.12, 1)
    banner.position = Vector2(0, 1190)
    banner.size = Vector2(720, 90)
    hud.add_child(banner)
    var ad_label := Label.new()
    ad_label.text = "BANNER AD AREA — SDK NOT CONNECTED"
    ad_label.position = Vector2(125, 30)
    ad_label.add_theme_font_size_override("font_size", 18)
    banner.add_child(ad_label)

func _overlay(message: String) -> Control:
    var previous := hud.get_node_or_null("MenuOverlay")
    if previous:
        previous.queue_free()
    var root := Control.new()
    root.name = "MenuOverlay"
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)
    var bg := ColorRect.new()
    bg.color = Color(0.015, 0.04, 0.12, 0.92)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(bg)
    var label := Label.new()
    label.text = message
    label.position = Vector2(45, 245)
    label.size = Vector2(630, 350)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 29)
    root.add_child(label)
    return root

func _button(parent: Control, caption: String, y: float, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.position = Vector2(150, y)
    b.size = Vector2(420, 78)
    b.add_theme_font_size_override("font_size", 25)
    b.pressed.connect(action)
    parent.add_child(b)

func _show_garage() -> void:
    racing = false
    car.driving = false
    for obstacle in obstacles:
        obstacle.visible = false
    status_label.text = "RACE RUSH 3D  |  LEVEL %d" % level
    speed_label.text = "%d COINS" % coins
    var menu := _overlay("GARAGE\n\nHandling: %d    Top Speed: %d    Acc: %d\n\nUpgrade your car and start the next race." % [handling, top_speed, acceleration])
    _button(menu, "START RACE", 650, _start_race)
    _button(menu, "UPGRADE — 50 COINS", 750, _upgrade)
    _button(menu, "MISSIONS / STORE", 850, _show_store)

func _start_race() -> void:
    var menu := hud.get_node_or_null("MenuOverlay")
    if menu:
        menu.queue_free()
    racing = true
    distance = 0.0
    for i in range(road_segments.size()):
        road_segments[i].position.z = -float(i) * 24.0
    obstacle_hits.fill(false)
    car.reset_car()
    car.configure(top_speed, acceleration, handling)
    car.driving = true
    touch_braking = false
    _update_obstacles()
    progress_bar.value = 0
    status_label.text = "LEVEL %d  |  RACE" % level

func _upgrade() -> void:
    if coins >= 50:
        coins -= 50
        handling += 5
        top_speed += 10
        acceleration += 1
        _save_progress()
    _show_garage()

func _show_store() -> void:
    var menu := _overlay("MISSIONS & STORE\n\nDaily reward: 25 coins\nComplete races to earn more coins.\nFull car collection and missions are still in development.")
    _button(menu, "BACK TO GARAGE", 800, _show_garage)

func _finish_race() -> void:
    racing = false
    car.driving = false
    coins += 95
    level += 1
    _save_progress()
    for obstacle in obstacles:
        obstacle.visible = false
    var menu := _overlay("RACE COMPLETE!\n\nREWARD: +95 COINS\nLEVEL UNLOCKED: %d\n\nOptional bonus: +200 coins after a verified rewarded ad." % level)
    _button(menu, "CONTINUE", 700, _show_garage)
    _button(menu, "BONUS AD — NOT CONNECTED", 800, _show_garage)

func _brake_down() -> void:
    touch_braking = true

func _brake_up() -> void:
    touch_braking = false

func _process(delta: float) -> void:
    if not racing:
        return
    car.braking = touch_braking or Input.is_key_pressed(KEY_SPACE)
    var keyboard_steer := Input.get_axis("ui_left", "ui_right")
    if keyboard_steer != 0.0:
        car.steer(keyboard_steer * 5.0)
    distance += car.current_speed * delta
    _update_obstacles()
    progress_bar.value = distance
    speed_label.text = "%d km/h" % int(car.current_speed * 6.05)
    for segment in road_segments:
        segment.position.z += car.current_speed * delta
        if segment.position.z > 24:
            segment.position.z -= 192
    if distance >= finish_distance:
        _finish_race()

func _unhandled_input(event: InputEvent) -> void:
    if not racing:
        return
    if event is InputEventScreenDrag:
        car.steer(event.relative.x)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        car.steer(event.relative.x)
