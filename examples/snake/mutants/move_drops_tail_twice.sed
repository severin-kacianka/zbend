# file: snake_core.bend
# Moving keeps one segment fewer: breaks Move.keepsLength, Move.post.body
# and the score invariant.
s/List.take(&2, Coord, newHead <> body, List.length(&2, Coord, body))/List.take(\&2, Coord, newHead <> body, Nat.sub(List.length(\&2, Coord, body), 1n))/
