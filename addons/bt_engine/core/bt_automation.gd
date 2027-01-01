class_name BTAutomation
## Output of owned machines. A machine definition needs: id, output.

static func machine_rate(def: Dictionary, owned: int) -> float:
	return float(def.output) * owned * BTEconomy.milestone_multiplier(owned)

static func total_rate(machines: BTLevels) -> float:
	var total := 0.0
	for id in machines.defs:
		total += machine_rate(machines.defs[id], machines.level(id))
	return total
