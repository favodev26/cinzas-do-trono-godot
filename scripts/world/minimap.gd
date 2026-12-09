extends Control

const FONT := preload("res://assets/hud/pixelify.ttf")
const INK := Color("#16202b")
const GOLD := Color("#ffce7d")
const AQUA := Color("#80fff1")
const ATLAS := preload("res://scripts/world/valley_map.gd")
var actor: Node3D
var land: Node3D
var terminal: Node3D
var seals: Array[Node3D] = []
var floor_plan: Array[Rect2] = []
var obstacles: Array[Rect2] = []
var river_line := PackedVector2Array()
var canvas := Control.new()
var elapsed := 0.0
var clock_label := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -202
	offset_right = -20
	offset_top = -163
	offset_bottom = -17
	var clip := Control.new()
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.clip_contents = true
	add_child(clip)
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.offset_left = 5
	clip.offset_top = 5
	clip.offset_right = -5
	clip.offset_bottom = -5
	clip.add_child(canvas)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(draw_chart)
	if land:
		for x in range(-land.EXTENT,land.EXTENT+1,2):
			river_line.append(Vector2(x,land.river(x)))

func read_arena(arena: Node3D) -> void:
	for collider: CollisionShape3D in arena.find_children("*","CollisionShape3D",true,false):
		var shape := collider.shape as BoxShape3D
		if not shape: continue
		var box: AABB = collider.global_transform * AABB(-shape.size*.5, shape.size)
		var footprint := Rect2(box.position.x,box.position.z,box.size.x,box.size.z)
		if box.end.y <= .12:
			floor_plan.append(footprint)
		else:
			obstacles.append(footprint)

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	elapsed += delta
	if elapsed >= .08:
		elapsed = 0.
		if land:
			var current:String=land.daylight.display_time()
			if current!=clock_label:
				clock_label=current
				queue_redraw()
		canvas.queue_redraw()

