"""Measured survey, East, North, Height. Imported by the Blender authoring
pass, and emitted as Godot constants when run as a script. One provenance for
every physical roof lip, supported public gallery, dock and slope."""
from pathlib import Path
from math import hypot
import json
HERE=Path(__file__).resolve().parent
GDS=HERE.parents[3]/'game/openstory/market_quays.gd'
LOTS=[]
RAMPS=[]
LIFTS=[]
MAP={}
def lot(k,x,x2,n,n2,z,style='court',base=0.):
    assert x2>x and n2>n and z>base and k not in MAP and min(x,n)>=-180 and max(x2,n2)<=180,(k,x,x2,n,n2,z,style,base)
    row=[k,x,x2,n,n2,base,z,style]
    LOTS.append(row);MAP[k]=row
def pier(k,x,x2,n,n2,z,style='deck',thick=.44):
    lot(k,x,x2,n,n2,z,style,z-thick)
def ramp(x,n,z,xx,nn,zz,w=4.):
    assert abs(z-zz)<hypot(xx-x,nn-n)*.68
    RAMPS.append([x,n,z,xx,nn,zz,w])
def read(records):
    for line in records.strip().splitlines():
        if not line or line.startswith('#'):continue
        tag,*parts=line.split()
        if tag=='/':ramp(*map(float,parts));continue
        if tag=='^':LIFTS.append(list(map(float,parts)));continue
        style=parts[5] if len(parts)>5 else 'court'
        args=list(map(float,parts[:5]))+[style]+list(map(float,parts[6:]))
        if tag[0]=='+':pier(tag[1:],*args)
        else:lot(tag,*args)
for k,(x1,x2,z1,z2) in enumerate([(-111,-68,-68,68),(68,111,-68,68),(-111,111,68,108),(-111,111,-110,-68),
  (-180,-128,-110,108),(128,180,-110,108),(-180,180,139,180),(-180,180,-180,-131)]):
    lot('Isle_%s'%k,x1,x2,z1,z2,0,'ground',-6)
for k,(x,w,lo,hi) in enumerate([(-161,7,108,139),(-69,6,108,139),(0,11,108,139),(77,18,108,139),(157,6,108,139),
        (-158,6,-131,-110),(-86,6,-131,-110),(0,11,-131,-110),(53,5,-131,-110),(96,8,-131,-110),(147,7,-131,-110)]):
    pier('Locks_%s'%k,x-w/2,x+w/2,lo,hi,0,'low')
for s,(west,east) in enumerate([(-128,-111),(111,128)]):
    for j,(north,w) in enumerate([(-94,5),(-35,6),(0,11),(45,5),(94,6)]):
        pier('EastWest%s_%s'%(s,j),west,east,north-w/2,north+w/2,0,'low')
