extends RefCounted
## Each formation shares its drawing mesh and its full-size collision surface.
const NAMES := ["granito","xisto","basalto","quartzo","seixo"]
const PALETTES := ["#a89b90","#6b7887","#59565b","#aa8271","#999b91"]
const LOCAL_TYPES := [[0,1,0,3],[4,1,4,3],[0,4,3,0],[2,3,2,1]]

static func kind(region:int,variation:int)->int:
	return LOCAL_TYPES[region][posmod(variation,4)]

static func build(id:int)->ArrayMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=2027+id*853
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=Color(PALETTES[id])
	match id:
		0,4:
			lump(st,rng,Vector3(-.10,-.05,.03),Vector3(.43,.59,.41),base,id)
			lump(st,rng,Vector3(.28,-.03,-.14),Vector3(.26,.30,.27),base.darkened(.08),id)
			lump(st,rng,Vector3(.10,-.04,.30),Vector3(.20,.20,.17),base.lightened(.07),id)
		1:
			for tier in 4:
				var f:=1.-tier*.12
				lump(st,rng,Vector3(-tier*.026,tier*.097-.06,tier*.019),Vector3(.53*f,.17,.42*f),base.lightened(tier*.035),id)
		2:
			for col in 7:
				var a:=col*TAU/6.
				var pos:=Vector3(cos(a),0,sin(a))*.32 if col<6 else Vector3.ZERO
				lump(st,rng,pos-Vector3.UP*.07,Vector3(.18,rng.randf_range(.32,.54) if col<6 else .73,.19),base.lightened(rng.randf_range(0.,.13)),id)
		3:
			lump(st,rng,Vector3.DOWN*.07,Vector3(.53,.44,.43),base,id)
			for shard in 9:
				var a:=shard*2.40
				var pos:=Vector3(cos(a)*.24,.18,sin(a)*.19)
				var h:=rng.randf_range(.23,.50)
				if shard>5:
					pos=Vector3(pos.x*1.55,.095,pos.z*1.55)
					h*=.55
				lump(st,rng,pos,Vector3(.065+h*.04,h,.068+h*.04),Color("#c9aaa0").lerp(Color("#d8cbe2"),rng.randf()),5)
	st.index()
	return st.commit()

static func lump(st:SurfaceTool,rng:RandomNumberGenerator,origin:Vector3,extent:Vector3,paint:Color,id:int)->void:
	var sides:=6 if id in [2,5] else 9
	var rings:=PackedVector3Array()
	var twist:=rng.randf()*TAU
	var lean:=Vector3(rng.randf_range(-.19,.19),0,rng.randf_range(-.17,.17))
	if id==5:lean+=Vector3(origin.x/extent.x,0,origin.z/extent.z)*.40
	for j in sides:
		var angle:=twist+(j+rng.randf_range(-.08,.08))*TAU/sides
		var radial:=Vector3(cos(angle),0,sin(angle))*rng.randf_range(.91,1.07)
		var lip:=.91 if id in [1,2,5] else rng.randf_range(.53,.71)
		rings.append(origin+extent*(radial*.89-Vector3.UP*.22))
		rings.append(origin+extent*(radial+Vector3.UP*(.32+radial.x*.09)))
		rings.append(origin+extent*(radial*lip+lean+Vector3.UP*(.76+radial.x*.14+radial.z*.05)))
	var cap:=origin+extent*(lean+Vector3.UP*(1.21 if id==5 else .90))
	for j in sides:
		var i:=j*3
		var k:=((j+1)%sides)*3
		for tri:Array in [[rings[i],rings[k],rings[i+1]],[rings[k],rings[k+1],rings[i+1]],
				[rings[i+1],rings[k+1],rings[i+2]],[rings[k+1],rings[k+2],rings[i+2]],[cap,rings[i+2],rings[k+2]]]:
			var n:Vector3=(tri[2]-tri[0]).cross(tri[1]-tri[0]).normalized()
			var tint:=paint.darkened(rng.randf_range(.015,.12))
			for p:Vector3 in tri:
				var normal:=n
				if id==4:
					var ellipsoid:=((p-origin)/extent-Vector3.UP*.25)/extent
					normal=n.lerp(ellipsoid.normalized(),.69).normalized()
				st.set_normal(normal)
				st.set_color(tint)
				st.set_uv(Vector2(clampf((p.y-origin.y)/extent.y,0.,1.),0.))
				st.set_uv2(Vector2(1.,id))
				st.add_vertex(p)

static func collision(mesh:Mesh,dimensions:Vector3)->ConcavePolygonShape3D:
	var shape:=ConcavePolygonShape3D.new()
	var faces:=mesh.get_faces()
	for i in faces.size():faces[i]*=dimensions
	shape.set_faces(faces)
	return shape
