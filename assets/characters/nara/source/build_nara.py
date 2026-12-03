"""Build the original Nara character. Run with Blender --background --python."""

from math import exp, atan2, cos, pi, sin, sqrt
from pathlib import Path

import bpy
from mathutils import Euler, Quaternion, Vector


SOURCE = Path(__file__).resolve().parent
OUT = SOURCE.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
scene.render.fps = 30


def material(name, color, metal=0.0, roughness=0.6, glow=0.0):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Emission Color"].default_value = (*color, 1.0)
    shader.inputs["Emission Strength"].default_value = glow
    return mat


cloth = material("01 | Tecido ameixa", (0.055, 0.019, 0.082))
cloak = material("02 | Capuz violeta", (0.168, 0.055, 0.235))
leather = material("03 | Couro tostado", (0.15, 0.060, 0.037))
carbon = material("04 | Fibra escura", (0.032, 0.043, 0.064), 0.15)
steel = material("05 | Aço da Liga", (0.18, 0.31, 0.38), 0.55, 0.34)
edge = material("06 | Aço polido", (0.52, 0.71, 0.76), 0.42, 0.29)
brass = material("07 | Bronze queimado", (0.49, 0.231, 0.076), 0.55, 0.36)
skin = material("08 | Pele", (0.53, 0.258, 0.169))
light = material("09 | Ressonância ciano", (0.025, 0.76, 0.87), 0.15, 0.35, 1.45)
scar = material("10 | Tecido do lenço", (0.105, 0.035, 0.145))


