# file: snake_core.bend
# Steering a direction key also increments the score. Breaks the frame
# condition of Z schema Steer (id Steer.post.frame): law Steer.post.
s/Playing{body, dir, Snake.turn(d, dir), food, score}/Playing{body, dir, Snake.turn(d, dir), food, (1n + score : Nat)}/
