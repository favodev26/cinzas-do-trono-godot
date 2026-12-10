extends Node3D
## Continuous terrain around the original, metre-resolution town.
const EXTENT := 384
const CORE := 48
const TILE := 48
const MASK_SIZE := 1024
const PLACES := {
	"orchard": Vector2(-111,108), "press": Vector2(-268,258),
	"kiln": Vector2(117,106), "signal": Vector2(280,226),
	"pines": Vector2(-123,-107), "cairn": Vector2(-284,-248),
	"reed": Vector2(126,-112), "belfry": Vector2(256,-263)
}
const REGIONS := ["Pinhais do Luto","Charneca dos Sinos","Encostas do Pomar","Chapada do Cobre"]
const PROPS := preload("res://scripts/world/district_props.gd")
var world
var rng := RandomNumberGenerator.new()
var relief := FastNoiseLite.new()
var soil := ShaderMaterial.new()
var mask := Image.create_empty(MASK_SIZE,MASK_SIZE,false,Image.FORMAT_RG8)
var routes: Array[PackedVector2Array] = []
var grain_road:=PackedVector2Array()
var outer_sites:Dictionary={}
var border_heights := {}
var heights := {}
var sails: Array[Node3D] = []
var bridges: Array[float] = []
var flocks: Array[Node3D] = []
var flock_centers: Array[Vector3] = []
var clock := 0.0
var plant_meshes:Dictionary
var plant_materials:Dictionary
var obstacle_tiles:Dictionary
var obstacle_neighborhood:=Vector2i(999,999)
var active_obstacles:Dictionary
var trunk_shape:=CylinderShape3D.new()
const STONES=preload("res://scripts/world/valley_stones.gd")
const ROCK_SIZE:=Vector3(2.9,2.1,2.1)
var rock_shapes:Array[ConcavePolygonShape3D]=[]
var settlement_levels:Dictionary

func plan(land, seed_value:int)->void:
	world=land
	rng.seed=seed_value ^ 0x516d
	relief.seed=rng.randi()
	relief.frequency=.009
	relief.fractal_gain=.36
	relief.fractal_octaves=3
	for id:String in PLACES:
		outer_sites[id]=PLACES[id]+Vector2(rng.randf_range(-18,18),rng.randf_range(-17,17))
	var sites:Dictionary=world.sites.duplicate()
	sites.merge(outer_sites)
	for id:String in PLACES:
		var center:Vector2=sites[id]
		settlement_levels[id]=raw_height(roundi(center.x),roundi(center.y))
	for pair:Array in [["mill","orchard"],["convoy","kiln"],["ruin","pines"],["lodge","reed"],
			["orchard","press"],["kiln","signal"],["pines","cairn"],["reed","belfry"],
			["orchard","kiln"],["pines","reed"],["press","signal"],["cairn","belfry"]]:
		var a:Vector2=sites[pair[0]]
		if pair[0] in ["mill","lodge"]: a+=Vector2(0,4)
		add_route(a,sites[pair[1]])
		if pair[0]=="orchard" and pair[1]=="press":grain_road=routes[-1]
	for pair:Array in [["press","cairn",-222.0],["signal","belfry",214.0]]:
		var x:float=pair[2]+rng.randf_range(-12,12)
		var center:=Vector2(x,world.river(x))
		bridges.append(x)
		add_route(sites[pair[0]],center+Vector2(0,9))
		add_route(center+Vector2(0,9),center-Vector2(0,9),false)
		add_route(center-Vector2(0,9),sites[pair[1]])
	# Reserve the four exit corridors before the village scatters trees and boulders.
	for i in 4:
		var path:=PackedVector2Array([routes[i][0]])
		for j in range(1,routes[i].size()):
			var endpoint:=routes[i][j]
			path.append(endpoint)
			if maxf(absf(endpoint.x),absf(endpoint.y))>CORE+5:break
		world.core_roads.append(path)

