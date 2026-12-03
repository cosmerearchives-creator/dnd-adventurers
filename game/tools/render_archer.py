import bpy, math, os, sys
from mathutils import Vector, Matrix
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
source=os.environ.get('PLAYER_MODEL',os.path.join(os.environ.get('TEMP','/tmp'),'woman-base-character-rigged.glb'))
bpy.ops.import_scene.gltf(filepath=source)
scene=bpy.context.scene
arm=next(o for o in scene.objects if o.type=='ARMATURE')
mesh=next(o for o in scene.objects if o.type=='MESH' and o.parent==arm)
for o in list(scene.objects):
    if o not in (arm,mesh):
        bpy.data.objects.remove(o,do_unlink=True)
base_rotation=arm.rotation_euler.copy()
arm.rotation_mode='XYZ'
if not arm.animation_data: arm.animation_data_create()
for track in arm.animation_data.nla_tracks:
    track.mute=True
actions={a.name.lower():a for a in bpy.data.actions}
arm.animation_data.action=actions['walk']
scene.frame_set(0)
pose_a={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in arm.pose.bones}
scene.frame_set(12)
pose_b={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in arm.pose.bones}
def neutral_pose():
    arm.animation_data.action=None
    for b in arm.pose.bones:
        a,c=pose_a[b.name],pose_b[b.name]
        b.rotation_mode='QUATERNION'
        b.location=a[0].lerp(c[0],0.5)
        b.rotation_quaternion=a[1].slerp(c[1],0.5)
        b.scale=a[2].lerp(c[2],0.5)
scene.render.engine='BLENDER_EEVEE'
scene.render.resolution_x=320
scene.render.resolution_y=448
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.image_settings.color_depth='8'
scene.render.image_settings.compression=40
scene.render.dither_intensity=0
scene.render.engine='BLENDER_EEVEE'
scene.render.image_settings.color_mode='RGBA'
try: scene.render.image_settings.color_depth='8'
except: pass
scene.view_settings.view_transform='AgX'
world=bpy.data.worlds.new('Studio ambient')
scene.world=world
world.use_nodes=True
world.node_tree.nodes['Background'].inputs['Color'].default_value=(0.75,0.8,0.9,1)
world.node_tree.nodes['Background'].inputs['Strength'].default_value=0.7
def area(name, location, power, size):
    data=bpy.data.lights.new(name,'AREA')
    obj=bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    obj.location=location
    obj.rotation_euler=(Vector((0,0,0.85))-obj.location).to_track_quat('-Z','Y').to_euler()
    data.energy=power
    data.shape='DISK'
    data.size=size
area('soft key',(-3,-4,5),550,4.0)
area('soft fill',(3,1,3),330,4.0)
area('hair rim',(1,3,4),420,2.5)
camera_data=bpy.data.cameras.new('CharacterOrthographic')
camera=bpy.data.objects.new('CharacterOrthographic',camera_data)
scene.collection.objects.link(camera)
target=Vector((0,0,0.85))
camera.location=(0,-5.0,3.15)
camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
camera_data.type='ORTHO'
camera_data.ortho_scale=2.05
scene.camera=camera
# Bow and quiver are built from meshes/curves, so no external accessory download is needed.
def material(name, color, metallic=0.0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    m.use_nodes=True
    bs=m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*color,1)
    bs.inputs["Metallic"].default_value=metallic
    bs.inputs["Roughness"].default_value=0.7
    return m
wood=material("Bow, warm oak",(0.33,0.15,0.065))
cord=material("Bow string",(0.82,0.78,0.63))
leather=material("Quiver leather",(0.18,0.092,0.035))
steel=material("Arrow heads",(0.58,0.65,0.61),0.3)
feather=material("Arrow feathers",(0.83,0.77,0.56))
def tube(name, count, radius, mat):
    curve=bpy.data.curves.new(name,"CURVE")
    curve.dimensions="3D"
    curve.resolution_u=1
    curve.bevel_depth=radius
    curve.bevel_resolution=2
    poly=curve.splines.new("POLY")
    poly.points.add(count-1)
    obj=bpy.data.objects.new(name,curve)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj
def update_tube(obj,coords):
    for p,xyz in zip(obj.data.splines[0].points,coords):
        p.co=(*xyz,1)
