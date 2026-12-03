extends Node3D

var _crystal := Node3D.new()
var _armillary := Node3D.new()
var _inner_ring: MeshInstance3D
var _elapsed := 0.0

func _ready() -> void:
	var bronze := _material(Color("#a66632"), 0.65)
	var iron := _material(Color("#384656"), 0.52)
	var crystal := _material(Color("#3dd1ba"), 0.24, 0.65)
	var seam := _material(Color("#afffe1"), 0.1, 1.1)
	# The console sits below this assembly. Its front remains open for interaction.
	_armillary.position = Vector3(0, 2.45, -0.58)
	add_child(_armillary)
	var outer := _ring(_armillary, 0.85, 0.055, bronze)
	outer.rotation = Vector3(0.97, 0.12, 0.38)
	_inner_ring = _ring(_armillary, 0.68, 0.035, seam)
	_inner_ring.rotation.x = -0.83
	for i in 8:
		var angle := TAU * i / 8.0
		var rivet := SphereMesh.new()
		rivet.radius = 0.075
		rivet.height = 0.15
		rivet.radial_segments = 6
		rivet.rings = 3
		_piece(outer, rivet, bronze, Vector3(cos(angle), 0, sin(angle)) * 0.85)
	add_child(_crystal)
	_crystal.position = _armillary.position
	_spire(_crystal, 0.36, 0.0, 0.64, 0.32, crystal)
	_spire(_crystal, 0.0, 0.36, 0.56, -0.28, crystal)
	_spire(_crystal, 0.37, 0.37, 0.045, 0.0, seam)
	for x in [-1.0, 1.0]:
		var buttress := Node3D.new()
		add_child(buttress)
		buttress.position = Vector3(x * 1.24, 0, -1.15)
		_spire(buttress, 0.28, 0.17, 1.62, 0.81, iron)
		_spire(buttress, 0.22, 0.22, 0.10, 1.63, bronze)
		_spire(buttress, 0.15, 0.0, 0.54, 1.94, crystal)
	var light := OmniLight3D.new()
	light.light_color = Color("#7bf4d3")
	light.light_energy = 1.5
	light.omni_range = 4.0
	light.position = _armillary.position
	add_child(light)

func _process(delta: float) -> void:
	_elapsed += delta
	_armillary.rotate_y(delta * 0.30)
	_inner_ring.rotate_z(delta * 0.52)
	_crystal.rotate_y(-delta * 0.65)
	_crystal.position.y = _armillary.position.y + 0.095 * sin(_elapsed * 1.9)

func _material(color: Color, metal: float, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.38
	if glow > 0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat

func _ring(parent: Node3D, radius: float, width: float, material: Material) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - width
	mesh.outer_radius = radius + width
	mesh.rings = 40
	mesh.ring_segments = 8
	return _piece(parent, mesh, material, Vector3.ZERO)

func _spire(parent: Node3D, bottom: float, top: float, height: float, y: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 6
	mesh.rings = 0
	_piece(parent, mesh, material, Vector3.UP * y)

func _piece(parent: Node3D, mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance
