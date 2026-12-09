extends RefCounted

const FONT := preload("res://assets/hud/pixelify.ttf")
const STOPS := [
	["mill","orchard","press","Leve o carro pelo pomar. A farinha volta por esta mesma estrada."],
	["convoy","kiln","signal","A cal segue para os fornos. A luz verde, mais adiante, marca o farol."],
	["ruin","pines","cairn","Depois do pouso, conte as pedras em pé. Os nomes ficam do lado do nascente."],
	["lodge","reed","belfry","À primeira badalada procure o rancho. A segunda só se ouve junto ao sino partido."]
]

static func build(valley)->void:
	var land=valley.land
	for i in STOPS.size():
		var spec:Array=STOPS[i]
		var path:PackedVector2Array=land.frontier.routes[i]
		for j in range(1,path.size()):
			var a:=path[j-1]
			var b:=path[j]
			if maxf(absf(b.x),absf(b.y))<56.:continue
			var heading:=a.direction_to(b)
			# Intersect the outbound line with the first side of the 112 m square.
			var t:=Vector2.INF
			if absf(heading.x)>.0001:t.x=(signf(heading.x)*56.-a.x)/heading.x
			if absf(heading.y)>.0001:t.y=(signf(heading.y)*56.-a.y)/heading.y
			var edge_point:=a+heading*minf(t.x,t.y)
			var spot:=edge_point+heading.orthogonal()*1.78
			var id:="waypost_"+str(spec[1])
			var post:Node3D=valley.station(id,"Marco de estrada",spot)
			valley.folk[id]["stops"]=spec
			post.rotation.y=atan2(-heading.y,heading.x)
			land.post(post,Vector3(0,1.19,0),Vector3(.18,1.30,.18),land.WOOD)
			land.post(post,Vector3(0,.28,0),Vector3(.26,.30,.26),land.STONE)
			land.collider(post,Vector3(0,1.1,0),Vector3(.22,2.4,.22))
			land.post(post,Vector3(0,2.43,0),Vector3(.25,.055,.25),land.COPPER)
			arrow(land,post,1.,2.06,valley.MAP.NAMES[spec[1]])
			arrow(land,post,-1.,1.62,valley.MAP.NAMES[spec[0]])
			break

static func arrow(land,post:Node3D,side:float,y:float,caption:String)->void:
	var board:=Node3D.new()
	post.add_child(board)
	board.position=Vector3(0,y,.055)
	if side<0.:board.rotation.y=PI
	land.box(board,Vector3(.44,0,0),Vector3(1.59,.32,.13),land.PLANK)
	var tip:MeshInstance3D=land.piece(board,land.meshes.gable,Vector3(1.34,0,0),Vector3(.32,.22,.13),land.PLANK)
	tip.rotation.z=-PI*.5
	for face:float in [-1.,1.]:
		var ink:=Label3D.new()
		ink.font=FONT
		ink.text=caption
		ink.font_size=60
		ink.pixel_size=.0018
		ink.outline_size=3
		ink.outline_modulate=Color("#4a3025")
		ink.modulate=Color("#ffebb8")
		ink.position=Vector3(.51,0,face*.072)
		ink.rotation.y=PI if face<0. else 0.
		ink.visibility_range_end=24.
		board.add_child(ink)
		land.box(board,Vector3(-.26,0,face*.073),Vector3(.067,.067,.026),land.COPPER,true)