func build(seed_value:int)->void:
	world.sites.merge(outer_sites)
	world.roads.append_array(routes)
	prepare_plants(seed_value)
	soil.shader=preload("res://assets/frontier_ground.gdshader")
	soil.set_shader_parameter("roads",ImageTexture.create_from_image(mask))
	soil.set_shader_parameter("span",float(EXTENT*2))
	for z in range(-EXTENT,EXTENT,TILE):
		for x in range(-EXTENT,EXTENT,TILE):
			if x>=-CORE and x<CORE and z>=-CORE and z<CORE:continue
			build_tile(x,z)
	for x in bridges: build_bridge(x)
	for id:String in PLACES: build_landmark(id,outer_sites[id])
	for id:String in ["orchard","reed","signal","pines"]:
		add_flock(world.point(outer_sites[id]))
	add_wildlife(seed_value)
	for side:int in [-1,1]:
		world.collider(self,Vector3(side*(EXTENT-.5),16,0),Vector3(1,96,EXTENT*2))
		world.collider(self,Vector3(0,16,side*(EXTENT-.5)),Vector3(EXTENT*2,96,1))

func region(p:Vector2)->int:
	return (2 if p.y>=world.river(p.x) else 0)+(1 if p.x>=0 else 0)

func add_wildlife(seed_value:int)->void:
	var fauna:=preload("res://scripts/world/valley_wildlife.gd")
	var flora:=preload("res://scripts/world/frontier_plants.gd")
	var sites:Array=[[world.sites.forge+Vector2(1.5,8.7),fauna.HARE,0],
			[world.sites.mill+Vector2(6.,4.),fauna.BUTTERFLY,1]]
	for i in 8:
		var path:=routes[i]
		var direction:=path[0].direction_to(path[1])
		var shoulder:=path[0].lerp(path[1],.63)+direction.orthogonal()*3.9
		sites.append([shoulder,fauna.FOX if i in [2,3,6,7] else fauna.HARE,i%2])
	for i in sites.size():
		var center:Vector2=sites[i][0]
		var animal:=fauna.new()
		add_child(animal)
		animal.setup(world,sites[i][1],sites[i][2],center,seed_value+1031*i)
		var flowers:String=flora.FLOWERS[[0,2,1,3][region(center)]]
		for j in 4:
			var plant:=MeshInstance3D.new()
			var spot:=center+Vector2.RIGHT.rotated(j*2.40+i)*(.5+.30*j)
			plant.mesh=plant_meshes[flowers]
			plant.material_override=plant_materials[flowers]
			plant.rotation.y=i+j*2.39
			plant.position=world.point(spot)
			plant.visibility_range_end=45.
			plant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(plant)
		if i%2==0:
			var insect:=fauna.new()
			add_child(insect)
			insect.setup(world,fauna.BUTTERFLY,(i/2)%2,center+Vector2(.5,.2),seed_value+7079+i)

func add_route(a:Vector2,b:Vector2,bend:=true)->void:
	var path:=PackedVector2Array([a])
	var count:=maxi(1,ceili(a.distance_to(b)/53.))
	for i in range(1,count):
		path.append(a.lerp(b,float(i)/count)+a.direction_to(b).orthogonal()*rng.randf_range(-13,13) if bend else a.lerp(b,float(i)/count))
	path.append(b)
	routes.append(path)
	var ratio:=float(MASK_SIZE)/(EXTENT*2)
	for i in range(1,path.size()):
		var start:Vector2=(path[i-1]+Vector2.ONE*EXTENT)*ratio
		var end:Vector2=(path[i]+Vector2.ONE*EXTENT)*ratio
		var segment := end-start
		var length_squared := maxf(segment.length_squared(), .0001)
		var bounds := Rect2(start, Vector2.ZERO).expand(end).grow(3)
		for z in range(maxi(0,floori(bounds.position.y)), mini(MASK_SIZE,ceili(bounds.end.y))):
			for x in range(maxi(0,floori(bounds.position.x)), mini(MASK_SIZE,ceili(bounds.end.x))):
				var offset := Vector2(x+.5,z+.5)-start
				var along := clampf(offset.dot(segment)/length_squared,0,1)
				var distance := (offset-segment*along).length()
				if distance >= 3.:continue
				var center := 1.-distance/3.
				if center > mask.get_pixel(x,z).g:
					mask.set_pixel(x,z,Color(1.-smoothstep(1.55,3.,distance),center,0))

