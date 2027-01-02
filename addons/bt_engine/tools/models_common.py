"""Models that several games share: animals, trees, stones and small things."""
from modelkit import *

FUR = {  # coat, belly and muzzle, ears inside
 'bear': ('#8a5a34', '#d9b48a', '#c98f6a'), 'fox': ('#e0702a', '#fff1e0', '#3a2620'), 'rabbit': ('#d9cfc4', '#ffffff', '#f2a7b0'),
 'cat': ('#e8a04a', '#fff0dc', '#f0a0a0'), 'dog': ('#c98a4b', '#f7e3c6', '#8a5a34'), 'panda': ('#ffffff', '#ffffff', '#26262c'),
 'mouse': ('#a9a6ad', '#efe9ea', '#f2a7b0'), 'goat': ('#f2eee6', '#ffffff', '#e8b8a8'), 'otter': ('#7a5136', '#e0c4a0', '#5a3a26'),
 'badger': ('#5d6068', '#f3f1ee', '#2c2c32'), 'tiger': ('#f09030', '#fff4e4', '#3a2620'), 'pig': ('#f3b0a8', '#f9cdc6', '#e08c88'),
 'monkey': ('#7c5236', '#eac69c', '#eac69c'), 'elephant': ('#9aa6b8', '#b4bfce', '#e0a8b0'), 'owl': ('#8a6a4a', '#ead7b4', '#5a4330')}

