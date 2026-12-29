"""Exports the rocks, clam, husk, pylon and boulders as GLB models.
Run: blender -b -P scripts/art3d_export_props.py -- game/models"""
import bpy, math, os, sys
from mathutils import Matrix

DATA = 'F:/Local3D/Hunyuan3D-2/phone_app/data/'
FIXED = 'F:/Local3D/Output/rocks/fixed/'
SCENERY = 'F:/Local3D/Output/ground_devices/fixed/'
OUT = sys.argv[sys.argv.index('--') + 1].rstrip('/') + '/'
ONLY = sys.argv[sys.argv.index('--') + 2:]  # names, to redo just those
# name in the game: (model folder, hand-fixed file or None, lay the picture down flat, triangles)
PROPS = {
    'rock_round': ('Rock - Round', None, False, 1400), 'rock_jagged': ('Rock - Jagged', None, False, 1600),
    'rock_slab': ('Rock - Flat Slab', None, False, 1000), 'boulder': ('Rolling Boulder', 'Rolling Boulder fixed', False, 1600),
    'stone': ('Falling Stone', 'Falling Stone fixed', False, 600), 'pylon': ('Pylon', 'Pylon tower', False, 2600),
    'clam_shell': ('Clam - Shell', None, True, 1400), 'clam_pearl': ('Clam - Pearl', 'Clam - Pearl fixed', False, 500),
    'husk': ('Old Husk', None, True, 2600),
    'log': ('Log', None, False, 900), 'ledge': ('Ledge - Straight', None, False, 700), 'ledge_corner': ('Ledge - Corner', None, False, 600),
    'stairs': ('Ledge - Stairs', None, False, 900), 'pit_stone': ('Pit - Edge Stone', None, False, 300),
    'burrow': ('Burrow - Mouth', None, False, 2600), 'stairway': ('Burrow - Stairway', None, False, 2600),
    'stump': ('Tree Stump', SCENERY + 'Tree Stump fixed', False, 1600), 'slab': ('Bridge - Slab', SCENERY + 'Bridge - Slab fixed', False, 800),
    'vent': ('Lava Vent', None, False, 1400), 'nest': ('Ant Nest', SCENERY + 'Ant Nest fixed', False, 800),
    'bumper': ('Bumper', None, False, 1400), 'node': ('Power Node', None, False, 1200), 'stun': ('Stun Plate', SCENERY + 'Stun Plate fixed', False, 900),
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
    for o in [o for o in bpy.data.objects if o.type != 'MESH']:
        bpy.data.objects.remove(o)
    for img in bpy.data.images:
        if max(img.size) > 256:
            img.scale(256, 256)
    bpy.ops.export_scene.gltf(filepath=OUT + name + '.glb', export_apply=True,
                              export_image_format='JPEG', export_image_quality=82)
    print('BUILT', name, total)