func sample_height(x:int,z:int)->float:
	var key:=Vector2i(x,z)
	if heights.has(key):return heights[key]
	var edge:=maxi(absi(x),absi(z))-CORE
	var h:=raw_height(x,z)
	for id:String in settlement_levels:
		var dist:=Vector2(x,z).distance_squared_to(outer_sites[id])
		if dist<1089.:
			h=lerpf(settlement_levels[id],h,smoothstep(100.,1089.,dist))
			break
	if edge<32:
		var border:=Vector2i(clampi(x,-CORE,CORE),clampi(z,-CORE,CORE))
		if not border_heights.has(border):border_heights[border]=world.core_height(border.x,border.y)
		h=lerpf(border_heights[border],h,smoothstep(0.,32.,edge))
	heights[key]=h
	return h

func raw_height(x:int,z:int)->float:
	var bank:=absf(z-world.river(x))
	var broad:=relief.get_noise_2d(x,z)
	var hills:=3.+(broad+.62)*10.5+3.1*sin(x*.026+z*.013)
	var east:=smoothstep(-60.,100.,x)
	var north:=smoothstep(48.,166.,-z)
	hills+=north*lerpf(15.,-3.,east)+smoothstep(254.,373.,maxi(absi(x),absi(z)))*14.
	return lerpf(-1.5,0.,smoothstep(1.8,5.3,bank))+smoothstep(7.,45.,bank)*hills

func spacing(value:float)->int:
	return 1 if value>=-CORE and value<CORE else 3

## Interpolate the same triangle the physics mesh uses so props and walkers meet the soil.
func surface(x:float,z:float)->float:
	var dx:=spacing(x)
	var dz:=spacing(z)
	var ax:=floori(x/dx)*dx
	var az:=floori(z/dz)*dz
	var u:=(x-ax)/dx
	var v:=(z-az)/dz
	if u+v<=1.:
		var a:=sample_height(ax,az)
		return a+(sample_height(ax+dx,az)-a)*u+(sample_height(ax,az+dz)-a)*v
	var b:=sample_height(ax+dx,az+dz)
	return b+(sample_height(ax,az+dz)-b)*(1.-u)+(sample_height(ax+dx,az)-b)*(1.-v)

func build_tile(x:int,z:int)->void:
	var mesh_points:=PackedVector3Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	var dx:=spacing(x)
	var dz:=spacing(z)
	var width:=floori(float(TILE)/dx)+1
	for iz in range(z,z+TILE+1,dz):
		for ix in range(x,x+TILE+1,dx):
			var h:=sample_height(ix,iz)
			mesh_points.append(Vector3(ix,h,iz))
			var blend:=relief.get_noise_2d(ix*2.7,iz*2.7)*.5+.5
			var tint:=Color("#596747").lerp(Color("#889357"),blend)
			var east:=smoothstep(-35.,65.,ix)
			var north:=smoothstep(0.,85.,-iz)
			tint=tint.lerp(Color("#b19166"),east*(1.-north)*.86)
			tint=tint.lerp(Color("#4c6456").lerp(Color("#837e81"),east),north*.82)
			tint=tint.lerp(Color("#72705b"),1.-smoothstep(3.,8.,absf(iz-world.river(ix))))
			colors.append(tint.lerp(tint.srgb_to_linear(),.42))
	for row in range(floori(float(TILE)/dz)):
		for col in range(width-1):
			var a:=row*width+col
			indices.append_array(PackedInt32Array([a,a+1,a+width,a+1,a+width+1,a+width]))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in mesh_points.size():
		st.set_color(colors[i])
		st.add_vertex(mesh_points[i])
	for i in indices:st.add_index(i)
	st.generate_normals()
	var ground:=MeshInstance3D.new()
	ground.mesh=st.commit()
	ground.material_override=soil
	add_child(ground)
	ground.create_trimesh_collision()
	plant_tile(x,z)