def biped(name, kind, top='#3f7fc0', pants='#4a4f66', hat=None, hold=None, apron=None, scarf=None, skirt=False, feet=None):
    """An animal that walks on two legs, about 1.5 high."""
    m = Model(name); a, b, c = FUR[kind]
    for k in (-1, 1):
        m.cyl(0.13, 0.36, (0.15 * k, 0.06, 0), pants, top=0.15, n=12, joint=leg(k, 0.42))
        m.ball((0.15, 0.1, 0.2), (0.15 * k, 0.08, 0.06), feet or a, joint=leg(k, 0.42), n=2)
        m.tube([(0.3 * k, 0.86, 0), (0.41 * k, 0.7, 0.06), (0.42 * k, 0.55, 0.14)], [0.1, 0.095, 0.085], top, joint=leg(-k * 0.8, 0.84))
        m.ball(0.1, (0.42 * k, 0.5, 0.17), a, joint=leg(-k * 0.8, 0.84), n=2)
    m.blob([((0, 0.5, 0), (0.33, 0.28, 0.27), pants if not skirt else top), ((0, 0.74, 0), (0.31, 0.27, 0.25), top)], voxel=0.05, ratio=0.55, edge=0.2)
    if skirt: m.cyl(0.4, 0.3, (0, 0.28, 0), top, top=0.26, n=18)
    if apron:
        m.box((0.4, 0.42, 0.06), (0, 0.38, 0.235), apron, bevel=0.03); m.ring(0.3, 0.025, (0, 0.72, 0), apron, r=(90, 0, 0), n=18, m=6)
    if scarf: m.ring(0.2, 0.065, (0, 0.95, 0.01), scarf, r=(90, 0, 0), n=18); m.box((0.1, 0.24, 0.05), (0.12, 0.7, 0.24), scarf, r=(-8, 0, 8))
    h = 1.2; wide = {'pig': 1.1, 'panda': 1.1, 'mouse': 0.95, 'goat': 0.86, 'elephant': 1.1}.get(kind, 1.0)
    head = [((0, h, 0), (0.33 * wide, 0.3, 0.3), a)]
    long = {'fox': 0.17, 'goat': 0.16, 'dog': 0.13, 'mouse': 0.13, 'badger': 0.14, 'otter': 0.06, 'cat': 0.03, 'rabbit': 0.05, 'owl': 0.0}.get(kind, 0.08)
    if kind != 'elephant': head.append(((0, h - 0.09, 0.2 + long * 0.7), (0.17, 0.12, 0.12 + long * 0.7), b))
    if kind in ('fox', 'cat', 'tiger', 'badger'):
        for k in (-1, 1): head.append(((0.2 * k, h - 0.1, 0.12), (0.15, 0.13, 0.14), b))
    if kind == 'monkey': head.append(((0, h + 0.04, 0.14), (0.24, 0.2, 0.2), b))
    if kind == 'owl': head += [((0.13 * k, h + 0.05, 0.16), (0.16, 0.16, 0.14), b) for k in (-1, 1)]
    m.blob(head, voxel=0.045, ratio=0.55, edge=0.28)
    if kind != 'elephant': m.ball((0.06, 0.045, 0.045), (0, h - 0.03, 0.33 + long * 1.35), '#2a1a18' if kind not in ('rabbit', 'pig', 'cat', 'mouse') else '#e88a90', mat=SHINY)
    m.eyes(0.135, h + 0.05, 0.27, 0.052)
    if kind == 'panda':
        for k in (-1, 1): m.ball((0.09, 0.1, 0.05), (0.14 * k, h + 0.04, 0.245), '#26262c')
    if kind in ('tiger',):
        for k in (-0.12, 0, 0.12): m.ball((0.02, 0.09, 0.05), (k, h + 0.24, 0.17), '#3a2620', r=(-35, 0, 0))
    if kind == 'badger':
        for k in (-1, 1): m.ball((0.055, 0.17, 0.12), (0.14 * k, h + 0.1, 0.2), '#2c2c32', r=(-25, 0, 0))
    for k in (-1, 1):
        if kind in ('fox', 'cat', 'tiger'):
            m.cyl(0.13, 0.26, (0.2 * k, h + 0.2, 0), a, top=0.02, n=10, r=(0, 0, -16 * k), sz=0.55); m.cyl(0.08, 0.18, (0.2 * k, h + 0.215, 0.045), c, top=0.01, n=8, r=(0, 0, -16 * k), sz=0.4)
        elif kind == 'rabbit':
            m.ball((0.085, 0.33, 0.06), (0.13 * k, h + 0.5, -0.02), a, r=(-6, 0, -10 * k)); m.ball((0.05, 0.25, 0.03), (0.13 * k, h + 0.5, 0.03), c, r=(-6, 0, -10 * k))
        elif kind == 'dog': m.ball((0.07, 0.2, 0.12), (0.32 * k, h + 0.02, 0.0), c, r=(0, 0, 14 * k))
        elif kind == 'goat':
            m.ball((0.17, 0.06, 0.08), (0.36 * k, h + 0.04, 0), a, r=(0, 0, -18 * k)); m.tube([(0.1 * k, h + 0.24, 0), (0.14 * k, h + 0.42, -0.06), (0.17 * k, h + 0.5, -0.18)], [0.05, 0.035, 0.012], '#8c7860')
        elif kind == 'elephant': m.ball((0.24, 0.27, 0.05), (0.42 * k, h + 0.03, -0.03), a, r=(0, 18 * k, 0)); m.ball((0.17, 0.2, 0.03), (0.42 * k, h + 0.03, 0.02), c, r=(0, 18 * k, 0))
        elif kind == 'pig': m.cyl(0.11, 0.18, (0.2 * k, h + 0.2, 0.05), a, top=0.02, n=8, r=(35, 0, -18 * k), sz=0.5)
        elif kind == 'owl': m.cyl(0.07, 0.16, (0.2 * k, h + 0.22, 0.03), a, top=0.01, n=8, r=(0, 0, -25 * k))
        else:
            e = {'mouse': 0.19, 'monkey': 0.13, 'otter': 0.07}.get(kind, 0.11); y = h + (0.24 if kind not in ('monkey', 'otter') else 0.06); x = 0.24 if kind not in ('monkey', 'otter') else 0.34
            m.ball((e, e, 0.06), (x * k, y, 0), a if kind != 'panda' else '#26262c'); m.ball((e * 0.62, e * 0.62, 0.03), (x * k, y, 0.045), c)
    if kind == 'elephant': m.tube([(0, h - 0.03, 0.27), (0, h - 0.14, 0.42), (0, h - 0.34, 0.44), (0, h - 0.44, 0.54)], [0.11, 0.095, 0.075, 0.06], a, joint=tail(0.25, h, 0.3))
    if kind == 'pig': m.cyl(0.1, 0.08, (0, h - 0.08, 0.34), '#e99a92', r=(90, 0, 0), n=12)
    if kind == 'owl': m.cyl(0.06, 0.12, (0, h - 0.02, 0.28), '#f0a830', top=0.005, n=8, r=(110, 0, 0))
    tails = {'fox': (0.13, 0.5), 'cat': (0.05, 0.5), 'tiger': (0.055, 0.5), 'dog': (0.06, 0.3), 'mouse': (0.022, 0.55), 'otter': (0.09, 0.45), 'monkey': (0.04, 0.6), 'badger': (0.08, 0.2)}
    if kind in tails:
        t, l = tails[kind]; p = [(0, 0.46, -0.22), (0, 0.44, -0.22 - l * 0.45), (0, 0.56, -0.22 - l * 0.85), (0, 0.72, -0.22 - l)]
        w = [t * 0.5, t * 1.15, t, t * 0.25] if kind == 'fox' else [t, t, t, t * 0.7]
        m.tube(p[:3] if kind != 'fox' else p[:3], w[:3], a, joint=tail(0.6, 0, -0.2)); m.tube(p[2:], w[2:], b if kind == 'fox' else a, joint=tail(0.6, 0, -0.2)) if kind != 'badger' else None
    elif kind in ('rabbit', 'bear', 'panda', 'goat'): m.ball(0.1, (0, 0.5, -0.28), b if kind == 'rabbit' else ('#26262c' if kind == 'panda' else a))
    if hat: hat(m, h)
    if hold: hold(m)
    return m

