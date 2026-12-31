"""Exports the rocks, clam, husk, pylon and boulders as GLB models.
Run: blender -b -P scripts/art3d_export_props.py -- game/models"""
import bpy, math, os, sys
from mathutils import Matrix

DATA = 'F:/Local3D/Hunyuan3D-2/phone_app/data/'
FIXED = 'F:/Local3D/Output/rocks/fixed/'
SCENERY = 'F:/Local3D/Output/ground_devices/fixed/'
BARRIERS = 'F:/Local3D/Output/barriers_food/fixed/'
STAGE = 'F:/Local3D/Output/stage_scenery/fixed/'
OUT = sys.argv[sys.argv.index('--') + 1].rstrip('/') + '/'
ONLY = sys.argv[sys.argv.index('--') + 2:]  # names, to redo just those
# name in the game: (model folder, hand-fixed file or None, lay the picture down flat, triangles)
PROPS = {
    'rock_round': ('Rock - Round', None, False, 1400), 'rock_jagged': ('Rock - Jagged', None, False, 1600),
    'rock_slab': ('Rock - Flat Slab', None, False, 1000),
    'rock_mossy': ('Mossy Boulder', 'F:/Local3D/Output/boulder/fixed/Mossy Boulder fixed', False, 2400), 'boulder': ('Rolling Boulder', 'Rolling Boulder fixed', False, 1600),
    'stone': ('Falling Stone', 'Falling Stone fixed', False, 600), 'pylon': ('Pylon', 'Pylon tower', False, 2600),
    'clam_shell': ('Clam - Shell', None, True, 1400), 'clam_pearl': ('Clam - Pearl', 'Clam - Pearl fixed', False, 500),
    'husk': ('Old Husk', None, True, 2600),
    'log': ('Log', None, False, 900), 'ledge': ('Ledge - Straight', None, False, 700), 'ledge_corner': ('Ledge - Corner', None, False, 600),
    'stairs': ('Ledge - Stairs', None, False, 900), 'pit_stone': ('Pit - Edge Stone', None, False, 300),
    'burrow': ('Burrow - Mouth', None, False, 2600), 'stairway': ('Burrow - Stairway', None, False, 2600),
    'stump': ('Tree Stump', SCENERY + 'Tree Stump fixed', False, 1600), 'slab': ('Bridge - Slab', SCENERY + 'Bridge - Slab fixed', False, 800),
    'vent': ('Lava Vent', None, False, 1400), 'nest': ('Ant Nest', SCENERY + 'Ant Nest fixed', False, 800),
    'bumper': ('Bumper', None, False, 1400), 'node': ('Power Node', None, False, 1200), 'stun': ('Stun Plate', SCENERY + 'Stun Plate fixed', False, 900),
    'barrier_metal': ('Barrier - Metal', BARRIERS + 'Barrier - Metal fixed', False, 700),
    'barrier_stone': ('Barrier - Stone', BARRIERS + 'Barrier - Stone fixed', False, 900),
    'barrier_silk': ('Barrier - Silk', None, False, 1200),
    # Named like sprite layers: the game stamps them by that name (see colony.gd).
    'food__leaf': ('Food - Leaf', None, False, 300), 'food__seed': ('Food - Seed', None, False, 300),
    'food__berry': ('Food - Berry', BARRIERS + 'Food - Berry fixed', False, 500),
    'food__eggs': ('Colony Eggs', BARRIERS + 'Colony Eggs fixed', False, 1400),
    'around_grove': ('Around - Grove Leaves', None, False, 1100),
    'around_lava': ('Around - Lava Spire', STAGE + 'Around - Lava Spire fixed', False, 1200),
    'around_earth': ('Around - Cave Columns', None, False, 900),
    'around_charge': ('Around - Dry Grass', None, False, 1600),
    'around_trap': ('Around - Energy Tower', None, False, 900),
    'around_sky': ('Around - Cloud', None, False, 600),
    'around_silk': ('Around - Web Branch', None, False, 1400),
    'around_lily': ('Around - Lily Pad', None, False, 900),
    'around_reeds': ('Around - Cattails', None, False, 1100),
    'around_coral': ('Around - Coral', None, False, 1400),
    'around_rock': ('Around - Sea Rock', None, False, 1000),
    'around_swarm': ('Around - Root Arch', None, False, 1300),
    'around_venom': ('Around - Paper Nest', None, False, 1100),
    'obj_mushrooms': ('Glow Mushrooms', None, False, 1400),
    'obj_lamp': ('Glow Lamp Bud', None, False, 900),
    'obj_moonflower': ('Moon Flower', None, False, 1500),
    'obj_bloom': ('Venom Bloom', None, False, 1600),
    'obj_fruit': ('Orchard Fruit', None, False, 900),
    'obj_cell': ('Paper Cell', STAGE + 'Paper Cell fixed', False, 700),
    'obj_dandelion': ('Dandelion Clock', STAGE + 'Dandelion Clock fixed', False, 12000),
    'jaw': ('Press - Jaw', None, False, 1400), 'gate': ('Warp Gate', None, False, 1400),
}

for name, (folder, fixed, flat, budget) in PROPS.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path = DATA + folder + '/model.glb'
    if fixed:
        path = (fixed if ':' in fixed else FIXED + fixed) + '.glb'
    if ONLY and name not in ONLY:
        continue
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    total = sum(len(o.data.polygons) for o in meshes)
    for o in meshes:
        m = o.matrix_world.copy()
        o.parent = None
        if flat:  # seen from above, the way its picture was drawn
            m = Matrix.Rotation(math.radians(-90), 4, 'X') @ m
        o.data.transform(m)
        o.matrix_world = Matrix.Identity(4)
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1.0, budget / total)
    stamped = '__' in name
    if stamped:  # 100 units across and centred, so the game can size it
        points = [v.co for o in meshes for v in o.data.vertices]
        low = [min(p[i] for p in points) for i in range(3)]
        high = [max(p[i] for p in points) for i in range(3)]
        k = 100.0 / max(high[0] - low[0], high[1] - low[1])
        fit = Matrix.Scale(k, 4) @ Matrix.Translation((-(low[0] + high[0]) / 2, -(low[1] + high[1]) / 2, -low[2]))
        for o in meshes:
            o.data.transform(fit)
    for o in [o for o in bpy.data.objects if o.type != 'MESH']:
        bpy.data.objects.remove(o)
    for img in bpy.data.images:
        side = 512 if name == 'rock_mossy' else 256  # the big boulder is seen close
        if max(img.size) > side:
            img.scale(side, side)
    bpy.ops.export_scene.gltf(filepath=OUT + ('sprites/' if stamped else '') + name + '.glb', export_apply=True,
                              export_image_format='JPEG', export_image_quality=82)
    print('BUILT', name, total)
