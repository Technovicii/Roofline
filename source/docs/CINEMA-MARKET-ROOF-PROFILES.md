# Bell Market: occupied rooftops
Three original central roofs were augmented. The west-bank Silk Court, backdrop,
street topology, pharmacy transfer, player behavior and missions are not replaced.

| Lot | Physical addition, based on original roof | Nominal untouched perimeter |
|---|---|---|
| W_Bath (6.00 m) | Setback lime dwelling, two rolled-tile slopes, timber drying screens and step-capped east fire wall, crown about 9.35 m | ≥2.1 m all edges for body; entry at southeast roof kept |
| W_Loom (5.90 m) | Two independently pitched weaving sheds with divided north light and valley seams, crowns 8.66/8.00 m | ≥2.35 m nominal; original west roof entry and south ramp open |
| W_Roastery (6.00 m) | Offset kiln ridge 10.09 m, lower copper spill roof and 12.02 m closable extractor | ≥1.98 m nominal; working approaches toward WestBridge and Courier left |
| W_Garden | Unmodified flat medicinal roof and both crossing grips | Original |

All metres measured relative to the original local game plane. Freight archivolts and the short family doorway hood are attached surface
trim. The roastery’s revised east working entrance adds a high sloped copper
loading canopy, exposed timber cross ribs, an upper louvre band, dark jamb
reliefs, a shallow threshold, and visibly shut recessed timber doors. There is
no new doorway through the old collision plane. The most outward trim starts
at world y=3.78 m, above the jumping character's head; there is no flat false
ledge there. Original openings, actual grips, and the overhead crossing remain
free. No ground collision was added. Decorative tiles,
trim and flashings can stand a few cm above the solid subframe. These are not
roofs painted on flat collision or bounding boxes occupying empty air; central
roof footprints are deliberately occupied with convex pitched bodies. Old solid
faces, street geometry, anchor routes, jump parameters, render settings, fog,
persistent data, and atlas stay unchanged. There is no newly enlarged district.

Blender source and Python authoring file are under
`assets/cinema/market_d/source`. Source exports named groups with UVs and
surface colors. At runtime, the same already licensed scans as Phase C are
applied as surface overrides (no image duplication and no new texture sources).
GLB and script geometry are generated from the same local metre definitions.
Re-run the official Godot editor importer against a private project for tangents,
LODs and import remaps; do not run the editor over shared read-only-stage links.

Reference, not incorporated third-party imagery/geometries:
- [Shanghai Municipal Administration of Landscaping: Jiangnan gables](https://lhsr.sh.gov.cn/jnylwh/20210926/e9817e38e9d24f888bedfcfc58a836aa.html)
- [Historic England: Cotton weaving shed at Eckersley Mills](https://historicengland.org.uk/listing/the-list/list-entry/1384527)
- [Historic England: Malting Farmhouse kiln roof and cowl](https://historicengland.org.uk/listing/the-list/list-entry/1032373)

New rooftop access sample starts at the original story spawn, follows the
existing ramp at x=-22, crosses the west margin in both directions, then jumps
onto the remodeled south slope (with physics ray support), returns to the old
roof apron and down the same ramp. Street A/B runs share F5/Enter, movement, view
angles, positions and active production camera.