# Hats and tools for biped(). Right hand is at (0.42, 0.5, 0.17).
HAND = leg(-0.8, 0.84)
def straw(m, h): m.cyl(0.46, 0.05, (0, h + 0.2, 0), '#e8c66a', n=22, bevel=0.02); m.ball((0.27, 0.22, 0.27), (0, h + 0.22, 0), '#eccf7c', cut=0.0); m.ring(0.265, 0.03, (0, h + 0.26, 0), '#c0392b', r=(90, 0, 0))
def cap(color): return lambda m, h: (m.ball((0.34, 0.24, 0.33), (0, h + 0.12, -0.02), color, cut=0.0), m.ball((0.2, 0.035, 0.2), (0, h + 0.14, 0.3), color))
def helmet(color): return lambda m, h: (m.ball((0.37, 0.3, 0.37), (0, h + 0.1, -0.02), color, cut=0.0, mat=SHINY), m.cyl(0.42, 0.04, (0, h + 0.1, 0.02), color, n=20, mat=SHINY), m.box((0.08, 0.3, 0.6), (0, h + 0.12, -0.02), color, bevel=0.03))
def chef(m, h): m.cyl(0.24, 0.22, (0, h + 0.2, 0), '#ffffff', n=18); m.ball((0.32, 0.17, 0.32), (0, h + 0.46, 0), '#ffffff', lumps=0.16)
def turban(color): return lambda m, h: (m.ball((0.36, 0.2, 0.34), (0, h + 0.24, -0.02), color), m.ring(0.27, 0.09, (0, h + 0.18, 0), color, r=(82, 0, 12)), m.ball(0.06, (0, h + 0.3, 0.31), '#ffd24a', mat=SHINY))
def tophat(color='#2b2b36'): return lambda m, h: (m.cyl(0.36, 0.05, (0, h + 0.22, 0), color, n=20), m.cyl(0.23, 0.34, (0, h + 0.24, 0), color, top=0.25, n=18), m.cyl(0.245, 0.07, (0, h + 0.28, 0), '#b8442c', n=18, bevel=0))
def leafband(m, h): m.ring(0.3, 0.035, (0, h + 0.19, 0), '#7a4f2a', r=(84, 0, 0)); [m.ball((0.05, 0.14, 0.02), (x, h + 0.33, 0.24), '#6abf4b', r=(0, 0, -x * 150)) for x in (-0.1, 0.0, 0.1)]
def visor(color): return lambda m, h: (m.ring(0.3, 0.05, (0, h + 0.14, 0), color, r=(86, 0, 0), mat=SHINY), m.box((0.5, 0.14, 0.05), (0, h - 0.01, 0.31), '#7fe3ff', bevel=0.05, mat=WINDOW), m.ball(0.06, (0.34, h + 0.14, 0), '#ffffff', mat=GLOW))

