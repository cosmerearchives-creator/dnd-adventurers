extends RefCounted
## Puts a model's picture back: scripts/art3d_slim.py keeps the pictures apart, one copy each, and names
## every material after its own.

static var done := {}  # material -> true


static func dress(node: Node) -> void:
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.mesh.surface_get_material(i)
			if not (mat is StandardMaterial3D) or done.has(mat):
				continue
			done[mat] = true
			var path := "res://models/tex/%s.jpg" % mat.resource_name
			if ResourceLoader.exists(path):
				mat.albedo_texture = load(path)
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
