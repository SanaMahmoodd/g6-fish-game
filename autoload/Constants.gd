extends Node

enum Cell { WATER, WALL, OBSTACLE, GATE, PLATE, KEY, PEARL, EXIT }

const TILE_SIZE := Vector2i(64, 64)
const PLAYER_IDS: Array[int] = [1, 2]
const PEARLS_REQUIRED := 5
const DEFAULT_DURATION := 90.0
const SWIM_SECONDS := 0.18
const NO_CELL := Vector2i(-1, -1)
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