rig_data = bpy.data.armatures.new("Nara | Esqueleto")
rig = bpy.data.objects.new("Nara", rig_data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
rig.show_in_front = False
bpy.ops.object.mode_set(mode="EDIT")


def bone(name, head, tail, parent=None):
    item = rig_data.edit_bones.new(name)
    item.head = head
    item.tail = tail
    if parent:
        item.parent = rig_data.edit_bones[parent]


bone("Root", (0, 0, 0), (0, 0, 0.22))
bone("Hips", (0, 0, 0.87), (0, 0, 1.0), "Root")
bone("Spine", (0, 0, 1.0), (0, 0, 1.41), "Hips")
bone("Head", (0, 0, 1.43), (0, 0, 1.74), "Spine")
for side, sign in (("L", -1), ("R", 1)):
    bone("UpperArm." + side, (sign * .224, 0, 1.36), (sign * .302, .01, 1.14), "Spine")
    bone("Forearm." + side, (sign * .302, .01, 1.14), (sign * .338, .06, .95), "UpperArm." + side)
    bone("Thigh." + side, (sign * .135, 0, .92), (sign * .132, .026, .52), "Hips")
    bone("Shin." + side, (sign * .132, .026, .52), (sign * .144, -.009, .16), "Thigh." + side)
    bone("Foot." + side, (sign * .144, -.009, .16), (sign * .144, .14, .085), "Shin." + side)
bone("Mantle", (0,-.085,1.40),(0,-.17,.78),"Spine")
bone("MantleHem",(0,-.155,1.02),(-.03,-.24,.68),"Mantle")
bone("Ponytail", (.024,-.143,1.69),(.066,-.219,1.40),"Head")
bone("PonytailTip",(.066,-.219,1.40),(.177,-.218,.955),"Ponytail")
bone("WristBow", (-.357,.071,1.035),(-.357,.071,.89),"Forearm.L")
bone("Sword", (.356,.087,.945), (.356,.087,1.045), "Forearm.R")
bpy.ops.object.mode_set(mode="OBJECT")


def finish(obj, name, mat, joint):
    obj.name = name
    obj.data.materials.append(mat)
    group = obj.vertex_groups.new(name=joint)
    group.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    modifier = obj.modifiers.new("Nara | Armadura", "ARMATURE")
    modifier.object = rig
    obj.parent = rig
    return obj


def box(name, location, size, mat, joint, bevel=.012, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    for vertex in obj.data.vertices:
        for axis in range(3):
            vertex.co[axis] *= size[axis]
    obj.rotation_euler = rotation
    if bevel:
        mod = obj.modifiers.new("Arestas facetadas", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return finish(obj, name, mat, joint)


def gem(name, location, scale, mat, joint, subdivisions=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1, location=location)
    obj = bpy.context.object
    for vertex in obj.data.vertices:
        for axis in range(3):
            vertex.co[axis] *= scale[axis]
    return finish(obj, name, mat, joint)


def bar(name, start, end, radius_start, radius_end, mat, joint, sides=6):
    start, end = Vector(start), Vector(end)
    offset = end - start
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius_start, radius2=radius_end,
        depth=offset.length, location=(start + end) * .5,
    )
    obj = bpy.context.object
    obj.rotation_euler = offset.to_track_quat("Z", "Y").to_euler()
    return finish(obj, name, mat, joint)


def surface(name, vertices, faces, mat, joint):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    return finish(obj, name, mat, joint)


def rings(name, profiles, sides, mat, joint):
    vertices, faces = [], []
    for z, x_radius, y_radius in profiles:
        vertices.extend((
            x_radius * cos(2 * pi * i / sides + pi / 8),
            y_radius * sin(2 * pi * i / sides + pi / 8), z,
        ) for i in range(sides))
    faces.append(tuple(reversed(range(sides))))
    for band in range(len(profiles) - 1):
        a, b = band * sides, (band + 1) * sides
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((a + i, a + j, b + j, b + i))
    faces.append(tuple(range(len(vertices) - sides, len(vertices))))
    return surface(name, vertices, faces, mat, joint)


rings("Gibão de batedora", ((.87, .199, .134), (1.04, .176, .115),
      (1.3, .254, .153), (1.4, .192, .106)), 8, cloth, "Spine")
rings("Saia curta de placas", ((.788, .232, .142), (.97, .195, .135)),
      8, leather, "Hips")
rings("Cinto", ((.959, .202, .14), (1.018, .197, .135)), 8, carbon, "Hips")
box("Fivela do cinto", (0, .135, .984), (.082, .046, .054), brass, "Hips")
box("Carga de sucata", (-.192, -.027, .957), (.113, .146, .144), leather, "Hips")
box("Trava da bolsa", (-.219, .047, .97), (.074, .030, .065), brass, "Hips")

vertices = [(-.183, -.145, 1.38), (.144, -.141, 1.39), (-.204, -.17, 1.21),
            (.177, -.206, 1.22), (-.24, -.196, .9), (.136, -.265, .91),
            (-.256, -.213, .727), (.065, -.258, .79), (-.227, -.161, .745),
            (.089, -.215, .81), (-.161, -.115, 1.37), (.126, -.108, 1.38)]
faces = [(0, 2, 3, 1), (2, 4, 5, 3), (4, 6, 7, 5), (6, 8, 9, 7),
         (10, 11, 9, 8), (0, 1, 11, 10), (0, 10, 8, 6, 4, 2), (1, 3, 5, 7, 9, 11)]
surface("Manto curto de reconhecimento", vertices, faces, cloak, "Spine")
bar("Acabamento do manto", (-.204, -.172, 1.302), (-.25, -.215, .745), .017, .012, brass, "Spine")
# Asymmetric folded mantle, gathered at the sternum.
surface("Pala violeta", [(0,.164,1.32),(-.25,.07,1.37),(-.23,-.10,1.37),
        (-.13,-.16,1.29),(-.20,.128,1.12),(-.12,.161,1.25),(0,-.09,1.43)],
        [(0,5,4),(0,4,1),(1,4,2),(2,4,3),(1,2,6),(0,1,6)], cloak,"Spine")
rings("Gola dobrada", ((1.37,.15,.11),(1.42,.17,.12),(1.45,.105,.09)),8,scar,"Spine")
bar("Bandoleira",(.17,.114,1.38),(-.14,.14,1.02),.036,.036,leather,"Spine",4)
gem("Broche",(.025,.173,1.30),(.043,.021,.039),brass,"Spine")
hair = material("Cabelo castanho escuro",(.035,.018,.024))
gem("Rosto", (0,.052,1.55),(.115,.099,.139),skin,"Head",2)
gem("Cabelo curto",(.006,.006,1.625),(.129,.114,.102),hair,"Head",2)
for i,(x,y,z,tilt) in enumerate(((.052,.109,1.646,-.8),(.093,.088,1.609,-.48),
        (.113,.045,1.567,-.19),(-.067,.093,1.669,-.75),(-.10,-.02,1.589,.24),
        (.075,-.067,1.568,-.3),(0,-.079,1.563,.1))):
    lock=gem("Mecha %d"%i,(x,y,z),(.043,.041,.082),hair,"Head")
    lock.rotation_euler.y=tilt
for sign in (-1,1):
    box("Olho",(sign*.044,.144,1.57),(.021,.012,.023),carbon,"Head",.003)
    box("Sobrancelha",(sign*.045,.142,1.591),(.041,.012,.009),hair,"Head",.002,(0,sign*.14,0))
gem("Nariz",(0,.147,1.545),(.019,.022,.025),skin,"Head")
box("Boca",(0,.138,1.511),(.033,.009,.006),leather,"Head",.002)
for i in range(3):
    gem("Contato temporal",(-.091-i*.008,.107-i*.018,1.591+i*.008),(.018,.015,.022),light,"Head")
# Folded scout crossbow on the rear harness.
bar("Coronha dorsal",(-.11,-.275,.93),(.16,-.22,1.47),.041,.03,leather,"Spine")
for sign in (-1,1):
    root=(.14,-.235,1.44)
    elbow=(.14+sign*.115,-.243,1.48-sign*.05)
    tip=(.14+sign*.19,-.248,1.425-sign*.085)
    bar("Arco dorsal",root,elbow,.023,.018,steel,"Spine")
    bar("Lâmina do arco",elbow,tip,.018,.009,steel,"Spine")
    bar("Corda",tip,(.04,-.27,1.23),.003,.003,carbon,"Spine")

for side, sign in (("L", -1), ("R", 1)):
    upper, fore = "UpperArm." + side, "Forearm." + side
    thigh, shin, foot = "Thigh." + side, "Shin." + side, "Foot." + side
    bar("Manga " + side, (sign*.223, 0, 1.359), (sign*.303, .009, 1.139),
        .090, .066, cloth, upper)
    padding = steel if side == "R" else cloak
    box("Ombreira " + side, (sign*.235, .018, 1.338), (.182, .199, .123 if side == "R" else .075),
        padding, upper, .026, (0, sign*.29, 0))
    bar("Antebraço " + side, (sign*.307, .01, 1.14), (sign*.34, .064, .967),
        .067, .049, carbon, fore)
    box("Braçadeira " + side, (sign*.337, .057, 1.046), (.112, .118, .126),
        steel if side == "L" else leather, fore, .019, (0, sign*.15, 0))
    box("Luva " + side, (sign*.343, .074, .949), (.097, .106, .103), leather, fore)
    bar("Calça " + side, (sign*.128, 0, .926), (sign*.133, .024, .514),
        .110, .079, cloth, thigh, 8)
    box("Aljava lateral " + side, (sign*.169, .096, .758), (.093, .056, .192),
        carbon, thigh, .017, (0, sign*.10, 0))
    bar("Tíbia " + side, (sign*.132, .027, .526), (sign*.143, -.011, .139),
        .077, .064, leather, shin, 8)
    box("Joelho " + side, (sign*.132, .089, .508), (.133, .067, .132), steel, shin, .021)
    box("Fíbula " + side, (sign*.143, .062, .327), (.093, .055, .22), carbon, shin, .018)
    box("Bota " + side, (sign*.144, .051, .102), (.163, .275, .175), leather, foot, .023)
    box("Sola " + side, (sign*.144, .052, .024), (.173, .282, .048), carbon, foot, .011)
    box("Biqueira " + side, (sign*.144, .153, .093), (.14, .101, .074), steel, foot, .015)

for i in range(3):
    box("Faixa de implante %d" % i, (-.396, .064, 1.009 + i*.035),
        (.026, .102, .02), light, "Forearm.L", .004)
box("Sigilo da Liga", (-.243, .122, 1.358), (.083, .018, .025), brass, "UpperArm.L", .004)

# Handheld broken-tip sword with a bright channel and faceted beveled edges.
joint = "Forearm.R"
grip = Vector((.356, .087, .945))
blade_axis = Vector((.58, .60, -.55)).normalized()
blade_side = blade_axis.cross(Vector((0, 1, 0))).normalized()
blade_normal = blade_side.cross(blade_axis).normalized()


def sword_point(depth, width=0.0, thickness=0.0):
    return tuple(grip + blade_axis * (depth * .70) + blade_side * (width * .58) + blade_normal * (thickness * .70))


bar("Cabo isolado", sword_point(-.12), sword_point(.12), .025, .022, carbon, joint, 8)
gem("Pomo de cobre", sword_point(-.139), (.037, .034, .039), brass, joint)
bar("Guarda da espada", sword_point(.114, -.098), sword_point(.114, .098), .018, .022, brass, joint, 5)
for hand in (-1, 1):
    bar("Ponta da guarda " + str(hand), sword_point(.114, hand*.091),
        sword_point(.152, hand*.103), .023, .008, brass, joint, 5)
blade_vertices, blade_faces = [], []
for depth, half, thick in ((.13,.060,.024),(.23,.077,.025),(.59,.062,.020),(.67,.039,.015),(.75,.004,.003)):
    blade_vertices.extend((sword_point(depth,-half), sword_point(depth,0,thick),
                           sword_point(depth,half), sword_point(depth,0,-thick)))
for band in range(4):
    for i in range(4):
        j = (i + 1) % 4
        blade_faces.append((band*4+i, band*4+j, (band+1)*4+j, (band+1)*4+i))
blade_faces.extend(((3,2,1,0),(16,17,18,19)))
blade = surface("Espada | Lâmina facetada", blade_vertices, blade_faces, steel, joint)
blade.data.materials.append(edge)
for polygon in blade.data.polygons:
    polygon.material_index = polygon.index % 2
for flip in (-1, 1):
    bar("Espada | Trilho de ressonância " + str(flip), sword_point(.207, 0, flip*.025),
        sword_point(.606, 0, flip*.020), .013, .007, light, joint, 5)

# Original travelling duelist, built in the combat rig's bind coordinates.
for obj in list(rig.children):
    if obj.type=="MESH" and not obj.name.startswith(("Cabo isolado","Pomo de cobre","Guarda da espada","Ponta da guarda","Espada |")):
        bpy.data.objects.remove(obj,do_unlink=True)

ocean=material("Lã azul-petróleo",(.021,.114,.124),0,.91)
lining=material("Forro azul profundo",(.013,.039,.051),0,.85)
storm=material("Calça de sarja",(.038,.053,.070),0,.86)
wine=material("Vermelhão de garança",(.45,.037,.041),0,.88)
redfold=material("Sombra de garança",(.22,.015,.028),0,.86)
ivory=material("Linho cru",(.77,.64,.43),0,.84)
silver=material("Cabelo de prata",(.49,.57,.62),.025,.68)
lavender=material("Prata em sombra",(.30,.35,.40),0,.62)
highlight=material("Luz no cabelo",(.74,.79,.78),0,.62)
umber=material("Pele de cobre",(.47,.219,.133),0,.70)
brow=material("Sobrancelhas",(.065,.036,.04))
iris=material("Íris verde",(.025,.16,.13))
sole=material("Couro encerado",(.057,.031,.029),0,.51)
lip=material("Lábios",(.285,.081,.065))

def loft(name,rows,paint,joint,sides=14,smooth=False):
    # Horizontal sections give the face, garments and limbs different silhouettes.
    points=[(x+rx*cos(2*pi*j/sides),y+ry*sin(2*pi*j/sides),z)
            for x,y,z,rx,ry in rows for j in range(sides)]
    faces=[tuple(reversed(range(sides)))]
    for k in range(len(rows)-1):
        for j in range(sides):
            a=k*sides+j;b=k*sides+(j+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.append(tuple(range(len(points)-sides,len(points))))
    obj=surface(name,points,faces,paint,joint)
    if smooth:
        for poly in obj.data.polygons:poly.use_smooth=True
    return obj

def panel(name,points,mat,bone):
    return surface(name,points,[(0,i,i+1) for i in range(1,len(points)-1)],mat,bone)

def blend_joint(mesh, parent, child, lower, upper):
    child_group=mesh.vertex_groups.get(child) or mesh.vertex_groups.new(name=child)
    for vertex in mesh.data.vertices:
        t=max(0.,min(1.,(upper-vertex.co.z)/(upper-lower)))
        weight=t*t*(3.-2.*t)
        mesh.vertex_groups[parent].add([vertex.index],1-weight,"REPLACE")
        child_group.add([vertex.index],weight,"REPLACE")

coat_rows=[(0,0,.858,.197,.129),(0,0,.957,.175,.127),(0,0,1.052,.145,.110),
           (0,.004,1.15,.162,.124),(0,.008,1.254,.195,.143),(0,0,1.335,.222,.121),(0,0,1.393,.153,.098)]
torso=loft("Casaca da vigia",coat_rows,ocean,"Spine",20,True)

def coat_front(x,z):
    for low,high in zip(coat_rows,coat_rows[1:]):
        if z<=high[2]:
            t=max(0.,(z-low[2])/(high[2]-low[2]))
            cy,rx,ry=[low[i]+t*(high[i]-low[i]) for i in (1,3,4)]
            return cy+ry*sqrt(max(0.,1-(x/rx)**2))
    return .085

hips_group=torso.vertex_groups.new(name="Hips")
for v in torso.data.vertices:
    w=max(0.,min(1.,(1.085-v.co.z)/.18))
    torso.vertex_groups["Spine"].add([v.index],1.-w,"REPLACE")
    hips_group.add([v.index],w,"REPLACE")
loft("Pescoço",[(0,.004,1.38,.058,.054),(0,.01,1.51,.059,.062)],umber,"Head",16,True)
for side,sg in [('R',1),('L',-1)]:
    def sections(rows):
        return [(sg*x,y,z,rx,ry) for x,y,z,rx,ry in rows]
    breeches=loft("Culote "+side,sections([(.133,.023,.459,.063,.067),(.132,.028,.495,.071,.076),(.132,.031,.528,.073,.079),(.137,.018,.58,.076,.086),(.139,.008,.70,.09,.102),(.13,.004,.835,.104,.109),(.11,0,.936,.104,.096)]),storm,"Thigh."+side,14,True)
    blend_joint(breeches,"Thigh."+side,"Shin."+side,.477,.567)
    loft("Bota "+side,sections([(.144,.009,.10,.065,.067),(.145,0,.17,.064,.065),(.141,.009,.25,.064,.073),(.14,.01,.36,.079,.084),(.132,.026,.507,.074,.078)]),sole,"Shin."+side,14,True)
    loft("Vira da bota "+side,sections([(.134,.026,.425,.081,.084),(.134,.026,.478,.085,.088),(.132,.026,.493,.078,.08)]),leather,"Shin."+side)
    loft("Sapato "+side,sections([(.145,.063,.018,.07,.134),(.145,.065,.046,.074,.137),(.145,.056,.09,.071,.128),(.144,.01,.153,.062,.071)]),sole,"Foot."+side,14,True)
    sleeve=loft("Manga "+side,sections([(.308,.019,1.091,.056,.061),(.302,.012,1.123,.063,.069),(.299,.009,1.153,.068,.076),(.279,.009,1.204,.074,.078),(.249,-.002,1.294,.088,.096),(.222,-.004,1.368,.093,.092),(.204,-.003,1.409,.066,.061)]),ocean,"UpperArm."+side,14,True)
    blend_joint(sleeve,"UpperArm."+side,"Forearm."+side,1.105,1.181)
    loft("Luva longa "+side,sections([(.337,.059,.945,.046,.043),(.325,.042,1.01,.051,.053),(.309,.023,1.098,.063,.064),(.30,.017,1.152,.064,.067)]),sole,"Forearm."+side,14,True)
    hand="Forearm."+side
    loft("Palma da luva "+side,sections([(.343,.077,.907,.038,.031),(.343,.076,.922,.046,.039),
         (.341,.070,.946,.047,.039),(.338,.062,.965,.038,.032)]),sole,hand,12,True)
    # Stagger the curled fingers along the grip rather than stacking them at the wrist.
    for finger in range(4):
        t=finger/3
        x=.319+t*.052
        tip=.892+(.009 if finger==3 else .004 if finger==0 else 0)
        loft("Dedo da luva "+side,sections([(x,.089,tip,.007,.009),(x,.096,tip+.008,.010,.013),
             (x,.087,.912+.004*t,.0105,.016),(x,.076,.927+.004*t,.010,.013)]),leather,hand,10,True)
    bar("Polegar "+side,(sg*.310,.083,.950),(sg*.313,.109,.929),.017,.014,sole,hand,9)
    bar("Falange do polegar "+side,(sg*.313,.109,.929),(sg*.331,.115,.919),.014,.010,leather,hand,9)
    for z in [1.08,1.115]:
        x=.308 if z<1.10 else .302
        loft("Galão do punho",sections([(x,.026,z,.065,.068),(x,.026,z+.009,.065,.068)]),brass,"Forearm."+side)
    lapel=[]
    for z,inner,outer in [(1.38,.074,.116),(1.343,.099,.162),(1.322,.095,.146),
                          (1.311,.089,.118),(1.304,.086,.132),(1.27,.070,.107),
                          (1.232,.050,.081),(1.19,.031,.047),(1.158,.016,.018)]:
        for x in [inner,outer]:
            lapel.append((sg*x,coat_front(x,z)+.004,z))
    surface("Lapela de linho",lapel,[(2*k,2*k+1,2*k+3,2*k+2) for k in range(8)],ivory,"Spine")
    for z in [1.12,1.17,1.22]:
        gem("Botão",(sg*.052,coat_front(.052,z)+.004,z),(.008,.005,.009),brass,"Spine",2)
loft("Faixa",[(0,0,1.003,.163,.124),(0,.003,1.084,.153,.124)],redfold,"Hips",18)
box("Fivela",(.044,.134,1.052),(.066,.021,.044),brass,"Hips",.008)
# The long split back of the coat clears both knees through the running stride.
for sg in [-1,1]:
    rows=[(.99,.16,.124),(.852,.252,.164),(.69,.267,.20),(.55,.272,.244)]
    vs=[]
    for row,(z,rx,ry) in enumerate(rows):
        for j in range(8):
            a=-.44+j*1.95/7
            vs.append((sg*rx*cos(a),-ry*sin(a)-row*.016,z+row*.047*(1-j/7)))
    fs=[(k*8+j,k*8+j+1,(k+1)*8+j+1,(k+1)*8+j) for k in range(3) for j in range(7)]
    skirt=surface("Fralda de viagem",vs,fs,ocean,"Hips")
    skirt.data.materials.append(lining);skirt.data.materials.append(ivory)
    for poly in skirt.data.polygons:poly.material_index=2 if poly.index%7==0 else int(poly.index%7==5)
    follow=skirt.vertex_groups.new(name="Thigh."+("R" if sg==1 else "L"))
    for v in skirt.data.vertices:
        w=min(.98,max(0.,(.98-v.co.z)/.164))
        skirt.vertex_groups["Hips"].add([v.index],1-w,"REPLACE")
        follow.add([v.index],w,"REPLACE")
# Model the facial planes on the same continuous surface as the nose and jaw.
# Each section gives height, half-width, depth and forward offset, in bind space.
head_profile=[(1.466,.029,.040,.040),(1.481,.053,.064,.034),(1.505,.080,.081,.023),
              (1.535,.103,.093,.016),(1.560,.116,.101,.012),(1.581,.118,.103,.013),
              (1.612,.119,.107,.010),(1.653,.116,.106,.005),(1.690,.102,.094,0),
              (1.723,.069,.064,0),(1.741,.026,.036,-.008)]

def head_section(z):
    for low,high in zip(head_profile,head_profile[1:]):
        if z<=high[0]:
            t=max(0.,(z-low[0])/(high[0]-low[0]))
            return [low[i]+t*(high[i]-low[i]) for i in (1,2,3)]
    return head_profile[-1][1:]

def facial_relief(x,z):
    def mound(cx,cz,w,h):
        return exp(-((abs(x)-cx)/w)**2-((z-cz)/h)**2)
    return (.010*mound(.067,1.552,.038,.023)-.008*mound(.052,1.578,.032,.014)
            +.009*mound(.054,1.602,.040,.014)+.022*mound(0,1.568,.013,.036)
            +.031*mound(0,1.545,.017,.012)+.010*mound(.015,1.539,.010,.009)
            +.005*mound(.012,1.517,.033,.014)+.007*mound(0,1.485,.030,.013))

def face_depth(x,z):
    width,depth,offset=head_section(z)
    return offset+depth*sqrt(max(0.,1-(x/width)**2))+facial_relief(x,z)

levels=sorted(set([r[0] for r in head_profile]+[1.472+i*.005 for i in range(48)]))
count=64
points=[]
for z in levels:
    width,depth,offset=head_section(z)
    for j in range(count):
        angle=2*pi*j/count
        x=width*cos(angle)
        y=offset+depth*sin(angle)
        if sin(angle)>0:
            y+=facial_relief(x,z)*min(1.,sin(angle)*4)
        points.append((x,y,z))
faces=[(k*count+j,k*count+(j+1)%count,(k+1)*count+(j+1)%count,(k+1)*count+j)
       for k in range(len(levels)-1) for j in range(count)]
face=surface("Rosto esculpido",points,faces+[tuple(reversed(range(count))),tuple(range(len(points)-count,len(points)))],umber,"Head")
for poly in face.data.polygons:poly.use_smooth=True

# Sample the skin beneath the eyelids, brows and lips so they follow the cheeks in profile.
def face_ribbon(name,knots,paint):
    pts=[]
    for x,z,half,rise in knots:
        for dz in [-half,half]:
            pts.append((x,face_depth(x,z+dz)+rise,z+dz))
    return surface(name,pts,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(knots)-1)],paint,"Head")

for sg in [-1,1]:
    gem("Orelha",(sg*.115,.007,1.548),(.025,.029,.041),umber,"Head",2)
    eye=[]
    upper=[]
    for j in range(15):
        t=j/14
        x=sg*(.021+.061*t)
        arch=sin(pi*t)
        z=1.575+.004*t
        for h in [-.0075,0,.0105]:
            zz=z+h*arch
            eye.append((x,face_depth(x,zz)+.003+.005*arch*(1-abs(h)/.014),zz))
        upper.append((x,z+.0105*arch,.001+.0017*arch,.0055))
    sclera=surface("Olho amendoado",eye,[(3*j+k,3*j+k+1,3*j+k+4,3*j+k+3)
                   for j in range(14) for k in range(2)],ivory,"Head")
    for poly in sclera.data.polygons:poly.use_smooth=True
    x=sg*.050
    z=1.578
    depth=face_depth(x,z)+.009
    for name,dx,dz,rx,rz,mat,dy in [("Íris",0,0,.0118,.0088,iris,0),("Pupila",0,0,.0048,.007,brow,.002),
                                     ("Reflexo",.003,.003,.0023,.0022,highlight,.0038)]:
        dot=gem(name,(x+dx,depth+dy,z+dz),(rx,.0028,rz),mat,"Head",2)
        dot.rotation_euler.z=sg*-.34
    face_ribbon("Linha das pestanas",upper,brow)
    face_ribbon("Sobrancelha desenhada",[(sg*x,z+(sg*.0015),h,.0035) for x,z,h in
                [(.021,1.598,.0025),(.037,1.602,.0048),(.060,1.606,.0043),(.077,1.605,.0028),(.089,1.601,.0007)]],brow)
    x=sg*.011
    gem("Narina",(x,face_depth(x,1.537)+.001,1.537),(.004,.002,.0018),lip,"Head",2)
face_ribbon("Lábio superior",[(x,z,h,.0025) for x,z,h in [(-.028,1.516,.0006),(-.014,1.518,.0025),
            (-.006,1.519,.0034),(0,1.518,.002),(.007,1.519,.0034),(.016,1.518,.0023),(.028,1.517,.0005)]],lip)
face_ribbon("Lábio inferior",[(-.023,1.514,.0005,.003),(0,1.512,.0034,.004),(.023,1.515,.0005,.003)],lip)
gem("Argola de âmbar",(-.126,.013,1.503),(.015,.012,.025),brass,"Head",2)
# Silver hair gathered high, with two loose locks framing the face.
loft("Coroa de prata",[(0,-.029,1.565,.112,.088),(0,-.024,1.633,.137,.119),
    (0,-.022,1.685,.138,.123),(.005,-.031,1.733,.111,.102),
    (.012,-.046,1.761,.067,.069),(.012,-.05,1.772,.012,.014)],silver,"Head",22,True)

def hair_lock(name,rows,paint,follow=False):
    mesh=loft(name,rows,paint,"Head",10,True)
    if follow:
        upper=mesh.vertex_groups.new(name="Ponytail")
        tip=mesh.vertex_groups.new(name="PonytailTip")
        for vertex in mesh.data.vertices:
            z=vertex.co.z
            root_weight=min(1.,max(0.,(z-1.61)/.08))
            tip_weight=min(1.,max(0.,(1.49-z)/.18))
            mesh.vertex_groups["Head"].add([vertex.index],root_weight,"REPLACE")
            upper.add([vertex.index],1-root_weight-tip_weight,"REPLACE")
            tip.add([vertex.index],tip_weight,"REPLACE")

# Sweep broad, tapered sections from a side part. Their common root lies inside the crown.
for i,(end_x,end_z) in enumerate([(-.121,1.553),(-.105,1.591),(-.081,1.608),(-.048,1.620),
                                  (-.012,1.624),(.025,1.633),(.062,1.639),(.096,1.627)]):
    pts=[]
    for k,(t,z,cy,width) in enumerate([(0,1.752,-.035,.014),(.27,1.744,.018,.022),
                                      (.58,1.713,.068,.025),(.83,1.677,.095,.024),(1,end_z,.105,.0015)]):
        x=.065*(1-t)+t*end_x+.023*sin(pi*t)
        if k==3:z+=.36*(end_z-1.622)
        for edge in [-1,0,1]:
            xx=x+width*edge
            y=cy*sqrt(max(.06,1-(xx/.142)**2))+.010*(1-abs(edge))
            pts.append((xx,y,z+(.005*(1-abs(edge)) if k<4 else 0)))
    lock=surface("Franja penteada",pts,[(3*k+j,3*k+j+1,3*k+j+4,3*k+j+3) for k in range(4) for j in (0,1)],silver,"Head")
    for poly in lock.data.polygons:poly.use_smooth=True
for sign in [-1,1]:
    hair_lock("Madeixa junto ao rosto",[(sign*.146,.083,1.315 if sign<0 else 1.435,.004,.004),
        (sign*.13,.072,1.455,.024,.020),(sign*.137,.050,1.54,.032,.032),
        (sign*.122,.045,1.634,.038,.049),(sign*.09,.023,1.70,.037,.039)],silver)

for sign in [-1,1]:
    for n in range(3):
        a=.10+n*.32
        points=[]
        for k,(rx,ry,z,cy) in enumerate([(.136,.119,1.637,-.024),(.139,.124,1.68,-.022),
                                         (.12,.108,1.72,-.03),(.085,.078,1.749,-.041),
                                         (.062,.065,1.752,-.055)]):
            angle=a-k*.29
            for da in [-.054,.054]:
                points.append((sign*(rx+.002)*cos(angle+da),cy+(ry+.002)*sin(angle+da),z))
        surface("Reflexo penteado",points,[(2*k,2*k+1,2*k+3,2*k+2) for k in range(4)],
                lavender if n==0 else highlight,"Head")

# The ponytail arcs away from the scarf, then narrows into separate tips.
tail_sections=[(.177,-.218,.955,.004,.005),(.185,-.227,1.035,.034,.025),
    (.144,-.238,1.17,.064,.048),(.089,-.241,1.30,.082,.057),
    (.061,-.215,1.44,.089,.066),(.048,-.192,1.566,.083,.063),
    (.035,-.171,1.661,.069,.052),(.021,-.136,1.708,.045,.038)]
hair_lock("Cauda longa",tail_sections,silver,True)
for i,angle in enumerate([-.9,-1.58,-2.32,.15,2.7]):
    rows=[]
    for k,(x,y,z,rx,ry) in enumerate(tail_sections):
        turn=angle+(1-k/7)*.94
        rows.append((x+cos(turn)*rx*.83,y+sin(turn)*ry*.86,z+(1-k/7)**3*(i-2)*.035,
                     max(.002,rx*.27),max(.002,ry*.24)))
    hair_lock("Ondulação da cauda",rows,[highlight,lavender,silver,lavender,silver][i],True)
gem("Presilha de bronze",(.024,-.143,1.69),(.065,.044,.044),brass,"Head",2)
gem("Pedra da presilha",(.066,-.17,1.701),(.018,.014,.020),iris,"Head",2)

# Leather map case, with a flap and a small brass clasp at the belt.
box("Bolsa de cartas",(-.143,.080,.973),(.108,.066,.115),sole,"Hips",.016)
box("Aba da bolsa",(-.143,.111,.992),(.113,.022,.051),leather,"Hips",.009)
gem("Fecho da bolsa",(-.143,.126,.984),(.012,.007,.011),brass,"Hips",2)
# A long scarf, knotted at the shoulder, moves on the two fabric bones.
collar_rows=[(1.313,.148,.103),(1.336,.154,.122),(1.349,.154,.130),
             (1.366,.14,.121),(1.382,.139,.117),(1.395,.129,.108),(1.428,.091,.082)]
points=[]
for k,(z,rx,ry) in enumerate(collar_rows):
    for j in range(32):
        a=2*pi*j/32
        drape=max(0.,sin(a+.32))
        drop=(1-k/(len(collar_rows)-1))*.102*drape**4
        points.append((rx*cos(a),.006+ry*sin(a)+.056*drape*(1-k/6),z-drop+.008*cos(a+k*.44)))
collar=surface("Lenço drapeado",points,[(k*32+j,k*32+(j+1)%32,(k+1)*32+(j+1)%32,(k+1)*32+j)
               for k in range(6) for j in range(32)],wine,"Spine")
collar.data.materials.append(redfold)
for poly in collar.data.polygons:
    poly.use_smooth=True
    poly.material_index=int(poly.index//32==2)
gem("Nó do lenço",(-.128,-.054,1.366),(.061,.049,.047),redfold,"Spine",2)
for j in range(2):
    vs=[]
    for k,(x,y,z,w) in enumerate([(-.128,-.061,1.37,.035),(-.14,-.143,1.29,.065),(-.097,-.171,1.12,.068),(-.032,-.206,.96,.063),(.01,-.235,.82,.046),(.045,-.25,.746,.006)]):
        x+=j*(.035+k*.012);z+=j*k*.023
        vs.extend([(x-w,y,z),(x,y-.018,z+.01),(x+w,y,z-.013)])
    fs=[(3*k+m,3*k+m+1,3*k+m+4,3*k+m+3) for k in range(5) for m in range(2)]
    tail=surface("Ponta do lenço",vs,fs,wine,"Spine")
    tail.data.materials.append(redfold)
    for p in tail.data.polygons:p.material_index=p.index%2
    mid=tail.vertex_groups.new(name="Mantle");tip=tail.vertex_groups.new(name="MantleHem")
    for v in tail.data.vertices:
        w=min(1.,max(0.,(1.35-v.co.z)*4));h=w*min(.94,max(0.,(1.12-v.co.z)*2.9))
        tail.vertex_groups["Spine"].add([v.index],1-w,"REPLACE")
        mid.add([v.index],w-h,"REPLACE");tip.add([v.index],h,"REPLACE")
for layer,(x,z,rx,ry,h) in enumerate([(.264,1.294,.090,.097,.050),
                                          (.247,1.323,.100,.108,.053),(.232,1.350,.103,.112,.077)]):
    rows=[(x,0,z,rx*.88,ry*.87),(x,0,z+.006,rx,ry),(x-.003,0,z+.016,rx,ry),
          (x-.009,0,z+h*.76,rx*.77,ry*.74),(x-.015,0,z+h,rx*.37,ry*.34)]
    armor=loft("Lâmina articulada da ombreira",rows,lining,"UpperArm.R",18,True)
    armor.data.materials.append(brass)
    for poly in armor.data.polygons:
        if 1<=poly.index<=36:poly.material_index=1
    for sign in [-1,1]:
        gem("Rebite de articulação",(x+.022,sign*ry*.98,z+.014),(.008,.005,.008),brass,"UpperArm.R",2)
# Compact left gauntlet bow. In the bind pose the rail points down the arm.
bow_joint="WristBow"
rail_x,rail_y=-.357,.101
bar("Trilho da besta",(rail_x,rail_y,1.12),(rail_x,rail_y,.854),.030,.021,steel,bow_joint,8)
bar("Canal de cobre",(rail_x,rail_y+.019,1.11),(rail_x,rail_y+.019,.865),.010,.007,brass,bow_joint)
for sign in [-1,1]:
    elbow=(rail_x+sign*.089,rail_y,.936)
    tip=(rail_x+sign*.128,rail_y,.973)
    bar("Lâmina de mola",(rail_x,rail_y,.914),elbow,.019,.014,brass,bow_joint)
    bar("Ponta da mola",elbow,tip,.014,.007,steel,bow_joint)
    bar("Corda de besta",tip,(rail_x,rail_y,1.058),.004,.004,sole,bow_joint)
gem("Cristal de disparo",(rail_x,rail_y+.026,.897),(.013,.009,.022),light,bow_joint,2)

# A quilted shoulder cape carries the foundry's stepped-flame device.
enamel=material("Esmalte de maré",(.037,.245,.239),.2,.43)
stitch=material("Galão de açafrão",(.68,.357,.112),.2,.58)
for side,sign in (("L",-1),("R",1)):
    # Layered boot guards follow the calf through both extremes of the stride.
    rows=[(.143,.065,.168,.025,.012),(.141,.077,.245,.049,.025),
          (.138,.085,.382,.060,.029),(.135,.089,.42,.045,.021)]
    loft("Greva de viagem "+side,[(sign*x,y,z,rx,ry) for x,y,z,rx,ry in rows],lining,"Shin."+side,10)
    for z,x,y in ((.195,.144,.01),(.375,.137,.014)):
        loft("Tira de sela "+side,[(sign*x,y,z,.079,.087),(sign*x,y,z+.014,.080,.088)],leather,"Shin."+side,14)
        box("Passador "+side,(sign*(x+.068),.052,z+.008),(.021,.031,.021),brass,"Shin."+side,.003)

# A scalloped half-cape hangs over the left sleeve. Its ridged hem reads at game distance.
rows=[(-.205,-.005,1.417,.061,.068),(-.228,-.007,1.398,.096,.104),
      (-.253,-.011,1.342,.116,.114),(-.268,-.006,1.284,.113,.115)]
pts=[]
for k,(x,y,z,rx,ry) in enumerate(rows):
    for j in range(24):
        angle=2*pi*j/24
        fold=1+.042*cos(6*angle)
        pts.append((x+rx*cos(angle)*fold,y+ry*sin(angle)*fold,z+(.018*cos(3*angle) if k==3 else 0)))
hem=pts[-24:]
pts.extend((x,y,z-.014) for x,y,z in hem)
cape=surface("Pelerine de sentinela",pts,[(k*24+j,k*24+(j+1)%24,(k+1)*24+(j+1)%24,(k+1)*24+j)
             for k in range(4) for j in range(24)]+[tuple(reversed(range(24)))],enamel,"UpperArm.L")
cape.data.materials.append(stitch)
for face in cape.data.polygons:
    face.material_index=int(72<=face.index<96)

# Conform the baldric to the front of the jacket and frame its square clasp.
strap_rows=[(-.153,.081,1.371),(-.115,.132,1.315),(-.05,.152,1.257),
           (.018,.151,1.196),(.084,.123,1.125),(.133,.096,1.063)]
pts=[]
for x,y,z in strap_rows:
    pts.extend([(x-.016,y+.005,z-.012),(x+.016,y+.005,z+.012)])
surface("Talabarte diagonal",pts,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(strap_rows)-1)],leather,"Spine")
gem("Selo de guilda",(-.077,.157,1.278),(.032,.009,.033),brass,"Spine",2)
gem("Esmalte do selo",(-.077,.165,1.278),(.021,.006,.022),enamel,"Spine",2)
panel("Chama do selo",[(-.087,.172,1.273),(-.077,.172,1.291),(-.069,.172,1.273),
                       (-.077,.172,1.267)],ivory,"Spine")
