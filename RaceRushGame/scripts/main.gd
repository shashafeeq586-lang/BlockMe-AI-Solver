extends Node3D

const CAR_SCRIPT = preload("res://scripts/player_car.gd")
const SAVE_PATH := "user://race_rush.cfg"
const ROAD_LENGTH := 192.0
var car: CharacterBody3D
var road_segments: Array[Node3D] = []
var hazards: Array[Node3D] = []
var hazard_z: Array[float] = []
var hazard_lane: Array[float] = []
var hazard_kind: Array[int] = []
var hazard_done: Array[bool] = []
var pickups: Array[Node3D] = []
var pickup_z: Array[float] = []
var pickup_lane: Array[float] = []
var hud: CanvasLayer
var menu_layer: Control
var title_label: Label
var speed_label: Label
var distance_bar: ProgressBar
var coins_label: Label
var distance := 0.0
var race_length := 1400.0
var coins := 70
var level := 1
var best_distance := 0.0
var selected_car := 0
var handling := 110.0
var top_speed := 230.0
var acceleration := 10.0
var racing := false
var paused := false
var braking := false
var health := 3
var score := 0
var city_nodes: Array[Node3D] = []
var car_colors := [Color(0.02,0.42,1.0), Color(0.95,0.08,0.32), Color(0.04,0.85,0.62), Color(0.95,0.62,0.04)]

func _ready() -> void:
    _load_save()
    _build_world()
    _build_track()
    _build_car()
    _build_hazards()
    _build_pickups()
    _build_hud()
    _show_garage()

func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    if glow > 0.0:
        m.emission_enabled = true
        m.emission = color
        m.emission_energy_multiplier = glow
    return m

func _mesh_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color, glow)
    parent.add_child(node)
    return node

func _mesh_cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    var node := MeshInstance3D.new()
    node.mesh = mesh
    node.position = pos
    node.material_override = _material(color, glow)
    parent.add_child(node)
    return node

func _build_world() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.012, 0.018, 0.075)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.34, 0.42, 0.75)
    env.ambient_light_energy = 0.85
    env_node.environment = env
    add_child(env_node)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 1.0
    add_child(sun)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 6.3, 12.5)
    camera.rotation_degrees = Vector3(-22, 0, 0)
    camera.current = true
    add_child(camera)
    var fill := OmniLight3D.new()
    fill.position = Vector3(0, 8, 1)
    fill.light_color = Color(0.12, 0.35, 1.0)
    fill.omni_range = 35
    fill.light_energy = 1.8
    add_child(fill)
    # Procedural neon skyline, repeated on both sides of the highway.
    for i in range(26):
        for side in [-1.0, 1.0]:
            var building := Node3D.new()
            building.position = Vector3(side * (9.0 + float(i % 4) * 1.5), 0, -float(i) * 12.0 - 5.0)
            add_child(building)
            var h := 5.0 + float((i * 7) % 10)
            var w := 2.8 + float(i % 3)
            _mesh_box(building, Vector3(w, h, 5.0), Vector3(0,h/2.0,0), Color(0.025,0.035,0.11))
            var neon := Color(0.05,0.75,1.0) if i % 2 == 0 else Color(1.0,0.08,0.55)
            for floor_i in range(1, int(h)):
                _mesh_box(building, Vector3(w*0.72,0.07,0.06), Vector3(0,float(floor_i),2.54), neon, 1.6)

func _build_track() -> void:
    for i in range(8):
        var seg := Node3D.new()
        seg.position.z = -float(i) * 24.0
        add_child(seg)
        _mesh_box(seg, Vector3(12,0.35,24), Vector3(0,-0.25,0), Color(0.035,0.045,0.085))
        for x in [-5.5,5.5]:
            _mesh_box(seg, Vector3(0.16,0.12,24), Vector3(x,-0.02,0), Color(0.0,0.82,1.0), 2.2)
        for z in [-8.0,0.0,8.0]:
            _mesh_box(seg, Vector3(0.07,0.025,3.0), Vector3(0,-0.045,z), Color(0.55,0.65,0.8))
        road_segments.append(seg)
    # Neon jump ramps and loop landmarks beside the racing line.
    for i in range(4):
        var ramp := Node3D.new()
        ramp.position = Vector3(7.3,0,-55.0-float(i)*90.0)
        ramp.rotation.z = -0.22
        add_child(ramp)
        _mesh_box(ramp, Vector3(3.2,0.35,8.0), Vector3(0,0.65,0), Color(0.02,0.65,0.95), 1.8)
        _mesh_box(ramp, Vector3(3.4,0.12,0.3), Vector3(0,0.9,-3.7), Color(1.0,0.08,0.55), 2.0)
        var loop := MeshInstance3D.new()
        var torus := TorusMesh.new()
        torus.inner_radius = 2.4
        torus.outer_radius = 2.65
        loop.mesh = torus
        loop.position = Vector3(-8.0,3.0,-95.0-float(i)*150.0)
        loop.material_override = _material(Color(0.85,0.05,0.95),2.5)
        add_child(loop)

