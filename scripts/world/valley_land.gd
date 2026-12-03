extends Node3D
const PROPS=preload("res://scripts/world/district_props.gd")
## Local coordinates are metres. The river crosses the valley from west to east.
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var sites: Dictionary
var roads: Array = []
var buildings := {}
var materials := {}
var meshes := {}
var clinic_windows: Array[MeshInstance3D] = []
var clinic_sign: MeshInstance3D
var wilderness:=ShaderMaterial.new()
var timber_materials := {}
var mine_stone:=ShaderMaterial.new()
var slate := ShaderMaterial.new()
var masonry := ShaderMaterial.new()
var clinic_light: OmniLight3D
var phase := 0.0
var bridge_x := 0.0
var ford_x := 22.0
var bridge_cover:=Node3D.new()
const EXTENT := 48
const WOOD := Color("#604237")
const PLANK := Color("#966747")
const IRON := Color("#333c45")
const STONE := Color("#666768")
const COPPER := Color("#ab7651")
const TEAL := Color("#60cbc2")
const EMBER := Color("#ed9453")

func river(x: float) -> float:
	return -8.0+2.7*sin(x*.085+phase)+1.4*cos(x*.14-phase)

func elevation(x:float,z:float) -> float:
	var bank := smoothstep(2.1,5.3,absf(z-river(x)))
	var bed := lerpf(-1.45,-.45,1.0-smoothstep(1.8,3.5,absf(x-ford_x)))
	var ridge := smoothstep(33.0,50.0,absf(x))*maxf(0,2.1+3.7*noise.get_noise_2d(x,z))
	var depot_edge:=maxf(absf(x-35.),absf(z-20.))
	ridge *= smoothstep(7.,11.,depot_edge)
	var meadow := smoothstep(3.2,8.5,road_distance(Vector2(x,z))) * smoothstep(5.4,10.0,absf(z-river(x)))
	for center:Vector2 in sites.values():
		meadow *= smoothstep(6.2,9.6,Vector2(x,z).distance_to(center))
	return lerpf(bed,.0,bank)+ridge+meadow*smoothstep(7.,11.,depot_edge)*(.52+.95*noise.get_noise_2d(x*1.4,z*1.4))

func mat(color:Color, metal:=false) -> StandardMaterial3D:
	var key:=color.to_html()+str(metal)
	if not materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.metallic=.48 if metal else .02
		m.roughness=.49 if metal else .91
		materials[key]=m
	return materials[key]

func piece(parent:Node3D, mesh:Mesh, pos:Vector3, scale_to:Vector3, color:Color, metal:=false) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat(color,metal)
	n.position=pos
	n.scale=scale_to
	parent.add_child(n)
	return n

func box(parent:Node3D,p:Vector3,d:Vector3,c:Color,metal:=false)->MeshInstance3D:
	var node:=piece(parent,meshes.box,p,d,c,metal)
	if not metal and c in [WOOD,PLANK]:
		if not timber_materials.has(c):
			var timber:=ShaderMaterial.new()
			timber.shader=preload("res://assets/valley_timber.gdshader")
			timber.set_shader_parameter("timber",c)
			timber_materials[c]=timber
		node.material_override=timber_materials[c]
	return node

func post(parent:Node3D,p:Vector3,d:Vector3,c:Color)->MeshInstance3D:
	return piece(parent,meshes.post,p,d,c)

func rock(parent:Node3D,p:Vector3,d:Vector3,c:Color)->MeshInstance3D:
	return piece(parent,meshes.rock,p,d,c)

func beam(parent:Node3D,a:Vector3,b:Vector3,w:float,c:Color)->void:
	var obj:=box(parent,(a+b)*.5,Vector3(w,a.distance_to(b),w),c)
	obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func collider(parent:Node3D,p:Vector3,d:Vector3)->void:
	var body:=StaticBody3D.new()
	var node:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=d
	node.shape=shape
	body.position=p
	body.add_child(node)
	parent.add_child(body)

func solid(parent:Node3D,p:Vector3,d:Vector3,c:Color)->void:
	box(parent,p,d,c)
	collider(parent,p,d)

func group(p:Vector3)->Node3D:
	var n:=Node3D.new()
	n.position=p
	add_child(n)
	return n

func build(seed_value:int)->void:
	rng.seed=seed_value
	noise.seed=seed_value%2147483647
	noise.frequency=.074
	phase=rng.randf_range(0,TAU)
	bridge_x=rng.randf_range(-5,3)
	ford_x=rng.randf_range(18,25)
	var cylinder:=CylinderMesh.new()
	cylinder.radial_segments=8
	cylinder.rings=0
	cylinder.top_radius=.5
	cylinder.bottom_radius=.5
	var pebble:=SphereMesh.new()
	pebble.radial_segments=7
	pebble.rings=2
	pebble.height=1
	meshes={"box":BoxMesh.new(),"post":cylinder,"rock":pebble}
	meshes.leaves=leaf_cluster()
	var spire:=CylinderMesh.new()
	spire.top_radius=0
	spire.bottom_radius=.5
	spire.height=1
	spire.radial_segments=6
	spire.rings=0
	meshes.spire=spire
	meshes.gable=PrismMesh.new()
	mine_stone.shader=preload("res://assets/valley_rock.gdshader")
	mine_stone.set_shader_parameter("stone",STONE.darkened(.17))
	slate.shader=preload("res://assets/foundry_slate.gdshader")
	masonry.shader=preload("res://assets/foundry_surface.gdshader")
	masonry.set_shader_parameter("surface_map",preload("res://assets/district/salvage/stone_wall_pt_2.png"))
	masonry.set_shader_parameter("tint",Color("#d6c8b8"))
	sites={"forge":Vector2(-9,23),"clinic":Vector2(8,18),"inn":Vector2(14,30),
		"mine":Vector2(rng.randf_range(-29,-22),rng.randf_range(2,7)),
		"convoy":Vector2(rng.randf_range(24,30),rng.randf_range(6,11)),
		"bridge":Vector2(bridge_x,river(bridge_x)),"ford":Vector2(ford_x,river(ford_x)),
		"cathedral":Vector2(-9,-30),"palace":Vector2(21,-35),"depot_yard":Vector2(35,20)}
	sites["ruin"]=Vector2(rng.randf_range(-34,-25),rng.randf_range(-27,-18))
	sites["mill"]=Vector2(rng.randf_range(-32,-24),rng.randf_range(24,31))
	sites["lodge"]=Vector2(rng.randf_range(25,32),rng.randf_range(-26,-21))
	var square:=Vector2(-1,25)
	trail([sites.forge+Vector2(0,4),square,sites.clinic+Vector2(0,4),sites.inn+Vector2(0,4)])
	trail([square,Vector2(bridge_x,10),sites.bridge,Vector2(bridge_x,-19),sites.cathedral+Vector2(0,4)])
	trail([square,sites.mine+Vector2(0,3)])
	trail([sites.clinic+Vector2(0,4),sites.convoy,sites.ford,Vector2(ford_x,-20),sites.cathedral+Vector2(0,4)])
	trail([sites.cathedral+Vector2(0,4),sites.palace+Vector2(0,4)])
	trail([sites.ruin,sites.cathedral+Vector2(0,4)])
	trail([sites.mill+Vector2(0,4),sites.forge+Vector2(0,4)])
	trail([sites.lodge+Vector2(0,4),sites.palace+Vector2(0,4)])
	trail([sites.convoy,Vector2(32,15),sites.depot_yard])
	terrain()
	water()
	bridge()
	for x in range(-47,48):
		if absf(x-bridge_x)>2.1 and absf(x-ford_x)>2.5:
			collider(self,Vector3(x,-.15,river(x)),Vector3(1.02,2.7,1.1))
	house("forge",Color("#713f37"))
	house("clinic",Color("#496968"))
	house("inn",Color("#675449"))
	house("mill",Color("#595b4a"))
	house("lodge",Color("#505a64"))
	landmarks()
	depot_yard()
	village_details()
	old_aqueduct()
	scatter()
	preload("res://scripts/world/meadow.gd").grow(self,seed_value)
	lighting()
	for side:int in [-1,1]:
		collider(self,Vector3(side*47,2,0),Vector3(1,9,95))
		collider(self,Vector3(0,2,side*47),Vector3(95,9,1))

