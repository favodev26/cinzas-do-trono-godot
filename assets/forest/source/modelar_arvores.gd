extends SceneTree
## Bake shared meshes once. UV2 carries wind weight and foliage coverage.
var rng := RandomNumberGenerator.new()
var surface := SurfaceTool.new()

func _initialize() -> void:
	for i in 5:
		rng.seed = 7309 + i*927
		surface = SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if i<3:
			broadleaf(i==2)
		else:
			conifer(i==4)
		surface.index()
		var names := ["macieira_a","macieira_b","freixo","pinheiro_a","pinheiro_b"]
		var mesh := surface.commit()
		var err := ResourceSaver.save(mesh,"res://assets/forest/%s.res"%names[i],ResourceSaver.FLAG_COMPRESS)
		if err!=OK:
			quit(err)
			return
		print(names[i], " | ",mesh.get_faces().size()/3," faces")
	quit()

func vertex(p:Vector3,n:Vector3,c:Color,uv:Vector2,data:Vector2)->void:
	surface.set_color(c)
	surface.set_normal(n.normalized())
	surface.set_uv(uv)
	surface.set_uv2(data)
	surface.add_vertex(p)

func branch(a:Vector3,b:Vector3,r0:float,r1:float,bark:Color,sides:=6)->void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.FORWARD).normalized()
	var v := axis.cross(u)
	for j in sides:
		var n0 := u*cos(TAU*j/sides)+v*sin(TAU*j/sides)
		var n1 := u*cos(TAU*(j+1)/sides)+v*sin(TAU*(j+1)/sides)
		var tone := bark.darkened(.05+.15*(.5+.5*cos(j*2.1)))
		for k:int in [0,2,1,1,2,3]:
			var normal := n0 if k%2==0 else n1
			var p := a+normal*r0 if k<2 else b+normal*r1
			vertex(p,normal,tone,Vector2.ZERO,Vector2.ZERO)

func spray(base:Vector3,vector:Vector3,width:float,tile:int,shade:float)->void:
	var side := Vector3(-vector.z,0,vector.x).normalized()
	var bow := Vector3.UP*width*.34
	var normal := (Vector3.UP*.87+Vector3(vector.x,.0,vector.z).normalized()*.40).normalized()
	var shade_color := Color(shade,shade,shade)
	for half in 2:
		for k:int in [0,1,2,2,1,3]:
			var u := float(half+k%2)*.5
			var along := 1. if k>=2 else 0.
			var edge := absf(2.*u-1.)
			var p := base+vector*along+side*width*(2.*u-1.)+bow*(1.-edge)
			var uv := (Vector2(tile%2,tile/2)+Vector2(lerpf(.005,.995,u),lerpf(.994,.006,along)))*.5
			vertex(p,normal+side*(u-.5)*.48,shade_color,uv,Vector2(.16+.70*along,1.))

func broadleaf(ash:bool)->void:
	var bark := Color("#8a8065") if ash else Color("#766149")
	var elbow := Vector3(rng.randf_range(-.22,.22),1.08,.07)
	var fork := elbow+Vector3(-.16,.77,.20)
	branch(Vector3.DOWN*.07,elbow,.32,.22,bark,8)
	branch(elbow,fork,.23,.17,bark,7)
	for i in 5:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.+.2)
		branch(ray*.67-Vector3.UP*.08,ray*.09+Vector3.UP*.29,.028,.15,bark,5)
	for j in 9:
		var angle := j*2.39996+rng.randf_range(-.25,.25)
		var radial := Vector3(cos(angle),0,sin(angle))
		var tier := float(j)/8.
		var start := elbow.lerp(fork,clampf(tier*2.,0.,1.))
		var bend := start+radial*lerpf(.71,.22,tier)+Vector3.UP*(.38+tier*.94)
		var length := lerpf(1.10,.49,tier)*( .83 if ash else 1.)
		var end := bend+radial*length+Vector3.UP*(.38+.43*tier+(.48 if ash else 0.))
		branch(start,bend,lerpf(.18,.095,tier),.078,bark)
		branch(bend,end,.083,.026,bark,5)
		for fork_index in 3:
			var ray := radial.rotated(Vector3.UP,(fork_index-1)*.97+rng.randf_range(-.23,.23))
			var shoulder := bend.lerp(end,.44 if fork_index!=1 else .85)
			var twig := shoulder+ray*rng.randf_range(.35,.65)+Vector3.UP*rng.randf_range(.20,.43)
			branch(shoulder,twig,.043,.012,bark,4)
			for fan in 5:
				var sweep := ray.rotated(Vector3.UP,(fan-2)*.72+rng.randf_range(-.19,.19))
				var reach := rng.randf_range(.88,1.26)
				var rise := rng.randf_range(.26,.65) if fan%2==0 else rng.randf_range(-.29,.17)
				spray(twig-sweep*.13,sweep*reach+Vector3.UP*rise,reach*.57,rng.randi_range(0,1),rng.randf_range(.78,1.)-.12*(1.-tier))

func conifer(narrow:bool)->void:
	var height := 7.2 if narrow else 6.3
	var bark := Color("#806d59")
	var lean := Vector3(.18,0,-.13)
	var top := Vector3.UP*height+lean
	branch(Vector3.DOWN*.08,top*.54,.26,.15,bark,8)
	branch(top*.54,top,.15,.016,bark,7)
	for tier in 8:
		var t := float(tier)/8.
		var base := top*(.20+.82*t)
		var radius := (2.12 if narrow else 2.42)*pow(1.-t,.68)
		var count := 7 if tier<5 else 5
		for j in count:
			var angle := TAU*(float(j)/count+tier*.237)+rng.randf_range(-.16,.16)
			var ray := Vector3(cos(angle),0,sin(angle))
			var end := base+ray*radius*rng.randf_range(.81,1.13)-Vector3.UP*(.34-.22*t+rng.randf_range(-.15,.16))
			if tier<5:branch(base,end,.070*(1.-t)+.014,.014,bark,5)
			var length := radius*.61+.17
			for fan in 3:
				var twig := base.lerp(end,.38 if fan!=1 else .65)
				var outward := ray.rotated(Vector3.UP,(fan-1)*.71)
				spray(twig,outward*length-Vector3.UP*(.30+.19*(1.-t)),length*.56,rng.randi_range(2,3),rng.randf_range(.79,.98)+.09*t)
			spray(base+Vector3.UP*.20,ray*radius*.78-Vector3.UP*(.61-.34*t),length*.72,2,.83+t*.13)
	for tier in 3:
		for j in 6:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6.+tier*.39)
			var start := top*(.92+tier*.04)
			spray(start,ray*(.64-.22*tier)-Vector3.UP*(.38-.10*tier),.31-.085*tier,3,1.02)
