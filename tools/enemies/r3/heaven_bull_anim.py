"""RB7 Bull of Heaven: a heavy four-beat walk. exec() after w4/moves.py; clips in tools/enemies/anim/HeavenBull.py."""
WALK_FRAMES = 40


def walk(p):
    return quad_walk(p, WALK_FRAMES, 2 * 3 * 10 / 15 * 0.62 * WALK_FRAMES / FPS / 2, 0.7, 0.16)


def animate(rig):
    return cycle(rig, NAME, walk, WALK_FRAMES, LIMBS)
