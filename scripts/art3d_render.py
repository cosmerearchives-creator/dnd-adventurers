"""Renders the generated 3D pieces to top-down layers, one per game part, in drawing units.
Run: blender -b -P scripts/art3d_render.py -- <out dir>, then python scripts/art3d_pack.py <out dir>.
Needs the source models on this PC (DATA)."""
import bpy, math, os, re, sys
from mathutils import Vector
DATA = 'F:/Local3D/Hunyuan3D-2/phone_app/data/'
FIXED = 'F:/Local3D/Output/bosses2/fixed/'
REF = 'D:/Cinder Circle-creatures/design/model-reference/'
OUT = sys.argv[sys.argv.index('--') + 1].rstrip('/') + '/'
BUGS = ['ant','beetle','cicada','crab','dragonfly','firefly','mantis','moth','pillbug','spider','wasp']
NAME = {b: b.title() for b in BUGS}; NAME['pillbug'] = 'Pill Bug'

# ---------- layout from the game's art (game coordinates: y down) ----------
def shapes(bug, slot):
    path = REF + bug + '/' + slot + '.svg'
    out = []
    if not os.path.exists(path): return out
    for line in open(path):
        m = re.match(r'\s*<(polyline|polygon) points="([^"]*)"', line)
        if m: out.append([tuple(map(float, p.split(','))) for p in m.group(2).split()]); continue
        m = re.match(r'\s*<(circle|ellipse) cx="([^"]*)" cy="([^"]*)" (?:r="([^"]*)"|rx="([^"]*)" ry="([^"]*)")', line)
        if m:
            x, y = float(m.group(2)), float(m.group(3))
            rx = float(m.group(4) or m.group(5)); ry = float(m.group(4) or m.group(6))
            out.append([(x-rx, y-ry), (x+rx, y+ry)])
    return out

def box(pts):
    xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
    return (min(xs), min(ys), max(xs), max(ys))

# ---------- models ----------
cache = {}
def load(folder):
    """Returns (verts as (u, up, depth), mesh) or None when it is not generated yet."""
    if folder in cache: return cache[folder]
    path = DATA + folder + '/model.glb'
    if os.path.exists(FIXED + folder + ' fixed.glb'): path = FIXED + folder + ' fixed.glb'  # redone by hand
    if not os.path.exists(path): cache[folder] = None; return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    for o in meshes:
        m = o.matrix_world.copy(); o.parent = None; o.data.transform(m); o.matrix_world.identity()
    bpy.ops.object.select_all(action='DESELECT')
    for o in meshes: o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1: bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    mesh = obj.data
    bpy.data.objects.remove(obj)
    for e in new:
        try:
            if e.type != 'MESH': bpy.data.objects.remove(e)
        except ReferenceError: pass
    v = [(c.co.x, c.co.z, -c.co.y) for c in mesh.vertices]
    if folder == 'Slag Stag - Jaw':  # generated side-on: turn it to face up
        v = [(-c.co.y, c.co.z, -c.co.x) for c in mesh.vertices]
    if folder in ('Chest - Box', 'Nectar Well - Bowl', 'Pitcher - Lid', 'Sundew - Pad', 'Spore Mite - Cap'):  # generated lying flat: look down on it
        v = [(c.co.x, c.co.y, c.co.z) for c in mesh.vertices]
    if folder == 'Island That Walks - Island':  # look down on it at a slant, so the chest shows under the palms
        ct, st = math.cos(math.radians(40)), math.sin(math.radians(40))
        v = [(c.co.x, c.co.y*ct + c.co.z*st, c.co.z*ct - c.co.y*st) for c in mesh.vertices]
    cache[folder] = (v, mesh)
    return cache[folder]

def place(folder, fn, height, mirror_x=False, flipped=False):
    """fn maps picture (u, up) to (game x, game y, scale)."""
    got = load(folder)
    if got is None: missing.add(folder); return
    v, mesh = got
    me = mesh.copy()
    d = sorted(p[2] for p in v); mid = d[len(d)//2]
    for i, p in enumerate(v):
        gx, gy, k = fn(p[0], p[1])
        if mirror_x: gx = -gx
        me.vertices[i].co = (gx, -gy, (p[2]-mid)*k + height)
    if flipped != mirror_x: me.flip_normals()
    me.update()
    o = bpy.data.objects.new(folder, me); bpy.context.scene.collection.objects.link(o)

def fit_box(folder, b, height, grow=1.0, mirror_x=False, hflip=False):
    got = load(folder)
    if got is None: missing.add(folder); return
    u0, v0, u1, v1 = box([(p[0], p[1]) for p in got[0]])
    k = math.sqrt((b[2]-b[0])/(u1-u0) * (b[3]-b[1])/(v1-v0)) * grow
    cx, cy = (b[0]+b[2])/2, (b[1]+b[3])/2
    s = -1 if hflip else 1
    place(folder, lambda u, v: (cx+s*(u-(u0+u1)/2)*k, cy-(v-(v0+v1)/2)*k, k), height, mirror_x, hflip)

def wing_pair(folder, b, height, grow=1.05):
    """The one orientation for every wing: as generated on the left, its mirror image on the right."""
    for mir in (False, True):
        fit_box(folder, b, height, grow, mir, True)

def side(a, b, p):
    return (b[0]-a[0])*(p[1]-a[1]) - (b[1]-a[1])*(p[0]-a[0])

def fit_joint(folder, mj, mt, root, tip, bulge, height, mirror_x=False, thick=1.0):
    """Map the model's joint -> root and tip -> tip (game coords), reflecting to keep the bend on the right side."""
    pts = [(p[0], p[1]) for p in load(folder)[0]]
    cen = (sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts))
    T = (tip[0], -tip[1]); R = (root[0], -root[1]); B = (bulge[0], -bulge[1])
    flip = (side(mj, mt, cen) > 0) != (side(R, T, B) > 0)
    mv = (mt[0]-mj[0], mt[1]-mj[1]); tv = (T[0]-R[0], T[1]-R[1])
    k = math.hypot(*tv)/math.hypot(*mv)
    am, at = math.atan2(mv[1], mv[0]), math.atan2(tv[1], tv[0])
    def fn(u, v):
        du, dv = u-mj[0], v-mj[1]
        r = math.hypot(du, dv); a = math.atan2(dv, du) - am
        if flip: a = -a
        return (R[0]+math.cos(at+a)*r*k, -(R[1]+math.sin(at+a)*r*k), k*thick)
    place(folder, fn, height, mirror_x, flip)