func trail(stops:Array)->void:
	var path:=PackedVector2Array()
	path.append(stops[0])
	for i in range(1,stops.size()):
		var a:Vector2=stops[i-1]
		var b:Vector2=stops[i]
		if a.distance_to(b)>12:
			path.append((a+b)*.5+(b-a).normalized().orthogonal()*rng.randf_range(-2.3,2.3))
		path.append(b)
	roads.append(path)

func road_distance(p:Vector2)->float:
	var best:=100.0
	for path:PackedVector2Array in roads:
		for i in range(1,path.size()):
			var d:=Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i]).distance_to(p)
			best=minf(best,d)
	return best

func terrain()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts:=PackedVector3Array()
	var cols:=PackedColorArray()
	var paving:=PackedFloat32Array()
	for iz in range(97):
		for ix in range(97):
			var x:=float(ix-48)
			var z:=float(iz-48)
			var h:=elevation(x,z)
			var grain:=noise.get_noise_2d(x,z)*.5+.5
			var c:=Color("#394844").lerp(Color("#827757"),grain)
			c=c.lerp(Color("#69605c"),smoothstep(.2,1.3,h))
			var path_weight:=1.0-smoothstep(1.25,2.55,road_distance(Vector2(x,z)))
			c=c.lerp(Color("#ae9070"),path_weight*.90)
			var town:=1.0-smoothstep(16.0,23.0,Vector2(x,z).distance_to(Vector2(1,23)))
			var close:=1.0-smoothstep(5.0,11.0,Vector2(x,z).distance_to(sites.cathedral))
			paving.append(path_weight*maxf(town,close))
			c=c.lerp(Color("#4d6262"),smoothstep(.05,1.1,-h))
			pts.append(Vector3(x,h,z))
			cols.append(c)
	for z in 96:
		for x in 96:
			var i:=z*97+x
			for k:int in [i,i+1,i+97,i+1,i+98,i+97]:
				st.set_color(cols[k])
				st.set_uv(Vector2(paving[k],0))
				st.add_vertex(pts[k])
	st.generate_normals()
	st.index()
	var n:=MeshInstance3D.new()
	n.mesh=st.commit()
	var soil:=ShaderMaterial.new()
	soil.shader=preload("res://assets/valley_soil.gdshader")
	n.material_override=soil
	add_child(n)
	n.create_trimesh_collision()

func water()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-48,48):
		for lane in range(-4,4):
			for corner:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
				var xx:=x+corner.x
				var across:=lane+corner.y
				var z:=river(xx)+across
				# The water bed is level across the centre and rises towards both banks.
				var bed:=lerpf(-1.45,-.45,1.0-smoothstep(1.8,3.5,absf(xx-ford_x)))
				var depth:float=-.57-lerpf(bed,0.,smoothstep(2.1,5.3,absf(across)))
				st.set_uv(Vector2(depth,across))
				st.add_vertex(Vector3(xx,-.57,z))
	st.generate_normals()
	var n:=MeshInstance3D.new()
	n.mesh=st.commit()
	n.material_override=ShaderMaterial.new()
	n.material_override.shader=preload("res://assets/valley_water.gdshader")
	add_child(n)

func bridge()->void:
	var g:=group(Vector3(bridge_x,0,river(bridge_x)))
	g.add_child(bridge_cover)
	pitched_roof(bridge_cover,1.87,1.06,6.20,2.57)
	for side:int in [-1,1]:
		for z:float in [-2.83,0.,2.83]:
			box(bridge_cover,Vector3(side*1.48,1.28,z),Vector3(.18,2.56,.18),WOOD)
			beam(bridge_cover,Vector3(side*1.48,2.04,z),Vector3(side*.96,2.57,z),.13,WOOD)
		box(bridge_cover,Vector3(side*1.48,2.48,0),Vector3(.21,.25,6.08),WOOD)
	# Hang both standards from the roof so the cutaway also clears them.
	for side:float in [-1.,1.]:
		var x:=side*1.23
		var dye:=Color("#843348")
		beam(bridge_cover,Vector3(x-.24,2.62,3.03),Vector3(x+.24,2.62,3.03),.055,COPPER)
		box(bridge_cover,Vector3(x,2.22,3.02),Vector3(.40,.75,.044),dye)
		for stripe:float in [-1.,1.]:
			box(bridge_cover,Vector3(x+stripe*.126,1.81,3.02),Vector3(.147,.19,.044),dye)
			beam(bridge_cover,Vector3(x,2.12,3.055),Vector3(x+stripe*.115,2.30,3.055),.031,COPPER)
	# Customs counters shelter the approaches, leaving the bridge deck passable.
	for side:float in [-1.,1.]:
		var stall:=group(point(sites.bridge+Vector2(2.55*side,8.9)))
		solid(stall,Vector3(0,.58,0),Vector3(1.55,1.16,.8),WOOD)
		box(stall,Vector3(0,1.19,0),Vector3(1.65,.09,.86),PLANK)
		for x:float in [-.58,.58]:
			box(stall,Vector3(x,.57,.408),Vector3(.078,1.13,.04),COPPER)
		if side<0:
			box(stall,Vector3(-.34,1.27,.08),Vector3(.43,.072,.34),Color("#86544b"))
			post(stall,Vector3(.32,1.27,-.08),Vector3(.32,.09,.28),IRON)
			beam(stall,Vector3(.32,1.29,-.08),Vector3(.32,1.69,-.08),.037,COPPER)
			beam(stall,Vector3(.08,1.65,-.08),Vector3(.56,1.68,-.08),.031,COPPER)
			for x:float in [.08,.56]:
				for end:float in [-.075,.075]:
					beam(stall,Vector3(x,1.65,-.08),Vector3(x+end,1.44,-.08),.012,IRON)
				post(stall,Vector3(x,1.43,-.08),Vector3(.19,.032,.16),COPPER)
	collider(g,Vector3(0,-.09,0),Vector3(3.2,.25,12))
	for i in 28:
		box(g,Vector3(0,.018,i*.43-5.8),Vector3(3.15,.08,.405),PLANK.darkened(rng.randf_range(0,.18)))
	for side:int in [-1,1]:
		box(g,Vector3(side*1.53,.92,0),Vector3(.12,.13,12.0),WOOD)
		for z:int in [-5,-3,0,3,5]:
			post(g,Vector3(side*1.5,-.05,z),Vector3(.23,2.18,.23),WOOD)
			beam(g,Vector3(side*1.54,-.7,z),Vector3(side*1.54,.02,z+1.0),.16,WOOD)
		collider(g,Vector3(side*1.54,.45,0),Vector3(.14,1,11.9))

