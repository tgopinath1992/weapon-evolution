class_name WeaponGame
## All rules of Weapon Evolution. No drawing and no input here, so tests can play it.
## A piece is made in three steps: pour, hammer, cool. Each gives 0 to 1, and the mean is its quality.

signal step_done(score: float)
signal finished(id: String, quality: float, coins: float, first: bool)
signal achievement(id: String)

const SAVE_VERSION := 1
enum { POUR, HAMMER, COOL, DONE }
const MARKS := [0.0, 0.5, 0.75, 0.92]
var cfg: Dictionary
var wallet := BTWallet.new()
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
var age := 0
var piece := "knife"
var step := POUR
## Best quality of each piece made.
var best := {}
var streak := 0
## Pour: how full. Hammer: 0 to 1 until the rings meet, then up to 1.35. Cool: marker from 0 to 1.
var fill := 0.0
var holding := false
var beat := 0.0
var strikes: Array = []
var marker := 0.0
var _scores: Array = []
var _rest := 0.0
var _way := 1.0
var _aim := 0.0
var _pause := 0.0

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))

func age_of(id: String) -> int:
	for i in cfg.ages.size():
		if cfg.ages[i].pieces.has(id):
			return i
	return 0

func known(id: String) -> bool:
	return age_of(id) <= age

func set_done(i: int) -> bool:
	return cfg.ages[i].pieces.all(func(p: String) -> bool: return best.has(p))

func set_masters(i: int) -> bool:
	return cfg.ages[i].pieces.all(func(p: String) -> bool: return mark(float(best.get(p, 0.0))) == 3)

func museum_bonus() -> float:
	var b := 1.0
	for i in cfg.ages.size():
		b += (0.15 if set_done(i) else 0.0) + (0.10 if set_masters(i) else 0.0)
	return b

static func mark(quality: float) -> int:
	var m := 0
	for i in MARKS.size():
		if quality >= MARKS[i]:
			m = i
	return m

func price(id: String) -> float:
	var a: Dictionary = cfg.ages[age_of(id)]
	return float(a.prices[a.pieces.find(id)]) * (1.0 + 0.25 * upgrades.level("name")) * museum_bonus()

func streak_bonus() -> float:
	return minf(streak * 0.05, 0.5)

func wide() -> float:
	return 1.0 + 0.15 * upgrades.level("steady")

func fire() -> float:
	return 1.0 + 0.14 * upgrades.level("bellows")

func strike_count() -> int:
	return int(cfg.strikes) - upgrades.level("hammer")

## Half the size of the perfect zone in each step.
func pour_zone() -> float:
	return 0.045 * wide()

func beat_zone() -> float:
	return 0.085 * wide()

func cool_zone() -> float:
	return 0.055 * wide()

func cool_goal() -> float:
	return 0.5 + 0.24 * sin(stats.value("made") * 2.1)

func helper_rate() -> float:
	var n := upgrades.level("helper")
	return float(cfg.ages[age].prices[0]) * (1.0 + 0.25 * upgrades.level("name")) * museum_bonus() * 0.02 * n

func pick(id: String) -> bool:
	if not known(id) or busy():
		return false
	piece = id
	_begin()
	return true

func _begin() -> void:
	step = POUR
	fill = 0.0
	holding = false
	strikes = []
	_scores = []
	beat = 0.0
	marker = 0.0
	_way = 1.0

func busy() -> bool:
	return step != DONE and (step != POUR or fill > 0.0)

static func _score(off: float, zone: float) -> float:
	off = absf(off)
	return 1.0 if off <= zone else maxf(0.0, 1.0 - (off - zone) / (zone * 3.0 + 0.08))

func press() -> void:
	match step:
		POUR:
			holding = true
		HAMMER:
			if _rest <= 0.0:
				_strike(_score(beat - 1.0, beat_zone()))
		COOL:
			var s := _score(marker - cool_goal(), cool_zone())
			_scores.append(s)
			step_done.emit(s)
			_finish()
		DONE:
			if _rest <= 0.0:
				_begin()

func release() -> void:
	if step == POUR and holding and fill > 0.02:
		holding = false
		_end_pour()
	holding = false

func _end_pour() -> void:
	var s := _score(fill - float(cfg.pour_goal), pour_zone())
	_scores.append(s)
	step = HAMMER
	beat = 0.0
	_rest = 0.35
	step_done.emit(s)