def human(name, skin, hair, top, pants, style='short', hat=None, hatc='#ffc83a', hold=None, apron=None, skirt=False, tall=1.0, wide=1.0, shoes='#4a3a34', beard=None):
    """A simple person, about 1.5 high: few clear shapes, plain colours, two dots for eyes.
    The hand is where biped() has it, so the same tools fit. hat: chef, cap, helmet, straw, band or visor."""
    m = Model(name); w = wide; h = 1.24
    for k in (-1, 1):
        j = leg(k, 0.5)
        m.cyl(0.085 * w, 0.48, (0.115 * k * w, 0.06, 0), pants, top=0.11 * w, n=12, joint=j); m.ball((0.095, 0.07, 0.15), (0.115 * k * w, 0.06, 0.04), shoes, joint=j, n=2)
        a = leg(-k * 0.8, 0.84)
        m.tube([(0.24 * k * w, 0.92, 0), (0.36 * k * w, 0.72, 0.05), (0.41 * k, 0.55, 0.14)], [0.08, 0.07, 0.06], top, joint=a); m.ball(0.075, (0.42 * k, 0.5, 0.17), skin, joint=a, n=2)
    m.cyl(0.2 * w, 0.5, (0, 0.5, 0), top, top=0.235 * w, n=18, sz=0.78, bevel=0.07)
    if skirt: m.cyl(0.33 * w, 0.34, (0, 0.28, 0), top, top=0.2 * w, n=18, sz=0.9)
    if apron: m.box((0.3 * w, 0.52, 0.05), (0, 0.36, 0.17 if not skirt else 0.24), apron, bevel=0.03)
    m.cyl(0.07, 0.12, (0, 0.96, 0), skin, n=10)
    m.ball((0.2, 0.225, 0.2), (0, h, 0), skin, n=3)
    for k in (-1, 1): m.ball((0.024, 0.034, 0.014), (0.075 * k, h + 0.01, 0.19), '#2a201c', mat=SHINY, n=1)
    if style != 'bald': m.ball((0.218, 0.2, 0.218), (0, h + 0.06, -0.025), hair, n=3, cut=0.1); m.ball((0.205, 0.2, 0.12), (0, h + 0.0, -0.105), hair, n=2)
    if style == 'bun': m.ball(0.1, (0, h + 0.18, -0.19), hair, n=2)
    if style == 'long': m.ball((0.19, 0.28, 0.1), (0, h - 0.12, -0.14), hair, n=2)
    if style == 'curly': m.ball((0.27, 0.22, 0.25), (0, h + 0.12, -0.05), hair, n=3, cut=0.0)
    if style == 'tail': m.tube([(0, h + 0.08, -0.2), (0, h - 0.06, -0.3), (0, h - 0.28, -0.26)], [0.07, 0.075, 0.03], hair)
    if beard: m.ball((0.15, 0.13, 0.09), (0, h - 0.13, 0.13), beard, n=2)
    y = h + 0.1
    if hat == 'chef': m.cyl(0.19, 0.22, (0, y, 0), '#ffffff', n=18); m.ball((0.25, 0.13, 0.25), (0, y + 0.24, 0), '#ffffff')
    if hat == 'cap': m.ball((0.228, 0.19, 0.228), (0, y - 0.01, -0.01), hatc, cut=0.0); m.ball((0.15, 0.025, 0.14), (0, y + 0.01, 0.22), hatc, n=2)
    if hat == 'helmet': m.ball((0.245, 0.21, 0.245), (0, y - 0.01, 0), hatc, cut=0.0, mat=SHINY); m.cyl(0.28, 0.03, (0, y - 0.02, 0.01), hatc, n=20, mat=SHINY)
    if hat == 'straw': m.cyl(0.36, 0.035, (0, y, 0), '#e8c66a', n=22, bevel=0.01); m.ball((0.21, 0.19, 0.21), (0, y + 0.01, 0), '#eccf7c', cut=0.0)
    if hat == 'band': m.ring(0.215, 0.025, (0, y - 0.01, -0.01), hatc, r=(84, 0, 0))
    if hat == 'visor': m.box((0.34, 0.1, 0.05), (0, h + 0.01, 0.19), hatc, bevel=0.04, mat=WINDOW); m.ring(0.225, 0.03, (0, h + 0.03, 0), '#ffffff', r=(90, 0, 0), mat=SHINY)
    if hold: hold(m)
    if tall != 1.0:
        for i, (pv, pf, col, mat, j, sh) in enumerate(m.parts):
            for v in pv: v.y *= tall
            m.parts[i] = (pv, pf, col, mat, (j[0], j[1], j[2] * tall, j[3]) if j else None, sh)
    return m