func point(p:Vector2)->Vector3:
	return Vector3(p.x,elevation(p.x,p.y),p.y)

func house(id:String,tint:Color)->void:
	var c:Vector2=sites[id]
	var g:=group(point(c))
	var cover:=Node3D.new()
	g.add_child(cover)
	buildings[id]=cover
	box(g,Vector3(0,.024,0),Vector3(6.9,.06,5.7),WOOD)
	for j in 12:
		box(g,Vector3(0,.061,j*.46-2.55),Vector3(6.7,.025,.445),PLANK.darkened(rng.randf_range(.12,.25)))
	box(g,Vector3(0,1.24,-2.78),Vector3(6.9,2.48,.18),STONE).material_override=masonry
	collider(g,Vector3(0,1.24,-2.78),Vector3(6.9,2.48,.18))
	for side:int in [-1,1]:
		var host:Node3D=cover if side==1 else g
		box(host,Vector3(side*3.35,1.24,0),Vector3(.17,2.48,5.6),STONE).material_override=masonry
		collider(g,Vector3(side*3.35,1.24,0),Vector3(.17,2.48,5.6))
		var p:=Vector3(side*2.13,1.24,2.75)
		box(cover,p,Vector3(2.48,2.48,.18),tint).material_override=masonry
		for row in 5:
			var jamb:=box(cover,Vector3(side*.94,.23+row*.44,2.85),Vector3(.31,.40,.26),Color("#a69887"))
			jamb.rotation.z=side*.01*(row%2)
		collider(g,p,Vector3(2.48,2.48,.18))
		for line in 3:
			var z:float=-1.87+1.87*line
			box(host,Vector3(side*3.46,1.25,z),Vector3(.16,2.5,.15),WOOD)
		for band in 3:
			box(host,Vector3(side*3.45,.17+band*.17,0),Vector3(.18,.14,5.65),STONE.darkened(band*.08))
		beam(host,Vector3(side*3.48,.55,-1.8),Vector3(side*3.48,2.23,-.05),.10,WOOD)
		for z:float in [-2.8,2.79]:
			box(cover,Vector3(side*3.30,1.26,z),Vector3(.2,2.55,.23),WOOD)
		box(cover,Vector3(side*2.2,1.55,2.88),Vector3(.95,.76,.08),IRON)
		var pane:=box(cover,Vector3(side*2.2,1.56,2.935),Vector3(.75,.52,.035),Color("#cb9563") if id!="clinic" else TEAL.darkened(.55))
		if id=="clinic":clinic_windows.append(pane)
		box(cover,Vector3(side*2.2,1.56,2.96),Vector3(.065,.58,.04),WOOD)
	upper_house(cover,id)
	box(cover,Vector3(0,2.48,2.78),Vector3(2.2,.25,.28),WOOD)
	for row in 2:
		box(g,Vector3(0,.48+row*.23,-2.66),Vector3(6.59,.12,.09),WOOD)
	box(g,Vector3(0,2.22,-2.64),Vector3(6.62,.16,.12),WOOD)
	if id=="forge":
		for j in 2:
			var x:float=-2.55+j*1.25
			var top:float=6.8+j*.97
			box(cover,Vector3(x,top*.5,-1.8),Vector3(.77,top,.83),Color("#514454"))
			for y:float in [top-1.3,top-.48,top]:
				box(cover,Vector3(x,y,-1.8),Vector3(.93,.16,.99),COPPER,true)
			box(cover,Vector3(x,top+.086,-1.8),Vector3(.62,.035,.68),IRON.darkened(.65))
			chimney_smoke(cover,Vector3(x,top+.12,-1.8),j)
		var jib:=Vector3(3.1,4.15,4.45)
		beam(cover,Vector3(3.1,4.15,2.65),jib,.16,WOOD)
		beam(cover,Vector3(3.1,3.06,2.65),jib,.13,WOOD)
		beam(cover,jib,jib-Vector3.UP*1.1,.046,IRON)
		box(cover,jib-Vector3.UP*1.13,Vector3(.28,.1,.13),COPPER,true)
		solid(g,Vector3(-2.2,.77,-1.7),Vector3(1.7,1.5,1.45),STONE)
		box(g,Vector3(-2.2,.72,-.94),Vector3(1.1,.62,.10),EMBER)
		box(g,Vector3(-2.2,.70,-.875),Vector3(.79,.45,.06),EMBER).material_override=enamel(EMBER)
		lamp(g,Vector3(-2.15,1.,-.70),EMBER,1.25)
		table(g,Vector3(1.9,0,-1.45))
		for j in 3:
			post(g,Vector3(1.5+j*.27,.94,-1.43),Vector3(.2,.18,.24),COPPER)
		# Sleeping loft with an access ladder above the forge's storage wall.
		solid(g,Vector3(-1.8,1.88,1.1),Vector3(2.8,.14,1.9),WOOD)
		box(g,Vector3(-2,2.03,1),Vector3(1.9,.19,1.0),tint)
		for j in 6:
			box(g,Vector3(-.42,.20+j*.30,1.85),Vector3(.53,.08,.12),PLANK)
		for side:int in [-1,1]:
			box(g,Vector3(-.42+side*.28,.96,1.85),Vector3(.08,1.94,.12),WOOD)
	elif id=="clinic":
		for x:float in [-1.8,1.8]:
			bed(g,Vector3(x,0,-.95),Color("#879c93"))
		for x:float in [-1.8,1.8]:
			beam(g,Vector3(x,.86,-2.1),Vector3(x,1.65,-2.1),.06,COPPER)
			box(g,Vector3(x,1.64,-2.10),Vector3(.60,.065,.09),COPPER)
			rock(g,Vector3(x+.22,1.46,-2.1),Vector3(.15,.30,.14),Color("#c0b192"))
			box(g,Vector3(x,.76,-.64),Vector3(1.13,.04,.82),Color("#48645e"))
			beam(g,Vector3(x,1.16,-2.60),Vector3(0,1.16,-2.60),.055,COPPER)
		box(g,Vector3(-3.13,1.29,.20),Vector3(.38,.1,2.32),PLANK)
		for j in 6:
			post(g,Vector3(-3.07,1.49,-.67+j*.30),Vector3(.15,.31,.15),[Color("#6c9289"),Color("#a58364")][j%2])
		clinic_light=lamp(g,Vector3(0,1.65,-1.75),TEAL,0.0)
		box(g,Vector3(0,1.13,-2.62),Vector3(.8,1.18,.21),IRON)
		box(cover,Vector3(.8,2.06,2.95),Vector3(.38,.10,.06),TEAL)
		box(cover,Vector3(.8,2.06,2.95),Vector3(.10,.38,.06),TEAL)
	else:
		bed(g,Vector3(-2,0,-1),Color("#804e43"))
		if id=="inn":
			box(g,Vector3(-2,.64,-2.1),Vector3(1.25,.93,.11),PLANK)
			box(g,Vector3(-2,.744,-.36),Vector3(1.14,.045,.56),Color("#405f64"))
			for z:float in [-.56,-.45]:
				box(g,Vector3(-2,.77,z),Vector3(1.14,.012,.035),Color("#dcb77d"))
		table(g,Vector3(1.63,0,-.95))
		for z:float in [-.12,-1.9]:
			box(g,Vector3(1.6,.3,z),Vector3(1.52,.19,.42),WOOD)
	PROPS.furnish(id,g,cover)