func _build_car() -> void:
    car = CAR_SCRIPT.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.7,1.0,2.8)
    var collision := CollisionShape3D.new()
    collision.shape = shape
    collision.position.y = 0.55
    car.add_child(collision)
    car.position = Vector3(0,0.35,2)
    add_child(car)
    _draw_car()

func _draw_car() -> void:
    for child in car.get_children():
        if child is MeshInstance3D:
            child.queue_free()
    var body_color: Color = car_colors[selected_car]
    _mesh_box(car,Vector3(1.75,0.52,2.9),Vector3(0,0.55,0),body_color,0.35)
    _mesh_box(car,Vector3(1.18,0.5,1.35),Vector3(0,1.0,0.12),Color(0.015,0.07,0.13))
    _mesh_box(car,Vector3(1.82,0.09,0.16),Vector3(0,0.7,-1.4),Color(0.0,0.9,1.0),2.0)
    for x in [-0.88,0.88]:
        for z in [-0.92,0.92]:
            _mesh_cylinder(car,0.31,0.22,Vector3(x,0.3,z),Color(0.012,0.014,0.025))
    for x in [-0.55,0.55]:
        _mesh_box(car,Vector3(0.28,0.16,0.08),Vector3(x,0.62,1.48),Color(1.0,0.06,0.04),2.0)

func _build_hazards() -> void:
    for i in range(18):
        var h := Node3D.new()
        var lane := [-3.2,0.0,3.2][i%3]
        h.position = Vector3(lane,0,0)
        add_child(h)
        var kind := i%3
        if kind == 0:
            _mesh_box(h,Vector3(1.9,1.25,2.0),Vector3(0,0.63,0),Color(1.0,0.18,0.045),1.1)
        elif kind == 1:
            _mesh_box(h,Vector3(1.7,1.15,3.0),Vector3(0,0.65,0),Color(0.8,0.04,0.32),0.8)
            _mesh_box(h,Vector3(1.25,0.5,1.2),Vector3(0,1.35,-0.1),Color(0.02,0.07,0.12))
        else:
            _mesh_box(h,Vector3(2.0,0.25,2.0),Vector3(0,0.18,0),Color(1.0,0.72,0.02),1.4)
        hazards.append(h)
        hazard_z.append(65.0+float(i)*73.0)
        hazard_lane.append(lane)
        hazard_kind.append(kind)
        hazard_done.append(false)

