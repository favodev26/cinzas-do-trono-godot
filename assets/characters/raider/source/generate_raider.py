"""Generate the original Raider character. Run with Blender --background --python."""

import math
from pathlib import Path

import bpy
from mathutils import Vector


SOURCE = Path(__file__).resolve().parent
ASSET = SOURCE.parent


def rgb(hex_color):
    srgb = [int(hex_color[a:a + 2], 16) / 255 for a in (0, 2, 4)]
    return tuple((c / 12.92 if c < 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in srgb)


def material(name, hex_color, metallic=0.0, roughness=0.65, emission=0.0):
    color = (*rgb(hex_color), 1.0)
    result = bpy.data.materials.new(name)
    result.diffuse_color = color
    result.use_nodes = True
    shader = result.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Emission Color"].default_value = color
    shader.inputs["Emission Strength"].default_value = emission
    return result


def pivot(name, point, parent=None):
    result = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(result)
    result.empty_display_type = "PLAIN_AXES"
    result.empty_display_size = 0.05
    result.location = point
    if parent is not None:
        attach(result, parent)
    return result


def attach(obj, parent):
    bpy.context.view_layer.update()
    transform = obj.matrix_world.copy()
    obj.parent = parent
    obj.matrix_world = transform


def finish(obj, name, surface, parent, bevel=0.0):
    obj.name = name
    obj.data.materials.append(surface)
    if bevel:
        edges = obj.modifiers.new("Cantos batidos", "BEVEL")
        edges.width = bevel
        edges.segments = 1
        edges.affect = "EDGES"
    attach(obj, parent)
    return obj


def box(name, point, size, surface, parent, bevel=0.0, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=point, rotation=rotation)
    obj = bpy.context.object
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(obj, name, surface, parent, bevel)


def ellipsoid(name, point, radius, surface, parent, detail=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1, location=point)
    obj = bpy.context.object
    obj.scale = radius
    return finish(obj, name, surface, parent)


def tube(name, a, b, radius_a, radius_b, surface, parent, sides=8):
    start = Vector(a)
    end = Vector(b)
    direction = end - start
    bpy.ops.mesh.primitive_cone_add(
        vertices=sides, radius1=radius_a, radius2=radius_b, depth=direction.length,
        location=(start + end) * 0.5,
    )
    obj = bpy.context.object
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = direction.to_track_quat("Z", "Y")
    return finish(obj, name, surface, parent)


def route(name, points, radius, surface, parent):
    for i in range(len(points) - 1):
        tube(f"{name} {i + 1}", points[i], points[i + 1], radius, radius, surface, parent, 6)


def poly_prism(name, profile, y_back, y_front, surface, parent, bevel=0.0):
    """Extrude a profile in the X/Z plane. Profile order is normalized."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(profile, profile[1:] + profile[:1]))
    if area < 0:
        profile = list(reversed(profile))
    count = len(profile)
    points = [(x, y, z) for y in (y_back, y_front) for x, z in profile]
    faces = [list(range(count)), list(reversed(range(count, count * 2)))]
    for i in range(count):
        nxt = (i + 1) % count
        faces.append((i, i + count, nxt + count, nxt))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, name, surface, parent, bevel)


def cross_section(name, rings, surface, parent, sides=8):
    points = []
    for x, y, z, rx, ry in rings:
        for j in range(sides):
            angle = (j + 0.5) * math.tau / sides
            points.append((x + rx * math.cos(angle), y + ry * math.sin(angle), z))
    faces = [list(reversed(range(sides)))]
    for base in range(0, len(points) - sides, sides):
        for i in range(sides):
            nxt = (i + 1) % sides
            faces.append((base + i, base + nxt, base + nxt + sides, base + i + sides))
    faces.append(list(range(len(points) - sides, len(points))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, name, surface, parent)


def rivet(name, x, y, z, parent, surface, forward=1):
    tube(name, (x, y, z), (x, y + forward * 0.014, z), 0.021, 0.017, surface, parent, 6)


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
collection = bpy.context.collection
collection.name = "Saqueador de Sucata"

cloth = material("01 • Sarja de carvão", "272432")
leather = material("02 • Couro enegrecido", "42303B")
iron = material("03 • Ferro de fundição", "434A54", 0.55, 0.48)
edge = material("04 • Aço batido", "A8ABA9", 0.66, 0.4)
rust = material("05 • Laranja de ferrugem", "C75328", 0.36, 0.64)
oxide = material("06 • Óxido escuro", "803530", 0.33, 0.7)
gold = material("07 • Latão reaproveitado", "C49351", 0.6, 0.48)
ivory = material("08 • Tinta de pedágio", "E4BB79", 0.1, 0.68)
amber = material("09 • Circuito incandescente", "FFA53A", 0.15, 0.45, 1.1)
visor = material("10 • Viseira lacrada", "211E25", 0.35, 0.44)

root = pivot("Saqueador", (0, 0, 0))
root["frente_blender"] = "+Y"
root["frente_godot"] = "-Z"
root["altura_m"] = 1.86
pelvis = pivot("Quadril", (0, 0, 0.81), root)
torso = pivot("Tronco", (0, 0, 1.02), pelvis)
head = pivot("Cabeca", (0, 0, 1.58), torso)

cross_section("Jaqueta grossa", [(0, 0, .76, .23, .15), (0, 0, .93, .24, .18),
              (0, 0, 1.28, .37, .2), (0, 0, 1.48, .32, .19), (0, 0, 1.54, .17, .13)],
              cloth, torso)
cross_section("Cinto de carga", [(0, 0, .82, .235, .175), (0, 0, .94, .251, .18)],
              leather, pelvis)
box("Fivela quadrada", (0, .178, .883), (.165, .065, .108), gold, pelvis, .017)
box("Vão da fivela", (0, .214, .883), (.092, .012, .043), iron, pelvis, .008)

poly_prism("Couraça laranja", [(-.325, 1.42), (-.24, 1.49), (.255, 1.49), (.34, 1.37),
           (.253, 1.11), (.054, 1.015), (-.205, 1.07), (-.29, 1.19)],
           .132, .228, rust, torso, .025)
poly_prism("Aro inferior reforçado", [(-.25, 1.16), (-.04, 1.08), (.232, 1.142),
           (.21, 1.065), (-.016, 1.0), (-.226, 1.058)],
           .185, .259, iron, torso, .013)
box("Travessa da couraça", (-.013, .244, 1.339), (.45, .037, .068), oxide, torso, .014,
    (0, math.radians(10), 0))
for x, z in [(-.267, 1.398), (.25, 1.393), (-.16, 1.107), (.196, 1.133)]:
    rivet("Rebite de latão", x, .244, z, torso, gold)
for k in range(3):
    box("Risco pintado", (-.13 + k * .062, .252, 1.25), (.025, .012, .105), ivory,
        torso, .003, (0, math.radians(-24), 0))

box("Casco dorsal", (-.06, -.201, 1.30), (.52, .19, .38), oxide, torso, .049,
    (0, math.radians(-8), 0))
box("Placa dorsal laranja", (-.055, -.303, 1.31), (.38, .06, .275), rust, torso, .027,
    (0, math.radians(-8), 0))
for k in range(3):
    box("Grelha de exaustão", (-.13, -.344, 1.235 + .067 * k), (.149, .021, .028),
        iron, torso, .007)
box("Visor traseiro do regulador", (.058, -.348, 1.316), (.085, .02, .13), iron, torso, .012)
for k in range(2):
    box("Luz traseira de pressão", (.058, -.363, 1.294 + .043 * k), (.051, .012, .018),
        amber, torso, .003)
route("Mangueira de retorno", [(-.27, -.245, 1.46), (-.335, -.234, 1.53),
      (-.373, -.12, 1.55), (-.34, .008, 1.48)], .024, leather, torso)
for x, z in [(-.24, 1.422), (.10, 1.419), (-.227, 1.208), (.118, 1.213)]:
    rivet("Presilha dorsal", x, -.339, z, torso, edge, -1)

for sign, side in ((-1, "E"), (1, "D")):
    x = sign * .145
    knee = (sign * .178, .026 if sign < 0 else .06, .43)
    boot_x = sign * .195
    boot_y = .02 if sign < 0 else .05
    thigh = pivot(f"Coxa_{side}", (x, 0, .81), pelvis)
    shin = pivot(f"Canela_{side}", knee, thigh)
    tube(f"Calça {side}", knee, (x, -.017, .818), .105, .134, cloth, thigh)
    box(f"Proteção da coxa {side}", (x, .116, .657), (.193, .075, .256), oxide, thigh, .035,
        (0, math.radians(6 * sign), 0))
    box(f"Placa lateral {side}", (sign * .22, -.002, .692), (.09, .22, .182), iron, thigh,
        .023, (0, math.radians(-6 * sign), 0))
    tube(f"Perna {side}", (boot_x, boot_y, .13), knee, .09, .106, cloth, shin)
    box(f"Faixa de canela {side}", (boot_x, .102 + boot_y, .267), (.18, .08, .251), rust,
        shin, .023, (math.radians(-8), 0, 0))
    box(f"Joelho {side}", (knee[0], knee[1] + .087, knee[2]), (.20, .085, .136), iron, shin, .035)
    box(f"Botina {side}", (boot_x, boot_y + .038, .101), (.222, .36, .188), leather,
        shin, .035)
    box(f"Sola {side}", (boot_x, boot_y + .044, .032), (.232, .356, .064), iron,
        shin, .015)
    box(f"Biqueira {side}", (boot_x, boot_y + .167, .117), (.225, .122, .146), edge,
        shin, .027)

tube("Gola metálica", (0, 0, 1.466), (0, 0, 1.605), .182, .141, iron, torso)
cross_section("Elmo de pedágio", [(0, .007, 1.54, .118, .111), (0, .003, 1.59, .146, .133),
              (0, .002, 1.76, .156, .151), (0, 0, 1.828, .101, .105),
              (0, -.009, 1.85, .046, .071)], iron, head, 10)
poly_prism("Máscara de ferro", [(-.146, 1.729), (-.097, 1.769), (.104, 1.764),
           (.154, 1.717), (.133, 1.622), (.064, 1.552), (-.062, 1.554), (-.137, 1.611)],
           .102, .159, rust, head, .013)
box("Carcaça da viseira", (.002, .164, 1.698), (.248, .042, .073), visor, head, .015)
box("Linha do visor", (.002, .188, 1.703), (.207, .010, .014), amber, head, .003)
for x in (-.052, 0, .052):
    box("Fresta na máscara", (x, .167, 1.614), (.025, .012, .043), iron, head, .005,
        (0, math.radians(x * 90), 0))
for x in (-.137, .137):
    box("Caixa lateral do elmo", (x, .006, 1.67), (.058, .147, .13), oxide, head, .018)
box("Faixa de identificação do elmo", (0, -.085, 1.803), (.10, .145, .072), rust, head,
    .011, (math.radians(33), 0, 0))

for sign, side in ((-1, "E"), (1, "D")):
    weight = sign < 0
    shoulder_point = (.32 * sign, -.005, 1.405)
    elbow = (.43 * sign, .021 if weight else .075, 1.119)
    wrist = (.414 * sign, .065 if weight else .209, .956 if weight else 1.002)
    arm = pivot(f"Braco_{side}", shoulder_point, torso)
    forearm = pivot(f"Antebraco_{side}", elbow, arm)
    tube(f"Manga {side}", elbow, shoulder_point, .099, .123, cloth, arm)
    tube(f"Antebraço {side}", wrist, elbow, .074, .095, leather, forearm)
    shoulder_plate = box(f"Ombreira {side}", (.357 * sign, -.007, 1.414),
                         (.302, .35, .225) if weight else (.245, .29, .155),
                         rust if weight else iron, arm, .047,
                         (math.radians(-8), math.radians(-sign * 15), 0))
    box(f"Segunda chapa {side}", ((.425 if weight else .397) * sign, -.01, 1.338),
        (.193, .292, .097) if weight else (.168, .217, .073), oxide, arm, .015,
        (0, math.radians(sign * 18), 0))
    box(f"Borda pintada {side}", (.367 * sign, -.152, 1.425), (.15, .059, .05), ivory,
        arm, .008, (math.radians(-8), math.radians(-sign * 15), 0))
    box(f"Braçadeira {side}", ((elbow[0] + wrist[0]) / 2, (elbow[1] + wrist[1]) / 2, 1.036),
        (.173, .192, .16), iron if weight else rust, forearm, .029,
        (math.radians(-12 if weight else -34), 0, 0))
    box(f"Luva {side}", wrist, (.142, .143, .144), iron, forearm, .028)
    if weight:
        box("Dente de-choque", (-.484, -.026, 1.444), (.09, .15, .131), edge, arm, .023,
            (0, math.radians(-27), 0))
        box("Placa de punho", (-.441, -.013, 1.054), (.127, .038, .085), amber, forearm, .012)
    else:
        weapon = pivot("Cutelo", wrist, forearm)

# Garfo da arma cobre a conexão entre o cabo e o ferro recortado.
handle_back = (.267, .205, .831)
handle_front = (.661, .225, 1.196)
tube("Cabo de ferro", handle_back, handle_front, .044, .039, iron, weapon, 8)
for j in range(5):
    a = Vector(handle_back).lerp(Vector(handle_front), .16 + .055 * j)
    b = Vector(handle_back).lerp(Vector(handle_front), .188 + .055 * j)
    tube("Volta da empunhadura", a, b, .058, .056, leather, weapon, 8)
tube("Pomo dentado", (.261, .204, .824), (.309, .208, .87), .066, .054, gold, weapon, 6)
tube("Anel de contenção", (.541, .218, 1.086), (.596, .224, 1.137), .064, .077, gold, weapon, 8)
blade_profile = [(.523, 1.16), (.624, 1.295), (.781, 1.433), (.854, 1.419), (.916, 1.358),
                 (.863, 1.284), (.899, 1.25), (.974, 1.291), (1.016, 1.24), (.984, 1.149),
                 (.834, 1.018), (.741, .996), (.619, 1.087)]
poly_prism("Lâmina recortada", blade_profile, .183, .265, iron, weapon, .011)
poly_prism("Fio lascado", [(.834, 1.018), (.984, 1.149), (1.016, 1.24), (.974, 1.291),
           (.937, 1.273), (.973, 1.235), (.94, 1.171), (.813, 1.066), (.741, 1.024),
           (.741, .996)], .185, .269, edge, weapon, .008)
poly_prism("Chapa soldada do cutelo", [(.609, 1.159), (.702, 1.284), (.824, 1.362),
           (.848, 1.319), (.731, 1.202), (.663, 1.106)], .167, .280, rust, weapon, .013)
for x, z in ((.673, 1.174), (.759, 1.263), (.817, 1.317)):
    rivet("Solda do cutelo", x, .279, z, weapon, gold)
    rivet("Solda do cutelo verso", x, .166, z, weapon, gold, -1)

# Flaps over the hips and a power cell complete the rear silhouette.
poly_prism("Aba do tabardo", [(-.16, .861), (.143, .86), (.147, .573), (.041, .515), (-.15, .568)],
           .121, .169, oxide, pelvis, .011)
poly_prism("Faixa no tabardo", [(-.12, .626), (.108, .601), (.111, .56), (-.121, .593)],
           .166, .18, ivory, pelvis, .003)
box("Bolsa de ferramentas", (-.23, -.095, .801), (.18, .172, .182), leather, pelvis, .024,
    (0, math.radians(-10), 0))
box("Tampa da bolsa", (-.237, -.175, .831), (.167, .042, .092), oxide, pelvis, .013)
tube("Célula no cinto", (.23, -.14, .727), (.246, -.14, .988), .064, .066, gold, pelvis, 8)
box("Janela da célula", (.24, -.205, .859), (.077, .023, .11), amber, pelvis, .01)

# Riveted bellows and staggered flues silhouette the foundry workers from behind.
box("Fole dorsal", (0,-.208,1.29), (.365,.235,.42), leather, torso,.039)
for z in (1.14,1.24,1.34,1.44):
    box("Aro do fole",(0,-.224,z),(.387,.242,.026),gold,torso,.012)
for sign,top in [(-1,1.76),(1,1.61)]:
    a=(sign*.115,-.246,1.45)
    b=(sign*.162,-.28,top)
    tube("Chaminé de exaustão",a,b,.055,.048,iron,torso)
    tube("Bocal de bronze",b,(b[0],b[1],top+.045),.066,.062,gold,torso)
    ellipsoid("Carvão aceso",(b[0],b[1],top+.045),(.046,.045,.009),amber,torso)
route("Mangueira do filtro",[(-.15,.065,1.65),(-.207,.075,1.57),(-.238,-.01,1.49),(-.192,-.21,1.42)],.032,iron,torso)
# Store a useful modeling view without exporting cameras, floor, or lights.
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces.active.region_3d.view_distance = 3.4
        area.spaces.active.region_3d.view_location = (0.08, 0, .95)
        area.spaces.active.region_3d.view_rotation = Vector((.45, -.83, -.52)).to_track_quat("-Z", "Y")
        area.spaces.active.shading.type = "SOLID"
        area.spaces.active.shading.color_type = "MATERIAL"

bpy.ops.object.select_all(action="DESELECT")
root.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / "raider.blend"))

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(
    filepath=str(ASSET / "raider.glb"),
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_yup=True,
)

