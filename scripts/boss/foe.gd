class_name Foe
extends Node3D
## Something big that weapons can hit: a boss, a boss's part, or a mascot. Add it to `swarm.foes`.

signal was_hit(amount: float)

var radius := 1.0
## Shots fly through while this is false.
var open := true
var at: Vector2:
	get:
		return Vector2(position.x, position.z)
	set(value):
		position = Vector3(value.x, position.y, value.y)


func take_hit(amount: float) -> void:
	was_hit.emit(amount)


## What the display writes over it. Without a title it gets no tag.
func title() -> String:
	return ""


## What to do about it right now, in a word or two.
func hint() -> String:
	return ""


## How full its bar is, from 0 to 1.
func share() -> float:
	return 1.0


## Lives left and lives at the start, for things that go down in stages.
func stages() -> Vector2i:
	return Vector2i.ZERO


## Something for the hero to bump into.
static func solid(size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	body.position.y = size.y * 0.5
	return body


## Foes along a shot, as the swarm lists its hits: x = distance, y = -1 - index.
static func on_ray(foes: Array[Foe], from: Vector2, direction: Vector2, length: float) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for i in foes.size():
		var offset := foes[i].at - from
		var off_line := absf(offset.cross(direction))
		if not foes[i].open or off_line > foes[i].radius:
			continue
		var along := offset.dot(direction) - sqrt(foes[i].radius ** 2 - off_line ** 2)
		if along > -foes[i].radius * 2.0 and along <= length:
			found.append(Vector2(maxf(0.0, along), -1 - i))
	return found


static func in_arc(foes: Array[Foe], center: Vector2, direction: Vector2, half_arc: float, reach: float) -> Array[Foe]:
	return foes.filter(func(foe: Foe) -> bool:
		var offset := foe.at - center
		var distance := offset.length()
		if not foe.open or distance > reach + foe.radius:
			return false
		return distance <= foe.radius or absf(direction.angle_to(offset)) <= half_arc + asin(foe.radius / distance))
