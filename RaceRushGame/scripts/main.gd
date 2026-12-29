extends Node3D

const CAR_SCRIPT = preload("res://scripts/player_car.gd")

var car: CharacterBody3D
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
var top_speed := 234
var handling := 110
var acceleration := 10

func _ready() -> void:
    _make_world()
    _make_track()
    _make_car()
    _make_hud()
    _show_garage()

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    return material

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color)
    parent.add_child(node)
    return node

func _make_world() -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.72, 0.9)
    environment.ambient_light_energy = 0.8
    world.environment = environment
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
    car = CharacterBody3D.new()
    car.set_script(CAR_SCRIPT)
    car.position = Vector3(0, 0.35, 2)
    add_child(car)
    _box(car, Vector3(1.65, 0.55, 2.8), Vector3(0, 0.55, 0), Color(0.02, 0.32, 0.95))
    _box(car, Vector3(1.15, 0.48, 1.25), Vector3(0, 1.02, 0.1), Color(0.05, 0.12, 0.2))
    for x in [-0.82, 0.82]:
        for z in [-0.85, 0.85]:
            _box(car, Vector3(0.28, 0.55, 0.48), Vector3(x, 0.3, z), Color(0.025, 0.025, 0.03))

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

    var banner_slot := ColorRect.new()
    banner_slot.name = "AdMobBannerReservedSlot"
    banner_slot.color = Color(0.04, 0.07, 0.12, 1)
    banner_slot.position = Vector2(0, 1190)
    banner_slot.size = Vector2(720, 90)
    hud.add_child(banner_slot)

    var ad_label := Label.new()
    ad_label.text = "BANNER AD AREA — SDK NOT CONNECTED"
    ad_label.position = Vector2(125, 30)
    ad_label.add_theme_font_size_override("font_size", 18)
    banner_slot.add_child(ad_label)

func _make_overlay(message: String) -> Control:
    var previous := hud.get_node_or_null("MenuOverlay")
    if previous:
        previous.queue_free()

    var root := Control.new()
    root.name = "MenuOverlay"
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)

    var background := ColorRect.new()
    background.color = Color(0.015, 0.04, 0.12, 0.92)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_child(background)

    var label := Label.new()
    label.text = message
    label.position = Vector2(45, 245)
    label.size = Vector2(630, 350)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 29)
    root.add_child(label)
    return root

func _add_button(parent: Control, caption: String, y: float, action: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.position = Vector2(150, y)
    button.size = Vector2(420, 78)
    button.add_theme_font_size_override("font_size", 25)
    button.pressed.connect(action)
    parent.add_child(button)

func _show_garage() -> void:
    racing = false
    status_label.text = "RACE RUSH 3D  |  LEVEL %d" % level
    speed_label.text = "%d COINS" % coins
    var menu := _make_overlay("GARAGE\n\nHandling: %d       Top Speed: %d       Acc: %d\n\nUpgrade your car and start the next race." % [handling, top_speed, acceleration])
    _add_button(menu, "START RACE", 650, _start_race)
    _add_button(menu, "UPGRADE — 50 COINS", 750, _upgrade)
    _add_button(menu, "MISSIONS / STORE", 850, _show_store)

func _start_race() -> void:
    var menu := hud.get_node_or_null("MenuOverlay")
    if menu:
        menu.queue_free()
    racing = true
    distance = 0
    car.position = Vector3(0, 0.35, 2)
    status_label.text = "LEVEL %d  |  RACE" % level

func _upgrade() -> void:
    if coins >= 50:
        coins -= 50
        handling += 5
        acceleration += 1
    _show_garage()

func _show_store() -> void:
    var menu := _make_overlay("MISSIONS & STORE\n\nDaily reward: 25 coins\nComplete races to earn more coins.\nCar collection and missions are being built.")
    _add_button(menu, "BACK TO GARAGE", 800, _show_garage)

func _finish_race() -> void:
    racing = false
    coins += 95
    level += 1
    var menu := _make_overlay("RACE COMPLETE!\n\nREWARD: +95 COINS\nLEVEL UNLOCKED: %d\n\nOptional bonus reward: +200 coins for a completed rewarded ad." % level)
    _add_button(menu, "CONTINUE", 700, _show_garage)
    _add_button(menu, "BONUS AD — TEST PLACEHOLDER", 800, _claim_test_reward)

func _claim_test_reward() -> void:
    coins += 200
    _show_garage()

func _process(delta: float) -> void:
    if not racing:
        return
    distance += 38.0 * delta
    progress_bar.value = distance
    speed_label.text = "%d km/h" % int(190 + sin(Time.get_ticks_msec() / 400.0) * 35)
    for segment in road_segments:
        segment.position.z += 38.0 * delta
        if segment.position.z > 24:
            segment.position.z -= 192
    if distance >= finish_distance:
        _finish_race()

func _unhandled_input(event: InputEvent) -> void:
    if not racing:
        return
    if event is InputEventScreenDrag:
        car.position.x = clamp(car.position.x + event.relative.x * 0.012, -4.2, 4.2)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        car.position.x = clamp(car.position.x + event.relative.x * 0.012, -4.2, 4.2)
