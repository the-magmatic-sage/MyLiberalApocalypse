extends SceneTree
## Packs what make_crowd.py and make_citizens.py wrote into Godot resources.
const FROM := "res://builds/crowd/"
const TO := "res://assets/models/"


func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM + "crowd.json"))
	var points := int(data["points"])
	var rows := int(data["rows"])
	_save_frames("", points, rows, "crowd_frames.res")
	_save_frames("citizen_", points, rows, "citizen_frames.res")
	var place := PackedVector3Array()
	var normal := PackedVector3Array()
	var uv := PackedVector2Array()
	var extra := PackedVector2Array()
	for i in points:
		place.append(Vector3(data["v"][i * 3], data["v"][i * 3 + 1], data["v"][i * 3 + 2]))
		normal.append(Vector3(data["n"][i * 3], data["n"][i * 3 + 1], data["n"][i * 3 + 2]))
		uv.append(Vector2(data["uv"][i * 2], data["uv"][i * 2 + 1]))
		extra.append(Vector2(data["kind"][i], data["height"][i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = place
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = extra
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(data["f"])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ResourceSaver.save(mesh, TO + "crowd.res", ResourceSaver.FLAG_COMPRESS)
	print("packed ", points, " points and ", rows, " frames")
	quit()


func _save_frames(who: String, width: int, height: int, target: String) -> void:
	var positions := Image.create_from_data(width, height, false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(FROM + who + "positions.bin"))
	var normals := Image.create_from_data(width, height, false, Image.FORMAT_RGB8, FileAccess.get_file_as_bytes(FROM + who + "normals.bin"))
	ResourceSaver.save(CrowdFrames.pack(positions, normals), TO + target, ResourceSaver.FLAG_COMPRESS)
