class_name AuraCoins
extends BrainCells
## Aura Coins on the ground: money that lasts between runs. Fewer, bigger and shinier than Brain Cells.

const GOLD := Color(1.0, 0.77, 0.16)
const LIGHT := Color(1.0, 0.95, 0.66)
const DARK := Color(0.78, 0.45, 0.05)
const RADIUS := 0.27


## A thick coin with a raised rim and a flame on both sides. One mesh, no picture.
func _piece() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		_ring(tool, 0.0, RADIUS * 0.8, 0.035 * side, 0.035 * side, GOLD)
		_ring(tool, RADIUS * 0.8, RADIUS, 0.05 * side, 0.05 * side, LIGHT)
		_ring(tool, RADIUS, RADIUS, 0.05 * side, 0.0, DARK)
		for lick: Array in [[1.0, DARK, 0.042], [0.5, LIGHT, 0.046]]:
			var points: PackedVector2Array = flame(Vector2.ZERO, RADIUS * 0.62 * float(lick[0]))
			for index in Geometry2D.triangulate_polygon(points):
				tool.set_color(lick[1])
				tool.add_vertex(Vector3(points[index].x, -points[index].y, float(lick[2]) * side))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	return tool.commit()


func _ready() -> void:
	super()
	for i in MAX:
		_pool.set_instance_color(i, Color.WHITE)


## They stand up and spin, leaning back so the face shows from above.
func _pose(index: int) -> Basis:
	return Basis(Vector3.UP, Time.get_ticks_msec() * 0.004 + index * 1.7) * Basis(Vector3.RIGHT, -0.5)


## The mark of Aura, for the coin and the menus. y goes down, as on screen.
static func flame(at: Vector2, tall: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for spot: Vector2 in [Vector2(0.05, -1.0), Vector2(0.42, -0.42), Vector2(0.52, -0.62), Vector2(0.7, 0.12), Vector2(0.58, 0.6), Vector2(0.28, 0.88),
			Vector2(-0.28, 0.88), Vector2(-0.58, 0.6), Vector2(-0.7, 0.12), Vector2(-0.46, -0.4), Vector2(-0.28, -0.12)]:
		points.append(at + spot * tall)
	return points


static func draw_coin(on: CanvasItem, middle: Vector2, radius: float) -> void:
	if Icons.draw(on, "hud_coin", middle, radius * 2.3):
		return
	on.draw_circle(middle, radius * 1.14, Look.INK, true, -1, true)
	on.draw_circle(middle, radius, LIGHT, true, -1, true)
	on.draw_circle(middle, radius * 0.82, GOLD, true, -1, true)
	Look.shape(on, flame(middle, radius * 0.56), DARK)


static func _ring(tool: SurfaceTool, inner: float, outer: float, z_in: float, z_out: float, colour: Color) -> void:
	const SIDES := 18
	tool.set_color(colour)
	for i in SIDES:
		var a := Vector2.from_angle(TAU * i / SIDES)
		var b := Vector2.from_angle(TAU * (i + 1) / SIDES)
		for corner: Array in [[a, inner, z_in], [b, outer, z_out], [a, outer, z_out], [a, inner, z_in], [b, inner, z_in], [b, outer, z_out]]:
			var spot: Vector2 = corner[0] * float(corner[1])
			tool.add_vertex(Vector3(spot.x, spot.y, corner[2]))
