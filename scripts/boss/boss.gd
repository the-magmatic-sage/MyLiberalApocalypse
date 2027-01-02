class_name Boss
extends Foe
## What the stage needs from any boss. Each boss adds its own moves in `step`.

signal hurt(share: float)
signal beaten
signal said(at: Vector2, text: String)
signal shook(amount: float)
signal hit_hero(damage: float)
signal shoved(push: Vector2)

var row: Dictionary
var health := 1.0
var phase := 1
var arena: Rect2
var swarm: Swarm
var level: Level
var warnings: Warnings
## Extra zombies this boss wants alive right now.
var extra_alive := 0


func _init(id: String) -> void:
	row = Db.row("bosses", id)
	health = float(row["health"])


## Call after the fields above are filled in and the boss is in the tree.
func begin() -> void:
	swarm.foes.append(self)


func step(_delta: float, _hero: Vector2) -> void:
	pass


## Where it darkens the ground.
func shadow_spots() -> Array[Vector2]:
	return [at]


func lose(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	hurt.emit(health / float(row["health"]))
	if health <= 0.0:
		leave()
		beaten.emit()


func leave() -> void:
	swarm.foes.erase(self)


## The phase this much health belongs to, from 1.
func phase_now() -> int:
	return int(row["phases"]) - ceili(health / float(row["health"]) * float(row["phases"])) + 1
