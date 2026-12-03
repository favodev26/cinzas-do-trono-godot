extends "res://scripts/enemies/EnemyBase.gd"

signal summon_requested(spawn_pos: Vector3)
signal pulse_cast
signal core_exposed(exposed: bool)

const WORLD_LAYER := 1
const PULSE_RADIUS := 3.35
const PULSE_WINDUP := 0.88
const PULSE_RECOVERY := 0.55
const SUMMON_DURATION := 0.75
const RECHARGE_DURATION := 2.65
const RING_SEGMENTS := 48

enum Phase { ADVANCE, PULSE_WINDUP, PULSE_RECOVERY, SUMMON, RECHARGE }

var _phase := Phase.ADVANCE
var _phase_time := 0.0
var _attacks_since_recharge := 0
var _summon_cooldown := 0.0
var _active_summons: Array[Node] = []

var _model_root: Node3D
var _staff: Node3D
var _core: MeshInstance3D
var _core_material: StandardMaterial3D
var _core_light: OmniLight3D
var _pulse_ring: MeshInstance3D
var _pulse_fill: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D
var _hover_time := 0.0

func _ready() -> void:
	max_health = 160.0
	move_speed = 2.0
	attack_damage = 16.0
	attack_cooldown = 1.05
	detection_range = 18.0
	super._ready()
	_build_abbot_visuals()
	_register_hit_visuals()
	_build_pulse_telegraph()
	attack_timer = 0.65

func register_summon(minion: Node) -> void:
	if minion != null:
		_active_summons.append(minion)

func _physics_process(delta: float) -> void:
	if dead:
		return
	_hover_time += delta
	_summon_cooldown = maxf(0.0, _summon_cooldown - delta)
	_prune_summons()

	if _stun_timer > 0.0 or _phase == Phase.ADVANCE:
		super._physics_process(delta)
	else:
		_advance_phase(delta)

	_animate_abbot(delta)

func _engage(offset: Vector3, delta: float) -> void:
	var distance := offset.length()
	if distance > 0.05:
		look_at(global_position + offset, Vector3.UP)

	if attack_timer <= 0.0:
		if _attacks_since_recharge >= 2:
			_enter_recharge()
			return
		if _summon_cooldown <= 0.0 and _active_summons.size() < 2 and (health <= max_health * 0.75 or _attacks_since_recharge == 1):
			_begin_summon()
			return
		if distance <= PULSE_RADIUS * 1.05:
			_begin_pulse()
			return

	var desired_dir := offset.normalized() if distance > 2.1 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, desired_dir.x * move_speed, move_speed * 4.5 * delta)
	velocity.z = move_toward(velocity.z, desired_dir.z * move_speed, move_speed * 4.5 * delta)
	move_and_slide()

func _advance_phase(delta: float) -> void:
	_phase_time = maxf(0.0, _phase_time - delta)
	match _phase:
		Phase.PULSE_WINDUP:
			var progress := 1.0 - _phase_time / PULSE_WINDUP
			_pulse_fill.scale = Vector3.ONE * lerpf(0.12, 1.0, progress)
			if _phase_time <= 0.0:
				_resolve_pulse()
		Phase.PULSE_RECOVERY:
			if _phase_time <= PULSE_RECOVERY - 0.16:
				_pulse_ring.hide()
				_pulse_fill.hide()
			if _phase_time <= 0.0:
				_phase = Phase.ADVANCE
				attack_timer = attack_cooldown
		Phase.SUMMON:
			if _phase_time <= 0.0:
				_emit_summon()
				_phase = Phase.ADVANCE
				attack_timer = attack_cooldown * 0.85
		Phase.RECHARGE:
			if _phase_time <= 0.0:
				_exit_recharge()

func _begin_pulse() -> void:
	_phase = Phase.PULSE_WINDUP
	_phase_time = PULSE_WINDUP
	velocity = Vector3.ZERO
	_ring_mat.albedo_color = Color(0.95, 0.45, 0.78, 0.90)
	_fill_mat.albedo_color = Color(0.88, 0.30, 0.65, 0.24)
	_pulse_fill.scale = Vector3.ONE * 0.12
	_pulse_ring.show()
	_pulse_fill.show()

