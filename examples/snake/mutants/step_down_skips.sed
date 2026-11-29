# file: snake_core.bend
# Stepping down moves two cells: breaks Step.reversible.
s/Coord{x, U32.mod((y + 1 : U32), 20)}/Coord{x, U32.mod((y + 2 : U32), 20)}/
