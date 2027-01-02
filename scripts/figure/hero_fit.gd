class_name HeroFit
extends Resource
## What the game has to know about the body of a hero built in Blender. tools/characters/game.py writes one beside
## each of those models, such as assets/models/chad_fit.tres. Heroes without one still come from tools/sculpt.

## Middle and half size of the left eyeball, from the Head bone. The eyelids are part of the face.
@export var eye_at := Vector3.ZERO
@export var eye_size := Vector3.ONE
## How bright the main colour, the second colour and the hair are painted, in place of data/dye_shades.json.
@export var dye_shades := Vector3.ONE * 0.2
## What tails, aprons and ties bump into: a capsule from one bone to another, and its radius in metres.
@export var collide: Array = []


## `path` is where the hero's files are, without the ending. Null for a hero of the older kind.
static func of(path: String) -> HeroFit:
	return load(path + "_fit.tres") if ResourceLoader.exists(path + "_fit.tres") else null


## These heads sit higher on their bone than the older ones, which hats and glasses were made for.
func head_lift() -> float:
	return eye_at.y - HeroLook.EYE_AT.y