func prepare_plants(seed_value:int)->void:
	var plant_rng:=RandomNumberGenerator.new()
	plant_rng.seed=seed_value ^ 0x148a
	var herbs:=preload("res://scripts/world/meadow.gd")
	var shapes:=preload("res://scripts/world/frontier_plants.gd")
	plant_meshes={"pine_a":world.PINES[0],"pine_b":world.PINES[1],"apple_a":world.ORCHARD[0],"apple_b":world.ORCHARD[1],
			"grass":herbs.patch(plant_rng,false),"reed":herbs.patch(plant_rng,true)}
	for id in STONES.NAMES.size():
		plant_meshes["stone_"+STONES.NAMES[id]]=world.meshes.outcrops[id]
		rock_shapes.append(STONES.collision(world.meshes.outcrops[id],ROCK_SIZE))
	var blades:=ShaderMaterial.new()
	blades.shader=preload("res://assets/meadow.gdshader")
	plant_materials={"grass":blades,"reed":blades}
	for id in shapes.FLOWERS.size():
		var key:String=shapes.FLOWERS[id]
		plant_meshes[key]=shapes.bloom(plant_rng,id)
		plant_materials[key]=blades
	trunk_shape.height=3.
	trunk_shape.radius=.26

func plant_tile(x:int,z:int)->void:
	var batches:Dictionary={}
	var obstacles:Array=[]
	var area:=region(Vector2(x+TILE*.5,z+TILE*.5))
	var count:int=[83,64,68,48][area]
	for i in count:
		var p:=Vector2(x+rng.randf()*TILE,z+rng.randf()*TILE)
		var pix:=Vector2i((p+Vector2.ONE*EXTENT)*MASK_SIZE/(2.*EXTENT))
		if mask.get_pixel(pix.x,pix.y).r>.05 or absf(p.y-world.river(p.x))<4.9:continue
		var clearing:=false
		for id:String in PLACES:
			if p.distance_squared_to(outer_sites[id])<110.:clearing=true;break
		if clearing:continue
		var foot:=Vector3(p.x,surface(p.x,p.y),p.y)
		var t:=rng.randf_range(.72,1.38)
		if area==0 and rng.randf()<.53:
			var pine_kind := "pine_a" if rng.randf()<.53 else "pine_b"
			put(batches,pine_kind,foot,Vector3.ONE*t)
			obstacles.append([Transform3D(Basis.IDENTITY,foot+Vector3.UP*1.45),trunk_shape])
		elif area==2 and rng.randf()<.25:
			var apple_kind := "apple_a" if rng.randf()<.52 else "apple_b"
			var width := rng.randf_range(.85,1.12)
			put(batches,apple_kind,foot,Vector3(width,1.,width)*t)
			obstacles.append([Transform3D(Basis.IDENTITY,foot+Vector3.UP*1.45),trunk_shape])
		elif i%4==0 or (area==3 and i%3==0):
			var scale_factor:=t*rng.randf_range(.4,1.45)
			var id:=4 if absf(p.y-world.river(p.x))<9. else STONES.kind(area,i+floori(p.x))
			var stone_key:String="stone_"+STONES.NAMES[id]
			var pose:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3.ONE*scale_factor),foot)
			if not batches.has(stone_key):batches[stone_key]=[]
			batches[stone_key].append(pose.scaled_local(ROCK_SIZE))
			obstacles.append([pose,rock_shapes[id]])
		else:
			var kind:="reed" if area==1 else "grass"
			for j in 7:
				var stem:=p+Vector2(rng.randf_range(-1.8,1.8),rng.randf_range(-1.8,1.8))
				var plant:=Vector3(stem.x,world.elevation(stem.x,stem.y)-.035,stem.y)
				var flower:String=["lavanda","iris","margarida","papoula"][area]
				if area==2 and i%3==0:flower="papoula"
				var flowering:=j==0 and (area==2 or i%3==0)
				put(batches,flower if flowering else kind,plant,Vector3.ONE*t*rng.randf_range(.92,1.65))
	if not obstacles.is_empty():obstacle_tiles[Vector2i(x,z)/TILE]=obstacles
	for key:String in batches:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=plant_meshes[key]
		var small:=plant_materials.has(key)
		var stone:=key.begins_with("stone_")
		mm.instance_count=batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,batches[key][i])
		var group:=MultiMeshInstance3D.new()
		group.multimesh=mm
		group.material_override=plant_materials.get(key,world.wilderness if stone else world.tree_material)
		if not stone:group.extra_cull_margin=.2 if small else 1.
		if small:group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.visibility_range_end=65. if small else 240.
		group.visibility_range_end_margin=14.
		add_child(group)

