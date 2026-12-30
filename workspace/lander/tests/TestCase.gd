extends SceneTree

# Base de los tests. assert() no sirve para esto: al fallar no cambia el código de
# salida. Aquí cada check() fallido se cuenta y finish() sale con 1.

var failures = 0
var checks = 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  FALLA: ", message)

func finish() -> void:
	if checks == 0:
		failures += 1
		printerr("  FALLA: el test no comprobó nada")
	print("%d comprobaciones, %d fallas" % [checks, failures])
	quit(1 if failures > 0 else 0)
