extends RefCounted

static func bloom(rng:RandomNumberGenerator)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 15:
		var angle:=rng.randf()*TAU
		var foot:=Vector3(cos(angle),0,sin(angle))*rng.randf_range(.07,.72)
		var tip:=foot+Vector3(.07,rng.randf_range(.19,.49),.05)
		for v:Vector3 in [foot-Vector3.RIGHT*.016,foot+Vector3.RIGHT*.016,tip]:
			st.set_color(Color("#577144"))
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		for k in 5:
			var a:=k*TAU/5.
			var head:=tip+Vector3(cos(a),.2,sin(a))*.078
			var width:=Vector3(-sin(a),0,cos(a))*.035
			for v:Vector3 in [tip,head-width,head+width]:
				st.set_color(Color("#ecc371") if j%3 else Color("#ebe2ac"))
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()