def ends_claw(folder):
    pts = [(p[0], p[1]) for p in load(folder)[0]]
    lo = min(p[1] for p in pts); hi = max(p[1] for p in pts)
    low = [p for p in pts if p[1] < lo+(hi-lo)*0.07]
    j = (sum(p[0] for p in low)/len(low), sum(p[1] for p in low)/len(low))
    t = max(pts, key=lambda p: (p[0]-j[0])**2+(p[1]-j[1])**2)
    return j, t

def ends_leg(folder):
    pts = [(p[0], p[1]) for p in load(folder)[0]]
    ext = []
    for i in range(36):
        a = i*math.pi/18
        ext.append(max(pts, key=lambda p: p[0]*math.cos(a)+p[1]*math.sin(a)))
    a, b = max(((p, q) for p in ext for q in ext), key=lambda pq: math.dist(*pq))
    L = math.dist(a, b)
    def thick(e):
        near = [p for p in pts if math.dist(p, e) < L*0.12]
        cx = sum(p[0] for p in near)/len(near); cy = sum(p[1] for p in near)/len(near)
        return sum(math.dist(p, (cx, cy)) for p in near)/len(near)
    return (a, b) if thick(a) > thick(b) else (b, a)

def claws(folder_r, folder_l, root, tip, height=10):
    for folder, mir in ((folder_r, False), (folder_l, True)):
        if SIDE[0] is not None and mir != SIDE[0]: continue
        if load(folder) is None: missing.add(folder); continue
        j, t = ends_claw(folder)
        fit_joint(folder, j, t, root, tip, (root[0]+20, (root[1]+tip[1])/2), height, mir)

def legs(folder_for, lines, height=0):
    right = [l for l in lines if l[0][0] > 0]
    for i, l in enumerate(right):
        folder = folder_for(i, len(right))
        if load(folder) is None: missing.add(folder); continue
        j, t = ends_leg(folder)
        for mir in (False, True):
            fit_joint(folder, j, t, l[0], l[-1], l[1], height, mir, 0.9)

def wings(folder, polys, root_at, height):
    """polys: the right-hand wing outline; root_at: which end of the picture joins the body."""
    if load(folder) is None: missing.add(folder); return
    pts = [(p[0], p[1]) for p in load(folder)[0]]
    u0, v0, u1, v1 = box(pts); um, vm = (u0+u1)/2, (v0+v1)/2
    j, t = {'bottom': ((um, v0), (um, v1)), 'right': ((u1, vm), (u0, vm))}[root_at]
    root = min(polys, key=lambda p: abs(p[0])+abs(p[1])*0.3)
    tip = max(polys, key=lambda p: math.dist(p, root))
    cen = (sum(p[0] for p in polys)/len(polys), sum(p[1] for p in polys)/len(polys))
    for mir in (False, True):
        fit_joint(folder, j, t, root, tip, cen, height, mir, 0.6)

SIDE = [None]
POSE = [False]  # monsters winding up

