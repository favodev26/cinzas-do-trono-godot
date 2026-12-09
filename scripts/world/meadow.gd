extends RefCounted
# One mesh for each plant community. All patches of a species share one draw call.
static func patch(rng:RandomNumberGenerator,reeds:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors:=["#657543","#849058","#98a16b"] if not reeds else ["#768258","#958750","#aa956e"]
	for j in (24 if reeds else 32):
		var a:=rng.randf_range(0,TAU)
		var radius:=sqrt(rng.randf())*(.43 if reeds else .57)
		var base:=Vector3(cos(a)*radius,0,sin(a)*radius)
		var facing:=Vector3(cos(a+.8),0,sin(a+.8))
		var blade:=Vector3(-facing.z,0,facing.x)*rng.randf_range(.021,.048)
		var h:=rng.randf_range(.42,.94) if reeds else rng.randf_range(.10,.39)
		var middle:=base+Vector3.UP*h*.53+facing*h*.14
		var tip:=base+Vector3.UP*h+facing*h*.47
		var positions:=[base-blade,base+blade,middle-blade*.59,middle+blade*.59,tip]
		var color:=Color(colors[j%3])
		for i:int in [0,2,1,1,2,3,2,4,3]:
			st.set_color(color)
			st.set_uv(Vector2(0,[0.,0.,.53,.53,1.][i]))
			st.set_normal(Vector3.UP.lerp(facing,.22))
			st.add_vertex(positions[i])
	return st.commit()

static func grow(land:Node3D,seed_value:int)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value^73821
	var sets:=[[],[]]
	for i in 5400:
		var x:=rng.randf_range(-46.,46.)
		var z:=rng.randf_range(-46.,46.)
		var p:=Vector2(x,z)
		if absf(x-35.)<7. and absf(z-20.)<7.:continue
		var bank:=absf(z-float(land.river(x)))
		if bank<3.2 or land.road_distance(p)<2.18:continue
		var blocked:=false
		for center:Vector2 in land.sites.values():
			if p.distance_squared_to(center)<29.:blocked=true;break
		if blocked:continue
		if bank>5.7 and land.noise.get_noise_2d(x*.63,z*.63)<-.24:continue
		var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.66,1.32))
		sets[int(bank<5.7)].append(Transform3D(basis,land.point(p)-Vector3.UP*.04))
	var material:=ShaderMaterial.new()
	material.shader=preload("res://assets/meadow.gdshader")
	for kind in 2:
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=patch(rng,kind==1)
		batch.instance_count=sets[kind].size()
		for i in batch.instance_count:batch.set_instance_transform(i,sets[kind][i])
		var node:=MultiMeshInstance3D.new()
		node.multimesh=batch
		node.material_override=material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=.2
		land.add_child(node)
