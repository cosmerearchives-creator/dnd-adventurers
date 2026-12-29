"""Seamless ground pictures, shaded from a height map and lit from the upper left like the 3D sprites.
Run with a Python that has numpy and Pillow; writes game/art3d/ground_*.png."""
import math, os
import numpy as np
from PIL import Image

N = 512
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'art3d')
rng = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)


def noise(scale):
    """Smooth noise in -1..1 that wraps round; `scale` is roughly the size of a blob in pixels."""
    f = np.fft.fftfreq(N)
    r2 = f[None, :]**2 + f[:, None]**2
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-r2 * (scale*2.2)**2)).real
    return (a / (np.abs(a).max() + 1e-9)).astype(np.float32)


def near(cx, cy):
    """Offsets from a point, the short way round the tile."""
    return (X - cx + N/2) % N - N/2, (Y - cy + N/2) % N - N/2


def mix(a, b, t):
    return a + (np.array(b, np.float32) - a) * t[..., None]


def light(col, h, strength=1.0):
    global last_h
    last_h = h
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2
    nz = 1.0 / np.sqrt(gx*gx + gy*gy + 1)
    nx, ny = -gx*nz, -gy*nz
    L = np.array((-0.45, -0.6, 0.66)); L /= np.linalg.norm(L)
    lit = nx*L[0] + ny*L[1] + nz*L[2]
    shine = np.clip(lit, 0, 1)**14 - L[2]**14
    k = 1 + (lit - L[2]) * 0.9 * strength
    return col * k[..., None] + (shine * 34 * strength)[..., None]


def voronoi(n):
    """Cells that wrap round: distance to the nearest edge, and which cell each pixel is in."""
    side = int(math.sqrt(n))
    pts = [((i + rng.uniform(.15, .85))*N/side, (j + rng.uniform(.15, .85))*N/side) for j in range(side) for i in range(side)]
    wx, wy = X + noise(14)*9, Y + noise(14)*9
    d1 = np.full((N, N), 1e9, np.float32); d2 = d1.copy(); who = np.zeros((N, N), int)
    for i, (px, py) in enumerate(pts):
        d = np.hypot((wx - px + N/2) % N - N/2, (wy - py + N/2) % N - N/2)
        won = d < d1
        d2 = np.where(won, d1, np.minimum(d2, d))
        who = np.where(won, i, who)
        d1 = np.where(won, d, d1)
    return d2 - d1, who, len(pts)


last_h = None


def save(name, col):
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name + '.png'))


def lump(col, h, cx, cy, rx, ry, a, rise, tone, rib=False):
    """A pebble or a fallen leaf lying on the ground, with a soft shadow below and to the right."""
    dx, dy = near(cx + rx*.3, cy + ry*.45)
    u, v = dx*math.cos(a) + dy*math.sin(a), -dx*math.sin(a) + dy*math.cos(a)
    col *= (1 - 0.28*np.clip(1.25 - np.sqrt((u/rx)**2 + (v/ry)**2), 0, 1))[..., None]
    dx, dy = near(cx, cy)
    u, v = dx*math.cos(a) + dy*math.sin(a), -dx*math.sin(a) + dy*math.cos(a)
    d = (u/rx)**2 + (np.abs(v)/ry)**2
    if rib:  # pointed at both ends
        d = (u/rx)**2 + np.abs(v)/(ry*np.clip(1 - (u/rx)**2, 0.02, 1))
    inside = np.clip((1 - d)*min(rx, ry)/2.0, 0, 1)
    dome = np.sqrt(np.clip(1 - d, 0, 1))
    if rib:
        dome = dome - 0.35*np.clip(1 - np.abs(v)/1.6, 0, 1)*(d < 1)
    col = mix(col, tone, inside)
    return col, np.maximum(h, inside*(h + dome*rise))