# Preserve all named editable pieces while exporting a single skeleton.
for obj in list(rig.children):
    if obj.type != "MESH":
        continue
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if obj.data.polygons:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")


def parent_rest_matrix(joint):
    """Place a joint's rest axes under its parent's current pose."""
    if joint.parent is None:
        return joint.bone.matrix_local
    return joint.parent.matrix @ joint.parent.bone.matrix_local.inverted() @ joint.bone.matrix_local


def turn_in_rest_axes(name, angles):
    """Describe a body turn on Blender X/Y/Z instead of each joint's local axes."""
    joint = rig.pose.bones[name]
    rest = joint.bone.matrix_local.to_quaternion()
    joint.rotation_quaternion = rest.inverted() @ Euler(angles).to_quaternion() @ rest


def aim_joint(joint, target, sword_direction=None):
    inherited = parent_rest_matrix(joint)
    orientation = inherited.to_quaternion()
    aim = (target - inherited.translation).normalized()
    posed = (orientation @ Vector((0, 1, 0))).rotation_difference(aim) @ orientation

    if sword_direction is not None:
        rest_blade = joint.bone.matrix_local.to_quaternion().inverted() @ blade_axis
        current = posed @ rest_blade
        desired = Vector(sword_direction)
        current -= aim * current.dot(aim)
        desired -= aim * desired.dot(aim)
        if current.length_squared > 0.0001 and desired.length_squared > 0.0001:
            twist = atan2(aim.dot(current.cross(desired)), current.dot(desired))
            posed = Quaternion(aim, twist) @ posed

    joint.rotation_quaternion = orientation.inverted() @ posed
    bpy.context.view_layer.update()