bow=tube("Wooden recurve bow",5,0.017,wood)
bowstring=tube("Drawn bowstring",3,0.003,cord)
held_arrow=tube("Nocked arrow",2,0.007,wood)
held_arrow_head=tube("Nocked arrowhead",2,0.009,steel)
bpy.ops.mesh.primitive_cone_add(vertices=12,radius1=0.065,radius2=0.093,depth=0.40)
quiver=bpy.context.object
quiver.name="Back quiver"
quiver.data.materials.append(leather)
bpy.ops.mesh.primitive_torus_add(major_radius=0.077,minor_radius=0.012)
rim=bpy.context.object
rim.name="Quiver trim"
rim.data.materials.append(wood)
quiver_shafts=[]
for n in range(4):
    q=tube("Quiver arrow "+str(n),2,0.007,wood)
    quiver_shafts.append(q)
def update_accessories(direction,animation,frame):
    bpy.context.view_layer.update()
    hand=arm.matrix_world @ arm.pose.bones["LeftHand"].matrix.translation
    rot=direction*math.pi/4
    orient=Matrix.Rotation(rot,3,'Z')
    center=hand+orient @ Vector((0,-0.14,0))
    def at(x,y,z):
        return tuple(center + orient @ Vector((x,y,z)))
    # Recurve profile spans the visible holding hand. String pulls toward the other hand.
    update_tube(bow,[at(-0.03,0,0.33),at(-0.11,0,0.17),at(-0.15,0,0),at(-0.11,0,-0.17),at(-0.03,0,-0.33)])
    drawn=animation=="shoot" and frame==0
    notch=-0.33 if drawn else -0.03
    update_tube(bowstring,[at(-0.03,0,0.33),at(notch,0,0),at(-0.03,0,-0.33)])
    if drawn:
        update_tube(held_arrow,[at(notch,0,0),at(-0.02,-0.41,0)])
        update_tube(held_arrow_head,[at(-0.02,-0.36,0),at(-0.02,-0.44,0)])
        held_arrow.hide_render=False
        held_arrow_head.hide_render=False
    else:
        held_arrow.hide_render=True
        held_arrow_head.hide_render=True
    # Quiver stays on the back, rotating with the model, but not with the arms.
    back=arm.matrix_world @ Vector((23,24,106))
    quiver.location=back
    quiver.rotation_euler=(0.18,0.08,rot+0.25)
    rim.location=back + Vector((0,0,0.20))
    rim.rotation_euler=(0.18,0.08,rot+0.25)
    for j,q in enumerate(quiver_shafts):
        o=orient @ Vector(((j-1.5)*0.025,0.016,0))
        update_tube(q,[tuple(back+o+Vector((0,0,0.12))),tuple(back+o+Vector((0,0,0.43+(j%2)*0.045)))])

output=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'assets','archer')
os.makedirs(output,exist_ok=True)
preview='--preview' in sys.argv
for direction in range(8):
    for animation,count in [('idle',1),('walk',8),('shoot',2),('hit',1)]:
        for frame in range(count):
            if preview and (direction!=0 or animation!='idle'): continue
            if '--preview-shoot' in sys.argv and (direction!=0 or animation!='shoot' or frame!=0): continue
            if '--shoot-only' in sys.argv and animation!='shoot': continue
            if '--static-only' in sys.argv and animation=='walk': continue
            if animation=='walk':
                arm.animation_data.action=actions['walk']
                scene.frame_set(frame*3)
            else:
                neutral_pose()
            arm.rotation_euler=base_rotation.copy()
            arm.rotation_euler.z=base_rotation.z+direction*math.pi/4
            arm.location.z=0.0
            if animation=='hit':
                arm.location.z=-0.045
            if animation=='shoot':
                # Aim forward while preserving the rig, skinning and source textures.
                upper=arm.pose.bones.get('RightArm')
                if upper:
                    mat=upper.matrix.copy()
                    pivot=mat.translation
                    swing=Matrix.Rotation(-1.08 if frame==0 else -0.62,4,'X')
                    upper.matrix=Matrix.Translation(pivot) @ swing @ Matrix.Translation(-pivot) @ mat
                bow_arm=arm.pose.bones.get('LeftArm')
                if bow_arm:
                    mat=bow_arm.matrix.copy()
                    pivot=mat.translation
                    lift=Matrix.Rotation(-0.92,4,'X')
                    bow_arm.matrix=Matrix.Translation(pivot) @ lift @ Matrix.Translation(-pivot) @ mat
            update_accessories(direction,animation,frame)
            scene.render.filepath=os.path.join(output,f'{animation}_{direction}_{frame}.png')
            bpy.ops.render.render(write_still=True)
    if preview or '--preview-shoot' in sys.argv: break
print('COMPLETE', 'preview' if preview else 'archer frames', output)
