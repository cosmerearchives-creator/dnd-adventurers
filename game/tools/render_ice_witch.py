"""Render Ice Witch's original Skating clip into 8-way movement/idle sprites.
The source GLB is stored locally outside Git; only transparent PNGs ship.
"""
import bpy, math, os, sys
from mathutils import Vector
root=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
source=os.environ.get("ICE_WITCH_MODEL",os.path.join(root,"Source Models","violet_astral_ice_witch_animated.glb"))
output=os.environ.get("ICE_WITCH_RENDER_OUTPUT",os.path.join(root,"game","assets","ice_witch"))
if not os.path.isfile(source):raise FileNotFoundError(source)
os.makedirs(output,exist_ok=True)
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=source)
scene=bpy.context.scene
arm=next(o for o in scene.objects if o.type=="ARMATURE")
mesh=next(o for o in scene.objects if o.type=="MESH" and o.parent==arm)
for o in list(scene.objects):
 if o not in (arm,mesh):bpy.data.objects.remove(o,do_unlink=True)
if len(arm.pose.bones)!=28 or not all(n in arm.pose.bones for n in ["mixamorig:Hips","mixamorig:LeftFoot","mixamorig:RightFoot"]):
 raise RuntimeError("Unexpected Ice Witch skeleton; stop instead of using mismatched bone maps")
actions={a.name:a for a in bpy.data.actions}
if "Skating" not in actions:raise RuntimeError("Uploaded model lacks Skating animation")
for t in arm.animation_data.nla_tracks:t.mute=True
arm.rotation_mode="XYZ";base=arm.rotation_euler.copy()
scene.render.engine="BLENDER_EEVEE"
scene.render.resolution_x=320;scene.render.resolution_y=448;scene.render.resolution_percentage=100
scene.render.film_transparent=True;scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA";scene.render.image_settings.color_depth="8"
scene.render.image_settings.compression=45;scene.view_settings.view_transform="AgX"
world=bpy.data.worlds.new("Ice Witch studio");scene.world=world;world.use_nodes=True
world.node_tree.nodes["Background"].inputs["Color"].default_value=(0.74,0.84,0.98,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value=0.8
def light(name,loc,power,size):
 data=bpy.data.lights.new(name,"AREA");obj=bpy.data.objects.new(name,data)
 scene.collection.objects.link(obj);obj.location=loc
 obj.rotation_euler=(Vector((0,0,1.0))-obj.location).to_track_quat("-Z","Y").to_euler()
 data.energy=power;data.shape="DISK";data.size=size
light("Key",(-3,-4,5),500,4)
light("Fill",(3,1,4),360,4)
light("Rim",(2,3,4),450,2.5)
data=bpy.data.cameras.new("Ice Witch ortho");camera=bpy.data.objects.new("Ice Witch ortho",data)
scene.collection.objects.link(camera);target=Vector((0,0,1.0))
camera.location=(0,-5,3.15);camera.rotation_euler=(target-camera.location).to_track_quat("-Z","Y").to_euler()
data.type="ORTHO";data.ortho_scale=2.35;scene.camera=camera
preview="--preview" in sys.argv
for direction in range(8):
 for animation,count in [("idle",1),("skate",8),("hit",1)]:
  for frame in range(count):
   if preview and (direction!=0 or animation!="skate" or frame!=3):continue
   arm.animation_data.action=actions["Skating"]
   scene.frame_set(0 if animation=="idle" else ([0,9,18,27,36,45,54,63][frame] if animation=="skate" else 4))
   arm.rotation_euler=base.copy();arm.rotation_euler.z+=direction*math.tau/8
   arm.location.z=-0.04 if animation=="hit" else 0.0
   scene.render.filepath=os.path.join(output,f"{animation}_{direction}_{frame}.png")
   bpy.ops.render.render(write_still=True)
   print("ICE_WITCH_FRAME",animation,direction,frame,flush=True)
 if preview:break
print("ICE_WITCH_RENDER_COMPLETE",flush=True)