def pose_limb(upper_name, lower_name, target, bend, sword_direction=None):
    """Solve a two-joint chain with a consistent elbow or knee bend direction."""
    upper = rig.pose.bones[upper_name]
    lower = rig.pose.bones[lower_name]
    start = upper.head.copy()
    offset = Vector(target) - start
    direction = offset.normalized()
    a, b = upper.bone.length, lower.bone.length
    distance = max(abs(a - b) + .001, min(a + b - .001, offset.length))
    projected = (distance ** 2 + a ** 2 - b ** 2) / (2 * distance)
    bend = Vector(bend)
    bend = (bend - direction * direction.dot(bend)).normalized()
    middle = start + direction * projected + bend * sqrt(max(0, a ** 2 - projected ** 2))
    aim_joint(upper, middle)
    aim_joint(lower, start + direction * distance, sword_direction)


def pose_leg(side, target, toe_pitch):
    pose_limb("Thigh." + side, "Shin." + side, target, (0, 1, 0))
    foot = rig.pose.bones["Foot." + side]
    current = parent_rest_matrix(foot).to_quaternion()
    desired = Quaternion((1, 0, 0), toe_pitch) @ foot.bone.matrix_local.to_quaternion()
    foot.rotation_quaternion = current.inverted() @ desired


def stance(hips=(0, 0, 0), spine=(0, 0, 0), head=(0, 0, 0), hip_turn=0.0,
           legs=None, left_hand=None, right_hand=None, sword_direction=None):
    hip_bone = rig.pose.bones["Hips"]
    hip_bone.location = hip_bone.bone.matrix_local.to_quaternion().inverted() @ Vector(hips)
    turn_in_rest_axes("Hips", (0, 0, hip_turn))
    turn_in_rest_axes("Spine", spine)
    turn_in_rest_axes("Head", head)
    bpy.context.view_layer.update()
    if legs:
        for side, (x, y, z, pitch) in zip(("L", "R"), legs):
            pose_leg(side, (x, y, z), pitch)
    if left_hand:
        pose_limb("UpperArm.L", "Forearm.L", left_hand, (-1, -.25, -.12))
    if right_hand:
        pose_limb("UpperArm.R", "Forearm.R", right_hand, (1, -.35, -.25), sword_direction)


