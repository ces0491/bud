class_name BoyAppearance
extends Resource
## Everything the player can customise about the boy.
## A future character creator just edits one of these and calls
## Boy.apply_appearance().

enum HairStyle { MOP, SPIKY, BUZZ, CURLY }

@export var skin_color := Color(0.98, 0.8, 0.65)
@export var hair_color := Color(0.4, 0.25, 0.14)
@export var hair_style: HairStyle = HairStyle.MOP
@export var eye_color := Color(0.25, 0.4, 0.65)
@export var shirt_color := Color(0.25, 0.55, 1.0)
@export var pants_color := Color(0.25, 0.27, 0.5)
@export var shoe_color := Color(1.0, 0.35, 0.32)
@export var accent_color := Color(1.0, 0.85, 0.25)
