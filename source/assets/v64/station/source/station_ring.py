"""Rebuild in Blender 4.3.2: blender -b -t 2 --python-exit-code 1 -P station_ring.py"""
import sys
from pathlib import Path
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ring_kit import *
import neighborhood,halls,skybridge,southern,station_life,station_transfer

B.begin('Cloudline · 01 / 02')
neighborhood.ground()
neighborhood.courts()
halls.west()
halls.east()
skybridge.loop()
skybridge.rails()
skybridge.bell_exchange()
southern.garden()
southern.post()
southern.cargo()
southern.foliage()
station_life.hoists()
station_transfer.transfer()
station_transfer.directions()
station_transfer.orrery()
import north_window,kiln,sill
north_window.north()
kiln.kiln()
sill.south()
import railrooms
railrooms.western()
railrooms.eastern()
railrooms.detail()
railrooms.shore_wires()
import attendance
attendance.setup()
import ashwheel
ashwheel.setup()
import rainhall
rainhall.setup()
import night_car
night_car.build()
import terraces
terraces.build()
import postal
postal.build()
import tea_street
tea_street.build()
save('StationRing')
