extends SceneTree
## Packs what make_crowd.py and make_citizens.py wrote into Godot resources.
const FROM := "res://builds/crowd/"
const TO := "res://assets/models/"


func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM + "crowd.json"))
	var points := int(data["points"])
	var rows := int(data["rows"])
	_save_picture("positions.bin", points, rows, Image.FORMAT_RGBAH, "crowd_positions.res")
	_save_picture("normals.bin", points, rows, Image.FORMAT_RGB8, "crowd_normals.res")
	_save_picture("citizen_positions.bin", points, rows, Image.FORMAT_RGBAH, "citizen_positions.res")
	_save_picture("citizen_normals.bin", points, rows, Image.FORMAT_RGB8, "citizen_normals.res")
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


func _save_picture(file: String, width: int, height: int, format: Image.Format, target: String) -> void:
	var image := Image.create_from_data(width, height, false, format, FileAccess.get_file_as_bytes(FROM + file))
	ResourceSaver.save(ImageTexture.create_from_image(image), TO + target, ResourceSaver.FLAG_COMPRESS)