func update_obstacles(p:Vector2)->void:
	var tile:=Vector2i(floori(p.x/TILE),floori(p.y/TILE))
	if tile==obstacle_neighborhood:return
	obstacle_neighborhood=tile
	for previous:Vector2i in active_obstacles.keys():
		if (previous-tile).abs().x<=1 and (previous-tile).abs().y<=1:continue
		active_obstacles[previous].queue_free()
		active_obstacles.erase(previous)
	for z in range(tile.y-1,tile.y+2):
		for x in range(tile.x-1,tile.x+2):
			var key:=Vector2i(x,z)
			if active_obstacles.has(key) or not obstacle_tiles.has(key):continue
			var body:=StaticBody3D.new()
			for obstacle:Array in obstacle_tiles[key]:
				var collision:=CollisionShape3D.new()
				collision.transform=obstacle[0]
				collision.shape=obstacle[1]
				body.add_child(collision)
			active_obstacles[key]=body
			add_child(body)

func put(batches:Dictionary,key:String,p:Vector3,d:Vector3)->void:
	if not batches.has(key):batches[key]=[]
	batches[key].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(d),p))

func build_bridge(x:float)->void:
	var g:Node3D=world.group(Vector3(x,0,world.river(x)))
	world.solid(g,Vector3(0,-.08,0),Vector3(3.7,.22,16.),world.WOOD)
	for i in 33:world.box(g,Vector3(0,.055,-7.8+i*.49),Vector3(3.72,.052,.46),world.PLANK)
	for side:int in [-1,1]:
		world.box(g,Vector3(side*1.85,.93,0),Vector3(.13,.14,16),world.WOOD)
		world.collider(g,Vector3(side*1.85,.46,0),Vector3(.15,1.,16))
		for z:int in [-7,-3,0,3,7]:world.post(g,Vector3(side*1.85,-.48,z),Vector3(.25,1.57,.25),world.WOOD)
		var end:=Vector3(side*1.9,0.,side*7.)
		world.post(g,end+Vector3.UP*1.22,Vector3(.19,1.34,.19),world.WOOD)
		world.road_lantern(g,end+Vector3.UP*2.47)

