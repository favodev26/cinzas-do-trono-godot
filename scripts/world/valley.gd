extends "res://scripts/game_controller.gd"

const LAND=preload("res://scripts/world/valley_land.gd")
const MAP=preload("res://scripts/world/valley_map.gd")
var land:=LAND.new()
const SAVE_INTERVAL:=8.0
var folk:Dictionary={}
var actors:Dictionary={}
var walkers:Dictionary={}
var escort:=preload("res://scripts/world/grain_escort.gd").new()
const ROAD_DIALOGUE := {
	"marta":"Meu pai plantava macieiras nas encostas. Se avistar as velas do moinho, já passou do nosso pomar.",
	"avel":"O cobre chega ao forno no lombo da gente. Na volta eu trago cal para tapar as frestas do farol.",
	"luzia":"No pinhal a estrada some debaixo das agulhas. Procure os mastros de pano nos pousos.",
	"silvo":"Há uma ponte de madeira para cada lado do vale. Por elas dá para atravessar o rio longe do pedágio."
}
var checkpoints:=0.0
var vitals:=preload("res://scripts/world/valley_hud.gd").new()
var location:Label
var journal:Label
var prompt:Label
var atlas:Control
var overlay:CanvasLayer
var nearest:=""
var chosen_interaction:=""
var interaction_marker:=Label3D.new()
var target_time:=0.0
var outage_time := -1.0
var camera:Camera3D
var mine_cell:Node3D
var mine_lid:Node3D
var clinic_lantern:MeshInstance3D
var patient:Node3D
var opening:Node3D
var fair:Node3D
var pump:Node3D

func _ready()->void:
	_configure_inputs()
	_bind_key("valley_map",KEY_M)
	_bind_key("cycle_interaction",KEY_F)
	if not CampaignState.valley.has("seed"):
		CampaignState.valley["seed"]=randi()
		CampaignState.valley["hour"]=10.25
		CampaignState.save()
	if not CampaignState.valley.get("arrived",false):
		CampaignState.valley["feira"]=true
	add_child(land)
	land.build(CampaignState.valley.seed,CampaignState.valley.get("hour",LAND.DAYLIGHT.FIRST_HOUR))
	_player=PLAYER_SCENE.instantiate()
	_player.name="Player"
	_attach_model(_player,NARA_MODEL,_player.get_node("Visual"))
	add_child(_player)
	var start:Vector2=land.sites.forge+Vector2(0,.9)
	var last:Vector2=CampaignState.valley.get("position",start)
	_player.position=land.point(last)+Vector3.UP*.16
	camera=_install_camera()
	_player.died.connect(_on_valley_death)
	_player.attack_started.connect(_play_sound.bind(SWING_SOUND,-7))
	_player.heavy_attack_started.connect(_play_sound.bind(SWING_SOUND,-4,.74))
	_player.dodge_started.connect(_play_sound.bind(DODGE_SOUND,-8))
	_player.bolt_fired.connect(_play_sound.bind(BOLT_SOUND,-7))
	_player.enemy_hit.connect(_on_enemy_hit)
	_player.resonance_cast.connect(_play_sound.bind(IMPACT_SOUND,-8,.74))
	apply_rewards()
	residents()
	if CampaignState.fair_campaign():
		fair=preload("res://scripts/story/feira.gd").new()
		add_child(fair)
		fair.install(self)
	elif CampaignState.valley.get("bridge_memory",false):
		pump=preload("res://scripts/story/clinic_pump.gd").new()
		add_child(pump)
		pump.install(self)
	expedition_residents()
	add_child(escort)
	escort.setup(self)
	preload("res://scripts/world/valley_wayposts.gd").build(self)
	interaction_marker.text="▼"
	interaction_marker.modulate=Color("#ffce7d")
	interaction_marker.font_size=34
	interaction_marker.pixel_size=.008
	interaction_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	interaction_marker.hide()
	add_child(interaction_marker)
	encounters()
	interface()
	refresh_clinic()
	land.cutaway(last,_player.position.y,camera.global_position)
	if CampaignState.valley.get("arrived",false):
		update_display()
	else:
		opening=preload("res://scripts/story/largada.gd").new()
		add_child(opening)
		opening.finished.connect(_finish_opening)
		opening.begin(self)

func _finish_opening()->void:
	if CampaignState.rehearsing:
		get_tree().call_deferred("change_scene_to_file","res://scenes/Boot.tscn")
		return
	opening=null
	CampaignState.valley["arrived"]=true
	update_display()
	checkpoint()

func mark(key:String,value:Variant)->void:
	CampaignState.valley[key]=value
	if key=="cell" and value and is_instance_valid(mine_cell):
		mine_cell.hide()
		var opening:=mine_lid.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		opening.tween_property(mine_lid,"rotation:x",-1.46,.30).set_trans(Tween.TRANS_SINE)
	checkpoint()

func checkpoint()->void:
	if is_instance_valid(opening):return
	CampaignState.valley["position"]=Vector2(_player.position.x,_player.position.z)
	CampaignState.valley["hour"]=land.daylight.hour
	CampaignState.save()

func story(title:String,body:String,options:Dictionary,cb:Callable)->void:
	_panel(title,body,options,cb)

func say(title:String,body:String)->void:
	story(title,body,{"ok":"Continuar"},func(_k):pass)

