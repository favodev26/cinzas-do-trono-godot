extends Node3D
const BIRD:=preload("res://scripts/story/pinhao.gd")
const FEED:="milho_feira"
var tin:Node3D
var friend:Node3D
var nara:CharacterBody3D
var footsteps:Array[Vector3]=[]
var crow:AudioStreamPlayer3D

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
		host.say("Alzira · Resultado da corrida","Alzira bate a colher na lata. “Primeiro lugar, Pinhão! Último lugar, a chaleira do Ivo. Ainda tá esquentando.” O galo acompanha Nara pelo vale.")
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