# ---------- the bugs ----------
def part(bug, slot):
    n = NAME[bug]
    if slot == 'body':
        fit_box(n+' - Thorax', (-19, -23, 19, 31), 18)
    elif slot == 'head':
        pts = [p for s in shapes(bug, 'head') for p in s]
        fit_box(n+' - Head', box(pts), 27)
    elif slot == 'claws':
        poly = shapes(bug, 'claw_right')[0]
        root = ((poly[0][0]+poly[-1][0])/2, (poly[0][1]+poly[-1][1])/2)
        tip = max(poly, key=lambda p: math.dist(p, root))
        if bug == 'pillbug':  # drawn as an arm and a round knob, not one outline
            root, tip = (13, -9), (37, -48)
        if bug == 'mantis': claws('Mantis - Right Claw', 'Mantis - Left Claw', root, (tip[0]+6, tip[1]-8))
        elif bug == 'pillbug': claws('Pill Bug - Right Claw', 'Pill Bug - Left Claw', root, tip)
        elif bug == 'spider': claws('Spider - Right Claw', 'Spider - Left Claw', root, tip)
        else: claws(n+' - Claw', n+' - Claw', root, tip)
    elif slot == 'gland':
        s = shapes(bug, 'back_gland')
        if s:
            c = max(s, key=lambda p: (box(p)[2]-box(p)[0])*(box(p)[3]-box(p)[1]))
            folder = n+' - Back Gland'
            fit_box(folder, box(c), 34, 1.1)
    elif slot == 'legs':
        if bug == 'dragonfly':
            legs(lambda i, c: 'Dragonfly - Leg', shapes('cicada', 'legs'))
            polys = [s for s in shapes(bug, 'legs') if len(s) > 4 and s[0][0] > 0]
            wing_pair('Dragonfly - Fore Wing', box(polys[0]), 30)
            wing_pair('Dragonfly - Hind Wing', box(polys[1]), 29)
        elif bug == 'mantis':
            legs(lambda i, c: 'Mantis - Middle Leg Right' if i < c/2 else 'Mantis - Rear Leg Right', shapes(bug, 'legs'))
        elif bug == 'pillbug':
            legs(lambda i, c: 'Pill Bug - Leg Left', shapes(bug, 'legs'))
        else:
            legs(lambda i, c: n+' - Leg', shapes(bug, 'legs'))
    elif slot == 'abdomen':
        sh = shapes(bug, 'abdomen')
        if bug in ('ant', 'crab', 'spider', 'pillbug'):
            fit_box(n+(' - Abdomen'), box(sh[0]), 8, 1.08)
        elif bug == 'dragonfly':
            fit_box('Dragonfly - Tail', (-12, 20, 12, 74), 8)
        elif bug == 'mantis':
            fit_box('Mantis - Wings', box([p for s in sh for p in s]), 29)
        else:
            folder = 'Beetle - Elytron' if bug == 'beetle' else n+' - Wing'
            right = [s for s in sh if len(s) > 4 and min(p[0] for p in s) > 0][0] if bug != 'beetle' else [s for s in sh if len(s) > 4 and sum(p[0] for p in s) > 0][0]
            wing_pair(folder, box(right), 8 if bug == 'moth' else 29)

SLOTS = ['legs', 'abdomen', 'claws', 'body', 'gland', 'head']

# ---------- the Arena enemies (positions read from bugs.gd) ----------
def enemy(kind, layer):
    L = {'imp': [[(10,-4),(22,-12),(26,-22)], [(11,3),(24,4),(29,12)], [(9,10),(18,18),(20,29)]],
         'spitter': [[(12,-6),(23,-10),(26,-20)], [(13,4),(26,6),(29,16)], [(10,12),(18,22),(18,31)]],
         'brute': [[(14,-8),(27,-14),(31,-26)], [(15,4),(30,5),(34,16)], [(13,14),(25,22),(27,33)]],
         'warden': [[(13,-5),(27,-13),(33,-22)], [(14,2),(30,0),(37,7)], [(14,9),(29,13),(34,23)], [(11,15),(22,24),(23,34)]]}[kind]
    n = {'imp': 'Cinder Tick', 'spitter': 'Bile Bug', 'brute': 'Slag Stag', 'warden': 'Magma Scorpion'}[kind]
    if layer == 'legs':
        leg = 'Slag Stag - Leg' if kind == 'warden' else n+' - Leg'  # the Scorpion borrows the Stag's
        legs(lambda i, c: leg, L + [[(-x, y) for x, y in l] for l in L])
        return
    fit_box(n+' - Body', {'imp': (-15,-24,15,21), 'spitter': (-18,-27,18,31), 'brute': (-18,-25,18,30), 'warden': (-15,-21,15,20)}[kind], 18)
    spread = (0.55 if kind == 'brute' else 0.5) if POSE[0] else 0.0
    def swung(p, pivot, s):
        c, sn = math.cos(spread*s), math.sin(spread*s)
        x, y = p[0]-pivot[0], p[1]-pivot[1]
        return (pivot[0]+x*c-y*sn, pivot[1]+x*sn+y*c)
    if kind in ('brute', 'warden'):
        folder, root, tip, pivot = ((n+' - Jaw', (7,-19), (5,-49), (7,-17)) if kind == 'brute'
                                    else (n+' - Claw', (10,-10), (22,-46), (10,-10)))
        claws(folder, folder, swung(root, pivot, 1), swung(tip, pivot, 1), 14)
    if kind == 'warden':
        f = n+' - Tail'
        j, t = ends_leg(f)
        if j[0] > t[0]: j, t = t, j
        if POSE[0]: fit_joint(f, j, t, (0,17), (6,-20), (30,4), 30)
        else: fit_joint(f, j, t, (0,17), (16,44), (14,20), 30)

def scene():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 16
    sc.render.threads_mode = 'FIXED'; sc.render.threads = 8; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.8,0.8,0.85,1); bg.inputs[1].default_value = 0.75
    sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 1.6
    so = bpy.data.objects.new('s', sun); sc.collection.objects.link(so); so.rotation_euler = (math.radians(-35), math.radians(-25), 0)
    sc.render.film_transparent = True
    cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; co = bpy.data.objects.new('c', cam)
    sc.collection.objects.link(co); sc.camera = co
    co.location = (0, 0, 800); cam.clip_end = 2000; cam.ortho_scale = 184
    sc.render.resolution_x = sc.render.resolution_y = 600