func person(id:String,title:String,site:String,offset:Vector2,coat:Color)->Node3D:
	var n:=land.group(land.point(land.sites[site]+offset))
	var outfit:PackedScene
	if id in ["doctor","innkeeper","cida","sineira","padeira_ceu"]:
		outfit=preload("res://assets/district/folk/Female_Peasant.gltf")
	elif id in ["courier","veteran","surveyor","marta","luzia"]:
		outfit=preload("res://assets/district/folk/Female_Ranger.gltf")
	elif id in ["trader","avel","silvo"]:
		outfit=preload("res://assets/district/folk/Male_Ranger.gltf")
	else:
		outfit=preload("res://assets/district/folk/Male_Peasant.gltf")
	var body:=outfit.instantiate() as Node3D
	n.add_child(body)
	var skeleton:=body.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var head:=BoneAttachment3D.new()
	skeleton.add_child(head)
	head.bone_name="Head"
	var skin:Color={"ivo":Color("#a97153"),"doctor":Color("#9c634b"),"trader":Color("#955e49"),"veteran":Color("#bd9271")}.get(id,Color("#c49775"))
	land.rock(head,Vector3(0,.095,.018),Vector3(.235,.295,.227),skin)
	land.rock(head,Vector3(0,.086,.126),Vector3(.055,.072,.051),skin.darkened(.05))
	for side:int in [-1,1]:
		land.box(head,Vector3(side*.047,.127,.12),Vector3(.032,.015,.016),land.IRON)
	if id not in ["trader","courier","veteran"]:
		land.rock(head,Vector3(0,.186,-.001),Vector3(.244,.153,.236),coat.darkened(.56))
	if id=="ivo":
		land.rock(head,Vector3(0,.022,.071),Vector3(.18,.14,.13),land.WOOD)
	elif id=="doctor":
		land.post(head,Vector3(0,.198,-.004),Vector3(.248,.043,.239),Color("#dfd7bb"))
	if id=="surveyor":
		land.post(head,Vector3(0,.209,.015),Vector3(.365,.032,.326),coat)
		land.rock(head,Vector3(0,.25,0),Vector3(.246,.14,.238),coat)
		land.rock(head,Vector3(-.051,.127,.128),Vector3(.082,.081,.029),land.COPPER)
		land.rock(head,Vector3(-.051,.127,.143),Vector3(.055,.054,.015),land.TEAL)
	elif id=="lamplighter":
		land.rock(head,Vector3(0,.212,0),Vector3(.273,.174,.259),land.IRON)
		land.post(head,Vector3(0,.183,.004),Vector3(.302,.032,.286),land.COPPER)
		land.box(head,Vector3(0,.235,.144),Vector3(.105,.092,.07),land.COPPER)
		land.rock(head,Vector3(0,.234,.184),Vector3(.074,.065,.027),Color("#ffcb72"))
	if id in ["surveyor","lamplighter"]:
		var chest:=BoneAttachment3D.new()
		skeleton.add_child(chest)
		chest.bone_name="spine_03"
		if id=="surveyor":
			land.rock(chest,Vector3(-.086,.088,0),Vector3(.36,.17,.30),Color("#2b6776"))
			land.beam(chest,Vector3(-.18,.16,.13),Vector3(.15,-.22,.12),.044,land.WOOD)
			land.beam(chest,Vector3(.18,.16,-.17),Vector3(-.20,-.23,-.17),.105,Color("#c5a06e"))
		else:
			land.box(chest,Vector3(0,-.119,.145),Vector3(.323,.48,.043),Color("#804133"))
			land.box(chest,Vector3(0,-.16,.173),Vector3(.348,.046,.035),land.WOOD)
			for side:float in [-1.,1.]:
				land.beam(chest,Vector3(side*.12,.20,.073),Vector3(side*.095,.083,.156),.038,land.WOOD)
			land.box(chest,Vector3(.133,-.20,.208),Vector3(.098,.115,.067),land.COPPER)
	var anim:=body.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var clip:="Idle_Talking" if id in ["doctor","innkeeper","trader"] else ("Idle_FoldArms" if id in ["ivo","veteran"] else "Idle")
	anim.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	anim.play(clip)
	anim.seek((id.length()*.71)*anim.get_animation(clip).length/6.,true)
	if id=="patient":body.scale=Vector3.ONE*.79
	n.rotation.y={"ivo":.52,"doctor":.22,"courier":-.34,"trader":.31,"veteran":-.51}.get(id,0.)
	folk[id]={"node":n,"title":title,"person":true}
	return n

func station(id:String,title:String,p:Vector2)->Node3D:
	var n:=land.group(land.point(p))
	folk[id]={"node":n,"title":title}
	return n

