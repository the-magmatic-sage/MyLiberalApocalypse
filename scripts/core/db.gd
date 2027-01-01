class_name Db
## Read-only access to the tuning files in data/.

static var _cache: Dictionary = {}


static func table(table_name: String) -> Dictionary:
	if not _cache.has(table_name):
		var text := FileAccess.get_file_as_string("res://data/%s.json" % table_name)
		var parsed: Variant = JSON.parse_string(text)
		assert(parsed is Dictionary, "data/%s.json is missing or broken" % table_name)
		_cache[table_name] = parsed
	return _cache[table_name]


static func row(table_name: String, id: String) -> Dictionary:
	return table(table_name)[id]
