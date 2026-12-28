"""Exports whole bugs, assembled the way art3d_render.py lays them out, as small GLB models.
Run: blender -b -P scripts/art3d_export.py -- game/proto3d"""
import bpy, math, os, sys

here = os.path.dirname(os.path.abspath(__file__))
source = open(os.path.join(here, 'art3d_render.py'), encoding='utf-8').read()
exec(source[:source.index('missing = set()\nbpy.ops')])
missing = set()

TRIS = {'bug': 24000, 'enemy': 10000}


def build(name, recipes, budget):
    cache.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    legs_set = set()
    for is_legs, recipe in recipes:
        before = set(bpy.data.objects)
        recipe()
        if is_legs:
            legs_set |= set(bpy.data.objects) - before
    objs = [o for o in bpy.data.objects if o.type == 'MESH']
    for o in legs_set:  # the game's legs lie flat for the top view: let them reach down to stand on
        for v in o.data.vertices:
            v.co.z -= max(0.0, math.hypot(v.co.x, v.co.y) - 13.0) * 0.7
    low = min(v.co.z for o in objs for v in o.data.vertices)
    total = sum(len(o.data.polygons) for o in objs)
    for o in objs:
        for v in o.data.vertices:
            v.co.z -= low
        m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1.0, budget / total)
    for img in bpy.data.images:
        if max(img.size) > 512:
            img.scale(512, 512)
    bpy.ops.export_scene.gltf(filepath=OUT + name + '.glb', export_apply=True,
                              export_image_format='JPEG', export_image_quality=85)
    print('BUILT', name, len(objs), 'pieces', total, 'tris before', 'missing', missing)


for bug in ('beetle', 'mantis', 'moth'):
    build(bug, [(slot == 'legs', lambda s=slot, b=bug: part(b, s)) for slot in SLOTS], TRIS['bug'])
for kind in ('imp', 'spitter'):
    build(kind, [(True, lambda k=kind: enemy(k, 'legs')), (False, lambda k=kind: enemy(k, 'calm'))], TRIS['enemy'])
