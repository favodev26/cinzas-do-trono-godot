"""Build the Crown Crossbow guard from original meshes using Blender.

Run with blender --background --python build_crossbow.py. The file is authored
in metres with Z up and +Y forward. glTF export converts it to Y up / -Z forward.
"""

from math import pi
from pathlib import Path

import bpy
from mathutils import Vector


SOURCE = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"


def linear(channel):
    s = channel / 255
    return s / 12.92 if s < 0.04045 else ((s + 0.055) / 1.055) ** 2.4


def material(name, rgb, metal=0.0, roughness=0.55, glow=0.0):
    color = (*[linear(c) for c in bytes.fromhex(rgb)], 1.0)
    result = bpy.data.materials.new(name)
    result.diffuse_color = color
    result.use_nodes = True
    bsdf = result.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Roughness"].default_value = roughness
    if glow:
        bsdf.inputs["Emission Color"].default_value = color
        bsdf.inputs["Emission Strength"].default_value = glow
    return result


steel = material("Aço índigo", "4B5479", 0.35)
steel_edge = material("Aço polido", "879AC0", 0.40)
shadow = material("Aço escurecido", "262C43", 0.30)
fabric = material("Gibão de linho", "28273A", roughness=0.93)
leather = material("Couro enegrecido", "3F2C2D", roughness=0.77)
gold = material("Latão da Coroa", "CF9E5A", 0.45, 0.41)
bright_gold = material("Ouro gasto", "F1CB7D", 0.28)
cordovan = material("Pano cor de vinho", "6D2940", roughness=0.89)
cordovan_high = material("Bainha bordô", "AD3F56", roughness=0.86)
visor_black = material("Vidro fumê", "181626", 0.12, 0.32)
scarlet = material("Circuito carmim", "FF345A", roughness=0.33, glow=1.8)
wood = material("Madeira rubra", "634639", roughness=0.78)


def pivot(name, at, parent=None):
    item = bpy.data.objects.new(name, None)
    scene.collection.objects.link(item)
    item.empty_display_type = "PLAIN_AXES"
    item.empty_display_size = 0.06
    item.location = at
    attach(item, parent)
    return item


def attach(item, parent):
    if parent is not None:
        bpy.context.view_layer.update()
        item.parent = parent
        item.matrix_parent_inverse = parent.matrix_world.inverted()
    return item


def assign(item, name, mat, parent):
    item.name = name
    item.data.materials.append(mat)
    return attach(item, parent)


def bevel(item, radius):
    if radius:
        modifier = item.modifiers.new("Arestas forjadas", "BEVEL")
        modifier.width = radius
        modifier.segments = 1
        modifier.affect = "EDGES"
        modifier.limit_method = "ANGLE"
    return item


def mesh(name, vertices, faces, mat, parent, bevel_size=0):
    # Give parts an origin near their own centre for manual adjustment.
    center = sum((Vector(v) for v in vertices), Vector()) / len(vertices)
    geometry = bpy.data.meshes.new(name)
    geometry.from_pydata([Vector(v) - center for v in vertices], [], faces)
    geometry.update()
    item = bpy.data.objects.new(name, geometry)
    scene.collection.objects.link(item)
    item.location = center
    assign(item, name, mat, parent)
    return bevel(item, bevel_size)