def shot(name):
    bpy.context.scene.render.filepath = OUT + name + '.png'
    bpy.ops.render.render(write_still=True)

ONLY = os.environ.get('ONLY', '')  # redo just the layers whose names start with this

def layer(key, recipe):
    if not key.startswith(ONLY):
        return
    cache.clear(); scene()
    cam = bpy.context.scene.camera.data
    cam.ortho_scale = 200  # drawing units across: 4 pixels to a unit
    bpy.context.scene.render.resolution_x = bpy.context.scene.render.resolution_y = 800
    recipe()
    if not bpy.context.scene.collection.objects or len([o for o in bpy.data.objects if o.type == 'MESH']) == 0:
        return
    shot(key.replace('/', '__'))

missing = set()
bpy.ops.wm.read_factory_settings(use_empty=True)
ELEMENTS = {'fire': 'moth', 'plasma': 'cicada', 'beetle': 'beetle', 'spider': 'spider', 'grass': 'mantis', 'firefly': 'firefly',
            'air': 'dragonfly', 'earth': 'pillbug', 'ant': 'ant', 'crab': 'crab', 'wasp': 'wasp'}

def one_side(bug, mirrored):
    SIDE[0] = mirrored; part(bug, 'claws'); SIDE[0] = None

for el, bug in ELEMENTS.items():
    layer(el+'/leg', lambda: part(bug, 'legs'))
    layer(el+'/pack', lambda: part(bug, 'abdomen'))
    layer(el+'/gun', lambda: one_side(bug, False))
    layer(el+'/melee', lambda: one_side(bug, True))
    layer(el+'/body', lambda: part(bug, 'body'))
    layer(el+'/can', lambda: part(bug, 'gland'))
    layer(el+'/head', lambda: part(bug, 'head'))
for kind in ['imp', 'spitter', 'brute', 'warden']:
    layer(kind+'/legs', lambda: enemy(kind, 'legs'))
    for pose in ['calm', 'ready']:
        POSE[0] = pose == 'ready'
        layer(kind+'/'+pose, lambda: enemy(kind, 'body'))
    POSE[0] = False

# ---------- the small wild creatures (critters.gd): whole animals, so each is only two or three quads ----------
def whole(bug, slots):
    for s in slots: part(bug, s)

for key, bug, slots in [('critter_ant/legs', 'ant', ['legs']), ('critter_ant/top', 'ant', ['abdomen', 'body', 'gland', 'head']),
                        ('critter_ant/jaws', 'ant', ['claws']), ('critter_wasp/legs', 'wasp', ['legs']),
                        ('critter_wasp/top', 'wasp', ['body', 'gland', 'claws', 'head']), ('critter_wasp/wings', 'wasp', ['abdomen']),
                        ('critter_spider/legs', 'spider', ['legs']), ('critter_spider/top', 'spider', ['abdomen', 'body', 'claws', 'head'])]:
    layer(key, lambda: whole(bug, slots))

# ---------- bosses built from the players' parts (positions from their boss scripts) ----------
def strut(folder, root, knee, tip, height=0, thick=0.9):
    j, t = ends_leg(folder)
    fit_joint(folder, j, t, root, tip, knee, height, False, thick)

def petal(a, b, height):
    f = 'Mantis - Back Gland'
    u0, v0, u1, v1 = box([(p[0], p[1]) for p in load(f)[0]])
    um = (u0+u1)/2
    fit_joint(f, (um, v0), (um, v1), a, b, (a[0]+9, a[1]), height, False, 0.6)

def scythe(elbow, tip):
    f = 'Mantis - Right Claw'
    j, t = ends_claw(f)
    fit_joint(f, j, t, (6, -24), tip, elbow, 10)

def orchid_leg(k):
    knee = (33, -6 if k == 0 else 17)
    strut('Mantis - Middle Leg Right' if k == 0 else 'Mantis - Rear Leg Right',
          (7, 2 + k*8), knee, (50, -20 if k == 0 else 44))
    at = (knee[0]*0.78, knee[1])
    petal((at[0]-12, at[1] + (4 if k == 0 else -6)), (at[0]+15, at[1] + (-6 if k == 0 else 9)), 8)

BOSS = {
    'orchid/leg0': lambda: orchid_leg(0), 'orchid/leg1': lambda: orchid_leg(1),
    'orchid/abdomen': lambda: fit_box('Mantis - Wings', (-20, 2, 20, 58), 8, 1.05),
    'orchid/thorax': lambda: fit_box('Mantis - Thorax', (-12, -36, 12, 12), 18),
    'orchid/head': lambda: fit_box('Mantis - Head', (-20, -68, 20, -33), 30),
    'orchid/folded': lambda: scythe((27, -32), (15, -62)), 'orchid/held': lambda: scythe((30, -20), (46, -4)),
    'orchid/aim': lambda: scythe((38, -42), (47, -78)), 'orchid/lunge': lambda: scythe((17, -54), (13, -92)),
    'thunder/leg': lambda: [strut('Cicada - Leg', (14, -14+k*10), (32, -24+k*17), (40, -40+k*30)) for k in range(3)],
    'thunder/wing': lambda: fit_box('Cicada - Wing', (8, -19, 40, 67), 29, 1.0, False, True),
    'thunder/thorax': lambda: fit_box('Cicada - Thorax', (-24, -26, 24, 56), 18),
    'thunder/head': lambda: fit_box('Cicada - Head', (-31, -54, 31, -16), 30),
    'emperor/leg': lambda: [strut('Dragonfly - Leg', (8, -14+k*10), (21, -23+k*14), (27, -36+k*25)) for k in range(2)],
    'emperor/forewing': lambda: fit_box('Dragonfly - Fore Wing', (5, -34, 80, 0), 20, 1.0, False, True),
    'emperor/hindwing': lambda: fit_box('Dragonfly - Hind Wing', (5, -5, 72, 27), 19, 1.0, False, True),
    'emperor/tail': lambda: fit_box('Dragonfly - Tail', (-11, 6, 11, 82), 8),
    'emperor/thorax': lambda: fit_box('Dragonfly - Thorax', (-15, -25, 15, 17), 18),
    'emperor/head': lambda: fit_box('Dragonfly - Head', (-21, -47, 21, -17), 30),
}
for key, recipe in BOSS.items():
    layer(key, recipe)

