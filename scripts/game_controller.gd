extends Node3D

const PLAYER_SCENE: PackedScene = preload("res://scenes/Player.tscn")
const RAIDER_SCRIPT := preload("res://scripts/enemies/ScrapRaider.gd")
const CROSSBOW_SCRIPT := preload("res://scripts/enemies/CrownCrossbow.gd")
const ABBOT_SCRIPT := preload("res://scripts/enemies/CopperAbbot.gd")
const HUD_SCRIPT := preload("res://scripts/mission/MissionHUD.gd")
const TERMINAL_SCRIPT := preload("res://scripts/mission/ElevatorTerminal.gd")
const ARENA_SCRIPT := preload("res://scripts/arena_builder.gd")
const CATHEDRAL_SCRIPT := preload("res://scripts/cathedral_builder.gd")
const CONTACT_SHADER := preload("res://assets/contact_shadow.gdshader")
const CAMERA_SCRIPT := preload("res://scripts/third_person_camera.gd")
const CampaignState := preload("res://scripts/campaign_state.gd")
const NARA_MODEL := "res://assets/characters/nara/nara.glb"
const RAIDER_MODEL := "res://assets/characters/raider/raider.glb"
const CROSSBOW_MODEL := "res://assets/characters/crossbow/crossbow.glb"
const SWING_SOUND := preload("res://assets/audio/espada.wav")
const IMPACT_SOUND := preload("res://assets/audio/acerto.wav")
const DODGE_SOUND := preload("res://assets/audio/esquiva.wav")
const BOLT_SOUND := preload("res://assets/audio/virote.wav")
const ROOSTER_THRONE:=preload("res://scripts/story/trono_pinhao.gd")
var royal_seat:Node3D

var _player: CharacterBody3D
var _hud: CanvasLayer
var _terminal: Area3D
var _elevator_marker: Label3D
var _valley_exit: Label3D
var _practice_enemy: Node3D
var _practice_hint: Label3D
var _used_light := false
var _used_dodge := false
var _remaining_enemies := 0
@export var finale := false
var wave := 0
@export var cathedral := false
var _seals: Array[Node3D] = []
var _archive_ready := false
var _boss_spawned := false
var _boss_defeated := false
var _boss_node: CharacterBody3D
var _boss_summons: Array[Node] = []

