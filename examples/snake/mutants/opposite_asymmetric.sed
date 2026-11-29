# file: snake_core.bend
# Up is no longer the opposite of Down (but Down still of Up): breaks
# Opposite.sym.
s/^    case Up{} Down{}:$/    case Up{} Up{}:/