func chimney_smoke(cover:Node3D,mouth:Vector3,index:int)->void:
	var soot:=CPUParticles3D.new()
	soot.position=mouth
	soot.amount=10
	soot.lifetime=2.8
	soot.preprocess=2.8
	soot.use_fixed_seed=true
	soot.seed=91+index
	soot.mesh=meshes.rock
	soot.direction=Vector3(.28,1.,-.16)
	soot.spread=12.
	soot.gravity=Vector3(.17,.06,-.09)
	soot.initial_velocity_min=.76
	soot.initial_velocity_max=1.22
	soot.scale_amount_min=.39
	soot.scale_amount_max=.74
	var ramp:=Gradient.new()
	ramp.colors=PackedColorArray([Color("#67607175"),Color("#8c879259"),Color("#afabb300")])
	ramp.offsets=PackedFloat32Array([0.,.42,1.])
	soot.color_ramp=ramp
	var mat_soot:=StandardMaterial3D.new()
	mat_soot.vertex_color_use_as_albedo=true
	mat_soot.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_soot.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	soot.material_override=mat_soot
	soot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cover.add_child(soot)

func enamel(color:Color)->StandardMaterial3D:
	var key:="enamel"+color.to_html()
	if not materials.has(key):
		var m:=StandardMaterial3D.new()
		m.albedo_color=color
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=.72
		m.roughness=.47
		materials[key]=m
	return materials[key]

func emblem(parent:Node3D,outline:PackedVector2Array,material:Material)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices:=Geometry2D.triangulate_polygon(outline)
	for i in range(0,indices.size(),3):
		for offset:int in [2,1,0]:
			var v:=outline[indices[i+offset]]
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(v.x,v.y,0))
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=material
	parent.add_child(node)
	return node

func pitched_roof(parent:Node3D,span:float,rise:float,depth:float,eaves:float)->void:
	for side:int in [-1,1]:
		var roof:=box(parent,Vector3(side*span*.5,eaves+rise*.5,0),Vector3(Vector2(span,rise).length()+.06,.16,depth),IRON)
		roof.rotation.z=-side*atan2(rise,span)
		roof.material_override=slate
		for end_sign:int in [-1,1]:
			var z:=end_sign*(depth*.5+.012)
			beam(parent,Vector3(side*span,eaves,z),Vector3(0,eaves+rise,z),.13,WOOD)
		box(parent,Vector3(side*span,eaves,0),Vector3(.14,.18,depth),WOOD)
	box(parent,Vector3(0,eaves+rise+.07,0),Vector3(.18,.17,depth+.09),Color("#81615c"),true)

func upper_house(cover:Node3D,id:String)->void:
	var wall:Color={"forge":Color("#ce9866"),"clinic":Color("#c4c3a3"),"inn":Color("#dfb681"),"mill":Color("#c6ad82"),"lodge":Color("#a7b5b0")}[id]
	var top:=3.58 if id in ["forge","mill"] else 4.06
	var rise:=2.35 if id in ["clinic","inn"] else 1.88
	var half:=3.51
	box(cover,Vector3(0,(top+2.5)*.5,0),Vector3(half*2,top-2.5,5.85),wall)
	piece(cover,meshes.gable,Vector3(0,top+rise*.5,0),Vector3(half*2,rise,5.85),wall)
	pitched_roof(cover,3.91,rise+.21,6.48,top-.21)
	for y:float in [2.51,top]:
		box(cover,Vector3(0,y,0),Vector3(7.2,.17,5.99),WOOD)
	for x:float in [-3.42,-1.74,0.,1.74,3.42]:
		var apex:=top+rise*(1.0-absf(x)/half)
		for side:int in [-1,1]:
			box(cover,Vector3(x,(2.5+apex)*.5,side*2.94),Vector3(.15,apex-2.5,.13),WOOD)
		if absf(x)>1.7:
			beam(cover,Vector3(x,2.59,2.96),Vector3(x-signf(x)*1.54,top-.08,2.96),.105,WOOD)
	for side:int in [-1,1]:
		for z:float in [-2.78,0.,2.78]:
			box(cover,Vector3(side*half,(top+2.5)*.5,z),Vector3(.13,top-2.5,.15),WOOD)
		for z:float in [-1.45,1.45]:
			var p:=Vector3(side*(half+.025),(top+2.5)*.5,z)
			box(cover,p,Vector3(.09,.80,.79),WOOD)
			var glass:=box(cover,p+Vector3.RIGHT*side*.062,Vector3(.06,.61,.58),EMBER)
			glass.material_override=enamel(Color("#f7b567"))
			if id=="clinic":clinic_windows.append(glass)
			box(cover,p+Vector3.RIGHT*side*.1,Vector3(.045,.64,.065),WOOD)
	for side:int in [-1,1]:
		beam(cover,Vector3(side*2.75,top+.12,2.95),Vector3(side*.75,top+rise*.70,2.95),.14,WOOD)
	if id=="forge" or id=="clinic":
		guild_sign(cover,id)
	else:
		var attic:=box(cover,Vector3(0,top+.55,2.98),Vector3(.62,.67,.09),EMBER)
		attic.material_override=enamel(Color("#ffd28f"))
		box(cover,Vector3(0,top+.55,3.04),Vector3(.08,.73,.07),WOOD)
	if id=="inn" or id=="clinic":
		var dormer:=Node3D.new()
		cover.add_child(dormer)
		dormer.position=Vector3(2.75,top+.16,-.6)
		dormer.rotation.y=PI*.5
		box(dormer,Vector3(0,.34,0),Vector3(1.42,.68,1.48),wall)
		piece(dormer,meshes.gable,Vector3(0,1.,0),Vector3(1.42,.68,1.48),wall)
		pitched_roof(dormer,.91,.82,1.82,.55)
		box(dormer,Vector3(0,.48,.78),Vector3(.67,.76,.09),WOOD)
		var glass:=box(dormer,Vector3(0,.48,.84),Vector3(.48,.57,.04),EMBER)
		glass.material_override=enamel(Color("#edbc78"))
		if id=="clinic":clinic_windows.append(glass)

