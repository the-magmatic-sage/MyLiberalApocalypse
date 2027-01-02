class_name Icons
## Picture files for the icons. Put `<group>_<id>.png` in assets/ui/icons and it replaces the one drawn in code.
## Groups: gain, skill, gun, part, melee, and hud for the rest.

const FOLDER := "res://assets/ui/icons/%s.png"

static var _found: Dictionary[String, Texture2D] = {}


## Draws the picture with its middle at `middle`, as wide as `size`. False if there is no such file, so the caller draws its own.
static func draw(on: CanvasItem, name: String, middle: Vector2, size: float, tint := Color.WHITE) -> bool:
	if not _found.has(name):
		var path := FOLDER % name
		_found[name] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	var picture := _found[name]
	if picture == null:
		return false
	var shown := picture.get_size() * size / maxf(picture.get_width(), picture.get_height())
	on.draw_texture_rect(picture, Rect2(middle - shown * 0.5, shown), false, tint)
	return true


## "Coming Through" is skill_coming_through, and "Flambé" is skill_flambe.
static func id_of(title: String) -> String:
	return title.to_lower().replace("é", "e").replace(" ", "_").replace("-", "_")
