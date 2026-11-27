# file: counter_core.bend
# dec at 0 wraps to MAX: breaks AtMin (ids AtMin.pre, AtMin.out).
s/      Next{State{0n}, 0n}/      Next{State{10n}, 10n}/
