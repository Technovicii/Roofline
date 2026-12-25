"""The Apothecary double cross. Read sizes directly from the additive
physics table; the enamel nosing and the top of each platform coincide.
Across the alley leaded glass and woven kapok use different section cuts.
"""
import ast
survey_file=source.parents[3]/'game/openstory/cinema_market_crossing.gd'
survey_payload=survey_file.read_text().split("const FIXTURES := ",1)[1].split("static func",1)[0]
for row in ast.literal_eval(survey_payload):
    name,x1,x2,n1,n2,level,thickness=row
    east=name=='ApothecaryTransom'
    width=n2-n1
    reach=x2-x1
    s=1 if east else -1
    W=width*.5;D=reach*.5
    q=rz(s*pi*.5)
    lipcolor=VERDIGRIS if east else COPPER
    banner=IVY if east else MARS
    place=((x1+x2)*.5,(n1+n2)*.5,level)
    # Structural core and edge casing: reserve 18mm at the top for treads.
    o=Part('Shop'+name,0,79,0)
    o.box(0.,0.,-(thickness+.045)*.5,width-.045,reach-.045,thickness-.045,BLACKWOOD,.029)
    for u in [-1,1]:
        o.box((W-.046)*u,0.,-thickness*.5,.092,reach,thickness,lipcolor,.018)
        o.box((W-.062)*u,0.,-.072,.128,reach-.019,.058,BRASS,.012)
    o.box(0.,-D+.057,-thickness*.5,width,.114,thickness,lipcolor,.015)
    o.box(0.,D-.083,-thickness*.5,width-.153,.166,thickness,CHESTNUT,.017)
    o.box(0.,-D+.026,-.088,width-.017,.054,.101,CREPE,.011)
    o.box(0.,-D+.114,-.012,width-.121,.124,.024,BRONZE,.006)
    o.box(0.,-D+.113,-.004,width-.145,.099,.009,CREPE,.003)
    # Soldered seam on curved iron drain. The outer edge is continuous, unlike
    # a guardrail or a false upright blocking a running line.
    o.rod((-W+.022,-D+.049,-thickness+.054),(W-.022,-D+.049,-thickness+.054),.056,BRONZE,14)
    count=5 if east else 9
    for j in range(count):
        x=(width-.174)*((j+.5)/count-.5)
        o.box(x,-D+.033,-.201,(width-.179)/count-.048,.055,.087,banner,.01)
        for k in [-1,1]:
            o.lathe((x+k*(width-.174)/count*.321,-D+.01,-.201),[(0,.019),(.012,.024),(.022,.016)],BRASS,8,rx(pi*.5))
        if not east:
            # Dovetailed, double cap fascia, with individual ceramic keys.
            o.box(x,-D+.031,-.289,.147,.091,.119,TEAK,.036,ry(pi*.25))
            o.lathe((x,-D-.01,-.289),[(0,.037),(.019,.043),(.027,.026)],BRONZE,7,rx(pi*.5))
    if east:
        # Frosted transom, six glass leaves with seams, mullions and brass corner tabs.
        for i in range(3):
            x=(i-1)*(width-.23)/3
            for j in [-1,1]:
                size=(width-.253)/3
                y=.043+j*(reach-.24)/4
                o.box(x,y,-.021,size-.022,(reach-.271)*.5,.041,GLAZE,.009)
                o.box(x,y,-.005,size-.075,(reach-.375)*.5,.011,CELADON,.004)
                for v in [-1,1]:
                    for m in [-1,1]:
                        o.box(x+v*size*.357,y+m*(reach-.284)*.153,-.001,.066,.066,.008,BRONZE,q=rz(.7854))
                # Central radial flower of eight linked bronze crescents.
                o.ring((x,y,.003),.099,.009,BRONZE,n=18)
                o.ring((x,y,.005),.047,.014,CAST,n=16)
                for k in range(8):
                    a=tau*k/8.
                    o.box(x+.148*sin(a),y+.148*cos(a),.003,.038,.066,.005,BRONZE,q=rz(-a))
        for i in range(4):
            x=(i-1.5)*(width-.23)/3
            o.box(x,.036,-.016,.047,reach-.261,.038,BRONZE,.006)
        o.box(0,.048,-.017,width-.22,.038,.041,BRONZE,.004)
    else:
        # Each board is individually rounded. A slim central drying mat remains
        # below the height of the guide strips so the whole thing is traversable.
        N=10
        for k in range(N):
            dim=(reach-.356)/N
            y=-D+.178+(k+.5)*dim
            o.box(0.,y,-.022,width-.166,dim-.003,.044,[TEAK,FIR,TEAK,CHESTNUT][k%4],.006)
            for u in [-1,1]:
                o.lathe(((W-.134)*u,y,-.004),[(0,.014),(.009,.018)],BRONZE,6)
        for side in [-1.,1.]:
            x=side*(W-.329)
            o.box(x,.0,.003,.096,reach-.433,.006,BRONZE)
            o.box(x,.0,.007,.063,reach-.433,.004,MARS)
        o.box(0,.0,.002,1.238,1.172,.006,BLACKWOOD)
        for k in range(17):
            x=(k-8)*.069
            o.box(x,.0,.007,.066,1.138,.006,COIR if k%2 else FLAX)
        for j in [-1,1]:
            o.box(0,.483*j,.011,1.193,.062,.004,MARS)
            o.box(0,.416*j,.011,1.193,.031,.004,IVY)
    # Pair of iron brackets, filed edge, integrated mounts. No posts or
    # diagonal supports pass through the pedestrian envelope y=0..1.78.
    for side in [-1.,1.]:
        drop=.308 if east else .961
        for dx in ([W-.186] if east else [W-.244,W-.711]):
            x=side*dx
            o.box(x,D-.092,-thickness-drop*.5,.184,.176,drop,CAST,.023)
            o.box(x,-.011,-thickness-.051,.119,reach-.115,.116,BRONZE,.013)
            o.beam((x,-D+.164,-thickness-.041),(x,D-.12,-thickness-drop+.057),.089,.082,BLACKWOOD,.009)
            for t in [-1,1]:
                o.lathe((x,D-.182,-thickness-drop*(.51+t*.29)),[(0,.028),(.034,.038),(.047,.026)],BRASS,8,rx(pi*.5))
            if not east:
                for t in range(9):
                    T=(t+.5)/9.
                    o.box(x,-D+.377+T*(reach-.62),-thickness-.134-T*.386,.089,.06,.117+T*.749,CHESTNUT)
    put(o.label,place,q)
