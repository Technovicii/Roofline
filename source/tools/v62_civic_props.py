"""Author Roofline civic equipment. Blender 4.x, no external assets."""
import os
from pathlib import Path
from math import radians
import bpy

OUT = Path(__file__).resolve().parents[1] / "assets" / "v62" / "civic"
OUT.mkdir(parents=True, exist_ok=True)
(OUT/"source").mkdir(exist_ok=True)
(OUT/"source"/".gdignore").touch()

def mat(name, rgb, metal=0, rough=.58, glow=0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*rgb, 1)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    if glow:
        p.inputs["Emission Color"].default_value = (*rgb, 1)
        p.inputs["Emission Strength"].default_value = glow
    return m

def box(name, pos, dim, material, bevel=.018):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    o=bpy.context.object
    o.name=name
    o.dimensions=dim
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(material)
    if bevel:
        mod=o.modifiers.new("Chamfered edges", "BEVEL")
        mod.width=bevel
        mod.segments=2
        o.modifiers.new("Face weighted normals","WEIGHTED_NORMAL")
    return o

def cylinder(name, pos, radius, depth, material, face=False):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=depth, location=pos, rotation=(radians(90),0,0) if face else (0,0,0))
    o=bpy.context.object; o.name=name; o.data.materials.append(material)
    return o

def run(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    metal=mat("Wet painted navy",(.051,.09,.112),.72,.45)
    galv=mat("Brushed zinc",(.27,.325,.34),.86,.43)
    rubber=mat("Weather seal",(.018,.021,.02),.10,.89)
    red=mat("Postal vermilion",(.52,.079,.042),.40,.54)
    amber=mat("Amber service glass",(.91,.40,.08),.05,.34,2.1)
    pearl=mat("Milk marking",(.70,.69,.57),.08,.63)
    blue=mat("Blue reflector",(.10,.42,.50),.33,.46)
    cream=mat("Oiled canvas",(.32,.29,.20),.11,.73)
    green=mat("Ack teal",(.09,.68,.45),.20,.38,2.3)
    if kind=="Shelter":
        # Radio body against the back wall of a shallow, walk-through rain cover.
        for x in [-.83,.83]:
            for y in [-.63,.62]: box("Mast steel", (x,y,1.12),(.09,.09,2.24),galv)
            box("Foundation", (x,.62,.07),(.25,.28,.14),metal)
        roof=box("Folded storm awning",(0,.03,2.31),(1.95,1.63,.10),metal)
        roof.rotation_euler.x=radians(5)
        for x in [-.65,-.32,0,.32,.65]:
            rib=box("Standing seam",(x,.02,2.383),(.027,1.59,.025),galv,.004)
            rib.rotation_euler.x=radians(5)
        box("Awning glow",(0,-.26,2.247),(1.45,.065,.034),amber,.008)
        box("Emergency radio weather wall",(0,.61,1.05),(.88,.135,.98),metal)
        box("Copper sign",(0,.525,1.83),(.86,.052,.22),red)
        for x in [-.34,.34]: cylinder("Fixing screw",(x,.489,1.83),.021,.019,galv,True)
        box("Crossbar A",(0,.487,1.83),(.28,.019,.051),pearl,.004)
        box("Crossbar B",(0,.486,1.83),(.051,.019,.155),pearl,.004)
    else:
        box("Galvanized foot",(0,0,.067),(.66,.48,.133),galv)
        box("Repeater plinth",(0,0,.59),(.48,.33,1.07),metal)
        box("Reflective safety stripe",(0,-.186,.45),(.46,.024,.058),pearl)
        box("Reflective safety stripe",(0,-.185,.31),(.46,.024,.032),red)
        box("Padded swing antenna",(0,.115,1.55),(.048,.046,.91),galv,.006)
        box("Antenna top light",(0,.115,2.025),(.10,.10,.09),amber,.021)
        for zz in [1.42,1.61,1.81]: box("Antenna insulator",(0,.115,zz),(.12,.075,.036),rubber)
    box("Console cast aluminum",(0,.345 if kind=="Shelter" else -.09,1.25),(.72,.33,.37),galv,.037)
    fy=.163 if kind=="Shelter" else -.272
    box("Gasket and faceplate",(0,fy,1.255),(.65,.04,.29),metal,.018)
    box("LED amber",(-.09,fy-.033,1.30),(.33,.023,.07),amber,.01)
    box("AckLamp",(-.09,fy-.053,1.30),(.33,.02,.065),green,.01)
    for x in [-.24,-.15,-.06,.03]:
        box("Series service key",(x,fy-.028,1.19),(.068,.035,.045),blue,.007)
    cylinder("Transmit push plate",(.21,fy-.036,1.247),.067,.034,red,True)
    for x in [-.285,.285]:
        for z in [1.133,1.372]: cylinder("Sealed machine screw",(x,fy-.032,z),.012,.022,galv,True)
    for z in [.76,.72,.68]:
        for x in [-.202,-.125,-.048,.029,.106,.183]: box("Inverted rain louver",(x,fy+.124,z),(.052,.039,.017),rubber,.003)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str((OUT/"source")/(kind+".blend")))
    bpy.ops.export_scene.gltf(filepath=str(OUT/(kind+".glb")),export_format="GLB", export_apply=True, export_yup=True, export_animations=False)

for name in ("Shelter","Relay"): run(name)

def cargo(kind):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    case = kind == "ArchiveCarry"
    shell=mat("Sealed enclosure",(.17,.23,.25) if case else (.46,.30,.155),.41 if case else .0,.49)
    seal=mat("Silicone trim",(.025,.036,.037),.12,.65)
    inset=mat("Zinc cleats",(.36,.38,.345),.85,.45)
    mark=mat("Daylight reflective color",(.69,.4,.11) if case else (.16,.53,.51),.15,.38)
    ivory=mat("Weatherproof labels",(.76,.70,.51),.12,.62)
    # Blender Y maps to engine -Z; the runtime turns this module outward.
    # The pack does not change the player capsule or travel controls.
    box("Waterproof record case" if case else "Folded document envelope",
        (0,0,0),(.32,.095 if case else .047,.205 if case else .165),shell,.018)
    box("Compression gasket",(0,.036 if case else .018,0),(.323,.018,.152 if case else .128),seal,.009)
    box("Raised identification plate",(0,.056 if case else .033,.017),(.23,.012,.077),mark,.006)
    for x in [-.096,.096]:
        box("Retaining webbing",(x,.043 if case else .028,0),(.037,.025,.19 if case else .151),seal,.006)
        for z in [-.052,.071]:
            box("Cinch clamp",(x,.06 if case else .04,z),(.027,.017,.023),inset,.006)
    for x,z in [(-.015,.035),(.019,.035),(-.015,.011),(.019,.011)]:
        box("Inventory stripe",(x,.069 if case else .047,z),(.017,.004,.008),ivory,.002)
    if case:
        for x in [-.141,.141]:
            for z in [-.094,.094]:
                box("Impact corner guard",(x,.026,z),(.032,.05,.03),inset,.006)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/(kind+".blend")))
    bpy.ops.export_scene.gltf(filepath=str(OUT/(kind+".glb")),export_format="GLB",export_apply=True,export_yup=True,export_animations=False)

for name in ("RosterCarry","ArchiveCarry"): cargo(name)
