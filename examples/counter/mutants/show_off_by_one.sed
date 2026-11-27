# file: counter_core.bend
# show answers count + 1: breaks Show.out and Step.out.
s/      Next{State{count}, count}$/      Next{State{count}, (1n + count : Nat)}/