def grove():
    col = np.zeros((N, N, 3), np.float32) + (66, 82, 50)
    col = mix(col, (84, 74, 50), np.clip(noise(46)*1.7, 0, 1))        # bare soil
    col = mix(col, (78, 104, 54), np.clip(noise(30)*1.9 - .1, 0, 1))  # moss
    h = noise(24)*5 + noise(6)*1.3 + noise(2.0)*0.8
    col *= (1 + noise(2.5)*0.09 + noise(9)*0.06)[..., None]
    for _ in range(170):  # leaf litter
        tone = [(92, 120, 56), (112, 108, 54), (66, 94, 50), (116, 88, 50)][rng.integers(4)]
        L = rng.uniform(8, 15)
        col, h = lump(col, h, rng.uniform(0, N), rng.uniform(0, N), L, L*0.46, rng.uniform(0, 6.3), 2.2, tone, True)
    for _ in range(46):  # pebbles
        r = rng.uniform(3, 8)
        col, h = lump(col, h, rng.uniform(0, N), rng.uniform(0, N), r, r*rng.uniform(.7, 1), rng.uniform(0, 3), r*0.8, (112, 112, 98))
    save('ground_grove', light(col, h, 0.8))


def around_grove():
    col = np.zeros((N, N, 3), np.float32) + (13, 30, 26)
    col *= (1 + noise(30)*0.3)[..., None]
    h = noise(20)*4
    for layer, (count, tone, size) in enumerate([(240, (19, 45, 34), 30), (150, (30, 66, 42), 34), (70, (46, 92, 48), 36)]):
        for _ in range(count):
            L = rng.uniform(size*.7, size*1.15)
            jit = rng.uniform(.85, 1.15)
            col, h = lump(col, h, rng.uniform(0, N), rng.uniform(0, N), L, L*0.42, rng.uniform(0, 6.3), 5.0, tuple(v*jit for v in tone), True)
    save('ground_grove_around', light(col, h, 0.75))


def lava_floor():
    edge, who, n = voronoi(36)
    col = np.zeros((N, N, 3), np.float32)
    tones = np.array([(94, 74, 76), (86, 68, 72), (102, 82, 80), (90, 70, 68)], np.float32)
    col += tones[rng.integers(0, 4, n)][who]
    slab = np.clip(edge/11.0, 0, 1)
    h = np.sqrt(slab)*7 + noise(16)*4 + noise(5)*1.6 + noise(1.8)*0.8
    col *= (1 + noise(3)*0.09 + noise(20)*0.08)[..., None]
    crack = np.clip(1 - edge/4.0, 0, 1)
    col = mix(col, (44, 28, 30), crack)
    # How far down each spot looks, for the sunk-crack effect (white is the top), at twice the size so
    # that the cracks stay sharp close up.
    def twice(a):
        return np.asarray(Image.fromarray(a.astype(np.float32)).resize((N*2, N*2), Image.BICUBIC))
    deep = np.sqrt(np.clip(twice(edge)/11.0, 0, 1))*0.8 + np.clip(twice(h - np.sqrt(slab)*7)/6.0, -1, 1)*0.2
    Image.fromarray((np.clip(deep, 0, 1)*255).astype(np.uint8)).save(os.path.join(OUT, 'ground_lava_deep.png'))
    col = light(col, h, 0.85)
    col = mix(col, (168, 70, 34), crack*np.clip(noise(40)*2.2 - .5, 0, 1)*0.8)  # embers in a few cracks
    save('ground_lava', col)


def lava_sea():
    edge, who, n = voronoi(30)
    flow = noise(36)
    col = np.zeros((N, N, 3), np.float32) + (150, 40, 14)
    col = mix(col, (232, 100, 22), np.clip(flow*1.6 + .2, 0, 1))
    crust = np.clip((edge - 9 - noise(10)*9)/6.0, 0, 1)*np.clip(.75 + noise(50)*1.4, 0, 1)
    glow = np.clip(1 - np.abs(edge - 7)/13.0, 0, 1)
    col = mix(col, (255, 184, 56), glow*np.clip(.55 + flow, 0, 1)*0.75)
    rock = np.zeros((N, N, 3), np.float32) + (70, 27, 22)
    rock *= (1 + noise(3)*0.14 + noise(14)*0.16)[..., None]
    h = crust*7 + noise(8)*2.5*crust + noise(2.5)*0.8
    lit = light(mix(col, (0, 0, 0), crust*0) , h*0, 0)
    rock = light(rock, h, 0.9)
    save('ground_lava_sea', lit + (rock - lit)*crust[..., None])


for make in (grove, around_grove, lava_floor, lava_sea):
    make()