read("""
# A catch roof in the old bazaar. The near miss here is intentional.
/ 21 15 5.9 21 21 9.45 4.65
FirstFlight 18.5 30.7 21 26 9.45 dock 5.90
# Blue arcade, half-shutter and east dye studio
+IndigoArcade 72 88 32 45 7.40 hall
/ 80 17 0 80 32 7.4 5.2
+BleachingRack 73 88 49.7 61 8.15 hall
Lintel1 75 75.45 55.3 56.3 11.31 paint 8.15
Lintel2 84.55 85 55.3 56.3 11.31 paint 8.15
Shutter 75.45 84.55 55.3 56.3 11.31 gate 9.35
PlaitedRise 74 88 65.7 75 10.5 indigo
TeaTrim 73 88 75 80 12.4 lacquer
Ledger 72 89 80 92 14.5 lacquer
BleachWest 69 74 66 75 8.65 ink
MillSteps 69 74 61.5 66 6.8 brick
MillPulley 69 74 58 61.5 4.78 plinth
MillSeat 69 74 54 58 2.7 plinth
MillBench 69 74 51 54 .98 plinth
EastInn 95 106 31 45 6.65 indigo
Soak 94 106 50 63 7.25
/ 101 17 0 101 31 6.65 4
+Balcony 88 94 58 61 7.25
WashSteps 94 106 68 74 9.85 ink
WashLift 94 106 74 89 11.85 indigo
WashPole 99 105 76 88.35 13.73 plinth 11.85
# Left dogleg out from the ledger, turn right and fly over water to the tower
KilnStrip 66.1 77.3 96.5 100 16.8 indigo
KilnStrip2 66.1 76 100 103.45 18.65 indigo
+Launch 66.1 76 103.45 111 20 dock .7
Kiln 66.5 75.6 103.45 108 19.3 ink
KilnAnnex 94 106 94 107 13.45 brick
Dyestuff 93 101 96 104 15.45 plinth 13.45
Embroidery 93 97 99 104 17.45 plinth 15.45
+Shelf 80.55 93 99 103 17.45
+CounterweightFoot 80.55 86.45 103 107.25 17.45 hall
Counterweight 80.55 86.45 103 107.25 18.95 plinth 17.45
# The two ferries are lower than the shore. Both lead to grip recoveries.
+TeaLighter 63.1 67.76 120.6 135.2 -2.91 boat .714
+TeaCleat 61.58 65.53 136.92 139 -1.47 slip 1.84
+MillLighter 95.89 101.32 118.93 135.01 -2.84 boat .886
+MillCleat 98.73 103.85 136.76 139 -.96 slip 2.266
+BellLanding 75.25 84.75 141 152 13.6 hall .57
BellApproach 73 87 155.5 159 16 brick
BellSpire 71 89 159 176 17.4 lacquer
BellTower 76.5 83.5 164 170 34.38 monument 17.4
^ 68 146 0 4.1 13.65 5.9
+BellWindEdge 72 75.25 143 149 13.6
BellRepair 90 97 142 151 9.85 brick
BellSalvage 94 97 144 150.7 11.8 plinth 9.85
BellCable 101 110 142 151 7.85 ink
BellTool 102 109 155 165 6.95 brick
/ 105 177 0 105 165 6.95 3.5
BellGuard 101 110 148 148.6 8.70 rail 7.85
BellCourt 94 99 155.7 173 11.75
BellStair 94 99 161 171 13.65 plinth 11.75
BellClip 94 99 165 170 15.65 plinth 13.65
# Swallow speed run and book market
WindLibrary 55 66 71 83 8.98
/ 53 66 0 53 74 3 3.4
+LibraryLanding 51 55 74 80 3
LibrarySlab 51 55 80 83 5 plinth
LibraryShelf 51 55 83 87 6.97 plinth
LibraryLip 55 59 67.3 71 3.1 plinth
LibraryCorner 59 65 68 71 5.16 plinth
LibraryCorner2 62 65 68 71 7.21 plinth 5.16
PressHall 49 66 88 99 10.45 indigo
PressRise 56 65 94 99 12.4 plinth 10.45
PressShed 52 66 99 107 14.45 indigo
PressRail 57 66 100 107 16.45 plinth 14.45
PressTop 60 66 100 107 18.5 plinth 16.45
+GlassHouse 10 26 149 161 11.9 hall
BookArc 8 24 165.75 176 9.8 ink
GearLeft -9 3 165 175 8.82 brick
/ -3 147 0 -3 165 8.82 4.6
GearPiers -19 -13 161 175 8.55
WeatherWheel 31 42 145 157 9.95 lacquer
WeatherStep 32 39 145 149 11.8 plinth 9.95
WeatherLoom 33 48 162 176 8.85
/ 63 172 0 48 172 8.85 3.7
+WeatherDeck 48 51.3 162 167.8 6.2
^ 29.5 161 0 3.6 8 5
GlassAnnex 52 62 142 155 7.1 brick
GlassBar 52 62 146 146.63 7.95 rail 7.1
# Water tower, west terraces, conservatory
+TeaWater -102 -86 -19 -9 6.4 hall
/ -93 4 0 -93 -9 6.4 4.2
BluePool -101 -85 -31 -23.8 8.9 teal
PoolStep -102 -84 -39 -31 10.8 ink
Reservoir -102 -84 -45 -35 12.80 teal 10.8
PoolBody -102 -84 -45 -39 10.8 teal
PoolCap -99 -87 -43 -37 14.95 plinth 12.80
WaterShop -79 -70 -42 -26 7 brick
WaterSill -79 -74 -37 -28 8.9 plinth 7
WaterOffice -83 -79 -36 -31 10.82 plinth
WaterSteps -78 -70 -20 -7 6 indigo
/ -74 4.5 0 -74 -7 6 4
WaterPath -104 -88 11 25 6.8 indigo
WaterPath2 -105 -88 29.8 42 7.62 ink
TrellisA -107 -91 47 59 9.9 teal
TrellisB -108 -91 59 65 11.84 teal
TrellisC -107 -93 65 82 13.83
FlowerDock -111 -99 69 79 16.12 dock 13.83
FlowerRail -111 -107 69 79 13.83 teal
Ferns -142 -130 69 80 11.75 teal
+FernsRoof -155 -142 67 81 11.75 hall
FernWall -174 -160 67 81 9.5 teal
FernPond -175 -160 50 62 8.7
FernGrove -175 -160 36 45 6.6 teal
/ -166 25 0 -166 36 6.6 4.5
Terrace -81 -70 14 28 6.5 brick
WestPrints -81 -70 33 43 7.4 indigo
Picking -85 -70 48 60 8.1 teal
Vines -85 -70 65 79 9.4
VineSteps -85 -80 68 77 11.35 plinth 9.4
/ -78 94 0 -78 79 9.4 4.35
+TrellisWalk -91 -85 55 59 8.1
^ -134 60 0 4.45 8.3 5.4
OrchardBay -145 -130 25 37 6.05 brick
OrchardThin -144 -130 41.8 51.2 8.8 teal
OrchardTea -145 -139 56.6 64 9.25 ink
+TeaRound -160 -145 56.6 60 8.7
/ -137 11 0 -137 25 6.05 4.5
OrchardPost -159 -153 25 38 8.05 ink
# Umbrella court and noodle market
+SilkShed 89 105 -37 -25 7.2 hall
/ 96 -10 0 96 -25 7.2 4.75
UmbrellaReeds 90 104 -54 -42 8.2 brick
PaperVat 89 104 -70 -59 10.65 lacquer
PaperSeal 89 104 -70 -65.4 12.52 plinth 10.65
Parasols 87 105 -88 -75 14.65 brick
Glaze 72 83 -82 -71 12.05 ink
Pulper 71 83 -65.7 -55 9.42
Cane 72 84 -50 -39 8.85 brick
Bamboo 71 84 -34 -24 6.4 ink
/ 78 -11 0 78 -24 6.4 4.8
ParasolsVault 90 104 -47.6 -47 9.06 rail 8.2
CaneVault 76 82 -44 -43.35 9.58 rail 8.85
+ParasolWalk 77 82 -93 -82 11.92
ParasolPad 70 86 -106 -93 11.92 brick
+SilkSpan 86 93 -103 -99 11.92
SilkPier 93 105 -107 -94 11.92 indigo
SilkStern 95 103 -107 -102 13.84 plinth 11.92
^ 89 -95 0 3.1 8.3 5.4
Warehouse -70 -54 -108 -95 13.92 brick
WarehouseTop -68 -56 -107 -99 15.86 dock 13.92
Hops -66 -55 -90 -80 12.8 ink
PastaRack -52 -39 -90 -75 10.45 lacquer
PastaMill -35 -22 -91 -75 9.5 indigo
PastaHall -17 -7 -91 -75 6.91 brick
/ -12 -62 0 -12 -75 6.91 3.55
SpiceHouse -83 -74 -105 -93 11.85
SpiceEdge -85 -76 -88 -73 9.38 ink
BowlWork -96 -91 -88 -72 7.18 brick
/ -94 -58 0 -94 -72 7.18 4.05
+Noodles -71 -53 -153 -137 10.75 hall
Pavilion -87 -76 -153 -136 8.45 lacquer
Scoop -72 -55 -173 -158 9.85 brick
Stock -50 -39 -174 -160 7.4
/ -45 -145 0 -45 -160 7.4 4.4
Cafeteria -35 -19 -173 -161 7.05 brick
Chili -35 -19 -155 -138 7.6 ink
^ -76 -160 0 4.6 7.5 5.4
# Sunset kite crown
Kite1 -105 -93 -152 -136 7.85 ink
Kite2 -122 -110 -153 -142 9.95 lacquer
Kite3 -136 -127 -153 -141 12.55 indigo
Kite4 -136 -127 -166 -158 14.84 indigo
Kite5 -151 -141 -168 -158 17.38 brick
Kite6 -168 -156 -168 -157 19.94 ink
Kite7 -167 -157 -152 -140 22.2 brick
Kite8 -151.7 -141 -153 -140 24.74 teal
/ -100 -170 0 -100 -152 7.85 4
# The west thermal now feeds a real catch, not an unscalable blank wall.
+KiteBrace -173.65 -168 -159 -155.74 16.68 deck .64
+KiteScale -173.65 -168 -162.75 -159 18.47 deck .61
^ -171 -151 0 4.55 16.75 5.4
# Lonely beacon, switchback roofs
Lantern1 130 141 8 23 8.1 ink
/ 171 27 0 171 40 6.5 4.2
Lantern2 146 158 9 22 10.3 brick
Lantern3 163 175 9 22 12.85 teal
Lantern4 164 175 -9 3.8 15.05 indigo
Lantern5 164 175 -26 -14 17.6 ink
Lantern6 164 175 -44 -31 20.15 ink
Lantern7 149 159 -44 -31 22.55 lacquer
Lantern8 134 144 -44 -31 24.98 ink
Lantern9 134 144 -26 -16 27.28 teal
Seaglass 150 158 -19 -11 28.6 brick
CoastBase 130 144 40 51 6.5
CoastStep 134 143 28.1 35 7.25 indigo
CoastClub 163 175 40 49 6.5 ink
CoastArc 148 159 40 50 7.15 brick
CoastTrim 141 149 -9 -5 8.3 ink
^ 138 -11 0 5.1 19.9 5.8
^ 154 -25 0 4.7 23.75 5.35
SaltA 130 141 -64 -49 13.95 indigo
SaltB 146 159 -64 -49 11.7 ink
SaltC 164 175 -64 -49 9.42
/ 169 -81 0 169 -64 9.42 4
SaltD 146 159 -81 -69 9.8 teal
# Salt sorting floor, open at ground level under the loading deck.
# The narrow press is the low entry; the open strip alongside it is a slower detour.
+SaltE 131 141 -73.9 -69 7.50 deck .85
+ScaleRoof 135.4 141 -80 -73.9 7.50 deck .85
+ScaleLoft 131 144.22 -80 -73.9 4.11 deck .41
ScaleLow 132.7 136.75 -71.46 -69 1.77 plinth
ScaleBench 132.7 136.75 -73.9 -71.46 3.74 plinth
+ScaleCorner 141 144.22 -73.9 -70.37 5.89 deck .65
ScaleRoll 138.48 139.26 -79.96 -76.21 6.65 loom 5.39
# Horizontal stack of screens, not an elevator. Catch from above this
# working chimney, cross the narrow top and grip the brick lookout.
^ 154 -56.65 11.7 3.82 8.88 5.78
+FlueNet 151.08 156.92 -49 -45.13 11.70 deck .49
+FlueEdge 151.38 156.62 -52.21 -48.89 20.04 deck .77
+FlueRail 151.38 156.62 -48.89 -46.27 21.27 deck .84

SaltF 131 140 -105 -99 7.5 brick
SaltG 145 159 -108 -91 9.25 indigo
/ 133 -84 0 133 -99 7.5 3.85
SaltH 163 175 -107 -92 6.85
Silkworm -57 -43 75 91 8.75 indigo
WormLoft -38 -24 73 90 11.05 teal
WormHouse -19 -7 73 90 9.75 lacquer
InkStone 8 21 71 82 8.7 ink
Jasper 26 42 71 86 7.85
StoneLoft 7 21 87 102 10.8 teal
JasperLoft 26 43 91 105 9.55 brick
BookStore -38 -24 95 106 9.5 brick
BookPages -19 -7 94 105 8 ink
+PageBridge -7 7 97 102 8
/ 12 55 0 12 71 8.7 3.5
/ -61 83 0 -61 100 8.4 3.85
HighShelf -62.95 -44 100 106 8.4 ink
BleachBench -81 -73 99 106 8.45 teal
Berry -104 -90 86 103 10.5 lacquer
Apples -151 -133 87 102 7.5 brick
SeedBank -175 -157 86 104 8.05 teal
Waffle 132 145 56 74 8.95 brick
Waffle2 150 163 55 69 10.85 lacquer
Waffle3 151 165 74 88 9.6 ink
Waffle4 131 146 79 90 8.25 teal
Waffle5 133 149 96 105 7.9 ink
Waffle6 154 168 94 106 6.8
/ 174 83 0 174 67 7.35 3.5
Waffle7 168.5 176 55 67 7.35
RockSeat -162 -157 146 152 5.12 plinth
RockStep -162 -157 152 155 3.25 plinth
RockStep2 -162 -157 155 158 1.3 plinth
/ -70 145 0 -70 161 8 4.5
/ 157 159 0 157 173 6.7 3.5
+NorthEntry 155 159 173 177 6.7
^ 157 156 0 4.15 5.75 5.4
/ 0 -142 0 0 -159 7.45 4
+LimeApron -6 2 -163 -159 7.45
/ 103 -138 0 103 -154 8.65 3.5
+EmberEntry 101 108 -158 -154 8.65
^ 146 -146 0 3 6 5.4
/ 60 -71 0 60 -87 8 3.5
+ThreadStep 56 62 -91 -87 8
/ -155 -82 0 -155 -99 7.15 3.5
+KilnFoot -157 -150 -105 -99 7.15
+KilnBridge -160 -150 -66 -62 7.56
^ -155 -17 0 4.2 7.75 5.4
/ -102 0 0 -102 11 6.8 3.5
/ -79 1 0 -79 14 6.5 3.95
""")
def hamlet(prefix,n,span,rows,h,facet,entry):
    for i,(lo,hi) in enumerate(rows):
        start=n+(1.3 if i%3==1 else .0)
        end=n+span-(1.7 if i%3==2 else .0)
        style=['teal','brick','indigo','court','ink','lacquer'][(i+facet)%6]
        if i==entry:pier(prefix+str(i),lo,hi,start,end,h[i],'hall')
        else:lot(prefix+str(i),lo,hi,start,end,h[i],style)
