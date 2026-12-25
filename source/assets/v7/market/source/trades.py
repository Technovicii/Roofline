"""Alternative merchant interiors; vary activity by district and by opening.
All fit inside a shallow shadowbox. No passage, occupied shelf or route
changed. Tall content never occupies a window below the old shop captions.
"""
def interiors():
    p=Part('BronzeChest',42,36,2)
    B=p.box
    # Shuttered balance and cash safe. Worn wood, blackened keys and raised
    # metal counter seal without modern lettering on the register's glass.
    for s in (-1,1):
        x=s*.772
        p.panel(x,-.073,1.534,1.412,1.217,INDIGO,(.46,.61,.87,.38))
        B(x,-.136,1.006,1.303,.129,.176,FIR,.016)
        B(x,-.159,1.098,1.326,.127,.039,BRASS,.005)
        if s>0:
            B(x,-.123,1.53,.998,.115,.831,BOTTLE,.027)
            frame(p,x,-.168,1.542,.913,.718,.073,.058,COPPER,BRASS)
            p.lathe((x,-.186,1.55),[(.0,.223),(.011,.203),(.019,.179,BRASS),(.029,.093,CAST),(.033,.052,HIGHLIGHT)],TEAK,18,rx(pi/2))
            for k in range(6):
                q=ry(k*pi/3)
                B(*(V((x,-.212,1.55))+q@Z*.143),.022,.012,.061,BRASS,q=q)
        else:
            B(x,-.129,1.187,.831,.145,.116,CHESTNUT,.018)
            B(x,-.129,1.568,.069,.069,.752,OAK,.008)
            p.beam((x-.489,-.129,1.867),(x+.489,-.129,1.867),.049,.06,BRASS)
            p.lathe((x,-.176,1.865),[(0,.088),(.017,.061,HIGHLIGHT)],COPPER,10,rx(pi/2))
            for t in (-1,1):
                a=x+t*.357
                for v in (-1,1):
                    p.rod((a,-.125,1.862),(a+v*.214,-.125,1.429),.012,BRASS,5)
                p.beam((a-.209,-.129,1.429),(a+.209,-.129,1.429),.044,.111,BRASS)
                for j in range(2):
                    B(a+j*.105-.067,-.137,1.45+.037*(j+1),.082,.106,.067+.035*j,COPPER,.013)
    p.finish()

    p=Part('Fanlight',49,33);B=p.box
    # Pale woven screens that read as closed bays; characteristic octagonal
    # sea-green motif and side rail. Whitework intentional, not emissive.
    for s in (-1,1):
        x=s*.769
        p.panel(x,-.092,1.531,1.413,1.222,LINEN,(.44,.54,1.11,.884))
        p.panel(x,-.105,1.117,1.418,.389,JADE,(.62,.68,.941,.832))
        for k in range(6):B(x+(k-2.5)*.239,-.112,1.728,.024,.049,.824,TEAK)
        B(x,-.117,1.325,1.427,.057,.052,BOTTLE)
        B(x,-.124,1.109,.321,.052,.236,FIR,.009,ry(.7854))
        p.lathe((x,-.145,1.113),[(0,.096),(.021,.083,HIGHLIGHT)],BRASS,8,rx(pi/2))
        for k in (-1,1):
            p.beam((x+.66*k,-.115,1.39),(x+.405*k,-.115,2.136),.047,.042,FIR)
    p.finish()
    p=Part('Draper',44,34,2);B=p.box
    # Borrowed light on folded fabric, slanted curtains and narrow paper seals.
    for s in (-1,1):
        x=s*.77
        p.panel(x,-.073,1.548,1.429,1.222,CAST,(.37,.49,.747,.48))
        for i in range(3):
            a=x+(i-1)*.427
            for j in range(3+(1+(s+i)%2)):
                B(a+R.uniform(-.031,.031),-.137,.984+.096*j,.403,.139,.103,[INDIGO,FLAX,GLAZE,CREPE,COIR][(i+j)%5],.032)
            B(a,-.194,1.134+.046*((1+s+i)%2),.056,.031,.416+.087*((1+s+i)%2),CREPE)
        for i in range(8):
            l=x+(i-4)*.177;r=l+.177
            def q(t,z):return (t,-.137+.042*cos((t-x)*18.),z)
            p.quad(q(l,1.658+.19*(l-x)*s),q(r,1.658+.19*(r-x)*s),q(r,2.113),q(l,2.113),
                   RUSSET if s>0 else JADE,(.7,1.14,1.01,.53))
            p.beam(q(l,1.658+.19*(l-x)*s),q(r,1.658+.19*(r-x)*s),.029,.021,OAK)
    p.finish()
    p=Part('SundialBlind',49,32)
    B=p.box
    # Crescent fan saved at the high sash. Openings are recessed, not holes.
    for s in (-1,1):
        x=s*.609
        p.panel(x,-.081,-.071,1.137,1.676,LINEN,(.341,.682,.85,.79))
        B(x,-.111,.598,1.149,.065,.072,BRASS)
        for k in range(4):
            B(x+(k-1.5)*.269,-.118,-.202,.039,.057,1.481,FIR)
        B(x,-.147,-.282,.761,.061,.073,TEAK)
        for j in range(10):
            a=tau*j/10;b=tau*(j+1)/10
            def edge(t):return (x+cos(t)*.381,-.141,-.282+sin(t)*.443)
            p.beam(edge(a),edge(b),.041,.036,BOTTLE)
        p.lathe((x,-.179,-.282),[(0,.053),(.024,.041)],BRASS,8,rx(pi/2))
    p.finish()
interiors()