func build_landmark(id:String,center:Vector2)->void:
	var base:Node3D=world.group(world.point(center+Vector2(0,-5.8)))
	var stone:=Color("#8b8375")
	match id:
		"press","signal","belfry":
			var width:=2.35 if id=="press" else 1.64
			var top:=6.9 if id=="press" else 8.9
			world.solid(base,Vector3(0,top*.5-.6,0),Vector3(width*2,top+1.2,width*2),stone)
			for side:int in [-1,1]:
				for end:int in [-1,1]:
					world.box(base,Vector3(side*width,top*.5,end*width),Vector3(.20,top,.20),world.WOOD)
			for y:float in [2.6,top-.15]:world.box(base,Vector3(0,y,0),Vector3(width*2+.28,.22,width*2+.28),world.WOOD)
			if id=="press":
				world.pitched_roof(base,2.9,2.,5.6,top)
				var rotor:=Node3D.new()
				base.add_child(rotor)
				rotor.position=Vector3(0,top-.75,width+.48)
				for i in 4:
					var blade:=Node3D.new()
					rotor.add_child(blade)
					blade.rotation.z=i*PI*.5
					world.box(blade,Vector3(0,2.,0),Vector3(.15,4.2,.13),world.WOOD)
					world.box(blade,Vector3(.34,2.65,0),Vector3(.68,2.75,.06),Color("#ded1ac"))
					for rib in 5:world.box(blade,Vector3(.31,1.4+rib*.55,.06),Vector3(.75,.065,.07),world.PLANK)
				sails.append(rotor)
				world.box(base,Vector3(-.88,1.10,width+.06),Vector3(1.21,2.20,.14),world.WOOD)
				for i in 4:
					world.box(base,Vector3(-1.34+i*.29,1.09,width+.14),Vector3(.25,2.1,.08),world.PLANK)
				for y:float in [.4,1.5]:world.box(base,Vector3(-.89,y,width+.21),Vector3(1.20,.09,.07),world.IRON)
				world.box(base,Vector3(.94,2.21,width+.08),Vector3(1.10,1.42,.14),world.WOOD)
				world.box(base,Vector3(.94,2.21,width+.17),Vector3(.86,1.16,.08),Color("#405456"))
				world.box(base,Vector3(.94,2.21,width+.23),Vector3(.075,1.23,.065),world.PLANK)
				world.box(base,Vector3(.94,2.21,width+.23),Vector3(.94,.075,.065),world.PLANK)
				PROPS.place(base,PROPS.WAGON,Vector3(-4.5,0,1.3),1.80,.64)
				for i in 4:
					world.rock(base,Vector3(3.01+(i%2)*.48,.48,-.46+floori(i/2.)*.65),Vector3(.71,1.05,.83),Color("#aa916a"))
				for side:int in [-1,1]:
					world.beam(base,Vector3(side*width,2.7,width+.09),Vector3(side*.23,top-.19,width+.09),.12,world.WOOD)
			else:
				for side:int in [-1,1]:
					for end:int in [-1,1]:
						world.box(base,Vector3(side*1.40,top+1.45,end*1.40),Vector3(.29,3.1,.29),world.WOOD)
				if id=="signal":
					world.pitched_roof(base,2.15,1.66,4.4,top+3.)
					world.rock(base,Vector3(0,top+1.45,0),Vector3(1.64,2.3,1.64),world.TEAL).material_override=world.enamel(world.TEAL)
				else:
					world.beam(base,Vector3(-1.5,top+3.,.2),Vector3(1.5,top+3.,.2),.34,world.WOOD)
					world.piece(base,world.meshes.spire,Vector3(0,top+1.8,.2),Vector3(1.65,1.9,1.65),world.COPPER,true)
		"kiln":
			for i in 3:
				var p:=Vector3((i-1)*2.7,0,-abs(i-1)*1.65)
				world.post(base,p+Vector3.UP*.95,Vector3(2.85,1.55,2.85),stone)
				world.piece(base,world.meshes.spire,p+Vector3.UP*3.2,Vector3(2.95,1.55,2.95),stone)
				world.post(base,p+Vector3.UP*4.05,Vector3(.76,.82,.76),world.IRON)
				world.box(base,p+Vector3(0,.65,1.21),Vector3(1.18,1.22,.15),world.IRON)
				world.box(base,p+Vector3(0,.46,1.31),Vector3(.72,.44,.07),world.EMBER).material_override=world.enamel(world.EMBER)
			world.collider(base,Vector3(0,1.,-.6),Vector3(7.8,3.,3.4))
		"cairn":
			for i in 7:
				var angle:=i*TAU/7
				var p:=Vector3(cos(angle)*3.2,0,sin(angle)*3.2)
				var h:=rng.randf_range(1.8,4.5)
				world.rock(base,p+Vector3.UP*h*.35,Vector3(1.22,h,1.3),stone)
			world.post(base,Vector3(0,2.,0),Vector3(.52,2.6,.52),world.IRON)
			world.rock(base,Vector3(0,4.6,0),Vector3(.72,1.04,.72),world.TEAL).material_override=world.enamel(world.TEAL)
		_:
			world.pitched_roof(base,3.15,1.74,6.4,3.2)
			for side:int in [-1,1]:
				for end:int in [-1,1]:
					world.solid(base,Vector3(side*2.7,1.3,end*2.63),Vector3(.25,4.0,.25),world.WOOD)
				world.box(base,Vector3(side*2.72,.69,-.22),Vector3(.14,1.27,4.9),world.PLANK)
			world.solid(base,Vector3(0,1.15,-2.7),Vector3(5.55,3.1,.2),world.WOOD)
			if id=="orchard":
				PROPS.place(base,PROPS.APPLES,Vector3(-1.6,0,1.),1.05)
				PROPS.place(base,PROPS.WAGON,Vector3(4.1,-.07,.6),1.85,-.43)
			elif id=="pines":
				for i in 6:
					var log_mesh:MeshInstance3D=world.post(base,Vector3(1.25+(i%3)*.43,.21+floori(i/3.)*.42,0),Vector3(.42,1.42,.42),world.WOOD)
					log_mesh.rotation.x=PI*.5
			else:
				PROPS.place(base,PROPS.CRATE,Vector3(-1.3,0,.4),1.25)
				world.beam(base,Vector3(1.9,.2,.8),Vector3(2.7,3.48,-.45),.055,world.PLANK)
	# A roadside standard gives each stop a visible entrance from either direction.
	var signpost:Node3D=world.group(world.point(center+Vector2(3.3,1.2)))
	world.post(signpost,Vector3(0,1.36,0),Vector3(.18,1.43,.18),world.WOOD)
	world.box(signpost,Vector3(.41,2.64,0),Vector3(1.13,.12,.12),world.COPPER)
	world.box(signpost,Vector3(.65,2.13,0),Vector3(.64,.92,.07),[Color("#7a3340"),Color("#486c68"),Color("#a67340"),Color("#66566c")][region(center)])
	world.box(signpost,Vector3(.65,1.86,.044),Vector3(.62,.085,.036),Color("#e5c996"))
	world.road_lantern(signpost,Vector3(-.45,2.72,.42))
	world.beam(signpost,Vector3(0,2.63,0),Vector3(-.45,2.72,.42),.08,world.IRON)