func _draw() -> void:
	draw_style_box(preload("res://scripts/mission/reliquary_style.gd").frame(5,5),Rect2(Vector2.ZERO,size))
	if land and not clock_label.is_empty():
		var w:=ceilf(FONT.get_string_size(clock_label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+17.
		var plate:=Rect2(size.x-w,-19,w,20)
		draw_rect(plate,INK)
		draw_line(plate.position,Vector2(size.x,-19),Color("#807363"))
		draw_string(FONT,plate.position+Vector2(8,14),clock_label,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#f8dca7"))

func diamond(p: Vector2, radius: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*radius,p+Vector2.RIGHT*radius,p+Vector2.DOWN*radius,p+Vector2.LEFT*radius]),color)

func draw_chart() -> void:
	if not is_instance_valid(actor): return
	var center := canvas.size*.5
	var unit := 3.8 if land else minf(canvas.size.x,canvas.size.y)/23.
	var position_xz := Vector2(actor.global_position.x, actor.global_position.z)
	var origin := center-position_xz*unit if land else center
	canvas.draw_rect(Rect2(Vector2.ZERO,canvas.size),INK)
	if land:
		var bounds := Rect2(origin-Vector2.ONE*land.EXTENT*unit,Vector2.ONE*land.EXTENT*2.*unit)
		canvas.draw_rect(bounds,Color("#344441"))
		var water := PackedVector2Array()
		for p in river_line:
			if absf(p.x-position_xz.x)<canvas.size.x/(2.*unit)+4.:water.append(origin+p*unit)
		if water.size()>1:canvas.draw_polyline(water,Color("#487e89"),5.5*unit,true)
		for road: PackedVector2Array in land.roads:
			var line := PackedVector2Array()
			for p in road: line.append(origin+p*unit)
			canvas.draw_polyline(line,Color("#c2a482"),2.0,true)
		var destination:=ATLAS.destination(land.sites)
		var goal:Vector2=land.sites[destination]
		var route=land.navigation
		route.update(position_xz,goal)
		var itinerary:=PackedVector2Array()
		for p:Vector2 in route.route:itinerary.append(origin+p*unit)
		if itinerary.size()>1:
			canvas.draw_polyline(itinerary,INK,5.,true)
			canvas.draw_polyline(itinerary,GOLD,2.6,true)
		for id: String in land.sites:
			var p: Vector2 = origin+land.sites[id]*unit
			if land.buildings.has(id):
				var footprint := Rect2(p-Vector2(3.4,2.8)*unit,Vector2(6.8,5.6)*unit)
				canvas.draw_rect(footprint,Color("#263132"))
				canvas.draw_rect(footprint.grow(-1.5),Color("#9e8271"))
			elif id != destination:
				diamond(p,3.5,Color("#c4b399"))
		var guided:=CampaignState.valley.has("destination") or not ATLAS.tracked().is_empty()
		var target:=origin+goal*unit
		var usable:=Rect2(Vector2(8,8),canvas.size-Vector2(16,32 if guided else 16))
		if not usable.has_point(target):
			var next:Vector2=route.guide(position_xz,goal,13.)
			target=origin+next*unit
		var offset := target-center
		var room_y:=usable.end.y-center.y if offset.y>=0. else center.y-usable.position.y
		var factor:=maxf(1.,maxf(absf(offset.x)/(usable.end.x-center.x),absf(offset.y)/room_y))
		diamond(center+offset/factor,5.5,INK)
		diamond(center+offset/factor,3.8,GOLD)
		if guided:
			var name_text:String=ATLAS.NAMES[destination]
			var meters:="%d m"%roundi(route.distance)
			var room:=canvas.size.x-FONT.get_string_size(meters,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x-14.
			var size_px:=14 if FONT.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x<=room else 12
			var length:=name_text.length()
			while length>1 and FONT.get_string_size(name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>room:
				length-=1
				name_text=ATLAS.NAMES[destination].left(length)+"…"
			canvas.draw_rect(Rect2(0,canvas.size.y-17,canvas.size.x,17),INK)
			canvas.draw_string(FONT,Vector2(4,canvas.size.y-4),name_text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,GOLD)
			canvas.draw_string(FONT,Vector2(4,canvas.size.y-4),meters,HORIZONTAL_ALIGNMENT_RIGHT,canvas.size.x-8.,13,GOLD)
	else:
		for r in floor_plan:
			canvas.draw_rect(Rect2(origin+r.position*unit,r.size*unit),Color("#485052"))
		for r in obstacles:
			canvas.draw_rect(Rect2(origin+r.position*unit,r.size*unit),Color("#8b8782"))
		if is_instance_valid(terminal):
			diamond(origin+Vector2(terminal.position.x,terminal.position.z)*unit,4.5,GOLD)
		for seal in seals:
			if is_instance_valid(seal): diamond(origin+Vector2(seal.position.x,seal.position.z)*unit,3.5,Color("#c9a7ef"))
	for foe: Node3D in get_tree().get_nodes_in_group("enemies"):
		if foe.is_queued_for_deletion(): continue
		var p := origin+Vector2(foe.global_position.x,foe.global_position.z)*unit
		canvas.draw_circle(p,3.6,INK)
		canvas.draw_circle(p,2.4,Color("#ff807a"))
	var me := origin+position_xz*unit
	var heading := -actor.global_transform.basis.z
	var forward := Vector2(heading.x,heading.z).normalized()
	var side := forward.orthogonal()
	canvas.draw_circle(me,7.4,INK)
	canvas.draw_colored_polygon(PackedVector2Array([me+forward*8.,me-forward*4.5+side*4.5,me-forward*2.,me-forward*4.5-side*4.5]),AQUA)
	canvas.draw_rect(Rect2(1,1,16,16),INK)
	canvas.draw_string(FONT,Vector2(4,14),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#f7e5c3"))
