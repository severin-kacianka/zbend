# file: snake_core.bend
# Eating no longer adds a segment (the same bug as snake_buggy.bend).
# Breaks Z schema Eat (ids Eat.post.body, Eat.grows, Snake.inv.score).
s/^  newHead <> body$/  body/