func add_flock(center:Vector3)->void:
	var flock:=Node3D.new()
	add_child(flock)
	flock_centers.append(center)
	flocks.append(flock)
	for i in 7:
		var bird:=Node3D.new()
		flock.add_child(bird)
		bird.position=Vector3((1 if i%2 else -1)*ceili(i*.5)*1.35,sin(i*3.)*.21,-ceili(i*.5)*1.26)
		for side:int in [-1,1]:
			var wing:=Node3D.new()
			bird.add_child(wing)
			world.rock(wing,Vector3(side*.29,0,0),Vector3(.66,.065,.24),Color("#393d42"))

func _process(delta:float)->void:
	clock+=delta
	for sail in sails:sail.rotate_z(delta*.42)
	for i in flocks.size():
		var flock:=flocks[i]
		var flight:=1.-smoothstep(.12,.95,world.daylight.darkness)
		flock.visible=flight>.01
		if not flock.visible:continue
		var t:=clock*.15+i*2.3
		flock.position=flock_centers[i]+Vector3(21*cos(t)*flight,1.5+flight*(8.5+2.*sin(t*.7)),16*sin(t)*flight)
		flock.rotation.y=atan2(-21*sin(t),16*cos(t))
		if not get_viewport().get_camera_3d() or get_viewport().get_camera_3d().global_position.distance_squared_to(flock.global_position)>12000.:continue
		for bird in flock.get_children():
			var flap:=sin(clock*7.4+bird.get_index()*1.28)*.46
			bird.get_child(0).rotation.z=-flap
			bird.get_child(1).rotation.z=flap
