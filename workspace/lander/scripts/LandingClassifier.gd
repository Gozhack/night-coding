class_name LandingClassifier

enum LandingResult {
	SUCCESS = 0,
	CRASH = 1
}

const MAX_SPEED = 150.0
const MAX_ANGLE = 30.0  # degrees

# Pure function: classify landing based on velocity, angle, and platform contact.
# Returns LandingResult.SUCCESS or LandingResult.CRASH.
static func classify_landing(speed: float, angle: float, on_pad: bool, max_speed: float = MAX_SPEED) -> int:
	# Must be on platform AND under speed/angle limits
	if on_pad and speed <= max_speed and abs(angle) <= MAX_ANGLE:
		return LandingResult.SUCCESS
	else:
		return LandingResult.CRASH
