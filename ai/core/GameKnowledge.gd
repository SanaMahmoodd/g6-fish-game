
extends RefCounted

const OBJECTIVES = """
Pearl Quest is a cooperative game for two players with four stages.
Every new attempt starts with a fresh 90-second timer.
Retry resets the current stage, timer, pearls and objectives.
Saved progress and completed stage results are preserved.

WIN CONDITION:
Collect five pearls, complete required objectives and reach the exit together.
Collecting all pearls or opening a gate alone is not victory.
Uncollected pearls do not disappear when time is running low.
An active exit has no separate closing timer.
Winning unlocks the next stage.
"""

const ABILITIES = """
PLAYER ABILITIES:
Orange (Player 1): Speed Boost doubles movement speed.
Blue (Player 2): Pearl Radar reveals remaining pearls.
Both abilities remain active for 3 seconds.
After the active period ends, a 15-second recharge begins.
Total activation-to-ready time is 18 seconds.
Pearl Radar requires remaining pearls.
"""

const CONTROLS = """
CONTROLS:
Orange: WASD to move, Space to activate ability.
Blue: arrow keys to move, M to activate ability.
LAN: both players use WASD and Space for their own fish.
Host is Orange; guest is Blue.
Esc pauses or resumes the game.
"""

const RETRY = """
DEFEAT AND RETRY:
Both players share one stage timer.
If either player loses, both players lose.
Respawning means returning during the same attempt.
There is NO respawning during an attempt.
Retrying starts an entirely new attempt with 90 seconds.
"""

const LIMITS = """
LIMITATIONS:
Ocean Guide can explain rules and provide hints.
It cannot modify gameplay or provide cheats.
There are no weapons, purchases or fifth stage.
Unlimited time is unavailable.
"""

const GENERAL_RULES = OBJECTIVES + ABILITIES + CONTROLS + RETRY + LIMITS

const TIDE_RULES = """
Green whirlpool: safe.
Yellow whirlpool: warning.
Red whirlpool: pushes only the affected fish backward AND subtracts 2 seconds from the shared timer.
The other fish is not pushed.
"""

const HOOK_RULES = """
Hook warning duration: 1.5 seconds before dropping.
Avoid marked hook circles.
A hook strike immediately ends the attempt for both players.
"""

const PUFFER_RULES = """
Safe passage: keep away, wait until the pufferfish shrinks, then swim past at a distance.
Inflated spikes cause immediate defeat for both fish.
"""

const SHARK_RULES = """
Avoid the shark patrol.
A shark bite causes immediate Game Over for both players.
Players cannot respawn during the attempt and must retry from the beginning.
"""

const GATE_ACTION = """
Gate teamwork: one player stays still on the pressure plate while only the key holder presses E beside the gate.
"""

const GATE_RULES = GATE_ACTION + """
If the key expires, it returns to its starting position.
Key duration applies only to opening the gate, not pearl collection.
An opened gate does not close again during the same attempt.
"""

const STAGE_KNOWLEDGE = {
	1: """
	Sunlit Shoals:
	Five regular pearls.
	No golden pearls, gates, keys or hazards.
	Collect five pearls and reach the exit together.
	""",
	2: """
	Kelp Crossing:
	Three regular pearls and two golden pearls.
	Both fish must stand still on separate golden pearls simultaneously.
	Neither player can collect both golden pearls alone.
	No gates or keys.
	Hazards: whirlpools and hooks.
	""",
	3: """
	Moonlit Grotto:
	Exactly two gates.
	Each key lasts 7 seconds after collection.
	The two players must swap roles for the second gate.
	The first gate opener becomes the second gate plate player.
	The first gate plate player becomes the second gate key holder.
	Hazards: whirlpools, hooks and pufferfish.
	No shark.
	""",
	4: """
	Fangtooth Trench:
	One gate.
	The key lasts 5 seconds after collection.
	Hazards: shark, whirlpools, hooks and pufferfish.
	Collect five pearls, open the gate and reach the exit together.
	"""
}

static func get_knowledge(stage: int) -> String:
	var knowledge = GENERAL_RULES
	knowledge += "\n" + str(STAGE_KNOWLEDGE.get(stage, "Choose an unlocked stage."))
	if stage >= 2:
		knowledge += TIDE_RULES + HOOK_RULES
	if stage >= 3:
		knowledge += GATE_RULES + PUFFER_RULES
	if stage == 4:
		knowledge += SHARK_RULES
	return knowledge

static func get_stage_knowledge(stage: int) -> String:
	return str(STAGE_KNOWLEDGE.get(stage, "No active stage."))