func _ready() -> void:
    _configure_inputs()
    var arena := Node3D.new()
    arena.name = "Arena"
    arena.set_script(CATHEDRAL_SCRIPT if cathedral else ARENA_SCRIPT)
    if finale:
        arena.set("reactor", true)
    add_child(arena)
    _player = PLAYER_SCENE.instantiate() as CharacterBody3D
    _player.name = "Player"
    _player.position = Vector3(0, 0.05, 5.5)
    _attach_model(_player, NARA_MODEL, _player.get_node("Visual") as Node3D)
    add_child(_player)
    _player.connect("died", _on_player_died)
    _player.connect("enemy_hit", _on_enemy_hit)
    _player.connect("attack_started", _play_sound.bind(SWING_SOUND, -7.0))
    _player.connect("heavy_attack_started", _play_sound.bind(SWING_SOUND, -4.0, 0.74))
    _player.connect("dodge_started", _play_sound.bind(DODGE_SOUND, -8.0))
    _player.connect("bolt_fired", _play_sound.bind(BOLT_SOUND, -7.0, 1.18))
    _player.connect("resonance_cast", _on_resonance_cast)
    _install_camera()
    _build_terminal()
    if cathedral:
        _place_seal(Vector3(-4.8,0,3.3))
        _place_seal(Vector3(4.6,0,0.8))
        _place_seal(Vector3(-2.7,0,-4.65))
    if finale:
        _special("mara","Mara",Vector3(0,0,-4))
        if CampaignState.fair_campaign():
            royal_seat=ROOSTER_THRONE.new()
            royal_seat.position=Vector3(0,0,-7)
            add_child(royal_seat)
            royal_seat.rescued.connect(_choose_crown)
        else:
            var core := preload("res://scripts/reactor_core.gd").new()
            core.position = Vector3(0,0,-7)
            add_child(core)
    elif cathedral:
        _special("monk","Monge do relé",Vector3(-3,0,-2))
        _special("knight","Cavaleiro do véu",Vector3(3,0,-4))
    else:
        _spawn_enemy(RAIDER_SCRIPT,Vector3(-3,0,-2),"Saqueador de sucata")
        _remaining_enemies = 1
    _hud = HUD_SCRIPT.new()
    _hud.set("cathedral", cathedral)
    _hud.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(_hud)
    _hud.add_minimap(arena,_terminal,_seals)
    _hud.start_requested.connect(_start)
    _hud.restart_requested.connect(_restart)
    _hud.restart_campaign_requested.connect(_restart_campaign)
    _hud.continue_requested.connect(_enter_cathedral)
    _hud.choice_selected.connect(_on_map_choice_selected)
    _update_objective()
    _hud.set_enemies_remaining(_remaining_enemies)
    _terminal.set_interactor(_player)
    _terminal.activated.connect(_on_terminal_activated)
    _terminal.availability_changed.connect(_hud.set_terminal_available)
    get_tree().paused = true
    apply_rewards()
    if cathedral or finale:
        _valley_exit = _make_marker("Vale da Fundição  [E]", Color.WHEAT, 32)
        _valley_exit.position = Vector3(0, 1.35, 8)
        add_child(_valley_exit)
    if not finale and not CampaignState.valley.has("seed"):
        var jobs := preload("res://scripts/side_jobs.gd").new()
        add_child(jobs)
        jobs.tracker_changed.connect(_hud.set_side_tracker)
        jobs.setup(_player,2 if cathedral else 1)
    _player.prepare_sword_draw()
    _hud.show_intro()
    if CampaignState.fair_campaign():_hud.set_side_tracker("Traga Pinhão de volta à feira")
    if finale:
        _hud.reactor_intro(CampaignState.map_choice)
        if not CampaignState.ending.is_empty():
            _hud.hide()
            _epilogue(CampaignState.ending)

func _configure_inputs() -> void:
    _bind_key("move_left", KEY_A)
    _bind_key("move_left", KEY_LEFT)
    _bind_key("move_right", KEY_D)
    _bind_key("move_right", KEY_RIGHT)
    _bind_key("move_forward", KEY_W)
    _bind_key("move_forward", KEY_UP)
    _bind_key("move_back", KEY_S)
    _bind_key("move_back", KEY_DOWN)
    _bind_key("walk", KEY_SHIFT)
    _bind_key("dodge", KEY_CTRL)
    _bind_key("jump", KEY_SPACE)
    _bind_key("attack", KEY_J)
    _bind_key("heavy_attack", KEY_K)
    _bind_key("crossbow", KEY_Q)
    _bind_key("resonance", KEY_R)
    _bind_key("interact", KEY_E)
    _bind_mouse("attack_mouse", MOUSE_BUTTON_LEFT)
    _bind_mouse("heavy_attack_mouse", MOUSE_BUTTON_RIGHT)

func _bind_mouse(action: StringName, button: MouseButton) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var click := InputEventMouseButton.new()
    click.button_index = button
    if not InputMap.action_has_event(action, click):
        InputMap.action_add_event(action, click)

