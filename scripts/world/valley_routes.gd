extends RefCounted
## Navigation along the same seeded polylines that paint the terrain and the atlas.
var graph := AStar2D.new()
var edges: Array[Vector2i] = []
var crossings: PackedVector2Array
var route := PackedVector2Array()
var distance := 0.0
var last_start := Vector2.INF
var last_goal := Vector2.INF
var river: Callable

func build(roads:Array, river_height:Callable, bridge_centers:PackedVector2Array)->void:
	river=river_height
	crossings=bridge_centers
	var pieces:Array[PackedVector2Array]=[]
	for road:PackedVector2Array in roads:
		for i in range(1,road.size()):
			pieces.append(PackedVector2Array([road[i-1],road[i]]))
	var ids:Dictionary={}
	for i in pieces.size():
		var a:=pieces[i][0]
		var b:=pieces[i][1]
		for j in range(i+1,pieces.size()):
			var hit=Geometry2D.segment_intersects_segment(a,b,pieces[j][0],pieces[j][1])
			if hit!=null:
				pieces[i].append(hit)
				pieces[j].append(hit)
		var ordered:=Array(pieces[i])
		ordered.sort_custom(func(p:Vector2,q:Vector2):return a.distance_squared_to(p)<a.distance_squared_to(q))
		var previous:=-1
		for p:Vector2 in ordered:
			var key:=Vector2i((p*100.).round())
			if not ids.has(key):
				ids[key]=ids.size()
				graph.add_point(ids[key],p)
			var id:int=ids[key]
			if previous>=0 and previous!=id and not graph.are_points_connected(previous,id):
				graph.connect_points(previous,id)
				edges.append(Vector2i(previous,id))
			previous=id

func closest_edge(p:Vector2)->int:
	var best:=-1
	var score:=INF
	var bank:float=p.y-river.call(p.x)
	for i in edges.size():
		var edge:=edges[i]
		var near:=Geometry2D.get_closest_point_to_segment(p,graph.get_point_position(edge.x),graph.get_point_position(edge.y))
		var d:=p.distance_squared_to(near)
		if d>=score:continue
		# An off-road approach must not jump to the other bank.
		var far_bank:float=near.y-river.call(near.x)
		if absf(bank)>1. and absf(far_bank)>1. and bank*far_bank<0.:continue
		score=d
		best=i
	return best

func attach(p:Vector2,edge:Vector2i,id:int)->void:
	var near:=Geometry2D.get_closest_point_to_segment(p,graph.get_point_position(edge.x),graph.get_point_position(edge.y))
	graph.add_point(id,near)
	graph.connect_points(id,edge.x)
	graph.connect_points(id,edge.y)

func update(p:Vector2,goal:Vector2)->void:
	if goal==last_goal and p.distance_squared_to(last_start)<2.25:return
	last_start=p
	last_goal=goal
	distance=p.distance_to(goal)
	route.clear()
	if distance<4.:return
	var start_edge:=closest_edge(p)
	var end_edge:=closest_edge(goal)
	if start_edge<0 or end_edge<0:return
	var start_id:=graph.get_point_count()
	var end_id:=start_id+1
	attach(p,edges[start_edge],start_id)
	attach(goal,edges[end_edge],end_id)
	if start_edge==end_edge:graph.connect_points(start_id,end_id)
	for point:Vector2 in graph.get_point_path(start_id,end_id):
		if route.is_empty() or point.distance_squared_to(route[-1])>.0001:
			route.append(point)
	graph.remove_point(start_id)
	graph.remove_point(end_id)
	if route.is_empty():return
	distance=p.distance_to(route[0])+route[-1].distance_to(goal)
	for i in range(1,route.size()):distance+=route[i-1].distance_to(route[i])

## Lead into the turn ahead while leaving room to see the player at the center.
func guide(p:Vector2,goal:Vector2,lookahead:float)->Vector2:
	if route.is_empty():return goal
	if p.distance_to(route[0])>3.:return route[0]
	var left:=lookahead
	for i in range(1,route.size()):
		var length:=route[i-1].distance_to(route[i])
		if left<length:return route[i-1].move_toward(route[i],left)
		left-=length
	return goal
