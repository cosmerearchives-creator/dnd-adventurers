"""Render the user-supplied Meshy Amazonian Archer as 96 transparent 8-way sprites.
The original GLB lives in Source Models, outside Git; committed PNGs ship in Android.
Usage: blender -b --python game/tools/render_archer.py [-- --preview|--preview-shoot]
Set ARCHER_MODEL / ARCHER_RENDER_OUTPUT to override input/output.
"""
import bpy
import math
import os
import sys
from mathutils import Matrix, Vector

root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
source = os.environ.get("ARCHER_MODEL", os.path.join(root, "Source Models", "amazonian_archer_animated.glb"))
output = os.environ.get("ARCHER_RENDER_OUTPUT", os.path.join(root, "game", "assets", "archer"))
if not os.path.isfile(source):
    raise FileNotFoundError("Archer model not found: " + source)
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
    raise RuntimeError("Unexpected Archer skeleton; missing " + str([n for n in required if n not in arm.pose.bones]))
actions = {a.name.lower(): a for a in bpy.data.actions}
if "walking" not in actions or "running" not in actions:
    raise RuntimeError("Archer source has no Walking / Running animation")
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
world = bpy.data.worlds.new("Archer studio")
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
data = bpy.data.cameras.new("Archer ortho")
cam = bpy.data.objects.new("Archer ortho", data)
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
wood = mat("Archer bow wood", (0.30, 0.14, 0.07))
string = mat("Archer string", (0.84, 0.75, 0.53))
metal = mat("Archer arrowhead", (0.65, 0.69, 0.67), 0.35)

def tube(name, count, radius, material):
    curve = bpy.data.curves.new(name, "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 2
    curve.resolution_u = 2
    line = curve.splines.new("POLY")
    line.points.add(count - 1)
    obj = bpy.data.objects.new(name, curve)
    scene.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj

def move_tube(obj, points):
    for p, xyz in zip(obj.data.splines[0].points, points):
        p.co = (*xyz, 1)

bow = tube("Recurve bow", 7, 0.014, wood)
cord = tube("Bowstring", 3, 0.003, string)
arrow = tube("Nocked arrow", 2, 0.006, wood)
tip = tube("Steel arrow tip", 2, 0.010, metal)
def accessories(direction, shoot, drawn):
    bpy.context.view_layer.update()
    # New rig uses Mixamo names and meter-scale world-space positions.
    hand = arm.matrix_world @ arm.pose.bones["mixamorig:LeftHand"].matrix.translation
    orient = Matrix.Rotation(direction * math.pi / 4.0, 3, "Z")
    center = hand + orient @ Vector((-0.12, -0.025, 0.04))
    def at(x, y, z):
        return tuple(center + orient @ Vector((x, y, z)))
    move_tube(bow, [at(0.03, 0, 0.44), at(0.14, 0, 0.33),
                    at(0.19, 0, 0.18), at(0.21, 0, 0),
                    at(0.19, 0, -0.18), at(0.14, 0, -0.33),
                    at(0.03, 0, -0.44)])
    nock = -0.16 if drawn else 0.04
    move_tube(cord, [at(0.03, 0, 0.44), at(nock, 0, 0), at(0.03, 0, -0.44)])
    if shoot and drawn:
        move_tube(arrow, [at(nock, 0, 0), at(0.20, -0.55, 0)])
        move_tube(tip, [at(0.20, -0.51, 0), at(0.20, -0.58, 0)])
    arrow.hide_render = not (shoot and drawn)
    tip.hide_render = not (shoot and drawn)

preview = "--preview" in sys.argv
preview_shoot = "--preview-shoot" in sys.argv
for direction in range(8):
    for animation, count in [("idle", 1), ("walk", 8), ("shoot", 2), ("hit", 1)]:
        for frame in range(count):
            if preview and (direction != 0 or animation != "idle"):
                continue
            if preview_shoot and (direction != 0 or animation != "shoot" or frame != 0):
                continue
            if animation == "walk":
                arm.animation_data.action = actions["walking"]
                scene.frame_set(frame * 3)
            else:
                neutral_pose()
            arm.rotation_euler = base_rotation.copy()
            arm.rotation_euler.z += direction * math.pi / 4
            arm.location.z = -0.06 if animation == "hit" else 0.0
            if animation == "shoot":
                # There is no shoot clip in the supplied model; pose both upper arms
                # in two phases while preserving the existing mesh, skin and textures.
                for name, angle in [("mixamorig:LeftArm", -1.0),
                                    ("mixamorig:RightArm", -1.25 if frame == 0 else -0.65)]:
                    b = arm.pose.bones[name]
                    pose = b.matrix.copy()
                    pivot = pose.translation
                    b.matrix = (Matrix.Translation(pivot) @
                                Matrix.Rotation(angle, 4, "X") @
                                Matrix.Translation(-pivot) @ pose)
            accessories(direction, animation == "shoot", animation == "shoot" and frame == 0)
            scene.render.filepath = os.path.join(output, f"{animation}_{direction}_{frame}.png")
            bpy.ops.render.render(write_still=True)
            print("ARCHER_FRAME", animation, direction, frame, flush=True)
    if preview or preview_shoot:
        break
print("ARCHER_RENDER_COMPLETE", output, flush=True)
