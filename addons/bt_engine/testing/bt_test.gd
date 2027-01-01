class_name BTTest
extends RefCounted
## Tiny assertion helper. Every method named test_* in a suite is run.

var failures: Array[String] = []
var checks := 0
var _current := ""

func ok(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append("%s: %s" % [_current, message])

func eq(actual: Variant, expected: Variant, message := "") -> void:
	ok(actual == expected, "%s expected %s, got %s" % [message, expected, actual])

func near(actual: float, expected: float, tolerance := 0.001, message := "") -> void:
	ok(absf(actual - expected) <= tolerance, "%s expected about %s, got %s" % [message, expected, actual])

func run() -> void:
	for m in get_method_list():
		if str(m.name).begins_with("test_"):
			_current = m.name
			call(m.name)

static func run_suites(tree: SceneTree, paths: Array) -> void:
	var failed := 0
	var total := 0
	for p in paths:
		var script: GDScript = load(p)
		if script == null or not script.can_instantiate():
			print("FAIL could not load ", p)
			failed += 1
			continue
		var suite: BTTest = script.new()
		suite.run()
		total += suite.checks
		failed += suite.failures.size()
		print("%s %s (%d checks)" % ["ok  " if suite.failures.is_empty() else "FAIL", p, suite.checks])
		for f in suite.failures:
			print("     ", f)
		if suite.checks == 0:
			print("FAIL no checks ran in ", p)
			failed += 1
	print("RESULT %d checks, %d failed" % [total, failed])
	tree.quit(1 if failed > 0 else 0)
