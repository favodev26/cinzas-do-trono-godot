extends Node3D
## Pinhão faces +X. The beak, wings, feet and winding key have independent pivots.
const COPPER:=Color("#c46d37")
const GOLD:=Color("#efbb52")
const RED:=Color("#ba4133")
const TEAL:=Color("#256e73")
const DARK:=Color("#273b40")
var body:=Node3D.new()
var head:=Node3D.new()
var key:=Node3D.new()
var wings:Array[Node3D]=[]
var feet:Array[Node3D]=[]
var crown:Node3D
var clock:=0.
var stride:=0.
var peck:=0.
var winding:=0.
var beak:MeshInstance3D

static func piece(parent:Node3D,mesh:Mesh,at:Vector3,size:Vector3,tint:Color) -> MeshInstance3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.metallic=.36
	mat.roughness=.48
	var part:=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=mat
	parent.add_child(part)
	part.position=at
	part.scale=size
	return part

static func oval(parent:Node3D,at:Vector3,size:Vector3,tint:Color)->MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radial_segments=12
	mesh.rings=5
	return piece(parent,mesh,at,size,tint)

static func bar(parent:Node3D,a:Vector3,b:Vector3,width:float,tint:Color)->void:
	var part:=piece(parent,BoxMesh.new(),(a+b)*.5,Vector3(width,a.distance_to(b),width),tint)
	part.quaternion=Quaternion(Vector3.UP,a.direction_to(b))

static func hoop(parent:Node3D,at:Vector3,r:float,wire:float,tint:Color)->MeshInstance3D:
	var mesh:=TorusMesh.new()
	mesh.inner_radius=r-wire
	mesh.outer_radius=r+wire
	mesh.rings=20
	mesh.ring_segments=6
	return piece(parent,mesh,at,Vector3.ONE,tint)

static func make_crown(parent:Node3D)->Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	for y:float in [.016,.087]:hoop(n,Vector3.UP*y,.185,.014,GOLD)
	for i in 8:
		var angle:=TAU*i/8.
		var prev:=Vector3(cos(angle-.37),0,sin(angle-.37))*.18
		var next:=Vector3(cos(angle+.37),0,sin(angle+.37))*.18
		var crest:=Vector3(cos(angle)*.199,.182+.032*(i%2),sin(angle)*.199)
		bar(n,prev+Vector3.UP*.06,crest,.029,GOLD)
		bar(n,next+Vector3.UP*.06,crest,.029,GOLD)
		oval(n,crest,Vector3.ONE*.048,RED if i%2==0 else GOLD)
	return n

func _ready()->void:
	add_child(body)
	body.position.y=.28
	oval(body,Vector3(-.01,.14,0),Vector3(.63,.52,.39),COPPER)
	oval(body,Vector3(.17,.31,0),Vector3(.31,.54,.30),GOLD).rotation.z=-.20
	body.add_child(head)
	head.position=Vector3(.22,.43,0)
	oval(head,Vector3(.024,.07,0),Vector3(.28,.25,.25),COPPER.lightened(.16))
	for i in 3:
		oval(head,Vector3(-.072+i*.065,.203+sin(i*1.36)*.035,0),Vector3(.086,.157,.067),RED).rotation.z=-.24
	oval(head,Vector3(.11,-.048,0),Vector3(.074,.16,.072),RED)
	var cone:=CylinderMesh.new()
	cone.top_radius=.0
	cone.bottom_radius=.078
	cone.height=.185
	cone.radial_segments=5
	cone.rings=0
	beak=piece(head,cone,Vector3(.192,.063,0),Vector3.ONE,GOLD)
	beak.rotation.z=-PI*.5
	for s:float in [-1.,1.]:
		oval(head,Vector3(.091,.106,s*.102),Vector3(.105,.108,.044),Color("#f6e6bc"))
		oval(head,Vector3(.110,.11,s*.123),Vector3(.047,.065,.018),DARK)
		var wing:=Node3D.new()
		body.add_child(wing)
		wing.position=Vector3(.07,.18,s*.16)
		wings.append(wing)
		for i in 3:
			var plate:=oval(wing,Vector3(-.065-i*.048,.025-i*.045,s*i*.015),Vector3(.35-i*.035,.137,.067),TEAL.lightened(.08*i))
			plate.rotation.z=.26
		oval(wing,Vector3(.031,.046,s*.035),Vector3.ONE*.056,GOLD)
	for i in 5:
		var plume:=oval(body,Vector3(-.345-.045*sin(i*.80),.29+.025*i,(i-2)*.052),Vector3(.115,.50-.036*abs(i-2),.065),TEAL.lightened(i*.059))
		plume.rotation.z=.59+(i-2)*.22
	body.add_child(key)
	key.position=Vector3(-.07,.19,.247)
	bar(key,Vector3.ZERO,Vector3(0,0,.092),.036,GOLD)
	for side:float in [-1.,1.]:
		hoop(key,Vector3(side*.066,0,.098),.052,.014,GOLD).rotation.x=PI*.5
	for s:float in [-1.,1.]:
		var foot:=Node3D.new()
		add_child(foot)
		feet.append(foot)
		foot.position=Vector3(0,.22,s*.083)
		bar(foot,Vector3.ZERO,Vector3(.014,-.18,0),.039,GOLD)
		for toe:float in [-1.,1.]:
			bar(foot,Vector3(.014,-.18,0),Vector3(.13,-.197,toe*.055),.025,GOLD)
		bar(foot,Vector3(.014,-.18,0),Vector3(-.072,-.19,0),.023,GOLD)
	crown=make_crown(head)
	crown.position=Vector3(0,.157,0)
	crown.rotation.z=-.19
	crown.hide()

func _process(delta:float)->void:
	clock+=delta
	body.position.y=.28+.013*sin(clock*3.4)+absf(sin(clock*16.))*stride*.063
	head.rotation.z=-peck*1.16+.065*sin(clock*4.3)
	key.rotation.z+=delta*(1.6+stride*8.+winding*15.)
	for i in 2:
		var step:=sin(clock*16.+PI*i)*stride
		feet[i].rotation.z=step*.68
		wings[i].rotation.x=(1. if i==0 else -1.)*(.11+.10*sin(clock*3.7)+stride*(.39+.31*sin(clock*17.)))
