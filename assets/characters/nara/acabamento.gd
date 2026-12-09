@tool
extends EditorScenePostImport

func _post_import(scene: Node) -> Object:
	var seen := {}
	for part: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:
			continue
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as StandardMaterial3D
			if not material or seen.has(material):
				continue
			seen[material] = true
			match material.resource_name:
				"Lã azul-petróleo", "Vermelhão de garança", "Sombra de garança", "Linho cru":
					# Light caught by the fibres along the silhouette.
					material.rim_enabled = true
					material.rim = .15
					material.rim_tint = .72
				"Couro encerado":
					material.clearcoat_enabled = true
					material.clearcoat = .17
					material.clearcoat_roughness = .62
				"Esmalte de maré":
					material.clearcoat_enabled = true
					material.clearcoat = .32
					material.clearcoat_roughness = .25
	return scene