func residents()->void:
	station("ladder","Escada do mezanino",land.sites.forge+Vector2(-.45,1.84))
	person("ivo","Ivo Renn","forge",Vector2(.8,-.4),Color("#88553c"))
	person("doctor","Dra. Lia","clinic",Vector2(.25,-.5),Color("#657e77"))
	station("guest_bed","Cama da pousada",land.sites.inn+Vector2(-2,-.8))
	station("clinic_bed","Maca da clínica",land.sites.clinic+Vector2(1.8,-.75))
	person("innkeeper","Alzira","inn",Vector2(.12,.1),Color("#95654f"))
	person("trader","Davi, chefe do comboio","convoy",Vector2(.2,1.6),Color("#7c684e"))
	person("veteran","Alda, a veterana","cathedral",Vector2(-5.8,4.5),Color("#536477"))
	person("miller","Nilo","mill",Vector2(.2,.25),Color("#705943"))
	person("courier","Bel, a mensageira","lodge",Vector2(.35,.45),Color("#556c73"))
	person("surveyor","Íria, cartógrafa","mill",Vector2(-1.4,4.1),Color("#705445"))
	person("lamplighter","Bento, acendedor","forge",Vector2(2.3,4.1),Color("#a86b36"))
	var cell:=station("depot","Caixa de células",land.sites.mine+Vector2(2.6,1.2))
	land.box(cell,Vector3(0,.34,0),Vector3(1.14,.68,.84),land.WOOD)
	land.box(cell,Vector3(0,.695,0),Vector3(1.05,.035,.76),land.IRON)
	for side:float in [-1.,1.]:
		land.box(cell,Vector3(side*.55,.77,0),Vector3(.08,.21,.86),land.PLANK)
		land.box(cell,Vector3(side*.37,.35,.427),Vector3(.058,.69,.035),land.COPPER)
	mine_lid=Node3D.new()
	cell.add_child(mine_lid)
	mine_lid.position=Vector3(0,.86,-.4)
	land.box(mine_lid,Vector3(0,0,.39),Vector3(1.19,.09,.83),land.PLANK)
	mine_cell=Node3D.new()
	cell.add_child(mine_cell)
	land.post(mine_cell,Vector3(0,.83,0),Vector3(.34,.24,.34),land.TEAL).material_override=land.enamel(land.TEAL)
	for y:float in [.72,.94]:
		land.post(mine_cell,Vector3(0,y,0),Vector3(.39,.065,.39),land.COPPER)
	mine_cell.visible=not CampaignState.valley.get("cell",false)
	mine_lid.rotation.x=-1.46 if not mine_cell.visible else -.62
	var relay:=station("relay","Relé de manutenção",land.sites.ford+Vector2(2.6,3))
	land.post(relay,Vector3(0,.85,0),Vector3(.62,1.7,.62),land.IRON)
	land.box(relay,Vector3(0,1.23,.30),Vector3(.39,.43,.07),land.TEAL)
	station("records","Registro do pedágio",land.sites.bridge+Vector2(2.6,6.5))
	var archive:Node3D=folk.records.node
	land.box(archive,Vector3(0,.56,0),Vector3(1.05,1.12,.69),land.IRON)
	land.box(archive,Vector3(0,1.17,0),Vector3(.71,.1,.49),land.COPPER)
	station("cathedral","Portas da Catedral",land.sites.cathedral+Vector2(0,2.1))
	station("palace","Portão do Palácio",land.sites.palace+Vector2(0,2.1))
	var clinic:=land.point(land.sites.clinic)
	clinic_lantern=land.box(land,clinic+Vector3(1.0,2.02,2.99),Vector3(.33,.32,.22),land.IRON)
	clinic_lantern.reparent(land.buildings.clinic,true)
	patient=person("patient","Téo","inn",Vector2(-.83,.6),Color("#866759"))

func expedition_residents()->void:
	var board:=station("mail_board","Correio das Encostas",land.sites.mill+Vector2(3.6,5.5))
	land.post(board,Vector3(0,1.,0),Vector3(.18,1.06,.18),land.WOOD)
	land.box(board,Vector3(0,1.58,0),Vector3(1.14,.8,.14),land.WOOD)
	land.box(board,Vector3(-.12,1.58,.083),Vector3(.48,.52,.035),Color("#e1c89a"))
	person("cida","Cida, do pomar","orchard",Vector2(-1.,-.8),Color("#8e5849"))
	person("moleiro","Tomé, moleiro","press",Vector2(-1.5,-.6),Color("#777359"))
	var travel_specs:=[["marta","Marta, tropeira","orchard",0],["avel","Avel, caleiro","kiln",5],
			["luzia","Luzia, mateira","pines",6],["silvo","Silvo, barqueiro","reed",7]]
	for spec:Array in travel_specs:
		var node:=person(spec[0],spec[1],spec[2],Vector2.ZERO,Color("#747852"))
		var anim:=walk_animator(node)
		var route:PackedVector2Array=land.frontier.routes[spec[3]]
		var start:=0 if spec[0]=="marta" else floori(route.size()*.5)
		node.position=land.point(route[start].lerp(route[start+1],.32))
		walkers[spec[0]]={"node":node,"anim":anim,"route":route,"next":start+1,"direction":1,"wait":0.0}

func walk_animator(node:Node3D)->AnimationPlayer:
	var anim:=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	var library:=AnimationLibrary.new()
	library.add_animation("Marcha",preload("res://assets/district/folk/estrada_walk.res"))
	anim.add_animation_library("estrada",library)
	return anim

func travel(delta:float,hero:Vector2)->void:
	for id:String in walkers:
		var w:Dictionary=walkers[id]
		var node:Node3D=w.node
		var here:=Vector2(node.position.x,node.position.z)
		var near:=here.distance_squared_to(hero)
		var anim:AnimationPlayer=w.anim
		node.visible=near<160.*160.
		anim.active=node.visible
		var resting:bool=near<2.65*2.65 or w.wait>0.
		if resting:
			w.wait=maxf(0.,w.wait-delta)
			if near<2.65*2.65:
				var face:=hero-here
				node.rotation.y=rotate_toward(node.rotation.y,atan2(face.x,face.y),delta*3.5)
		else:
			var route:PackedVector2Array=w.route
			var goal:=route[w.next]
			var step:=here.move_toward(goal,delta*1.53)
			var heading:=goal-here
			node.rotation.y=rotate_toward(node.rotation.y,atan2(heading.x,heading.y),delta*3.5)
			node.position=land.point(step)
			if step.is_equal_approx(goal):
				if w.next==0 or w.next==route.size()-1:
					w.direction=-w.direction
					w.wait=7.
				w.next+=w.direction
		if node.visible:
			var clip:="Idle" if resting else "estrada/Marcha"
			if anim.current_animation!=clip:anim.play(clip,.22)