func _build_pickups() -> void:
    for i in range(42):
        var p := Node3D.new()
        var lane := [-3.2,0.0,3.2][i%3]
        p.position = Vector3(lane,1.2,0)
        add_child(p)
        _mesh_cylinder(p,0.42,0.12,Vector3.ZERO,Color(1.0,0.72,0.04),2.5)
        pickups.append(p)
        pickup_z.append(35.0+float(i)*29.0)
        pickup_lane.append(lane)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.color = Color(0.008,0.018,0.07,0.88)
    panel.size = Vector2(720,130)
    hud.add_child(panel)
    title_label = Label.new()
    title_label.position = Vector2(22,14)
    title_label.add_theme_font_size_override("font_size",25)
    hud.add_child(title_label)
    speed_label = Label.new()
    speed_label.position = Vector2(515,14)
    speed_label.add_theme_font_size_override("font_size",23)
    hud.add_child(speed_label)
    coins_label = Label.new()
    coins_label.position = Vector2(22,65)
    coins_label.add_theme_font_size_override("font_size",22)
    hud.add_child(coins_label)
    distance_bar = ProgressBar.new()
    distance_bar.position = Vector2(205,82)
    distance_bar.size = Vector2(310,20)
    distance_bar.max_value = race_length
    hud.add_child(distance_bar)
    var brake := Button.new()
    brake.text = "BRAKE"
    brake.position = Vector2(490,1010)
    brake.size = Vector2(205,125)
    brake.button_down.connect(func(): braking = true)
    brake.button_up.connect(func(): braking = false)
    hud.add_child(brake)
    var pause_btn := Button.new()
    pause_btn.text = "Ⅱ"
    pause_btn.position = Vector2(620,145)
    pause_btn.size = Vector2(75,70)
    pause_btn.pressed.connect(_pause_game)
    hud.add_child(pause_btn)
    var left_btn := Button.new()
    left_btn.text = "◀"
    left_btn.position = Vector2(22,1010)
    left_btn.size = Vector2(135,125)
    left_btn.button_down.connect(func(): car.steer(-2.2))
    hud.add_child(left_btn)
    var right_btn := Button.new()
    right_btn.text = "▶"
    right_btn.position = Vector2(165,1010)
    right_btn.size = Vector2(135,125)
    right_btn.button_down.connect(func(): car.steer(2.2))
    hud.add_child(right_btn)
    var ad_slot := ColorRect.new()
    ad_slot.color = Color(0.025,0.04,0.08)
    ad_slot.position = Vector2(0,1190)
    ad_slot.size = Vector2(720,90)
    hud.add_child(ad_slot)
    var ad_text := Label.new()
    ad_text.text = "AD SPACE (AD NETWORK NOT CONNECTED)"
    ad_text.position = Vector2(155,30)
    ad_slot.add_child(ad_text)

func _make_menu(message: String) -> Control:
    if is_instance_valid(menu_layer):
        menu_layer.queue_free()
    menu_layer = Control.new()
    menu_layer.name = "MenuOverlay"
    menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(menu_layer)
    var bg := ColorRect.new()
    bg.color = Color(0.008,0.018,0.075,0.94)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    var heading := Label.new()
    heading.text = message
    heading.position = Vector2(35,190)
    heading.size = Vector2(650,390)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",28)
    menu_layer.add_child(heading)
    return menu_layer

