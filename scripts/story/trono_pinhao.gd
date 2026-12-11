extends Node3D
const BIRD:=preload("res://scripts/story/pinhao.gd")
signal rescued
const ENDINGS:={"pinhao_devolver":"Devolver a coroa a Mara","pinhao_taca":"Fazer a taça da corrida","pinhao_milho":"Transformar em comedouro"}
const TITLES:={"pinhao_devolver":"Um rei de folga","pinhao_taca":"Campeão por uma bicada","pinhao_milho":"O melhor prato do reino"}
const CODAS:={
	"pinhao_devolver":"Mara guarda a coroa e acrescenta uma linha ao regulamento: o próximo rei precisa saber assinar o nome. Na feira, Pinhão dá uma bicada no contrato. Nara tira o papel de perto.",
	"pinhao_taca":"A coroa vira o troféu da corrida. O juiz dá a vitória a Pinhão por uma bicada de vantagem. Ivo, segundo colocado com uma chaleira, pede a medição oficial.",
	"pinhao_milho":"Nara forra a coroa com um pires e enche de milho. Pinhão divide o banquete com três pardais. É a primeira cerimônia real em que ninguém precisa fazer discurso."}
var bird:=BIRD.new()
var camera:Camera3D
var corn:=Node3D.new()
var tin:Node3D
var grip:=Node3D.new()
var wrist:=BoneAttachment3D.new()
var left_behind:Node3D
var hero:CharacterBody3D
var time:=-1.
var start_pos:Vector3
var landing:Vector3
var voice:=AudioStreamPlayer3D.new()

func _ready()->void:
	var frame:=BIRD.DARK
	var cushion:=Color("#ab4237")
	BIRD.piece(self,BoxMesh.new(),Vector3(0,.14,0),Vector3(1.52,.28,1.30),frame)
	BIRD.piece(self,BoxMesh.new(),Vector3(0,.39,0),Vector3(1.25,.23,1.08),BIRD.GOLD)
	BIRD.piece(self,BoxMesh.new(),Vector3(0,.55,0),Vector3(1.17,.16,1.02),cushion)
	BIRD.piece(self,BoxMesh.new(),Vector3(0,1.14,-.44),Vector3(1.20,1.42,.12),BIRD.GOLD)
	BIRD.piece(self,BoxMesh.new(),Vector3(0,1.14,-.35),Vector3(1.04,1.23,.10),cushion)
	for s:float in [-1.,1.]:
		BIRD.bar(self,Vector3(.61*s,.36,.27),Vector3(.61*s,.91,.27),.10,BIRD.GOLD)
		BIRD.bar(self,Vector3(.61*s,.91,.35),Vector3(.61*s,.91,-.42),.105,BIRD.GOLD)
		BIRD.oval(self,Vector3(.58*s,1.91,-.44),Vector3.ONE*.13,BIRD.GOLD)
	add_child(bird)
	bird.position=Vector3(0,.65,.06)
	bird.rotation.y=-1.06
	bird.scale=Vector3.ONE*1.28
	bird.crown.show()
	add_child(voice)
	voice.stream=preload("res://assets/festa/resgate.wav")
	voice.unit_size=3.
	add_child(corn)
	corn.hide()
	for i in 9:
		var a:=i*2.4
		BIRD.oval(corn,Vector3(cos(a)*.11,.044,sin(a)*.09),Vector3(.05,.045,.039),BIRD.GOLD)
	set_process(false)

func offer_grain(nara:CharacterBody3D)->void:
	if time>=0.:return
	hero=nara
	hero.global_position=to_global(Vector3(-.83,.05,1.48))
	hero.rotation.y=-.48
	start_pos=bird.position
	landing=Vector3(-.51,.046,1.09)
	corn.position=landing+Vector3(.49,0,-.17)
	tin=preload("res://scripts/story/feira.gd").make_tin(self)
	tin.scale=Vector3.ONE*.82
	add_child(grip)
	grip.position=Vector3(-.52,1.19,1.31)
	var sword:=hero.find_child("Espada_Nara",true,false)
	if sword:sword.hide()
	var sk:Skeleton3D=hero.find_children("*","Skeleton3D",true,false)[0]
	sk.process_mode=Node.PROCESS_MODE_ALWAYS
	var hand:=preload("res://scripts/story/reach.gd").new()
	hand.guard_arm=true
	hand.target=grip
	sk.add_child(hand)
	sk.add_child(wrist)
	wrist.bone_name="Sword"
	left_behind=BIRD.make_crown(self)
	left_behind.position=start_pos+Vector3(-.18,.02,0)
	left_behind.rotation.z=.22
	left_behind.hide()
	process_mode=Node.PROCESS_MODE_ALWAYS
	camera=Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.position=Vector3(1.76,1.58,2.73)
	camera.look_at(to_global(Vector3(-.22,.91,.53)),Vector3.UP)
	camera.fov=49
	get_tree().paused=true
	time=0.
	voice.play()
	set_process(true)

func _process(delta:float)->void:
	time+=delta
	var shake:float=sin(time*43.)*(1.-smoothstep(.30,.53,time))
	grip.position.y=1.19+.047*shake-.22*smoothstep(.43,.77,time)
	hero._animation.advance(delta)
	tin.global_position=wrist.global_position+Vector3(.094,-.095,-.078)
	tin.rotation.z=.24*shake-.84*smoothstep(.43,.77,time)
	corn.visible=time>=.60
	var jump:=clampf((time-.43)/.75,0.,1.)
	var follow:=smoothstep(.43,1.38,time)
	camera.fov=lerpf(49.,55.,follow)
	camera.look_at(to_global(Vector3(-.22,.91-.27*follow+.15*sin(PI*jump),.53)),Vector3.UP)
	left_behind.visible=jump>0.
	bird.crown.visible=jump<=0.
	bird.stride=sin(PI*jump)
	bird.rotation.y=lerp_angle(-1.06,.35,smoothstep(.43,1.18,time))
	bird.position=start_pos.lerp(landing,jump)+Vector3.UP*sin(PI*jump)*.61
	var feeding:=smoothstep(1.21,1.42,time)
	bird.peck=feeding*(.70+.29*sin((time-1.38)*10.))
	bird.body.rotation.z=-feeding*(.94+.42*bird.peck)
	if time>=2.55:
		set_process(false)
		rescued.emit()