# ---------- the Adventure creature kit (wildlife.gd): four bodies, a leg, a wing and each world's trim ----------
def along(folder, d):
    """The two ends of a piece along picture direction d: (base, tip)."""
    pts = [(p[0], p[1]) for p in load(folder)[0]]
    return (min(pts, key=lambda p: p[0]*d[0]+p[1]*d[1]), max(pts, key=lambda p: p[0]*d[0]+p[1]*d[1]))

def lay(folder, d, root, tip, height=30, thick=0.7):
    j, t = along(folder, d)
    mid = ((root[0]+tip[0])/2 + 6, (root[1]+tip[1])/2)
    fit_joint(folder, j, t, root, tip, mid, height, False, thick)

def oval(folder, d, at, half, angle, height=30):
    """Where Kit.Pen would have put an upright oval of this half length, turned by angle."""
    dx, dy = -math.sin(angle)*half, math.cos(angle)*half
    lay(folder, d, (at[0]+dx, at[1]+dy), (at[0]-dx, at[1]-dy), height)

KIT = {
    'kit/hunter': lambda: fit_box('Creature Kit - Hunter Body', (-23, -42, 23, 34), 18),
    'kit/shooter': lambda: fit_box('Creature Kit - Shooter Body', (-23, -46, 23, 34), 18),
    'kit/helper': lambda: fit_box('Creature Kit - Helper Body', (-31, -29, 31, 34), 18),
    'kit/heavy': lambda: fit_box('Creature Kit - Heavy Body', (-33, -42, 33, 34), 18),
    'kit/leg': lambda: strut('Creature Kit - Leg', (10, 0), (28, -7), (37, 6), 0, 1.0),
    'kit/wing': lambda: oval('Creature Kit - Wing', (-1, 0.6), (28, 8), 25, -0.85 - math.pi/2),
    'trim/leaf_tail': lambda: oval('Meadow - Leaf Tail', (1, -0.7), (17, 27), 15, -0.8),
    'trim/leaf_side': lambda: oval('Meadow - Leaf Side', (1, 1), (21, -6), 16, 0.54 + math.pi),
    'trim/ember': lambda: oval('Cinderlands - Ember Tip', (0, 1), (0, 29), 10, 0.0),
    'trim/rock': lambda: fit_box('Hollows - Rock Knob', (15, -18, 37, 4), 30),
    'trim/band': lambda: fit_box('Hollows - Stone Band', (-20, -6, 20, 6), 34),
    'trim/tail_vane': lambda: oval('Windshelf - Tail Vane', (-0.7, 1), (12, 29), 17, -0.35),
    'trim/side_vane': lambda: oval('Windshelf - Side Vane', (1, 0.5), (30, -8), 21, 1.19 + math.pi),
    'trim/zigzag': lambda: lay('Humming Yard - Zigzag Antenna', (1, 1), (12, -18), (34, -40)),
    'trim/spinneret': lambda: oval('Depths - Spinneret', (0, 1), (10, 32), 8, 0.5),
    'trim/feeler': lambda: lay('Depths - Feeler', (1, 1), (14, -12), (39, -38)),
    'trim/shell': lambda: fit_box('Reach - Shell Plate', (17, -27, 41, -7), 30),
    'trim/glow': lambda: fit_box('Fen - Glow Tail', (-17, 6, 17, 32), 30),
    'trim/lantern': lambda: lay('Fen - Lantern Stalk', (1, 1), (10, -16), (30, -40)),
    'trim/spur': lambda: oval('Stampede - Shoulder Spur', (-1, 0.8), (20, -17), 18, -0.72),
    'trim/horn': lambda: lay('Stampede - Nose Horn', (0, 1), (0, -14), (0, -48)),
    'trim/elbow': lambda: lay('Colony - Elbow Antenna', (1, 1), (11, -16), (27, -41)),
    'trim/gaster': lambda: fit_box('Colony - Ant Gaster', (-18, 12, 18, 40), 30),
    'trim/stinger': lambda: lay('Thorn - Stinger', (0, 1), (0, 18), (0, 48)),
}
for key, recipe in KIT.items():
    layer(key, recipe)

# ---------- the other regular enemies, put together from existing pieces ----------
def limbs(folder, lines):
    legs(lambda i, c: folder, lines + [[(-x, y) for x, y in l] for l in lines])

