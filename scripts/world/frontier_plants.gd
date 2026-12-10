extends RefCounted

const FLOWERS := ["margarida","papoula","iris","lavanda"]
const PIGMENT := ["#fff0bf","#df5239","#8698e6","#aa81cb"]

static func triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	for v in [a,b,c]:
		st.set_color(color)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.,clampf(v.y*1.7,0.,1.)))
		st.add_vertex(v)

static func bloom(rng:RandomNumberGenerator,id:int)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for stem in (6 if id==3 else 8):
		var theta:=rng.randf()*TAU
		var radius:=sqrt(rng.randf())*.64
		var foot:=Vector3(cos(theta),0,sin(theta))*radius
		var height:=rng.randf_range(.25,.44)+(.16 if id in [2,3] else 0.)
		var tip:=foot+Vector3(.055*cos(theta),height,.055*sin(theta))
		var side:=Vector3(-sin(theta),0,cos(theta))
		var green:=Color("#648051").darkened(rng.randf_range(0.,.15))
		triangle(st,foot-side*.015,foot+side*.015,tip,green)
		triangle(st,foot-Vector3.RIGHT*.012,foot+Vector3.RIGHT*.012,tip,green)
		for signum:int in [-1,1]:
			var base:=foot.lerp(tip,.26 if signum==1 else .43)
			var end:=base+side*signum*.115+Vector3.UP*.105
			triangle(st,base,base.lerp(end,.53)+Vector3.FORWARD*.031,end,green.lightened(.09))
			triangle(st,base,end,base.lerp(end,.47)-Vector3.FORWARD*.025,green)
		var petal:=Color(PIGMENT[id]).lightened(rng.randf_range(0.,.13))
		if id==3:
			for level in 5:
				var ring:=tip+Vector3.UP*level*.032
				for bud in 3:
					var axis:=Vector3.RIGHT.rotated(Vector3.UP,bud*TAU/3.+level*.84)
					var bud_base:=ring+axis*(.029-.003*level)
					var edge:=axis.cross(Vector3.UP)*.021
					triangle(st,ring-Vector3.UP*.017,bud_base-edge,bud_base+Vector3.UP*.042,petal)
					triangle(st,ring-Vector3.UP*.017,bud_base+Vector3.UP*.042,bud_base+edge,petal.darkened(.19))
			continue
		var count:int=[9,5,6][id]
		for k in count:
			var axis:=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/count+theta)
			var width:Vector3=axis.cross(Vector3.UP)*[.019,.047,.027][id]
			var lift:float=[.012,.054,.068 if k%2==0 else -.020][id]
			var edge:=tip+axis*(.075 if id==0 else .090)+Vector3.UP*lift
			var ridge:=tip.lerp(edge,.57)+Vector3.UP*.014
			triangle(st,tip,ridge-width,edge,petal)
			triangle(st,tip,edge,ridge+width,petal.darkened(.12))
			var next:=Vector3.RIGHT.rotated(Vector3.UP,(k+1)*TAU/count+theta)
			triangle(st,tip+Vector3.UP*.016,tip+axis*.025+Vector3.UP*.01,tip+next*.025+Vector3.UP*.01,Color("#56352c") if id==1 else Color("#e4a338"))
	st.index()
	return st.commit()