func encounters()->void:
	for spec:Array in [["ruin1","ruin",Vector2(-1,3),RAIDER_SCRIPT],["mine1","mine",Vector2(-2,3),RAIDER_SCRIPT],["mine2","mine",Vector2(2,5),RAIDER_SCRIPT],["guard","bridge",Vector2(0,5),CROSSBOW_SCRIPT],["ash_watch","belfry",Vector2(7,-2),CROSSBOW_SCRIPT],["cairn_watch","cairn",Vector2(6,-3),RAIDER_SCRIPT]]:
		var id:String=spec[0]
		if CampaignState.valley.get("won_"+id,false):continue
		var enemy:=_spawn_enemy(spec[3],land.point(land.sites[spec[1]]+spec[2]),{"guard":"Guarda do pedágio","ash_watch":"Vigia do campanário","cairn_watch":"Saqueador de marcos"}.get(id,"Desmontador"),false)
		actors[id]=enemy
		enemy.died.connect(func(_e):mark("won_"+id,true))
	if not CampaignState.valley.get("won_hound",false):
		var h:=preload("res://scripts/enemies/ReactorFoe.gd").new()
		h.kind="hound"
		h.position=land.point(land.sites.convoy+Vector2(-3,-4))
		add_child(h)
		actors.hound=h
		h.died.connect(func(_e):mark("won_hound",true))

func _spawn_enemy(script:Script,at:Vector3,display_name:String,practice:=true)->CharacterBody3D:
	var enemy:=super._spawn_enemy(script,at,display_name,practice)
	if script==RAIDER_SCRIPT:enemy.terrain_height=land.elevation
	return enemy

func _on_enemy_removed(enemy:CharacterBody3D)->void:
	for id:String in actors:
		if is_instance_valid(actors[id]) and actors[id]==enemy:
			actors.erase(id)
			break

func refresh_clinic()->void:
	var lit:bool=CampaignState.side.get("clinica","")=="A"
	var powered:bool = lit or (not CampaignState.valley.get("outage",false) and CampaignState.side.get("clinica","")!="B")
	land.clinic_light.light_energy=2.5 if powered else 0.0
	var glass:=land.enamel(land.TEAL) if powered else land.mat(Color("#34474b"))
	clinic_lantern.material_override=glass
	land.clinic_sign.material_override=glass
	for window in land.clinic_windows:
		window.material_override=glass
	if lit: patient.position=land.point(land.sites.clinic+Vector2(-1.8,.65))
	if is_instance_valid(pump):
		pump.refresh(self)
		pump.tend_patient(self)
	if CampaignState.side.get("comboio","")=="A":
		folk.trader.node.position=land.point(land.sites.inn+Vector2(1.5,4.0))

func _on_valley_death()->void:
	story("À beira da estrada","Ivo reconhece o sinal do seu implante e traz você de volta à oficina.",{"retry":"Voltar à oficina"},func(_k):
		CampaignState.valley.position=land.sites.forge+Vector2(0,.9)
		CampaignState.valley["hour"]=land.daylight.hour
		CampaignState.save()
		get_tree().reload_current_scene())

func finish_job(id:String,choice:String)->void:
	CampaignState.side[id]=choice
	if CampaignState.valley.get("tracked_quest")==id:
		CampaignState.valley.erase("tracked_quest")
	apply_rewards()
	refresh_clinic()
	checkpoint()

