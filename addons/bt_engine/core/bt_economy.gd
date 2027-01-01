class_name BTEconomy
## Pure cost and production maths, shared by every game.

## Price of the next unit when `owned` are already owned.
static func cost(base: float, growth: float, owned: int) -> float:
	return ceilf(base * pow(growth, owned))

## Price of `count` units bought together.
static func bulk_cost(base: float, growth: float, owned: int, count: int) -> float:
	var total := 0.0
	for i in count:
		total += cost(base, growth, owned + i)
	return total

## How many units `budget` can buy (never more than `limit`).
static func affordable(base: float, growth: float, owned: int, budget: float, limit := 1000) -> int:
	var n := 0
	var left := budget
	while n < limit:
		var c := cost(base, growth, owned + n)
		if c > left:
			break
		left -= c
		n += 1
	return n

## Doubles at each milestone reached (25, 50, 100, ... by default).
static func milestone_multiplier(owned: int, milestones: Array = [10, 25, 50, 100, 150, 200]) -> float:
	var m := 1.0
	for step in milestones:
		if owned >= int(step):
			m *= 2.0
	return m

static func next_milestone(owned: int, milestones: Array = [10, 25, 50, 100, 150, 200]) -> int:
	for step in milestones:
		if owned < int(step):
			return int(step)
	return -1
