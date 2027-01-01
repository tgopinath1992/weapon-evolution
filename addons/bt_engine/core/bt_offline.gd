class_name BTOffline
## Time away from the game, protected against clock changes.

static func elapsed(last_unix: float, now_unix: float, cap_seconds: float) -> float:
	if last_unix <= 0.0 or now_unix <= last_unix:
		return 0.0
	return minf(now_unix - last_unix, cap_seconds)
