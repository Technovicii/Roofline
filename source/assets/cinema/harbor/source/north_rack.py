"""Rebake the unchanged original deck and omit its superseded window trims."""
from pathlib import Path
import os
here=Path(__file__).resolve().parent
source=Path(os.getenv("ROOF_FREIGHT_SOURCE",here/"freight_rack.py"))
s=source.read_text("utf-8")
start='\nwindows()\n'
assert s.count(start)==1
s=s.replace(start, """
# Original three plate faces and grip surfaces are emitted unchanged.
# This backing course does not contact the player.
target("Brick")
rising(V((-62.615,108.33,1.884)),-X,Z,.34,.218,.077,3,BRICK,.008)
""").replace("'FreightRack.blend'","'NorthRack.blend'").replace("'FreightRack.glb'","'NorthRack.glb'")
exec(compile(s,str(source),"exec"),{"__file__":str(here/"north_rack.py"),"__name__":"__main__"})