func guild_sign(cover:Node3D,id:String)->void:
	var signboard:=Node3D.new()
	cover.add_child(signboard)
	signboard.position=Vector3(1.65,2.91,3.72)
	beam(cover,Vector3(1.65,3.84,2.87),Vector3(1.65,3.84,3.83),.12,WOOD)
	beam(cover,Vector3(1.65,3.42,2.87),Vector3(1.65,3.82,3.65),.09,COPPER)
	for x:float in [-.48,.48]:
		beam(signboard,Vector3(0,.92,0),Vector3(x,.50,0),.048,IRON)
	var rim:=PackedVector2Array([Vector2(-.94,.36),Vector2(-.73,.57),Vector2(.73,.57),Vector2(.94,.36),Vector2(.88,-.33),Vector2(0,-.67),Vector2(-.88,-.33)])
	emblem(signboard,rim,mat(COPPER,true))
	var plate:=emblem(signboard,rim,mat(Color("#29343a")))
	plate.position.z=.025
	plate.scale=Vector3(.91,.84,1)
	var glyph:PackedVector2Array
	if id=="forge":
		glyph=PackedVector2Array([Vector2(-.72,.20),Vector2(.57,.2),Vector2(.57,.04),Vector2(.32,-.02),Vector2(.15,-.20),Vector2(.32,-.29),Vector2(.32,-.35),Vector2(-.39,-.35),Vector2(-.39,-.26),Vector2(-.21,-.15),Vector2(-.25,-.05),Vector2(-.48,0)])
	else:
		glyph=PackedVector2Array([Vector2(-.57,.10),Vector2(.06,.10),Vector2(.42,.45),Vector2(.55,.34),Vector2(.32,.10),Vector2(.54,.10),Vector2(.46,-.10),Vector2(.18,-.27),Vector2(.28,-.33),Vector2(.28,-.38),Vector2(-.28,-.38),Vector2(-.28,-.33),Vector2(-.16,-.27),Vector2(-.44,-.11)])
	var icon:=emblem(signboard,glyph,enamel(EMBER if id=="forge" else TEAL))
	icon.position.z=.05
	if id=="clinic":clinic_sign=icon

func table(g:Node3D,p:Vector3)->void:
	solid(g,p+Vector3(0,.78,0),Vector3(1.85,.15,.80),PLANK)
	for side:int in [-1,1]:
		box(g,p+Vector3(side*.72,.39,0),Vector3(.15,.78,.55),WOOD)

func bed(g:Node3D,p:Vector3,tint:Color)->void:
	solid(g,p+Vector3(0,.33,0),Vector3(1.18,.59,2.25),WOOD)
	box(g,p+Vector3(0,.65,0),Vector3(1.12,.14,2.18),tint)
	box(g,p+Vector3(0,.75,-.71),Vector3(.83,.13,.43),Color("#b7ad94"))

func lamp(g:Node3D,p:Vector3,c:Color,energy:float)->OmniLight3D:
	var light:=OmniLight3D.new()
	light.position=p
	light.light_color=c
	light.light_energy=energy
	light.omni_range=6
	g.add_child(light)
	return light

