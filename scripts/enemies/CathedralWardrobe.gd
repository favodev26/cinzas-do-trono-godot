extends RefCounted
## Faceted vestments and armour for the two guardians of the cathedral.
const INK := Color("#242333")
const CLOTH := Color("#482e50")
const SILK := Color("#71445a")
const IRON := Color("#384854")
const STEEL := Color("#617582")
const BRONZE := Color("#917043")
const LUME := Color("#67d8ca")

var root: Node3D
var surfaces := {}

func _init(parent: Node3D) -> void:
	root = parent

func surface(color: Color) -> StandardMaterial3D:
	if not surfaces.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.49 if color in [IRON, STEEL, BRONZE] else 0.89
		mat.metallic = 0.48 if color in [IRON, STEEL, BRONZE] else 0.0
		mat.emission_enabled = color == LUME
		mat.emission = color
		mat.emission_energy_multiplier = 0.45
		surfaces[color] = mat
	return surfaces[color]

# Sections run from the hem to the crown. Each row gives height and two radii.
func shell(label: String, center: Vector3, rows: Array, color: Color, sides := 8) -> MeshInstance3D:
	var points := PackedVector3Array()
	var faces := PackedInt32Array()
	for row: Vector3 in rows:
		for j in sides:
			var a := TAU * (j + 0.5) / sides
			points.append(Vector3(cos(a)*row.y,row.x,sin(a)*row.z))
	for k in range(rows.size()-1):
		for j in sides:
			var p := k*sides+j
			var q := k*sides+(j+1)%sides
			faces.append_array([p,q,p+sides,q,q+sides,p+sides])
	for j in range(1,sides-1):
		var last := (rows.size()-1)*sides
		faces.append_array([last,last+j,last+j+1,0,j+1,j])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for index in faces:
		st.add_vertex(points[index])
	st.generate_normals()
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = st.commit()
	obj.material_override = surface(color)
	obj.position = center
	root.add_child(obj)
	return obj

func rod(a: Vector3,b: Vector3,radius: float,color: Color) -> MeshInstance3D:
	var obj := shell("Haste",a,[Vector3(0,radius,radius),Vector3(a.distance_to(b),radius,radius)],color)
	obj.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return obj

func monk() -> void:
	shell("Hábito",Vector3.ZERO,[Vector3(.04,.45,.34),Vector3(.14,.43,.32),Vector3(.86,.24,.19),Vector3(1.27,.30,.22)],CLOTH,10)
	shell("Cinto",Vector3.ZERO,[Vector3(.89,.26,.21),Vector3(.97,.26,.21)],BRONZE)
	shell("Pelerine",Vector3.ZERO,[Vector3(1.05,.48,.29),Vector3(1.34,.40,.25),Vector3(1.46,.21,.20)],SILK)
	shell("Capuz",Vector3.ZERO,[Vector3(1.38,.25,.23),Vector3(1.72,.25,.23),Vector3(1.91,.10,.12),Vector3(1.99,.025,.04)],CLOTH)
	shell("Máscara",Vector3(0,1.55,-.205),[Vector3(-.13,.08,.04),Vector3(.08,.16,.045),Vector3(.14,.12,.04)],INK)
	rod(Vector3(-.09,1.60,-.248),Vector3(.09,1.60,-.248),.016,LUME)
	for side: float in [-1.,1.]:
		rod(Vector3(side*.14,1.13,-.23),Vector3(side*.25,.11,-.255),.017,BRONZE)
		rod(Vector3(side*.33,1.23,0),Vector3(side*.43,.99,-.12),.105,CLOTH)
	rod(Vector3(.46,.05,-.13),Vector3(.46,1.93,-.13),.034,BRONZE)
	for side: float in [-1.,1.]:
		rod(Vector3(.46,1.85,-.13),Vector3(.46+side*.14,2.03,-.13),.025,BRONZE)
		rod(Vector3(.46+side*.14,2.03,-.13),Vector3(.46,2.22,-.13),.025,BRONZE)
	shell("Relé",Vector3(.46,2.03,-.13),[Vector3(-.1,.015,.015),Vector3(0,.075,.075),Vector3(.11,.01,.01)],LUME,5)

func knight() -> MeshInstance3D:
	for side: float in [-1.,1.]:
		var x := side*.17
		shell("Greva",Vector3(x,0,0),[Vector3(.02,.15,.21),Vector3(.18,.135,.18),Vector3(.51,.12,.13),Vector3(.65,.15,.15),Vector3(.91,.12,.13)],IRON)
		shell("Ombreira",Vector3(side*.35,1.41,0),[Vector3(-.13,.21,.22),Vector3(.02,.22,.24),Vector3(.15,.14,.16)],STEEL)
		rod(Vector3(side*.40,1.31,0),Vector3(side*.49,.98,-.12),.11,IRON)
	shell("Couraça",Vector3.ZERO,[Vector3(.72,.34,.22),Vector3(.98,.28,.22),Vector3(1.28,.43,.28),Vector3(1.49,.34,.23)],STEEL)
	shell("Gorjal",Vector3.ZERO,[Vector3(1.44,.30,.22),Vector3(1.56,.22,.17)],BRONZE)
	shell("Elmo",Vector3.ZERO,[Vector3(1.51,.15,.17),Vector3(1.66,.225,.215),Vector3(1.84,.20,.18),Vector3(1.92,.045,.10)],IRON)
	rod(Vector3(-.14,1.72,-.18),Vector3(.14,1.72,-.18),.021,LUME)
	shell("Escudo",Vector3(-.49,.97,-.24),[Vector3(-.49,.045,.06),Vector3(-.18,.24,.09),Vector3(.30,.28,.10),Vector3(.47,.15,.08)],BRONZE,6)
	shell("Campo do escudo",Vector3(-.49,.97,-.296),[Vector3(-.39,.035,.045),Vector3(-.15,.19,.07),Vector3(.27,.225,.07),Vector3(.38,.13,.06)],IRON,6)
	rod(Vector3(.48,.86,-.14),Vector3(.48,1.13,-.14),.045,BRONZE)
	rod(Vector3(.34,1.12,-.14),Vector3(.62,1.12,-.14),.035,BRONZE)
	return shell("Lâmina",Vector3(.48,1.12,-.14),[Vector3(0,.055,.026),Vector3(.57,.073,.035),Vector3(.82,.003,.003)],STEEL,4)
