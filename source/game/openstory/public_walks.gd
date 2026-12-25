extends RefCounted
## Author additive, purpose-built playable cutouts, not scenic terrain. Uses
## only the existing position save schema; names and old bounds are unchanged.
const META := &"cinema_public_walks"
const HORIZONTAL_MARGIN := 9.
const SAVE_LIMIT := 250.
const LIMIT := 16

static func review(stage: Node3D) -> Array[Rect2]:
	var out:Array[Rect2]=[]
	var raw:Variant=stage.get_meta(META,[])
	if not raw is Array or raw.size()>LIMIT:
		push_warning("Unexpected Cinema public walk bounds")
		return out
	for candidate in raw:
		if not candidate is Rect2 or not candidate.position.is_finite() or not candidate.size.is_finite():
			push_warning("Invalid Cinema public walk rectangle")
			continue
		var rect:Rect2=candidate
		if rect.size.x<=0. or rect.size.y<=0. or rect.position.x< -SAVE_LIMIT or rect.position.y< -SAVE_LIMIT or rect.end.x>SAVE_LIMIT or rect.end.y>SAVE_LIMIT:
			push_warning("Cinema public walk incompatible with foothold range")
			continue
		out.append(rect)
	return out

static func legacy_rect(half:Vector2) -> Rect2:
	return Rect2(-half,half*2.)

static func page_rect(half:Vector2, added:Array[Rect2]) -> Rect2:
	var envelope:=legacy_rect(half)
	for rect in added:envelope=envelope.merge(rect)
	return envelope

static func in_legacy(at:Vector2, half:Vector2, margin:=0.) -> bool:
	return absf(at.x)<=half.x+margin and absf(at.y)<=half.y+margin

static func contains(added:Array[Rect2],at:Vector2) -> bool:
	for rect in added:
		if rect.has_point(at):return true
	return false

static func horizontal_ok(at:Vector3, half:Vector2, added:Array[Rect2]) -> bool:
	var xz:=Vector2(at.x,at.z)
	return in_legacy(xz,half,HORIZONTAL_MARGIN) or contains(added,xz)

static func fell(at:Vector3, half:Vector2, low:float, added:Array[Rect2]) -> bool:
	# No expanded margin and no lower fail plane outside the old map. A
	# beautiful nearby hill is not an eligible return point.
	return at.y<low or not horizontal_ok(at,half,added)

static func clamp_to_chart(at:Vector2,half:Vector2,added:Array[Rect2])->Vector2:
	# Clamp to the union of authored areas, not the blank corners of their
	# framing rectangle. World-space marks on the legacy chart are unchanged.
	if in_legacy(at,half) or contains(added,at):return at
	var closest:=at.clamp(-half,half)
	var cost:=closest.distance_squared_to(at)
	for rect in added:
		var next:=at.clamp(rect.position,rect.end)
		var new_cost:=next.distance_squared_to(at)
		if new_cost<cost:
			closest=next
			cost=new_cost
	return closest