func interact(id:String)->void:
	var jobs:=CampaignState.side
	if folk.has(id) and folk[id].has("stops"):
		var stops:Array=folk[id].stops
		var options:Dictionary={}
		for place:String in [stops[1],stops[2],stops[0]]:
			var feet:=Vector2(_player.position.x,_player.position.z)
			land.navigation.update(feet,land.sites[place])
			options[place]="%s · %d m"%[MAP.NAMES[place],roundi(land.navigation.distance)]
		options["leave"]="Seguir viagem"
		story("Marco de estrada",stops[3],options,func(place):
			if place!="leave":atlas.select_destination(place))
		return
	if ROAD_DIALOGUE.has(id):
		say(folk[id].title,ROAD_DIALOGUE[id])
		return
	match id:
		"cais_vento":fair.embark(self)
		"sineira":
			say("Celina, sineira","A mais nova canta um pouquinho fora do tom. Dá pra ouvir as duas juntas lá no cais." if fair.harbor.get_value("porto","reunidos",false) else "Meu sino balançou sozinho. Aí ouvi uma coisa enorme responder lá em cima. O barco está de prontidão. Toca o sino do cais se quiser subir.")
		"padeira_ceu":
			say("Dora, padeira","O fermento veio voando! Esse pão é pro piloto. E esse miolinho, pro Pinhão." if fair.harbor.get_value("porto","viagens",0)>0 else "Tô com massa pra vinte pães e um pote vazio de fermento. Tomara que o correio do vento volte hoje.")
		"milho_feira":fair.get_feed(self)
		"carter":escort.talk()
		"mail_board":
			if jobs.has("malote"):
				say("Correio das Encostas","O último malote já seguiu. Cida recebe as cartas do moinho no pomar.")
			else:
				story("O pão de amanhã","Um bilhete preso por um prego: “Cida, quantas sacas ainda descem do pomar? Sem resposta, deixo as pedras do moinho paradas. — Tomé”",{"yes":"Levar o bilhete a Cida","leave":"Deixar no quadro"},func(k):
					if k=="yes":accept_job("malote"))
		"cida":
			if jobs.get("malote")=="em curso" and not CampaignState.valley.get("grain_note",false):
				story("O pão de amanhã","Cida conta as marcas na porta do celeiro. “Sete sacas. Diga a Tomé que mande a carroça antes da chuva.” Ela risca um sete no verso do bilhete.",{"take":"Levar a resposta ao moinho","leave":"Voltar depois"},func(k):
					if k=="take":
						mark("grain_note",true)
						update_display())
			elif not escort.active() and not escort.complete():
				say("Cida, do pomar","Está vendo o carro carregado ali na estrada? Noé precisa de companhia para levar o trigo até o moinho.")
			else:say("Cida, do pomar","As maçãs miúdas vão para a prensa. As que cabem na palma da mão eu guardo para os tropeiros.")
		"moleiro":
			if jobs.get("malote")=="em curso" and CampaignState.valley.get("grain_note",false):
				story("O pão de amanhã","Tomé lê o sete e abre a comporta do grão. “Sete sacas dão pão para as duas margens. A primeira fornada é tua.”",{"A":"Partilhar o pão · +12 de vida","leave":"Guardar o bilhete"},func(k):
					if k=="A":finish_job("malote","A"))
			else:say("Tomé, moleiro","Se as velas giram frouxas, é porque o funil está vazio. No pomar sabem quando chega o próximo carro.")
		"guest_bed","clinic_bed":
			var missing:int=_player.max_health-_player.health
			if missing>0:_player.heal(missing)
		"ladder":
			var up:=_player.position.y<1.35
			var landing:Vector2=land.sites.forge+(Vector2(-.98,1.72) if up else Vector2(.05,1.84))
			_player.position=land.point(landing)+Vector3.UP*(2.02 if up else .12)
			_player.velocity=Vector3.ZERO
		"surveyor":
			story("Íria, cartógrafa","A corrente levou minha régua, mas as marcas nas pedras continuam lá. Quer que eu marque o vau no seu mapa?",{"pin":"Marcar o vau no mapa","leave":"Seguir viagem"},func(k):
				if k=="pin":
					CampaignState.valley.erase("tracked_quest")
					mark("destination","ford")
					update_display())
		"lamplighter":
			if CampaignState.valley.get("won_hound",false):
				say("Bento, acendedor","Davi mandou óleo pelo comboio outra vez. Hoje dá para acender as janelas até o último sino.")
			else:
				say("Bento, acendedor","Esperei o carro de óleo até de madrugada. No lugar do sino de Davi, ouvi quatro patas de ferro. Se vir o cão baixar o peito, saia da frente da arrancada.")
		"miller":say("Nilo","Mandávamos tábuas para o cais. Agora a Coroa conta cada viga que passa na ponte. A leste há pedras rasas e água pelos tornozelos.")
		"courier":
			if CampaignState.fair_campaign():
				say("Bel","Correio pro rei! Ah, ele abdicou? Que bom. Eu nunca entreguei carta num poleiro." if is_instance_valid(fair.friend) else "A carruagem foi direto pro palácio. Deu pra ouvir o cocoricó na curva. O arquivo da Catedral emite os passes de visita.")
			else:say("Bel","Siga os marcos de bronze para o norte. O Palácio fica junto à muralha. Sem o mapa do arquivo, ninguém passa do portão.")
		"ivo":
			if CampaignState.fair_campaign():
				say("Ivo","Na próxima corrida minha chaleira vai de rodas. Você vai ver, Pinhão." if is_instance_valid(fair.friend) else "O segundo colocado da corrida ainda nem saiu da linha. Busca o Pinhão antes que inventem de dar o prêmio pra uma chaleira.")
			elif is_instance_valid(pump) and pump.cranking:
				say("Ivo Renn","Quando eu solto a manivela, a agulha cai. Pergunta à Lia o que falta. Eu aguento mais um pouco.")
			else: say("Ivo Renn","A torre de cobre marca a Catedral. Siga a estrada até a ponte do pedágio. Se a guarda apertar, vá pelo comboio e atravesse o vau.")
		"doctor":
			if jobs.get("clinica","")=="A": say("Lia","Téo dormiu assim que a bomba pegou. Pediu pra acordar se o galo ganhar a corrida." if CampaignState.fair_campaign() else "Téo dormiu assim que a bomba pegou. Aquela veterana no caminho da Catedral, a Alda, perguntou pela dona da fivela.")
			elif jobs.get("clinica","")=="B": say("Lia","Vendemos os últimos acumuladores. Por enquanto, só podemos atender de dia.")
			elif CampaignState.valley.get("cell",false):
				story("A última lâmpada","Lia afasta a tampa do painel. “Encaixa aqui. Quando a agulha chegar no verde, eu aviso o Ivo que pode soltar.”",{"A":"Ligar a clínica · +12 de vida","later":"Guardar a célula"},func(k):
					if k=="A": finish_job("clinica","A"))
			elif CampaignState.valley.get("bridge_memory",false):
				story("A última lâmpada","Lia segura a máscara sobre o rosto de Téo. “A célula queimou. Tem uma no depósito da mina. Ou Davi pode te ceder a reserva do comboio.”",{"mine":"Buscar a célula na mina","convoy":"Negociar com Davi","later":"Voltar depois"},func(route):
					if route!="later":
						CampaignState.valley["cell_route"]=route
						accept_job("clinica")
						update_display())
			else:
				story("A última lâmpada","A bomba parou. Tem uma célula na mina, a oeste. Davi carrega outra no comboio. Traga qualquer uma das duas.",{"yes":"Buscar uma célula","later":"Agora não"},func(k):
					if k=="yes":
						accept_job("clinica"))
		"depot":
			if CampaignState.valley.get("cell",false): say("Depósito","A caixa de células está vazia.")
			elif is_instance_valid(actors.get("mine1")) or is_instance_valid(actors.get("mine2")): say("Depósito","Os desmontadores ainda guardam as caixas.")
			else:
				mark("cell",true)
				say("Célula recuperada","Há carga suficiente para religar a enfermaria. Leve-a a Lia ou negocie com Davi.")
		"trader":
			if CampaignState.valley.get("cell",false) and jobs.get("clinica","") not in ["A","B"]:
				story("Uma oferta de Davi","A célula vale uma boa lâmina. A clínica ainda espera por ela.",{"sell":"Vender a célula · +4 de ataque","keep":"Guardar para Lia"},func(k):
					if k=="sell":finish_job("clinica","B"))
			elif jobs.get("clinica","")=="em curso" and not CampaignState.valley.get("cell",false):
				if not CampaignState.valley.get("seen_ford",false):
					if CampaignState.valley.get("cell_route","")=="convoy":mark("davi_requests_ford",true)
					say("Carga de retorno","Davi aceita trocar a célula por uma rota segura. Reconheça o vau a noroeste do comboio e volte com a notícia.")
					return
				story("Carga de retorno","Davi tem uma célula reserva. Em troca, quer a localização de uma travessia que evite o pedágio.",{"deal":"Indicar o vau e receber a célula","later":"Sair"},func(k):
					if k=="deal":mark("cell",true))
			else: convoy_job()
		"innkeeper":
			if CampaignState.fair_campaign() and not CampaignState.valley.get("milho",false):
				fair.get_feed(self)
				return
			var finished:bool=jobs.get("poco","") in ["A","B"]
			var options:Dictionary={}
			if not finished:options["yes"]="Investigar o relé"
			options.merge({"dawn":"Partir ao amanhecer · 06h30","night":"Partir ao anoitecer · 19h30","later":"Sair"})
			var news:="O rádio deixou de repetir a mesma madrugada." if finished else "Meu rádio capta a voz de uma engenheira. O sinal vem do relé junto ao vau, a leste da ponte."
			story("Alzira · Pousada",news+" Se vai pegar a estrada, posso te acordar na hora da partida.",options,func(k):
				if k=="yes":accept_job("poco")
				elif k in ["dawn","night"]:
					land.daylight.rest_at_inn(k=="dawn")
					checkpoint()
					update_display())
		"relay":
			if jobs.get("poco","")=="em curso":
				story("A última transmissão","O relé guarda o pedido de uma engenheira para que avisem sua família.",{"A":"Transmitir a despedida · +12 de vida","B":"Preservar o registro · +4 de ataque"},func(k):finish_job("poco",k))
			else:say("Relé de manutenção","O selo da pousada aparece gravado na tampa. Há uma voz presa à frequência.")
		"veteran":
			if CampaignState.valley.get("bridge_memory",false) and not CampaignState.valley.get("bridge_witness",false):
				story("Alda · A ponte do pedágio","“Dois toques era passagem livre. Eu mesma toquei o sino. Ouvi você mandar abrir, Nara.” Alda olha para a fivela. “Na Catedral tem uma cópia da ordem. Olha quem assinou.”",{"listen":"Guardar o testemunho"},func(_k):mark("bridge_witness",true))
			elif jobs.get("armadura","") in ["A","B"]:say("Alda","Reconheço essa estrada. Obrigada por ter voltado.")
			elif CampaignState.valley.get("record",false):
				story("O nome na armadura","O registro descreve a evacuação que Alda tentou esquecer.",{"A":"Restituir a memória · +12 de vida","B":"Apagar o registro · +4 de ataque"},func(k):finish_job("armadura",k))
			else:
				story("O nome na armadura","Alda reconhece o brasão de Nara. Seu último registro de serviço ficou no posto do pedágio.",{"yes":"Recuperar o registro","later":"Sair"},func(k):
					if k=="yes":
						accept_job("armadura"))
		"records":
			if jobs.get("armadura","")=="em curso":
				mark("record",true)
				say("Arquivo recuperado","O nome de Alda consta da última ordem. Volte à entrada da Catedral.")
			else:say("Arquivo do pedágio","Registros da guarda. A veterana junto à Catedral conhece o código.")
		"patient":
			if jobs.get("clinica","")=="A":say("Téo","Agora dá pra ouvir os passarinhos por cima da máquina.")
			elif CampaignState.valley.get("bridge_memory",false) and jobs.get("clinica","")!="B":say("Téo","Quando o Ivo cansa, eu conto até dez pra ele. Quer contar comigo?")
			else:say("Téo","Lia disse para esperar aqui enquanto a enfermaria está escura.")
		"cathedral":enter_region(2)
		"palace":
			if CampaignState.fair_campaign() and not CampaignState.valley.get("milho",false):say("Portão do palácio","Lá dentro, o galo está empoleirado no trono. Como vai convencer ele a descer? Alzira tem milho na banca da feira.")
			elif CampaignState.fair_campaign() and CampaignState.map_choice.is_empty():say("Portão do palácio","“Visita ao rei? Só com passe.” O guarda aponta a torre da Catedral. O arquivo fica lá.")
			elif CampaignState.map_choice.is_empty():say("Palácio de Véspera","O portão exige a chave do arquivo da Catedral.")
			else:enter_region(3)

