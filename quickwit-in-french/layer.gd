extends Node
## Quickwit in French: every word Quickwit shows lives in three rules, so
## translating the game means setting those three and nothing else.
## `strings` has the words on the screen, `questions` the short quiz, and
## `tour` the questions of the whole tour. The two long ones are in files of
## their own beside this one.

const Words := preload("words.gd")
const Tour := preload("tour.gd")


func _ready() -> void:
	Variations.set_rule("strings", Words.ALL)
	Variations.set_rule("tour", Tour.ALL)
	Variations.set_rule("questions", [
		["Combien de côtés a un hexagone ?", "Six", "Cinq", "Sept", "Huit"],
		["Quelle planète est la plus proche du Soleil ?", "Mercure", "Vénus", "Mars", "La Terre"],
		["Que fabriquent les abeilles avec le nectar ?", "Du miel", "De la soie", "Du lait", "De l’ambre"],
		["Lequel de ces nombres est premier ?", "Dix-sept", "Quinze", "Vingt et un", "Vingt-sept"],
		["Comment appelle-t-on l’eau gelée ?", "La glace", "La vapeur", "La rosée", "La brume"],
		["Combien de cordes a un violon ?", "Quatre", "Cinq", "Six", "Trois"],
		["Quel animal est le plus haut, du sol au sommet de la tête ?", "La girafe", "L’éléphant", "L’autruche", "Le chameau"],
		["Quelle forme n’a pas de sommets ?", "Le cercle", "Le triangle", "Le carré", "Le losange"],
	])
