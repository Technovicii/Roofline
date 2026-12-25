"""陶坊 • 白天点着的窑 / Kiln court at first light, Blender 4.3.

Hand-set joinery on the undersides of CeramicSouth and the firing canopy,
not a replacement wall. The eastern thermal, skylight, planked landing,
two high jumps and all COL_ locators remain exactly as surveyed.
See market_morning.gd for the three matching practicals.
"""
if __name__=='__main__':
    import sys
    from pathlib import Path
    sys.dont_write_bytecode=True
    HERE=Path(__file__).resolve().parent
    sys.path.insert(0,str(HERE))
    import market_model
from quay_art import *

# Only existing Enamel / Filament! batches, not a marker or a light card.
SHELL='d3c29b'
WAX='edba75'
SMOKE='354a4c'
IRON='482e2c'
BRICK='984437'
RUSSET='98402c'
GILT='d3a359'
WHEAT='b9824a'
JET='253239'
AZURE='337472'
COLD='396473'
PEACH='e49d72'
DUSK='345364'

def ceiling(tag,p,w,d,h,paint):
    # Retain the original top, sides and minimum underside of both survey
    # slabs. Cut the two coffers *inside* their thickness instead of adding
    # beams below the collision. All coordinates are metres east/north.
    if tag=='CeramicSouth':
        west,east,bottom,front,depth=131.027,138.951,-150.423,-144.701,.281
    else:
        assert tag=='FireHoodCrest'
        west,east,bottom,front,depth=131.971,138.642,-151.089,-148.869,.305
    assert p.x-w*.5<west<east<p.x+w*.5
    assert p.y-d*.5<bottom<front<p.y+d*.5
    assert depth<h-.104
    outside=[p+V((s*w*.5,t*d*.5,0)) for s,t in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    inside=[V((x,n,p.z)) for x,n in [(west,bottom),(east,bottom),(east,front),(west,front)]]
    corners=outside+[v+Z*h for v in outside]+inside+[v+Z*depth for v in inside]
    faces=[(4,5,6,7),(12,15,14,13)]
    for i in range(4):
        j=(i+1)%4
        faces.extend([(i,j,4+j,4+i),(i,8+i,8+j,j),(8+i,12+i,12+j,8+j)])
    mesh(corners,faces,paint)

def coffer():
    # Fit to CeramicSouth (x=131..139, N=-154..-144.68; bottom 7.36 m).
    # All work stops short of the sill, with no cross-member in the opening.
    p=V((134.97,-145.754,7.641))
    new("Zinc_Celadon_Soffit",p)
    def B(x,n,z,s,t,h,c,q=Q):
        box(p+V((x,n,z)),(s,t,h),c,q)
    # Restore a legible wood joint even in reflection light. The two deep
    # ends are backed by the existing porch, clear of the skylight.
    for side in (-1,1):
        for j in range(4):
            x=side*(.517+.979*j)
            B(x,-1.816,-.013,.904,5.032,.023,[WHEAT,PEACH,WHEAT,RUSSET][j])
            for dx in (-.429,.429):
                B(x+dx,-1.756,-.021,.023,4.985,.021,IRON)
        for j in range(3):
            x=side*(.994+.978*j)
            B(x,-1.821,-.032,.098,5.372,.063,SMOKE)
            B(x,-1.821,-.068,.057,5.327,.017,AZURE)
        # Mortised returns at the skywell, plus small inset studs.
        for k in (0,1):
            x=side*(3.788-.228*k)
            B(x,-.047,-.051,.183,1.928,.096,AZURE if not k else IRON)
            B(x,.372,-.111,.202,1.19,.059,WHEAT)
            B(x,.657,-.186,.137,.451,.102,IRON)
            B(x,.658,-.249,.151,.432,.044,GILT)
        for j in range(4):
            x=side*(.516+j*.971)
            B(x,.807,-.104,.837,.143,.023,RUSSET)
            B(x,.810,-.121,.105,.106,.021,SHELL,rz(.785398))
            for r in (-.242,.242):
                B(x+r,.810,-.118,.166,.027,.014,WAX)
    # Upper lintel has a dark reveal on both sides; white ceramic binding
    # on the rim, with very little protrusion beyond the original timber.
    for n,z,w,h,c in [(.978,-.032,.122,.057,IRON),(.941,-.066,.079,.038,SHELL),
                       (.808,-.051,.181,.098,COLD),(.66,-.047,.092,.078,GILT),
                       (.564,-.032,.117,.054,BRICK),(-1.362,-.046,.141,.089,IRON),
                       (-1.381,-.098,.082,.039,WHEAT),(-3.178,-.037,.178,.063,DUSK)]:
        B(0,n,z,7.84,w,h,c)
    # Inset clay lamp: light is squeezed between concentric steps of the
    # rosette. The top of the nearest spread wing is >1 m beneath it.
    p=p-Y*.315
    for z,r,h,c in [(-.038,.812,.066,IRON),(-.074,.752,.038,AZURE),
                    (-.097,.643,.028,GILT),(-.114,.583,.026,JET),
                    (-.137,.451,.031,SHELL),(-.158,.386,.027,AMBER)]:
        cyl(p+Z*z,r,h,c,12,rz(pi/12))
    for j in range(12):
        q=rz(tau*j/12)
        a=p+q@X*.537-Z*.133
        box(a,(.093,.089,.033),WAX,q@rz(pi/4))
        if not j%2:
            box(p+q@X*.214-Z*.178,(.364,.021,.027),IRON,q)
    cyl(p-Z*.187,.131,.032,IRON,12)
    cyl(p-Z*.208,.091,.021,WAX,12)
    finish()

def mantles():
    # Low arch keys, poker pivots, ash sill and glazed banded crocks.
    # The existing six light slits per boiler remain the heat source.
    new("Zinc_Ceramic_AshGrates",V((135.,-152.,7.8)))
    for x,n in [(133.162,-152.654),(137.20,-152.31)]:
        p=V((x,n,7.8))
        def B(x,y,z,a,b,h,c,q=Q):box(p+V((x,y,z)),(a,b,h),c,q)
        # An iron sill and an ochre catch light under each fire door.
        B(0,1.26,.335,1.136,.242,.137,IRON)
        B(0,1.287,.424,1.212,.228,.047,PEACH)
        B(0,1.402,.355,.988,.023,.044,WHEAT)
        for side in (-1,1):
            B(side*.522,1.227,1.106,.138,.239,1.378,IRON)
            B(side*.524,1.328,1.105,.082,.071,1.303,BRICK)
            B(side*.351,1.331,1.063,.028,.046,1.109,WHEAT)
            for h in (.576,1.556):
                B(side*.522,1.342,h,.149,.064,.132,SMOKE)
                cyl(p+V((side*.522,1.383,h)),.044,.068,GILT,7,rx(pi*.5))
        for i in range(7):
            z=.613+.18*i-.09
            B(0,1.314,z,.83,.028,.074,BRICK)
            B(0,1.33,z-.029,.82,.035,.025,PEACH)
        B(0,1.354,1.067,.055,.083,1.178,IRON)
        B(0,1.35,1.582,1.023,.063,.071,SMOKE)
        for j in range(-3,4):
            t=j*.176
            h=1.762+.315*cos(pi*t/1.096)
            B(t,1.208-.34*t*t,h,.154,.244,.263,WHEAT if j==0 else RUSSET,ry(.71*t))
        # Shaded ceramic scales continue around the shoulder of the kiln.
        for k in range(14):
            q=rz(tau*k/14)
            a=p+q@Y*1.088+Z*3.407
            box(a,(.361,.103,.192),BRICK if k%2 else RUSSET,q@rx(.19))
            box(a+q@Y*.056,(.094,.018,.094),GILT if not k%2 else AZURE,q@ry(pi/4))
        # Flue boot under the already-solid slab. No trim sticks beyond
        # the cooking-side boundary or projects through the upper crossing.
        cyl(p+Z*5.156,.981,.146,IRON,12)
        ring(p+Z*5.085,.972,.083,.057,WHEAT,12)
    # Roof underside at 13.05. The visible ends are safely inside the
    # 131.94..138.67 x -153.80..-148.84 m rectangular underside.
    for j in range(7):
        a=V((132.38+.959*j,-149.972,13.306))
        box(a,(.756,2.149,.067),WHEAT if j%2 else BRICK)
        box(a-Z*.069,(.221,2.149,.141),IRON)
        box(a+Y*.992-Z*.126,(.368,.144,.203),COLD)
        box(a+Y*1.043-Z*.147,(.281,.063,.041),GILT)
    box(V((135.317,-149.13,13.192)),(6.613,.174,.177),RUSSET)
    box(V((135.317,-149.131,13.087)),(6.593,.187,.044),GILT)
    finish()

def build():
    section('13 / Celadon gallery • light above the drying loft')
    coffer()
    mantles()

if __name__=='__main__':
    # Authoring preview: main map export calls build() instead, so there
    # will be no separately loaded duplicate and no new unbounded batch.
    build()
    out=Path(os.environ.get('BELL_FIRING_PREVIEW',str(HERE/'preview')))
    out.mkdir(exist_ok=True,parents=True)
    bpy.ops.export_scene.gltf(filepath=str(out/'firing.glb'),export_format='GLB',
        export_vertex_color='ACTIVE',export_normals=True,export_texcoords=True,
        export_animations=False,export_cameras=False,export_lights=False,export_yup=True)
    print('FIRING',T.objects,T.triangles,T.ncol,flush=True)