hamlet('Quarry',142,14,[(-174,-163),(-157,-141),(-136,-119),(-114,-100),(-95,-85),(-62,-48),(-43,-27),(114,127),(132,148),(162,176)],[5.8,7.25,8.8,11,13.25,8.85,7.5,8.6,7.4,6.35],2,6)
hamlet('NorthEnd',161,14,[(-176,-166),(-161,-144),(-139,-126),(-121,-106),(-101,-87),(-82,-66),(-60,-47),(-42,-26),(116,133),(139,154),(159,173)],[7.8,9.45,10.25,12.5,10.1,8,7.2,8.2,9.45,7.05,6.7],3,2)
hamlet('Ember',-154,16,[(9,22),(27,41),(46,61),(68,80),(85,95),(108,123),(128,142),(149,160),(165,176)],[7.05,8.9,6.4,8.2,9.6,8.65,7.8,7.,9.35],2,6)
hamlet('Lime',-175,16,[(-15,-6),(9,21),(26,43),(48,61),(66,79),(84,98),(103,115),(121,133),(138,149),(155,165),(170,177)],[7.45,8.65,11.1,8.6,6.65,8.4,9.1,11.4,9.,8.25,9.9],5,9)
hamlet('Thread',-88,14,[(8,21),(26,40),(45,56)],[6.45,8.5,10.6],4,2)
hamlet('Yarn',-109,15,[(8,21),(26,40),(45,59)],[8.5,11.1,9.6],2,0)
for idx,(z,d) in enumerate([(-107,[6.35,7.15]),(-88,[8.12,9.8]),(-68,[7.56,10.1]),(-47,[9.22,8.2]),(-26,[10.3,7.45]),(-7,[8.,6.8]),(11,[7.75,8.8])]):
    for j,x in enumerate([-176,-150]):
        if idx==6 and j==1:continue
        k=f'KilnCourt{idx}_{j}'
        # Do not face the orchard ramp into the old kiln wall. Leave a
        # 5.4 m forecourt for the street approach, camera, and landing.
        if idx==6 and j==0:lot(k,x,x+16,z,19.6,d[j],'ink')
        elif idx==2 and j==1:pier(k,x,x+18,z,z+15,d[j],'hall')
        else:lot(k,x,x+16+(idx%2),z,z+14-(1 if j else 0),d[j],['brick','ink','court','lacquer','teal'][(idx+2*j)%5])