func landmarks()->void:
	for id:String in ["cathedral","palace"]:
		var g:=group(point(sites[id]))
		var cathedral:=id=="cathedral"
		var stone:=Color("#515566") if cathedral else Color("#464e59")
		solid(g,Vector3(0,2.4,-2),Vector3(10,4.8,5),stone)
		for side:int in [-1,1]:
			var x:=side*4.4
			post(g,Vector3(x,3,0),Vector3(2.1,6,2.1),stone)
			post(g,Vector3(x,5.8,0),Vector3(2.35,.28,2.35),COPPER)
			if cathedral:
				var steeple:=piece(g,meshes.spire,Vector3(x,7.4,0),Vector3(2.6,3.1,2.6),IRON)
				steeple.rotation.y=PI/8
				beam(g,Vector3(side*2.2,3.6,.66),Vector3(0,5.72,.66),.23,COPPER)
			else:
				for j in 4:
					box(g,Vector3(x+cos(j*PI/2)*.85,6.26,sin(j*PI/2)*.85),Vector3(.50,.67,.50),stone)
			box(g,Vector3(x,3.9,1.03),Vector3(.33,1.8,.07),TEAL.darkened(.4))
			box(g,Vector3(side*2.3,2.35,.62),Vector3(.9,2.9,.10),Color("#77435b") if cathedral else Color("#915438"))
		box(g,Vector3(0,1.45,.58),Vector3(2.6,2.9,.17),WOOD)
		for j in 3:
			box(g,Vector3(0,.45+.81*j,.70),Vector3(2.55,.10,.08),IRON)
		if cathedral:
			cathedral_front(g,stone)
		for j in (0 if cathedral else 5):
			var height:=1.45-absf(j-2)*.25
			box(g,Vector3((j-2)*.34,3.65+height*.3,.60),Vector3(.25,height,.12),[TEAL,COPPER,Color("#bf6984")][j%3])
	var mine:=group(point(sites.mine))
	for j in 12:
		var angle:=PI*float(j)/11
		rock(mine,Vector3(cos(angle)*4.4,1,-sin(angle)*3),Vector3(3.4,rng.randf_range(3.1,5.6),3),STONE.darkened(.22)).material_override=mine_stone
	box(mine,Vector3(0,1.4,-1.4),Vector3(3,2.8,.2),IRON.darkened(.6))
	for side:int in [-1,1]:
		box(mine,Vector3(side*1.55,1.48,-.8),Vector3(.43,2.96,.64),WOOD)
		box(mine,Vector3(side*.68,.06,2.4),Vector3(.09,.1,7),IRON,true)
	box(mine,Vector3(0,2.95,-.8),Vector3(3.71,.45,.7),WOOD)
	for j in 11:
		box(mine,Vector3(0,.045,j*.54-.5),Vector3(1.8,.06,.15),WOOD)
	# A loaded tram sits on the rails. The loading side stays open toward the cell rack.
	var tram:=group(point(sites.mine+Vector2(0,.95)))
	for x:float in [-.68,.68]:
		for z:float in [-.53,.53]:
			var wheel:=post(tram,Vector3(x,.33,z),Vector3(.54,.13,.54),IRON)
			wheel.rotation.z=PI*.5
			var hub:=post(tram,Vector3(x*1.11,.33,z),Vector3(.19,.05,.19),COPPER)
			hub.rotation.z=PI*.5
	box(tram,Vector3(0,.52,0),Vector3(1.48,.18,1.56),IRON)
	for side:float in [-1.,1.]:
		var plank:=box(tram,Vector3(side*.71,.82,0),Vector3(.10,.60,1.64),PLANK)
		plank.rotation.z=-side*.14
		box(tram,Vector3(0,.81,side*.77),Vector3(1.45,.59,.10),WOOD)
		box(tram,Vector3(side*.75,1.11,0),Vector3(.13,.08,1.7),COPPER)
	for i in 9:
		var x:float=(i%3-1)*.38
		var z:float=(floori(i/3.)-1)*.42
		rock(tram,Vector3(x,.99+(.15 if i==4 else 0.),z),Vector3(.51,.49,.53),[IRON,STONE,COPPER][i%3])
	collider(tram,Vector3(0,.60,0),Vector3(1.48,1.07,1.6))
	beam(mine,Vector3(-1.55,2.63,-.76),Vector3(-.85,2.63,.45),.10,IRON)
	beam(mine,Vector3(-.85,2.63,.45),Vector3(-.85,2.20,.45),.032,COPPER)
	post(mine,Vector3(-.85,2.04,.45),Vector3(.29,.29,.29),Color("#ffc66c")).material_override=enamel(Color("#ffc66c"))
	for y:float in [1.88,2.2]:
		post(mine,Vector3(-.85,y,.45),Vector3(.34,.065,.34),IRON)
	var convoy:=group(point(sites.convoy))
	for j in 2:
		var x:=j*3.9
		PROPS.place(convoy,PROPS.WAGON,Vector3(x,0,-2),1.43)
		collider(convoy,Vector3(x,.65,-2),Vector3(1.7,1.3,2.64))
	# Furnace exhaust and the water intake make the industrial district readable at a distance.
	var yard:=group(point(sites.forge+Vector2(-5,-3)))
	for j in 2:
		post(yard,Vector3(j*1.45,1.9,0),Vector3(1.2,3.8+j,1.2),IRON)
		for k in 4:
			post(yard,Vector3(j*1.45,.76+k*.84,0),Vector3(1.31,.11,1.31),COPPER)
	lamp(yard,Vector3(0,2,1.6),EMBER,2.1)
	var intake_x:float=sites.forge.x-5
	var end_z:=river(intake_x)+2
	beam(self,Vector3(intake_x,.49,sites.forge.y-3),Vector3(intake_x,.49,end_z),.37,IRON)
	for j in 11:
		var z:=lerpf(end_z,sites.forge.y-3,j/10.)
		box(self,Vector3(intake_x,.46,z),Vector3(.52,.53,.13),COPPER)
	for j in 16:
		var z:float=sites.forge.y+4.2+j*.43
		for side:int in [-1,1]:
			box(self,Vector3(sites.forge.x+side*.66,.029,z),Vector3(.12,.018,.36),WOOD.darkened(.2))

func depot_yard()->void:
	var g:=group(point(sites.depot_yard))
	var paving:=masonry.duplicate() as ShaderMaterial
	paving.set_shader_parameter("surface_map",preload("res://assets/district/salvage/concrete_wall_21.png"))
	paving.set_shader_parameter("metres_per_tile",3.8)
	box(g,Vector3(0,.015,0),Vector3(13,.05,13),STONE).material_override=paving
	PROPS.place(g,PROPS.DEPOT,Vector3(2.65,.04,-2.99),8.4)
	collider(g,Vector3(2.65,4.2,-2.99),Vector3(6.12,8.4,7.14))
	PROPS.place(g,PROPS.CAR,Vector3(-3.80,.05,.12),1.37,.16)
	var car_collision:=Node3D.new()
	g.add_child(car_collision)
	car_collision.position=Vector3(-3.80,0,.12)
	car_collision.rotation.y=.16
	collider(car_collision,Vector3(0,.64,0),Vector3(1.39,1.28,3.25))
	PROPS.place(g,PROPS.DISH,Vector3(4.58,.04,3.58),2.25,-.78)
	PROPS.place(g,PROPS.CRATE,Vector3(3.13,.04,4.68),.78,.12)
	PROPS.place(g,PROPS.FUEL,Vector3(1.96,.04,4.22),.87)
	PROPS.place(g,preload("res://assets/district/salvage/cardboard_box_1.glb"),Vector3(2.5,.045,2.75),.56,.25)
	PROPS.place(g,preload("res://assets/district/salvage/lever_etx_2.glb"),Vector3(3.17,.82,4.68),.28,-.52)
	PROPS.place(g,PROPS.DRAIN,Vector3(-.57,.043,3.47),.035)
	for x:float in [-4.8,-2.9,0.9]:
		PROPS.place(g,PROPS.BOLLARD,Vector3(x,.04,5.96),.63)
		collider(g,Vector3(x,.32,5.96),Vector3(.22,.64,.22))

func cathedral_front(g:Node3D,stone:Color)->void:
	var dress:=Color("#a49586")
	piece(g,meshes.gable,Vector3(0,5.87,-2),Vector3(7.65,2.20,5.04),stone)
	var nave:=Node3D.new()
	g.add_child(nave)
	nave.position.z=-2
	pitched_roof(nave,3.97,2.33,5.5,4.74)
	for side:int in [-1,1]:
		box(g,Vector3(side*1.48,1.05,.76),Vector3(.33,2.10,.32),dress)
		var a:=Vector3(side*1.48,2.1,.78)
		for p:Vector2 in [Vector2(1.34,2.63),Vector2(.87,3.23),Vector2(0,3.80)]:
			var b:=Vector3(side*p.x,p.y,.78)
			beam(g,a,b,.30,dress)
			a=b
	var center:=Vector3(0,4.96,.80)
	var glass:=enamel(Color("#db729b"))
	for i in 12:
		var angle:=TAU*i/12.
		var next:=TAU*(i+1)/12.
		var spoke:=Vector3(cos(angle),sin(angle),0)
		beam(g,center+spoke*1.04,center+Vector3(cos(next),sin(next),0)*1.04,.16,dress)
		var petal:=emblem(g,PackedVector2Array([Vector2(.19,0),Vector2(.58,.15),Vector2(.89,0),Vector2(.58,-.15)]),glass)
		petal.position=center
		petal.rotation.z=angle
	var jewel:=emblem(g,PackedVector2Array([Vector2(-.19,0),Vector2(0,.21),Vector2(.19,0),Vector2(0,-.21)]),enamel(Color("#ffd79c")))
	jewel.position=center