def box(name, center, dimensions, mat, parent, bevel_size=0.005, rotation=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    item = bpy.context.object
    item.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rotation:
        item.rotation_euler = rotation
    assign(item, name, mat, parent)
    return bevel(item, bevel_size)


def beam(name, start, end, width, depth, mat, parent, bevel_size=0.005):
    a, b = Vector(start), Vector(end)
    delta = b - a
    item = box(name, (a + b) / 2, (width, depth, delta.length), mat, parent, bevel_size)
    item.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    return item


def rings(name, sections, mat, parent, bevel_size=0):
    # Each section is (centre x, centre y, z, half width, half depth).
    outline = [(0.53, 1), (-0.53, 1), (-1, 0.52), (-1, -0.52),
               (-0.53, -1), (0.53, -1), (1, -0.52), (1, 0.52)]
    vertices = [(x + i * sx, y + j * sy, z)
                for x, y, z, sx, sy in sections for i, j in outline]
    count = len(outline)
    faces = [tuple(reversed(range(count)))]
    for ring in range(len(sections) - 1):
        first = ring * count
        for i in range(count):
            following = (i + 1) % count
            faces.append((first + i, first + following,
                          first + count + following, first + count + i))
    faces.append(tuple(range(len(vertices) - count, len(vertices))))
    return mesh(name, vertices, faces, mat, parent, bevel_size)


def plate(name, front, direction, mat, parent, bevel_size=0):
    # Ensure the side facing against the extrusion has outward normals.
    offset = Vector(direction)
    normal = (Vector(front[1]) - Vector(front[0])).cross(Vector(front[2]) - Vector(front[0]))
    if normal.dot(offset) > 0:
        front = list(reversed(front))
    count = len(front)
    vertices = [*front, *[Vector(point) + offset for point in front]]
    faces = [tuple(range(count)), tuple(reversed(range(count, count * 2)))]
    for i in range(count):
        following = (i + 1) % count
        faces.append((following, i, i + count, following + count))
    return mesh(name, vertices, faces, mat, parent, bevel_size)


root = pivot("Besteiro_da_Coroa", (0, 0, 0))
torso = pivot("Tronco", (0, 0, 0.95), root)
head = pivot("Capacete", (0, 0, 1.50), torso)
cape = pivot("Manto", (0, -0.15, 1.40), torso)

rings("Gibão", [(0, 0, .83, .18, .11), (0, 0, .98, .17, .12),
                (0, 0, 1.27, .22, .135), (0, 0, 1.42, .18, .10)], fabric, torso)
rings("Couraça de aço", [(0, .019, 1.015, .16, .125), (0, .033, 1.17, .203, .144),
                        (0, .02, 1.35, .229, .145), (0, .02, 1.42, .18, .105)],
      steel, torso, .006)
rings("Gola blindada", [(0, 0, 1.395, .132, .097), (0, 0, 1.495, .106, .084)],
      shadow, torso, .004)
for sign in [-1, 1]:
    beam("Filete da couraça", (sign*.167, .104, 1.132), (sign*.212, .098, 1.353),
         .019, .017, steel_edge, torso)
    beam("Borda da gola", (sign*.092, .08, 1.445), (sign*.108, .07, 1.477),
         .016, .018, gold, torso)

plate("Emblema do portão", [(-.077, .181, 1.347), (-.065, .180, 1.237),
      (0, .185, 1.199), (.065, .180, 1.237), (.077, .181, 1.347)],
      (0, -.012, 0), gold, torso, .003)
plate("Brasão da Coroa", [(-.049, .185, 1.329), (-.023, .185, 1.312),
      (0, .186, 1.340), (.024, .185, 1.312), (.049, .185, 1.329),
      (.040, .186, 1.283), (-.040, .186, 1.283)],
      (0, -.004, 0), shadow, torso)

rings("Cinturão de serviço", [(0, 0, .919, .183, .133), (0, 0, .977, .183, .133)],
      leather, torso, .006)
box("Fivela de latão", (0, .139, .954), (.067, .021, .050), gold, torso)
box("Fivela interior", (0, .153, .954), (.038, .009, .023), shadow, torso)
plate("Ponta do tabardo", [(-.080,.146,.925), (-.075,.131,.711), (0,.135,.670),
      (.075,.131,.711), (.080,.146,.925)], (0,-.014,0), cordovan, torso)
beam("Filete do tabardo", (0,.145,.692), (0,.157,.890), .011, .005, gold, torso, 0)

# Clipped half-mantle and a visible quiver on the back.
plate("Manto com dobras", [(-.219,-.101,1.407), (-.24,-.234,1.196),
      (-.256,-.245,.826), (-.139,-.263,.755), (.038,-.227,.828),
      (.110,-.198,1.143), (.065,-.124,1.392)], (0,.025,0), cordovan, cape)
beam("Bainha do manto", (-.251,-.249,.828), (-.141,-.266,.760), .016, .009,
     cordovan_high, cape, 0)
beam("Dobra do manto", (-.063,-.151,1.372), (-.140,-.267,.776), .024, .016,
     cordovan_high, cape, 0)
beam("Estojo de virotes", (.230,-.171,.953), (.084,-.239,1.485),
     .111, .090, shadow, torso, .012)
for x, y, z in [(0.067,-.240,1.588), (.113,-.221,1.565), (.023,-.219,1.549)]:
    beam("Virote visível", (x+.039,y,1.400), (x,y,z), .012, .012, steel_edge, torso, 0)
    box("Aleta do virote", (x,y,z-.019), (.021,.039,.043), cordovan_high, torso, .002)

# Articulated-looking layered armour around rigid mesh pivots.
for sign, name in [(-1, "E"), (1, "D")]:
    knee = (sign*.133, .003 if sign<0 else -.009, .476)
    ankle = (sign*.150, -.062 if sign<0 else .027, .123)
    hip = (sign*.115, 0, .930)
    leg = pivot("Coxa." + name, hip, root)
    shin = pivot("Caneleira." + name, knee, leg)
    foot = pivot("Bota." + name, ankle, shin)
    beam("Calça " + name, hip, knee, .139, .163, fabric, leg, .023)
    beam("Tala da coxa " + name, (hip[0], .088, .86), (knee[0], .084, .547),
         .117, .041, steel, leg, .009)
    beam("Reforço da perna " + name, knee, ankle, .124, .126, leather, shin, .014)
    beam("Placa da canela " + name, (knee[0], .072, .444), (ankle[0], ankle[1]+.088, .172),
         .110, .057, steel, shin, .012)
    box("Joelheira " + name, (knee[0], .090, .490), (.139,.063,.099),
        steel_edge, shin, .017)
    box("Cinta de couro " + name, (ankle[0], ankle[1]+.004, .195),
        (.136,.139,.032), leather, shin)
    rings("Botina " + name, [(ankle[0],ankle[1]+.043,.018,.067,.128),
          (ankle[0],ankle[1]+.043,.067,.071,.134),
          (ankle[0],ankle[1]+.004,.150,.058,.086)], shadow, foot, .008)
    box("Sola " + name, (ankle[0],ankle[1]+.042,.011),
        (.128,.243,.022), leather, foot, 0)
    box("Ponta de aço " + name, (ankle[0],ankle[1]+.134,.061),
        (.129,.077,.055), steel_edge, foot, .009)

for name, shoulder, elbow, hand in [
    ("E", (-.231, .024, 1.390), (-.287, .192, 1.11), (-.051, .454, 1.173)),
    ("D", (.231, .024, 1.389), (.288, .135, 1.129), (.161, .361, 1.192)),
]:
    arm = pivot("Braço." + name, shoulder, torso)
    forearm = pivot("Antebraço." + name, elbow, arm)
    beam("Manga " + name, shoulder, elbow, .130, .142, fabric, arm, .026)
    shoulder_shell = box("Ombreira " + name, (shoulder[0],.016,1.371),
                         (.159,.237,.135), steel, arm, .023)
    shoulder_shell.rotation_euler.y = .19 if name == "E" else -.19
    box("Filete da ombreira " + name, (shoulder[0],.126,1.379), (.120,.024,.058),
        gold, arm, .006)
    beam("Braçadeira " + name, elbow, hand, .101, .111, shadow, forearm, .018)
    fore_top = Vector(elbow).lerp(Vector(hand), .30) + Vector((0,0,.018))
    fore_end = Vector(elbow).lerp(Vector(hand), .84) + Vector((0,0,.018))
    beam("Placa do antebraço " + name, fore_top, fore_end, .101, .088, steel,
         forearm, .013)
    pivot_hand = pivot("Mão." + name, hand, forearm)
    box("Luva " + name, hand, (.072,.083,.087), leather, pivot_hand, .014)
    box("Nó dos dedos " + name, (hand[0],hand[1]+.015,hand[2]+.034),
        (.063,.047,.027), gold, pivot_hand, .005)

# Sealed pointed helmets distinguish the Crown from the improvised raiders.
rings("Elmo ogival", [(0,.009,1.495,.092,.094), (0,-.005,1.580,.133,.113),
      (0,-.022,1.683,.130,.113), (0,-.031,1.752,.099,.081),
      (0,-.039,1.784,.049,.045)], steel, head, .007)
plate("Máscara facetada", [(-.110,.080,1.658),(-.105,.115,1.567),
      (0,.155,1.511),(.105,.115,1.567),(.110,.080,1.658),
      (0,.146,1.679)], (0,-.018,0), shadow, head, .003)
plate("Lentes do visor", [(-.097,.105,1.648),(-.086,.125,1.602),
      (0,.153,1.606),(.086,.125,1.602),(.097,.105,1.648),
      (0,.150,1.659)], (0,-.012,0), visor_black, head)
for sign in [-1, 1]:
    beam("Fenda carmim", (sign*.014,.154,1.640), (sign*.096,.110,1.626),
         .012,.014, scarlet, head, .002)
    beam("Moldura da bochecha", (sign*.099,.114,1.603), (sign*.027,.146,1.539),
         .017,.016, steel_edge, head, .002)
    box("Fecho do visor", (sign*.123,.006,1.615), (.028,.064,.055), gold, head, .008)
    beam("Circuito traseiro", (sign*.062,-.134,1.655), (sign*.062,-.123,1.600),
         .013,.009, scarlet, head, 0)
plate("Crista da Coroa", [(-.015,-.112,1.702),(-.015,-.090,1.801),
      (-.015,-.022,1.823),(-.015,.051,1.778),(-.015,.082,1.705)],
      (.030,0,0), gold, head, .003)
beam("Filete da testa", (0,.098,1.685), (0,.072,1.743), .027,.013,
     bright_gold, head, .002)

# Stylized fantasy weapon, built as a separate part with its own grip origin.
bow = pivot("Balestra_de_lume", (.124,.380,1.214), arm)
beam("Corpo da balestra", (.132,.244,1.244), (.132,.649,1.251),
     .076,.087, wood, bow, .010)
beam("Trilho do virote", (.132,.306,1.286), (.132,.684,1.281),
     .045,.040, steel_edge, bow, .005)
beam("Empunhadura", (.145,.358,1.138), (.132,.389,1.232),
     .050,.054, leather, bow, .007)
box("Caixa de gatilho", (.132,.402,1.246), (.104,.132,.105), shadow, bow, .009)
for sign in [-1, 1]:
    points = [(.132,.624,1.251), (.132+sign*.135,.641,1.255),
              (.132+sign*.223,.591,1.237), (.132+sign*.274,.534,1.223)]
    for a, b in zip(points, points[1:]):
        beam("Braço laminado", a, b, .045,.067, steel, bow, .006)
    a, b = points[1], points[2]
    beam("Barramento de lume", Vector(a)+Vector((0,0,.026)),
         Vector(b)+Vector((0,0,.026)), .014,.020, scarlet, bow, .002)
    box("Rebite do braço", points[1], (.052,.050,.063), gold, bow, .007)
    beam("Corda em tensão", points[-1], (.132,.445,1.289), .007,.007,
         gold, bow, 0)
    box("Placa lateral", (.132+sign*.048,.510,1.252), (.019,.102,.038),
        gold, bow, .004)
box("Núcleo da balestra", (.132,.404,1.307), (.041,.047,.021), scarlet, bow, .003)

# Toll regiment: a bifurcated horsehair plume and a leather dispatch quiver.
for x,drop in [(-.023,.03),(.014,0)]:
    plate("Penacho de crina",[(x,.015,1.80),(x,-.066,1.92),(x,-.14,1.94),
          (x,-.23,1.87-drop),(x,-.29,1.68-drop),(x,-.19,1.76),(x,-.14,1.846),
          (x,-.07,1.857)],(.024,0,0),cordovan_high if x>0 else cordovan,head,.003)
beam("Aljava de despacho",(-.15,-.196,.935),(.22,-.196,1.46),.145,.139,leather,torso,.016)
beam("Gola da aljava",(.185,-.196,1.412),(.223,-.196,1.465),.157,.151,gold,torso,.006)
for j in range(3):
    x=.195+j*.027
    z=1.575+(j%2)*.045
    beam("Virote de reserva",(x-.055,-.20,1.42),(x+.055,-.20,z),.016,.016,wood,torso)
    plate("Pena escarlate",[(x+.032,-.204,z-.069),(x+.056,-.204,z),
          (x+.084,-.204,z+.014),(x+.066,-.204,z-.043)],(0,.011,0),cordovan_high,torso)
pivot("Boca_da_balestra",(.132,.689,1.281),bow)

# Restore world-space appearance when opening the editable model.
bpy.ops.object.select_all(action="DESELECT")
root.select_set(True)
bpy.context.view_layer.objects.active = root
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.shading.color_type = "MATERIAL"
            region = area.spaces.active.region_3d
            region.view_location = Vector((0, 0, .90))
            region.view_distance = 3.2
            region.view_rotation = Vector((.79, -.94, -.56)).to_track_quat("-Z", "Y")

bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / "crossbow.blend"))
bpy.ops.export_scene.gltf(filepath=str(SOURCE.parent / "crossbow.glb"), export_format="GLB",
                         export_apply=True, export_yup=True, export_animations=False)
