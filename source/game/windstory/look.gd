extends RefCounted
## Story lighting continuity. These are art-direction values, not geometry.
## Every modeled district retains its authored meshes and collision data.
## Apply after Stage.grade or after a quality change. Values are absolute, so
## revisiting a district never accumulates exposure or tint.
static func apply(world: WorldEnvironment, chapter: int, district: String) -> void:
	if not is_instance_valid(world) or not world.environment: return
	var env := world.environment
	var sun := world.get("sun") as DirectionalLight3D
	var bounce := world.get("bounce") as DirectionalLight3D
	if not is_instance_valid(sun) or not is_instance_valid(bounce): return
	var profile := int(world.get("chapter_profile"))
	var low := bool(world.get("_low_spec"))
	var mode := ""
	match district:
		"oldtown":
			mode = "station" if chapter==5 else ("old_day" if chapter in [1,6,10] else "old_dawn")
		"silverline":
			mode = "silver"
		"glasssea":
			mode = "crystal"
		"observatory":
			mode = "lark" if profile==10 else "ridge"
		"relay":
			mode = "hearing" if profile==11 else ("coda" if profile==9 else "relay_overcast")
		"shipyard":
			mode = "squall"
		"northbank":
			mode = "autumn"
	const GRADES := {
		# key, key energy, sky return, return energy, indirect, indirect energy,
		# fog tint, density, exposure, headroom, saturation, contrast
		"old_dawn":["ffd0a8",1.14,"a9bfe4",.32,"bac3d8",.41,"b7a9bc",.00465,.84,1.22,.95,1.075],
		"old_day":["fff0db",.99,"c0ccdc",.22,"bacbd0",.43,"b5c5bd",.0026,.82,1.24,.97,1.073],
		"station":["a6bedf",.64,"d4b9a6",.37,"9ab3d3",.51,"7484a4",.0049,.85,1.24,.92,1.077],
		"silver":["f7e7d8",.97,"a9d2ef",.29,"b3cadf",.43,"a8b9cb",.00212,.795,1.38,.92,1.075],
		"crystal":["ffbf96",.94,"aac5ff",.36,"bbb6eb",.56,"c78ebc",.00398,.90,1.34,1.035,1.08],
		"lark":["ffc889",1.08,"a2bbe4",.31,"cbc5cf",.44,"b98fa0",.00378,.865,1.27,1.00,1.086],
		"ridge":["becded",.77,"9bbbd4",.31,"b7c5e6",.51,"6f81a4",.0034,.865,1.24,.91,1.061],
		"relay_overcast":["dce7ee",.76,"c1cfe5",.34,"c2cfdb",.45,"96adbe",.00299,.855,1.28,.94,1.067],
		"hearing":["b1c8e4",.70,"ecd2ae",.38,"b9c8df",.51,"8499b5",.00472,.875,1.25,.92,1.07],
		"squall":["bbcde1",.78,"9bbbd7",.41,"a6bdd7",.48,"6384a4",.00605,.872,1.26,.91,1.071],
		"coda":["ffdfa9",1.11,"a5c9e7",.32,"c0c6d1",.47,"cdb4a6",.00323,.861,1.31,1.00,1.067],
		"autumn":["ffda9e",1.17,"aabedc",.29,"c7cacf",.45,"d4b28b",.00295,.85,1.30,1.025,1.075]
	}
	if not GRADES.has(mode): return
	var g: Array=GRADES[mode]
	sun.light_color=Color(g[0])
	sun.light_energy=g[1]
	bounce.light_color=Color(g[2])
	bounce.light_energy=g[3]
	env.ambient_light_color=Color(g[4])
	env.ambient_light_energy=float(g[5])+(.16 if low else 0.)
	env.fog_light_color=Color(g[6])
	env.fog_density=g[7]
	env.tonemap_exposure=g[8]
	env.tonemap_white=g[9]
	env.adjustment_saturation=g[10]
	env.adjustment_contrast=g[11]