func _strike(s: float) -> void:
	strikes.append(s)
	step_done.emit(s)
	beat = 0.0
	_rest = 0.12
	if strikes.size() >= strike_count():
		_scores.append(strikes.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / strikes.size())
		step = COOL
		_rest = 0.0

func quality() -> float:
	return _scores.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(_scores.size(), 1.0)

func _finish() -> void:
	var q := quality()
	var m := mark(q)
	streak = streak + 1 if m >= 2 else 0
	var coins: float = price(piece) * (0.4 + 0.8 * q + (0.4 if m == 3 else 0.0)) * (1.0 + streak_bonus())
	wallet.add("coins", coins)
	var first := not best.has(piece)
	best[piece] = maxf(float(best.get(piece, 0.0)), q)
	stats.add("made")
	if m == 3:
		stats.add("perfect")
	stats.raise_to("streak", streak)
	stats.raise_to("museum", best.size())
	var sets := 0
	for i in cfg.ages.size():
		sets += 1 if set_masters(i) else 0
	stats.raise_to("masters", sets)
	step = DONE
	_rest = 0.45
	finished.emit(piece, q, coins, first)
	achievements.check(stats)

func tick(delta: float) -> void:
	wallet.add("coins", helper_rate() * delta)
	if _rest > 0.0:
		_rest -= delta
		return
	match step:
		POUR:
			if holding:
				fill = minf(fill + delta / float(cfg.pour_seconds) * fire(), 1.0)
				if fill >= 1.0:
					holding = false
					_end_pour()
		HAMMER:
			beat += delta / 0.85
			if beat > 1.4:
				_strike(0.0)
		COOL:
			marker += _way * delta / 1.25
			if marker >= 1.0 or marker <= 0.0:
				_way = -_way
				marker = clampf(marker, 0.0, 1.0)

## The apprentice: one careful smith who is good, but seldom perfect. Returns true for a blow.
func help(delta: float) -> bool:
	_pause -= delta
	match step:
		POUR:
			if _pause <= 0.0 and not holding:
				_aim = randf_range(0.5, 2.3) * (1.0 if randf() < 0.5 else -1.0)
				press()
			elif holding and fill >= float(cfg.pour_goal) + _aim * pour_zone():
				release()
				_aim = randf_range(0.5, 2.3) * (1.0 if randf() < 0.5 else -1.0)
		HAMMER:
			if _rest <= 0.0 and beat >= 1.0 + _aim * beat_zone():
				_aim = randf_range(0.5, 2.3) * (1.0 if randf() < 0.5 else -1.0)
				return true
		COOL:
			if absf(marker - cool_goal()) < cool_zone() * (0.6 + 0.6 * absf(_aim)):
				press()
				_pause = 1.1
		DONE:
			if _pause <= 0.0 and _rest <= 0.0:
				var next := ""
				for p in cfg.ages[age].pieces:
					if not best.has(p) and next == "":
						next = p
				pick(next if next != "" else cfg.ages[age].pieces[-1])
				if step == DONE:
					press()
				_pause = 0.5
	return false

func can_advance() -> bool:
	return age + 1 < cfg.ages.size() and set_done(age)

func advance() -> bool:
	if not can_advance() or not wallet.spend({"coins": float(cfg.ages[age + 1].cost)}):
		return false
	age += 1
	stats.raise_to("age", age)
	piece = cfg.ages[age].pieces[0]
	_begin()
	achievements.check(stats)
	return true

func apply_offline(seconds: float) -> float:
	var v := helper_rate() * seconds * 0.5
	wallet.add("coins", v)
	return v

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values.duplicate(), "done": achievements.done.duplicate(), "age": age, "piece": piece, "best": best.duplicate(), "streak": streak}

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = float(d.stats[k])
	achievements.from_dict(d.get("done", {}))
	age = clampi(int(d.get("age", 0)), 0, cfg.ages.size() - 1)
	best = {}
	for a in cfg.ages:
		for p in a.pieces:
			if d.get("best", {}).has(p):
				best[p] = clampf(float(d.best[p]), 0.0, 1.0)
	streak = maxi(int(d.get("streak", 0)), 0)
	piece = str(d.get("piece", ""))
	if age_of(piece) > age or not cfg.ages[age_of(piece)].pieces.has(piece):
		piece = cfg.ages[age].pieces[0]
	_begin()