def make_action(name, poses):
    anim = rig.animation_data_create()
    action = bpy.data.actions.new(name)
    anim.action = action
    previous_rotations = {}
    for frame, pose in poses:
        scene.frame_set(frame)
        for item in rig.pose.bones:
            item.rotation_mode = "QUATERNION"
            item.rotation_quaternion = Quaternion()
            item.location = (0, 0, 0)
        stance(**pose)
        if name=="Bolt" and 4<=frame<=15:
            # Level the rail as the elbow extends; let the bow rise on recoil.
            bow=rig.pose.bones["WristBow"]
            rest=bow.bone.matrix_local.to_quaternion()
            pitch={4:-.64,7:-1.38,10:-pi/2,11:-pi/2,13:-1.72,15:-1.54}[frame]
            desired=Quaternion((1,0,0),-pitch) @ rest
            bow.rotation_quaternion=parent_rest_matrix(bow).to_quaternion().inverted() @ desired
        if name=="HeavyAttack" and pose.get("sword_direction"):
            wrist=rig.pose.bones["Sword"]
            parent=parent_rest_matrix(wrist).to_quaternion()
            rest=wrist.bone.matrix_local.to_quaternion()
            axis=rest.inverted() @ blade_axis
            target=parent.inverted() @ Vector(pose["sword_direction"]).normalized()
            wrist.rotation_quaternion=axis.rotation_difference(target)
        phase=(frame-1)/max(1.,poses[-1][0]-1)*2*pi
        lift=.23+.095*sin(2*phase-.65) if name=="Run" else .04
        sweep=.085*sin(phase) if name=="Run" else .025*sin(phase)
        if name in ("HeavyAttack","Attack","Dodge"):
            lift+=.20*(1-cos(phase))*.5
            sweep+=.19*sin(phase-.22)*sin(phase*.5)
        turn_in_rest_axes("Mantle",(-lift,.014*sin(phase),sweep))
        tail=.15 if name in ("Run","Dodge","HeavyAttack") else .045
        turn_in_rest_axes("MantleHem",(-tail*(.7+.5*sin(2*phase-1.2)),0,tail*.6*sin(phase-.8)))
        # Offset the lower joint by part of a stride, so the tips settle last.
        swing={"Run":.20,"Dodge":.25,"Attack":.18,"HeavyAttack":.29,"DrawSword":.10}.get(name,.045)
        travel=1-cos(phase)
        turn_in_rest_axes("Ponytail",(-swing*(.64*travel+.24*sin(2*phase)),swing*.65*sin(phase),0))
        turn_in_rest_axes("PonytailTip",(-swing*.56*(cos(.8)-cos(2*phase-.8)),
                                         swing*.8*(sin(phase-.7)+sin(.7)),0))
        rig.pose.bones["Hips"].keyframe_insert("location", frame=frame, group="Hips")
        for item in rig.pose.bones:
            rotation = item.rotation_quaternion.copy()
            if item.name in previous_rotations:
                rotation.make_compatible(previous_rotations[item.name])
            previous_rotations[item.name] = rotation.copy()
            item.rotation_quaternion = rotation
            item.keyframe_insert("rotation_quaternion", frame=frame, group=item.name)
    slot = anim.action_slot
    anim.action = None
    track = anim.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 1, action)
    if slot is not None:
        strip.action_slot = slot
    track.mute = True