def surface(name, h, depth):
    """A normal map from a height map, for ground that is lit in 3D."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1))/2*depth
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))/2*depth
    n = np.dstack((-gx, gy, np.ones_like(h)))
    n /= np.linalg.norm(n, axis=2)[..., None]
    save(name, n*127.5 + 127.5)


# The unlit colour and the bumps of the grove floor, for the 3D test.
_keep, light_real = save, light
heights = {}
light = lambda col, h, strength=1.0: (heights.__setitem__('h', h), col)[1]
save = lambda name, col: _keep('../models/albedo_' + name, col)
rng = np.random.default_rng(11)
grove()
save = _keep
surface('../models/normal_ground_grove', heights['h'], 1.0)
light = light_real  # the floors below are lit like the first ones


# ---------- the other themes' floors, in the colours the game gives them ----------
def soil(base, spots, stones, seed):
    global rng
    rng = np.random.default_rng(seed)
    col = np.zeros((N, N, 3), np.float32) + base
    col = mix(col, spots, np.clip(noise(40)*1.7, 0, 1))
    h = noise(26)*1.2 + noise(7)*0.6 + noise(2.0)*0.5
    col *= (1 + noise(2.5)*0.08 + noise(10)*0.06)[..., None]
    for _ in range(stones):
        r = rng.uniform(2.5, 9)
        jit = rng.uniform(.9, 1.2)
        col, h = lump(col, h, rng.uniform(0, N), rng.uniform(0, N), r, r*rng.uniform(.65, 1), rng.uniform(0, 3), r*0.8, tuple(v*jit for v in spots))
    return light(col, h, 0.8)


def slabs(base, gap, cells, seed):
    global rng
    rng = np.random.default_rng(seed)
    edge, who, n = voronoi(cells)
    col = np.zeros((N, N, 3), np.float32) + base
    col *= (rng.uniform(.9, 1.1, n)[who])[..., None]
    h = np.sqrt(np.clip(edge/12.0, 0, 1))*6 + noise(18)*4 + noise(4)*1.2
    col *= (1 + noise(3)*0.07 + noise(22)*0.08)[..., None]
    col = mix(col, gap, np.clip(1 - edge/3.5, 0, 1))
    return light(col, h, 0.8)


def plates(base, gap, glow, seed):
    """Square metal plates with rivets."""
    global rng
    rng = np.random.default_rng(seed)
    side = N//4
    col = np.zeros((N, N, 3), np.float32) + base
    ex = np.minimum(X % side, side - X % side); ey = np.minimum(Y % side, side - Y % side)
    edge = np.minimum(ex, ey)
    col *= (rng.uniform(.93, 1.07, 16)[(Y//side).astype(int)*4 + (X//side).astype(int)])[..., None]
    h = np.clip(edge/7.0, 0, 1)*4 + noise(3)*0.3
    for i in range(4):
        for j in range(4):
            for dx in (16, side - 16):
                for dy in (16, side - 16):
                    px, py = near(i*side + dx, j*side + dy)
                    h += np.sqrt(np.clip(1 - (px*px + py*py)/36.0, 0, 1))*3.5
    col *= (1 + noise(2)*0.05 + noise(30)*0.07)[..., None]
    col = mix(col, gap, np.clip(1 - edge/3.0, 0, 1))
    col = light(col, h, 0.9)
    return mix(col, glow, np.clip(1 - edge/1.6, 0, 1)*np.clip(noise(60)*3 - .9, 0, 1))


def woven(base, thread, seed):
    """Silk laid criss-cross."""
    global rng
    rng = np.random.default_rng(seed)
    col = np.zeros((N, N, 3), np.float32) + base
    col *= (1 + noise(40)*0.1 + noise(3)*0.04)[..., None]
    h = noise(30)*3
    for _ in range(110):
        px, py, a, L = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, 3.15), rng.uniform(40, 130)
        dx, dy = near(px, py)
        u, v = dx*math.cos(a) + dy*math.sin(a), -dx*math.sin(a) + dy*math.cos(a)
        line = np.clip(1.6 - np.abs(v + noise_wave[..., 0]*3), 0, 1)*np.clip((L - np.abs(u))/20, 0, 1)
        col = mix(col, thread, line*rng.uniform(.18, .4))
        h += line*1.2
    return light(col, h, 0.7)


rng = np.random.default_rng(5)
noise_wave = np.dstack((noise(30),))
save('ground_earth', soil((108, 85, 64), (90, 68, 48), 90, 21))
save('ground_charge', soil((118, 94, 66), (138, 112, 78), 60, 22))
save('ground_trap', plates((66, 72, 96), (26, 30, 46), (120, 220, 255), 23))
save('ground_sky', slabs((112, 126, 152), (70, 80, 108), 25, 24))
save('ground_silk', woven((84, 80, 104), (196, 194, 220), 25))


def rippled(base, pale, seed):
    """Wet sand: ripples running one way, shell grit and pebbles."""
    global rng
    rng = np.random.default_rng(seed)
    col = np.zeros((N, N, 3), np.float32) + base
    col = mix(col, pale, np.clip(noise(44)*1.8, 0, 1))
    wave = np.sin((Y + noise(34)*46 + noise(12)*10)*2*math.pi*13/N)
    h = wave*1.0*np.clip(.7 + noise(60)*1.2, 0, 1) + noise(22)*0.8 + noise(1.8)*0.5
    col *= (1 + noise(1.6)*0.09 + noise(12)*0.04)[..., None]
    for _ in range(120):
        r = rng.uniform(1.8, 5.5)
        tone = [(236, 214, 176), (172, 134, 98), (214, 150, 126)][rng.integers(3)]
        col, h = lump(col, h, rng.uniform(0, N), rng.uniform(0, N), r, r*rng.uniform(.55, .95), rng.uniform(0, 3), r*0.7, tone)
    return light(col, h, 0.75)


def comb(base, rim, seed):
    """Paper comb: rows of six-sided cells."""
    global rng
    rng = np.random.default_rng(seed)
    across, down = 8, 10  # an even number of rows, so that it wraps
    w, v = N/across, N/down
    d1 = np.full((N, N), 1e9, np.float32); d2 = d1.copy(); who = np.zeros((N, N), int)
    wx, wy = X + noise(12)*3, Y + noise(12)*3
    for j in range(down):
        for i in range(across):
            px, py = (i + .5*(j % 2))*w, j*v
            d = np.hypot((wx - px + N/2) % N - N/2, (wy - py + N/2) % N - N/2)
            won = d < d1
            d2 = np.where(won, d1, np.minimum(d2, d))
            who = np.where(won, j*across + i, who)
            d1 = np.where(won, d, d1)
    edge = d2 - d1
    col = np.zeros((N, N, 3), np.float32) + base
    col *= (rng.uniform(.9, 1.1, across*down)[who])[..., None]
    wall = np.clip(1 - edge/9.0, 0, 1)
    h = wall*2.4 + noise(20)*0.8 + noise(3)*0.4
    col *= (1 + noise(3)*0.07 + noise(26)*0.08)[..., None]
    col = mix(col, rim, np.clip(wall*1.6, 0, 1)*0.8)
    return light(col, h, 0.85)


def pond(base, moss, seed):
    """Wet night-time stones with moss between them that glows here and there."""
    global rng
    rng = np.random.default_rng(seed)
    edge, who, n = voronoi(49)
    col = np.zeros((N, N, 3), np.float32) + base
    col *= (rng.uniform(.86, 1.14, n)[who])[..., None]
    h = np.sqrt(np.clip(edge/16.0, 0, 1))*6 + noise(20)*3 + noise(3)*0.8
    col *= (1 + noise(3)*0.07 + noise(24)*0.09)[..., None]
    gap = np.clip(1 - (edge - noise(16)*9)/8.0, 0, 1)
    col = mix(col, moss, gap)
    col = light(col, h, 0.85)
    for _ in range(46):
        px, py = near(rng.uniform(0, N), rng.uniform(0, N))
        d = np.hypot(px, py)
        col = mix(col, (170, 255, 214), np.clip(1 - d/rng.uniform(2.0, 3.6), 0, 1))
        col = mix(col, (90, 210, 180), np.clip(1 - d/11.0, 0, 1)*0.3)
    return col


save('ground_glow', pond((44, 78, 96), (30, 98, 80), 31))
save('ground_tide', rippled((196, 160, 114), (214, 182, 134), 32))
save('ground_swarm', soil((128, 80, 60), (100, 60, 46), 190, 33))
save('ground_venom', comb((132, 100, 68), (188, 152, 98), 34))


# ---------- how far down each spot lies, for the sunk-crack effect (white is the top) ----------
def depth_of(name, make):
    """Runs a floor's recipe again with the same seed and keeps its heights: the lowest goes black,
    the usual level three quarters white, and what stands proud of it lighter still."""
    make()
    lo, usual = np.percentile(last_h, 1), np.percentile(last_h, 60)
    deep = np.clip((last_h - lo)/(usual - lo + 1e-6)*0.75, 0, 1)
    Image.fromarray((deep*255).astype(np.uint8)).save(os.path.join(OUT, name + '_deep.png'))


real_save, save = save, lambda name, col: None
for name, make in (
        ('ground_earth', lambda: soil((108, 85, 64), (90, 68, 48), 90, 21)),
        ('ground_charge', lambda: soil((118, 94, 66), (138, 112, 78), 60, 22)),
        ('ground_trap', lambda: plates((66, 72, 96), (26, 30, 46), (120, 220, 255), 23)),
        ('ground_sky', lambda: slabs((112, 126, 152), (70, 80, 108), 25, 24)),
        ('ground_silk', lambda: woven((84, 80, 104), (196, 194, 220), 25)),
        ('ground_glow', lambda: pond((44, 78, 96), (30, 98, 80), 31)),
        ('ground_tide', lambda: rippled((196, 160, 114), (214, 182, 134), 32)),
        ('ground_swarm', lambda: soil((128, 80, 60), (100, 60, 46), 190, 33)),
        ('ground_venom', lambda: comb((132, 100, 68), (188, 152, 98), 34))):
    depth_of(name, make)
rng = np.random.default_rng(7)
grove, save = grove, lambda name, col: None
depth_of('ground_grove', grove)
save = real_save


# ---------- fine grain, shown close up where the floor picture runs out of pixels ----------
def grain(name, seed, flecks, size, long, rise, rough, lean=None):
    """Grey with 0.5 as no change: little raised flecks (long > 1 draws fibres or blades) on noise."""
    global rng
    rng = np.random.default_rng(seed)
    h = noise(3)*rough + noise(1.2)*rough*0.6 + noise(9)*rough
    tone = np.zeros((N, N), np.float32)
    for _ in range(flecks):
        r = rng.uniform(size*0.6, size*1.5)
        cx, cy = rng.uniform(0, N), rng.uniform(0, N)
        a = rng.uniform(0, 3.15) if lean is None else lean + rng.uniform(-.12, .12)
        reach = int(r*long) + 2
        ys = (np.arange(-reach, reach + 1) + int(cy)) % N
        xs = (np.arange(-reach, reach + 1) + int(cx)) % N
        v, u = np.mgrid[-reach:reach + 1, -reach:reach + 1].astype(np.float32)
        along, across = u*math.cos(a) + v*math.sin(a), -u*math.sin(a) + v*math.cos(a)
        dome = np.sqrt(np.clip(1 - (along/(r*long))**2 - (across/r)**2, 0, 1))
        patch = np.ix_(ys, xs)
        h[patch] += dome*rise
        tone[patch] += (dome > 0)*rng.uniform(-0.1, 0.1)
    col = np.zeros((N, N, 3), np.float32) + 128
    col *= (1 + tone + noise(2)*0.06)[..., None]
    col = light(col, h, 0.9)
    grey = col[..., 0]
    Image.fromarray(np.clip(grey - grey.mean() + 128, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name + '.png'))


grain('grain_stone', 41, 700, 3.0, 1.3, 1.6, 1.1)
grain('grain_soil', 42, 1500, 3.4, 1.2, 2.4, 0.8)
grain('grain_sand', 43, 5000, 1.8, 1.2, 1.3, 0.5)
grain('grain_metal', 44, 500, 0.8, 22.0, 0.5, 0.15, 0.2)
grain('grain_fibre', 45, 900, 1.1, 14.0, 0.9, 0.35)
grain('grain_moss', 46, 1400, 2.2, 3.6, 1.8, 0.6)