def quad(name, coat, belly, long=0.9, tall=0.8, fat=0.3, legs=0.07, head=0.24, neck=0.3, muzzle=0.14, spots=None, dark=None):
    """An animal on four legs. Gives back the model and the middle of its head."""
    m = Model(name); d = dark or coat; z = long / 2
    for k in (-1, 1):
        for f in (-1, 1): m.cyl(legs, tall - fat * 0.5, (k * fat * 0.55, 0, f * z * 0.72), (d, coat), top=legs * 1.25, n=10, joint=leg(k * f, tall - fat * 0.3, f * z * 0.72))
    hy, hz = tall + neck, z + neck * 0.55
    m.blob([((0, tall, -z * 0.5), (fat, fat * 0.95, z * 0.62), coat), ((0, tall, z * 0.35), (fat * 0.95, fat, z * 0.6), coat), ((0, tall - fat * 0.45, 0), (fat * 0.75, fat * 0.62, z * 0.85), belly),
            ((0, tall + neck * 0.5, z * 0.85), (fat * 0.5, neck * 0.75 + 0.08, fat * 0.5), coat, (28, 0, 0)), ((0, hy, hz), (head * 0.92, head * 0.88, head), coat), ((0, hy - head * 0.3, hz + head * 0.7), (head * 0.55, head * 0.45, muzzle + head * 0.3), belly)], voxel=0.05, ratio=0.55, edge=0.35)
    m.eyes(head * 0.62, hy + head * 0.18, hz + head * 0.66, head * 0.17)
    return m, hy, hz

# ---- plants and stones ----
def pine(name='pine', c=('#1f6b3c', '#3f9d54')):
    m = Model(name); m.cyl(0.11, 0.5, (0, 0, 0), '#7a5132', n=10)
    for i, (r, y, h) in enumerate(((0.62, 0.3, 0.75), (0.5, 0.72, 0.7), (0.36, 1.12, 0.62))): m.cyl(r, h, (0, y, 0), c, top=0.03, n=14, bevel=0.07, joint=sway(0.7))
    return m
def tree(name='tree', leaf=('#3b8a35', '#86c552'), trunk='#83593a', fruit=None, wide=1.0, seed=3):
    m = Model(name); m.tube([(0, 0, 0), (0.03, 0.4, 0), (-0.02, 0.85, 0.02)], [0.17, 0.11, 0.09], trunk)
    R = random.Random(seed)
    for (x, y, z, r) in ((0, 1.25, 0, 0.52), (0.36, 1.05, 0.1, 0.36), (-0.35, 1.08, 0.12, 0.38), (0.02, 1.0, 0.36, 0.34), (-0.05, 1.02, -0.36, 0.36)): m.ball((r * wide, r * 0.88, r * wide), (x * wide, y, z * wide), leaf, n=3, lumps=0.16, seed=R.randrange(99), joint=sway(0.8, 0.4))
    if fruit:
        for i in range(9): a = i * 2.4; m.ball(0.07, (0.5 * math.cos(a) * wide, 1.0 + 0.3 * math.sin(i * 1.3), 0.5 * math.sin(a) * wide), fruit, mat=SHINY, n=1, joint=sway(0.8, 0.4))
    return m
def bush(name='bush', leaf=('#3f8f3a', '#8fce5c'), flower=None):
    m = Model(name)
    for x, z, r in ((0, 0, 0.3), (0.26, 0.05, 0.22), (-0.25, 0.08, 0.23), (0.03, 0.22, 0.2)): m.ball((r, r * 0.9, r), (x, r * 0.72, z), leaf, lumps=0.15, seed=int(r * 100), joint=sway(0.5))
    if flower:
        for i in range(8): a = i * 2.4; m.ball(0.05, (0.3 * math.cos(a), 0.3 + 0.1 * math.sin(i * 2), 0.28 * math.sin(a) + 0.05), flower, n=1, joint=sway(0.5))
    return m
