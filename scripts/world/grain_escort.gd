extends Node3D

const JOB:="sacas"
const PIN:="grain_cart"
const MISSION:="As sete sacas"
const CART:=preload("res://scripts/world/grain_cart.gd")
class Axle extends Node3D:
	func take_damage(amount:int,source:Node)->void:
		get_parent().take_damage(amount,source)

var valley
var path:=Curve2D.new()
var journey:=0.
var state:Dictionary
var cart:=CART.new()
var axle:=Axle.new()
var carter:Node3D
var animator:AnimationPlayer
var waiting:=""
var attackers:Array[CharacterBody3D]=[null,null]

func setup(scene)->void:
	valley=scene
	var road:PackedVector2Array=valley.land.frontier.grain_road
	path.bake_interval=.5
	path.add_point(road[0].move_toward(road[1],5.))
	for i in range(1,road.size()-1):
		var corner:=road[i]
		var before:=corner.move_toward(road[i-1],1.6)
		var after:=corner.move_toward(road[i+1],1.6)
		path.add_point(before,Vector2.ZERO,(corner-before)*.67)
		path.add_point(after,(corner-after)*.67,Vector2.ZERO)
	path.add_point(road[-1].move_toward(road[-2],4.))
	journey=path.get_baked_length()
	state=CampaignState.valley.get("freight",{})
	cart.build(valley.land,self)
	axle.position=Vector3(.80,0.,.26)
	add_child(axle)
	carter=valley.person("carter","Noé, carroceiro","orchard",Vector2.ZERO,Color("#6b8280"))
	animator=valley.walk_animator(carter)
	if complete():
		cart.sacks.hide()
	pose(journey if complete() else float(state.get("meters",0.)))
	if active() and state.get("phase")=="ambush":spawn_ambush()

func active()->bool:
	return CampaignState.side.get(JOB)=="em curso"

func complete()->bool:
	return CampaignState.side.get(JOB) in ["A","B"]

func pose(meters:float)->void:
	var point:=path.sample_baked(meters)
	var forward:=path.sample_baked(minf(journey,meters+.90))-path.sample_baked(maxf(0.,meters-.90))
	forward=forward.normalized()
	var side:=Vector2(forward.y,-forward.x)
	var front:Vector3=valley.land.point(point+forward*.8)
	var back:Vector3=valley.land.point(point-forward*.8)
	var right:Vector3=valley.land.point(point+side*.78)
	var left:Vector3=valley.land.point(point-side*.78)
	var up:=(front-back).cross(right-left).normalized()
	var z_axis:=(front-back).normalized()
	basis=Basis(up.cross(z_axis),up,z_axis).orthonormalized()
	position=(right+left)*.5
	cart.roll(meters)
	carter.position=valley.land.point(point+forward*2.06)
	carter.rotation.y=atan2(forward.x,forward.y)
	if active():valley.land.sites[PIN]=point

func motion(walking:bool)->void:
	var clip:="estrada/Marcha" if walking else "Idle"
	if animator.current_animation!=clip:animator.play(clip,.20)

func advance(delta:float,hero:Vector2)->void:
	if not active():return
	if state.phase=="ambush":
		# One looter goes for the load until Nara intercepts him; his partner covers him.
		var looter:=attackers[0]
		if is_instance_valid(looter) and not looter.dead:
			var nearby:=looter.global_position.distance_to(valley._player.global_position)<3.4
			looter.player=valley._player if nearby or state.integrity==0 else axle
		return
	if state.phase!="road":return
	var here:=Vector2(position.x,position.z)
	var local:Vector3=to_local(valley._player.global_position)
	waiting=""
	if hero.distance_to(here)>9.:waiting="Noé está esperando por você"
	elif absf(local.x)<.87 and local.z>.55 and local.z<3.1:waiting="Caminhe ao lado da carroça"
	if not waiting.is_empty():
		motion(false)
		return
	var speed:=lerpf(2.25,3.80,smoothstep(2.8,7.,local.z))
	var stop:=journey if int(state.defeated)==3 else journey*.48
	var meters:=minf(stop,float(state.meters)+speed*delta)
	state.meters=meters
	pose(meters)
	if meters<stop:
		motion(true)
		animator.speed_scale=speed/2.25
		return
	animator.speed_scale=1.
	motion(false)
	if int(state.defeated)==3:
		state.phase="unload"
	else:
		state.phase="ambush"
		spawn_ambush()
	valley.checkpoint()

