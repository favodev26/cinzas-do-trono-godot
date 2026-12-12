extends Node3D
const BIRD:=preload("res://scripts/story/pinhao.gd")
const FEED:="milho_feira"
var tin:Node3D
var friend:Node3D
var nara:CharacterBody3D
var footsteps:Array[Vector3]=[]
var crow:AudioStreamPlayer3D
const SKY = preload("res://scripts/story/baleia.gd")
const AIR_ART = preload("res://scripts/story/baleia_modelos.gd")
var harbor = ConfigFile.new()
var vane:Node3D
var skyline_mother:Node3D
var skyline_calf:Node3D
var sky_call:AudioStreamPlayer3D
var sky_time:=0.
var next_call:=8.

func install(host)->void:
	var land=host.land
	position=land.point(land.VILLAGE_SQUARE+Vector2(0,1.5))
	for z:float in [-2.4,.86]:
		for x:float in [-3.2,3.3]:
			land.post(self,Vector3(x,1.62,z),Vector3(.091,1.64,.091),land.WOOD)
		for i in 12:
			var a:=Vector3(-3.2+i*.54,3.20-.36*sin(PI*i/12.),z)
			var b:=Vector3(-3.2+(i+1)*.54,3.20-.36*sin(PI*(i+1)/12.),z)
			land.beam(self,a,b,.017,land.PLANK)
			_flag(a,b,[BIRD.RED,BIRD.GOLD,BIRD.TEAL][i%3])
	var ramp:=Node3D.new()
	add_child(ramp)
	ramp.position=Vector3(-.88,.264,.08)
	ramp.rotation.z=-.205
	land.box(ramp,Vector3.ZERO,Vector3(2.5,.078,.84),land.PLANK)
	land.collider(ramp,Vector3.ZERO,Vector3(2.5,.078,.84))
	for s:float in [-1.,1.]:
		land.box(self,Vector3(-1.97,.26,.08+s*.34),Vector3(.085,.52,.085),land.WOOD)
	for i in 8:
		for j in 2:
			land.box(ramp,Vector3(-.88+.105*j,.047,-.365+i*.105),Vector3(.105,.012,.105),Color("#eee0b3") if (i+j)%2==0 else BIRD.DARK)
	var place:Vector2=land.sites.inn+Vector2(5.15,2.32)
	land.sites[FEED]=place
	var stand:Node3D=host.station(FEED,"Banca de milho da Alzira",place)
	land.box(stand,Vector3(0,.42,0),Vector3(.86,.80,.60),land.WOOD)
	land.box(stand,Vector3(0,.84,0),Vector3(.96,.065,.68),land.PLANK)
	tin=make_tin(stand)
	tin.position.y=.88
	tin.visible=not CampaignState.valley.get("milho",false)
	_install_port(host)
	set_physics_process(false)
	if not CampaignState.ending.is_empty():
		nara=host._player
		friend=BIRD.new()
		add_child(friend)
		friend.global_position=nara.global_position+Vector3(.65,0,.57)
		crow=AudioStreamPlayer3D.new()
		friend.add_child(crow)
		crow.stream=preload("res://assets/festa/cocorico.wav")
		if CampaignState.ending in ["pinhao_taca","pinhao_milho"]:
			var prize:=BIRD.make_crown(stand)
			prize.position=Vector3(0,.90,0)
			if CampaignState.ending=="pinhao_milho":
				for i in 8:BIRD.oval(prize,Vector3(cos(i*2.4)*.11,.062,sin(i*2.4)*.10),Vector3(.062,.050,.044),BIRD.GOLD)
		set_physics_process(true)

