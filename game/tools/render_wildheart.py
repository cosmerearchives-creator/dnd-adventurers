"""Render the user's Crimson Wildheart rig with its real pickup/throw animation.
The 13.8 MB source GLB stays in the ignored Source Models folder. Only RGBA sprites ship.
"""
import bpy,math,os,sys
from mathutils import Vector
root=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
source=os.environ.get("WILDHEART_MODEL",os.path.join(root,"Source Models","crimson_wildheart_animated.glb"))
output=os.environ.get("WILDHEART_RENDER_OUTPUT",os.path.join(root,"game","assets","wildheart"))
if not os.path.isfile(source):raise FileNotFoundError(source)
os.makedirs(output,exist_ok=True)
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
bpy.ops.import_scene.gltf(filepath=source)
scene=bpy.context.scene
arm=next(o for o in scene.objects if o.type=="ARMATURE")
mesh=next(o for o in scene.objects if o.type=="MESH" and o.parent==arm)
for o in list(scene.objects):
 if o not in (arm,mesh):bpy.data.objects.remove(o,do_unlink=True)
required=["mixamorig:Hips","mixamorig:RightHand","mixamorig:LeftHand","mixamorig:LeftFoot","mixamorig:RightFoot"]
if len(arm.pose.bones)!=28 or not all(n in arm.pose.bones for n in required):
 raise RuntimeError("Unexpected Wildheart skeleton, stop instead of using a mismatched rig")
actions={a.name:a for a in bpy.data.actions}
throw_name="Female_Crouch_Pick_Throw_Forward"
if not all(n in actions for n in ["Walking",throw_name]):
 raise RuntimeError("Required original Walking/Pickup Throw animation missing")
for t in arm.animation_data.nla_tracks:t.mute=True
arm.rotation_mode="XYZ";base=arm.rotation_euler.copy()
scene.render.engine="BLENDER_EEVEE"
scene.render.resolution_x=320;scene.render.resolution_y=448;scene.render.resolution_percentage=100
scene.render.film_transparent=True;scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA";scene.render.image_settings.color_depth="8"
scene.render.image_settings.compression=55;scene.view_settings.view_transform="AgX"
world=bpy.data.worlds.new("Wildheart studio");scene.world=world;world.use_nodes=True
world.node_tree.nodes["Background"].inputs["Color"].default_value=(0.75,0.79,0.86,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value=0.8
def light(name,loc,power,size):
 data=bpy.data.lights.new(name,"AREA");obj=bpy.data.objects.new(name,data)
 scene.collection.objects.link(obj);obj.location=loc
 obj.rotation_euler=(Vector((0,0,1.0))-obj.location).to_track_quat("-Z","Y").to_euler()
 data.energy=power;data.shape="DISK";data.size=size
light("Key",(-3,-4,5),500,4)
light("Fill",(3,1,4),360,4)
light("Rim",(2,3,4),450,2.5)
data=bpy.data.cameras.new("Wildheart orthographic");camera=bpy.data.objects.new("Wildheart orthographic",data)
scene.collection.objects.link(camera);target=Vector((0,0,1))
camera.location=(0,-5,3.15);camera.rotation_euler=(target-camera.location).to_track_quat("-Z","Y").to_euler()
data.type="ORTHO";data.ortho_scale=2.4;scene.camera=camera
# Pose samples: pickup windup through the forward toss and recovery.
samples={"idle":[0],"walk":[0,3,6,9,12,15,18,21],
         "throw":[0,18,33,48,63,78,94,111],"hit":[4]}
preview="--preview" in sys.argv
for direction in range(8):
 for animation,count in [("idle",1),("walk",8),("throw",8),("hit",1)]:
  for frame in range(count):
   if preview and (direction!=0 or animation!="throw" or frame not in [1,3,5,7]):continue
   arm.animation_data.action=actions[throw_name if animation=="throw" else "Walking"]
   scene.frame_set(samples[animation][frame])
   arm.rotation_euler=base.copy();arm.rotation_euler.z+=direction*math.tau/8
   arm.location.z=-0.04 if animation=="hit" else 0.0
   scene.render.filepath=os.path.join(output,f"{animation}_{direction}_{frame}.png")
   bpy.ops.render.render(write_still=True)
   print("WILDHEART_FRAME",animation,direction,frame,flush=True)
 if preview:break
print("WILDHEART_RENDER_COMPLETE",flush=True)