func spawn_ambush()->void:
	for i in 2:
		if int(state.defeated)&(1<<i):continue
		var ahead:=path.sample_baked(float(state.meters)+6.+i*2.5)
		var offset:=Vector2(basis.x.x,basis.x.z)*(1.65 if i==0 else -1.65)
		var at:Vector3=valley.land.point(ahead+offset)
		var raider:CharacterBody3D=valley._spawn_enemy(valley.RAIDER_SCRIPT,at,["Ladrão de grãos","Vigia da estrada"][i],false)
		attackers[i]=raider
		valley.actors["grain_raider_"+str(i)]=raider
		raider.died.connect(raider_down.bind(i))
	if is_instance_valid(attackers[0]) and state.integrity>0:
		attackers[0].player=axle

func raider_down(_enemy:Node3D,index:int)->void:
	attackers[index]=null
	state.defeated=int(state.defeated)|(1<<index)
	if int(state.defeated)==3:
		state.phase="repair" if state.integrity==0 else "road"
	valley.checkpoint()

func take_damage(amount:int,_source:Node=null)->void:
	if not active() or state.phase!="ambush" or state.integrity<=0:return
	state.integrity=maxi(0,int(state.integrity)-amount)
	var shake:=create_tween()
	cart.load_bed.rotation.z=.055
	shake.tween_property(cart.load_bed,"rotation:z",0.,.19)
	if state.integrity==0:valley.checkpoint()

func status()->String:
	match state.get("phase",""):
		"ambush":
			var remaining:=2-int(bool(int(state.defeated)&1))-int(bool(int(state.defeated)&2))
			return "Emboscada · %d na estrada\nEixo da carroça · %d%%"%[remaining,state.integrity]
		"repair":return "Eixo quebrado · fale com Noé"
		"unload":return "No moinho · fale com Noé para descarregar"
	var direction:="Acompanhe Noé" if waiting.is_empty() else waiting
	return "%s\nMoinho das Velas · %d m"%[direction,ceili(journey-float(state.meters))]

func talk()->void:
	if complete():
		valley.say("Noé","Tomé já pôs as pedras para girar. Guardei um punhado de grãos para plantar de novo no pomar.")
	elif not active():
		valley.story(MISSION,"Noé aperta as correias. “São sete sacas de trigo. Na última viagem, dois homens vieram atrás da carga. Caminha comigo até o moinho?”",
				{"go":"Escoltar a carroça","leave":"Talvez depois"},func(choice):
					if choice=="go":
						state={"meters":0.,"phase":"road","defeated":0,"integrity":100}
						CampaignState.valley["freight"]=state
						valley.land.sites[PIN]=path.sample_baked(0.)
						valley.accept_job(JOB))
	elif state.phase=="repair":
		valley.story("A cunha do eixo","Noé ergue o varal. Há uma cunha sob o banco para firmar a roda até o moinho.",
				{"fix":"Ajudar a firmar a roda","leave":"Agora não"},func(choice):
					if choice=="fix":
						state.integrity=65
						state.phase="road"
						valley.checkpoint())
	elif state.phase=="unload":
		valley.story(MISSION,"Tomé pesa a última saca. Noé separa sua parte: pão para a viagem ou uma tira de aço para reforçar a lâmina.",
				{"A":"Levar pão · +12 de vida","B":"Reforçar a lâmina · +4 de ataque","later":"Decidir depois"},func(choice):
					if choice in ["A","B"]:
						cart.sacks.hide()
						valley.land.sites.erase(PIN)
						if CampaignState.valley.get("destination")==PIN:CampaignState.valley.erase("destination")
						valley.finish_job(JOB,choice)
						valley.update_display())
	elif state.phase=="ambush":
		valley.say("Noé","Um deles quer quebrar o eixo. Segure os dois enquanto eu seguro o carro!")
	else:
		valley.say("Noé","Vou pelo meio dos sulcos. Se você ficar para trás, eu espero.")
