# tools/eve_nav.py — shared helper: walk the overworld hub into the combat arena.
# M6 changed the title flow: START -> OVERWORLD (state 2); the arena (state 1) is
# entered by walking east through screens 0->1->2->3->4 and into the gate on
# screen 4 (M10+ moved the gate east to make room for the lake on screen 3).
# ~122 frames/screen at P_SPEED=2 + ~116 to the gate => raise the cap generously.
GAME_STATE = 0x0F
BTN_RIGHT = 0x80

def to_arena(s, cap=900):
    """Hold RIGHT until GAME_STATE==1. True on success (False = never got there)."""
    for _ in range(cap):
        if s.rd(GAME_STATE) == 1:
            return True
        s.run(1, BTN_RIGHT)
    return s.rd(GAME_STATE) == 1