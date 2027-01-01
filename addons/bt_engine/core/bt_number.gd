class_name BTNumber
## Short, readable numbers for incremental games: 950, 1.25K, 3.4M, 12aa.

const SUFFIXES := ["", "K", "M", "B", "T"]

static func short(value: float) -> String:
	if is_nan(value):
		return "0"
	if is_inf(value):
		return "∞"
	if value < 0.0:
		return "-" + short(-value)
	if value < 1000.0:
		if value < 10.0 and not is_equal_approx(value, roundf(value)):
			return "%.1f" % value
		return str(int(floorf(value + 0.0001)))
	var tier := 0
	var v := value
	while v >= 999.95:
		v /= 1000.0
		tier += 1
	var text := "%.2f" % v if v < 10.0 else ("%.1f" % v if v < 100.0 else "%.0f" % v)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text + suffix(tier)

static func suffix(tier: int) -> String:
	if tier < SUFFIXES.size():
		return SUFFIXES[tier]
	var n := tier - SUFFIXES.size()
	return char(97 + (n / 26) % 26) + char(97 + n % 26)

static func duration(seconds: float) -> String:
	var s := int(maxf(seconds, 0.0))
	if s < 60:
		return "%ds" % s
	if s < 3600:
		return "%dm %ds" % [s / 60, s % 60]
	return "%dh %dm" % [s / 3600, (s % 3600) / 60]
