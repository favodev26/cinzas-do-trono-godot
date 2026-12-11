extends Node3D
var grille := Node3D.new()
var sheave := Node3D.new()
var weight := Node3D.new()
var lantern := OmniLight3D.new()
var lift := 0.

func build(land) -> void:
	position.z=-2.53
	add_child(grille)
	add_child(sheave)
	add_child(weight)
	sheave.position=Vector3(1.17,2.35,.10)
	for x:float in [-1.30,1.30]:
		land.box(self,Vector3(x,1.23,0),Vector3(.17,2.46,.21),land.WOOD)
		for y:float in [.22,1.85,2.29]:
			land.box(self,Vector3(x,y,0),Vector3(.20,.055,.24),land.IRON,true)
	land.box(self,Vector3(0,2.37,0),Vector3(2.8,.22,.25),land.WOOD)
	for i in 9:
		var x:float=(i-4)*.27
		land.box(grille,Vector3(x,1.04,0),Vector3(.067,1.94,.08),Color("#49575a"),true)
		var spike:=CylinderMesh.new()
		spike.top_radius=.069
		spike.bottom_radius=.009
		spike.radial_segments=4
		spike.rings=0
		spike.height=.15
		land.piece(grille,spike,Vector3(x,.075,0),Vector3.ONE,land.IRON,true)
	for y:float in [.62,1.47]:
		land.box(grille,Vector3(0,y,0),Vector3(2.39,.105,.11),land.WOOD)
		for x:float in [-1.08,-.54,0.,.54,1.08]:
			land.rock(grille,Vector3(x,y,.062),Vector3(.037,.037,.02),land.COPPER)
	var ring:=TorusMesh.new()
	ring.inner_radius=.12
	ring.outer_radius=.18
	ring.rings=18
	ring.ring_segments=6
	land.piece(sheave,ring,Vector3.ZERO,Vector3.ONE,land.COPPER,true).rotation.x=PI/2
	for j in 3:
		var angle:=TAU*j/3.
		land.beam(sheave,Vector3.ZERO,Vector3(cos(angle),sin(angle),0)*.16,.035,land.IRON)
	weight.position=Vector3(1.39,1.86,.15)
	land.box(weight,Vector3.ZERO,Vector3(.16,.33,.14),land.IRON,true)
	land.box(weight,Vector3.ZERO,Vector3(.17,.055,.15),land.COPPER,true)
	_make_lamp(land)

func _make_lamp(land) -> void:
	var holder:=Node3D.new()
	add_child(holder)
	holder.position=Vector3(-1.14,1.70,.15)
	land.beam(holder,Vector3(-.15,.40,-.10),Vector3(0,.40,.10),.044,land.IRON)
	land.beam(holder,Vector3(0,.40,.10),Vector3(0,.20,.10),.02,land.IRON)
	var center:=Vector3(0,0,.11)
	var glass=land.rock(holder,center,Vector3(.205,.29,.205),Color("#ffbb69"))
	glass.material_override=land.enamel(Color("#ffc77d"))
	for y:float in [-.15,.16]:
		land.post(holder,center+Vector3.UP*y,Vector3(.247,.028,.247),land.IRON)
	for x:float in [-.073,.073]:
		land.beam(holder,center+Vector3(x,-.15,.074),center+Vector3(x,.15,.074),.017,land.IRON)
	holder.add_child(lantern)
	lantern.position=center+Vector3(0,0,.18)
	lantern.light_color=Color("#ffb476")
	lantern.omni_range=5.
	lantern.light_energy=2.2

func sample(amount:float,clock:float) -> void:
	lift=clampf(amount,0.,1.)
	grille.position.y=lift*2.16
	weight.position.y=1.86-lift*1.37
	sheave.rotation.z=lift*8.6
	lantern.light_energy=2.0+.14*sin(clock*7.1)+.08*sin(clock*13.)