func leaf_cluster()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices:=PackedVector3Array()
	var rng_shape:=RandomNumberGenerator.new()
	rng_shape.seed=419
	const SIDES:=12
	for row in 5:
		var radius:float=[.08,.49,.56,.39,.07][row]
		for j in SIDES:
			var angle:=TAU*(j+.33*(row%2))/SIDES
			var r:=radius*rng_shape.randf_range(.76,1.24)
			vertices.append(Vector3(cos(angle)*r, -.42+.22*row+rng_shape.randf_range(-.062,.065),sin(angle)*r))
	for row in 4:
		for j in SIDES:
			var a:=row*SIDES+j
			var b:=row*SIDES+(j+1)%SIDES
			for ids:Array in [[a,b,a+SIDES],[b,b+SIDES,a+SIDES]]:
				var light:=rng_shape.randf_range(.68,.96)+.035*row
				for i:int in ids:
					st.set_smooth_group(-1)
					st.set_color(Color(light,light,light*.98))
					st.add_vertex(vertices[i])
	for j in SIDES:
		var k:=(j+1)%SIDES
		for vertex:Vector3 in [vertices[4*SIDES+j],vertices[4*SIDES+k],Vector3(0,.48,0),vertices[k],vertices[j],Vector3(0,-.48,0)]:
			st.set_smooth_group(-1)
			st.set_color(Color("#e5e5db"))
			st.add_vertex(vertex)
	st.generate_normals()
	return st.commit()

func scatter()->void:
	var g:=group(Vector3.ZERO)
	var grass:=Color("#586a49")
	for j in 920:
		var p:=Vector2(rng.randf_range(-46,46),rng.randf_range(-46,46))
		if absf(p.y-river(p.x))<3 or road_distance(p)<2.25: continue
		if absf(p.x-35.)<7.15 and absf(p.y-20.)<7.15:continue
		var occupied:=false
		for center:Vector2 in sites.values():
			if p.distance_to(center)<6: occupied=true
		if occupied: continue
		var pos:=point(p)
		var roll:=rng.randf()
		if roll<.19:
			var h:=rng.randf_range(1.8,4.8)
			var approach:Vector2=p-sites.mine
			if approach.y>1. and approach.y<13. and absf(approach.x-approach.y*.26)<6.5:continue
			var tip:=pos+Vector3(.3,h,0)
			beam(g,pos,tip,.14+h*.035,WOOD.darkened(.42))
			for side:int in [-1,1]:
				var branch:=pos.lerp(tip,.52)+Vector3(side*.78,.85,.24)
				beam(g,pos.lerp(tip,.45),branch,.105,WOOD.darkened(.38))
				beam(g,branch,branch+Vector3(side*.22,.68,-.22),.062,WOOD.darkened(.46))
				if j%5!=0:
					var leaves:Color=[Color("#48584e"),Color("#68694e"),Color("#76644e")][j%3]
					var crown:=piece(g,meshes.leaves,branch+Vector3(side*.16,.46,0),Vector3(h*.62,h*.44,h*.57),leaves)
					crown.rotation.y=j*.68
					var spray:=piece(g,meshes.leaves,branch+Vector3(side*.40,.16,.31),Vector3(h*.36,h*.28,h*.40),leaves.darkened(.10))
					spray.rotation.y=j+side
			if j%5!=0:
				piece(g,meshes.leaves,tip-Vector3.UP*.12,Vector3(h*.64,h*.51,h*.65),Color("#75815d"))
			collider(self,pos+Vector3.UP*h*.48,Vector3(.29,h,.29))
		elif roll<.48:
			var extent:=Vector3(rng.randf_range(.68,2.6),rng.randf_range(.46,1.45),rng.randf_range(.75,2.4))
			rock(g,pos,extent,STONE.darkened(rng.randf_range(.05,.26)))
			if extent.y>1:collider(self,pos,extent*.66)
		else:
			for k in 3:
				var tuft:=piece(g,meshes.spire,pos+Vector3(k*.09,.09,0),Vector3(.075,.20+rng.randf()*.13,.056),grass)
				tuft.rotation.z=(k-1)*.34
	# A shared material lets all instances follow Nara's sightline.
	wilderness.shader=preload("res://assets/valley_canopy.gdshader")
	var groups:Dictionary={}
	for child:MeshInstance3D in g.get_children():
		var geometry:=child.mesh
		if not groups.has(geometry):groups[geometry]=[]
		var paint:=child.material_override as StandardMaterial3D
		groups[geometry].append([child.transform,paint.albedo_color])
		g.remove_child(child)
		child.free()
	for geometry:Mesh in groups:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_colors=true
		batch.use_custom_data=true
		batch.mesh=geometry
		batch.instance_count=groups[geometry].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,groups[geometry][i][0])
			batch.set_instance_color(i,groups[geometry][i][1])
			batch.set_instance_custom_data(i,Color(1. if geometry==meshes.leaves else 0.,0.,0.,1.))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.material_override=wilderness
		g.add_child(node)

func lighting()->void:
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.background_color=Color("#777b94")
	var sky:=Sky.new()
	var atmosphere:=ProceduralSkyMaterial.new()
	atmosphere.sky_top_color=Color("#718ca5")
	atmosphere.sky_horizon_color=Color("#dac4aa")
	atmosphere.ground_horizon_color=atmosphere.sky_horizon_color
	atmosphere.ground_bottom_color=Color("#6e7162")
	atmosphere.sun_angle_max=7.0
	sky.sky_material=atmosphere
	env.sky=sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c3d0df")
	env.ambient_light_energy=.56
	world.environment=env
	add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,-46,0)
	sun.light_color=Color("#ffdfb5")
	sun.light_energy=1.04
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=36
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.7
	add_child(sun)

func cutaway(p:Vector2,feet_height:=0.0,eye:=Vector3.INF)->void:
	wilderness.set_shader_parameter("hero",Vector3(p.x,feet_height+.94,p.y))
	var bridge_delta:Vector2=p-sites.bridge
	bridge_cover.visible=not (absf(bridge_delta.x+.60)<2.60 and absf(bridge_delta.y+.70)<4.30)
	for id:String in buildings:
		var delta:Vector2=p-sites[id]
		var indoors:=absf(delta.x)<3.6 and delta.y> -3 and delta.y<4.0
		var sight:=Vector3(delta.x,feet_height-buildings[id].global_position.y+1.34,delta.y)
		var behind:bool=eye.is_finite() and AABB(Vector3(-3.8,2.4,-3.12),Vector3(7.6,4.4,6.24)).intersects_segment(sight,eye-Vector3(sites[id].x,buildings[id].global_position.y,sites[id].y))!=null
		buildings[id].visible=not (indoors or behind)


