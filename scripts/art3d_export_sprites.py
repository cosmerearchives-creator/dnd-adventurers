"""Exports every creature, boss, plant and landmark sprite layer as a GLB with the same origin and units as
the sprite, so the 3D view can place a model wherever the flat game would stamp the picture.
Bug parts and the four Arena enemies have their own exports.
Run: blender -b -P scripts/art3d_export_sprites.py -- game/models/sprites"""
import bpy, math, os, sys

here = os.path.dirname(os.path.abspath(__file__))
source = open(os.path.join(here, 'art3d_render.py'), encoding='utf-8').read()
SKIP = ('fire', 'plasma', 'beetle', 'spider', 'grass', 'firefly', 'air', 'earth', 'ant', 'crab', 'wasp',
        'imp', 'spitter', 'brute', 'warden')

SHOT = '''def shot(name):
    if name.split('__')[0] in SKIP:
        return
    objs = [o for o in bpy.data.objects if o.type == 'MESH']
    big = name.startswith('boss_')
    total = sum(len(o.data.polygons) for o in objs)
    for o in objs:
        m = o.modifiers.new('d', 'DECIMATE'); m.ratio = min(1.0, (2400 if big else 1100) / total)
    for img in bpy.data.images:
        side = 192 if big else 128
        if max(img.size) > side:
            img.scale(side, side)
    bpy.ops.export_scene.gltf(filepath=OUT + name + '.glb', export_apply=True,
                              export_image_format='JPEG', export_image_quality=80)
'''
a = source.index('def shot(name):')
b = source.index("ONLY = os.environ.get")
source = source[:a] + SHOT + '\n' + source[b:]
old = 'cache.clear(); scene()'
assert old in source
source = source.replace(old, 'cache.clear(); bpy.ops.wm.read_factory_settings(use_empty=True); scene()')
exec(source)