def arm(folder_r, folder_l, root, tip, side=None, height=14):
    SIDE[0] = side; claws(folder_r, folder_l, root, tip, height); SIDE[0] = None

def emoth(ready):
    fit_box('Moth - Thorax', (-11, -20, 11, 26), 18)
    fit_box('Moth - Head', (-14, -36, 14, -14), 27)
    if ready: arm('Moth - Claw', 'Moth - Claw', (8, -18), (20, -46))

def lacewing(ready):
    fit_box('Dragonfly - Tail', (-6, -2, 6, 34), 8)
    fit_box('Dragonfly - Thorax', (-9, -16, 9, 6), 18)
    fit_box('Dragonfly - Head', (-13, -30 if ready else -27, 13, -10 if ready else -9), 27)

def cricket(ready):
    fit_box('Pill Bug - Abdomen', (-13, -4, 13, 36), 8)
    fit_box('Beetle - Thorax', (-15, -20, 15, 5), 18)
    fit_box('Ant - Head', (-10, -31, 10, -13), 27)
    arm('Pill Bug - Right Claw', 'Pill Bug - Left Claw', (9, -13), (33, -30) if ready else (22, -38))

def clicker(ready):
    wing_pair('Beetle - Elytron', (0, -8, 13, 36), 12, 1.0)
    fit_box('Beetle - Thorax', (-15, -23, 15, -2), 18)
    fit_box('Beetle - Head', (-10, -34, 10, -19), 27)

for kind, recipe, lines in [
        ('emoth', emoth, None), ('lacewing', lacewing, None),
        ('cricket', cricket, [[(11, 2), (24, 0), (30, 8)], [(10, 10), (25, 14), (22, 34)]]),
        ('clicker', clicker, [[(10, -8), (21, -14), (25, -23)], [(11, 3), (24, 4), (28, 13)], [(9, 14), (19, 22), (20, 32)]])]:
    if kind == 'emoth':
        layer(kind+'/legs', lambda: wing_pair('Moth - Wing', (3, -28, 46, 34), 8, 1.0))
    elif kind == 'lacewing':
        layer(kind+'/legs', lambda: (wing_pair('Dragonfly - Fore Wing', (4, -28, 48, -1), 8), wing_pair('Dragonfly - Hind Wing', (3, 2, 30, 36), 7)))
    else:
        layer(kind+'/legs', lambda: limbs('Beetle - Leg' if kind == 'clicker' else 'Pill Bug - Leg Left', lines))
    layer(kind+'/calm', lambda: recipe(False))
    layer(kind+'/ready', lambda: recipe(True))

def frontier_legs(folder):
    limbs(folder, [[(12, y), (31, y-5), (39, y+7)] for y in (-12, 2, 16)])

def tumbler():
    frontier_legs('Beetle - Leg')
    wing_pair('Beetle - Elytron', (0, -6, 24, 38), 10, 1.0)
    fit_box('Beetle - Thorax', (-23, -28, 23, 3), 18)
    fit_box('Beetle - Head', (-14, -40, 14, -20), 27)
    lay('Stampede - Nose Horn', (0, 1), (0, -30), (0, -62), 36)

def marshal():
    frontier_legs('Ant - Leg')
    fit_box('Ant - Abdomen', (-18, -3, 18, 38), 8, 1.05)
    fit_box('Ant - Thorax', (-19, -24, 19, 6), 18)
    fit_box('Ant - Head', (-19, -46, 19, -17), 27)

def needle():
    frontier_legs('Wasp - Leg')
    lay('Thorn - Stinger', (0, 1), (0, 22), (0, 56), 6)
    fit_box('Colony - Ant Gaster', (-16, -2, 16, 36), 10)
    fit_box('Wasp - Thorax', (-17, -26, 17, 4), 18)
    fit_box('Wasp - Head', (-17, -46, 17, -22), 27)

# the shore's crabs and the Trapdoor Spider: facing up, the same places islander.gd draws them
def shore_legs(folder):
    lines = []
    for j in range(4):
        x = j*13 - 21
        lines.append([(14, -x), (46, -1.6*x), (67, -(2*x+9))])
    limbs(folder, lines)

def crab_body():
    shore_legs('Crab - Leg')
    fit_box('Crab - Thorax', (-31, -28, 31, 30), 18)
    fit_box('Crab - Head', (-14, -38, 14, -16), 27)

def fiddler():
    crab_body()
    arm('Crab - Claw', 'Crab - Claw', (24, -12), (46, -82), False)
    arm('Crab - Claw', 'Crab - Claw', (24, -14), (34, -54), True)

def hermit():
    crab_body()
    arm('Crab - Claw', 'Crab - Claw', (24, -14), (36, -56))
    fit_box('Hollows - Rock Knob', (-22, -4, 22, 40), 34)

def trapdoor():
    shore_legs('Spider - Leg')
    fit_box('Spider - Abdomen', (-23, 0, 23, 46), 10)
    fit_box('Spider - Thorax', (-18, -28, 18, 8), 18)
    fit_box('Spider - Head', (-17, -46, 17, -20), 27)
    arm('Spider - Right Claw', 'Spider - Left Claw', (10, -34), (16, -62))

def lure(tip):
    limbs('Firefly - Leg', [[(8, -(j*10-12)), (20, -(j*14-17)), (31, -(j*18-23))] for j in range(3)])
    fit_box('Beetle - Thorax', (-19, -18, 19, 23), 18)
    fit_box('Firefly - Head', (-13, -30, 13, -10), 27)
    arm('Slag Stag - Jaw', 'Slag Stag - Jaw', (12, -12), tip)