func _install_port(host)->void:
	if FileAccess.file_exists(SKY.SAVE_FILE): harbor.load(SKY.SAVE_FILE)
	var square:Vector2=host.land.VILLAGE_SQUARE
	var mooring:=square+Vector2(4.6,4.2)
	var post:Node3D=host.station("cais_vento","Sino do cais",mooring)
	host.land.sites["cais_vento"]=mooring
	for s:float in [-1.,1.]:
		AIR_ART.beam(post,Vector3(s*.92,0,0),Vector3(s*.92,2.50,0),.13,BIRD.DARK)
	AIR_ART.beam(post,Vector3(-1.05,2.5,0),Vector3(1.05,2.5,0),.16,BIRD.GOLD)
	var bell:=CylinderMesh.new()
	bell.top_radius=.15
	bell.bottom_radius=.36
	bell.height=.47
	BIRD.piece(post,bell,Vector3(0,2.16,0),Vector3.ONE,BIRD.GOLD)
	vane=AIR_ART.group(post,Vector3(0,2.70,0))
	BIRD.oval(vane,Vector3.ZERO,Vector3(.87,.27,.22),BIRD.TEAL)
	AIR_ART.fin(vane,PackedVector3Array([Vector3(-.22,0,0),Vector3(-.58,.06,-.24),Vector3(-.49,.04,0),Vector3(-.58,.06,.24)]),BIRD.TEAL)
	var route:=PackedVector2Array([square+Vector2(2.7,3.7),square+Vector2(4.6,1.6),square+Vector2(7.5,2.6)])
	var sailor:Node3D=host.person("sineira","Celina, sineira","forge",Vector2.ZERO,BIRD.TEAL)
	sailor.position=host.land.point(route[0])
	host.walkers["sineira"]={"node":sailor,"anim":host.walk_animator(sailor),"route":route,"next":1,"direction":1,"wait":2.0}
	var baker:Node3D=host.person("padeira_ceu","Dora, padeira","forge",Vector2.ZERO,BIRD.COPPER)
	baker.position=host.land.point(square+Vector2(7.9,3.3))
	baker.rotation.y=-1.6
	var tray:=AIR_ART.group(baker,Vector3(0,1.01,.36))
	BIRD.piece(tray,BoxMesh.new(),Vector3.ZERO,Vector3(.64,.07,.44),BIRD.DARK)
	for i in 3: BIRD.oval(tray,Vector3(-.19+i*.18,.086,0),Vector3(.17,.16,.33),BIRD.GOLD)
	var reunited:bool=harbor.get_value("porto","reunidos",false)
	if reunited or not CampaignState.ending.is_empty():
		skyline_mother=AIR_ART.whale(self,2.2,BIRD.TEAL)
		if reunited: skyline_calf=AIR_ART.whale(self,1.04,Color("#598ca2"))
		sky_call=AudioStreamPlayer3D.new()
		skyline_mother.add_child(sky_call)
		sky_call.unit_size=27.
		sky_call.max_distance=82.
		sky_call.volume_db=-13.
		_swim_over_fair(0.)

func _process(delta:float)->void:
	if is_instance_valid(vane): vane.rotation.y=.64*sin(Time.get_ticks_msec()*.0008)
	if is_instance_valid(skyline_mother): _swim_over_fair(delta)

func _swim_over_fair(delta:float)->void:
	sky_time+=delta
	var phase:=sky_time*.075
	skyline_mother.position=Vector3(30.*sin(phase),19.+1.8*sin(2.*phase),-24.+15.*cos(phase))
	skyline_mother.rotation.y=atan2(15.*sin(phase),30.*cos(phase))
	AIR_ART.swim(skyline_mother,sky_time*1.5)
	if is_instance_valid(skyline_calf):
		skyline_calf.position=to_local(skyline_mother.to_global(Vector3(-3.2,-.61,2.1)))
		skyline_calf.rotation.y=skyline_mother.rotation.y
		AIR_ART.swim(skyline_calf,sky_time*2.7)
	next_call-=delta
	if next_call<=0.:
		next_call=22.
		sky_call.stream=SKY.CALL
		sky_call.play()
		if is_instance_valid(skyline_calf):
			get_tree().create_timer(3.3,false).timeout.connect(_calf_answer,CONNECT_ONE_SHOT)

func _calf_answer()->void:
	sky_call.stream=SKY.REPLY
	sky_call.play()

func embark(host)->void:
	var greeting:="Celina encosta o ouvido no bronze. “O sino só dá uma nota. Hoje respondeu com três. Lá em cima tem alguma coisa chamando.”"
	if harbor.get_value("porto","reunidos",false): greeting="Celina reconhece o som das duas baleias. “Maré de vento boa. O barco de vocês está no cais.”"
	host.story("Sino do cais",greeting,{"go":"Subir no barco voador","stay":"Ficar na feira"},func(choice):
		if choice=="go":
			host.mark("visitou_cais",true)
			SKY.from_valley=true
			host.get_tree().change_scene_to_file("res://scenes/Baleia.tscn"))

