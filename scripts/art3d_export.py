"""Exports every bug part and the small enemies as GLB models, laid out as art3d_render.py lays them out,
so the game can put any mix of parts together by adding them at the same spot.
Run: blender -b -P scripts/art3d_export.py -- game/models"""
import bpy, math, os, sys

here = os.path.dirname(os.path.abspath(__file__))
source = open(os.path.join(here, 'art3d_render.py'), encoding='utf-8').read()
exec(source[:source.index('missing = set()\nbpy.ops')])
missing = set()

ELEMENTS = {'fire': 'moth', 'plasma': 'cicada', 'beetle': 'beetle', 'spider': 'spider', 'grass': 'mantis', 'firefly': 'firefly',
            'air': 'dragonfly', 'earth': 'pillbug', 'ant': 'ant', 'crab': 'crab', 'wasp': 'wasp'}
# the game's part name: (the render script's slot, one claw or the other, triangles to keep)
PARTS = {'leg': ('legs', None, 2600), 'pack': ('abdomen', None, 1600), 'gun': ('claws', False, 800),
         'melee': ('claws', True, 800), 'body': ('body', None, 1400), 'can': ('gland', None, 500), 'head': ('head', None, 1600)}


def save(name, recipe, budget, legs=False):
    cache.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    recipe()
    objs = [o for o in bpy.data.objects if o.type == 'MESH']
    if not objs:
        return
    if legs:  # the legs lie flat for the top view: let them reach down to stand on
        for o in objs:
            if 'Wing' not in o.name:
                for v in o.data.vertices:
                    v.co.z -= max(0.0, math.hypot(v.co.x, v.co.y) - 13.0) * 0.7
    total = sum(len(o.data.polygons) for o in objs)
    for o in objs:
        m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1.0, budget / total)
    for img in bpy.data.images:
        if max(img.size) > 256:
            img.scale(256, 256)
    bpy.ops.export_scene.gltf(filepath=OUT + name + '.glb', export_apply=True,
                              export_image_format='JPEG', export_image_quality=82)


for el, bug in ELEMENTS.items():
    for key, (slot, side_only, budget) in PARTS.items():
        def recipe(b=bug, s=slot, one=side_only):
            SIDE[0] = one
            part(b, s)
            SIDE[0] = None
        save(el + '_' + key, recipe, budget, slot == 'legs')
for kind in ['imp', 'spitter', 'brute', 'warden']:
    def whole_enemy(k=kind):
        enemy(k, 'legs')
        enemy(k, 'calm')
    save(kind, whole_enemy, 6000, True)
print('BUILT missing', missing)