FOES = {
    'tumbler/top': tumbler, 'marshal/top': marshal, 'needlewing/top': needle,
    'needlewing/wing': lambda: fit_box('Wasp - Wing', (9, -16, 58, 26), 30),
    'fiddler/top': fiddler, 'hermit/top': hermit, 'trapdoor/top': trapdoor,
    'lure/shut': lambda: lure((5, -50)), 'lure/open': lambda: lure((24, -48)),
}
for key, recipe in FOES.items():
    layer(key, recipe)

# ---------- bosses with models of their own (positions from their draw functions) ----------
# One right-hand piece each for whatever comes in pairs; the game mirrors and moves them.
def vflip(folder, b, height):
    """Fit into a box, upside down."""
    u0, v0, u1, v1 = box([(p[0], p[1]) for p in load(folder)[0]])
    k = math.sqrt((b[2]-b[0])/(u1-u0) * (b[3]-b[1])/(v1-v0))
    place(folder, lambda u, v: ((b[0]+b[2])/2 + (u-(u0+u1)/2)*k, (b[1]+b[3])/2 + (v-(v0+v1)/2)*k, k), height, False, True)

def piece(folder, b, height=18):
    return lambda: fit_box(folder, b, height)

def limb(folder, root, knee, tip):
    return lambda: strut(folder, root, knee, tip)

def own(boss, name, parts, legs_at):
    for key, recipe in parts.items():
        layer('boss_%s/%s' % (boss, key), recipe)
    for i, (root, knee, tip) in enumerate(legs_at):
        layer('boss_%s/leg%d' % (boss, i), limb(name + ' - Leg', root, knee, tip))

n = 'Antlion'  # its second set of parts
own('antlion', n, {
    'abdomen': piece(n+' - Abdomen (2)', (-32, -13, 32, 53)), 'thorax': piece(n+' - Thorax (2)', (-17, -28, 17, -4)),
    'head': piece(n+' - Head (2)', (-19, -47, 19, -18)), 'jaw': piece(n+' - Jaw (2)', (3, -88, 32, -38)),
}, [])
for k in range(3):
    layer('boss_antlion/leg%d' % k, limb(n+' - Leg (2)', (14, -6+k*11), (38, -14+k*16), (50, -26+k*28)))

court = [((12, k*14-12), (31, k*14-17), (42, k*14-2)) for k in range(3)]
n = 'Ironhorn'
own('ironhorn', n, {
    'cases': piece(n+' - Wing Cases', (-27, -12, 27, 39)), 'thorax': piece(n+' - Thorax', (-25, -30, 25, 2)),
    'head': piece(n+' - Head', (-22, -47, 22, -17)), 'horn': piece(n+' - Horn', (-10, -74, 10, -30)),
}, court)
n = 'Amber Regent'
own('regent', n, {
    'abdomen': piece(n+' - Abdomen', (-20, -9, 20, 42)), 'thorax': piece(n+' - Thorax', (-22, -29, 22, 3)),
    'head': piece(n+' - Head', (-18, -56, 18, -18)), 'antenna': limb(n+' - Antenna 2', (8, -34), (17, -54), (34, -60)),
}, court)
n = 'Briar Queen'
own('widowqueen', n, {
    'abdomen': piece(n+' - Abdomen', (-24, -9, 24, 56)), 'thorax': piece(n+' - Thorax', (-20, -29, 20, 3)),
    'head': piece(n+' - Head 2', (-22, -56, 22, -16)), 'wing': piece(n+' - Wing', (10, -18, 66, 24)),
}, court)

n = 'False Moon'
own('falsemoon', n, {
    'forewing': piece(n+' - Fore Wing', (4, -48, 90, 10)), 'hindwing': lambda: vflip(n+' - Hind Wing', (6, 0, 66, 62), 18),
    'body': piece(n+' - Body', (-12, -12, 12, 43)), 'head': piece(n+' - Head', (-18, -32, 18, 2)),
    'antenna': limb(n+' - Antenna', (5, -26), (14, -42), (30, -56)),
}, [])

n = 'Grand Seamstress'
own('seamstress', n, {
    'abdomen': piece(n+' - Abdomen', (-26, -12, 26, 45)), 'thorax': piece(n+' - Thorax', (-22, -31, 22, 5)),
    'head': piece(n+' - Head', (-18, -36, 18, -10)), 'fang': piece(n+' - Fang', (4, -48, 18, -22)),
}, [((9, (j*13-19)*0.58), (36, (j*13-19)*1.6), (62, (j*13-19)*3.1)) for j in range(4)])