read("""
# Silkwater Basin. New lower floor on both sides of the existing 17m wide
# east channel. Normal bridge freight and arch clearance stay untouched.
+ReedNorth 111 115.43 -18 -10 0 freight .49
/ 113.18 -24.55 -1.92 113.18 -18 0 4.24
+ReedUnder 111 115.37 -46.67 -24.55 -1.92 freight .51
+ReedBarge 111.41 115.54 -59 -51.1 -2.64 freight .682
+CoastBarge 120.29 124.62 -58.4 -50.82 -2.11 freight .734
+CoastLanding 123.57 128 -71 -62.44 -1.07 freight .643
+SaltUnder 123.61 128 -46.35 -23.2 -2.99 freight .492
/ 125.78 -23.2 -2.99 125.78 -12.3 0 4.36
+SaltNorth 123.61 128 -12.3 -8.7 0 freight .49
+NorthLighter 118.2 121.2 -23.78 -17.6 -2.33 freight .732
+ReedRack 111 115.06 -72 -64.14 -.68 freight .772
+CrateFoot 123.92 128 -71.72 -68.25 .85 freight 1.92
+CrateElbow 123.92 128 -75.1 -71.72 2.85 freight 2.75
+CrateFlight 122.80 128 -82 -75.1 4.85 freight .76
+ParcelWindow 109 115.12 -82 -73.5 4.34 freight .615
+WindowNorth 114.7 115.12 -76.1 -73.5 7.41 freight 3.07
+WindowSouth 114.7 115.12 -82 -79.9 7.41 freight 3.07
+WindowLintel 114.7 115.12 -79.9 -76.1 7.81 freight .49
+CraneTie 109 114 -85 -82 6.34 freight 2.456
+CraneRidge 109 113 -88 -85 8.34 freight 2.554
+CraneTop 109 113 -91 -88 10.38 freight 2.451
# Street beside the noodle workshops. Enter from either side; no obstruction
# on the entire northern sidewalk. The east ledge doubles as a slide frame.
BenchGate 43.01 43.67 -73.76 -70.47 .86 rail
BenchNest 39.33 41.51 -73.97 -70.24 1.38 plinth
BenchFirst 35.77 39.33 -74 -70.24 3.31 plinth
BenchSecond 32.20 35.77 -74 -70.24 5.28 plinth
BenchThird 28.21 32.20 -74 -70.24 7.31 plinth
+StarchingBoard 30.25 36.5 -94 -91.29 9.17 deck
WarpColumnA 48.91 49.59 -102.77 -102.43 12.75 paint 9.6
WarpColumnB 48.91 49.59 -95.99 -95.75 12.75 paint 9.6
WarpTop 48.93 49.57 -102.43 -95.99 12.69 loom 10.811
""")

