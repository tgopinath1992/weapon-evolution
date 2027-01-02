class_name BTModels
## Reads the 3D models that tools/build_models.py made.

static var _cache := {}

static func read(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var file := FileAccess.get_file_as_bytes(path)
	var raw := file.slice(4).decompress(file.decode_u32(0), FileAccess.COMPRESSION_GZIP)
	var h := raw.decode_u32(0)
	var head: Dictionary = JSON.parse_string(raw.slice(4, 4 + h).get_string_from_utf8())
	var out := {}
	for id: String in head:
		var n := int(head[id][0])
		var at := 4 + h + int(head[id][2])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = raw.slice(at + n * 12, at + n * 24).to_vector3_array()
		a[Mesh.ARRAY_COLOR] = raw.slice(at + n * 24, at + n * 40).to_color_array()
		a[Mesh.ARRAY_TEX_UV] = raw.slice(at + n * 40, at + n * 48).to_vector2_array()
		a[Mesh.ARRAY_TEX_UV2] = raw.slice(at + n * 48, at + n * 56).to_vector2_array()
		a[Mesh.ARRAY_INDEX] = raw.slice(at + n * 56, at + n * 56 + int(head[id][1]) * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out[id] = m
	_cache[path] = out
	return out