static func make_tin(parent:Node3D)->Node3D:
	var pot:=Node3D.new()
	parent.add_child(pot)
	var cup:=CylinderMesh.new()
	cup.top_radius=.21
	cup.bottom_radius=.14
	cup.height=.22
	cup.radial_segments=12
	BIRD.piece(pot,cup,Vector3.UP*.12,Vector3.ONE,BIRD.TEAL)
	BIRD.hoop(pot,Vector3.UP*.235,.205,.010,BIRD.GOLD)
	for i in 12:
		var angle:=i*2.4
		var r:=.042*sqrt(i)
		BIRD.oval(pot,Vector3(cos(angle)*r,.24+(.16-r)*.38,sin(angle)*r),Vector3(.070,.053,.05),BIRD.GOLD.lightened(.08*(i%3)))
	return pot

func _physics_process(delta:float)->void:
	var hero_pos:=nara.global_position
	if footsteps.is_empty() or footsteps.back().distance_to(hero_pos)>.32:
		footsteps.append(hero_pos)
	if friend.global_position.distance_squared_to(hero_pos)>28.*28.:
		friend.global_position=hero_pos+Vector3(.52,0,.64)
		footsteps.clear()
		return
	friend.stride=0.
	if footsteps.is_empty() or friend.global_position.distance_to(hero_pos)<.96:return
	var goal:Vector3=footsteps[0]
	var towards:=goal-friend.global_position
	friend.rotation.y=lerp_angle(friend.rotation.y,atan2(-towards.z,towards.x),minf(1.,delta*9.))
	friend.global_position=friend.global_position.move_toward(goal,delta*(6.4 if footsteps.size()>7 else 3.7))
	friend.stride=.85
	if friend.global_position.distance_to(goal)<.10:footsteps.pop_front()

func _flag(a:Vector3,b:Vector3,dye:Color)->void:
	var mesh:=ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_add_vertex(a.lerp(b,.07))
	mesh.surface_add_vertex(a.lerp(b,.82))
	mesh.surface_add_vertex((a+b)*.5+Vector3(.04,-.40,.027))
	mesh.surface_end()
	var flag:=BIRD.piece(self,mesh,Vector3.ZERO,Vector3.ONE,dye)
	flag.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

func get_feed(host)->void:
	if is_instance_valid(friend):
		crow.play()
		host.mark("festa_fim",true)
		host.say("Alzira · Resultado da corrida","Alzira bate a colher na lata. “Primeiro lugar, Pinhão! A chaleira do Ivo ainda tá esquentando.” O galo vira a cabeça para o sino do cais. Um som comprido vem do céu." if not harbor.get_value("porto","reunidos",false) else "Alzira bate a colher na lata. Pinhão e as duas baleias respondem em tons diferentes. “Até que enfim arrumei uma banda pra essa feira!”")
		host.update_display()
		return
	if CampaignState.valley.get("milho",false):
		host.say("Alzira","O milho já está contigo. Sacode a lata perto do Pinhão. Ele conhece o barulho desde que era só um punhado de parafusos.")
		return
	host.story("Alzira · Banca de milho","“Leva a lata. Ele vem correndo quando escuta o milho. Pra entrar no palácio, pega um passe no arquivo da Catedral.”",{"take":"Pegar a lata de milho","later":"Voltar depois"},func(which):
		if which=="take":
			if CampaignState.valley.get("destination","")==FEED:CampaignState.valley.erase("destination")
			host.mark("milho",true)
			tin.hide()
			host.update_display())

func make_cart(land)->Node3D:
	var cart:=Node3D.new()
	add_child(cart)
	land.box(cart,Vector3(0,.40,0),Vector3(1.15,.23,1.22),BIRD.RED)
	land.box(cart,Vector3(0,.56,0),Vector3(1.20,.075,1.28),BIRD.GOLD)
	land.box(cart,Vector3(0,.60,0),Vector3(1.09,.065,1.19),BIRD.RED)
	for x:float in [-.47,.47]:
		for z:float in [-.46,.46]:
			land.rock(cart,Vector3(x,.64,z),Vector3(.061,.044,.060),BIRD.GOLD)
	var wheels:=Node3D.new()
	wheels.name="Rodas"
	cart.add_child(wheels)
	for x:float in [-.61,.61]:
		for z:float in [-.41,.41]:
			var hub:=Node3D.new()
			wheels.add_child(hub)
			hub.position=Vector3(x,.238,z)
			BIRD.hoop(hub,Vector3.ZERO,.23,.030,BIRD.DARK).rotation.z=PI/2.
			for j in 5:
				var angle:=TAU*j/5.
				BIRD.bar(hub,Vector3.ZERO,Vector3(0,cos(angle),sin(angle))*.225,.035,BIRD.GOLD)
			BIRD.oval(hub,Vector3.ZERO,Vector3.ONE*.11,BIRD.COPPER)
	return cart