func accept_job(id:String)->void:
	var previous:=MAP.tracked()
	CampaignState.side[id]="em curso"
	if previous.is_empty() and not land.sites.has(CampaignState.valley.get("destination","")):
		CampaignState.valley["tracked_quest"]=id
	checkpoint()
	update_display()

func convoy_job()->void:
	var jobs:=CampaignState.side
	if jobs.get("comboio","") in ["A","B"]:say("Davi","A carga chegou. A estrada volta a ter gente.")
	elif is_instance_valid(actors.get("hound")):
		story("O comboio sem bandeira","Um cão de escória ronda os eixos da segunda carroça. Ninguém atrela os animais enquanto ele estiver por perto.",{"yes":"Proteger o comboio","later":"Sair"},func(k):
			if k=="yes":
				accept_job("comboio"))
	else:
		story("O comboio sem bandeira","O caminho está livre. Davi espera sua indicação de destino.",{"A":"Enviar remédios à pousada · +12 de vida","B":"Abastecer a fronteira · +4 de ataque"},func(k):finish_job("comboio",k))

func enter_region(ch:int)->void:
	var label_name:="Catedral do Véu" if ch==2 else "Palácio de Véspera"
	story(label_name,"Você poderá voltar ao vale pelo portão de entrada.",{"go":"Entrar","later":"Continuar explorando"},func(k):
		if k=="go":
			CampaignState.chapter=ch
			checkpoint()
			get_tree().change_scene_to_file("res://scenes/Cathedral.tscn" if ch==2 else "res://scenes/Finale.tscn"))