func _resolve_pulse() -> void:
	_phase = Phase.PULSE_RECOVERY
	_phase_time = PULSE_RECOVERY
	_attacks_since_recharge += 1
	_ring_mat.albedo_color = Color(1.0, 0.82, 0.45, 1.0)
	_fill_mat.albedo_color = Color(0.95, 0.48, 0.78, 0.56)
	pulse_cast.emit()

	if is_instance_valid(player):
		var offset := player.global_position - global_position
		if Vector2(offset.x, offset.z).length() <= PULSE_RADIUS and absf(offset.y) <= 1.2:
			_damage_player(attack_damage)

func _begin_summon() -> void:
	_phase = Phase.SUMMON
	_phase_time = SUMMON_DURATION
	_summon_cooldown = 7.5
	velocity = Vector3.ZERO

func _emit_summon() -> void:
	var side := 1.0 if _active_summons.size() % 2 == 0 else -1.0
	var right := global_basis.x
	var candidate := global_position + right * (side * 2.4) + global_basis.z * 0.6
	candidate.x = clampf(candidate.x, -7.2, 7.2)
	candidate.z = clampf(candidate.z, -7.2, 7.2)
	summon_requested.emit(candidate)

func _enter_recharge() -> void:
	_phase = Phase.RECHARGE
	_phase_time = RECHARGE_DURATION
	_attacks_since_recharge = 0
	velocity = Vector3.ZERO
	core_exposed.emit(true)

func _exit_recharge() -> void:
	_phase = Phase.ADVANCE
	attack_timer = attack_cooldown * 0.7
	core_exposed.emit(false)

func _on_interrupted() -> void:
	if _phase == Phase.PULSE_WINDUP or _phase == Phase.SUMMON:
		_phase = Phase.ADVANCE
		_phase_time = 0.0
		attack_timer = maxf(attack_timer, 0.65)
	if is_instance_valid(_pulse_ring):
		_pulse_ring.hide()
	if is_instance_valid(_pulse_fill):
		_pulse_fill.hide()

func take_damage(amount: float, source: Node = null, heavy: bool = false) -> void:
	var final_amount := amount * (1.5 if _phase == Phase.RECHARGE else 1.0)
	var allow_stun := heavy and _phase != Phase.RECHARGE
	super.take_damage(final_amount, source, allow_stun)

func _prune_summons() -> void:
	for i in range(_active_summons.size() - 1, -1, -1):
		if not is_instance_valid(_active_summons[i]):
			_active_summons.remove_at(i)

func _animate_abbot(delta: float) -> void:
	var impact := _update_hit_flash(delta)
	if is_instance_valid(_model_root):
		var crouch := -0.22 if _phase == Phase.RECHARGE else (0.08 if _phase == Phase.SUMMON else 0.0)
		var hover := sin(_hover_time * 3.1) * 0.04
		_model_root.position = Vector3(0, hover + crouch, 0) + _hit_direction * (0.16 * impact)
		_model_root.rotation = Vector3(_hit_direction.z * 0.14 * impact, 0, -_hit_direction.x * 0.14 * impact)
	if is_instance_valid(_staff):
		var lift := 0.42 if _phase == Phase.SUMMON else (0.25 if _phase == Phase.PULSE_WINDUP else 0.0)
		_staff.position.y = lerpf(_staff.position.y, 1.05 + lift, 10.0 * delta)
	if is_instance_valid(_core):
		var exposed := _phase == Phase.RECHARGE
		var target_scale := 1.25 + 0.12 * sin(_hover_time * 12.0) if exposed else 0.55
		_core.scale = _core.scale.lerp(Vector3.ONE * target_scale, 10.0 * delta)
		_core.rotate_y(delta * (4.5 if exposed else 1.1))
		_core_material.albedo_color = Color("#9cfcf5") if exposed else Color("#36c8b7")
		_core_material.emission = Color("#74fff3") if exposed else Color("#2ab5a6")
		_core_material.emission_energy_multiplier = 2.6 if exposed else 0.7
		_core_light.light_energy = 2.6 if exposed else 0.65

