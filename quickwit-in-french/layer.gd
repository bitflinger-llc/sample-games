extends Node
## Quickwit in French: every word Quickwit shows lives in two rules,
## `questions` and `strings`, so translating the game means setting those two
## rules and nothing else.


func _ready() -> void:
	Variations.set_rule("questions", [
		["Combien de côtés a un hexagone ?", "Six", "Cinq", "Sept", "Huit"],
		["Quelle planète est la plus proche du Soleil ?", "Mercure", "Vénus", "Mars", "La Terre"],
		["Que fabriquent les abeilles ?", "Du miel", "De la soie", "Du papier", "De l'ambre"],
		["Lequel est un nombre premier ?", "Dix-sept", "Quinze", "Vingt et un", "Vingt-sept"],
		["Comment appelle-t-on l'eau gelée ?", "La glace", "La vapeur", "La rosée", "La brume"],
		["Combien de cordes a un violon ?", "Quatre", "Cinq", "Six", "Trois"],
		["Quel animal est le plus grand ?", "La girafe", "L'éléphant", "L'autruche", "Le chameau"],
		["Le bleu et le jaune donnent quelle couleur ?", "Vert", "Violet", "Orange", "Marron"],
		["Combien de minutes dans deux heures ?", "120", "100", "90", "200"],
		["Quel est le plus grand océan ?", "Pacifique", "Atlantique", "Indien", "Arctique"],
		["Que mesure un thermomètre ?", "La température", "La pression", "Le vent", "Le poids"],
		["Quelle forme n'a pas de coins ?", "Le cercle", "Le triangle", "Le carré", "Le losange"],
		["Combien de pattes a une araignée ?", "Huit", "Six", "Dix", "Douze"],
		["Quelle est la moitié de quatre-vingt-dix ?", "Quarante-cinq", "Quarante", "Cinquante", "Trente-cinq"],
	])
	Variations.set_rule("strings", {
		"question": "Question %d sur %d",
		"points": "Points %d",
		"streak": "Série x%d",
		"result": "%d sur %d",
		"again": "%d points. Touchez pour rejouer",
	})