func village_details()->void:
	market_stall()
	smiths_yard()
	for anchor:Vector2 in [Vector2(-6.1,28.3),Vector2(2.2,23.1),Vector2(11.8,23.9)]:
		var lantern:=group(point(anchor))
		post(lantern,Vector3(0,1.24,0),Vector3(.14,1.24,.14),Color("#594546"))
		post(lantern,Vector3(0,.20,0),Vector3(.36,.2,.36),IRON)
		for y:float in [.45,1.7,2.36]:
			post(lantern,Vector3(0,y,0),Vector3(.19,.04,.19),COPPER)
		beam(lantern,Vector3(0,2.44,0),Vector3(-.52,2.44,0),.09,IRON)
		beam(lantern,Vector3(0,2.10,0),Vector3(-.47,2.43,0),.07,COPPER)
		beam(lantern,Vector3(-.46,2.43,0),Vector3(-.46,2.23,0),.04,IRON)
		post(lantern,Vector3(-.46,2.06,0),Vector3(.24,.14,.24),EMBER).material_override=enamel(Color("#ffb566"))
		for y:float in [1.91,2.22]:
			post(lantern,Vector3(-.46,y,0),Vector3(.32,.035,.32),IRON)
		lamp(lantern,Vector3(-.46,1.92,0),EMBER,.95)
	for id:String in ["forge","clinic","inn","mill","lodge"]:
		var c:Vector2=sites[id]
		var g:=group(point(c+Vector2(-4.2,.8)))
		for j in 3:
			post(g,Vector3(j*.28-.3,.38,j*.42),Vector3(.53,.76,.53),WOOD)
			for h:float in [.19,.57]:
				post(g,Vector3(j*.28-.3,h,j*.42),Vector3(.55,.055,.55),IRON)
		var porch:=group(point(c+Vector2(0,3.5)))
		for side:int in [-1,1]:
			box(porch,Vector3(side*1.4,1.14,.68),Vector3(.12,2.28,.12),WOOD)
		box(porch,Vector3(0,2.31,.19),Vector3(3.16,.12,1.39),PLANK)
		# Hide the small awning along with its adjoining roof.
		porch.reparent(buildings[id],true)
	var mill:=group(point(sites.mill+Vector2(-4,0)))
	for j in 8:
		var sail:=box(mill,Vector3(-.12,2.6,0),Vector3(.18,.18,3.65),WOOD)
		sail.rotation.x=PI*j/8.
	var inn:=group(point(sites.inn+Vector2(-4,-1.8)))
	for j in 2:
		box(inn,Vector3(-j*3,1.2,0),Vector3(.12,2.4,.12),WOOD)
	beam(inn,Vector3(0,2.3,0),Vector3(-3,2.2,0),.032,WOOD)
	for j in 4:
		box(inn,Vector3(-.43-j*.61,1.94,0),Vector3(.46,.61,.045),[Color("#b4ad92"),Color("#897267")][j%2])
	for id:String in ["bridge","mine","ford"]:
		var c:Vector2=sites[id]
		var g:=group(point(c+Vector2(-2.7,4.2)))
		post(g,Vector3(0,1,0),Vector3(.15,2,.16),WOOD)
		box(g,Vector3(.18,1.75,0),Vector3(1.25,.33,.11),PLANK)
		for j in 3:
			box(g,Vector3(.42-j*.27,1.75,.064),Vector3(.14,.07,.024),IRON)
func market_stall()->void:
	var stall:=group(point(sites.inn+Vector2(5.2,1.2)))
	for x:float in [-1.42,1.42]:
		for z:float in [-.75,.75]:
			var height:=2.58 if z<0. else 2.19
			box(stall,Vector3(x,height*.5,z),Vector3(.11,height,.11),WOOD)
		beam(stall,Vector3(x,2.58,-.85),Vector3(x,2.17,.85),.11,WOOD)
	for i in 8:
		var dye:=Color("#97604c") if i%2==0 else Color("#c6b995")
		var x:float=(i-3.5)*.398
		var canvas:=box(stall,Vector3(x,2.38,0),Vector3(.40,.065,1.99),dye)
		canvas.rotation.x=.235
		box(stall,Vector3(x,2.06,.966),Vector3(.39,.18,.048),dye.darkened(.12))
	beam(stall,Vector3(-1.48,2.16,.84),Vector3(1.48,2.16,.84),.10,WOOD)
	box(stall,Vector3(0,.77,.20),Vector3(2.84,.13,.84),PLANK)
	for x:float in [-1.19,1.19]:
		box(stall,Vector3(x,.37,.18),Vector3(.14,.74,.67),WOOD)
	collider(stall,Vector3(0,.42,.18),Vector3(2.85,.85,.85))
	PROPS.place(stall,PROPS.PRODUCE,Vector3(-.58,.84,.12),.38,-.09)
	PROPS.place(stall,PROPS.APPLES,Vector3(.64,0,1.13),.77,.25)
	collider(stall,Vector3(.64,.37,1.13),Vector3(.53,.74,.53))
	for i in 3:
		post(stall,Vector3(.45+i*.24,.92,.20),Vector3(.17,.084,.17),Color("#996c50"))

func smiths_yard()->void:
	var yard:=group(point(sites.forge+Vector2(4.67,-.52)))
	PROPS.place(yard,PROPS.BENCH,Vector3(0,0,-.38),.93,PI*.5)
	collider(yard,Vector3(0,.44,-.38),Vector3(.75,.88,1.62))
	PROPS.place(yard,PROPS.PARTS,Vector3(.05,0,1.15),.36,.32)
	for side:int in [-1,1]:
		box(yard,Vector3(-.57,1.02,-.43+side*.76),Vector3(.09,2.04,.09),WOOD)
	box(yard,Vector3(-.57,1.77,-.43),Vector3(.11,.15,1.68),WOOD)
	for i in 4:
		var z:float=-.99+i*.36
		var length:float=.38+(i%3)*.12
		beam(yard,Vector3(-.49,1.73,z),Vector3(-.44,1.73-length,z),.045,IRON)
		box(yard,Vector3(-.44,1.73-length,z),Vector3(.12,.10,.18 if i%2==0 else .07),COPPER,true)

func old_aqueduct()->void:
	var g:=group(point(sites.ruin))
	for i in 4:
		var x:=i*2.6-4
		var h:=3.65 if i<3 else 1.42
		solid(g,Vector3(x,h*.5,0),Vector3(.88,h,.96),STONE)
		box(g,Vector3(x,.24,0),Vector3(1.25,.48,1.29),IRON)
		if i<2:
			beam(g,Vector3(x,2.78,0),Vector3(x+1.29,3.76,0),.4,STONE)
			beam(g,Vector3(x+1.29,3.76,0),Vector3(x+2.6,2.78,0),.4,STONE)
			box(g,Vector3(x+1.3,3.91,0),Vector3(2.72,.32,.96),STONE)
	for j in 10:
		var p:=Vector3(rng.randf_range(2.0,6.5),.22,rng.randf_range(-1.5,2.3))
		var block:=box(g,p,Vector3(.77,.45,.57),STONE)
		block.rotation.y=rng.randf_range(0,PI)
