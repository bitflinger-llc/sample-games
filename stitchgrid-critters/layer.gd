extends Node
## Stitchgrid Critters: fourteen animals in their habitats, as a collection
## of their own that opens first. Stitchgrid checks every picture before it
## plays it, so a row that is the wrong length or a stray letter is caught
## and explained, not played. The pictures are in habitats.gd.

const Habitats := preload("res://layers/stitchgrid-critters/habitats.gd")


func _ready() -> void:
	var pictures: Array = Variations.rule("pictures").duplicate(true)
	pictures.append_array(Habitats.HABITATS)
	Variations.set_rule("pictures", pictures)
	Variations.set_rule("menu.first", "Critters")