func _add_button(parent: Control, caption: String, y: float, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.position = Vector2(125,y)
    b.size = Vector2(470,70)
    b.add_theme_font_size_override("font_size",23)
    b.pressed.connect(action)
    parent.add_child(b)

func _show_garage() -> void:
    racing = false
    paused = false
    car.driving = false
    _set_hazards_visible(false)
    title_label.text = "RACE RUSH 3D  |  GARAGE"
    speed_label.text = "BEST %dm" % int(best_distance)
    coins_label.text = "COINS: %d" % coins
    var menu := _make_menu("NEON CITY GARAGE\n\nCAR %d / 4\nHandling %.0f   Speed %.0f   Acceleration %.0f\n\nChoose your ride, upgrade it, then race!" % [selected_car+1,handling,top_speed,acceleration])
    _add_button(menu,"START RACE",625,_start_race)
    _add_button(menu,"CHANGE CAR",705,_change_car)
    _add_button(menu,"UPGRADE (50 COINS)",785,_upgrade)
    _add_button(menu,"MISSIONS / DAILY REWARD",865,_daily_reward)

func _change_car() -> void:
    selected_car = (selected_car+1)%car_colors.size()
    _draw_car()
    _show_garage()

func _upgrade() -> void:
    if coins >= 50:
        coins -= 50
        handling += 8
        top_speed += 12
        acceleration += 1
        _save_game()
    _show_garage()

func _daily_reward() -> void:
    coins += 25
    _save_game()
    _show_garage()

func _start_race() -> void:
    if is_instance_valid(menu_layer):
        menu_layer.queue_free()
    racing = true
    paused = false
    distance = 0.0
    score = 0
    health = 3
    braking = false
    for i in range(road_segments.size()):
        road_segments[i].position.z = -float(i)*24.0
    hazard_done.fill(false)
    car.reset_car()
    car.configure(top_speed,acceleration,handling)
    car.driving = true
    _set_hazards_visible(true)
    _update_world_items()
    distance_bar.value = 0
    title_label.text = "LEVEL %d   |   3 LIVES" % level

func _pause_game() -> void:
    if not racing:
        return
    paused = not paused
    car.driving = not paused
    if paused:
        var menu := _make_menu("RACE PAUSED")
        _add_button(menu,"RESUME",650,_pause_game)
        _add_button(menu,"RESTART",735,_start_race)
        _add_button(menu,"QUIT TO GARAGE",820,_show_garage)
    else:
        if is_instance_valid(menu_layer):
            menu_layer.queue_free()

func _set_hazards_visible(show_items: bool) -> void:
    for h in hazards:
        h.visible = show_items

func _update_world_items() -> void:
    for i in range(hazards.size()):
        var h := hazards[i]
        h.position.z = car.position.z + distance - hazard_z[i]
        h.visible = racing and not hazard_done[i] and h.position.z > -170.0 and h.position.z < 9.0
        if h.visible and absf(h.position.z-car.position.z)<2.0 and absf(h.position.x-car.position.x)<1.65:
            hazard_done[i] = true
            h.visible = false
            health -= 1
            car.current_speed *= 0.35
            if health <= 0:
                _game_over()
                return
    for i in range(pickups.size()):
        var p := pickups[i]
        p.position.z = car.position.z + distance - pickup_z[i]
        p.visible = racing and p.position.z > -150.0 and p.position.z < 8.0
        p.rotation.y += 0.035
        if p.visible and absf(p.position.z-car.position.z)<2.0 and absf(p.position.x-car.position.x)<1.5:
            p.visible = false
            coins += 1
            score += 100

func _game_over() -> void:
    racing = false
    car.driving = false
    best_distance = maxf(best_distance,distance)
    _save_game()
    var menu := _make_menu("RACE OVER\n\nDISTANCE: %dm\nSCORE: %d\nCOINS: %d\n\nUpgrade your car and try again!" % [int(distance),score,coins])
    _add_button(menu,"RETRY",700,_start_race)
    _add_button(menu,"GARAGE",790,_show_garage)

func _finish_race() -> void:
    racing = false
    car.driving = false
    coins += 100
    level += 1
    best_distance = maxf(best_distance,distance)
    _save_game()
    var menu := _make_menu("RACE COMPLETE!\n\nDISTANCE: %dm\nSCORE: %d\nREWARD: +100 COINS\nLEVEL UNLOCKED: %d" % [int(distance),score,level])
    _add_button(menu,"CONTINUE TO GARAGE",740,_show_garage)

func _load_save() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(SAVE_PATH) != OK:
        return
    coins = int(cfg.get_value("save","coins",70))
    level = int(cfg.get_value("save","level",1))
    best_distance = float(cfg.get_value("save","best",0.0))
    selected_car = int(cfg.get_value("save","car",0))%4
    handling = float(cfg.get_value("upgrade","handling",110.0))
    top_speed = float(cfg.get_value("upgrade","speed",230.0))
    acceleration = float(cfg.get_value("upgrade","acceleration",10.0))

func _save_game() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("save","coins",coins)
    cfg.set_value("save","level",level)
    cfg.set_value("save","best",best_distance)
    cfg.set_value("save","car",selected_car)
    cfg.set_value("upgrade","handling",handling)
    cfg.set_value("upgrade","speed",top_speed)
    cfg.set_value("upgrade","acceleration",acceleration)
    var err := cfg.save(SAVE_PATH)
    if err != OK:
        push_warning("Save failed: %s" % err)

func _process(delta: float) -> void:
    if not racing or paused:
        return
    car.braking = braking or Input.is_key_pressed(KEY_SPACE)
    distance += car.current_speed*delta
    for seg in road_segments:
        seg.position.z += car.current_speed*delta
        if seg.position.z > 24.0:
            seg.position.z -= ROAD_LENGTH
    _update_world_items()
    distance_bar.value = distance
    speed_label.text = "%d km/h" % int(car.current_speed*6.0)
    coins_label.text = "COINS %d   SCORE %d   LIVES %d" % [coins,score,health]
    if distance >= race_length:
        _finish_race()

func _unhandled_input(event: InputEvent) -> void:
    if not racing or paused:
        return
    if event is InputEventScreenDrag:
        car.steer(event.relative.x)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
        car.steer(event.relative.x)
    elif event is InputEventKey and event.pressed:
        if event.keycode == KEY_LEFT:
            car.steer(-2.0)
        elif event.keycode == KEY_RIGHT:
            car.steer(2.0)