func _build_abbot_visuals() -> void:
	_model_root = Node3D.new()
	_model_root.name = "CharacterModel"
	add_child(_model_root)

	var robe_mat := _mat(Color("#472943"), 0.15, 0.75)
	var copper_mat := _mat(Color("#b67242"), 0.72, 0.36)
	var brass_mat := _mat(Color("#e8b66c"), 0.80, 0.30)
	var visor_mat := _mat(Color("#70f2e4"), 0.1, 0.2, true)

	var robe_cone := CylinderMesh.new()
	robe_cone.top_radius = 0.36
	robe_cone.bottom_radius = 0.52
	robe_cone.height = 1.15
	robe_cone.radial_segments = 12
	_add_part(_model_root, robe_cone, Vector3(0, 0.58, 0), Vector3.ONE, robe_mat)
	_add_part(_model_root, BoxMesh.new(), Vector3(0, 1.28, 0), Vector3(0.76, 0.52, 0.54), robe_mat)
	_add_part(_model_root, BoxMesh.new(), Vector3(0, 1.46, 0), Vector3(1.06, 0.18, 0.58), copper_mat)
	for side in [-1.0, 1.0]:
		_add_part(_model_root, BoxMesh.new(), Vector3(side * 0.52, 1.38, 0), Vector3(0.28, 0.34, 0.48), copper_mat)
	# Mitre / Headpiece
	_add_part(_model_root, BoxMesh.new(), Vector3(0, 1.78, 0), Vector3(0.36, 0.42, 0.38), copper_mat)
	_add_part(_model_root, PrismMesh.new(), Vector3(0, 2.12, 0), Vector3(0.34, 0.32, 0.34), brass_mat)
	_add_part(_model_root, BoxMesh.new(), Vector3(0, 1.78, -0.18), Vector3(0.24, 0.08, 0.06), visor_mat)

	# Exposed chest core
	_core = MeshInstance3D.new()
	var gem := PrismMesh.new()
	gem.size = Vector3(0.30, 0.34, 0.24)
	_core.mesh = gem
	_core_material = _mat(Color("#36c8b7"), 0.1, 0.2, true)
	_core.material_override = _core_material
	_core.position = Vector3(0, 1.26, -0.29)
	_model_root.add_child(_core)

	_core_light = OmniLight3D.new()
	_core_light.position = Vector3(0, 1.26, -0.45)
	_core_light.light_color = Color("#6bf4e7")
	_core_light.omni_range = 3.8
	_core_light.light_energy = 0.65
	_model_root.add_child(_core_light)

	# Staff
	_staff = Node3D.new()
	_staff.position = Vector3(0.66, 1.05, -0.25)
	_model_root.add_child(_staff)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.04
	shaft.bottom_radius = 0.04
	shaft.height = 1.95
	shaft.radial_segments = 8
	_add_part(_staff, shaft, Vector3(0, 0, 0), Vector3.ONE, copper_mat)
	_add_part(_staff, BoxMesh.new(), Vector3(0, 1.02, 0), Vector3(0.26, 0.26, 0.18), brass_mat)
	_add_part(_staff, PrismMesh.new(), Vector3(0, 1.24, 0), Vector3(0.18, 0.24, 0.18), visor_mat)

func _add_part(parent: Node3D, mesh: Mesh, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = size
	node.position = pos
	node.material_override = mat
	parent.add_child(node)
	return node

func _mat(color: Color, metallic: float, roughness: float, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if unshaded:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.9
	return m

func _build_pulse_telegraph() -> void:
	_ring_mat = _warn_mat()
	_fill_mat = _warn_mat()
	_pulse_ring = _annulus("PulsoLimite", PULSE_RADIUS - 0.10, PULSE_RADIUS, _ring_mat)
	_pulse_fill = _annulus("PulsoPreenchimento", 0.0, PULSE_RADIUS - 0.10, _fill_mat)

func _warn_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _annulus(node_name: String, inner: float, outer: float, material: StandardMaterial3D) -> MeshInstance3D:
	var geo := ImmediateMesh.new()
	geo.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for i in range(RING_SEGMENTS):
		var a := TAU * i / RING_SEGMENTS
		var b := TAU * (i + 1) / RING_SEGMENTS
		var va := Vector3(cos(a), 0.0, sin(a))
		var vb := Vector3(cos(b), 0.0, sin(b))
		geo.surface_add_vertex(va * inner)
		geo.surface_add_vertex(va * outer)
		geo.surface_add_vertex(vb * outer)
		if inner > 0.0:
			geo.surface_add_vertex(va * inner)
			geo.surface_add_vertex(vb * outer)
			geo.surface_add_vertex(vb * inner)
	geo.surface_end()
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = geo
	node.position.y = 0.03
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	add_child(node)
	return node
