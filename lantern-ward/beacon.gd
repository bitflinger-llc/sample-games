extends "lantern.gd"
## The beacon: it never shines at the gloom. Lanterns within its reach shine
## harder, and the ward reads how much from `helps` and `helps_reach`.


func aim(_ward: Control) -> Variant:
	return null


## How much more harm the lanterns beside it do.
func helps() -> float:
	return float(facts.get("boost", 0.0)) * (1.0 + 0.4 * (level - 1))