# The corner posts, covered street and sales counters are still here.
# Only the flat, sealed roof of the old empty hall is exchanged.
# Maintain the survey order so the original six pier props keep their IDs.
POTTERY_FIRST_RAMP=len(RAMPS)
OLD_HALL=LOTS.index(MAP['Ember6'])
LOTS.remove(MAP.pop('Ember6'))
read("""
# Open pottery gallery. Four wings keep the old roof line and preserve
# the feet of the bell hall while opening a working skylight in its centre.
+CeramicWest 128 131 -154 -138 7.8 stone .44
+CeramicEast 139 142 -154 -138 7.8 stone .44
+CeramicNorth 131 139 -140.58 -138 7.8 stone .44
+CeramicSouth 131 139 -154 -144.68 7.8 stone .44
+SpinningLoft 125.86 141.91 -148.49 -144.68 4.47 stone .62
+ThrowingSeat 132.35 137.31 -143.0 -140.58 6.11 stone .48
+CeramicWestStep 123.0 125.86 -148.49 -144.68 6.38 stone .54
/ 134.93 -156.51 0 134.93 -148.49 4.47 3.68
+KilnRise 138.65 142 -154 -138.0 9.61 stone 1.81
+KilnCore 138.69 141.98 -153.96 -148.50 10.80 stone 1.19
+KilnFire 138.69 141.98 -153.95 -150.85 11.97 stone 1.17
+KilnRoofStem 138.72 141.98 -153.82 -152.87 12.897 stone .927
/ 140.33 -145.8 9.61 140.33 -153.8 13.66 3.3
+FireHood 132.31 142.05 -157.28 -153.8 13.66 stone .61
+FireHoodCrest 131.94 138.67 -153.8 -148.84 13.66 stone .61
+ChimeDeck 128 134.42 -142.46 -137.32 15.57 stone .73
+RainEave 127.0 129.8 -142.46 -137.32 17.40 stone 1.83
+WingEave 123.32 127.0 -142.46 -137.32 19.31 stone .87
"""
)
LOTS.insert(OLD_HALL,LOTS.pop(LOTS.index(MAP["CeramicWest"])))
if __name__=='__main__':
    def emit(name,values):
        return 'const '+name+' := [\n'+',\n'.join('\t'+json.dumps(v,separators=(', ',': '),ensure_ascii=False) for v in values)+'\n]\n'
    print('survey:',len(LOTS),len(RAMPS),len(LIFTS))
    if GDS.parent.is_dir():
        GDS.write_text('extends RefCounted\n## Generated by assets/v63/market/source/quays.py. Metres east, north, up.\n'+emit('LOTS',LOTS)+emit('RAMPS',RAMPS)+emit('LIFTS',LIFTS),encoding='utf-8')
