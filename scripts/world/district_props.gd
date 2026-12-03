extends RefCounted

# Center each kit mesh on its footprint and seat it on the floor before rotation.
static func place(parent:Node3D,scene:PackedScene,where:Vector3,height:float,yaw:=0.0)->Node3D:
	var pivot:=Node3D.new()
	parent.add_child(pivot)
	var model:=scene.instantiate() as Node3D
	pivot.add_child(model)
	var bounds:=AABB()
	var first:=true
	var inverse:=pivot.global_transform.affine_inverse()
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var local:AABB=inverse*mesh.global_transform*mesh.get_aabb()
		bounds=local if first else bounds.merge(local)
		first=false
	var factor:=height/maxf(bounds.size.y,.001)
	model.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
	pivot.scale=Vector3.ONE*factor
	pivot.rotation.y=yaw
	pivot.position=where
	return pivot

const ANVIL=preload("res://assets/district/workshop/Anvil_Log.gltf")
const GRINDER=preload("res://assets/district/workshop/Whetstone.gltf")
const BENCH=preload("res://assets/district/workshop/Workbench.gltf")
const BOTTLES=preload("res://assets/district/workshop/Shelf_Small_Bottles.gltf")
const APPLES=preload("res://assets/district/workshop/Barrel_Apples.gltf")
const PRODUCE=preload("res://assets/district/workshop/FarmCrate_Carrot.gltf")
const WAGON=preload("res://assets/district/village/Prop_Wagon.gltf")
const VINE=preload("res://assets/district/village/Prop_Vine1.gltf")
const RAIL=preload("res://assets/district/village/Balcony_Cross_Straight.gltf")
const METAL=preload("res://assets/district/stores/Copper_Bars_Stack_Small.gltf")
const PARTS=preload("res://assets/district/stores/Parts_Pile_Medium.gltf")
const FUEL=preload("res://assets/district/stores/Fuel_A_Barrel_Dirty.gltf")
const DEPOT=preload("res://assets/district/depot/Building_Small_1.gltf")
const CAR=preload("res://assets/district/depot/car.glb")
const DRAIN=preload("res://assets/district/depot/Prop_ManholeCover.gltf")
const BOLLARD=preload("res://assets/district/depot/Prop_Bollard.gltf")
const DISH=preload("res://assets/district/relay/Prop_SatelliteDish.gltf")
const CRATE=preload("res://assets/district/relay/Prop_Crate_Tarp.gltf")
const MEDKIT=preload("res://assets/district/relay/Prop_HealthPack.gltf")

static func furnish(id:String,room:Node3D,cover:Node3D)->void:
	match id:
		"forge":
			place(room,ANVIL,Vector3(-.53,.08,-1.62),.79,-.35)
			place(room,preload("res://assets/district/salvage/hammer.glb"),Vector3(2.18,.88,-1.45),.26,.62)
			place(room,GRINDER,Vector3(2.6,.08,.65),.92,PI*.5)
			place(room,METAL,Vector3(1.6,.88,-1.45),.27)
		"clinic":
			place(room,BOTTLES,Vector3(-2.97,1.47,-.15),.61,PI*.5)
			place(room,MEDKIT,Vector3(2.4,.08,1.4),.30,-.4)
			place(cover,VINE,Vector3(-2.75,.35,2.91),2.42)
		"inn":
			place(room,APPLES,Vector3(2.91,.08,1.78),.80)
			place(room,PRODUCE,Vector3(2.15,.08,1.95),.36,.16)
			place(cover,RAIL,Vector3(0,2.56,3.27),.73)
		"mill":
			place(room,BENCH,Vector3(2.39,.08,1.63),.90,PI*.5)
		"lodge":
			place(room,PARTS,Vector3(2.55,.08,1.67),.43,.22)