planted = ((-.144, -.009, .16, 0), (.144, -.009, .16, 0))
make_action("Idle", [
    (1, {}),
    (18, dict(hips=(.005, -.006, .002), spine=(-.035, -.025, .012),
              head=(.02, .015, -.013), legs=planted)),
    (35, dict(hips=(.011, -.009, .004), spine=(-.060, -.037, -.016),
              head=(.027, .025, .024), legs=planted)),
    (55, dict(hips=(.003, .002, -.008), spine=(.017, -.01, .005),
              head=(-.012, .006, -.009), legs=planted)),
    (73, {}),
])

# Draw the left fist to the chest, gather low, then open the stance on the pulse.
spell_feet=((-.18,.075,.16,0),(.16,-.055,.16,0))
make_action("Resonance",[
    (1,{}),
    (5,dict(hips=(.018,-.025,-.06),legs=spell_feet,spine=(-.08,.04,-.14),
            left_hand=(-.12,.23,1.18),right_hand=(.37,.08,.99))),
    (9,dict(hips=(.023,-.03,-.102),legs=spell_feet,spine=(-.16,.06,-.28),head=(.12,0,.12),
            left_hand=(-.045,.215,1.34),right_hand=(.33,-.03,1.02))),
    (12,dict(hips=(0,.016,-.02),legs=spell_feet,spine=(.055,-.04,.21),head=(-.045,0,-.1),
             left_hand=(-.49,.29,1.42),right_hand=(.45,.025,1.12))),
    (15,dict(hips=(-.018,.02,-.04),legs=spell_feet,spine=(.03,-.065,.25),
             left_hand=(-.53,.225,1.46),right_hand=(.43,.03,1.09))),
    (20,dict(hips=(-.01,.008,-.022),legs=spell_feet,spine=(-.025,0,.11),
             left_hand=(-.42,.14,1.21),right_hand=(.37,.09,1.0))),
    (25,{})])
