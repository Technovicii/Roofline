extends RefCounted
## Rehydrate the conservative tiers of Godot's imported mesh LODs after
## runner._laminate() folds all material panels into one opaque surface.
## Read once per cached garment, not per pose. No new meshes or nodes.
##
## Stored ArrayMesh data is intentionally an optional optimization: if the
## engine changes the serialized layout, use the original full-detail cut.
const EDGE: Array[float] = [.0036, .009, .024]
const ERROR: Array[float] = [.0012, .0035, .009]

static func layers(source: Mesh, mount: StringName, full: PackedInt32Array) -> Dictionary:
	# Shared with the four first-person proxies. Never reduce watch, hand,
	# pointed fingertip or cuff. Preserve the animated narrow streamers.
	if mount in [&"LeftWrist", &"RightWrist", &"LeftElbow", &"RightElbow", &"LooseWebbing", &"Pelvis"]:
		return {}
	if not (source is ArrayMesh) or full.size() < 1800 or not ("_surfaces" in source):
		return {}
	var surfaces: Variant = source.get("_surfaces")
	if not surfaces is Array or surfaces.size() != source.get_surface_count():
		return {}
	var layers_out: Dictionary = {}
	var previous := full.size()
	for i in EDGE.size():
		var merged := PackedInt32Array()
		var base := 0
		var start := 0
		for surface in surfaces:
			if not surface is Dictionary:
				return {}
			var n: int = surface.get("vertex_count", -1)
			var length: int = surface.get("index_count", -1)
			if n < 3 or n >= 65536 or length < 3 or length % 3 != 0 or start + length > full.size():
				return {}
			var choice := PackedByteArray()
			var tiers: Variant = surface.get("lods", [])
			if not tiers is Array or tiers.size() % 2 != 0:
				return {}
			var mat: Material = surface.get("material")
			var tag := 0
			if mat:
				tag = int(mat.resource_name.substr(1,2))
			# Preserve eye and eyelid animation, and the flex arcs around
			# both knees and elbows, even at long camera distances.
			if not tag in [36,37,38,39,41,42,43,44]:
				for j in range(0,tiers.size(),2):
					if not tiers[j] is float or not tiers[j+1] is PackedByteArray:
						return {}
					var encoded: PackedByteArray = tiers[j+1]
					if tiers[j] <= ERROR[i] and (choice.is_empty() or encoded.size()<choice.size()):
						choice = encoded
			if choice.is_empty() or choice.size() >= length*2:
				merged.append_array(full.slice(start,start+length))
			else:
				if choice.size() % 6 != 0:
					return {}
				for j in range(0, choice.size(), 2):
					var index := choice.decode_u16(j)
					if index >= n:
						return {}
					merged.append(base+index)
			base += n
			start += length
		if start != full.size():
			return {}
		# Do not bind costly second buffers for negligible savings.
		if merged.size() <= previous*.84:
			layers_out[EDGE[i]] = merged
			previous = merged.size()
	return layers_out