def palm(name='palm'):
    m = Model(name); p = [(0, 0, 0), (0.06, 0.5, 0), (0.1, 1.0, 0), (0.2, 1.5, 0)]; m.tube(p, [0.13, 0.1, 0.085, 0.07], '#9a7248')
    for i in range(8):
        a = i * math.pi / 4; q = lambda d, y: (0.2 + math.cos(a) * d, 1.5 + y, math.sin(a) * d)
        m.tube([q(0, 0), q(0.3, 0.14), q(0.6, 0.04), q(0.82, -0.24)], [0.04, 0.1, 0.085, 0.01], ('#2f7f35', '#7cc24a'), n=5, joint=sway(1.2, 1.2))
    for i in range(3): m.ball(0.08, (0.2 + 0.1 * math.cos(i * 2.1), 1.42, 0.1 * math.sin(i * 2.1)), '#7a4f2a')
    return m
def rock(name='rock', c=('#77716c', '#aaa39a'), seed=2, flat=0.7):
    m = Model(name); m.ball((0.5, 0.5 * flat, 0.42), (0, 0.5 * flat * 0.6, 0), c, lumps=0.3, seed=seed); m.ball((0.24, 0.18, 0.22), (0.42, 0.1, 0.16), c, lumps=0.3, seed=seed + 1); return m
def grass(name='grass', c=('#4a9a3a', '#a4d85c')):
    m = Model(name, ao=0.3)
    for i in range(7): a = i * 2.4; x, z = 0.1 * math.cos(a), 0.1 * math.sin(a); m.cyl(0.03, 0.3 + 0.08 * (i % 3), (x, 0, z), c, top=0.002, n=4, bevel=0, r=(math.sin(a) * 22, 0, -math.cos(a) * 22), joint=sway(2))
    return m
def flower(name='flower', c='#ff7aa8', mid='#ffd24a'):
    m = Model(name, ao=0.4)
    for j, (x, z, h) in enumerate(((0, 0, 0.5), (0.2, 0.1, 0.36), (-0.17, 0.13, 0.4))):
        m.cyl(0.02, h, (x, 0, z), '#4a9a3a', n=5, bevel=0, joint=sway(1.5))
        for i in range(6): a = i * math.pi / 3; m.ball((0.075, 0.03, 0.055), (x + 0.085 * math.cos(a), h, z + 0.085 * math.sin(a)), c, n=1, r=(0, -math.degrees(a), 0), joint=sway(1.5))
        m.ball(0.05, (x, h + 0.02, z), mid, n=1, joint=sway(1.5))
    for a in (0.5, 2.5, 4.4): m.ball((0.12, 0.02, 0.05), (0.1 * math.cos(a), 0.1, 0.1 * math.sin(a)), '#58ab45', r=(0, -math.degrees(a), 20), joint=sway(1))
    return m
def cloud(name='cloud'):
    m = Model(name, ground=False, ao=0.5)
    m.blob([((0, 0, 0), (0.62, 0.34, 0.4), '#ffffff'), ((0.5, -0.06, 0.05), (0.42, 0.25, 0.3), '#ffffff'), ((-0.5, -0.05, 0), (0.42, 0.26, 0.32), '#ffffff'), ((0.14, 0.2, 0), (0.4, 0.34, 0.34), '#ffffff')], voxel=0.07, ratio=0.55); return m
def bit(): m = Model('bit', ground=False, ao=0); m.box((0.1, 0.1, 0.1), (0, -0.05, 0), '#ffffff', bevel=0.02); return m
def slab():
    m = Model('slab', ground=False, ao=0); m.box((1, 1, 1), (0, -1, 0), '#ffffff', bevel=0); return m
def disc():
    m = Model('disc', ground=False, ao=0); m.cyl(1, 1, (0, -1, 0), '#ffffff', n=48, bevel=0.04); return m
def star(name='star', c='#ffd24a'):
    m = Model(name, ground=False, ao=0.3); p = [(math.sin(i * math.pi / 5) * (0.5 if i % 2 == 0 else 0.23), math.cos(i * math.pi / 5) * (0.5 if i % 2 == 0 else 0.23)) for i in range(10)]
    m.poly(p[::-1], 0.16, (0, 0, 0), c, bevel=0.04, mat=SHINY); return m
def lamp(name='lamp', c='#33413c', light='#ffdf9a'):
    m = Model(name); m.cyl(0.1, 0.1, (0, 0, 0), c, n=10); m.cyl(0.04, 1.3, (0, 0.05, 0), c, n=8); m.ball(0.15, (0, 1.42, 0), light, mat=WINDOW); m.cyl(0.17, 0.08, (0, 1.53, 0), c, top=0.04, n=10); return m