# Raise the wrist bow, sight down the rail, kick back, then lower it.
bolt_feet=((-.145,.065,.16,0),(.15,-.048,.16,0))
make_action("Bolt",[
    (1,{}),
    (4,dict(spine=(.025,0,-.08),legs=bolt_feet,left_hand=(-.24,.19,1.15))),
    (7,dict(hips=(.014,-.01,-.032),legs=bolt_feet,spine=(-.06,0,-.19),
            head=(.065,.055,.13),left_hand=(-.17,.323,1.299),right_hand=(.35,.12,1.02))),
    (10,dict(hips=(.013,.005,-.033),legs=bolt_feet,spine=(-.08,0,-.24),
             head=(.08,.055,.18),left_hand=(-.16,.37,1.296),right_hand=(.35,.12,1.02))),
    (11,dict(hips=(.013,.005,-.033),legs=bolt_feet,spine=(-.08,0,-.24),
             head=(.08,.055,.18),left_hand=(-.16,.37,1.296),right_hand=(.35,.12,1.02))),
    (13,dict(hips=(.018,-.018,-.043),legs=bolt_feet,spine=(.012,.016,-.19),
             head=(.025,.04,.14),left_hand=(-.20,.29,1.335))),
    (15,dict(hips=(.011,-.01,-.025),legs=bolt_feet,spine=(-.026,0,-.13),left_hand=(-.21,.31,1.28))),
    (20,dict(legs=planted,left_hand=(-.30,.16,1.074))),
    (23,{})])
# Contact, compression, passing, push, and airborne pose, followed by the other foot.
run_phases = [
    (1, (.27, .16, -.15), (-.27, .26, .31), -.039, 1.0),
    (3, (.14, .16, 0), (-.32, .31, .37), -.065, .64),
    (5, (-.03, .16, 0), (-.18, .40, .19), -.044, 0.0),
    (7, (-.24, .19, .29), (.09, .37, -.09), -.012, -.45),
    (9, (-.30, .26, .37), (.27, .25, -.22), .008, -.77),
]
run_poses = []
for half in range(2):
    for frame, support, swing, height, arm in run_phases:
        left, right = (support, swing) if half == 0 else (swing, support)
        swing_weight = arm if half == 0 else -arm
        run_poses.append((frame + 10 * half, dict(
            hips=(-.022 * swing_weight, 0, height),
            hip_turn=-.085 * swing_weight,
            spine=(-.13, .036 * swing_weight, .12 * swing_weight),
            head=(.11, -.035 * swing_weight, -.13 * swing_weight),
            legs=((-.14,left[0]*.74,.16+(left[1]-.16)*.65,left[2]*.7), (.14,right[0]*.74,.16+(right[1]-.16)*.65,right[2]*.7)),
            left_hand=(-.32, .13 - .18 * swing_weight, 1.03 + .06 * abs(arm)),
            right_hand=(.37, .16 + .18 * swing_weight, 1.07 + .035 * abs(arm)),
            sword_direction=(.68, -.32, -.62),
        )))
run_poses.append((21, run_poses[0][1]))
make_action("Run", run_poses)

# The sword hand climbs on the right, then cuts down across the front to the left.
attack_feet = ((-.148, .13, .16, 0), (.162, -.11, .16, .06))
make_action("Attack", [
    (1, {}),
    (4, dict(hips=(.035, -.061, -.05), spine=(.06, .10, -.28), head=(-.04, -.01, .15),
             hip_turn=-.13, legs=attack_feet, left_hand=(-.24, .22, 1.12),
             right_hand=(.43, -.12, 1.28), sword_direction=(.56, -.26, .78))),
    (6, dict(hips=(.027, -.025, -.046), spine=(.03, .07, -.42), head=(-.03, -.02, .25),
             hip_turn=-.16, legs=attack_feet, left_hand=(-.23, .28, 1.18),
             right_hand=(.36, -.026, 1.59), sword_direction=(.54, .18, .83))),
    (8, dict(hips=(-.028, .073, -.083), spine=(-.25, -.075, .14), head=(.15, .04, -.14),
             hip_turn=.16, legs=attack_feet, left_hand=(-.39, -.01, 1.09),
             right_hand=(.32, .39, 1.33), sword_direction=(.28, .92, .12))),
    (11, dict(hips=(-.056, .099, -.082), spine=(-.25, -.18, .70), head=(.12, .10, -.38),
              hip_turn=.24, legs=attack_feet, left_hand=(-.47, -.14, 1.04),
              right_hand=(-.19, .30, 1.02), sword_direction=(-.81, .54, -.30))),
    (14, dict(hips=(-.026, .056, -.052), spine=(-.12, -.085, .47), head=(.075, .04, -.27),
              hip_turn=.14, legs=attack_feet, left_hand=(-.32, -.07, 1.0),
              right_hand=(-.052, .17, .93), sword_direction=(-.74, .29, -.60))),
    (17, dict(hips=(.0, .016, -.015), spine=(-.06, 0, .10), head=(.025, .01, -.03),
              legs=planted, right_hand=(.314, .13, 1.02), sword_direction=(.5, .57, -.67))),
    (19, {}),
])

# Shoulder-led descending diagonal. The hips lead and the point trails the grip.
make_action("HeavyAttack",[
    (1,{}),
    (4,dict(hips=(.016,-.014,-.036),legs=planted,spine=(.03,.035,-.15),
            right_hand=(.40,.128,1.145),left_hand=(-.23,.19,1.11),sword_direction=(.83,.33,.40))),
    (9,dict(hips=(.048,-.058,-.072),legs=attack_feet,hip_turn=-.19,spine=(.09,.11,-.37),
            head=(-.05,-.06,.39),right_hand=(.34,-.012,1.55),left_hand=(-.15,.24,1.27),
            sword_direction=(.59,-.55,.59))),
    (12,dict(hips=(.029,-.038,-.061),legs=attack_feet,hip_turn=-.095,spine=(.09,.12,-.39),
             head=(-.05,-.05,.36),right_hand=(.29,.022,1.61),left_hand=(-.17,.285,1.25),
             sword_direction=(.49,-.78,.39))),
    (14,dict(hips=(-.008,.016,-.073),legs=attack_feet,hip_turn=.19,spine=(-.09,.035,-.11),
             right_hand=(.215,.31,1.49),left_hand=(-.31,.14,1.17),sword_direction=(.23,.17,.96))),
    (16,dict(hips=(-.051,.086,-.105),legs=attack_feet,hip_turn=.30,spine=(-.24,-.09,.29),
             head=(.13,.06,-.27),right_hand=(.055,.402,1.19),left_hand=(-.41,-.015,1.10),
             sword_direction=(-.30,.94,-.15))),
    (19,dict(hips=(-.064,.091,-.115),legs=attack_feet,hip_turn=.33,spine=(-.29,-.12,.48),
             head=(.15,.05,-.39),right_hand=(-.105,.26,.99),left_hand=(-.39,-.07,1.12),
             sword_direction=(-.65,.29,-.70))),
    (23,dict(hips=(-.039,.045,-.074),legs=attack_feet,hip_turn=.22,spine=(-.17,-.08,.31),
             right_hand=(-.04,.214,1.0),left_hand=(-.33,.05,1.07),sword_direction=(-.65,.32,-.68))),
    (27,dict(hips=(-.01,.014,-.024),legs=planted,spine=(-.05,0,.09),right_hand=(.24,.19,1.02),
             sword_direction=(.32,.70,-.63))),
    (30,{})])

