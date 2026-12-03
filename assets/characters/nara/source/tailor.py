"""Fit the CC0 ranger garment to Nara's combat skeleton in its bind pose."""
import math
import bpy
import numpy as np
from mathutils import Matrix, Vector

def dress(rig, filename):
    before = set(bpy.data.objects)
    previous_actions = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=str(filename))
    imported = set(bpy.data.objects) - before
    source = next(o for o in imported if o.type == 'ARMATURE')
    flip = Matrix.Rotation(math.pi, 3, 'Z')
    def point(name):
        return flip @ (source.matrix_world @ source.data.bones[name].head_local)
    def transform(start, end, dest):
        b = rig.data.bones[dest]
        axis = point(end) - point(start)
        target = b.tail_local - b.head_local
        turn = axis.rotation_difference(target)
        def fitted(p):
            # Preserve fabric thickness independently of segment length.
            offset = p - point(start)
            parallel = offset.project(axis)
            return b.head_local + turn @ (parallel * (target.length / axis.length) + (offset-parallel)*.97)
        return dest, fitted
    fits = {}
    for s in ('r','l'):
        suffix = '.'+s.upper()
        for a,b,c in [('upperarm','lowerarm','UpperArm'),('lowerarm','hand','Forearm'),('thigh','calf','Thigh'),('calf','foot','Shin')]:
            fits[a+'_'+s] = transform(a+'_'+s,b+'_'+s,c+suffix)
        f = rig.data.bones['Foot'+suffix]
        foot_anchor = f.head_local.copy()
        old = point('foot_'+s)
        fits['foot_'+s] = ('Foot'+suffix, lambda p,o=old,a=foot_anchor: Vector((a.x+(p.x-o.x)*.95, a.y+(p.y-o.y)*.97, .018+p.z*1.10)))
        hand = point('hand_'+s)
        end = rig.data.bones['Forearm'+suffix].tail_local.copy()
        _, fold = fits['lowerarm_'+s]
        fits['hand_'+s] = ('Forearm'+suffix, lambda p,h=hand,e=end,fn=fold: e+(fn(p)-fn(h))*.48+Vector((0,.032,0)))
    def mapping(name):
        if name in fits: return fits[name]
        side = name.rsplit('_',1)[-1]
        if side in ('l','r') and 'ball' in name: return fits['foot_'+side]
        if side in ('l','r') and not name.startswith('clavicle'): return fits['hand_'+side]
        name = 'Hips' if name in ('pelvis','root') else 'Spine'
        return name,lambda p:Vector((p.x*1.16,p.y*.99,p.z*.935))
    for o in list(imported):
        if o.type != 'MESH' or not o.name.startswith('Female_Ranger_') or 'Head_Hood' in o.name: continue
        mesh = o.data.copy()
        fitted = bpy.data.objects.new(o.name.replace('Female_Ranger_', 'Traje | '),mesh)
        bpy.context.scene.collection.objects.link(fitted)
        fitted.parent=rig
        matrix=o.matrix_world.copy()
        assignments=[]
        for v in o.data.vertices:
            p=flip @ (matrix @ v.co)
            position=Vector((0,0,0))
            weights={}
            for g in v.groups:
                if g.weight<=0: continue
                dest,bind=mapping(o.vertex_groups[g.group].name)
                position+=bind(p)*g.weight
                weights[dest]=weights.get(dest,0.)+g.weight
            total=sum(weights.values())
            mesh.vertices[v.index].co=position/total if total else p
            assignments.append(weights)
        # Copied meshes retain deform indices. Clear them before assigning the new palette.
        for old in o.vertex_groups:fitted.vertex_groups.new(name=old.name)
        fitted.vertex_groups.clear()
        groups={}
        for i,weights in enumerate(assignments):
            for name,w in weights.items():
                if name not in groups:groups[name]=fitted.vertex_groups.new(name=name)
                groups[name].add([i],w,'REPLACE')
        mod=fitted.modifiers.new('Costura', 'ARMATURE')
        mod.object=rig
        if mesh.has_custom_normals:
            bpy.context.view_layer.objects.active=fitted
            bpy.ops.mesh.customdata_custom_splitnormals_clear()
        for poly in mesh.polygons:poly.use_smooth=True
    for o in imported:bpy.data.objects.remove(o,do_unlink=True)
    for action in set(bpy.data.actions)-previous_actions:bpy.data.actions.remove(action)
    # Replace the ranger's green dye while preserving seams, weathering and leather.
    dye=next(img for img in bpy.data.images if 'T_Ranger_BaseColor' in img.name)
    rgba=np.empty(len(dye.pixels),dtype=np.float32)
    dye.pixels.foreach_get(rgba)
    rgba=rgba.reshape(-1,4)
    red,green,blue=rgba[:,0],rgba[:,1],rgba[:,2]
    mask=(green>red*1.04)&(green>blue*1.28)
    light=green[mask].copy()
    rgba[mask,:3]=light[:,None]*np.array([.47,.31,.63])
    dye.pixels.foreach_set(rgba.ravel())
    dye.name="Nara_Tecido_Beringela"
    dye.pack()
    for img in bpy.data.images:
        if img.users and img.filepath and not img.packed_file:
            img.pack()