func interface()->void:
	overlay=CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(vitals)
	vitals.actor=_player
	vitals.mouse_filter=Control.MOUSE_FILTER_IGNORE
	vitals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var minimap:=preload("res://scripts/world/minimap.gd").new()
	minimap.actor=_player
	minimap.land=land
	vitals.add_child(minimap)
	var panel:=PanelContainer.new()
	overlay.add_child(panel)
	panel.anchor_left=1.
	panel.anchor_right=1.
	panel.offset_left=-323
	panel.offset_right=-18
	panel.offset_top=18
	panel.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel",preload("res://scripts/mission/reliquary_style.gd").frame(17,11))
	var stack:=VBoxContainer.new()
	panel.add_child(stack)
	location=Label.new()
	location.add_theme_font_override("font",preload("res://assets/hud/pixelify.ttf"))
	location.modulate=Color("#f6ce95")
	stack.add_child(location)
	journal=Label.new()
	journal.add_theme_font_override("font",preload("res://assets/hud/pixelify.ttf"))
	journal.add_theme_font_size_override("font_size",14)
	stack.add_child(journal)
	prompt=Label.new()
	prompt.add_theme_font_override("font",preload("res://assets/hud/pixelify.ttf"))
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left=-320
	prompt.offset_right=320
	prompt.offset_top=-102
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_constant_override("outline_size",6)
	atlas=MAP.new()
	atlas.land=land
	atlas.actor=_player
	atlas.process_mode=Node.PROCESS_MODE_ALWAYS
	overlay.add_child(atlas)
	atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atlas.hide()
	process_mode=Node.PROCESS_MODE_PAUSABLE
	atlas.gui_input.connect(func(e:InputEvent):
		if e.is_action_pressed("valley_map") or e.is_action_pressed("ui_cancel"):close_map())
	atlas.focus_mode=Control.FOCUS_ALL
	atlas.destination_changed.connect(checkpoint)

func close_map()->void:
	atlas.hide()
	get_tree().paused=false
	get_viewport().set_input_as_handled()

func _unhandled_input(e:InputEvent)->void:
	if e.is_action_pressed("ui_cancel") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		story("Acampamento","O vale conserva as trilhas descobertas e as escolhas de Nara.",{"resume":"Continuar explorando","save":"Salvar campanha","new":"Nova jornada"},func(k):
			if k=="save":checkpoint()
			elif k=="new":
				story("Nova jornada","Começar outra campanha substitui o progresso atual e gera um novo vale. Os finais descobertos ficam no histórico.",{"cancel":"Manter minha campanha","reset":"Gerar outro vale"},func(action):
					if action=="reset":_restart_campaign()))
		return
	if e.is_action_pressed("valley_map") and not get_tree().paused:
		_play_sound(preload("res://assets/district/salvage/gui_click_2.mp3"),-17)
		atlas.show()
		atlas.queue_redraw()
		atlas.grab_focus()
		get_tree().paused=true
		get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(_player) and is_inside_tree():
		checkpoint()

func _physics_process(delta:float)->void:
	if not is_instance_valid(journal):return
	land.daylight.advance(delta)
	var p:=Vector2(_player.position.x,_player.position.z)
	land.cutaway(p,_player.position.y,camera.global_position)
	land.frontier.update_obstacles(p)
	travel(delta,p)
	escort.advance(delta,p)
	if not CampaignState.valley.get("outage",false) and not CampaignState.side.get("clinica","") in ["A","B"] and p.distance_to(land.sites.clinic)<8:
		if outage_time<0.0:outage_time=0.0
		outage_time+=delta
		land.clinic_light.light_energy=2.3 if sin(outage_time*28.0)>.0 else .12
		if outage_time>=.7:
			mark("outage",true)
			refresh_clinic()
	update_interaction(p)
	if not nearest.is_empty() and Input.is_action_just_pressed("interact"): interact(nearest)
	target_time-=delta
	if target_time<=0:
		target_time=.12
		update_display()
	checkpoints+=delta
	if checkpoints>SAVE_INTERVAL:
		checkpoints=0
		checkpoint()