make_action("Dodge", [
    (1, {}),
    (4, dict(hips=(.035, -.045, -.20), spine=(-.40, -.12, .09), head=(.19, .06, -.09),
             hip_turn=-.07, legs=((-.16, .09, .16, 0), (.16, -.19, .16, .15)),
             left_hand=(-.23, .27, .94), right_hand=(.33, .17, .83),
             sword_direction=(.78, -.53, -.34))),
    (8, dict(hips=(-.022, .10, -.287), spine=(-.72, .19, -.16), head=(.23, -.14, .11),
             hip_turn=.1, legs=((-.135, -.25, .21, .39), (.14, .21, .25, -.23)),
             left_hand=(-.24, .30, .73), right_hand=(.29, .25, .70),
             sword_direction=(.61, -.75, -.21))),
    (12, dict(hips=(-.02, .084, -.173), spine=(-.50, .09, -.09), head=(.24, -.07, .07),
             legs=((-.14, -.15, .24, .26), (.149, .37, .17, -.13)),
             left_hand=(-.29, .24, .89), right_hand=(.33, .19, .81),
             sword_direction=(.71, -.55, -.30))),
    (16, dict(hips=(0, .02, -.075), spine=(-.21, .05, .02), head=(.14, -.02, -.02),
              legs=((-.144, -.07, .16, .09), (.145, .13, .16, 0)),
              left_hand=(-.33, .13, 1.06), right_hand=(.34, .12, .94),
              sword_direction=(.62, .24, -.68))),
    (19, {}),
])

scene.frame_start = 1
scene.frame_end = 73
scene.frame_set(1)
for item in rig.pose.bones:
    item.rotation_quaternion = Quaternion()
    item.location = (0, 0, 0)
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = rig
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "MATERIAL"
            space.overlay.show_overlays = False
            space.region_3d.view_location = (0, 0, .88)
            space.region_3d.view_rotation = Vector((2.7, 4.0, 2.6)).to_track_quat("Z", "Y")
            space.region_3d.view_distance = 2.8

# Collect only the weapon meshes and express their geometry in grip-local space.
from mathutils import Matrix
weapon_dir = OUT.parents[1] / "weapons" / "nara"
weapon_source = weapon_dir / "source"
weapon_source.mkdir(parents=True, exist_ok=True)
(weapon_source / ".gdignore").touch()
weapon_frame = Matrix((blade_side, blade_normal, blade_axis)).transposed().to_4x4()
weapon_frame.translation = grip
verts, faces, indices, materials = [], [], [], []
for piece in list(rig.children):
    if not piece.name.startswith(("Cabo isolado","Pomo de cobre","Guarda da espada",
                                  "Ponta da guarda","Espada |")):
        continue
    transform = weapon_frame.inverted() @ piece.matrix_world
    first = len(verts)
    verts.extend(transform @ vertex.co for vertex in piece.data.vertices)
    for poly in piece.data.polygons:
        faces.append(tuple(first+i for i in poly.vertices))
        mat = piece.data.materials[poly.material_index]
        if mat not in materials:
            materials.append(mat)
        indices.append(materials.index(mat))
    bpy.data.objects.remove(piece,do_unlink=True)
mesh=bpy.data.meshes.new("Espada curta")
mesh.from_pydata(verts,[],faces)
mesh.update()
for mat in materials:
    mesh.materials.append(mat)
for poly,idx in zip(mesh.polygons,indices):
    poly.material_index=idx
weapon=bpy.data.objects.new("Espada_Nara",mesh)
standalone=bpy.data.scenes.new("Espada")
standalone.collection.objects.link(weapon)
bpy.data.libraries.write(str(weapon_source / "espada.blend"),{standalone})
scene.collection.objects.link(weapon)
bpy.data.scenes.remove(standalone)
bpy.ops.object.select_all(action="DESELECT")
weapon.select_set(True)
bpy.context.view_layer.objects.active=weapon
bpy.ops.export_scene.gltf(filepath=str(weapon_dir / "espada.glb"),use_selection=True,export_animations=False)
def socket(name,bone_name,frame):
    obj=bpy.data.objects.new(name,None)
    scene.collection.objects.link(obj)
    obj.empty_display_size=.04
    obj.parent=rig
    obj.parent_type="BONE"
    obj.parent_bone=bone_name
    bind=rig.data.bones[bone_name]
    obj.matrix_basis=(bind.matrix_local @ Matrix.Translation((0,bind.length,0))).inverted() @ frame
    return obj
socket("Saida_Besta","WristBow",Matrix.Translation((rail_x,rail_y,.85)))
hand=socket("Encaixe_Mao_D", "Sword",weapon_frame)
weapon.parent=hand
weapon.matrix_basis=Matrix.Identity(4)
# Open leather scabbard. Local +Z follows the blade from hilt to tip.
direction=Vector((.26,-.62,-.74)).normalized()
sheathed=direction.to_track_quat("Z","Y").to_matrix().to_4x4()
sheathed.translation=Vector((.215,.15,1.075))
socket("Encaixe_Bainha","Hips",sheathed)
rows=[(.084,.056,.027),(.104,.056,.027),(.45,.048,.022),(.535,.016,.014),
      (.535,.010,.008),(.45,.040,.018),(.104,.048,.022),(.084,.048,.022)]
points=[sheathed @ Vector((x*w,y*h,z)) for z,w,h in rows for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
quads=[(4*r+i,4*r+(i+1)%4,4*((r+1)%8)+(i+1)%4,4*((r+1)%8)+i) for r in range(8) for i in range(4)]
case=surface("Bainha de couro",points,quads,leather,"Hips")
case.data.materials.append(brass)
for poly in case.data.polygons:
    if poly.index//4 in (0,3,7):
        poly.material_index=1
bpy.ops.object.select_all(action="DESELECT")
# Bake a single skeleton track so the scabbard contact survives GLB export.
draw_poses=[
    (1, (.338,.06,.95), 0, 0),
    (7, (.30,.12,1.00), 0, .09),
    (12, tuple(sheathed.translation), 0, .14),
    (18, tuple(sheathed.translation-direction*.18), .18, .12),
    (25, tuple(sheathed.translation-direction*.46), .46, .05),
    (31, (.28,.25,1.23), None, -.05),
    (39, (.338,.06,.95), None, 0)]
make_action("DrawSword",[(f,dict(right_hand=target,spine=(0,0,twist),
    sword_direction=tuple(direction) if f<=25 else tuple(blade_axis)) if f!=39 else {})
    for f,target,travel,twist in draw_poses])
anim=rig.animation_data
track=anim.nla_tracks["DrawSword"]
action=track.strips[0].action
anim.action=action
weapon_bone=rig.pose.bones["Sword"]
previous=None
for frame in range(1,40):
    scene.frame_set(frame)
    parent_matrix=parent_rest_matrix(weapon_bone)
    factor=min(1,max(0,(frame-12)/13))
    distance=.46*factor if frame>=18 else max(0,(frame-12)*.03)
    desired=sheathed.copy()
    desired.translation=sheathed.translation-direction*distance
    basis=parent_matrix.inverted() @ desired @ weapon_frame.inverted() @ weapon_bone.bone.matrix_local
    translation,rotation,_=basis.decompose()
    blend=min(1,max(0,(frame-25)/6))
    rotation=rotation.slerp(Quaternion(),blend)
    if previous is not None:
        rotation.make_compatible(previous)
    previous=rotation.copy()
    weapon_bone.location=translation*(1-blend)
    weapon_bone.rotation_quaternion=rotation
    for prop in ("location","rotation_quaternion"):
        weapon_bone.keyframe_insert(prop,frame=frame,group="Sword")
anim.action=None
scene.frame_set(1)
for item in rig.pose.bones:
    item.matrix_basis=Matrix.Identity(4)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / "nara.blend"))

# Keep the Blender source editable in parts and batch the game's meshes by material.
body = bpy.data.objects["Casaca da vigia"]
for piece in rig.children:
    if piece.type == "MESH":
        piece.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = "Nara Visual"

bpy.ops.export_scene.gltf(
    filepath=str(OUT / "nara.glb"), export_format="GLB",
    export_animation_mode="ACTIONS", export_apply=True,
    export_anim_slide_to_zero=True,
    export_skins=True, export_all_influences=False,
)
