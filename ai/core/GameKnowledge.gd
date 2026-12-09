extends RefCounted

const GENERAL_RULES = """
Game: Pearl Quest.

A cooperative underwater game with exactly four stages.

Players:
- Player 1: orange fish, WASD.
- Player 2: blue fish, arrow keys.

Objectives:
- Collect exactly 5 pearls per stage.
- Open all required gates.
- Both players must reach the active exit together.
- Default stage duration is 90 seconds.
- Press Esc to pause or resume.
- Running out of time means losing.

Gate rules:
- One player collects the shell key.
- The other player holds the pressure plate.
- The key holder approaches the gate and presses E.
- Both players are required to open the gate.

Shark rules:
- The shark exists in stage 4 only.
- Avoid its patrol path.
- Contact respawns the caught player.
- Contact also removes 3 seconds.
- Players cannot attack or defeat the shark.

Game limitations:
- No weapons or shooting.
- No fish purchases.
- No secret fifth stage.
- No unlimited time or cheats.
- Ocean Guide cannot modify the game.
"""

const STAGE_KNOWLEDGE = {
	1: """
Sunlit Shoals:
- Open water and basic teamwork.
- Collect pearls and meet at the exit.
- No shark.
- No gate puzzle.
""",

	2: """
Kelp Crossing:
- Coral obstacles divide the map into channels.
- Players can take separate routes.
- Collect pearls and meet at the exit.
- No shark.
- No gate puzzle.
""",

	3: """
Moonlit Grotto:
- Requires cooperative gate puzzles.
- One player collects the shell key.
- The partner holds the pressure plate.
- The key holder approaches the gate and presses E.
- No shark.
""",

	4: """
Fangtooth Trench:
- Avoid the patrolling shark.
- Cooperate to complete the stage objectives.
- Shark contact causes respawn and a 3-second penalty.
"""
}


static func get_knowledge(stage: int) -> String:

	var stage_info = STAGE_KNOWLEDGE.get(
		stage,
		"Current stage information is unavailable."
	)

	return GENERAL_RULES + "\n" + str(stage_info)
