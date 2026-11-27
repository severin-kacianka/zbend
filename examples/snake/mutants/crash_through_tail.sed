# file: snake_core.bend
# A crash is only detected against the body minus its head, so a 180
# turn into the neck would survive. Breaks Z schema Crash (id Crash.pre):
# law Advance.deadIffCrash.
s/Snake.advance.crashed(List.contains(~Coord, ~Coord.eq, body, newHead), newHead, pending, body, food, score)/Snake.advance.crashed(List.contains(~Coord, ~Coord.eq, List.tail(\&2, Coord, body), newHead), newHead, pending, body, food, score)/