n = 'Island That Walks'
own('islander', n, {
    'shell': piece(n+' - Shell', (-36, -33, 36, 33)), 'claw': piece(n+' - Claw', (-27, -36, 27, 36)),
    'eye': piece(n+' - Eye', (-9, -16, 9, 14)), 'island': piece(n+' - Island', (-58, -46, 58, 46)),
}, [((14, -(j*13-21)), (46, -1.6*(j*13-21)), (67, -(2*(j*13-21)+9))) for j in range(4)])
# ---------- plants and landmarks (props.gd): each model alone, sized and placed by the game ----------
PROPS = ['Flytrap - Jaw', 'Flytrap - Leaves', 'Sundew - Pad', 'Sundew - Stalk', 'Pitcher - Cup', 'Pitcher - Lid',
         'Great Flower - Outer Petal', 'Great Flower - Inner Petal', 'Great Flower - Mouth',
         'False Flower - Petal', 'False Flower - Leaf', 'False Flower - Centre', 'Chest - Box', 'Chest - Lid',
         'Nectar Well - Petal', 'Nectar Well - Bowl', 'Snail - Body', 'Snail - Shell', 'Egg', 'Standing Stone',
         'Cocoon', 'Practice Dummy', 'Mound']
for folder in PROPS:
    key = 'prop_' + folder.lower().replace(' - ', '_').replace(' ', '_')
    layer(key + '/top', piece(folder, (-60, -60, 60, 60)))
# ---------- the giant map creatures (giants.gd): solid parts alone; limbs laid flat from (-50, 0) to (50, 0) ----------
def flat(folder, along_d, thick=1.0):
    def recipe():
        j, t = along(folder, along_d)
        fit_joint(folder, j, t, (-50, 0), (50, 0), (0, -30), 18, False, thick)
    return recipe

for who, folder, parts in [('antqueen', 'Ant Queen', ['Abdomen', 'Thorax', 'Head', 'Crown']), ('weaver', 'Weaver', ['Abdomen', 'Head']),
                           ('kingcrab', 'King Crab', ['Shell', 'Claw', 'Eye']), ('titan', 'Titan Beetle', ['Head'])]:
    for name in parts:
        layer('boss_%s/%s' % (who, name.lower()), piece(folder + ' - ' + name, (-60, -60, 60, 60)))
layer('boss_titan/plate', piece('Titan Beetle - Wing Plate', (-90, -90, 90, 90)))
for key, folder, d in [('antqueen/leg', 'Ant Queen - Leg', (1, -0.3)), ('weaver/leg', 'Weaver - Leg', (1, 0)),
                       ('weaver/fang', 'Weaver - Fang', (0, -1)), ('kingcrab/leg', 'King Crab - Leg', (1, -0.4)),
                       ('kingcrab/arm', 'King Crab - Arm', (1, 1)), ('titan/leg', 'Titan Beetle - Leg', (1, -0.3)),
                       ('titan/horn', 'Titan Beetle - Horn', (0, 1))]:
    layer('boss_' + key, flat(folder, d))
# ---------- the Ancient Woodland's creatures (wildlife.gd) and its boss (thousandfoot.gd) ----------
def stack(*pieces):
    return lambda: [fit_box(folder, b, height) for folder, b, height in pieces]

def creature(kind, name, top):
    layer(kind+'/leg', limb(name+' - Leg', (10, 0), (28, -7), (37, 6)))
    layer(kind+'/top', top)

creature('bark_skitter', 'Bark Skitter', stack(('Bark Skitter - Body', (-23, -21, 23, 22), 18), ('Bark Skitter - Head', (-32, -44, 32, -17), 34)))
creature('sap_weevil', 'Sap Weevil', stack(('Sap Weevil - Body', (-21, -22, 21, 26), 18), ('Sap Weevil - Head', (-22, -62, 22, -17), 34)))
creature('spore_mite', 'Spore Mite', stack(('Spore Mite - Body', (-25, -31, 25, 24), 16), ('Spore Mite - Head', (-23, -56, 23, -23), 22),
                                          ('Spore Mite - Cap', (-27, -22, 27, 30), 26)))
def borer():
    fit_box('Timber Borer - Body', (-21, -12, 21, 37), 18)
    for mir in (False, True):
        fit_box('Timber Borer - Jaw', (2, -51, 15, -31), 19, 1.0, mir)
    fit_box('Timber Borer - Head', (-13, -35, 13, -18), 23)
    fit_box('Timber Borer - Thorax', (-22, -23, 22, -6), 22)
creature('timber_borer', 'Timber Borer', borer)
# Its feelers sweep back along the sides, laid joint by joint.
def feeler():
    at = [(7, -31), (22, -40), (34, -30), (39, -14), (40, 3)]
    f = 'Timber Borer - Antenna'
    for a, b in zip(at, at[1:]):
        j, t = along(f, (1, 0))
        fit_joint(f, j, t, a, b, ((a[0]+b[0])/2, (a[1]+b[1])/2 - 1), 26, False, 0.8)
layer('timber_borer/feeler', feeler)

t = 'Old Thousandfoot'
layer('boss_thousandfoot/leg', limb(t+' - Leg', (14, 0), (34, -7), (45, 7)))
layer('boss_thousandfoot/segment', piece(t+' - Segment', (-31, -15, 31, 15)))
layer('boss_thousandfoot/mossy', piece(t+' - Mossy Segment', (-31, -15, 31, 15)))
layer('boss_thousandfoot/tail', piece(t+' - Tail', (-22, -20, 22, 32)))
layer('boss_thousandfoot/head', piece(t+' - Head', (-25, -22, 25, 22), 30))
layer('boss_thousandfoot/fang', piece(t+' - Fang', (5, -43, 24, -12), 24))
layer('boss_thousandfoot/antenna', piece(t+' - Antenna', (11, -42, 46, -17), 26))
print('MISSING', sorted(missing))
