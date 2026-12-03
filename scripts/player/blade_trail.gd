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
const LIFE:=.12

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
	process_priority=10
	set_process(false)

func swing(contact:float,heavy:bool)->void:
	elapsed=0.
	begin=maxf(0.,contact-.13)
	finish=contact+(.18 if heavy else .12)
	accent=Color("#ffca74") if heavy else Color("#89efeb")
	points.clear()
	times.clear()
	ribbon.clear_surfaces()
	set_process(true)

func _process(delta:float)->void:
	elapsed+=delta
	while not times.is_empty() and elapsed-times[0]>LIFE:
		times.pop_front()
		points.pop_front()
	if elapsed>=begin and elapsed<=finish:
		points.append(PackedVector3Array([blade.to_global(Vector3.UP*.17),blade.to_global(Vector3.UP*.525)]))
		times.append(elapsed)
	ribbon.clear_surfaces()
	if points.size()>=2:
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in points.size():
			var fade:=maxf(0.,1.-(elapsed-times[i])/LIFE)
			ribbon.surface_set_color(Color(accent,fade*.07))
			ribbon.surface_add_vertex(points[i][0])
			ribbon.surface_set_color(Color(accent,fade*.80))
			ribbon.surface_add_vertex(points[i][1])
		ribbon.surface_end()
	if elapsed>finish+LIFE:set_process(false)
