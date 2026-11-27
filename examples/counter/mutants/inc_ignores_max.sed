# file: counter_core.bend
# inc always increments: breaks AtMax (ids AtMax.pre, State.inv.max).
s/Counter.inc(Nat.is_lt(count, Counter.max()), count)/Counter.inc(True{}, count)/
