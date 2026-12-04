"""Render the user-supplied Meshy Amethyst Arcana Wizard as 96 transparent 8-way sprites.
The original GLB lives in Source Models, outside Git; committed PNGs ship in Android.
Usage: blender -b --python game/tools/render_archer.py [-- --preview|--preview-shoot]
Set WIZARD_MODEL / WIZARD_RENDER_OUTPUT to override input/output.
"""
import bpy
import math
import os
import sys
from mathutils import Matrix, Vector

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
source = os.environ.get("WIZARD_MODEL", os.path.join(root, "Source Models", "amethyst_arcana_wizard_animated.glb"))
output = os.environ.get("WIZARD_RENDER_OUTPUT", os.path.join(root, "game", "assets", "druid"))
if not os.path.isfile(source):
    raise FileNotFoundError("Wizard model not found: " + source)
os.makedirs(output, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=source)
scene = bpy.context.scene
arm = next(o for o in scene.objects if o.type == "ARMATURE")
mesh = next(o for o in scene.objects if o.type == "MESH" and o.parent == arm)
# The GLB includes an auxiliary Icosphere, which is not part of the character.
for o in list(scene.objects):
    if o not in (arm, mesh):
        bpy.data.objects.remove(o, do_unlink=True)
required = ["mixamorig:LeftHand", "mixamorig:LeftArm", "mixamorig:RightArm"]
if any(name not in arm.pose.bones for name in required):
    raise RuntimeError("Unexpected Wizard skeleton; missing " + str([n for n in required if n not in arm.pose.bones]))
actions = {a.name.lower(): a for a in bpy.data.actions}
if "walking" not in actions or "running" not in actions:
    raise RuntimeError("Wizard source has no Walking / Running animation")
arm.rotation_mode = "XYZ"
base_rotation = arm.rotation_euler.copy()
for t in arm.animation_data.nla_tracks:
    t.mute = True
arm.animation_data.action = actions["walking"]
scene.frame_set(0)
pose0 = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}
scene.frame_set(12)
pose12 = {b.name: (b.location.copy(), b.rotation_quaternion.copy(), b.scale.copy()) for b in arm.pose.bones}

def neutral_pose():
    arm.animation_data.action = None
    for b in arm.pose.bones:
        a, c = pose0[b.name], pose12[b.name]
        b.rotation_mode = "QUATERNION"
        b.location = a[0].lerp(c[0], 0.5)
        b.rotation_quaternion = a[1].slerp(c[1], 0.5)
        b.scale = a[2].lerp(c[2], 0.5)

scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x = 320
scene.render.resolution_y = 448
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.image_settings.color_depth = "8"
scene.render.image_settings.compression = 35
scene.view_settings.view_transform = "AgX"
world = bpy.data.worlds.new("Wizard studio")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.75, 0.8, 0.9, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.8
def area(name, xyz, power, size):
    data = bpy.data.lights.new(name, "AREA")
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = xyz
    obj.rotation_euler = (Vector((0, 0, 1.0)) - obj.location).to_track_quat("-Z", "Y").to_euler()
    data.energy = power
    data.shape = "DISK"
    data.size = size
area("key", (-3, -4, 5), 500, 4.0)
area("fill", (3, 1, 4), 330, 4.0)
area("rim", (1, 3, 4), 500, 2.5)
data = bpy.data.cameras.new("Wizard ortho")
cam = bpy.data.objects.new("Wizard ortho", data)
scene.collection.objects.link(cam)
target = Vector((0, 0, 1.0))
cam.location = (0, -5.0, 3.15)
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
data.type = "ORTHO"
data.ortho_scale = 2.3
scene.camera = cam

def mat(name, rgb, metal=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    node = m.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = (*rgb, 1)
    node.inputs["Metallic"].default_value = metal
    node.inputs["Roughness"].default_value = 0.65
    return m
preview = "--preview" in sys.argv
preview_cast = "--preview-cast" in sys.argv
for direction in range(8):
    for animation, count in [("idle", 1), ("walk", 8), ("cast", 2), ("hit", 1)]:
        for frame in range(count):
            if preview and (direction != 0 or animation != "idle"):
                continue
            if preview_cast and (direction != 0 or animation != "cast" or frame != 0):
                continue
            if animation == "walk":
                arm.animation_data.action = actions["walking"]
                scene.frame_set(frame * 3)
            else:
                neutral_pose()
            arm.rotation_euler = base_rotation.copy()
            arm.rotation_euler.z += direction * math.pi / 4
            arm.location.z = -0.06 if animation == "hit" else 0.0
            if animation == "cast":
                # There is no casting clip in the supplied model; pose both upper arms
                # in two phases while preserving the existing mesh, staff, skin and textures.
                for name, angle in [("mixamorig:LeftArm", -0.40),
                                    ("mixamorig:RightArm", -1.10 if frame == 0 else -1.60)]:
                    b = arm.pose.bones[name]
                    pose = b.matrix.copy()
                    pivot = pose.translation
                    b.matrix = (Matrix.Translation(pivot) @
                                Matrix.Rotation(angle, 4, "X") @
                                Matrix.Translation(-pivot) @ pose)
            scene.render.filepath = os.path.join(output, f"{animation}_{direction}_{frame}.png")
            bpy.ops.render.render(write_still=True)
            print("WIZARD_FRAME", animation, direction, frame, flush=True)
    if preview or preview_cast:
        break
print("WIZARD_RENDER_COMPLETE", output, flush=True)
