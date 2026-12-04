"""Render Ironhide Valkyrie from the user's rigged GLB into the existing enemy sprite format.
The source stays local under Source Models; only 96 compressed PNGs enter Git/Android.
Usage: blender -b -t 2 --python game/tools/render_ironhide.py [-- --preview]
"""
import bpy, math, os, sys
from mathutils import Vector
project = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
source = os.environ.get("IRONHIDE_MODEL", os.path.join(project,"Source Models","ironhide_valkyrie_animated.glb"))
output = os.environ.get("IRONHIDE_RENDER_OUTPUT", os.path.join(project,"game","assets","enemies"))
if not os.path.isfile(source):
    raise FileNotFoundError("Missing locally preserved Ironhide GLB: "+source)
os.makedirs(output,exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=source)
scene=bpy.context.scene
arm=next(o for o in scene.objects if o.type=="ARMATURE")
mesh=next(o for o in scene.objects if o.type=="MESH" and o.parent==arm)
for o in list(scene.objects):
    if o not in (arm,mesh):
        bpy.data.objects.remove(o,do_unlink=True)
required=["mixamorig:Hips","mixamorig:LeftFoot","mixamorig:RightFoot"]
if any(name not in arm.pose.bones for name in required):
    raise RuntimeError("Unexpected Ironhide skeleton; cannot safely reuse animation.")
actions={a.name:a for a in bpy.data.actions}
for key in ["Walking","Step_in_High_Kick"]:
    if key not in actions:
        raise RuntimeError("Uploaded source missing required "+key+" animation")
arm.rotation_mode="XYZ"
base_rotation=arm.rotation_euler.copy()
for track in arm.animation_data.nla_tracks:
    track.mute=True
scene.render.engine="BLENDER_EEVEE"
scene.render.resolution_x=192
scene.render.resolution_y=240
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA"
scene.render.image_settings.color_depth="8"
scene.render.image_settings.compression=50
scene.view_settings.view_transform="AgX"
world=bpy.data.worlds.new("Ironhide lighting")
scene.world=world
world.use_nodes=True
world.node_tree.nodes["Background"].inputs["Color"].default_value=(0.65,0.72,0.80,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value=0.8
def light(name,loc,power,size):
    data=bpy.data.lights.new(name,"AREA")
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    obj.location=loc
    obj.rotation_euler=(Vector((0,0,0.95))-obj.location).to_track_quat("-Z","Y").to_euler()
    data.energy=power
    data.shape="DISK"
    data.size=size
light("key",(-3,-4,5),500,4)
light("fill",(3,1,4),340,4)
light("rim",(1,3,4),450,2.5)
cam_data=bpy.data.cameras.new("Ironhide orthographic")
cam=bpy.data.objects.new("Ironhide orthographic",cam_data)
scene.collection.objects.link(cam)
look=Vector((0,0,0.95))
cam.location=(0,-5,3.1)
cam.rotation_euler=(look-cam.location).to_track_quat("-Z","Y").to_euler()
cam_data.type="ORTHO"
cam_data.ortho_scale=2.6
scene.camera=cam
preview="--preview" in sys.argv
for direction in range(8):
    for action,count in [("walk",4),("attack",4),("hit",1),("death",3)]:
        for frame in range(count):
            if preview and (direction!=0 or action!="attack" or frame!=2):
                continue
            if action=="attack":
                arm.animation_data.action=actions["Step_in_High_Kick"]
                scene.frame_set([1,10,22,30][frame])
            elif action=="walk":
                arm.animation_data.action=actions["Walking"]
                scene.frame_set([0,6,12,19][frame])
            else:
                arm.animation_data.action=actions["Walking"]
                scene.frame_set(0)
            arm.rotation_euler=base_rotation.copy()
            arm.rotation_euler.z+=direction*math.tau/8
            arm.rotation_euler.x=([0.2,0.75,1.3][frame] if action=="death" else 0.0)
            arm.location.z=-0.04 if action=="hit" else 0.0
            filename=(f"ironhide_{direction}_{frame}.png" if action=="walk"
                      else f"ironhide_{action}_{direction}_{frame}.png")
            scene.render.filepath=os.path.join(output,filename)
            bpy.ops.render.render(write_still=True)
            print("IRONHIDE_FRAME",filename,flush=True)
    if preview:
        break
print("IRONHIDE_RENDER_COMPLETE",flush=True)