func _bind_key(action: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    if not InputMap.action_has_event(action, event):
        InputMap.action_add_event(action, event)

func _build_terminal() -> void:
    _terminal = TERMINAL_SCRIPT.new() as Area3D
    _terminal.name = "ElevatorTerminal"
    _terminal.position = Vector3(0, 0.2, -7.0)
    _terminal.collision_layer = 0
    _terminal.collision_mask = 2
    var collider := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 1.5
    shape.height = 2.0
    collider.shape = shape
    collider.position.y = 1.0
    _terminal.add_child(collider)
    add_child(_terminal)
    var terminal_name := "NÚCLEO" if finale else ("ARQUIVO" if cathedral else "ELEVADOR")
    if CampaignState.fair_campaign():terminal_name="PINHÃO" if finale else "GUICHÊ DE PASSES"
    _elevator_marker = _make_marker(terminal_name, Color("69f0df"), 42)
    _elevator_marker.position.y = 1.85
    _elevator_marker.hide()
    _terminal.add_child(_elevator_marker)

func _spawn_enemy(script: Script, at: Vector3, display_name: String, practice := true) -> CharacterBody3D:
    var enemy := CharacterBody3D.new()
    enemy.name = display_name
    enemy.set_script(script)
    enemy.position = at
    enemy.collision_layer = 4
    enemy.collision_mask = 1 | 2 | 4
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.48 if script == RAIDER_SCRIPT else 0.38
    capsule.height = 1.65
    mesh.mesh = capsule
    mesh.position.y = 0.82
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("b96348") if script == RAIDER_SCRIPT else Color("718ba2")
    mat.metallic = 0.35
    mesh.material_override = mat
    enemy.add_child(mesh)
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = capsule.radius
    shape.height = capsule.height
    shape_node.shape = shape
    shape_node.position.y = 0.82
    enemy.add_child(shape_node)
    _attach_model(enemy, RAIDER_MODEL if script == RAIDER_SCRIPT else CROSSBOW_MODEL, mesh)
    var enemy_health := _make_marker("", Color("ffc996"), 38)
    enemy_health.position.y = 2.2
    enemy.add_child(enemy_health)
    enemy.connect("health_changed", _update_enemy_health.bind(enemy_health))
    enemy.connect("died", _on_enemy_removed)
    if enemy.has_signal("bolt_fired"):
        enemy.connect("bolt_fired", _play_sound.bind(BOLT_SOUND, -8.0))
    add_child(enemy)
    if practice and script == RAIDER_SCRIPT and not cathedral and not finale:
        _practice_enemy = enemy
        _practice_hint = _make_marker("", Color("fff0bf"), 36)
        _practice_hint.position.y = 2.7
        enemy.add_child(_practice_hint)
        _practice_hint.hide()
        _player.attack_started.connect(func(): _used_light = true)
        _player.dodge_started.connect(func(): _used_dodge = true)
    _update_enemy_health(enemy.get("health"), enemy.get("max_health"), enemy_health)

    return enemy

func _make_marker(caption: String, color: Color, font_size: int) -> Label3D:
    var marker := Label3D.new()
    marker.text = caption
    marker.modulate = color
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.font_size = font_size
    marker.pixel_size = 0.005
    marker.outline_size = 12
    marker.no_depth_test = true
    return marker

func _update_enemy_health(current: float, maximum: float, marker: Label3D) -> void:
    var filled := clampi(ceili(5.0 * current / maxf(1.0, maximum)), 0, 5)
    marker.text = "■".repeat(filled) + "□".repeat(5 - filled)

func _on_enemy_hit(enemy: Node3D, damage: int) -> void:
    if not is_instance_valid(enemy):
        _play_sound(IMPACT_SOUND, -6.0, 0.92 if damage >= 40 else 1.0)
        return
    var shown_damage := damage
    if enemy == _boss_node and int(_boss_node.get("_phase")) == 4:
        shown_damage = roundi(damage * 1.5)
    _play_sound(IMPACT_SOUND, -6.0, 0.92 if shown_damage >= 40 else 1.0)
    var color := Color("7af6ff") if enemy == _boss_node and int(_boss_node.get("_phase")) == 4 else (Color("ffb44c") if shown_damage >= 40 else Color("ffe37a"))
    var marker := _make_marker(str(shown_damage), color, 62 if shown_damage >= 40 else 52)
    add_child(marker)
    marker.global_position = enemy.global_position + Vector3.UP * 2.45
    var tween := marker.create_tween().set_parallel()
    tween.tween_property(marker, "position:y", marker.position.y + 0.65, 0.48)
    tween.tween_property(marker, "modulate:a", 0.0, 0.30).set_delay(0.18)
    tween.chain().tween_callback(marker.queue_free)

func _on_resonance_cast() -> void:
    _play_sound(DODGE_SOUND, -5.0, 0.66)
    _play_sound(IMPACT_SOUND, -9.0, 1.48)

func _play_sound(stream: AudioStream, volume: float, pitch: float = 1.0) -> void:
    var sound := AudioStreamPlayer.new()
    sound.process_mode = Node.PROCESS_MODE_ALWAYS
    sound.stream = stream
    sound.volume_db = volume
    sound.pitch_scale = pitch
    add_child(sound)
    sound.finished.connect(sound.queue_free)
    sound.play()

func _attach_contact_shadow(actor: Node3D, shadow_size := Vector2(1.20, 0.95)) -> void:
    var contact := MeshInstance3D.new()
    contact.name = "SombraDeContato"
    var ellipse := PlaneMesh.new()
    ellipse.size = shadow_size
    contact.mesh = ellipse
    var shadow := ShaderMaterial.new()
    shadow.shader = CONTACT_SHADER
    contact.material_override = shadow
    contact.position.y = 0.060
    contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    actor.add_child(contact)

func _attach_model(actor: Node3D, path: String, fallback: Node3D) -> void:
    _attach_contact_shadow(actor)
    if not ResourceLoader.exists(path, "PackedScene"):
        return
    var model_scene := load(path) as PackedScene
    if model_scene == null:
        return
    var model := model_scene.instantiate() as Node3D
    model.name = "CharacterModel"
    actor.add_child(model)
    fallback.hide()

func _on_enemy_removed(_enemy: CharacterBody3D) -> void:
    _remaining_enemies = maxi(0, _remaining_enemies - 1)
    if finale:
        _hud.hide_boss_bar()
    if not cathedral and _remaining_enemies == 0:
        wave += 1
        if finale and wave == 1:
            _special("echo","Sentinela do Trono" if CampaignState.fair_campaign() else "Eco do Coro",Vector3(0,0,-4))
        elif not finale and wave == 1:
            _spawn_enemy(CROSSBOW_SCRIPT,Vector3(3,0,-4),"Besteiro da Coroa")
            _remaining_enemies = 1
        elif not finale and wave == 2:
            _special("hound","Cão de escória",Vector3(-3,0,-4))
    if not is_instance_valid(_hud):
        return
    _hud.set_enemies_remaining(_remaining_enemies)
    _update_objective()

func _update_objective() -> void:
    if finale and _remaining_enemies > 0:
        _hud.set_objective("Enfrente Mara." if wave == 0 else "Silencie o Eco do Coro.")
        if CampaignState.fair_campaign():_hud.set_objective("Vença Mara no duelo de audiência" if wave==0 else "Passe pela Sentinela do Trono")
    elif cathedral and not _seals.is_empty():
        _hud.set_objective("Desative os selos do arquivo   ·   %d / 3" % (3 - _seals.size()))
        if CampaignState.fair_campaign():_hud.set_objective("Abra os três selos do guichê   ·   %d / 3" % (3 - _seals.size()))
    elif _remaining_enemies > 0:
        if _boss_spawned and not _boss_defeated:
            _hud.set_objective("Vença a Abadessa de Cobre" if CampaignState.fair_campaign() else "Confronte a Abade de Cobre.")
        else:
            _hud.set_objective("Derrote os guardas do arquivo." if cathedral else "Abra caminho até o elevador.")
    elif cathedral and not _boss_spawned:
        _spawn_boss()
    elif not _archive_ready:
        _archive_ready = true
        _hud.set_objective("Recupere o mapa no arquivo." if cathedral else "Acione o terminal do elevador.")
        if finale:
            _hud.set_objective("Decida o destino da Rede-Lume no núcleo.")
        if CampaignState.fair_campaign():_hud.set_objective("Ofereça milho a Pinhão no trono" if finale else "Retire o passe no guichê")
        _terminal.set_unlocked(true)
        _elevator_marker.show()

func _spawn_boss() -> void:
    _boss_spawned = true
    var boss := CharacterBody3D.new()
    boss.name = "Abadessa de Cobre" if CampaignState.fair_campaign() else "Abade de Cobre"
    boss.set_script(ABBOT_SCRIPT)
    boss.position = Vector3(0, 0, -4.4)
    boss.collision_layer = 4
    boss.collision_mask = 1 | 2 | 4
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.56
    shape.height = 2.05
    shape_node.shape = shape
    shape_node.position.y = 1.02
    boss.add_child(shape_node)
    _attach_contact_shadow(boss, Vector2(1.55, 1.25))
    add_child(boss)
    _boss_node = boss
    _remaining_enemies += 1
    _hud.set_enemies_remaining(_remaining_enemies)
    _hud.set_objective("Vença a Abadessa de Cobre" if CampaignState.fair_campaign() else "Confronte a Abade de Cobre.")
    _hud.show_boss_bar(str(boss.name).to_upper(), boss.get("health"), boss.get("max_health"))
    boss.connect("health_changed", _on_boss_health_changed)
    boss.connect("died", _on_boss_died)
    boss.connect("summon_requested", _spawn_automaton)
    boss.connect("pulse_cast", _play_sound.bind(IMPACT_SOUND, -3.0, 0.65))
    boss.connect("core_exposed", _hud.set_boss_core_open)
    _on_resonance_cast()

func _spawn_automaton(at: Vector3) -> void:
    if _boss_defeated or not is_instance_valid(_boss_node):
        return
    var minion := CharacterBody3D.new()
    minion.name = "Autômato Sentinela"
    minion.set_script(RAIDER_SCRIPT)
    minion.position = at
    minion.scale = Vector3.ONE * 0.82
    minion.collision_layer = 4
    minion.collision_mask = 1 | 2 | 4
    var mesh := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.44
    capsule.height = 1.55
    mesh.mesh = capsule
    mesh.position.y = 0.78
    minion.add_child(mesh)
    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.44
    shape.height = 1.55
    shape_node.shape = shape
    shape_node.position.y = 0.78
    minion.add_child(shape_node)
    _attach_model(minion, RAIDER_MODEL, mesh)
    var hp_marker := _make_marker("", Color("ffc996"), 34)
    hp_marker.position.y = 2.1
    minion.add_child(hp_marker)
    add_child(minion)
    minion.set("max_health", 30.0)
    minion.set("health", 30.0)
    minion.set("move_speed", 3.05)
    minion.set("attack_damage", 7.0)
    minion.connect("health_changed", _update_enemy_health.bind(hp_marker))
    minion.connect("died", _on_enemy_removed)
    _update_enemy_health(30.0, 30.0, hp_marker)
    _boss_node.call("register_summon", minion)
    _boss_summons.append(minion)
    _remaining_enemies += 1
    if is_instance_valid(_hud):
        _hud.set_enemies_remaining(_remaining_enemies)
    _play_sound(DODGE_SOUND, -6.0, 0.82)

func _on_boss_health_changed(current: float, maximum: float) -> void:
    if is_instance_valid(_hud):
        _hud.set_boss_health(current, maximum)

func _on_boss_died(boss: CharacterBody3D) -> void:
    _boss_defeated = true
    if is_instance_valid(_hud):
        _hud.hide_boss_bar()
    for minion in _boss_summons:
        if is_instance_valid(minion) and not bool(minion.get("dead")):
            minion.call("take_damage", 9999.0, null, false)
    _boss_summons.clear()
    _on_enemy_removed(boss)

func _on_map_choice_selected(choice_id: String) -> void:
    CampaignState.map_choice = choice_id
    CampaignState.cathedral_cleared = true
    CampaignState.chapter = 1 if CampaignState.valley.has("seed") else 3
    CampaignState.save()

func _place_seal(pos: Vector3) -> void:
    var seal := Node3D.new()
    seal.position = pos
    add_child(seal)
    _seals.append(seal)
    var pedestal := MeshInstance3D.new()
    var stone := CylinderMesh.new()
    stone.top_radius = 0.24
    stone.bottom_radius = 0.49
    stone.height = 0.64
    stone.radial_segments = 8
    pedestal.mesh = stone
    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color("#8d7461")
    metal.metallic = 0.50
    pedestal.material_override = metal
    pedestal.position.y = 0.32
    seal.add_child(pedestal)
    var rune := MeshInstance3D.new()
    rune.name = "Rune"
    var crystal := CylinderMesh.new()
    crystal.radial_segments = 5
    crystal.rings = 0
    crystal.top_radius = 0.015
    crystal.bottom_radius = 0.18
    crystal.height = 0.42
    rune.mesh = crystal
    var tip := MeshInstance3D.new()
    tip.mesh = crystal
    tip.scale.y = 0.68
    tip.rotation.z = PI
    tip.position.y = -0.35
    rune.add_child(tip)
    var halo := MeshInstance3D.new()
    var hoop := TorusMesh.new()
    hoop.inner_radius = 0.285
    hoop.outer_radius = 0.315
    hoop.rings = 24
    hoop.ring_segments = 6
    halo.mesh = hoop
    halo.rotation_degrees = Vector3(63, 0, 18)
    halo.material_override = metal
    rune.add_child(halo)
    var light := StandardMaterial3D.new()
    light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    light.albedo_color = Color("#f4a9db")
    rune.material_override = light
    tip.material_override = light
    rune.position.y = 1.17
    seal.add_child(rune)
    var orbit := rune.create_tween().set_loops()
    orbit.tween_property(rune, "rotation:y", TAU, 3.4).from(0.0)
    var prompt := _make_marker("[E]  Selo", Color("#ffe1ef"), 45)
    prompt.name = "Prompt"
    prompt.position.y = 1.98
    prompt.hide()
    seal.add_child(prompt)

func _physics_process(_delta: float) -> void:
    if is_instance_valid(_valley_exit) and _player.position.distance_to(Vector3(0,0,8)) < 1.95 and Input.is_action_just_pressed("interact"):
        _panel("Voltar ao vale", "Os encontros deste lugar recomeçam quando você voltar.", {"go":"Sair pelo portão","stay":"Ficar"}, func(key):
            if key == "go": _return_to_valley())
        return
    if is_instance_valid(_practice_enemy) and is_instance_valid(_practice_hint):
        var nearby := _player.global_position.distance_squared_to(_practice_enemy.global_position) < 16.0
        var hint := ""
        if nearby:
            if not _used_dodge and _practice_enemy.call("is_winding_up"):
                hint = "Ctrl · Rolar"
            elif not _used_light:
                hint = "J · Atacar"
        _practice_hint.text = hint
        _practice_hint.visible = not hint.is_empty()
    for seal in _seals:
        var close := _player.global_position.distance_squared_to(seal.global_position) < 3.2
        seal.get_node("Prompt").visible = close
        if close and Input.is_action_just_pressed("interact"):
            _seals.erase(seal)
            seal.get_node("Rune").queue_free()
            seal.get_node("Prompt").queue_free()
            _play_sound(DODGE_SOUND, -7.0)
            _update_objective()
            break

func _return_to_valley() -> void:
    CampaignState.chapter = 1
    CampaignState.save()
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/Main.tscn")

func _enter_cathedral() -> void:
    if cathedral and CampaignState.valley.has("seed"):
        _return_to_valley()
        return
    get_tree().paused = false
    CampaignState.chapter = 3 if cathedral else 2
    CampaignState.save()
    get_tree().change_scene_to_file("res://scenes/Finale.tscn" if cathedral else "res://scenes/Cathedral.tscn")


func _on_player_died() -> void:
    if is_instance_valid(_hud):
        _hud.show_defeat()
        get_tree().paused = true

func _on_terminal_activated() -> void:
    if CampaignState.fair_campaign():
        if finale:
            if is_instance_valid(royal_seat) and royal_seat.time<0.:
                _terminal.set_unlocked(false)
                _hud.hide()
                royal_seat.offer_grain(_player)
            return
        if cathedral:
            _panel("O último carimbo","A abadessa bate o carimbo. VISITA AO REI. No campo “parentesco”, ela escreveu “mecânica responsável”.",{"take":"Pegar o passe e voltar ao vale"},func(_k):
                if CampaignState.valley.get("destination","")=="cathedral":CampaignState.valley.erase("destination")
                _on_map_choice_selected("passe")
                _return_to_valley())
            return
    if finale:
        _panel("O último decreto","O núcleo espera o comando de Nara.",{"Coroa":"Restaurar a Coroa","Rede Livre":"Abrir a Rede-Lume","Silêncio":"Desligar o Coro"},_finish)
        return
    if cathedral:
        _hud.show_map_choice()
    else:
        _hud.show_victory()
    get_tree().paused = true

func _choose_crown()->void:
    _panel("Pinhão desceu!","Ao ouvir o milho, Pinhão pula do trono e volta para Nara. Sobrou uma coroa no assento. O que fazer com ela?",ROOSTER_THRONE.ENDINGS,_finish)

func _install_camera() -> Camera3D:
    var view := CAMERA_SCRIPT.new()
    view.name = "Camera3D"
    view.target = _player
    add_child(view)
    var sight := CanvasLayer.new()
    sight.layer = 0
    add_child(sight)
    sight.add_child(preload("res://scripts/aim_reticle.gd").new())
    return view

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel") and not get_tree().paused:
        get_viewport().set_input_as_handled()
        _panel("Pausa","",{"resume":"Continuar"},func(_key):pass)

func _start() -> void:
    _player.draw_sword()
    get_tree().paused = false
    if finale:
        var mara := get_node("Mara")
        _hud.show_boss_bar(mara.name, mara.health, mara.max_health)

func _restart() -> void:
    get_tree().paused = false
    get_tree().reload_current_scene()

func _restart_campaign() -> void:
    CampaignState.reset()
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/Main.tscn")
func _special(kind:String, title:String, at:Vector3) -> void:
    var foe := preload("res://scripts/enemies/ReactorFoe.gd").new()
    foe.kind = kind
    foe.name = title
    foe.position = at
    add_child(foe)
    foe.look_at(Vector3(_player.position.x, foe.position.y, _player.position.z), Vector3.UP)
    if finale:
        foe.health_changed.connect(_on_boss_health_changed)
        if is_instance_valid(_hud):
            _hud.show_boss_bar(title, foe.health, foe.max_health)
    else:
        var label := _make_marker(title,Color.WHEAT,36)
        label.position.y = 2.4
        foe.add_child(label)
        foe.health_changed.connect(_update_enemy_health.bind(label))
    foe.died.connect(_on_enemy_removed)
    _remaining_enemies += 1

func apply_rewards() -> void:
    var old:int = _player.max_health
    var life := 100
    var power := 25
    for key in CampaignState.side:
        if CampaignState.side[key] == "A":
            life += 12
        elif CampaignState.side[key] == "B":
            power += 4
    _player.max_health = life + (20 if finale and CampaignState.map_choice=="ordem" else 0)
    _player.attack_damage = power + (8 if finale and CampaignState.map_choice=="liga" else 0)
    if finale and CampaignState.map_choice=="nara":
        _player.dodge_cooldown = 0.42
    _player.health = mini(_player.max_health,_player.health+maxi(0,_player.max_health-old))


func _panel(title:String, body:String, options:Dictionary, callback:Callable) -> void:
    var panel := preload("res://scripts/story_panel.gd").new()
    add_child(panel)
    panel.present(title,body,options,callback)

func _finish(choice:String) -> void:
    CampaignState.endings[choice] = true
    CampaignState.ending = choice
    CampaignState.save()
    _epilogue(choice)

func _epilogue(choice:String) -> void:
    if ROOSTER_THRONE.ENDINGS.has(choice):
        _panel(ROOSTER_THRONE.TITLES[choice],ROOSTER_THRONE.CODAS[choice],{"fair":"Voltar à feira com Pinhão","exit":"Sair do jogo"},func(k):
            if k=="fair":
                CampaignState.valley["position"]=Vector2(-1.7,27.0)
                CampaignState.valley.erase("tracked_quest")
                CampaignState.valley.erase("destination")
                _return_to_valley()
            else:get_tree().quit())
        return
    var texts := {"Coroa":"Os sinos voltam a marcar o toque de recolher. Sob o brasão de Nara, o primeiro trem de remédios cruza a Fundição.","Rede Livre":"Cada bairro recebe uma chave da rede. Na primeira assembleia, as oficinas votam para acender a clínica antes do palácio.","Silêncio":"Nara retira o implante. Pela primeira vez, ouve a chuva no telhado sem que o Coro lhe diga o que pensar."}
    var count:=0
    for id in texts:
        if CampaignState.endings.has(id):count+=1
    _panel(choice,texts[choice]+"   •   Finais descobertos: %d/3" % count,{"reset":"Iniciar outra campanha","exit":"Sair do jogo"},_after_ending)

func _after_ending(action:String) -> void:
    if action=="reset":
        _restart_campaign()
    else:
        get_tree().quit()

