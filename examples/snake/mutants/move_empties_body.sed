# file: snake_core.bend
# Moving loses the whole body: breaks Move.keepsLength, Move.post.body and
# the non-empty invariant.
s/List.take(&2, Coord, newHead <> body, List.length(&2, Coord, body))/List.take(\&2, Coord, newHead <> body, 0n)/
