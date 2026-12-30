extends "res://tests/TestCase.gd"

const Classifier = preload("res://scripts/LandingClassifier.gd")

func _initialize() -> void:
	var ok = Classifier.LandingResult.SUCCESS
	var crash = Classifier.LandingResult.CRASH
	# velocidad, ángulo, en plataforma, esperado
	for c in [
		[0.0, 0.0, true, ok], [100.0, 20.0, true, ok],
		[150.0, 15.0, true, ok], [151.0, 15.0, true, crash],
		[100.0, 30.0, true, ok], [100.0, -30.0, true, ok],
		[100.0, 31.0, true, crash], [100.0, -31.0, true, crash],
		[50.0, 10.0, false, crash], [300.0, 60.0, false, crash],
	]:
		check(Classifier.classify_landing(c[0], c[1], c[2]) == c[3], "classify_landing%s" % [c])
	finish()