func update_interaction(p:Vector2)->void:
	var candidates:Array[String]=[]
	var closest_distance:=2.45
	nearest=""
	for id:String in folk:
		var pos:Vector3=folk[id].node.position
		if id in ["guest_bed","clinic_bed"]:
			if id=="clinic_bed" and CampaignState.side.get("clinica","")!="A":continue
			var room:Vector2=p-land.sites["inn" if id=="guest_bed" else "clinic"]
			if absf(room.x)>3.05 or absf(room.y)>2.6 or _player.health>=_player.max_health:continue
		var distance:=p.distance_to(Vector2(pos.x,pos.z))
		if distance>=2.45:continue
		candidates.append(id)
		if distance<closest_distance:
			closest_distance=distance
			nearest=id
	if chosen_interaction in candidates:
		nearest=chosen_interaction
	else:
		chosen_interaction=""
	if candidates.size()>1 and Input.is_action_just_pressed("cycle_interaction"):
		nearest=candidates[(candidates.find(nearest)+1)%candidates.size()]
		chosen_interaction=nearest
	interaction_marker.visible=not nearest.is_empty()
	if nearest.is_empty():
		prompt.text=""
		return
	var target:Dictionary=folk[nearest]
	var is_person:bool=target.get("person",false)
	interaction_marker.global_position=target.node.global_position+Vector3.UP*(2.12 if is_person else 1.58)
	var action:String={"records":"Ler registro","relay":"Examinar relé","depot":"Examinar caixa","cathedral":"Entrar","palace":"Examinar portão"}.get(nearest,"Conversar" if is_person else "Interagir")
	if nearest=="milho_feira":action="Comemorar" if not CampaignState.ending.is_empty() else ("Falar com Alzira" if CampaignState.valley.get("milho",false) else "Pegar milho")
	if nearest=="depot":
		var guards:=int(is_instance_valid(actors.get("mine1")))+int(is_instance_valid(actors.get("mine2")))
		if CampaignState.valley.get("cell",false):action="Examinar caixa vazia"
		elif guards==0:action="Recolher célula"
		else:action="Examinar · %d na guarda"%guards
	if nearest in ["guest_bed","clinic_bed"]:action="Recuperar %d PV"%(_player.max_health-_player.health)
	if nearest=="mail_board":action="Ler bilhete"
	if nearest=="cais_vento":action="Embarcar"
	if nearest=="carter" and escort.active():
		action={"repair":"Firmar a roda","unload":"Descarregar"}.get(escort.state.phase,"Falar com Noé")
	if target.has("stops"):action="Consultar direções"
	if nearest=="ladder":action="Subir" if _player.position.y<1.35 else "Descer"
	prompt.text="[E] %s · %s"%[action,target.title]
	if candidates.size()>1:prompt.text+="     [F] Alternar"

func update_display()->void:
	var p:=Vector2(_player.position.x,_player.position.z)
	var sector:String="Estradas de Véspera" if maxf(absf(p.x),absf(p.y))<48. else land.frontier.REGIONS[land.frontier.region(p)]
	var distance:=12.0
	for id:String in land.sites:
		if id==escort.PIN:continue
		var d:=p.distance_to(land.sites[id])
		if d<4.5 and not CampaignState.valley.get("seen_"+id,false):
			mark("seen_"+id,true)
		if d<distance:
			distance=d
			sector=MAP.NAMES[id]
	location.text="VALE DA FUNDIÇÃO   /   "+sector
	var active_jobs:=CampaignState.side.values().count("em curso")
	vitals.queue_redraw()
	var tracked:=MAP.tracked()
	var site:=MAP.destination(land.sites)
	land.navigation.update(p,land.sites[site])
	var meters:=roundi(land.navigation.distance)
	var objective:="Procure o arquivo da Catedral" if CampaignState.map_choice.is_empty() else "Siga para o Palácio"
	if not tracked.is_empty():objective=MAP.step(tracked)[1]
	elif CampaignState.valley.get("destination","")==site:objective="Siga até o local marcado"
	elif is_instance_valid(pump) and pump.guiding:objective="Siga Ivo até a clínica"
	elif not MAP.opening_step().is_empty():objective=MAP.opening_step()[1]
	journal.text=objective+"\n"+str(MAP.NAMES[site])+(" · Você chegou" if p.distance_to(land.sites[site])<=4. else " · %d m"%meters)
	if CampaignState.fair_campaign() and CampaignState.ending.is_empty() and tracked.is_empty():
		journal.text="Traga Pinhão de volta à feira\n"+journal.text
	var nearby_cart:=escort.active() and p.distance_to(Vector2(escort.position.x,escort.position.z))<14.
	if site==escort.PIN:
		journal.text=escort.MISSION+"\n"+escort.status()
		if not nearby_cart:journal.text+="\nCarroça · %d m"%meters
	elif nearby_cart:journal.text+="\n"+escort.status()
	if active_jobs>1:journal.text+="\n%d missões em curso"%active_jobs
	if not nearby_cart:journal.text+="\nMouse  Câmera   ·   Roda  Distância\nM  Atlas do vale   ·   Esc  Pausa"
	if not CampaignState.valley.get("arrived",false):journal.text+="\nWASD mover   ·   Shift caminhar\nEspaço pular   ·   Ctrl rolar\nE conversar   ·   J atacar"
	# Keep foes on the sloping banks as they leave their camps.
	for id:String in actors:
		if is_instance_valid(actors[id]):
			var enemy:Node3D=actors[id]
			var pos:=enemy.position
			pos.y=land.elevation(pos.x,pos.z)
			if absf(pos.x-land.bridge_x)<1.48 and absf(pos.z-land.river(land.bridge_x))<6:pos.y=maxf(pos.y,.06)
			enemy.position=pos
