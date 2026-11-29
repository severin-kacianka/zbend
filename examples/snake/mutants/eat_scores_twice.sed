# file: snake_core.bend
# Eating scores two points: breaks Eat.post.score and the score invariant.
s/(1n + score : Nat)/(2n + score : Nat)/
