extends MeshInstance3D
# Collect the actual edge trajectory after AnimationPlayer has evaluated the pose.
var blade:Node3D
var elapsed:=0.
var begin:=0.
var finish:=0.
var accent:=Color.WHITE
var points:Array[PackedVector3Array]=[]
var times:Array[float]=[]
var ribbon:=ImmediateMesh.new()
var lifetime:=.095

func _ready()->void:
	top_level=true
	global_transform=Transform3D.IDENTITY
	mesh=ribbon
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=StandardMaterial3D.new()
	ink.vertex_color_use_as_albedo=true
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	material_override=ink
	process_physics_priority=10
	set_physics_process(false)

func swing(contact:float,heavy:bool)->void:
	elapsed=0.
	begin=maxf(0.,contact-.13)
	finish=contact+(.18 if heavy else .12)
	lifetime=.13 if heavy else .095
	accent=Color("#ffca74") if heavy else Color("#89efeb")
	points.clear()
	times.clear()
	ribbon.clear_surfaces()
	set_physics_process(true)

func _physics_process(delta:float)->void:
	elapsed+=delta
	while not times.is_empty() and elapsed-times[0]>lifetime:
		times.pop_front()
		points.pop_front()
	if elapsed>=begin and elapsed<=finish:
		points.append(PackedVector3Array([blade.to_global(Vector3.UP*.28),blade.to_global(Vector3.UP*.525)]))
		times.append(elapsed)
	ribbon.clear_surfaces()
	if points.size()>=2:
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in points.size():
			var fade:=smoothstep(0.,1.,1.-(elapsed-times[i])/lifetime)
			var strength:=smoothstep(begin,begin+.04,times[i])*(1.-smoothstep(finish-.05,finish,times[i]))
			ribbon.surface_set_color(Color(accent,0.))
			ribbon.surface_add_vertex(points[i][1].lerp(points[i][0],fade*strength))
			ribbon.surface_set_color(Color(accent,fade*strength*.56))
			ribbon.surface_add_vertex(points[i][1])
		ribbon.surface_end()
	if elapsed>finish+lifetime:set_physics_process(false)
