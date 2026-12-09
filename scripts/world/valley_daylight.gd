extends RefCounted

const DAY_SECONDS := 18.0*60.0
const FIRST_HOUR := 16.5
const DAWN_BELL := 6.5
const NIGHT_BELL := 19.5
var hour := FIRST_HOUR
var darkness := 0.0
var environment := Environment.new()
var sky_material := ShaderMaterial.new()
var sun:DirectionalLight3D
var moon:DirectionalLight3D
var bell:AudioStreamPlayer3D
var glass := StandardMaterial3D.new()
var street_lights:Array[OmniLight3D]=[]
var lamp_energy:=PackedFloat32Array()
var fireflies:Array[MultiMeshInstance3D]=[]
var firefly_material:=ShaderMaterial.new()
var cloud_offset:=Vector2.ZERO
var until_update:=0.0

func install(land:Node3D,seed_value:int,start_hour:float)->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value ^ 0xC10D
	cloud_offset=Vector2(rng.randf_range(-80.,80.),rng.randf_range(-80.,80.))
	sky_material.shader=preload("res://assets/valley_sky.gdshader")
	environment.background_mode=Environment.BG_SKY
	environment.sky=Sky.new()
	environment.sky.radiance_size=Sky.RADIANCE_SIZE_32
	environment.sky.sky_material=sky_material
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_sky_contribution=0.
	environment.fog_enabled=true
	environment.fog_sky_affect=.12
	var sky_node:=WorldEnvironment.new()
	sky_node.environment=environment
	land.add_child(sky_node)
	sun=DirectionalLight3D.new()
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=40.
	sun.shadow_bias=.035
	sun.shadow_normal_bias=.7
	land.add_child(sun)
	moon=DirectionalLight3D.new()
	moon.light_color=Color("#bdd9ff")
	land.add_child(moon)
	glass.emission_enabled=true
	glass.emission=Color("#ffa952")
	glass.roughness=.45
	bell=AudioStreamPlayer3D.new()
	bell.stream=preload("res://assets/audio/sino_vespera.wav")
	bell.position=land.point(land.sites.cathedral)+Vector3.UP*7.
	bell.unit_size=36.
	bell.max_distance=135.
	bell.volume_db=-6.
	land.add_child(bell)
	make_fireflies(land,rng)
	set_hour(start_hour)

func register_lamp(light:OmniLight3D,strength:float)->void:
	street_lights.append(light)
	lamp_energy.append(strength)
	light.distance_fade_enabled=true
	light.distance_fade_begin=27.
	light.distance_fade_length=12.

func advance(delta:float)->void:
	var previous:=hour
	hour=fposmod(hour+delta*24./DAY_SECONDS,24.)
	for toll:float in [DAWN_BELL,NIGHT_BELL]:
		var until_toll:=fposmod(toll-previous,24.)
		if until_toll>0. and until_toll<=delta*24./DAY_SECONDS:
			bell.play()
			break
	until_update-=delta
	if until_update<=0.:
		apply_light()
		until_update=.35

func set_hour(value:float)->void:
	hour=fposmod(value,24.) if is_finite(value) else FIRST_HOUR
	apply_light()
	until_update=.35

func rest_at_inn(until_dawn:bool)->void:
	set_hour(DAWN_BELL if until_dawn else NIGHT_BELL)
	bell.play()

func display_time()->String:
	var minutes:=floori(hour*60.)
	return "%s · %02dh%02d"%[period(),floori(minutes/60.),minutes%60]

func period()->String:
	if hour<5.5 or hour>=19.5:return "Noite"
	if hour<7.5:return "Amanhecer"
	if hour<12.:return "Manhã"
	if hour<17.:return "Tarde"
	return "Entardecer"

func apply_light()->void:
	var angle:=(hour-6.)*TAU/24.
	var dir:=Vector3(cos(angle),sin(angle)*.84,-.40*sin(angle)).normalized()
	var day:=smoothstep(-.19,.36,dir.y)
	var warm:=(1.-smoothstep(.03,.58,absf(dir.y)))*smoothstep(-.36,-.015,dir.y)
	darkness=1.-smoothstep(-.29,.11,dir.y)
	var dusk:=1.-smoothstep(-.12,.20,dir.y)
	var top:=Color("#142340").lerp(Color("#6992b2"),day).lerp(Color("#787eac"),warm*.75)
	var rim:=Color("#414e6c").lerp(Color("#dbd0b5"),day).lerp(Color("#f5a273"),warm*.94)
	var cloud:=Color("#283851").lerp(Color("#eee4d3"),day).lerp(Color("#d3a19e"),warm*.78)
	sky_material.set_shader_parameter("zenith",top)
	sky_material.set_shader_parameter("horizon",rim)
	sky_material.set_shader_parameter("mist",cloud)
	sky_material.set_shader_parameter("solar_direction",dir)
	sky_material.set_shader_parameter("darkness",darkness)
	sky_material.set_shader_parameter("evening_glow",warm)
	sky_material.set_shader_parameter("drift",cloud_offset+Vector2(cos(angle),sin(angle))*1.5)
	environment.ambient_light_color=Color("#9caecb").lerp(Color("#c7d3de"),day)
	environment.ambient_light_energy=lerpf(.34,.65,day)
	environment.fog_light_color=rim
	environment.fog_density=lerpf(.0044,.0024,day)+warm*.0008
	sun.visible=dir.y>0.
	sun.look_at_from_position(dir*30.,Vector3.ZERO)
	sun.light_color=Color("#ffa464").lerp(Color("#ffe9c7"),smoothstep(.07,.65,dir.y))
	sun.light_energy=1.14*smoothstep(-.01,.50,dir.y)
	moon.visible=dir.y<0.
	moon.look_at_from_position(-dir*30.,Vector3.ZERO)
	moon.light_energy=.32*smoothstep(.0,.36,-dir.y)
	glass.albedo_color=Color("#506064").lerp(Color("#edab5d"),dusk)
	glass.emission_energy_multiplier=dusk*1.7
	for i in street_lights.size():
		street_lights[i].visible=dusk>.015
		street_lights[i].light_energy=lamp_energy[i]*dusk
	firefly_material.set_shader_parameter("intensity",darkness)
	for swarm in fireflies:swarm.visible=darkness>.035

func make_fireflies(land:Node3D,rng:RandomNumberGenerator)->void:
	var quad:=QuadMesh.new()
	quad.size=Vector2(.10,.10)
	firefly_material.shader=preload("res://assets/valley_fireflies.gdshader")
	for site:String in ["ford","reed","orchard"]:
		var center:Vector2=land.sites[site]+Vector2(4.,2.8)
		var origin:Vector3=land.point(center)
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.use_custom_data=true
		batch.mesh=quad
		batch.instance_count=30
		for i in batch.instance_count:
			var offset:=Vector2(rng.randf_range(-5.6,5.6),rng.randf_range(-3.6,3.6))
			var p:Vector3=land.point(center+offset)
			p.y=maxf(p.y,-.57)+rng.randf_range(.55,1.7)
			batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,p-origin))
			batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0.,1.))
		var swarm:=MultiMeshInstance3D.new()
		swarm.multimesh=batch
		swarm.position=origin
		swarm.extra_cull_margin=1.3
		swarm.material_override=firefly_material
		swarm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		swarm.visibility_range_end=46.
		land.add_child(swarm)
		fireflies.append(swarm)
